extends Node

## ⭐⭐⭐ SE CACHER (demande de l'auteur, 8 déc. 2026) : « ajouter une action "se cacher" et un état
## CACHÉ en combat — jet de discrétion contre la perception du meilleur adversaire ; en cas de succès
## le personnage est caché jusqu'à une action offensive (soigner ne compte pas), il ne peut pas être
## ciblé individuellement (un sort de MASSE le touche), et une action offensive depuis la cachette
## donne AVANTAGE + DÉGÂTS DOUBLÉS (plus l'attaque sournoise de la classe) ».
##
## ⚠️ AUCUNE VALEUR DE constants.gd N'EST RECOPIÉE ICI : le facteur de dégâts d'un caché se LIT dans
## GameConstants. L'auteur règle ses constantes entre deux essais.
##
## ⚠️ LES JETS NE SONT JAMAIS PARIÉS : là où le hasard décide, le test fabrique une situation où
## l'issue est CERTAINE — un guetteur hors d'atteinte d'un d20 (l'échec), personne pour guetter (la
## réussite) — et vérifie l'INVARIANT de la règle (caché si et seulement si le jet a passé).

var echecs: Array[String] = []


func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	_isoler()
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


## ⭐⭐⭐ RIEN DE CE TEST NE DOIT ATTEINDRE LA PARTIE DE L'AUTEUR : les trois chemins d'écriture sont
## détournés (sauvegardes, options, régions), comme dans le reste des suites.
func _isoler() -> void:
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://sauvegardes_test/regions"


## Un personnage de test : VIVANT, avec la Sagesse et la Dextérité qu'on lui donne.
func _membre(nom: String, sagesse: int = 10, dexterite: int = 10) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = nom
	perso.sagesse = sagesse
	perso.dexterite = dexterite
	perso.pv_max = 20
	perso.pv_actuels = 20
	return perso


func _regles() -> ReglesCombat:
	return ReglesCombat.pour_systeme(GameState.get_systeme_de_regles())


## ==============================================================================
## 1. LA CACHETTE SE POSE, SE LIT, ET SE LÈVE
## ==============================================================================

func test_poser_et_lever_la_cachette() -> void:
	_debut("Se cacher pose un état, et une action offensive le lève")
	var fuyard := _membre("Voleur", 10, 16)

	_verifier(not Discretion.est_cache(fuyard), "On ne commence pas caché")
	_egal(Discretion.reveler(fuyard), false, "Révéler quelqu'un qui n'est pas caché ne dit rien")

	Discretion.poser_la_cachette(fuyard)
	_verifier(Discretion.est_cache(fuyard), "Après le geste, le personnage est caché")
	# ⭐⭐⭐ LA CACHETTE EST UN STATUT DU CATALOGUE (demande de l'auteur : « ajout d'un statut HIDDEN »),
	# et pas un nom libre posé par le code : on le retrouve PAR SA FAMILLE — jamais par son identifiant,
	# que l'auteur renomme quand il veut — et l'entrée posée sur la fiche le désigne. C'est ce qui la
	# rend visible partout : pastille, fiche, sauvegarde, et levée de fin de combat.
	var definition: Statut = null
	for statut in Statuts.get_tous():
		if statut.etat == GameConstants.States.HIDDEN:
			definition = statut
	_verifier(definition != null, "Le catalogue porte un état de la famille HIDDEN")
	if definition != null:
		_egal(definition.effets.size(), 0, "La cachette est une RÈGLE : elle ne porte aucun effet")
		_egal(
			str(fuyard.etats_actifs[0].get("statut", "")), definition.id,
			"L'entrée posée porte l'identifiant du statut — c'est lui qui dit « caché »"
		)
		_verifier(
			not str(definition.nom).is_empty() and not str(definition.sigle).is_empty(),
			"Le statut a un nom et un sigle à montrer (%s [%s])" % [definition.nom, definition.sigle]
		)
	# ⭐⭐⭐ L'INCIBLABILITÉ N'EST PAS UNE DISSIMULATION — ma première version s'était trompée, et
	# l'auteur l'a tranché le 8 déc. 2026 : « se cacher ne donne PAS 100 % de dissimulation, mais
	# empêche simplement d'être pris pour cible par une attaque ou une capacité qui n'a qu'une seule
	# cible — il est IGNORÉ dans le choix des cibles de l'IA ». On vérifie donc la LISTE, pas une
	# statistique : le caché est écarté là où l'IA va tirer.
	var visible := _membre("Visible", 10, 10)
	_egal(
		Discretion.filtrer_les_ciblables([fuyard, visible] as Array[FicheEntite]).size(), 1,
		"Le caché est écarté de la liste des cibles possibles ; l'autre reste"
	)
	_egal(
		Discretion.filtrer_les_ciblables([fuyard] as Array[FicheEntite]).size(), 0,
		"Seul et caché : plus personne à choisir — l'IA attend (elle ne frappe pas dans le vide)"
	)

	_egal(Discretion.reveler(fuyard), true, "Révéler dit qu'il ÉTAIT caché")
	_verifier(not Discretion.est_cache(fuyard), "…et il ne l'est plus")
	_egal(
		Discretion.filtrer_les_ciblables([fuyard] as Array[FicheEntite]).size(), 1,
		"…et il redevient ciblable dès qu'il est découvert"
	)

	_fin("Se cacher pose un état, et une action offensive le lève")


