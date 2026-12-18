extends Node
## ⭐⭐⭐ LES BONUS DE SAUVEGARDE CONTRE CERTAINS TYPES (18 déc. 2026 — demande de l'auteur : « un système de
## bonus spécifique aux jets de sauvegarde, quels qu'ils soient, contre certains types »).
##
## CE QUE CES ESSAIS PROTÈGENT : un effet qui vise `SAUVEGARDES_CONTRE_TYPES` ajoute sa formule au jet de
## sauvegarde de qui le porte, MAIS SEULEMENT quand le type de l'effet SUBI recoupe sa liste. Sans le
## garde-fou, un anneau « +2 contre le feu » aiderait contre tout ; sans la règle, il n'aiderait contre rien.
##
## ⚠️ CE QU'ON NE RECOPIE PAS : aucun identifiant d'état, aucun nom de sort. Les effets sont MONTÉS ICI (la
## règle du projet — un test ne recopie jamais une donnée du catalogue), et le seul état dont on a besoin est
## pris DANS le catalogue, par sa propriété.
##
## ⚠️ AUCUN DÉ N'EST EN JEU : `details_jet_de_sauvegarde` tire bien un d20, mais ce qu'on lit n'en dépend pas
## (le bonus, le total, les types). L'ordre des tirages du jeu n'est donc pas concerné par ces essais.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	var detail := PackedStringArray()
	for message in echecs:
		detail.append(message)
	push_error("%s : %d échec(s) — %s" % [titre, echecs.size(), ", ".join(detail)])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])


## ==============================================================================
## LE MATÉRIEL D'ESSAI
## ==============================================================================

## Un effet de laboratoire : un type, une cible de statistique, une formule.
func _effet(type_effet: GameConstants.Effect, cible: GameConstants.EffectTarget, formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type_effet
	effet.cible_stat = cible
	effet.formule = formule
	return effet


## L'EFFET SUBI : des dégâts d'un type donné, et une sauvegarde de Réflexe.
func _degats_de(type_degats: GameConstants.TypeDegats) -> EffetCapacite:
	var effet := _effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "1d6")
	effet.type_degats = type_degats
	effet.sauvegarde = GameConstants.TypeSauvegarde.REFLEXE
	effet.si_reussite = GameConstants.EffetSauvegarde.DEMI_DEGATS
	return effet


## ⚠️ L'ENTRÉE D'ÉTAT EST COMPLÈTE, `valeur` COMPRISE : c'est la forme que `FicheEntite._modificateurs`
## relit quand il somme les états portés — mesuré à l'écriture de ces essais, une entrée sans elle fait
## échouer `get_stat_totale`.
func _poser(cible: FicheEntite, nom: String, formule: String, types: Array) -> EffetCapacite:
	var bonus := _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.SAUVEGARDES_CONTRE_TYPES, formule)
	var liste: Array[String] = []
	for mot in types:
		liste.append(str(mot))
	bonus.types = liste
	cible.etats_actifs.append({
		"nom": nom, "statut": "", "tours_restants": -1,
		"effet": bonus, "valeur": DiceUtils.get_value(formule),
	})
	return bonus


func _cible() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Cible d'essai"
	return fiche


## ==============================================================================
## 1. LE BONUS NE JOUE QUE CONTRE SON TYPE
## ==============================================================================

func test_le_bonus_ne_joue_que_contre_son_type() -> void:
	_debut("Un bonus ne joue que contre le type qu'il déclare")

	var regles := ReglesD20.new()
	var cible := _cible()
	_poser(cible, "Anneau de protection", "2", ["feu"])

	var attendus: Array[String] = ["feu"]
	var contre_le_feu: Dictionary = regles.details_jet_de_sauvegarde(cible, _degats_de(GameConstants.TypeDegats.FEU), 20)
	_egal(int(contre_le_feu.get("bonus", 0)), 2, "Contre le feu, le bonus s'ajoute")
	_egal(contre_le_feu.get("bonus_types", []), attendus, "…et il dit contre quoi il a aidé")
	_egal(int(contre_le_feu.get("valeur", 0)), 2, "…il entre donc dans le total du jet")

	var contre_le_froid: Dictionary = regles.details_jet_de_sauvegarde(cible, _degats_de(GameConstants.TypeDegats.FROID), 20)
	_egal(int(contre_le_froid.get("bonus", 0)), 0, "Contre le froid, il ne dit rien")
	_egal(int(contre_le_froid.get("valeur", 0)), 0, "…et le total ne bouge pas")

	_fin("Un bonus ne joue que contre le type qu'il déclare")


## ==============================================================================
## 2. UNE LISTE VIDE VAUT « TOUS LES TYPES »
## ==============================================================================

