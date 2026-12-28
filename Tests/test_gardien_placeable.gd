extends Node

## ⭐⭐⭐ LES PLACEABLES QUI REMPLACENT LES ÉVÉNEMENTS D'UN NIVEAU (14 janv. 2027) : une porte, un coffre
## et un boss peuvent être portés par une `FichePlaceable` — sa palette sur l'étage, sa fiche sur la case
## (`evenements_cases[coord] = { "type": "PLACEABLE", "placeable": fiche }`) — au lieu de l'ancienne forme
## (dictionnaire `PORTE_VERROUILLEE`, code `C` nu, code `B` + `rencontres_fixes`).
##
## ⚠️⚠️ CE QUE CES ESSAIS VERROUILLENT EST LA MÉCANIQUE, JAMAIS UN CONTENU : qu'un placeable qui déclare
## une rencontre soit lu comme un GARDIEN (`FichePlaceable.rencontre_fixe` → `CaseDonjon.get_rencontre_fixe`
## → `Dungeon.rencontre_de_gardien`, le placeable PRIME sur `DonjonEtage.rencontres_fixes`), qu'une porte
## portée par un placeable soit une VRAIE serrure (crochetage, enfoncement, mot, face), et qu'un coffre
## placeable reste un coffre visible et non verrouillé.
##
## ⚠️ Aucune valeur du catalogue n'est recopiée : les fiches sont montées par l'essai, et les essais
## comparent ce que le jeu relit aux CHAMPS de ces fiches. Rien n'est écrit sur disque ici.

const CHEMIN_DONJON: String = "res://Scenes/Dungeon/dungeon.gd"

var echecs: Array[String] = []


## ==============================================================================
## 1. LE GARDIEN — sa rencontre, et qui la lit
## ==============================================================================

func test_un_gardien_porte_sa_rencontre_fixe() -> void:
	var titre := "Un placeable gardien porte sa rencontre fixe, et CaseDonjon sait la lire"
	_debut(titre)

	var ordinaire := FichePlaceable.new()
	_verifier(not ordinaire.a_une_rencontre(), "Un placeable sans rencontre n'est pas un gardien")

	var gardien := FichePlaceable.new()
	gardien.id = "gardien_d_essai"
	gardien.nom = "Gardien d'essai"
	gardien.code = CodesDonjon.BOSS
	gardien.rencontre_fixe.append({"fiche": null, "quantite": 2, "distance": 0})
	_verifier(gardien.a_une_rencontre(), "⭐⭐ Un placeable qui déclare une rencontre est un gardien")

	var evt := {"type": "PLACEABLE", "placeable": gardien}
	_egal(
		CaseDonjon.get_rencontre_fixe(evt), gardien.rencontre_fixe,
		"⭐⭐⭐ CaseDonjon rend la rencontre du placeable"
	)
	_egal(
		CaseDonjon.get_rencontre_fixe({"type": "PLACEABLE", "placeable": ordinaire}),
		[] as Array[Dictionary],
		"Un placeable sans rencontre ne rend rien"
	)
	# ⚠️ L'ancienne forme (une case sans placeable) ne doit jamais faire tomber la lecture.
	_egal(
		CaseDonjon.get_rencontre_fixe({}), [] as Array[Dictionary],
		"⚠️ Une case sans placeable ne rend rien"
	)
	_egal(CaseDonjon.get_rencontre_fixe(null), [] as Array[Dictionary], "⚠️ …et une case nulle non plus")

	_fin(titre)


## ==============================================================================
## 2. LE DONJON — la rencontre du placeable PRIME sur celle de l'étage
## ==============================================================================

