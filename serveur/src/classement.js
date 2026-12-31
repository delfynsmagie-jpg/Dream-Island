// Le classement mondial de World of Living Lands : qui est le plus avancé dans le jeu.
//
//   GET  /classement?sorte=solo&moi=<numéro>                    { joueurs, tete: [ligne…], moi, autour: [ligne…] }
//   POST /classement          { cle, sorte, nom, eclats, comptes }  la même réponse, une fois sa ligne à jour ; ou { refus: "nom" | "inconnu" | "plus_tard" }
//   POST /classement/oublie   { cle }                            { oublie: true }   sa ligne s'efface pour de bon
//   POST /classement/signale  { cle, numero }                    { signale: true }  ce nom ne va pas : à trois signalements, il est caché
//
// Une ligne : [numéro, rang, nom, niveau, avancement en %, points]. On ne garde rien d'autre : ni adresse, ni téléphone, ni âge, ni île.
// « cle » : 64 signes tirés au hasard par le téléphone. On n'en garde que l'empreinte, qui sert de numéro : elle seule peut changer la ligne.
//
// Le téléphone ne donne pas ses points : il dit ce qu'il a fait (quêtes, bâtiments, espèces…), et c'est ici que l'on compte, avec la
// même table que le jeu (avancement.json). Rien ne dépasse ce que le jeu contient, et les éclats ne montent pas plus vite que l'on ne
// peut jouer. Un téléphone trafiqué ne peut donc pas s'inventer un score impossible ; il peut, au mieux, faire semblant d'avoir tout fini.

import { DurableObject } from "cloudflare:workers";
import REGLES from "./avancement.json";
import FILTRE from "./filtre.json";

const SORTES = ["solo", "ile", "essai"]; //     les joueurs, les îles à plusieurs, et une liste cachée pour les essais du serveur
const TETE = 100; //                            lignes montrées en haut
const AUTOUR = 3; //                            et de chaque côté de soi
const NAISSANCE = Date.UTC(2026, 11, 20); //    le jeu est né ce jour-là
const PAR_JOUR = 6000; //                       éclats que l'on peut gagner en une journée, en comptant large
const DEPART = 6000;
const ELAN = 400; //                            et d'un seul coup, entre deux envois (le jeu en laisse au moins quatre minutes)
const LIGNES = 200000;
const OUBLI = 400 * 86400e3; //                 une ligne que personne n'a mise à jour depuis plus d'un an s'efface
const CACHE = 3; //                             signalements de joueurs différents avant de cacher un nom

const octets = (t) => new TextEncoder().encode(t);
const empreinte = async (t) => [...new Uint8Array(await crypto.subtle.digest("SHA-256", octets(t)))].map((x) => x.toString(16).padStart(2, "0")).join("");
const entier = (x, max) => (Number.isFinite(x) ? Math.min(Math.max(Math.floor(x), 0), max) : 0);

export async function classement(request, env, url, d_ou) {
	const tete = d_ou ? { "Access-Control-Allow-Origin": d_ou, Vary: "Origin" } : {};
	const rend = (d, status = 200) => Response.json(d, { status, headers: { ...tete, "Cache-Control": "no-store" } });
	const ip = request.headers.get("CF-Connecting-IP") ?? "ici";
	if (env.PORTE && !(await env.PORTE.limit({ key: `classement ${ip}` })).success) return rend({ refus: "plus_tard" }, 429);
	const monde = env.CLASSEMENT.getByName("monde");
	if (url.pathname === "/classement" && request.method === "GET") {
		const sorte = url.searchParams.get("sorte") ?? "solo";
		const moi = url.searchParams.get("moi") ?? "";
		if (!SORTES.includes(sorte) || (moi !== "" && !/^[0-9a-f]{24}$/.test(moi))) return rend({ refus: "inconnu" }, 400);
		return rend(await monde.montrer(sorte, moi));
	}
	if (request.method !== "POST" || !["/classement", "/classement/oublie", "/classement/signale"].includes(url.pathname)) return rend({ refus: "inconnu" }, 404);
	const texte = await request.text();
	let d = null;
	try {
		if (texte.length <= 4096) d = JSON.parse(texte);
	} catch {
		// ce n'est pas du JSON : refusé juste après
	}
	if (typeof d?.cle !== "string" || !/^[0-9a-f]{64}$/.test(d.cle)) return rend({ refus: "inconnu" }, 400);
	const id = (await empreinte(`classement|${d.cle}`)).slice(0, 24);
	if (url.pathname === "/classement/oublie") return rend(await monde.oublier(id));
	if (url.pathname === "/classement/signale") {
		if (typeof d.numero !== "string" || !/^[0-9a-f]{24}$/.test(d.numero)) return rend({ refus: "inconnu" }, 400);
		return rend(await monde.signaler(id, d.numero));
	}
	if (!SORTES.includes(d.sorte) || typeof d.nom !== "string" || typeof d.comptes !== "object" || d.comptes === null) return rend({ refus: "inconnu" }, 400);
	const nom = d.nom.trim().replace(/\s+/g, " ");
	if (!convient(nom)) return rend({ refus: "nom" });
	return rend(await monde.noter(id, d.sorte, nom, d.eclats, d.comptes));
}

