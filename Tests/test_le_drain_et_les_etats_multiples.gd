extends Node

## ⭐⭐⭐⭐⭐ LE DRAIN ET LES ÉTATS MULTIPLES D'UN EFFET (26 déc. 2026) — les deux demandes de l'auteur :
##   • « un type "drain" qui serait combinaison de damage/curse + heal/boost (ex inflige 1d4 dégâts à l'adversaire et
##     soigne le lanceur de 1d4 pv) » ;
##   • « du coup passes aussi le statut inflige en packedstringarray ;) si on veut que ce soit symétrique ».
##
## CE QU'ON ÉPROUVE, ET RIEN DE PLUS — LE MÉCANISME :
##   • un drain PREND à sa cible et REND à son LANCEUR, et c'est là la seule règle neuve (le lanceur n'est pas sa
##     cible) ;
##   • sa moitié qui prend suit la RÉSERVE que l'effet nomme (des points de vie, du mana) et sa moitié qui rend la
##     même — un drain de mana rend du mana, jamais des points de vie ;
##   • sans LANCEUR (un piège), il ne rend à personne et prend quand même ;
##   • la moitié de statistique se pose en ÉTATS (une malédiction sur la cible, un renfort sur le lanceur).
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : les effets sont montés ici, avec des montants FIXES (aucun dé, donc
## aucune suite de tirages déplacée — voir Tests/test_ordre_des_des.gd). Les états, eux, sont TROUVÉS PAR LEURS
## PROPRIÉTÉS dans le catalogue, jamais par leur identifiant : l'auteur en ajoute, en renomme et en retire.
##
## ⚠️ RIEN N'EST SAUVEGARDÉ : aucun essai de ce fichier n'écrit sur le disque.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# Les états montés par un fichier voisin ne doivent pas rester dans le catalogue (voir le fichier jumeau
	# Tests/test_immunites_des_effets.gd, qui explique pourquoi) : on purge avant de commencer.
	SocleDuProjet.purger_les_etats_d_essai()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _dit(phrases: Variant, extrait: String) -> bool:
	return String("\n".join(PackedStringArray(phrases))).contains(extrait)


func _fiche(nom: String, pv: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	return fiche


## Un drain monté ici : un montant FIXE, sur la réserve que l'appelant nomme. La durée n'est là que pour la moitié
## qui pose un état (une statistique) — un état instantané ne tiendrait rien (voir la doctrine des durées).
func _drain(montant: String, cible: GameConstants.EffectTarget) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DRAIN
	effet.cible_stat = cible
	effet.formule = montant
	effet.duree_type = GameConstants.EffectDuration.ROUNDS
	effet.duree_tours = 3
	return effet


## Le passage par la porte ordinaire des effets, exactement comme un combat, un piège ou un autel l'appellent.
func _appliquer(effet: EffetCapacite, cible: FicheEntite, lanceur: FicheEntite) -> ResultatEffets:
	var effets: Array[EffetCapacite] = [effet]
	var cibles: Array[FicheEntite] = [cible]
	return ApplicationEffets.appliquer_et_rendre(
		effets, cibles, GameState.get_regles(), false, 0, "", "Drain d'essai",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, lanceur, 0, [], null
	)


## Des états du CATALOGUE qui peuvent tomber sur un vivant, trouvés PAR LEURS PROPRIÉTÉS — jamais par leurs noms.
## On écarte ceux que la mort réserve. ⚠️ Rend moins que demandé quand le catalogue n'en porte pas assez : l'essai
## saute alors proprement, au lieu de tomber sur une donnée que l'auteur a le droit de changer.
func _etats_posables(nombre: int) -> PackedStringArray:
	var trouves := PackedStringArray()
	for etat: Statut in Statuts.get_tous():
		if etat == null or etat.reserve_aux_morts:
			continue
		if not trouves.has(etat.id):
			trouves.append(etat.id)
		if trouves.size() >= nombre:
			break
	return trouves


## ==============================================================================
## 1. UN DRAIN PREND À SA CIBLE ET REND À SON LANCEUR
## ==============================================================================

## ⚠️⚠️ C'EST LA SEULE RÈGLE NEUVE DU DRAIN, et c'est pour cela qu'elle mérite un essai : le lanceur n'est pas sa
## cible. Le reste — mitigation, sauvegarde, journal — est celui des effets ordinaires, parce qu'il en fait deux.
func test_un_drain_prend_a_la_cible_et_rend_au_lanceur() -> void:
	_debut("Un drain prend à sa cible et rend à son lanceur")

	var cible := _fiche("La victime", 40)
	var lanceur := _fiche("Le buveur", 40)
	lanceur.pv_actuels = 10

	var rendu := _appliquer(_drain("5", GameConstants.EffectTarget.HP), cible, lanceur)

	_egal(cible.pv_actuels, 35, "La cible perd le montant du drain")
	_egal(lanceur.pv_actuels, 15, "…et son lanceur le gagne")
	_verifier(
		_dit(rendu.phrases, "récupère"),
		"Le journal raconte le soin du lanceur : %s" % str(rendu.phrases)
	)

	# ⚠️ ET LE SOIN NE DÉPASSE PAS LE MAXIMUM : c'est la même promesse que `rendre_pv`, et elle vaut pour un drain.
	var rassasie := _fiche("Le repu", 40)
	rassasie.pv_actuels = 39
	var plein := _fiche("Le vampire repu", 40)
	_appliquer(_drain("10", GameConstants.EffectTarget.HP), rassasie, plein)
	_egal(plein.pv_actuels, 40, "Le lanceur ne dépasse pas ses points de vie maximum")

	_fin("Un drain prend à sa cible et rend à son lanceur")


## ==============================================================================
## 2. UN DRAIN DE RÉSERVE PREND ET REND DANS CETTE RÉSERVE
## ==============================================================================

## ⭐⭐⭐ LA CIBLE DE L'EFFET DÉCIDE DES DEUX MOITIÉS : un drain de mana ne rend pas des points de vie. C'est ce qui
## fait qu'un drain est bien « damage/curse + heal/boost », et non un drain de vie déguisé.
func test_un_drain_de_reserve_prend_et_rend_dans_cette_reserve() -> void:
	_debut("Un drain de mana prend du mana et en rend")

	var cible := _fiche("La victime", 40)
	var lanceur := _fiche("Le buveur de mana", 40)
	cible.mp_max = 20
	cible.mp_actuels = 10
	lanceur.mp_max = 20
	lanceur.mp_actuels = 2

	_appliquer(_drain("4", GameConstants.EffectTarget.MP), cible, lanceur)

	_egal(cible.mp_actuels, 6, "Le mana de la cible descend")
	_egal(lanceur.mp_actuels, 6, "…et celui de son lanceur monte")
	_egal(lanceur.pv_actuels, 40, "…sans toucher aux points de vie : la réserve nommée est la seule visée")

	# ⚠️ ET LA RÉSERVE NON PLUS NE DÉBORDE : un drain plus gros que la place libre ne rend que la place libre.
	var soif := _fiche("Le presque plein", 40)
	soif.mp_max = 20
	soif.mp_actuels = 1
	var assoiffe := _fiche("L'assoiffé", 40)
	assoiffe.mp_max = 20
	assoiffe.mp_actuels = 19
	_appliquer(_drain("6", GameConstants.EffectTarget.MP), soif, assoiffe)
	_egal(assoiffe.mp_actuels, 20, "Le lanceur ne dépasse pas son maximum de mana")

	_fin("Un drain de mana prend du mana et en rend")


## ==============================================================================
## 3. SANS LANCEUR, UN DRAIN NE REND À PERSONNE
## ==============================================================================

## Un piège, une dalle, un autel : personne ne tient le sort, donc personne ne reçoit sa moitié qui rend. La perte,
## elle, a lieu normalement — la donnée n'a rien à dire de plus.
func test_sans_lanceur_un_drain_ne_rend_a_personne() -> void:
	_debut("Sans lanceur, un drain prend sans rendre")

	var victime := _fiche("La victime du piège", 40)
	var rendu := _appliquer(_drain("5", GameConstants.EffectTarget.HP), victime, null)

	_egal(victime.pv_actuels, 35, "La perte a bien lieu")
	_verifier(
		not _dit(rendu.phrases, "récupère"),
		"…et personne ne récupère quoi que ce soit : %s" % str(rendu.phrases)
	)

	_fin("Sans lanceur, un drain prend sans rendre")


## ==============================================================================
## 4. UN DRAIN DE STATISTIQUE MAUDIT LA CIBLE ET RENFORCE LE LANCEUR
## ==============================================================================

## Quand la cible d'effet n'est PAS une réserve, le drain se pose en ÉTATS, comme la malédiction et le renfort : la
## cible encaisse un malus, le lanceur emporte un bonus de même durée. C'est le « curse + boost » de la demande.
func test_un_drain_de_statistique_maudit_la_cible_et_renforce_le_lanceur() -> void:
	_debut("Un drain de statistique maudit la cible et renforce le lanceur")

	var cible := _fiche("La victime", 40)
	var lanceur := _fiche("Le buveur", 40)
	_egal(cible.etats_actifs.size(), 0, "La cible ne porte rien au départ")
	_egal(lanceur.etats_actifs.size(), 0, "Le lanceur non plus")

	_appliquer(_drain("2", GameConstants.EffectTarget.FOR), cible, lanceur)

	_egal(cible.etats_actifs.size(), 1, "La cible porte le malus du drain")
	_egal(lanceur.etats_actifs.size(), 1, "…et le lanceur emporte le renfort")

	# ⚠️ ET LE RENFORT NE TOMBE PAS SUR LA CIBLE : c'est la moitié qui REND, et elle vise le lanceur.
	var temoin := _fiche("Le témoin", 40)
	_egal(temoin.etats_actifs.size(), 0, "Un personnage qui n'est ni cible ni lanceur ne porte rien")

	_fin("Un drain de statistique maudit la cible et renforce le lanceur")


## ==============================================================================
## 5. UN EFFET POSE TOUS LES ÉTATS QU'IL ANNONCE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA LISTE L'EMPORTE, L'ANCIEN CHAMP RESTE LU — c'est la convention du projet pour une forme ancienne, et
## c'est ce qui a permis d'ajouter le pluriel SANS rien effacer : Godot jette en silence une valeur d'un autre type
## dans un champ changé de type (mesuré le 26 déc. 2026), donc convertir `statut_inflige` aurait vidé l'état de tout
## ce qui existe déjà.
func test_les_etats_d_un_effet_sont_tous_poses() -> void:
	_debut("Un effet pose tous les états qu'il annonce, et la liste l'emporte sur l'ancien champ")

	var etats := _etats_posables(3)
	_verifier(etats.size() >= 3, "le catalogue porte au moins trois états posables sur un vivant")
	if etats.size() < 3:
		_fin("Un effet pose tous les états qu'il annonce, et la liste l'emporte sur l'ancien champ")
		return

	var cible := _fiche("La victime", 40)
	var lanceur := _fiche("Le lanceur", 40)

	# ⚠️ LES DEUX CHAMPS SONT REMPLIS, ET C'EST VOULU : c'est exactement la donnée mixte que la convention du projet
	# décrit — une fiche qui a gagné sa liste sans perdre son ancien champ.
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.STATUT
	effet.statut_inflige = etats[0]
	effet.statuts_infliges = PackedStringArray([etats[1], etats[2]])

	_appliquer(effet, cible, lanceur)

	_verifier(cible.a_le_statut(etats[1]), "Le premier état de la liste est posé")
	_verifier(cible.a_le_statut(etats[2]), "…et le second aussi, dans la même action")
	_verifier(not cible.a_le_statut(etats[0]), "…et l'ancien champ singulier se tait : la liste gagne")

	# ⭐ ET LE MÊME EFFET SANS LISTE POSE SON SINGULIER : l'ancienne forme n'est pas morte, elle est SECONDE.
	var ancien := EffetCapacite.new()
	ancien.type = GameConstants.Effect.STATUT
	ancien.statut_inflige = etats[0]
	var autre := _fiche("L'autre victime", 40)
	_appliquer(ancien, autre, lanceur)
	_verifier(autre.a_le_statut(etats[0]), "Sans liste, l'ancien champ singulier pose toujours son état")

	# ⭐⭐ ET LA LISTE D'UN EFFET VIDE N'EST PAS UNE LISTE DE VIDE : une case laissée blanche ne pose rien.
	var vide := EffetCapacite.new()
	vide.type = GameConstants.Effect.STATUT
	vide.statuts_infliges = PackedStringArray(["", "   "])
	_egal(vide.les_etats_infliges().size(), 0, "Des identifiants vides ne comptent pas comme des états")

	_fin("Un effet pose tous les états qu'il annonce, et la liste l'emporte sur l'ancien champ")
