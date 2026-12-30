extends Node
## L'IMPORT DES SORTS DU COMPENDIUM D&D 5e VERS LE SYSTÈME d20.
##
## `Outils/sorts_5e_vers_tres.gd` lit `Docs/XML/DD5_Spell.xml` et écrit une `FicheCapacite` par sort
## dans `res://Resources/Spells/d20_custom/`. Ce fichier surveille les deux moitiés :
##  • les CONVERSIONS, sur des extraits du compendium écrits ici — c'est là que vivent les pièges
##    (le « +SPELL » de Soins, une durée en minutes, la phrase de surclassement, un dé qui n'est
##    pas un dé), et un test qui n'interroge que le disque ne les verrait jamais ;
##  • les FICHES ÉCRITES, sur trois sorts relevés un à un — Boule de feu, Immobilisation de
##    personne et Soins — puis sur tout le manifeste.
##
## ⚠️ Le test ne fait qu'écrire dans le dossier de sortie l'import relancé ailleurs : il LIT les
## ressources, il ne les fabrique pas.

var echecs: Array[String] = []

const OUTIL := preload("res://Outils/sorts_5e_vers_tres.gd")
## ⚠️⚠️ LES DEUX DOSSIERS, comme pour les monstres (voir test_capacites_hors_regles) : l'import écrit
## dans `d20_custom`, et tout sort RETOUCHÉ À LA MAIN — rendu jouable, corrigé — part dans
## `d20_edited` pour survivre à un ré-import. Un test qui ne lirait qu'un dossier croirait à un import
## raté dès le premier sort retouché.
const DOSSIERS: Array[String] = [
	"res://Resources/Spells/d20_custom",
	"res://Resources/Spells/d20_edited",
]
const MANIFESTE := "res://Docs/XML/sorts_5e_importes.txt"


## Le chemin de la fiche, dans les DEUX dossiers du catalogue (voir DOSSIERS) : un sort vit là où
## l'auteur l'a laissé, pas là où l'import l'a écrit.
func _chemin(identifiant: String) -> String:
	for dossier in DOSSIERS:
		var chemin := "%s/%s.tres" % [dossier, identifiant]
		if FileAccess.file_exists(chemin):
			return chemin
	return ""


## ==============================================================================
## 1. LE NIVEAU, LE COÛT ET LE SYSTÈME
## ==============================================================================

func test_le_niveau_et_le_cout() -> void:
	_debut("Le niveau du sort devient son emplacement, et un tour de magie ne coûte rien")
	# ⚠️ Le système S'ÉCRIT sur chaque fiche : un catalogue se range par système, et un sort d20 ne
	# doit jamais pouvoir se retrouver dans une partie d100.
	var boule := _charger("fireball")
	if boule == null:
		return
	_egal(boule.systeme, GameConstants.SystemeRegles.D20, "Un sort du compendium est du d20")
	_egal(boule.categorie, "Sort", "Sa catégorie est « Sort »")
	_egal(boule.type, GameConstants.TypeCapacite.ACTIF, "C'est une capacité active")
	_egal(boule.cost, GameConstants.AbilityCost.SLOT, "Un sort de niveau 3 se paie en emplacement")
	_egal(boule.niveau_slot, 3, "…de niveau 3")
	_egal(boule.classe, GameConstants.Classes.ALL, "Aucune classe n'est décidée : ALL")

	# Un tour de magie (niveau 0) ne dépense AUCUN emplacement : c'est sa définition en 5e.
	var tour: FicheCapacite = _premier_niveau_zero()
	if tour != null:
		_egal(tour.cost, GameConstants.AbilityCost.ATWILL, "%s : à volonté" % tour.nom)
		_egal(tour.niveau_slot, 0, "%s : aucun emplacement" % tour.nom)
	else:
		_verifier(false, "Le compendium n'a aucun tour de magie")
	_fin("Le niveau du sort devient son emplacement, et un tour de magie ne coûte rien")


## ==============================================================================
## 2. LES FORMULES
## ==============================================================================

func test_les_formules_du_compendium() -> void:
	_debut("Un dé se lit, un mot ne se lit pas")
	_verifier(OUTIL.est_une_formule("8d6"), "« 8d6 » est une formule")
	_verifier(OUTIL.est_une_formule("1d8 + 2"), "« 1d8 + 2 » aussi")
	_verifier(OUTIL.est_une_formule("1d4-1"), "Un malus aussi")
	_verifier(not OUTIL.est_une_formule("1d8+SPELL"), "« 1d8+SPELL » n'en est pas une")
	_verifier(not OUTIL.est_une_formule("(1d4+1)+(1d4+1)"), "Les dés composés non plus")
	_verifier(not OUTIL.est_une_formule("1d20+SPELL"), "« 1d20+SPELL » non plus")

	# ⚠️ Le mot n'est pas un dé, mais il ne doit pas faire perdre le dé : « 1d8+SPELL » (Soins,
	# « + your spellcasting ability modifier ») garde son d8, et le rapport dit ce qui manque.
	_egal(OUTIL._sans_mot_de_caracteristique("1d8+SPELL"), "1d8", "Soins garde son d8")
	_egal(OUTIL._sans_mot_de_caracteristique("1d20+SPELL"), "1d20", "…et un d20 reste un d20")
	_egal(OUTIL._sans_mot_de_caracteristique("8d6"), "8d6", "Une formule sans mot ne change pas")
	_egal(OUTIL._sans_mot_de_caracteristique("SPELL"), "", "Un mot seul ne donne aucun dé")
	_fin("Un dé se lit, un mot ne se lit pas")


