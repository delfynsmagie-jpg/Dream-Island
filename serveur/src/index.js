// Le petit serveur de World of Living Lands. Il met les téléphones en relation quand ils ne sont pas sur le même Wi-Fi.
//
// 1. Belle-Étoile, la grande ville (/ville) : jusqu'à vingt joueurs, sans code. Le serveur ne retient rien. Quatre places sont gardées
//    pour les amis : un inconnu n'arrive plus quand la ville approche du plein, un ami que l'on attend, si.
// 2. Les parties privées (/ile) : une île, cinq joueurs, et un code que seuls ses amis connaissent. Quand tout le monde est
//    parti, l'île attend ici, pour que celui qui a le code puisse y revenir, même si celui qui l'a créée a éteint son téléphone.
//
// 3. Le classement mondial (/classement) : voir classement.js.   4. Le Concours des Îles (/expo) : voir expo.js.
// 5. Le marché des joueurs (/marche) : voir marche.js.   6. Le grand chantier de la ville (/chantier) : voir chantier.js.
//
// Pour les deux premiers, il ne connaît rien au jeu : il fait passer les messages sans les lire. Le premier arrivé porte le numéro 1 :
// c'est son téléphone qui anime. S'il s'en va, tout le monde est prié de revenir (code 4001), et le premier revenu prend la suite.
//
// Connexion : wss://…/ville?p=<version>&evite=<villes à éviter, séparées par des virgules>&cle=<clé de la dernière fois>
//             … &vers=5-3                 rejoindre quelqu'un dans cette ville-là, et nulle part ailleurs (il y a encore les places d'amis)
//             … &groupe=4&jeton=<signe>   on arrive à quatre : une ville où tout le monde tient, et les places des autres sont retenues
//             … &vers=5-3&jeton=<signe>   je suis l'un des quatre, ou l'on m'a gardé une place
//             … &vers=5-3&attend=1&jeton=<signe>   la ville est pleine : on attend dehors, et l'on est prévenu : {"t":"place"}
//             https://…/ville?p=<version>&etat=1   combien de joueurs sont en ville en ce moment
//             wss://…/ile?n=<empreinte du code>&p=<version>&cle=<clé de la dernière fois>
//             https://…/ile?n=<empreinte du code>&etat=1        combien sont dedans, et l'île est-elle gardée
// Le serveur parle en petits textes JSON :  {"t":"bienvenue","id":3,"ville":"5-1","cle":"…"}  {"t":"arrive","id":4}  {"t":"part","id":4}
//                                           {"t":"adieu","c":4001} juste avant de raccrocher : la raison arrive toujours
// Le jeu parle en octets :  celui qui anime  [combien][numéros, 4 octets chacun][message]   les autres  [message]
//                           il reçoit        [numéro, 4 octets][message]                    ils reçoivent  [message]
//
// Garder l'île (seul celui qui anime le peut) :
//   il envoie   {"t":"range","n":<morceaux>,"taille":<octets>,"tour":…,"v":…}  puis chaque morceau : [0][rang][octets]
//   il reçoit   {"t":"gardee","rev":7}
//   il demande  {"t":"donne"}      et reçoit chaque morceau : [0,0,0,0][rang][combien][octets]
//   il efface   {"t":"oublie"}     le code vient de changer, ou la partie est supprimée

import { DurableObject } from "cloudflare:workers";
import { chantier } from "./chantier.js";
import { classement } from "./classement.js";
import { expo } from "./expo.js";
import { galerie, ouverte } from "./galerie.js";
import { marche } from "./marche.js";

export { Chantier } from "./chantier.js";
export { Classement } from "./classement.js";
export { Expo } from "./expo.js";
export { Caisse } from "./galerie.js";
export { Marche } from "./marche.js";

