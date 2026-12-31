// Le Concours des Îles de World of Living Lands. Chaque semaine, on inscrit une photo de son île (tout ce qui y est posé, bâti et
// planté), on visite celles des autres, et l'on donne d'un à cinq cœurs. Le lundi, les plus belles montent sur le podium.
//
//   GET  /expo?moi=<numéro>&v=<version>        { semaine, fin, inscrits, a_voir, moi, podium, dernier }
//   POST /expo/inscrire { cle, nom, ile, v, data }   { inscrit: true }     la même clé remplace son île, ses cœurs restent
//   POST /expo/visiter  { cle, v, numero? }    { numero, nom, ile, data } ou { vide: true }     une île tirée au sort, ou une île du podium
//   POST /expo/voter    { cle, numero, coeurs } { vote: true }             seulement pour l'île que le serveur vient de donner
//   POST /expo/signaler { cle, numero }        { signale: true }           à trois signalements, l'île ne se montre plus
//   POST /expo/oublier  { cle }                { oublie: true }            tout s'efface pour de bon
//
// On ne choisit pas qui l'on note : le serveur donne toujours l'île la moins visitée. On ne reçoit jamais d'image, seulement une liste
// d'objets du jeu, que chaque téléphone revérifie avant de l'afficher : personne ne peut montrer autre chose qu'une île. À la fin de la
// semaine, les îles s'effacent ; seules les trois premières se visitent encore sept jours.

import { DurableObject } from "cloudflare:workers";
import { convient } from "./classement.js";

const JOUR = 86400e3;
const ILE_MAX = 220000; //       une île, compressée puis écrite en lettres
const ILES = 4000; //            inscrites la même semaine, au plus
const PODIUM = 10;
const VISITE = 12e3; //          on regarde un peu avant de donner ses cœurs
const CACHE = 3;
const AVIS = 3; //               cœurs « moyens » comptés d'avance : une seule visite ne fait pas une victoire
const MOYEN = 3.5;

const octets = (t) => new TextEncoder().encode(t);
const empreinte = async (t) => [...new Uint8Array(await crypto.subtle.digest("SHA-256", octets(t)))].map((x) => x.toString(16).padStart(2, "0")).join("");
export const semaine_de = (t) => Math.floor((t / JOUR + 3) / 7); //     du lundi au dimanche, à l'heure universelle
const fin_de = (s) => ((s + 1) * 7 - 3) * JOUR;
const NUMERO = /^[0-9a-f]{24}$/;

