// Belle-Étoile, la grande ville d'Island Crossing : le relais des rencontres par internet.
//
// Il ne connaît rien au jeu et ne retient rien. Il met jusqu'à douze joueurs dans la même ville et fait passer leurs messages.
// Le premier arrivé porte le numéro 1 : c'est son téléphone qui anime la ville, comme sur un Wi-Fi. S'il s'en va, tout le
// monde est prié de revenir (code 4001), et le premier revenu prend la suite.
//
// Connexion : wss://…/ville?p=<version du jeu>&evite=<villes à éviter, séparées par des virgules>&cle=<clé de la dernière fois>
// Le serveur parle en petits textes JSON :  {"t":"bienvenue","id":3,"ville":"5-1","cle":"…"}  {"t":"arrive","id":4}  {"t":"part","id":4}
//                                           {"t":"adieu","c":4001} juste avant de raccrocher : la raison arrive toujours
// Le jeu parle en octets :  celui qui anime  [combien][numéros, 4 octets chacun][message]   les autres  [message]
//                           il reçoit        [numéro, 4 octets][message]                    ils reçoivent  [message]

import { DurableObject } from "cloudflare:workers";

const PLACES = 12; //              joueurs dans une ville (Protocole.EN_VILLE, dans le jeu)
const VILLES = 60; //              villes ouvertes en même temps, au plus
const OCTETS = 48 * 1024; //       le plus gros message accepté
const DEBIT = { hote: [220, 900 * 1024], ami: [70, 120 * 1024] }; // messages et octets par seconde
const SILENCE = 9000; //           celui qui anime ne donne plus signe de vie depuis ce temps-là (ms) : on le croit parti

const ADIEU = { REPRISE: 4001, FERME: 4002, COMPLET: 4003, TROP: 4004, RENVOI: 4100 };

export default {
	async fetch(request, env) {
		const url = new URL(request.url);
		if (url.pathname === "/") {
			return Response.json({ jeu: "Island Crossing", ville: "Belle-Étoile", ouvert: env.OUVERT !== "non" });
		}
		if (url.pathname !== "/ville") return new Response("Rien par ici.", { status: 404 });
		if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") return new Response("On vient ici depuis le jeu.", { status: 426 });
		// une page web dit toujours d'où elle vient, le jeu jamais : personne ne passe par un site pour entrer ici
		if (request.headers.has("Origin")) return new Response("On vient ici depuis le jeu.", { status: 403 });
		const p = Number(url.searchParams.get("p"));
		if (!Number.isInteger(p) || p < 1 || p > 9999) return new Response("Quelle version ?", { status: 400 });
		if (env.OUVERT === "non") return refus(ADIEU.FERME, "ferme");
		const evite = new Set((url.searchParams.get("evite") ?? "").slice(0, 200).split(","));
		// la première ville où il reste une place : ainsi, tout le monde se retrouve au même endroit
		for (let n = 1; n <= VILLES; n++) {
			const nom = `${p}-${n}`;
			if (evite.has(nom)) continue;
			const vers = new URL(url);
			vers.search = `?nom=${nom}&cle=${encodeURIComponent((url.searchParams.get("cle") ?? "").slice(0, 40))}`;
			const reponse = await env.VILLE.getByName(nom).fetch(new Request(vers, request));
			if (reponse.status !== 409) return reponse;
		}
		return refus(ADIEU.COMPLET, "complet");
	},
};

function refus(code, raison) {
	// une connexion refusée ne dit rien au jeu : on accepte, puis on raccroche avec la raison
	const [client, serveur] = Object.values(new WebSocketPair());
	serveur.accept();
	dire(serveur, { t: "adieu", c: code });
	serveur.close(code, raison);
	return new Response(null, { status: 101, webSocket: client });
}

export class Ville extends DurableObject {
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
		if (la.length >= PLACES) return new Response("pleine", { status: 409 });
		const [client, serveur] = Object.values(new WebSocketPair());
		let id = 1;
		if (hote) {
			const a = hote.deserializeAttachment();
			id = a.suivant;
			a.suivant += 1; //         un numéro ne sert qu'une fois : personne n'en hérite
			hote.serializeAttachment(a);
		}
		this.ctx.acceptWebSocket(serveur);
		const cle = crypto.randomUUID(); // tirée au hasard à chaque arrivée : elle ne dit rien de personne
		serveur.serializeAttachment({ id, suivant: 2, depuis: Date.now(), cle });
		dire(serveur, { t: "bienvenue", id, ville: question.get("nom"), joueurs: la.length + 1, cle });
		if (hote) dire(hote, { t: "arrive", id });
		return new Response(null, { status: 101, webSocket: client });
	}

	webSocketMessage(ligne, message) {
		const a = ligne.deserializeAttachment();
		if (!a || this.partis.has(ligne)) return;
		const taille = typeof message === "string" ? message.length : message.byteLength;
		if (taille > OCTETS || this.trop(ligne, a.id, taille)) return this.fin(ligne, ADIEU.TROP, "trop");
		if (a.id === 1) this.vu = Date.now();
		if (typeof message === "string") return this.ordre(a, message);
		if (a.id === 1) {
			const v = new DataView(message);
			const n = v.byteLength > 0 ? v.getUint8(0) : 0;
			if (v.byteLength < 1 + 4 * n) return;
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

	ordre(a, texte) {
		// le seul ordre possible : celui qui anime raccroche avec quelqu'un
		if (a.id !== 1) return;
		let d;
		try {
			d = JSON.parse(texte);
		} catch {
			return;
		}
		if (d?.t !== "renvoie" || !Number.isInteger(d.id) || d.id < 2) return;
		const l = this.lignes().find((x) => x.deserializeAttachment().id === d.id);
		if (l) this.fin(l, ADIEU.RENVOI + (Number.isInteger(d.r) ? Math.min(Math.max(d.r, 0), 99) : 0), "renvoi");
	}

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
			for (const l of this.lignes()) this.fin(l, ADIEU.REPRISE, "reprise");
		} else if (id > 1 && hote) {
			dire(hote, { t: "part", id, r: code >= ADIEU.RENVOI ? code - ADIEU.RENVOI : 0 });
		}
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