const EDITION = 27; //             version du jeu qui a demandé la dernière nouveauté d'ici : un essai sait ainsi si le serveur en ligne est à jour
const VILLES = 60; //              villes ouvertes en même temps, au plus
const AMIS = 4; //                 places d'une ville que seul un ami, ou un groupe, peut prendre
const RETENUE = 60e3; //           une place retenue le reste ce temps-là (ms)
const RETOUR = 12e3; //             quand celui qui anime s'en va, les autres ont ce temps-là pour retrouver leur place
const DEHORS = 10; //              personnes qui attendent une place, au plus
const OCTETS = 48 * 1024; //       le plus gros message accepté
const DEBIT = { hote: [220, 900 * 1024], ami: [70, 120 * 1024] }; // messages et octets par seconde
const SILENCE = 9000; //           celui qui anime ne donne plus signe de vie depuis ce temps-là (ms) : on le croit parti
const ILE_MAX = 1200 * 1024; //    une île gardée ne dépasse pas cette taille
const MORCEAU = 40 * 1024;
const OUBLI = 200 * 86400e3; //    une île où personne n'est venu depuis 200 jours s'efface d'ici (chaque téléphone garde la sienne)

const ADIEU = { REPRISE: 4001, FERME: 4002, COMPLET: 4003, TROP: 4004, VIDE: 4005, RENVOI: 4100 };