export async function expo(request, env, url, d_ou) {
	const tete = d_ou ? { "Access-Control-Allow-Origin": d_ou, Vary: "Origin" } : {};
	const rend = (d, status = 200) => Response.json(d, { status, headers: { ...tete, "Cache-Control": "no-store" } });
	const ip = request.headers.get("CF-Connecting-IP") ?? "ici";
	if (env.PORTE && !(await env.PORTE.limit({ key: `expo ${ip}` })).success) return rend({ refus: "plus_tard" }, 429);
	const salle = env.EXPO.getByName("monde");
	if (url.pathname === "/expo" && request.method === "GET") {
		const moi = url.searchParams.get("moi") ?? "";
		const v = Number(url.searchParams.get("v") ?? 0);
		if ((moi !== "" && !NUMERO.test(moi)) || !Number.isInteger(v)) return rend({ refus: "inconnu" }, 400);
		return rend(await salle.montrer(moi, v));
	}
	const quoi = url.pathname.slice(6);
	if (request.method !== "POST" || !["inscrire", "visiter", "voter", "signaler", "oublier"].includes(quoi)) return rend({ refus: "inconnu" }, 404);
	if (Number(request.headers.get("Content-Length") ?? 0) > ILE_MAX + 2000) return rend({ refus: "trop_grande" }, 413);
	const texte = await request.text();
	let d = null;
	try {
		if (texte.length <= ILE_MAX + 2000) d = JSON.parse(texte);
	} catch {
		// ce n'est pas du JSON : refusé juste après
	}
	if (typeof d?.cle !== "string" || !/^[0-9a-f]{64}$/.test(d.cle)) return rend({ refus: "inconnu" }, 400);
	const id = (await empreinte(`expo|${d.cle}`)).slice(0, 24);
	if (quoi === "oublier") return rend(await salle.oublier(id));
	if (quoi === "inscrire") {
		if (typeof d.nom !== "string" || typeof d.ile !== "string" || !Number.isInteger(d.v) || typeof d.data !== "string") return rend({ refus: "inconnu" }, 400);
		if (d.data.length > ILE_MAX) return rend({ refus: "trop_grande" }, 413);
		if (d.data.length < 40 || !/^[A-Za-z0-9+/]+={0,2}$/.test(d.data)) return rend({ refus: "inconnu" }, 400);
		const nom = d.nom.trim().replace(/\s+/g, " "), ile = d.ile.trim().replace(/\s+/g, " ");
		if (!convient(nom) || !convient(ile)) return rend({ refus: "nom" });
		return rend(await salle.inscrire(id, nom, ile, d.v, d.data));
	}
	if (quoi === "visiter") {
		if (!Number.isInteger(d.v) || (d.numero !== undefined && !NUMERO.test(d.numero))) return rend({ refus: "inconnu" }, 400);
		return rend(await salle.visiter(id, d.v, d.numero));
	}
	if (typeof d.numero !== "string" || !NUMERO.test(d.numero)) return rend({ refus: "inconnu" }, 400);
	if (quoi === "signaler") return rend(await salle.signaler(id, d.numero));
	if (!Number.isInteger(d.coeurs) || d.coeurs < 1 || d.coeurs > 5) return rend({ refus: "inconnu" }, 400);
	return rend(await salle.voter(id, d.numero, d.coeurs));
}

const note = (somme, n) => Math.round(((somme + AVIS * MOYEN) / (n + AVIS)) * 100) / 100;

export class Expo extends DurableObject {
	constructor(ctx, env) {
		super(ctx, env);
		ctx.storage.sql.exec(`
			CREATE TABLE IF NOT EXISTS iles (id TEXT PRIMARY KEY, nom TEXT NOT NULL, ile TEXT NOT NULL, v INTEGER NOT NULL, data TEXT NOT NULL, quand INTEGER NOT NULL,
				n INTEGER NOT NULL DEFAULT 0, somme INTEGER NOT NULL DEFAULT 0, cache INTEGER NOT NULL DEFAULT 0);
			CREATE INDEX IF NOT EXISTS a_visiter ON iles (v, cache, n);
			CREATE TABLE IF NOT EXISTS coeurs (id TEXT NOT NULL, par TEXT NOT NULL, coeurs INTEGER NOT NULL, PRIMARY KEY (id, par));
			CREATE TABLE IF NOT EXISTS visites (par TEXT PRIMARY KEY, id TEXT NOT NULL, quand INTEGER NOT NULL);
			CREATE TABLE IF NOT EXISTS podium (rang INTEGER PRIMARY KEY, id TEXT NOT NULL, nom TEXT NOT NULL, ile TEXT NOT NULL, note REAL NOT NULL, n INTEGER NOT NULL, v INTEGER NOT NULL, data TEXT NOT NULL);
			CREATE TABLE IF NOT EXISTS resultats (id TEXT PRIMARY KEY, rang INTEGER NOT NULL, sur INTEGER NOT NULL, note REAL NOT NULL, n INTEGER NOT NULL);
			CREATE TABLE IF NOT EXISTS plaintes (id TEXT NOT NULL, par TEXT NOT NULL, PRIMARY KEY (id, par));
			CREATE TABLE IF NOT EXISTS reglages (cle TEXT PRIMARY KEY, valeur INTEGER NOT NULL);
		`);
	}

	lire(question, ...valeurs) {
		return this.ctx.storage.sql.exec(question, ...valeurs).toArray();
	}

