// Essaie la caisse de la Galerie avec un faux Google, qui répond comme le vrai et vérifie la signature qu'on lui montre.
//   node essai/galerie.mjs            lance lui-même le serveur (wrangler dev), sur cet ordinateur seulement
//   node essai/galerie.mjs --garder   le laisse allumé, pour l'essai du jeu (tests/caisse.tscn). S'arrête avec Ctrl+C
import { createPublicKey, createVerify, generateKeyPairSync, randomBytes } from "node:crypto";
import { spawn } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";

const PORT = 8799, FAUX = 9911, BASE = `http://127.0.0.1:${PORT}`;
let ok = 0, ko = 0;
const dit = (quoi, vrai) => { vrai ? ok++ : ko++; if (!vrai) console.log("ECHEC", quoi); };
const attendre = (ms) => new Promise((r) => setTimeout(r, ms));

// --- le faux Google -----------------------------------------------------------------------------------------------------------
const paire = generateKeyPairSync("rsa", { modulusLength: 2048 });
const ACHATS = new Map(); //    article/jeton -> { purchaseState, … }
const vu = { passes: 0, lus: 0, acquittes: [], consommes: [], mauvais: 0 };
let panne = false;
const google = http.createServer((q, r) => {
	let corps = "";
	q.on("data", (b) => (corps += b));
	q.on("end", () => {
		const rend = (code, d) => { r.writeHead(code, { "Content-Type": "application/json" }); r.end(JSON.stringify(d)); };
		if (q.url === "/essai/achat") { // le faux magasin du jeu inscrit ici ce que l'on vient de payer, d'annuler ou de rembourser
			const d = JSON.parse(corps);
			const cle_achat = `${d.article}/${d.jeton}`;
			if (d.panne !== undefined) panne = d.panne;
			else if (d.etat === "?") return rend(200, ACHATS.get(cle_achat) ?? {});
			else if (ACHATS.has(cle_achat)) ACHATS.get(cle_achat).purchaseState = d.etat;
			else achat(d.article, d.jeton, { purchaseState: d.etat, obfuscatedExternalAccountId: d.compte });
			return rend(200, {});
		}
		if (panne) return rend(503, {});
		if (q.url === "/token") {
			const [a, b, c] = new URLSearchParams(corps).get("assertion").split(".");
			const juste = createVerify("RSA-SHA256").update(`${a}.${b}`).verify(paire.publicKey, Buffer.from(c, "base64url"));
			const d = JSON.parse(Buffer.from(b, "base64url"));
			if (!juste || d.iss !== "caisse@essai" || !d.scope.endsWith("androidpublisher")) { vu.mauvais++; return rend(400, {}); }
			vu.passes++;
			return rend(200, { access_token: "passe-valide", expires_in: 3600 });
		}
		if (q.headers.authorization !== "Bearer passe-valide") { vu.mauvais++; return rend(401, {}); }
		const m = /^\/androidpublisher\/v3\/applications\/com\.delfynsmagie\.ile\/purchases\/products\/([a-z0-9_]+)\/tokens\/([^:]+)(:acknowledge|:consume)?$/.exec(q.url);
		const a = m && ACHATS.get(`${m[1]}/${decodeURIComponent(m[2])}`);
		if (!a) return rend(404, {});
		if (m[3] === ":acknowledge") { a.acknowledgementState = 1; vu.acquittes.push(m[2]); return rend(200, {}); }
		if (m[3] === ":consume") { a.consumptionState = 1; vu.consommes.push(m[2]); return rend(200, {}); }
		vu.lus++;
		rend(200, a);
	});
});
await new Promise((r) => google.listen(FAUX, "127.0.0.1", r));

