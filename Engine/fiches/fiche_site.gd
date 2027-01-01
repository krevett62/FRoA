@tool
class_name FicheSite
extends Resource

## UN POINT DE LA CARTE RÉGIONALE — un LIEU (ville, donjon, point d'intérêt) ou une ROUTE vers une autre
## région (`type == LIAISON`, rangée dans `FicheRegion.liaisons`). C'est une donnée pure : elle déclare ce
## qu'on y trouve ou ce que l'on traverse, elle ne fait rien elle-même.
##
## ⭐ UNE SEULE DÉFINITION DE CLASSE (décision de l'auteur) : un lieu et une route partagent ici TOUS les
## champs de carte (`id`, `nom`, `description`, `icone`, `case_carte`), lus de la même façon par la carte et
## l'éditeur (`get_icone_carte`, `get_case_carte`, `get_titre`). Ce qui est propre à une route vit dans le
## groupe « Route vers une autre région » et n'est lu que pour `type == LIAISON` (voir `est_une_liaison`).
##
## Rien n'est codé en dur sur une ville : l'auberge, le marchand, l'entraînement et les étages d'un
## donjon viennent d'ici. Les RÈGLES restent ailleurs (Repos, Marche, CreationPersonnage) : ce fichier
## dit seulement ce que le lieu propose et par quoi il est peuplé.
##
## Une ville = un fichier .tres déposé dans res://Resources/Sites, trouvé tout seul par DefinitionsSites
## (comme les personnages de départ dans Resources/Characters).

## Le menu de la compétence est calculé depuis `Competences` : la fiche est `@tool` pour que l'inspecteur
## construise son instance et appelle cette fonction — sans quoi le champ resterait une case de texte où une
## faute de frappe ne se verrait qu'en jeu (voir `MenusDeLInspecteur`).
func _validate_property(propriete: Dictionary) -> void:
	if str(propriete.get("name", "")) == "competence":
		MenusDeLInspecteur.completer_le_menu(propriete, Competences.get_ids())

@export_group("Identité")
## L'identifiant stable du point de carte : il sert aux sauvegardes, aux voyages et aux liens entre fiches.
@export var id: String = ""
## Le nom que le joueur lit (sur la carte, dans la liste des destinations et dans le journal).
@export var nom: String = ""
## Une phrase pour l'auteur : ce qu'on trouve ici (ou ce que l'on traverse). Aucune règle ne la lit.
@export_multiline var description: String = ""
## L'icône du point sur la carte (facultative).
@export var icone: Texture2D
## CASE du point sur la grille hexagonale de sa région : (colonne, rangée), convention odd-r de
## `GrilleHexagonale` (la même que le `TileSet` hexagone et que le `TileMapLayer`). C'est de là que
## `Voyage.chemin` calcule les routes et les durées.
@export var case_carte: Vector2i = Vector2i.ZERO
## Nom affiché quand on est sur place (écran du donjon, par exemple). Vide : on utilise `nom`
@export var nom_affiche: String = ""
## Le type du point : une ville, un donjon, un point d'intérêt, ou une route vers une autre région
## (`GameConstants.TYPE_SITE`).
@export var type: GameConstants.TYPE_SITE = GameConstants.TYPE_SITE.TOWN
## Image de fond de l'écran du lieu
@export var background: Texture2D

@export_group("Ce qu'on trouve sur place")
## Y a-t-il une GUILDE ici ? C'est elle qui propose ses contrats, et son niveau est ce que les quêtes exigent.
@export var has_guild: bool = false
## Y a-t-il une AUBERGE ici ? C'est elle qui ouvre le repos (voir le groupe « Auberge » plus bas).
@export var has_inn: bool = false
## Y a-t-il un MARCHAND ici ? Les boutiques du lieu se déclarent dans le groupe un peu plus bas.
@export var has_merchant: bool = false
## Y a-t-il un ENTRAÎNEMENT ici (la montée de niveau au centre) ?
@export var has_training: bool = false
## Y a-t-il un TEMPLE ici (les sacrements, les bénédictions payantes) ?
@export var has_temple: bool = false

