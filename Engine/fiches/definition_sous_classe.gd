@tool
class_name DefinitionSousClasse
extends Resource


## ⭐⭐⭐⭐⭐ UNE SOUS-CLASSE DE PERSONNAGE (6 janv. 2027) — la « semi-définition » demandée par l'auteur : elle se lit
## EN SUPPLÉMENT de la classe, jamais à sa place.
##
## CE QU'ELLE EST :      un choix de classe qui s'ouvre à un niveau donné, et qui apporte des CAPACITÉS (les « features »
##                       de la 5e), des DONS à choisir, et éventuellement une MAGIE que la classe n'avait pas — sa liste
##                       de sorts, ce qu'elle en exige, et ses EMPLACEMENTS (le chevalier occultiste d'un guerrier, le
##                       cas que l'auteur a cité lui-même).
##
## ⚠️⚠️ CE QU'ELLE N'EST **PAS**, ET C'EST DÉLIBÉRÉ : elle ne porte AUCUNE table d'attaque, AUCUN dé de vie, AUCUN PV,
## aucune progression de sauvegardes. Une sous-classe ne refait pas la classe — un « +2 à la CA » ou un « 1d8 de plus
## par niveau » s'écrit dans une CAPACITÉ PASSIVE du catalogue, que `capacites` nomme. C'est la même règle que le
## background, et la même réponse de l'auteur : « le reste pourrait être géré par des capacités passives je pense ».
##
## ⭐⭐⭐⭐⭐ LA DOUBLE DÉCLARATION — LE SENS QUE L'AUTEUR M'A DEMANDÉ DE TRANCHER, ET POURQUOI C'EST CELUI-LÀ :
##   • la CLASSE liste ses sous-classes (`DefinitionClasse.sous_classes`) : c'est l'écran qui a la classe en main qui
##     propose le choix (« ce mage peut devenir… »), et la liste vit donc là où la question se pose ;
##   • la SOUS-CLASSE déclare sa classe parente (`classe_parente` ci-dessous) et son NIVEAU d'accès (`niveau`) ;
##   • ⚠️ le garde-fou est le second : une fiche accrochée à la mauvaise classe se VOIT
##     (`DefinitionsPersonnage.get_sous_classes_de_classe` lit les deux listes et le dit), au lieu de fonctionner à
##     moitié — et chaque fiche reste lisible seule, ce qu'une simple liste d'identifiants ne permettrait pas.
##
## ⭐ LE NIVEAU EST LA RÉPONSE À SON AUTRE QUESTION (« création, ou plus tard ? ») : c'est LUI qui décide.
## `niveau = 1` (le défaut) ouvre le choix à la création, `niveau = 3` l'ouvre à la troisième montée — le mécanisme est
## le même, c'est celui des dons et des sorts (`choix_en_attente`, voir FicheEntite._ouvrir_les_choix).
##
## ⚠️ AUCUNE SOUS-CLASSE N'EST OBLIGATOIRE : un jeu qui n'en déclare aucune (le d100) joue exactement comme avant, et
## le dossier peut être absent ou vide — c'est la différence avec les classes et les races, comme pour les backgrounds.


## ⭐⭐⭐⭐⭐ LES MENUS QUE CETTE DÉFINITION PROPOSE À L'ÉDITEUR : ses CAPACITÉS et le pool de ses DONS, proposés depuis
## les mêmes catalogues que ceux d'une classe (voir DefinitionClasse, qui a montré la voie). ⚠️ `@tool` POUR CELA, et
## rien d'autre : l'inspecteur n'instancie pas un script qui ne l'est pas, et n'appellerait donc jamais cette fonction.
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"capacites", "dons_disponibles":
			MenusDeLInspecteur.completer_le_menu(propriete, _les_identifiants_des_dons())


