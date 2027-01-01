extends Node

## ⭐ LE DD DES SORTS ET L'ATTAQUE DES SORTS — les deux valeurs magiques de la fiche.
##
## Ce que ces tests gardent :
##   1. « tous les jets » (EffectTarget.TOUS_JETS) : ce qu'il atteint, et ce qu'il n'atteint PAS ;
##   2. la formule du DD — la base du catalogue, la caractéristique du lanceur, ses bonus, sa
##      croissance de niveau, et la difficulté ÉCRITE qui l'emporte sur tout ;
##   3. le jet d'attaque d'un sort : la table de la classe et la caractéristique du sort, sans le
##      bonus d'une arme.
##
## ⚠️ Toutes les valeurs attendues sont MESURÉES sur des fiches construites ici : aucun test ne
## dépend d'une partie sauvegardée, et les nombres sont ceux que le moteur rend vraiment.

## La table d'attaque que la classe de ces lanceurs leur donne — mesurée : +2.
const JET_DE_BASE := 2
## La caractéristique que leurs sorts utilisent : l'Intelligence, celle d'un mage.
const CARACTERISTIQUE_DU_SORT := GameConstants.Abilities.INTELLIGENCE

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.rendre()
	print("--- %s ---" % nom_test)


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (obtenu : %s, attendu : %s)" % [message, obtenu, attendu])


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


## Un lanceur nu : sa classe lui donne la table d'attaque du jeu, et son Intelligence porte ses
## sorts. Aucun équipement, aucun objet — ce qu'on mesure est ce que le MOTEUR ajoute.
func _lanceur(intelligence: int = 16) -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Lanceur"
	perso.classe = GameConstants.Classes.GUERRIER
	perso.intelligence = intelligence
	return perso


## Un bonus venu de l'EXTÉRIEUR — un don, un objet, une bénédiction. Il entre par la mécanique des
## états, donc par get_stat_totale : c'est le chemin réel, celui qu'emprunte toute source du jeu.
func _bonus(perso: FicheEntite, cible: GameConstants.EffectTarget, valeur: int, source: String) -> void:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = cible
	effet.formule = str(valeur)
	perso.appliquer_effet_hors_combat(effet, source)


## Un effet que la cible doit ESQUIVER — « un rayon qui aveugle, sauvegarde de Vigueur ». C'est lui
## qui porte la caractéristique du DD.
func _effet_a_sauvegarde() -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.sauvegarde = GameConstants.TypeSauvegarde.VIGUEUR
	effet.stat_dd = CARACTERISTIQUE_DU_SORT
	return effet


## Un sort qui demande un jet d'attaque, comme un « Trait de feu ».
func _sort_a_jet_d_attaque() -> FicheCapacite:
	var sort := FicheCapacite.new()
	sort.nom = "Trait de feu"
	sort.is_spell_attack = true
	sort.stat_attaque = CARACTERISTIQUE_DU_SORT
	return sort


## ==============================================================================
## 1. CE QUE « TOUS LES JETS » ATTEINT — ET CE QU'IL N'ATTEINT PAS
## ==============================================================================

## ⭐⭐ « −2 à tous les jets de dés, à ses défenses et à ses calculs de DD » : c'est un modificateur
## sur ce que le personnage FAIT, jamais sur ce qu'il EST.
func test_les_cibles_de_tous_les_jets() -> void:
	_debut("« Tous les jets » : les attaques, les sorts, les compétences, les défenses, l'initiative")

	var atteintes: Array = [
		GameConstants.EffectTarget.ATTAQUE, GameConstants.EffectTarget.MAGIE,
		GameConstants.EffectTarget.AC, GameConstants.EffectTarget.DEFENSE,
		GameConstants.EffectTarget.MDF,
		GameConstants.EffectTarget.VIG, GameConstants.EffectTarget.REF,
		GameConstants.EffectTarget.VOL,
		GameConstants.EffectTarget.INITIATIVE, GameConstants.EffectTarget.DEGATS,
		GameConstants.EffectTarget.DD, GameConstants.EffectTarget.ATTAQUE_SORT,
		GameConstants.EffectTarget.CROCHETAGE, GameConstants.EffectTarget.DESAMORCAGE,
		GameConstants.EffectTarget.PERCEPTION, GameConstants.EffectTarget.ATHLETISME,
		GameConstants.EffectTarget.ACROBATIES, GameConstants.EffectTarget.DISCRETION,
		GameConstants.EffectTarget.INVESTIGATION, GameConstants.EffectTarget.CONNAISSANCES,
		GameConstants.EffectTarget.MEDECINE, GameConstants.EffectTarget.SURVIE,
		GameConstants.EffectTarget.PERSONNALITE,
	]
	for cible: GameConstants.EffectTarget in atteintes:
		_verifier(
			FicheEntite.CIBLES_DE_JET.has(cible),
			"« tous les jets » atteint la cible %d" % cible
		)

	# ⭐⭐ CE QU'IL NE DOIT PAS ATTEINDRE : ni la dissimulation ni la pénétration des sorts (ce ne
	# sont pas des gestes du personnage), ni une caractéristique, ni une réserve.
	_verifier(
		not FicheEntite.CIBLES_DE_JET.has(GameConstants.EffectTarget.DISSIMULATION),
		"…mais PAS la dissimulation : ce n'est pas un jet, c'est ce qu'on lui oppose"
	)
	_verifier(
		not FicheEntite.CIBLES_DE_JET.has(GameConstants.EffectTarget.PEN),
		"…ni la pénétration des sorts"
	)
	_verifier(
		not FicheEntite.CIBLES_DE_JET.has(GameConstants.EffectTarget.ALL_STATS),
		"…ni une caractéristique : affaiblir, c'est ALL_STATS, et c'est autre chose"
	)
	for reserve: GameConstants.EffectTarget in [
		GameConstants.EffectTarget.HP, GameConstants.EffectTarget.MP, GameConstants.EffectTarget.SP,
	]:
		_verifier(
			not FicheEntite.CIBLES_DE_JET.has(reserve),
			"…ni une réserve (%d) : vider des points de vie n'est pas gêner un geste" % reserve
		)

	_fin("« Tous les jets » atteint les gestes, jamais le corps ni les défenses qu'on lui oppose")


