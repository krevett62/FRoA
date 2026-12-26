extends RefCounted
## ==============================================================================
## L'IMPORT DES MONSTRES DE WIZARDRY V (fichier « Docs/XML/wizardry V monsters.txt »)
## ==============================================================================
##
## Demande de l'auteur (16 déc. 2026) : « convertir une base de créatures [...] penses-tu
## que tu arriverais déjà à en extraire des .tres de base avec hp/attaque/dégâts/ac et la
## liste des attaques spéciales ? ». Le fichier n'est PAS du d20 : c'est un vieux jeu
## (Wizardry V) dont les valeurs sont lisibles, et voici les six arbitrages que l'auteur
## a tranchés le même jour, chacun écrit ici à l'endroit où il s'applique :
##
##   1. L'AC SE CONVERTIT PAR `20 - AC`. C'est une échelle DESCENDANTE à l'ancienne : AC 10
##      veut dire « sans armure » (il tombe donc sur la CA 10 du d20, la base), AC 0 vaut 20,
##      et les AC négatives des boss (le Loon, AC -12) donnent 32 — l'échelle épique du d20.
##   2. LES PV SONT FIDÈLES : on garde la formule du fichier dans `hd` et on écrit sa MOYENNE
##      dans `pv_max`. Un Bandit de Wizardry a 1d3+3, donc 5 PV — plus fragile que son homologue
##      du SRD (11), et c'est VOULU : « au moins on est un poil plus survivable à bas niveau ».
##      Les deux jeux vivent dans des dossiers séparés (d20_edited et d20_wizardry).
##   3. LES DÉS DE VIE NE CHANGENT PAS DE NATURE : 1d3+3 reste 1d3+3, on ne le convertit pas
##      en d8 ou d10.
##   4. LES XP SONT FIDÈLES, l'auteur ajustera la table s'il le souhaite.
##   5. LES SORTS SE PIOCHEnt dans le catalogue d20 du NIVEAU annonce (« Spells(75%):M2 »),
##      en prenant ceux qui ont de VRAIS EFFETS — les placeholders du catalogue ne servent rien.
##      Le catalogue ne distingue pas les sorts de mage et de prêtre : il n'y a qu'une liste.
##   6. LES ATTAQUES SPÉCIALES SE TRADUISENT AINSI — et depuis le 18 déc. 2026 ELLES SONT TOUTES
##      GARDÉES, chacune avec ses chances (voir CHANCES_DES_ETATS plus bas) :
##      • « On hit, chance for:poison/paralyze/sleep/instant death » → l'état du catalogue, avec la
##        chance de l'auteur pour chacun (poison 40 %, paralysie et sommeil 30 %, mort subite 1 %) ;
##      • « level drain »     → l'état `level_drained` du catalogue (15 %), que le TEMPLE SEUL répare ;
##      • « armor destroyed » → l'état `curse` (20 %) et une Malédiction CUMULABLE de -1 en défense
##                              (jamais de dégâts aux objets : l'auteur ne veut pas priver un joueur
##                              de ce qu'il a gagné) ;
##      • « drain luck » …    → l'état `curse` (20 %) et la Malédiction cumulable de la
##        « drain mental »       caractéristique, copiée des capacités PARTAGÉES de d20_wizardry ;
##      • « Regen Nhp/round » → l'état `regeneration` ;
##      • « Breath attack(x%, Feu) » → une capacité SANS jet de touche, de l'élément annoncé ;
##      • « Can steal(x%) »   → `unused_placeholder`, pour référencement seulement ;
##      • « Can call for help » → noté (le patron d'invocation du classeur existe déjà, mais
##                              aucun patron nommé ne le déclenche pour ces créatures).
##
## ⭐⭐⭐ PLUSIEURS ATTAQUES SPÉCIALES SUR LE MÊME COUP ÉTAIENT IMPOSSIBLES AVANT LE 18 DÉC. 2026 : le
## moteur ne posait qu'UN état par attaque, et cet outil devait donc garder le plus grave (une table de
## gravité), en signalant les autres. L'ÉTAT VIT MAINTENANT DANS L'EFFET QUI LE PORTE, avec ses chances
## (`EffetCapacite.statut_inflige` et `.chance`) : la ligne du fichier est donc suivie à la lettre, et
## « level drain(1), drain luck, sleep, poison, paralyze, instant death » (le Laughing Kettle) donne
## SIX effets sur la même attaque, chacun avec sa chance.
##
##   7. LE NIVEAU D'UN MONSTRE EST SON NOMBRE DE DÉS DE VIE — « 3d8+2 » donne niveau 3, « 24d4+40 »
##      donne niveau 24 (le premier nombre de la formule, celui qui est aussi dans `hd`). Demande de
##      l'auteur le 18 déc. 2026, et ce n'est pas cosmétique : le niveau d'un LANCEUR pèse sur la valeur
##      de ses effets (FicheEntite.valeur_d_un_effet), sur sa croissance de niveau et sur le DD de ses
##      sauvegardes.
##
## ⭐⭐⭐ LES DEUX CHIFFRES DE « MagicResist% » — CE QUE L'AUTEUR A CORRIGÉ LE 17 DÉC. 2026. La colonne
## porte « X/Y », et les deux valeurs ne disent PAS la même chose (paroles de l'auteur : « les valeurs
## que nous avons associées à MR/DIS sont en fait ainsi », avec l'explication du bestiaire) :
##
##   • LE PREMIER est la Magic Resistance des sorts qui FRAPPENT — ceux qui enlèvent des PV (Halito,
##     Mahalito, Tiltowait) : c'est `FicheEntite.mr`, la RM que le moteur avait déjà ;
##   • LE SECOND est celle des sorts qui INFLIGENT UN ÉTAT — un contrôle, un affaiblissement, une mort
##     subite (Katino, Montino, Bolatu, Makanito) : c'est `FicheEntite.statuts_resistance`, la résistance
##     créée pour lui le même jour (voir ReglesCombat.resister_aux_statuts).
##
## ⚠️⚠️ IL ÉTAIT ÉCRIT DANS `dissimulation` JUSQU'À CETTE CORRECTION, et c'était faux : la dissimulation
## est l'esquive d'une ATTAQUE (« concealment »), un tout autre geste. Un `.tres` importé avant le
## 17 déc. 2026 porte donc le second chiffre au mauvais endroit — c'est l'unique valeur que l'auteur
## avait annoncée comme fausse, et RELANCER cet outil la répare.
##
## ⭐ LA GARDE QUI VA AVEC EST DANS LE MOTEUR, pas ici : le jet ne se fait que pour un état SUBI du
## catalogue, et jamais pour ce que la créature se pose elle-même. L'import n'a donc rien à trier.
##
## ⭐ LE POURCENTAGE EST UN AI-BIT, et l'auteur l'a deviné : « le % dans le fichier on dirait une
## espèce de AIbit ». C'est exactement `FicheEntite.ai_bit` — la chance qu'une créature tente un
## pouvoir plutôt que ses attaques. Quand une créature en annonce plusieurs, on garde le PLUS
## HAUT (elle est bavarde si l'une de ses aptitudes l'est), et c'est signalé.
##
## ⭐ LE NOM ENTRE PARENTHÈSES EST LE `nom_inconnu` du moteur : « Green Slime (Slime) » donne un
## monstre appelé Green Slime, décrit comme « Slime » avant identification. Le fichier en fournit
## 174, et le dossier de sprites de Wizardry contient même un « Unidentified.png ».
##
## ⚠️ COMME POUR L'OUTIL DE 5e, UNE FICHE RETOUCHÉE À LA MAIN N'EST JAMAIS ÉCRASÉE : si le fichier
## existe déjà et que `ecraser` est faux, elle est PROTÉGÉE et signalée.


const CHEMIN_TXT: String = "res://Docs/XML/wizardry V monsters.txt"
const DOSSIER_SORTIE: String = "res://Resources/Monsters/d20_wizardry"
const DOSSIER_SPRITES: String = "res://Assets/Sprites/Monsters/Wizardry"
const SPRITE_DEFAUT: String = "res://Assets/Sprites/Monsters/Wizardry/Unidentified.png"
const ICONE: String = "res://Assets/Icons/icon.svg"
const DOSSIER_SORTS: String = "res://Resources/Spells/d20_custom"

