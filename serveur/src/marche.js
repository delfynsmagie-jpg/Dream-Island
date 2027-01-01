// Le marché des joueurs de World of Living Lands. Chacun a son étal : il y pose ses récoltes et sa cuisine, les autres les achètent.
//
//   GET  /marche                                    { etals: [[numéro, nom, [[lot, objet, combien, prix]…]]…], moi: null }
//   POST /marche/voir    { cle }                    pareil, avec moi: { lots, colis, jetons, poses, achats } : personne d'autre ne voit ces colis
//   POST /marche/poser   { cle, nom, objet, n, prix, jeton }   { pose: <lot> }     prix : celui d'une pièce
//   POST /marche/retirer { cle, lot }               { fait: true }       ce qui reste revient par un colis
//   POST /marche/acheter { cle, nom, lot, n, prix } { fait: true }       ou { refus: "parti" } s'il n'y en a plus, « prix » si le prix a changé
//   POST /marche/recu    { cle, colis: [numéros] }  { recu: true }       ces colis sont bien arrivés dans le sac : on les oublie
//   POST /marche/signaler { cle, numero }           { signale: true }    ce nom ne va pas : à trois signalements, il n'est plus montré
//   POST /marche/oublier { cle }                    { oublie: true }     tout s'efface pour de bon
//
// Les prix sont tenus : jamais moins que ce que donne la boutique de l'île, jamais plus du double (denrees.json, la même table que le jeu).
// Personne ne peut donc demander une fortune pour une carotte, ni se faire avoir. On n'écrit rien : ni message, ni nom d'objet.
//
// Rien ne se perd en route : un achat, une vente ou un retour part dans un « colis » que le téléphone vient chercher, et que l'on garde
// ici tant qu'il n'a pas dit l'avoir reçu. Un envoi porte un « jeton » : si la réponse se perd, le téléphone sait s'il est bien arrivé.
//
// Ce qui n'est pas vendu au bout de cinq jours revient à son propriétaire. Et pour que personne n'attende en vain, les habitants de la
// ville achètent, au bout d'une demi-journée, ce qui n'est pas trop cher.

import { DurableObject } from "cloudflare:workers";
import { convient } from "./classement.js";
import DENREES from "./denrees.json";

const HEURE = 3600e3;
const JOUR = 24 * HEURE;
const LOTS = 6; //               sur un étal
const PIECES = 20; //            dans un lot
const POSES = 24; //             lots posés par jour
const ACHATS = 40; //            pièces achetées par jour
const GARDE = 5 * JOUR;
const PATIENCE = 12 * HEURE; //  avant que les habitants ne s'y intéressent
const RAISON = 1.5; //           et pas au-dessus de tant de fois la valeur
const ETALS = 24; //             étals montrés à la fois
const COLIS = 200; //            colis gardés pour une même personne
const SIGNALE = 3;
const NUMERO = /^[0-9a-f]{24}$/;

const octets = (t) => new TextEncoder().encode(t);
const empreinte = async (t) => [...new Uint8Array(await crypto.subtle.digest("SHA-256", octets(t)))].map((x) => x.toString(16).padStart(2, "0")).join("");
const entre = (x, a, b) => Number.isInteger(x) && x >= a && x <= b;
export const valeur = (objet) => (Object.hasOwn(DENREES, objet) ? DENREES[objet] : 0);

