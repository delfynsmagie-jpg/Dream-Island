class_name Appareil
extends RefCounted
## Ce que vaut ce téléphone : mémoire, puce graphique, processeur, écran. On en tire un conseil, jamais une obligation.

## Puces par famille : [mot reconnu, [[à partir de ce numéro, note], …]]. 0 : modeste ; 1 : moyenne ; 2 : puissante.
const PUCES := [
	["immortalis", [[0, 2.0]]],
	["adreno", [[0, 0.0], [613, 0.7], [630, 1.4], [660, 1.8], [700, 0.0], [710, 1.0], [720, 1.8], [730, 2.0]]],
	["mali-g", [[0, 0.0], [57, 0.8], [71, 1.0], [77, 1.5], [310, 0.2], [510, 0.8], [610, 1.5], [710, 2.0]]],
	["mali", [[0, 0.0]]],
	["xclipse", [[0, 1.0], [900, 2.0]]],
	["powervr", [[0, 0.0]]],
	["img", [[0, 0.3]]],
	["apple", [[0, 1.6]]],
]


static func gpu_note(name_: String) -> float:
	## Note d'une puce graphique d'après son nom ; 1 si on ne la connaît pas.
	var s := name_.to_lower().replace("(tm)", "").replace("  ", " ")
	for f: Array in PUCES:
		var at := s.find(f[0])
		if at < 0:
			continue
		var n := ""
		for ch in s.substr(at + String(f[0]).length()):
			if ch >= "0" and ch <= "9":
				n += ch
			elif n != "":
				break
		var out: float = f[1][0][1]
		for x: Array in f[1]:
			if int(n) >= int(x[0]):
				out = x[1]
		return out
	return 1.0


static func score(gpu: String, ram_mb: int, cores: int, pixels: int) -> float:
	var k := gpu_note(gpu)
	if ram_mb > 0:
		k += -0.8 if ram_mb < 3200 else (0.0 if ram_mb < 5400 else (0.15 if ram_mb < 7200 else 0.3))
	if cores > 0 and cores < 6:
		k -= 0.4
	if pixels > 3300000:
		k -= 0.2                         # beaucoup plus de points à dessiner
	return k


static func advise(k: float) -> int:
	## 0 : Économique, 1 : Normal, 2 : Ultra.
	return 0 if k < 0.45 else (2 if k >= 1.9 else 1)


static func facts() -> Dictionary:
	var mem: Dictionary = OS.get_memory_info()
	var s := DisplayServer.screen_get_size()
	return {"gpu": RenderingServer.get_video_adapter_name(), "ram": int(maxi(int(mem.get("physical", 0)), 0) / 1048576), "cores": OS.get_processor_count(), "w": maxi(s.x, s.y), "h": mini(s.x, s.y), "hz": DisplayServer.screen_get_refresh_rate(), "api": RenderingServer.get_video_adapter_api_version()}


static func best() -> int:
	var f := facts()
	return advise(score(f.gpu, f.ram, f.cores, int(f.w) * int(f.h)))


static func text() -> String:
	## « Adreno 640, 8 Go de mémoire, écran 2400 × 1080 à 60 images par seconde ».
	var f := facts()
	var out := PackedStringArray([String(f.gpu).replace("(TM) ", "") if f.gpu != "" else "puce inconnue"])
	if f.ram > 0:
		out.append("%d Go de mémoire" % ceili(f.ram / 1024.0))
	out.append("écran %d × %d%s" % [f.w, f.h, " à %d Hz" % roundi(f.hz) if f.hz > 0.0 else ""])
	return ", ".join(out)
