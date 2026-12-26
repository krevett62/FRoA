@tool
class_name FichePiege
extends Resource


## ⭐⭐⭐⭐⭐ LE MENU DE SON ÉTAT, CALCULÉ DEPUIS LE CATALOGUE (25 déc. 2026) : cette fiche est `@tool` pour que
## l'inspecteur construise son instance et appelle cette fonction — sans quoi `statut_inflige` resterait une case de
## texte où une faute de frappe ne se verrait qu'en jeu (voir `MenusDeLInspecteur`).
func _validate_property(propriete: Dictionary) -> void:
	if str(propriete.get("name", "")) == "statut_inflige":
		MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())

## UN PIÈGE, EN DONNÉE.
##
## ⭐ C'est la version RESSOURCE de ce que `Engine/combat/piege.gd` lisait jusqu'ici dans un
## dictionnaire d'événement de case. Les deux formes vivent ensemble, et c'est voulu :
##
##     # une RESSOURCE, réutilisable et partageable (un piège à dards qui existe à dix endroits)
##     Vector2i(3, 7): { "type": "PIEGE", "piege": preload("res://Resources/Traps/dards.tres") }
##
##     # un DICTIONNAIRE écrit à la main sur la case (ce qui existe déjà, et continue de marcher)
##     Vector2i(3, 7): { "type": "PIEGE", "degats": "1d4", "difficulte": 15, ... }
##
## ⭐ CE QU'UN PIÈGE DIT, et rien de plus :
##   • comment on le REPÈRE (`seuil_detection`) et comment on le DÉSAMORCE (`seuil_desamorcage`) ;
##   • ce qu'il FAIT (`effets_piege`, des `EffetCapacite` — exactement ceux des pouvoirs, avec leurs
##     dégâts, leurs états, leur durée, et la sauvegarde DE CHAQUE EFFET via `si_reussite`) ;
##   • la sauvegarde du piège LUI-MÊME (`autorise_sauvegarde`, `dd_sauvegarde`) — un type par
##     système, parce que le d20 et le d100 ne sauvegardent pas sur les mêmes listes.
##
## ⚠️ LES EFFETS DÉCIDENT DE LEUR PROPRE SORT : c'est `EffetCapacite.si_reussite` (AUCUN, ANNULE,
## DEMI_DEGATS) qui dit ce qu'un jet réussi annule ou réduit — un piège peut donc passer ses dégâts
## pendant que son poison est résisté. Rien de tout cela n'est recodé ici.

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
## La difficulté pour REPÉRER le piège (le DD en d20, le seuil en d100). 0 = EN ÉVIDENCE : le
## groupe le voit en arrivant, il n'y a rien à fouiller — et l'inspection n'a rien à révéler.
## ⚠️ C'est le `difficulte` des événements de case : `Fouille` lit les deux noms.
@export var seuil_detection: int = 0
## La difficulté pour DÉSAMORCER, une fois le piège repéré. 0 = la détection augmentée du malus
## habituel (`Piege.MALUS_DESAMORCAGE`) : mettre les mains dedans est plus dur que regarder.
@export var seuil_desamorcage: int = 0
## La compétence qui repère ET qui désamorce. Vide = celles des règles (« desamorcage »).
@export var competence: String = ""

@export_group("Ce qu'il fait")
## ⭐ LES EFFETS DU PIÈGE. Un piège n'a pas de vocabulaire à lui : il réutilise celui des pouvoirs.
@export var effets_piege: Array[EffetCapacite] = []
## Qui le prend : toute la troupe (ALL), ou un seul membre au hasard (ALLY).
@export var cible: GameConstants.Target = GameConstants.Target.ALL

@export_group("Sauvegarde du piège")
## Le piège laisse-t-il une chance de l'éviter ? Si oui, chaque effet qui déclare `sauvegarde` joue
## son jet contre `dd_sauvegarde`, et décide ensuite de ce qu'il advient (`si_reussite`).
@export var autorise_sauvegarde: bool = false
## La difficulté du jet. 0 = celle de la détection (un piège qu'on a du mal à repérer est un piège
## qu'on a du mal à éviter), sinon 0.
@export var dd_sauvegarde: int = 0
## ⚠️ DEUX SYSTÈMES, DEUX CHAMPS — et **AUCUNE / NONE veut dire « je ne dis rien »** : c'est alors
## l'effet lui-même qui décide, puisqu'un `EffetCapacite` déclare déjà sa sauvegarde (`sauvegarde`
## pour le d20, `stat_dd` pour le d100). Ces deux champs ne servent qu'à IMPOSER un type au piège,
## quel que soit ce que ses effets racontent — et le jet se joue alors sur une COPIE de l'effet, la
## fiche partagée n'étant jamais modifiée.
@export var save_type_d20: GameConstants.TypeSauvegarde = GameConstants.TypeSauvegarde.AUCUNE
## Le pendant d100 du champ ci-dessus : `NONE` = « je ne dis rien » et l'effet décide (voir le groupe).
@export var save_ability_d100: GameConstants.Abilities = GameConstants.Abilities.NONE

@export_group("État infligé")
## ⭐ L'ÉTAT QUE LE PIÈGE INFLIGE, par son identifiant de catalogue (« poison », « saignement »,
## « paralysie »…), exactement comme les effets d'une capacité (`EffetCapacite.statuts_infliges`) ou une arme
## (`FicheItem.statut_inflige`). Vide = le piège ne fait que ce que ses effets font.
## ⚠️ Il porte la durée, la sauvegarde et la force de son PREMIER effet : c'est ce qui permet à un
## piège à dards et à une trappe paralysante de ne pas se conduire pareil sans que le catalogue d'états
## ait à connaître ses clientes.
##
## ⭐⭐⭐⭐⭐ ET LE MENU DES ÉTATS ÉCRITS EST LÀ POUR ÇA (25 déc. 2026) : cet identifiant est le SEUL endroit qui dise quel
## état ce piège pose, et le champ le demande à `Statuts.get_ids_des_fichiers()` dans son `_validate_property` (voir
## `MenusDeLInspecteur`).
@export var statut_inflige: String = ""
## ⭐⭐ LE NIVEAU D'EFFET DE CET ÉTAT (voir EffetCapacite.formule_effective) : des dards enduits d'un
## venin concentré en posent un plus fort, avec le même état du catalogue. 0 = aucun niveau.
@export var niveau_effet: int = 0

@export_group("Répétition")
## Un piège déclenché ne repique plus : c'est ce que retient `GameState.pieges_declenches`, et c'est
## la règle par défaut. Un mécanisme qui se RÉARME (une dalle qui remonte, un ressort qui repart) se
## déclare ici.
@export var reutilisable: bool = false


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


## La compétence qui repère et désamorce ce piège, celle des règles si la fiche n'en nomme pas.
func get_competence() -> String:
	if not competence.strip_edges().is_empty():
		return competence
	return Fouille.COMPETENCE_PAR_TYPE["PIEGE"]


## Cette fiche a-t-elle quelque chose à déclencher ? Une fiche sans effet ne fait rien — c'est le
## signe d'une donnée écrite pour rien.
func est_vide() -> bool:
	return effets_piege.is_empty()
