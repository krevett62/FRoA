class_name QualiteRepos
extends Resource

## Qualité d'un hébergement : ce qu'une nuit rend au personnage, et à quel prix.
##
## Donnée pure : elle ne connaît ni l'auberge ni le donjon. Seul `Repos` fabrique les qualités qui
## existent, et seul `FicheEntite.se_reposer_selon()` sait les appliquer.
##
## Elle porte les deux façons de rendre les PV et les MP, parce que c'est la PARTIE qui choisit (voir
## GameConstants.RestTypeValues et ConfigurationPartie.repos_type) : le JET (`pv_roll`, augmenté du
## modificateur de Constitution du personnage) et la PART de ce qui manque (`pv_percent`). La même paire
## sert aux PV ET aux MP ; le SP garde son propre ratio.
##
## Le repos ne soigne PAS les états, ni la mort : ce qui guérit une maladie, un poison ou une
## malédiction, c'est le TEMPLE (voir ServicesDuTemple), et ce qui relève un tombé, la résurrection. Le
## repos ne rend que des RESSOURCES.

@export_group("Identité")
## L'identifiant de la qualité (le slug) : c'est lui qu'un lieu écrit dans ses qualités d'auberge.
@export var id: String = ""
## Le nom que le joueur lit (« Dortoir », « Chambre », « Suite »…).
@export var nom: String = "Chambre"
## Ce que la nuit donne ici. Aucune règle ne la lit.
@export_multiline var description: String = ""

@export_group("Prix")
## Prix PAR PERSONNAGE : le coût d'une nuit dépend donc de la taille de l'équipe
## (voir Repos.cout_total).
@export var prix_par_personnage: int = 0

@export_group("Les réserves")
## Mode au JET : le jet rendu aux PV et aux MP (« 1 », « 1d8 », « 2d8 »…), auquel s'ajoute le
## modificateur de Constitution du personnage. Vide ou « 0 » = rien.
@export var pv_roll: String = ""
## Mode au POURCENTAGE : la part des PV et des MP MANQUANTS qui revient (0.5 = la moitié, 1.0 = tout).
## Ce qui est déjà plein ne bouge pas, une part ne dépasse jamais ce qui manque.
@export_range(0.0, 1.0, 0.05) var pv_percent: float = 0.0
## La VIGUEUR garde son propre ratio : elle n'a pas de jet, les deux modes la traitent pareil.
@export_range(0.0, 1.0, 0.05) var ratio_sp: float = 0.0
## REND TOUT ce qui manque, dans toutes les réserves, QUEL QUE SOIT le mode : c'est le repos de
## référence du moteur (QualiteRepos.complete(), derrière `se_reposer(true)`), pas un service
## d'auberge — aucune qualité de `Repos.get_qualites()` ne s'en sert.
@export var rend_tout: bool = false

@export_group("Emplacements et usages")
## Emplacements de sorts rendus : ceux dont le NIVEAU ne dépasse pas celui-ci — -1 = tous, 0 = aucun,
## 3 = jusqu'au niveau 3 (au-delà, rien cette nuit-là). Les sorts MÉMORISÉS restent mémorisés : c'est
## l'emplacement qui revient, pas la préparation (voir FicheEntite.get_slots_max).
@export var slots_max: int = 0
## Efface les compteurs d'usages limités (par rencontre / par jour)
@export var rend_usages: bool = false

@export_group("Fatigue")
## Part de la FATIGUE ACCUMULÉE (FicheEntite.fatigue) que la nuit efface, le même dans les deux modes :
## miroir des réserves, qui rendent une part de ce qui MANQUE.
@export_range(0.0, 1.0, 0.05) var ratio_fatigue: float = 1.0


## Repos de fortune : l'effet d'une nuit à la dure, sans lit ni feu. C'est le comportement historique
## de `FicheEntite.se_reposer(false)` et le repos proposé au camp du donjon. Ses valeurs de réserve
## viennent de `constants.gd` (REPOS_CAMP_*), comme celles des qualités de l'auberge.
static func camp() -> QualiteRepos:
	var qualite := QualiteRepos.new()
	qualite.id = "camp"
	qualite.nom = Traduction.texte("Camp de fortune")
	qualite.description = Traduction.texte("Une nuit à la dure, sans lit ni feu. Les réserves reviennent, pas les blessures.")
	qualite.prix_par_personnage = 0
	qualite.pv_roll = GameConstants.REPOS_CAMP_PV_ROLL
	qualite.pv_percent = GameConstants.REPOS_CAMP_PV_PERCENT
	qualite.ratio_sp = GameConstants.REPOS_RATIO_CAMP
	qualite.slots_max = GameConstants.REPOS_CAMP_SLOTS_MAX
	qualite.rend_usages = true
	qualite.ratio_fatigue = GameConstants.REPOS_RATIO_CAMP
	return qualite


## Repos complet : TOUT ce qui manque revient — PV, MP, SP, emplacements de tous les niveaux — quel que
## soit le mode de la partie. Comportement historique de `se_reposer(true)` : un outil du moteur, pas un
## service d'auberge (voir `rend_tout`). Il ne soigne PAS les états et ne relève PAS les morts.
static func complete() -> QualiteRepos:
	var qualite := QualiteRepos.new()
	qualite.id = "complete"
	qualite.nom = Traduction.texte("Repos complet")
	qualite.description = Traduction.texte("Tout revient au maximum.")
	qualite.prix_par_personnage = 0
	qualite.rend_tout = true
	qualite.ratio_sp = 1.0
	qualite.slots_max = -1
	qualite.rend_usages = true
	return qualite
