extends Node
## L'IMPORT DES MONSTRES DE D&D 5e VERS LE SYSTÈME d20.
##
## Le compendium (`Docs/XML/DD5_Monster.xml`) est lu par `Outils/monstres_5e_vers_tres.gd`, qui écrit
## un `FicheEntite` par monstre dans `res://Resources/Monsters/d20_custom/`. Ce test surveille les
## deux moitiés :
##
##  • les CONVERSIONS, sur des extraits du compendium écrits ici — c'est là que vivent les pièges
##    (un bonus d'attaque vide, un malus de dégâts, un nombre écrit en toutes lettres, un type de
##    dégâts sans équivalent), et un test qui n'interroge que le disque ne les verrait jamais ;
##  • les FICHES ÉCRITES, sur trois monstres dont les valeurs ont été RELEVÉES une à une — le singe,
##    l'aarakocra et le dracolich bleu adulte — puis sur tout le manifeste, pour que rien d'absurde
##    ne puisse s'écrire en masse.
##
## ⚠️ Le test ne fait qu'écrire dans le dossier de sortie l'import relancé ailleurs : il LIT les
## ressources, il ne les fabrique pas.

var echecs: Array[String] = []

const OUTIL := preload("res://Outils/monstres_5e_vers_tres.gd")
## ⭐⭐⭐⭐⭐ LE DD D'UN EFFET SE CALCULE DEPUIS LE 5 JANV. 2027, IL NE S'ÉCRIT PLUS.
##
## L'import posait un `dd_fixe` (« DC 11 » du compendium) ; la passe d'incantation des monstres
## (`Outils/incantation_des_monstres_d20.gd`) l'a remplacé par la caractéristique dont le modificateur
## reproduit ce DD, avec `scaling_dd = BONUS_DE_MAITRISE`. Le DD rendu vaut donc
## **`DD_BASE` + le modificateur de cette caractéristique + la maîtrise du niveau**, et il ne diffère du
## compendium que par la base du jeu : 10 ici, 8 en 5e.
##
## ⚠️⚠️ C'EST LA VALEUR DU COMPENDIUM QU'ON GARDE (11, 14, 20), PAS UN NOMBRE CALCULÉ À SA PLACE : les
## essais ci-dessous écrivent donc `DD du compendium + ECART_DE_LA_BASE`, et c'est la CONSTANTE du jeu
## qui donne l'écart — le jour où l'auteur change sa base, ces lignes restent justes.
const ECART_DE_LA_BASE := GameConstants.DD_BASE - 8


## Le DD qu'un effet DOIT rendre, calculé avec les constantes du jeu — jamais un nombre écrit ici.
func _dd_attendu(lanceur: FicheEntite, capacite: FicheCapacite, effet: EffetCapacite) -> int:
	return GameConstants.DD_BASE \
			+ lanceur.get_modificateur(FicheEntite.nom_stat_pour_ability(effet.stat_dd)) \
			+ int(Formules.valeur(GameConstants.DD_BONUS_DE_MAITRISE, lanceur.level, false)) \
			+ capacite.niveau_slot
## ⚠️⚠️ L'AUTEUR DÉPLACE SES FICHES, ET C'EST VOULU : l'import écrit dans `d20_custom`, puis toute
## fiche retouchée à la main (un sprite câblé, par exemple) part dans `d20_edited` pour survivre à un
## ré-import. Les fiches relevées ci-dessous sont donc cherchées dans LES DEUX dossiers — n'en lire
## qu'un ferait dire à ce test que l'import n'a rien écrit.
const DOSSIERS: Array[String] = [
	"res://Resources/Monsters/d20_custom",
	"res://Resources/Monsters/d20_edited",
]
const MANIFESTE := "res://Docs/XML/monstres_5e_importes.txt"
## ⚠️ Deux états sont LÉGITIMES dans le compendium et ne doivent pas faire échouer l'import. Ils sont
## nommés ici, un par un, pour que toute AUTRE fiche sans XP ou sans capacité échoue bien : c'est
## tout l'intérêt de la liste.
const SANS_XP := ["avatar_of_death"]
const SANS_CAPACITE := ["giant_fly", "xvart_speaker"]


func test_le_niveau_et_l_xp_du_cr() -> void:
	_debut("Le facteur de puissance donne le niveau et l'XP")
	# Le CR EST le niveau, au moins 1 : les créatures d'un demi-pas sont des niveaux 1.
	_egal(OUTIL._niveau_du_cr("0"), 1, "Un CR de 0 est un niveau 1")
	_egal(OUTIL._niveau_du_cr("1/8"), 1, "Un CR de 1/8 est un niveau 1")
	_egal(OUTIL._niveau_du_cr("1/2"), 1, "Un CR de 1/2 est un niveau 1")
	_egal(OUTIL._niveau_du_cr("1"), 1, "Un CR de 1 est un niveau 1")
	_egal(OUTIL._niveau_du_cr("3"), 3, "Un CR de 3 est un niveau 3")
	_egal(OUTIL._niveau_du_cr("21"), 21, "Un CR de 21 est un niveau 21")
	_egal(OUTIL._niveau_du_cr("30"), 30, "Un CR de 30 est un niveau 30")

	# La table d'XP par CR de 5e, aux deux extrémités et au milieu.
	_egal(OUTIL._xp_du_cr("0"), 10, "CR 0 : 10 XP")
	_egal(OUTIL._xp_du_cr("1/8"), 25, "CR 1/8 : 25 XP")
	_egal(OUTIL._xp_du_cr("1/4"), 50, "CR 1/4 : 50 XP")
	_egal(OUTIL._xp_du_cr("1"), 200, "CR 1 : 200 XP")
	_egal(OUTIL._xp_du_cr("17"), 18000, "CR 17 : 18 000 XP")
	_egal(OUTIL._xp_du_cr("30"), 155000, "CR 30 : 155 000 XP")

	_fin("Le facteur de puissance donne le niveau et l'XP")


func test_les_modificateurs_du_d20() -> void:
	_debut("Le modificateur d'une caractéristique suit « (valeur − 10) / 2 »")
	_egal(OUTIL._modificateur(10), 0, "10 ne donne rien")
	_egal(OUTIL._modificateur(8), -1, "8 donne −1")
	_egal(OUTIL._modificateur(16), 3, "16 donne +3")
	_egal(OUTIL._modificateur(25), 7, "25 donne +7")
	_egal(OUTIL._modificateur(7), -2, "7 donne −2")
	_egal(OUTIL._modificateur(1), -5, "1 donne −5 (arrondi vers le bas : −4,5)")
	_fin("Le modificateur d'une caractéritique suit « (valeur − 10) / 2 »")