## Le MÊME constat, mais mesuré sur un personnage : c'est la vraie preuve.
func test_un_jet_se_gene_mais_une_defense_ne_se_gene_pas() -> void:
	_debut("Le malus d'action baisse les jets du personnage, pas ce qu'on lui oppose")

	var perso := _lanceur()
	perso.dissimulation = 20
	perso.penetration_sorts = 5
	perso.vigueur = 4

	# ⚠️⚠️ LE MALUS SE LIT AU CATALOGUE, JAMAIS RECOPIÉ (24 déc. 2026 : cet essai écrivait « −5 » partout, et le
	# palier d'Épuisé vaut maintenant 2 — voir GameConstants.FATIGUE_EFFET_SEUIL_2, que l'auteur règle). C'est le
	# MÉCANISME qu'on garde : le palier pose un malus, il tombe sur les JETS, et pas sur ce qu'on lui oppose.
	var malus := -GameConstants.FATIGUE_EFFET_SEUIL_2
	perso.ajouter_fatigue(Fatigue.SEUIL_EPUISE)

	_egal(perso.get_stat_totale("vigueur"), 4 + malus, "Une sauvegarde tombe du malus du palier")
	_egal(perso.get_stat_totale("dd"), malus, "…et le DD suit : le même malus")
	_egal(perso.get_stat_totale("attaque_sort"), malus, "…ainsi que l'attaque de ses sorts")
	_egal(
		perso.get_stat_totale("dissimulation"), 20,
		"Mais la dissimulation est ce qui lui est OPPOSÉ : elle ne bouge pas"
	)
	_egal(
		perso.get_stat_totale("penetration_sorts"), 5,
		"…pas plus que la pénétration des sorts"
	)

	_fin("Un jet se gêne, une défense ne se gêne pas")


## ==============================================================================
## 2. LA FORMULE DU DD
## ==============================================================================

func test_la_formule_du_dd() -> void:
	_debut("DD = la base du catalogue + la caractéristique du lanceur + ses bonus")

	var lanceur := _lanceur(16)
	var effet := _effet_a_sauvegarde()

	_egal(GameConstants.DD_BASE, 10, "La base de toute la magie du jeu est 10")
	_egal(
		effet.get_dd(lanceur), 13,
		"Une Intelligence de 16 (+3) donne un DD de 13 (10 + 3)"
	)
	# ⭐ LE NIVEAU D'EMPLACEMENT DE LA CAPACITÉ s'y ajoute — auteur : « si un sort/capacité a un
	# niveau de slot > 0, il faut en effet l'ajouter au DD ». C'est un réglage de la capacité, et il
	# compte même quand elle se paie en mana plutôt qu'en emplacements.
	_egal(effet.get_dd(lanceur, 3), 16, "…plus le niveau d'emplacement de la capacité (+3)")

	# Les bonus du DD appartiennent au LANCEUR, et passent par la mécanique commune : un don, un
	# objet, une bénédiction, un état — tout ce qui vise sa cible « dd ».
	_bonus(lanceur, GameConstants.EffectTarget.DD, 1, "Anneau du sage")
	_egal(effet.get_dd(lanceur), 14, "…et les bonus de son DD s'y ajoutent (+1)")

	# ⭐ Le malus d'ACTION de la fatigue vise « tous les jets », donc le DD comme le reste.
	#
	# ⚠️ ET IL REMPLACE L'ANNEAU, il ne s'y ajoute pas : sur une MÊME valeur, le jeu ne cumule jamais
	# deux états — c'est le plus fort qui compte (voir FicheEntite._gagnant_des_non_cumulables), et le plus
	# fort ici est le malus. Le DD repart donc de sa base, et NON du DD déjà renforcé.
	#
	# ⚠️⚠️ LE MALUS SE LIT AU CATALOGUE, jamais recopié (l'essai écrivait « 8 = 13 − 5 » ; le palier vaut 2
	# aujourd'hui, et il changera encore). Le DD vaut la base + l'Intelligence du lanceur — 13 = 10 + 3,
	# vérifié quelques lignes plus haut — moins le malus du palier.
	lanceur.ajouter_fatigue(Fatigue.SEUIL_EPUISE)
	_egal(
		effet.get_dd(lanceur), GameConstants.DD_BASE + 3 - GameConstants.FATIGUE_EFFET_SEUIL_2,
		"Épuisé, le même sort perd le malus du palier, qui remplace l'anneau"
	)

	_fin("Le DD suit la caractéristique du lanceur et ses bonus")


func test_la_croissance_du_dd() -> void:
	_debut("Le DD peut suivre le niveau du lanceur — ou une difficulté écrite")

	var lanceur := _lanceur(16)
	var effet := _effet_a_sauvegarde()
	lanceur.level = 9

	# ⚠️⚠️ LA CROISSANCE EST UNE FORMULE, PLUS UN ÉNUMÉRÉ (5 janv. 2027) : l'essai éprouve le MÉCANISME —
	# une formule vide ne bouge pas, une formule s'ajoute —, et l'attendu se LIT (les constantes du
	# catalogue, ou le mot « niveau » du moteur, qui n'est pas une donnée mais un mot de `Formules`).
	var base := GameConstants.DD_BASE + 3
	_egal(effet.get_dd(lanceur), base, "Par défaut (formule VIDE), le DD ne bouge pas avec le niveau")
	effet.scaling_dd = GameConstants.TERME_DEMI_NIVEAU
	_egal(
		effet.get_dd(lanceur),
		base + Formules.valeur(GameConstants.TERME_DEMI_NIVEAU, lanceur.level, false),
		"Demi-niveau : le DD gagne ce que la formule annonce au niveau %d" % lanceur.level
	)
	effet.scaling_dd = "niveau"
	_egal(
		effet.get_dd(lanceur), base + lanceur.level,
		"Niveau entier : le DD gagne le niveau du lanceur (%d)" % lanceur.level
	)

	# ⭐⭐⭐ LE BONUS DE MAÎTRISE (5e édition, ajouté le 18 déc. 2026 — demande de l'auteur : « il faut rajouter
	# l'option “proficiency bonus” … et rajouter cette option dans le calcul »). C'est LUI que la 5e ajoute au
	# DD d'un sort, et non le niveau entier.
	# ⚠️⚠️ L'ATTENDU N'EST PAS RECOPIÉ : il vient de la MÊME FORMULE que le moteur lit (la constante
	# `DD_BONUS_DE_MAITRISE`), sinon cet essai deviendrait faux le jour où l'auteur retouche la progression —
	# et c'est justement lui qui la règle entre deux essais.
	effet.scaling_dd = ""
	var sans_croissance := effet.get_dd(lanceur)
	effet.scaling_dd = GameConstants.DD_BONUS_DE_MAITRISE
	_egal(
		effet.get_dd(lanceur),
		sans_croissance + Formules.valeur(GameConstants.DD_BONUS_DE_MAITRISE, lanceur.level, false),
		"Bonus de maîtrise : le DD gagne exactement ce que la formule annonce au niveau %d" % lanceur.level
	)

	# ⚠️ ET IL SUIT LE NIVEAU : une croissance qui ne bougerait pas passerait la ligne du dessus sans rien faire.
	lanceur.level = 17
	_egal(
		effet.get_dd(lanceur),
		sans_croissance + Formules.valeur(GameConstants.DD_BONUS_DE_MAITRISE, 17, false),
		"…et il grandit avec le niveau (mesuré au niveau 17)"
	)
	lanceur.level = 9

	# ⭐⭐ UNE DIFFICULTÉ ÉCRITE NE SE CALCULE PAS : le « DC 18 » d'un compendium l'emporte sur tout,
	# croissance comprise — c'est ce qui permet de jouer un monstre tel qu'il est écrit.
	effet.dd_fixe = 18
	_egal(effet.get_dd(lanceur), 18, "Un « DC 18 » écrit sur l'effet l'emporte sur la formule")
	_egal(effet.get_dd(lanceur, 5), 18, "…y compris sur le niveau d'emplacement de la capacité")

	_fin("Le DD suit le niveau quand on le lui demande, jamais une difficulté écrite")