## LES IDENTIFIANTS DES DONS DU SYSTÈME DE CETTE SOUS-CLASSE — le pool exact dans lequel elle puise le plus souvent.
## ⚠️ Le champ reste OUVERT : n'importe quel identifiant du catalogue y entre (une aptitude, un tour de magie), le
## menu ne fait que PROPOSER les dons.
func _les_identifiants_des_dons() -> Array[String]:
	var ids: Array[String] = []
	for capacite in CatalogueCapacites.get_par_categorie("Don", int(systeme)):
		ids.append(capacite.id)
	return ids


## L'IDENTIFIANT de la sous-classe, celui que la CLASSE écrit dans sa liste (`DefinitionClasse.sous_classes`) et que
## la FICHE garde (`FicheEntite.sous_classe`).
##
## ⚠️⚠️ UNE CHAÎNE LIBRE, PAS UN ÉNUMÉRÉ — comme un background, et pour la même raison : une sous-classe est de la
## DONNÉE PURE. On en ajoute et on en retire sans toucher au code, et un jeu qui n'en a aucune vit très bien.
@export var id: String = ""
## Le nom de la sous-classe, tel que le joueur le lit le jour du choix.
@export var nom: String = ""
## Ce qu'un joueur lit pour choisir : ce que cette voie promet, en deux ou trois phrases.
@export_multiline var description: String = ""
## Le système de règles avec lequel cette sous-classe se joue : c'est lui qui trie le catalogue d'un jeu (le d100 n'a
## pas d'équivalent de ces semi-classes, donc il n'en proposera jamais), exactement comme pour une classe ou une race.
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## ⭐ LE DRAPEAU QU'ON BAISSE POUR NE PLUS LA PROPOSER (même règle que les classes, les races et les backgrounds) : une
## sous-classe écrite mais retirée du choix se garde au catalogue, et les personnages qui la portent déjà la gardent.
@export var proposable: bool = true

## ⭐⭐⭐⭐⭐ LA CLASSE QUE CETTE SOUS-CLASSE COMPLÈTE — le GARDE-FOU de la double déclaration.
##
## ⚠️ ELLE SE COMPARE À CE QUE LA CLASSE DIT D'ELLE (`DefinitionClasse.sous_classes`) : l'une des deux listes oublie
## l'autre, et le moteur le SIGNALE (voir DefinitionsPersonnage.get_sous_classes_de_classe) au lieu de laisser un
## choix vide à l'écran. `ALL` veut dire « cette voie est ouverte à toutes les classes » — une semi-classe générique.
@export var classe_parente: GameConstants.Classes = GameConstants.Classes.ALL
## ⭐⭐⭐⭐⭐ LE NIVEAU OÙ LE CHOIX S'OUVRE : 1 à la création, 3 plus tard…
##
## ⚠️ C'EST LA SEULE RÈGLE DU CHOIX, et elle vit ICI plutôt que dans la liste de la classe : « les domaines du clerc se
## prennent à la création, ceux du chevalier au niveau 3 » est une règle de la SOUS-CLASSE. Deux endroits pour la même
## vérité auraient fini par se contredire.
@export var niveau: int = 1

## Les CAPACITÉS que cette voie accorde, par palier : `{ 1: ["id"], 3: ["id", "id"] }` — même forme, mêmes clés entières
## et même lecteur que `DefinitionClasse.capacites` (voir `DefinitionClasse.capacites_entre`). C'est là qu'un « +2 à la
## CA », un « 1d8 de plus par niveau » ou une aptitude de lore se donnent : par une CAPACITÉ, jamais par une table.
@export var capacites: Dictionary[int, Array] = {}
## Les DONS que cette voie laisse choisir, par palier : `{ 3: 1 }` — même forme et même règle que
## `DefinitionClasse.choix_dons` (les paliers S'ADDITIONNENT, un don ne se reprend pas).
@export var choix_dons: Dictionary = {}
## Les dons que cette voie propose (identifiants du catalogue). Vide = tout le catalogue des dons du système, comme pour
## une classe ; et quand la classe en propose aussi, les deux POOLS se réunissent (voir FicheEntite.get_pool_de_dons).
@export var dons_disponibles: Array[String] = []

