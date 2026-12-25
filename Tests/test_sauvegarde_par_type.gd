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


## ⚠️⚠️ ET LE BONUS ÉCRIT SES TYPES VISÉS DANS `types_vises`, JAMAIS DANS `types` (25 déc. 2026) : `types` dit ce que
## l'effet EST, `types_vises` ce qu'il VISE — c'est la séparation demandée par l'auteur, et elle est éprouvée par
## l'essai nº 12. ⚠️ Une liste de types visés VIDE vaut « tous les types » (l'essai nº 2).
## ⚠️ L'ENTRÉE D'ÉTAT EST COMPLÈTE, `valeur` COMPRISE : c'est la forme que `FicheEntite._modificateurs`
## relit quand il somme les états portés — mesuré à l'écriture de ces essais, une entrée sans elle fait
## échouer `get_stat_totale`.
func _poser(cible: FicheEntite, nom: String, formule: String, types: Array) -> EffetCapacite:
	var bonus := _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.SAUVEGARDES_CONTRE_TYPES, formule)
	var liste: Array[String] = []
	for mot in types:
		liste.append(str(mot))
	bonus.types_vises = liste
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
## `FicheEntite.get_bonus_de_sauvegarde_contre` qui la confie à `ReglesD20.le_bonus_contre_types`.
##
## ⭐⭐⭐⭐⭐ ET CE BONUS EST UN DICTIONNAIRE DEPUIS LE 25 DÉC. 2026 (`{ type : montant }`) : le couple « un montant + une
## liste de types » a disparu, et c'est ce qui permet au même OBJET de donner +2 contre un type et -1 contre un autre
## (l'essai nº 11). ⚠️ On l'éprouve sur un objet MONTÉ ICI, jamais sur une entrée du catalogue de l'auteur.
func test_un_objet_equipe_donne_son_bonus_sans_etat() -> void:
	_debut("Un objet équipé donne son bonus conditionnel, sans passer par un état")

	var regles := ReglesD20.new()
	var cible := _cible()
	# ⚠️ LES MOTS SE LISENT SUR LES EFFETS SUBIS, jamais en clair — et l'on vérifie qu'ils diffèrent, sinon la suite
	# serait vraie pour la mauvaise raison.
	var feu := _mot_du_type(GameConstants.TypeDegats.FEU)
	var froid := _mot_du_type(GameConstants.TypeDegats.FROID)
	_verifier(not feu.is_empty() and feu != froid, "⭐ Le feu et le froid portent deux mots distincts")

	var anneau := FicheItem.new()
	anneau.nom = "Anneau de protection"
	var son_bonus: Dictionary[String, int] = {}
	son_bonus[feu] = 2
	anneau.bonus_sauvegarde_contre = son_bonus
	cible.equipement[GameConstants.SlotType.AUCUN] = anneau

	var contre_le_feu: Dictionary = regles.details_jet_de_sauvegarde(cible, _degats_de(GameConstants.TypeDegats.FEU), 20)
	_egal(int(contre_le_feu.get("bonus", 0)), 2, "L'anneau équipé donne son bonus contre le feu")
	_egal(int(contre_le_feu.get("valeur", 0)), 2, "…et il entre dans le total du jet")

	var contre_le_froid: Dictionary = regles.details_jet_de_sauvegarde(cible, _degats_de(GameConstants.TypeDegats.FROID), 20)
	_egal(int(contre_le_froid.get("bonus", 0)), 0, "…et rien du tout contre le froid")

	_fin("Un objet équipé donne son bonus conditionnel, sans passer par un état")


## ==============================================================================
## 9. LA CLASSE ET LA RACE DONNENT LEUR BONUS, ET ILS S'ADDITIONNENT
## ==============================================================================

