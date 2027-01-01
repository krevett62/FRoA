extends Node

## Tests de la fiche de personnage : détail d'objet (FicheItem), aperçu de
## l'équipement, transfert d'objet entre personnages et sorts de camp.
##
## Astuce : les jets de test utilisent "1d1" ou "1d3" (bornes connues) pour rester
## déterministes.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien
	# (mesuré : test_fatigue passe 8/8 seul et tombait 7 fois dans la suite). Ce n'est pas un masque : un essai
	# qui veut un autre système le pose APRÈS cette ligne, et les valeurs figées tombent toujours.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	# ⚠️ CE FICHIER ÉPROUVE AUSSI LES CLASSES DU d100 (BARDE, etc.) : sans repli fabriqué par le code, leurs
	# ressources doivent être lues — on déclare donc les dossiers de tout le projet pour les tests.
	DefinitionsPersonnage.definir_dossiers_du_jeu(
		DefinitionsPersonnage.DOSSIER_CLASSES, DefinitionsPersonnage.DOSSIER_RACES
	)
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


## Ce que le JOUEUR LIT sans survoler quoi que ce soit : le texte BBCode, ses info-bulles MISES DE
## CÔTÉ. Une description rangée dans un `[hint=…]` ne s'affiche pas dans la liste, donc on la retire
## avant d'y chercher une phrase interdite.
##
## ⚠️ On ne peut PAS demander au RichTextLabel ce qu'il affiche (get_parsed_text) : il ne s'analyse
## qu'en se dessinant, et hors de l'écran il rend sa source telle quelle — mesuré.
func _ce_que_le_joueur_lit(bbcode: String) -> String:
	var motif := RegEx.new()
	motif.compile("\\[hint=[^\\]]*\\](.*?)\\[/hint\\]")
	return motif.sub(bbcode, "$1", true)


func _creer_entite(nom_perso: String) -> FicheEntite:
	var entite := FicheEntite.new()
	entite.nom = nom_perso
	return entite


func _creer_bouclier(ca: int, force: int = 0) -> FicheItem:
	var item := FicheItem.new()
	item.nom = "Bouclier de test"
	item.type = GameConstants.TypeItem.BOUCLIER
	item.emplacement = GameConstants.SlotType.MAIN_G
	item.bonus_classe_armure = ca
	item.bonus_force = force
	return item


func _creer_arme(valeur: String) -> FicheItem:
	var arme := FicheItem.new()
	arme.nom = "Arme de test"
	arme.type = GameConstants.TypeItem.ARME
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.effet_ability = GameConstants.Abilities.STRENGTH
	arme.effet_value = valeur
	return arme


func _creer_effet(type: GameConstants.Effect, cible_stat: GameConstants.EffectTarget, formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type
	effet.cible_stat = cible_stat
	effet.formule = formule
	return effet


func _texte_des_lignes(lignes: Array) -> PackedStringArray:
	var textes := PackedStringArray()
	for ligne in lignes:
		textes.append(ligne.texte)
	return textes


## ==============================================================================
## 1. DÉTAIL D'UN OBJET (FicheItem)
## ==============================================================================

func test_detail_arme() -> void:
	_debut("Détail d'une arme")

	var epee := _creer_arme("1d8")
	var proprietes: Array[GameConstants.ProprieteArme] = [
		GameConstants.ProprieteArme.VERSATILE,
		GameConstants.ProprieteArme.FINESSE
	]
	epee.proprietes = proprietes

	_verifier(epee.est_une_arme(), "Une arme doit être reconnue comme telle")
	_egal(epee.get_degats_texte(), "1d8 + FOR (finesse)", "Ligne de dégâts avec la caractéristique")
	_egal(epee.get_nom_proprietes(), "Versatile, Finesse", "Propriétés mises en forme")
	_egal(epee.get_bonus_texte(), "", "Aucun bonus passif sur cette arme")

	var bouclier := _creer_bouclier(0)
	_verifier(not bouclier.est_une_arme(), "Un bouclier n'est pas une arme")
	_egal(bouclier.get_degats_texte(), "", "Pas de ligne de dégâts hors arme")

	_fin("Détail d'une arme")


func test_detail_bonus_et_restrictions() -> void:
	_debut("Bonus et restrictions d'un objet")

	var bouclier := _creer_bouclier(2, 1)
	bouclier.bonus_resistances = { GameConstants.TypeDegats.FEU: 20 }
	bouclier.bonus_reductions = { GameConstants.TypeDegats.TRANCHANT: 3 }
	_egal(bouclier.get_bonus_texte(), "CA +2, FOR +1, Rés. Feu +20, Réd. Tranchant +3", "Résumé des bonus passifs")

	var hache := FicheItem.new()
	hache.nom = "Hache de nain"
	hache.bonus_dexterite = -1
	_egal(hache.get_bonus_texte(), "DEX -1", "Un malus s'affiche avec son signe")

	_egal(hache.get_restrictions_texte(), "", "Aucune restriction par défaut")

	var classes: Array[GameConstants.Classes] = [GameConstants.Classes.GUERRIER]
	var exigences: Array[int] = [14, 0, 0, 0, 0, 0, 3]
	hache.classes_autorisees = classes
	hache.stats_requirements = exigences
	_egal(hache.get_restrictions_texte(), "Classes : Guerrier   FOR 14 min.   Niv. 3 min.", "Restrictions mises en forme")

	_fin("Bonus et restrictions d'un objet")


## ==============================================================================
## 2. APERÇU DE L'ÉQUIPEMENT (ce que l'objet changerait)
## ==============================================================================

func test_apercu_emplacement_vide() -> void:
	_debut("Aperçu sur un emplacement vide")

	var entite := _creer_entite("Testeur")
	entite.force = 16
	entite.classe_armure = 12

	var apercu := entite.get_apercu_equipement(_creer_bouclier(3, 1))
	_egal(apercu.size(), 2, "Deux statistiques changent (CA et FOR)")
	if apercu.size() == 2:
		_egal(apercu[0].texte, "CA +3   (12 → 15)", "Aperçu de la CA")
		_egal(apercu[0].delta, 3, "Delta de la CA")
		_egal(apercu[1].texte, "FOR +1   (16 → 17)", "Aperçu de la FOR")
		_egal(apercu[1].delta, 1, "Delta de la FOR")

	_fin("Aperçu sur un emplacement vide")


func test_apercu_remplacement() -> void:
	_debut("Aperçu d'un remplacement d'objet")

	var entite := _creer_entite("Testeur")
	entite.force = 16
	entite.classe_armure = 12

	var petit := _creer_bouclier(1)
	var grand := _creer_bouclier(3, 1)
	entite.equiper_item(petit)

	var apercu := entite.get_apercu_equipement(grand)
	_egal(apercu.size(), 2, "Deux statistiques changent")
	if apercu.size() == 2:
		_egal(apercu[0].texte, "CA +2   (13 → 15)", "Aperçu comparé à l'objet porté")
		_egal(apercu[0].delta, 2, "Delta de la CA (gain)")
		_egal(apercu[1].texte, "FOR +1   (16 → 17)", "La FOR vient du nouvel objet")
		_egal(apercu[1].delta, 1, "Delta de la FOR")

	_verifier(entite.get_apercu_equipement(petit).is_empty(), "Rééquiper le même objet ne change rien")

	# Un objet moins bon doit s'afficher comme une perte (delta négatif)
	var mauvais := _creer_bouclier(0)
	var apercu_perte := entite.get_apercu_equipement(mauvais)
	_egal(apercu_perte.size(), 1, "Un seul changement (la CA baisse)")
	if apercu_perte.size() == 1:
		_egal(apercu_perte[0].texte, "CA -1   (13 → 12)", "Aperçu d'une perte de CA")
		_egal(apercu_perte[0].delta, -1, "Delta négatif")

	_fin("Aperçu d'un remplacement d'objet")


func test_apercu_arme_et_propriete() -> void:
	_debut("Aperçu d'une arme (dés et propriétés)")

	var entite := _creer_entite("Testeur")
	entite.force = 16

	var epee := _creer_arme("1d6")
	var proprietes: Array[GameConstants.ProprieteArme] = [GameConstants.ProprieteArme.VERSATILE]
	epee.proprietes = proprietes
	entite.equiper_item(epee)

	var hache := _creer_arme("1d10")
	var textes := _texte_des_lignes(entite.get_apercu_equipement(hache))

	_verifier("Dégâts : 1d6 + FOR → 1d10 + FOR" in textes, "Comparaison des dés de dégâts")
	_verifier("Propriété perdue : Versatile" in textes, "Propriété perdue signalée")

	# Sens inverse : la même arme portée reste une arme sans changement de dés
	_verifier(entite.get_apercu_equipement(epee).is_empty(), "Rééquiper la même arme ne change rien")

	var nouvelle := _creer_arme("1d10")
	var proprietes_nouvelles: Array[GameConstants.ProprieteArme] = [
		GameConstants.ProprieteArme.VERSATILE,
		GameConstants.ProprieteArme.FINESSE
	]
	nouvelle.proprietes = proprietes_nouvelles
	var textes_gain := _texte_des_lignes(entite.get_apercu_equipement(nouvelle))
	_verifier("Propriété gagnée : Finesse" in textes_gain, "Propriété gagnée signalée")

	_fin("Aperçu d'une arme (dés et propriétés)")


## ==============================================================================
## 3. TRANSFERT D'OBJET ENTRE PERSONNAGES
## ==============================================================================

func test_donner_item() -> void:
	_debut("Transfert d'un objet entre personnages")

	var donneur := _creer_entite("Ragnar")
	var receveur := _creer_entite("Lyra")
	var potion := FicheItem.new()
	potion.nom = "Potion de soin"
	donneur.inventaire.append(potion)

	# Cas d'erreur d'abord
	_egal(donneur.donner_item(null, receveur).succes, false, "Objet nul refusé")
	_egal(donneur.donner_item(potion, null).succes, false, "Destinataire nul refusé")
	_egal(donneur.donner_item(potion, donneur).succes, false, "Don à soi-même refusé")

	var resultat := donneur.donner_item(potion, receveur)
	_verifier(resultat.succes, "Le don doit réussir")
	_egal(resultat.message, "Ragnar donne Potion de soin à Lyra.", "Message du don")
	_egal(donneur.inventaire.size(), 0, "Le donneur ne garde pas l'objet")
	_egal(receveur.inventaire.size(), 1, "Le receveur reçoit l'objet")
	_verifier(receveur.inventaire.has(potion), "C'est bien le même objet")
	_egal(receveur.inventaire[0].get_nom_affiche(), "Potion de soin", "Nom de l'objet transféré")

	# Un objet qu'on n'a pas dans son sac ne peut pas être donné
	_egal(donneur.donner_item(potion, receveur).succes, false, "On ne donne que ce qu'on possède")
	_egal(receveur.inventaire.size(), 1, "Le sac du receveur ne bouge pas")

	_fin("Transfert d'un objet entre personnages")


## ==============================================================================
## 4. SORTS DE CAMP
## ==============================================================================

func test_effets_hors_combat() -> void:
	_debut("Effets hors combat (soins, mana, buffs, délivrance)")

	var cible := _creer_entite("Maïa")
	cible.pv_max = 10
	cible.pv_actuels = 5
	cible.mp_max = 10
	cible.mp_actuels = 4

	# Soin de PV (1d1 : déterministe)
	var soin := _creer_effet(GameConstants.Effect.HEAL, GameConstants.EffectTarget.HP, "1d1")
	_egal(cible.appliquer_effet_hors_combat(soin, "Soins légers"), "Maïa récupère 1 PV", "Phrase de soin")
	_egal(cible.pv_actuels, 6, "PV rendus")

	# Plafonnement : on ne dépasse jamais le maximum, et on le dit clairement
	cible.pv_actuels = 10
	_egal(cible.appliquer_effet_hors_combat(soin, "Soins légers"), "Maïa a déjà tous ses PV", "Soin inutile annoncé clairement")
	_egal(cible.pv_actuels, 10, "Pas de dépassement de PV")

	# Restauration de mana
	var meditation := _creer_effet(GameConstants.Effect.HEAL, GameConstants.EffectTarget.MP, "1d3")
	var phrase_mp := cible.appliquer_effet_hors_combat(meditation, "Méditation")
	_verifier(phrase_mp.begins_with("Maïa récupère "), "Phrase de restauration de mana")
	_verifier(cible.mp_actuels > 4 and cible.mp_actuels <= 7, "Mana rendu (1d3)")

	# Bénédiction : buff à durée longue, visible immédiatement dans les statistiques
	var ca_avant := cible.get_stat_totale("classe_armure")
	var benediction := _creer_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.AC, "2")
	benediction.duree_type = GameConstants.EffectDuration.HOURS
	cible.appliquer_effet_hors_combat(benediction, "Bénédiction")
	_egal(cible.etats_actifs.size(), 1, "Un état actif a été créé")
	_egal(cible.get_stat_totale("classe_armure"), ca_avant + 2, "Le buff s'applique à la CA")
	_egal(cible.etats_actifs[0].tours_restants, FicheEntite.DUREE_LONGUE_HORS_COMBAT, "Durée longue hors combat")

	# Malédiction puis délivrance : seules les malédictions sont levées
	var malediction := _creer_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.FOR, "2")
	malediction.duree_type = GameConstants.EffectDuration.HOURS
	cible.appliquer_effet_hors_combat(malediction, "Malédiction")
	_egal(cible.etats_actifs.size(), 2, "Deux états actifs")

	var delivrance := _creer_effet(GameConstants.Effect.DISPEL, GameConstants.EffectTarget.HP, "0")
	# ⭐⭐ LA LEVÉE DIT CE QU'ELLE PREND. Le défaut d'un effet DISPEL est d'être UNIVERSELLE (celle du
	# classeur, qui vide toute la colonne des états) : un « Remove Curse » doit donc ÉCRIRE « curse »,
	# exactement comme le fait le sacrement du temple.
	delivrance.categories_dispel = PackedStringArray([GameConstants.CATEGORIE_CURSE])
	var phrase_dispel := cible.appliquer_effet_hors_combat(delivrance, "Délivrance")
	_egal(cible.etats_actifs.size(), 1, "La bénédiction reste, la malédiction est levée")
	_verifier(phrase_dispel.contains("1 état"), "Phrase de délivrance")

	# Les dégâts n'ont pas de sens au camp
	var boule := _creer_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "1d6")
	_egal(cible.appliquer_effet_hors_combat(boule, "Boule de feu"), "", "Aucune phrase pour un sort offensif")
	_egal(cible.pv_actuels, 10, "Aucun dégât infligé au camp")

	_fin("Effets hors combat (soins, mana, buffs, délivrance)")