export default {
	async fetch(request, env) {
		const url = new URL(request.url);
		const d_ou = request.headers.get("Origin");
		const site = d_ou !== null && (env.SITES ?? "").split(",").includes(d_ou);
		if (url.pathname === "/") {
			return Response.json({ jeu: "World of Living Lands", ville: "Belle-Étoile", ouvert: env.OUVERT !== "non", edition: EDITION, iles: true, classement: true, expo: true, marche: true, chantier: true, galerie: ouverte(env) });
		}
		// la Galerie des Merveilles : voir galerie.js
		if (url.pathname === "/galerie" || url.pathname.startsWith("/galerie/")) return galerie(request, env, url);
		// le classement mondial : voir classement.js. On le regarde depuis le jeu, ou depuis sa page web, pas depuis un autre site
		if (url.pathname === "/classement" || url.pathname.startsWith("/classement/")) {
			return d_ou !== null && !site ? new Response("On vient ici depuis le jeu.", { status: 403 }) : classement(request, env, url, d_ou);
		}
		// le Concours des Îles : voir expo.js
		if (url.pathname === "/expo" || url.pathname.startsWith("/expo/")) {
			if (env.ESSAI === "oui" && url.pathname === "/expo/avance") return Response.json(await env.EXPO.getByName("monde").avancer(Number(url.searchParams.get("jours"))) ?? {});
			return d_ou !== null && !site ? new Response("On vient ici depuis le jeu.", { status: 403 }) : expo(request, env, url, d_ou);
		}
		// le marché des joueurs : voir marche.js
		if (url.pathname === "/marche" || url.pathname.startsWith("/marche/")) {
			if (env.ESSAI === "oui" && url.pathname === "/marche/avance") return Response.json(await env.MARCHE.getByName("monde").avancer(Number(url.searchParams.get("heures"))) ?? {});
			return d_ou !== null && !site ? new Response("On vient ici depuis le jeu.", { status: 403 }) : marche(request, env, url, d_ou);
		}
		// le grand chantier de la ville : voir chantier.js
		if (url.pathname === "/chantier" || url.pathname.startsWith("/chantier/")) {
			if (env.ESSAI === "oui" && url.pathname === "/chantier/avance") return Response.json(await env.CHANTIER.getByName("monde").avancer(Number(url.searchParams.get("heures"))) ?? {});
			return d_ou !== null && !site ? new Response("On vient ici depuis le jeu.", { status: 403 }) : chantier(request, env, url, d_ou);
		}
		if (url.pathname !== "/ville" && url.pathname !== "/ile") return new Response("Rien par ici.", { status: 404 });
		// une page web dit toujours d'où elle vient, l'appli jamais : aucun autre site que celui du jeu n'entre ici
		if (d_ou !== null && !site) return new Response("On vient ici depuis le jeu.", { status: 403 });
		const p = Number(url.searchParams.get("p"));
		const cle = encodeURIComponent((url.searchParams.get("cle") ?? "").slice(0, 40));
		if (url.pathname === "/ile") {
			const nom = url.searchParams.get("n") ?? "";
			if (!/^[0-9a-f]{40}$/.test(nom)) return new Response("Quelle île ?", { status: 400 });
			// on ne devine pas un code en essayant les uns après les autres
			const ip = request.headers.get("CF-Connecting-IP") ?? "ici";
			const quoi = url.searchParams.get("etat") === "1" ? "etat" : "entree";
			if (env.PORTE && !(await env.PORTE.limit({ key: `${quoi} ${ip}` })).success) return request.headers.get("Upgrade") ? refus(ADIEU.TROP, "trop") : new Response("Doucement.", { status: 429, headers: partage(d_ou) });
			if (quoi === "etat") return Response.json(await env.ILE.getByName(nom).etat(), { headers: partage(d_ou) });
			if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") return new Response("On vient ici depuis le jeu.", { status: 426 });
			if (!Number.isInteger(p) || p < 1 || p > 99999) return new Response("Quelle version ?", { status: 400 });
			if (env.OUVERT === "non") return refus(ADIEU.FERME, "ferme");
			const vers = new URL(url);
			vers.search = `?nom=${nom.slice(0, 8)}&cle=${cle}&visite=${url.searchParams.get("visite") === "1" ? 1 : 0}`;
			const reponse = await env.ILE.getByName(nom).fetch(new Request(vers, request));
			if (reponse.status === 404) return refus(ADIEU.VIDE, "vide");
			return reponse.status === 409 ? refus(ADIEU.COMPLET, "complet") : reponse;
		}
		const compte = url.searchParams.get("etat") === "1";
		if (!compte && request.headers.get("Upgrade")?.toLowerCase() !== "websocket") return new Response("On vient ici depuis le jeu.", { status: 426 });
		if (!Number.isInteger(p) || p < 1 || p > 99999) return new Response("Quelle version ?", { status: 400 });
		if (compte) {
			const ip = request.headers.get("CF-Connecting-IP") ?? "ici";
			if (env.PORTE && !(await env.PORTE.limit({ key: `ville ${ip}` })).success) return new Response("Doucement.", { status: 429, headers: partage(d_ou) });
			const villes = [];
			for (let n = 1; n <= VILLES; n++) {
				const ici = await env.VILLE.getByName(`${p}-${n}`).combien();
				if (ici === 0) break;
				villes.push(ici);
			}
			return Response.json({ joueurs: villes.reduce((a, b) => a + b, 0), villes }, { headers: partage(d_ou) });
		}
		if (env.OUVERT === "non") return refus(ADIEU.FERME, "ferme");
		const signe = encodeURIComponent((url.searchParams.get("jeton") ?? "").slice(0, 40));
		const groupe = Math.min(Math.max(Number(url.searchParams.get("groupe")) || 1, 1), 8);
		const frappe = (nom, plus) => {
			const vers = new URL(url);
			vers.search = `?nom=${nom}&cle=${cle}&jeton=${signe}${plus}`;
			return env.VILLE.getByName(nom).fetch(new Request(vers, request));
		};
		const la = url.searchParams.get("vers") ?? "";
		const n_la = la.startsWith(`${p}-`) ? Number(la.slice(`${p}-`.length)) : 0;
		if (Number.isInteger(n_la) && n_la >= 1 && n_la <= VILLES) {
			// quelqu'un nous attend dans cette ville : celle-là, ou aucune. C'est le jeu qui décide de la suite
			const reponse = await frappe(`${p}-${n_la}`, url.searchParams.get("attend") === "1" ? "&attend=1" : "&ami=1");
			return reponse.status === 409 ? refus(ADIEU.COMPLET, "complet") : reponse;
		}
		const evite = new Set((url.searchParams.get("evite") ?? "").slice(0, 200).split(","));
		// la première ville où il reste une place : ainsi, tout le monde se retrouve au même endroit
		for (let n = 1; n <= VILLES; n++) {
			const nom = `${p}-${n}`;
			if (evite.has(nom)) continue;
			const reponse = await frappe(nom, `&groupe=${groupe}`);
			if (reponse.status !== 409) return reponse;
		}
		return refus(ADIEU.COMPLET, "complet");
	},
};