func test_les_pieges_du_compendium() -> void:
	_debut("Les écritures tordues du compendium sont lues, pas devinées")
	# Une attaque peut n'avoir AUCUN bonus (« Dive Attack||1d6 »).
	var bloc := "<action><name>Dive Attack</name><text>Melee Weapon Attack: 1d6 slashing damage.</text><attack>Dive Attack||1d6</attack></action>"
	var attaques: Array = OUTIL._tous_les_champs(bloc, "attack")
	_egal(attaques.size(), 1, "L'attaque est trouvée")
	_egal(str(attaques[0]), "Dive Attack||1d6", "Le bonus vide est conservé tel quel")
	_egal(OUTIL._entier(str(attaques[0]).split("|")[1]), 0, "Un bonus vide vaut 0")
	_egal(OUTIL._entier(str(attaques[0]).split("|")[2]), 1, "Les dégâts « 1d6 » se lisent")

	# Un malus de dégâts existe (« 1d6-1 ») et n'est PAS pris pour une lecture ratée.
	var avis: PackedStringArray = []
	var bilans := {}
	_egal(OUTIL._degats_propres("1d6-1", "", avis, bilans), "1d6-1", "Un malus de dégâts est gardé")
	_egal(OUTIL._degats_propres("1d8+3", "", avis, bilans), "1d8+3", "Un bonus de dégâts est gardé")
	# Ce qui SUIT les dés est retiré et recensé, jamais laissé dans la formule.
	_egal(
		OUTIL._degats_propres("1d8+3 plus 1d6 fire", "", avis, bilans), "1d8+3",
		"Ce qui suit les dés est coupé"
	)
	_egal(bilans.size(), 1, "…et c'est recensé pour le rapport")

	# ⚠️ Le compendium a huit attaques au champ de dégâts VIDE ou mal écrit (« Web|5| », « |5| »,
	# « Spear|3|ld6+l » — un « l » pour un « 1 »). Les dés sont alors dans le TEXTE de l'action.
	_egal(
		OUTIL._degats_propres("", "Hit: 21 (3d8+8) bludgeoning damage.", avis, bilans), "3d8+8",
		"Un champ vide se relit dans le texte"
	)
	_egal(
		OUTIL._degats_propres("ld6+l", "Hit: 5 (1d6+1) piercing damage.", avis, bilans), "1d6+1",
		"Une coquille aussi"
	)
	# ⚠️ Un « 0 » n'est PAS une donnée manquante : un filet ne fait aucun dégât, et on le garde.
	_egal(
		OUTIL._degats_propres("0", "Hit: The target is restrained.", avis, bilans), "0",
		"Une attaque sans dégâts garde son zéro"
	)
	_egal(
		OUTIL._degats_du_texte("Hit: 7 (2d6) fire damage."), "2d6", "Les dés se lisent entre parenthèses"
	)
	_egal(
		OUTIL._degats_du_texte("Frightful Presence. (Recharge 5-6)"), "",
		"…et « (Recharge 5-6) » n'est pas pris pour des dés"
	)

	# Le nombre d'attaques vient de la ligne « Multiattack », chiffre ou mot.
	_egal(
		OUTIL._multiattaque("<action><name>Multiattack</name><text>The ape makes two fist attacks.</text></action>"),
		2, "« makes two attacks » vaut 2"
	)
	_egal(
		OUTIL._multiattaque("<action><name>Multiattack</name><text>It makes 3 attacks: one with its bite.</text></action>"),
		3, "« makes 3 attacks » vaut 3"
	)
	_egal(
		OUTIL._multiattaque("<action><name>Multiattack</name><text>The dragon makes three attacks: one with its bite and two with its claws.</text></action>"),
		3, "Le total est pris, pas la précision qui suit"
	)
	_egal(OUTIL._multiattaque("<action><name>Bite</name><text>Melee Weapon Attack.</text></action>"), 1,
		"Sans ligne Multiattack, une seule attaque")

	# ⭐ LA RECHARGE de 5e : la fourchette est TOUJOURS un dé à six faces, et le taux est le nombre
	# de faces qui rendent la capacité.
	_egal(OUTIL._taux_de_recharge("Cold Breath (Recharge 5-6)"), 33, "Deux faces sur six font 33 %")
	_egal(OUTIL._taux_de_recharge("Cold Breath (Recharge 6)"), 17, "Une seule face fait 17 %")
	_egal(OUTIL._taux_de_recharge("Whirlwind (Recharge 4-6)"), 50, "Trois faces font 50 %")
	_egal(OUTIL._taux_de_recharge("Souffle (Recharge 3-6)"), 67, "Quatre faces font 67 %")
	_egal(OUTIL._taux_de_recharge("Bite"), 0, "Sans marqueur, aucune recharge")
	# ⚠️ Ce qui n'est PAS cette mécanique : se récupérer au repos n'est pas se recharger au dé, et
	# une parenthèse sans fourchette (le compendium en a une, non fermée) ne l'est pas non plus.
	_egal(
		OUTIL._taux_de_recharge("Slam (Recharges after a Short or Long Rest)"), 0,
		"Une récupération au repos n'est pas une recharge au dé"
	)
	_egal(OUTIL._taux_de_recharge("Écho (Recharge)"), 0, "Une parenthèse vide non plus")
	# Le marqueur sort du nom affiché — mais SEULEMENT quand c'en est un.
	_egal(OUTIL._sans_recharge("Cold Breath (Recharge 5-6)"), "Cold Breath", "Le marqueur sort du nom")
	_egal(OUTIL._sans_recharge("Bite"), "Bite", "Un nom sans marqueur ne bouge pas")

	# Les types de dégâts : douze sur treize tombent juste, le tonnerre n'a pas d'équivalent.
	_egal(OUTIL._type_degats_du_texte("1d8 + 3 piercing damage", bilans), GameConstants.TypeDegats.PERFORANT,
		"« piercing » devient perforant")
	_egal(OUTIL._type_degats_du_texte("2d6 fire damage", bilans), GameConstants.TypeDegats.FEU,
		"« fire » devient feu")
	_egal(OUTIL._type_degats_du_texte("1d10 thunder damage", bilans), GameConstants.TypeDegats.SONIQUE,
		"« thunder » devient le sonique, le type ajouté pour lui")
	# Une résistance peut porter une CONDITION après le type : seule la tête compte.
	var resistances: Array[GameConstants.TypeDegats] = OUTIL._types_de(
		"<resist>bludgeoning, piercing, and slashing from nonmagical attacks</resist>", "resist"
	)
	_egal(resistances.size(), 3, "Trois types sont reconnus dans la phrase")
	_verifier(resistances.has(GameConstants.TypeDegats.CONTONDANT), "…dont le contondant")

	_fin("Les écritures tordues du compendium sont lues, pas devinées")