func test_le_donjon_demande_la_rencontre_au_placeable_puis_a_l_etage() -> void:
	var titre := "Sur une case de gardien, le donjon lit la rencontre du PLACEABLE d'abord, celle de l'étage ensuite"
	_debut(titre)

	var pos := Vector2i(2, 2)
	var de_l_etage: Array[Dictionary] = [{"fiche": null, "quantite": 1, "distance": 0}]
	var etage := DonjonEtage.new()
	etage.rencontres_fixes[pos] = de_l_etage

	# ⚠️ Le donjon est monté NU (sans `_ready`) : `rencontre_de_gardien` ne lit que `etage_actuel`,
	# `pos_joueur` et l'événement de la case, c'est ce qui la rend vérifiable sans lancer de scène.
	var donjon: Node = (load(CHEMIN_DONJON) as GDScript).new()
	donjon.set("etage_actuel", etage)
	donjon.set("pos_joueur", pos)

	# 1. Un placeable gardien : il PRIME sur la rencontre de l'étage.
	var du_placeable: Array[Dictionary] = [{"fiche": null, "quantite": 5, "distance": 0}]
	var gardien := FichePlaceable.new()
	gardien.code = CodesDonjon.BOSS
	gardien.rencontre_fixe.assign(du_placeable)
	_egal(
		donjon.call("rencontre_de_gardien", {"type": "PLACEABLE", "placeable": gardien}), du_placeable,
		"⭐⭐⭐ La rencontre du placeable prime sur celle de l'étage"
	)

	# 2. Un placeable qui ne garde rien (ou une case sans placeable) : l'ancienne forme reste lue.
	var muet := FichePlaceable.new()
	muet.code = CodesDonjon.BOSS
	_egal(
		donjon.call("rencontre_de_gardien", {"type": "PLACEABLE", "placeable": muet}), de_l_etage,
		"⭐⭐ Sans rencontre sur le placeable, l'étage décide encore"
	)
	_egal(
		donjon.call("rencontre_de_gardien", {}), de_l_etage,
		"…et une case sans événement aussi"
	)

	# 3. Ailleurs, sans placeable ni rencontre d'étage : vide — la salle reste silencieuse.
	donjon.set("pos_joueur", Vector2i(9, 9))
	_egal(
		donjon.call("rencontre_de_gardien", {}), [] as Array[Dictionary],
		"Sans placeable ni rencontre d'étage, il n'y a personne à affronter"
	)

	# 4. Sans étage ouvert : le placeable parle encore (il porte sa donnée), le reste se tait.
	donjon.set("etage_actuel", null)
	_egal(
		donjon.call("rencontre_de_gardien", {"type": "PLACEABLE", "placeable": gardien}), du_placeable,
		"⚠️ Sans étage ouvert, la fiche du placeable ne fait pas tomber le donjon"
	)
	_egal(
		donjon.call("rencontre_de_gardien", {}), [] as Array[Dictionary],
		"⚠️ …et une case vide sans étage ne rend rien"
	)

	donjon.free()
	_fin(titre)


## ==============================================================================
## 3. LA PORTE PLACEABLE — crochetage, enfoncement, mot, face
## ==============================================================================