	maintenant() {
		// l'essai du serveur avance l'horloge de quelques jours ; en vrai, « avance » n'existe pas
		return Date.now() + (this.env.ESSAI === "oui" ? (this.lire("SELECT valeur FROM reglages WHERE cle = 'avance'")[0]?.valeur ?? 0) * JOUR : 0);
	}

	async a_l_heure() {
		// une nouvelle semaine a commencé : on range les résultats de la précédente, et la place est libre
		const s = semaine_de(this.maintenant());
		const avant = this.lire("SELECT valeur FROM reglages WHERE cle = 'semaine'")[0]?.valeur;
		if (avant === s) return s;
		this.ctx.storage.transactionSync(() => {
			if (avant !== undefined) {
				this.lire("DELETE FROM podium");
				this.lire("DELETE FROM resultats");
				if (avant === s - 1) {
					const l = this.lire("SELECT id, nom, ile, v, n, somme, cache, quand FROM iles WHERE n > 0").map((x) => ({ ...x, note: note(x.somme, x.n) }));
					l.sort((a, b) => b.note - a.note || b.n - a.n || a.quand - b.quand);
					const montre = l.filter((x) => !x.cache);
					l.forEach((x) => this.lire("INSERT INTO resultats VALUES (?, ?, ?, ?, ?)", x.id, x.cache ? l.length : montre.indexOf(x) + 1, l.length, x.note, x.n));
					montre.slice(0, PODIUM).forEach((x, k) => {
						const data = k < 3 ? this.lire("SELECT data FROM iles WHERE id = ?", x.id)[0].data : "";
						this.lire("INSERT INTO podium VALUES (?, ?, ?, ?, ?, ?, ?, ?)", k + 1, x.id, x.nom, x.ile, x.note, x.n, x.v, data);
					});
				}
				for (const t of ["iles", "coeurs", "visites", "plaintes"]) this.lire(`DELETE FROM ${t}`);
			}
			this.lire("INSERT OR REPLACE INTO reglages VALUES ('semaine', ?)", s);
		});
		await this.ctx.storage.setAlarm(Date.now() + (fin_de(s) - this.maintenant()) + 60e3);
		return s;
	}

	async montrer(moi, v) {
		const s = await this.a_l_heure();
		const m = moi && this.lire("SELECT nom, ile, n, somme, cache FROM iles WHERE id = ?", moi)[0];
		const r = moi && this.lire("SELECT rang, sur, note, n FROM resultats WHERE id = ?", moi)[0];
		return {
			semaine: s, fin: Math.max(0, Math.round((fin_de(s) - this.maintenant()) / 1000)),
			inscrits: this.lire("SELECT COUNT(*) AS n FROM iles WHERE cache = 0")[0].n,
			a_voir: moi ? this.lire("SELECT COUNT(*) AS n FROM iles WHERE v = ? AND cache = 0 AND id <> ? AND id NOT IN (SELECT id FROM coeurs WHERE par = ?)", v, moi, moi)[0].n : 0,
			faites: moi ? this.lire("SELECT COUNT(*) AS n FROM coeurs WHERE par = ?", moi)[0].n : 0,
			moi: m ? [m.nom, m.ile, m.n, m.n ? Math.round((m.somme / m.n) * 10) / 10 : 0, m.cache] : null,
			podium: this.lire("SELECT id, rang, nom, ile, note, n, v, data <> '' AS ouverte FROM podium ORDER BY rang").map((x) => [x.id, x.rang, x.nom, x.ile, x.note, x.n, x.ouverte && x.v === v ? 1 : 0]),
			dernier: r ? [r.rang, r.sur, r.note, r.n] : null,
		};
	}

	async inscrire(id, nom, ile, v, data) {
		await this.a_l_heure();
		const la = this.lire("SELECT cache FROM iles WHERE id = ?", id)[0];
		if (!la && this.lire("SELECT COUNT(*) AS n FROM iles")[0].n >= ILES) return { refus: "plus_tard" };
		if (la) this.lire("UPDATE iles SET nom = ?, ile = ?, v = ?, data = ?, quand = ? WHERE id = ?", nom, ile, v, data, this.maintenant(), id);
		else this.lire("INSERT INTO iles (id, nom, ile, v, data, quand) VALUES (?, ?, ?, ?, ?, ?)", id, nom, ile, v, data, this.maintenant());
		return { inscrit: true };
	}