## ==============================================================================
## 2. C'EST LE PLUS VIGILANT QUI GUETTE
## ==============================================================================

func test_le_meilleur_guetteur() -> void:
	_debut("Le jet se fait contre la perception du MEILLEUR adversaire")
	var distrait := _membre("Distrait", 3)
	var vigilant := _membre("Vigilant", 20)
	var mort := _membre("Mort", 40)
	mort.pv_actuels = 0

	var regles := _regles()
	var guetteur := Discretion.get_meilleur_guetteur(
		[distrait, vigilant, mort] as Array[FicheEntite], regles
	)
	_verifier(guetteur["entite"] == vigilant, "Le guetteur est le plus vigilant")
	_verifier(
		int(guetteur["score"]) > Discretion.get_score_passif(distrait, regles),
		"…et son score passif est le plus haut (%d contre %d)"
			% [int(guetteur["score"]), Discretion.get_score_passif(distrait, regles)]
	)
	_verifier(
		int(guetteur["score"]) != Discretion.get_score_passif(mort, regles),
		"Un mort ne guette pas, même avec des yeux perçants (%d)" % mort.get_stat_totale("sagesse")
	)
	_egal(Discretion.get_score_passif(null, regles), 0, "Personne à mesurer : le score est nul")

	var personne := Discretion.get_meilleur_guetteur([] as Array[FicheEntite], regles)
	_egal(personne["entite"], null, "Personne ne guette quand il n'y a personne")

	_fin("Le jet se fait contre la perception du MEILLEUR adversaire")


## ==============================================================================
## 3. LE JET : L'INVARIANT (CACHÉ SI ET SEULEMENT SI LE JET A PASSÉ)
## ==============================================================================

func test_le_jet_de_se_cacher() -> void:
	_debut("Se cacher : le jet décide, et la cachette suit")
	var regles := _regles()

	# Personne pour guetter : il n'y a pas de difficulté à battre.
	var seul := _membre("Solo", 10, 16)
	var r := Discretion.se_cacher(seul, [] as Array[FicheEntite], regles)
	_verifier(bool(r["reussi"]), "Sans personne pour guetter, on se cache toujours")
	_verifier(Discretion.est_cache(seul), "…et l'état suit le jet")
	_egal(r["guetteur"], null, "…et personne n'est nommé comme guetteur")
	Discretion.reveler(seul)

	# Un guetteur HORS D'ATTEINTE d'un jet de compétence : l'échec est certain, donc mesurable.
	var lynx := _membre("Lynx", 300)
	var fuyard := _membre("Voleur", 10, 16)
	var rate := Discretion.se_cacher(fuyard, [lynx] as Array[FicheEntite], regles)
	_verifier(not bool(rate["reussi"]), "Devant un œil impossible à tromper, le jet échoue")
	_verifier(not Discretion.est_cache(fuyard), "…et un échec NE POSE PAS la cachette")
	_verifier(rate["guetteur"] == lynx, "Le guetteur est nommé (c'est lui qu'on a fui)")
	_verifier(int(rate["difficulte"]) > 0, "La difficulté est celle de son score passif (%d)" % int(rate["difficulte"]))

	_fin("Se cacher : le jet décide, et la cachette suit")