## ⭐⭐⭐⭐⭐ LES TRAITS DE FICHE (25 déc. 2026 — demande de l'auteur : « on avait aussi ce champ type dans la définition de
## classe (de paire avec "bonus sauvegarde contre"), mais pas dans la définition de race »). TROIS fiches savent donner
## ce bonus : un OBJET ÉQUIPÉ, la CLASSE, et désormais la RACE. Les trois se comptent au même endroit, avec la même
## comparaison de types, et ils s'ADDITIONNENT — c'est le même jet de sauvegarde.
##
## ⚠️⚠️ NI CETTE CLASSE NI CETTE RACE NE SONT DES DONNÉES : elles sont montées ici, et leur lecture passe par une fiche
## qui la surcharge (`FicheAvecTraits`) — `DefinitionsPersonnage` est un catalogue statique, sans porte d'écriture, et
## rien n'est écrit dans un `.tres`. ⚠️ Les mots des types se LISENT sur `GameConstants.TypeDegats` : aucune valeur du
## catalogue n'est recopiée, et le jour où un type de dégâts change de nom, cet essai suit tout seul.
class FicheAvecTraits extends FicheEntite:
	var def_classe: DefinitionClasse = null
	var def_race: DefinitionRace = null

	func get_definition_classe() -> DefinitionClasse:
		return def_classe

	func get_definition_race() -> DefinitionRace:
		return def_race


## ⚠️⚠️ LES MOTS DES TYPES SE DÉDUISENT, ILS NE S'ÉCRIVENT PAS ICI : `GameConstants.TypeDegats` est un ÉNUMÉRÉ, donc
## `str(TypeDegats.FEU)` rend « 3 » et non « feu » (mesuré — c'est ce qui a fait tomber la première version de cet
## essai). Le mot que le MOTEUR écrit se demande donc à SA porte, `ReglesCombat.types_de_l_effet`, sur l'effet subi
## lui-même : c'est exactement la liste que le bonus devra recouper, et le jour où le vocabulaire des types change,
## l'essai suit tout seul.
func _mots_de_l_effet(effet: EffetCapacite) -> Array[String]:
	return ReglesCombat.types_de_l_effet(effet)


## LA FICHE TÉMOIN : une classe et une race montées à la main, chacune avec son bonus — un DICTIONNAIRE
## { type : montant } dont les clés sont les mots que le moteur donne à l'effet subi.
func _avec_traits(mots: Array[String]) -> FicheAvecTraits:
	var cible := FicheAvecTraits.new()
	cible.nom = "Cible d'essai"
	var def_classe := DefinitionClasse.new()
	def_classe.bonus_sauvegarde_contre = _bonus(mots, 2)
	cible.def_classe = def_classe
	var def_race := DefinitionRace.new()
	def_race.bonus_sauvegarde_contre = _bonus(mots, 1)
	cible.def_race = def_race
	return cible


## ⚠️ CHAQUE FICHE REÇOIT SON PROPRE DICTIONNAIRE : deux ressources qui partageraient le même objet se modifieraient
## ensemble, et l'essai nº 9 remplace justement celui de la race.
func _bonus(mots: Array[String], montant: int) -> Dictionary[String, int]:
	var bonus: Dictionary[String, int] = {}
	for mot in mots:
		bonus[mot] = montant
	return bonus


## LE MOT QU'UN TYPE DE DÉGÂTS PORTE, lu sur l'effet qui le produit (voir `_mots_de_l_effet`) : aucune donnée du
## catalogue n'est recopiée ici, et le jour où un type change de nom, l'essai suit tout seul.
func _mot_du_type(type_degats: GameConstants.TypeDegats) -> String:
	var mots := _mots_de_l_effet(_degats_de(type_degats))
	if mots.is_empty():
		return ""
	return mots[0]


