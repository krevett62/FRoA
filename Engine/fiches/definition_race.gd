@tool
class_name DefinitionRace
extends Resource


## Menus que cette définition propose à l'éditeur, calculés depuis leur catalogue : le script est `@tool` pour
## cela, sinon l'inspecteur ne construit pas son instance et n'appelle jamais cette fonction — les champs
## ci-dessous n'auraient alors aucun menu.
##
## Trois catalogues : les TYPES du bonus de sauvegarde (`Statuts.get_vocabulaire_du_bonus_de_sauvegarde`), les
## FAMILLES D'ARMES enseignées (`GameConstants.CATEGORIES_D20`) et les CARACTÉRISTIQUES absentes
## (`sans_caracteristiques`). Voir `MenusDeLInspecteur`.
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"bonus_sauvegarde_contre":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_vocabulaire_du_bonus_de_sauvegarde())
		"armes_maitrisees":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CATEGORIES_D20)
		# L'immunité d'une espèce parle le vocabulaire des ÉTATS, pas celui des types : « sleep » pour un elfe,
		# « poison » pour un mort-vivant — des identifiants de `Statuts`, jamais un type de dégâts.
		"statuts_immunises":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		# Les caractéristiques qu'elle n'a pas : le menu vient du SYSTÈME de la race, comme les points à
		# répartir d'une montée de niveau (`FicheEntite._ouvrir_un_choix` demande la même liste). Un cyborg
		# du d100 n'a donc que les six du d100, jamais un mot du d20.
		"sans_caracteristiques":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_stats_du_systeme(int(systeme)))
		# Les clés des dictionnaires d'une race, nommées par leur catalogue : modificateurs et compétences
		# parlent les mots du catalogue, les résistances les TYPES DE DÉGÂTS — dont les clés s'écrivent en
		# CHIFFRES dans les fiches (« 3 » est Feu). Le menu les nomme (« feu », « poison »).
		"modificateurs":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_stats_du_systeme(int(systeme)))
		"competences":
			MenusDeLInspecteur.completer_le_menu(propriete, Competences.get_ids_du_systeme(int(systeme)))
		"resistances":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_noms_des_types_de_degats())

## Définition d'une race, côté MOTEUR : modificateurs de caractéristiques, résistances de base,
## talents raciaux (par identifiant), immunités, classes acceptées et plafond de niveau.
##
## Les valeurs sont construites en code (Engine/fiches/definitions_personnage.gd), et un fichier de
## Resources/Races REMPLACE cette construction : ce que le .tres écrit est ce que le jeu lit.