@export_group("Boutiques")
## Les boutiques de ce lieu (des .tres de FicheBoutique, dans res://Resources/Shops) : plusieurs
## marchands peuvent coexister (un forgeron, un apothicaire, une caravane de passage), chacun avec son
## RAYON : des quantités qui s'épuisent, la mémoire de ce qu'on lui a revendu, son or et son réassort.
##
## Ce qui VIT n'est pas ici mais dans `GameState.boutiques` : un .tres est une donnée, et les rayons
## entamés d'une partie n'ont rien à y écrire (voir Marche.get_boutiques).
##
## Un lieu qui n'en déclare AUCUNE reçoit un POINT DE VENTE : un étal vide, qui ne propose rien mais qui
## rachète — le joueur y vend son butin, et rien d'autre.
@export var boutiques: Array[FicheBoutique] = []

@export_group("Auberge")
## Qualités de repos proposées ici, par leur identifiant (« ecurie », « dortoir », « chambre »,
## « suite » : voir Repos.get_qualite). Vide = toutes les qualités des règles.
@export var qualites_auberge: Array[String] = []
## Majoration des prix de l'auberge : 1.0 = prix normal, 1.5 = 50 % plus cher.
@export_range(1.0, 3.0, 0.05) var majoration_prix_auberge: float = 1.0

@export_group("Temple")
## Sacrements proposés ici, par leur identifiant (« benediction », « protection », « soin », « poison »,
## « maladie », « malediction », « resurrection », « miracle » : voir ServicesDuTemple.get_service).
## Vide = TOUS les sacrements des règles, comme pour les qualités de l'auberge : le catalogue dit ce qui
## existe, le LIEU dit ce qu'il propose.
@export var services_temple: Array[String] = []
## Majoration des prix du temple : 1.0 = prix normal, 1.5 = 50 % plus cher.
@export_range(1.0, 3.0, 0.05) var majoration_prix_temple: float = 1.0

@export_group("Donjon")
## Étages de ce site, du premier au dernier (vide pour une ville)
@export var levels: Array[DonjonEtage] = []
## LA PALETTE PAR DÉFAUT DU SITE : les placeables que TOUS ses étages peuvent porter — l'autel et la
## stèle communs à un donjon entier, déclarés une fois au lieu d'être recopiés sur chaque niveau. Un
## étage qui déclare la sienne (voir `DonjonEtage.placeables`) l'emporte.
@export var placeables: Array[FichePlaceable] = []

@export_group("Point d'intérêt")
## CE QU'UN POINT D'INTÉRÊT FAIT — et c'est TOUT ce qu'il fait : rien n'est codé en dur sur un lieu.
## Un lieu de type `SITE` est une ICÔNE sur la carte et une ACTION ; ce groupe dit laquelle.
##
## Les autres groupes restent valides : un point d'intérêt qui déclare `has_inn`, `has_temple` ou
## `boutiques` ouvre l'écran correspondant.
##
## L'ÉCRAN À OUVRIR : le chemin d'une scène (les constantes de `GameConstants`, comme `INN_HUB` ou
## `MARKET_HUB`). Vide = le point d'intérêt AGIT SUR LA CARTE (texte, question, geste, rencontre) et ne
## change pas d'écran. L'équipe reste SUR LA CARTE (voir PartyData.sur_la_carte).
@export_file("*.tscn") var ecran: String = ""
## LE VERBE DU BOUTON, sur la carte : ce qu'on y fait — « Puiser », « Fouiller », « Prier », « Camper ».
## Vide = « Explorer ».
@export var verbe: String = ""
## CE QU'IL DIT OU CE QU'IL DEMANDE, avant d'agir : « L'eau est glacée. Y puiser ? ». Non vide, il est posé
## en QUESTION (on peut renoncer) ; vide, on agit sans rien demander.
@export_multiline var texte_action: String = ""

