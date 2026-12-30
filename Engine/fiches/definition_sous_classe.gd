@tool
class_name DefinitionSousClasse
extends Resource


## Une sous-classe de personnage : un choix de classe qui s'ouvre à un niveau donné, lu en plus de la classe
## et jamais à sa place. Elle apporte des CAPACITÉS (les « features » de la 5e), des DONS à choisir et
## éventuellement une MAGIE que la classe n'avait pas (sa liste de sorts, ce qu'elle en exige, ses
## EMPLACEMENTS) — aucune table d'attaque, aucun dé de vie, aucun PV : un « +2 à la CA » s'écrit dans une
## CAPACITÉ PASSIVE du catalogue, que `capacites` nomme.
##
## Double déclaration : la CLASSE liste ses sous-classes (`DefinitionClasse.sous_classes`), la SOUS-CLASSE
## déclare sa `classe_parente` et son `niveau` ; le second est le garde-fou
## (`DefinitionsPersonnage.get_sous_classes_de_classe` lit les deux listes et signale une fiche accrochée à la
## mauvaise classe).
##
## `niveau = 1` (le défaut) ouvre le choix à la création, `niveau = 3` à la troisième montée — même mécanisme que
## les dons et les sorts (`choix_en_attente`, voir FicheEntite._ouvrir_les_choix). Aucune sous-classe n'est
## obligatoire : le dossier peut être absent ou vide, comme pour les backgrounds.


## Les menus que cette définition propose à l'éditeur : ses CAPACITÉS et le pool de ses DONS, depuis les mêmes
## catalogues que ceux d'une classe (voir DefinitionClasse). `@tool` ne sert qu'à cela : l'inspecteur
## n'instancie pas un script qui ne l'est pas et n'appellerait donc jamais cette fonction.
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"capacites", "dons_disponibles":
			MenusDeLInspecteur.completer_le_menu(propriete, _les_identifiants_des_dons())


## Les identifiants des dons du système de cette sous-classe : le pool qu'elle propose. Le champ reste OUVERT :
## n'importe quel identifiant du catalogue y entre, le menu ne fait que PROPOSER les dons.
func _les_identifiants_des_dons() -> Array[String]:
	return CatalogueCapacites.get_identifiants_par_categorie("Don", int(systeme))


## L'identifiant de la sous-classe, que la CLASSE écrit dans sa liste (`DefinitionClasse.sous_classes`) et que la
## FICHE garde (`FicheEntite.sous_classe`).
##
## Chaîne libre, pas un énuméré : une sous-classe est de la DONNÉE PURE, on en ajoute et on en retire sans
## toucher au code.
@export var id: String = ""
## Le nom de la sous-classe, tel que le joueur le lit le jour du choix.
@export var nom: String = ""
## Ce qu'un joueur lit pour choisir : ce que cette voie promet, en deux ou trois phrases.
@export_multiline var description: String = ""
## Le système de règles avec lequel cette sous-classe se joue : il trie le catalogue d'un jeu (le d100 n'a pas
## d'équivalent de ces semi-classes et n'en proposera jamais), comme pour une classe ou une race.
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## Drapeau qu'on baisse pour ne plus la proposer (même règle que les classes, les races et les backgrounds) :
## une sous-classe écrite mais retirée du choix se garde au catalogue, et les personnages qui la portent la gardent.
@export var proposable: bool = true

## La classe que cette sous-classe complète : le GARDE-FOU de la double déclaration.
##
## Elle se compare à `DefinitionClasse.sous_classes` : l'une des deux listes oublie l'autre et le moteur le
## SIGNALE (voir DefinitionsPersonnage.get_sous_classes_de_classe). `ALL` veut dire « cette voie est ouverte à
## toutes les classes » — une semi-classe générique.
@export var classe_parente: GameConstants.Classes = GameConstants.Classes.ALL
## Le niveau où le choix s'ouvre : 1 à la création, 3 plus tard…
##
## C'est la seule règle du choix, et elle vit ici plutôt que dans la liste de la classe : « les domaines du clerc
## se prennent à la création, ceux du chevalier au niveau 3 » est une règle de la SOUS-CLASSE.
@export var niveau: int = 1