func test_les_pouvoirs_a_sauvegarde() -> void:
	_debut("Un souffle n'est pas une attaque : il se défend par une sauvegarde, à la difficulté écrite")

	# Le souffle d'un dragon : aucun bonus d'attaque, et la difficulté EN CLAIR dans le texte.
	var texte := "Each creature in that line must make a DC 18 Dexterity saving throw, taking 45 (13d6) fire damage on a failed save, or half as much damage on a successful one."
	var jet: Dictionary = OUTIL._sauvegarde_du_texte(texte)
	_verifier(not jet.is_empty(), "Le jet de sauvegarde est reconnu")
	_egal(jet["sauvegarde"], GameConstants.TypeSauvegarde.REFLEXE, "Dextérité → les Réflexes")
	_egal(jet["stat"], GameConstants.Abilities.DEXTERITY, "…et la caractéristique que le d100 lirait")
	_egal(jet["dd"], 18, "La difficulté est celle du texte")
	_egal(jet["demi"], true, "« half as much » annonce la moitié sur une réussite")

	# La Sagesse va à la Volonté, et sans « half » l'effet ne s'applique pas du tout sur une réussite.
	var volonte: Dictionary = OUTIL._sauvegarde_du_texte(
		"it must succeed on a DC 16 Wisdom saving throw or become frightened for 1 minute"
	)
	_egal(volonte["sauvegarde"], GameConstants.TypeSauvegarde.VOLONTE, "Sagesse → la Volonté")
	_egal(volonte["demi"], false, "Sans « half as much », rien sur une réussite")

	# ⚠️ Le type se lit dans les mots qui PRÉCÈDENT « saving throw » : le plus proche gagne, sinon un
	# « Strength » cité plus haut volerait la vedette au « Charisma » de la sauvegarde.
	var melange: Dictionary = OUTIL._sauvegarde_du_texte(
		"a DC 14 Charisma saving throw, and it has advantage on Strength checks"
	)
	_egal(melange["sauvegarde"], GameConstants.TypeSauvegarde.VOLONTE, "On lit la sauvegarde annoncée")
	_egal(melange["stat"], GameConstants.Abilities.MENTAL, "⚠️ Le Charisme n'a pas d'entrée : c'est le Mental")

	# Une attaque ordinaire n'annonce aucune sauvegarde : c'est ce VIDE qui fait la différence.
	_verifier(
		OUTIL._sauvegarde_du_texte("Melee Weapon Attack: +5 to hit. Hit: 1d6+3 slashing damage.").is_empty(),
		"Une attaque ordinaire n'annonce aucune sauvegarde"
	)

	# ⚠️ « DC l3 » : la coquille du compendium (un « l » pour un « 1 »), et les difficultés absurdes
	# sont REFUSÉES — 0 veut dire « le moteur la calculera », jamais « difficulté 3 ».
	_egal(OUTIL._dd_ecrit("l3 dex"), 13, "« l3 » vaut 13")
	_egal(OUTIL._dd_ecrit("18 cons"), 18, "Un nombre normal se lit")
	_egal(OUTIL._dd_ecrit("3 dex"), 0, "Une difficulté de 3 n'existe pas en 5e : rien n'est écrit")
	_egal(OUTIL._dd_ecrit("99 x"), 0, "…et 99 non plus")

	# ⚠️ Une action peut porter PLUSIEURS textes (« Breath Weapons » en décrit deux) : on prend celui
	# qui porte le nom de l'attaque, sinon chaque souffle hériterait de la difficulté de l'autre.
	var action := (
		"<action><name>Breath Weapons (Recharge 5-6)</name>"
		+ "<text>The dragon uses one of the following breath weapons.</text>"
		+ "<text>Fire Breath. Each creature must make a DC 18 Dexterity saving throw.</text>"
		+ "<text>Sleep Breath. Each creature must succeed on a DC 18 Constitution saving throw.</text>"
		+ "</action>"
	)
	_egal(
		OUTIL._sauvegarde_du_texte(OUTIL._texte_de_l_attaque(action, "Fire Breath"))["sauvegarde"],
		GameConstants.TypeSauvegarde.REFLEXE, "Le souffle de feu a SA sauvegarde"
	)
	_egal(
		OUTIL._sauvegarde_du_texte(OUTIL._texte_de_l_attaque(action, "Sleep Breath"))["sauvegarde"],
		GameConstants.TypeSauvegarde.VIGUEUR, "…et le souffle soporifique la sienne"
	)
	_verifier(
		OUTIL._texte_de_l_attaque(action, "Rien du tout").begins_with("The dragon uses"),
		"Sans nom reconnu, c'est le premier texte qui sert"
	)

	_fin("Un souffle n'est pas une attaque : il se défend par une sauvegarde, à la difficulté écrite")


## ==============================================================================
## LES POUVOIRS SANS BALISE D'ATTAQUE, ET LES IMMUNITÉS D'ÉTAT
## ==============================================================================

func test_les_pouvoirs_sans_attaque() -> void:
	_debut("Un pouvoir sans <attack> se défend par sa sauvegarde — et refuse son état avec elle")
	var bilans := {}

	# LE DISCRIMINANT : la difficulté ÉCRITE. Un trait qui PARLE de sauvegardes n'en impose aucune.
	_egal(
		OUTIL._impose_une_sauvegarde("If the dragon fails a saving throw, it can choose to succeed instead."),
		false, "« Legendary Resistance » n'impose aucune sauvegarde"
	)
	_egal(
		OUTIL._impose_une_sauvegarde("The dracolich has advantage on saving throws against spells."),
		false, "…et « Magic Resistance » non plus"
	)
	_egal(
		OUTIL._impose_une_sauvegarde("The target must succeed on a DC 14 Wisdom saving throw or be magically charmed."),
		true, "Une difficulté écrite, elle, en impose une"
	)

	# L'état lu dans le texte, et seulement ceux que le catalogue nomme.
	_egal(
		OUTIL._etat_inflige("must succeed on a DC 14 Wisdom saving throw or be magically charmed by it", bilans),
		"charmed", "« or be magically charmed » → Charme"
	)
	_egal(
		OUTIL._etat_inflige("or take 21 (6d6) cold damage and become poisoned", bilans),
		"poison", "« and become poisoned » → Poison"
	)
	_egal(
		OUTIL._etat_inflige("must succeed on a DC 15 Strength saving throw or be knocked prone", bilans),
		"", "« prone » n'a pas d'état : le moteur l'ignore"
	)
	_egal(
		OUTIL._etat_inflige("The target must succeed or be restrained until the end of its next turn", bilans),
		"", "…et « restrained » non plus, comme l'auteur l'a demandé"
	)

	# ⭐ LE POUVOIR SANS DÉGÂTS : il ne reste que la sauvegarde et l'état, et c'est la « garde » qui
	# les porte — sans elle, l'état tomberait sans que la cible ait pu se défendre.
	var charme := OUTIL._pouvoir_a_sauvegarde(
		"Enslave (3/day)",
		"The aboleth targets one creature it can see within 30 ft. of it. The target must succeed on a DC 14 Wisdom saving throw or be magically charmed by the aboleth until the aboleth dies.",
		bilans
	)
	_verifier(charme != null, "Le pouvoir est construit")
	_egal(charme.no_attack, true, "Aucun jet d'attaque : c'est la cible qui se défend")
	_verifier(
		_etats_poses(charme).has("charmed"),
		"L'état infligé est porté par la capacité — ou par l'effet à qui elle le confie (%s)"
			% ", ".join(_etats_poses(charme))
	)
	_egal(charme.effets.size(), 1, "Une garde porte la sauvegarde")
	_egal(charme.effets[0].dd_fixe, 14, "La difficulté écrite va dans dd_fixe")
	_egal(charme.effets[0].sauvegarde, GameConstants.TypeSauvegarde.VOLONTE, "Sagesse → Volonté")
	_egal(charme.effets[0].formule, "0", "La garde ne fait AUCUN dégât")
	_egal(
		charme.effets[0].si_reussite, GameConstants.EffetSauvegarde.ANNULE,
		"Une réussite l'annule — et l'état avec elle"
	)
	_verifier(charme.effets[0].stat_effet == GameConstants.Abilities.NONE, "Aucune caractéristique doublée")
	_verifier(charme.description.contains("Sagesse DD 14"), "La description dit la sauvegarde : %s" % charme.description)
	_verifier(charme.description.contains("Charme"), "…et l'état qu'elle porte")

	# ⭐ LE POUVOIR QUI BLESSE AUSSI : la sauvegarde va sur les dégâts, et la moitié est respectée.
	var souffle := OUTIL._pouvoir_a_sauvegarde(
		"Wing Attack (Costs 2 Actions)",
		"Each creature within 10 ft. of the dragon must succeed on a DC 19 Dexterity saving throw or take 13 (2d6 + 6) bludgeoning damage and be knocked prone.",
		bilans
	)
	_verifier(souffle != null, "Le pouvoir à dégâts est construit")
	_egal(souffle.effets[0].formule, "2d6 + 6", "Les dés du texte sont repris")
	_egal(souffle.effets[0].dd_fixe, 19, "…avec SA difficulté")
	_egal(souffle.effets[0].type_degats, GameConstants.TypeDegats.CONTONDANT, "…et son type de dégâts")

	# Ce qui n'est ni l'un ni l'autre reste une description : rien n'est inventé.
	_egal(
		OUTIL._pouvoir_a_sauvegarde("Multiattack", "The dragon makes three attacks: one with its bite.", bilans),
		null, "La Multiattack n'est pas un pouvoir"
	)
	_egal(
		OUTIL._pouvoir_a_sauvegarde("Slam", "Slam. Melee Weapon Attack: +5 to hit, 1d6+3 bludgeoning damage.", bilans),
		null, "Une attaque sans sauvegarde non plus"
	)

	# ---- LES IMMUNITÉS D'ÉTAT ----
	# ⭐⭐⭐⭐⭐ ELLES VONT SUR LA CRÉATURE (5 janv. 2027) : le bestiaire se donnait une pseudo-capacité
	# « Immunités » que la fiche montrait comme un talent, alors que c'est un trait de la créature. L'ESSAI
	# SUIT LE MÉCANISME, pas la forme : il lit le champ de la fiche, et les identifiants qu'il y cherche sont
	# ceux que l'OUTIL a résolus — jamais recopiés ici (voir CONDITIONS, le dictionnaire de noms de 5e).
	# ⚠️⚠️ LES NOMS SONT CEUX DU COMPENDIUM DE 5e, ET C'EST L'OUTIL QUI LES TRADUIT : ce sont donc SES CLÉS que
	# l'essai interroge (mesuré le 5 janv. 2027 : « blinded, charmed, diseased, frightened, paralyzed,
	# petrified, poisoned, stunned »). ⚠️ « fear » et « paralysis » sont les identifiants du CATALOGUE, pas les
	# mots du fichier — les confondre faisait tomber l'essai sur sa propre recopie.
	var bloc := "<conditionImmune>charmed, diseased, exhaustion, frightened, paralyzed, restrained, poisoned</conditionImmune>"
	var sujet := _charger("lich")
	var attendus := PackedStringArray()
	for nom_5e: String in ["charmed", "diseased", "frightened", "paralyzed", "poisoned"]:
		var id: String = String(OUTIL.CONDITIONS.get(nom_5e, ""))
		_verifier(not id.is_empty(), "« %s » est un nom que l'outil sait traduire" % nom_5e)
		if not id.is_empty() and not attendus.has(id):
			attendus.append(id)
	OUTIL._immunites(bloc, sujet, bilans)
	for id in attendus:
		_verifier(sujet.statuts_immunises.has(id), "…et « %s » est posé sur la créature" % id)
		_verifier(Statuts.existe(id), "« %s » est un état du catalogue" % id)
	_verifier(
		not sujet.statuts_immunises.has("exhaustion"),
		"L'exhaustion de 5e n'est pas un état : c'est le système de Fatigue du moteur"
	)

	# ⚠️ ON AJOUTE, ON N'ÉCRASE PAS : un second passage redit les mêmes états et la liste ne bouge plus.
	var apres := sujet.statuts_immunises.size()
	OUTIL._immunites(bloc, sujet, bilans)
	_egal(sujet.statuts_immunises.size(), apres, "Un second passage n'ajoute aucun doublon")

	# Ce qu'on ne nomme pas est RELEVÉ (c'est ce qui dira ce qu'il faudrait ajouter un jour), et un
	# monstre dont aucune condition ne correspond ne reçoit RIEN.
	var vierge := _charger("lich")
	var avant_vierge := vierge.statuts_immunises.size()
	OUTIL._immunites("<conditionImmune>restrained, grappled, prone</conditionImmune>", vierge, bilans)
	_egal(vierge.statuts_immunises.size(), avant_vierge, "Sans condition connue, rien n'est posé")
	OUTIL._immunites("<conditionImmune />", vierge, bilans)
	_egal(vierge.statuts_immunises.size(), avant_vierge, "Une balise vide ne pose rien non plus")

	_fin("Un pouvoir sans <attack> se défend par sa sauvegarde — et refuse son état avec elle")


