class_name DefinitionRace
extends Resource

## Définition d'une race, côté MOTEUR : modificateurs de caractéristiques, résistances de base,
## talents raciaux (par identifiant, le data les résoudra), immunités, et — si elle le veut — les
## classes qu'elle accepte d'embrasser et son plafond de niveau.
##
## ⭐ Les valeurs sont construites en code (Engine/fiches/definitions_personnage.gd), et un fichier de
## Resources/Races REMPLACE cette construction : ce que le .tres écrit est ce que le jeu lit.

@export var id: GameConstants.Races = GameConstants.Races.ALL
## Le nom de la race, tel que le joueur le lit (création de personnage, fiche).
@export var nom: String = "Inconnue"
## Le système de règles avec lequel cette race se joue : c'est celui du JEU
## (GameConstants.SYSTEME_DE_REGLES), et une définition d'un autre système ne doit pas être
## utilisée — ses valeurs ne veulent pas dire la même chose. C'est ce champ qui permet de trier
## les races jouables (voir DefinitionsPersonnage.get_races_du_systeme).
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## Modificateurs appliqués à la création : { "force": +1, "constitution": -1, ... }
##
## ⭐ FORME : `{ String: int }`
##    • CLÉ — le nom d'une caractéristique (`GameConstants.CARACTERISTIQUES` : « force »,
##      « dexterite », « constitution », « intelligence », « sagesse », « charisme »…).
##    • VALEUR — le modificateur, un int (peut être négatif).
##    • Exemple : `{ "force": 1, "constitution": -1 }`
@export var modificateurs: Dictionary = {}
## ⭐⭐⭐ COMBIEN DE CASES CETTE RACE PARCOURT DANS SON TOUR (21 déc. 2026, demande de l'auteur : « ajoute aux
## définitions de race la variable deplacement_base avec une valeur de 6 par defaut (c'est elle en théorie qui règle le
## déplacement de l'entité en mode tactique et strategique) »).
##
## ⚠️⚠️ C'EST LA **BASE**, ET ELLE EST LUE EN DIRECT (voir `FicheEntite.get_vitesse_cases_totale`) : à elle s'ajoutent
## le modificateur de la CLASSE (`DefinitionClasse.modificateur_deplacement`), puis ce que les OBJETS et les EFFETS y
## mettent (`Object.modificateur_deplacement`, et `boost->vitesse_cases` pour un état comme « Hâte »).
##
## ⚠️ « 0 » VEUT DIRE « JE NE DIS RIEN », comme partout dans ce projet : la fiche retombe alors sur le pas de départ du
## jeu (`GameConstants.CASES_DE_MOUVEMENT_PAR_DEFAUT`), et une race qui ne dit rien ne change donc rien. ⚠️ Et une fiche
## qui déclare sa PROPRE `vitesse_cases` (un monstre, un personnage taillé à la main) parle avant sa race — le
## spécifique prime sur le général, comme pour les résistances.
@export var deplacement_base: int = 6
## Résistances de base par type de dégâts : { GameConstants.TypeDegats.FEU: 20, ... }.
## AU-DELÀ de 100 %, la race SE NOURRIT de l'élément (un élémentaire du feu porte 150 en
## Feu : il encaisse la moitié et rend l'autre en PV). Il n'y a pas de champ « absorption » :
## absorber est exactement ce que fait une résistance supérieure à 100.
##
## ⭐ FORME : `{ GameConstants.TypeDegats: int }`
##    • CLÉ — un type de dégâts de l'énuméré, écrit par son NOM dans l'inspecteur (FEU, FROID,
##      POISON, NECROTIQUE…). Une seule clé par type qui compte.
##    • VALEUR — la résistance, un int EN POUR CENT : 50 = la moitié encaissée, 100 = immunité,
##      **150 = la race SE NOURRIT de l'élément** (voir le paragraphe du dessus).
##    • Exemple : `{ GameConstants.TypeDegats.FEU: 150, GameConstants.TypeDegats.POISON: 100 }`
@export var resistances: Dictionary = {}
## Bonus de compétence que la race apporte : { "perception": 1, "desamorcage": 2, ... }.
## Ils s'AJOUTENT à ceux de la classe (voir FicheEntite.appliquer_competences_de_naissance).
##
## ⭐ FORME : `{ String: int }`
##    • CLÉ — l'identifiant de la compétence (`GameConstants.COMPETENCES` : « perception »,
##      « desamorcage », « discretion »…).
##    • VALEUR — le bonus, un int (peut être négatif).
##    • Exemple : `{ "perception": 1, "desamorcage": 2 }`
@export var competences: Dictionary = {}
## Les ÉTATS auxquels cette race est INSENSIBLE : l'immunité au sommeil d'un elfe, celle au poison
## d'un mort-vivant. Ce sont les identifiants du catalogue `Statuts` (« sleep », « poison »,
## « paralysis », « charmed »…), le MÊME vocabulaire que FicheCapacite.statuts_immunises et
## FicheEntite.statuts_immunises.
##
## ⚠️ Elle est lue EN DIRECT par FicheEntite.get_immunites() : il n'y a donc rien à appliquer à la
## création, et une retouche de ce fichier profite AUSSI aux personnages déjà créés.
@export var statuts_immunises: PackedStringArray = []
## ⭐⭐⭐⭐⭐ LE BONUS DE SAUVEGARDE CONTRE CERTAINS TYPES, DU CÔTÉ DE LA RACE (25 déc. 2026 — demande de l'auteur : « on
## avait aussi ce champ type dans la définition de classe (de paire avec "bonus sauvegarde contre"), mais pas dans la
## définition de race »). Un elfe « +2 contre les charmes », un nain « +2 contre le poison » : c'est un trait d'ESPÈCE,
## écrit ici et nulle part ailleurs.
##
## ⭐ C'EST LE MÊME BONUS QUE CELUI DE LA CLASSE ET DES OBJETS, ET IL S'ADDITIONNE À EUX : la fiche les compte ensemble
## au moment du jet (`FicheEntite.get_bonus_de_sauvegarde_contre`), avec la même comparaison de types. Un elfe guerrier
## dont la classe protège aussi des charmes reçoit donc les DEUX — comme un anneau s'ajoute à une classe.
##
## ⚠️ « 0 » VEUT DIRE « LA RACE NE DIT RIEN », comme partout dans ce projet : une race qui n'écrit pas ce champ ne
## change rien du tout, et aucune des races d'aujourd'hui ne le déclare.
@export var bonus_sauvegarde_contre: int = 0
## LES TYPES que `bonus_sauvegarde_contre` (juste au-dessus) vise — les mêmes mots que les effets, la classe et les
## objets : identifiants d'ÉTATS du catalogue (« sleep », « poison »), types de dégâts (« feu », « froid ») et mots
## libres (« spell », « psychique »…). ⚠️ Lus en MINUSCULES, sans espaces autour, et une LISTE VIDE vaut « contre tout »
## (voir `ReglesD20.les_types_se_recoupent`).
##
## ⭐⭐⭐⭐⭐ LE MENU EST CELUI DES EFFETS, RECOPIÉ EN ENTIER, LES DEUX MOITIÉS À LA SUITE (25 déc. 2026) : les 29 mots du
## moteur (`GameConstants.TYPES_D_EFFET`), puis les identifiants d'ÉTATS du catalogue — l'union faisant 62 aujourd'hui.
## ⚠️⚠️ UNE RECOPIE, ET NON UN MENU CALCULÉ : l'inspecteur de Godot ne lit que l'annotation (voir la longue explication
## de `FicheCapacite.types`), et `Tests/test_types_d_effet.gd` réclame l'identifiant manquant dans les cinq menus.
@export_enum("tranchant", "perforant", "contondant", "feu", "froid", "acide", "electricite", "force", "magique",
	"sacre", "necrotique", "soin", "poison", "physique", "energie", "eau", "terre", "air", "gravite", "lumiere",
	"psychique", "bio", "mechanique", "mort_vivant", "destruction", "arme", "sonique", "spell", "objet",
	"blessing", "blur", "concealed", "defense", "flameskin", "haste", "hidden", "plot", "rage", "regeneration",
	"reinforced", "shield", "stoneskin", "ashes", "blind", "charmed", "confused", "curse", "dead", "disease",
	"disease_con", "fear", "level_drained", "ongoing", "paralysis", "petrified", "sealed", "sleep", "slow",
	"state_script_1", "state_script_2", "stun", "weaken") var types_sauvegarde: Array[String] = []
