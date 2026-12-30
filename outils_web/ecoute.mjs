// ecoute.mjs url secondes : ouvre le jeu comme un téléphone, touche l'écran une fois, et écoute ce qui sort vraiment des haut-parleurs.
// Sert à savoir tout de suite si la version iPhone redevient muette. « ENTENDU oui » ou « ENTENDU non ».
import { chromium } from 'playwright-core';
const [,, url, secs = '90'] = process.argv;
const b = await chromium.launch({ executablePath: process.env.CHROME || '/usr/bin/google-chrome', args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--no-sandbox'] });
const c = await b.newContext({ viewport: { width: 844, height: 390 }, deviceScaleFactor: 1, hasTouch: true, isMobile: true });
const p = await c.newPage();
const t0 = Date.now();
const s = () => ((Date.now() - t0) / 1000).toFixed(0) + ' s';
p.on('pageerror', (e) => console.log(s(), '[page]', e.message.slice(0, 200)));
await p.addInitScript(() => {
	const ecoute = [];
	const avant = AudioNode.prototype.connect;
	AudioNode.prototype.connect = function (d, ...r) {
		if (d instanceof AudioDestinationNode) {
			let x = ecoute.find((x) => x.c === d.context);
			if (!x) { const a = d.context.createAnalyser(); a.fftSize = 16384; x = { a, c: d.context }; ecoute.push(x); }
			avant.call(this, x.a);
		}
		return avant.call(this, d, ...r);
	};
	window.__fort = () => ecoute.map(({ a, c }) => { const t = new Float32Array(a.fftSize); a.getFloatTimeDomainData(t); let m = 0; for (const v of t) m = Math.max(m, Math.abs(v)); return [c.state, +m.toFixed(4)]; });
});
await p.goto(url);
let touche = 0, fort = 0;
while ((Date.now() - t0) / 1000 < +secs) {
	await p.waitForTimeout(3000);
	const r = await p.evaluate(() => ({ son: window.__fort(), pret: document.getElementById('accueil').hidden, memoire: globalThis.memoire_sons || 0 })).catch(() => null);
	if (!r) continue;
	console.log(s(), JSON.stringify(r));
	for (const [, m] of r.son) if (touche > 3) fort = Math.max(fort, m);
	if (r.pret && ++touche === 3) { await p.touchscreen.tap(422, 200); console.log(s(), '-- premier toucher'); }
}
await b.close();
console.log(`ENTENDU ${fort > 0.003 ? 'oui' : 'non'} (${fort})`);
process.exit(fort > 0.003 ? 0 : 1);
