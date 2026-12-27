class_name ResultatEffets
extends RefCounted

## ⭐⭐⭐ CE QU'UNE APPLICATION D'EFFETS A PRODUIT — LES PHRASES ET LES CHIFFRES (décision de l'auteur, 14 déc.
## 2026 : « le module gère tout, chaque écran lit les informations dont il a besoin dans les résultats du module ;
## à terme, si on veut plusieurs "présentations" possibles, c'est le plus logique »).
##
## ⚠️⚠️ UNE LIGNE PAR (EFFET, CIBLE), ET NON PAR PHRASE : c'est ce que réclame un TEXTE FLOTTANT, qui s'affiche
## un par effet et par cible (« -12 » pour le coup, « +6 temp. » pour l'emprunt). Chaque ligne porte donc les
## phrases nées de ce couple-là, ET les chiffres que la cible a réellement encaissés ou rendus.
##
## ⚠️⚠️ LES CHIFFRES NE SONT PAS RECOPIÉS DE CE QUE L'EFFET CROIT FAIRE : ILS SONT MESURÉS. On photographie
## l'état de la cible AVANT et APRÈS son effet, et la différence EST le montant. C'est ce qui garantit qu'un mot
## flottant ne dira jamais autre chose que ce que la fiche a subi — résistance, absorption, plafond et emprunt
## compris. Une seule photographie par couple, et aucune règle à recopier.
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
##   "etats_poses" les ÉTATS que ce couple a réellement POSÉS. C'est le seul fait qui le dise : un effet qui
##                 inflige un état à une cible INSENSIBLE, déjà porteuse ou morte n'en pose aucun, alors que son
##                 verdict de sauvegarde, lui, ne change pas (voir `les_etats_infliges` de l'effet, qui n'énumère
##                 que ce qu'il DÉCLARE).

var lignes: Array[Dictionary] = []
## Toutes les phrases, dans l'ordre où les choses se sont produites : c'est ce que rend `appliquer`, à plat.
var phrases: Array[String] = []


## L'ÉTAT D'UNE FICHE, au moment où on le prend. C'est la seule chose que ce fichier sait lire d'une créature —
## aucune règle n'est connue ici, et c'est exprès : le résultat MESURE, il ne décide rien.
func _instantane(fiche: FicheEntite) -> Dictionary:
	return {
		"pv": fiche.pv_actuels,
		"mp": fiche.mp_actuels,
		"sp": fiche.sp_actuels,
		"temporaires": fiche.get_pv_temporaires(),
		"vivant": fiche.est_vivant(),
		# ⭐⭐⭐⭐⭐ LES ÉTATS SE PHOTOGRAPHIENT COMME LE RESTE (5 janv. 2027) : sans eux, aucune ligne ne pouvait dire
		# ce qui avait été POSÉ, et l'écran relisait les états DÉCLARÉS par l'effet. C'est ainsi qu'un sigle
		# s'affichait pour un état que personne ne portait — « MOR » sur certains coups, retour de l'auteur : une
		# cible INSENSIBLE rend une phrase de refus (« insensible à Mort ») sans rien recevoir, et son verdict de
		# sauvegarde ne bouge pas pour autant. La différence des deux photographies, elle, le dit (voir `ajouter`).
		"etats": fiche.get_statuts_actifs(),
	}


## ⭐ LA LIGNE D'UN COUPLE (effet, cible) : ce qu'il a dit, ce que la fiche a bougé entre les deux
## photographies, et LE VERDICT DE SA SAUVEGARDE. Tout se déduit, rien ne se déclare.
## `resiste` compte plus qu'il n'y paraît : c'est lui qui dit à un écran si l'état porté par cet effet doit se
## poser (voir combat.gd, `etat_refuse`) — sans lui, un écran qui délègue ne saurait plus qui a résisté.
func ajouter(cible: FicheEntite, effet: EffetCapacite, ici: Array[String],
		avant: Dictionary, apres: Dictionary, resiste: bool = false) -> void:
	var pv_perdus := int(avant["pv"]) - int(apres["pv"])
	var reserve_mp := int(avant["mp"]) - int(apres["mp"])
	var reserve_sp := int(avant["sp"]) - int(apres["sp"])
	# ⭐⭐⭐⭐ LES ÉTATS RÉELLEMENT POSÉS : ceux de la deuxième photographie qui n'étaient pas dans la première. Une
	# cible insensible, déjà porteuse ou morte n'en gagne aucun — et cette mesure est la SEULE chose qui le dit,
	# puisque `les_etats_infliges()` ne rend que les états que l'effet DÉCLARE, et que `resiste` ne bouge pas.
	var etats_poses := PackedStringArray()
	for identifiant in (apres["etats"] as PackedStringArray):
		if not (avant["etats"] as PackedStringArray).has(identifiant):
			etats_poses.append(identifiant)
	lignes.append({
		"cible": cible,
		"effet": effet,
		"phrases": ici,
		"resiste": resiste,
		"degats": maxi(0, pv_perdus),
		"soins": maxi(0, -pv_perdus),
		"perdu": maxi(0, reserve_mp) + maxi(0, reserve_sp),
		"reserve": "MP" if reserve_mp > 0 else ("SP" if reserve_sp > 0 else ""),
		"temporaires": maxi(0, int(apres["temporaires"]) - int(avant["temporaires"])),
		# ⚠️ LA MORT SE LIT AU PASSAGE, et non dans les points de vie : une mort subite ne passe pas par eux.
		"mort": bool(avant["vivant"]) and not bool(apres["vivant"]),
		"etats_poses": etats_poses,
	})
	phrases.append_array(ici)