function partage(d_ou) {
	return d_ou ? { "Access-Control-Allow-Origin": d_ou, Vary: "Origin" } : {};
}

function refus(code, raison) {
	// une connexion refusée ne dit rien au jeu : on accepte, puis on raccroche avec la raison
	const [client, serveur] = Object.values(new WebSocketPair());
	serveur.accept();
	dire(serveur, { t: "adieu", c: code });
	serveur.close(code, raison);
	return new Response(null, { status: 101, webSocket: client });
}

class Salle extends DurableObject {
	places = 20; //                joueurs dans une ville (Protocole.EN_VILLE, dans le jeu)

	constructor(ctx, env) {
		super(ctx, env);
		this.vu = 0; //                dernier message de celui qui anime, depuis que la ville est réveillée
		this.debit = new Map(); //     ligne -> [début de la seconde, messages, octets]
		this.partis = new WeakSet();
		ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("ping", "pong"));
	}

	lignes() {
		// ceux qui sont là, sans ceux qui raccrochent
		return this.ctx.getWebSockets().filter((l) => l.readyState === 1 && !this.partis.has(l) && l.deserializeAttachment()?.id > 0);
	}

	hote(la = this.lignes()) {
		return la.find((l) => l.deserializeAttachment().id === 1);
	}

	muet(hote) {
		// son dernier signe de vie : un message, ou un « ping », auquel le serveur répond sans même réveiller la ville
		const ping = this.ctx.getWebSocketAutoResponseTimestamp(hote)?.getTime() ?? 0;
		return Date.now() - Math.max(this.vu, ping, hote.deserializeAttachment().depuis) > SILENCE;
	}

	async fetch(request) {
		let la = this.lignes();
		let hote = this.hote(la);
		const question = new URL(request.url).searchParams;
		if (hote && (this.muet(hote) || question.get("cle") === hote.deserializeAttachment().cle)) {
			// son téléphone s'est éteint sans prévenir, ou c'est lui qui revient par un autre réseau : la ville repart avec
			// ceux qui reviennent
			this.fin(hote, ADIEU.REPRISE, "reprise");
			la = this.lignes();
			hote = undefined;
		}
		if (question.get("attend") === "1") return this.dehors(question);
		if (!this.entre(question, la)) return new Response("pleine", { status: 409 });
		// un visiteur n'a que le code : s'il n'y a personne et rien à montrer, il ne prend pas la place de celui qui va ouvrir
		if (!hote && question.get("visite") === "1" && (await this.rien())) return new Response("vide", { status: 404 });
		const [client, serveur] = Object.values(new WebSocketPair());
		let id = 1;
		if (hote) {
			const a = hote.deserializeAttachment();
			id = a.suivant;
			a.suivant = id >= 65000 ? 2 : id + 1; //   un numéro ne sert qu'une fois (il tient sur deux octets) : personne n'en hérite
			hote.serializeAttachment(a);
		}
		this.ctx.acceptWebSocket(serveur);
		const cle = crypto.randomUUID(); // tirée au hasard à chaque arrivée : elle ne dit rien de personne
		serveur.serializeAttachment({ id, suivant: 2, depuis: Date.now(), cle });
		dire(serveur, { t: "bienvenue", id, ville: question.get("nom"), joueurs: la.length + 1, cle, ...(await this.accueil(id)) });
		if (hote) dire(hote, { t: "arrive", id });
		return new Response(null, { status: 101, webSocket: client });
	}

	entre(_question, la) {
		return la.length < this.places;
	}

	dehors(_question) {
		return new Response("pleine", { status: 409 }); // on n'attend pas à la porte d'une île
	}

	libere() {} //                  une place vient de se libérer

	repart(_ligne) {} //            celui qui anime est parti, et cette ligne-ci est priée de revenir

	async accueil(_id) {
		return {}; //                une ville n'a rien à raconter
	}

	async rien() {
		return false;
	}

	webSocketMessage(ligne, message) {
		const a = ligne.deserializeAttachment();
		if (!a || a.id === 0 || this.partis.has(ligne)) return;
		const taille = typeof message === "string" ? message.length : message.byteLength;
		if (taille > OCTETS || this.trop(ligne, a.id, taille)) return this.fin(ligne, ADIEU.TROP, "trop");
		if (a.id === 1) this.vu = Date.now();
		if (typeof message === "string") return this.ordre(a, message, ligne);
		if (a.id === 1) {
			const v = new DataView(message);
			const n = v.byteLength > 0 ? v.getUint8(0) : 0;
			if (v.byteLength < 1 + 4 * n) return;
			if (n === 0) return this.pour_moi(ligne, new Uint8Array(message, 1));
			const vers = new Set();
			for (let k = 0; k < n; k++) vers.add(v.getUint32(1 + 4 * k, true));
			const corps = message.slice(1 + 4 * n);
			for (const l of this.lignes()) if (vers.has(l.deserializeAttachment().id)) envoyer(l, corps);
			return;
		}
		const hote = this.hote();
		if (!hote) return;
		const b = new Uint8Array(4 + message.byteLength);
		new DataView(b.buffer).setUint32(0, a.id, true);
		b.set(new Uint8Array(message), 4);
		envoyer(hote, b);
	}

	pour_moi(_ligne, _octets) {} //  un message sans destinataire : l'île à garder (voir Ile)

	ordre(a, texte, ligne) {
		// seul celui qui anime donne des ordres : raccrocher avec quelqu'un, garder l'île
		if (a.id !== 1) return;
		let d;
		try {
			d = JSON.parse(texte);
		} catch {
			return;
		}
		if (d?.t !== "renvoie") return this.autre_ordre(d, ligne);
		if (!Number.isInteger(d.id) || d.id < 2) return;
		const l = this.lignes().find((x) => x.deserializeAttachment().id === d.id);
		if (l) this.fin(l, ADIEU.RENVOI + (Number.isInteger(d.r) ? Math.min(Math.max(d.r, 0), 99) : 0), "renvoi");
	}

	autre_ordre(_d, _ligne) {}

	trop(ligne, id, taille) {
		const t = Date.now();
		const d = this.debit.get(ligne) ?? [t, 0, 0];
		if (t - d[0] >= 1000) d.splice(0, 3, t, 0, 0);
		d[1] += 1;
		d[2] += taille;
		this.debit.set(ligne, d);
		const [messages, octets] = id === 1 ? DEBIT.hote : DEBIT.ami;
		return d[1] > messages || d[2] > octets;
	}

	fin(ligne, code, raison) {
		this.parti(ligne, code);
		dire(ligne, { t: "adieu", c: code });
		try {
			ligne.close(code, raison);
		} catch {
			// déjà raccroché
		}
	}

	parti(ligne, code) {
		if (this.partis.has(ligne)) return;
		const id = ligne.deserializeAttachment()?.id ?? 0;
		const hote = this.hote();
		this.partis.add(ligne);
		this.debit.delete(ligne);
		if (id === 1) {
			// celui qui animait s'en va : chacun raccroche et revient, le premier revenu prend la suite
			for (const l of this.lignes()) {
				this.repart(l);
				this.fin(l, ADIEU.REPRISE, "reprise");
			}
		} else if (id > 1 && hote) {
			dire(hote, { t: "part", id, r: code >= ADIEU.RENVOI ? code - ADIEU.RENVOI : 0 });
		}
		if (id > 0) this.libere();
	}

	webSocketClose(ligne, code) {
		this.parti(ligne, code);
		try {
			ligne.close();
		} catch {
			// déjà raccroché
		}
	}

	webSocketError(ligne) {
		this.parti(ligne, 0);
	}
}

