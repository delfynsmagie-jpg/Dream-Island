// Essaie le relais avec de vraies connexions : npx wrangler dev --port 8787, puis node essai/essai.mjs [adresse]
// L'adresse commence par ws:// ou wss:// et s'arrête avant « /ville ». Elle peut être celle du vrai serveur.
import http from "node:http";
import https from "node:https";
const BASE = process.argv[2] ?? "ws://127.0.0.1:8787";
const PAGE = BASE.replace("ws", "http");
const LENT = BASE.includes("127.0.0.1") ? 1 : 3; //   par internet, on laisse aux messages le temps d'arriver
let ok = 0, ko = 0;
const dit = (quoi, vrai) => { vrai ? ok++ : ko++; if (!vrai) console.log("ECHEC", quoi); };
const attendre = (ms) => new Promise((r) => setTimeout(r, ms * LENT));

class Joueur {
	constructor(question = "p=5", porte = "ville") {
		this.textes = []; this.octets = []; this.fin = null;
		this.ws = new WebSocket(`${BASE}/${porte}?${question}`);
		this.ws.binaryType = "arraybuffer";
		this.ws.onmessage = (e) => {
			if (typeof e.data !== "string") return this.octets.push(new Uint8Array(e.data));
			if (e.data === "pong") return (this.pong = true);
			const d = JSON.parse(e.data);
			if (d.t === "adieu") { this.fin = d.c; this.ws.close(); } else this.textes.push(d);
		};
		this.ws.onclose = (e) => (this.fin ??= e.code);
		this.ws.onerror = () => {};
	}
	async entre() { for (let k = 0; k < 100 && !this.textes.length && this.fin === null; k++) await attendre(20); const b = this.textes.shift(); this.id = b?.id; this.ville = b?.ville; this.cle = b?.cle; this.garde = b?.garde; return this; }
	async dit(t) { for (let k = 0; k < 100; k++) { const i = this.textes.findIndex((x) => x.t === t); if (i >= 0) return this.textes.splice(i, 1)[0]; await attendre(20); } return null; }
	garder(octets, tour = 1) { const n = Math.ceil(octets.length / 40000); this.ws.send(JSON.stringify({ t: "range", n, taille: octets.length, tour, v: 7 })); for (let k = 0; k < n; k++) { const m = octets.subarray(k * 40000, (k + 1) * 40000); const b = new Uint8Array(2 + m.length); b[1] = k; b.set(m, 2); this.ws.send(b); } }
	anime(ids, corps) { const b = new Uint8Array(1 + 4 * ids.length + corps.length); const v = new DataView(b.buffer); v.setUint8(0, ids.length); ids.forEach((x, k) => v.setUint32(1 + 4 * k, x, true)); b.set(corps, 1 + 4 * ids.length); this.ws.send(b); }
	part() { this.ws.close(); }
}
const egal = (a, b) => a && a.length === b.length && a.every((x, k) => x === b[k]);

