// Essaie le Concours des Îles sur un serveur tout neuf, sur cet ordinateur seulement.
//   node essai/expo.mjs            lance lui-même le serveur (wrangler dev)
//   node essai/expo.mjs --garder   le laisse allumé, vide, pour l'essai du jeu. S'arrête avec Ctrl+C
import { createHash, randomBytes } from "node:crypto";
import { spawn } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import os from "node:os";
import path from "node:path";

const PORT = 8799, BASE = `http://127.0.0.1:${PORT}`;
let ok = 0, ko = 0;
const dit = (quoi, vrai) => { vrai ? ok++ : ko++; if (!vrai) console.log("ECHEC", quoi); };
const attendre = (ms) => new Promise((r) => setTimeout(r, ms));
const range = mkdtempSync(path.join(os.tmpdir(), "expo-"));
async function lancer() {
	const p = spawn("npx", ["--no-install", "wrangler", "dev", "--port", String(PORT), "--var", "ESSAI:oui", "--persist-to", path.join(range, "etat")], { stdio: "ignore", detached: true, env: { ...process.env, WRANGLER_SEND_METRICS: "false" } });
	for (let k = 0; k < 120; k++) { try { if ((await fetch(BASE)).ok) return p; } catch {} await attendre(500); }
	throw new Error("le serveur ne démarre pas");
}
const eteindre = async (p) => { try { process.kill(-p.pid, "SIGTERM"); } catch {} await attendre(2500); };
const cle = () => randomBytes(32).toString("hex");
const numero = (c) => createHash("sha256").update(`expo|${c}`).digest("hex").slice(0, 24);
let n_ip = 0;
const demander = async (chemin, d, ip = `10.1.${n_ip >> 8}.${n_ip++ & 255}`) => {
	const r = await fetch(BASE + chemin, { ...(d === undefined ? {} : { method: "POST", body: typeof d === "string" ? d : JSON.stringify(d) }), headers: { "CF-Connecting-IP": ip } });
	const t = await r.text();
	try { return { code: r.status, ...JSON.parse(t) }; } catch { return { code: r.status, texte: t }; }
};
const ile = (n = 400) => randomBytes(n).toString("base64");
const inscrire = (c, nom, nom_ile, data = ile(), v = 17) => demander("/expo/inscrire", { cle: c, nom, ile: nom_ile, v, data });
const voir = (c, v = 17) => demander(`/expo?v=${v}${c ? `&moi=${numero(c)}` : ""}`);
const visiter = (c, v = 17, n) => demander("/expo/visiter", { cle: c, v, ...(n ? { numero: n } : {}) });
const voter = (c, n, coeurs) => demander("/expo/voter", { cle: c, numero: n, coeurs });