## ⭐⭐⭐⭐⭐ LA CARACTÉRISTIQUE ET LA CROISSANCE SUR LA FICHE (5 janv. 2027) — la demande de l'auteur :
## « les monstres importés n'ont aucun réglage de caractéristique d'incantation ni de scaling de DD : quel que
## soit leur stat et leur niveau, le DD de leurs sorts reste 10 + niveau du sort, sans évolution ».
##
## ⚠️ LA CLASSE PARLE POUR EUX DEPUIS LE MÊME JOUR : les monstres du d20 portent tous la classe `Monstre`, et
## c'est ELLE qui porte désormais la croissance (« pour les entites du d20_custom/d20_edited tu enleves la valeur
## de scalingDD et tu passe cette constante dans la classe monstre ») — un seul champ règle donc les 352 fiches,
## et une créature qui doit dire AUTRE CHOSE l'écrit sur la sienne. Les DEUX chemins sont éprouvés ici : la classe
## quand la fiche se tait, la fiche quand elle nomme.
##
## ⚠️⚠️ AUCUNE VALEUR N'EST ÉCRITE ICI : l'attendu se LIT au catalogue (`DD_BASE`, la croissance que la CLASSE
## déclare) ou se MESURE (le modificateur du monstre, la valeur d'avant réglage).
func test_la_magie_du_monstre_se_regle_sur_sa_fiche() -> void:
	_debut("Un monstre règle sa magie sur sa fiche, et à défaut c'est sa CLASSE qui parle")

	# Un monstre tel que le bestiaire le porte : aucune classe à lui, une Intelligence de 16, et un sort à
	# sauvegarde qui ne nomme NI caractéristique NI croissance — le cas de la grande majorité des effets.
	var monstre := FicheEntite.new()
	monstre.nom = "Créature"
	monstre.level = 1
	monstre.intelligence = 16
	var effet := _effet_a_sauvegarde()
	effet.stat_dd = GameConstants.Abilities.NONE
	var slot := 3

	var def_classe := monstre.get_definition_classe()
	_egal(
		monstre.get_caracteristique_incantation(),
		GameConstants.Abilities.NONE if def_classe == null else def_classe.caracteristique_incantation,
		"La caractéristique d'une fiche qui se tait est celle de sa CLASSE (lue au catalogue)"
	)
	# ⭐⭐⭐⭐⭐ LA CROISSANCE VIENT DE LA CLASSE DES MONSTRES (5 janv. 2027) : une fiche MUETTE n'est pas une
	# fiche sans croissance, c'est une fiche qui RENVOIE à la sienne. L'essai ne dit pas ce que la classe vaut —
	# il dit que c'est ELLE qui parle.
	var croissance_de_la_classe: String = "" if def_classe == null else String(def_classe.scaling_dd)
	_egal(
		monstre.get_scaling_dd(), croissance_de_la_classe,
		"…et sa croissance est celle de sa classe (« %s »)" % croissance_de_la_classe
	)

	# LE DD SANS RIEN ÉCRIRE : la base, le modificateur de la caractéristique du lanceur, le niveau du sort et
	# la croissance de sa classe — tout LU, jamais recopié.
	var caracteristique := monstre.get_caracteristique_incantation()
	var modificateur_du_lanceur := 0
	if caracteristique != GameConstants.Abilities.NONE:
		modificateur_du_lanceur = monstre.get_modificateur(FicheEntite.nom_stat_pour_ability(caracteristique))
	var sans_reglage := effet.get_dd(monstre, slot)
	_egal(
		sans_reglage,
		GameConstants.DD_BASE + modificateur_du_lanceur + slot
			+ Formules.valeur(croissance_de_la_classe, monstre.niveau_de_lanceur(), false),
		"Sans réglage sur la fiche, le DD suit la base, sa classe et le niveau du sort"
	)
	# ⭐⭐ ET LE NIVEAU COMPTE EXACTEMENT AUTANT QUE LA CLASSE LE DIT : c'est tout ce que les monstres du d20 y
	# ont gagné — un monstre de niveau 21 ne lance plus ses sorts avec la difficulté d'un niveau 1.
	var niveau_du_monstre := monstre.level
	var croissance_ici := Formules.valeur(croissance_de_la_classe, monstre.niveau_de_lanceur(), false)
	monstre.level = niveau_du_monstre + 10
	var croissance_plus_haut := Formules.valeur(croissance_de_la_classe, monstre.niveau_de_lanceur(), false)
	_egal(
		effet.get_dd(monstre, slot), sans_reglage + croissance_plus_haut - croissance_ici,
		"…et il gagne exactement ce que la croissance de sa classe donne en plus"
	)
	monstre.level = niveau_du_monstre

	# LE RÉGLAGE — écrit là où l'auteur l'écrira : sur la fiche de la créature.
	monstre.caracteristique_incantation = CARACTERISTIQUE_DU_SORT
	monstre.scaling_dd = GameConstants.DD_BONUS_DE_MAITRISE
	var modificateur := monstre.get_modificateur(
		FicheEntite.nom_stat_pour_ability(CARACTERISTIQUE_DU_SORT)
	)
	var regle := effet.get_dd(monstre, slot)
	_egal(
		regle,
		GameConstants.DD_BASE + modificateur + slot
			+ Formules.valeur(GameConstants.DD_BONUS_DE_MAITRISE, niveau_du_monstre, false),
		"Réglé, le DD part de la base, ajoute la caractéristique nommée et la maîtrise de son niveau"
	)
	_verifier(regle > sans_reglage, "Le réglage change donc vraiment le DD (%d -> %d)" % [sans_reglage, regle])

	# ⭐⭐⭐ IL SUIT LE NIVEAU — le symptôme exact de l'auteur, « sans évolution » : la différence entre les
	# deux niveaux vaut précisément ce que la formule de maîtrise annonce en plus, rien de moins.
	monstre.level = niveau_du_monstre + 10
	_egal(
		effet.get_dd(monstre, slot),
		regle + Formules.valeur(GameConstants.DD_BONUS_DE_MAITRISE, niveau_du_monstre + 10, false)
			- Formules.valeur(GameConstants.DD_BONUS_DE_MAITRISE, niveau_du_monstre, false),
		"…et il grandit avec le niveau, exactement comme la maîtrise le dit"
	)
	monstre.level = niveau_du_monstre

	# ⚠️ LE SPÉCIFIQUE L'EMPORTE SUR LE GÉNÉRAL, dans l'ordre : l'EFFET d'abord, puis la FICHE.
	# ⚠️⚠️ LA CAPACITÉ N'Y FIGURE PLUS (décision de l'auteur, 5 janv. 2027) : son `stat_attaque` dit avec
	# quoi elle TOUCHE, jamais ce qui calcule un DD. C'est la règle que ce réglage doit tenir.
	monstre.sagesse = 8
	effet.stat_dd = GameConstants.Abilities.WISDOM
	_egal(
		effet.get_dd(monstre, slot),
		GameConstants.DD_BASE + monstre.get_modificateur(FicheEntite.nom_stat_pour_ability(GameConstants.Abilities.WISDOM))
			+ slot + Formules.valeur(GameConstants.DD_BONUS_DE_MAITRISE, niveau_du_monstre, false),
		"Un effet qui nomme la sienne la garde (la fiche est ignorée)"
	)
	monstre.force = 8
	var sort := FicheCapacite.new()
	sort.nom = "Sort du monstre"
	sort.stat_attaque = GameConstants.Abilities.STRENGTH
	effet.stat_dd = GameConstants.Abilities.NONE
	_egal(
		effet.get_dd(monstre, slot, sort), regle,
		"Une capacité qui nomme sa caractéristique ne change PLUS le DD : la fiche de la créature parle"
	)
	# ⭐ Et rien ne bouge quand on ne lui passe aucune capacité : la fiche reste le général d'un monstre.
	_egal(
		effet.get_dd(monstre, slot), regle,
		"…et le DD est le même qu'on passe la capacité ou non"
	)

	_fin("Un monstre porte sa magie sur sa fiche, et sa classe parle à sa place")