# L'ÉPREUVE DU LIEU : on pose la question, on répond OUI, et un personnage de la troupe — CELUI QUE LE JOUEUR
# CHOISIT, jamais d'office le meilleur — tente l'épreuve.
#   • RÉUSSITE ⇒ le lieu se résout : son `evenement_reussite` s'il en déclare un (réussite de l'épreuve, ou simple
#                 visite quand il n'y a pas d'épreuve), sinon son geste, ses gains et son combat ;
#   • ÉCHEC    ⇒ `evenement_echec` s'applique À CE PERSONNAGE-LÀ, et le lieu ne bouge que si
#                 `echec_desactive_le_site` le dit ; si `echec_affecte_equipe` est coché, la conséquence
#                 tombe sur TOUTE la troupe.
#
# L'épreuve est FACULTATIVE : sans compétence NI caractéristique, ou avec une difficulté à 0, un lieu se vit
# comme sans épreuve. Avec `echec_desactive_le_site` à FAUX on peut retenter — c'est
# `PointInteret.est_consomme_au_geste` qui consomme le lieu ; le drapeau sert aux lieux qu'un échec gâche pour
# de bon (un mécanisme qui se brise, un gardien qu'on a réveillé).
#
## LA COMPÉTENCE TESTÉE (« athletisme », « perception », « crochetage »… : voir
## GameConstants.get_nom_competence), CHOISIE dans la liste du catalogue (menu de l'inspecteur, voir
## `Competences.get_ids`). Renseignée, c'est ELLE qui est jouée, à la manière du système (d20 :
## modificateur de caractéristique et bonus de compétence ; d100 : seuil de pourcentage). Vide : c'est
## `caracteristique` qui décide.
@export var competence: String = ""
## LA CARACTÉRISTIQUE TESTÉE, quand le lieu n'appelle pas de compétence : desceller une tombe est une affaire
## de FORCE, pas d'athlétisme. `NONE` (le défaut) : aucune épreuve de ce côté. En d100, elle se teste comme
## une compétence, mais avec la caractéristique BRUTE :
## seuil = clamp(cible_d100 + stat brute − difficulté_d100, 5, 95) (voir ReglesD100.seuil_caracteristique).
@export var caracteristique: GameConstants.Abilities = GameConstants.Abilities.NONE
## LA DIFFICULTÉ de l'épreuve (un DD en d20, un seuil en d100). 0 = PAS D'ÉPREUVE : le lieu se vit comme sans
## épreuve, même si une compétence ou une caractéristique traîne dans ses champs.
@export var difficulte: int = 0
## EN d100 : la chance de base (%) de l'épreuve et la difficulté qui la réduit (le d20 lit `difficulte`).
## Formule : seuil = clamp(cible_d100 + compétence totale − difficulté_d100, 5, 95) (voir ReglesD100).
@export var cible_d100: int = 60
## La difficulté d100 retirée au seuil (0 = aucune). Voir `cible_d100`.
@export var difficulte_d100: int = 0
## CE QUI ARRIVE À CELUI QUI ÉCHOUE — un `EvenementVoyage`, le vocabulaire de la route : ses `effets` (des
## dégâts, un soin, une bénédiction, un état — porté par `EffetCapacite.statuts_infliges`), son or, ses objets.
## La fatigue s'écrit donc comme une mésaventure de chemin, sans une règle de plus.
## Il est appliqué AU SEUL PERSONNAGE QUI A TENTÉ : `Voyage.appliquer_evenement` appelé sur une liste d'un
## seul membre (voir `PointInteret.tester`). Vide = l'échec ne coûte rien.
@export var evenement_echec: EvenementVoyage
## CE QUI ARRIVE QUAND LE LIEU EST VÉCU : la RÉUSSITE de l'épreuve, ou la SIMPLE VISITE quand le lieu n'a pas
## d'épreuve (voir `FicheSite.a_un_test`). Le pendant exact de `evenement_echec` : un `EvenementVoyage`, avec
## tout son vocabulaire — son `nom` et son `texte` au journal, ses `effets` sur la troupe (soins, dégâts,
## bénédiction, états portés par les effets), son `or_gain` / `or_perte`, ses `objet_gagne` / `perte_objet`, son `gain`
## de ressources (celui des événements de route calme), son `rencontre` (+ `surprise_possible`) et sa `musique`.
## Il est appliqué à la TROUPE (`Voyage.appliquer_evenement` : c'est la `cible` de l'événement, ALL / ALLY, qui
## trie qui est touché, comme sur la route).
##
## Renseigné, il REMPLACE `geste`, `gain` (fixe et aléatoire) et `rencontre` : c'est lui qui résout le lieu, et
## son gain est versé avec lui (au geste — un lieu dont l'événement porte un combat reste, lui, consommé après la
## victoire, comme `est_consomme_au_geste` le dit). Vide = le lieu se résout comme avant (`geste`, `gain`,
## `rencontre`).
@export var evenement_reussite: EvenementVoyage
## L'ÉCHEC FERME-T-IL LE LIEU ? À `false` (le défaut), on peut retenter autant de fois qu'on veut : seul le
## succès consomme le lieu. À `true`, l'échec l'éteint pour de bon — il reste sur la carte, mais il n'a plus
## rien à donner.
## C'est un drapeau de la fiche ; l'état, lui, vit dans la PARTIE (`GameState.sites_desactives`).
@export var echec_desactive_le_site: bool = false
## L'ÉCHEC TOMBE-T-IL SUR TOUTE LA TROUPE ? À `false` (le défaut), seul celui qui a tenté paie.
## À `true`, l'événement d'échec est appliqué à l'ÉQUIPE ACTIVE ENTIÈRE : un éboulis qui tombe sur tout le
## monde, une malédiction qui suit le groupe. C'est alors la `cible` de l'événement (ALL / ALLY) qui décide
## qui, DANS la troupe, est touché, comme sur la route.
##
## Même règle, autre groupe de cibles : `Voyage.appliquer_evenement` est appelé sur toute l'équipe au lieu
## d'un seul membre (voir `PointInteret.get_cibles_de_l_echec`). Sans équipe active, on retombe sur celui qui
## a tenté — une liste de cibles ne peut pas être vide.
@export var echec_affecte_equipe: bool = false
## LE GESTE DU LIEU : une `FichePlaceable` (voir res://Resources/Placeables) — le vocabulaire des
## placeables, RÉUTILISÉ plutôt que réinventé. Ce sont ses `effets_utilisation` (des `EffetCapacite`, qui
## portent chacun sauvegarde, états et niveau), sa `capacite_d100`, sa `cible_utilisation`, son `message`
## et ses deux bornes de répétition. C'est son `nom` qui apparaît dans le journal (« La source vous
## rend … ») : le nommer.
@export var geste: FichePlaceable
## LA RENCONTRE : le combat que ce lieu déclenche (une `FicheRencontre`). Comme sur la route, il est
## PROPOSÉ et jamais imposé. Vide = aucun combat.
@export var rencontre: FicheRencontre
## L'EMBUSCADE DE CE LIEU : à `true` (le défaut), la rencontre qu'il déclenche peut surprendre — d'un côté
## comme de l'autre, c'est le jet qui décide. À `false`, PERSONNE n'est surpris : on entre par la manche de
## planification (une tombe qu'on descelle ne surprend personne).
##
## C'est la même porte que le `surprise` d'une salle de gardien (voir Dungeon) et que celui d'un événement de
## route (EvenementVoyage.surprise_possible) : un combat déclenché par autre chose qu'un tirage sait comment
## on tombe dessus. Elle ne vaut que pour la `rencontre` DU LIEU : quand `evenement_reussite` porte le
## combat, c'est le `surprise_possible` de l'événement qui parle.
@export var surprise_possible: bool = true
## LA FUITE DE CE LIEU : à `true` (le défaut), le joueur peut tenter de fuir son combat au début d'une manche ;
## à `false`, la fuite est INTERDITE (le bouton Fuir reste affiché, son clic écrit « Impossible de fuir ce
## combat ! » et la manche se résout comme une fuite ratée — voir `Combat._on_btn_fuir_pressed`).
##
## Comme `surprise_possible`, elle appartient au LIEU et non à la fiche de rencontre (`FicheRencontre`) :
## la même table peut servir ici et ailleurs avec des réglages différents. Elle ne vaut que pour la
## `rencontre` DU LIEU ; quand `evenement_reussite` porte le combat, c'est son `fuite_possible` à lui.
@export var fuite_possible: bool = true
## CE QU'IL DONNE, dans le vocabulaire des gains des événements de route (« ressource » avec sa « formule » de
## dés, « objet », « or » — voir `Voyage.appliquer_un_gain`) : un filon rend du matériel, une source de l'eau,
## un rucher du miel.
## C'est une LISTE : une tombe peut rendre des pierres précieuses ET des potions de soin. Une entrée se lit
## comme le gain d'un événement, et plusieurs entrées se donnent à la suite.
@export var gain: Array[Dictionary] = []
## LA LISTE ALÉATOIRE DU LIEU — la même idée que la table d'une créature (`FicheEntite.table_de_tresor` :
## des entrées pondérées, un nombre de tirages, une chance), dans le vocabulaire d'ICI.
##
## FORME (une entrée par gain possible) :
##   `{ "poids": int, "ressource"/"objet"/"or": …, "formule": "1d3" }`
##    • « poids » — la fréquence relative ; 0 = JAMAIS (la ligne reste écrite, se lit, ne sort pas) ;
##    • les autres clés — EXACTEMENT celles de `gain`, lues par `Voyage.appliquer_un_gain` : une ressource du
##      catalogue, un objet (par identifiant, nom affiché ou chemin) ou de l'or.
##
## LES DEUX SE CUMULENT : `gain` est donné À CHAQUE FOIS (la récompense écrite d'avance), et cette table-ci se
## tire EN PLUS, selon `chance_de_gain` et `tirages_de_gain`. Liste vide = rien à tirer.
@export var table_de_gain: Array[Dictionary] = []
## La chance, EN POUR CENT, qu'un tirage ait lieu dans `table_de_gain` (0 = jamais, 100 = toujours).
@export_range(0, 100, 1) var chance_de_gain: int = 100
## Combien de fois on tire dans `table_de_gain` — une expression de dés, comme partout (« 1d1 », « 1d3 », « 2 »).
@export var tirages_de_gain: String = "1d1"
## COMBIEN DE FOIS ON PEUT Y REVENIR — les deux bornes des placeables, à la lettre (voir `Usage`) :
##   • `usage_unique` : UNE SEULE FOIS pour toute la partie (« un gisement épuisé le reste ») ;
##   • `usage_delai_minutes` : on y revient, mais pas avant ce délai, en minutes de JEU (0 = à volonté).
## L'ÉTAT N'EST PAS ICI (une fiche est une donnée) : la partie retient l'heure du dernier usage dans
## `GameState.usages_sites`, comme `usages_placeables` pour les placeables.
@export var usage_unique: bool = false
## Le délai pour y revenir, en minutes de JEU (0 = à volonté) — voir le commentaire du groupe ci-dessus.
@export var usage_delai_minutes: float = 0.0