func test_la_classe_et_la_race_donnent_leur_bonus() -> void:
	var titre := "Un bonus de la classe et un de la race s'ajoutent au jet — et rien ne se pose à côté"
	_debut(titre)
	var regles := ReglesD20.new()

	# L'EFFET SUBI, ET LES MOTS QUE LE MOTEUR LUI DONNE : ce sont eux que les deux traits devront recouper.
	var subi := _degats_de(GameConstants.TypeDegats.FEU)
	var mots := _mots_de_l_effet(subi)
	_verifier(not mots.is_empty(), "⭐ Le moteur donne bien un mot au type de cet effet")
	var cible := _avec_traits(mots)

	# 1. LE TYPE DÉCLARÉ : les deux traits se comptent, et ils s'ADDITIONNENT — rien n'écrase rien.
	var contre_son_type: Dictionary = regles.details_jet_de_sauvegarde(cible, subi, 20)
	_egal(int(contre_son_type.get("bonus", 0)), 3, "La classe (+2) et la race (+1) s'ajoutent contre leur type")

	# 2. UN AUTRE TYPE : la comparaison des types vaut pour les deux traits. ⚠️ On vérifie D'ABORD que l'effet témoin
	# parle vraiment d'un autre type — sans cela, ce qui suit serait vrai pour la mauvaise raison.
	var autre := _degats_de(GameConstants.TypeDegats.FROID)
	var mots_de_l_autre := _mots_de_l_effet(autre)
	_verifier(
		not mots_de_l_autre.is_empty() and mots_de_l_autre != mots,
		"⭐ L'effet témoin parle d'un AUTRE type (%s contre %s)" % [str(mots_de_l_autre), str(mots)]
	)
	var contre_l_autre: Dictionary = regles.details_jet_de_sauvegarde(cible, autre, 20)
	_egal(int(contre_l_autre.get("bonus", 0)), 0, "…et aucun des deux traits ne le concerne")

	# 3. ⚠️ LA MÊME RÈGLE DES DEUX CÔTÉS : « contre TOUT » s'écrit maintenant avec la CLÉ `tout` du dictionnaire — une
	# liste VIDE le disait avant, et un dictionnaire n'a plus de liste. C'est la règle que la fiche confie à
	# `ReglesD20.le_bonus_contre_types`, pour une classe comme pour une race.
	var tout_seul: Dictionary[String, int] = {}
	tout_seul[GameConstants.MOT_DE_TOUS_LES_TYPES] = 1
	cible.def_race.bonus_sauvegarde_contre = tout_seul
	var partout: Dictionary = regles.details_jet_de_sauvegarde(cible, autre, 20)
	_egal(int(partout.get("bonus", 0)), 1, "Une race qui dit « tout » protège de tout : seul son montant reste")

	# 4. ET SANS AUCUN DES DEUX : la voie ordinaire ne change pas d'un point, c'est la promesse des deux champs.
	var nue := FicheAvecTraits.new()
	nue.nom = "Sans classe ni race"
	var sans_rien: Dictionary = regles.details_jet_de_sauvegarde(nue, subi, 20)
	_egal(int(sans_rien.get("bonus", 0)), 0, "Sans classe ni race, il n'y a rien à compter")

	_fin(titre)


## ==============================================================================
## 10. LE TRAIT SE LIT DANS LES DEUX RÉSUMÉS
## ==============================================================================

## ⭐⭐⭐ DEMANDE DE L'AUTEUR, 25 déc. 2026 : « oui c'est toujours intéressant de l'avoir dans le résumé ». La CLASSE et
## la RACE portent le même couple de champs, donc elles doivent écrire la MÊME phrase — et c'est le CATALOGUE qui la
## compose (`Statuts.formater_le_bonus_contre`, qui seul sait nommer un état).
##
## ⚠️ AUCUN MOT N'EST ÉCRIT EN CLAIR ICI : la phrase attendue se demande à la même porte que celle qui l'écrit. Ce qui
## est éprouvé, c'est le MÉCANISME : le résumé ne dit rien sans trait, il porte la phrase quand le trait existe, et un
## identifiant d'état du catalogue y arrive sous son NOM (« fear » → « Peur ») tandis qu'un type de dégâts reste tel
## quel — parce que le catalogue ne le connaît pas comme état, et que c'est la bonne réponse.
func test_le_trait_se_lit_dans_les_deux_resumes() -> void:
	var titre := "Le bonus conditionnel se lit dans le résumé de la classe ET dans celui de la race"
	_debut(titre)
	var subi := _degats_de(GameConstants.TypeDegats.FEU)
	var mots := _mots_de_l_effet(subi)
	var rien := ""

	# 1. RIEN D'ÉCRIT : un dictionnaire VIDE ne compose aucune phrase, donc aucun des deux résumés ne s'allonge.
	var muettes := _avec_traits(mots)
	var rien_du_tout: Dictionary[String, int] = {}
	muettes.def_classe.bonus_sauvegarde_contre = rien_du_tout
	muettes.def_race.bonus_sauvegarde_contre = rien_du_tout
	_egal(
		Statuts.formater_le_bonus_contre({}), rien,
		"Un dictionnaire vide ne compose AUCUNE phrase (c'est ainsi qu'une fiche muette n'ajoute pas de ligne vide)"
	)
	var resume_muet := muettes.def_race.get_resume()

	# 2. LE TRAIT ÉCRIT (la classe +2, la race +1 — le montage de `_avec_traits`) : la phrase arrive dans les deux.
	var avec := _avec_traits(mots)
	_verifier(
		avec.def_classe.get_resume().contains(Statuts.formater_le_bonus_contre(_bonus(mots, 2))),
		"⭐ Le résumé de la CLASSE porte « %s »" % Statuts.formater_le_bonus_contre(_bonus(mots, 2))
	)
	_verifier(
		avec.def_race.get_resume().contains(Statuts.formater_le_bonus_contre(_bonus(mots, 1))),
		"⭐ Le résumé de la RACE porte « %s »" % Statuts.formater_le_bonus_contre(_bonus(mots, 1))
	)
	_verifier(
		avec.def_race.get_resume().length() > resume_muet.length(),
		"…et le résumé s'ALLONGE de ce trait : c'est bien lui qu'on lit"
	)

	# 3. LE NOM D'UN ÉTAT DU CATALOGUE arrive sous sa forme longue (premier ÉTAT ÉCRIT, jamais un état fabriqué par un
	# autre essai — voir l'en-tête de `test_types_d_effet.gd`).
	var identifiants := Statuts.get_ids_des_fichiers()
	if not identifiants.is_empty():
		var etat := str(identifiants[0])
		var une_liste: Array[String] = [etat]
		var phrase := Statuts.formater_le_bonus_contre(_bonus(une_liste, 1))
		_verifier(
			phrase.contains(Statuts.get_nom(etat)),
			"Le trait nomme un état du catalogue par son NOM : « %s »" % phrase
		)
	_fin(titre)