## Identifiants des capacités raciales (« Resources/Powers/<système>/<id>.tres »), résolus à la
## création par FicheEntite.appliquer_race() : c'est par elles qu'une espèce porte un don, une
## résistance ou une immunité — un elfe qui ne dort pas, un nain qui résiste au poison.
##
## ⚠️ Un identifiant introuvable est signalé et laissé de côté : une race a le droit de nommer un
## pouvoir qui n'existe pas encore.
@export var talents: Array[String] = []
## ⭐ LES CAPACITÉS QUE LA RACE DONNE, EN DIRECT — dons, traits, SORTS MINEURS : « un gnome connaît
## Illusion mineure, quelle que soit sa classe ». Ce sont de vraies ressources, et non des
## identifiants : une race peut donc donner une capacité rangée n'importe où, y compris dans le
## catalogue d'un AUTRE système que ses pouvoirs — là où `talents` passe par CatalogueCapacites, qui
## ne fouille que Resources/Powers (voir CatalogueCapacites.DOSSIER_RACINE).
##
## Elles rejoignent `FicheEntite.talents_race`, le conteneur des capacités qui viennent de l'ESPÈCE :
## un don PASSIF y agit en permanence, un don ACTIF s'y lance — et la classe n'y est pour rien, ce
## qui est exactement leur raison d'être.
@export var capacites: Array[FicheCapacite] = []
## ⭐ LES CARACTÉRISTIQUES QUE CETTE RACE N'A PAS — elles valent 0, QUEL QUE SOIT le mode de création.
##
## Un cyborg du d100 n'a ni Intelligence ni Mental : il n'a pas « 4 moins quelque chose », il n'en a
## AUCUNE. Sans cette liste, une répartition partirait de la base (8 ou 4) et un tirage lui donnerait
## un vrai score — deux façons de lui inventer un esprit.
##
## ⭐ FORME : `Array[String]`, les MÊMES noms que les clés de `modificateurs` ci-dessus.
##    • Exemple : `["intelligence", "mental"]` (le cyborg : 0 Int, 0 Men)
## ⚠️ C'est une règle de la RACE, lue en direct par la création (CreationPersonnage.get_stats_finales)
## ET à l'application (FicheEntite.appliquer_race) : rien à écrire dans une classe ni dans une partie.
@export var sans_caracteristiques: Array[String] = []
## ⭐⭐⭐ LES DÉS DE VIE QUE LA RACE APPORTE (demande de l'auteur, 9 déc. 2026) : une race
## « puissante » commence avec des dés de vie EN PLUS de ceux de sa classe.
##
## ⭐ FORME : la notation des dés du moteur (« 4d8 », « 2d6+1d8 » — les mêmes écritures que
## `DefinitionClasse.de_vie`). Vide = aucune, et c'est le cas de toutes les races d'aujourd'hui.
##
## ⚠️⚠️ CES DÉS SONT DES NIVEAUX, ET LA CONSTITUTION LES COMPTE COMME TELS : un guerrier de niveau 1
## d'une race à « 4d8 » reçoit 4d8 (la race) + 1d10 (sa classe) + 5 × son modificateur de
## Constitution — « comme s'il était niveau 5 » (voir FicheEntite.get_niveaux_de_race).
## ⚠️ Ils sont LANCÉS une fois, à la création, et leur somme entre dans la BASE des PV : le champ
## `pv_max` porte donc la somme de TOUS les dés de vie, ceux de la classe comme ceux de la race.
## ⚠️ Ils ne changent PAS le niveau du personnage : ni ses tables de classe, ni ses capacités, ni ce
## qu'il coûte à monter. Ils ne comptent que là où la Constitution se multiplie par le niveau.
@export var dv_race: String = ""
## ⭐⭐⭐ LE BONUS DE PV PAR NIVEAU DE LA RACE (demande de l'auteur, 9 déc. 2026) : les variantes de
## nains qui reçoivent « +1 PV par niveau ».
##
## ⭐ FORME : une FORMULE évaluée À LA LECTURE, qui connaît `niveau` et `demi_niveau` (voir Formules,
## le point unique des formules du jeu). « niveau » vaut donc +1 par niveau, « 2*niveau » en vaut
## deux, et « min(3, niveau) » s'arrête à trois.
##
## ⚠️ ELLE EST RELUE À CHAQUE FOIS, comme la part de Constitution : un niveau gagné, ou une formule
## retouchée dans ce fichier, et le maximum suit — même sur un personnage déjà créé.
## ⚠️ ELLE DONNE DE LA PLACE, PAS DES SOINS : le maximum monte, et les PV actuels ne suivent qu'à la
## montée de niveau (voir FicheEntite.augmenter_niveau).
@export var pv_bonus: String = ""
## Les classes que CETTE race accepte d'embrasser. Vide = toutes. ⚠️ C'est SA règle, écrite ici et
## nulle part ailleurs : aucune configuration de partie ne restreint ni ne libère une race.
@export var classes_autorisees: Array[GameConstants.Classes] = []
## Le niveau au-delà duquel cette race ne monte plus (0 = aucun). Même principe : c'est le fichier
## de la race qui décide, et quand la CLASSE a aussi un plafond (DefinitionClasse.niveau_max), le
## plus bas des deux s'applique.
@export var niveau_max: int = 0

