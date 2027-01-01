// Le grand chantier de Belle-Étoile, dans World of Living Lands : toute la ville bâtit le même monument, et chacun y apporte ce qu'il veut.
//
//   GET  /chantier                                  { n, quel, etape, besoin: [bois, pierres], la: [bois, pierres], noms: [[numéro, nom, total]…], aidants, dernier, moi: null }
//   POST /chantier/voir    { cle }                  pareil, avec moi: { donne, reste: [bois, pierres], jetons: […], prix: [monuments finis où l'on a aidé] }
//   POST /chantier/donner  { cle, nom, bois, pierre, jeton }   { pris: [bois, pierres], n, fini }   ce qui n'a pas servi reste au joueur
//   POST /chantier/touche  { cle, n }               { fait: true }       la récompense de l'inauguration n'est donnée qu'une fois
//   POST /chantier/signaler { cle, numero }         { signale: true }    ce nom ne va pas : à trois signalements, il n'est plus montré
//   POST /chantier/oublier { cle }                  { oublie: true }     le nom et les comptes s'effacent ; le monument, lui, reste debout
//
// Quatre étapes : les fondations, les murs, le toit, les finitions. Quand la dernière est finie, le monument suivant commence aussitôt, un
// peu plus gourmand si la ville a été rapide, un peu moins si elle a traîné : il y a toujours quelque chose à bâtir, jamais une corvée.
// Chaque jour, les habitants apportent aussi leur part. Et personne ne peut tout faire tout seul : tant de bûches et de pierres par jour.
//
// Un envoi porte un « jeton » : si la réponse se perd, le même envoi peut repartir, il ne comptera qu'une fois.

import { DurableObject } from "cloudflare:workers";
import { convient } from "./classement.js";

const JOUR = 24 * 3600e3;
export const MONUMENTS = ["tour", "fontaine", "arche"];
export const ETAPES = [[24, 20], [36, 26], [36, 36], [30, 24]]; // bois, pierres
export const PAR_JOUR = [40, 40]; //  ce qu'une personne peut apporter en un jour
const HABITANTS = [12, 9]; //         ce qu'apportent les habitants, chaque jour
const VITE = 2 * JOUR; //             fini plus tôt que cela : le suivant demande plus
const LENT = 9 * JOUR; //             fini plus tard que cela : le suivant demande moins
const NOMS = 12; //                   noms gravés sur la plaque
const SIGNALE = 3;
const NUMERO = /^[0-9a-f]{24}$/;

const octets = (t) => new TextEncoder().encode(t);
const empreinte = async (t) => [...new Uint8Array(await crypto.subtle.digest("SHA-256", octets(t)))].map((x) => x.toString(16).padStart(2, "0")).join("");
const entre = (x, a, b) => Number.isInteger(x) && x >= a && x <= b;
export const besoin = (etape, force) => (ETAPES[etape] ?? [0, 0]).map((x) => Math.max(4, Math.round(x * force)));

export async function chantier(request, env, url, d_ou) {
	const tete = d_ou ? { "Access-Control-Allow-Origin": d_ou, Vary: "Origin" } : {};
	const rend = (d, status = 200) => Response.json(d, { status, headers: { ...tete, "Cache-Control": "no-store" } });
	const ip = request.headers.get("CF-Connecting-IP") ?? "ici";
	if (env.PORTE && !(await env.PORTE.limit({ key: `chantier ${ip}` })).success) return rend({ refus: "plus_tard" }, 429);
	const place = env.CHANTIER.getByName("monde");
	if (url.pathname === "/chantier" && request.method === "GET") return rend(await place.montrer(""));
	const quoi = url.pathname.slice(10);
	if (request.method !== "POST" || !["voir", "donner", "touche", "signaler", "oublier"].includes(quoi)) return rend({ refus: "inconnu" }, 404);
	const texte = await request.text();
	let d = null;
	try {
		if (texte.length <= 2048) d = JSON.parse(texte);
	} catch {
		// ce n'est pas du JSON : refusé juste après
	}
	if (typeof d?.cle !== "string" || !/^[0-9a-f]{64}$/.test(d.cle)) return rend({ refus: "inconnu" }, 400);
	const id = (await empreinte(`chantier|${d.cle}`)).slice(0, 24);
	switch (quoi) {
		case "voir":
			return rend(await place.montrer(id));
		case "donner": {
			const nom = typeof d.nom === "string" ? d.nom.trim().replace(/\s+/g, " ") : "";
			if (typeof d.jeton !== "string" || !/^[0-9a-f]{16}$/.test(d.jeton)) return rend({ refus: "inconnu" }, 400);
			if (!entre(d.bois, 0, PAR_JOUR[0]) || !entre(d.pierre, 0, PAR_JOUR[1]) || d.bois + d.pierre < 1) return rend({ refus: "inconnu" }, 400);
			return rend(await place.donner(id, convient(nom) ? nom : "", d.bois, d.pierre, d.jeton));
		}
		case "touche":
			return entre(d.n, 1, 1e9) ? rend(await place.touche(id, d.n)) : rend({ refus: "inconnu" }, 400);
		case "signaler":
			return typeof d.numero === "string" && NUMERO.test(d.numero) ? rend(await place.signaler(id, d.numero)) : rend({ refus: "inconnu" }, 400);
		default:
			return rend(await place.oublier(id));
	}
}

