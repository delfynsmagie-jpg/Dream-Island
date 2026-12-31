// Essaie le classement mondial sur un serveur tout neuf, sur cet ordinateur seulement.
//   node essai/classement.mjs            lance lui-même le serveur (wrangler dev)
//   node essai/classement.mjs --garder   le laisse allumé avec douze joueurs inventés, pour l'essai du jeu. S'arrête avec Ctrl+C
import { createHash, randomBytes } from "node:crypto";
import { spawn } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import os from "node:os";
import path from "node:path";

const PORT = 8798, BASE = `http://127.0.0.1:${PORT}`;
const REGLES = JSON.parse(readFileSync(new URL("../src/avancement.json", import.meta.url)));
let ok = 0, ko = 0;
const dit = (quoi, vrai) => { vrai ? ok++ : ko++; if (!vrai) console.log("ECHEC", quoi); };
const attendre = (ms) => new Promise((r) => setTimeout(r, ms));
const range = mkdtempSync(path.join(os.tmpdir(), "classement-"));
async function lancer() {
	const p = spawn("npx", ["--no-install", "wrangler", "dev", "--port", String(PORT), "--persist-to", path.join(range, "etat")], { stdio: "ignore", detached: true, env: { ...process.env, WRANGLER_SEND_METRICS: "false" } });
	for (let k = 0; k < 120; k++) { try { if ((await fetch(BASE)).ok) return p; } catch {} await attendre(500); }
	throw new Error("le serveur ne démarre pas");
}
const eteindre = async (p) => { try { process.kill(-p.pid, "SIGTERM"); } catch {} await attendre(2500); };
const cle = () => randomBytes(32).toString("hex");
const numero = (c) => createHash("sha256").update(`classement|${c}`).digest("hex").slice(0, 24);
// chaque téléphone a son adresse : la limite par minute ne gêne pas l'essai, et on l'essaie à part
const demander = async (chemin, d, ip = "10.0.0.1") => {
	const r = await fetch(BASE + chemin, { ...(d === undefined ? {} : { method: "POST", body: typeof d === "string" ? d : JSON.stringify(d) }), headers: { "CF-Connecting-IP": ip } });
	const t = await r.text();
	try { return { code: r.status, ...JSON.parse(t) }; } catch { return { code: r.status, texte: t }; }
};
let n_ip = 0;
const note = (c, nom, eclats, comptes = {}, sorte = "solo") => demander("/classement", { cle: c, sorte, nom, eclats, comptes }, `10.1.${n_ip >> 8}.${n_ip++ & 255}`);
const voir = (sorte = "solo", moi = "") => demander(`/classement?sorte=${sorte}${moi ? `&moi=${moi}` : ""}`, undefined, `10.2.0.${n_ip++ & 255}`);
const seuil = (niveau) => { const n = Math.max(niveau - 1, 0); return 40 * n + 16 * n * (n - 1) + Math.floor((n * (n - 1) * (2 * n - 1)) / 12); };