func test_marquage_sort_de_camp() -> void:
	_debut("Marquage des sorts de camp")

	var sort := FicheCapacite.new()
	_verifier(not sort.sort_de_camp, "Un sort n'est pas un sort de camp par défaut")
	sort.sort_de_camp = true
	_verifier(sort.sort_de_camp, "Le marquage fonctionne")

	# Un sort sans effet ne produit aucune phrase (il ne fait rien de visible)
	var cible := _creer_entite("Maïa")
	_verifier(cible.appliquer_effet_hors_combat(null, "Sort vide").is_empty(), "Effet nul ignoré")

	_fin("Marquage des sorts de camp")


## ==============================================================================
## 5. COHÉRENCE DE L'ÉQUIPEMENT (indispensable pour les sauvegardes)
## ==============================================================================

func test_equipement_dans_le_dictionnaire() -> void:
	_debut("L'équipement vit dans le dictionnaire et survit à la sauvegarde")

	var entite := _creer_entite("Testeur")
	var epee := _creer_arme("1d6")
	entite.inventaire.append(epee)
	_verifier(entite.equipement[GameConstants.SlotType.MAIN_D] == null, "Aucune arme équipée au départ")

	var resultat := entite.equiper_item(epee)
	_verifier(resultat.succes, "L'équipement doit réussir")
	_verifier(entite.equipement[GameConstants.SlotType.MAIN_D] == epee, "Le dictionnaire contient l'arme")
	_egal(entite.inventaire.size(), 0, "L'arme a quitté le sac")

	# ⭐ CE QUE FAIT UNE SAUVEGARDE : la fiche entière passe par le disque (ResourceSaver puis
	# ResourceLoader). L'équipement doit s'y retrouver, sinon le port du matériel se perd au rechargement.
	var dossier := "user://test_tmp"
	DirAccess.make_dir_recursive_absolute(dossier)
	var chemin := dossier + "/equipement_aller_retour.tres"
	_egal(ResourceSaver.save(entite, chemin), OK, "L'écriture de l'essai réussit")
	var relue: FicheEntite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as FicheEntite
	_verifier(relue != null, "La fiche relue existe")
	if relue != null:
		var portee: FicheItem = relue.equipement.get(GameConstants.SlotType.MAIN_D)
		_verifier(portee != null, "L'arme équipée survit à l'aller-retour sur le disque")
		if portee != null:
			_egal(portee.nom, epee.nom, "…et c'est bien la même arme")
		_egal(relue.inventaire.size(), 0, "Le sac relu est vide")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(chemin))

	resultat = entite.desequiper_slot(GameConstants.SlotType.MAIN_D)
	_verifier(resultat.succes, "Le retrait doit réussir")
	_verifier(entite.equipement[GameConstants.SlotType.MAIN_D] == null, "Le dictionnaire est vidé")
	_egal(entite.inventaire.size(), 1, "L'arme revient dans le sac, une seule fois")
	_egal(entite.get_poids_total(), epee.poids, "Aucun poids en double")

	# On remet l'arme en place et on vérifie qu'un objet déjà présent n'est pas dupliqué
	entite.equiper_item(epee)
	entite.desequiper_slot(GameConstants.SlotType.MAIN_D)
	_egal(entite.inventaire.size(), 1, "Pas de duplication dans le sac")

	_fin("L'équipement vit dans le dictionnaire et survit à la sauvegarde")


## ==============================================================================
## 6. LA RÉSISTANCE AU-DELÀ DE 100 % VUE DE LA FICHE
## ==============================================================================

func test_absorption_de_la_fiche() -> void:
	_debut("Une résistance au-delà de 100 % se cumule comme les autres")

	var entite := _creer_entite("Testeur")
	entite.resistances[GameConstants.TypeDegats.FEU] = 120
	_egal(entite.get_resistance_totale(GameConstants.TypeDegats.FEU), 120, "Résistance de la fiche")
	_egal(entite.get_resistance_totale(GameConstants.TypeDegats.FROID), 0, "Les autres éléments restent à zéro")

	var bouclier := _creer_bouclier(2)
	bouclier.nom = "Bouclier du salamandrin"
	bouclier.bonus_resistances = { GameConstants.TypeDegats.FEU: 30 }
	_egal(bouclier.get_bonus_texte(), "CA +2, Rés. Feu +30", "La résistance figure dans les bonus de l'objet")

	entite.equiper_item(bouclier)
	_egal(entite.get_resistance_totale(GameConstants.TypeDegats.FEU), 150, "L'équipement s'ajoute")

	# L'aperçu d'un remplacement annonce le changement de résistance
	var autre := _creer_bouclier(2)
	autre.bonus_resistances = { GameConstants.TypeDegats.FEU: 10 }
	var textes := _texte_des_lignes(entite.get_apercu_equipement(autre))
	_verifier("Résistance Feu : +30 → +10" in textes, "L'aperçu compare les résistances : %s" % str(textes))

	# ⭐⭐ L'ABSORPTION PORTE SES TYPES, ET ILS SONT OBLIGATOIRES (auteur, 17 déc. 2026 : « absorption doit
	# spécifier un type_degats obligatoirement ») : elle ne touche donc QUE ceux qu'elle nomme — c'est ce qui rend
	# « Peau de flammes » au feu. La règle du moteur ne bouge pas pour autant : 100 + la valeur.
	# ⚠️⚠️ ET DEPUIS LE 7 JANV. 2027 ELLE LES NOMME DANS UNE LISTE (`types_degats_proteges`), plus dans `type_degats` :
	# c'est la même liste que pour une RÉSISTANCE et une IMMUNITÉ_TYPE_DEGATS, et elle peut en porter plusieurs.
	var feu_avant := entite.get_resistance_totale(GameConstants.TypeDegats.FEU)
	var froid_avant := entite.get_resistance_totale(GameConstants.TypeDegats.FROID)
	var du_feu: Array[GameConstants.TypeDegats] = [GameConstants.TypeDegats.FEU]
	var peau := _creer_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.ABSORPTION, "15")
	peau.types_degats_proteges = du_feu
	peau.duree_type = GameConstants.EffectDuration.HOURS
	entite.appliquer_effet_hors_combat(peau, "Peau de flammes")
	_egal(
		entite.get_resistance_totale(GameConstants.TypeDegats.FEU), feu_avant + 115,
		"L'absorption ajoute 100 + 15 à SON type"
	)
	_egal(
		entite.get_resistance_totale(GameConstants.TypeDegats.FROID), froid_avant,
		"…et ne touche à rien d'autre : le froid garde exactement sa valeur"
	)

	# Une malédiction la retire, avec la même bascule (100 + 10, en négatif)
	var malediction := _creer_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.ABSORPTION, "10")
	malediction.types_degats_proteges = du_feu
	malediction.duree_type = GameConstants.EffectDuration.HOURS
	entite.appliquer_effet_hors_combat(malediction, "Gel des veines")
	_egal(
		entite.get_resistance_totale(GameConstants.TypeDegats.FEU), feu_avant + 5,
		"Une malédiction d'absorption retire 110 à son type"
	)
	_egal(
		entite.get_resistance_totale(GameConstants.TypeDegats.FROID), froid_avant,
		"…et le froid n'en sait rien"
	)

	# ⭐⭐⭐ ER ET DR SONT DES CATÉGORIES, PAS DES TYPES (même décision, ses mots : « ER et DR c'est un poil
	# différent, en gros ce sont des catégories globales ») : ER couvre les CINQ éléments du d20 d'un coup —
	# feu, froid, électricité, acide, poison —, DR les TROIS types physiques, et NI l'une NI l'autre ne lit
	# son propre `type_degats`. La magie n'appartient à aucune des deux familles.
	var les_cinq: Array = [
		GameConstants.TypeDegats.FEU, GameConstants.TypeDegats.FROID, GameConstants.TypeDegats.ELECTRICITE,
		GameConstants.TypeDegats.ACIDE, GameConstants.TypeDegats.POISON]
	var avant_er := {}
	for element in les_cinq:
		avant_er[element] = entite.get_resistance_totale(element)
	var magie_avant := entite.get_resistance_totale(GameConstants.TypeDegats.MAGIQUE)

	var protection := _creer_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.ER, "30")
	protection.duree_type = GameConstants.EffectDuration.HOURS
	entite.appliquer_effet_hors_combat(protection, "Protection élémentaire")
	for element in les_cinq:
		_egal(
			entite.get_resistance_totale(element), int(avant_er[element]) + 30,
			"ER ajoute son bonus à « %s », l'un des cinq éléments" % GameConstants.TypeDegats.keys()[element]
		)
	_egal(
		entite.get_resistance_totale(GameConstants.TypeDegats.MAGIQUE), magie_avant,
		"…et la magie n'est pas un élément : ER ne la touche pas"
	)

	# ⭐⭐⭐ LA RÉSISTANCE AU TYPE DE L'EFFET (17 déc. 2026 : « pour la RESISTANCE tu as raison et oui il faut
	# faire exactement comme l'ABSORPTION ») : un pourcentage ORDINAIRE, sur SON type seulement. C'est le
	# pendant, sous 100 %, de ce que l'absorption dit au-dessus — et c'est la cible qui manquait pour écrire
	# « bouclier de givre : +50 % de résistance au froid » dans un sort.
	var froid_avant_res := entite.get_resistance_totale(GameConstants.TypeDegats.FROID)
	var feu_avant_res := entite.get_resistance_totale(GameConstants.TypeDegats.FEU)
	var du_froid: Array[GameConstants.TypeDegats] = [GameConstants.TypeDegats.FROID]
	var givre := _creer_effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.RESISTANCE, "50")
	givre.types_degats_proteges = du_froid
	givre.duree_type = GameConstants.EffectDuration.HOURS
	entite.appliquer_effet_hors_combat(givre, "Bouclier de givre")
	_egal(
		entite.get_resistance_totale(GameConstants.TypeDegats.FROID), froid_avant_res + 50,
		"Une résistance typée ajoute son pourcentage À SON type de dégâts"
	)
	_egal(
		entite.get_resistance_totale(GameConstants.TypeDegats.FEU), feu_avant_res,
		"…et ne touche à aucun autre : c'est ce qui la distingue d'une résistance à tous les types"
	)

	# ⚠️⚠️ LA RACE N'ÉCRIT PLUS DANS LA FICHE (16 déc. 2026, décision de l'auteur : ses résistances « se situent
	# dans les races du d100 ») : elles se lisent EN DIRECT au moment du coup (voir FicheEntite.get_resistance_totale),
	# donc les RECOPIER les compterait DEUX FOIS — et pire, la fiche d'un personnage créé en porterait le double de
	# celle d'un personnage chargé (celui du roster d'une partie). ⭐ Ce que la race fait encore, et qui est éprouvé
	# ici : elle DIT ce qu'elle donne, et ses phrases sont celles du journal de création.
	var race := DefinitionRace.new()
	race.nom = "Salamandrin"
	race.resistances = { GameConstants.TypeDegats.FEU: 50 }
	var avant_la_race := entite.get_resistance_totale(GameConstants.TypeDegats.FEU)
	var lignes_race := entite.appliquer_defenses_de_race(race)
	_egal(
		entite.get_resistance_totale(GameConstants.TypeDegats.FEU), avant_la_race,
		"Une race ne recopie RIEN dans la fiche : sa résistance se lit en direct"
	)
	_egal(lignes_race.size(), 1, "Une phrase de journal (les résistances)")
	_verifier(str(lignes_race).contains("Feu +50"), "Le journal nomme l'ajout : %s" % str(lignes_race))

	# Une race sans défenses ne dit rien et ne touche à rien
	var nue := DefinitionRace.new()
	nue.nom = "Humain"
	_verifier(entite.appliquer_defenses_de_race(nue).is_empty(), "Aucune phrase pour une race sans défenses")
	_verifier(entite.appliquer_defenses_de_race(null).is_empty(), "Une définition nulle est ignorée")

	_fin("La résistance au-delà de 100 % se cumule comme les autres")