## ==============================================================================
## 3. LE SURCLASSEMENT ET LA DURÉE
## ==============================================================================

func test_le_surclassement_et_la_duree() -> void:
	_debut("« At Higher Levels » devient un palier d'emplacement, et la durée a quatre formes")

	# La phrase du compendium, mot pour mot (Boule de feu).
	var boule := FicheCapacite.new()
	var effet := EffetCapacite.new()
	effet.formule = "8d6"
	boule.effets.append(effet)
	var avis: PackedStringArray = []
	var bilans := {}
	OUTIL._surclassement(boule, "At Higher Levels: When you cast this spell using a spell slot of "
		+ "4th level or higher, the damage increases by 1d6 for each slot level above 3rd.",
		"Boule de feu", avis, bilans)
	_egal(effet.slot_scaling, 1, "Un palier par niveau d'emplacement au-dessus du sien")
	_egal(effet.slot_strength, "1d6", "…et chaque palier ajoute 1d6")

	# Un surclassement qui n'est PAS une augmentation de dés (Immobilisation de personne : « one
	# additional humanoid ») ne doit pas être pris pour un dé.
	var immobilisation := FicheCapacite.new()
	immobilisation.effets.append(EffetCapacite.new())
	OUTIL._surclassement(immobilisation, "At Higher Levels: When you cast this spell using a spell "
		+ "slot of 3rd level or higher, you can target one additional humanoid for each slot level "
		+ "above 2nd.", "Immobilisation", avis, bilans)
	_egal(immobilisation.effets[0].slot_scaling, 0, "Aucun palier inventé")
	_verifier(bilans.has("surclassement sans dés"), "…et c'est recensé")

	# Les durées : elles appartiennent à l'EFFET, pas à la capacité. Le moteur n'en a que quatre, et
	# une minute vaut dix tours.
	var sort := FicheCapacite.new()
	var durable := EffetCapacite.new()
	sort.effets.append(durable)
	OUTIL._duree_du_texte(sort, "Instantaneous", "Test", avis, bilans)
	_egal(durable.duree_type, GameConstants.EffectDuration.INSTANT, "Instantané")
	OUTIL._duree_du_texte(sort, "Concentration, up to 1 minute", "Test", avis, bilans)
	_egal(durable.duree_type, GameConstants.EffectDuration.ROUNDS, "Une minute devient des tours")
	_egal(durable.duree_tours, 10, "…dix tours")
	OUTIL._duree_du_texte(sort, "Concentration, up to 1 hour", "Test", avis, bilans)
	_egal(durable.duree_type, GameConstants.EffectDuration.HOURS, "Une heure reste une heure")
	_egal(durable.duree_tours, 1, "…une seule")
	OUTIL._duree_du_texte(sort, "8 hours", "Test", avis, bilans)
	_egal(durable.duree_tours, 8, "Huit heures aussi")
	OUTIL._duree_du_texte(sort, "Until dispelled", "Test", avis, bilans)
	_egal(durable.duree_type, GameConstants.EffectDuration.PERMANENT, "Jusqu'à dissipation : permanent")
	# ⚠️ Un sort SANS effet ne peut pas porter sa durée : elle est recensée, jamais perdue.
	var sans_effet := FicheCapacite.new()
	OUTIL._duree_du_texte(sans_effet, "1 minute", "Sans effet", avis, bilans)
	_verifier(bilans.has("durée sans effet pour la porter"), "Une durée sans effet est recensée")
	_fin("« At Higher Levels » devient un palier d'emplacement, et la durée a quatre formes")


## ==============================================================================
## 4. TROIS SORTS RELEVÉS UN À UN
## ==============================================================================