func test_le_dd_du_d100() -> void:
	_debut("En d100, la difficulté vient du classeur, pas de cette formule")

	var avant := GameState.systeme_de_regles
	var lanceur := _lanceur(16)
	var effet := _effet_a_sauvegarde()
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100

	_egal(
		effet.get_dd(lanceur), ReglesD100.SEUIL_SAUVEGARDE_DEFAUT,
		"Sans difficulté écrite, le d100 garde son seuil (%d)" % ReglesD100.SEUIL_SAUVEGARDE_DEFAUT
	)
	effet.dd_fixe = 42
	_egal(effet.get_dd(lanceur), 42, "…et une difficulté écrite passe toujours")

	GameState.systeme_de_regles = avant
	_fin("Le d100 garde son propre seuil, et lit ses difficultés écrites")


## ==============================================================================
## 3. LE JET D'ATTAQUE D'UN SORT
## ==============================================================================

func test_le_jet_d_attaque_d_un_sort() -> void:
	_debut("L'attaque d'un sort, c'est celle d'une arme — avec SA caractéristique")

	var lanceur := _lanceur(16)
	var sort := _sort_a_jet_d_attaque()

	_egal(
		lanceur.get_base_d_attaque(), JET_DE_BASE,
		"La table de la classe donne +2 à ce lanceur"
	)
	_egal(
		sort.get_attaque_de_sort(lanceur), 5,
		"Le sort touche donc à +5 : la table (+2) et l'Intelligence (+3)"
	)

	# Ce qui ne vaut QUE pour la magie s'y ajoute.
	_bonus(lanceur, GameConstants.EffectTarget.ATTAQUE_SORT, 1, "Baguette du feu")
	_egal(sort.get_attaque_de_sort(lanceur), 6, "…plus ce qui ne vaut que pour les sorts (+1)")

	# ⭐⭐ ET CE QUI N'EST PAS MAGIQUE N'Y ENTRE PAS : l'épée qu'il tient dans la main.
	var arme_avant := lanceur.get_bonus_attaque_arme()
	_bonus(lanceur, GameConstants.EffectTarget.ATTAQUE, 2, "Épée +2")
	_egal(
		lanceur.get_bonus_attaque_arme(), arme_avant + 2,
		"Le « +2 » de l'épée sert bien l'attaque d'arme"
	)
	_egal(
		sort.get_attaque_de_sort(lanceur), 6,
		"…mais il n'aide pas le sort, qui reste à +6"
	)

	_fin("Un sort touche comme une arme, sans emprunter la sienne")


