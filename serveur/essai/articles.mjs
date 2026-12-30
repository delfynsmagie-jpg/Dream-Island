// Essaie outils/articles.mjs avec un faux Google : les bons prix, les bons noms, et rien d'envoyé sans « --envoyer ».
import { createVerify, generateKeyPairSync } from "node:crypto";
import { spawnSync, spawn } from "node:child_process";
import { readFileSync } from "node:fs";
import http from "node:http";

const paire = generateKeyPairSync("rsa", { modulusLength: 2048 });
const vu = { prix: 0, articles: null, actifs: null, mauvais: 0 };
const s = http.createServer((q, r) => {
	let c = "";
	q.on("data", (b) => (c += b));
	q.on("end", () => {
		const rend = (code, d) => { r.writeHead(code, { "Content-Type": "application/json" }); r.end(JSON.stringify(d)); };
		if (q.url === "/token") {
			const [a, b, d] = new URLSearchParams(c).get("assertion").split(".");
			return createVerify("RSA-SHA256").update(`${a}.${b}`).verify(paire.publicKey, Buffer.from(d, "base64url")) ? rend(200, { access_token: "passe" }) : rend(400, {});
		}
		if (q.headers.authorization !== "Bearer passe") { vu.mauvais++; return rend(401, {}); }
		const d = JSON.parse(c), base = "/androidpublisher/v3/applications/com.delfynsmagie.ile";
		if (q.url === `${base}/pricing:convertRegionPrices`) {
			vu.prix++;
			const n = Number(d.price.units) + d.price.nanos / 1e9;
			const p = (devise, k) => ({ currencyCode: devise, units: String(Math.floor(n * k)), nanos: Math.round(((n * k) % 1) * 1e9) });
			return rend(200, { convertedRegionPrices: { FR: { regionCode: "FR", price: p("EUR", 1.2) }, US: { regionCode: "US", price: p("USD", 1.1) }, CH: { regionCode: "CH", price: p("CHF", 1) } }, convertedOtherRegionsPrice: { usdPrice: p("USD", 1.1), eurPrice: p("EUR", 1.2) }, regionVersion: { version: "2025/03" } });
		}
		if (q.url === `${base}/oneTimeProducts:batchUpdate`) { vu.articles = d.requests; return rend(200, {}); }
		if (q.url === `${base}/oneTimeProducts/-/purchaseOptions:batchUpdateStates`) { vu.actifs = d.requests; return rend(200, {}); }
		vu.mauvais++;
		rend(404, {});
	});
});
await new Promise((ok) => s.listen(9912, "127.0.0.1", ok));
const lancer = (...plus) => new Promise((ok) => {
	const p = spawn("node", [new URL("../outils/articles.mjs", import.meta.url).pathname, ...plus], { env: { ...process.env, ESSAI_GOOGLE: "http://127.0.0.1:9912", GOOGLE: JSON.stringify({ client_email: "x@essai", private_key: paire.privateKey.export({ type: "pkcs8", format: "pem" }) }) } });
	let t = "";
	p.stdout.on("data", (b) => (t += b)); p.stderr.on("data", (b) => (t += b));
	p.on("close", (code) => ok({ code, t }));
});
let ok = 0, ko = 0;
const dit = (quoi, vrai) => { vrai ? ok++ : ko++; if (!vrai) console.log("ECHEC", quoi); };
const { articles } = JSON.parse(readFileSync(new URL("../../data/galerie.json", import.meta.url)));
dit("sans la clé, on le dit", spawnSync("node", [new URL("../outils/articles.mjs", import.meta.url).pathname], { env: { PATH: process.env.PATH } }).status === 1);
let r = await lancer();
dit("sans --envoyer, rien ne part", r.code === 0 && vu.articles === null && vu.actifs === null && r.t.includes("Rien n'a été envoyé"));
r = await lancer("--envoyer");
dit("tous les articles partent, et sont activés", r.code === 0 && vu.articles?.length === articles.length && vu.actifs?.length === articles.length);
const un = (id) => vu.articles.find((x) => x.oneTimeProduct.productId === id).oneTimeProduct;
const fr = (id) => un(id).purchaseOptions[0].regionalPricingAndAvailabilityConfigs.find((x) => x.regionCode === "FR").price;
dit("en France, le prix exact : 0,50 €, 2,50 € et 100 €", JSON.stringify([fr("tee"), fr("robe_petales"), fr("pieces_100")]) === JSON.stringify([{ currencyCode: "EUR", units: "0", nanos: 5e8 }, { currencyCode: "EUR", units: "2", nanos: 5e8 }, { currencyCode: "EUR", units: "100", nanos: 0 }]));
dit("ailleurs, celui de Google", un("tee").purchaseOptions[0].regionalPricingAndAvailabilityConfigs.find((x) => x.regionCode === "US").price.currencyCode === "USD");
dit("un seul calcul par prix", vu.prix === 2 * new Set(articles.map((a) => a.cents)).size);
dit("noms et textes aux bonnes longueurs", vu.articles.every((x) => x.oneTimeProduct.listings[0].title.length <= 55 && x.oneTimeProduct.listings[0].description.length <= 200 && /^[0-9a-z][0-9a-z_.]*$/.test(x.oneTimeProduct.productId)));
dit("l'ancien module de paiement les voit aussi", vu.articles.every((x) => x.oneTimeProduct.purchaseOptions[0].buyOption.legacyCompatible));
dit("aucune mauvaise demande", vu.mauvais === 0);
s.close();
console.log(`ARTICLES reussis=${ok} echecs=${ko}`);
process.exit(ko ? 1 : 0);
