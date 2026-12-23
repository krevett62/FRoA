class_name FicheSite
extends Resource

## Un LIEU de la région : une ville, un donjon, un point d'intérêt. C'est une **donnée pure** :
## elle déclare ce qu'on y trouve, elle ne fait rien elle-même.
##
## Rien n'est codé en dur sur une ville : l'auberge, le marchand, l'entraînement et les
## étages d'un donjon viennent d'ici. Les RÈGLES, elles, restent là où elles sont déjà
## (Repos pour le repos, Marche pour le commerce, CreationPersonnage pour la création) :
## ce fichier ne fait que dire ce que le lieu propose, et par quoi il est peuplé.
##
## Une ville = un fichier .tres déposé dans res://Resources/Sites. Elle est alors trouvée
## toute seule par DefinitionsSites (comme les personnages de départ le sont depuis
## Resources/Characters), sans aucune ligne de code à ajouter.

@export_group("Identité")
## Identifiant stable : il sert aux sauvegardes et aux voyages entre sites
@export var id: String = ""
## Le nom du lieu, tel qu'il se lit dans la liste des destinations et dans le journal.
@export var nom: String = ""
## Nom affiché quand on est sur place (écran du donjon, par exemple). Vide : on utilise `nom`
@export var nom_affiche: String = ""
## Une phrase pour l'auteur et pour la fiche du lieu : ce qu'on y trouve. Aucune règle ne la lit.
@export_multiline var description: String = ""
## Le type du lieu : une ville, un donjon… (`GameConstants.TYPE_SITE`).
@export var type: GameConstants.TYPE_SITE = GameConstants.TYPE_SITE.TOWN
## Image de fond de l'écran du lieu
@export var background: Texture2D
## Icône sur une carte du monde (facultatif)
@export var icone: Texture2D
## Position sur la carte du monde, en PIXELS de l'image de la région (FicheRegion.fond_carte) :
## 0,0 = coin haut-gauche. C'est de là que Voyage calcule les distances.
@export var position_carte: Vector2 = Vector2.ZERO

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
## ⭐ LES BOUTIQUES DE CE LIEU (des .tres de FicheBoutique, dans res://Resources/Shops) : plusieurs
## marchands peuvent coexister — un forgeron, un apothicaire, une caravane de passage — et chacun a
## son RAYON : des quantités qui s'épuisent, la mémoire de ce qu'on lui a revendu, son or et son
## réassort.
##
## ⚠️ Ce qui VIT n'est pas ici, mais dans `GameState.boutiques` : un .tres est une donnée, et les
## rayons entamés d'une partie n'ont rien à y écrire. Voir Marche.get_boutiques.
##
## ⭐ UN LIEU QUI N'EN DÉCLARE AUCUNE reçoit un POINT DE VENTE : un étal vide, qui ne propose rien
## mais qui rachète — le joueur y vend son butin, et rien d'autre. C'est ce qui remplace l'ancienne
## liste `merchant` (un seul marchand, sans or ni quantités ni mémoire).
@export var boutiques: Array[FicheBoutique] = []

@export_group("Auberge")
## Qualités de repos proposées ici, par leur identifiant (« ecurie », « dortoir », « chambre »,
## « suite » : voir Repos.get_qualite). Vide = toutes les qualités des règles.
## Un village peut n'avoir qu'un dortoir, une capitale proposer la suite seigneuriale.
@export var qualites_auberge: Array[String] = []
## Majoration des prix de l'auberge : 1.0 = prix normal, 1.5 = 50 % plus cher
## (une auberge isolée au bout de la région, par exemple)
@export_range(1.0, 3.0, 0.05) var majoration_prix_auberge: float = 1.0

@export_group("Temple")
## Sacrements proposés ici, par leur identifiant (« benediction », « protection », « soin », « poison »,
## « maladie », « malediction », « resurrection », « miracle » : voir ServicesDuTemple.get_service).
## Vide = TOUS les sacrements des règles, comme pour les qualités de l'auberge.
##
## ⭐ C'est ce qui permet au temple d'un village de ne faire que des soins et des bénédictions, et à
## celui d'une grande ville de ressusciter les morts : le catalogue dit ce qui existe, le LIEU dit ce
## qu'il propose.
@export var services_temple: Array[String] = []
## Majoration des prix du temple : 1.0 = prix normal, 1.5 = 50 % plus cher
## (le même réglage que celui de l'auberge, pour la même raison)
@export_range(1.0, 3.0, 0.05) var majoration_prix_temple: float = 1.0