## ⭐⭐⭐ LES CAPACITÉS DE DRAIN, PARTAGÉES : l'outil les CHARGE au lieu de fabriquer un effet par
## monstre. C'est ce qui les rend réutilisables dans du contenu écrit à la main, comme l'auteur l'a
## demandé. Les huit statistiques y sont, y compris celles que le fichier n'emploie pas.
const DOSSIER_DRAINS: String = "res://Resources/Powers/d20_wizardry"

## L'écart de l'échelle d'armure : l'AC du fichier est DESCENDANTE (10 = sans armure).
const ECART_AC: int = 20

## ⭐⭐ LES PORTÉES, EN DEUX SYSTÈMES (18 déc. 2026, `ReglesTactiques`) : `portee` est la BANDE
## classique (1 = mêlée, 2 = allonge, 3 = distance) et `range_squares` le nombre de CASES du plateau.
## ⚠️⚠️ LA VALEUR PAR DÉFAUT DE `portee` DANS UNE FicheCapacite EST 3 (distance) : tout ce qui n'est
## pas réglé atteint donc n'importe qui en combat classique — c'est ce que portaient les 174 fiches
## avant ce réglage, par défaut et non par décision. Le fichier Wizardry ne donne QUE des attaques de
## contact, d'où ces deux constantes, lues du classeur de l'auteur (`d100_ps4`, 56 attaques à 1/1).
const PORTEE_D_UNE_ATTAQUE: int = 1
const CASES_D_UNE_ATTAQUE: int = 1

## LE SOUFFLE : un CÔNE partant de la créature, de la taille des ARMES PULSE du projet — c'est le
## même geste sur le plateau, et l'auteur l'a confirmé en jeu. Il garde la bande « distance » (il
## atteint qui il veut) mais 0 case de portée : la zone COMMENCE sur le lanceur. La taille 10 est le
## seul réglage à toucher pour l'allonger ou le raccourcir (les souffles de d100_ps4 vont de 5 à 7).
const PORTEE_D_UN_SOUFFLE: int = 3
const CASES_D_UN_SOUFFLE: int = 0
const FORME_D_UN_SOUFFLE: int = GameConstants.FormeDeZone.CONE
const TAILLE_D_UN_SOUFFLE: int = 10

## Combien de sorts on attache par niveau annoncé — « quelques », comme l'auteur l'a demandé.
const SORTS_PAR_NIVEAU: int = 2

## Les mots du fichier, et l'identifiant de l'état du catalogue qui les porte. Un mot absent de
## cette table est SIGNALÉ plutôt que perdu : c'est ainsi qu'on verra apparaître une attaque
## spéciale que le fichier n'utilise qu'une fois.
const ETATS_DU_FICHIER: Dictionary = {
	"poison": "poison",
	"paralyze": "paralysis",
	"sleep": "sleep",
	"instant death": "dead",
}

## Les DRAINS de caractéristique du fichier, vers la CAPACITÉ PARTAGÉE qui les porte. L'auteur a
## tranché les deux premiers (« drain luck et drain_vitality on peut pareil faire un curse cumulatif
## sur Constitution et Chance ») : une Malédiction CUMULABLE de -1. Le fichier en emploie quatre
## autres du même genre, traités pareil — « devotion » est la PIÉTÉ de Wizardry, donc la Sagesse.
##
## ⭐⭐⭐ LES CAPACITÉS VIVENT DANS `Resources/Powers/d20_wizardry`, et l'outil les RÉUTILISE au lieu
## d'inventer un effet par monstre : c'est ce que l'auteur a demandé (« ça pourra toujours servir en
## custom »). Les huit statistiques sont couvertes, y compris la Dextérité et le Mental, que le
## fichier n'emploie pas mais qu'un contenu écrit à la main pourra appeler.
const DRAINS_DU_FICHIER: Dictionary = {
	"drain luck": "drain_luck",
	"drain vitality": "drain_constitution",
	"drain strength": "drain_strength",
	"drain agility": "drain_agility",
	"drain iq": "drain_intelligence",
	"drain devotion": "drain_wisdom",
	"drain dexterity": "drain_dexterity",
	"drain mental": "drain_mental",
}

## ⭐⭐⭐ LES CHANCES DES ATTAQUES SPÉCIALES, DONNÉES PAR L'AUTEUR (18 déc. 2026) : « on peut utiliser
## pour les chiffres : poison 40 %, sommeil/paralysie 30 %, drain_stat/drain_ac (le armor destroyed
## converti) 20 %, level_drain 15 %, instant death 1 % » — la mort subite est descendue de 5 % à 1 %
## le 18 déc. 2026, et les fiches déjà écrites ont suivi (les 18 qui la portaient).
##
## ⚠️⚠️ LE FICHIER DE WIZARDRY N'ÉCRIT AUCUNE CHANCE sur ses lignes « On hit, chance for:… » : ces
## nombres sont donc la SEULE source, et ils sont les SIENS, pas une invention de l'outil. Un état
## absent de cette table est SIGNALÉ plutôt que doté d'un nombre inventé (voir _poser_l_etat_sur_touche).
##
## ⭐ Et c'est ce qui remplace l'ancienne table de gravité : le moteur ne posait qu'UN état par attaque,
## l'outil gardait donc le plus grave ; maintenant que chaque état a ses chances, ils sont TOUS gardés.
const CHANCES_DES_ETATS: Dictionary = {
	"poison": 40,
	"sleep": 30,
	"paralysis": 30,
	"level_drained": 15,
	"dead": 1,
	# ⭐ « Terre et pierre » (le souffle du gorgon, des seigneurs, du Laughing Kettle et d'Evil Eyes) :
	# PETRIFIED, à la chance de la MORT SUBITE — les deux retirent définitivement du combat, et l'auteur
	# vient de descendre la mort de 5 % à 1 % (voir ETATS_DES_SOUFFLES).
	"petrified": 1,
}

## Les DRAINS de caractéristique, et « armor destroyed » (qui devient un drain de DÉFENSE) : 20 %, le
## chiffre de l'auteur — « drain_stat/drain_ac 20 % ». Les deux sont des Malédictions cumulables du
## catalogue, pas des états : leur chance s'écrit sur les EFFETS qui les portent.
const CHANCE_D_UN_DRAIN: int = 20

## Ce que chaque type de créature rend immunisé — la règle du d20, pas celle du fichier : un mort
## vivant ne dort pas, ne se charme pas, ne se paralyse pas et ne s'empoisonne pas.
const IMMUNITES_PAR_TYPE: Dictionary = {
	"Undead": ["sleep", "charmed", "paralysis", "poison", "dead"],
	"Demon": ["sleep", "charmed"],
	"Spirit": ["sleep", "charmed", "poison"],
}

## Les éléments des souffles, en français comme dans le fichier, vers le type de dégâts du moteur.
const ELEMENTS_DES_SOUFFLES: Dictionary = {
	"Fire": GameConstants.TypeDegats.FEU,
	"Frost": GameConstants.TypeDegats.FROID,
	"Poison": GameConstants.TypeDegats.POISON,
	"Earth/Stone": GameConstants.TypeDegats.CONTONDANT,
	"Acid": GameConstants.TypeDegats.ACIDE,
	"Lightning": GameConstants.TypeDegats.ELECTRICITE,
}

## ⭐ LE NOM FRANÇAIS D'UN SOUFFLE, pour les TEXTES de la fiche : le fichier écrit ses éléments en
## anglais (« Breath attack(60%, Fire) »), et une fiche française n'annonce pas « Souffle de Fire ».
## ⚠️ La CLÉ reste le mot du fichier — c'est lui qui choisit le type de dégâts (voir
## ELEMENTS_DES_SOUFFLES) — seule la LECTURE est traduite. Deux des mots ne sont pas des éléments de
## dégâts : « Sleep » endort, et « Air/Death » n'a pas d'équivalent au moteur (il retombe en magique).
const NOMS_DES_SOUFFLES: Dictionary = {
	"Fire": "feu",
	"Frost": "froid",
	"Poison": "poison",
	"Acid": "acide",
	"Lightning": "foudre",
	"Earth/Stone": "terre et pierre",
	"Sleep": "sommeil",
	"Air/Death": "air et mort",
}