## ==============================================================================
## 7. LA FICHE À L'ÉCRAN : FATIGUE ET ONGLET DES DÉFENSES
## ==============================================================================

## ==============================================================================
## LA FICHE AU COMBAT : ÉQUIPER, RIEN DE PLUS
## ==============================================================================

## ⭐ Le mode du tour de combat « Équiper » (voir Combat._on_btn_equiper_pressed) : la fiche
## s'ouvre en mode ÉQUIPEMENT SEUL. Ce qui se vérifie ici, c'est la frontière — le matériel d'un
## côté (équiper, retirer), les gestes de la taverne de l'autre (monter de niveau, donner un objet,
## renommer, préparer ses sorts de camp) — et le signal qui fait payer le tour au combat.
func test_mode_equipement_de_combat() -> void:
	_debut("La fiche du tour de combat n'équipe que le matériel")

	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)

	var perso := _creer_entite("Combattant")
	var arme := _creer_arme("1d6")
	perso.inventaire.append(arme)

	var sac: VBoxContainer = fiche.find_child("ListeInventaire", true, false)
	var nom: LineEdit = fiche.find_child("InputNomPerso", true, false)

	# TÉMOIN : à la taverne (mode normal), la ligne du sac propose aussi de DONNER l'objet et de le
	# JETER (voir PopupFichePerso._jeter_un_objet : le geste s'en débarrasse pour toujours, après
	# confirmation — et il n'est même pas proposé pour un objet de quête, qui doit rester au sac).
	fiche.ouvrir(perso)
	_verifier(not fiche.mode_equipement_seul, "Le mode normal n'est pas le mode du combat")
	_egal(
		sac.get_child(0).get_child_count(),
		4,
		"À la taverne : l'objet, « Équiper », « Donner » et « Jeter »"
	)
	_egal(sac.get_child(0).get_child(3).text, "Jeter", "…et le dernier bouton est bien celui-là")

	# LE MODE DU COMBAT : le matériel, et lui seul.
	fiche.ouvrir(perso, false, true)
	_verifier(
		fiche.mode_equipement_seul and not fiche.mode_lecture_seule,
		"La fiche s'ouvre en mode équipement"
	)
	_verifier(not nom.editable, "On ne renomme pas un personnage au milieu d'une mêlée")
	_verifier(
		fiche._bouton_montee == null or not fiche._bouton_montee.visible,
		"Pas de montée de niveau pendant un combat"
	)
	_verifier(
		fiche._bouton_competences == null or not fiche._bouton_competences.visible,
		"Pas de compétences à distribuer non plus"
	)
	var titre_camp: Label = fiche.find_child("LabelTitreCamp", true, false)
	_verifier(titre_camp == null or not titre_camp.visible, "…ni de sorts de camp à préparer")

	# Ce qui reste : l'équipement, et son signal. Le clic sur « Équiper » est ce qui paiera le tour
	# au combat : c'est `fiche_modifiee` qui l'annonce (voir Combat._sur_equipement_modifie).
	var ligne: Node = sac.get_child(0)
	_egal(ligne.get_child_count(), 2, "Au combat : l'objet et « Équiper », sans « Donner »")
	var btn_equiper: Button = ligne.get_child(1)
	_egal(btn_equiper.text, "Équiper", "Le bouton du sac est bien celui-là")

	var prevenu := [false]
	fiche.fiche_modifiee.connect(func(): prevenu[0] = true)
	btn_equiper.pressed.emit()
	_egal(perso.get_arme_equipee(), arme, "L'arme du sac est équipée")
	_verifier(prevenu[0], "La fiche prévient qu'elle a changé quelque chose (c'est ce qui paie le tour)")

	# Une fois l'objet porté, la ligne d'équipement offre toujours de le RETIRER : c'est l'autre
	# moitié du geste, et elle appartient au même mode. Les lignes sont relues APRÈS le
	# rafraîchissement — celles d'avant ont été reconstruites par la fiche.
	var equipes: VBoxContainer = fiche.find_child("ListeEquipement", true, false)
	var rang_porte: Node = null
	for enfant in equipes.get_children():
		if enfant.get_child_count() > 1:
			rang_porte = enfant
	_verifier(rang_porte != null, "L'objet porté a sa ligne, avec de quoi le retirer")
	if rang_porte != null:
		var btn_retirer: Button = rang_porte.get_child(1)
		_egal(btn_retirer.text, "Retirer", "Le bouton de la ligne d'équipement")
		btn_retirer.pressed.emit()
		_verifier(perso.get_arme_equipee() == null, "Retirer déséquipe bel et bien")

	# Et en LECTURE SEULE (le portrait, en combat), plus rien n'est cliquable : c'est l'autre
	# façon d'ouvrir la fiche pendant la même bataille.
	var curieux := _creer_entite("Curieux")
	curieux.inventaire.append(_creer_arme("1d4"))
	fiche.ouvrir(curieux, true)
	var sac_lecture: VBoxContainer = fiche.find_child("ListeInventaire", true, false)
	_egal(sac_lecture.get_child(0).get_child_count(), 1, "En lecture seule : l'objet, rien à cliquer")

	_fin("La fiche du tour de combat n'équipe que le matériel")


## ⭐⭐⭐ CE QUE L'ONGLET DES SORTS AFFICHE VRAIMENT — le bug de la fiche, reproduit et clos (9 déc. 2026 ;
## l'auteur : « le sort n'apparaît pas dans la liste mais toute sa description à la place », capture à l'appui).
##
## CAUSE : `_nom_avec_sa_description` range la description dans un ATTRIBUT de balise
## (`[hint=…]Fireball[/hint]`), et Godot accepte de QUOTER cette valeur — « ' » comme « " ». Une valeur qui
## porte un nombre IMPAIR de guillemets n'a donc plus de fermeture : la balise ne se ferme jamais, et TOUT ce
## qui suit s'affiche en clair, description comprise, balises comprises.
##
## C'est ce qui rendait le défaut visible sur UN SEUL sort : la description importée de Boule de feu porte
## « aren't » (une apostrophe, donc impair) ; celle de Mage Armor n'en porte aucune.
##
## ⚠️⚠️ CE QUE CE TEST REGARDE, ET QUE LES AUTRES NE REGARDENT PAS : non pas le texte POSÉ (`.text`), mais ce
## que l'étiquette AFFICHE RÉELLEMENT (`get_parsed_text`, l'étiquette étant dans l'arbre). Les suites voisines
## éprouvent la FORME du BBCode ; celle-ci éprouve le RENDU — la seule façon de voir une balise non interprétée.
func test_ce_que_l_onglet_des_sorts_affiche() -> void:
	_debut("L'onglet des sorts affiche le NOM, pas la description — même avec une apostrophe")

	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)

	var mage := _creer_entite("Rune")
	mage.classe = GameConstants.Classes.MAGE
	mage.intelligence = 16
	mage.level = 5
	var slots: Array[int] = [4, 3, 2, 0, 0, 0, 0, 0, 0, 0]
	mage.spell_slots_max = slots
	mage.spell_slots_actuels = slots.duplicate()

	# ⚠️ LE TEST MONTE SON PROPRE SORT (règle du projet : aucun test ne dépend d'un fichier du catalogue).
	# Sa description est celle qui a fait tomber la fiche : deux paragraphes, et UNE seule apostrophe.
	var boule := FicheCapacite.new()
	boule.id = "boule_de_feu_d_essai"
	boule.nom = "Boule de feu d'essai"
	boule.niveau_slot = 3
	boule.cost = GameConstants.AbilityCost.SLOT
	boule.classe = GameConstants.Classes.MAGE
	boule.description = ("École : Evocation — Portée : 150 feet\n\n"
		+ "A bright streak flashes from your pointing finger, then blossoms into an explosion of flame. "
		+ "It ignites what isn't carried.")
	mage.grimoire_sorts.append(boule)
	fiche.ouvrir(mage)

	var etiquette: RichTextLabel = fiche.find_child("LabelStatsEtats", true, false)
	_verifier(etiquette != null, "L'onglet des sorts écrit dans son étiquette")
	if etiquette == null:
		_fin("L'onglet des sorts affiche le NOM, pas la description — même avec une apostrophe")
		return

	var vu := etiquette.get_parsed_text()
	var debut := vu.substr(0, 90).replace("\n", " / ")

	# 1. LE NOM S'AFFICHE, et la description reste rangée dans la bulle.
	_verifier(vu.contains(boule.nom), "Le nom du sort s'affiche (vu) : « %s »" % debut)
	_verifier(not vu.contains("A bright streak"), "…et la description ne s'écrit PAS à sa place")
	# 2. AUCUNE BALISE NE RESTE EN CLAIR — c'est le symptôme, et il emporte tout ce qui suit.
	_verifier(not vu.contains("[hint="), "La balise d'info-bulle est interprétée, jamais affichée")
	_verifier(not vu.contains("[b]"), "…ni le gras des titres (une balise cassée emporte tout le reste)")
	_verifier(vu.contains("TRAITS & DONS"), "…le bas de la liste s'affiche donc normalement")

	fiche.queue_free()
	_fin("L'onglet des sorts affiche le NOM, pas la description — même avec une apostrophe")


