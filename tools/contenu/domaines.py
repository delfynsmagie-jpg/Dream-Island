"""Les sept grands ouvrages de la 0.25 : leur fiche, leur prix, leur temps de travaux, et la salle du restaurant. Se relance sans rien doubler.
python3 tools/contenu/domaines.py"""
import json, os

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
lire = lambda n: json.load(open(os.path.join(D, n), encoding="utf-8"))
def ecrire(n, d): json.dump(d, open(os.path.join(D, n), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

B, I = lire("batiments.json"), lire("interieurs.json")
def ouvrage(k, nom, art, chapeau, niv, prix, mat, temps, desc): B[k] = dict(nom=nom, article=art, chapeau=chapeau, tenancier="", niv=niv, prix=prix, mat=mat, temps=temps, heures=[0, 24], desc=desc)
ouvrage("cabane", "Cabane dans les arbres", "la", "cupule de gland", 7, 2600, dict(bois=34, branche=20, fibre=16), 540, "Une échelle, un plancher rond, et une petite pièce rien qu'à toi, tout en haut. Tu la meubles comme tu veux. Il y a même une balançoire.")
ouvrage("skatepark", "Skatepark", "le", "casque", 8, 3200, dict(caillou=40, bois=14, minerai=8), 600, "Deux grandes rampes, une bosse et une barre. Prends ta planche, enchaîne les figures, et bats ton record.")
ouvrage("piscine", "Piscine", "la", "chapeau de paille", 9, 4200, dict(caillou=44, argile=26, minerai=6), 720, "Un bassin, un plongeoir, des transats, et surtout un très grand toboggan. L'eau est toujours à la bonne température.")
ouvrage("montgolfiere", "Montgolfière", "la", "haut-de-forme", 12, 6500, dict(fibre=60, bois=26, cristal=1), 900, "Une nacelle en osier et un ballon rayé. On monte au-dessus de l'île, et l'on redescend en parachute.")
ouvrage("ecurie", "Écurie", "l'", "chapeau de cow-boy", 13, 7000, dict(bois=56, caillou=24, fibre=24), 900, "Un poney à monter, et un coin bien chaud pour les bébés animaux. Ça sent le foin et la carotte.")
ouvrage("restaurant", "Mon restaurant", "le", "toque", 17, 12000, dict(bois=48, caillou=40, argile=30, minerai=12), 1200, "Six tables, une cuisine, et ta carte à toi. Les habitants viennent manger ce que tu sais cuisiner.")
ouvrage("reserve", "Réserve", "la", "casque d'explorateur", 21, 16000, dict(bois=80, caillou=50, fibre=40, cristal=2), 1500, "Un grand enclos, une mare et un abri. Remplis la mangeoire : des animaux sauvages viennent s'installer, l'un après l'autre.")
I["restaurant"] = {
    "taille": "XL", "papier": 23, "sol": 6, "rideaux": "#d9584f", "teintes": ["#d9584f", "#b98a5e", "#ffe3a0"], "fenetres": [[150, 2], [210, 1]], "murs": [["ardoise", 128, 1.35]],
    "props": [["bar", -3.35, -2.05, 18], ["fourneau", -3.95, -3.35, 18], ["fourneau", -2.15, -4.05, 6], ["tabouret_bar", -4.05, -1.1, 0], ["tabouret_bar", -3.2, -1.3, 0], ["tabouret_bar", -2.35, -1.55, 0]],
    "meubles": [m for x, z in ((0.75, -2.55), (3.55, -2.15), (1.95, -0.15), (4.75, 0.15), (0.05, 1.75), (3.25, 1.95)) for m in (["table_rustique", x, z, 0, 0], ["chaise_rustique", round(x - 0.72, 2), z, 90, 0], ["chaise_rustique", round(x + 0.72, 2), z, -90, 0])]
    + [["cheminee", 0.0, -4.35, 0, 0], ["lampe_reve", -5.35, 0.75, 40], ["monstera", 5.35, -1.65, 0], ["gramophone", -4.85, 1.55, 60], ["tapis_rustique", -2.35, 0.85, 0], ["tonneau", -5.25, -1.35, 0]],
    "tenancier": [-3.65, -2.8, 18], "clients": [[0.03, -2.55, 90], [4.27, -2.15, -90], [2.67, -0.15, -90], [0.77, 1.75, -90], [2.53, 1.95, 90]],
    "actions": [["resto", -1.45, -2.15, 1.35, "Ton restaurant", "restaurant"]], "marche": 0.3}
ecrire("batiments.json", B); ecrire("interieurs.json", I); print("ouvrages :", ", ".join(k for k in ("cabane", "skatepark", "piscine", "montgolfiere", "ecurie", "restaurant", "reserve") if k in B))
