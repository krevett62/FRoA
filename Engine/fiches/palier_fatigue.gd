class_name PalierFatigue
extends Resource

## Un PALIER de fatigue : à partir d'un seuil, ce que la fatigue coûte au personnage.
##
## Les malus sont des `EffetCapacite` de type CURSE : ils empruntent le chemin des états actifs
## (`FicheEntite.etats_actifs`) et se retrouvent dans `get_stat_totale()`, si bien que le moteur de combat
## n'a rien à connaître de la fatigue, et un palier reste une donnée.

@export var seuil: int = 0
## Le nom du palier (« Épuisé », « Éreinté »…), tel que la fiche du personnage le montre.
@export var nom: String = "Frais"
## Une phrase pour le joueur : ce que ce palier fait subir. Aucune règle ne la lit.
@export_multiline var description: String = ""
## Malus appliqués tant qu'on est dans ce palier (voir Fatigue.get_paliers())
@export var effets: Array[EffetCapacite] = []


## « tous les jets -1 » — pour l'afficher dans une fiche.
##
## La phrase se lit dans les effets, jamais dans une liste écrite ici : elle suit donc la DONNÉE du palier.
## Le malus de la fatigue vise `EffectTarget.TOUS_JETS` (« tous les jets » : les attaques, les défenses, le
## DD, l'initiative, les compétences) et NON une statistique en particulier, ce qui laisse les
## caractéristiques intactes (voir Fatigue.get_ratio_constitution).
func get_resume() -> String:
	var parties := PackedStringArray()
	for effet in effets:
		if effet == null:
			continue
		parties.append("%s -%d" % [
			GameConstants.get_nom_cible_effet(effet.cible_stat), _valeur(effet.formule)
		])
	if parties.is_empty():
		return Traduction.texte("COMMON_AUCUN_MALUS_TEXT")
	return ", ".join(parties)


func _valeur(formule: String) -> int:
	return maxi(0, DiceUtils.get_value(formule))