@export_group("Donjon")
## Étages de ce site, du premier au dernier (vide pour une ville)
@export var levels: Array[DonjonEtage] = []
## ⭐ LA PALETTE PAR DÉFAUT DU SITE : les placeables que TOUS ses étages peuvent porter — l'autel et
## la stèle communs à un donjon entier, déclarés une fois au lieu d'être recopiés sur chaque niveau.
## Un étage qui déclare la sienne (voir `DonjonEtage.placeables`) l'emporte : le spécifique prime.
@export var placeables: Array[FichePlaceable] = []

@export_group("Point d'intérêt")
## ⭐⭐⭐ CE QU'UN POINT D'INTÉRÊT FAIT — et c'est TOUT ce qu'il fait : rien n'est codé en dur sur un lieu
## (idée de l'auteur, 7 déc. 2026 : « je cherche tes idées pour les fonctions qu'on peut leur attribuer »).
## Un lieu de type `SITE` est une ICÔNE sur la carte et une ACTION ; ce groupe dit laquelle.
##
## ⚠️ LES AUTRES GROUPES RESTENT VALIDES : un point d'intérêt qui déclare `has_inn`, `has_temple` ou
## `boutiques` ouvre l'écran correspondant, un autre peut avoir des `voisins` et servir de raccourci.
##
## L'ÉCRAN À OUVRIR : le chemin d'une scène (les constantes de `GameConstants`, comme `INN_HUB` ou
## `MARKET_HUB`). Vide = le point d'intérêt AGIT SUR LA CARTE (texte, question, geste, rencontre) et ne
## change pas d'écran. ⚠️ L'équipe reste SUR LA CARTE (voir PartyData.sur_la_carte) : visiter l'auberge de
## relais ne l'installe pas dedans.
@export_file("*.tscn") var ecran: String = ""
## LE VERBE DU BOUTON, sur la carte : ce qu'on y fait — « Puiser », « Fouiller », « Prier », « Camper ».
## Vide = « Explorer ». Sans lui, le bouton annoncerait « Entrer dans la source », ce qui ne veut rien dire.
@export var verbe: String = ""
## CE QU'IL DIT OU CE QU'IL DEMANDE, avant d'agir : « L'eau est glacée. Y puiser ? ». Non vide, il est posé
## en QUESTION (on peut renoncer) ; vide, on agit sans rien demander.
@export_multiline var texte_action: String = ""