export class Ville extends Salle {
	retenues = new Map(); //       signe -> { n, fin } : places promises à un groupe ou à un ami qui arrive
	retours = new Map(); //        clé -> jusqu'à quand : ceux qui étaient là quand la ville est repartie, et qui vont revenir

	combien() {
		return this.lignes().length;
	}

	promises(sauf = "") {
		// places déjà promises à d'autres
		const t = Date.now();
		let n = 0;
		for (const [k, r] of this.retenues) {
			if (r.fin < t) this.retenues.delete(k);
			else if (k !== sauf) n += r.n;
		}
		for (const [k, fin] of this.retours) {
			if (fin < t) this.retours.delete(k);
			else n += 1;
		}
		return n;
	}

	entre(question, la) {
		const reste = this.places - la.length;
		if (reste < 1) return false;
		// il était là il y a un instant : sa place l'attend
		if (this.retours.delete(question.get("cle") ?? "")) return true;
		const signe = question.get("jeton") ?? "";
		const libres = reste - this.promises(signe);
		const a_moi = signe !== "" ? this.retenues.get(signe) : undefined;
		if (a_moi) {
			a_moi.n -= 1;
			if (a_moi.n < 1) this.retenues.delete(signe);
			return true;
		}
		if (question.get("ami") === "1") return libres >= 1;
		const groupe = Number(question.get("groupe")) || 1;
		if (groupe > 1 && signe !== "") {
			if (libres < groupe) return false;
			this.retenues.set(signe, { n: groupe - 1, fin: Date.now() + RETENUE });
			return true;
		}
		return libres > AMIS;
	}

