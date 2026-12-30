// Crée ou met à jour les articles de la Galerie sur Google Play, avec leurs noms, leurs descriptions et leurs prix (data/galerie.json).
// À lancer par le propriétaire, une fois l'appli créée sur Google Play : GitHub, onglet Actions, « Articles du Google Play ».
//   GOOGLE='<clé du compte de service>' node serveur/outils/articles.mjs            montre ce qui serait fait, sans rien changer
//   GOOGLE='<clé du compte de service>' node serveur/outils/articles.mjs --envoyer   le fait
import { createSign } from "node:crypto";
import { readFileSync } from "node:fs";

const PAQUET = process.env.PAQUET || "com.delfynsmagie.ile";
const API = process.env.ESSAI_GOOGLE || "https://androidpublisher.googleapis.com";
const JETONS = process.env.ESSAI_GOOGLE || "https://oauth2.googleapis.com";
const EURO = ["AT", "BE", "BG", "CY", "DE", "EE", "ES", "FI", "FR", "GR", "HR", "IE", "IT", "LT", "LU", "LV", "MT", "NL", "PT", "SI", "SK"];
const envoyer = process.argv.includes("--envoyer");
const { articles } = JSON.parse(readFileSync(new URL("../../data/galerie.json", import.meta.url)));
const argent = (cents) => ({ currencyCode: "EUR", units: String(Math.floor(cents / 100)), nanos: (cents % 100) * 1e7 });

export function fiche(a, prix, version) {
	// chez les pays de l'euro, le prix exact ; ailleurs, celui que Google calcule
	const regions = Object.entries(prix.convertedRegionPrices ?? {}).map(([pays, p]) => ({
		regionCode: pays, availability: "AVAILABLE", price: EURO.includes(pays) && p.price?.currencyCode === "EUR" ? argent(a.cents) : p.price,
	}));
	const autres = prix.convertedOtherRegionsPrice ?? {};
	return {
		oneTimeProduct: {
			packageName: PAQUET, productId: a.id,
			listings: [{ languageCode: "fr-FR", title: a.nom.slice(0, 55), description: (a.piecettes ? `${a.piecettes.toLocaleString("fr-FR")} piécettes. ${a.desc}` : a.desc).slice(0, 200) }],
			purchaseOptions: [{
				purchaseOptionId: "achat", buyOption: { legacyCompatible: true }, regionalPricingAndAvailabilityConfigs: regions,
				...(autres.usdPrice && autres.eurPrice ? { newRegionsConfig: { usdPrice: autres.usdPrice, eurPrice: argent(a.cents), availability: "AVAILABLE" } } : {}),
			}],
		},
		updateMask: "listings,purchaseOptions", regionsVersion: { version }, allowMissing: true,
	};
}

async function passe() {
	const s = JSON.parse(process.env.GOOGLE);
	const b = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
	const t = Math.floor(Date.now() / 1000);
	const corps = `${b({ alg: "RS256", typ: "JWT" })}.${b({ iss: s.client_email, scope: "https://www.googleapis.com/auth/androidpublisher", aud: "https://oauth2.googleapis.com/token", iat: t, exp: t + 3600 })}`;
	const r = await fetch(`${JETONS}/token`, { method: "POST", body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion: `${corps}.${createSign("RSA-SHA256").update(corps).sign(s.private_key, "base64url")}` }) });
	if (!r.ok) throw new Error(`Google refuse la clé du compte de service (${r.status}).`);
	return (await r.json()).access_token;
}

if (!process.env.GOOGLE) {
	console.log("Il manque la clé du compte de service (secret GOOGLE_PLAY_COMPTE). Voir docs/GALERIE.md.");
	process.exit(1);
}
const jeton = await passe();
const demander = async (chemin, corps) => {
	const r = await fetch(`${API}/androidpublisher/v3/applications/${PAQUET}${chemin}`, { method: "POST", headers: { Authorization: `Bearer ${jeton}`, "Content-Type": "application/json" }, body: JSON.stringify(corps) });
	const d = await r.json().catch(() => ({}));
	if (!r.ok) throw new Error(`${chemin} : ${r.status} ${d.error?.message ?? ""}`);
	return d;
};
// un appel par prix, pas par article
const prix = {};
for (const c of new Set(articles.map((a) => a.cents))) prix[c] = await demander("/pricing:convertRegionPrices", { price: argent(c) });
const version = Object.values(prix)[0].regionVersion?.version;
if (!version) throw new Error("Google n'a pas donné la version de ses pays.");
const demandes = articles.map((a) => fiche(a, prix[a.cents], version));
for (const a of articles) console.log(`${a.id.padEnd(18)} ${(a.cents / 100).toFixed(2).replace(".", ",").padStart(6)} €  ${a.nom}`);
if (!envoyer) {
	console.log(`\n${articles.length} articles prêts pour ${PAQUET}. Rien n'a été envoyé : relance avec --envoyer.`);
	process.exit(0);
}
await demander("/oneTimeProducts:batchUpdate", { requests: demandes });
await demander("/oneTimeProducts/-/purchaseOptions:batchUpdateStates", { requests: articles.map((a) => ({ activatePurchaseOptionRequest: { packageName: PAQUET, productId: a.id, purchaseOptionId: "achat" } })) });
console.log(`\n${articles.length} articles en vente pour ${PAQUET}.`);