## ⚠️ Pour RETIRER une race du jeu, ne commente JAMAIS son entrée dans l'énuméré (les valeurs
## sont séquentielles et les sauvegardes stockent l'index) : mets-la ici à `false`. Elle garde
## son identifiant et ses valeurs, mais disparaît des listes proposées.
@export var disponible: bool = true

## ⭐ LA PROPOSITION AU JOUEUR — à ne pas confondre avec `disponible` juste au-dessus :
##   • `disponible = false` → la race QUITTE LE JEU : elle n'existe plus pour personne ;
##   • `proposable = false` → la race EXISTE (le bestiaire s'en sert, une fiche la nomme) mais ne
##     se propose JAMAIS à la création.
##
## C'est le cas de la race MONSTRE : les créatures la portent pour leurs traits et leurs
## résistances, et l'écran de création n'en veut pas. Voir CreationPersonnage.get_races_jouables.
@export var proposable: bool = true


## Cette race peut-elle embrasser cette classe ?
func autorise(classe: GameConstants.Classes) -> bool:
	if classes_autorisees.is_empty():
		return true
	return classe in classes_autorisees


func get_modificateur(nom_stat: String) -> int:
	return int(modificateurs.get(nom_stat, 0))


## Cette race a-t-elle cette caractéristique ? Faux pour celles qu'elle déclare NE PAS avoir
## (`sans_caracteristiques`) : elles valent alors 0, et aucun modificateur ne les relève.
func n_a_pas(nom_stat: String) -> bool:
	return nom_stat in sans_caracteristiques