## ⭐⭐⭐ LES ÉTATS DES SOUFFLES (demande de l'auteur, 18 déc. 2026 : « poison est un élément en tant que
## type de dégâts mais représente aussi un statut, donc normalement ces souffles peuvent poser un état ;
## pour terre/pierre en théorie on devrait utiliser PETRIFIED »).
##
## ⚠️ DEUX PORTES, ET ELLES NE S'EXCLUENT PAS : un mot du fichier peut être un ÉLÉMENT (le type de
## dégâts, voir ELEMENTS_DES_SOUFFLES) ET un ÉTAT (ce qu'il pose). « Poison » est les deux — le contrôle
## générique de `_souffle` le trouve donc tout seul, sans table à tenir. Cette table-ci ne sert qu'à ce
## que le catalogue NOMME AUTREMENT : le fichier écrit « Earth/Stone », le moteur dit `petrified`.
const ETATS_DES_SOUFFLES: Dictionary = {
	"Earth/Stone": "petrified",
}

## ⚠️⚠️ LE TYPE D'UNE CRÉATURE N'EST PAS SA CLASSE (corrigé le 5 janv. 2027, signalé par l'auteur : « les
## classes du dossier d20_wizardry qui ne sont pas monstre ce n'est pas normal c'est toi qui as dû les fixer lors
## de l'import »). Cette table faisait d'un « Ninja » du classeur une fiche de classe NINJA, d'un « Fighter » un
## GUERRIER… ⇒ 58 fiches du bestiaire se lisaient comme des HÉROS, et un héros n'a pas la même lecture qu'une
## créature du compendium : sa CA se CALCULE (10 + Dextérité) au lieu de garder celle du fichier — mesuré, elles
## affichaient 10 au lieu de 11 à 18 — et la part de caractéristique s'AJOUTE à des sauvegardes qui portent
## déjà leur total. C'était un double compte silencieux, pas une horreur d'affichage.
## ⭐ LE TYPE RESTE RECENSÉ (voir `recenses`, plus bas) : il informe le compte rendu de l'import sans rien poser.
## Le bestiaire écrit ses nombres, et c'est la classe MONSTRE qui le dit au moteur.
const CLASSES_DU_FICHIER: Dictionary = {}


## Importe le fichier de Wizardry. Renvoie un compte rendu :
## { "ecrits", "proteges", "notes", "erreurs", "recenses" }
static func importer(ecraser: bool = false) -> Dictionary:
	var ecrits := PackedStringArray()
	var proteges := PackedStringArray()
	var notes := PackedStringArray()
	var erreurs := PackedStringArray()
	var recenses := {}

	var texte := FileAccess.get_file_as_string(CHEMIN_TXT)
	if texte.is_empty():
		erreurs.append("Fichier introuvable : %s" % CHEMIN_TXT)
		return _rapport(ecrits, proteges, notes, erreurs, recenses)

	var creatures := _parser(texte)
	notes.append("%d créature(s) reconnue(s) dans le fichier" % creatures.size())
	if creatures.is_empty():
		erreurs.append("Aucune créature reconnue : le format du fichier a-t-il changé ?")
		return _rapport(ecrits, proteges, notes, erreurs, recenses)

	DirAccess.make_dir_recursive_absolute(DOSSIER_SORTIE)

	var noms_des_fiches: PackedStringArray = identifiants_des_fiches(creatures, notes)
	var identifiants := PackedStringArray()
	for index in creatures.size():
		var c: Dictionary = creatures[index]
		var nom: String = c["nom"]
		var identifiant := noms_des_fiches[index]
		if identifiant.is_empty():
			erreurs.append("Nom sans identifiant utilisable : « %s »" % nom)
			continue

		var chemin := "%s/%s.tres" % [DOSSIER_SORTIE, identifiant]
		if FileAccess.file_exists(chemin) and not ecraser:
			proteges.append(identifiant)
			continue

		var monstre := _fabriquer(c, identifiants, notes, erreurs, recenses)
		if monstre == null:
			continue
		var resultat := ResourceSaver.save(monstre, chemin)
		if resultat != OK:
			erreurs.append("Échec d'écriture pour %s (%d)" % [nom, resultat])
			continue
		ecrits.append(identifiant)
		identifiants.append(identifiant)

	return _rapport(ecrits, proteges, notes, erreurs, recenses)


## ==============================================================================
## LE PARSING DU FICHIER
## ==============================================================================
##
## Le format est FIXE sur les 555 lignes, et il a deux formes de lignes :
##   • l'ENTÊTE, qui commence en colonne 0 :
##       Green Slime          1d2+0     +1   14 Shape Shifter     0/0        64
##       ⚠️ Le nom peut contenir des espaces ET le type aussi (« Dwarf Fighter ») : on ne découpe
##       donc pas par colonnes, on repère la première notation de dés et on lit autour d'elle.
##   • le DÉTAIL, indenté de deux espaces :
##       (Slime)                Atk Damage:1d2+0
##       On hit, chance for:poison, sleep,            (peut continuer à la ligne suivante)
##       Notes: Spells(100%):M1 Can steal(50%)
static func _parser(texte: String) -> Array[Dictionary]:
	var creatures: Array[Dictionary] = []
	var re_entete := RegEx.create_from_string(
		"^(?<nom>.+?)\\s+(?<hp>\\d+d\\d+[+-]\\d+)\\s+(?<tohit>[+-]\\d+)\\s+(?<ac>-?\\d+)\\s+(?<type>.+?)\\s+(?<mr>\\d+/\\d+)\\s+(?<xp>\\d+)\\s*$"
	)
	var re_detail := RegEx.create_from_string("^\\s*\\((?<inconnu>.+?)\\)\\s+Atk Damage:(?<degats>.+?)\\s*$")
	var re_note := RegEx.create_from_string("^\\s*Notes:\\s*(?<note>.+?)\\s*$")
	var lignes := texte.split("\n")

	var courante: Dictionary = {}
	for index in lignes.size():
		var brut: String = lignes[index].rstrip("\r")
		var entete := re_entete.search(brut)
		if entete != null:
			courante = {
				"nom": entete.get_string("nom").strip_edges(),
				"hp": entete.get_string("hp"),
				"tohit": entete.get_string("tohit").to_int(),
				"ac": entete.get_string("ac").to_int(),
				"type": entete.get_string("type").strip_edges(),
				"magic_resist": entete.get_string("mr"),
				"xp": entete.get_string("xp").to_int(),
				"inconnu": "",
				"degats": "",
				"sur_touche": "",
				"speciales": PackedStringArray(),
			}
			creatures.append(courante)
			continue
		if courante.is_empty():
			continue
		var detail := re_detail.search(brut)
		if detail != null:
			courante["inconnu"] = detail.get_string("inconnu").strip_edges()
			courante["degats"] = detail.get_string("degats").strip_edges()
			continue
		# « On hit, chance for: » peut se poursuivre sur les lignes suivantes (le fichier en compte
		# jusqu'à cinq) : on les avale tant qu'elles sont indentées et qu'elles ne sont ni un détail
		# ni une note.
		if brut.begins_with("  On hit"):
			var suite := ""
			var j: int = index
			while j + 1 < lignes.size():
				var suivante: String = lignes[j + 1].rstrip("\r")
				# ⚠️ On s'arrête sur une NOTE : les deux blocs se suivent souvent (« On hit... » puis
				# « Notes: Spells... »), et sans cette garde la note serait avalée par la ligne
				# précédente — donc les sorts, les souffles et la régénération perdus.
				if not suivante.begins_with("  ") or suivante.begins_with("  (") \
					or suivante.strip_edges().begins_with("Notes:"):
					break
				j += 1
				suite += " " + suivante.strip_edges()
			courante["sur_touche"] = (brut.strip_edges() + suite).strip_edges()
			continue
		var note := re_note.search(brut)
		if note != null:
			courante["speciales"].append(note.get_string("note").strip_edges())
			continue

	# Un état vide n'est pas un dictionnaire : on retire la dernière entrée si elle est vide.
	creatures = creatures.filter(func(c: Dictionary) -> bool: return not c.is_empty())
	return creatures