## ==============================================================================
## 11. UN BONUS SUR UN TYPE, UN MALUS SUR UN AUTRE — LA RAISON DU DICTIONNAIRE
## ==============================================================================

## ⭐⭐⭐⭐⭐ DEMANDE DE L'AUTEUR, 25 déc. 2026 : « on peut très bien avoir un bonus sur un type et un malus sur un autre ».
## C'est exactement ce que l'ancien couple (un montant UNIQUE pour toute une liste de types) ne savait pas écrire, et
## c'est ce que le dictionnaire `{ type : montant }` rend possible : chaque clé porte son nombre, signe compris.
##
## ⚠️ ON ÉPROUVE LE MÉCANISME, jamais un équilibrage : les mots viennent des effets subis (le feu et le froid), les
## montants sont ceux du montage d'essai, et l'on vérifie que le jet de l'un MONTE pendant que celui de l'autre DESCEND.
func test_un_bonus_sur_un_type_et_un_malus_sur_un_autre() -> void:
	var titre := "Un même trait peut donner un bonus sur un type et un malus sur un autre"
	_debut(titre)
	var regles := ReglesD20.new()
	var feu := _mot_du_type(GameConstants.TypeDegats.FEU)
	var froid := _mot_du_type(GameConstants.TypeDegats.FROID)
	_verifier(not feu.is_empty() and feu != froid, "⭐ Le feu et le froid portent deux mots distincts")

	var cible := _avec_traits([feu] as Array[String])

	# 1. LE BONUS, tel que `_avec_traits` le monte : la classe +2 et la race +1 sur le feu, et ils s'additionnent.
	var contre_le_feu: Dictionary = regles.details_jet_de_sauvegarde(
		cible, _degats_de(GameConstants.TypeDegats.FEU), 20
	)
	_egal(int(contre_le_feu.get("bonus", 0)), 3, "Sur son type, le trait AJOUTE ses points")

	# 2. LE MALUS SUR L'AUTRE TYPE : le même trait, écrit avec un montant NÉGATIF, RETIRE des points.
	var def_classe: DefinitionClasse = cible.def_classe
	def_classe.bonus_sauvegarde_contre = _bonus([froid] as Array[String], -2)
	cible.def_race.bonus_sauvegarde_contre = {} as Dictionary[String, int]
	var contre_le_froid: Dictionary = regles.details_jet_de_sauvegarde(
		cible, _degats_de(GameConstants.TypeDegats.FROID), 20
	)
	_egal(int(contre_le_froid.get("bonus", 0)), -2, "Sur l'autre type, le même trait RETIRE deux points")

	# 3. LES DEUX COHABITENT DANS LE MÊME DICTIONNAIRE : l'un monte, l'autre descend, et l'ordre n'y change rien.
	var les_deux: Dictionary[String, int] = {}
	les_deux[feu] = 2
	les_deux[froid] = -1
	def_classe.bonus_sauvegarde_contre = les_deux
	var encore_le_feu: Dictionary = regles.details_jet_de_sauvegarde(
		cible, _degats_de(GameConstants.TypeDegats.FEU), 20
	)
	var encore_le_froid: Dictionary = regles.details_jet_de_sauvegarde(
		cible, _degats_de(GameConstants.TypeDegats.FROID), 20
	)
	_egal(int(encore_le_feu.get("bonus", 0)), 2, "Le même dictionnaire donne son bonus sur un type")
	_egal(int(encore_le_froid.get("bonus", 0)), -1, "…et son malus sur l'autre, dans le même trait")

	# 4. ET LA CLÉ `tout` PARLE POUR TOUS LES TYPES : c'est la façon d'écrire « +2 à toutes mes sauvegardes » depuis que
	# l'ancienne « liste vide » n'existe plus (voir aussi l'essai nº 9, point 3).
	def_classe.bonus_sauvegarde_contre = _bonus([GameConstants.MOT_DE_TOUS_LES_TYPES] as Array[String], 2)
	for type_degats in [GameConstants.TypeDegats.FEU, GameConstants.TypeDegats.FROID]:
		var quel_qu_il_soit: Dictionary = regles.details_jet_de_sauvegarde(cible, _degats_de(type_degats), 20)
		_egal(int(quel_qu_il_soit.get("bonus", 0)), 2, "La clé « tout » vaut pour n'importe quel type subi")
	_fin(titre)