export async function marche(request, env, url, d_ou) {
	const tete = d_ou ? { "Access-Control-Allow-Origin": d_ou, Vary: "Origin" } : {};
	const rend = (d, status = 200) => Response.json(d, { status, headers: { ...tete, "Cache-Control": "no-store" } });
	const ip = request.headers.get("CF-Connecting-IP") ?? "ici";
	if (env.PORTE && !(await env.PORTE.limit({ key: `marche ${ip}` })).success) return rend({ refus: "plus_tard" }, 429);
	const place = env.MARCHE.getByName("monde");
	if (url.pathname === "/marche" && request.method === "GET") {
		return rend(await place.montrer(""));
	}
	const quoi = url.pathname.slice(8);
	if (request.method !== "POST" || !["voir", "poser", "retirer", "acheter", "recu", "signaler", "oublier"].includes(quoi)) return rend({ refus: "inconnu" }, 404);
	const texte = await request.text();
	let d = null;
	try {
		if (texte.length <= 4096) d = JSON.parse(texte);
	} catch {
		// ce n'est pas du JSON : refusé juste après
	}
	if (typeof d?.cle !== "string" || !/^[0-9a-f]{64}$/.test(d.cle)) return rend({ refus: "inconnu" }, 400);
	const id = (await empreinte(`marche|${d.cle}`)).slice(0, 24);
	const nom = typeof d.nom === "string" ? d.nom.trim().replace(/\s+/g, " ") : "";
	switch (quoi) {
		case "voir":
			return rend(await place.montrer(id));
		case "poser": {
			if (typeof d.objet !== "string" || typeof d.jeton !== "string" || !/^[0-9a-f]{16}$/.test(d.jeton)) return rend({ refus: "inconnu" }, 400);
			if (!convient(nom)) return rend({ refus: "nom" });
			const v = valeur(d.objet);
			if (v <= 0 || !entre(d.n, 1, PIECES)) return rend({ refus: "inconnu" }, 400);
			if (!entre(d.prix, v, v * 2)) return rend({ refus: "prix" });
			return rend(await place.poser(id, nom, d.objet, d.n, d.prix, d.jeton));
		}
		case "retirer":
			return entre(d.lot, 1, Number.MAX_SAFE_INTEGER) ? rend(await place.retirer(id, d.lot)) : rend({ refus: "inconnu" }, 400);
		case "acheter":
			if (!entre(d.lot, 1, Number.MAX_SAFE_INTEGER) || !entre(d.n, 1, PIECES) || !entre(d.prix, 1, 1e6)) return rend({ refus: "inconnu" }, 400);
			return rend(await place.acheter(id, convient(nom) ? nom : "", d.lot, d.n, d.prix));
		case "recu":
			if (!Array.isArray(d.colis) || d.colis.length > COLIS || !d.colis.every((x) => entre(x, 1, Number.MAX_SAFE_INTEGER))) return rend({ refus: "inconnu" }, 400);
			return rend(await place.recu(id, d.colis));
		case "signaler":
			return typeof d.numero === "string" && NUMERO.test(d.numero) ? rend(await place.signaler(id, d.numero)) : rend({ refus: "inconnu" }, 400);
		default:
			return rend(await place.oublier(id));
	}
}