func test_les_sorts_releves() -> void:
	_debut("Boule de feu, Immobilisation de personne et Soins, relevés à la main")

	var boule := _charger("fireball")
	if boule == null:
		return
	_egal(boule.nom, "Fireball", "Le nom est celui du compendium")
	_egal(boule.effets.size(), 1, "Un seul effet : les dégâts")
	if boule.effets.size() == 1:
		var degats: EffetCapacite = boule.effets[0]
		_egal(degats.type, GameConstants.Effect.DAMAGE, "Des dégâts")
		_egal(degats.type_degats, GameConstants.TypeDegats.FEU, "…de feu, lu dans le texte")
		_egal(degats.formule, "8d6", "…de 8d6")
		_egal(degats.slot_scaling, 1, "Surclassable d'un palier par emplacement")
		_egal(degats.slot_strength, "1d6", "…de 1d6")
		# ⚠️ NONE : le sort ne sait pas quelle caractéristique l'alimente.
		_egal(degats.stat_effet, GameConstants.Abilities.NONE, "Aucune caractéristique inventée")
	# Le sort DIT qu'il y a un jet de sauvegarde : on pose no_attack. ⚠️ La fiche a été CORRIGÉE À LA MAIN
	# (le compendium l'importait sans sauvegarde, alors que sa prose annonce « Dexterity saving throw…
	# half as much damage on a successful one ») : l'essai ne fige pas une valeur du compendium, il vérifie
	# que CE QUE LA PROSE ANNONCE est porté par l'effet.
	_egal(boule.no_attack, true, "Un sort à sauvegarde ne fait pas de jet de touche")
	if boule.effets.size() == 1:
		var degats_boule: EffetCapacite = boule.effets[0]
		var prose := boule.description.to_lower()
		if prose.contains("saving throw"):
			_verifier(degats_boule.sauvegarde != GameConstants.TypeSauvegarde.AUCUNE,
				"La prose annonce une sauvegarde : l'effet la porte")
		if prose.contains("half as much"):
			_egal(degats_boule.si_reussite, GameConstants.EffetSauvegarde.DEMI_DEGATS,
				"« la moitié en cas de réussite » se lit dans si_reussite")
	# L'école, l'incantation, la portée et les composantes n'ont pas de champ : ils sont dans
	# l'en-tête de la description, où le joueur les lit.
	_verifier(boule.description.contains("Evocation"), "L'école est dans la description")
	_verifier(boule.description.contains("150 feet"), "…la portée aussi")
	_verifier(not boule.description.contains("Source:"), "…mais pas la ligne de source")

	var immobilisation := _charger("hold_person")
	if immobilisation == null:
		return
	_egal(immobilisation.niveau_slot, 2, "Immobilisation est de niveau 2")
	_egal(immobilisation.no_attack, true, "Elle demande un jet de sauvegarde")
	# ⭐ ELLE A ÉTÉ TRADUITE depuis que le vocabulaire des états est figé : son effet EST l'état du
	# catalogue (le mot de sa prose), et c'est le CATALOGUE qui dit lequel — ce test se contente de
	# vérifier que l'identifiant écrit est un état QUI EXISTE, il ne le recopie pas.
	var etats := PackedStringArray()
	for effet in immobilisation.effets:
		if effet == null:
			continue
		_verifier(effet.type != GameConstants.Effect.DAMAGE, "Aucun de ses effets ne fait de dégâts")
		# ⭐ LA PORTE DE LA FICHE, PAS LE CHAMP D'HIER (26 déc. 2026) : `les_etats_infliges` réunit la liste neuve
		# (`statuts_infliges`) et l'ancien champ singulier — c'est ELLE que le moteur lit, et un essai qui lit le
		# champ seul se périme au premier import qui écrit la liste (c'est arrivé le jour de la migration).
		for identifiant in effet.les_etats_infliges():
			etats.append(identifiant)
	_egal(etats.size(), 1, "Elle pose UN état, et un seul")
	if etats.size() == 1:
		_verifier(Statuts.existe(etats[0]), "« %s » est un état du catalogue" % etats[0])
		_verifier(immobilisation.description.to_lower().contains("paralyz"),
			"…et c'est celui que sa prose annonce")

	var soins := _charger("cure_wounds")
	if soins == null:
		return
	_egal(soins.niveau_slot, 1, "Soins est de niveau 1")
	_egal(soins.effets.size(), 1, "Un effet : le soin")
	if soins.effets.size() == 1:
		var soin: EffetCapacite = soins.effets[0]
		_egal(soin.type, GameConstants.Effect.HEAL, "Un soin")
		_egal(soin.cible_stat, GameConstants.EffectTarget.HP, "…qui rend des points de vie")
		_egal(soin.formule, "1d8", "Le « +SPELL » est retiré, le d8 reste")
		_egal(soin.slot_scaling, 1, "Surclassable")
		_egal(soin.slot_strength, "1d8", "…de 1d8")
	_egal(soins.cible, GameConstants.Target.ALLY, "Un soin vise un allié")
	_egal(soins.sort_de_camp, true, "…et se lance au camp")
	_fin("Boule de feu, Immobilisation de personne et Soins, relevés à la main")