	async visiter(par, v, numero) {
		await this.a_l_heure();
		if (numero) {
			const x = this.lire("SELECT id, nom, ile, data FROM podium WHERE id = ? AND v = ? AND data <> ''", numero, v)[0];
			return x ? { numero: x.id, nom: x.nom, ile: x.ile, data: x.data, podium: true } : { vide: true };
		}
		// la moins visitée d'abord ; à égalité, au hasard. Jamais la sienne, ni une île déjà notée
		const x = this.lire("SELECT id, nom, ile, data FROM iles WHERE v = ? AND cache = 0 AND id <> ? AND id NOT IN (SELECT id FROM coeurs WHERE par = ?) ORDER BY n, RANDOM() LIMIT 1", v, par, par)[0];
		if (!x) return { vide: true };
		this.lire("INSERT OR REPLACE INTO visites VALUES (?, ?, ?)", par, x.id, Date.now());
		return { numero: x.id, nom: x.nom, ile: x.ile, data: x.data };
	}

	async voter(par, numero, coeurs) {
		await this.a_l_heure();
		const x = this.lire("SELECT id, quand FROM visites WHERE par = ?", par)[0];
		if (!x || x.id !== numero || par === numero) return { refus: "pas_visitee" };
		if (Date.now() - x.quand < VISITE) return { refus: "trop_vite" };
		if (!this.lire("SELECT 1 FROM iles WHERE id = ?", numero).length) return { refus: "finie" };
		this.lire("INSERT OR IGNORE INTO coeurs VALUES (?, ?, ?)", numero, par, coeurs);
		this.lire("DELETE FROM visites WHERE par = ?", par);
		const t = this.lire("SELECT COUNT(*) AS n, SUM(coeurs) AS somme FROM coeurs WHERE id = ?", numero)[0];
		this.lire("UPDATE iles SET n = ?, somme = ? WHERE id = ?", t.n, t.somme, numero);
		return { vote: true };
	}

	async signaler(par, numero) {
		await this.a_l_heure();
		if (par !== numero && this.lire("SELECT 1 FROM iles WHERE id = ? UNION SELECT 1 FROM podium WHERE id = ?", numero, numero).length) {
			this.lire("INSERT OR IGNORE INTO plaintes VALUES (?, ?)", numero, par);
			if (this.lire("SELECT COUNT(*) AS n FROM plaintes WHERE id = ?", numero)[0].n >= CACHE) {
				this.lire("UPDATE iles SET cache = 1 WHERE id = ?", numero);
				this.lire("DELETE FROM podium WHERE id = ?", numero);
			}
			this.lire("DELETE FROM visites WHERE par = ? AND id = ?", par, numero);
		}
		return { signale: true };
	}

	async oublier(id) {
		for (const t of ["iles", "podium", "resultats"]) this.lire(`DELETE FROM ${t} WHERE id = ?`, id);
		this.lire("DELETE FROM coeurs WHERE id = ? OR par = ?", id, id);
		this.lire("DELETE FROM visites WHERE id = ? OR par = ?", id, id);
		this.lire("DELETE FROM plaintes WHERE id = ? OR par = ?", id, id);
		return { oublie: true };
	}

	async avancer(jours) {
		// pour l'essai du serveur seulement (voir maintenant)
		if (this.env.ESSAI === "oui") this.lire("INSERT OR REPLACE INTO reglages VALUES ('avance', ?)", jours);
	}

	async alarm() {
		const s = await this.a_l_heure();
		if ((await this.ctx.storage.getAlarm()) === null) await this.ctx.storage.setAlarm(Date.now() + (fin_de(s) - this.maintenant()) + 60e3);
	}
}