const NOMS = ["Mika", "Zoé", "Tom", "Lina", "Sacha", "Noé", "Jade", "Malo", "Inès", "Hugo", "Élise", "Sam"];
let p = await lancer();
if (process.argv.includes("--garder")) {
	for (const [k, nom] of NOMS.entries()) await note(cle(), nom, seuil(4 + k * 3), Object.fromEntries(REGLES.sortes.map((s) => [s.id, Math.floor((s.max * (k + 1)) / 16)])));
	console.log(`ALLUME ${BASE}`);
	await new Promise((r) => { process.on("SIGTERM", r); process.on("SIGINT", r); });
	await eteindre(p);
	rmSync(range, { recursive: true, force: true });
	process.exit(0);
}
try {
	let r = await voir();
	dit("au debut, personne", r.code === 200 && r.joueurs === 0 && r.tete.length === 0 && r.moi === null);

	const A = cle(), B = cle(), C = cle();
	r = await note(A, "Mika", seuil(9) + 5, { quetes: 10, chapitres: 2 });
	const quete = REGLES.sortes.find((s) => s.id === "quetes"), chapitre = REGLES.sortes.find((s) => s.id === "chapitres");
	const attendu = 8 * REGLES.niveau + Math.floor((5 * REGLES.niveau) / (seuil(10) - seuil(9))) + 10 * quete.pts + 2 * chapitre.pts;
	dit(`le serveur compte lui-meme : ${attendu} points, niveau 9 (${JSON.stringify(r.moi)})`, r.moi?.[1] === 1 && r.moi[2] === "Mika" && r.moi[3] === 9 && r.moi[5] === attendu);
	dit("le numero est l'empreinte de la cle, jamais la cle", r.moi[0] === numero(A) && !JSON.stringify(r).includes(A));
	r = await note(B, "Zoé", seuil(5) + 60, { quetes: 3 });
	dit("moins de points, deuxieme", r.moi[1] === 2 && r.tete.map((x) => x[2]).join() === "Mika,Zoé" && r.joueurs === 2);
	r = await note(B, "Zoé", seuil(5) + 60, { quetes: 60, chapitres: 6, succes: 20 });
	dit("elle avance : elle passe devant", r.moi[1] === 1 && r.tete[0][2] === "Zoé");
	r = await note(C, "Tom", seuil(5) + 60, { quetes: 60, chapitres: 6, succes: 20 });
	dit("a egalite, la premiere arrivee reste devant", r.moi[1] === 2 && r.moi[5] === r.tete[0][5]);

	// tricher
	const D = cle();
	const tout = Object.fromEntries(REGLES.sortes.map((s) => [s.id, 1e9]));
	r = await note(D, "Lina", 1e12, tout);
	const plein = REGLES.sortes.reduce((a, s) => a + s.max * s.pts, 0);
	dit(`rien ne depasse ce que le jeu contient (${JSON.stringify(r.moi)})`, r.moi[4] === 100 && r.moi[5] < plein + 100 * REGLES.niveau && r.moi[3] < 100);
	r = await note(D, "Lina", -5, { quetes: -4, chapitres: "beaucoup", voisins: null, inconnu: 12 });
	dit("ni en dessous de zero", r.moi[5] === 0 && r.moi[3] === 1 && r.moi[4] === 0);
	const haut = (await note(D, "Lina", 1e12, {})).moi[3];
	const plus = (await note(D, "Lina", 1e12, {})).moi[3];
	dit(`et les eclats ne montent pas plus vite qu'on ne joue (${haut}, ${plus})`, plus - haut <= 3);

	// ce qui n'est pas du jeu
	for (const [quoi, d] of [["sans cle", { sorte: "solo", nom: "Tom", eclats: 1, comptes: {} }], ["une cle trop courte", { cle: "ab", sorte: "solo", nom: "Tom", eclats: 1, comptes: {} }], ["une liste inconnue", { cle: A, sorte: "amis", nom: "Tom", eclats: 1, comptes: {} }],
		["pas de comptes", { cle: A, sorte: "solo", nom: "Tom", eclats: 1 }], ["pas du JSON", "bonjour"], ["bien trop long", JSON.stringify({ cle: A, sorte: "solo", nom: "Tom", eclats: 1, comptes: {}, x: "a".repeat(6000) })]])
		dit(`refuse : ${quoi}`, (await demander("/classement", d, `10.3.0.${n_ip++ & 255}`)).refus === "inconnu");
	for (const nom of ["", "   ", "0612345678", "va sur site.com", "discord moi", "a".repeat(40), "<b>Tom</b>", "Tom\nLe grand"]) {
		const x = await note(A, nom, seuil(9) + 5, { quetes: 10, chapitres: 2 });
		dit(`refuse le nom ${JSON.stringify(nom.slice(0, 20))}`, x.refus === "nom" || nom === "Tom\nLe grand");
	}
	dit("les vrais prenoms passent", (await note(A, "Anne-Lise d'Or", seuil(9) + 5, { quetes: 10, chapitres: 2 })).moi?.[2] === "Anne-Lise d'Or");
	r = await voir("solo", numero(A));
	dit("on retrouve sa ligne, et ses voisins", r.moi[2] === "Anne-Lise d'Or" && r.autour.some((x) => x[0] === numero(A)) && r.autour.length >= 3);

	// les iles ne se melangent pas aux joueurs
	r = await note(cle(), "L'île de Mika", seuil(12), { batiments: 4 }, "ile");
	dit("les iles ont leur liste", r.joueurs === 1 && r.moi[1] === 1 && (await voir()).tete.every((x) => x[2] !== "L'île de Mika"));

	// un nom qui ne va pas : trois joueurs differents le disent, et il est cache
	for (let k = 0; k < 4; k++) await demander("/classement/signale", { cle: B, numero: numero(C) }, "10.4.0.1");
	dit("une seule personne ne suffit pas", (await voir()).tete.some((x) => x[2] === "Tom"));
	await demander("/classement/signale", { cle: C, numero: numero(C) }, "10.4.0.2");
	await demander("/classement/signale", { cle: cle(), numero: numero(C) }, "10.4.0.3");
	dit("deux non plus", (await voir()).tete.some((x) => x[2] === "Tom"));
	await demander("/classement/signale", { cle: cle(), numero: numero(C) }, "10.4.0.4");
	r = await voir();
	dit("a trois, le nom est cache, pas la ligne", !r.tete.some((x) => x[2] === "Tom") && r.tete.find((x) => x[0] === numero(C))?.[2] === "");
	r = await note(C, "Tomas", seuil(5) + 60, { quetes: 60, chapitres: 6, succes: 20 });
	dit("un nouveau nom se montre a nouveau", r.tete.find((x) => x[0] === numero(C))?.[2] === "Tomas");

	// il s'eteint et se rallume : rien ne s'oublie
	await eteindre(p); p = await lancer();
	r = await voir("solo", numero(B));
	dit("apres un redemarrage, tout est la", r.joueurs === 4 && r.moi[1] === 1 && r.moi[2] === "Zoé");

	// partir
	r = await demander("/classement/oublie", { cle: B }, "10.5.0.1");
	dit("on peut s'en aller", r.oublie === true);
	r = await voir("solo", numero(B));
	dit("et la ligne s'efface vraiment", r.joueurs === 3 && r.moi === null && !r.tete.some((x) => x[2] === "Zoé"));

	// trop vite
	let trop = 0;
	for (let k = 0; k < 90; k++) if ((await demander("/classement", undefined, "10.6.0.1")).code === 429) trop++;
	dit(`une maison qui demande sans arret attend un peu (${trop})`, trop > 0);
	dit("et les autres passent", (await voir()).code === 200);
} finally {
	await eteindre(p);
	rmSync(range, { recursive: true, force: true });
}
console.log(`CLASSEMENT reussis=${ok} echecs=${ko}`);
process.exit(ko ? 1 : 0);