export class Marche extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		ctx.storage.sql.exec(`
			CREATE TABLE IF NOT EXISTS lots (id INTEGER PRIMARY KEY AUTOINCREMENT, par TEXT NOT NULL, nom TEXT NOT NULL, objet TEXT NOT NULL, n INTEGER NOT NULL, prix INTEGER NOT NULL, quand INTEGER NOT NULL);
			CREATE INDEX IF NOT EXISTS a_qui ON lots (par);
			CREATE INDEX IF NOT EXISTS depuis ON lots (quand);
			CREATE TABLE IF NOT EXISTS colis (id INTEGER PRIMARY KEY AUTOINCREMENT, pour TEXT NOT NULL, genre TEXT NOT NULL, objet TEXT NOT NULL, n INTEGER NOT NULL, prix INTEGER NOT NULL, nom TEXT NOT NULL, quand INTEGER NOT NULL);
			CREATE INDEX IF NOT EXISTS pour_qui ON colis (pour);
			CREATE TABLE IF NOT EXISTS jetons (par TEXT NOT NULL, jeton TEXT NOT NULL, lot INTEGER NOT NULL, quand INTEGER NOT NULL, PRIMARY KEY (par, jeton));
			CREATE TABLE IF NOT EXISTS comptes (id TEXT PRIMARY KEY, jour INTEGER NOT NULL, poses INTEGER NOT NULL, achats INTEGER NOT NULL);
			CREATE TABLE IF NOT EXISTS plaintes (id TEXT NOT NULL, par TEXT NOT NULL, PRIMARY KEY (id, par));
			CREATE TABLE IF NOT EXISTS reglages (cle TEXT PRIMARY KEY, valeur INTEGER NOT NULL);
		`);
	}

	lire(question, ...valeurs) {
		return this.ctx.storage.sql.exec(question, ...valeurs).toArray();
	}

	maintenant() {
		// l'essai du serveur avance l'horloge de quelques heures ; en vrai, « avance » n'existe pas
		return Date.now() + (this.env.ESSAI === "oui" ? (this.lire("SELECT valeur FROM reglages WHERE cle = 'avance'")[0]?.valeur ?? 0) * HEURE : 0);
	}

	envoyer(pour, genre, objet, n, prix, nom) {
		// un colis à venir chercher : « achat » (les pièces, et ce qu'elles coûtent), « vente » (ce qu'elles ont rapporté), « retour » (les pièces)
		this.lire("INSERT INTO colis (pour, genre, objet, n, prix, nom, quand) VALUES (?, ?, ?, ?, ?, ?, ?)", pour, genre, objet, n, prix, nom, this.maintenant());
	}

	a_l_heure() {
		// ce qui attend depuis trop longtemps : les habitants achètent ce qui est raisonnable, le reste finit par revenir
		const t = this.maintenant();
		if ((this.lire("SELECT valeur FROM reglages WHERE cle = 'passage'")[0]?.valeur ?? 0) > t - 10 * 60e3 && this.env.ESSAI !== "oui") return;
		this.ctx.storage.transactionSync(() => {
			for (const l of this.lire("SELECT * FROM lots WHERE quand < ? ORDER BY quand LIMIT 400", t - PATIENCE)) {
				if (l.prix <= valeur(l.objet) * RAISON) this.envoyer(l.par, "vente", l.objet, l.n, l.prix, "");
				else if (l.quand < t - GARDE) this.envoyer(l.par, "retour", l.objet, l.n, 0, "");
				else continue;
				this.lire("DELETE FROM lots WHERE id = ?", l.id);
			}
			this.lire("DELETE FROM jetons WHERE quand < ?", t - 30 * JOUR);
			this.lire("DELETE FROM colis WHERE quand < ?", t - 200 * JOUR);
			this.lire("DELETE FROM comptes WHERE jour < ?", Math.floor(t / JOUR) - 2);
			this.lire("INSERT OR REPLACE INTO reglages VALUES ('passage', ?)", t);
		});
	}

	compte(id) {
		const jour = Math.floor(this.maintenant() / JOUR);
		const c = this.lire("SELECT jour, poses, achats FROM comptes WHERE id = ?", id)[0];
		return c && c.jour === jour ? c : { jour, poses: 0, achats: 0 };
	}

	noter(id, poses, achats) {
		const c = this.compte(id);
		this.lire("INSERT OR REPLACE INTO comptes VALUES (?, ?, ?, ?)", id, c.jour, c.poses + poses, c.achats + achats);
	}

	montrer(moi) {
		this.a_l_heure();
		const caches = new Set(this.lire("SELECT id FROM plaintes GROUP BY id HAVING COUNT(*) >= ?", SIGNALE).map((x) => x.id));
		// les étals où l'on a posé quelque chose en dernier, d'abord ; le sien est à part
		const qui = this.lire("SELECT par, MAX(quand) AS q FROM lots WHERE par <> ? GROUP BY par ORDER BY q DESC LIMIT ?", moi, ETALS);
		const etals = qui.map((x) => {
			const l = this.lire("SELECT id, nom, objet, n, prix FROM lots WHERE par = ? ORDER BY id", x.par);
			return [x.par, caches.has(x.par) ? "" : l[l.length - 1].nom, l.map((y) => [y.id, y.objet, y.n, y.prix])];
		});
		if (!moi) return { etals, moi: null };
		const c = this.compte(moi);
		return {
			etals,
			moi: {
				lots: this.lire("SELECT id, objet, n, prix, quand FROM lots WHERE par = ? ORDER BY id", moi).map((y) => [y.id, y.objet, y.n, y.prix, Math.round((this.maintenant() - y.quand) / 60e3)]),
				colis: this.lire("SELECT id, genre, objet, n, prix, nom FROM colis WHERE pour = ? ORDER BY id LIMIT ?", moi, COLIS).map((y) => [y.id, y.genre, y.objet, y.n, y.prix, y.nom]),
				jetons: this.lire("SELECT jeton FROM jetons WHERE par = ? ORDER BY quand DESC LIMIT 60", moi).map((y) => y.jeton),
				poses: Math.max(0, POSES - c.poses), achats: Math.max(0, ACHATS - c.achats),
			},
		};
	}

	poser(id, nom, objet, n, prix, jeton) {
		this.a_l_heure();
		// le même envoi, arrivé deux fois parce que la réponse s'était perdue : on répond pareil, sans rien ajouter
		const deja = this.lire("SELECT lot FROM jetons WHERE par = ? AND jeton = ?", id, jeton)[0];
		if (deja) return { pose: deja.lot };
		if (this.lire("SELECT COUNT(*) AS n FROM lots WHERE par = ?", id)[0].n >= LOTS) return { refus: "plein" };
		if (this.compte(id).poses >= POSES) return { refus: "assez" };
		let lot = 0;
		this.ctx.storage.transactionSync(() => {
			lot = this.lire("INSERT INTO lots (par, nom, objet, n, prix, quand) VALUES (?, ?, ?, ?, ?, ?) RETURNING id", id, nom, objet, n, prix, this.maintenant())[0].id;
			this.lire("INSERT INTO jetons VALUES (?, ?, ?, ?)", id, jeton, lot, this.maintenant());
			this.noter(id, 1, 0);
		});
		return { pose: lot };
	}

	retirer(id, lot) {
		const l = this.lire("SELECT objet, n FROM lots WHERE id = ? AND par = ?", lot, id)[0];
		if (!l) return { refus: "parti" };
		this.ctx.storage.transactionSync(() => {
			this.lire("DELETE FROM lots WHERE id = ?", lot);
			this.envoyer(id, "retour", l.objet, l.n, 0, "");
		});
		return { fait: true };
	}

	acheter(id, nom, lot, n, prix) {
		const l = this.lire("SELECT par, nom, objet, n, prix FROM lots WHERE id = ?", lot)[0];
		if (!l || l.n < n) return { refus: "parti" };
		if (l.par === id) return { refus: "a_toi" };
		if (l.prix !== prix) return { refus: "prix" };
		if (this.compte(id).achats + n > ACHATS) return { refus: "assez" };
		this.ctx.storage.transactionSync(() => {
			if (l.n === n) this.lire("DELETE FROM lots WHERE id = ?", lot);
			else this.lire("UPDATE lots SET n = n - ? WHERE id = ?", n, lot);
			this.envoyer(id, "achat", l.objet, n, l.prix, l.nom);
			this.envoyer(l.par, "vente", l.objet, n, l.prix, nom);
			this.noter(id, 0, n);
		});
		return { fait: true };
	}

	recu(id, colis) {
		for (const c of colis) this.lire("DELETE FROM colis WHERE id = ? AND pour = ?", c, id);
		return { recu: true };
	}

	signaler(par, numero) {
		if (par !== numero && this.lire("SELECT 1 FROM lots WHERE par = ? LIMIT 1", numero).length) this.lire("INSERT OR IGNORE INTO plaintes VALUES (?, ?)", numero, par);
		return { signale: true };
	}

	oublier(id) {
		this.lire("DELETE FROM lots WHERE par = ?", id);
		this.lire("DELETE FROM colis WHERE pour = ?", id);
		this.lire("DELETE FROM jetons WHERE par = ?", id);
		this.lire("DELETE FROM comptes WHERE id = ?", id);
		this.lire("DELETE FROM plaintes WHERE id = ? OR par = ?", id, id);
		return { oublie: true };
	}

	async avancer(heures) {
		// pour l'essai du serveur seulement (voir maintenant)
		if (this.env.ESSAI === "oui") this.lire("INSERT OR REPLACE INTO reglages VALUES ('avance', ?)", heures);
		return {};
	}
}
