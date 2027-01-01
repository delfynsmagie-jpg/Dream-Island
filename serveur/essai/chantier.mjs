// Essaie le grand chantier de la ville sur un serveur tout neuf, sur cet ordinateur seulement.
//   node essai/chantier.mjs            lance lui-même le serveur (wrangler dev)
//   node essai/chantier.mjs --garder   le laisse allumé, vide, pour l'essai du jeu. S'arrête avec Ctrl+C
import { createHash, randomBytes } from "node:crypto";
import { spawn } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import os from "node:os";
import path from "node:path";

const PORT = 8801, BASE = `http://127.0.0.1:${PORT}`;
let ok = 0, ko = 0;
const dit = (quoi, vrai) => { vrai ? ok++ : ko++; if (!vrai) console.log("ECHEC", quoi); };
const attendre = (ms) => new Promise((r) => setTimeout(r, ms));
const range = mkdtempSync(path.join(os.tmpdir(), "chantier-"));
async function lancer() {
	const p = spawn("npx", ["--no-install", "wrangler", "dev", "--port", String(PORT), "--var", "ESSAI:oui", "--persist-to", path.join(range, "etat")], { stdio: "ignore", detached: true, env: { ...process.env, WRANGLER_SEND_METRICS: "false" } });
	for (let k = 0; k < 120; k++) { try { if ((await fetch(BASE)).ok) return p; } catch {} await attendre(500); }
	throw new Error("le serveur ne démarre pas");
}
const eteindre = async (p) => { try { process.kill(-p.pid, "SIGTERM"); } catch {} await attendre(2500); };
const cle = () => randomBytes(32).toString("hex");
const numero = (c) => createHash("sha256").update(`chantier|${c}`).digest("hex").slice(0, 24);
let n_ip = 0;
const demander = async (chemin, d, ip = `10.4.${n_ip >> 8}.${n_ip++ & 255}`) => {
	const r = await fetch(BASE + chemin, { ...(d === undefined ? {} : { method: "POST", body: typeof d === "string" ? d : JSON.stringify(d) }), headers: { "CF-Connecting-IP": ip } });
	const t = await r.text();
	try { return { code: r.status, ...JSON.parse(t) }; } catch { return { code: r.status, texte: t }; }
};
const jeton = () => randomBytes(8).toString("hex");
const donner = (c, nom, bois, pierre, j = jeton()) => demander("/chantier/donner", { cle: c, nom, bois, pierre, jeton: j });
const voir = (c) => c ? demander("/chantier/voir", { cle: c }) : demander("/chantier");
const avance = (h) => demander(`/chantier/avance?heures=${h}`);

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
	dit("la page d'accueil le dit", (await demander("/")).chantier === true);
	dit("un premier monument attend", r.code === 200 && r.n === 1 && r.quel === "tour" && r.etape === 0 && r.besoin[0] === 24 && r.besoin[1] === 20 && r.la[0] === 0 && r.noms.length === 0 && r.dernier === null && r.moi === null);
	r = await voir(A);
	dit("je peux apporter quarante et quarante", r.moi.donne === 0 && r.moi.reste[0] === 40 && r.moi.reste[1] === 40 && r.moi.prix.length === 0);

	// donner
	const j1 = jeton();
	r = await donner(A, "Mika", 10, 5, j1);
	dit("dix buches et cinq pierres", r.pris[0] === 10 && r.pris[1] === 5 && r.n === 1 && r.fini === false);
	r = await donner(A, "Mika", 10, 5, j1);
	dit("le meme envoi ne compte qu'une fois", r.pris[0] === 10 && (await voir(A)).la[0] === 10);
	r = await voir(B);
	dit("mon nom est sur la plaque", r.noms.length === 1 && r.noms[0][0] === numero(A) && r.noms[0][1] === "Mika" && r.noms[0][2] === 15 && r.aidants === 1 && r.moi.donne === 0);
	dit("la cle ne sort jamais", !JSON.stringify(r).includes(A) && !JSON.stringify(r).includes(B));
	r = await voir(A);
	dit("ce qu'il me reste aujourd'hui", r.moi.donne === 15 && r.moi.reste[0] === 30 && r.moi.reste[1] === 35 && r.moi.jetons.includes(j1));
	r = await donner(A, "Mika", 30, 0);
	dit("trop de bois pour cette etape : le reste m'est rendu", r.pris[0] === 14 && r.pris[1] === 0);
	r = await donner(A, "Mika", 5, 0);
	dit("il ne manque plus que des pierres", r.pris[0] === 0 && r.pris[1] === 0 && (await voir(A)).etape === 0);
	r = await donner(B, "Lili", 20, 20);
	dit("les pierres arrivent : etape finie, et le surplus sert a la suivante", r.pris[1] === 20 && r.pris[0] === 20 && (await voir()).etape === 1);
	r = await voir();
	dit("les murs", r.besoin[0] === 36 && r.besoin[1] === 26 && r.la[0] === 20 && r.la[1] === 5);

	// des valeurs impossibles
	for (const [b, q] of [[-1, 5], [41, 0], [0, 0], [1.5, 2], ["3", 1], [null, 1]]) dit(`refus : ${b}, ${q}`, (await donner(C, "Zoe", b, q)).code === 400);
	dit("sans cle, rien", (await demander("/chantier/donner", { cle: "abc", bois: 1, pierre: 1, jeton: jeton() })).code === 400 && (await demander("/chantier/voir", "pas du json")).code === 400 && (await demander("/chantier/rien", { cle: A })).code === 404);
	r = await donner(C, "va voir http://mechant.fr", 1, 1);
	dit("un nom qui ne convient pas ne s'ecrit pas, mais l'aide compte", r.pris[0] === 1 && (await voir()).noms.find((x) => x[0] === numero(C))[1] === "");

	// la limite du jour
	await donner(B, "Lili", 20, 20);
	r = await voir(B);
	dit("pas plus de quarante par jour", r.moi.reste[0] >= 0 && r.moi.reste[1] >= 0 && r.moi.donne <= 80);
	for (let k = 0; k < 4; k++) await donner(D, "Nono", 40, 40);
	r = await voir(D);
	dit(`on ne fait pas tout tout seul (${r.moi.donne})`, r.moi.donne <= 80);

	// finir le monument
	let fini = null;
	for (let k = 0; k < 40 && !fini; k++) { const c = cle(); r = await donner(c, `Ami ${k}`, 40, 40); if (r.fini) fini = [c, r.n]; }
	dit("le monument est fini", fini !== null && fini[1] === 1);
	r = await voir(A);
	dit("le suivant commence aussitot, plus gourmand : la ville a ete rapide", r.n === 2 && r.quel === "fontaine" && r.etape === 0 && r.besoin[0] === 36 && r.besoin[1] === 30 && r.dernier.n === 1 && r.dernier.quel === "tour" && r.dernier.noms.length > 3 && r.dernier.noms.length <= 12);
	dit("j'ai droit a la recompense", r.moi.prix.length === 1 && r.moi.prix[0] === 1);
	dit("une seule fois", (await demander("/chantier/touche", { cle: A, n: 1 })).fait === true && (await demander("/chantier/touche", { cle: A, n: 1 })).refus === "rien" && (await voir(A)).moi.prix.length === 0);
	dit("pas pour celui qui n'a rien apporte", (await demander("/chantier/touche", { cle: E, n: 1 })).refus === "rien" && (await demander("/chantier/touche", { cle: A, n: 2 })).refus === "rien");

	// les habitants aident
	const avant = (await voir()).la;
	await avance(24);
	r = await voir();
	dit(`les habitants apportent leur part (${avant} puis ${r.la})`, r.la[0] > avant[0] && r.la[1] > avant[1] && r.n === 2);
	r = await voir(D);
	dit("le lendemain, on peut recommencer", r.moi.reste[0] === 40 && r.moi.reste[1] === 40);
	await avance(24 * 30);
	r = await voir();
	dit(`un mois sans personne : quatre jours d'habitants, pas plus (${r.etape}, ${r.la})`, r.n === 2 && r.etape <= 3);

	// signaler, oublier
	for (const x of [B, C, D]) await demander("/chantier/signaler", { cle: x, numero: numero(A) });
	r = await voir();
	dit("trois signalements : le nom n'est plus montre", r.dernier.noms.filter((x) => x[0] === numero(A)).every((x) => x[1] === ""));
	await demander("/chantier/oublier", { cle: B });
	r = await voir(B);
	dit("oublie pour de bon", !r.dernier.noms.some((x) => x[0] === numero(B)) && r.moi.donne === 0);

	// il se souvient
	const la = JSON.stringify([(await voir()).n, (await voir()).la]);
	await eteindre(p);
	p = await lancer();
	r = await voir();
	dit("eteint puis rallume, tout est la", JSON.stringify([r.n, r.la]) === la);
} catch (e) {
	dit(`pas d'erreur (${e.stack ?? e})`, false);
}
await eteindre(p);
rmSync(range, { recursive: true, force: true });
console.log(`CHANTIER reussis=${ok} echecs=${ko}`);
process.exit(ko ? 1 : 0);