// --- les règles, les mêmes que dans le jeu (scripts/core/avancement.gd) -------------------------------------------------------------

const seuil = (niveau) => {
	const n = Math.max(niveau - 1, 0);
	return 40 * n + 16 * n * (n - 1) + Math.floor((n * (n - 1) * (2 * n - 1)) / 12);
};

export function niveau_de(eclats) {
	let n = 1;
	while (eclats >= seuil(n + 1)) n++;
	return n;
}

export function compter(eclats, comptes) {
	// { niveau, part, points } : le niveau rapporte REGLES.niveau points, et le reste vient de ce que l'on a fait
	const niveau = niveau_de(eclats);
	const [bas, haut] = [seuil(niveau), seuil(niveau + 1)];
	let fait = 0, tout = 0;
	for (const s of REGLES.sortes) {
		fait += entier(comptes[s.id], s.max) * s.pts;
		tout += s.max * s.pts;
	}
	return { niveau, part: Math.floor((fait * 100) / tout), points: (niveau - 1) * REGLES.niveau + Math.floor(((eclats - bas) * REGLES.niveau) / (haut - bas)) + fait };
}

const rot = (m) => m.replace(/[a-z]/g, (c) => String.fromCharCode(((c.charCodeAt(0) - 97 + 13) % 26) + 97));
const RACINES = FILTRE.racines.map(rot), EXACT = FILTRE.exact.map(rot);