// --- le serveur, comme chez Cloudflare --------------------------------------------------------------------------------------------
const compte_google = JSON.stringify({ client_email: "caisse@essai", private_key: paire.privateKey.export({ type: "pkcs8", format: "pem" }) });
const range = mkdtempSync(path.join(os.tmpdir(), "galerie-"));
async function lancer(ferme = false) {
	const secrets = path.join(range, "secrets.env");
	writeFileSync(secrets, `ESSAI_GOOGLE="http://127.0.0.1:${FAUX}"\n${process.argv.includes("--garder") ? "ESSAI_DELAI=\"0\"\n" : ""}${ferme ? "" : `GOOGLE_COMPTE='${compte_google}'\n`}`, { mode: 0o600 });
	const p = spawn("npx", ["--no-install", "wrangler", "dev", "--port", String(PORT), "--persist-to", path.join(range, "etat"), "--env-file", secrets], { stdio: "ignore", detached: true, env: { ...process.env, WRANGLER_SEND_METRICS: "false" } });
	for (let k = 0; k < 120; k++) { try { if ((await fetch(BASE)).ok) return p; } catch {} await attendre(500); }
	throw new Error("le serveur ne démarre pas");
}
const eteindre = async (p) => { try { process.kill(-p.pid, "SIGTERM"); } catch {} await attendre(2500); };
const poste = async (chemin, d, entetes = {}) => { const r = await fetch(BASE + chemin, { method: "POST", body: typeof d === "string" ? d : JSON.stringify(d), headers: entetes }); const t = await r.text(); try { return { code: r.status, ...JSON.parse(t) }; } catch { return { code: r.status, texte: t }; } };
const secret = () => randomBytes(32).toString("hex");
const jeton = (n) => `${n}.AO-J1O${randomBytes(40).toString("hex")}`;
const achat = (article, j, plus = {}) => ACHATS.set(`${article}/${j}`, { purchaseState: 0, consumptionState: 0, acknowledgementState: 0, orderId: `GPA.${randomBytes(4).readUInt32BE()}`, purchaseTimeMillis: String(Date.now()), ...plus });
const { createHash } = await import("node:crypto");
const numero = (s) => createHash("sha256").update(`compte|${s}`).digest("hex");