@export_group("Route vers une autre région")
## LES CHAMPS D'UNE ROUTE (type LIAISON) : ils vivent dans la même classe qu'un lieu, et ne sont lus que
## lorsque `type == GameConstants.TYPE_SITE.LIAISON`. Une route n'est PAS un lieu : on la franchit, l'arrivée
## est de l'autre côté (voir GameState.changer_de_region). Elle vit dans `FicheRegion.liaisons`.
##
## Les régions se citent par IDENTIFIANT, jamais par référence, comme `FicheSite.voisins` : une sauvegarde
## doit pouvoir citer une région qu'on renommera plus tard.
##
## La région vers où l'on débouche, par son identifiant (voir DefinitionsRegions.get_region).
@export var region_cible: String = ""
## Le POINT D'ARRIVÉE dans la région visée, par son identifiant : un LIEU (`FicheRegion.sites`) OU une ROUTE
## (`FicheRegion.liaisons`) — les deux sont des FicheSite, et `FicheRegion.get_point` cherche dans les deux.
##
## Sur un lieu, l'équipe s'arrête (services, hub, reprise d'exploration) ; sur une route, elle se tient sur la
## route (`PartyData.porte_id`), prête à la franchir. Vide = la porte de retour vers la région quittée si la
## région visée en a une (voir GameState._porte_de_retour_de), sinon son lieu de départ
## (`FicheRegion.get_site_de_depart`).
@export var site_arrivee: String = ""
## Combien d'heures demande la traversée. C'est une durée écrite et non une distance : les deux cartes sont
## différentes, il n'y a aucune route à mesurer entre elles.
##
## Elle avance l'horloge et fatigue comme une route ordinaire (Fatigue.PAR_HEURE_ROUTE), mais ne tire AUCUN
## ÉVÉNEMENT de la région d'arrivée : la table d'événements d'une région ne concerne que ses propres routes.
## Ce qui se passe pendant la traversée, c'est `evenements`, juste en dessous.
##
## 0 = on passe sans que le temps avance.
@export_range(0.0, 240.0, 0.5) var heures: float = 0.0
## Les événements de la traversée : on RÉUTILISE `EvenementVoyage`, celui des routes (poids, table de
## nuit, embuscade, statut du combat, objet perdu, trouvaille, or…).
##
## Ils sont jugés UNE FOIS, au passage, par le même chemin qu'une embuscade de route :
## `Voyage.appliquer_evenement` les applique, la carte journalise et propose le combat.
##
## VIDE = rien ne se passe.
@export var evenements: Array[EvenementVoyage] = []