export function convient(nom) {
	// des lettres, des chiffres, une espace, un tiret, une apostrophe : ni lien, ni numéro, ni gros mot (la liste est celle du jeu)
	if (!/^[\p{L}\p{M}\p{N} '’.!?-]{1,24}$/u.test(nom) || !/\p{L}/u.test(nom) || (nom.match(/\p{N}/gu) ?? []).length >= 7) return false;
	const bas = nom.toLowerCase().replaceAll(" ", "");
	if (["http", "www.", ".com", ".fr", ".net", ".gg", ".io", "discord", "snap", "insta", "whatsapp", "telegram", "tiktok"].some((x) => bas.includes(x))) return false;
	const plat = nom.toLowerCase().replaceAll("0", "o").replaceAll("1", "i").replaceAll("3", "e").replaceAll("4", "a").replaceAll("5", "s").replaceAll("7", "t")
		.normalize("NFD").replace(/\p{M}/gu, "").replace(/[^a-z]/g, " ").replace(/(.)\1{2,}/g, "$1$1");
	const mots = plat.split(" ").filter(Boolean);
	if (mots.some((m) => EXACT.includes(m) || RACINES.some((r) => m.startsWith(r) || (r.length > 4 && m.includes(r))))) return false;
	const serre = mots.join("");
	return !(mots.length >= 4 && mots.length >= serre.length - 1 && [...RACINES, ...EXACT].some((r) => serre.includes(r)));
}

// --- la liste --------------------------------------------------------------------------------------------------------------------------

export class Classement extends DurableObject {
	vues = new Map(); //            sorte -> [instant, { joueurs, tete }] : beaucoup de monde peut regarder sans tout relire

	constructor(ctx, env) {
		super(ctx, env);
		ctx.storage.sql.exec(`
			CREATE TABLE IF NOT EXISTS lignes (id TEXT NOT NULL, sorte TEXT NOT NULL, nom TEXT NOT NULL, eclats INTEGER NOT NULL, niveau INTEGER NOT NULL, part INTEGER NOT NULL,
				points INTEGER NOT NULL, quand INTEGER NOT NULL, maj INTEGER NOT NULL, cache INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (id, sorte));
			CREATE INDEX IF NOT EXISTS par_points ON lignes (sorte, points DESC, quand);
			CREATE TABLE IF NOT EXISTS plaintes (numero TEXT NOT NULL, par TEXT NOT NULL, PRIMARY KEY (numero, par));
		`);
	}

	lire(question, ...valeurs) {
		return this.ctx.storage.sql.exec(question, ...valeurs).toArray();
	}

	ligne(l, rang) {
		return [l.id, rang, l.cache ? "" : l.nom, l.niveau, l.part, l.points];
	}

	async montrer(sorte, moi) {
		let v = this.vues.get(sorte);
		if (!v || Date.now() - v[0] > 15e3) {
			const tete = this.lire("SELECT * FROM lignes WHERE sorte = ? ORDER BY points DESC, quand LIMIT ?", sorte, TETE).map((l, k) => this.ligne(l, k + 1));
			v = [Date.now(), { joueurs: this.lire("SELECT COUNT(*) AS n FROM lignes WHERE sorte = ?", sorte)[0].n, tete }];
			this.vues.set(sorte, v);
		}
		const rend = { ...v[1], moi: null, autour: [] };
		const l = moi && this.lire("SELECT * FROM lignes WHERE id = ? AND sorte = ?", moi, sorte)[0];
		if (!l) return rend;
		const rang = 1 + this.lire("SELECT COUNT(*) AS n FROM lignes WHERE sorte = ? AND (points > ? OR (points = ? AND quand < ?))", sorte, l.points, l.points, l.quand)[0].n;
		rend.moi = this.ligne(l, rang);
		const de = Math.max(0, rang - 1 - AUTOUR);
		rend.autour = this.lire("SELECT * FROM lignes WHERE sorte = ? ORDER BY points DESC, quand LIMIT ? OFFSET ?", sorte, 2 * AUTOUR + 1, de).map((x, k) => this.ligne(x, de + k + 1));
		return rend;
	}

	async noter(id, sorte, nom, eclats, comptes) {
		const t = Date.now();
		const avant = this.lire("SELECT * FROM lignes WHERE id = ? AND sorte = ?", id, sorte)[0];
		if (!avant && this.lire("SELECT COUNT(*) AS n FROM lignes")[0].n >= LIGNES) return { refus: "plus_tard" };
		// ce que l'on peut avoir gagné, au plus : depuis la dernière fois, ou depuis que le jeu existe
		let plafond = DEPART + ((t - NAISSANCE) / 86400e3) * PAR_JOUR;
		if (avant) plafond = Math.min(plafond, avant.eclats + Math.min(ELAN, ((t - avant.maj) / 240e3) * ELAN) + ((t - avant.maj) / 86400e3) * PAR_JOUR);
		const e = Math.max(entier(eclats, Math.floor(plafond)), 0);
		const c = compter(e, comptes);
		// à égalité de points, le premier arrivé reste devant
		const quand = avant && avant.points === c.points ? avant.quand : t;
		const change = avant && avant.nom !== nom;
		if (change) this.lire("DELETE FROM plaintes WHERE numero = ?", id);
		this.lire("INSERT OR REPLACE INTO lignes VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)", id, sorte, nom, e, c.niveau, c.part, c.points, quand, t, change ? 0 : (avant?.cache ?? 0));
		this.vues.delete(sorte);
		if ((await this.ctx.storage.getAlarm()) === null) await this.ctx.storage.setAlarm(t + 30 * 86400e3);
		return this.montrer(sorte, id);
	}

	async oublier(id) {
		this.lire("DELETE FROM lignes WHERE id = ?", id);
		this.lire("DELETE FROM plaintes WHERE numero = ? OR par = ?", id, id);
		this.vues.clear();
		return { oublie: true };
	}

	async signaler(par, numero) {
		if (par !== numero && this.lire("SELECT 1 FROM lignes WHERE id = ?", numero).length) {
			this.lire("INSERT OR IGNORE INTO plaintes VALUES (?, ?)", numero, par);
			if (this.lire("SELECT COUNT(*) AS n FROM plaintes WHERE numero = ?", numero)[0].n >= CACHE) this.lire("UPDATE lignes SET cache = 1 WHERE id = ?", numero);
			this.vues.clear();
		}
		return { signale: true };
	}

	async alarm() {
		this.lire("DELETE FROM lignes WHERE maj < ?", Date.now() - OUBLI);
		this.vues.clear();
		if (this.lire("SELECT COUNT(*) AS n FROM lignes")[0].n) await this.ctx.storage.setAlarm(Date.now() + 30 * 86400e3);
	}
}
