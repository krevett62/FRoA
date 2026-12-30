@tool
class_name FichePiege
extends Resource


## Menu de son état, calculé depuis le catalogue : la fiche est `@tool` pour que l'inspecteur construise son
## instance et appelle cette fonction — sans quoi `statut_inflige` resterait une case de texte où une faute
## de frappe ne se verrait qu'en jeu (voir `MenusDeLInspecteur`).
func _validate_property(propriete: Dictionary) -> void:
	if str(propriete.get("name", "")) == "statut_inflige":
		MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())

## Un piège, en donnée : la version RESSOURCE de ce que `Engine/combat/piege.gd` lit aussi dans un
## dictionnaire d'événement de case. Les deux formes vivent ensemble :
##
##     # une RESSOURCE, réutilisable et partageable (un piège à dards qui existe à dix endroits)
##     Vector2i(3, 7): { "type": "PIEGE", "piege": preload("res://Resources/Traps/dards.tres") }
##
##     # un DICTIONNAIRE écrit à la main sur la case
##     Vector2i(3, 7): { "type": "PIEGE", "degats": "1d4", "difficulte": 15, ... }
##
## Ce qu'un piège dit :
##   • comment on le REPÈRE — l'INVESTIGATION en fouille ACTIVE contre `seuil_detection`, la PERCEPTION
##     en check PASSIF contre `seuil_passif` (elle ne donne que l'`indice`) — et comment on le DÉSAMORCE
##     (crochetage / désamorçage contre `seuil_desamorcage`) ;
##   • ce qu'il FAIT (`effets_piege`, des `EffetCapacite` — les mêmes que les pouvoirs : dégâts, états,
##     durée, et la sauvegarde DE CHAQUE EFFET via `si_reussite`) ;
##   • sa sauvegarde (`autorise_sauvegarde`, `dd_sauvegarde`) — un type par système, le d20 et le d100 ne
##     sauvegardant pas sur les mêmes listes ;
##   • son JET D'ATTAQUE (`jet_attaque`, `bonus_attaque`, `defense_ciblee`) — certains pièges ATTAQUENT
##     au lieu de faire sauvegarder (dards projetés, arbalète à répétition, lame qui jaillit).
##
## Les effets décident de leur propre sort : `EffetCapacite.si_reussite` (AUCUN, ANNULE, DEMI_DEGATS) dit ce
## qu'un jet réussi annule ou réduit — un piège peut passer ses dégâts pendant que son poison est résisté.

@export_group("Identité")
## L'identifiant du catalogue (slug). Il sert au partage et aux sauvegardes, jamais à l'affichage.
@export var id: String = ""
## Le nom que le joueur lira (le journal, la fiche d'une case à piège).
@export var nom: String = ""
## Une phrase pour l'auteur et pour le survol : ce que le piège est, où il se cache, ce qu'il fait. Aucune
## règle ne la lit.
@export_multiline var description: String = ""
## Le texte lu quand le piège PART. Vide = celui des règles.
@export_multiline var text_message: String = ""

@export_group("Repérer & désamorcer")
## La difficulté pour REPÉRER le piège en fouille ACTIVE (l'INVESTIGATION) : le DD en d20, le seuil en d100.
## 0 = EN ÉVIDENCE : le groupe le voit en arrivant, il n'y a rien à fouiller — et l'inspection n'a rien à
## révéler. C'est le `difficulte` des événements de case : `Fouille` lit les deux noms.
@export var seuil_detection: int = 0
## La difficulté pour DÉSAMORCER, une fois le piège repéré, contre la compétence CROCHETAGE / DÉSAMORÇAGE.
## 0 = la détection augmentée du malus habituel (`Piege.MALUS_DESAMORCAGE`) : mettre les mains dedans est
## plus dur que regarder.
@export var seuil_desamorcage: int = 0
## Le SEUIL du CHECK PASSIF : la PERCEPTION de l'équipe (10 + modificateur + bonus en d20) doit l'atteindre
## en arrivant à portée du piège pour que le groupe remarque un INDICE (`indice`) — jamais la révélation, et
## sans bouton à presser (`dungeon.gd::_check_passif`). 10 = le défaut, la perception passive d'un
## personnage sans bonus.
@export var seuil_passif: int = 10
## Ce que le groupe remarque au check passif réussi, sans rien révéler. Vide = la phrase par défaut des
## règles (`FOUILLE_INDICE_TEXTE_TEXT`). C'est l'indice qui donne envie de fouiller, il ne remplace pas
## l'inspection.
@export_multiline var indice: String = ""

@export_group("Ce qu'il fait")
## Les effets du piège. Un piège n'a pas de vocabulaire à lui : il réutilise celui des pouvoirs.
@export var effets_piege: Array[EffetCapacite] = []
## Qui le piège prend : toute l'ÉQUIPE (le défaut), le PREMIER de l'ordre de marche, ou un membre AU HASARD
## PONDÉRÉ par l'ordre de marche (le premier pèse le plus). Voir `GameConstants.CiblagePiege`. Sur un échec
## cuisant de désamorçage, un piège PREMIER ou AU_HASARD prend celui qui désamorçait.
@export var cible: GameConstants.CiblagePiege = GameConstants.CiblagePiege.EQUIPE