## ==============================================================================
## 5. TOUT LE MANIFESTE
## ==============================================================================

func test_tout_le_manifeste_est_sain() -> void:
	_debut("Toutes les fiches écrites tiennent debout")
	var identifiants := PackedStringArray()
	for ligne in FileAccess.get_file_as_string(MANIFESTE).split("\n"):
		var propre := ligne.strip_edges()
		if not propre.is_empty():
			identifiants.append(propre)
	_verifier(identifiants.size() >= 400, "Le manifeste porte le compendium (%d)" % identifiants.size())

	var lus := 0
	var avec_effet := 0
	var surclassables := 0
	for identifiant in identifiants:
		var sort := _charger(identifiant)
		if sort == null:
			continue
		lus += 1
		_egal(sort.id, identifiant, "%s : l'identifiant est celui du fichier" % identifiant)
		_verifier(not sort.nom.is_empty(), "%s : un nom" % identifiant)
		_verifier(not sort.description.is_empty(), "%s : une description" % identifiant)
		_verifier(not sort.description.contains("<text"), "%s : sans balise dans le texte" % identifiant)
		_egal(sort.systeme, GameConstants.SystemeRegles.D20, "%s : système d20" % identifiant)
		_egal(sort.type, GameConstants.TypeCapacite.ACTIF, "%s : capacité active" % identifiant)
		_verifier(sort.niveau_slot >= 0, "%s : un emplacement" % identifiant)
		# Un tour de magie est à volonté, tout le reste se paie en emplacement.
		if sort.niveau_slot == 0:
			_egal(sort.cost, GameConstants.AbilityCost.ATWILL, "%s : à volonté" % identifiant)
		else:
			_egal(sort.cost, GameConstants.AbilityCost.SLOT, "%s : en emplacement" % identifiant)
		if not sort.effets.is_empty():
			avec_effet += 1
		for effet in sort.effets:
			# ⚠️ UN EFFET SANS VALEUR N'A AUCUN DÉ À LIRE, et ce n'est pas une formule ratée : l'état
			# (« 0 », voir GameConstants.Effect.STATUT), l'immunité et le renfort écrit « 0 » le
			# disent noir sur blanc. On ne leur demande donc pas de formule.
			if effet.formule == "0":
				continue
			_verifier(
				OUTIL.est_une_formule(effet.formule),
				"%s : une formule lisible (« %s »)" % [identifiant, effet.formule]
			)
			# ⚠️ UNE FORMULE PEUT N'AVOIR AUCUN DÉ, et ce n'est pas une formule ratée : un renfort
			# écrit « 3 » (l'armure du mage, +3 de CA) est une VALEUR FIXE, pas un mot. Ce que ce test
			# refuse, c'est un mot resté dans la formule (« 1d8+SPELL »), jamais un nombre.
			_verifier(
				effet.formule.contains("d") or effet.formule.strip_edges().is_valid_int(),
				"%s : la formule a un dé ou un nombre (« %s »)" % [identifiant, effet.formule]
			)
			if effet.slot_scaling > 0:
				surclassables += 1
				_verifier(
					OUTIL.est_une_formule(effet.slot_strength),
					"%s : un palier lisible (« %s »)" % [identifiant, effet.slot_strength]
				)
	_verifier(lus >= 400, "Toutes les fiches du manifeste se chargent (%d lues)" % lus)
	print("  %d sort(s), %d avec un effet, %d effet(s) surclassable(s)" % [lus, avec_effet, surclassables])
	_fin("Toutes les fiches écrites tiennent debout")


## ==============================================================================

func _charger(identifiant: String) -> FicheCapacite:
	var chemin := _chemin(identifiant)
	if chemin.is_empty():
		_verifier(false, "Fiche absente : %s (dans %s)" % [identifiant, str(DOSSIERS)])
		return null
	var sort: FicheCapacite = load(chemin)
	if sort == null:
		_verifier(false, "Fiche illisible : %s" % chemin)
		return null
	return sort


## Un tour de magie du manifeste, quel qu'il soit : ils sont tous écrits de la même façon.
## Rend null si le manifeste n'en porte aucun (le test le signalera).
func _premier_niveau_zero() -> FicheCapacite:
	for ligne in FileAccess.get_file_as_string(MANIFESTE).split("\n"):
		var identifiant := ligne.strip_edges()
		if identifiant.is_empty():
			continue
		var chemin := _chemin(identifiant)
		if chemin.is_empty():
			continue
		var sort: FicheCapacite = load(chemin)
		if sort != null and sort.niveau_slot == 0:
			return sort
	return null


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		var detail := "%s (obtenu %s, attendu %s)" % [message, str(obtenu), str(attendu)]
		push_error(detail)
		echecs.append(detail)


func _debut(titre: String) -> void:
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		echecs.clear()