## ==============================================================================
## LA MARQUE DES SORTS PRÉPARÉS — demande de l'auteur, 10 déc. 2026 : « mettre une croix à côté de leur nom dans
## la liste Sorts & Capacités lorsqu'ils sont préparés (cette liste garde la liste de tous les sorts du
## personnage) ».
##
## ⚠️ LES DEUX SIGNES SONT CEUX QU'IL A CHOISIS (même jour : « tu as le code 2020 … et 203A …, cela fera plus
## propre ») : « † » pour un sort préparé, « › » pour un sort qui attend le prochain repos. Le test ne recopie
## pas les glyphes — il lit `PopupFichePerso.MARQUE_PREPARE` et `MARQUE_A_PREPARER` — et il vérifie en plus que
## la police du jeu les dessine elle-même (voir plus bas : le moteur a une police de secours, donc un signe
## absent s'affiche quand même, en traître).
## ==============================================================================

func test_la_croix_des_sorts_prepares() -> void:
	_debut("L'onglet des sorts marque d'une croix ceux qui sont préparés (et garde tout le reste)")

	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)

	var mage := _creer_entite("Rune")
	mage.classe = GameConstants.Classes.MAGE
	mage.intelligence = 16
	mage.level = 5
	# ⚠️ LA RÈGLE QU'ON MESURE, posée à la main : c'est elle qui fait écrire les croix (une classe qui ne
	# prépare pas ses sorts n'en porte aucune — sa liste part telle quelle).
	mage.memorisation_requise = true
	var slots: Array[int] = [4, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	mage.spell_slots_max = slots
	mage.spell_slots_actuels = slots.duplicate()

	var prepare := FicheCapacite.new()
	prepare.id = "prepare_d_essai"
	prepare.nom = "Projectile d'essai"
	prepare.niveau_slot = 1
	prepare.cost = GameConstants.AbilityCost.SLOT
	var en_attente := FicheCapacite.new()
	en_attente.id = "en_attente_d_essai"
	en_attente.nom = "Armure d'essai"
	en_attente.niveau_slot = 1
	en_attente.cost = GameConstants.AbilityCost.SLOT
	var jamais := FicheCapacite.new()
	jamais.id = "jamais_d_essai"
	jamais.nom = "Bénédiction d'essai"
	jamais.niveau_slot = 1
	jamais.cost = GameConstants.AbilityCost.SLOT
	mage.grimoire_sorts.append(prepare)
	mage.grimoire_sorts.append(en_attente)
	mage.grimoire_sorts.append(jamais)
	# ⭐ L'ÉTAT « PRÉPARÉ AUJOURD'HUI » SE POSE TEL QUEL : c'est ce que dit le champ (voir `sorts_memorises`),
	# et le passer par `memoriser` demanderait un repos — deux choses mêlées dans un test de présentation.
	mage.sorts_memorises.append(prepare)
	mage.memoriser(en_attente) # celle-ci est écrite pour le prochain repos
	fiche.ouvrir(mage)

	var etiquette: RichTextLabel = fiche.find_child("LabelStatsEtats", true, false)
	_verifier(etiquette != null, "L'onglet des sorts écrit dans son étiquette")
	if etiquette != null:
		var vu := etiquette.get_parsed_text()
		# ⚠️ ON CHERCHE LA MARQUE DEVANT LE NOM, jamais la marque seule : c'est la POSITION qui dit à quel
		# sort elle se rapporte, et une marque cherchée n'importe où passerait au premier sort venu.
		# ⭐⭐ ET ON LA LIT DANS LE POPUP, on ne recopie pas son glyphe : les deux codes sont une décision de
		# l'auteur (voir PopupFichePerso.MARQUE_PREPARE), et un test qui les recopie se contente de dire
		# « le code n'a pas changé » au lieu de « l'écran écrit ce que le popup annonce ».
		_verifier(
			vu.contains(PopupFichePerso.MARQUE_PREPARE + prepare.nom),
			"Le sort préparé porte sa marque : %s" % _debut_de(vu)
		)
		_verifier(
			not vu.contains(PopupFichePerso.MARQUE_PREPARE + en_attente.nom),
			"…et celui qui n'est PAS encore préparé n'en porte pas"
		)
		_verifier(
			vu.contains(PopupFichePerso.MARQUE_A_PREPARER + en_attente.nom),
			"…il porte celle du prochain repos, parce qu'il attend le repos"
		)
		_verifier(vu.contains(jamais.nom), "Et la liste garde TOUS les sorts du personnage (%s)" % _debut_de(vu))
		_verifier(
			vu.contains(PopupFichePerso.MARQUE_PREPARE.strip_edges() + " préparé"),
			"…et la légende dit ce que la marque veut dire"
		)
		# ⭐⭐⭐ LES DEUX MARQUES SONT DESSINÉES PAR LA POLICE DU JEU — c'est cela qui les rend « plus propres »,
		# et c'est ce qui a fait choisir ces deux codes-là par l'auteur (10 déc. 2026 : « tu as le code 2020 …
		# et 203A …, cela fera plus propre »). ⚠️ UN SIGNE ABSENT DE LA POLICE S'AFFICHE QUAND MÊME : le moteur
		# a une police de secours, donc l'œil ne suffit pas à le dire (mesuré au harnais
		# Tests/vue_marques_de_sorts.tscn, qui montre les deux dessins côte à côte). Ce qui le dit, c'est le
		# `has_char` de la police QUI DESSINE LA LIGNE, prise sur l'étiquette elle-même.
		var police := etiquette.get_theme_font("normal_font")
		for marque: String in [PopupFichePerso.MARQUE_PREPARE, PopupFichePerso.MARQUE_A_PREPARER]:
			var signe := marque.strip_edges()
			_verifier(
				police != null and police.has_char(signe.unicode_at(0)),
				"La marque « %s » (U+%04X) vient de la police du jeu, pas de celle de secours" % [
					signe, signe.unicode_at(0)
				]
			)

	fiche.queue_free()
	_fin("L'onglet des sorts marque d'une croix ceux qui sont préparés (et garde tout le reste)")


## Les premières lignes de ce que le joueur lit, pour qu'un échec se lise sans avoir à relancer le test.
func _debut_de(texte: String, longueur: int = 120) -> String:
	if texte.length() <= longueur:
		return texte.replace("\n", " / ")
	return texte.substr(0, longueur).replace("\n", " / ") + "…"


func test_onglets_de_la_fiche() -> void:
	_debut("La fiche affiche la fatigue, et ses deux autres onglets les défenses et les états")

	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)

	var perso := _creer_entite("Testard")
	perso.pv_max = 20
	perso.pv_actuels = 20
	perso.fatigue = Fatigue.SEUIL_FATIGUE + 5
	perso.resistances[GameConstants.TypeDegats.TRANCHANT] = 25
	perso.reduction[GameConstants.TypeDegats.PERFORANT] = 3
	perso.resistances[GameConstants.TypeDegats.POISON] = 40
	perso.resistances[GameConstants.TypeDegats.FROID] = 150 # au-delà de 100 % : la cible absorbe
	perso.resistances[GameConstants.TypeDegats.SACRE] = -25 # en dessous de zéro : vulnérabilité
	perso.resistances[GameConstants.TypeDegats.ACIDE] = 100 # pile 100 % : une immunité
	perso.appliquer_statut("poison")
	fiche.ouvrir(perso)

	var label: RichTextLabel = fiche.find_child("LabelStats", true, false)
	var secondaires: RichTextLabel = fiche.find_child("LabelStatsSecondaires", true, false)
	_verifier(label != null and secondaires != null, "Les deux vues de la colonne de gauche existent")

	# Onglet principal : la fiche habituelle, plus la fatigue
	_verifier(label.text.contains("Fatigue : %s" % Fatigue.get_texte(perso.fatigue)), "La fatigue est sur la fiche : %s" % label.text)
	# ⚠️⚠️ ICI SE TROUVAIT « Fatigue : 55/100 », ÉCRIT EN CLAIR — c'était l'ancien premier seuil de la
	# fatigue (50 + 5), alors que la ligne du dessus, elle, prend le seuil DANS constants.gd (voir le
	# `Fatigue.SEUIL_FATIGUE + 5` de la mise en place). Le seuil se règle entre deux essais : on vérifie
	# donc la FORME que le moteur écrit — le nombre retenu ET son total après la barre — jamais un chiffre
	# figé. (Même leçon que les tests de la fatigue, revus le 8 déc. 2026.)
	var texte_fatigue := Fatigue.get_texte(perso.fatigue)
	_verifier(label.text.contains(texte_fatigue) and texte_fatigue.contains("/"),
		"…avec sa valeur et son total : « %s »" % texte_fatigue)
	_verifier(label.text.contains("Fatigué"), "…et son palier")
	_verifier(label.text.contains("États : Poison"), "La fiche annonce aussi les états en cours : %s" % label.text)
	_verifier(label.text.contains("CA :") and label.text.contains("FOR"), "La fiche principale n'a rien perdu")
	_verifier(
		label.text.contains("RM : ") and label.text.contains(" %"),
		"La RM s'affiche en POURCENTAGE : c'est un pourcentage de chances, pas un modificateur : %s" % label.text
	)
	if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D100:
		# Les trois défenses de sauvegarde SONT des défenses : elles suivent la CA, sous la forme
		# « le modificateur, puis la valeur » — +3 (13) se lit « 10 + 3 », comme la CA « 10 + CA ».
		_verifier(label.text.contains("VIG "), "Les trois sauvegardes suivent la CA : %s" % label.text)
		_verifier(
			label.text.contains("(") and label.text.contains(")"),
			"…écrites « ±X (10±X) »"
		)
		_verifier(not secondaires.text.contains("VIG "), "…et ne se répètent pas dans Status")
		# ⭐ Les résistances de SORTS ont déménagé ici : SR/PEN puis DR/ER se lisent sous la RM et
		# la dissimulation, dont elles sont la famille (l'auteur les voulait sur cet onglet).
		_verifier(
			label.text.contains("SR :") and label.text.contains("PEN :"),
			"Caractéristiques porte SR et PEN, sous la RM : %s" % label.text
		)
		_verifier(label.text.contains("DR :") and label.text.contains("ER :"), "…puis DR et ER")
	else:
		_verifier(not label.text.contains("VIG "), "Le d100 n'affiche pas de défenses de sauvegarde")
	_verifier(not secondaires.text.is_empty(), "Le second onglet est déjà rempli (il n'attend pas le clic)")

	# Les défenses par type : UNE seule liste, parce que c'est ainsi que le moteur lit la
	# valeur d'une résistance — et sa couleur dit laquelle des trois choses c'est.
	var bleu := PopupFichePerso.COULEUR_RESISTANCE.to_html(false)
	var vert := PopupFichePerso.COULEUR_BONUS.to_html(false)
	var rouge := PopupFichePerso.COULEUR_MALUS.to_html(false)

	_verifier(secondaires.text.contains("RÉSISTANCES"), "Section des résistances")
	_verifier(secondaires.text.contains("Tranchant : 25 %"), "Résistance totale du type concerné : %s" % secondaires.text)
	_verifier(
		secondaires.text.contains("[color=#%s]Tranchant : 25 %%" % bleu),
		"…et elle est bleue : une résistance protège, sans plus"
	)
	_verifier(
		secondaires.text.contains("[color=#%s]Froid : 150 %%" % vert),
		"Au-delà de 100 %, la ligne passe au VERT : la cible se nourrit de l'élément"
	)
	_verifier(secondaires.text.contains("absorbe"), "…et le mot le dit")
	# Chaque ligne porte son MOT : la couleur ne suffit pas à dire de quoi il s'agit, et le
	# renvoi qui expliquait les valeurs au-dessus de 100 % a disparu du bas du tableau.
	_verifier(
		secondaires.text.contains("Tranchant : 25 %") and secondaires.text.contains("résistant"),
		"Entre 0 et 100 %%, la ligne dit « résistant » : %s" % secondaires.text
	)
	_verifier(
		secondaires.text.contains("Acide : 100 %") and secondaires.text.contains("immunisé"),
		"À 100 %%, la ligne dit « immunisé » : %s" % secondaires.text
	)
	_verifier(
		not secondaires.text.contains("se nourrit"),
		"Le renvoi sous le tableau a disparu, le mot suffit"
	)
	_verifier(
		secondaires.text.contains("[color=#%s]Sacré : -25 %%" % rouge),
		"Une valeur négative est ROUGE"
	)
	_verifier(secondaires.text.contains("vulnérable"), "…et comme une vulnérabilité")
	_verifier(secondaires.text.contains("RÉDUCTIONS"), "Section des réductions (le mot « fixes » est parti)")
	_verifier(not secondaires.text.contains("(fixes)"), "…sans le « (fixes) » que l'auteur ne voulait plus")
	_verifier(secondaires.text.contains("Perforant : 3"), "Réduction fixe du type concerné")
	_verifier(
		secondaires.text.contains("Poison : 40 %"),
		"Le tout dernier type de dégâts figure dans le tableau : %s" % secondaires.text
	)
	# Il n'y a plus de mécanique d'absorption à part : elle EST une résistance au-dessus de
	# 100 % (« Froid : 150 % · absorbe », vérifié plus haut). Rien ne doit donc plus parler
	# de conversion de dégâts en PV sur la fiche.
	_verifier(
		not secondaires.text.contains("convertit"),
		"L'absorption n'est plus une seconde mécanique affichée : %s" % secondaires.text
	)
	_verifier(secondaires.text.contains("Crochetage"), "Les compétences sont là aussi")
	_verifier(secondaires.text.contains("ÉTATS EN COURS"), "Section des états en cours")
	_verifier(secondaires.text.contains("POI"), "…avec le sigle de l'état : %s" % secondaires.text)
	_verifier(
		not secondaires.text.contains("IMMUNITÉS"),
		"Sans don immunisant, la section des immunités ne paraît même pas : %s" % secondaires.text
	)
	# ⭐⭐⭐ LES DONS ONT QUITTÉ CET ONGLET — RÈGLE RENVERSÉE PAR L'AUTEUR (7 déc. 2026) : « déplace les dons
	# dans le dernier onglet sous les "Sorts & Pouvoirs (X)" et mets toutes les capacités passives dedans, tu
	# nommes la catégorie "Traits & Dons (X)" ». Status ne les nomme donc plus : il garde ce qui ENCAISSE
	# (états, immunités, résistances, réductions) et ce qu'on SAIT FAIRE (compétences). La nouvelle catégorie
	# est vérifiée là où elle s'écrit, dans test_sorts_et_dons.
	_verifier(
		not secondaires.text.contains("DONS"),
		"L'onglet Status ne parle plus des dons : %s" % secondaires.text
	)
	_verifier(
		secondaires.text.contains("[b]COMPÉTENCES[/b]"),
		"…et il garde ses compétences, gras comme les autres : %s" % secondaires.text
	)
	# ⭐ LES RÉSISTANCES DE SORTS DU d20 (SR/PEN puis DR/ER) ont DÉMÉNAGÉ sur Caractéristiques : elles
	# tiennent compagnie à la RM et à la dissimulation, dont elles sont la famille. Le d100 n'en a
	# pas (sa RM en pourcentage joue ce rôle).
	_verifier(not secondaires.text.contains("SR :"), "Status n'annonce plus SR/PEN : ils vivent sur Caractéristiques")
	_verifier(not secondaires.text.contains("DR :"), "…ni DR/ER")
	_verifier(not secondaires.text.contains("CA :"), "…sans répéter la CA, qui vit sur Caractéristiques")
	_verifier(not secondaires.text.contains("Paralysie"), "Le catalogue des états n'encombre plus Status")

	# Le départ est sur Caractéristiques, et les boutons basculent
	_verifier(label.visible and not secondaires.visible, "On commence sur Caractéristiques")
	var btn_fiche: Button = fiche.find_child("BtnOngletFiche", true, false)
	var btn_defenses: Button = fiche.find_child("BtnOngletDefenses", true, false)
	var btn_etats: Button = fiche.find_child("BtnOngletEtats", true, false)
	var etats: RichTextLabel = fiche.find_child("LabelStatsEtats", true, false)
	_verifier(
		btn_fiche != null and btn_defenses != null and btn_etats != null and etats != null,
		"Les trois boutons d'onglet et leurs vues existent"
	)
	# Les libellés portent les noms voulus (les NOEUDS de la scène, eux, n'ont pas bougé). Le `text` d'une
	# scène porte sa clé sémantique : c'est le serveur de traductions qui rend le libellé affiché, comme le
	# fait le contrôle quand il se dessine.
	var premier_onglet := String(TranslationServer.translate(btn_fiche.text))
	var deuxieme_onglet := String(TranslationServer.translate(btn_defenses.text))
	var troisieme_onglet := String(TranslationServer.translate(btn_etats.text))
	_verifier(premier_onglet == "Caractéristiques", "Premier onglet : %s" % premier_onglet)
	_verifier(deuxieme_onglet == "Status", "Deuxième onglet : %s" % deuxieme_onglet)
	_verifier(troisieme_onglet == "Sorts & Pouvoirs", "Troisième onglet : %s" % troisieme_onglet)
	_verifier(btn_fiche.disabled and not btn_defenses.disabled, "L'onglet affiché est celui qui est désactivé")

	btn_defenses.pressed.emit()
	_verifier(secondaires.visible and not label.visible, "Le clic bascule sur Status")
	_verifier(fiche.onglet_stats == PopupFichePerso.OngletStats.STATUS, "L'onglet courant suit")
	_verifier(btn_defenses.disabled and not btn_fiche.disabled, "Les boutons s'inversent")

	# Troisième onglet : tout ce que le personnage peut LANCER, avec le coût de chaque capacité.
	# Il remplace le catalogue des états, qui n'était qu'un listing dont on n'avait pas besoin.
	btn_etats.pressed.emit()
	_verifier(etats.visible and not secondaires.visible, "Le clic bascule sur Sorts & Pouvoirs")
	_verifier(fiche.onglet_stats == PopupFichePerso.OngletStats.SORTS, "L'onglet courant suit encore")
	_verifier(btn_etats.disabled and not btn_defenses.disabled, "Le bouton affiché est le désactivé")
	_verifier(etats.text.contains("SORTS & POUVOIRS"), "Il liste les capacités actives : %s" % etats.text)
	_verifier(not etats.text.contains("CATALOGUE"), "…et ne catalogue plus les états")

	btn_fiche.pressed.emit()
	_verifier(label.visible and not secondaires.visible, "Et on revient à Caractéristiques")

	# L'équipement s'affiche aussi dans la vue des défenses : la colonne de gauche ne
	# change que la partie « statistiques »
	var epee := _creer_arme("1d6")
	perso.inventaire.append(epee)
	perso.equiper_item(epee)
	fiche.rafraichir()
	var liste: VBoxContainer = fiche.find_child("ListeEquipement", true, false)
	_verifier(liste.get_child_count() > 0, "L'équipement reste affiché dans l'autre onglet")

	# Rouvrir la fiche repart toujours de Caractéristiques
	btn_defenses.pressed.emit()
	fiche.ouvrir(perso)
	_verifier(label.visible and not secondaires.visible, "Rouvrir repart de Caractéristiques")

	# L'XP : sous le niveau, le total acquis puis le palier du niveau suivant — une XP TOTALE
	# (celle du classeur), pas un reste. ⚠️ Une fiche SANS classe (un monstre) n'a pas de palier :
	# elle n'annonce donc rien du tout, plutôt que « 0 / 0 ».
	var classes := DefinitionsPersonnage.get_classes_du_systeme(GameState.get_systeme_de_regles())
	_verifier(not classes.is_empty(), "Le catalogue propose des classes pour la partie")
	var avec_classe := _creer_entite("Xavier")
	if not classes.is_empty():
		avec_classe.classe = classes[0].id
	avec_classe.level = 1
	avec_classe.xp_actuelle = 150
	fiche.ouvrir(avec_classe)
	var palier := avec_classe.xp_requis_prochain_niveau()
	_verifier(palier > 0, "Le palier du niveau 2 vient de la table de la classe (%d)" % palier)
	_verifier(
		label.text.contains("XP : 150 / %d" % palier),
		"La fiche annonce l'XP sous le niveau : %s" % label.text
	)

	# Au plafond, il n'y a plus de palier : la fiche le DIT, au lieu d'afficher le dernier chiffre
	# de la table comme s'il restait à atteindre. (Sans niveau maximum déclaré, il n'y a rien à
	# vérifier — on ne fait pas échouer le test pour une donnée absente.)
	if avec_classe.niveau_maximum() > 0:
		avec_classe.level = avec_classe.niveau_maximum()
		avec_classe.xp_actuelle = 999999
		fiche.ouvrir(avec_classe)
		_verifier(label.text.contains("niveau maximum"), "Au plafond la fiche le dit : %s" % label.text)
		_verifier(not label.text.contains("999999 /"), "…et n'annonce aucun palier")

	var sans_classe := _creer_entite("Gobelin")
	if sans_classe.get_definition_classe() == null:
		fiche.ouvrir(sans_classe)
		_verifier(not label.text.contains("XP :"), "Une fiche sans classe n'affiche pas d'XP")

	remove_child(fiche)
	fiche.free()
	_fin("La fiche a trois onglets : Caractéristiques, Status et Sorts & Pouvoirs")