@export_group("Sauvegarde du piège")
## Le piège laisse-t-il une chance de l'éviter ? Si oui, chaque effet qui déclare `sauvegarde` joue
## son jet contre `dd_sauvegarde`, et décide ensuite de ce qu'il advient (`si_reussite`).
@export var autorise_sauvegarde: bool = false
## La difficulté du jet. 0 = celle de la détection (un piège qu'on a du mal à repérer est un piège
## qu'on a du mal à éviter), sinon 0.
@export var dd_sauvegarde: int = 0
## Deux systèmes, deux champs — et AUCUNE / NONE veut dire « je ne dis rien » : c'est alors l'effet
## lui-même qui décide, puisqu'un `EffetCapacite` déclare déjà sa sauvegarde (`sauvegarde` pour le d20,
## `stat_dd` pour le d100). Ces champs imposent seulement un type au piège, quel que soit ce que ses effets
## racontent — et le jet se joue alors sur une COPIE de l'effet, la fiche partagée n'étant jamais modifiée.
@export var save_type_d20: GameConstants.TypeSauvegarde = GameConstants.TypeSauvegarde.AUCUNE
## Le pendant d100 du champ ci-dessus : `NONE` = « je ne dis rien » et l'effet décide (voir le groupe).
@export var save_ability_d100: GameConstants.Abilities = GameConstants.Abilities.NONE

@export_group("Jet d'attaque")
## Certains pièges ne font pas sauvegarder : ils ATTAQUENT (des dards projetés, une arbalète à
## répétition, une lame qui jaillit). Ce drapeau allume ce jet — le piège attaque CHAQUE cible de
## `cible` (1d20 + `bonus_attaque` contre la défense visée en d20 ; 1d100 + `bonus_attaque` − la
## Défense de la cible en d100), et une cible MANQUÉE ne reçoit ni ses effets ni son état.
##
## Le jet d'attaque et la sauvegarde sont deux portes INDÉPENDANTES : laisser `autorise_sauvegarde`
## à faux (le défaut) pour un piège qui attaque, et le lever en plus si le piège touche PUIS se
## résiste (des dards empoisonnés : l'attaque pour toucher, la sauvegarde contre le poison).
@export var jet_attaque: bool = false
## Le bonus de toucher du piège : en d20 il s'ajoute au d20 contre `defense_ciblee` ; en d100 c'est la
## VALEUR d'attaque comparée à la Défense de la cible (comme la colonne « Att » d'un monstre du
## classeur). Le piège n'a pas de fiche de créature : ce nombre est sa seule attaque — ni arme, ni
## caractéristique, ni maîtrise ne s'y ajoutent.
@export var bonus_attaque: int = 0
## La DÉFENSE que le piège vise en d20 : la classe d'armure, ou une défense de sauvegarde (« 10 + la
## sauvegarde »), comme `FicheCapacite.defense_ciblee`. En d100 la défense visée est toujours la
## Défense de la cible (le système n'en connaît pas d'autre) : ce champ n'y est pas lu.
@export_enum("classe_armure", "vigueur", "reflexe", "volonte") var defense_ciblee: String = "classe_armure"

@export_group("État infligé")
## L'état que le piège inflige, par son identifiant de catalogue (« poison », « saignement », « paralysie »…),
## exactement comme les effets d'une capacité (`EffetCapacite.statuts_infliges`) ou une arme
## (`FicheItem.statut_inflige`). Vide = le piège ne fait que ce que ses effets font. Il porte la durée, la
## sauvegarde et la force de son PREMIER effet.
##
## Cet identifiant est le seul endroit qui dise quel état ce piège pose : le champ le demande à
## `Statuts.get_ids_des_fichiers()` dans son `_validate_property` (voir `MenusDeLInspecteur`).
@export var statut_inflige: String = ""
## Le niveau d'effet de cet état (voir EffetCapacite.formule_effective) : des dards enduits d'un venin
## concentré en posent un plus fort, avec le même état du catalogue. 0 = aucun niveau.
@export var niveau_effet: int = 0

@export_group("Répétition")
## Un piège déclenché ne repique plus : c'est ce que retient `GameState.pieges_declenches`, et c'est la règle
## par défaut. Un mécanisme qui se RÉARME (une dalle qui remonte, un ressort qui repart) se déclare ici.
@export var reutilisable: bool = false

@export_group("Audio")
## Le SON du piège au moment où il SE DÉCLENCHE (voir `dungeon.gd::_declencher_piege`). VIDE (le défaut) = rien
## n'est joué. Un piège écrit en dictionnaire sur une case n'a pas de fiche : il reste silencieux.
@export var son: AudioStream = null


## Cette fiche demande-t-elle qu'on la repère ? 0 = en évidence.
func est_cache() -> bool:
	return seuil_detection > 0


## La difficulté de DÉTECTION, telle que les règles la lisent.
func get_difficulte_detection() -> int:
	return maxi(0, seuil_detection)


## La difficulté de DÉSAMORÇAGE : la sienne, sinon la détection augmentée du malus des règles.
func get_difficulte_desamorcage() -> int:
	if seuil_desamorcage > 0:
		return seuil_desamorcage
	return get_difficulte_detection() + Piege.MALUS_DESAMORCAGE


## La difficulté du jet de sauvegarde : la sienne, sinon celle de la détection.
func get_dd_sauvegarde() -> int:
	if dd_sauvegarde > 0:
		return dd_sauvegarde
	return get_difficulte_detection()


## Cette fiche a-t-elle quelque chose à déclencher ? Une fiche sans effet ne fait rien — c'est le
## signe d'une donnée écrite pour rien.
func est_vide() -> bool:
	return effets_piege.is_empty()