## ⭐⭐⭐ LE JOURNAL D'UN SORT AFFICHE LE BONUS DU SORT, PAS CELUI DE L'ARME : un mage qui a +1 à l'épée
## et +5 à ses sorts voyait « Attaque +1 » dans le journal d'un Trait de feu, alors que le dé avait bien
## utilisé +5. `texte_attaque` lit désormais la capacité quand elle lui est passée.
func test_le_journal_d_un_sort_montre_l_attaque_du_sort() -> void:
	_debut("Le journal d'un sort montre le bonus du sort, pas celui de l'arme")

	var lanceur := _lanceur(16)
	var sort := _sort_a_jet_d_attaque()
	# Une arme volontairement très éloignée du sort, pour que la confusion saute aux yeux.
	_bonus(lanceur, GameConstants.EffectTarget.ATTAQUE, 7, "Arme d'essai")
	var regles := ReglesD20.new()
	var texte_arme := regles.texte_attaque(lanceur)
	var texte_sort := regles.texte_attaque(lanceur, sort)
	_egal(
		texte_sort, GameConstants.formater_modificateur(sort.get_attaque_de_sort(lanceur)),
		"Sans capacité, le journal d'un sort montrait le bonus de l'arme ; avec elle, il montre celui du sort"
	)
	_verifier(texte_sort != texte_arme, "L'essai distingue bien le bonus du sort de celui de l'arme")

	var coup := ResultatAttaque.new()
	coup.valide = true
	coup.jet = 9
	coup.attaque = coup.jet + sort.get_attaque_de_sort(lanceur)
	coup.defense = 12
	coup.issue = ResultatAttaque.Issue.TOUCHE
	var bloc := JournalDeCombat.detail_du_coup_de_pouvoir(coup, "", texte_sort)
	_verifier(bloc.contains(texte_sort), "La parenthèse du journal porte le bonus du sort : « %s »" % bloc)

	_fin("Le journal d'un sort montre le bonus du sort, pas celui de l'arme")

func test_un_mage_epuise_rate_ses_sorts() -> void:
	_debut("La fatigue gêne les sorts comme les coups d'épée")

	var lanceur := _lanceur(16)
	var sort := _sort_a_jet_d_attaque()
	_egal(sort.get_attaque_de_sort(lanceur), 5, "Bien reposé, le sort touche à +5")

	lanceur.ajouter_fatigue(Fatigue.SEUIL_EPUISE)
	# ⚠️⚠️ LE MALUS SE LIT AU CATALOGUE, jamais recopié : cet essai écrivait « 5 − 5 = 0 », et le palier
	# d'Épuisé vaut 2 aujourd'hui. Le « 5 » d'avant est celui que l'essai vient de vérifier, le malus vient du
	# réglage de l'auteur (GameConstants.FATIGUE_EFFET_SEUIL_2).
	_egal(
		sort.get_attaque_de_sort(lanceur), 5 - GameConstants.FATIGUE_EFFET_SEUIL_2,
		"Épuisé, il perd le malus du palier — et ce malus ne compte qu'UNE fois"
	)

	_fin("Un mage épuisé rate ses sorts comme ses coups")


## ⭐⭐ UNE BAGUETTE AIDE LES SORTS ET RIEN D'AUTRE : c'est exactement ce que le champ
## `spell_attack_bonus` d'un objet permet d'écrire (auteur : « une baguette +1 peut donner un bonus à
## cette attaque sans donner un bonus à une attaque normale »).
func test_une_baguette_n_aide_que_les_sorts() -> void:
	_debut("Une baguette +1 aide les sorts, et laisse l'épée telle quelle")

	var lanceur := _lanceur(16)
	var sort := _sort_a_jet_d_attaque()
	var attaque_avant := lanceur.get_stat_totale("attaque")

	var baguette := FicheItem.new()
	baguette.nom = "Baguette du feu"
	baguette.spell_attack_bonus = 1
	lanceur.equipement[GameConstants.SlotType.MAIN_D] = baguette

	_egal(
		sort.get_attaque_de_sort(lanceur), 6,
		"Le sort touche à +6 : la table (+2), l'Intelligence (+3) et la baguette (+1)"
	)
	_egal(
		lanceur.get_stat_totale("attaque"), attaque_avant,
		"…et l'attaque ordinaire ne bouge pas d'un point"
	)
	_verifier(
		baguette.get_bonus_texte().contains("Att. sorts"),
		"L'objet l'annonce lui-même : %s" % baguette.get_bonus_texte()
	)

	# ⭐ L'INVERSE AUSSI : l'épée magique renforce l'attaque ordinaire sans aider le sort.
	var epee := FicheItem.new()
	epee.nom = "Épée +1"
	epee.bonus_attaque = 1
	lanceur.equipement[GameConstants.SlotType.MAIN_G] = epee
	_egal(lanceur.get_stat_totale("attaque"), attaque_avant + 1, "L'épée renforce l'attaque ordinaire")
	_egal(sort.get_attaque_de_sort(lanceur), 6, "…et le sort reste à +6")

	_fin("Chaque bonus a son domaine : la baguette les sorts, l'épée les coups")