@export var id: GameConstants.Races = GameConstants.Races.ALL
## Le nom de la race, tel que le joueur le lit (création de personnage, fiche).
@export var nom: String = "Inconnue"
## Le système de règles avec lequel cette race se joue : c'est celui du JEU
## (GameConstants.SYSTEME_DE_REGLES), et une définition d'un autre système ne doit pas être utilisée —
## ses valeurs ne veulent pas dire la même chose. Sert à trier les races jouables
## (voir DefinitionsPersonnage.get_races_du_systeme).
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## Modificateurs appliqués à la création : { "force": +1, "constitution": -1, ... }
##
## FORME : `{ String: int }` — CLÉ = un nom de `GameConstants.CARACTERISTIQUES` (« force »,
## « dexterite », « constitution », « intelligence », « sagesse », « charisme »…), VALEUR = le
## modificateur, un int (peut être négatif).
@export var modificateurs: Dictionary[String, int] = {}
## Combien de cases cette race parcourt dans son tour.
##
## C'est la BASE, lue en direct (voir `FicheEntite.get_vitesse_cases_totale`) : s'y ajoutent le
## modificateur de la CLASSE (`DefinitionClasse.modificateur_deplacement`), puis ce que les OBJETS et les
## EFFETS y mettent (`Object.modificateur_deplacement`, `boost->vitesse_cases` pour un état comme « Hâte »).
##
## « 0 » veut dire « je ne dis rien » : la fiche retombe sur `GameConstants.CASES_DE_MOUVEMENT_PAR_DEFAUT`.
## Une fiche qui déclare sa PROPRE `vitesse_cases` (monstre, personnage taillé à la main) parle avant sa race.
@export var deplacement_base: int = 6
## Résistances de base par type de dégâts : { GameConstants.TypeDegats.FEU: 150, ... }.
## AU-DELÀ de 100 %, la race SE NOURRIT de l'élément (un élémentaire du feu porte 150 en Feu : il
## encaisse la moitié et rend l'autre en PV). Il n'y a pas de champ « absorption » : absorber est
## exactement ce que fait une résistance supérieure à 100.
##
## FORME : `{ GameConstants.TypeDegats: int }` — CLÉ = un type de dégâts de l'énuméré, écrit par son NOM
## dans l'inspecteur (FEU, FROID, POISON, NECROTIQUE…), une seule clé par type ; VALEUR = la résistance
## en POUR CENT (50 = la moitié encaissée, 100 = immunité, 150 = la race se nourrit de l'élément).
## Le menu nomme les clés.
@export var resistances: Dictionary[int, int] = {}
## Bonus de compétence que la race apporte : { "perception": 1, "desamorcage": 2, ... }.
## Ils s'AJOUTENT à ceux de la classe (voir FicheEntite.appliquer_competences_de_naissance).
##
## FORME : `{ String: int }` — CLÉ = un identifiant de `GameConstants.COMPETENCES` (« perception »,
## « desamorcage », « discretion »…), VALEUR = le bonus, un int (peut être négatif).
@export var competences: Dictionary[String, int] = {}
## Les familles d'armes que cette race sait manier : les mots de `GameConstants.CATEGORIES_D20`, les
## mêmes qu'une ARME (`FicheItem.d20_categories`) et qu'un EFFET qui enseigne (`EffetCapacite.categories`).
##
## Elle S'AJOUTE à celle de la classe, sans jamais la remplacer : `FicheEntite.get_familles_d_armes_maitrisees`
## fait l'UNION des TROIS sources (classe, race, effets), lue par les écrans et par
## `get_ajustement_de_maitrise_de_l_arme`. C'est seulement quand cette union est VIDE que le personnage ne
## sait rien manier (`FicheEntite.maitrise_la_famille_d_arme`).
##
## Une arme sans famille est TOUJOURS maniée. Une liste VIDE veut dire « cette race n'enseigne rien » (défaut).
@export var armes_maitrisees: Array[String] = []
## Les ÉTATS auxquels cette race est INSENSIBLE : l'immunité au sommeil d'un elfe, celle au poison
## d'un mort-vivant. Ce sont les identifiants du catalogue `Statuts` (« sleep », « poison »,
## « paralysis », « charmed »…), le MÊME vocabulaire que EffetCapacite.statuts_immunises et
## FicheEntite.statuts_immunises.
##
## Lue EN DIRECT par FicheEntite.get_immunites() : rien à appliquer à la création, et une retouche de ce
## fichier profite AUSSI aux personnages déjà créés.
@export var statuts_immunises: PackedStringArray = []
## Le bonus de sauvegarde contre certains types, du côté de la race : un elfe « +2 contre les charmes »,
## un nain « +2 contre le poison ».
##
## C'est le même bonus que celui de la classe et des objets, et il S'ADDITIONNE à eux : la fiche les compte
## ensemble au moment du jet (`FicheEntite.get_bonus_de_sauvegarde_contre`). Un dictionnaire VIDE veut dire
## « la race ne dit rien ».
##
## FORME : `{ String: int }` — CLÉ = le type VISÉ, VALEUR = son MONTANT, signe compris. Les clés sont les
## identifiants d'ÉTATS du catalogue (« sleep », « poison »), les types de dégâts (« feu », « froid ») et des
## mots libres (« spell », « psychique »…), plus `tout` (`GameConstants.MOT_DE_TOUS_LES_TYPES`) pour « contre
## TOUTES les sauvegardes ». Comparés en MINUSCULES par `ReglesD20.le_bonus_contre_types`. Le menu se calcule
## depuis le catalogue (`Statuts.get_vocabulaire_du_bonus_de_sauvegarde`) : voir `MenusDeLInspecteur`.
@export var bonus_sauvegarde_contre: Dictionary[String, int] = {}
## Identifiants des capacités raciales (« Resources/Powers/<système>/<id>.tres »), résolus à la
## création par FicheEntite.appliquer_race() : c'est par elles qu'une espèce porte un don, une
## résistance ou une immunité.
##
## Un identifiant introuvable est signalé et laissé de côté : une race a le droit de nommer un pouvoir
## qui n'existe pas encore.
@export var talents: Array[String] = []
## Les capacités que la race donne, en direct — dons, traits, SORTS MINEURS. Ce sont de vraies
## ressources, et non des identifiants : une race peut donc donner une capacité rangée n'importe où, y
## compris dans le catalogue d'un AUTRE système que ses pouvoirs — là où `talents` passe par
## CatalogueCapacites, qui fouille les DEUX arbres (Powers et Spells : voir CatalogueCapacites.DOSSIERS_RACINES).
##
## Elles rejoignent `FicheEntite.talents_race`, le conteneur des capacités qui viennent de l'ESPÈCE :
## un don PASSIF y agit en permanence, un don ACTIF s'y lance.
@export var capacites: Array[FicheCapacite] = []
## Les caractéristiques que cette race n'a pas : elles valent 0, QUEL QUE SOIT le mode de création
## (un cyborg du d100 n'a ni Intelligence ni Mental). Sans cette liste, une répartition partirait de la
## base (8 ou 4) et un tirage lui donnerait un vrai score.
##
## FORME : `Array[String]`, les MÊMES noms que les clés de `modificateurs` ci-dessus —
## exemple : `["intelligence", "mental"]`.
## Règle de la RACE, lue en direct par la création (CreationPersonnage.get_stats_finales) ET à
## l'application (FicheEntite.appliquer_race) : rien à écrire dans une classe ni dans une partie.
@export var sans_caracteristiques: Array[String] = []
## Les dés de vie que la race apporte : une race « puissante » commence avec des dés de vie EN PLUS de
## ceux de sa classe.
##
## FORME : la notation des dés du moteur (« 4d8 », « 2d6+1d8 », comme `DefinitionClasse.de_vie`).
## Vide = aucune.
##
## Ces dés sont des NIVEAUX, comptés par la Constitution (voir FicheEntite.get_niveaux_de_race) : un
## guerrier de niveau 1 d'une race à « 4d8 » reçoit 4d8 + 1d10 + 5 × son modificateur de Constitution.
## Ils sont LANCÉS une fois à la création, et `pv_max` porte la somme de TOUS les dés de vie. Ils ne
## changent PAS le niveau du personnage : ils ne comptent que là où la Constitution se multiplie par lui.
@export var dv_race: String = ""
## Le bonus de PV par niveau de la race : les variantes de nains qui reçoivent « +1 PV par niveau ».
##
## FORME : une FORMULE évaluée à la lecture, qui connaît `niveau` et `demi_niveau` (voir Formules, le
## point unique des formules du jeu) — « niveau » vaut +1 par niveau, « 2*niveau » deux, et
## « min(3, niveau) » s'arrête à trois.
##
## Relue à chaque fois, comme la part de Constitution : un niveau gagné ou une formule retouchée dans ce
## fichier et le maximum suit, même sur un personnage déjà créé. Elle donne de la place, pas des soins :
## les PV actuels ne suivent qu'à la montée de niveau (voir FicheEntite.augmenter_niveau).
@export var pv_bonus: String = ""
## L'armure naturelle de la race : les écailles d'un dragon, la peau de pierre d'un golem, une défense
## qui vient de l'ESPÈCE et non d'une pièce d'équipement.
##
## Relue à chaque fois, comme les immunités de la race et son déplacement : rien n'est gravé à la
## création, donc une retouche de ce fichier profite AUSSI aux personnages déjà créés — et un monstre
## importé, qui n'appelle jamais `appliquer_race()`, en profite pareil.
##
## « 0 » veut dire « je ne dis rien ». N'entre que dans la CA du d20 (`FicheEntite.get_stat_totale`, à
## côté de la Dextérité) : le d100 a `bonus_classe_armure` et un monstre écrit sa CA finale dans sa fiche.
@export var classe_armure_naturelle: int = 0
## Les classes que CETTE race accepte d'embrasser. Vide = toutes. C'est SA règle : aucune
## configuration de partie ne restreint ni ne libère une race.
@export var classes_autorisees: Array[GameConstants.Classes] = []
## Le niveau au-delà duquel cette race ne monte plus (0 = aucun). Quand la CLASSE a aussi un plafond
## (DefinitionClasse.niveau_max), le plus bas des deux s'applique.
@export var niveau_max: int = 0