# ⭐⭐⭐ L'ÉPREUVE DU LIEU — demande de l'auteur, 10 déc. 2026 : « pour les sites (points d'intérêt), ajouter un
# champ caractéristique un champ compétence et un champ difficulté. Répondre oui à la question testera la
# capacité ou la compétence réglée -> réussite on résoud le site comme prévu / échec -> on insère un évènement
# d'échec et un bool "désactive le site" ».
#
# Le déroulement, tel que l'auteur l'a écrit sur l'exemple de sa tombe : on demande « Voulez-vous desceller ? »,
# on répond OUI, et là un personnage de la troupe — CELUI QUE LE JOUEUR CHOISIT, jamais d'office le meilleur :
# « laisser le choix ici plutôt que de tester uniquement le meilleur ! » — tente l'épreuve.
#   • RÉUSSITE ⇒ le lieu se résout comme avant (son geste, ses gains, son combat) ;
#   • ÉCHEC    ⇒ `evenement_echec` est appliqué À CE PERSONNAGE-LÀ — « on subit un peu de fatigue ou de faibles
#                 dégâts sur la personne qui a effectué le test » — et le lieu, lui, ne bouge que si
#                 `echec_desactive_le_site` le dit. ⭐ SAUF si `echec_affecte_equipe` est coché : la conséquence
#                 tombe alors sur TOUTE la troupe (demande de l'auteur : « parfois il peut aussi déclencher une
#                 conséquence pour tous »).
#
# ⚠️⚠️ L'ÉPREUVE EST FACULTATIVE, ET VIDE ELLE NE CHANGE RIEN : sans compétence NI caractéristique, ou avec une
# difficulté à 0, un lieu se vit exactement comme avant (c'est le cas de tous les lieux déjà écrits).
#
# ⭐ SUR LE MODÈLE DE LA TOMBE DE L'AUTEUR : `echec_desactive_le_site` reste à FAUX, et l'on peut retenter —
# « mais cela ne "désactive" pas le site on peu retenter, seule la réussite + la résolution du combat désactive
# le site ». C'est la consommation ordinaire, celle de `PointInteret.est_consomme_au_geste`, qui fait ce
# travail-là ; le drapeau, lui, sert aux lieux qu'un échec gâche POUR DE BON (un mécanisme qui se brise, un
# gardien qu'on a réveillé).
#
## LA COMPÉTENCE TESTÉE (« athletisme », « perception », « crochetage »… : voir
## GameConstants.get_nom_competence). Renseignée, c'est ELLE qui est jouée — et elle est jouée à la manière du
## système (le d20 y ajoute le modificateur de sa caractéristique et le bonus de compétence, le d100 son
## seuil de pourcentage). Vide : c'est `caracteristique` qui décide.
@export var competence: String = ""
## LA CARACTÉRISTIQUE TESTÉE, quand le lieu n'appelle pas de compétence : desceller une tombe est une affaire
## de FORCE, pas d'athlétisme. `NONE` (le défaut) : aucune caractéristique, donc aucune épreuve de ce côté.
@export var caracteristique: GameConstants.Abilities = GameConstants.Abilities.NONE
## LA DIFFICULTÉ de l'épreuve (un DD en d20, un seuil en d100). ⚠️ 0 = PAS D'ÉPREUVE : le lieu se vit comme
## avant, même si une compétence ou une caractéristique traîne dans ses champs.
@export var difficulte: int = 0
## ⭐ CE QUI ARRIVE À CELUI QUI ÉCHOUE — un `EvenementVoyage`, exactement le vocabulaire de la route : ses
## `effets` (des dégâts, un soin, une bénédiction), son `statut_inflige`, son or, ses objets. La fatigue dont
## parle l'auteur s'écrit donc comme une mésaventure de chemin, sans une règle de plus.
## ⚠️ IL EST APPLIQUÉ AU SEUL PERSONNAGE QUI A TENTÉ, jamais à la troupe : c'est `Voyage.appliquer_evenement`
## appelé sur une liste d'un seul membre (voir `PointInteret.tester`). Vide = l'échec ne coûte rien.
@export var evenement_echec: EvenementVoyage
## ⭐⭐ L'ÉCHEC FERME-T-IL LE LIEU ? À `false` (le défaut, et le choix de l'auteur sur sa tombe), on peut
## retenter autant de fois qu'on veut : seul le succès consomme le lieu, à sa manière ordinaire.
## À `true`, l'échec l'éteint pour de bon — il reste sur la carte, mais il n'a plus rien à donner.
## ⚠️ C'EST UN DRAPEAU DE LA FICHE ; l'état, lui, vit dans la PARTIE (`GameState.sites_desactives`) : une
## fiche est une donnée, et le fait qu'on ait raté là ne s'y écrit pas.
@export var echec_desactive_le_site: bool = false
## ⭐⭐ L'ÉCHEC TOMBE-T-IL SUR TOUTE LA TROUPE ? Demande de l'auteur (10 déc. 2026) : « ajoute un second bool
## "echec_affecte_equipe", un échec par défaut affecte uniquement le personnage qui tente comme tu as fait mais
## parfois il peut aussi déclencher une conséquence pour tous c'est bien d'avoir l'option ».
##
## À `false` — LE DÉFAUT, et ce que l'auteur a décrit sur sa tombe (« on subit un peu de fatigue ou de faibles
## dégâts sur la personne qui a effectué le test ») — seul celui qui a tenté paie.
## À `true`, l'événement d'échec est appliqué à l'ÉQUIPE ACTIVE ENTIÈRE : un éboulis qui tombe sur tout le
## monde, une malédiction qui suit le groupe. ⭐ C'est alors la `cible` de l'événement (ALL / ALLY) qui décide
## qui, DANS la troupe, est touché — exactement comme sur la route, et sans une règle de plus.
##
## ⚠️⚠️ LA MÊME RÈGLE, UN AUTRE GROUPE DE CIBLES : rien n'est réécrit ici, c'est `Voyage.appliquer_evenement`
## appelé sur toute l'équipe au lieu d'un seul membre (voir `PointInteret.get_cibles_de_l_echec`). Sans équipe
## active, on retombe sur celui qui a tenté — une liste de cibles ne peut pas être vide.
@export var echec_affecte_equipe: bool = false
## ⭐⭐ LE GESTE DU LIEU : une `FichePlaceable` (voir res://Resources/Placeables) — le vocabulaire des
## placeables, RÉUTILISÉ plutôt que réinventé. Ce sont ses `effets_utilisation` (des `EffetCapacite`), son
## `statut_utilisation`, sa `cible_utilisation`, son `message`, et ses deux bornes de répétition.
## ⚠️ C'est son `nom` qui apparaît dans le journal (« La source vous rend … ») : nommez-le donc.
@export var geste: FichePlaceable
## LA RENCONTRE : le combat que ce lieu déclenche (une `TableDonjon`). Comme sur la route, il est
## PROPOSÉ et jamais imposé. Vide = aucun combat.
@export var rencontre: TableDonjon
## ⭐⭐ L'EMBUSCADE DE CE LIEU : à `true` (le défaut), la rencontre qu'il déclenche peut surprendre — d'un
## côté comme de l'autre, c'est le jet qui décide. À `false`, PERSONNE n'est surpris : on entre par la
## manche de planification.
##
## Demande de l'auteur (10 déc. 2026) : « j'ai encore eu la surprise (dans l'autre sens) sur l'évènement de
## la tombe. Je préfère que ce soit paramétrable (fouille de la tombe pas de surprise d'aucun côté, attaque
## sur la route surprise possible des deux côtés...) ». Une tombe qu'on descelle ne surprend personne : on
## sait ce qu'on fait, et ce qu'il y a dedans le sait aussi.
##
## ⚠️ C'est la même porte que le `surprise` d'une salle de gardien (voir Dungeon) et que celui d'un événement
## de route (EvenementVoyage.surprise_possible) : un combat déclenché par autre chose qu'un tirage sait
## comment on tombe dessus.
@export var surprise_possible: bool = true
## ⭐⭐ CE QU'IL DONNE, dans le vocabulaire des gains des événements de route (« ressource » avec sa
## « formule » de dés, « objet », « or » — voir `Voyage.appliquer_un_gain`). C'est ainsi qu'un filon rend du
## matériel, une source de l'eau, un rucher du miel : ce que les chemins savaient déjà faire, un lieu posé sur
## la carte le sait maintenant aussi, et sans qu'aucune règle ait été réécrite.
## ⚠️ C'EST UNE LISTE, et c'est voulu : une tombe peut rendre des pierres précieuses ET des potions de soin
## (demande de l'auteur, 7 déc. 2026). Une entrée se lit donc comme le gain d'un événement, et plusieurs
## entrées se donnent à la suite.
@export var gain: Array[Dictionary] = []
## ⭐⭐ LA LISTE ALÉATOIRE DU LIEU — la même idée que la table d'une créature (`FicheEntite.table_de_tresor` :
## des entrées pondérées, un nombre de tirages, une chance), mais dans le vocabulaire d'ICI. Demande de
## l'auteur, 10 déc. 2026 : « pour les sites (de type site): on peut régler une liste de gains fixe, est-ce
## qu'on pourrait aussi y régler une liste aléatoire comme sur les entités? »
##
## FORME (une entrée par gain possible) :
##   `{ "poids": int, "ressource"/"objet"/"or": …, "formule": "1d3" }`
##    • « poids » — la fréquence relative ; **0 = JAMAIS** (la ligne reste écrite, se lit, ne sort pas) ;
##    • les autres clés — EXACTEMENT celles de `gain`, lues par `Voyage.appliquer_un_gain` : une ressource du
##      catalogue, un objet (par identifiant, nom affiché ou chemin) ou de l'or. C'est ce qui permet à une
##      liste aléatoire de rendre du matériel de camp, ce qu'une table de trésor d'objet ne sait pas faire.
##
## ⚠️ LES DEUX SE CUMULENT : `gain` est donné À CHAQUE FOIS (la récompense écrite d'avance), et cette table-ci
## se tire EN PLUS, selon `chance_de_gain` et `tirages_de_gain`. Liste vide = rien à tirer, donc RIEN NE CHANGE
## pour les lieux qui n'en déclarent pas.
@export var table_de_gain: Array[Dictionary] = []
## La chance, EN POUR CENT, qu'un tirage ait lieu dans `table_de_gain` (0 = jamais, 100 = toujours).
@export_range(0, 100, 1) var chance_de_gain: int = 100
## Combien de fois on tire dans `table_de_gain` — une expression de dés, comme partout (« 1d1 », « 1d3 », « 2 »).
@export var tirages_de_gain: String = "1d1"
## ⭐ COMBIEN DE FOIS ON PEUT Y REVENIR — les deux bornes des placeables, à la lettre (voir `Usage`) :
##   • `usage_unique` : UNE SEULE FOIS pour toute la partie (« un gisement épuisé le reste ») ;
##   • `usage_delai_minutes` : on y revient, mais pas avant ce délai, en minutes de JEU (0 = à volonté).
## ⚠️ L'ÉTAT N'EST PAS ICI (une fiche est une donnée) : la partie retient l'heure du dernier usage dans
## `GameState.usages_sites`, exactement comme `usages_placeables` le fait pour les placeables.
@export var usage_unique: bool = false
## Le délai pour y revenir, en minutes de JEU (0 = à volonté) — voir le commentaire du groupe ci-dessus.
@export var usage_delai_minutes: float = 0.0