## ⭐⭐ LA CLASSE DONNE LA CARACTÉRISTIQUE, ET LE SPÉCIFIQUE L'EMPORTE. C'est la règle de l'auteur :
## « un magicien utilise l'Intelligence » — sa classe le dit une fois pour toutes, et ses sorts n'ont
## pas à le répéter. Une capacité conférée par une race ou par un objet peut déclarer la sienne, mais
## **pour son ATTAQUE seulement** (5 janv. 2027) ; le DD, lui, suit l'effet puis la fiche.
func test_la_classe_donne_la_caracteristique() -> void:
	_debut("La classe donne la caractéristique, l'effet la remplace et la capacité ne dit que l'attaque")

	var mage := _lanceur(16)
	# ⚠️ C'est la définition que LA FICHE lit qu'il faut prêter, pas celle du catalogue
	# (`DefinitionsPersonnage.get_classe`) : ce sont deux instances différentes, et modifier l'une ne
	# change rien à l'autre — mesuré.
	var def_classe := mage.get_definition_classe()
	var incantation_avant: GameConstants.Abilities = def_classe.caracteristique_incantation
	var scaling_avant: String = def_classe.scaling_dd

	# 1. LE GÉNÉRAL : la classe déclare l'Intelligence, le sort et l'effet ne disent rien.
	def_classe.caracteristique_incantation = GameConstants.Abilities.INTELLIGENCE
	var sort := FicheCapacite.new()
	sort.nom = "Missile magique"
	var effet := _effet_a_sauvegarde()
	effet.stat_dd = GameConstants.Abilities.NONE
	var attaque := sort.get_attaque_de_sort(mage)
	var dd := effet.get_dd(mage)
	var dd_avec_slot := effet.get_dd(mage, 2, sort)

	# 2. La CROISSANCE de la classe, elle aussi générale.
	def_classe.scaling_dd = GameConstants.TERME_DEMI_NIVEAU
	mage.level = 9
	var dd_qui_monte := effet.get_dd(mage)

	# La classe est rendue telle qu'on l'a trouvée AVANT d'affirmer quoi que ce soit : un test ne
	# laisse pas de trace dans le catalogue.
	def_classe.caracteristique_incantation = incantation_avant
	def_classe.scaling_dd = scaling_avant

	_egal(attaque, 5, "Sans rien écrire : le TERME D'ÉDITION de la classe (+2 au niveau 1) et son Intelligence (+3)")
	_egal(dd, GameConstants.DD_BASE + 3, "Le DD suit la même règle : 10 + 3")
	_egal(dd_avec_slot, GameConstants.DD_BASE + 3 + 2, "…plus le niveau d'emplacement de la capacité (2)")
	_egal(
		dd_qui_monte, dd + Formules.valeur(GameConstants.TERME_DEMI_NIVEAU, 9, false),
		"La croissance de la CLASSE : la formule qu'elle déclare, au niveau 9"
	)

	# 3. LE SPÉCIFIQUE DE L'ATTAQUE : une capacité qui impose la Constitution — une attaque naturelle,
	# un pouvoir de race. ⚠️ On redescend au niveau 1 : le terme de l'ÉDITION s'ajoute à la base d'attaque
	# et monte avec le niveau (mesuré : +4 au niveau 9), et l'attaque magique le suit comme celle d'une arme.
	mage.level = 1
	var souffle := FicheCapacite.new()
	souffle.nom = "Souffle"
	souffle.stat_attaque = GameConstants.Abilities.CONSTITUTION
	mage.constitution = 18
	_egal(
		souffle.get_attaque_de_sort(mage), 6,
		"Une capacité qui déclare la sienne l'emporte (Constitution 18 → +4)"
	)
	# ⚠️⚠️ MAIS ELLE NE VAUT QUE POUR L'ATTAQUE (5 janv. 2027) : le DD ne la lit plus — sa chaîne est
	# `stat_dd`, puis la fiche, puis la classe. On l'affirme SANS figer de valeur : c'est le même DD qu'on
	# lui passe la capacité ou non, ce qui est exactement la règle.
	_egal(
		effet.get_dd(mage, 0, souffle), effet.get_dd(mage, 0),
		"…et elle ne dit rien du DD, qui suit l'effet puis la fiche"
	)

	# 4. Et l'EFFET passe avant tout : c'est le niveau le plus spécifique.
	var sur_mesure := _effet_a_sauvegarde()
	sur_mesure.stat_dd = GameConstants.Abilities.WISDOM
	mage.sagesse = 20
	_egal(
		sur_mesure.get_dd(mage, 0, souffle), 15,
		"Un effet qui déclare la sienne passe avant sa capacité (Sagesse 20 → +5)"
	)

	_fin("La classe donne le général, l'effet passe avant tout et la capacité ne dit que l'attaque")


## ⭐ L'EN-TÊTE de l'onglet « Sorts & Pouvoirs » : ce qui est COMMUN à tous les sorts du personnage —
## son attaque magique et la difficulté qu'il impose, le niveau du sort n'y étant pas compris.
func test_l_entete_de_l_onglet_des_sorts() -> void:
	_debut("L'onglet des sorts annonce l'attaque magique et le DD, tout en haut")

	var perso := _lanceur(16)
	var sort := _sort_a_jet_d_attaque()
	perso.grimoire_sorts.append(sort)

	var fiche := (
		load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene
	).instantiate() as PopupFichePerso
	add_child(fiche)
	fiche.ouvrir(perso)
	var texte := fiche._texte_onglet_sorts()
	remove_child(fiche)
	fiche.free()

	_verifier(texte.contains("Attaque magique"), "L'attaque magique est annoncée :\n%s" % texte)
	_verifier(texte.contains("DD ="), "…ainsi que le DD de base")
	_verifier(texte.contains("niveau du sort"), "…et le fait que le niveau du sort s'y ajoute")
	_verifier(
		texte.find("Attaque magique") < texte.find(sort.nom),
		"Et la ligne est AVANT la liste des sorts"
	)

	_fin("L'en-tête du lanceur est en tête de son onglet")


## ⭐⭐ LA DESCRIPTION D'UN SORT, AU SURVOL DE SON NOM. Godot l'affiche en info-bulle par la balise
## `[hint=…]` du RichTextLabel : le nom reste écrit tel quel (et souligné, c'est ce qui annonce qu'il
## y a quelque chose à lire).
##
## ⚠️ Cette description n'est PAS du texte neutre : elle vit dans un ATTRIBUT de balise, où un
## crochet casserait la ligne de l'onglet, et où un nombre IMPAIR de guillemets (droits ou apostrophes,
## Godot accepte les deux) empêcherait la balise de se fermer — le nom du sort disparaîtrait alors de la
## fiche (bug du 9 déc. 2026, voir la note de `_nom_avec_sa_description`). Le test en pose donc exprès,
## dans le nom comme dans la description — c'est le cas qu'on ne verra jamais venir.
func test_le_nom_d_un_sort_porte_sa_description() -> void:
	_debut("Le nom d'un sort porte sa description en info-bulle")

	var perso := _lanceur(16)
	var bavard := _sort_a_jet_d_attaque()
	bavard.nom = "Épée [magique]"
	bavard.description = "Une lame de \"force\" pure.\nElle frappe [1d6] et rien d'autre."
	perso.grimoire_sorts.append(bavard)
	var muet := _sort_a_jet_d_attaque()
	muet.nom = "Sort muet"
	muet.description = ""
	perso.grimoire_sorts.append(muet)

	var fiche := (
		load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene
	).instantiate() as PopupFichePerso
	add_child(fiche)
	fiche.ouvrir(perso)
	var texte := fiche._texte_onglet_sorts()
	remove_child(fiche)
	fiche.free()

	_verifier(texte.contains("[hint="), "Le nom du sort porte la balise d'info-bulle :\n%s" % texte)
	_verifier(
		texte.contains("Une lame de 'force' pure.")
		and texte.contains("Elle frappe (1d6) et rien d'autre."),
		"…avec sa description, ses caractères gênants réécrits — et ses paragraphes gardés"
	)
	_verifier(not texte.contains("[1d6]"), "Aucun crochet ne subsiste : il fermerait la balise")
	# ⭐⭐⭐ LA VALEUR EST ENTRE GUILLEMETS, et c'est ce qui la rend insensible aux apostrophes : Godot accepte
	# de QUOTER l'attribut d'une balise, et une valeur non quotée qui porte un nombre impair de guillemets
	# n'a plus de fermeture (le nom du sort disparaît alors de la fiche — bug du 9 déc. 2026).
	_verifier(
		texte.contains("[hint=\""),
		"…et la valeur de la bulle est QUOTÉE, donc insensible aux apostrophes de la description"
	)
	_verifier(
		not texte.contains("\"force\""),
		"…les guillemets de la description, eux, sont réécrits : ils fermeraient la valeur quotée"
	)
	_verifier(
		texte.contains("Épée [lb]magique[rb][/hint]"),
		"La bulle entoure le NOM seul (elle se referme avant le coût), et un crochet du nom s'écrit en clair ([lb])"
	)
	_verifier(texte.contains("Sort muet"), "Un sort sans description s'écrit comme avant")
	_verifier(
		not texte.contains("[hint=]") and not texte.contains("[/hint]Sort muet"),
		"…sans balise vide autour de lui"
	)

	_fin("La description suit le nom, quoi qu'elle contienne")