## ==============================================================================
## LES DEUX VUES DES CAPACITÉS : CE QUI SE LANCE, ET CE QUI AGIT TOUJOURS
## ==============================================================================

func test_sorts_et_dons() -> void:
	_debut("Sorts & Pouvoirs liste ce qui se lance, Traits & Dons ce qui agit toujours")

	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100

	# Une capacité à mana (son coût se paie dans la réserve du système), un don rangé dans son
	# conteneur dédié, un passif venu d'ailleurs (talents de race), et une capacité ACTIVE que
	# l'auteur a rangée parmi les dons : les deux vues ne doivent jamais se recouvrir.
	var sort := FicheCapacite.new()
	sort.nom = "Flaeli"
	sort.cost = GameConstants.AbilityCost.MP
	sort.cout_mana = 12
	var don := FicheCapacite.new()
	don.nom = "Peau de fer"
	don.categorie = "Don"
	don.type = GameConstants.TypeCapacite.PASSIF
	var passif_ailleurs := FicheCapacite.new()
	passif_ailleurs.nom = "Sens aiguisés"
	passif_ailleurs.type = GameConstants.TypeCapacite.PASSIF
	var actif_chez_les_dons := FicheCapacite.new()
	actif_chez_les_dons.nom = "Frappe brutale"
	actif_chez_les_dons.cost = GameConstants.AbilityCost.DAILY
	actif_chez_les_dons.usages_max = 3

	var perso := FicheEntite.new()
	perso.nom = "Témoin"
	perso.mp_max = 30
	perso.mp_actuels = 22
	perso.grimoire_sorts = [sort] as Array[FicheCapacite]
	perso.dons = [don, actif_chez_les_dons] as Array[FicheCapacite]
	perso.talents_race = [passif_ailleurs] as Array[FicheCapacite]

	var popup := PopupFichePerso.new()
	popup.perso_actuel = perso

	_egal(popup._capacites_actives(perso).size(), 2, "Deux capacités se lancent : le sort et le don ACTIF")
	_egal(popup._capacites_actives(perso)[0].nom, "Flaeli", "Elles sont rangées par nom")
	_egal(popup._capacites_actives(perso)[1].nom, "Frappe brutale", "…actif compris, où qu'il soit rangé")
	_egal(popup._dons(perso).size(), 3, "Trois dons : le conteneur, le drapeau, et les deux ensemble")
	_egal(popup._dons(perso)[0].nom, "Frappe brutale", "Ils sont rangés par nom")
	_egal(
		popup._dons(perso)[2].nom, "Sens aiguisés",
		"Un passif rangé hors du conteneur des dons en est un quand même"
	)

	# Le coût se lit dans la réserve DU SYSTÈME : TP en d100, MP en d20.
	_egal(perso.get_cout_texte(sort), "12 TP", "Le d100 paie en TP")
	_egal(perso.get_reserve_texte(sort), "22/30 TP", "…et la réserve porte le même nom")
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	_egal(perso.get_cout_texte(sort), "12 MP", "Le d20 paie en MP")
	_egal(perso.get_reserve_texte(sort), "22/30 MP", "…et sa réserve aussi")

	# ⭐⭐⭐ LES DEUX CATÉGORIES DU DERNIER ONGLET — RÈGLE RENVERSÉE PAR L'AUTEUR (7 déc. 2026) : « déplace les
	# dons dans le dernier onglet sous les "Sorts & Pouvoirs (X)" et mets toutes les capacités passives
	# dedans, tu nommes la catégorie "Traits & Dons (X)" ». Ce que ce test garde désormais :
	#   • les ACTIVES (un don actif compris) sous « SORTS & POUVOIRS » — inchangé ;
	#   • TOUTES les passives (un don passif comme un trait venu de la race) sous « TRAITS & DONS » ;
	#   • l'onglet Status, lui, n'en parle plus du tout.
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	var sorts := popup._texte_onglet_sorts()
	var status := popup._texte_onglet_status()
	_verifier(sorts.contains("Flaeli") and sorts.contains("12 TP"), "L'onglet donne le coût réel : %s" % sorts)
	_verifier(
		sorts.contains("Frappe brutale"),
		"Un don ACTIF figure dans les sorts, avec son coût : l'un dit ce qu'on en fait : %s" % sorts
	)
	# Le titre porte le compte de ce qu'il annonce — on le lit sur la liste elle-même, jamais en dur.
	_verifier(
		sorts.contains("[b]TRAITS & DONS (%d)[/b]" % popup._capacites_passives(perso).size()),
		"Les passives ont leur propre catégorie, sous les sorts : %s" % sorts
	)
	# ⚠️ Le nom d'une capacité se lit DERRIÈRE son info-bulle (voir _nom_avec_sa_description) : on vérifie
	# donc le texte tel que le JOUEUR le voit, jamais la chaîne brute — et on exige que la passive soit
	# rangée DANS la catégorie, pas seulement présente quelque part sur l'onglet.
	var lu := _ce_que_le_joueur_lit(sorts)
	_verifier(
		lu.contains("TRAITS & DONS") and lu.find("Peau de fer") > lu.find("TRAITS & DONS"),
		"Un don PASSIF figure dans la catégorie des passives, sous les sorts : %s" % lu
	)
	_verifier(
		lu.contains("Sens aiguisés"),
		"…et un passif rangé hors du conteneur des dons en est un quand même : %s" % lu
	)
	_verifier(
		not status.contains("Peau de fer") and not status.contains("Frappe brutale"),
		"L'onglet Status ne parle plus des dons : %s" % status
	)
	_verifier(not status.contains("Flaeli"), "…ni d'un sort du grimoire")

	# ⚠️ Un sort à EMPLACEMENT se range sous SON NIVEAU (0 à 9), parce que c'est ainsi qu'un
	# lanceur les prépare : le coût seul ne le dit pas. Les autres viennent après, à part.
	var sort_slot := FicheCapacite.new()
	sort_slot.nom = "Lumière"
	sort_slot.cost = GameConstants.AbilityCost.SLOT
	sort_slot.niveau_slot = 3
	perso.grimoire_sorts = [sort, sort_slot] as Array[FicheCapacite]
	var ranges := popup._texte_onglet_sorts()
	_verifier(ranges.contains("[b]NIVEAU 3[/b]"), "Le sort à emplacement est rangé sous son niveau : %s" % ranges)
	_verifier(ranges.contains("Lumière") and ranges.contains("slot n3"), "…avec son coût")
	# ⚠️⚠️ LE TITRE « AUTRES » N'EXISTE PLUS (demande de l'auteur, 16 déc. 2026 : « ordonner la liste des
	# sorts & capacités en séparant dans la liste ceux de différentes catégories ») : un sort sans
	# emplacement se range désormais SOUS LE TITRE DE SA CATÉGORIE, et cet essai réclamait un mot disparu.
	# Il vérifie donc le RANGEMENT : le sort y est, APRÈS les niveaux d'emplacement.
	var position_du_niveau := ranges.find("[b]NIVEAU 3[/b]")
	_verifier(
		position_du_niveau >= 0 and ranges.find(sort.nom) > position_du_niveau,
		"…et ceux qui n'ont pas d'emplacement suivent, à part : %s" % ranges
	)
	_verifier(
		not ranges.contains("Le coût, tel qu'il sera payé"),
		"Aucune phrase d'introduction : le coût se lit, il ne s'explique pas"
	)
	_verifier(
		not _ce_que_le_joueur_lit(ranges).contains("groupe d'ennemis"),
		"Aucune description de pouvoir ÉCRITE dans la liste : le nom et le coût suffisent — la description vit dans l'info-bulle du nom, invisible tant qu'on ne le survole pas : %s" % ranges
	)

	popup.perso_actuel = null
	popup.free()
	GameState.systeme_de_regles = systeme_avant
	_fin("Sorts & Pouvoirs liste ce qui se lance, Traits & Dons ce qui agit toujours")


