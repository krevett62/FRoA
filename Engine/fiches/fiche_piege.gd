class_name FichePiege
extends Resource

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
##   • ce qu'il FAIT, et cela dépend du SYSTÈME :
##       - en d20 : ses `effets_piege` (des `EffetCapacite`, les mêmes que les pouvoirs, chacun avec sa
##         sauvegarde, ses états et son niveau) et, pour un piège qui ATTAQUE au lieu de faire sauvegarder,
##         son groupe « Jet d'attaque » (`jet_attaque`, `bonus_attaque`, `defense_ciblee`) ;
##       - en d100 : sa `capacite_d100`, une CAPACITÉ DU CLASSEUR (`FicheCapacite`, la même qu'un pouvoir
##         ou un sort) qui porte À ELLE SEULE l'attaque ET l'effet.
##
## Il n'y a PAS de sauvegarde ni d'état au niveau du PIÈGE : chaque `EffetCapacite` porte les siens —
## `sauvegarde` / `stat_dd`, `si_reussite` pour ce qu'un jet réussi annule ou réduit, `dd_fixe` pour SA
## difficulté de sauvegarde (à défaut, celle par défaut d'un effet sans lanceur), `statuts_infliges` pour
## les états qu'il pose, `niveau_effet` pour leur force (voir `Piege.appliquer_les_effets`). Un effet sans
## sauvegarde déclarée n'en fait jouer aucune. ⚠️ La difficulté de SA DÉTECTION (`seuil_detection`) sert à
## le REPÉRER (Investigation) : ce n'est PAS le DD de sauvegarde de ses effets.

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
## EN d100 : la chance de base (%) du test de compétence et la difficulté qui la réduit.
## Formule : seuil = clamp(cible_d100 + compétence totale − difficulté_d100, 5, 95) (voir ReglesD100).
@export var cible_d100: int = 60
## La difficulté d100 retirée au seuil (0 = aucune). Voir `cible_d100`.
@export var difficulte_d100: int = 0
## Ce que le groupe remarque au check passif réussi, sans rien révéler. Vide = la phrase par défaut des
## règles (`FOUILLE_INDICE_TEXTE_TEXT`). C'est l'indice qui donne envie de fouiller, il ne remplace pas
## l'inspection.
@export_multiline var indice: String = ""

@export_group("Ce qu'il fait")
## Les effets du piège EN d20. Un piège n'a pas de vocabulaire à lui : il réutilise celui des pouvoirs, et
## chaque `EffetCapacite` porte TOUT ce qui le concerne — sa formule, SES sauvegardes (`sauvegarde` /
## `stat_dd`, `si_reussite`, et sa difficulté `dd_fixe`), LES états qu'il pose (`statuts_infliges`) et SON
## niveau (`niveau_effet`). En d100, une fiche qui porte une `capacite_d100` laisse ce tableau de côté : la
## capacité gère tout.
@export var effets_piege: Array[EffetCapacite] = []
## EN d100 SEULEMENT : la CAPACITÉ DU CLASSEUR qui porte l'ATTAQUE ET L'EFFET du piège — un pouvoir / sort
## comme ceux des monstres (`parametres_d100` : jet de touche, seuil, dégâts, élément, état, second jet — et
## ses `effets`). Le piège la résout COMME UN POUVOIR (`ActionsDeCombat.lancer_une_capacite`), avec une
## source neutre : aucune caractéristique ne s'y ajoute, seules les colonnes de la capacité comptent. Le d20
## l'ignore (il a ses `effets_piege` et son « Jet d'attaque »). Vide = en d100 aussi le piège retombe sur ses
## `effets_piege`.
@export var capacite_d100: FicheCapacite = null
## Qui le piège prend : toute l'ÉQUIPE (le défaut), le PREMIER de l'ordre de marche, ou un membre AU HASARD
## PONDÉRÉ par l'ordre de marche (le premier pèse le plus). Voir `GameConstants.CiblagePiege`. Sur un échec
## cuisant de désamorçage, un piège PREMIER ou AU_HASARD prend celui qui désamorçait.
@export var cible: GameConstants.CiblagePiege = GameConstants.CiblagePiege.EQUIPE

@export_group("Jet d'attaque")
## EN d20 SEULEMENT. Certains pièges ne font pas sauvegarder : ils ATTAQUENT (des dards projetés, une
## arbalète à répétition, une lame qui jaillit). Ce drapeau allume ce jet — le piège attaque CHAQUE cible de
## `cible` (1d20 + `bonus_attaque` contre `defense_ciblee`), et une cible MANQUÉE ne reçoit ni ses effets ni
## ses états. En d100, l'attaque vient de `capacite_d100` : ce groupe n'y est pas lu.
##
## Le jet d'attaque et la sauvegarde d'un effet sont deux portes INDÉPENDANTES : le piège touche d'abord,
## puis chaque effet qui déclare SA sauvegarde laisse la cible résister (des dards empoisonnés : l'attaque
## pour toucher, et l'effet qui porte le poison avec sa sauvegarde contre le poison).
@export var jet_attaque: bool = false
## Le bonus de toucher du piège EN d20 : il s'ajoute au d20 contre `defense_ciblee`. Le piège n'est pas une
## créature : ce nombre est sa seule attaque — ni arme, ni caractéristique, ni maîtrise ne s'y ajoutent.
@export var bonus_attaque: int = 0
## La DÉFENSE que le piège vise EN d20 : la classe d'armure, ou une défense de sauvegarde (« 10 + la
## sauvegarde »), comme `FicheCapacite.defense_ciblee`. En d100, l'attaque est celle de `capacite_d100` et
## de sa propre défense visée (`parametres_d100.stat_defense`) : ce champ n'y est pas lu.
@export_enum("classe_armure", "vigueur", "reflexe", "volonte") var defense_ciblee: String = "classe_armure"

@export_group("Répétition")
## Un piège déclenché ne repique plus : c'est ce que retient `GameState.pieges_declenches`, et c'est la règle
## par défaut. Un mécanisme qui se RÉARME (une dalle qui remonte, un ressort qui repart) se déclare ici : il
## ne s'inscrit pas dans la mémoire des déclenchés (voir `dungeon.gd::_declencher_piege`) et repart au pas
## suivant. Un piège désamorcé reste mort comme les autres.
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


## Cette fiche a-t-elle quelque chose à déclencher ? Une fiche sans effet ne fait rien — c'est le
## signe d'une donnée écrite pour rien.
func est_vide() -> bool:
	return effets_piege.is_empty() and capacite_d100 == null