## ⭐⭐⭐ LES ÉTATS QU'UNE CAPACITÉ POSE, OÙ QU'ILS VIVENT, LUS PAR LEURS DEUX PORTES : la RÈGLE
## (`FicheCapacite.get_etat_pose` — le groupe du classeur, sinon le premier effet qui en porte un), PUIS les
## EFFETS (`EffetCapacite.les_etats_infliges`). ⚠️ Le champ singulier `statut_inflige` a été RETIRÉ le
## 5 janv. 2027 : l'essai ne lit donc plus jamais un endroit, il interroge les deux portes qui existent encore.
func _etats_poses(capacite: FicheCapacite) -> PackedStringArray:
	var poses := PackedStringArray()
	if capacite == null:
		return poses
	var seul := capacite.get_etat_pose()
	if not seul.is_empty():
		poses.append(seul)
	for effet: EffetCapacite in capacite.get_effets_pour(true):
		if effet == null:
			continue
		for identifiant in effet.les_etats_infliges():
			if not poses.has(identifiant):
				poses.append(identifiant)
	return poses


## ==============================================================================
## LES ATTAQUES À RIDER : LE COUP PORTE, LA SAUVEGARDE DÉCIDE DE CE QU'IL AJOUTE
## ==============================================================================

func test_les_attaques_a_rider() -> void:
	_debut("Une attaque dont le texte impose une sauvegarde gagne un rider, sans toucher à ses dégâts")
	var bilans := {}

	# « Hit: 8 (2d4+3) slashing damage. The target must make a DC 14 Constitution saving throw,
	# taking 10 (3d6) poison damage on a failed save, or half as much damage on a successful one. »
	var poison := OUTIL._rider_du_texte(
		"Melee Weapon Attack: +7 to hit, reach 5 ft., one target. Hit: 8 (2d4 + 3) slashing damage. "
		+ "The target must make a DC 14 Constitution saving throw, taking 10 (3d6) poison damage on a "
		+ "failed save, or half as much damage on a successful one.",
		bilans
	)
	_egal(poison["degats"], "3d6", "Les dés du rider sont ceux de « taking 10 (3d6) »")
	_egal(poison["type_degats"], GameConstants.TypeDegats.POISON, "…et son type se lit après eux")
	_egal(poison["dd"], 14, "La difficulté est celle du texte")
	_egal(poison["demi"], true, "« half as much » : la sauvegarde divise ces dégâts-là")
	_egal(poison["etat"], "", "Ce rider-ci ne nomme aucun état")
	_egal(poison["duree"], 0, "…ni aucune durée")

	# Un état en plus, et sa durée : « or be poisoned for 1 minute » + « can repeat the saving
	# throw at the end of each of its turns ».
	var etat := OUTIL._rider_du_texte(
		"Hit: 5 (1d6 + 2) piercing damage, and the target must succeed on a DC 12 Constitution saving "
		+ "throw or be poisoned for 1 minute. The target can repeat the saving throw at the end of each "
		+ "of its turns, ending the effect on itself on a success.",
		bilans
	)
	_egal(etat["etat"], "poison", "« or be poisoned » → l'état Poison")
	_egal(etat["degats"], "", "Ce rider-ci ne blesse pas")
	_egal(etat["demi"], false, "⚠️ Sans dégâts, « half » ne compte pas : la sauvegarde ANNULE l'état")
	_egal(etat["duree"], 10, "« for 1 minute » vaut dix tours")
	_egal(etat["par_tour"], true, "« repeat the saving throw » : le jet se rejoue")

	# Une durée courte écrite autrement : « until the end of the myrmidon's next turn ».
	var court := OUTIL._rider_du_texte(
		"If the attack hits, it deals an extra 18 (4d8) lightning damage, and the target must succeed "
		+ "on a DC 14 Constitution saving throw or be stunned until the end of the myrmidon's next turn.",
		bilans
	)
	_egal(court["etat"], "stun", "L'étourdissement est reconnu")
	_egal(court["degats"], "", "Les dés placés AVANT la sauvegarde ne sont PAS ceux du rider : ils sont déjà dans le dé de l'attaque")
	_egal(court["duree"], 1, "« until the end of … next turn » vaut un tour")

	# Rien à tirer : pas d'état connu, pas de dés « taking … damage ». Le rider n'existe pas.
	_verifier(
		OUTIL._rider_du_texte(
			"Hit: 15 (2d6 + 8) slashing damage plus 10 (3d6) fire damage, and the target must succeed on "
			+ "a DC 20 Strength saving throw or be pulled up to 25 feet toward the balor.",
			bilans
		).is_empty(),
		"Un déplacement forcé ne se traduit par rien : aucun rider n'est construit"
	)
	_verifier(
		OUTIL._rider_du_texte("Hit: 18 (4d6 + 4) bludgeoning damage. The target must succeed on a DC 14 Strength saving throw or be knocked prone.", bilans).is_empty(),
		"« prone » n'a pas d'état : là non plus, aucun rider"
	)

	# ---- LA FICHE ÉCRITE ----
	# L'araignée géante : le coup garde ses dégâts, et le venin part en rider.
	var araignee := _charger("giant_spider")
	if araignee != null:
		var touche := false
		var etats_de_la_morsure := PackedStringArray()
		for cap: FicheCapacite in araignee.capacites_innées:
			if cap.nom != "Bite":
				continue
			touche = true
			etats_de_la_morsure = _etats_poses(cap)
			_egal(cap.no_attack, false, "Une attaque à rider reste une ATTAQUE : elle se lance contre la CA")
			_verifier(not cap.effets_hit.is_empty(), "Le coup ET son rider vivent dans effets_hit (rien ne part si le coup rate)")
			var sans_sauvegarde := 0
			var avec_sauvegarde := 0
			for eff: EffetCapacite in cap.effets_hit:
				if eff.sauvegarde == GameConstants.TypeSauvegarde.AUCUNE:
					sans_sauvegarde += 1
				else:
					avec_sauvegarde += 1
			_egal(sans_sauvegarde, 1, "Les dégâts du coup, qui ne se sauvent pas")
			_egal(avec_sauvegarde, 1, "…et le rider, qui se sauve")
			_egal(cap.get_effet_de_l_etat(), cap.effets_hit[1], "C'est le RIDER qui juge l'état du coup")
			for eff: EffetCapacite in cap.effets_hit:
				if eff.sauvegarde != GameConstants.TypeSauvegarde.AUCUNE:
					# ⚠️ Le DD se CALCULE depuis le 5 janv. 2027 (voir `_dd_attendu`) : le compendium
					# écrit 11, et le jeu rend 11 + l'écart de sa base.
					_egal(
						eff.get_dd(araignee, cap.niveau_slot, cap), 11 + ECART_DE_LA_BASE,
						"DD 11, écrit dans le compendium"
					)
					_egal(
						eff.get_dd(araignee, cap.niveau_slot, cap), _dd_attendu(araignee, cap, eff),
						"…et il vient bien des constantes du jeu"
					)
					_egal(eff.formule, "2d8", "Les dégâts de venin du texte")
					_egal(eff.type_degats, GameConstants.TypeDegats.POISON, "…du poison")
					_egal(eff.si_reussite, GameConstants.EffetSauvegarde.DEMI_DEGATS, "« half as much » → la moitié")
					_egal(eff.duree_tours, 600, "« for 1 hour » vaut six cents tours")
		_verifier(touche, "L'araignée géante a bien sa morsure")
		_verifier(
			etats_de_la_morsure.has("paralysis"),
			"Le venin paralyse : l'état est posé par la capacité, où qu'il vive (%s)"
				% ", ".join(etats_de_la_morsure)
		)

	_fin("Une attaque dont le texte impose une sauvegarde gagne un rider, sans toucher à ses dégâts")