	repart(ligne) {
		const cle = ligne.deserializeAttachment()?.cle;
		if (cle) this.retours.set(cle, Date.now() + RETOUR);
	}

	// --- attendre qu'une place se libère ---

	patients() {
		return this.ctx.getWebSockets().filter((l) => l.readyState === 1 && !this.partis.has(l) && l.deserializeAttachment()?.id === 0).sort((a, b) => a.deserializeAttachment().depuis - b.deserializeAttachment().depuis);
	}

	dehors(question) {
		const signe = question.get("jeton") ?? "";
		const la = this.patients();
		if (signe === "" || la.length >= DEHORS) return new Response("pleine", { status: 409 });
		const [client, serveur] = Object.values(new WebSocketPair());
		this.ctx.acceptWebSocket(serveur);
		serveur.serializeAttachment({ id: 0, signe, nom: question.get("nom"), depuis: Date.now() });
		dire(serveur, { t: "attend", rang: la.length + 1 });
		this.libere(); //            une place s'est peut-être libérée le temps de venir
		return new Response(null, { status: 101, webSocket: client });
	}

	libere() {
		const t = Date.now();
		for (const l of this.patients()) {
			const a = l.deserializeAttachment();
			if (a.appele && t - a.appele < RETENUE) continue; // sa place lui est déjà retenue
			if (this.places - this.lignes().length - this.promises() < 1) return;
			this.retenues.set(a.signe, { n: 1, fin: t + RETENUE });
			l.serializeAttachment({ ...a, appele: t });
			dire(l, { t: "place", ville: a.nom, ms: RETENUE });
		}
	}
}

