// La caisse de la Galerie des Merveilles. Le téléphone ne décide de rien : il montre un reçu de Google, et c'est ici que l'on vérifie.
//
//   GET  /galerie                                    { ouverte, cle }     « cle » : la clé publique qui prouve qu'un reçu vient d'ici
//   POST /galerie/valider  { secret, article, jeton } { recu, signature }  ou { refus: "annule" | "inconnu" | "autre" | "plus_tard" | "fermee" } ou { attente: true }
//   POST /galerie/recu     { secret }                 { recu, signature }  tout ce que ce compte possède, vérifié
//
// « secret » : 64 signes tirés au hasard par le téléphone. On ne garde que son empreinte, qui sert de numéro de compte : ni nom, ni
// adresse, ni carte. Google s'occupe du paiement et n'en dit rien ici, sinon « payé », « en attente » ou « annulé ».
//
// Pour ouvrir la caisse, il faut le secret GOOGLE_COMPTE : la clé d'un compte de service qui a le droit de lire les commandes du jeu
// (voir docs/GALERIE.md). Sans lui, la Galerie se visite et rien ne se vend.

import { DurableObject } from "cloudflare:workers";
import ARTICLES from "./articles.json";

const JOUR = 86400e3; //           un article se revérifie chez Google une fois par jour (les essais n'attendent pas : ESSAI_DELAI)
const COMPTES = 5; //              un même achat suit son propriétaire sur cinq téléphones au plus
const A_REVOIR = 12; //            achats revérifiés chez Google à chaque reçu, au plus

const octets = (t) => new TextEncoder().encode(t);
const hexa = (b) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, "0")).join("");
const b64 = (b) => btoa(String.fromCharCode(...new Uint8Array(b)));
const b64url = (b) => b64(b).replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
const empreinte = async (t) => hexa(await crypto.subtle.digest("SHA-256", octets(t)));

export const ouverte = (env) => Boolean(env.GOOGLE_COMPTE) && env.GALERIE !== "non";

export async function galerie(request, env, url) {
	if (request.headers.get("Origin") !== null) return new Response("On vient ici depuis le jeu.", { status: 403 });
	const ip = request.headers.get("CF-Connecting-IP") ?? "ici";
	if (env.PORTE && !(await env.PORTE.limit({ key: `galerie ${ip}` })).success) return Response.json({ refus: "plus_tard" }, { status: 429 });
	const caisse = env.CAISSE.getByName("unique");
	if (url.pathname === "/galerie" && request.method === "GET") return Response.json({ ouverte: ouverte(env), cle: await caisse.cle_publique() });
	if (request.method !== "POST" || !["/galerie/valider", "/galerie/recu"].includes(url.pathname)) return new Response("Rien par ici.", { status: 404 });
	const texte = await request.text();
	let d = null;
	try {
		if (texte.length <= 4096) d = JSON.parse(texte);
	} catch {
		// ce n'est pas du JSON : refusé juste après
	}
	if (typeof d?.secret !== "string" || !/^[0-9a-f]{64}$/.test(d.secret)) return Response.json({ refus: "inconnu" }, { status: 400 });
	const compte = await empreinte(`compte|${d.secret}`);
	if (url.pathname === "/galerie/recu") return Response.json(await caisse.recu(compte));
	if (!ouverte(env)) return Response.json({ refus: "fermee" });
	if (typeof d.article !== "string" || !Object.hasOwn(ARTICLES, d.article) || typeof d.jeton !== "string" || !/^[\w.~-]{16,1500}$/.test(d.jeton)) return Response.json({ refus: "inconnu" }, { status: 400 });
	return Response.json(await caisse.valider(compte, d.article, d.jeton));
}

export class Caisse extends DurableObject {
	passe = null; //               le laissez-passer de Google, valable une heure : { jeton, fin }

	constructor(ctx, env) {
		super(ctx, env);
		// un achat ne s'écrit qu'une fois : son jeton est la clé de la table
		ctx.storage.sql.exec(`
			CREATE TABLE IF NOT EXISTS achats (id TEXT PRIMARY KEY, jeton TEXT NOT NULL, article TEXT NOT NULL, pieces INTEGER NOT NULL, commande TEXT NOT NULL,
				quand INTEGER NOT NULL, etat TEXT NOT NULL, verifie INTEGER NOT NULL, confirme INTEGER NOT NULL);
			CREATE TABLE IF NOT EXISTS liens (compte TEXT NOT NULL, id TEXT NOT NULL, quand INTEGER NOT NULL, PRIMARY KEY (compte, id));
		`);
	}