## ==============================================================================
## LES FICHES ÉCRITES PORTENT LEURS IMMUNITÉS ET LEURS POUVOIRS
## ==============================================================================

func test_les_immunites_sur_les_fiches() -> void:
	_debut("Les fiches écrites portent leurs immunités d'état et leurs pouvoirs à sauvegarde")

	# ⚠️ 5e met le poison dans <conditionImmune> pour tout mort-vivant : la fiche doit le savoir.
	var squelettes := 0
	for nom: String in ["skeleton", "zombie", "ghoul", "wight", "mummy"]:
		var fiche := _charger(nom)
		if fiche == null:
			continue
		if fiche.get_immunites().has("poison"):
			squelettes += 1
	_verifier(squelettes >= 5, "Les morts-vivants du compendium sont immunisés au poison (%d relevés)" % squelettes)

	var lich := _charger("lich")
	if lich != null:
		var immunites := lich.get_immunites()
		_verifier(immunites.size() >= 4, "Le lic hésite peu : %s" % str(immunites))
		for id: String in ["charmed", "fear", "paralysis", "poison"]:
			_verifier(immunites.has(id), "…il est immunisé à « %s »" % id)
		# Et l'immunité AGIT : `appliquer_statut` la teste avant de poser l'état, et le DIT (une
		# seule phrase : « lic : insensible à Paralysie ») — sinon le joueur croirait à un poison
		# qui n'a pas pris, ou à un sommeil qu'il aurait raté.
		_verifier(lich.est_immunise_contre("paralysis"), "La fiche se sait immunisée")
		var refus := lich.appliquer_statut("paralysis")
		_egal(refus.size(), 1, "Une paralysie ne s'imprime pas sur un lic : %s" % str(refus))
		_verifier(
			refus.size() == 1 and refus[0].contains("insensible"),
			"…et le journal explique pourquoi : %s" % str(refus)
		)
		_verifier(not lich.a_le_statut("paralysis"), "Rien n'a été posé")
		# Ce à quoi il n'est PAS immunisé passe normalement : c'est le contraste qui fait le test.
		_egal(lich.appliquer_statut("stun").size(), 1, "L'étourdissement, lui, le prend")
		_verifier(lich.a_le_statut("stun"), "…et il est bien étourdi")
		lich.retirer_statut("stun")

	# Le pouvoir sans dégâts porte sa garde, sur la fiche comme dans l'outil.
	var aboleth := _charger("aboleth")
	if aboleth != null:
		var trouve := false
		for cap: FicheCapacite in aboleth.capacites_innées:
			if _etats_poses(cap).has("charmed"):
				trouve = true
				_egal(cap.no_attack, true, "Enslave n'a pas de jet d'attaque")
				_verifier(not cap.effets.is_empty(), "…mais il porte bien sa garde")
				if not cap.effets.is_empty():
					# ⚠️ Le DD se CALCULE (voir `_dd_attendu`) : 14 est celui du compendium.
					_egal(
						cap.effets[0].get_dd(aboleth, cap.niveau_slot, cap), 14 + ECART_DE_LA_BASE,
						"DD 14, écrit dans le compendium"
					)
					_egal(cap.effets[0].formule, "0", "La garde ne blesse pas")
		_verifier(trouve, "L'aboleth a bien son Enslave, porteur de l'état Charme")

	# Un pouvoir qui n'a jamais été converti en description ne doit pas être AUSSI une description :
	# la fiche le montrerait deux fois.
	if aboleth != null:
		var actives := 0
		var passives := 0
		for cap: FicheCapacite in aboleth.capacites_innées:
			if cap.nom.begins_with("Enslave"):
				if cap.type == GameConstants.TypeCapacite.ACTIF:
					actives += 1
				else:
					passives += 1
		_egal(actives, 1, "Enslave apparaît une fois comme pouvoir")
		_egal(passives, 0, "…et jamais en description passive")

	_fin("Les fiches écrites portent leurs immunités d'état et leurs pouvoirs à sauvegarde")


