// Essaie le marché des joueurs sur un serveur tout neuf, sur cet ordinateur seulement.
//   node essai/marche.mjs            lance lui-même le serveur (wrangler dev)
//   node essai/marche.mjs --garder   le laisse allumé, vide, pour l'essai du jeu. S'arrête avec Ctrl+C
import { createHash, randomBytes } from "node:crypto";
import { spawn } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import os from "node:os";
import path from "node:path";

const PORT = 8799, BASE = `http://127.0.0.1:${PORT}`;
let ok = 0, ko = 0;
const dit = (quoi, vrai) => { vrai ? ok++ : ko++; if (!vrai) console.log("ECHEC", quoi); };
const attendre = (ms) => new Promise((r) => setTimeout(r, ms));
const range = mkdtempSync(path.join(os.tmpdir(), "marche-"));
async function lancer() {
	const p = spawn("npx", ["--no-install", "wrangler", "dev", "--port", String(PORT), "--var", "ESSAI:oui", "--persist-to", path.join(range, "etat")], { stdio: "ignore", detached: true, env: { ...process.env, WRANGLER_SEND_METRICS: "false" } });
	for (let k = 0; k < 120; k++) { try { if ((await fetch(BASE)).ok) return p; } catch {} await attendre(500); }
	throw new Error("le serveur ne démarre pas");
}
const eteindre = async (p) => { try { process.kill(-p.pid, "SIGTERM"); } catch {} await attendre(2500); };
const cle = () => randomBytes(32).toString("hex");
const numero = (c) => createHash("sha256").update(`marche|${c}`).digest("hex").slice(0, 24);
let n_ip = 0;
const demander = async (chemin, d, ip = `10.3.${n_ip >> 8}.${n_ip++ & 255}`) => {
	const r = await fetch(BASE + chemin, { ...(d === undefined ? {} : { method: "POST", body: typeof d === "string" ? d : JSON.stringify(d) }), headers: { "CF-Connecting-IP": ip } });
	const t = await r.text();
	try { return { code: r.status, ...JSON.parse(t) }; } catch { return { code: r.status, texte: t }; }
};
const jeton = () => randomBytes(8).toString("hex");
const poser = (c, nom, objet, n, prix, j = jeton()) => demander("/marche/poser", { cle: c, nom, objet, n, prix, jeton: j });
const voir = (c) => c ? demander("/marche/voir", { cle: c }) : demander("/marche");
const acheter = (c, nom, lot, n, prix) => demander("/marche/acheter", { cle: c, nom, lot, n, prix });
const avance = (h) => demander(`/marche/avance?heures=${h}`);