## ==============================================================================
## 4. LES DÉGÂTS DEPUIS L'OMBRE
## ==============================================================================

func test_les_degats_depuis_la_cachette() -> void:
	_debut("Un coup porté depuis la cachette est doublé, et l'attaque sournoise s'y ajoute")
	var fuyard := _membre("Voleur", 10, 16)
	var facteur := GameConstants.DISCRETION_MULTIPLICATEUR
	var degats := 7
	var sournoise := 5

	_egal(Discretion.multiplier_les_degats(fuyard, degats), degats, "Un coup ordinaire n'est pas doublé")

	Discretion.poser_la_cachette(fuyard)
	_egal(
		Discretion.multiplier_les_degats(fuyard, degats), degats * facteur,
		"Depuis la cachette, les dégâts sont multipliés par %d" % facteur
	)

	fuyard.attaque_sournoise = str(sournoise)
	_egal(
		Discretion.multiplier_les_degats(fuyard, degats), degats * facteur + sournoise,
		"…et l'attaque sournoise de la classe s'y ajoute (%d)" % sournoise
	)

	_egal(
		Discretion.multiplier_les_degats(fuyard, 0), 0,
		"Un coup qui n'inflige rien n'inflige rien"
	)
	_egal(Discretion.multiplier_les_degats(null, degats), degats, "Sans personnage, les dégâts sont intacts")

	# ⭐⭐⭐ LE VRAI TEST DE LA LEVÉE : l'attaque sournoise ne compte QUE depuis la cachette, donc une
	# fois découvert, tout redevient ordinaire — c'est l'invariant qui relie les deux moitiés.
	Discretion.reveler(fuyard)
	_egal(
		Discretion.multiplier_les_degats(fuyard, degats), degats,
		"Une fois découvert, le même personnage frappe normalement (sournoise comprise)"
	)

	_fin("Un coup porté depuis la cachette est doublé, et l'attaque sournoise s'y ajoute")


## ==============================================================================
## 5. L'AVANTAGE (ce que le d20 fait de la cachette)
## ==============================================================================