@export_group("Monde")
## Sites que l'on peut rejoindre DEPUIS CELUI-CI (voyages), par leur identifiant.
## Ce sont des identifiants et non des références directes : un lieu ne se référence pas
## lui-même (cela faisait une boucle de ressources), et une sauvegarde peut citer un site
## qu'on renommera plus tard. Voir DefinitionsSites.get_voisins().
@export var voisins: Array[String] = []
## Site de départ de la guilde : c'est là que commence une nouvelle partie
@export var site_de_depart: bool = false


## ==============================================================================
## CE QUE LE LIEU PROPOSE (utilisé par les écrans)
## ==============================================================================

## Ce site propose-t-il ce service ? Les écrans s'en servent pour activer ou griser
## leurs boutons : un village sans temple ne doit pas offrir de porte vers rien.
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


func est_une_ville() -> bool:
	return type == GameConstants.TYPE_SITE.TOWN


func est_un_donjon() -> bool:
	return type == GameConstants.TYPE_SITE.DONJON


## ⭐ Le POINT D'INTÉRÊT (le type s'appelle `SITE`) : une icône sur la carte et une action — pas forcément
## d'écran. Voir le groupe « Point d'intérêt » plus bas, et `PointInteret` pour les règles.
func est_un_point_d_interet() -> bool:
	return type == GameConstants.TYPE_SITE.SITE


