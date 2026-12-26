@tool
class_name EvenementVoyage
extends Resource


## ⭐⭐⭐⭐⭐ LE MENU DE SON ÉTAT, CALCULÉ DEPUIS LE CATALOGUE (25 déc. 2026) : cet événement est `@tool` pour que
## l'inspecteur construise son instance et appelle cette fonction — sans quoi `statut_inflige` resterait une case de
## texte où une faute de frappe ne se verrait qu'en jeu (voir `MenusDeLInspecteur`).
func _validate_property(propriete: Dictionary) -> void:
	if str(propriete.get("name", "")) == "statut_inflige":
		MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())

## Ce qui peut arriver sur la route : une rencontre heureuse, une mauvaise surprise, un
## combat, un objet trouvé. C'est une **donnée pure** — le moteur des voyages (Voyage)
## sait seule l'appliquer.
##
## Modularité : les EFFETS réutilisent `EffetCapacite`, déjà appliqué hors combat par
## `FicheEntite.appliquer_effet_hors_combat` (soins, dégâts, bénédictions, délivrance...).
## Un nouvel effet utilisable en combat devient donc utilisable en voyage, sans rien coder.
## Le reste (l'or, les objets, le combat) est déclaré ici, en quelques champs.
##
## La fréquence se règle par `poids`, exactement comme les tables de rencontres du donjon.

@export_group("Identité")
## L'identifiant de l'événement (le slug).
@export var id: String = ""
## Le nom de l'événement, tel qu'un journal ou une infobulle peut le montrer — le récit que le joueur lit, lui, est `texte`.
@export var nom: String = "Marchands ambulants"
## Ce que le joueur lit quand l'événement survient
@export_multiline var texte: String = ""
## Fréquence relative dans la table de la région : 10 est deux fois plus fréquent que 5.
## Poids 0 = l'événement ne sort jamais (pratique pour le désactiver sans le supprimer).
@export_range(0, 100) var poids: int = 10

@export_group("Effets sur la troupe")
## Qui est touché : ALL = toute la troupe, ALLY/ENEMY = un seul membre au hasard.
@export var cible: GameConstants.Target = GameConstants.Target.ALL
## Effets appliqués aux cibles (dégâts, soins, bénédictions...). Même ressource qu'en
## combat : un effet créé pour une capacité marche ici sans rien coder de plus.
@export var effets: Array[EffetCapacite] = []
## État infligé aux cibles (identifiant du catalogue Statuts) : des guêpes empoisonnent,
## une chute fait saigner. Même vocabulaire que FicheItem.statut_inflige et que les états
## qu'un effet de capacité pose.
##
## ⭐⭐⭐⭐⭐ ET LE MENU DES ÉTATS ÉCRITS EST LÀ (25 déc. 2026) : l'état que cet événement pose se CHOISIT dans la liste du
## catalogue, que cette fiche demande à `Statuts.get_ids_des_fichiers()` dans son `_validate_property` (voir
## `MenusDeLInspecteur`).
@export var statut_inflige: String = ""
## ⭐⭐ LE NIVEAU D'EFFET DE CET ÉTAT (voir EffetCapacite.formule_effective) : une nuée de guêpes plus
## nombreuse empoisonne plus fort, avec le même état du catalogue. 0 = aucun niveau.
@export var niveau_effet: int = 0

@export_group("Or")
## Expression de dés gagnée, ex. "2d6". Vide : rien.
@export var or_gain: String = ""
## Expression de dés perdue, ex. "1d10". Vide : rien.
@export var or_perte: String = ""

@export_group("Objets")
## Objets trouvés en chemin (une COPIE est remise, comme chez le marchand)
@export var objet_gagne: Array[FicheItem] = []
## Un objet est perdu : il est tiré dans le SAC d'un personnage du groupe qui subit l'événement — jamais
## dans la bourse de la guilde (qui est le stockage en ville), jamais un objet qu'un membre porte, jamais
## un objet de quête (`droppable = false`). Voir Voyage.tirer_objet_a_perdre.
@export var perte_objet: bool = false

@export_group("Combat")
## Table de rencontres du donjon : l'écran de carte tire dedans pour lancer le combat
@export var rencontre: TableDonjon = null
## ⭐⭐ L'EMBUSCADE DE CE COMBAT : à `true` (le défaut), la rencontre surprend comme n'importe quelle autre ;
## à `false`, elle n'y a PAS droit — l'équipe entre par la manche de planification, sans le tour gratuit des
## ennemis. Demande de l'auteur (10 déc. 2026) : « si on peut désactiver les embuscades sur un évènement
## scripté ? ».
##
## ⚠️ Un événement écrit à la main SAIT ce qu'il raconte : l'embuscade y est un effet, pas une formalité du
## tirage. C'est la même porte que le `surprise` d'une salle de gardien — le combat la reçoit telle quelle
## (voir GameState.lancer_combat).
@export var surprise_possible: bool = true


## Résumé lisible pour l'écran de carte : « 2d6 po », « combat », « 1 objet »...
func get_resume() -> String:
	var morceaux := PackedStringArray()
	if not or_gain.is_empty():
		morceaux.append("+%s po" % or_gain)
	if not or_perte.is_empty():
		morceaux.append("-%s po" % or_perte)
	if not objet_gagne.is_empty():
		morceaux.append("objet trouvé")
	if perte_objet:
		morceaux.append("objet perdu")
	if rencontre != null:
		morceaux.append("combat")
	for effet in effets:
		if effet != null:
			morceaux.append(_nom_effet(effet.type))
	if not statut_inflige.is_empty():
		var nom_etat := Statuts.get_nom(statut_inflige) if Statuts.existe(statut_inflige) else statut_inflige
		morceaux.append("état : %s" % nom_etat)
	if morceaux.is_empty():
		return "sans effet"
	return ", ".join(morceaux)


## Libellé français d'un effet, pour le résumé et l'inspecteur
static func _nom_effet(type: GameConstants.Effect) -> String:
	match type:
		GameConstants.Effect.DAMAGE: return "blessure"
		GameConstants.Effect.HEAL: return "soins"
		GameConstants.Effect.BOOST: return "bénédiction"
		GameConstants.Effect.CURSE: return "malédiction"
		_: return "dissipation"


## Un événement qui ne fait rien est sans intérêt : on peut le repérer dans l'inspecteur
func est_actif() -> bool:
	return poids > 0