func test_une_liste_vide_vaut_tous_les_types() -> void:
	_debut("Sans liste, le bonus vaut pour toutes les sauvegardes")

	var regles := ReglesD20.new()
	var cible := _cible()
	_poser(cible, "Bénédiction générale", "1", [])

	var contre_le_froid: Dictionary = regles.details_jet_de_sauvegarde(cible, _degats_de(GameConstants.TypeDegats.FROID), 20)
	_egal(int(contre_le_froid.get("bonus", 0)), 1, "Elle s'applique au froid")
	var contre_l_acide: Dictionary = regles.details_jet_de_sauvegarde(cible, _degats_de(GameConstants.TypeDegats.ACIDE), 20)
	_egal(int(contre_l_acide.get("bonus", 0)), 1, "…et à l'acide")
	_egal(contre_l_acide.get("bonus_types", []), ["acide"] as Array, "…en nommant le type subi")

	_fin("Sans liste, le bonus vaut pour toutes les sauvegardes")


## ==============================================================================
## 3. « SPELL » SE DÉDUIT DE LA CAPACITÉ SOURCE
## ==============================================================================

func test_spell_se_deduit_de_la_categorie() -> void:
	_debut("Un bonus contre les sorts reconnaît un sort à sa catégorie")

	var regles := ReglesD20.new()
	var cible := _cible()
	_poser(cible, "Amulette anti-sort", "3", ["spell"])

	var sort := FicheCapacite.new()
	sort.nom = "Sort d'essai"
	sort.categorie = "Sort"
	var competence := FicheCapacite.new()
	competence.nom = "Compétence d'essai"
	competence.categorie = "Compétence"

	var par_un_sort: Dictionary = regles.details_jet_de_sauvegarde(cible, _degats_de(GameConstants.TypeDegats.FEU), 20, sort)
	_egal(int(par_un_sort.get("bonus", 0)), 3, "Le bonus joue contre un sort")

	var par_une_competence: Dictionary = regles.details_jet_de_sauvegarde(
		cible, _degats_de(GameConstants.TypeDegats.FEU), 20, competence
	)
	_egal(int(par_une_competence.get("bonus", 0)), 0, "…et pas contre une compétence")

	_fin("Un bonus contre les sorts reconnaît un sort à sa catégorie")


## ==============================================================================
## 4. UN MOT ÉCRIT À LA MAIN — L'EXEMPLE DE L'AUTEUR
## ==============================================================================

func test_un_mot_ecrit_a_la_main_compte_comme_un_type() -> void:
	_debut("Un pouvoir étiqueté « psychique » est attrapé par un bonus contre le psychique")

	var regles := ReglesD20.new()
	var cible := _cible()
	_poser(cible, "Casque anti-psychique", "4", ["psychique"])

	# L'EFFET DE L'EXEMPLE : un pouvoir étiqueté à la main, qui ne fait AUCUN dégât psychique (son type de
	# dégâts reste celui par défaut, la MAGIE). L'étiquette est donc la seule raison de la correspondance.
	var pouvoir := _effet(GameConstants.Effect.STATUT, GameConstants.EffectTarget.AUCUN, "")
	pouvoir.sauvegarde = GameConstants.TypeSauvegarde.VOLONTE
	pouvoir.type_degats = GameConstants.TypeDegats.MAGIQUE
	pouvoir.types = ["Psychique"]

	var mots: Array[String] = ReglesCombat.types_de_l_effet(pouvoir, null)
	_verifier(mots.has("psychique"), "Le mot écrit se retrouve tel quel (casse comprise)")
	_verifier(not mots.has("aucun"), "« Aucun » n'est jamais un type")
	_verifier(mots.has("magique"), "…et le type de dégâts se déduit tout seul")

	var details: Dictionary = regles.details_jet_de_sauvegarde(cible, pouvoir, 20)
	_egal(int(details.get("bonus", 0)), 4, "Le bonus contre le psychique attrape ce pouvoir")

	_fin("Un pouvoir étiqueté « psychique » est attrapé par un bonus contre le psychique")


## ==============================================================================
## 5. L'EFFET L'EMPORTE SUR SA CAPACITÉ
## ==============================================================================

func test_la_liste_de_l_effet_emporte_sur_celle_de_la_capacite() -> void:
	_debut("Un effet qui déclare ses types ne garde pas ceux de sa capacité")

	var capacite := FicheCapacite.new()
	capacite.nom = "Capacité d'essai"
	var mots_capacite: Array[String] = ["acide"]
	capacite.types = mots_capacite

	# ⚠️ LE TYPE DE DÉGÂTS DE L'EFFET EST CHOISI POUR NE PAS INTERFÉRER : il est DÉDUIT, lui, et cet essai ne
	# parle que des MOTS ÉCRITS — un effet de Feu porterait « feu » de toute façon, quelle que soit la liste.
	var effet := _degats_de(GameConstants.TypeDegats.MAGIQUE)
	var mots_du_defaut: Array[String] = ReglesCombat.types_de_l_effet(effet, capacite)
	_verifier(mots_du_defaut.has("acide"), "Sans liste à lui, l'effet hérite de celle de sa capacité")

	var mots_a_lui: Array[String] = ["froid"]
	effet.types = mots_a_lui
	var mots_a_lui_lus: Array[String] = ReglesCombat.types_de_l_effet(effet, capacite)
	_verifier(mots_a_lui_lus.has("froid"), "Sa propre liste se lit")
	_verifier(not mots_a_lui_lus.has("acide"), "…et celle de la capacité est alors ignorée")

	_fin("Un effet qui déclare ses types ne garde pas ceux de sa capacité")