## Pour RETIRER une race du jeu, ne commente JAMAIS son entrée dans l'énuméré (les valeurs sont
## séquentielles et les sauvegardes stockent l'index) : mets-la ici à `false`. Elle garde son
## identifiant et ses valeurs, mais disparaît des listes proposées.
@export var disponible: bool = true

## La proposition au joueur, à ne pas confondre avec `disponible` juste au-dessus :
##   • `disponible = false` → la race QUITTE LE JEU : elle n'existe plus pour personne ;
##   • `proposable = false` → la race EXISTE (le bestiaire s'en sert) mais ne se propose JAMAIS à la
##     création.
##
## C'est le cas de la race MONSTRE. Voir CreationPersonnage.get_races_jouables.
@export var proposable: bool = true


## Cette race peut-elle embrasser cette classe ?
func autorise(classe: GameConstants.Classes) -> bool:
	if classes_autorisees.is_empty():
		return true
	return classe in classes_autorisees


func get_modificateur(nom_stat: String) -> int:
	return int(modificateurs.get(nom_stat, 0))


## Cette race a-t-elle cette caractéristique ? Faux pour celles de `sans_caracteristiques` : elles
## valent alors 0, et aucun modificateur ne les relève.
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
	# Les caractéristiques qu'elle n'a pas (0, quel que soit le mode de création) : on le dit, sinon sa
	# fiche afficherait un 0 sans que rien n'explique d'où il vient.
	if not sans_caracteristiques.is_empty():
		morceaux.append(Traduction.texte("RACE_RESUME_TEXT_3") + ", ".join(sans_caracteristiques))
	# Les dés de vie que la race apporte, et ses PV par niveau (voir les deux champs plus haut) : ce
	# sont eux qui expliquent des PV qu'aucune classe ne donne.
	if not dv_race.strip_edges().is_empty():
		morceaux.append(Traduction.texte("RACE_RESUME_TEXT_DES_VIE") + dv_race.strip_edges())
	if not pv_bonus.strip_edges().is_empty():
		morceaux.append(Traduction.texte("RACE_RESUME_TEXT_PV_BONUS") + pv_bonus.strip_edges())
	if not competences.is_empty():
		var comps := PackedStringArray()
		for nom_competence in competences:
			var bonus := int(competences[nom_competence])
			if bonus != 0:
				comps.append("%s %s" % [nom_competence, GameConstants.formater_modificateur(bonus)])
		if not comps.is_empty():
			morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_COMPETENCES") + ", ".join(comps))
	if not resistances.is_empty():
		var res := PackedStringArray()
		for type_degat in resistances:
			res.append("%s %d%%" % [GameConstants.get_nom_type_degats(type_degat), int(resistances[type_degat])])
		morceaux.append(Traduction.texte("RACE_RESUME_TEXT_RES") + ", ".join(res))
	if not statuts_immunises.is_empty():
		# Les identifiants du catalogue portent déjà leur nom : « sleep » se lit « Sommeil ».
		var immunos := PackedStringArray()
		for identifiant: String in statuts_immunises:
			immunos.append(Statuts.get_nom(identifiant))
		morceaux.append(Traduction.texte("RACE_RESUME_TEXT_INSENSIBLE") + ", ".join(immunos))
	# Le bonus de sauvegarde conditionnel : « sauvegarde +2 contre Peur ». La phrase est écrite par le CATALOGUE
	# (`Statuts.formater_le_bonus_contre`), qui sait nommer un type ; un dictionnaire VIDE rend une chaîne vide
	# et n'ajoute donc aucune ligne.
	var bonus_conditionnel := Statuts.formater_le_bonus_contre(bonus_sauvegarde_contre)
	if not bonus_conditionnel.is_empty():
		morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_SAUVEGARDE") + bonus_conditionnel)
	# Les familles d'armes qu'elle enseigne, qui s'ajoutent à celles de la classe et se lisent à l'écran.
	if not armes_maitrisees.is_empty():
		morceaux.append(Traduction.texte("RACE_RESUME_TEXT_ARMES") + ", ".join(armes_maitrisees))
	if not capacites.is_empty():
		# Les capacités données en direct (voir `capacites`) : elles se lisent par leur NOM.
		var dons := PackedStringArray()
		for capacite in capacites:
			if capacite != null:
				dons.append(capacite.nom)
		if not dons.is_empty():
			morceaux.append(Traduction.texte("RACE_RESUME_TEXT_DONS") + ", ".join(dons))
	if degree_restriction():
		var noms := PackedStringArray()
		for classe in classes_autorisees:
			noms.append(DefinitionsPersonnage.nom_de_classe(classe))
		morceaux.append(Traduction.texte("RACE_RESUME_TEXT_CLASSES") + ", ".join(noms))
	if niveau_max > 0:
		morceaux.append(Traduction.texte("CLASSE_RESUME_TEXT_NIVEAU_MAX") % niveau_max)
	return " · ".join(morceaux)


func degree_restriction() -> bool:
	return not classes_autorisees.is_empty()