func test_les_fiches_ecrites() -> void:
	_debut("Trois monstres relevés un à un : le singe, l'aarakocra et le dracolich")
	var singe := _charger("ape")
	if singe == null:
		return
	_egal(singe.nom, "Ape", "Le nom est celui du compendium")
	_egal(singe.systeme, GameConstants.SystemeRegles.D20, "Il appartient au système d20")
	_egal(singe.classe, GameConstants.Classes.MONSTRE, "C'est un monstre")
	_egal(singe.level, 1, "CR 1/2 : niveau 1")
	_egal(singe.xp_donnee, 100, "CR 1/2 : 100 XP")
	# ⭐⭐ LES PV JOUÉS, PAS LE CHAMP (unification du 5 janv. 2027) : la fiche porte le total du compendium MOINS
	# la part de Constitution, que le moteur ajoute à la lecture comme à tout le monde. On vérifie donc le TOTAL,
	# et on DÉDUIT les deux champs de la règle au lieu de les écrire : le jour où la Constitution du singe change,
	# ces lignes restent justes.
	_egal(singe.get_pv_max_totale(), 19, "19 points de vie — le total du compendium (3d8+6)")
	_egal(singe.pv_max, 19 - singe.get_pv_de_constitution(),
		"…et le champ porte ce total MOINS la part de Constitution que le moteur ajoute")
	_egal(singe.hd, PvNetteDesMonstres.hd_sans_la_part("3d8+6", singe.get_pv_de_constitution()),
		"Les dés de vie du compendium, la part de Constitution en moins")
	# ⭐⭐ LA CA JOUÉE, PAS LE CHAMP (unification du 5 janv. 2027) : la fiche porte la CA NETTE de son compendium
	# — le 12 du compendium MOINS la Dextérité de la créature — et le moteur y ajoute cette Dextérité. On vérifie
	# donc les deux moitiés, et on les DÉDUIT au lieu de les écrire : le jour où le singe change de Dextérité,
	# ces deux lignes restent justes.
	_egal(singe.classe_armure, 12 - singe.get_modificateur_dexterite_pour_la_ca(),
		"Son champ porte la CA du compendium MOINS sa Dextérité (le socle net)")
	_egal(singe.get_stat_totale("classe_armure"), 12, "…et la CA jouée est celle du compendium (12)")
	_egal(singe.force, 16, "Force 16")
	_egal(singe.dexterite, 14, "Dextérité 14")
	_egal(singe.constitution, 14, "Constitution 14")
	_egal(singe.intelligence, 6, "Intelligence 6")
	_egal(singe.sagesse, 12, "Sagesse 12")
	_egal(singe.chance, 7, "Charisme 7 → Chance 7")
	# ⭐⭐ AUCUNE SAUVEGARDE MAÎTRISÉE : les trois champs ne portent AUCUN ÉCART (0), et c'est le moteur qui prend le
	# meilleur modificateur du groupe — comme pour un héros. ⚠️ ON VÉRIFIE LE **JET JOUÉ**, jamais le champ : c'est le
	# champ qui a changé le 5 janv. 2027 (il portait le total, il ne porte plus que l'écart), et le jet, lui, n'a pas
	# bougé d'un point (Vigueur +3 avant comme après).
	_egal(singe.vigueur, 0, "Le champ ne porte aucun écart : ce compendium ne maîtrise aucune sauvegarde")
	_egal(singe.get_stat_totale("vigueur"), 3, "Vigueur = Force +3 (mieux que Constitution +2)")
	_egal(singe.get_stat_totale("reflexe"), 2, "Réflexe = Dextérité +2")
	_egal(singe.get_stat_totale("volonte"), 1, "Volonté = Sagesse +1")
	_egal(singe.nb_attaques, 2, "La ligne Multiattack en annonce deux")
	# ⚠️ L'ÉCART : le compendium donne +5 (Force +3 et maîtrise +2), et le moteur rajoute LES DEUX —
	# la Force par l'attaque naturelle, la maîtrise par le terme de l'édition (5e). Il ne reste donc
	# rien à écrire, et le total rendu par le moteur est exactement celui du compendium.
	_egal(singe.bonus_attaque, 0, "bonus_attaque ne porte que ce que le moteur n'ajoute pas : rien")
	_egal(ReglesD20.new().bonus_attaque(singe), 5, "…et le moteur rend bien le +5 du compendium")
	_verifier(singe.sauvegardes_maitrisees.is_empty(), "Le singe ne maîtrise aucune sauvegarde")
	_verifier(singe.caracteristiques_maitrisees.is_empty(), "…il ne nomme donc aucune caractéristique maîtrisée")
	_egal(singe.degats, "1d6+3", "L'attaque de base est la première du compendium")
	_egal(singe.type_effet, GameConstants.TypeDegats.CONTONDANT, "Des dégâts contondants")
	_verifier(singe.sprite != null, "Le compendium n'a pas d'image : l'icône de base est posée")
	_egal(singe.capacites_innées.size(), 3, "Fist, Rock et la description de Multiattack")

	var oiseau := _charger("aarakocra")
	if oiseau == null:
		return
	_egal(oiseau.level, 1, "L'aarakocra est de niveau 1 (CR 1/4)")
	_egal(oiseau.xp_donnee, 50, "…et rapporte 50 XP")
	_egal(oiseau.degats, "1d4+2", "Sa première attaque est sa serre")
	_egal(oiseau.capacites_innées.size(), 4, "Deux attaques et deux descriptions")

	var dracolich := _charger("adult_blue_dracolich")
	if dracolich == null:
		return
	_egal(dracolich.level, 17, "Le dracolich est de niveau 17 (CR 17)")
	_egal(dracolich.xp_donnee, 18000, "…et rapporte 18 000 XP")
	# ⭐⭐ Même règle qu'au singe : les PV JOUÉS sont ceux du compendium, le champ n'en porte que la base.
	_egal(dracolich.get_pv_max_totale(), 225, "225 points de vie — le total du compendium")
	_egal(dracolich.pv_max, 225 - dracolich.get_pv_de_constitution(),
		"…le champ portant ce total moins la part de Constitution")
	_egal(dracolich.hd, PvNetteDesMonstres.hd_sans_la_part("18d12+108", dracolich.get_pv_de_constitution()),
		"Ses dés de vie, la part de Constitution en moins")
	# ⭐⭐ Même règle qu'au singe : le champ est le socle NET, la CA jouée est celle du compendium.
	_egal(dracolich.classe_armure, 19 - dracolich.get_modificateur_dexterite_pour_la_ca(),
		"Son champ porte la CA du compendium MOINS sa Dextérité (le socle net)")
	_egal(dracolich.get_stat_totale("classe_armure"), 19, "…et la CA jouée est celle du compendium (19)")
	_egal(dracolich.nb_attaques, 3, "Trois attaques (morsure et deux griffes)")
	_egal(dracolich.chance, 19, "Charisme 19 → Chance 19")
	# Ses résistances, dans la convention du classeur : immunité 100, résistance 50.
	_egal(dracolich.resistances.get(GameConstants.TypeDegats.ELECTRICITE, 0), 100, "Immunisé à l'électricité")
	_egal(dracolich.resistances.get(GameConstants.TypeDegats.POISON, 0), 100, "Immunisé au poison")
	_egal(dracolich.resistances.get(GameConstants.TypeDegats.NECROTIQUE, 0), 50, "Résiste au nécrotique")
	_verifier(dracolich.capacites_innées.size() >= 8, "Ses attaques et ses traits sont tous là")

	# ⭐ Son souffle est une capacité à RECHARGE : c'est ce qui empêche le dracolich de sortir son
	# éclair de foudre à chaque tour. Le compendium écrit « (Recharge 5-6) », et le marqueur sort du
	# nom pour ne pas répéter ce que le coût affiche déjà.
	var souffle: FicheCapacite = null
	for capacite in dracolich.capacites_innées:
		if capacite.nom == "Lightning Breath":
			souffle = capacite
	_verifier(souffle != null, "Le souffle de foudre est là")
	if souffle != null:
		_egal(souffle.cost, GameConstants.AbilityCost.RECHARGE, "« Lightning Breath » se recharge")
		_egal(souffle.recharge_rate, 33, "Un « (Recharge 5-6) » vaut 33 %")
		_egal(dracolich.get_cout_texte(souffle), "recharge 33 %", "…et la fiche le dit ainsi")
		# ⭐ 5e : un souffle ne fait AUCUN jet d'attaque, c'est la CIBLE qui se défend.
		_egal(souffle.no_attack, true, "Un souffle ne fait aucun jet d'attaque")
		_egal(souffle.effets.size(), 1, "Ses dés partent donc toujours…")
		_egal(souffle.effets_hit.size(), 0, "…il n'y a pas de coup à porter")
		_verifier(souffle.description.contains("DD 20"), "La description annonce la difficulté du compendium")
		if souffle.effets.size() == 1:
			var souffle_effet: EffetCapacite = souffle.effets[0]
			_egal(souffle_effet.sauvegarde, GameConstants.TypeSauvegarde.REFLEXE, "Dextérité → les Réflexes")
			# ⭐⭐ LA CARACTÉRISTIQUE EST CELLE QUI REPRODUIT LE DD (5 janv. 2027) : elle remplace celle
			# de la SAUVEGARDE que l'import y mettait (« Dexterity »), parce que c'est elle que le moteur
			# lit pour calculer la difficulté. Ce que l'essai garde, c'est la VALEUR du compendium.
			_verifier(
				souffle_effet.stat_dd != GameConstants.Abilities.NONE,
				"Le jet nomme sa caractéristique (%s)"
					% FicheEntite.nom_stat_pour_ability(souffle_effet.stat_dd)
			)
			_egal(souffle_effet.dd_fixe, 0, "Le « DC 20 » du compendium n'est plus écrit : il se calcule")
			_egal(
				souffle_effet.get_dd(dracolich, souffle.niveau_slot, souffle), 20 + ECART_DE_LA_BASE,
				"…et le moteur rend le DD du compendium (20), plus l'écart de la base du jeu"
			)
			_egal(
				souffle_effet.get_dd(dracolich, souffle.niveau_slot, souffle),
				_dd_attendu(dracolich, souffle, souffle_effet),
				"…calculé avec les constantes du jeu"
			)
			_egal(
				souffle_effet.si_reussite, GameConstants.EffetSauvegarde.DEMI_DEGATS,
				"…et une sauvegarde réussie divise les dégâts par deux"
			)

	# ⭐⭐⭐⭐⭐ LE COMPENDIUM NE LAISSE QUE « QUELLE CARACTÉRISTIQUE IL MAÎTRISE » (5 janv. 2027). Il donne Réflexe
	# +5 (Dextérité +0 et maîtrise +6) ; la fiche écrit DEUX choses — `caracteristiques_maitrisees` = « dexterite »,
	# et l'ÉCART de −1 (5 − 0 − 6) — et c'est le moteur qui rend les +5 en prenant LA DEXTÉRITÉ, et non la meilleure
	# des deux. Le total est donc identique au compendium, mais il SUIT les caractéristiques et le niveau.
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20
	_verifier(
		dracolich.sauvegardes_maitrisees.has("reflexe"),
		"Le dracolich maîtrise les sauvegardes de Dextérité : %s" % str(dracolich.sauvegardes_maitrisees)
	)
	_verifier(
		dracolich.caracteristiques_maitrisees.has("dexterite"),
		"…et sa fiche dit QUELLE caractéristique porte ce jet : %s" % str(dracolich.caracteristiques_maitrisees)
	)
	_egal(dracolich.reflexe, -1, "Le champ ne garde que l'ÉCART : 5 − 0 (Dextérité) − 6 (maîtrise) = −1")
	_egal(dracolich.get_stat_totale("reflexe"), 5, "…et le moteur rend le +5 du compendium")
	_egal(dracolich.get_stat_totale("vigueur"), 11, "Vigueur : +11 comme le compendium")
	_egal(dracolich.get_stat_totale("volonte"), 9, "Volonté : +9 comme le compendium")
	_egal(ReglesD20.new().bonus_attaque(dracolich), 12, "Sa morsure touche à +12, comme le compendium")
	GameState.systeme_de_regles = systeme_avant

	# Un même squelette d'attaque pour toutes : ACTIF, à volonté, contre la CA, et les dés dans les
	# effets de TOUCHE — sinon les dégâts passeraient même sur un coup raté.
	var attaque: FicheCapacite = null
	for capacite in dracolich.capacites_innées:
		if capacite.nom == "Bite":
			attaque = capacite
			break
	_verifier(attaque != null, "La morsure est là")
	if attaque != null:
		_egal(attaque.type, GameConstants.TypeCapacite.ACTIF, "C'est une capacité active")
		_egal(attaque.cost, GameConstants.AbilityCost.ATWILL, "Payable à volonté")
		_egal(attaque.defense_ciblee, "classe_armure", "Elle attaque la classe d'armure")
		_egal(attaque.no_attack, false, "Elle fait un jet de touche")
		_egal(attaque.effets.size(), 0, "Aucun effet inconditionnel")
		# ⭐⭐⭐ LES DÉGÂTS SONT CONDITIONNÉS AU COUP PORTÉ : c'est le sujet de cette ligne, et tous les
		# effets de touche y sont. ⚠️ ILS PEUVENT ÊTRE PLUSIEURS depuis que le supplément élémentaire
		# d'une attaque (« … piercing damage PLUS 5 (1d10) lightning damage ») s'écrit dans SON PROPRE
		# effet — c'est ce qui fait qu'une résistance ou une immunité à l'élément le voit enfin. Le
		# premier reste le coup de l'arme, les suivants sont les éléments.
		_verifier(attaque.effets_hit.size() >= 1,
			"Les dégâts sont conditionnés au coup porté (au moins un effet, %d ici)" % attaque.effets_hit.size())
		if attaque.effets_hit.size() >= 1:
			var effet: EffetCapacite = attaque.effets_hit[0]
			_egal(effet.type, GameConstants.Effect.DAMAGE, "Un effet de dégâts")
			_egal(effet.type_degats, GameConstants.TypeDegats.PERFORANT, "Perforants")
			# ⚠️ NONE : la Force est DÉJÀ comprise dans les dés du compendium.
			_egal(effet.stat_effet, GameConstants.Abilities.NONE, "Aucune caractéristique ajoutée")

	_fin("Trois monstres relevés un à un : le singe, l'aarakocra et le dracolich")