func test_l_avantage_de_l_attaquant() -> void:
	_debut("Un coup part de l'ombre avec AVANTAGE")
	var fuyard := _membre("Voleur", 10, 16)

	_egal(Discretion.avantage_de_l_attaquant(fuyard), 0, "Un coup ordinaire n'a pas d'avantage")
	_egal(Discretion.avantage_de_l_attaquant(null), 0, "Sans personnage, pas d'avantage")

	Discretion.poser_la_cachette(fuyard)
	_verifier(
		Discretion.avantage_de_l_attaquant(fuyard) > 0,
		"Depuis la cachette, le jet de touche a l'avantage (%d)" % Discretion.avantage_de_l_attaquant(fuyard)
	)

	Discretion.reveler(fuyard)
	_egal(Discretion.avantage_de_l_attaquant(fuyard), 0, "Découvert, l'avantage s'éteint")

	# ⭐⭐⭐ LE d100 N'A PAS DE DÉ À RELANCER : c'est son SEUIL qu'on abaisse (décision de l'auteur :
	# « plutôt −X au seuil car plus le seuil est bas plus c'est facile en d100 »). ⚠️ Le sens est
	# VÉRIFIÉ dans le code : `ReglesD100._issue_de_touche` touche quand `val >= seuil`. Le nombre se
	# LIT dans la constante, jamais recopié : c'est un réglage de l'auteur.
	var malus := GameConstants.DISCRETION_MALUS_SEUIL_D100
	_verifier(malus >= 0, "Le malus de seuil est un nombre positif à retrancher (%d)" % malus)
	_egal(Discretion.malus_de_seuil_d100(fuyard), 0, "Un coup ordinaire garde le seuil de sa capacité")
	Discretion.poser_la_cachette(fuyard)
	_egal(
		Discretion.malus_de_seuil_d100(fuyard), malus,
		"Depuis la cachette, le seuil du d100 est abaissé de %d" % malus
	)
	Discretion.reveler(fuyard)
	_egal(Discretion.malus_de_seuil_d100(fuyard), 0, "…et il remonte dès qu'on est découvert")

	# ⭐⭐ LE MÉCANISME LUI-MÊME, MESURÉ : `DiceUtils.random_roll` avec `advantage` lance DEUX dés et
	# garde le meilleur — sa moyenne monte donc franchement au-dessus de celle d'un dé simple. On
	# mesure les deux sur le même nombre de jets, et c'est la seule façon honnête de le prouver sans
	# parier sur un jet isolé.
	var jets := 400
	var avantage := Discretion.avantage_de_l_attaquant(_cache_du_test())
	var simple := 0
	var avec := 0
	for _i in range(jets):
		simple += DiceUtils.random_int(1, 20)
		avec += DiceUtils.random_roll(1, 20, 0, avantage)
	var moyenne_simple := float(simple) / float(jets)
	var moyenne_avec := float(avec) / float(jets)
	print("d20 simple : %.2f | avec avantage : %.2f (sur %d jets)" % [moyenne_simple, moyenne_avec, jets])
	_verifier(
		moyenne_avec > moyenne_simple,
		"Le dé d'un coup avantagé est PLUS HAUT en moyenne (%.2f contre %.2f)" % [moyenne_avec, moyenne_simple]
	)
	_verifier(
		moyenne_avec > 12.0,
		"…et nettement (%.2f, pour 10,5 attendus sans avantage)" % moyenne_avec
	)

	# ⭐⭐⭐ ET LE PLUS IMPORTANT : LE JET DE TOUCHE LUI-MÊME. C'est `ReglesD20.resoudre_attaque_contre`
	# qui décide du dé, et c'est donc SA moyenne qu'il faut regarder — sinon on ne prouve que la
	# possibilité, pas le branchement. Le défenseur est vivant, sans rien de spécial : ni dissimulation
	# (elle ferait rater AVANT le dé), ni armure ridicule.
	var regles := _regles()
	var defenseur := _membre("Cible", 10, 10)
	var attaquant := _membre("Voleur", 10, 16)
	var sans := _moyenne_des_jets(regles, attaquant, defenseur)
	Discretion.poser_la_cachette(attaquant)
	var avec_avantage := _moyenne_des_jets(regles, attaquant, defenseur)
	print("jet de touche sans : %.2f | depuis la cachette : %.2f" % [sans, avec_avantage])
	# ⚠️ La comparaison est franche (« + d'un point ») pour ne pas pouvoir passer par chance : deux
	# moyennes de trois cents jets séparées de moins d'un point, c'est deux fois le même dé.
	_verifier(
		avec_avantage > sans + 1.0,
		"Le JET DE TOUCHE du d20 est plus haut depuis la cachette (%.2f contre %.2f)" % [avec_avantage, sans]
	)
	Discretion.reveler(attaquant)

	_fin("Un coup part de l'ombre avec AVANTAGE")


## ==============================================================================
## 6. LE SORT À JET D'ATTAQUE (décision de l'auteur : « seulement un sort à jet d'attaque »)
## ==============================================================================