## Les CAPACITÉS que cette voie accorde, par palier : `{ 1: ["id"], 3: ["id", "id"] }` — même forme, mêmes clés
## entières et même lecteur que `DefinitionClasse.capacites` (voir `DefinitionClasse.capacites_entre`). C'est là
## qu'un « +2 à la CA » ou une aptitude de lore se donnent : par une CAPACITÉ, jamais par une table.
@export var capacites: Dictionary[int, Array] = {}
## Les DONS que cette voie laisse choisir, par palier : `{ 3: 1 }` — même forme et même règle que
## `DefinitionClasse.choix_dons` (les paliers S'ADDITIONNENT, un don ne se reprend pas).
@export var choix_dons: Dictionary = {}
## Les dons que cette voie propose (identifiants du catalogue). Vide = tout le catalogue des dons du système,
## comme pour une classe ; quand la classe en propose aussi, les deux POOLS se réunissent (voir
## FicheEntite.get_pool_de_dons).
@export var dons_disponibles: Array[String] = []

## La magie que cette voie ouvre à une classe qui n'en avait pas (un chevalier occultiste guerrier, par
## exemple) : ce qu'elle exige de sorts à connaître, au même contrat que `DefinitionClasse.choix_sorts` — un
## TOTAL par niveau (`{ "tous_les": "2+niveau/4" }`), lu par `get_sorts_dus`. La fiche AJOUTE ce total à celui
## de la classe : le grimoire est un seul livre.
@export var choix_sorts: Dictionary = {}
## La LISTE de cette voie : les sorts qu'elle ouvre (identifiants ou noms du catalogue). C'est le pool de ses
## propres choix et, pour une voie qui connaît toute sa liste, ce qu'elle reçoit d'un bloc.
##
## Elle n'a pas à les nommer tous : un sort du compendium qui étiquette cette voie par son identifiant
## (`FicheCapacite.sous_classes` — « Cleric (Light) » → `light`) en est, et les deux sources se RÉUNISSENT (voir
## `FicheEntite._est_de_la_liste_de_la_voie`).
@export var sorts_disponibles: Array[String] = []
## Cette voie connaît toute sa liste (même drapeau et même règle que `DefinitionClasse.connait_toute_sa_liste`) :
## ses sorts de `sorts_disponibles` dès qu'elle a les emplacements, et elle n'ouvre alors aucun choix de sorts.
@export var connait_toute_sa_liste: bool = false
## Les emplacements de sorts que cette voie AJOUTE à ceux de la classe.
##
## Ils S'AJOUTENT : la fiche lit la ligne de la CLASSE et celle-ci, et pose la SOMME (voir
## `FicheEntite.get_emplacements_du_niveau`). Une classe sans aucun emplacement en gagne donc — sa ligne vaut neuf
## zéros — sans qu'une ligne de la classe change.
##
## Les deux formes d'écriture de `DefinitionClasse.emplacements` sont acceptées telles quelles (règle lue au
## niveau du personnage, ou ligne par niveau) : c'est le même lecteur.
@export var emplacements: Array = []

## La liste de sorts qu'elle emprunte à une classe (`ALL` = aucune) — un chevalier occultiste puise ainsi dans
## la liste du magicien.
##
## Un sort dit à quelles CLASSES il appartient (`FicheCapacite.classes`) mais ne connaît aucune sous-classe (voir
## `FicheEntite._est_dans_la_liste`, où `ALL` veut dire « ne pose pas cette question »). Une voie qui ouvre la
## magie doit donc dire de quelle liste elle vit : celle qu'elle écrit (`sorts_disponibles`), celle qu'elle
## emprunte ici, ou les deux. Sans ce champ, une voie qui ne nomme aucun sort ne proposerait rien.
@export var classe_de_sorts: GameConstants.Classes = GameConstants.Classes.ALL

## Les emplacements bonus de la caractéristique d'incantation, en formule — même champ, même vocabulaire et même
## lecteur que sur `DefinitionClasse`, où la formule de référence est écrite. Une voie qui ouvre la magie peut
## l'apporter elle aussi, puisqu'elle écrit la caractéristique d'incantation qu'une classe n'avait pas.
##
## La fiche n'en lit qu'une seule à la fois : la CLASSE d'abord (si sa formule est écrite), la SOUS-CLASSE sinon
## (voir `FicheEntite._formule_des_emplacements_bonus`). Vide veut dire « je ne l'apporte pas ».
@export var formule_des_emplacements_bonus: String = ""

## La caractéristique d'incantation de ce que cette voie ouvre, pour une classe qui n'en avait aucune (voir
## `FicheEntite.get_caracteristique_incantation`, qui lit la fiche, puis la classe, puis cette voie).
## `NONE` (le défaut) laisse la classe parler.
@export var caracteristique_incantation: GameConstants.Abilities = GameConstants.Abilities.NONE
## La croissance du DD des sorts de cette voie, même contrat que `DefinitionClasse.scaling_dd` : une formule VIDE
## (le défaut) laisse la classe parler (voir `FicheEntite.get_scaling_dd`).
@export var scaling_dd: String = ""