## ⭐⭐⭐ LES IDENTIFIANTS DES FICHES, dans le MÊME ORDRE que les créatures. Le fichier contient
## TROIS doublons (deux Golems, deux Air Elementals, deux Assassins) : la seconde occurrence est
## NUMÉROTÉE (`golem_2`) plutôt qu'écrasée, parce que seul l'auteur sait laquelle garder.
##
## ⚠️ C'est ICI que cette règle vit, et nulle part ailleurs : le test relit cette fonction pour
## savoir quelle fiche appartient à quelle ligne du fichier — sans elle, il comparerait les deux
## Golems du fichier à la seule fiche `golem.tres` et crierait à tort.
static func identifiants_des_fiches(creatures: Array[Dictionary],
	notes: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var sortie := PackedStringArray()
	var vus := {}
	for c in creatures:
		var nom: String = c["nom"]
		var identifiant := _slug(nom)
		if identifiant.is_empty():
			sortie.append("")
			continue
		if vus.has(identifiant):
			var numero: int = int(vus[identifiant]) + 1
			vus[identifiant] = numero
			var numerote := "%s_%d" % [identifiant, numero]
			notes.append("« %s » : deuxième occurrence, écrite en %s" % [nom, numerote])
			identifiant = numerote
		else:
			vus[identifiant] = 1
		sortie.append(identifiant)
	return sortie


## ==============================================================================
## LA FABRICATION D'UN MONSTRE
## ==============================================================================

static func _fabriquer(c: Dictionary, identifiants: PackedStringArray,
	notes: PackedStringArray, erreurs: PackedStringArray, recenses: Dictionary) -> FicheEntite:
	var nom: String = c["nom"]
	var monstre := FicheEntite.new()
	monstre.nom = nom
	monstre.nom_inconnu = c["inconnu"]
	monstre.systeme = GameConstants.SystemeRegles.D20
	# ⚠️⚠️ L'ÉDITION N'EST PLUS ÉCRITE SUR LA FICHE (5 janv. 2027) : une fiche MUETTE suit l'édition de sa CLASSE
	# (voir FicheEntite.get_edition et EDITION_SELON_LA_CLASSE). ⭐ C'est ce qu'il faut ici : le classeur ne dit
	# rien des éditions, et l'écrire aurait figé toutes ces fiches en 5e le jour même de l'import.
	monstre.sprite = _sprite(nom)
	monstre.icon = _icone()

	# ⭐ LE TYPE DU FICHIER. Ceux qui sont de vraies classes du d20 les portent ; les autres
	# (Animal, Undead, Spirit, Dragon...) restent MONSTRE, et leurs immunités sont posées.
	var type: String = c["type"]
	monstre.classe = GameConstants.Classes.MONSTRE
	monstre.race = GameConstants.Races.MONSTRE
	# ⭐ LE TYPE D'UNE CRÉATURE PARLE DU CLASSEUR, PAS DU MOTEUR : il est RECENSÉ (le compte rendu de l'import
	# dit ce qu'il a vu), et il ne touche à AUCUNE fiche — voir CLASSES_DU_FICHIER, corrigée le 5 janv. 2027.
	var types: Dictionary = recenses.get("types de créature", {})
	types[type] = int(types.get(type, 0)) + 1
	recenses["types de créature"] = types
	if IMMUNITES_PAR_TYPE.has(type):
		for etat in IMMUNITES_PAR_TYPE[type]:
			if not monstre.statuts_immunises.has(etat):
				monstre.statuts_immunises.append(etat)
		recenses["immunités de type"] = int(recenses.get("immunités de type", 0)) + 1

	# ⭐ LES PV, FIDÈLES : la formule telle quelle dans `hd`, sa moyenne dans `pv_max`.
	var hp: String = c["hp"]
	monstre.hd = hp
	monstre.pv_max = _moyenne_des_des(hp)
	monstre.pv_actuels = monstre.pv_max
	# ⭐⭐⭐ LE NIVEAU EST LE NOMBRE DE DÉS DE VIE (demande de l'auteur, 18 déc. 2026 : « j'aimerais que tu
	# règles le "niveau" du monstre sur son nombre de dv — 3d8+2 donne niveau 3, 24d4+40 donne niveau 24 »).
	# C'est le premier nombre de la formule, celui de `hd`, et il compte en jeu : le niveau d'un lanceur
	# pèse sur la valeur de ses effets (FicheEntite.valeur_d_un_effet), sur sa croissance de niveau et sur
	# le DD de ses sauvegardes. Le rapport dit les deux extrêmes du dossier, pour qu'on le voie d'un œil.
	var niveau := _niveau_des_des(hp)
	monstre.level = niveau
	recenses["niveau minimum"] = mini(int(recenses.get("niveau minimum", niveau)), niveau)
	recenses["niveau maximum"] = maxi(int(recenses.get("niveau maximum", niveau)), niveau)

	# ⭐ L'AC : l'échelle du fichier descend, celle du d20 monte.
	monstre.classe_armure = ECART_AC - int(c["ac"])
	monstre.bonus_attaque = int(c["tohit"])

	# ⭐ LA MAGIE : les deux chiffres de « MagicResist% » sont les DEUX résistances magiques du moteur —
	# la RM des sorts qui frappent (le premier) et celle des sorts qui infligent un état (le second).
	# Voir le bloc du haut : le second a longtemps été écrit dans la dissimulation, et c'était faux.
	var magic_resist: PackedStringArray = c["magic_resist"].split("/")
	monstre.mr = magic_resist[0].to_int()
	if magic_resist.size() > 1:
		monstre.statuts_resistance = magic_resist[1].to_int()

	monstre.xp_donnee = int(c["xp"])
	monstre.attaque_de_base_capacites = {}

	_attaques(c, monstre, notes)
	_sur_touche(c, monstre, notes, erreurs, recenses)
	_speciales(c, monstre, notes, erreurs, recenses)

	monstre.description = _resume(c)
	return monstre


## Les attaques de mêlée : le fichier en donne de une à six, séparées par des espaces
## (« Atk Damage:2d18+12 1d12+4 1d12+4 »). Chaque groupe devient une capacité `basic_attack`,
## exactement comme le pit fiend du projet porte Bite, Claw, Mace et Tail — et `nb_attaques`
## compte le TOTAL, que les groupes soient identiques ou non.
static func _attaques(c: Dictionary, monstre: FicheEntite, notes: PackedStringArray) -> void:
	var brut: String = c["degats"]
	if brut.is_empty():
		notes.append("« %s » : aucune attaque de mêlée dans le fichier" % monstre.nom)
		return
	var groupes := PackedStringArray()
	for morceau in brut.split(" "):
		var formule := morceau.strip_edges()
		if not formule.is_empty():
			groupes.append(formule)
	monstre.nb_attaques = groupes.size()
	monstre.degats = groupes[0]
	monstre.type_effet = GameConstants.TypeDegats.CONTONDANT

	# ⭐ UNE CAPACITÉ PAR GROUPE DE DÉGÂTS, et pas une par attaque : six attaques identiques ne
	# méritent pas six fiches. `nb_attaques` garde le compte, le moteur enchaîne les capacités.
	var capacites := {}
	for formule in groupes:
		if capacites.has(formule):
			continue
		capacites[formule] = true
		var index: int = capacites.size()
		var capacite := FicheCapacite.new()
		capacite.nom = "Attack" if groupes.size() == 1 else "Attack %d" % index
		capacite.categorie = "Compétence"
		capacite.cost = GameConstants.AbilityCost.ATWILL
		capacite.cible = GameConstants.Target.ENEMY
		capacite.basic_attack = true
		# ⭐ Les portées de l'attaque de contact (voir PORTEE_D_UNE_ATTAQUE) : sans elles, la fiche
		# garde le défaut « portée 3 » et frappe à distance en combat classique.
		capacite.portee = PORTEE_D_UNE_ATTAQUE
		capacite.range_squares = CASES_D_UNE_ATTAQUE
		capacite.description = "Attaque de mêlée (bonus d'attaque +%d, %s, contondant).\n(import Wizardry : le type de dégâts n'est pas dans le fichier)" % [
			monstre.bonus_attaque, formule]
		var effet := EffetCapacite.new()
		effet.type = GameConstants.Effect.DAMAGE
		effet.cible_stat = GameConstants.EffectTarget.HP
		effet.type_degats = GameConstants.TypeDegats.CONTONDANT
		effet.formule = formule
		capacite.effets_hit = [effet]
		monstre.capacites_innées.append(capacite)


## « On hit, chance for:poison, sleep, instant death » : chaque mot devient l'état du catalogue
## sur la capacité d'attaque. Les trois formes que l'auteur a tranchées (level drain, armor
## destroyed, drain luck et drain vitality) deviennent des Malédictions cumulables.
static func _sur_touche(c: Dictionary, monstre: FicheEntite,
	notes: PackedStringArray, erreurs: PackedStringArray, recenses: Dictionary) -> void:
	var texte: String = c["sur_touche"]
	if texte.is_empty():
		return
	var morceaux := texte.split(":", true, 1)
	if morceaux.size() < 2:
		erreurs.append("« %s » : ligne « On hit » illisible : %s" % [monstre.nom, texte])
		return
	var attaque: FicheCapacite = null
	for capacite in monstre.capacites_innées:
		if capacite.basic_attack:
			attaque = capacite
			break
	if attaque == null:
		notes.append("« %s » : attaque spéciale sans attaque de mêlée, ignorée" % monstre.nom)
		return

	for mot in morceaux[1].split(","):
		var cle := mot.strip_edges().to_lower()
		if cle.is_empty():
			continue
		# « level drain(1) », « poison », « instant death » : on ne garde que le mot. ⚠️ Une parenthèse
		# peut s'OUVRIR sur une ligne et se FERMER sur la suivante — le fichier écrit « level drain(1),
		# drain luck, sleep, poison, paralyze, » puis « instant death) » : on coupe donc sur l'ouvrante,
		# et on retire celles qui restent au lieu de les garder collées au mot.
		var ouvrante := cle.find("(")
		if ouvrante > 0:
			cle = cle.substr(0, ouvrante)
		cle = cle.replace("(", "").replace(")", "").strip_edges()
		if ETATS_DU_FICHIER.has(cle):
			var identifiant: String = ETATS_DU_FICHIER[cle]
			if not _etat_existe(identifiant):
				erreurs.append("« %s » : l'état « %s » n'est pas au catalogue" % [monstre.nom, identifiant])
				continue
			# ⭐ TOUS les états de la ligne sont posés, chacun avec sa chance (18 déc. 2026) : il n'y a
			# plus de table de gravité qui en écarte, le moteur sait en porter plusieurs sur le même coup.
			_poser_l_etat_sur_touche(attaque, identifiant, notes)
			recenses["états infligés sur touche"] = int(recenses.get("états infligés sur touche", 0)) + 1
			continue
		if cle.begins_with("level drain"):
			if _poser_le_drain_de_niveau(monstre, attaque, notes):
				var marque := "level drain -> l'etat level_drained (repare au temple seul)"
				recenses[marque] = int(recenses.get(marque, 0)) + 1
			continue
		if cle == "armor destroyed":
			# ⚠️ La DÉFENSE n'est pas une des huit statistiques : elle n'a donc pas de capacité
			# partagée, et c'est ici, en une ligne, que sa malédiction s'écrit.
			_curse(monstre, attaque, "Armure détruite", [GameConstants.EffectTarget.AC], [1])
			recenses["armor destroyed -> Malédiction en défense"] = \
				int(recenses.get("armor destroyed -> Malédiction en défense", 0)) + 1
			continue
		if DRAINS_DU_FICHIER.has(cle):
			if _drainer(attaque, DRAINS_DU_FICHIER[cle], notes):
				var etiquette := "drain -> la capacite partagee de d20_wizardry"
				recenses[etiquette] = int(recenses.get(etiquette, 0)) + 1
			continue
		erreurs.append("« %s » : attaque spéciale inconnue « %s »" % [monstre.nom, cle])


## Une MALÉDICTION CUMULABLE : l'état `curse` du catalogue, avec un effet CURSE par valeur visée.
## ⚠️ `Cumul.CUMULABLE` est le point capital — sans lui, deux coups de « armor destroyed » ne
## laisseraient qu'un seul -1, et l'attaquant qui en vit ne drainerait rien du tout.
static func _curse(monstre: FicheEntite, attaque: FicheCapacite, nom: String,
	cibles: Array, valeurs: Array) -> void:
	var effets: Array = attaque.effets_hit.duplicate()
	for i in cibles.size():
		var effet := EffetCapacite.new()
		effet.type = GameConstants.Effect.CURSE
		effet.cible_stat = cibles[i]
		# ⚠️⚠️ LA VALEUR EST POSITIVE : C'EST LE TYPE QUI FAIT LE SIGNE. Écrire « -1 » ici ferait une
		# malédiction qui RENFORCE, et c'est le bug qu'a révélé la lecture des états du catalogue —
		# l'état `curse` porte « 1 » sur « toutes les caractéristiques », et le test de la fiche
		# (`test_bonus_degats`) attend bien que la valeur de la cible BAISSE.
		effet.formule = str(int(valeurs[i]))
		effet.duree_type = GameConstants.EffectDuration.PERMANENT
		effet.cumul = GameConstants.Cumul.CUMULABLE
		# ⭐ SES CHANCES : 20 %, le chiffre de l'auteur (« drain_stat/drain_ac 20 % ») — « armor
		# destroyed » EST un drain, celui de la DÉFENSE.
		effet.chance = CHANCE_D_UN_DRAIN
		# ⭐⭐⭐ ET LE PREMIER EFFET PORTE L'ÉTAT DU CATALOGUE (`curse`) : c'est lui qui rend la perte
		# levable par les remèdes ordinaires et qui la fait peser sur les totaux. L'état vit DANS
		# l'effet depuis le 18 déc. 2026 — c'est ce qui lui donne sa chance et sa place dans la liste.
		if i == 0:
			# ⭐⭐⭐⭐⭐ L'ÉTAT VIT DANS LA LISTE DE L'EFFET (5 janv. 2027) : le champ singulier de la fiche a été
			# retiré, et un effet en porte autant qu'il veut.
			effet.statuts_infliges = PackedStringArray(["curse"])
		effets.append(effet)
	attaque.effets_hit = effets
	attaque.description = "%s\n(import Wizardry : « %s », cumulable, levable par les remèdes)" % [
		attaque.description, nom]


## ⭐⭐⭐ LE SEUL ENDROIT OÙ UN ÉTAT SUBI S'ÉCRIT DANS CET IMPORT, depuis le 18 déc. 2026 : un EFFET qui
## porte l'état ET ses chances (voir EffetCapacite.statut_inflige et .chance), ajouté à la liste
## `effets_hit` de la capacité — donc posé seulement si le coup a porté, comme tous les effets de cette
## liste. Ses trois clients : les attaques spéciales des lignes « On hit », le DRAIN DE NIVEAU, et l'état
## d'un SOUFFLE (« Breath attack(50%, Sleep) »).
##
## ⚠️⚠️ CE QUI A DISPARU ICI, ET C'EST VOULU : la table de gravité. Elle existait parce que le moteur ne
## savait poser QU'UN état par attaque, et elle choisissait le plus grave — le Laughing Kettle en annonce
## six. Chaque état ayant maintenant sa chance, le fichier est suivi à la lettre, et les chances sont
## celles de l'auteur (voir CHANCES_DES_ETATS).
##
## ⚠️ Un état que l'auteur n'a pas chiffré est posé à 100 % ET SIGNALÉ : c'est le défaut du moteur, et
## l'outil ne fabrique pas un nombre d'équilibrage à sa place.
static func _poser_l_etat_sur_touche(capacite: FicheCapacite, identifiant: String,
	notes: PackedStringArray) -> void:
	if capacite == null or identifiant.is_empty():
		return
	if not CHANCES_DES_ETATS.has(identifiant):
		notes.append("« %s » : aucune chance annoncée pour l'état « %s » — posé à 100 %%, à régler" % [
			capacite.nom, identifiant])
	var effet := EffetCapacite.new()
	# ⭐ LE TYPE EST `STATUT` : cet effet ne fait AUCUNE valeur, il pose son état — et c'est ce qui
	# empêche le moteur de tirer des dés pour rien (il le sait, voir ApplicationEffets).
	effet.type = GameConstants.Effect.STATUT
	effet.formule = "0"
	effet.statuts_infliges = PackedStringArray([identifiant])
	effet.chance = int(CHANCES_DES_ETATS.get(identifiant, 100))
	var effets: Array = capacite.effets_hit.duplicate()
	effets.append(effet)
	capacite.effets_hit = effets


## ⭐⭐ LE DRAIN DE CARACTÉRISTIQUE : on ne fabrique PAS l'effet ici, on COPIE celui de la capacité
## partagée de `Resources/Powers/d20_wizardry`. C'est ce qui la rend réutilisable ailleurs, et c'est
## ce que l'auteur a demandé (« ça pourra toujours servir en custom »).
static func _drainer(attaque: FicheCapacite, identifiant: String, notes: PackedStringArray) -> bool:
	var chemin := "%s/%s.tres" % [DOSSIER_DRAINS, identifiant]
	if not ResourceLoader.exists(chemin):
		return false
	var drain: FicheCapacite = load(chemin)
	if drain == null:
		return false
	var effets: Array = attaque.effets_hit.duplicate()
	# ⭐⭐⭐ LE PREMIER EFFET COPIE PORTE L'ÉTAT du catalogue que la capacité partagée annonce (le `curse`,
	# levable par les remèdes ordinaires — c'est toute la différence avec le Drain de niveau) : l'état
	# vit DANS l'effet depuis le 18 déc. 2026, et c'est ce qui permet à un même coup de drainer la Force
	# ET d'endormir. Tous prennent les chances de l'auteur pour les drains.
	var premier := effets.size()
	for effet in drain.effets:
		# ⚠️⚠️ ON DUPLIQUE. `load()` met la ressource en CACHE : sans copie, les centaines de fiches
		# qui appellent le même drain partageraient LA MÊME instance d'effet, et la moindre mutation
		# en cours de partie contaminerait toutes les autres créatures. C'est arrivé sous les yeux de
		# cet outil : après un import, `drain_strength` (Force, cible 8) se retrouvait porteur de la
		# cible 5, et un « Armor Eater » qui n'a que « armor destroyed » affichait la cible d'un drain.
		var copie: EffetCapacite = effet.duplicate()
		copie.chance = CHANCE_D_UN_DRAIN
		effets.append(copie)
	# ⭐⭐⭐ LES ÉTATS DU DRAIN PARTAGÉ SONT CEUX DE SES EFFETS (5 janv. 2027) : la fiche d'une capacité n'a plus de
	# champ d'état, il n'y a donc rien à recopier depuis elle. On s'assure en revanche que les états que le drain
	# PORTE — où qu'ils vivent dans ses listes — se retrouvent sur le PREMIER effet copié : c'est ce que l'ancien
	# champ du drain faisait, et c'est ce que le fichier de Wizardry attend de lui.
	if effets.size() > premier:
		var portes := PackedStringArray()
		for effet_du_drain in drain.get_effets_pour(true):
			if effet_du_drain != null:
				portes.append_array(effet_du_drain.les_etats_infliges())
		if not portes.is_empty():
			var porteur: EffetCapacite = effets[premier]
			porteur.statuts_infliges = portes
	attaque.effets_hit = effets
	attaque.description = "%s\n(import Wizardry : %s, cumulable, levable par les remèdes)" % [
		attaque.description, drain.nom]
	return true


## ⭐⭐⭐ LE DRAIN DE NIVEAU : l'état `level_drained` du catalogue, que le TEMPLE SEUL répare. Les
## Dispel et les remèdes ne le touchent pas (l'état porte `dispellable = false`), et le temple le
## retire par `retirer_statut`, qui n'est pas une porte de levée mais un geste explicite du moteur.
##
## ⚠️ Le fichier annonce COMBIEN de niveaux (« level drain(2) »), mais le moteur pose UN état : on
## pose le sien et c'est SIGNALÉ, à l'auteur de dire s'il veut le voir s'appliquer plusieurs fois.
static func _poser_le_drain_de_niveau(monstre: FicheEntite, attaque: FicheCapacite,
	notes: PackedStringArray) -> bool:
	if not _etat_existe("level_drained"):
		notes.append("« %s » : l'état level_drained n'est pas au catalogue" % monstre.nom)
		return false
	# ⭐⭐⭐ Lui aussi vit DANS un effet depuis le 18 déc. 2026 : c'est ce qui lui donne sa chance
	# (15 %, le chiffre de l'auteur) et ce qui lui permet de cohabiter avec les cinq autres attaques
	# spéciales de la même ligne — le Laughing Kettle les empile toutes.
	_poser_l_etat_sur_touche(attaque, "level_drained", notes)
	attaque.description = "%s\n(import Wizardry : drain de niveau, réparable au temple seulement)" % attaque.description
	return true


## Les lignes « Notes: » : sorts, souffle, régénération, vol, appel à l'aide.
static func _speciales(c: Dictionary, monstre: FicheEntite,
	notes: PackedStringArray, erreurs: PackedStringArray, recenses: Dictionary) -> void:
	var ai_bit := 0
	for note in c["speciales"]:
		var texte: String = note
		if texte.begins_with("Spells"):
			var pourcent := _pourcentage(texte)
			ai_bit = maxi(ai_bit, pourcent)
			_sorts(texte, monstre, notes)
			continue
		if texte.begins_with("Breath attack"):
			var pourcent := _pourcentage(texte)
			ai_bit = maxi(ai_bit, pourcent)
			_souffle(texte, c, monstre, notes)
			continue
		if texte.begins_with("Regen"):
			_regeneration(texte, monstre)
			continue
		if texte.begins_with("Can steal"):
			_vol(texte, monstre)
			continue
		if texte.begins_with("Can call"):
			ai_bit = maxi(ai_bit, _pourcentage(texte))
			_appel_a_l_aide(texte, monstre)
			continue
		notes.append("« %s » : note non traduite « %s »" % [monstre.nom, texte])
	# ⭐ L'AI-BIT : la chance de tenter un pouvoir. On ne l'écrit QUE si le fichier annonce un
	# pourcentage — sinon la fiche garde le défaut du moteur (50 %), qui n'est pas une donnée du jeu.
	if ai_bit > 0:
		monstre.ai_bit = clampi(ai_bit, 0, 100)


## « Spells(75%):M2 » ou « Spells(50%):M1/C1 » : on attache des sorts du CATALOGUE d20 au niveau
## annoncé, en sautant les placeholders (les sorts sans effet ne servent à rien en combat).
static func _sorts(texte: String, monstre: FicheEntite, notes: PackedStringArray) -> void:
	var re_niveaux := RegEx.create_from_string("[MC](\\d+)")
	for niveau_trouve in re_niveaux.search_all(texte):
		var niveau := niveau_trouve.get_string(1).to_int()
		var pris := 0
		for identifiant in _sorts_du_niveau(niveau):
			if pris >= SORTS_PAR_NIVEAU:
				break
			if not _attacher(monstre, identifiant):
				continue
			pris += 1
		if pris == 0:
			notes.append("« %s » : aucun sort utilisable de niveau %d au catalogue" % [monstre.nom, niveau])
		else:
			notes.append("« %s » : %d sort(s) de niveau %d attaché(s)" % [monstre.nom, pris, niveau])


## Les identifiants des sorts de ce niveau qui ont de VRAIS EFFETS, dans l'ordre alphabétique pour
## que deux imports donnent le même résultat.
static func _sorts_du_niveau(niveau: int) -> PackedStringArray:
	var trouves := PackedStringArray()
	var fichiers := DirAccess.get_files_at(DOSSIER_SORTS)
	fichiers.sort()
	for f in fichiers:
		if not f.ends_with(".tres"):
			continue
		var sort: FicheCapacite = load("%s/%s" % [DOSSIER_SORTS, f])
		if sort == null or sort.unused_placeholder:
			continue
		if sort.niveau_slot != niveau:
			continue
		if sort.effets == null or sort.effets.is_empty():
			continue
		trouves.append(f.trim_suffix(".tres"))
	return trouves


## Le nom français d'un souffle, ou le mot du fichier en minuscules quand la table ne le connaît pas
## (un élément neuf se LIT donc, plutôt que de disparaître en silence).
static func _nom_du_souffle(mot: String) -> String:
	return str(NOMS_DES_SOUFFLES.get(mot, mot.to_lower()))


## Le souffle : une capacité SANS jet de touche, de l'élément annoncé. ⚠️ Le fichier ne donne PAS les
## dégâts du souffle : un souffle qui n'annonce AUCUN élément de dégâts frappe donc « Xd6 », X = la
## moitié du niveau de la créature (demande de l'auteur, 18 déc. 2026). L'ancien repli — les dégâts de
## sa première attaque — donnait des absurdités, un élémentaire d'eau à 5d30.
##
## ⭐⭐⭐ UN MOT DU FICHIER PEUT ÊTRE UN ÉLÉMENT **ET** UN ÉTAT : « Poison » est les deux. L'élément et
## l'état se lisent donc SÉPARÉMENT, et les deux peuvent tomber sur la même fiche :
##   • l'ÉLÉMENT → le type de dégâts (ELEMENTS_DES_SOUFFLES), le magique quand il n'a pas d'équivalent ;
##   • l'ÉTAT    → `ETATS_DES_SOUFFLES` pour ce que le catalogue nomme autrement (« Earth/Stone » dit
##                 `petrified`), sinon le mot lui-même quand c'est un identifiant du catalogue
##                 (« Poison » → poison, « Sleep » → sleep).
static func _souffle(texte: String, c: Dictionary, monstre: FicheEntite,
	notes: PackedStringArray) -> void:
	var re_element := RegEx.create_from_string("\\(\\s*\\d+%\\s*,\\s*(?<element>[^)]+)\\)")
	var trouve := re_element.search(texte)
	var nom_element := "Feu"
	var type_degats: GameConstants.TypeDegats = GameConstants.TypeDegats.FEU
	var etat_du_souffle := ""
	var element_connu := false
	if trouve == null:
		notes.append("« %s » : souffle sans élément lisible : %s" % [monstre.nom, texte])
	else:
		nom_element = trouve.get_string("element").strip_edges()
		if ELEMENTS_DES_SOUFFLES.has(nom_element):
			type_degats = ELEMENTS_DES_SOUFFLES[nom_element]
			element_connu = true
		if ETATS_DES_SOUFFLES.has(nom_element):
			etat_du_souffle = str(ETATS_DES_SOUFFLES[nom_element])
		elif _etat_existe(nom_element.to_lower()):
			# ⭐ « Poison » est les DEUX : un élément (le type de dégâts, ci-dessus) ET un état. Le mot
			# « Sleep », lui, n'est qu'un état. L'un n'empêche pas l'autre.
			etat_du_souffle = nom_element.to_lower()
		if not element_connu and etat_du_souffle.is_empty():
			# ⚠️ Un élément que le moteur ne connaît pas (« Air/Death ») : on ne le perd pas en
			# silence, on le DIT et on retombe sur le magique — la seule valeur qui ne mente pas.
			notes.append("« %s » : élément de souffle « %s » sans équivalent, écrit en magique" % [
				monstre.nom, nom_element])
		# ⭐ Un élément qui n'est QU'un état (le sommeil) n'a AUCUN élément de dégâts : c'est le magique,
		# comme le repli ci-dessus — jamais le FEU par défaut, qui faisait cracher du feu à un
		# élémentaire d'air endormeur.
		if not element_connu:
			type_degats = GameConstants.TypeDegats.MAGIQUE

	var capacite := FicheCapacite.new()
	capacite.nom = "Souffle (%s)" % _nom_du_souffle(nom_element)
	capacite.categorie = "Compétence"
	capacite.cost = GameConstants.AbilityCost.ATWILL
	capacite.cible = GameConstants.Target.ENEMY_GROUP
	capacite.no_attack = true
	# ⭐ Le souffle est une ZONE : un cône de TAILLE_D_UN_SOUFFLE cases qui part de la créature, comme
	# les armes pulse du projet. Sans forme de zone, `range_squares = 0` ne voulait rien dire et le
	# plateau n'avait rien à dessiner.
	capacite.portee = PORTEE_D_UN_SOUFFLE
	capacite.range_squares = CASES_D_UN_SOUFFLE
	capacite.forme_de_zone = FORME_D_UN_SOUFFLE
	capacite.taille_de_zone = TAILLE_D_UN_SOUFFLE
	# ⭐ LES DÉGÂTS : Xd6 quand le souffle ne porte AUCUN état (le feu, le froid, l'air et mort) ; les
	# dégâts de sa première attaque quand un état est le sujet du souffle (le poison, la terre et pierre,
	# le sommeil). ⚠️ C'est bien l'ÉTAT qui décide, pas l'élément : « Poison » EST un élément, et il
	# garde pourtant les dégâts de l'attaque parce qu'il empoisonne.
	var formule := str(c["degats"]).split(" ")[0]
	var note_degats := "on reprend ceux de l'attaque"
	if etat_du_souffle.is_empty():
		formule = "%dd6" % maxi(1, monstre.level / 2)
		note_degats = "il frappe %s, la moitié de son niveau" % formule
	capacite.description = "Souffle de %s.\n(import Wizardry : le fichier ne donne pas les dégâts du souffle — %s)" % [
		_nom_du_souffle(nom_element), note_degats]
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.type_degats = type_degats
	effet.formule = formule
	capacite.effets_hit = [effet]
	if not etat_du_souffle.is_empty():
		# ⭐⭐⭐ L'ÉTAT DU SOUFFLE VIT DANS UN EFFET, lui aussi (18 déc. 2026). ⚠️⚠️ L'ancien champ le posait
		# à 100 % À CHAQUE SOUFFLE, alors que le pourcentage du fichier (« Breath attack(50%, Sleep) ») dit
		# seulement QUAND la créature choisit de souffler — c'est l'AI-bit, pas la chance de l'état. La
		# chance de l'état est donc celle de l'auteur, comme pour toutes les autres attaques spéciales.
		_poser_l_etat_sur_touche(capacite, etat_du_souffle, notes)
		# ⭐ Le NOM français de l'état, pas son identifiant : la fiche se lit à l'écran (« Sommeil »).
		capacite.description += "\nInflige l'état : %s." % Statuts.get_nom(etat_du_souffle)
	monstre.capacites_innées.append(capacite)


## « Regen 4hp per round » : l'état `regeneration` du catalogue, avec un soin à chaque tour.
static func _regeneration(texte: String, monstre: FicheEntite) -> void:
	var re_valeur := RegEx.create_from_string("Regen\\s*(?<valeur>\\d+)\\s*hp")
	var trouve := re_valeur.search(texte)
	var valeur := 1
	if trouve != null:
		valeur = trouve.get_string("valeur").to_int()
	var capacite := FicheCapacite.new()
	capacite.nom = "Regeneration"
	capacite.categorie = "Compétence"
	capacite.cost = GameConstants.AbilityCost.ATWILL
	capacite.cible = GameConstants.Target.SELF
	# ⭐⭐⭐ C'EST UNE CAPACITÉ PASSIVE, PAS UN POUVOIR QU'ON LANCE (décision de l'auteur, 16 déc. 2026 :
	# « pour la régénération, en théorie ce n'est pas une capacité active, c'est censé être une capacité
	# PASSIVE qui restaure X PV chaque round (uniquement sur soi-même) »). Le classeur l'écrit comme une
	# ligne de propriété du monstre (« Regen 10hp per round »), jamais comme une action : le moteur joue
	# donc cet effet au début de CHAQUE tour de son porteur, et lui seul (voir FicheEntite.traiter_debut_tour).
	capacite.type = GameConstants.TypeCapacite.PASSIF
	capacite.description = "Récupère %d PV par tour." % valeur
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.HEAL
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = str(valeur)
	effet.duree_type = GameConstants.EffectDuration.PERMANENT
	effet.declencher_chaque_tour = true
	# ⭐⭐⭐ L'ÉTAT VIT DANS L'EFFET QUI LE DÉCRIT (18 déc. 2026) : c'est cet effet qui porte la force du soin
	# (« 10 PV par tour »), donc c'est lui qui porte l'état — exactement ce que l'ancien champ faisait en
	# prenant le PREMIER effet comme source. ⚠️ Sa chance reste 100 % : une créature régénère à chaque tour,
	# ce n'est pas une infliction qu'on tente.
	effet.statuts_infliges = PackedStringArray(["regeneration"])
	capacite.effets_hit = [effet]
	monstre.capacites_innées.append(capacite)


## « Can steal(50%) » : mécanique que l'auteur n'aime pas, gardée pour RÉFÉRENCEMENT seulement.
static func _vol(texte: String, monstre: FicheEntite) -> void:
	var capacite := FicheCapacite.new()
	capacite.nom = "Can steal"
	capacite.categorie = "Compétence"
	capacite.cost = GameConstants.AbilityCost.NONE
	capacite.unused_placeholder = true
	capacite.description = "Le fichier d'origine dit : %s\n(import Wizardry : mécanique absente du moteur, gardée pour référencement)" % texte
	monstre.capacites_innées.append(capacite)


## « Can call for help(35%) » : le patron d'invocation du classeur existe (IaSpecifiques), mais aucun
## patron nommé ne le déclenche pour ces créatures — on garde la note et on le dit.
static func _appel_a_l_aide(texte: String, monstre: FicheEntite) -> void:
	var capacite := FicheCapacite.new()
	capacite.nom = "Call for help"
	capacite.categorie = "Compétence"
	capacite.cost = GameConstants.AbilityCost.NONE
	capacite.unused_placeholder = true
	capacite.description = "Le fichier d'origine dit : %s\n(import Wizardry : à brancher sur un patron d'invocation)" % texte
	monstre.capacites_innées.append(capacite)


## ==============================================================================
## LES PETITS OUTILS
## ==============================================================================

## ⭐ LA MOYENNE D'UNE NOTATION DE DÉS, comme le SRD l'écrit entre parenthèses : « 4d6+8 » vaut 22.
## C'est ce que le projet affiche déjà partout (« Hit: 4 (1d6 + 1) »), et c'est la valeur des PV.
static func _moyenne_des_des(formule: String) -> int:
	var re := RegEx.create_from_string("(?<nombre>\\d+)d(?<face>\\d+)(?<bonus>[+-]\\d+)?")
	var trouve := re.search(formule)
	if trouve == null:
		return maxi(1, formule.to_int())
	var nombre := trouve.get_string("nombre").to_int()
	var face := trouve.get_string("face").to_int()
	var bonus := 0
	if trouve.get_string("bonus") != "":
		bonus = trouve.get_string("bonus").to_int()
	var total := nombre * face
	var moyenne := int(floor(float(total) / 2.0)) + int(ceil(float(nombre) / 2.0))
	return maxi(1, moyenne + bonus)


## Le NIVEAU d'un monstre, tiré de sa formule de dés de vie : son premier nombre est son nombre de DV
## (« 3d8+2 » donne 3, « 24d4+40 » donne 24). Demande de l'auteur, 18 déc. 2026.
##
## ⚠️⚠️ ON NE PASSE PAS PAR `String.to_int()` : Godot y IGNORE les caractères non numériques, donc
## « 1d2+0 » vaut 120 et « 4+1 » vaudrait 41. La regex prend le nombre ÉCRIT EN TÊTE, et rien d'autre —
## le fichier de Wizardry n'emploie que la forme « NdM+K » (174 créatures sur 174, mesuré), mais une
## formule sans dés (« 8 ») donnerait 8, ce qui est la lecture honnête.
##
## ⭐ Un minimum de 1 : c'est le défaut du moteur (`FicheEntite.level`), et un monstre sans dés de vie
## lisible n'est pas un monstre de niveau zéro.
static func _niveau_des_des(formule: String) -> int:
	var re := RegEx.create_from_string("^\\s*(?<nombre>\\d+)")
	var trouve := re.search(formule)
	if trouve == null:
		return 1
	return maxi(1, trouve.get_string("nombre").to_int())


## Un pourcentage du fichier : « Spells(75%) » rend 75, « Breath attack(85%, Fire) » aussi.
static func _pourcentage(texte: String) -> int:
	var re := RegEx.create_from_string("(?<valeur>\\d+)\\s*%")
	var trouve := re.search(texte)
	if trouve == null:
		return 0
	return trouve.get_string("valeur").to_int()


## Le sprite de cette créature : le nom du fichier, normalisé, sinon la silhouette générique du
## dossier (« Unidentified.png », qui est le sprite du fichier d'origine pour une créature non
## reconnue — exactement ce que ce dossier de monstres est pour le joueur).
static func _sprite(nom: String) -> Texture2D:
	var souhaite := _normaliser(nom)
	for f in DirAccess.get_files_at(DOSSIER_SPRITES):
		if not f.ends_with(".png"):
			continue
		var sans_extension := f.trim_suffix(".png")
		if _normaliser(sans_extension) == souhaite:
			return load("%s/%s" % [DOSSIER_SPRITES, f])
	if ResourceLoader.exists(SPRITE_DEFAUT):
		return load(SPRITE_DEFAUT)
	return _icone()


static func _icone() -> Texture2D:
	if ResourceLoader.exists(ICONE):
		return load(ICONE)
	return null


## « Will o' Wisp », « G'bli Gedook », « LaLa Moo-Moo » : minuscules, sans apostrophe ni tiret,
## sans trait de soulignement et sans espace — c'est ce qui fait rencontrer « Giant_Spider » (le
## fichier de sprite) et « Giant Spider » (le fichier de données).
static func _normaliser(nom: String) -> String:
	var sortie := nom.to_lower()
	for a_retirer in ["_", " ", "'", "-", "."]:
		sortie = sortie.replace(a_retirer, "")
	return sortie


## L'identifiant d'un nom de créature, celui du fichier .tres.
static func _slug(nom: String) -> String:
	var sortie := nom.to_lower().strip_edges()
	for a_retirer in ["'", ",", ".", "(", ")"]:
		sortie = sortie.replace(a_retirer, "")
	sortie = sortie.replace("-", "_")
	while sortie.contains("  "):
		sortie = sortie.replace("  ", " ")
	return sortie.replace(" ", "_")


## L'état est-il au catalogue ? On le demande aux STATUTS, jamais à une liste écrite ici.
static func _etat_existe(identifiant: String) -> bool:
	for statut in Statuts.get_tous():
		if statut.id == identifiant:
			return true
	return false


## Attache un sort du catalogue par son identifiant, une seule fois par fiche.
static func _attacher(monstre: FicheEntite, identifiant: String) -> bool:
	var chemin := "%s/%s.tres" % [DOSSIER_SORTS, identifiant]
	if not ResourceLoader.exists(chemin):
		return false
	var sort: FicheCapacite = load(chemin)
	if sort == null:
		return false
	if monstre.capacites_innées.has(sort):
		return false
	monstre.capacites_innées.append(sort)
	return true


## Le petit texte qui accompagne la fiche, pour que le fichier d'origine ne soit jamais perdu.
static func _resume(c: Dictionary) -> String:
	var morceaux := PackedStringArray()
	var nombre_d_attaques := str(c["degats"]).split(" ").size()
	morceaux.append("Import Wizardry V : PV %s (fidèle), AC %d du fichier (convertie par 20 - AC), ToHit +%d, %s." % [
		c["hp"], int(c["ac"]), int(c["tohit"]),
		"%d attaques" % nombre_d_attaques if nombre_d_attaques > 1 else "1 attaque"])
	# ⚠️⚠️ LA CLÉ EST `magic_resist` DEPUIS LE 17 DÉC. 2026 (le parseur écrivait `mr_dis`, un nom qui
	# laissait croire à la dissimulation — c'était l'erreur de lecture que l'auteur a corrigée). Cette
	# ligne est restée sur l'ancienne clé et faisait échouer CHAQUE fiche à sa description : « Invalid
	# access to property or key 'mr_dis' ». Mesuré le 18 déc. 2026 en fabriquant les 174 fiches en
	# mémoire — la description n'est qu'un texte, mais l'erreur arrêtait la conversion.
	morceaux.append("MagicResist du fichier : %s (le premier chiffre est la RM, le second la résistance aux états)." % c["magic_resist"])
	if not str(c["inconnu"]).is_empty():
		morceaux.append("Nom d'origine non identifié : %s." % c["inconnu"])
	if not str(c["sur_touche"]).is_empty():
		morceaux.append(c["sur_touche"])
	for note in c["speciales"]:
		morceaux.append(str(note))
	return "\n".join(morceaux)


static func _rapport(ecrits: PackedStringArray, proteges: PackedStringArray,
	notes: PackedStringArray, erreurs: PackedStringArray, recenses: Dictionary) -> Dictionary:
	return {
		"ecrits": ecrits,
		"proteges": proteges,
		"notes": notes,
		"erreurs": erreurs,
		"recenses": recenses,
	}