func test_le_sort_qui_frappe_double() -> void:
	_debut("Un sort à jet d'attaque double depuis l'ombre ; une boule de feu non")
	var fuyard := _membre("Ensorceleur", 10, 16)
	fuyard.attaque_sournoise = ""
	var facteur := GameConstants.DISCRETION_MULTIPLICATEUR
	var degats := 12

	var sort_a_jet := FicheCapacite.new()
	sort_a_jet.is_spell_attack = true
	var sort_de_zone := FicheCapacite.new()
	sort_de_zone.is_spell_attack = false

	_egal(
		Discretion.degats_d_un_effet(fuyard, sort_a_jet, degats), degats,
		"Un sort lancé sans être caché garde ses dégâts"
	)
	_egal(Discretion.degats_d_un_effet(fuyard, null, degats), degats, "Sans capacité, rien ne change")

	Discretion.poser_la_cachette(fuyard)
	_egal(
		Discretion.degats_d_un_effet(fuyard, sort_a_jet, degats), degats * facteur,
		"Depuis la cachette, un sort À JET D'ATTAQUE frappe double (×%d)" % facteur
	)
	# ⭐⭐⭐ LE CŒUR DE LA DÉCISION DE L'AUTEUR : une boule de feu n'a pas de jet de touche, donc elle
	# garde ses dégâts — alors que l'avantage et l'inciblabilité, eux, ne dépendent pas de ça.
	_egal(
		Discretion.degats_d_un_effet(fuyard, sort_de_zone, degats), degats,
		"Une capacité sans jet de touche (une boule de feu) garde ses dégâts"
	)
	# ⭐⭐⭐ ET L'ATTAQUE SOURNOISE S'AJOUTE PAR-DESSUS (réponse de l'auteur, 8 déc. 2026 : « la réponse est
	# dans la capacité : uniquement si is_spell_attack = true ! alors oui on ajoute l'attaque sournoise,
	# pour toutes les autres capacités non »). Le multiplicateur porte sur les dégâts du sort, la
	# sournoise vient APRÈS — et elle ne compte jamais sur ce qui n'a pas de jet de touche.
	var sournoise := 5
	fuyard.attaque_sournoise = str(sournoise)
	_egal(
		Discretion.degats_d_un_effet(fuyard, sort_a_jet, degats), degats * facteur + sournoise,
		"…et l'attaque sournoise s'ajoute PAR-DESSUS, jamais doublée"
	)
	_egal(
		Discretion.degats_d_un_effet(fuyard, sort_de_zone, degats), degats,
		"Sur une capacité sans jet de touche : ni double, ni sournoise"
	)
	fuyard.attaque_sournoise = ""
	# ⭐ Et un effet de dégâts d'ARME n'est pas concerné : son chemin a déjà doublé, le faire ici le
	# quadruplerait. C'est pour ça que l'auteur a dit « un SORT ».
	var pouvoir_d_arme := FicheCapacite.new()
	pouvoir_d_arme.is_spell_attack = false
	_egal(
		Discretion.degats_d_un_effet(fuyard, pouvoir_d_arme, degats), degats,
		"Un pouvoir d'arme (déjà doublé par son propre chemin) n'est pas doublé deux fois"
	)

	_fin("Un sort à jet d'attaque double depuis l'ombre ; une boule de feu non")


## ==============================================================================
## 7. LA BASE DE LA CLASSE (une FORMULE, pour qu'elle progresse)
## ==============================================================================

func test_l_attaque_sournoise_de_la_classe() -> void:
	_debut("L'attaque sournoise vient de la classe (une formule) et de la fiche")
	var fuyard := _membre("Voleur", 10, 16)

	# ⭐ La chaîne fiche → classe → formule ne doit RIEN casser quand la classe n'en déclare pas
	# (le cas de toute partie qui n'a pas encore réglé son .tres) : le total est alors celui de la fiche.
	fuyard.attaque_sournoise = "4"
	_egal(
		Discretion.get_attaque_sournoise(fuyard), 4,
		"Classe sans formule : le total vient de la fiche (4)"
	)
	_egal(Discretion.get_attaque_sournoise(null), 0, "Sans personnage, aucune attaque sournoise")

	fuyard.attaque_sournoise = ""
	_egal(
		Discretion.get_attaque_sournoise(fuyard), 0,
		"Ni classe ni fiche : zéro, et rien d'autre"
	)

	# ⭐ LA FORMULE SE LIT COMME LES AUTRES : `DiceUtils.get_value` évalue les dés, et le mot `niveau`
	# est remplacé avant. On le prouve sur une formule écrite ici, sans toucher à un .tres du jeu.
	fuyard.level = 7
	_verifier(
		DiceUtils.get_value("2+niveau".replace("niveau", str(fuyard.level))) == 9,
		"La formule progresse avec le niveau (2 + 7 = 9)"
	)
	_egal(
		DiceUtils.get_value("".replace("niveau", str(fuyard.level))), 0,
		"Une formule vide ne donne rien — c'est le cas de toutes les classes aujourd'hui"
	)

	_fin("L'attaque sournoise vient de la classe (une formule) et de la fiche")


## La moyenne du DÉ DE TOUCHE sur `nombre` attaques, tel que le système le jette.
func _moyenne_des_jets(regles: ReglesCombat, attaquant: FicheEntite, defenseur: FicheEntite,
		nombre: int = 300) -> float:
	var total := 0
	for _i in range(nombre):
		var coup: ResultatAttaque = regles.resoudre_attaque_contre(attaquant, defenseur)
		if coup != null and coup.valide:
			total += coup.jet
	return float(total) / float(nombre)


## Un personnage caché, prêt à servir de mesure.
func _cache_du_test() -> FicheEntite:
	var perso := _membre("Mesuré", 10, 16)
	Discretion.poser_la_cachette(perso)
	return perso