let p = await lancer();
if (process.argv.includes("--garder")) {
	console.log(`ALLUME ${BASE}`);
	await new Promise((r) => { process.on("SIGTERM", r); process.on("SIGINT", r); });
	await eteindre(p);
	rmSync(range, { recursive: true, force: true });
	process.exit(0);
}
try {
	const [A, B, C, D] = [cle(), cle(), cle(), cle()];
	let r = await voir();
	dit("au debut, aucun etal", r.code === 200 && r.etals.length === 0 && r.moi === null);
	r = await voir(A);
	dit("rien a moi non plus", r.moi.lots.length === 0 && r.moi.colis.length === 0 && r.moi.poses === 24 && r.moi.achats === 40);

	// poser
	const j1 = jeton();
	r = await poser(A, "Mika", "tomate", 5, 40, j1);
	const lot = r.pose;
	dit("on pose cinq tomates", Number.isInteger(lot));
	dit("la reponse s'etait perdue : le meme envoi ne compte qu'une fois", (await poser(A, "Mika", "tomate", 5, 40, j1)).pose === lot && (await voir(A)).moi.lots.length === 1);
	r = await voir(A);
	dit("elles sont sur mon etal, pas dans la liste des autres", r.moi.lots[0][0] === lot && r.moi.lots[0][1] === "tomate" && r.moi.lots[0][2] === 5 && r.moi.lots[0][3] === 40 && r.etals.length === 0 && r.moi.jetons.includes(j1) && r.moi.poses === 23);
	r = await voir(B);
	dit("un autre les voit", r.etals.length === 1 && r.etals[0][0] === numero(A) && r.etals[0][1] === "Mika" && r.etals[0][2][0][0] === lot);
	dit("la cle ne sort jamais", !JSON.stringify(r).includes(A) && !JSON.stringify(r).includes(B));
	r = await demander(`/marche?moi=${numero(A)}`);
	dit("avec son seul numero, on ne voit rien de ses affaires", r.moi === null && r.etals.length === 1);
	for (const [quoi, d, mot] of [["trop cher", ["Mika", "tomate", 1, 57], "prix"], ["trop peu", ["Mika", "tomate", 1, 27], "prix"], ["une chose qui ne se vend pas ici", ["Mika", "hache_or", 1, 400], "inconnu"],
		["un objet invente", ["Mika", "__proto__", 1, 10], "inconnu"], ["trop a la fois", ["Mika", "tomate", 21, 40], "inconnu"], ["moins que rien", ["Mika", "tomate", 0, 40], "inconnu"], ["un prix a virgule", ["Mika", "tomate", 1, 30.5], "prix"],
		["un nom qui ne va pas", ["http://x", "tomate", 1, 40], "nom"], ["un nom vide", ["", "tomate", 1, 40], "nom"]]) dit(`refuse : ${quoi}`, (await poser(C, ...d)).refus === mot);
	dit("refuse : un envoi sans jeton", (await demander("/marche/poser", { cle: C, nom: "Tom", objet: "tomate", n: 1, prix: 40 })).refus === "inconnu");
	dit("refuse : une cle qui n'en est pas une", (await demander("/marche/poser", { cle: "abc", nom: "Tom", objet: "tomate", n: 1, prix: 40, jeton: jeton() })).refus === "inconnu");
	dit("refuse : ce qui n'est pas du JSON", (await demander("/marche/poser", "coucou")).refus === "inconnu");

	// acheter
	dit("pas son propre lot", (await acheter(A, "Mika", lot, 1, 40)).refus === "a_toi");
	dit("pas a un autre prix que celui affiche", (await acheter(B, "Zoé", lot, 1, 28)).refus === "prix");
	dit("pas plus qu'il n'y en a", (await acheter(B, "Zoé", lot, 6, 40)).refus === "parti");
	dit("deux tomates achetees", (await acheter(B, "Zoé", lot, 2, 40)).fait === true);
	r = await voir(B);
	dit("le colis de l'acheteur : deux tomates a 40", r.moi.colis.length === 1 && r.moi.colis[0].slice(1).join() === "achat,tomate,2,40,Mika" && r.etals[0][2][0][2] === 3 && r.moi.achats === 38);
	r = await voir(A);
	dit("celui du vendeur : ce qu'elles rapportent", r.moi.colis.length === 1 && r.moi.colis[0].slice(1).join() === "vente,tomate,2,40,Zoé" && r.moi.lots[0][2] === 3);
	const c1 = r.moi.colis[0][0];
	dit("un colis reste tant qu'on n'a pas dit l'avoir recu", (await voir(A)).moi.colis.length === 1);
	dit("personne d'autre ne peut l'effacer", (await demander("/marche/recu", { cle: B, colis: [c1] })).recu === true && (await voir(A)).moi.colis.length === 1);
	dit("recu", (await demander("/marche/recu", { cle: A, colis: [c1] })).recu === true && (await voir(A)).moi.colis.length === 0);
	// vingt acheteurs en meme temps sur trois tomates : trois seulement les ont
	const tous = await Promise.all(Array.from({ length: 20 }, () => acheter(cle(), "Lou", lot, 1, 40)));
	dit("vingt acheteurs d'un coup, trois tomates : trois ventes", tous.filter((x) => x.fait).length === 3 && tous.filter((x) => x.refus === "parti").length === 17);
	r = await voir(A);
	dit("et trois ventes chez le vendeur, l'etal est vide", r.moi.colis.length === 3 && r.moi.lots.length === 0);
	dit("un lot parti ne s'achete plus", (await acheter(B, "Zoé", lot, 1, 40)).refus === "parti");

	// retirer
	r = await poser(B, "Zoé", "courge", 3, 120);
	dit("personne ne retire le lot d'un autre", (await demander("/marche/retirer", { cle: A, lot: r.pose })).refus === "parti");
	dit("on retire le sien", (await demander("/marche/retirer", { cle: B, lot: r.pose })).fait === true);
	r = await voir(B);
	dit("il revient par un colis", r.moi.lots.length === 0 && r.moi.colis.at(-1).slice(1).join() === "retour,courge,3,0,");

	// les limites
	for (let k = 0; k < 6; k++) await poser(C, "Tom", "pomme", 2, 20 + k);
	dit("six lots, pas davantage", (await voir(C)).moi.lots.length === 6 && (await poser(C, "Tom", "pomme", 1, 20)).refus === "plein");
	for (let k = 0; k < 20; k++) { const l = (await voir(C)).moi.lots[0][0]; await demander("/marche/retirer", { cle: C, lot: l }); await poser(C, "Tom", "pomme", 1, 20); }
	dit("vingt-quatre lots poses dans la journee, pas davantage", (await voir(C)).moi.poses === 0 && (await poser(C, "Tom", "pomme", 1, 20)).refus === "assez");

	// le temps passe
	for (const c of [A, B, C]) await demander("/marche/oublier", { cle: c });
	await poser(A, "Mika", "carotte", 4, 30);
	await poser(A, "Mika", "carotte", 4, 48);
	await avance(13);
	r = await voir(A);
	dit("apres une demi-journee, les habitants ont achete le lot raisonnable, pas l'autre", r.moi.lots.length === 1 && r.moi.lots[0][3] === 48 && r.moi.colis.length === 1 && r.moi.colis[0].slice(1).join() === "vente,carotte,4,30,");
	await avance(24 * 5 + 2);
	r = await voir(A);
	dit("apres cinq jours, l'autre revient", r.moi.lots.length === 0 && r.moi.colis.at(-1).slice(1).join() === "retour,carotte,4,0,");

	// un nom qui ne va pas
	await poser(D, "Zut", "poire", 1, 25);
	for (let k = 0; k < 2; k++) await demander("/marche/signaler", { cle: cle(), numero: numero(D) });
	dit("deux signalements : le nom est encore la", (await voir()).etals[0][1] === "Zut");
	await demander("/marche/signaler", { cle: cle(), numero: numero(D) });
	dit("trois signalements : il n'est plus montre, l'etal reste", (await voir()).etals[0][1] === "" && (await voir()).etals.length === 1);
	dit("tout s'efface quand on le demande", (await demander("/marche/oublier", { cle: D })).oublie === true && (await voir()).etals.length === 0);

	// trente etals : on en montre vingt-quatre, les derniers servis d'abord
	const foule = Array.from({ length: 30 }, () => cle());
	for (const c of foule) await poser(c, "Ana", "radis", 1, 12);
	r = await voir();
	dit("vingt-quatre etals a la fois, le plus recent en tete", r.etals.length === 24 && r.etals[0][0] === numero(foule.at(-1)));
	// trop de demandes de la meme maison
	let trop = 0;
	for (let k = 0; k < 90; k++) if ((await demander("/marche", undefined, "10.7.0.1")).code === 429) trop++;
	dit("quatre-vingt-dix demandes d'un coup : les dernieres attendent", trop > 0);
	dit("une page inconnue", (await demander("/marche/donner", { cle: A })).refus === "inconnu");
	const ailleurs = await fetch(BASE + "/marche", { headers: { Origin: "https://ailleurs.example" } });
	dit("un autre site n'entre pas", ailleurs.status === 403);
} finally {
	await eteindre(p);
	rmSync(range, { recursive: true, force: true });
}
console.log(`MARCHE reussis=${ok} echecs=${ko}`);
process.exit(ko ? 1 : 0);