## ==============================================================================
## 12. CE QUE L'EFFET VISE N'EST PAS CE QU'IL EST
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA QUESTION DE L'AUTEUR, MOT POUR MOT (25 déc. 2026) : « il est listé dans jet de sauvegarde, mais du coup il
## représente son type ou le type visé quand on utilise boost->jet de sauvegarde contre type??? Il faut bien séparer ce
## sont les mêmes listes utilisées mais pas pour la même chose! ».
##
## LA RÉPONSE EST DEVENUE LE CODE : `EffetCapacite.types` dit ce que l'effet EST (`ReglesCombat.types_de_l_effet` y
## ajoute son type de dégâts, l'état posé, sa famille et « spell »), et `EffetCapacite.types_vises` dit CONTRE QUOI il
## protège. ⚠️⚠️ UN EFFET QUI SE DIT DE FEU NE PROTÈGE DONC PLUS DU FEU — c'était la confusion possible tant que les
## deux questions partageaient un seul champ, et c'est ce que cet essai mesure.
func test_ce_que_l_effet_vise_n_est_pas_ce_qu_il_est() -> void:
	var titre := "Un bonus protège selon « types_vises », jamais selon les types qu'il porte lui-même"
	_debut(titre)
	var regles := ReglesD20.new()
	var cible := _cible()
	var feu := _mot_du_type(GameConstants.TypeDegats.FEU)
	var froid := _mot_du_type(GameConstants.TypeDegats.FROID)
	_verifier(not feu.is_empty() and feu != froid, "⭐ Le feu et le froid portent deux mots distincts")

	# 1. L'EFFET QUI SE DIT DE FEU ET QUI PROTÈGE DU FROID : les DEUX champs sont remplis, et seul le second parle.
	var double := _poser(cible, "Peau de feu, protection contre le gel", "2", [])
	double.types = [feu] as Array[String]
	double.types_vises = [froid] as Array[String]
	var contre_le_feu: Dictionary = regles.details_jet_de_sauvegarde(
		cible, _degats_de(GameConstants.TypeDegats.FEU), 20
	)
	_egal(
		int(contre_le_feu.get("bonus", 0)), 0,
		"⭐⭐⭐ Être un effet de feu ne protège PAS du feu : le bonus lit « types_vises », jamais « types »"
	)
	var contre_le_froid: Dictionary = regles.details_jet_de_sauvegarde(
		cible, _degats_de(GameConstants.TypeDegats.FROID), 20
	)
	_egal(int(contre_le_froid.get("bonus", 0)), 2, "⭐⭐ …et il protège bien de ce qu'il VISE")

	# 2. ET LE TYPE DE L'EFFET SE LIT TOUJOURS SUR LUI : `types_de_l_effet` continue de réunir ce que l'effet EST (son
	# type de dégâts, l'état qu'il pose, sa famille, « spell ») — la séparation ne retire rien au relevé des types.
	_verifier(
		ReglesCombat.types_de_l_effet(double).has(feu),
		"⭐⭐ Le relevé des types de l'effet porte toujours ce qu'il EST (« %s »)" % feu
	)
	_fin(titre)