## ⭐⭐ UNE BULLE QUI SORT DE L'ÉCRAN. Godot ne coupe PAS le texte d'une bulle : une description d'UNE
## SEULE longue phrase — « A creature you touch regains a number of hit points equal to 1d8 + your
## spellcasting ability modifier… », ce que portent les sorts importés du compendium — s'étalait d'un
## bout à l'autre et passait par-dessus le bord droit (signalé par l'auteur, capture à l'appui).
##
## Elle se plie donc aux MOTS, à la largeur réglée dans GameConstants : c'est la fiche qui coupe.
func test_une_longue_description_se_plie_a_la_largeur_de_la_bulle() -> void:
	_debut("Une longue description se plie au lieu de sortir de l'écran")

	var fiche := (
		load("res://Scenes/Hub/popup_fiche_perso.tscn") as PackedScene
	).instantiate() as PopupFichePerso
	add_child(fiche)

	var longue := (
		"A creature you touch regains a number of hit points equal to 1d8 + your spellcasting "
		+ "ability modifier. This spell has no effect on undead or constructs of any kind, and the "
		+ "caster may end it early if they so choose."
	)
	var pliee := fiche._texte_pour_une_bulle(longue)
	# ⚠️ Un mot PLUS LONG que la largeur reste entier : mieux vaut une ligne qui dépasse qu'un mot
	# coupé en deux (et c'est aussi ce qui empêche la découpe de boucler).
	var mot_long := fiche._texte_pour_une_bulle("Antidisestablishmentarianism")
	remove_child(fiche)
	fiche.free()

	var lignes := pliee.split("\n")
	_verifier(lignes.size() > 1, "La phrase est pliée sur plusieurs lignes :\n%s" % pliee)
	for ligne in lignes:
		_verifier(
			ligne.length() <= GameConstants.LARGEUR_INFO_BULLE,
			"Aucune ligne plus large que la bulle (%d) : « %s »" % [ligne.length(), ligne]
		)
	# ⭐ PLIER N'EST PAS TRONQUER : on coupe aux espaces, aucun mot ne doit manquer.
	_egal(" ".join(lignes), longue, "Tous les mots sont là, dans l'ordre")

	# ⚠️ Un mot PLUS LONG que la largeur reste entier : mieux vaut une ligne qui dépasse qu'un mot
	# coupé en deux (et c'est aussi ce qui empêche la découpe de boucler).
	_egal(
		mot_long,
		"Antidisestablishmentarianism",
		"Un mot plus long que la bulle n'est jamais coupé en deux"
	)

	_fin("Une bulle longue se plie aux mots, sans rien perdre")


## ⭐ LE POINT DE PASSAGE DES RÈGLES : c'est `resoudre_touche_de_capacite` que le combat appelle
## pour une capacité, et c'est là que le drapeau décide. Un sort qui n'annonce aucun jet d'attaque
## n'en lance aucun ; un sort qui en demande un lance le MÊME dé qu'une arme.
func test_le_sort_fait_ou_non_un_jet_de_touche() -> void:
	_debut("Un sort à jet d'attaque lance un dé, un sort qui n'en demande pas n'en lance aucun")

	var regles := ReglesD20.new()
	var lanceur := _lanceur(16)
	var cible := FicheEntite.new()
	cible.nom = "Gobelin"
	cible.pv_max = 50
	cible.pv_actuels = 50

	var sans_jet := FicheCapacite.new()
	sans_jet.nom = "Boule de feu"
	sans_jet.no_attack = true
	var boule := regles.resoudre_touche_de_capacite(lanceur, cible, sans_jet)
	_egal(boule.jet, 0, "Une capacité qui n'attaque pas ne lance aucun dé")
	_egal(boule.issue, ResultatAttaque.Issue.TOUCHE, "…elle atteint simplement sa cible")

	var sort := _sort_a_jet_d_attaque()
	var coup := regles.resoudre_touche_de_capacite(lanceur, cible, sort)
	_verifier(coup.valide, "Le sort à jet d'attaque se résout")
	_verifier(coup.jet >= 1 and coup.jet <= 20, "…en lançant un dé de touche (%d)" % coup.jet)
	_egal(
		coup.attaque, coup.jet + 5,
		"…et le total vaut le dé plus les +5 DU SORT, pas ceux d'une arme"
	)
	_egal(
		coup.defense, cible.get_stat_totale("classe_armure"),
		"…contre la défense que la capacité vise"
	)
	# ⚠️ Le résultat d'un sort ne porte AUCUN dégât : les siens viennent de ses effets, jamais de
	# l'arme de celui qui le lance (sinon le journal annoncerait un coup qui n'a pas eu lieu).
	_egal(coup.degats, 0, "Le résultat d'un sort ne porte pas les dégâts de l'arme du lanceur")

	_fin("Le drapeau décide, et le dé est celui de la capacité")


