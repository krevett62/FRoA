class_name GestionEquipe
extends RefCounted

## LE MENU DES GESTES SUR UN MEMBRE — UN SEUL, POUR TOUS LES ÉCRANS QUI RÉORGANISENT UNE ÉQUIPE.
##
## ⭐⭐⭐ CE QU'IL RESTE ICI, ET POURQUOI (24 déc. 2026). L'auteur, devant les deux boutons de la route :
## « le menu camp et gestion d'équipe peuvent être combinés dans le même menu (Camp) — le menu gestion d'équipe
## n'apporte que le bouton Gérer qui pourrait être transféré sur le menu camp », puis, pour le donjon : « Dans le
## donjon pareil, "camp" et "gérer l'équipe" peuvent former un seul bouton. Tout ce qui est en rapport avec
## l'ancien bouton "Gestion d'équipe" et qui ne sert plus peut être supprimé ».
##
## ⚠️ L'ÉCRAN A DONC DISPARU : plus de liste d'équipes à ouvrir, plus de bouton « Gérer l'équipe… » à poser, plus
## d'écran modal à refermer. Le geste vit maintenant SUR CHAQUE LIGNE de l'ordre du camp (`Gerer_<i>`, voir
## MenuCamp), partout où l'on campe — la route comme le donjon — et le camp affiche déjà le tableau partagé des
## membres. Ce qui reste ici est le MENU lui-même, en fonctions statiques : c'est lui que le camp et la taverne
## lisent, pour que les mots et les règles ne puissent pas diverger d'un écran à l'autre.
##
## ⚠️ LES RÈGLES NE SONT PAS ICI : elles sont dans `GameState` (equipes_au_meme_endroit, raison_de_ne_pas_rejoindre,
## transferer_membre, separer_membre, retirer_membre). Ce fichier les MET EN MENU, et rien de plus : il ne décide ni
## qui peut rejoindre qui, ni où l'on se trouve.

## Les trois gestes d'un membre — les mêmes mots que la taverne, puisque c'est le même menu.
const GESTE_TRANSFERER := "transferer"
const GESTE_SEPARER := "separer"
const GESTE_RETIRER := "retirer"


## ⭐⭐⭐ LE MENU D'UN MEMBRE. Il ne propose QUE le possible, et il DIT pourquoi le reste ne l'est pas :
## c'est la même politesse que les info-bulles du hub (« Rien de tel ici. »).
##   • Transférer — vers une équipe qui est AU MÊME ENDROIT (GameState.equipes_au_meme_endroit) ;
##   • Séparer    — une équipe toute neuve, ici même (si la limite le permet) ;
##   • Retirer    — remettre le personnage à la guilde, ce qui n'a de sens que si l'équipe y est.
static func remplir_menu(menu: PopupMenu, equipe_courante: PartyData, perso: FicheEntite) -> void:
	if menu == null or equipe_courante == null or perso == null:
		return
	menu.clear()
	menu.set_meta("perso", perso)

	var autres := GameState.get_equipes_au_meme_endroit(equipe_courante)
	if autres.is_empty():
		# ⚠️ `add_item` ne rend PAS l'index (il rend void en Godot 4) : on le prend AVANT, avec
		# `item_count` — c'est l'index que le nouvel élément va recevoir.
		var aucun := menu.item_count
		menu.add_item("Transférer — aucune autre équipe ici")
		menu.set_item_disabled(aucun, true)
	for autre in autres:
		var refus := GameState.raison_de_ne_pas_rejoindre(perso, autre)
		var suite := "" if refus.is_empty() else " — " + refus
		var index := menu.item_count
		menu.add_item("Transférer vers %s (%d)%s" % [autre.nom_equipe, autre.membres.size(), suite])
		menu.set_item_disabled(index, not refus.is_empty())
		menu.set_item_metadata(index, {"geste": GESTE_TRANSFERER, "vers": autre})

	var peut_separer := GameState.equipes.size() < GameConstants.MAX_EQUIPES
	var index_separer := menu.item_count
	menu.add_item(
		"Séparer — une nouvelle équipe ici" if peut_separer \
			else "Séparer — maximum de %d équipes" % GameConstants.MAX_EQUIPES
	)
	menu.set_item_disabled(index_separer, not peut_separer)
	menu.set_item_metadata(index_separer, {"geste": GESTE_SEPARER})

	# ⭐⭐⭐ RETIRER — RENVOYER LE PERSONNAGE À LA GUILDE. La règle est dans le moteur
	# (GameState.raison_de_ne_pas_retirer) et elle est STRICTE depuis la demande de l'auteur : « on ne doit
	# pas pouvoir retirer un membre de l'équipe [en exploration] sinon ce serait une facilité pour le renvoyer
	# en ville en étant en plein donjon... on doit pouvoir faire ça uniquement à la taverne ». Le libellé
	# reste court, la raison entière va au survol.
	var refus_retirer := GameState.raison_de_ne_pas_retirer(perso, equipe_courante)
	var index_retirer := menu.item_count
	menu.add_item(
		"Retirer — retour à la guilde" if refus_retirer.is_empty() \
			else "Retirer — seulement à la taverne"
	)
	menu.set_item_disabled(index_retirer, not refus_retirer.is_empty())
	if not refus_retirer.is_empty():
		menu.set_item_tooltip(index_retirer, refus_retirer)
	menu.set_item_metadata(index_retirer, {"geste": GESTE_RETIRER})


## ⭐ LE GESTE LUI-MÊME : il passe TOUJOURS par GameState, qui redit la règle avant d'agir (le menu ne
## propose que le possible, mais rien ne se fait sans le moteur — c'est lui qui empêche un voyage
## gratuit d'un personnage vers une équipe restée en ville).
## Rend la phrase à afficher, ou "" si le geste n'a rien dit.
static func appliquer(donnees: Dictionary, equipe_courante: PartyData, perso: FicheEntite) -> String:
	if donnees.is_empty() or equipe_courante == null or perso == null:
		return ""
	match str(donnees.get("geste", "")):
		GESTE_TRANSFERER:
			var vers: PartyData = donnees.get("vers")
			var refus := GameState.raison_de_ne_pas_rejoindre(perso, vers)
			if not refus.is_empty():
				return refus
			GameState.transferer_membre(perso, vers)
			return "%s rejoint %s, au même endroit." % [perso.nom, vers.nom_equipe]
		GESTE_SEPARER:
			var nouvelle := GameState.separer_membre(perso)
			if nouvelle == null:
				return "Maximum de %d équipes atteint." % GameConstants.MAX_EQUIPES
			return "%s mène maintenant %s (%s)." % [
				perso.nom, nouvelle.nom_equipe, GameState.get_texte_endroit(nouvelle)
			]
		GESTE_RETIRER:
			# ⚠️ LE MOTEUR REDIT LA RÈGLE ICI AUSSI : le menu grise l'article, mais un geste qui arriverait
			# par un autre chemin doit se voir refuser de la même façon (voir raison_de_ne_pas_retirer).
			var refus_retirer := GameState.raison_de_ne_pas_retirer(perso, equipe_courante)
			if not refus_retirer.is_empty():
				return refus_retirer
			GameState.retirer_membre(equipe_courante, perso)
			return "%s retourne à la guilde." % perso.nom
	return ""