## Nom à afficher, avec repli sur le nom court
func get_titre() -> String:
	return nom_affiche if not nom_affiche.is_empty() else nom


## Le genre de lieu, en un mot : les écrans peuvent l'afficher à côté du nom
## (« Cendregarde — Ville », « Cryptes de Cendregarde — Donjon »).
func get_type_texte() -> String:
	if est_un_donjon():
		return "Donjon"
	if est_un_point_d_interet():
		return "Point d'intérêt"
	return "Ville"


## ⭐⭐⭐ L'ICÔNE DU MARQUEUR, sur la carte : celle que CETTE fiche déclare, sinon celle de son TYPE (voir
## `GameConstants.DOSSIER_ICONES_CARTE` — « town.png », « donjon.png », « site.png »). Un lieu n'est donc
## jamais sans icône, et personne n'a à l'assigner à la main.
## ⚠️ Le nom du fichier vient de la VALEUR de l'énuméré (`TYPE_SITE.keys()[type]`) : renommer une valeur de
## `TYPE_SITE` demande de renommer son image. Une image absente ne casse rien — le marqueur reste un texte.
func get_icone_carte() -> Texture2D:
	if icone != null:
		return icone
	var nom_fichier := str(GameConstants.TYPE_SITE.keys()[type]).to_lower()
	return load("%s%s.png" % [GameConstants.DOSSIER_ICONES_CARTE, nom_fichier])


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


## ⭐⭐ LES SACREMENTS DE CE TEMPLE : ceux qu'il DÉCLARE, ou tous ceux des règles s'il ne dit rien —
## exactement la règle des qualités de l'auberge juste au-dessus (voir FicheSite.qualites_auberge).
## Un identifiant inconnu est ignoré plutôt que de faire échouer l'écran : c'est ce qui permet de
## renommer ou de retirer un sacrement du catalogue sans casser les lieux qui le proposaient.
func get_services_temple() -> Array:
	if services_temple.is_empty():
		return ServicesDuTemple.get_services()
	var liste: Array = []
	for identifiant in services_temple:
		var service := ServicesDuTemple.get_service(identifiant)
		if not service.is_empty():
			liste.append(service)
	return liste