## ⭐⭐⭐⭐⭐ LA MAGIE QUE CETTE VOIE OUVRE À UNE CLASSE QUI N'EN AVAIT PAS — le cas de l'auteur, son « eldricht knight
## pour le fighter » : un guerrier n'a aucun emplacement, aucun sort à connaître, et cette voie les lui donne.
##
## ⭐⭐ CE QU'ELLE EXIGE DE SORTS À CONNAÎTRE, au même contrat que `DefinitionClasse.choix_sorts` : un TOTAL par niveau
## (`{ "tous_les": "2+niveau/4" }`), lu par `get_sorts_dus`. Et la fiche AJOUTE ce total à celui de la classe : le
## grimoire d'un personnage est UN seul livre, donc tout ce qu'il doit y avoir est la somme des deux.
@export var choix_sorts: Dictionary = {}
## La LISTE de cette voie : les sorts qu'elle ouvre (identifiants ou noms du catalogue). ⚠️ Elle est le pool de ses
## propres choix, et, pour une voie qui connaît toute sa liste, ce qu'elle reçoit d'un bloc.
##
## ⭐⭐⭐⭐⭐ ELLE N'A PAS À TOUS LES NOMMER (7 janv. 2027) : un sort du compendium qui étiquette CETTE VOIE par son
## identifiant (`FicheCapacite.sous_classes` — « Cleric (Light) » → `light`) est de sa liste sans qu'elle écrive rien,
## et les deux sources se RÉUNISSENT (voir `FicheEntite._est_de_la_liste_de_la_voie`). C'est ce qui permet à un domaine
## du clerc de naître avec ses dix sorts déjà écrits, sans une ligne de données à recopier — et une voie dont
## l'identifiant ne correspond à aucune étiquette ne s'en aperçoit même pas.
@export var sorts_disponibles: Array[String] = []
## ⭐⭐⭐⭐⭐ CETTE VOIE CONNAÎT TOUTE SA LISTE (même drapeau et même règle que `DefinitionClasse.connait_toute_sa_liste`) :
## ses sorts de `sorts_disponibles`, dès qu'elle a les emplacements pour les lancer — et elle n'ouvre alors AUCUN choix
## de sorts. C'est la règle des domaines du clerc : « dès qu'ils ont les slots, ils ont tous les sorts de leur liste ».
@export var connait_toute_sa_liste: bool = false
## ⭐⭐⭐⭐⭐ LES EMPLACEMENTS DE SORTS QUE CETTE VOIE AJOUTE À CEUX DE LA CLASSE — le point que l'auteur a rappelé.
##
## ⚠️⚠️ ILS **S'AJOUTENT** : la fiche lit la ligne de la CLASSE et celle-ci, et pose la SOMME (voir
## `FicheEntite.get_emplacements_du_niveau`). C'est ce qui fait qu'une classe SANS AUCUN emplacement en gagne — sa ligne
## vaut neuf zéros, la somme vaut ceux de la sous-classe — sans qu'une seule ligne de la classe change.
##
## ⭐ Les deux formes d'écriture de `DefinitionClasse.emplacements` sont acceptées telles quelles (chaque entrée est une
## règle lue au niveau du personnage, ou une ligne par niveau de personnage) : c'est le MÊME lecteur.
@export var emplacements: Array = []

## ⭐⭐⭐⭐⭐ LA LISTE DE SORTS QU'ELLE EMPRUNTE À UNE CLASSE (`ALL` = aucune) — le cas du chevalier occultiste, qui
## puise dans la liste du magicien comme dans le livre.
##
## ⚠️⚠️ POURQUOI CE CHAMP EXISTE : un sort dit lui-même à quelles CLASSES il appartient (`FicheCapacite.classes`), et
## il n'en connaît aucune sous-classe — c'est la règle déjà écrite pour sa LISTE (voir `FicheEntite._est_dans_la_liste`,
## où `ALL` veut dire « ne pose pas cette question »). Une voie qui ouvre la magie doit donc dire de quelle liste elle
## vit : celle qu'elle écrit à la main (`sorts_disponibles`), celle qu'elle emprunte ici, ou les deux — la fiche réunit.
##
## ⭐ Sans lui, une voie qui ne nomme aucun sort ne proposerait RIEN (les sorts de sa classe parente n'existent pas : un
## guerrier n'a aucun sort à son nom) et son choix resterait ouvert sans candidat.
@export var classe_de_sorts: GameConstants.Classes = GameConstants.Classes.ALL