## ==============================================================================
## 9. LE VOCABULAIRE SUIT LE SYSTÈME
## ==============================================================================
## Un objet qui renforce « la défense » écrit TOUJOURS dans le même champ — bonus_classe_armure —
## mais les deux systèmes ne l'appellent pas pareil : « CA » en d20 (sa classe d'armure s'ajoute à
## 10), « Déf » en d100 (sa défense se CALCULE : Constitution + l'armure). Et une arme n'affiche
## de dé de dégâts que dans un jeu qui en lance un.

## ⭐⭐ LES DÉGÂTS DE L'ARME SUR LA FICHE — demande de l'auteur (10 déc. 2026) : « une ligne indiquant les dégâts
## de l'arme actuellement équipée sous forme dé + bonus/malus total (et une seconde ligne en dessous si on tient
## une arme en main gauche aussi) ». Il les veut JUSTE SOUS la ligne du bonus d'attaque.
##
## ⚠️ On mesure la PLACE autant que le contenu : « ce qu'on touche, puis ce qu'on fait mal ». Le calcul
## lui-même est gardé par `test_attaque_arme` (la formule annoncée EST celle que le coup joue) : ici, c'est
## l'affichage qu'on éprouve.
func test_les_degats_de_l_arme_sont_sous_l_attaque() -> void:
	_debut("La fiche écrit les dégâts de l'arme sous l'attaque, et ceux de la main gauche")

	var systeme_avant: GameConstants.SystemeRegles = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)

	var perso := _creer_entite("Bretteur")
	perso.force = 18
	perso.equipement[GameConstants.SlotType.MAIN_D] = _creer_arme("1d1")
	fiche.ouvrir(perso, true)

	var texte := fiche._texte_onglet_caracteristiques()
	_verifier(texte.contains("Attaque : "), "La fiche annonce l'attaque : %s" % texte)
	# Force 18 -> +4, et l'arme de test fait « 1d1 ».
	_verifier(texte.contains("Arme : 1d1 +4"), "…et les dégâts de l'arme, dé puis bonus total : %s" % texte)

	# ⚠️ LA PLACE EST LA DEMANDE : la ligne est SOUS l'attaque, et rien ne s'est glissé entre les deux.
	var ou_attaque := texte.find("Attaque : ")
	var ou_arme := texte.find("Arme : ")
	var ou_initiative := texte.find("Initiative : ")
	_verifier(ou_arme > ou_attaque, "Les dégâts viennent APRÈS l'attaque")
	_verifier(
		ou_initiative > ou_arme,
		"…et avant l'initiative : rien ne s'est glissé entre l'attaque et les dégâts de l'arme"
	)

	# ⚠️ LA PRÉMISSE de la seconde ligne : sans arme à GAUCHE, il n'y a rien à annoncer — et le d100, lui, n'a
	# pas ces lignes du tout (il ne connaît pas de dé de dégâts).
	_verifier(not texte.contains("Arme (gauche)"), "Sans arme à gauche, aucune seconde ligne")

	var gauche := _creer_arme("1d1")
	gauche.emplacement = GameConstants.SlotType.MAIN_G
	perso.equipement[GameConstants.SlotType.MAIN_G] = gauche
	fiche.rafraichir()
	texte = fiche._texte_onglet_caracteristiques()
	# Force 18 en main secondaire : la MOITIÉ du modificateur, soit +2 (voir get_modificateur_degats_arme).
	_verifier(texte.contains("Arme (gauche) : 1d1 +2"), "Avec une arme à gauche, la seconde ligne apparaît : %s" % texte)
	_verifier(
		texte.find("Arme (gauche) : ") > texte.find("Arme : "),
		"…et elle vient SOUS celle de la main droite"
	)

	remove_child(fiche)
	fiche.free()
	GameState.systeme_de_regles = systeme_avant
	_fin("La fiche écrit les dégâts de l'arme sous l'attaque, et ceux de la main gauche")


func test_les_libelles_suivent_le_systeme() -> void:
	_debut("Les libellés d'un objet, et ses dégâts, suivent le système")

	var systeme_avant: GameConstants.SystemeRegles = GameState.systeme_de_regles
	var bouclier := _creer_bouclier(2, 1)
	var arme := _creer_arme("0")

	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	_egal(bouclier.get_bonus_texte(), "CA +2, FOR +1", "En d20, l'armure parle de CA")
	_egal(arme.get_degats_texte(), "0 + FOR", "En d20, une arme montre son dé")

	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100
	_egal(bouclier.get_bonus_texte(), "Déf +2, FOR +1", "En d100, la MÊME armure parle de Déf")
	_egal(arme.get_degats_texte(), "", "En d100, une arme n'annonce aucun dé de dégâts")
	_egal(GameConstants.get_nom_reserve_magie(), "TP", "…et la réserve s'appelle TP")

	GameState.systeme_de_regles = systeme_avant
	_fin("Les libellés d'un objet, et ses dégâts, suivent le système")


func test_le_detail_d_objet_en_d100() -> void:
	_debut("Le détail d'un objet, à l'écran, ne ment pas sur ce que fait une arme")

	var systeme_avant: GameConstants.SystemeRegles = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100

	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)

	var perso := _creer_entite("Alys de test")
	var arme := _creer_arme("0")
	arme.nom = "Boomerang de test"
	arme.bonus_attaque = 2
	perso.inventaire.append(arme)
	fiche.ouvrir(perso, true)
	fiche._selectionner(arme)

	var texte := fiche.label_detail.text
	_verifier(
		not texte.contains("Dégâts"),
		"En d100, aucune ligne de dégâts : le système compare l'Attaque à la Défense : %s" % texte
	)
	_verifier(texte.contains("Att +2"), "…mais l'attaque que l'arme apporte s'y lit : %s" % texte)

	# Le MÊME objet, relu dans un jeu en d20 : la ligne revient, l'objet n'a pas changé.
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	fiche._rafraichir_detail()
	_verifier(fiche.label_detail.text.contains("Dégâts"), "En d20, la ligne de dégâts est de retour")

	remove_child(fiche)
	fiche.free()
	GameState.systeme_de_regles = systeme_avant
	_fin("Le détail d'un objet, à l'écran, ne ment pas sur ce que fait une arme")


## ==============================================================================
## 8. LA VALEUR DE BASE D'UNE CARACTÉRISTIQUE, ET CE QUI S'Y AJOUTE
## ==============================================================================

