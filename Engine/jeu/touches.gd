class_name Touches
extends RefCounted

## LES TOUCHES DU JEU : leur valeur PAR DÉFAUT, et le seul endroit qui les lit.
##
## Chaque geste est une ACTION nommée (les constantes ci-dessous). Sa touche par défaut vit dans `DEFAUTS` —
## c'est elle qui s'applique tant que le joueur n'a rien changé. Le joueur peut la remplacer dans
## `user://options.cfg`, section `touches` (voir `Options.get_touche` / `Options.set_touche`) : les écrans
## n'écrivent donc jamais un code de touche en dur, ils demandent `Touches.est(evenement, Touches.CAMP)`.
##
## ⚠️ Les lettres sont celles du CLAVIER AZERTY (Z Q S D), lues par le code de la touche (`keycode`) : c'est
## la lettre imprimée sur la touche qui compte, pas sa position sur un clavier QWERTY.

## Déplacement dans le donjon (le même geste que les flèches du clavier et que le pavé à l'écran).
const AVANCER: StringName = &"deplacer_avant"
const RECULER: StringName = &"deplacer_arriere"
const TOURNER_GAUCHE: StringName = &"tourner_gauche"
const TOURNER_DROITE: StringName = &"tourner_droite"
## L'inspection dans le donjon (bouton « Fouiller »).
const FOUILLER: StringName = &"fouiller"
## Le camp (le même menu dans le donjon et sur la carte du monde).
const CAMP: StringName = &"camp"
## « Entrer dans » sur la carte du monde, « Activer / Ouvrir » dans le donjon : le même geste de validation.
const ENTRER: StringName = &"entrer"
## Le menu « Autres actions » du donjon (désamorcer, crocheter, enfoncer).
const AUTRES_ACTIONS: StringName = &"autres_actions"
## Le journal des quêtes.
const JOURNAL: StringName = &"journal"
## Le menu de debug (voir MenuDebug) : il ne s'ouvre que si `GameConstants.DEBUG_ENABLED` est vrai.
const DEBUG: StringName = &"debug"
## Ferme la fenêtre ouverte qui porte un bouton « Fermer » (fiche, camp, journal, contrats…).
const FERMER: StringName = &"fermer"

## Les six fiches de l'équipe : la touche 1 ouvre la fiche du premier membre, 2 du deuxième, et ainsi de suite.
const FICHES: Array[StringName] = [&"fiche_1", &"fiche_2", &"fiche_3", &"fiche_4", &"fiche_5", &"fiche_6"]

## La touche par défaut de chaque action. Modifier ce tableau, c'est changer ce que reçoit une installation
## neuve — tant qu'un joueur n'a pas choisi d'autre touche dans son fichier d'options.
const DEFAUTS: Dictionary = {
	AVANCER: KEY_Z,
	RECULER: KEY_S,
	TOURNER_GAUCHE: KEY_Q,
	TOURNER_DROITE: KEY_D,
	FOUILLER: KEY_F,
	CAMP: KEY_C,
	ENTRER: KEY_E,
	AUTRES_ACTIONS: KEY_G,
	JOURNAL: KEY_J,
	DEBUG: KEY_F10,
	FERMER: KEY_ESCAPE,
	&"fiche_1": KEY_1,
	&"fiche_2": KEY_2,
	&"fiche_3": KEY_3,
	&"fiche_4": KEY_4,
	&"fiche_5": KEY_5,
	&"fiche_6": KEY_6,
}


## La touche d'une action : celle que le joueur a réglée dans les options, sinon son défaut.
static func touche_de(action: StringName) -> Key:
	var defaut := int(DEFAUTS.get(action, KEY_NONE)) as Key
	return Options.get_touche(action, defaut)


## Vrai quand l'événement est un APPUI (pas un maintien répété) sur la touche de cette action.
static func est(evenement: InputEvent, action: StringName) -> bool:
	if not (evenement is InputEventKey):
		return false
	var touche := evenement as InputEventKey
	if not touche.pressed or touche.echo:
		return false
	return touche.keycode == touche_de(action)


## Le rang (1 à 6) de la fiche demandée par cet appui, ou 0 quand l'appui n'est pas une touche de fiche.
static func fiche_demandee(evenement: InputEvent) -> int:
	if not (evenement is InputEventKey):
		return 0
	var touche := evenement as InputEventKey
	if not touche.pressed or touche.echo:
		return 0
	for i in range(FICHES.size()):
		if touche.keycode == touche_de(FICHES[i]):
			return i + 1
	return 0


## Le mot d'une touche, tel qu'il s'écrit sur un bouton ou dans une aide : « E », « G », « 1 », « Échap ».
static func nom_de_touche(code: Key) -> String:
	if code == KEY_ESCAPE:
		return Traduction.texte("TOUCHES_NOM_DE_TOUCHE_TEXT")
	var texte := OS.get_keycode_string(code)
	return texte if not texte.is_empty() else "?"


## Le rappel d'une action, prêt à coller dans un libellé de bouton : « (E) », « (G) ».
## Le libellé suit ainsi la touche réglée dans les options.
static func rappel(action: StringName) -> String:
	return "(%s)" % nom_de_touche(touche_de(action))
