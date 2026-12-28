class_name ButinDuCombat
extends RefCounted

## ⭐⭐⭐ LE BUTIN D'UN COMBAT — hors dépouilles des monstres, qui tombent toujours (chacun son
## `FicheEntite.tirer_butin()`, voir `FinDeCombat`).
##
## LES TROIS CHAÎNES DE PRIORITÉ DU JEU, écrites ICI une seule fois :
##
##   • COFFRE / ÉVÉNEMENT : `FichePlaceable` -> `DonjonEtage`.
##     Le trésor du placeable s'il en porte un (`a_un_tresor`), sinon celui du NIVEAU. Voir
##     `tresor_d_un_placeable` (c'est ce que fait le donjon quand on ouvre un coffre).
##
##   • RENCONTRE ALÉATOIRE : `FicheEntite` + `FicheRencontre`.
##     Les dépouilles de chaque monstre, ET, EN PLUS, le trésor de la fiche de rencontre d'où le combat est
##     tiré : son or tombe toujours, ses OBJETS selon `chance_de_tresor`. (Le trésor de la fiche ne remplace
##     jamais les dépouilles : il s'y ajoute.)
##
##   • BOSS (le gardien d'une salle) : `FichePlaceable` + `FicheEntite` -> `DonjonEtage`.
##     Le trésor du gardien, s'il en a un, S'AJOUTE aux dépouilles des monstres. Le trésor du NIVEAU n'est
##     qu'un REPLI : il ne vient que s'il n'y a RIEN avant — ni trésor sur le gardien, ni trésor déclaré par
##     aucun des monstres. ⚠️ Jamais quand un tirage est seulement revenu les mains vides : un jet de chance
##     raté ne doit pas déplacer le butin sur la table du niveau, cela fausserait les chances des deux.
##
## `FinDeCombat.terminer` appelle `tirer_du_lieu` : au plus UN tirage du lieu par combat gagné (une rencontre
## aléatoire, OU un gardien, OU le repli du niveau). Les dépouilles des monstres, elles, sont hors contexte :
## elles tombent pour tout le monde.

## La fiche de rencontre dont ce combat est tiré (rencontre aléatoire), ou null. Son trésor s'ajoute aux
## dépouilles des monstres.
var fiche_rencontre: FicheRencontre = null
## Le gardien de la salle (combat de boss) : un `FichePlaceable`, ou null (ancienne forme par case, ou pas un
## boss). Son trésor s'ajoute aux dépouilles s'il en porte un.
var gardien: FichePlaceable = null
## Le NIVEAU dont le trésor sert de REPLI à un combat de boss, ou null quand ce combat n'est pas un combat de
## gardien. Le trésor du niveau n'est JAMAIS celui des rencontres aléatoires ni celui d'un coffre.
var niveau: DonjonEtage = null


## Le contexte d'une RENCONTRE ALÉATOIRE : le trésor de la fiche de rencontre s'ajoute aux dépouilles.
static func d_une_rencontre(fiche: FicheRencontre) -> ButinDuCombat:
	var contexte := ButinDuCombat.new()
	contexte.fiche_rencontre = fiche
	return contexte


## Le contexte d'un COMBAT DE GARDIEN (boss) : trésor du gardien s'il en a un, et trésor du niveau en REPLI
## s'il n'y a rien avant. `gardien` peut être null (une salle de boss déclarée par l'ancienne forme
## `DonjonEtage.rencontres_fixes`) : le repli du niveau reste alors possible.
static func d_un_gardien(le_gardien: FichePlaceable, niveau_du_repli: DonjonEtage) -> ButinDuCombat:
	var contexte := ButinDuCombat.new()
	contexte.gardien = le_gardien
	contexte.niveau = niveau_du_repli
	return contexte


## Ce combat est-il un combat de GARDIEN ? (C'est ce qui autorise le repli sur le trésor du niveau.)
## ⚠️ Une RENCONTRE ALÉATOIRE n'en est jamais un : dès qu'un contexte porte une `fiche_rencontre`, il est
## terminal — le trésor de la fiche ou rien, jamais le gardien ni le niveau.
func est_un_combat_de_gardien() -> bool:
	return fiche_rencontre == null and (gardien != null or niveau != null)


## ⭐⭐⭐ LE TRÉSOR DU LIEU pour un combat GAGNÉ : au plus un tirage, selon la chaîne ci-dessus.
## Rend `{ "gold": int, "items": Array[FicheItem] }`, ou un dictionnaire VIDE quand il n'y a rien à prendre.
## `ennemis` : tous les adversaires du combat, les morts compris — ce sont eux qui disent s'il y a un
## « quelque chose avant » le repli du niveau.
func tirer_du_lieu(ennemis: Array[FicheEntite]) -> Dictionary:
	# 1. RENCONTRE ALÉATOIRE : le trésor de la fiche tirée, en plus des dépouilles des monstres.
	#    ⛔ C'est une BRANCHE TERMINALE : une fiche sans trésor ne retombe ni sur le gardien ni sur le
	#    niveau — une rencontre aléatoire n'est pas un boss, et son repli n'existe pas.
	if fiche_rencontre != null:
		if fiche_rencontre.a_un_tresor():
			return fiche_rencontre.tirer_butin()
		return {}
	# 2. BOSS : le trésor du gardien, s'il en porte un, s'ajoute aux dépouilles des monstres.
	if gardien != null and gardien.a_un_tresor():
		return gardien.tirer_butin()
	# 3. BOSS toujours : le trésor du niveau, EN REPLI — seulement s'il n'y a RIEN avant (ni gardien ni
	#    monstre n'a de trésor déclaré). Un tirage qui n'a rien donné ne compte pas comme « rien avant ».
	if est_un_combat_de_gardien() and not _un_ennemi_a_un_tresor(ennemis):
		if niveau != null and niveau.a_un_tresor():
			return niveau.tirer_butin()
	return {}


## ⭐ LE TRÉSOR D'UN COFFRE OU D'UN ÉVÉNEMENT (l'activation d'un placeable) : celui du PLACEABLE s'il en
## porte un, sinon celui du NIVEAU ; vide s'il n'y a rien nulle part. Jamais une fiche de rencontre : un
## coffre n'est pas une rencontre.
static func tresor_d_un_placeable(placeable: FichePlaceable, niveau_du_repli: DonjonEtage) -> Dictionary:
	if placeable != null and placeable.a_un_tresor():
		return placeable.tirer_butin()
	if niveau_du_repli != null and niveau_du_repli.a_un_tresor():
		return niveau_du_repli.tirer_butin()
	return {}


## Au moins un des adversaires porte-t-il un trésor à lui ? (C'est ce qui empêche le repli du niveau.)
static func _un_ennemi_a_un_tresor(ennemis: Array[FicheEntite]) -> bool:
	for ennemi in ennemis:
		if ennemi != null and ennemi.a_un_tresor():
			return true
	return false