func test_la_valeur_de_base_et_ce_qui_s_y_ajoute() -> void:
	_debut("La fiche écrit la valeur TOTALE, puis ce que le matériel y ajoute")

	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)

	var perso := _creer_entite("Basique")
	perso.force = 16
	perso.dexterite = 12

	# Un objet qui donne +2 de Force : le TOTAL le compte, la BASE pas — c'est toute la nuance.
	perso.equiper_item(_creer_bouclier(0, 2))

	_egal(perso.get_stat_base("force"), 16, "La base est le champ de la fiche")
	_egal(perso.get_bonus_de_stat("force"), 2, "…et le bonus, ce que l'objet équipé ajoute")
	_egal(perso.get_stat_totale("force"), 18, "Le total des deux est bien ce qu'on jette")

	fiche.ouvrir(perso, true)
	var texte := fiche._texte_onglet_caracteristiques()
	var vert := PopupFichePerso.COULEUR_BONUS.to_html(false)
	# ⭐ EN d20, TROIS nombres : le TOTAL, ce que la caractéristique APPORTE aux jets (son
	# modificateur — la règle du d20 : (valeur − 10) / 2), puis ce qui MODIFIE la valeur de base
	# (un objet, un état, un don). Force 18 vaut donc (+4) : c'est ce qu'elle ajoute aux jets.
	_verifier(
		texte.contains("18 [color=#%s](+4)[/color] [color=#%s][+2][/color]" % [vert, vert]),
		"Elle écrit le TOTAL, le modificateur de la caractéristique, puis ce qui s'y ajoute : %s" % texte
	)
	# Et chaque nombre suit SON signe : ici la Dextérité ne reçoit rien de la base, donc son [+0]
	# reste muet — seul son modificateur se dit.
	_verifier(
		texte.contains("%s : 12 [color=#%s](+1)[/color] [+0]" % [
			GameConstants.get_abrege_stat("dexterite"), vert
		]),
		"Une caractéristique sans renfort dit son modificateur, et son [+0] sans couleur"
	)

	# Un objet qui PÉNALISE s'écrit NÉGATIF : c'est ce qui distingue un bonus d'un malus.
	var armure := FicheItem.new()
	armure.nom = "Armure lourde de test"
	armure.type = GameConstants.TypeItem.ARMURE
	armure.emplacement = GameConstants.SlotType.TORSE
	armure.bonus_force = -3
	perso.equiper_item(armure)

	_egal(perso.get_bonus_de_stat("force"), -1, "Les objets se cumulent, en plus comme en moins")
	_verifier(
		fiche._texte_onglet_caracteristiques().contains(
			"15 [color=#%s](+2)[/color] [color=#%s][-1][/color]" % [
				vert, PopupFichePerso.COULEUR_MALUS.to_html(false)
			]
		),
		"…et c'est le SECOND nombre qui descend, annoncé en ROUGE — un affaiblissement ne se lit pas comme un bonus"
	)

	# ⚠️ Une DÉRIVÉE n'a pas de valeur de base à elle : elle part d'une caractéristique. La
	# fonction ne ment pas, elle rend 0 — et l'écran ne lui demande jamais (voir son commentaire).
	_egal(perso.get_stat_base("defense"), 0, "Une dérivée n'a pas de base à elle")

	remove_child(fiche)
	fiche.free()
	_fin("La fiche écrit la valeur TOTALE, puis ce que le matériel y ajoute")


## ==============================================================================
## 9. LE FORMAT DES COMPÉTENCES, ET LA DISSIMULATION SOUS LA RM
## ==============================================================================

func test_le_format_des_competences_et_la_dissimulation() -> void:
	_debut("Les compétences s'écrivent « Nom (FOR): +5 - M », et la dissimulation suit la RM")

	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)

	var perso := _creer_entite("Athlète")
	perso.force = 20 # +5 aux jets, et de quoi porter l'Athlétisme
	perso.edition = GameConstants.EditionD20.EDITION_5

	# ⭐ LA DISSIMULATION : un pourcentage de chances de faire rater un COUP, comme la RM en fait
	# rater un SORT — même famille, même écriture, et elle se place JUSTE SOUS elle.
	perso.dissimulation = 25
	# ⭐⭐ ET LA RÉSISTANCE AUX ÉTATS SE GLISSE ENTRE LES DEUX (17 déc. 2026, décision de l'auteur : le
	# champ se place « juste après la mr avant dissimulation »). C'est le second chiffre du
	# « MagicResist% » de Wizardry — la RM des sorts qui INFLIGENT un état —, et la fiche suit donc
	# l'ordre des CHAMPS de la fiche, comme le reste.
	perso.statuts_resistance = 40
	fiche.ouvrir(perso)
	var texte := fiche._texte_onglet_caracteristiques()
	_verifier(texte.contains("RM : 0 %"), "La RM ouvre la famille : %s" % texte)
	_verifier(
		texte.contains("RM : 0 %\nRM états : 40 %\nDIS : 25 %"),
		"…puis la résistance aux états, puis la dissimulation, dans l'ordre des champs : %s" % texte
	)

	# ⭐ ELLE S'ÉCRIT TOUJOURS, MÊME À ZÉRO (demande de l'auteur) : cacher une seule ligne parmi
	# celles de la famille RM/SR/PEN/DR/ER n'aurait aucun sens, et « DIS : 0 % » dit quelque chose —
	# cette personne ne se cache pas. La résistance aux états suit exactement la même règle.
	perso.dissimulation = 0
	perso.statuts_resistance = 0
	_verifier(
		fiche._texte_onglet_caracteristiques().contains("RM : 0 %\nRM états : 0 %\nDIS : 0 %"),
		"À zéro, les deux lignes restent, sous la RM : %s" % fiche._texte_onglet_caracteristiques()
	)

	# ⭐⭐⭐⭐⭐ ET LE NIVEAU DE LA DR/ER TIENT SUR LA MÊME LIGNE (8 janv. 2027, demande de l'auteur : « dr/er
	# apparaissent déjà dans la fiche en d20, seul le niveau » — et « ne soit pas trop verbeux »). ⚠️ LA CATÉGORIE SE
	# LIT DANS L'ÉNUMÉRÉ et son nom dans le catalogue : l'essai n'écrit ni « Magique » ni un index en clair.
	perso.dr = 5
	perso.er = 50
	perso.drlevel = GameConstants.Rarete.MAGIQUE
	perso.erlevel = GameConstants.Rarete.RARE
	fiche.ouvrir(perso)
	var avec_niveaux := fiche._texte_onglet_caracteristiques()
	_verifier(
		avec_niveaux.contains("DR : 5 (%s)   ER : 50 %% (%s)" % [
			GameConstants.get_nom_rarete(perso.drlevel), GameConstants.get_nom_rarete(perso.erlevel)
		]),
		"La DR dit son niveau, et l'ER son POURCENTAGE plus le sien : %s" % avec_niveaux
	)
	# ⭐⭐⭐⭐⭐ ET LA MATIÈRE DE LA DR S'ÉCRIT À CÔTÉ DE SON NIVEAU (10 janv. 2027 — voir `FicheEntite.drmatiere`) :
	# « DR : 5 (Magique, Argentée) ». ⚠️ Les deux noms viennent du catalogue (`get_nom_rarete`, `get_nom_matiere`),
	# jamais recopiés ici. ⚠️ L'ER, elle, n'a PAS de matière : sa parenthèse ne porte que son niveau.
	perso.drmatiere = GameConstants.Matiere.ARGENT
	fiche.ouvrir(perso)
	var avec_matiere := fiche._texte_onglet_caracteristiques()
	_verifier(
		avec_matiere.contains("DR : 5 (%s, %s)" % [
			GameConstants.get_nom_rarete(perso.drlevel), GameConstants.get_nom_matiere(perso.drmatiere)
		]),
		"La DR dit aussi la matière qui la franchit : %s" % avec_matiere
	)
	# ⚠️ ELLE SEULE (sans niveau annoncé), la matière s'écrit tout de même — et toujours pas de parenthèse à l'ER.
	perso.drlevel = 0
	fiche.ouvrir(perso)
	var matiere_seule := fiche._texte_onglet_caracteristiques()
	_verifier(
		matiere_seule.contains("DR : 5 (%s)" % GameConstants.get_nom_matiere(perso.drmatiere)),
		"Sans niveau de DR, la matière s'écrit seule : %s" % matiere_seule
	)
	_verifier(
		matiere_seule.contains("ER : 50 %% (%s)" % GameConstants.get_nom_rarete(perso.erlevel)),
		"…et l'ER garde sa seule parenthèse de niveau : %s" % matiere_seule
	)
	perso.drmatiere = GameConstants.Matiere.AUCUNE

	# ⚠️ ET LE SILENCE QUAND RIEN N'EST RENSEIGNÉ : ces deux champs valent zéro partout aujourd'hui, et une parenthèse
	# vide sur chaque fiche du jeu ne dirait rien.
	perso.drlevel = 0
	perso.erlevel = 0
	fiche.ouvrir(perso)
	var sans_niveaux := fiche._texte_onglet_caracteristiques()
	_verifier(
		sans_niveaux.contains("DR : 5   ER : 50 %") and not sans_niveaux.contains("(Aucune)"),
		"Sans niveau annoncé, la ligne reste celle d'avant : %s" % sans_niveaux
	)

	# ⭐ LA FORME DEMANDÉE, sur l'exemple même de l'auteur : Force 20 (+5) donne « Athlétisme (FOR): +5 ».
	var status := fiche._texte_onglet_status()
	var total_athletisme := GameConstants.formater_modificateur(perso.get_total_competence("athletisme"))
	_verifier(
		status.contains("Athlétisme (FOR): %s" % total_athletisme),
		"La ligne nomme la CARACTÉRISTIQUE qui porte la compétence : %s" % status
	)
	# « Rien si rien à préciser » : sans classe, il n'y a ni degré ni hors-classe, donc aucun sigle.
	_verifier(
		not status.contains("Athlétisme (FOR): %s -" % total_athletisme),
		"…et s'arrête au bonus quand il n'y a rien à préciser"
	)

	# ⭐ AVEC UNE CLASSE : le degré se dit en un SIGLE (M pour maîtrise). ⚠️ On maîtrise une
	# compétence DE SA CLASSE : le moteur refuse les autres (voir definir_degre_competence).
	# On prend le BARDE, et pas par goût : sa définition déclare des POINTS de compétence (un
	# reliquat de la 3e, la classe n'est pas terminée) — c'est le piège exact de la coquille plus bas.
	perso.classe = GameConstants.Classes.BARDE
	var de_classe: String = perso.get_competences_de_classe()[0]
	_verifier(not de_classe.is_empty(), "La classe donne bien sa liste")
	_verifier(
		perso.definir_degre_competence(de_classe, FicheEntite.MAITRISE),
		"…et on y maîtrise une de ses compétences"
	)
	var nom := GameConstants.get_nom_competence(de_classe)
	var abrege := GameConstants.get_abrege_stat(
		GameConstants.get_stat_caracteristique_competence(de_classe)
	)
	var total := GameConstants.formater_modificateur(perso.get_total_competence(de_classe))
	status = fiche._texte_onglet_status()
	_verifier(
		status.contains("%s (%s): %s - M" % [nom, abrege, total]),
		"Une maîtrise s'écrit avec son sigle M : %s" % status
	)
	# ⚠️ ET « HC » N'EXISTE PLUS (demande de l'auteur) : hors de la liste de la classe, la compétence
	# se dit SANS sigle. D, M et E disent ce que le nombre VAUT, « hors classe » ne le change pas
	# d'un point — l'écrire à côté des autres ferait croire à un quatrième degré.
	_verifier(
		not status.contains("HC"),
		"Plus aucun HC dans la liste des compétences : le degré est le seul sigle"
	)

	# ⚠️ COQUILLE CORRIGÉE (signalée par l'auteur : « je n'arrive pas à distribuer les points »).
	# La fiche est en 5e : le sélecteur n'y propose QUE des cases à cocher (voir
	# SelecteurCompetences._creer_ligne, qui lit fiche.edition). La fiche lisait pourtant les POINTS
	# de la classe et annonçait « Compétences (36 points) » — un bouton qui promettait un geste
	# impossible. L'édition décide, des deux côtés, et à un seul endroit (_reste_a_distribuer).
	fiche.rafraichir()
	_verifier(
		fiche._bouton_competences != null and fiche._bouton_competences.visible,
		"Il reste des compétences à choisir : le bouton est bien là"
	)
	_verifier(
		fiche._bouton_competences != null and not fiche._bouton_competences.text.contains("point"),
		"En 5e, il annonce des CHOIX, jamais des points : « %s »" % fiche._bouton_competences.text
	)
	_verifier(
		not fiche._texte_onglet_status().contains("Points à répartir"),
		"…et l'onglet Status ne promet pas de points non plus"
	)

	# TÉMOIN, l'autre branche : en 3e, ce sont bien des points — et c'est la même règle qui le dit.
	perso.edition = GameConstants.EditionD20.EDITION_3
	fiche.rafraichir()
	_verifier(
		fiche._bouton_competences != null and fiche._bouton_competences.text.contains("point"),
		"En 3e, le même bouton annonce des points : « %s »" % fiche._bouton_competences.text
	)
	perso.edition = GameConstants.EditionD20.EDITION_5
	fiche.rafraichir()

	remove_child(fiche)
	fiche.free()
	GameState.systeme_de_regles = systeme_avant
	_fin("Les compétences s'écrivent « Nom (FOR): +5 - M », et la dissimulation suit la RM")