	lire(question, ...valeurs) {
		return this.ctx.storage.sql.exec(question, ...valeurs).toArray();
	}

	// --- la signature des reçus -------------------------------------------------------------------------------------------

	async cles() {
		if (this.paire) return this.paire;
		let j = await this.ctx.storage.get("cles");
		if (!j) {
			const p = await crypto.subtle.generateKey({ name: "RSASSA-PKCS1-v1_5", modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: "SHA-256" }, true, ["sign", "verify"]);
			const neuve = { privee: await crypto.subtle.exportKey("jwk", p.privateKey), publique: b64(await crypto.subtle.exportKey("spki", p.publicKey)) };
			// deux demandes en même temps, le tout premier jour : la première clé écrite reste la bonne
			j = await this.ctx.storage.transaction(async (t) => {
				const la = await t.get("cles");
				if (!la) await t.put("cles", neuve);
				return la ?? neuve;
			});
		}
		this.paire = { privee: await crypto.subtle.importKey("jwk", j.privee, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"]), publique: j.publique };
		return this.paire;
	}

	async cle_publique() {
		return `-----BEGIN PUBLIC KEY-----\n${(await this.cles()).publique.match(/.{1,64}/g).join("\n")}\n-----END PUBLIC KEY-----\n`;
	}

	// --- Google -----------------------------------------------------------------------------------------------------------

	async laissez_passer() {
		if (this.passe && this.passe.fin > Date.now() + 60e3) return this.passe.jeton;
		const s = JSON.parse(this.env.GOOGLE_COMPTE);
		const der = Uint8Array.from(atob(s.private_key.replace(/-----[^-]+-----|\s/g, "")), (c) => c.charCodeAt(0));
		const cle = await crypto.subtle.importKey("pkcs8", der, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"]);
		const t = Math.floor(Date.now() / 1000);
		const vers = this.api("https://oauth2.googleapis.com", "/token");
		const corps = `${b64url(octets(JSON.stringify({ alg: "RS256", typ: "JWT" })))}.${b64url(octets(JSON.stringify({ iss: s.client_email, scope: "https://www.googleapis.com/auth/androidpublisher", aud: "https://oauth2.googleapis.com/token", iat: t, exp: t + 3600 })))}`;
		const signe = b64url(await crypto.subtle.sign("RSASSA-PKCS1-v1_5", cle, octets(corps)));
		const r = await fetch(vers, { method: "POST", body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion: `${corps}.${signe}` }), signal: AbortSignal.timeout(12e3) });
		if (!r.ok) throw new Error(`google ${r.status}`);
		const d = await r.json();
		this.passe = { jeton: d.access_token, fin: Date.now() + (d.expires_in ?? 3600) * 1000 };
		return this.passe.jeton;
	}

	api(vrai, chemin) {
		// pendant les essais, un faux Google répond à la place du vrai. Le vrai serveur n'a jamais la variable ESSAI_GOOGLE
		return (this.env.ESSAI_GOOGLE ?? vrai) + chemin;
	}

	async google(article, jeton, quoi = "") {
		// { ok, d } ; « refus » : Google ne connaît pas ce reçu ; « panne » : on redemandera
		try {
			const r = await fetch(this.api("https://androidpublisher.googleapis.com", `/androidpublisher/v3/applications/${this.env.PAQUET}/purchases/products/${article}/tokens/${encodeURIComponent(jeton)}${quoi}`), {
				method: quoi ? "POST" : "GET", headers: { Authorization: `Bearer ${await this.laissez_passer()}` }, signal: AbortSignal.timeout(12e3),
			});
			if (r.status === 401) this.passe = null;
			if (r.ok) return { ok: true, d: quoi ? {} : await r.json() };
			return { ok: false, refus: r.status === 400 || r.status === 404 || r.status === 410, panne: !(r.status === 400 || r.status === 404 || r.status === 410) };
		} catch {
			return { ok: false, refus: false, panne: true };
		}
	}

	// --- les achats -------------------------------------------------------------------------------------------------------

	async valider(compte, article, jeton) {
		const id = (await empreinte(`jeton|${jeton}`)).slice(0, 40);
		const connu = this.lire("SELECT * FROM achats WHERE id = ?", id)[0];
		if (connu && connu.article !== article) return { refus: "inconnu" };
		const pieces = ARTICLES[article];
		if (connu && pieces > 0) {
			// un pack déjà donné : il l'est une fois pour toutes, et à un seul compte
			if (!this.lire("SELECT 1 FROM liens WHERE compte = ? AND id = ?", compte, id).length) return { refus: "autre" };
			return this.recu(compte);
		}
		const g = await this.google(article, jeton);
		if (g.panne) return { refus: "plus_tard" };
		if (g.refus) return { refus: "inconnu" };
		const etat = g.d.purchaseState ?? 0;
		if (etat === 2) return { attente: true };
		if (etat !== 0) {
			this.lire("UPDATE achats SET etat = 'annule', verifie = ? WHERE id = ?", Date.now(), id);
			return { refus: "annule" };
		}
		const a_qui = g.d.obfuscatedExternalAccountId ?? "";
		if (pieces > 0 && a_qui !== "" && a_qui !== compte) return { refus: "autre" };
		this.lire("INSERT OR IGNORE INTO achats VALUES (?, ?, ?, ?, ?, ?, 'paye', ?, 0)", id, jeton, article, pieces, String(g.d.orderId ?? "").slice(0, 60), Number(g.d.purchaseTimeMillis ?? Date.now()), Date.now());
		this.lire("UPDATE achats SET etat = 'paye', verifie = ? WHERE id = ?", Date.now(), id);
		// deux demandes du même pack au même instant : seul le premier compte écrit l'emporte
		if (pieces === 0 || !this.lire("SELECT 1 FROM liens WHERE id = ?", id).length) this.lire("INSERT OR REPLACE INTO liens VALUES (?, ?, ?)", compte, id, Date.now());
		this.lire("DELETE FROM liens WHERE id = ? AND compte NOT IN (SELECT compte FROM liens WHERE id = ? ORDER BY quand DESC LIMIT ?)", id, id, COMPTES);
		await this.confirmer(id);
		return this.recu(compte);
	}

	async confirmer(id) {
		// dire à Google que c'est livré : un pack se consomme (on pourra le racheter), un article s'acquitte (il reste à toi).
		// Sans cette réponse, Google rembourse au bout de trois jours : tant qu'elle n'est pas passée, on la redonne.
		const a = this.lire("SELECT * FROM achats WHERE id = ? AND confirme = 0 AND etat = 'paye'", id)[0];
		if (!a) return;
		const r = await this.google(a.article, a.jeton, a.pieces > 0 ? ":consume" : ":acknowledge");
		if (r.ok) this.lire("UPDATE achats SET confirme = 1 WHERE id = ?", id);
	}

	async recu(compte) {
		const mes = this.lire("SELECT achats.* FROM achats JOIN liens ON liens.id = achats.id WHERE liens.compte = ? ORDER BY achats.quand", compte);
		if (ouverte(this.env)) {
			for (const a of mes.filter((x) => x.etat === "paye" && x.confirme === 0).slice(0, A_REVOIR)) await this.confirmer(a.id);
			// un remboursement se voit ici : chaque article se revérifie une fois par jour
			for (const a of mes.filter((x) => x.pieces === 0 && x.verifie < Date.now() - Number(this.env.ESSAI_DELAI ?? JOUR)).slice(0, A_REVOIR)) {
				const g = await this.google(a.article, a.jeton);
				if (g.panne) break;
				a.etat = g.ok && (g.d.purchaseState ?? 0) === 0 ? "paye" : "annule";
				this.lire("UPDATE achats SET etat = ?, verifie = ? WHERE id = ?", a.etat, Date.now(), a.id);
			}
		}
		const recu = JSON.stringify({
			v: 1, compte, emis: Date.now(),
			articles: mes.filter((a) => a.pieces === 0).map((a) => [a.article, a.quand, a.commande, a.etat]),
			pieces: mes.filter((a) => a.pieces > 0).map((a) => [a.id, a.pieces, a.article, a.quand, a.commande]),
		});
		return { recu, signature: b64(await crypto.subtle.sign("RSASSA-PKCS1-v1_5", (await this.cles()).privee, octets(recu))) };
	}
}