## Bonus de cette race dans une compétence ("perception", "desamorcage", "crochetage").
## 0 quand elle n'y touche pas.
func get_competence(nom_competence: String) -> int:
	return int(competences.get(nom_competence, 0))


func get_resume() -> String:
	var morceaux := PackedStringArray()
	morceaux.append(nom)
	if not modificateurs.is_empty():
		var mods := PackedStringArray()
		for stat in modificateurs:
			var valeur := int(modificateurs[stat])
			if valeur != 0:
				mods.append("%s %s" % [stat, GameConstants.formater_modificateur(valeur)])
		morceaux.append(", ".join(mods))
	# Les caractéristiques qu'elle n'a PAS (0, quel que soit le mode de création) : on le dit, sans
	# quoi sa fiche afficherait un 0 sans que rien n'explique d'où il vient.
	if not sans_caracteristiques.is_empty():
		morceaux.append("sans " + ", ".join(sans_caracteristiques))
	# Les dés de vie que la race apporte, et ses PV par niveau (voir les deux champs plus haut) : ce
	# sont eux qui expliquent des PV qu'aucune classe ne donne.
	if not dv_race.strip_edges().is_empty():
		morceaux.append("dés de vie " + dv_race.strip_edges())
	if not pv_bonus.strip_edges().is_empty():
		morceaux.append("PV bonus " + pv_bonus.strip_edges())
	if not competences.is_empty():
		var comps := PackedStringArray()
		for nom_competence in competences:
			var bonus := int(competences[nom_competence])
			if bonus != 0:
				comps.append("%s %s" % [nom_competence, GameConstants.formater_modificateur(bonus)])
		if not comps.is_empty():
			morceaux.append("compétences " + ", ".join(comps))
	if not resistances.is_empty():
		var res := PackedStringArray()
		for type_degat in resistances:
			res.append("%s %d%%" % [GameConstants.get_nom_type_degats(type_degat), int(resistances[type_degat])])
		morceaux.append("rés. " + ", ".join(res))
	if not statuts_immunises.is_empty():
		# Les identifiants du catalogue portent déjà leur nom : « sleep » se lit « Sommeil ».
		var immunos := PackedStringArray()
		for identifiant: String in statuts_immunises:
			immunos.append(Statuts.get_nom(identifiant))
		morceaux.append("insensible à " + ", ".join(immunos))
	if not capacites.is_empty():
		# Les capacités données en direct (voir `capacites`) : elles se lisent par leur NOM, c'est
		# tout ce que la fiche a besoin de dire d'elles.
		var dons := PackedStringArray()
		for capacite in capacites:
			if capacite != null:
				dons.append(capacite.nom)
		if not dons.is_empty():
			morceaux.append("dons : " + ", ".join(dons))
	if degree_restriction():
		var noms := PackedStringArray()
		for classe in classes_autorisees:
			noms.append(DefinitionsPersonnage.nom_de_classe(classe))
		morceaux.append("classes : " + ", ".join(noms))
	if niveau_max > 0:
		morceaux.append("niveau max %d" % niveau_max)
	return " · ".join(morceaux)


func degree_restriction() -> bool:
	return not classes_autorisees.is_empty()
