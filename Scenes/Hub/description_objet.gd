class_name DescriptionObjet
extends RefCounted

## LA DESCRIPTION D'UN OBJET, ÉCRITE UNE FOIS (en BBCode), pour tous les écrans qui en montrent une :
##
##   • la FICHE DE PERSONNAGE, colonne « Détail de l'objet » — avec, en plus, l'aperçu de ce que
##     l'objet changerait sur CE personnage (« Sur Torse : CA +2 ») ;
##   • le MARCHAND, son panneau de détail — sans aperçu, puisqu'aucun personnage n'est en cause.
##
## ⭐ Les deux écrans montrent donc EXACTEMENT la même chose : une ligne s'ajoute ici, et nulle part
## ailleurs. Les écrans ne décident que de ce qu'ils ont sous la main (un personnage, ou pas).
##
## ⚠️ Le texte est du BBCode : il se lit dans un `RichTextLabel` avec `bbcode_enabled`.

## LA PALETTE DES ÉCRANS D'OBJET. Elle vit ici parce que c'est ce fichier qui écrit les textes :
## la fiche de personnage s'en sert aussi pour ses autres vues (elle en fait des alias).
const COULEUR_INFOS := Color(0.72, 0.72, 0.78)
const COULEUR_BONUS := Color(0.55, 0.95, 0.6)
const COULEUR_MALUS := Color(1.0, 0.55, 0.5)
## ⭐⭐ L'ORANGE DE L'AVERTISSEMENT : ni un bienfait, ni une faute — ce qui COÛTE sans interdire. Il sert
## à l'encombrement (voir la ligne de charge de la fiche) et à tout ce qui « gêne sans bloquer ».
const COULEUR_ATTENTION := Color(1.0, 0.78, 0.35)


## Le texte complet d'un objet. `perso` est FACULTATIF : donné, il ajoute la comparaison avec ce
## que ce personnage porte déjà ; absent, on ne décrit que l'objet.
##
## ⭐⭐ LA DESCRIPTION SUIT L'IDENTIFICATION (voir FicheItem.get_description_affichee) : un objet non
## reconnu montre son texte d'ATTENTE, jamais celui qui dit ce qu'il fait. C'est ici et nulle part
## ailleurs — la fiche de personnage et le marchand lisent tous les deux cette fonction.
static func get_texte(item: FicheItem, perso: FicheEntite = null) -> String:
	if item == null:
		return ""

	var lignes := PackedStringArray()
	lignes.append("[b]%s[/b]" % item.get_nom_affiche())

	var sous_titre := GameConstants.get_nom_type_item(item.type)
	if item.emplacement != GameConstants.SlotType.AUCUN:
		sous_titre += "  ·  " + GameConstants.get_nom_slot(item.emplacement)
	lignes.append(_colorer(sous_titre, COULEUR_INFOS))

	if not item.get_description_affichee().strip_edges().is_empty():
		lignes.append("")
		lignes.append("[i]%s[/i]" % item.get_description_affichee().strip_edges())

	# Les dégâts d'une arme : une ligne qui n'existe PAS dans un jeu du d100, où l'on compare
	# l'Attaque à la Défense (voir FicheItem.get_degats_texte, qui rend alors une chaîne vide).
	var degats := item.get_degats_texte()
	if not degats.is_empty():
		lignes.append("")
		lignes.append("Dégâts : [b]%s[/b]" % degats)
	if not item.proprietes.is_empty():
		lignes.append("Propriétés : [b]%s[/b]" % item.get_nom_proprietes())

	lignes.append("")
	var bonus := item.get_bonus_texte()
	lignes.append("Bonus : %s" % (bonus if not bonus.is_empty() else "aucun"))
	lignes.append("Poids : %.1f kg   ·   Valeur : %d po" % [item.poids, item.valeur_or])

	var restrictions := item.get_restrictions_texte()
	if not restrictions.is_empty():
		lignes.append(_colorer(restrictions, COULEUR_MALUS))

	# LA COMPARAISON AVEC CE QUI EST PORTÉ : le cœur de la question « est-ce que ça améliore mes
	# statistiques ? ». Il faut un personnage ET un emplacement — une potion de sac n'a rien à
	# comparer, et le marchand n'a personne sous la main.
	if perso != null and item.emplacement != GameConstants.SlotType.AUCUN:
		lignes.append("")
		lignes.append("[b]Sur %s :[/b]" % GameConstants.get_nom_slot(item.emplacement))
		if perso.equipement.get(item.emplacement) == item and not perso.inventaire.has(item):
			lignes.append(_colorer("(déjà équipé)", COULEUR_INFOS))
		else:
			var apercu := perso.get_apercu_equipement(item)
			if apercu.is_empty():
				lignes.append(_colorer("aucun changement de statistiques", COULEUR_INFOS))
			else:
				for entree in apercu:
					var couleur := COULEUR_INFOS
					var delta: int = entree.delta
					if delta > 0:
						couleur = COULEUR_BONUS
					elif delta < 0:
						couleur = COULEUR_MALUS
					lignes.append(_colorer(str(entree.texte), couleur))

	return "\n".join(lignes)


## Une ligne teintée : c'est le seul endroit qui écrit du BBCode de couleur, pour que tout le
## projet s'en tienne au même.
static func _colorer(texte: String, couleur: Color) -> String:
	return "[color=#%s]%s[/color]" % [couleur.to_html(false), texte]