## ⭐⭐⭐⭐⭐ LES EMPLACEMENTS BONUS DE LA CARACTÉRISTIQUE D'INCANTATION, EN FORMULE — même champ, même vocabulaire et même
## lecteur que sur `DefinitionClasse` (c'est là que la formule de référence, ses trois mots et ses garde-fous sont
## écrits) : une voie qui ouvre la magie peut l'apporter elle aussi, puisque c'est elle qui écrit la caractéristique
## d'incantation d'une classe qui n'en avait aucune.
##
## ⚠️ LA FICHE N'EN LIT QU'UNE SEULE À LA FOIS : la CLASSE d'abord (si sa formule est écrite), la SOUS-CLASSE sinon
## (voir `FicheEntite._formule_des_emplacements_bonus`) — deux formules différentes ne peuvent donc pas se contredire.
## Et vide veut dire « je ne l'apporte pas ».
@export var formule_des_emplacements_bonus: String = ""

## ⭐⭐⭐⭐⭐ LA CARACTÉRISTIQUE D'INCANTATION de ce que cette voie ouvre : celle d'une classe qui n'en avait aucune
## (voir `FicheEntite.get_caracteristique_incantation`, qui lit la fiche, puis la classe, puis cette voie).
## `NONE` (le défaut) laisse la classe parler — le cas de toute voie qui ne touche pas à la magie.
@export var caracteristique_incantation: GameConstants.Abilities = GameConstants.Abilities.NONE
## ⭐ LA CROISSANCE DU DD des sorts de cette voie, même contrat que `DefinitionClasse.scaling_dd` — et même vide par
## défaut : une formule VIDE laisse la classe parler (voir `FicheEntite.get_scaling_dd`).
@export var scaling_dd: String = ""


## ==============================================================================
## LECTURE — les mêmes règles que celles d'une classe, jamais des copies
## ==============================================================================
## ⚠️⚠️ TOUT PASSE PAR LES LECTEURS STATIQUES DE `DefinitionClasse` : `capacites_entre`, `choix_du_niveau`,
## `sorts_dus_de`, `emplacements_du_niveau`, `valeur_du_motif`. Une seule source pour chaque règle — le jour où une
## troisième forme d'écriture arrive dans un de ces champs, elle se lit là-bas et les deux définitions en profitent.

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


## ⭐ CE QUE LE JOUEUR LIT POUR CHOISIR — la phrase du menu du choix, et rien de plus : le nom, le niveau où elle
## s'ouvre, ce qu'elle donne en capacités, dons, sorts et emplacements. ⚠️ Elle se COMPOSE à partir des champs, comme
## `DefinitionClasse.get_resume`, donc elle ne peut pas mentir sur sa propre donnée.
func get_resume() -> String:
	var morceaux := PackedStringArray()
	morceaux.append("Niveau %d" % maxi(1, niveau))
	if not capacites.is_empty():
		morceaux.append("%d capacité%s" % [capacites.size(), "s" if capacites.size() > 1 else ""])
	var dons := 0
	for cle in choix_dons:
		dons += 1 if cle is String else 0
	if not choix_dons.is_empty():
		morceaux.append("des dons à choisir")
	if not choix_sorts.is_empty():
		morceaux.append("des sorts à connaître")
	if connait_toute_sa_liste:
		morceaux.append("toute sa liste de sorts")
	if a_des_emplacements():
		morceaux.append("des emplacements de sorts")
	return " · ".join(morceaux)