## ==============================================================================
## UNE CLÉ DE TYPE MAL ÉCRITE NE PEUT PLUS ENTRER
## ==============================================================================

## Signalé par l'auteur : sa fiche portait `"Poison": 50` — le NOM du type — là où le moteur cherche la CLÉ de l'énuméré
## (`GameConstants.TypeDegats.POISON`). L'onglet Status plantait alors en la lisant (« Cannot convert argument 2 from
## String to int »).
##
## ⭐⭐⭐⭐⭐ DEPUIS LE 25 déc. 2026, CE CAS N'EXISTE PLUS, ET C'EST LE BUT : le champ `resistances` est TYPÉ
## `Dictionary[int, int]`, donc une clé écrite en toutes lettres est refusée À LA PORTE — par l'inspecteur, par l'éditeur
## de données (qui la propose, elle, dans un MENU) et par le chargement d'un `.tres`, qui la signale au lieu de la ranger.
## ⭐ Le signal de la fiche reste en place (la ceinture de sécurité d'un fichier écrit à la main), mais il n'a plus de
## chemin pour être atteint : ce que cet essai éprouve aujourd'hui, c'est la règle qui l'a remplacé — une résistance se lit
## PAR LE TYPE, et le champ annonce des clés entières.
func test_une_resistance_se_lit_par_le_type() -> void:
	_debut("Une résistance se range par le TYPE, et le champ refuse les clés écrites en toutes lettres")

	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)
	var perso := _creer_entite("Bien écrite")
	perso.resistances = { GameConstants.TypeDegats.POISON: 50, GameConstants.TypeDegats.FEU: -25 }
	fiche.ouvrir(perso)

	_egal(perso.get_resistance_totale(GameConstants.TypeDegats.POISON), 50, "La clé du type vaut sa valeur")
	_egal(perso.get_resistance_totale(GameConstants.TypeDegats.FEU), -25, "…y compris négative (une vulnérabilité)")

	# ⭐⭐⭐ CE QUI INTERDIT DÉSORMAIS LA CLÉ FAUTIVE : le type ANNONCÉ par le champ. On le lit sur la fiche elle-même,
	# jamais dans une copie de la règle — `Tests/test_dictionnaires_types.gd` éprouve le menu et l'éditeur de données qui
	# vont avec (le menu NOMME les types, l'éditeur les range).
	var annonce := ""
	for propriete in perso.get_property_list():
		if str(propriete["name"]) == "resistances":
			annonce = str(propriete["hint_string"])
	_verifier(
		annonce.begins_with(str(TYPE_INT)),
		"⭐⭐⭐ Le champ annonce des clés ENTIÈRES (« %s ») : une clé texte n'y a plus sa place" % annonce
	)
	# ⚠️ ET TOUTES SES CLÉS SONT DES ENTIERS, comme annoncé — ⚠️ on ne le demande PAS par `has("Poison")` : un dictionnaire
	# typé refuse même cette QUESTION (« Attempted to use 'has' a variable of type 'String' into a TypedDictionary.Key of
	# type 'int' », mesuré le 25 déc. 2026), ce qui est la meilleure preuve que la clé fautive n'a plus de chemin.
	_verifier(
		perso.resistances.keys().all(func(cle: Variant) -> bool: return typeof(cle) == TYPE_INT),
		"⭐⭐⭐ Toutes ses clés sont des types de dégâts (des entiers)"
	)

	# L'écran, lui, continue de lire une résistance ordinaire sans un mot de travers.
	var texte := fiche._texte_onglet_status()
	_verifier(texte.length() > 0, "L'onglet Status montre les défenses de la fiche")

	remove_child(fiche)
	fiche.free()
	_fin("Une résistance se range par le TYPE, et le champ refuse les clés écrites en toutes lettres")


## ==============================================================================
## ELLE PASSE DEVANT QUAND ELLE S'OUVRE
## ==============================================================================

## ⭐⭐⭐ LA FICHE DOIT ÊTRE LA DERNIÈRE ENFANT DE SON HÔTE : C'EST CE QUI LUI DONNE LES CLICS.
##
## ⚠️ Défaut signalé par l'auteur : « ce n'est pas un freeze ! C'est l'équipe gestion d'équipe qui absorbe
## les clics et du coup la fiche popup ne les reçoit pas, on ne peut plus interagir avec ! »
##
## MESURÉ au harnais `Tests/vue_fiche_sur_gestion` (clic réel sur « Fermer », livré au bon pixel) : la fiche
## était DESSINÉE devant (z_index 100 contre 20 — la capture le confirme) mais le clic était ramassé par
## l'écran plein cadre ajouté PLUS TARD dans le même hôte. C'est l'ORDRE DES ENFANTS qui décide du
## ramassage ; le z_index ne décide que du dessin. Et c'est exactement ce que font la carte et le donjon :
## `GestionEquipe.new()` y est ajoutée par l'hôte APRÈS la scène, donc après la fiche.
##
## Le test rejoue la situation sans souris : un hôte, la fiche, puis un plein cadre ajouté après elle.
func test_la_fiche_se_remet_devant_en_s_ouvrant() -> void:
	_debut("La fiche se remet devant en s'ouvrant (c'est l'ordre des enfants qui donne les clics)")

	var hote := Control.new()
	add_child(hote)
	var fiche := (
		load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene
	).instantiate() as PopupFichePerso
	hote.add_child(fiche)

	# L'écran plein cadre ajouté APRÈS elle : c'est la gestion d'équipe, chez la carte et le donjon.
	var plein_cadre := Control.new()
	plein_cadre.name = "PleinCadre"
	plein_cadre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plein_cadre.mouse_filter = Control.MOUSE_FILTER_STOP
	hote.add_child(plein_cadre)

	# ⚠️ Avant l'ouverture, c'est bien le plein cadre qui est le dernier : c'est ce qui rend ce test
	# DISCRIMINANT — sans le correctif, la vérification suivante échoue.
	_egal(
		hote.get_child(hote.get_child_count() - 1), plein_cadre,
		"le plein cadre ajouté en dernier est devant tant que la fiche est fermée"
	)

	fiche.ouvrir(_creer_entite("Routard"), false)

	_verifier(fiche.visible, "la fiche s'ouvre")
	_egal(
		hote.get_child(hote.get_child_count() - 1), fiche,
		"la fiche est la DERNIÈRE enfant de son hôte : c'est elle qui reçoit les clics"
	)
	_verifier(fiche.z_index > plein_cadre.z_index, "et son z_index la garde DESSINÉE devant")

	# ⭐ ÉCHAP LA REFERME, et elle consomme la touche : l'écran resté ouvert derrière elle (la gestion
	# d'équipe) ne doit pas se refermer sous ses pieds.
	var echap := InputEventKey.new()
	echap.keycode = KEY_ESCAPE
	echap.pressed = true
	fiche._unhandled_input(echap)
	_verifier(not fiche.visible, "Échap referme la fiche")

	hote.queue_free()
	_fin("La fiche se remet devant en s'ouvrant (c'est l'ordre des enfants qui donne les clics)")


## ==============================================================================
## 10. L'INITIATIVE DE LA FICHE EST CELLE DU COMBAT
## ==============================================================================

## ⭐⭐⭐ Demande de l'auteur, 7 déc. 2026 : « sur la feuille de personnage au niveau de l'initiative peux-tu
## indiquer le bonus total de celle-ci en incluant le modificateur de dextérité (comme elle est calculée en
## combat) ».
##
## ⚠️⚠️ CE TEST NE RECOPIE AUCUN NOMBRE : il vérifie des RELATIONS, parce que l'auteur règle ses
## caractéristiques entre deux essais — un « +3 » écrit ici ne garderait plus rien le jour où il les change.
##   • le nombre AFFICHÉ est celui que le combat ajoute à son d20 (c'est ce qui peut diverger) ;
##   • la Dextérité y ENTRE, ce qu'on prouve en comparant deux fiches qui ne diffèrent QUE par elle.
func test_l_initiative_de_la_fiche_est_celle_du_combat() -> void:
	_debut("L'initiative de la fiche comprend la Dextérité, comme elle est jouée en combat")

	var systeme_avant: GameConstants.SystemeRegles = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	var regles := ReglesD20.new()

	var lent := _creer_entite("Lent de test")
	var vif := _creer_entite("Vif de test")
	# Les deux fiches ne diffèrent QUE par la Dextérité : le reste — dont le champ « initiative » de la
	# fiche, celui où un don écrit — est identique, donc la comparaison isole la part de la Dextérité.
	lent.initiative = 2
	vif.initiative = 2
	lent.dexterite = 8
	vif.dexterite = 18

	_verifier(
		regles.bonus_initiative(vif) > regles.bonus_initiative(lent),
		"Une Dextérité plus haute donne un meilleur bonus d'initiative (%d pour DEX %d, %d pour DEX %d)" % [
			regles.bonus_initiative(vif), vif.dexterite,
			regles.bonus_initiative(lent), lent.dexterite,
		]
	)
	# ⭐ LA DEXTÉRITÉ EST BIEN DANS LE NOMBRE : le total n'est donc plus le seul champ de la fiche, et c'est
	# exactement ce que l'auteur reprochait à la ligne affichée.
	_verifier(
		regles.bonus_initiative(vif) != vif.get_stat_totale("initiative"),
		"Le bonus d'initiative n'est pas le seul champ de la fiche (%d, contre %d pour le champ)" % [
			regles.bonus_initiative(vif), vif.get_stat_totale("initiative")
		]
	)

	# ⭐⭐ ET LE COMBAT JOUE CE NOMBRE-LÀ : sur un grand nombre de jets, l'initiative ne sort jamais de
	# [1 + bonus, 20 + bonus] — c'est le d20 qui l'entoure, et rien d'autre.
	var bonus: int = regles.bonus_initiative(vif)
	var sorti := false
	var exemple := 0
	for _jet in range(200):
		var valeur: int = regles.jet_initiative(vif)
		if valeur < 1 + bonus or valeur > 20 + bonus:
			sorti = true
			exemple = valeur
	_verifier(
		not sorti,
		"Le combat joue exactement ce bonus : 1d20 %+d, et un jet de %d en est sorti" % [bonus, exemple]
	)

	# ⭐⭐⭐ ET LA FICHE L'ÉCRIT : c'est la demande de l'auteur. On lit l'onglet « Caractéristiques » tel que
	# le joueur le voit, et l'on y cherche le total — jamais le seul champ de la fiche.
	var fiche := (load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene).instantiate() as PopupFichePerso
	add_child(fiche)
	fiche.ouvrir(vif, true)
	var texte := fiche._texte_onglet_caracteristiques()
	var ligne := ""
	for morceau in texte.split("\n"):
		if morceau.begins_with("Initiative"):
			ligne = morceau
	var attendu := "Initiative : %s" % GameConstants.formater_modificateur(bonus)
	_verifier(
		texte.contains(attendu),
		"La fiche écrit le bonus du combat (« %s » attendu, lu : « %s »)" % [attendu, ligne]
	)
	var ancien := "Initiative : %s" % GameConstants.formater_modificateur(vif.get_stat_totale("initiative"))
	_verifier(
		not texte.contains(ancien),
		"…et elle n'affiche plus le seul champ de la fiche (« %s »)" % ancien
	)

	remove_child(fiche)
	fiche.free()
	GameState.systeme_de_regles = systeme_avant
	_fin("L'initiative de la fiche comprend la Dextérité, comme elle est jouée en combat")