func test_tout_le_manifeste_est_sain() -> void:
	_debut("Toutes les fiches écrites tiennent debout")
	var identifiants := PackedStringArray()
	for ligne in FileAccess.get_file_as_string(MANIFESTE).split("\n"):
		var propre := ligne.strip_edges()
		if not propre.is_empty():
			identifiants.append(propre)
	_verifier(identifiants.size() >= 26, "Le manifeste porte au moins la première fournée (26)")

	var lus := 0
	var rechargees := 0
	var sans_jet := 0
	for identifiant in identifiants:
		var monstre := _charger(identifiant)
		if monstre == null:
			continue
		lus += 1
		# ⚠️⚠️ L'ÉDITION N'EST PLUS ÉCRITE SUR LA FICHE (5 janv. 2027, décision de l'auteur : « laisse la fiche en
		# prioritaire si elle l'écrit ») — et c'est mieux ainsi : une fiche MUETTE suit l'édition de sa CLASSE (voir
		# FicheEntite.get_edition), donc elle suivra la classe Monstre le jour où celle-ci changera, au lieu de
		# rester figée en 5e. ⭐ CE QUE CET ESSAI DOIT GARDER, c'est l'ÉQUILIBRE du calcul d'import : il retranche
		# la maîtrise de l'attaque du compendium (`bonus_attaque = bonus - Force - get_bonus_edition`) parce que le
		# moteur la rajoute ensuite par le terme de l'édition — l'édition JOUÉE doit donc valoir la 5e.
		_egal(
			monstre.edition, FicheEntite.EDITION_SELON_LA_CLASSE,
			"%s : édition laissée à sa classe, pas figée sur la fiche" % identifiant
		)
		_egal(
			monstre.get_edition(), GameConstants.EditionD20.EDITION_5,
			"%s : édition JOUÉE (celle de sa classe Monstre)" % identifiant
		)
		for capacite in monstre.capacites_innées:
			if capacite == null:
				continue
			# ⭐ Les capacités à RECHARGE : un taux qui soit une vraie fourchette d'un dé à six faces,
			# et un nom débarrassé du marqueur.
			if capacite.cost == GameConstants.AbilityCost.RECHARGE:
				rechargees += 1
				_verifier(
					capacite.recharge_rate in [17, 33, 50, 67],
					"%s : « %s » a un taux de recharge d'un dé à six faces (%d)" % [
						identifiant, capacite.nom, capacite.recharge_rate
					]
				)
				_verifier(
					not capacite.nom.contains("Recharge"),
					"%s : le marqueur est sorti du nom de « %s »" % [identifiant, capacite.nom]
				)
			# ⚠️ Les SORTS attachés au monstre (categorie « Sort ») échappent à la règle ci-dessous :
			# elle est celle des capacités que le COMPENDIUM écrit pour la créature (souffles, regards,
			# coups). Un sort de 5e annonce sa sauvegarde en PROSE, et l'import des sorts ne l'invente
			# pas — c'est écrit dans son en-tête, et son catalogue a son propre fichier de test.
			if capacite.categorie == "Sort":
				continue
			# ⭐ UN POUVOIR À SAUVEGARDE (no_attack) : la cible DOIT pouvoir se défendre, sinon les
			# dés partiraient toujours — et il n'a aucun coup à porter, donc rien dans `effets_hit`.
			if capacite.no_attack:
				sans_jet += 1
				var protege := false
				for effet in capacite.effets:
					if effet == null or effet.sauvegarde == GameConstants.TypeSauvegarde.AUCUNE:
						continue
					protege = true
					_verifier(
						effet.dd_fixe == 0 or (effet.dd_fixe >= 8 and effet.dd_fixe <= 30),
						"%s : « %s » a une difficulté plausible (%d)" % [
							identifiant, capacite.nom, effet.dd_fixe
						]
					)
				_verifier(
					protege,
					"%s : « %s » ne fait aucun jet d'attaque, il lui faut donc une sauvegarde" % [
						identifiant, capacite.nom
					]
				)
				_verifier(
					capacite.effets_hit.is_empty(),
					"%s : « %s » n'a pas de coup à porter, ses dés vont dans les effets de base" % [
						identifiant, capacite.nom
					]
				)
		_verifier(not monstre.nom.is_empty(), "%s : un nom" % identifiant)
		_egal(monstre.systeme, GameConstants.SystemeRegles.D20, "%s : système d20" % identifiant)
		_verifier(monstre.level >= 1, "%s : un niveau" % identifiant)
		if SANS_XP.has(identifiant):
			# Le compendium ne lui donne aucun facteur de puissance (« CR — ») : pas d'XP, et c'est
			# exact — on ne le croise pas, on l'invoque.
			_egal(monstre.xp_donnee, 0, "%s : aucune XP, comme son CR l'annonce" % identifiant)
		else:
			_verifier(monstre.xp_donnee > 0, "%s : de l'XP à donner" % identifiant)
		_verifier(monstre.pv_max >= 1, "%s : des points de vie" % identifiant)
		# ⚠️ La CA peut descendre SOUS 10 : le compendium donne la CA de son BESTIAIRE (un arbuste éveillé,
		# Dextérité 8, en a légitimement 9), et la fiche en porte depuis le 5 janv. 2027 la valeur NETTE
		# (ce total MOINS la Dextérité), donc moins encore. Ce plancher ne juge donc que le SOCLE : la CA
		# JOUÉE est comparée au compendium plus haut, sur les trois monstres relevés un à un.
		_verifier(monstre.classe_armure >= 5, "%s : un socle de CA plausible" % identifiant)
		for caracteristique in ["force", "dexterite", "constitution", "intelligence", "sagesse", "chance"]:
			var valeur: int = monstre.get(caracteristique)
			_verifier(valeur >= 1, "%s : %s renseignée" % [identifiant, caracteristique])
		_verifier(monstre.sprite != null, "%s : un visuel de remplacement" % identifiant)
		if SANS_CAPACITE.has(identifiant):
			# Le compendium ne lui donne aucune attaque : la fiche n'a donc aucune capacité et se
			# bat avec sa morsure de base. On vérifie qu'elle est bien là.
			_egal(monstre.capacites_innées.size(), 0, "%s : aucune capacité, comme ses attaques" % identifiant)
			_verifier(not monstre.degats.is_empty(), "%s : la morsure de base reste" % identifiant)
		else:
			_verifier(monstre.capacites_innées.size() >= 1, "%s : au moins une capacité" % identifiant)
	_verifier(lus >= 26, "Toutes les fiches du manifeste se chargent (%d lues)" % lus)
	# Le compendium porte 108 actions à recharge au dé (dont 10 à une seule face) : de quoi garnir
	# des dizaines de créatures.
	_verifier(
		rechargees >= 70,
		"Les souffles à recharge sont posés (%d capacités à recharge)" % rechargees
	)
	# Les souffles, les regards et les auras de 5e : aucun jet d'attaque, une sauvegarde à la place.
	_verifier(
		sans_jet >= 90,
		"Les pouvoirs à sauvegarde sont posés (%d capacités sans jet d'attaque)" % sans_jet
	)

	_fin("Toutes les fiches écrites tiennent debout")


## ==============================================================================

func _charger(identifiant: String) -> FicheEntite:
	var chemin := ""
	for dossier in DOSSIERS:
		var essai := "%s/%s.tres" % [dossier, identifiant]
		if FileAccess.file_exists(essai):
			chemin = essai
			break
	if chemin.is_empty():
		_verifier(false, "Fiche absente : %s dans %s" % [identifiant, str(DOSSIERS)])
		return null
	var monstre: FicheEntite = load(chemin)
	if monstre == null:
		_verifier(false, "Fiche illisible : %s" % chemin)
		return null
	return monstre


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
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien.
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		echecs.clear()