## Prix d'un sacrement ici : celui des règles, majoré si le lieu est isolé (et multiplié par le niveau
## du fidèle quand le sacrement le demande — voir ServicesDuTemple.cout_pour).
## ⚠️ Le paramètre s'appelle `identifiant` et non `id` : `id` est déjà le champ de la FICHE (`FicheSite.id`,
## l'identifiant du lieu) — le masquer ferait un avertissement à chaque rechargement du script.
func get_prix_temple(identifiant: String, perso: FicheEntite) -> int:
	return ServicesDuTemple.cout_pour(identifiant, perso, majoration_prix_temple)


## Le même prix, écrit comme on l'annonce : « 50 po », « 1 500 po (500 × niveau 3) ».
func get_texte_prix_temple(identifiant: String, perso: FicheEntite) -> String:
	return ServicesDuTemple.get_texte_cout(identifiant, perso, majoration_prix_temple)


## ==============================================================================
## LA PALETTE DES PLACEABLES DE CE SITE
## ==============================================================================

## ⭐ LA PALETTE D'UN ÉTAGE : celle de l'ÉTAGE s'il en déclare une, sinon celle du SITE. C'est la
## règle du spécifique qui prime, comme partout — et c'est ICI qu'elle se lit, parce qu'un étage ne
## connaît pas son site (c'est le site qui connaît ses étages).
func get_palette_placeables(etage: DonjonEtage = null) -> Array[FichePlaceable]:
	if etage != null and not etage.placeables.is_empty():
		return etage.placeables
	var palette: Array[FichePlaceable] = []
	for placeable in placeables:
		if placeable != null:
			palette.append(placeable)
	return palette


## Le placeable de la palette dont le CODE est celui-là — c'est ce que cherche l'éditeur de cartes
## en relisant une grille, ou une règle qui veut l'image d'un code d'étage.
func get_placeable_par_code(code: String, etage: DonjonEtage = null) -> FichePlaceable:
	for placeable in get_palette_placeables(etage):
		if placeable.code == code:
			return placeable
	return null


## ==============================================================================
## LA LISTE ALÉATOIRE DU LIEU
## ==============================================================================

## ⭐ LES ENTRÉES QUE L'ON PEUT VRAIMENT TIRER : celles qui portent un gain ET un POIDS non nul. C'est la règle
## des poids du projet, la même que pour un butin (`TableDonjon.get_entrees_tirables`) : **un poids de 0 veut
## dire JAMAIS** — la ligne reste écrite et ne sort pas. Une entrée sans gain (« ressource », « objet » ou
## « or ») est ignorée : elle n'aurait rien à donner.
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


## Ce lieu a-t-il quelque chose à TIRER (une liste aléatoire qui donnera quelque chose) ? C'est la question que
## se pose `PointInteret.est_utile` : un lieu qui n'a qu'une liste aléatoire doit ouvrir son bouton.
func a_un_gain_aleatoire() -> bool:
	return not get_gains_tirables().is_empty()


## ==============================================================================
## L'ÉPREUVE DU LIEU
## ==============================================================================

## ⭐⭐⭐ CE LIEU DEMANDE-T-IL UNE ÉPREUVE ? Deux conditions, et la seconde est celle qui compte :
## **une DIFFICULTÉ à 0 veut dire AUCUNE ÉPREUVE** — un lieu dont l'épreuve n'est pas réglée se vit donc
## exactement comme avant, quels que soient les champs qui traînent à côté. La première dit seulement QUOI
## tester : la compétence si elle est renseignée, sinon la caractéristique.
func a_un_test() -> bool:
	if difficulte <= 0:
		return false
	return not competence.strip_edges().is_empty() or caracteristique != GameConstants.Abilities.NONE


## LE NOM DE CE QU'ON TESTE, tel qu'on le lit à l'écran : « Athlétisme », « Force ». Vide quand il n'y a rien
## à tester — c'est ce que l'écran écrit dans sa question.
## ⚠️ LES MOTS VIENNENT DU CATALOGUE (`GameConstants`) : le lieu n'invente pas le nom de sa compétence, et
## renommer une compétence du catalogue la renomme ici du même coup.
func get_nom_du_test() -> String:
	if not competence.strip_edges().is_empty():
		return GameConstants.get_nom_competence(competence)
	var nom_stat := FicheEntite.nom_stat_pour_ability(caracteristique)
	if nom_stat.is_empty():
		return ""
	return GameConstants.get_nom_caracteristique(nom_stat)