let p = await lancer();
if (process.argv.includes("--garder")) {
	console.log(`ALLUME ${BASE} faux=http://127.0.0.1:${FAUX}`);
	await new Promise((r) => { process.on("SIGTERM", r); process.on("SIGINT", r); });
	await eteindre(p);
	rmSync(range, { recursive: true, force: true });
	process.exit(0);
}
try {
	const etat = await (await fetch(`${BASE}/galerie`)).json();
	dit("la caisse est ouverte et montre sa cle", etat.ouverte === true && etat.cle.startsWith("-----BEGIN PUBLIC KEY-----"));
	const cle = createPublicKey(etat.cle);
	const lit = (x) => (x.recu && createVerify("RSA-SHA256").update(x.recu).verify(cle, Buffer.from(x.signature, "base64")) ? JSON.parse(x.recu) : null);
	const A = secret(), B = secret();

	let r = lit(await poste("/galerie/recu", { secret: A }));
	dit("un compte neuf : un recu signe, et vide", r?.articles.length === 0 && r.pieces.length === 0 && r.compte === numero(A));

	// un article
	const j1 = jeton("a1"); achat("licorne", j1, { obfuscatedExternalAccountId: numero(A) });
	r = lit(await poste("/galerie/valider", { secret: A, article: "licorne", jeton: j1 }));
	dit("un article paye est donne", r?.articles.length === 1 && r.articles[0][0] === "licorne" && r.articles[0][3] === "paye");
	dit("et Google sait qu'il est livre", vu.acquittes.length === 1 && vu.consommes.length === 0);
	r = lit(await poste("/galerie/valider", { secret: A, article: "licorne", jeton: j1 }));
	dit("le meme recu montre deux fois ne donne qu'un article", r?.articles.length === 1 && vu.acquittes.length === 1);

	// un pack
	const j2 = jeton("p1"); achat("pieces_5", j2, { obfuscatedExternalAccountId: numero(A) });
	const rs = await Promise.all([0, 1, 2, 3].map(() => poste("/galerie/valider", { secret: A, article: "pieces_5", jeton: j2 })));
	r = lit(rs[3]);
	dit("quatre demandes du meme pack en meme temps : un seul", rs.every((x) => x.recu) && r.pieces.length === 1 && r.pieces[0][1] === 5500);
	dit("et il est consomme une fois", new Set(vu.consommes).size === 1);
	dit("quelqu'un d'autre ne peut pas le prendre", (await poste("/galerie/valider", { secret: B, article: "pieces_5", jeton: j2 })).refus === "autre");
	const j3 = jeton("p2"); achat("pieces_100", j3, { obfuscatedExternalAccountId: numero(A) });
	dit("meme avant que son proprietaire ne le montre", (await poste("/galerie/valider", { secret: B, article: "pieces_100", jeton: j3 })).refus === "autre");
	dit("un petit pack ne se fait pas passer pour un grand", (await poste("/galerie/valider", { secret: A, article: "pieces_100", jeton: j2 })).refus === "inconnu");

	// ce que Google refuse
	dit("un faux recu est refuse", (await poste("/galerie/valider", { secret: A, article: "phenix", jeton: jeton("faux") })).refus === "inconnu");
	const j4 = jeton("att"); achat("phenix", j4, { purchaseState: 2 });
	dit("un paiement en attente attend", (await poste("/galerie/valider", { secret: A, article: "phenix", jeton: j4 })).attente === true);
	r = lit(await poste("/galerie/recu", { secret: A }));
	dit("et ne donne rien", !r.articles.some((x) => x[0] === "phenix"));
	ACHATS.get(`phenix/${j4}`).purchaseState = 0;
	r = lit(await poste("/galerie/valider", { secret: A, article: "phenix", jeton: j4 }));
	dit("paye pour de bon : il arrive", r?.articles.some((x) => x[0] === "phenix"));
	const j5 = jeton("ann"); achat("tenue_galaxie", j5, { purchaseState: 1 });
	dit("un achat annule n'est pas donne", (await poste("/galerie/valider", { secret: A, article: "tenue_galaxie", jeton: j5 })).refus === "annule");
	ACHATS.get(`phenix/${j4}`).purchaseState = 1;
	dit("rembourse, puis remontre : retire", (await poste("/galerie/valider", { secret: A, article: "phenix", jeton: j4 })).refus === "annule");
	r = lit(await poste("/galerie/recu", { secret: A }));
	dit("il reste dans l'historique, marque annule", r.articles.some((x) => x[0] === "phenix" && x[3] === "annule"));

	// retrouver ses achats sur un nouveau telephone
	r = lit(await poste("/galerie/valider", { secret: B, article: "licorne", jeton: j1 }));
	dit("nouveau telephone, meme compte Google : l'article revient", r?.articles.length === 1 && r.articles[0][0] === "licorne");
	r = lit(await poste("/galerie/recu", { secret: A }));
	dit("sans disparaitre de l'ancien", r.articles.some((x) => x[0] === "licorne" && x[3] === "paye"));
	for (let k = 0; k < 6; k++) await poste("/galerie/valider", { secret: secret(), article: "licorne", jeton: j1 });
	r = lit(await poste("/galerie/recu", { secret: A }));
	dit("cinq telephones au plus : le plus ancien le perd", !r.articles.some((x) => x[0] === "licorne"));

	// les demandes mal tournees
	dit("pas de secret, pas de recu", (await poste("/galerie/recu", { secret: "abc" })).code === 400);
	dit("du charabia est refuse", (await poste("/galerie/valider", "{{{")).code === 400);
	dit("un message enorme aussi", (await poste("/galerie/valider", JSON.stringify({ secret: A, article: "licorne", jeton: "a".repeat(9000) }))).code === 400);
	dit("un article qui n'existe pas", (await poste("/galerie/valider", { secret: A, article: "licorne_gratuite", jeton: jeton("x") })).code === 400);
	dit("ni un mot cache de JavaScript", (await poste("/galerie/valider", { secret: A, article: "constructor", jeton: jeton("x") })).code === 400);
	dit("un site web n'entre pas", (await poste("/galerie/recu", { secret: A }, { Origin: "https://ailleurs.example" })).code === 403);
	dit("autre chose : rien par ici", (await fetch(`${BASE}/galerie/tout`)).status === 404);

	// Google en panne : rien n'est perdu
	const j6 = jeton("pan"); achat("herisson", j6);
	panne = true;
	dit("Google en panne : plus tard", (await poste("/galerie/valider", { secret: A, article: "herisson", jeton: j6 })).refus === "plus_tard");
	r = lit(await poste("/galerie/recu", { secret: A }));
	dit("ce que l'on a deja reste la", r?.pieces.length === 1);
	panne = false;
	r = lit(await poste("/galerie/valider", { secret: A, article: "herisson", jeton: j6 }));
	dit("Google revient : l'article arrive", r?.articles.some((x) => x[0] === "herisson"));

	// il s'eteint et se rallume : rien ne s'oublie, et la cle ne change pas
	await eteindre(p); p = await lancer();
	const encore = await (await fetch(`${BASE}/galerie`)).json();
	r = lit(await poste("/galerie/recu", { secret: A }));
	dit("apres un redemarrage : meme cle, memes achats", encore.cle === etat.cle && r?.pieces.length === 1 && r.articles.some((x) => x[0] === "herisson"));
	dit("Google n'a jamais recu une mauvaise signature", vu.mauvais === 0 && vu.passes >= 1);

	// sans la cle du proprietaire : la caisse est fermee, mais on garde ce que l'on a
	await eteindre(p); p = await lancer(true);
	dit("sans compte de service, la caisse est fermee", (await (await fetch(`${BASE}/galerie`)).json()).ouverte === false);
	dit("et rien ne se vend", (await poste("/galerie/valider", { secret: A, article: "licorne", jeton: j1 })).refus === "fermee");
	r = lit(await poste("/galerie/recu", { secret: A }));
	dit("mais les achats d'avant sont toujours la", r?.pieces.length === 1);
} finally {
	await eteindre(p);
	google.close();
	rmSync(range, { recursive: true, force: true });
}
console.log(`GALERIE reussis=${ok} echecs=${ko}`);
process.exit(ko ? 1 : 0);
