"""La Maison des marchands (« pension » dans les fichiers) : fiche du batiment et plan de la salle commune. Se relance sans rien doubler.
  python3 tools/contenu/pension.py"""
import json, os

D = os.path.join(os.path.dirname(__file__), "..", "..", "data")
lire = lambda n: json.load(open(os.path.join(D, n), encoding="utf-8"))
def ecrire(n, d): open(os.path.join(D, n), "w", encoding="utf-8").write(json.dumps(d, ensure_ascii=False, indent=1))

B, I = lire("batiments.json"), lire("interieurs.json")
B["pension"] = dict(nom="Maison des marchands", article="la", chapeau="trois chapeaux empilés", tenancier="", niv=1, prix=0, mat={},
                    desc="Les marchands y rentrent le soir. Chacun a sa chambre, sa boîte aux lettres, et son crochet pour le chapeau.", heures=[0, 24])
I["pension"] = {
    "taille": "XL", "papier": 4, "sol": 1, "rideaux": "#e8566a", "teintes": ["#c8794a", "#c79a6b", "#ffe3a0"], "fenetres": [[150, 1], [210, 1]], "props": [],
    "meubles": [["cheminee", 0.0, -3.55, 0], ["tapis_rustique", 0.0, -1.15, 0], ["canape_rustique", -2.05, -1.25, 62], ["canape_rustique", 2.05, -1.25, -62], ["table_souche", 0.0, -1.15, 0],
                ["bibliotheque_haute", -3.55, -2.75, 42], ["piano", 3.45, -2.75, -42], ["lampe_rustique", -1.75, -3.10, 0], ["lampe_rustique", 1.75, -3.10, 0],
                ["table_rustique", -3.70, 1.10, 90], ["chaise_rustique", -3.70, 0.25, 0], ["chaise_rustique", -3.70, 1.95, 180], ["table_rustique", 3.70, 1.10, 90], ["chaise_rustique", 3.70, 0.25, 0], ["chaise_rustique", 3.70, 1.95, 180],
                ["horloge_pied", -4.85, -0.75, 78], ["monstera", 4.85, -0.85, 0], ["cactus", -4.75, 2.65, 0]],
    "tenancier": [0, 0, 0], "accueil": [-3.55, 3.15, 62],
    "clients": [[-0.95, -2.35, 20], [0.95, -2.35, -20], [-1.15, -0.05, 150], [1.15, -0.05, 210], [-2.75, 1.10, 90], [2.75, 1.10, 270], [0.0, -2.45, 0], [2.65, -2.0, 130], [-2.65, -2.0, 230]],
    "actions": []}
ecrire("batiments.json", B); ecrire("interieurs.json", I); print("pension")