@export_group("Monde")
## Site de départ de la guilde : c'est là que commence une nouvelle partie
@export var site_de_depart: bool = false

@export_group("Audio")
## La MUSIQUE du lieu, jouée dès qu'on y entre (le hub pour une ville, et ses services : auberge, taverne, marché,
## temple, entraînement — tous lisent `GameState.site_actuel`, donc la même musique ne redémarre pas d'un écran
## à l'autre). Pour un donjon, la musique propre vient des ÉTAGES (`DonjonEtage.musique`), pas d'ici.
## Sur la CARTE, elle joue à l'ARRIVÉE sur le site (`Son.musique_de_site_a_l_arrivee`), avec le repli
## `ConfigurationPartie.son_site_generique` pour un site autre qu'une ville.
## VIDE (le défaut) = silence : sans donnée, rien n'est joué.
@export var musique: AudioStream = null
## LE SON DE LA RÉUSSITE du lieu : joué quand sa récompense est versée — la réussite de son épreuve ou sa visite
## (`worldmap.gd::_resoudre_le_point_d_interet`), ET la VICTOIRE de son combat avec la livraison du butin
## (`_livrer_le_butin_attendu`) ; porte `Son.musique_d_evenement_de_site`. Un événement de réussite qui déclare
## sa propre musique (`EvenementVoyage.musique`) passe devant. VIDE = silence (pas de repli générique : le
## générique de la configuration est le son de l'ARRIVÉE sur le lieu, `musique`).
## ⚠️ L'ÉVÉNEMENT DE RÉUSSITE EST À PART DE L'ARRIVÉE SUR LE SITE : ce son n'est PAS la musique d'arrivée
## (`musique`).
@export var musique_reussite: AudioStream = null
## LE SON DE L'ÉCHEC du lieu : joué quand son ÉPREUVE rate (`worldmap.gd::_resoudre_l_epreuve`, porte
## `Son.musique_d_evenement_d_echec_de_site`). Un événement d'échec qui déclare sa propre musique
## (`EvenementVoyage.musique`) passe devant. VIDE = silence (pas de repli générique).
## ⚠️ Un COMBAT perdu n'entre pas ici : il joue sa propre défaite (`son_defaite`) et ramène au hub.
@export var musique_echec: AudioStream = null