export class Ile extends Salle {
	places = 8; //                 cinq joueurs, et de la place pour celui qui revient avant que son ancienne ligne soit fermée
	attendu = null; //             l'île en train d'arriver : { n, taille, tour, v, morceaux }

	async fiche() {
		return (await this.ctx.storage.get("fiche")) ?? null;
	}

	async rien() {
		return (await this.fiche()) === null;
	}

	async etat() {
		const f = await this.fiche();
		return { ici: this.lignes().length, gardee: f !== null, maj: f?.maj ?? 0 };
	}

	async accueil(id) {
		if (id !== 1) return {};
		const f = await this.fiche();
		return { garde: f && { rev: f.rev, taille: f.taille, tour: f.tour, v: f.v, maj: f.maj } };
	}

	async autre_ordre(d, ligne) {
		if (d?.t === "range") {
			const bon = Number.isInteger(d.n) && d.n > 0 && d.n <= ILE_MAX / 1024 && Number.isInteger(d.taille) && d.taille > 0 && d.taille <= ILE_MAX;
			this.attendu = bon ? { n: d.n, taille: d.taille, tour: entier(d.tour), v: entier(d.v), morceaux: new Map() } : null;
			if (!bon) dire(ligne, { t: "gardee", rev: -1 });
		} else if (d?.t === "donne") {
			const f = await this.fiche();
			const tout = f && (await this.ctx.storage.get("ile"));
			if (!tout) return dire(ligne, { t: "vide" });
			const n = Math.ceil(tout.byteLength / MORCEAU);
			for (let k = 0; k < n; k++) {
				const m = tout.subarray(k * MORCEAU, (k + 1) * MORCEAU);
				const b = new Uint8Array(6 + m.byteLength);
				b[4] = k;
				b[5] = n;
				b.set(m, 6);
				envoyer(ligne, b);
			}
		} else if (d?.t === "oublie") {
			await this.ctx.storage.deleteAll();
			dire(ligne, { t: "oubliee" });
		}
	}

	async pour_moi(ligne, octets) {
		const a = this.attendu;
		if (!a || octets.byteLength < 2 || octets[0] >= a.n) return;
		a.morceaux.set(octets[0], octets.slice(1));
		if (a.morceaux.size < a.n) return;
		this.attendu = null;
		const tout = new Uint8Array(a.taille);
		let ou = 0;
		for (let k = 0; k < a.n; k++) {
			const m = a.morceaux.get(k);
			if (ou + m.byteLength > a.taille) return dire(ligne, { t: "gardee", rev: -1 });
			tout.set(m, ou);
			ou += m.byteLength;
		}
		if (ou !== a.taille) return dire(ligne, { t: "gardee", rev: -1 });
		const rev = ((await this.fiche())?.rev ?? 0) + 1;
		await this.ctx.storage.put({ ile: tout, fiche: { rev, taille: a.taille, tour: a.tour, v: a.v, maj: Date.now() } });
		const reveil = await this.ctx.storage.getAlarm();
		if (reveil === null || reveil < Date.now() + OUBLI / 2) await this.ctx.storage.setAlarm(Date.now() + OUBLI);
		dire(ligne, { t: "gardee", rev });
	}

	async alarm() {
		// plus personne depuis très longtemps : on fait de la place. Sinon, on repassera plus tard
		const f = await this.fiche();
		if (this.lignes().length === 0 && (!f || Date.now() - f.maj > OUBLI - 60e3)) await this.ctx.storage.deleteAll();
		else await this.ctx.storage.setAlarm(Math.max(Date.now() + 86400e3, (f?.maj ?? 0) + OUBLI));
	}
}

function entier(x) {
	return Number.isInteger(x) && x >= 0 && x < 2 ** 40 ? x : 0;
}

function dire(ligne, d) {
	envoyer(ligne, JSON.stringify(d));
}

function envoyer(ligne, quoi) {
	try {
		ligne.send(quoi);
	} catch {
		// il raccroche au même moment : « parti » s'en occupe
	}
}
