"""Les hotes des lieux a part : ceux qui nous accueillent a la Piste Etincelle, dans le vaisseau de minuit et dans les nuages.
Un modele deja la, un autre pelage, un autre ciel, une autre garde-robe. Ils n'habitent nulle part sur l'ile : leurs fiches
sont a part, dans data/hotes.json.

Usage : python3 tools/art/hotes.py
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import animaux as an  # noqa: E402
import citadins as ci  # noqa: E402
import villageois as vi  # noqa: E402
from animaux import BRIDE, ROOT, face_texture  # noqa: E402

T = lambda a, b, c, **k: dict(a=a, b=b, c=c, **k)

HOTES = {
    "pirouette": dict(base="safran", nom="Pirouette", metier="tient le registre des courses", couleur="#F0559A", dos="#FBC4DC", sombre="#8E3F78", teintes={"#F5A24E": "#FBC4DC", "#5A3230": "#8E3F78", "#FFF6E8": "#FFFFFF"}, ciel=["#FFE08A", "#FF8FB1", "#B66CF0", "#4FC3F0"], visage=dict(iris="#4FA8E0", sourcil="#8E3F78", cil="#4a1f40"), echelle=1.02, voix=(1.26, 0.24),
                      tenue=dict(haut=T("#4FC3F0", "#FFFFFF", "#FFE08A", p="rayures", pc="#FFFFFF", scale=6), bas=T("#5B4BB5", "#FFE08A", "#FF8FB1"), chaussures=T("#FF8FB1", "#FFFFFF", "#FFE08A"))),
    "rustine": dict(base="zephyr", nom="Rustine", metier="répare, ajuste et vend de quoi rouler", couleur="#2FA58C", dos="#EAF8F0", sombre="#2F8F7A", teintes={"#33344A": "#2F8F7A", "#FCFAF7": "#EAF8F0"}, ciel=["#C8F7C5", "#5FD3B0", "#3E9BD0", "#7A66F2"], visage=dict(iris="#F0A03C", sourcil="#2F8F7A", cil="#1f4a42"), echelle=1.04, voix=(0.92, 0.20),
                    tenue=dict(haut=T("#FF9E5E", "#FFFFFF", "#5B4BB5", p="etoiles", pc="#FFE08A", scale=7), bas=T("#3E4560", "#2C3148", "#FF9E5E"))),
    "duvet": dict(base="pepin", nom="Duvet", metier="chef de quai, à la gare des nuages", couleur="#6FA8E8", dos="#F4FAFF", sombre="#8FB4E6", teintes={"#FFC83D": "#CFE3FF"}, ciel=["#FFF3C4", "#BFE3FF", "#8FB4F5", "#B7A6F2"], visage=dict(iris="#5B6FD0", sourcil="#8FB4E6", cil="#3a4a7a"), echelle=1.04, voix=(1.32, 0.24),
                  tenue=dict(foulard=T("#5E7FD8", "#5E7FD8", "#FFE08A"), chapeau=T("#4F6BC9", "#33458F", "#FFE08A"))),
    "zouf": dict(base="ondine", nom="Capitaine Zouf", metier="pilote le vaisseau de minuit", couleur="#3FC08A", dos="#B4F2BC", sombre="#3FA878", teintes={"#FFB9CB": "#B4F2BC", "#FFE9EF": "#F2FFDC", "#E8799B": "#3FA878", "#F598B2": "#7FDDA0"}, ciel=["#D6FF8A", "#5FE0C0", "#5A7BF0", "#B05CF0"], visage=dict(iris="#7A3FD0", sourcil="#3FA878", cil="#1f4a3a", joue="#ffd08a", bouche="#2f6a58"), echelle=0.98, voix=(0.84, 0.42),
                 tenue=dict(haut=T("#3A3570", "#8FE8FF", "#FFE08A", p="etoiles", pc="#FFE08A", scale=8))),
    "edredon": dict(base="honore", nom="Édredon", metier="arbitre de l'arène Boum", couleur="#4F8FE0", dos="#A9C6EE", sombre="#6A8FCB", teintes={"#F0D2A8": "#F4F8FF", "#C08A5C": "#6A8FCB"}, ciel=["#FFE08A", "#FF9E7A", "#E0574E", "#4F8FE0"], visage=dict(iris="#E0574E", sourcil="#4F72B0", cil="#22304f", bouche="#4a3a5e"), echelle=1.08, voix=(0.72, 0.18),
                    tenue=dict(foulard=T("#E0574E", "#FFFFFF", "#4F8FE0", p="rayures", pc="#FFFFFF", scale=6), chapeau=T("#4F8FE0", "#FFFFFF", "#E0574E"))),
    "chandelle": dict(base="grisou", nom="Dame Chandelle", metier="gouvernante du manoir des Ombres", couleur="#8F6BD8", dos="#8E7CC4", sombre="#54448C", teintes={"#F6F1EC": "#E9DEFF", "#5A5F7E": "#54448C"}, ciel=["#FFC46B", "#E58A3C", "#8F6BD8", "#3A2F6E"], visage=dict(iris="#F2A03C", sourcil="#3F326E", cil="#241b45", joue="#f0a0c0"), echelle=1.02, voix=(1.08, 0.30),
                      tenue=dict(haut=T("#FFF4E4", "#E58A3C", "#3A2F5E"), gilet=T("#3A2F5E", "#E58A3C", "#FFC46B", p="rayures", pc="#54448C", scale=9), noeud=T("#E58A3C", "#FFC46B", "#3A2F5E"), chapeau=T("#3A2F5E", "#E58A3C", "#FFC46B"))),
    "ressort": dict(base="clapotine", nom="Ressort", metier="entraîne tout ce qui saute", couleur="#F08A3C", dos="#FFC25C", sombre="#E58A3C", teintes={"#FBF3C9": "#FFF6DE", "#4F9A5E": "#E58A3C", "#6AAE5C": "#F2A046"}, ciel=["#FFF3C4", "#FFD166", "#F08A3C", "#4FA8E0"], visage=dict(iris="#4FA8E0", sourcil="#D9762E", cil="#5a3418", bouche="#8a4a2f"), echelle=1.04, voix=(1.42, 0.36),
                    tenue=dict(haut=T("#4FA8E0", "#FFFFFF", "#F0705E", p="rayures", pc="#FFFFFF", scale=6), tutu=T("#F0705E", "#FFFFFF", "#FFD166"), chapeau=T("#F0705E", "#FFFFFF", "#FFD166"))),
    # sur la mer, sur l'ilot aux enigmes, a l'aeroport et a la boutique
    "bourlingue": dict(base="colvert", nom="Capitaine Bourlingue", metier="commande La Bonne Affaire", couleur="#2F7F86", dos="#F3F5FA", sombre="#F2963C", teintes={"#2A7058": "#DCE6F2"}, ciel=["#FFE0A0", "#F2A65C", "#2F9AA8", "#24507A"], visage=dict(iris="#2F7F86", sourcil="#8FA3BE", cil="#22304f"), echelle=1.12, voix=(0.66, 0.26),
                       tenue=dict(manteau=T("#24507A", "#FFD35C", "#FFFFFF"), noeud=T("#E8566A", "#FFFFFF", "#FFD35C"), chapeau=T("#24507A", "#FFFFFF", "#FFD35C"))),
    "rebus": dict(base="pepin", nom="Maître Rébus", metier="garde l'Îlot aux Énigmes", couleur="#8F6BD8", dos="#A78BD6", sombre="#5E4A96", teintes={"#FFC83D": "#EADFFB"}, ciel=["#FFD98A", "#F08AB0", "#8F6BD8", "#3A2F6E"], visage=dict(iris="#F2A03C", sourcil="#5E4A96", cil="#241b45", joue="#f0a0c0"), echelle=1.10, voix=(0.88, 0.32),
                  tenue=dict(foulard=T("#F2C94C", "#5E4A96", "#FFFFFF", p="etoiles", pc="#5E4A96", scale=6), chapeau=T("#3A2F5E", "#F2C94C", "#FFFFFF"))),
    "altair": dict(base="sirius", nom="Commandant Altaïr", metier="pilote, et instructeur de l'aéroport", couleur="#C0713C", dos="#E9D2AC", sombre="#A5714A", teintes={"#383F5E": "#A5714A", "#EEF1F8": "#FFF8EA"}, ciel=["#FFE2A8", "#F6A85C", "#5FB6D6", "#3E6FB0"], visage=dict(iris="#3E8FD0", sourcil="#8A5A38", cil="#4a2f20"), echelle=1.06, voix=(0.80, 0.22),
                   tenue=dict(haut=T("#A8653E", "#F3E2C0", "#FFD35C"), bas=T("#5B4B3E", "#3E342C", "#FFD35C"), foulard=T("#FFF8EA", "#FFF8EA", "#E8566A"))),
    "boulonne": dict(base="samare", nom="Boulonne", metier="répare tout ce qui vole", couleur="#3FA38E", dos="#7CC7B6", sombre="#3E8577", teintes={"#FFEBD2": "#F2FFFA"}, ciel=["#D6FFF0", "#7CD8C0", "#F2A046", "#C8553D"], visage=dict(iris="#F08A3C", sourcil="#3E8577", cil="#1f4a42"), echelle=1.00, voix=(1.22, 0.34),
                     tenue=dict(haut=T("#F08A3C", "#FFFFFF", "#FFD35C"), bas=T("#F08A3C", "#C86A28", "#FFD35C"), chaussures=T("#4A4766", "#FFFFFF", "#FFD35C"), chapeau=T("#F08A3C", "#FFFFFF", "#4A4766"))),
    "nuagine": dict(base="brume", nom="Nuagine", metier="parle aux avions, dans la tour", couleur="#5B9BE0", dos="#FBE3EC", sombre="#E8B4C8", teintes={"#E0D4E4": "#F3BFD2"}, ciel=["#FFF3C4", "#FFC4D6", "#8CC4F4", "#6E7FE0"], visage=dict(iris="#5B6FE0", sourcil="#D98FA8", cil="#5a3448"), echelle=1.02, voix=(1.30, 0.26),
                    tenue=dict(haut=T("#5B9BE0", "#FFFFFF", "#FFD35C"), tablier=T("#FFFFFF", "#5B9BE0", "#FFD35C"), chapeau=T("#5B9BE0", "#FFFFFF", "#FFD35C"))),
    "opaline": dict(base="truffe", nom="Opaline", metier="tient la Galerie des Merveilles", couleur="#C77BD0", dos="#F6D3EC", sombre="#C98CC0", teintes={"#F0A8A6": "#E8A6D4"}, ciel=["#FFF0C8", "#F7B6DA", "#B58CF0", "#5F6FE8"], visage=dict(iris="#8F5BE0", sourcil="#B070B0", cil="#4a2550", bouche="#a0506e"), echelle=1.04, voix=(1.16, 0.28),
                    tenue=dict(haut=T("#4A3A86", "#FFE9A8", "#F7B6DA"), bas=T("#F7B6DA", "#4A3A86", "#FFE9A8"), chapeau=T("#4A3A86", "#F7B6DA", "#FFE9A8"))),
    # au Circuit Etincelle : les voitures, puis les motos
    "klaxon": dict(base="biscotte", nom="Klaxon", metier="inscrit les pilotes de voiture", couleur="#E0574E", dos="#C9684A", sombre="#74322A", teintes={"#8A5B45": "#74322A", "#FBF4EA": "#F6D3B0"}, ciel=["#FFE3A0", "#FF9E6A", "#F2564E", "#3F8FE0"], visage=dict(iris="#3F8FE0", sourcil="#5e2a22", cil="#3a1f1a", cils=1), echelle=1.08, voix=(0.80, 0.26),
                   tenue=dict(haut=T("#3F8FE0", "#FFFFFF", "#FFC23D"), chapeau=T("#F2564E", "#FFC23D", "#FFFFFF"))),
    "cambouis": dict(base="eucalypte", nom="Cambouis", metier="répare les bolides, et vend de quoi piloter", couleur="#5E6E96", dos="#8FA6C4", sombre="#4A5A7E", teintes={"#F4F1F5": "#EAF0F8"}, ciel=["#D8ECFB", "#8FC4EE", "#F2A046", "#4A5A7E"], visage=dict(iris="#F2A046", sourcil="#4A5A7E", cil="#26304a"), echelle=1.02, voix=(0.74, 0.08),
                     tenue=dict(haut=T("#FFC23D", "#FFFFFF", "#F2564E"), bas=T("#F2564E", "#B8403A", "#FFC23D"))),
    "bequille": dict(base="sorbier", nom="Béquille", metier="inscrit les pilotes de moto", couleur="#3FA38E", dos="#D9A066", sombre="#6E4630", teintes={"#FCEBD3": "#FFF1DC"}, ciel=["#FFE9B8", "#F5B45E", "#E8663F", "#3FA38E"], visage=dict(iris="#3FA38E", sourcil="#6E4630", cil="#3b2620"), echelle=1.06, voix=(0.96, 0.18),
                     tenue=dict(haut=T("#3A3F5C", "#F6DFB8", "#E8663F"), bas=T("#4F6FA8", "#38507E", "#FFC23D"), foulard=T("#E8663F", "#E8663F", "#FFF1DC"))),
    "petarade": dict(base="caramel", nom="Pétarade", metier="fait briller les motos, et vend de quoi rouler", couleur="#E8663F", dos="#5A5470", sombre="#38334C", teintes={"#FFF3DC": "#F6E9F2"}, ciel=["#FFE08A", "#FF9A5C", "#E0567E", "#5A5470"], visage=dict(iris="#E0567E", sourcil="#38334C", cil="#221e30", cils=2), echelle=1.02, voix=(1.12, 0.32),
                     tenue=dict(haut=T("#FFFFFF", "#E8663F", "#3A3F5C", p="rayures", pc="#E8663F", scale=7), bas=T("#3A3F5C", "#262A42", "#FFC23D"), foulard=T("#E0567E", "#E0567E", "#FFF1DC"))),
    # au Stade : l'arbitre
    "crampon": dict(base="boreal", nom="Crampon", metier="arbitre du Stade, et tient le sifflet", couleur="#4F8FE0", dos="#3A3F66", sombre="#2A2E4E", teintes={}, ciel=["#FFF0C8", "#8FD08A", "#4F8FE0", "#F0705E"], visage=dict(iris="#4F8FE0", sourcil="#2A2E4E"), echelle=1.02, voix=(1.16, 0.16),
                    tenue=dict(noeud=T("#F0705E", "#F0705E", "#FFD35C"), monocle=T("#FFD35C", "#FFD35C", "#FFD35C"), chapeau=T("#4F8FE0", "#FFFFFF", "#FFD35C"))),
    # au jardin du labyrinthe
    "romarin": dict(base="quasar", nom="Romarin", metier="taille les haies du labyrinthe", couleur="#5FA457", dos="#9DB56A", sombre="#5C7A45", teintes={}, ciel=["#FFF3C4", "#BFE3A0", "#6FB35C", "#E8889E"], visage=dict(iris="#5C8F3E", sourcil="#5C7A45", cil="#2c3a1e"), echelle=1.03, voix=(0.98, 0.20),
                    tenue=dict(haut=T("#6FB35C", "#FFF6E2", "#FFD35C"), lunettes=T("#8A5B3A", "#8A5B3A", "#8A5B3A"), noeud=T("#E8566A", "#E8566A", "#FFF6E2"), chapeau=T("#F2D08A", "#E8566A", "#FFF6E2"))),
    # les quatorze maisons de jeux de la ville (voir Maisons)
    "flair": dict(base="praline", nom="Inspectrice Flair", metier="enquête sur tous les chapeaux disparus", couleur="#8A5A3A", dos="#C9A27C", sombre="#7A5238", teintes={}, ciel=["#FFE9B8", "#E9B872", "#B5483E", "#5A4636"], visage=dict(iris="#3E8E86", sourcil="#7A5238", cil="#3b2620"), echelle=1.06, voix=(1.20, 0.26),
                  tenue=dict(haut=T("#8A5A3A", "#F6EAD6", "#B5483E", p="carreaux", pc="#6E4630", scale=7), tablier=T("#B5483E", "#F6EAD6", "#FFD35C"), chapeau=T("#5A4636", "#B5483E", "#F6EAD6"))),
    "flocon": dict(base="nimbus", nom="Flocon", metier="secoue la Boule à Neige, et arbitre", couleur="#5FA9E0", dos="#F4FAFF", sombre="#8FB4D8", teintes={}, ciel=["#FFFFFF", "#CFEBFF", "#8CC4F4", "#5B6FE0"], visage=dict(iris="#4F8FE0", sourcil="#8FB4D8", cil="#33425e"), echelle=1.06, voix=(1.10, 0.28),
                   tenue=dict(noeud=T("#F0705E", "#F0705E", "#FFFFFF"))),
    "satin": dict(base="garance", nom="Madame Satin", metier="lance la mode, et la rattrape", couleur="#D9468A", dos="#B04A9E", sombre="#F2B84B", teintes={}, ciel=["#FFE3F0", "#FF9EC8", "#D9468A", "#6B3FA0"], visage=dict(iris="#D9468A", sourcil="#6B3FA0", cil="#3a1f4a"), echelle=1.04, voix=(1.14, 0.34),
                  tenue=dict(tutu=T("#FFD6E8", "#FFFFFF", "#F2B84B"), foulard=T("#F2B84B", "#FFFFFF", "#D9468A"))),
    "tempo": dict(base="pistache", nom="Tempo", metier="fait tourner les disques, et les têtes", couleur="#8F5BE0", dos="#B58CF0", sombre="#6B3FC0", teintes={}, ciel=["#FFE08A", "#FF7FB0", "#8F5BE0", "#3A2F8E"], visage=dict(iris="#FF7FB0", sourcil="#6B3FC0", cil="#2a1b52"), echelle=1.05, voix=(0.94, 0.36),
                  tenue=dict(haut=T("#FF7FB0", "#FFE08A", "#7FE0F5", p="etoiles", pc="#FFE08A", scale=7), noeud=T("#7FE0F5", "#7FE0F5", "#FFE08A"), bas=T("#3A2F6E", "#FF7FB0", "#FFE08A"), chapeau=T("#3A2F6E", "#FF7FB0", "#FFE08A"))),
    "marmite": dict(base="cumin", nom="Chef Marmite", metier="crie les commandes, goûte tout", couleur="#E8664F", dos="#F2C48A", sombre="#C98A4E", teintes={}, ciel=["#FFF0C8", "#FFC46B", "#E8664F", "#A83E3E"], visage=dict(iris="#8A5A3A", sourcil="#A56A3A", cil="#3b2620"), echelle=1.10, voix=(0.82, 0.34),
                    tenue=dict(haut=T("#FFFFFF", "#E8664F", "#F2B84B"), tablier=T("#FFFFFF", "#E8664F", "#F2B84B"), chapeau=T("#FFFFFF", "#E8664F", "#F2B84B"))),
    "paillasson": dict(base="octave", nom="Monsieur Paillasson", metier="concierge des Hauts-de-Forme", couleur="#3F4C8C", dos="#B7C2DC", sombre="#8494B6", teintes={}, ciel=["#FFE9C8", "#F2B6C8", "#8C79C8", "#3F4C8C"], visage=dict(iris="#3F4C8C", sourcil="#8494B6", cil="#26304a"), echelle=1.00, voix=(0.64, 0.12),
                       tenue=dict(haut=T("#FFFFFF", "#F2C14E", "#3F4C8C"), gilet=T("#3F4C8C", "#F2C14E", "#D9709A", p="rayures", pc="#55639F", scale=9), noeud=T("#D9709A", "#D9709A", "#F2C14E"), bas=T("#3F4C8C", "#2E3768", "#F2C14E"), chapeau=T("#3F4C8C", "#F2C14E", "#D9709A"))),
    "tabouret": dict(base="ventose", nom="Maestro Tabouret", metier="joue, et s'arrête quand on s'y attend le moins", couleur="#C9485B", dos="#A9C98A", sombre="#7FA564", teintes={}, ciel=["#FFF0C8", "#FFC9A8", "#C9485B", "#5A3A6E"], visage=dict(iris="#8F5BE0", sourcil="#6E9455", cil="#2c3a1e"), echelle=1.08, voix=(0.72, 0.22),
                     tenue=dict(gilet=T("#C9485B", "#FFD35C", "#FFFFFF"), foulard=T("#FFFFFF", "#FFFFFF", "#FFD35C"), chapeau=T("#3A2F5E", "#C9485B", "#FFD35C"))),
    "rigole": dict(base="tamaris", nom="Rigole", metier="relève les quilles, et range les boules par couleur", couleur="#5B6FE0", dos="#FFFFFF", sombre="#3F4A78", teintes={}, ciel=["#FFF3C4", "#FF9E7A", "#F0705E", "#5B6FE0"], visage=dict(iris="#F0705E", sourcil="#3F4A78", cil="#232c47"), echelle=1.06, voix=(0.96, 0.28),
                   tenue=dict(haut=T("#F0705E", "#FFFFFF", "#FFD35C", p="rayures", pc="#FFFFFF", scale=5), bas=T("#5B6FE0", "#4455B8", "#FFD35C"), foulard=T("#FFD35C", "#FFD35C", "#FFFFFF"), chapeau=T("#F0705E", "#FFFFFF", "#5B6FE0"))),
    "paquerette": dict(base="eglantine", nom="Pâquerette", metier="tond le mini-golf, surtout avec les dents", couleur="#63B060", dos="#FFF9EC", sombre="#C99A6E", teintes={}, ciel=["#FFF6C8", "#C8EFA0", "#6FC07A", "#4FA8E0"], visage=dict(iris="#63B060", sourcil="#B58A5E", cil="#4a3a26"), echelle=1.05, voix=(1.02, 0.44),
                       tenue=dict(haut=T("#63B060", "#FFFFFF", "#F2B84B", p="carreaux", pc="#8CCB7E", scale=7), tablier=T("#FFF6E2", "#F0705E", "#F2B84B"), chapeau=T("#F2D08A", "#F0705E", "#FFFFFF"))),
    "glissade": dict(base="brume", nom="Glissade", metier="lisse la glace, et ramasse ceux qui tombent", couleur="#4FA8E0", dos="#EAF6FF", sombre="#A9D0EE", teintes={}, ciel=["#FFFFFF", "#D2F0FF", "#7FC6F2", "#6E7FE0"], visage=dict(iris="#4FA8E0", sourcil="#8FB8DA", cil="#2f4460"), echelle=1.06, voix=(1.28, 0.22),
                     tenue=dict(haut=T("#F0705E", "#FFFFFF", "#4FA8E0", p="flocons" if False else "etoiles", pc="#FFFFFF", scale=7), tablier=T("#4FA8E0", "#FFFFFF", "#F0705E"), chapeau=T("#4FA8E0", "#FFFFFF", "#F0705E"))),
    "verrou": dict(base="bergamote", nom="Professeur Verrou", metier="ferme tout à clé, puis cherche la clé", couleur="#4B3B8C", dos="#9A8ACB", sombre="#54448C", teintes={}, ciel=["#FFE08A", "#C79AF2", "#6B4FC0", "#2A2352"], visage=dict(iris="#E9A23C", sourcil="#3F326E", cil="#241b45"), echelle=1.05, voix=(0.86, 0.30),
                   tenue=dict(haut=T("#4B3B8C", "#E9A23C", "#FFE9A8", p="etoiles", pc="#E9A23C", scale=7), bas=T("#3A2F5E", "#2A2352", "#E9A23C"))),
    "cappucine": dict(base="biscotte", nom="Cappucine", metier="sert le chocolat, et range les pions", couleur="#4FA38B", dos="#F2DFC4", sombre="#8A5A3C", teintes={}, ciel=["#FFF3D8", "#F2C79A", "#C97B4E", "#4FA38B"], visage=dict(iris="#8A5A3C", sourcil="#7A4E34", cil="#3b2620"), echelle=1.06, voix=(0.98, 0.18),
                      tenue=dict(haut=T("#4FA38B", "#FFF1DC", "#C97B4E"), chapeau=T("#C97B4E", "#FFF1DC", "#4FA38B"))),
    "zoom": dict(base="eucalypte", nom="Zoom", metier="photographe, et chasseur de sourires", couleur="#E9709F", dos="#B9C0D8", sombre="#6E7698", teintes={}, ciel=["#FFF3C4", "#FFB6D0", "#8CC4F4", "#4F6FC8"], visage=dict(iris="#E9709F", sourcil="#6E7698", cil="#26304a"), echelle=1.05, voix=(1.06, 0.30),
                 tenue=dict(haut=T("#4F6FC8", "#FFFFFF", "#E9709F", p="rayures", pc="#FFFFFF", scale=6), bas=T("#3E4560", "#2C3148", "#E9709F"))),
    "truelle": dict(base="honore", nom="Truelle", metier="dirige le Grand Chantier, casque sur l'oreille", couleur="#F08A3C", dos="#B98A5E", sombre="#8A5E3C", teintes={}, ciel=["#FFF0C0", "#FFC94F", "#F08A3C", "#6E7698"], visage=dict(iris="#8A5E3C", sourcil="#6E4630", cil="#3b2620"), echelle=1.08, voix=(0.68, 0.24),
                    tenue=dict(foulard=T("#4F8FE0", "#FFFFFF", "#FFC23D", p="rayures", pc="#FFFFFF", scale=6), chapeau=T("#FFC23D", "#FFFFFF", "#F08A3C"))),
}


def teinter(m, t):
    if isinstance(m, str): return t.get(m, m)
    return type(m)(teinter(x, t) for x in m) if isinstance(m, (list, tuple)) else m


def fiches():
    out = {}
    for n, V in HOTES.items():
        A = {**vi.VILLAGEOIS, **an.ANIMAUX}[V["base"]]; B = {**A, "dos": V["dos"], "sombre": V["sombre"], "masque": V.get("masque", teinter(A["masque"], V["teintes"]))}; face_texture(n, B)
        v = {**BRIDE, **A["visage"], **V["visage"], "texture": "res://assets/textures/habitants/%s_visage.png" % n, "dos": V["dos"], "sombre": V["sombre"]}
        out[n] = dict(nom=V["nom"], metier=V["metier"], couleur=V["couleur"], modele="res://assets/models/%s.glb" % V["base"], echelle=V["echelle"], visage=v, ciel_couleurs=V["ciel"], voix=dict(hauteur=V["voix"][0], variation=V["voix"][1]), tenue={"echarpe_hiver": T(V["ciel"][1], V["ciel"][1], V["ciel"][0]), "collier_ete": T(V["ciel"][0], V["ciel"][1], "#FFFFFF", d=V["ciel"][2]), **V["tenue"]}, saisons={})
    json.dump(out, open(os.path.join(ROOT, "data", "hotes.json"), "w"), ensure_ascii=False, indent=1); print(list(out))


if __name__ == "__main__":
    fiches()