let p = await lancer();
if (process.argv.includes("--garder")) {
	console.log(`ALLUME ${BASE}`);
	await new Promise((r) => { process.on("SIGTERM", r); process.on("SIGINT", r); });
	await eteindre(p);
	rmSync(range, { recursive: true, force: true });
	process.exit(0);
}
try {
	const [A, B, C, D, E] = [cle(), cle(), cle(), cle(), cle()];
	let r = await voir();
	dit("au debut, personne", r.code === 200 && r.inscrits === 0 && r.podium.length === 0 && r.moi === null && r.dernier === null);
	dit("la semaine finit dimanche soir", r.fin > 0 && r.fin <= 7 * 86400);
	const jour = new Date(Date.now() + r.fin * 1000 + 5000);
	dit(`et la suivante commence un lundi (${jour.toISOString()})`, jour.getUTCDay() === 1 && jour.getUTCHours() === 0);
	dit("rien a visiter", (await visiter(A)).vide === true);

	const da = ile(3000);
	dit("on inscrit son ile", (await inscrire(A, "Mika", "Île Mimosa", da)).inscrit === true);
	r = await voir(A);
	dit("elle est inscrite", r.inscrits === 1 && r.moi?.[0] === "Mika" && r.moi[1] === "Île Mimosa" && r.moi[2] === 0 && r.a_voir === 0);
	dit("la cle ne sort jamais", !JSON.stringify(r).includes(A));
	dit("jamais sa propre ile", (await visiter(A)).vide === true);
	r = await visiter(B);
	dit("un autre la visite, telle qu'elle est", r.numero === numero(A) && r.nom === "Mika" && r.ile === "Île Mimosa" && r.data === da);
	dit("trop vite pour donner ses coeurs", (await voter(B, numero(A), 5)).refus === "trop_vite");
	dit("ni pour une ile que l'on n'a pas recue", (await voter(C, numero(A), 5)).refus === "pas_visitee");
	await attendre(12500);
	dit("apres un petit tour, on donne ses coeurs", (await voter(B, numero(A), 5)).vote === true);
	dit("une seule fois", (await voter(B, numero(A), 1)).refus === "pas_visitee" && (await visiter(B)).vide === true);
	r = await voir(A);
	dit("elle le voit", r.moi[2] === 1 && r.moi[3] === 5);
	dit("une autre version du jeu ne la recoit pas", (await visiter(C, 18)).vide === true && (await voir(C, 18)).a_voir === 0);
	dit("on met son ile a jour, les coeurs restent", (await inscrire(A, "Mika", "Île Mimosa", ile(500))).inscrit === true && (await voir(A)).moi[2] === 1);

	// la moins visitee d'abord
	await inscrire(B, "Zoé", "Île aux Lilas");
	await inscrire(C, "Tom", "La Cabane");
	r = await visiter(D);
	dit("on recoit d'abord celle que personne n'a vue", [numero(B), numero(C)].includes(r.numero));

	// ce qui n'est pas du jeu
	for (const [quoi, d] of [["sans cle", { nom: "Tom", ile: "Île", v: 17, data: ile() }], ["un nom de site", { cle: E, nom: "Tom", ile: "va sur site.com", v: 17, data: ile() }], ["un numero de telephone", { cle: E, nom: "0612345678", ile: "Île", v: 17, data: ile() }],
		["autre chose que des lettres", { cle: E, nom: "Tom", ile: "Île", v: 17, data: "<script>alert(1)</script>".repeat(4) }], ["presque rien", { cle: E, nom: "Tom", ile: "Île", v: 17, data: "abcd" }], ["du texte", "bonjour"]])
		dit(`refuse : ${quoi}`, ["inconnu", "nom"].includes((await demander("/expo/inscrire", d)).refus));
	dit("refuse une ile bien trop lourde", (await inscrire(E, "Tom", "Île", ile(200000))).refus === "trop_grande");
	for (const k of [0, 6, 2.5, "5", null]) dit(`refuse ${JSON.stringify(k)} coeurs`, (await voter(D, r.numero, k)).refus === "inconnu");

	// signaler
	for (const c of [cle(), cle()]) await demander("/expo/signaler", { cle: c, numero: numero(C) });
	dit("deux signalements ne suffisent pas", (await voir()).inscrits === 3);
	await demander("/expo/signaler", { cle: C, numero: numero(C) });
	dit("le sien ne compte pas", (await voir()).inscrits === 3);
	await demander("/expo/signaler", { cle: cle(), numero: numero(C) });
	r = await voir(C);
	dit("a trois, elle ne se montre plus", r.inscrits === 2 && r.moi[4] === 1);
	const vues = new Set();
	for (let k = 0; k < 8; k++) vues.add((await visiter(cle())).numero);
	dit("et personne ne la recoit", !vues.has(numero(C)) && vues.has(numero(B)));

	// d'autres visites, puis la semaine suivante
	const [F, G] = [cle(), cle()];
	const chez = {};
	for (const c of [F, G]) chez[c] = (await visiter(c)).numero;
	await attendre(12500);
	for (const c of [F, G]) dit("encore des coeurs", (await voter(c, chez[c], 2)).vote === true);
	await eteindre(p); p = await lancer();
	r = await voir(A);
	dit("apres un redemarrage, tout est la", r.moi[2] >= 1 && r.inscrits === 2);
	await demander("/expo/avance?jours=7");
	r = await voir(A);
	dit("lundi : la place est libre", r.inscrits === 0 && r.moi === null && r.faites === 0);
	dit(`le podium est la (${JSON.stringify(r.podium)})`, r.podium.length === 2 && r.podium[0][1] === 1 && r.podium[0][4] >= r.podium[1][4] && r.podium.every((x) => x[6] === 1));
	dit(`et chacun sait ou il finit (${JSON.stringify(r.dernier)})`, r.dernier?.[1] === 2 && [1, 2].includes(r.dernier[0]));
	const gagnante = r.podium[0][0];
	const g = await visiter(E, 17, gagnante);
	dit("l'ile gagnante se visite", g.numero === gagnante && g.podium === true && g.data.length > 40);
	dit("mais on ne la note plus", (await voter(E, gagnante, 5)).refus === "pas_visitee");
	await demander("/expo/avance?jours=21");
	r = await voir(A);
	dit("deux semaines sans personne : un podium vide", r.podium.length === 0 && r.dernier === null);

	// partir
	await inscrire(A, "Mika", "Île Mimosa");
	dit("on peut s'en aller", (await demander("/expo/oublier", { cle: A })).oublie === true && (await voir(A)).moi === null && (await voir()).inscrits === 0);

	// trop vite
	let trop = 0;
	for (let k = 0; k < 90; k++) if ((await demander("/expo", undefined, "10.6.0.1")).code === 429) trop++;
	dit(`une maison qui demande sans arret attend un peu (${trop})`, trop > 0);
} finally {
	await eteindre(p);
	rmSync(range, { recursive: true, force: true });
}
console.log(`EXPO reussis=${ok} echecs=${ko}`);
process.exit(ko ? 1 : 0);
