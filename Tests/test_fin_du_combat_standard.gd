extends Node

## ⭐⭐⭐ LE FILET QUI MANQUAIT À L'ÉCRAN STANDARD (14 déc. 2026).
##
## `combat.gd` termine ses combats depuis toujours, mais AUCUN essai ne regardait ce qu'il écrit au joueur :
## on savait qu'il n'explosait pas, jamais ce qu'il annonçait. C'est gênant en soi, et bloquant pour la suite :
## son calcul des gains (expérience, butin du lieu, dépouilles, or) doit déménager dans FinDeCombat, la même
## règle qui sert déjà l'écran tactique — et déplacer des lignes de texte visible sans filet serait un
## refactoring à l'aveugle.
##
## Ces essais sont donc écrits AVANT le déplacement : ils décrivent ce que l'écran dit aujourd'hui, et ils
## devront dire la même chose après. C'est tout leur intérêt.
##
## ⚠️ L'écran est monté NU, comme le fait test_la_defaite_renvoie_a_l_arene : (load(...) as GDScript).new(),
## sans arbre de scène. La fin d'un combat ne construit que des nœuds d'interface, ce qui marche très bien sur
## un nœud orphelin. Rien n'est sauvé.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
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


func _un_ennemi(nom: String, xp: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.xp_donnee = xp
	return fiche


func _un_heros(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 30
	fiche.pv_actuels = 30
	return fiche


## Un écran de combat monté nu, avec un groupe d'adversaires déjà posé dedans.
## ⚠️⚠️ LE GROUPE FABRIQUE SES CRÉATURES EN DUPLIQUANT LE MODÈLE (voir GroupeEnnemis._init) : ce sont des
## COPIES, et c'est bien leur expérience que l'écran additionne. L'attendu d'un essai se lit donc sur le
## groupe, jamais sur le modèle qu'on lui a donné — deux créatures valent le double d'une.
func _un_ecran_avec(modele: FicheEntite, quantite: int) -> Node:
	var ecran: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	ecran.groupes_ennemis.append(
		GroupeEnnemis.new(0, modele, quantite, GameConstants.Distance.CLOSE)
	)
	return ecran


## L'expérience totale que vaut ce qui est RÉELLEMENT sur le terrain : la seule source d'attendu acceptable,
## puisque les créatures sont des copies.
func _xp_du_terrain(ecran: Node) -> int:
	var total := 0
	for groupe in ecran.groupes_ennemis:
		for membre in groupe.membres:
			total += membre.xp_donnee
	return total


## Tous les textes d'un panneau, mis bout à bout : c'est ce que le joueur lit.
func _les_textes(panneau: Node) -> String:
	var textes := ""
	for noeud in panneau.find_children("*", "Label", true, false):
		textes += (noeud as Label).text + "\n"
	return textes


## ==============================================================================
## 1. CE QUE L'ÉCRAN DIT APRÈS UNE VICTOIRE
## ==============================================================================

func test_une_victoire_annonce_l_experience_gagnee() -> void:
	_debut("Après une victoire, l'écran standard annonce l'expérience gagnée")

	var table_d_avant: Resource = GameState.table_donjon_active
	var drapeau_d_avant: bool = GameState.dernier_combat_gagne
	GameState.table_donjon_active = null

	var ecran := _un_ecran_avec(_un_ennemi("Gobelin", 10), 2)
	# ⚠️⚠️ DEUX SURVIVANTS, ET C'EST ESSENTIEL : avec un seul, « diviser par le nombre de survivants » et
	# « ne pas diviser du tout » donnent le MÊME chiffre — une mutation qui oublie la division ne ferait donc
	# pas rougir cet essai, et il ne prouverait rien. C'est la première version de cet essai qui était aveugle.
	var survivants: Array[FicheEntite] = [_un_heros("Alys"), _un_heros("Bran")]
	# ⚠️ L'ATTENDU EST DÉDUIT DU TERRAIN, jamais recopié : le total de ce que valent ces créatures, divisé
	# entre les survivants. Le jour où la formule change, cet essai suit tout seul.
	var attendu := maxi(1, floori(float(_xp_du_terrain(ecran)) / survivants.size()))

	ecran._afficher_ecran_fin_combat(true, survivants)

	var panneau := ecran.get_child(ecran.get_child_count() - 1) as Control
	_verifier(panneau != null, "L'écran a monté son panneau de fin")
	var textes := _les_textes(panneau)
	_verifier(textes.contains("VICTOIRE"), "…qui annonce la victoire")
	_verifier(textes.contains("Expérience gagnée"), "…et parle de l'expérience gagnée")
	# ⚠️ L'ÉCRAN RESPIRE APRÈS L'EXPÉRIENCE : une ligne vide, et elle seule. C'est de la mise en page, donc
	# c'est l'écran qui la pose (le rapport, lui, ne connaît que ses phrases) — mais elle fait partie de ce que
	# le joueur voit, et un déplacement de calcul n'a pas le droit de l'emporter avec lui.
	_verifier(textes.contains("chacun\n\n"), "…et garde sa ligne vide après l'expérience")
	_verifier(
		textes.contains(str(attendu)),
		"…avec le chiffre que valent les adversaires (%d) — texte lu : %s" % [
			attendu, textes.strip_edges().replace("\n", " | ")
		]
	)

	ecran.free()
	GameState.table_donjon_active = table_d_avant
	GameState.dernier_combat_gagne = drapeau_d_avant
	_fin("Après une victoire, l'écran standard annonce l'expérience gagnée")


## ==============================================================================
## 2. LA VICTOIRE OUVRE LE BUTIN DU LIEU
## ==============================================================================

func test_une_victoire_ouvre_le_butin_du_lieu() -> void:
	_debut("Une victoire ouvre le butin du lieu")

	var table_d_avant: Resource = GameState.table_donjon_active
	var drapeau_d_avant: bool = GameState.dernier_combat_gagne
	GameState.table_donjon_active = null
	GameState.dernier_combat_gagne = false

	var ecran := _un_ecran_avec(_un_ennemi("Gobelin", 10), 1)
	ecran._afficher_ecran_fin_combat(true, [_un_heros("Alys")] as Array[FicheEntite])

	_verifier(GameState.dernier_combat_gagne, "Le drapeau du butin est levé par la victoire")

	ecran.free()
	GameState.table_donjon_active = table_d_avant
	GameState.dernier_combat_gagne = drapeau_d_avant
	_fin("Une victoire ouvre le butin du lieu")


## ==============================================================================
## 3. LES ICÔNES DES BOUTONS D'ACTION (demande de l'auteur, 16 déc. 2026)
## ==============================================================================

## ⭐⭐⭐ « TU ARRIVERAIS À AJOUTER DES ICÔNES AUX MENUS EN COMBAT ? » (auteur). On éprouve le MÉCANISME, pas le
## dessin : chacun des quatre boutons d'action qui a reçu une icône en porte une NON NULLE, et les quatre images
## sont QUATRE FICHIERS DIFFÉRENTS — la preuve que la table des actions n'a pas été écrasée sur une seule image
## (quatre fois la même passerait inaperçu à l'œil, et un bouton cloué sur la mauvaise icône aussi).
##
## ⚠️⚠️ CET ESSAI MONTE LA VRAIE SCÈNE (combat.tscn) ET L'AJOUTE À L'ARBRE, contrairement aux autres essais de ce
## fichier, montés NU (voir l'en-tête). C'est OBLIGÉ : les boutons sont des nœuds du .tscn, et les variables
## `@onready` de l'écran ne se remplissent qu'à l'entrée dans l'arbre — un `.new()` nu les laisserait TOUS nuls et
## l'essai porterait sur rien. On donne donc à l'écran une petite équipe et une rencontre, ce qui évite son
## message « Combat lancé sans équipe active », et on lit les icônes TOUT DE SUITE : elles sont posées par
## `_poser_les_icones_des_actions`, appelée en tête de `_ready`, AVANT que l'écran n'attende son premier clic
## (voir `_log_et_attendre`) — on ne laisse donc jamais le combat se jouer.
##
## ⚠️⚠️ L'ÉCRAN NE LAISSE JAMAIS UN BOUTON MUET : chaque bouton d'action porte SOIT l'icône que l'auteur a
## posée, SOIT son mot. C'est ce qui rend cette vérification stable dans le temps — l'auteur annonce ses images
## une par une (16 déc. 2026 : « l'image sera pour les deux boutons »), et un essai qui exigerait « pas encore
## d'icône » tomberait le jour même où il la dépose, pour rien.
## ⭐ Le SEUL bouton dont aucune image n'est annoncée, le Retour, garde sa face « sans icône » : c'est elle qui
## empêche la table de s'étendre toute seule à un bouton que l'auteur n'a pas dessiné.
func test_les_boutons_d_action_portent_leurs_icones() -> void:
	var nom := "Les quatre boutons d'action du combat classique portent une icône, et quatre fichiers distincts"
	_debut(nom)

	# On emprunte la partie, puis on la rend (comme les autres essais de ce fichier).
	var equipe_d_avant: PartyData = GameState.equipe_active
	var rencontre_d_avant: Array[Dictionary] = GameState.rencontre_en_cours
	var etage_d_avant: DonjonEtage = GameState.etage_combat
	var surprise_d_avant: bool = GameState.attaque_surprise_enabled

	var equipe := PartyData.new()
	var membres: Array[FicheEntite] = [_un_heros("Alys")]
	equipe.membres = membres
	GameState.equipe_active = equipe
	GameState.rencontre_en_cours = [
		{ "fiche": _un_ennemi("Gobelin", 10), "quantite": 1, "distance": GameConstants.Distance.CLOSE }
	] as Array[Dictionary]
	GameState.etage_combat = null
	GameState.attaque_surprise_enabled = false

	var ecran: Node = (load("res://Scenes/Battle/combat.tscn") as PackedScene).instantiate()
	add_child(ecran)

	# ⚠️ LES QUATRE BOUTONS HABILLÉS, puis ceux dont l'auteur a ANNONCÉ une image, puis celui dont il n'en a
	# jamais parlé : le compte est lu ici, jamais recopié d'ailleurs.
	# ⭐⭐⭐ L'ÉQUIPER EST PASSÉ DANS LES HABILLÉS (16 déc. 2026 : « en mode classique le bouton "equiper" n'a pas
	# d'icône »). ⚠️ Le fichier `icon-equip.png` EXISTAIT et la table des icônes connaissait l'action : c'est cet
	# écran-ci qui oubliait de la POSER, et aucune icône posée à la main ne le lui aurait appris — cet essai-là,
	# si : il exigeait seulement que le bouton ne soit pas MUET, et son mot « Équiper » le sauvaient.
	# ⭐⭐⭐ ET LA CACHETTE A LAISSÉ SA PLACE À LA CATÉGORIE (18 déc. 2026, décision de l'auteur : « utilise l'icône pour
	# la catégorie du coup, en renommant l'icône de façon appropriée ») : « Se cacher » n'est plus un bouton de la
	# colonne, c'est « Compétences & Aptitudes » qui porte l'image (l'ancienne, renommée `icon-aptitudes.png`). Le
	# compte des cinq fichiers distincts ne bouge donc pas — c'est bien le MÊME mécanisme qu'on éprouve.
	var habitues := ["BtnAttaquer", "BtnDefense", "BtnAptitudes", "BtnMagie", "BtnEquiper"]
	var image_annoncee := ["BtnObjet", "BtnFuir"]
	var sans_icone := ["BtnRetour"]

	var fichiers := {}
	for nom_bouton in habitues:
		var bouton := ecran.find_child(nom_bouton, true, false) as Button
		_verifier(bouton != null, "Le bouton %s existe" % nom_bouton)
		if bouton == null:
			continue
		_verifier(bouton.icon != null, "%s porte une icône" % nom_bouton)
		if bouton.icon != null:
			fichiers[bouton.icon.resource_path] = true
	_egal(
		fichiers.size(), 5,
		"Les cinq icônes sont cinq fichiers différents : %s" % [fichiers.keys()]
	)
	# ⭐⭐⭐ JAMAIS MUET : l'auteur pose ses images une à une, donc on exige l'UN OU L'AUTRE — et jamais rien.
	# ⚠️ Le mot doit être LÀ quand l'icône manque : sinon le bouton serait une case blanche, et personne ne
	# verrait que l'image n'est pas encore arrivée.
	for nom_bouton in image_annoncee:
		var bouton := ecran.find_child(nom_bouton, true, false) as Button
		_verifier(bouton != null, "Le bouton %s existe" % nom_bouton)
		if bouton == null:
			continue
		_verifier(
			bouton.icon != null or not bouton.text.is_empty(),
			"%s n'est jamais muet : une icône, ou à défaut son mot (ici : « %s »)" % [nom_bouton, bouton.text]
		)
	for nom_bouton in sans_icone:
		var bouton := ecran.find_child(nom_bouton, true, false) as Button
		_verifier(bouton != null, "Le bouton %s existe" % nom_bouton)
		if bouton != null:
			_verifier(bouton.icon == null, "%s n'a pas d'icône fournie, il reste sans image" % nom_bouton)

	remove_child(ecran)
	ecran.free()

	GameState.equipe_active = equipe_d_avant
	GameState.rencontre_en_cours = rencontre_d_avant
	GameState.etage_combat = etage_d_avant
	GameState.attaque_surprise_enabled = surprise_d_avant
	_fin(nom)


## ⭐⭐⭐ FUIR SE DÉCIDE AU DÉBUT DE LA MANCHE (décision de l'auteur, 16 déc. 2026 : « début du tour on décide si on
## planifie le tour ou si on tente de fuir et on résout »).
##
## ⭐⭐ CE QU'ON ÉPROUVE EST LE MOMENT, PAS LE JET : que la fuite réussisse ou non est l'affaire de
## `ReglesCombat.fuite_reussie` et de ses surcharges d20 et d100, éprouvées ailleurs. Ici, on regarde seulement SI
## l'offre est ouverte — et à trois moments, dont le troisième serait oublié sans lui : l'ouverture de la manche,
## le premier ordre posé, et l'annulation. ⭐ Revenir au début de la manche, c'est revenir devant le même choix :
## sans ce troisième cas, un joueur qui annule son ordre ne pourrait plus fuir, et personne ne s'en apercevrait.
##
## ⚠️⚠️ ET L'ESSAI N'ATTEND PAS LE JOURNAL D'ENTRÉE : c'est `demarrer_phase_planification` qui ouvre la décision,
## et l'appeler en direct rend l'essai déterministe. Sans ça, il dépendrait du moment où l'identification des
## créatures a fini de défiler — deux essais du même fichier, et le second serait plus fragile que le premier.
func test_la_fuite_ne_s_offre_qu_au_debut_de_la_manche() -> void:
	var nom := "La fuite s'offre au début de la manche, se ferme au premier ordre, et se rouvre si on annule"
	_debut(nom)

	var equipe_d_avant: PartyData = GameState.equipe_active
	var rencontre_d_avant: Array[Dictionary] = GameState.rencontre_en_cours
	var etage_d_avant: DonjonEtage = GameState.etage_combat
	var surprise_d_avant: bool = GameState.attaque_surprise_enabled

	var equipe := PartyData.new()
	var membres: Array[FicheEntite] = [_un_heros("Alys"), _un_heros("Bran")]
	equipe.membres = membres
	GameState.equipe_active = equipe
	GameState.rencontre_en_cours = [
		{ "fiche": _un_ennemi("Gobelin", 10), "quantite": 1, "distance": GameConstants.Distance.CLOSE }
	] as Array[Dictionary]
	GameState.etage_combat = null
	GameState.attaque_surprise_enabled = false

	var ecran: Node = (load("res://Scenes/Battle/combat.tscn") as PackedScene).instantiate()
	add_child(ecran)

	_verifier(ecran.btn_fuir != null, "Le bouton Fuir existe")

	ecran.demarrer_phase_planification()
	_verifier(
		not ecran.btn_fuir.disabled,
		"Le bouton Fuir est VIVANT quand la manche vient de naître"
	)

	ecran.enregistrer_ordre_joueur({ "type": ActionsDeCombat.DEFENSE })
	_verifier(
		ecran.btn_fuir.disabled,
		"…et il s'ÉTEINT dès le premier ordre : planifier, c'est avoir renoncé à fuir"
	)

	ecran.annuler_dernier_ordre()
	_verifier(
		not ecran.btn_fuir.disabled,
		"…et annuler le dernier ordre ROUVRE la décision : plus personne n'a rien décidé"
	)

	remove_child(ecran)
	ecran.free()

	GameState.equipe_active = equipe_d_avant
	GameState.rencontre_en_cours = rencontre_d_avant
	GameState.etage_combat = etage_d_avant
	GameState.attaque_surprise_enabled = surprise_d_avant
	_fin(nom)