## ⭐⭐⭐ UNE ATTAQUE DE BASE DIT AVEC QUOI ELLE TOUCHE (décision de l'auteur, 5 janv. 2027) : c'est la porte
## `FicheCapacite.stat_attaque`, que `ReglesD20._bonus_de_touche` lit MÊME SANS le drapeau `is_spell_attack`.
## Sans elle, toute attaque de monstre retombait sur la Force — aucune fiche de monstre n'équipe d'arme.
##
## ⚠️⚠️ L'ESSAI NE FIGE AUCUNE VALEUR DE DONNÉE : il compare le bonus que le dé utilise à celui que la fiche
## publie elle-même (`get_attaque_magique`), et il exige que l'INFO-BULLE annonce exactement le même chiffre —
## deux écritures de la même règle qui doivent dire la même chose (elles ont divergé, le 5 janvier 2027).
func test_une_attaque_de_base_touche_avec_la_caracteristique_qu_elle_declare() -> void:
	_debut("Une attaque de base se joue sur la caractéristique qu'elle déclare")

	var regles := ReglesD20.new()
	var monstre := FicheEntite.new()
	monstre.nom = "Gobelin d'essai"
	monstre.level = 5
	monstre.force = 20
	monstre.dexterite = 8
	var attaque := FicheCapacite.new()
	attaque.nom = "Cimeterre"
	attaque.basic_attack = true
	monstre.capacites_innées = [attaque]
	_verifier(monstre.est_attaque_de_base(attaque), "La capacité compte comme attaque de base de cette fiche")

	var cible := FicheEntite.new()
	cible.nom = "Cible d'essai"
	cible.pv_max = 50
	cible.pv_actuels = 50

	# 1. Sans rien déclarer, c'est la FORCE qui parle : le défaut du moteur, faute d'arme équipée.
	var sans_declaration := regles.resoudre_touche_de_capacite(monstre, cible, attaque)
	_verifier(sans_declaration.valide, "L'attaque se résout sans caractéristique déclarée")
	_egal(
		sans_declaration.attaque - sans_declaration.jet, regles.bonus_attaque(monstre, false),
		"…et elle se joue alors sur la Force, comme n'importe quelle arme"
	)

	# 2. ⭐ Avec la Dextérité déclarée, le dé suit la CARACTÉRISTIQUE DÉCLARÉE.
	attaque.stat_attaque = GameConstants.Abilities.DEXTERITY
	var avec_declaration := regles.resoudre_touche_de_capacite(monstre, cible, attaque)
	var attendu: int = monstre.get_attaque_magique(GameConstants.Abilities.DEXTERITY)
	_egal(
		avec_declaration.attaque - avec_declaration.jet, attendu,
		"Une attaque qui déclare sa caractéristique touche avec elle"
	)
	_verifier(
		avec_declaration.attaque - avec_declaration.jet != sans_declaration.attaque - sans_declaration.jet,
		"…et le toucher change bel et bien (la Force et la Dextérité ne disent pas la même chose)"
	)

	# 3. ⚠️ L'info-bulle annonce LE MÊME chiffre que le dé : c'est la même règle, écrite deux fois.
	_egal(
		DescriptionAdversaire._bonus_de_touche(monstre, attaque), GameConstants.formater_modificateur(attendu),
		"L'info-bulle annonce exactement le chiffre que le dé juge"
	)

	_fin("Une attaque de base touche avec la caractéristique qu'elle déclare, et l'aperçu le dit")


## ⭐ `FicheCapacite.utilise_l_arme` : une capacité qui frappe AVEC l'arme en main suit le chemin de l'arme
## (`ReglesD20._bonus_de_touche` → `FicheEntite.get_bonus_attaque_arme`, maîtrise comprise) même si elle porte
## `is_spell_attack`, et elle demande un jet de touche (`genre_de_pouvoir`).
func test_une_capacite_qui_utilise_l_arme_suit_le_chemin_de_l_arme() -> void:
	_debut("Une capacité qui utilise l'arme suit le chemin de l'arme, même marquée sort")

	var regles := ReglesD20.new()
	var lanceur := _lanceur(8)
	lanceur.force = 18
	var epee := FicheItem.new()
	epee.id = "epee_de_l_essai"
	epee.nom = "Épée de l'essai"
	epee.type = GameConstants.TypeItem.ARME
	epee.emplacement = GameConstants.SlotType.MAIN_D
	epee.effet_ability = GameConstants.Abilities.STRENGTH
	lanceur.inventaire.append(epee)
	_verifier(lanceur.equiper_item(epee).get("succes", false), "L'épée s'équipe sur le lanceur")

	var cible := FicheEntite.new()
	cible.nom = "Cible d'essai"
	cible.pv_max = 50
	cible.pv_actuels = 50

	var sort := _sort_a_jet_d_attaque()
	var bonus_de_l_arme := regles.bonus_de_touche_contre(lanceur, cible, false, null)
	var bonus_du_sort := regles.bonus_de_touche_contre(lanceur, cible, false, sort)
	_verifier(bonus_de_l_arme != bonus_du_sort,
		"Témoin : l'arme et le sort ne donnent pas le même bonus sur ce lanceur")

	sort.utilise_l_arme = true
	_egal(regles.bonus_de_touche_contre(lanceur, cible, false, sort), bonus_de_l_arme,
		"Avec utilise_l_arme, le toucher est celui de l'ARME")
	_egal(regles.genre_de_pouvoir(lanceur, sort, cible), GameConstants.GenreDePouvoir.JET_DE_TOUCHE,
		"…et la capacité demande bien un jet de touche")
	var touche := regles.resoudre_touche_de_capacite(lanceur, cible, sort)
	_verifier(touche.valide and touche.jet >= 1, "Le dé de touche part")
	_egal(touche.attaque, touche.jet + bonus_de_l_arme, "…et son total est celui de l'arme")
	_egal(
		DescriptionAdversaire._bonus_de_touche(lanceur, sort),
		GameConstants.formater_modificateur(bonus_de_l_arme),
		"L'aperçu annonce exactement le chiffre que le dé juge"
	)

	_fin("Une capacité qui utilise l'arme suit le chemin de l'arme, même marquée sort")