## ==============================================================================
## CE QUE LE LIEU PROPOSE (utilisé par les écrans)
## ==============================================================================

## Ce site propose-t-il ce service ? Les écrans s'en servent pour activer ou griser leurs boutons.
## Services connus : "guilde", "auberge", "marchand", "entrainement", "temple".
func a_un_service(service: String) -> bool:
	match service:
		"guilde":
			return has_guild
		"auberge":
			return has_inn
		"marchand":
			return has_merchant
		"entrainement":
			return has_training
		"temple":
			return has_temple
	return false


## Une ROUTE neuve (type LIAISON) — le seul endroit où un point de carte naît en route, pour que le type ne
## s'oublie jamais (éditeur de région, essais).
static func nouvelle_liaison() -> FicheSite:
	var liaison := FicheSite.new()
	liaison.type = GameConstants.TYPE_SITE.LIAISON
	return liaison


## L'ICÔNE DU MARQUEUR, sur la carte : celle que CETTE fiche déclare (`icone`), ou null.
##
## ⚠️ AUCUN REPLI PAR TYPE : une région dont l'image a déjà ses points peints — ou une fiche laissée sans
## icône — ne doit pas voir une icône se superposer à son dessin. La carte et l'éditeur lisent tous les deux
## cette porte-ci : ils disent donc la même chose.
func get_icone_carte() -> Texture2D:
	return icone


