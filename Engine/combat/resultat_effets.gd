class_name ResultatEffets
extends RefCounted

## Ce qu'une application d'effets a produit : les phrases et les chiffres.
##
## UNE LIGNE PAR (EFFET, CIBLE), et non par phrase : c'est ce que réclame un TEXTE FLOTTANT, qui s'affiche
## un par effet et par cible (« -12 » pour le coup, « +6 temp. » pour l'emprunt). Chaque ligne porte les
## phrases nées de ce couple-là, ET les chiffres que la cible a réellement encaissés ou rendus.
##
## Les chiffres ne sont pas recopiés de ce que l'effet croit faire : ils sont MESURÉS. On photographie
## l'état de la cible AVANT et APRÈS son effet, la différence EST le montant — résistance, absorption,
## plafond et emprunt compris. Aucune règle à recopier.
##
## Les champs d'une ligne :
##   "cible"       la créature concernée ;
##   "effet"       l'effet qui vient de produire cela ;
##   "phrases"     ce qu'il a dit au journal, dans l'ordre ;
##   "degats"      ce qu'elle a réellement perdu en PV ;
##   "soins"       ce qu'elle a réellement regagné en PV ;
##   "perdu"       ce qui a disparu de ses réserves (MP et SP réunis) ;
##   "reserve"     "MP", "SP" ou "" — laquelle des deux a bougé ;
##   "temporaires" ce que l'emprunt a ajouté (au-dessus du maximum) ;
##   "mort"        elle était vivante avant, elle ne l'est plus après ;
##   "etats_poses" les ÉTATS que ce couple a réellement POSÉS : un effet qui inflige un état à une cible
##                 INSENSIBLE, déjà porteuse ou morte n'en pose aucun, alors que son verdict de
##                 sauvegarde ne change pas (voir `les_etats_infliges` de l'effet, qui n'énumère que ce
##                 qu'il DÉCLARE).

var lignes: Array[Dictionary] = []
## Toutes les phrases, dans l'ordre où les choses se sont produites : c'est ce que rend `appliquer`, à plat.
var phrases: Array[String] = []


## L'état d'une fiche, au moment où on le prend : la seule chose que ce fichier sait lire d'une créature.
## Aucune règle n'est connue ici : le résultat MESURE, il ne décide rien.
func _instantane(fiche: FicheEntite) -> Dictionary:
	return {
		"pv": fiche.pv_actuels,
		"mp": fiche.mp_actuels,
		"sp": fiche.sp_actuels,
		"temporaires": fiche.get_pv_temporaires(),
		"vivant": fiche.est_vivant(),
		# Les états se photographient comme le reste : sans eux, rien ne dit ce qui a été POSÉ. C'est ainsi
		# qu'un sigle s'affichait pour un état que personne ne portait — une cible INSENSIBLE rend une
		# phrase de refus sans rien recevoir, et son verdict de sauvegarde ne bouge pas pour autant. La
		# différence des deux photographies, elle, le dit (voir `ajouter`).
		"etats": fiche.get_statuts_actifs(),
	}


## La ligne d'un couple (effet, cible) : ce qu'il a dit, ce que la fiche a bougé entre les deux
## photographies, et le verdict de sa sauvegarde. Tout se déduit, rien ne se déclare.
## `resiste` dit à un écran si l'état porté par cet effet doit se poser (voir combat.gd, `etat_refuse`) :
## c'est lui qui indique qui a résisté.
## `degats_mesures_ailleurs` : quand les dégâts ont été RÉPARTIS sur toute une unité groupée au
## lieu d'être retirés à cette seule fiche (mode armée, voir ApplicationEffets), la différence de
## PV de la fiche ne dit plus le total. L'appelant passe alors le montant réellement appliqué à
## l'unité ; -1 (le défaut) garde la mesure par différence de PV.
func ajouter(cible: FicheEntite, effet: EffetCapacite, ici: Array[String],
		avant: Dictionary, apres: Dictionary, resiste: bool = false,
		degats_mesures_ailleurs: int = -1) -> void:
	var pv_perdus := int(avant["pv"]) - int(apres["pv"])
	var degats_enregistres := maxi(0, pv_perdus)
	var soins_enregistres := maxi(0, -pv_perdus)
	if degats_mesures_ailleurs >= 0:
		degats_enregistres = maxi(0, degats_mesures_ailleurs)
		soins_enregistres = 0
	var reserve_mp := int(avant["mp"]) - int(apres["mp"])
	var reserve_sp := int(avant["sp"]) - int(apres["sp"])
	# Les états réellement posés : ceux de la deuxième photographie qui n'étaient pas dans la première. Une
	# cible insensible, déjà porteuse ou morte n'en gagne aucun, et cette mesure est la seule qui le dit —
	# `les_etats_infliges()` ne rend que les états que l'effet DÉCLARE, et `resiste` ne bouge pas.
	var etats_poses := PackedStringArray()
	for identifiant in (apres["etats"] as PackedStringArray):
		if not (avant["etats"] as PackedStringArray).has(identifiant):
			etats_poses.append(identifiant)
	lignes.append({
		"cible": cible,
		"effet": effet,
		"phrases": ici,
		"resiste": resiste,
		"degats": degats_enregistres,
		"soins": soins_enregistres,
		"perdu": maxi(0, reserve_mp) + maxi(0, reserve_sp),
		"reserve": (
			GameConstants.get_nom_reserve_magie() if reserve_mp > 0
			else (GameConstants.get_nom_reserve_sp() if reserve_sp > 0 else "")
		),
		"temporaires": maxi(0, int(apres["temporaires"]) - int(avant["temporaires"])),
		# La mort se lit au passage, et non dans les points de vie : une mort subite ne passe pas par eux.
		"mort": bool(avant["vivant"]) and not bool(apres["vivant"]),
		"etats_poses": etats_poses,
	})
	phrases.append_array(ici)