## ==============================================================================
## LECTURE — les mêmes règles que celles d'une classe, jamais des copies
## ==============================================================================
## Tout passe par les lecteurs statiques de `DefinitionClasse` : `capacites_entre`, `choix_du_niveau`,
## `sorts_dus_de`, `emplacements_du_niveau`, `valeur_du_motif`. Une seule source pour chaque règle.

## Les identifiants des capacités de CE palier.
func get_ids_capacites(niveau_demande: int) -> Array[String]:
	return get_ids_capacites_entre(niveau_demande, niveau_demande)


## Les identifiants des capacités gagnées entre deux niveaux, bornes comprises (voir DefinitionClasse.capacites_entre).
func get_ids_capacites_entre(debut: int, fin: int) -> Array[String]:
	return DefinitionClasse.capacites_entre(capacites, debut, fin)


## Combien de dons cette voie laisse choisir à ce niveau (0 = rien à choisir).
func get_nb_choix_dons(niveau_demande: int) -> int:
	return DefinitionClasse.choix_du_niveau(choix_dons, niveau_demande)


## Le TOTAL de sorts que cette voie exige à ce niveau (voir DefinitionClasse.choix_sorts, dont c'est la même lecture).
func get_sorts_dus(niveau_demande: int) -> int:
	return DefinitionClasse.sorts_dus_de(choix_sorts, niveau_demande)


## Ses emplacements à ce niveau — neuf nombres, 0 quand elle n'en donne aucun (voir DefinitionClasse.emplacements).
func get_emplacements(niveau_demande: int) -> Array[int]:
	return DefinitionClasse.emplacements_du_niveau(emplacements, niveau_demande)


## Vrai si cette voie apporte des emplacements de sorts — c'est ce qui fait qu'une classe qui n'en avait pas devient
## lanceuse (voir FicheEntite.a_des_emplacements_de_sorts).
func a_des_emplacements() -> bool:
	return not emplacements.is_empty()


## Cette voie peut-elle être prise par cette classe ? `ALL` du côté de la sous-classe veut dire « toutes les classes » ;
## et c'est la CLASSE qui dit, de son côté, si elle la liste (`DefinitionClasse.sous_classes`).
func est_ouverte_a(id_classe: GameConstants.Classes) -> bool:
	return classe_parente == GameConstants.Classes.ALL or classe_parente == id_classe


## Le choix s'ouvre-t-il dès ce niveau ? — la seule lecture de `niveau`.
func est_accessible_au(niveau_du_personnage: int) -> bool:
	return maxi(1, niveau_du_personnage) >= maxi(1, niveau)


## Ce que le joueur lit pour choisir — la phrase du menu du choix : le nom, le niveau où elle s'ouvre, ce qu'elle
## donne en capacités, dons, sorts et emplacements. Elle se COMPOSE à partir des champs, comme
## `DefinitionClasse.get_resume`, donc elle ne peut pas mentir sur sa propre donnée.
func get_resume() -> String:
	var morceaux := PackedStringArray()
	morceaux.append(Traduction.texte("FICHE_PERSO_TEXTE_ONGLET_CARACTERISTIQUES_TEXT_NIVEAU") % maxi(1, niveau))
	if not capacites.is_empty():
		morceaux.append(Traduction.texte("SOUS_CLASSE_RESUME_TEXT_CAPACITE") % [capacites.size(), "s" if capacites.size() > 1 else ""])
	var dons := 0
	for cle in choix_dons:
		dons += 1 if cle is String else 0
	if not choix_dons.is_empty():
		morceaux.append(Traduction.texte("SOUS_CLASSE_RESUME_TEXT_DONS_CHOISIR"))
	if not choix_sorts.is_empty():
		morceaux.append(Traduction.texte("SOUS_CLASSE_RESUME_TEXT_SORTS_CONNAITRE"))
	if connait_toute_sa_liste:
		morceaux.append(Traduction.texte("SOUS_CLASSE_RESUME_TEXT_CONNAIT_TOUTE_SA_LISTE"))
	if a_des_emplacements():
		morceaux.append(Traduction.texte("SOUS_CLASSE_RESUME_TEXT_DES_EMPLACEMENTS"))
	return " · ".join(morceaux)