## La CASE du point sur la grille de sa région (la même porte pour un lieu et pour une route).
func get_case_carte() -> Vector2i:
	return case_carte


func est_une_ville() -> bool:
	return type == GameConstants.TYPE_SITE.TOWN


func est_un_donjon() -> bool:
	return type == GameConstants.TYPE_SITE.DONJON


## Le POINT D'INTÉRÊT (le type s'appelle `SITE`) : une icône sur la carte et une action, pas forcément
## d'écran. Voir le groupe « Point d'intérêt » et `PointInteret` pour les règles.
func est_un_point_d_interet() -> bool:
	return type == GameConstants.TYPE_SITE.SITE


## La ROUTE vers une autre région (`FicheRegion.liaisons`) : ce n'est pas un lieu, on la franchit.
func est_une_liaison() -> bool:
	return type == GameConstants.TYPE_SITE.LIAISON


## Nom à afficher : `nom_affiche` quand il y en a un (un lieu sur place), sinon `nom`, à défaut l'identifiant.
func get_titre() -> String:
	var affiche := nom_affiche.strip_edges()
	if not affiche.is_empty():
		return affiche
	var titre := nom.strip_edges()
	return titre if not titre.is_empty() else id


## Le genre de point, en un mot (« Ville », « Donjon », « Point d'intérêt », « Route »), affiché à côté du nom.
func get_type_texte() -> String:
	if est_une_liaison():
		return Traduction.texte("SITE_TYPE_LIAISON_TEXT")
	if est_un_donjon():
		return Traduction.texte("SITE_TYPE_DONJON_TEXT")
	if est_un_point_d_interet():
		return Traduction.texte("SITE_TYPE_TEXTE_TEXT")
	return Traduction.texte("SITE_TYPE_VILLE_TEXT")


## Étages du donjon, du premier au dernier
func get_etages() -> Array[DonjonEtage]:
	var etages: Array[DonjonEtage] = []
	for etage in levels:
		if etage != null:
			etages.append(etage)
	return etages


## Qualités de repos de cette auberge : celles déclarées ici, sinon toutes celles des règles.
## Les identifiants sont traduits en qualités réelles (Repos reste la seule source de vérité).
func get_qualites_auberge() -> Array[QualiteRepos]:
	var liste: Array[QualiteRepos] = []
	if qualites_auberge.is_empty():
		return Repos.get_qualites()
	for identifiant in qualites_auberge:
		var qualite := Repos.get_qualite(identifiant)
		if qualite != null:
			liste.append(qualite)
	return liste


## Prix d'une nuit ici : celui des règles, majoré si le lieu est isolé
func get_prix_auberge(qualite: QualiteRepos, nb_personnages: int) -> int:
	return Repos.cout_total(qualite, nb_personnages, majoration_prix_auberge)


## LES SACREMENTS DE CE TEMPLE : ceux qu'il DÉCLARE, ou tous ceux des règles s'il ne dit rien — la règle
## des qualités de l'auberge ci-dessus (voir FicheSite.qualites_auberge). Un identifiant inconnu est ignoré
## plutôt que de faire échouer l'écran : on peut renommer ou retirer un sacrement du catalogue sans casser
## les lieux qui le proposaient.
func get_services_temple() -> Array[FicheSacrement]:
	if services_temple.is_empty():
		return ServicesDuTemple.get_services()
	var liste: Array[FicheSacrement] = []
	for identifiant in services_temple:
		var service := ServicesDuTemple.get_service(identifiant)
		if service != null:
			liste.append(service)
	return liste