func test_la_porte_placeable_se_crochete_et_se_force_comme_une_porte() -> void:
	var titre := "Une porte déclarée par un placeable est une serrure : crochetage, enfoncement, mot, face"
	_debut(titre)

	var porte := FichePlaceable.new()
	porte.id = "porte_d_essai"
	porte.nom = "Porte d'essai"
	porte.code = CodesDonjon.PORTE_VERROUILLEE
	porte.text_message = "Une porte d'essai, cerclée de fer."
	porte.est_face = true
	porte.bloque_le_passage = true
	porte.serrure_difficulte = 17
	porte.dd_solidite_d20 = 19
	var evt := {"type": "PLACEABLE", "placeable": porte}

	_verifier(
		Serrure.est_serrure(evt),
		"⭐⭐ Serrure.est_serrure reconnaît la difficulté portée par le placeable"
	)
	_egal(
		Serrure.get_difficulte(evt), porte.serrure_difficulte,
		"⭐⭐ Le crochetage vise la difficulté du placeable"
	)
	_verifier(Serrure.est_forcable(evt), "⭐⭐ Une porte qui déclare une solidité s'enfonce")
	_egal(
		Serrure.get_solidite(evt), porte.dd_solidite_d20,
		"…contre la solidité du placeable"
	)
	_egal(
		CaseDonjon.get_message(evt), porte.text_message,
		"⭐⭐ Le mot de la porte quand elle est close vient du placeable (text_message)"
	)
	_egal(CaseDonjon.get_cle_requise(evt), "", "Sans clé nommée, la porte ne demande aucune clé")
	_verifier(not Fouille.est_cache(evt), "Une porte en évidence ne se cherche pas")

	# ⚠️ Sans solidité déclarée, la porte ne s'enfonce pas — mais se crochète toujours.
	porte.dd_solidite_d20 = 0
	_verifier(not Serrure.est_forcable(evt), "⚠️ Sans solidité déclarée, la porte ne s'enfonce pas")
	_verifier(Serrure.est_serrure(evt), "…elle reste une serrure à crocheter")

	# La FACE : un placeable `est_face` sur une case de SOL occupe la face du dessin comme une porte codée.
	var etage := DonjonEtage.new()
	etage.carte_grille = ["#  #  #", "#  .  #", "#  #  #"]
	var sur_le_sol := Vector2i(1, 1)
	_egal(etage.get_code_case(sur_le_sol), CodesDonjon.SOL, "La case d'essai est du sol")
	_verifier(not etage.bouche_la_vue(sur_le_sol), "Sans placeable, une case de sol ne bouche pas la vue")
	etage.evenements_cases[sur_le_sol] = evt
	_verifier(
		etage.bouche_la_vue(sur_le_sol),
		"⭐⭐ Un placeable est_face occupe la face du dessin"
	)
	porte.est_face = false
	_verifier(
		not etage.bouche_la_vue(sur_le_sol),
		"…et ne la bouche plus quand il ne se met pas en face"
	)

	_fin(titre)


## ==============================================================================
## 4. LE COFFRE PLACEABLE — visible, sans serrure, sans clé
## ==============================================================================

func test_un_coffre_placeable_reste_un_coffre_ouvert_a_la_main() -> void:
	var titre := "Un coffre déclaré par un placeable reste un coffre de la famille C, visible et non verrouillé"
	_debut(titre)

	var coffre := FichePlaceable.new()
	coffre.id = "coffre_d_essai"
	coffre.nom = "Coffre d'essai"
	coffre.code = CodesDonjon.COFFRE
	var evt := {"type": "PLACEABLE", "placeable": coffre}

	# C'est le CODE qui pilote le comportement du coffre (voir dungeon.gd : famille COFFRE).
	_verifier(
		CodesDonjon.est_de_famille(coffre.code, CodesDonjon.COFFRE),
		"⭐⭐ Le code du placeable met la case dans la famille COFFRE"
	)
	_egal(
		CaseDonjon.get_placeable(evt), coffre,
		"⭐⭐⭐ La case rend bien le placeable qui la porte"
	)
	_verifier(not Serrure.est_serrure(evt), "Un coffre sans difficulté de serrure n'est pas verrouillé")
	_verifier(not Serrure.est_forcable(evt), "…et sans solidité, il n'y a rien à enfoncer")
	_egal(CaseDonjon.get_cle_requise(evt), "", "…il ne demande aucune clé")
	_verifier(not Fouille.est_cache(evt), "Un coffre en évidence ne se cherche pas")

	# Un coffre qui, lui, déclare une serrure se crochète : c'est le MÊME mécanisme que la porte.
	coffre.serrure_difficulte = 12
	_verifier(Serrure.est_serrure(evt), "⭐ Un coffre placeable qui déclare une serrure se crochète")
	_egal(Serrure.get_difficulte(evt), coffre.serrure_difficulte, "…à la difficulté qu'il déclare")

	_fin(titre)


## ==============================================================================
## LES OUTILS DE L'ESSAI
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	for echec in echecs:
		print("    ✗ %s" % echec)
	push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])