## ==============================================================================
## 6. LE TOTAL DE LA FICHE NE COMPTE PAS LE BONUS DEUX FOIS
## ==============================================================================

func test_le_total_de_la_fiche_ignore_le_bonus_conditionnel() -> void:
	_debut("Le bonus conditionnel n'entre pas dans le total ordinaire de la fiche")

	var cible := _cible()
	_egal(cible.get_stat_totale("reflexe"), 0, "La cible part sans sauvegarde de Réflexe")
	_poser(cible, "Anneau de protection", "5", ["feu"])
	_egal(cible.get_stat_totale("reflexe"), 0,
		"…et un bonus conditionnel n'y entre pas : c'est la porte du jet qui l'ajoute, sinon il compterait deux fois")

	var regles := ReglesD20.new()
	var details: Dictionary = regles.details_jet_de_sauvegarde(cible, _degats_de(GameConstants.TypeDegats.FEU), 20)
	_egal(int(details.get("valeur", 0)), 5, "Le jet, lui, le reçoit une fois — et une seule")

	_fin("Le bonus conditionnel n'entre pas dans le total ordinaire de la fiche")


## ==============================================================================
## 7. LE JOURNAL DIT D'OÙ VIENT LE BONUS
## ==============================================================================

func test_le_journal_dit_le_bonus_et_son_type() -> void:
	_debut("Le journal écrit le bonus et son type, et reste muet quand il n'y en a pas")

	var regles := ReglesD20.new()
	var cible := _cible()
	_poser(cible, "Anneau de protection", "2", ["feu"])

	var avec: Dictionary = regles.details_jet_de_sauvegarde(cible, _degats_de(GameConstants.TypeDegats.FEU), 20)
	var phrase := JournalDeCombat.detail_de_la_sauvegarde(avec)
	print("  %s" % phrase)
	_verifier(phrase.contains("dont"), "La phrase dit que le bonus est compté")
	_verifier(phrase.contains("feu"), "…et contre quoi il a aidé")

	var sans: Dictionary = regles.details_jet_de_sauvegarde(cible, _degats_de(GameConstants.TypeDegats.FROID), 20)
	var phrase_muette := JournalDeCombat.detail_de_la_sauvegarde(sans)
	_verifier(not phrase_muette.contains("dont"), "Sans bonus, la phrase ne change pas d'un mot")

	_fin("Le journal écrit le bonus et son type, et reste muet quand il n'y en a pas")


## ==============================================================================
## 8. UN OBJET ÉQUIPÉ DONNE SON BONUS SANS ÉTAT
## ==============================================================================

## ⭐⭐⭐ LA SECONDE FAÇON DE DONNER LE BONUS (21 déc. 2026 — demande de l'auteur : « un champ dans les
## classes/objets et effets pour permettre d'octroyer des bonus spécifiques ») : l'objet ÉQUIPÉ porte le sien dans
## SA fiche, sans qu'un état intermédiaire n'ait à exister. ⚠️ La comparaison des types est la MÊME, et c'est
## `FicheEntite.get_bonus_de_sauvegarde_contre` qui la confie à `ReglesD20.les_types_se_recoupent`.
##
## ⚠️ On l'éprouve sur un objet MONTÉ ICI, jamais sur une entrée du catalogue de l'auteur.
func test_un_objet_equipe_donne_son_bonus_sans_etat() -> void:
	_debut("Un objet équipé donne son bonus conditionnel, sans passer par un état")

	var regles := ReglesD20.new()
	var cible := _cible()
	var anneau := FicheItem.new()
	anneau.nom = "Anneau de protection"
	anneau.bonus_sauvegarde_contre = 2
	var mots: Array[String] = ["feu"]
	anneau.types_sauvegarde = mots
	cible.equipement[GameConstants.SlotType.AUCUN] = anneau

	var contre_le_feu: Dictionary = regles.details_jet_de_sauvegarde(cible, _degats_de(GameConstants.TypeDegats.FEU), 20)
	_egal(int(contre_le_feu.get("bonus", 0)), 2, "L'anneau équipé donne son bonus contre le feu")
	_egal(int(contre_le_feu.get("valeur", 0)), 2, "…et il entre dans le total du jet")

	var contre_le_froid: Dictionary = regles.details_jet_de_sauvegarde(cible, _degats_de(GameConstants.TypeDegats.FROID), 20)
	_egal(int(contre_le_froid.get("bonus", 0)), 0, "…et rien du tout contre le froid")

	_fin("Un objet équipé donne son bonus conditionnel, sans passer par un état")