## Prix d'un sacrement ici : celui des règles, majoré si le lieu est isolé (et multiplié par le niveau du
## fidèle quand le sacrement le demande — voir ServicesDuTemple.cout_pour).
## Le paramètre s'appelle `identifiant` et non `id` : `id` est déjà le champ de la FICHE (`FicheSite.id`).
func get_prix_temple(identifiant: String, perso: FicheEntite) -> int:
	return ServicesDuTemple.cout_pour(identifiant, perso, majoration_prix_temple)


## Le même prix, écrit comme on l'annonce : « 50 po », « 1 500 po (500 × niveau 3) ».
func get_texte_prix_temple(identifiant: String, perso: FicheEntite) -> String:
	return ServicesDuTemple.get_texte_cout(identifiant, perso, majoration_prix_temple)


## ==============================================================================
## LA PALETTE DES PLACEABLES DE CE SITE
## ==============================================================================

## LA PALETTE D'UN ÉTAGE : celle de l'ÉTAGE s'il en déclare une, sinon celle du SITE. C'est la règle du
## spécifique qui prime, et c'est ICI qu'elle se lit, parce qu'un étage ne connaît pas son site.
func get_palette_placeables(etage: DonjonEtage = null) -> Array[FichePlaceable]:
	if etage != null and not etage.placeables.is_empty():
		return etage.placeables
	var palette: Array[FichePlaceable] = []
	for placeable in placeables:
		if placeable != null:
			palette.append(placeable)
	return palette


## Le placeable de la palette dont le CODE est celui-là (l'éditeur de cartes le cherche en relisant une
## grille).
func get_placeable_par_code(code: String, etage: DonjonEtage = null) -> FichePlaceable:
	for placeable in get_palette_placeables(etage):
		if placeable.code == code:
			return placeable
	return null


## ==============================================================================
## LA LISTE ALÉATOIRE DU LIEU
## ==============================================================================

## LES ENTRÉES QUE L'ON PEUT VRAIMENT TIRER : celles qui portent un gain ET un POIDS non nul. C'est la règle
## des poids du projet, la même que pour un butin (`FicheRencontre.get_entrees_tirables`) : un poids de 0 veut
## dire JAMAIS. Une entrée sans gain (« ressource », « objet » ou « or ») est ignorée.
func get_gains_tirables() -> Array[Dictionary]:
	var sortie: Array[Dictionary] = []
	for entree in table_de_gain:
		if entree.is_empty():
			continue
		if not (entree.has("ressource") or entree.has("objet") or entree.has("or")):
			continue
		if int(entree.get("poids", 10)) <= 0:
			continue
		sortie.append(entree)
	return sortie


## Ce lieu a-t-il quelque chose à TIRER ? C'est la question que se pose `PointInteret.est_utile` : un lieu
## qui n'a qu'une liste aléatoire doit ouvrir son bouton.
func a_un_gain_aleatoire() -> bool:
	return not get_gains_tirables().is_empty()


## ==============================================================================
## L'ÉPREUVE DU LIEU
## ==============================================================================

## CE LIEU DEMANDE-T-IL UNE ÉPREUVE ? Une DIFFICULTÉ à 0 veut dire AUCUNE ÉPREUVE, quels que soient les
## champs qui traînent à côté ; la compétence (si renseignée) ou la caractéristique dit seulement QUOI
## tester.
func a_un_test() -> bool:
	var a_quelque_chose := (
		not competence.strip_edges().is_empty() or caracteristique != GameConstants.Abilities.NONE
	)
	if not a_quelque_chose:
		return false
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20:
		return difficulte > 0
	# En d100, la donnée porte sa cible en % (0 = aucune épreuve) et sa difficulté d100.
	return cible_d100 > 0


## LE NOM DE CE QU'ON TESTE, tel qu'il se lit à l'écran : « Athlétisme », « Force ». Vide quand il n'y a rien
## à tester.
## Les mots viennent du catalogue (`GameConstants`) : le lieu n'invente pas le nom de sa compétence.
func get_nom_du_test() -> String:
	if not competence.strip_edges().is_empty():
		return GameConstants.get_nom_competence(competence)
	var nom_stat := FicheEntite.nom_stat_pour_ability(caracteristique)
	if nom_stat.is_empty():
		return ""
	return GameConstants.get_nom_caracteristique(nom_stat)