const a = await new Joueur().entre();
dit(`le premier porte le numero 1 (${a.id}, ${a.ville})`, a.id === 1 && a.ville === "5-1");
const b = await new Joueur().entre(), c = await new Joueur().entre();
dit(`les suivants : ${b.id}, ${c.id}`, b.id === 2 && c.id === 3 && b.ville === "5-1");
await attendre(150);
dit("celui qui anime apprend les arrivees", JSON.stringify(a.textes) === '[{"t":"arrive","id":2},{"t":"arrive","id":3}]');
a.textes.length = 0;
b.ws.send(new Uint8Array([7, 8, 9]));
await attendre(150);
dit("un message monte vers celui qui anime, signe", a.octets.length === 1 && egal(a.octets[0], [2, 0, 0, 0, 7, 8, 9]) && c.octets.length === 0);
a.anime([2, 3], [1, 2]); a.anime([3], [4]);
await attendre(150);
dit("et redescend a ceux que l'on nomme", b.octets.length === 1 && egal(b.octets[0], [1, 2]) && c.octets.length === 2 && egal(c.octets[1], [4]));
b.ws.send("ping"); await attendre(150); dit("ping, pong", b.pong === true && a.octets.length === 1);
b.ws.send(JSON.stringify({ t: "renvoie", id: 3 })); await attendre(150); dit("un simple visiteur ne renvoie personne", c.fin === null);
b.part(); await attendre(250);
dit("un depart se sait", JSON.stringify(a.textes) === '[{"t":"part","id":2,"r":0}]'); a.textes.length = 0;
const d = await new Joueur().entre(); dit(`un numero ne sert qu'une fois (${d.id})`, d.id === 4); await attendre(100); a.textes.length = 0;
a.ws.send(JSON.stringify({ t: "renvoie", id: 3, r: 5 })); await attendre(250);
dit(`celui qui anime peut raccrocher avec quelqu'un (${c.fin})`, c.fin === 4105 && JSON.stringify(a.textes) === '[{"t":"part","id":3,"r":5}]');
const autre = await new Joueur("p=6").entre(); dit(`une autre version du jeu, une autre ville (${autre.ville})`, autre.ville === "6-1" && autre.id === 1); autre.part();
const ailleurs = await new Joueur("p=5&evite=5-1").entre(); dit(`on peut eviter une ville (${ailleurs.ville})`, ailleurs.ville === "5-2" && ailleurs.id === 1); ailleurs.part();
a.part(); await attendre(300);
dit(`celui qui animait s'en va : les autres sont pries de revenir (${d.fin})`, d.fin === 4001);
const e = await new Joueur(`p=5&cle=${d.cle}`).entre(); dit(`le premier revenu prend la suite (${e.id}, ${e.ville})`, e.id === 1 && e.ville === "5-1");
const foule = [e]; for (let k = 0; k < 15; k++) foule.push(await new Joueur().entre());
dit(`seize inconnus dans la meme ville`, foule.every((x) => x.ville === "5-1") && new Set(foule.map((x) => x.id)).size === 16);
const autres = await new Joueur().entre(); dit(`le dix-septieme en ouvre une autre (${autres.ville})`, autres.ville === "5-2" && autres.id === 1); autres.part();
// les quatre dernieres places : pour ceux que quelqu'un attend
const amis = []; for (let k = 0; k < 4; k++) amis.push(await new Joueur("p=5&vers=5-1").entre());
dit(`quatre amis entrent encore (${amis.map((x) => x.ville)})`, amis.every((x) => x.ville === "5-1" && x.id > 1));
const encore = await new Joueur("p=5&vers=5-1").entre(); dit(`a vingt, c'est plein, et on ne l'envoie pas ailleurs (${encore.fin})`, encore.fin === 4003 && encore.ville === undefined);
const combien = await (await fetch(`${PAGE}/ville?p=5&etat=1`)).json(); dit(`on sait combien ils sont (${JSON.stringify(combien)})`, combien.joueurs === 20 && combien.villes.length === 1);
// attendre dehors : prevenu des qu'une place se libere, et elle est retenue
const patient = await new Joueur("p=5&vers=5-1&attend=1&jeton=aaa").entre(), second = await new Joueur("p=5&vers=5-1&attend=1&jeton=bbb").entre();
await attendre(150); dit("on attend dehors, sans compter dans la ville", patient.fin === null && second.fin === null && (await (await fetch(`${PAGE}/ville?p=5&etat=1`)).json()).joueurs === 20);
amis.pop().part(); const libre = await patient.dit("place"); await attendre(150);
dit(`le premier est prevenu (${JSON.stringify(libre)}), pas le second`, libre?.ville === "5-1" && !second.textes.some((x) => x.t === "place"));
const presse = await new Joueur("p=5&vers=5-1").entre(); dit(`la place est retenue : un autre ne la prend pas (${presse.fin})`, presse.fin === 4003);
const arrive = await new Joueur("p=5&vers=5-1&jeton=aaa").entre(); dit(`elle est pour lui (${arrive.ville}, ${arrive.id})`, arrive.ville === "5-1" && arrive.id > 1); amis.push(arrive); patient.part(); second.part();
// un groupe : une ville ou tout le monde tient
const gr1 = await new Joueur("p=5&groupe=4&jeton=ile9").entre(); dit(`un groupe de quatre va ou il y a quatre places (${gr1.ville})`, gr1.ville === "5-2");
const gr2 = []; for (let k = 0; k < 3; k++) gr2.push(await new Joueur("p=5&vers=5-2&jeton=ile9").entre()); dit("les trois autres le rejoignent", gr2.every((x) => x.ville === "5-2")); for (const x of [...gr2, gr1]) x.part();
await attendre(300);
// celui qui anime s'en va d'une ville pleine : chacun retrouve sa place, meme si des inconnus arrivent au meme moment
const cles = [...foule.slice(1), ...amis].map((x) => x.cle); foule[0].part(); await attendre(400);
const intrus1 = await new Joueur("p=5").entre(); dit(`un inconnu qui passe par la va ailleurs (${intrus1.ville})`, intrus1.ville === "5-2"); intrus1.part();
const retour = await Promise.all(cles.map((c) => new Joueur(`p=5&vers=5-1&cle=${c}`).entre())); dit(`les dix-neuf reviennent ensemble (${retour.filter((x) => x.ville === "5-1").length})`, retour.every((x) => x.ville === "5-1") && retour.filter((x) => x.id === 1).length === 1);
for (const x of retour) x.part(); await attendre(500);
foule.length = 0; for (let k = 0; k < 8; k++) foule.push(await new Joueur().entre());
foule[3].ws.send(new Uint8Array(60000)); await attendre(250); dit(`un message trop gros : raccroche (${foule[3].fin})`, foule[3].fin === 4004);
for (let k = 0; k < 90; k++) foule[4].ws.send(new Uint8Array([1])); await attendre(400); dit(`trop de messages : raccroche (${foule[4].fin})`, foule[4].fin === 4004 && foule[5].fin === null);
for (const x of foule) x.part(); await attendre(400);
// silence : celui qui anime ne parle plus, un nouveau arrive
const muet = await new Joueur("p=7").entre(), ami = await new Joueur("p=7").entre(); dit(`ville rouverte (${muet.id} ${muet.ville}, ${ami.id} ${ami.ville})`, muet.id === 1 && ami.id === 2);
await attendre(9600);
const neuf = await new Joueur("p=7").entre(); await attendre(300);
dit(`un telephone eteint ne garde pas la ville (${muet.fin}, ${ami.fin}, ${neuf.id})`, muet.fin === 4001 && ami.fin === 4001 && neuf.id === 1);
// seul en ville : il ne dit rien, sinon « ping ». Personne ne doit le prendre pour un absent
const cloche = setInterval(() => neuf.ws.send("ping"), 3000);
await attendre(12500);
const visite = await new Joueur("p=7").entre(); await attendre(200);
dit(`celui qui est seul garde sa ville tant qu'il donne signe de vie (${neuf.fin}, ${visite.id})`, neuf.fin === null && visite.id === 2);
clearInterval(cloche); visite.part();
// son réseau change (Wi-Fi, puis 4G) : il revient avec sa clé et reprend sa ville sans attendre
const intrus = await new Joueur("p=7&cle=nimporte").entre(); await attendre(150);
dit(`une fausse cle ne prend la place de personne (${intrus.id})`, intrus.id > 1 && neuf.fin === null); intrus.part(); await attendre(150);
const revenu = await new Joueur(`p=7&cle=${neuf.cle}`).entre(); await attendre(200);
dit(`la bonne cle rend la ville tout de suite (${neuf.fin}, ${revenu.id}, ${revenu.ville})`, neuf.fin === 4001 && revenu.id === 1 && revenu.ville === "7-1");
revenu.part();
// --- les parties privées : une île gardée, un code, cinq amis -------------------------------------------------------------------
const hasard = [...crypto.getRandomValues(new Uint8Array(20))].map((x) => x.toString(16).padStart(2, "0")).join("");
const ILE = `n=${hasard}&p=13`;
const etat = async (n) => (await fetch(`${PAGE}/ile?n=${n}&etat=1`)).json();
const vide = await etat(hasard); dit(`une île que personne n'a ouverte est vide (${JSON.stringify(vide)})`, vide.ici === 0 && vide.gardee === false);
const v0 = await new Joueur(ILE + "&visite=1", "ile").entre(); dit(`un visiteur n'anime pas une île que personne n'a ouverte (${v0.fin})`, v0.fin === 4005 && v0.id === undefined);
const h1 = await new Joueur(ILE, "ile").entre(); dit(`le premier l'anime, rien n'est gardé (${h1.id}, ${h1.garde})`, h1.id === 1 && h1.garde === null);
const ile1 = Uint8Array.from({ length: 95000 }, (_, k) => (k * 7 + (k >> 8)) & 255);
h1.garder(ile1, 3); const g1 = await h1.dit("gardee"); dit(`il la confie au serveur (${JSON.stringify(g1)})`, g1?.rev === 1);
const a1 = await new Joueur(ILE + "&visite=1", "ile").entre(); dit(`un ami arrive (${a1.id}, ${a1.garde})`, a1.id === 2 && a1.garde === undefined);
a1.garder(new Uint8Array(10)); await attendre(200); dit("un ami ne peut pas remplacer l'île", (await h1.dit("rien")) === null && a1.textes.length === 0);
a1.ws.send(new Uint8Array([5])); await attendre(200); dit("leurs messages passent", h1.octets.length >= 1 && egal(h1.octets.at(-1), [2, 0, 0, 0, 5]));
const la = await etat(hasard); dit(`on sait combien ils sont (${JSON.stringify(la)})`, la.ici === 2 && la.gardee === true && la.maj > 0);
h1.part(); await attendre(350); dit(`le créateur s'en va : l'ami est prié de revenir (${a1.fin})`, a1.fin === 4001);
const a2 = await new Joueur(ILE, "ile").entre(); dit(`il revient, et c'est lui qui anime (${a2.id}, ${JSON.stringify(a2.garde)})`, a2.id === 1 && a2.garde?.rev === 1 && a2.garde.taille === 95000 && a2.garde.tour === 3 && a2.garde.v === 7);
a2.octets.length = 0; a2.ws.send(JSON.stringify({ t: "donne" })); for (let k = 0; k < 100 && a2.octets.length < 3; k++) await attendre(20);
const rendu = new Uint8Array(95000); let place = 0; for (const m of a2.octets.sort((x, y) => x[4] - y[4])) { rendu.set(m.subarray(6), place); place += m.length - 6; }
dit(`l'île revient telle quelle (${a2.octets.length} morceaux, ${place} octets)`, place === 95000 && egal(rendu, ile1) && a2.octets.every((m) => m[0] + m[1] + m[2] + m[3] === 0 && m[5] === a2.octets.length));
a2.garder(ile1.subarray(0, 50), 4); const g2 = await a2.dit("gardee"); dit(`chaque enregistrement compte (${g2?.rev})`, g2?.rev === 2);
a2.ws.send(JSON.stringify({ t: "range", n: 1, taille: 99999999 })); const non = await a2.dit("gardee"); dit("une île énorme est refusée", non?.rev === -1);
a2.part(); await attendre(400);
const seule = await etat(hasard); dit(`plus personne, mais l'île attend (${JSON.stringify(seule)})`, seule.ici === 0 && seule.gardee === true);
const a3 = await new Joueur(ILE, "ile").entre(); const groupe = [a3]; for (let k = 0; k < 7; k++) groupe.push(await new Joueur(ILE, "ile").entre());
const trop = await new Joueur(ILE, "ile").entre(); await attendre(200); dit(`île pleine (${trop.fin})`, trop.fin === 4003 && groupe.every((x) => x.id > 0)); for (const x of groupe.slice(1)) x.part(); await attendre(300);
a3.ws.send(JSON.stringify({ t: "oublie" })); dit("le code change : l'ancienne porte ne garde plus rien", (await a3.dit("oubliee")) !== null && (await etat(hasard)).gardee === false);
a3.part();
dit("sans l'empreinte d'un code, rien", (await fetch(PAGE + "/ile?n=abc&etat=1")).status === 400);

const r = await fetch(PAGE + "/"); const j = await r.json(); dit("la page d'accueil repond", r.status === 200 && j.ouvert === true);
dit("une page web n'entre pas", (await fetch(PAGE + "/ville?p=5")).status === 426);
const site = await new Promise((r) => { const q = (PAGE.startsWith("https") ? https : http).get(PAGE + "/ville?p=5", { headers: { Connection: "Upgrade", Upgrade: "websocket", "Sec-WebSocket-Version": "13", "Sec-WebSocket-Key": "dGhlIHNhbXBsZSBub25jZQ==", Origin: "https://exemple.fr" } }, (x) => r(x.statusCode)); q.on("upgrade", () => r(101)); q.on("error", () => r(0)); });
dit(`ni un site (${site})`, site === 403);
const jeu = await fetch(`${PAGE}/ile?n=${hasard}&etat=1`, { headers: { Origin: "https://delfynsmagie-jpg.github.io" } }); dit(`sauf celui du jeu, pour l'iPhone (${jeu.status})`, jeu.status === 200 && jeu.headers.get("access-control-allow-origin") === "https://delfynsmagie-jpg.github.io");
console.log(`RELAIS reussis=${ok} echecs=${ko}`);
process.exit(ko ? 1 : 0);
