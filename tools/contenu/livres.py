"""Livres de la bibliotheque : histoires originales, conseils et recettes glissees entre les pages. Ecrit data/livres.json."""
import json
import os

L = {}


def livre(id, titre, auteur, couleur, pages, recette="", niv=1):
    L[id] = dict(titre=titre, auteur=auteur, couleur=couleur, pages=pages, recette=recette, niv=niv)


livre("reveurs_1", "Les Rêveurs, tome 1", "Quasar", "#6b56b8", [
    "Bien avant les bateaux, les îles n'avaient pas de port. Elles n'avaient pas besoin qu'on vienne : elles allaient.",
    "On dit que chacune était née du sommeil d'une créature immense et douce, que les anciens appelaient un Rêveur. Tant qu'il dormait, l'île flottait.",
    "J'ai mesuré la nôtre. Elle dérive de trois centimètres par an, vers l'est. Vers le matin, donc. Je trouve que c'est bon signe."])
livre("reveurs_2", "Les Rêveurs, tome 2", "Quasar", "#7a62c9", [
    "À quoi rêvait-il ? Les fossiles donnent une piste. Son crâne garde la trace d'un sourire, et sa grande griffe est usée d'un seul côté.",
    "Un jardinier, sans doute. On n'use pas ses griffes ainsi en se battant. On les use en creusant, jour après jour, pour planter quelque chose.",
    "Peut-être que nos fleurs sont encore les siennes."], niv=8)
livre("reveurs_3", "Les Rêveurs, tome 3", "Quasar", "#8f7ee6", [
    "Voici ma théorie. Je la relis chaque soir avant d'oser la croire.",
    "Un Rêveur ne meurt pas. Il laisse son rêve à quelqu'un d'autre, et ce quelqu'un se réveille sur l'herbe, un matin, sans bien savoir comment.",
    "Si tu lis ces lignes, regarde tes mains. Elles ont de la terre sous les ongles ? Alors tu as compris."], niv=20)
livre("cuisine", "Ce que dit la marmite", "Honoré", "#e8883a", [
    "Première règle : on ne cuisine pas quand on est en colère. La soupe s'en souvient.",
    "Deuxième règle : on goûte. Troisième règle : on goûte encore, pour vérifier la deuxième.",
    "Pour la tarte, il faut trois pommes et une quatrième. La quatrième, c'est pour la personne qui cuisine."], "tarte_pomme")
livre("nuages", "Petit atlas des nuages", "Aubin", "#7cb7e6", [
    "Le nuage-mouton annonce le beau temps. Le nuage-enclume annonce qu'il faut rentrer le linge.",
    "Le nuage-renard n'existe pas officiellement. J'en ai vu deux.",
    "Quand le brouillard se lève, ouvre grand les bras. Certains poissons ne sortent que ces matins-là, et certains souvenirs aussi."])
livre("blagues", "Mille blagues (il en reste quatre)", "Grisou", "#8a90a8", [
    "Pourquoi les poissons détestent-ils l'ordinateur ? À cause du filet.",
    "Quel est le comble pour un jardinier ? Raconter des salades.",
    "Les neuf cent quatre-vingt-seize autres ont été mangées. Par qui ? Aucune idée. Il me reste un peu d'encre sur les moustaches."])
livre("jardin", "Les fleurs se parlent", "Brume", "#c79ad0", [
    "Deux fleurs plantées l'une contre l'autre finissent par se raconter des choses. La nuit, surtout, et mieux encore après un arrosage.",
    "Deux tulipes de couleurs différentes donnent parfois une orangée, parfois une rose poudré. La tulipe de nuit, elle, demande plus de patience : il lui faut des parents déjà rares.",
    "Je ne peux pas t'en dire plus. Je l'ai promis au myosotis."], "the_fleurs")
livre("mer", "Journal d'une matelote", "Nérée", "#3f7fb8", [
    "Jour un : la mer est grande. Jour deux : la mer est toujours grande. Jour trois : j'ai compté les vagues, il y en a beaucoup.",
    "Un poisson n'est jamais loin de son ombre. Lance devant son nez, pas sur sa tête. Personne n'aime recevoir quelque chose sur la tête.",
    "Quand le bouchon tremble, respire. Quand il plonge, tire. Quand tu l'as raté, ris. C'est toute la pêche, en trois lignes."])
livre("etoiles", "Le ciel, mode d'emploi", "Aubin", "#33315c", [
    "Une étoile filante est une étoile qui a oublié quelque chose et qui retourne le chercher.",
    "La poussière d'étoile tombe la nuit, surtout sur les arbres. Secoue-les après vingt heures trente, sans crier.",
    "La dernière nuit de l'année, elles tombent par poignées. Prends un panier et un ami."])
livre("moustache", "L'élégance expliquée aux pressés", "Boréal", "#5a4a9c", [
    "On n'est jamais trop habillé. On est parfois au mauvais endroit.",
    "Règle d'or : un seul motif par personne. Règle d'argent : sauf si l'on danse.",
    "Un vêtement raté reste un vêtement. Il attend simplement le bon jour. J'ai attendu onze ans pour un pull. Il neigeait. C'était lui."])
livre("course", "Courir, c'est penser avec les pieds", "Samare", "#d8643c", [
    "On ne court pas pour arriver. On court pour que l'arrivée soit contente de nous voir.",
    "Dans la course aux étoiles, prends les virages larges et garde ton souffle pour la passerelle. Bois un jus d'orange avant : les jambes adorent.",
    "Et si tu tombes, relève-toi avec une pirouette. Personne ne saura."], "jus_orange", 18)
livre("couleurs", "J'ai peint le vent", "Clapotine", "#4fae6d", [
    "Le vent n'a pas de couleur, me disait-on. C'est qu'on ne lui avait pas demandé laquelle il voulait.",
    "Pour le peindre, pose ta feuille dehors et va-t'en. Reviens le soir. S'il a renversé le pot, c'est signé.",
    "Mon plus beau tableau est encore dans un arbre."])

json.dump(L, open(os.path.join(os.path.dirname(__file__), "..", "..", "data", "livres.json"), "w"), ensure_ascii=False, indent=1)
print(len(L), "livres")