export class Chantier extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		ctx.storage.sql.exec(`
			CREATE TABLE IF NOT EXISTS monuments (n INTEGER PRIMARY KEY, quel TEXT NOT NULL, etape INTEGER NOT NULL, bois INTEGER NOT NULL, pierre INTEGER NOT NULL, force REAL NOT NULL, debut INTEGER NOT NULL, aide INTEGER NOT NULL, fin INTEGER NOT NULL);
			CREATE TABLE IF NOT EXISTS dons (n INTEGER NOT NULL, id TEXT NOT NULL, nom TEXT NOT NULL, total INTEGER NOT NULL, touche INTEGER NOT NULL, quand INTEGER NOT NULL, PRIMARY KEY (n, id));
			CREATE INDEX IF NOT EXISTS de_qui ON dons (id);
			CREATE TABLE IF NOT EXISTS comptes (id TEXT PRIMARY KEY, jour INTEGER NOT NULL, bois INTEGER NOT NULL, pierre INTEGER NOT NULL);
			CREATE TABLE IF NOT EXISTS jetons (par TEXT NOT NULL, jeton TEXT NOT NULL, bois INTEGER NOT NULL, pierre INTEGER NOT NULL, n INTEGER NOT NULL, fini INTEGER NOT NULL, quand INTEGER NOT NULL, PRIMARY KEY (par, jeton));
			CREATE TABLE IF NOT EXISTS plaintes (id TEXT NOT NULL, par TEXT NOT NULL, PRIMARY KEY (id, par));
			CREATE TABLE IF NOT EXISTS reglages (cle TEXT PRIMARY KEY, valeur INTEGER NOT NULL);
		`);
	}

	lire(question, ...valeurs) {
		return this.ctx.storage.sql.exec(question, ...valeurs).toArray();
	}

	maintenant() {
		// l'essai du serveur avance l'horloge de quelques heures ; en vrai, « avance » n'existe pas
		return Date.now() + (this.env.ESSAI === "oui" ? (this.lire("SELECT valeur FROM reglages WHERE cle = 'avance'")[0]?.valeur ?? 0) * 3600e3 : 0);
	}

	encours() {
		const m = this.lire("SELECT * FROM monuments ORDER BY n DESC LIMIT 1")[0];
		return m ?? this.commencer(1, 1);
	}

	commencer(n, force) {
		const t = this.maintenant();
		this.lire("INSERT INTO monuments VALUES (?, ?, 0, 0, 0, ?, ?, ?, 0)", n, MONUMENTS[(n - 1) % MONUMENTS.length], force, t, t);
		return this.lire("SELECT * FROM monuments WHERE n = ?", n)[0];
	}

	ajouter(m, bois, pierre) {
		// pose ce que l'étape en cours peut prendre, et passe à la suivante quand elle est finie. Rend ce qui a servi
		const pris = [0, 0];
		const donne = [bois, pierre];
		let fini = false;
		while (m.etape < ETAPES.length) {
			const veut = besoin(m.etape, m.force);
			const a = Math.min(donne[0], veut[0] - m.bois);
			const b = Math.min(donne[1], veut[1] - m.pierre);
			m.bois += a;
			m.pierre += b;
			donne[0] -= a;
			donne[1] -= b;
			pris[0] += a;
			pris[1] += b;
			if (m.bois < veut[0] || m.pierre < veut[1]) break;
			m.etape += 1;
			m.bois = 0;
			m.pierre = 0;
			if (m.etape >= ETAPES.length) fini = true;
		}
		const t = this.maintenant();
		this.lire("UPDATE monuments SET etape = ?, bois = ?, pierre = ?, aide = ?, fin = ? WHERE n = ?", m.etape, m.bois, m.pierre, m.aide, fini ? t : 0, m.n);
		if (fini) {
			const duree = t - m.debut;
			this.commencer(m.n + 1, Math.min(40, Math.max(0.6, m.force * (duree < VITE ? 1.5 : duree > LENT ? 0.75 : 1))));
		}
		return [pris, fini];
	}

	a_l_heure() {
		// les habitants apportent leur part, petit à petit : en quatre jours au plus, même si personne n'est venu regarder
		const m = this.encours();
		const t = this.maintenant();
		const jours = Math.min(4, (t - m.aide) / JOUR);
		const plus = HABITANTS.map((x) => Math.floor(x * jours * Math.max(1, m.force)));
		if (plus[0] < 1) return;
		m.aide = t;
		this.ctx.storage.transactionSync(() => this.ajouter(m, plus[0], plus[1]));
		this.lire("DELETE FROM jetons WHERE quand < ?", t - 30 * JOUR);
		this.lire("DELETE FROM comptes WHERE jour < ?", Math.floor(t / JOUR) - 2);
		this.lire("DELETE FROM dons WHERE n < ? AND (touche = 1 OR quand < ?)", m.n - 6, t - 200 * JOUR);
	}

	compte(id) {
		const jour = Math.floor(this.maintenant() / JOUR);
		const c = this.lire("SELECT jour, bois, pierre FROM comptes WHERE id = ?", id)[0];
		return c && c.jour === jour ? c : { jour, bois: 0, pierre: 0 };
	}

	plaque(n) {
		const caches = new Set(this.lire("SELECT id FROM plaintes GROUP BY id HAVING COUNT(*) >= ?", SIGNALE).map((x) => x.id));
		return this.lire("SELECT id, nom, total FROM dons WHERE n = ? ORDER BY total DESC, quand LIMIT ?", n, NOMS).map((x) => [x.id, caches.has(x.id) ? "" : x.nom, x.total]);
	}

	montrer(moi) {
		this.a_l_heure();
		const m = this.encours();
		const d = this.lire("SELECT n, quel, fin FROM monuments WHERE fin > 0 ORDER BY n DESC LIMIT 1")[0];
		const r = {
			n: m.n, quel: m.quel, etape: m.etape, besoin: besoin(m.etape, m.force), la: [m.bois, m.pierre], noms: this.plaque(m.n),
			aidants: this.lire("SELECT COUNT(*) AS n FROM dons WHERE n = ?", m.n)[0].n,
			dernier: d ? { n: d.n, quel: d.quel, heures: Math.floor((this.maintenant() - d.fin) / 3600e3), noms: this.plaque(d.n), aidants: this.lire("SELECT COUNT(*) AS n FROM dons WHERE n = ?", d.n)[0].n } : null,
			moi: null,
		};
		if (!moi) return r;
		const c = this.compte(moi);
		r.moi = {
			donne: this.lire("SELECT total FROM dons WHERE n = ? AND id = ?", m.n, moi)[0]?.total ?? 0,
			reste: [Math.max(0, PAR_JOUR[0] - c.bois), Math.max(0, PAR_JOUR[1] - c.pierre)],
			jetons: this.lire("SELECT jeton FROM jetons WHERE par = ? ORDER BY quand DESC LIMIT 40", moi).map((x) => x.jeton),
			prix: this.lire("SELECT d.n FROM dons d JOIN monuments m ON m.n = d.n WHERE d.id = ? AND d.touche = 0 AND m.fin > 0 ORDER BY d.n LIMIT 12", moi).map((x) => x.n),
		};
		return r;
	}

	donner(id, nom, bois, pierre, jeton) {
		this.a_l_heure();
		// le même envoi, arrivé deux fois parce que la réponse s'était perdue : on répond pareil, sans rien ajouter
		const deja = this.lire("SELECT bois, pierre, n, fini FROM jetons WHERE par = ? AND jeton = ?", id, jeton)[0];
		if (deja) return { pris: [deja.bois, deja.pierre], n: deja.n, fini: deja.fini === 1 };
		const c = this.compte(id);
		const b = Math.min(bois, PAR_JOUR[0] - c.bois);
		const p = Math.min(pierre, PAR_JOUR[1] - c.pierre);
		if (b + p < 1) return { refus: "assez" };
		const m = this.encours();
		const t = this.maintenant();
		let pris = [0, 0];
		let fini = false;
		this.ctx.storage.transactionSync(() => {
			[pris, fini] = this.ajouter(m, Math.max(0, b), Math.max(0, p));
			const total = pris[0] + pris[1];
			if (total > 0) {
				this.lire("INSERT INTO dons VALUES (?, ?, ?, ?, 0, ?) ON CONFLICT (n, id) DO UPDATE SET total = total + excluded.total, nom = excluded.nom", m.n, id, nom, total, t);
				this.lire("INSERT OR REPLACE INTO comptes VALUES (?, ?, ?, ?)", id, c.jour, c.bois + pris[0], c.pierre + pris[1]);
			}
			this.lire("INSERT INTO jetons VALUES (?, ?, ?, ?, ?, ?, ?)", id, jeton, pris[0], pris[1], m.n, fini ? 1 : 0, t);
		});
		return { pris, n: m.n, fini };
	}

	touche(id, n) {
		const d = this.lire("SELECT d.touche FROM dons d JOIN monuments m ON m.n = d.n WHERE d.n = ? AND d.id = ? AND m.fin > 0", n, id)[0];
		if (!d || d.touche) return { refus: "rien" };
		this.lire("UPDATE dons SET touche = 1 WHERE n = ? AND id = ?", n, id);
		return { fait: true };
	}

	signaler(par, numero) {
		if (par !== numero && this.lire("SELECT 1 FROM dons WHERE id = ? LIMIT 1", numero).length) this.lire("INSERT OR IGNORE INTO plaintes VALUES (?, ?)", numero, par);
		return { signale: true };
	}

	oublier(id) {
		this.lire("DELETE FROM dons WHERE id = ?", id);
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
