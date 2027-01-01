@tool # Permet au script de s'exécuter dans l'éditeur quand tu modifies l'inspecteur
class_name FicheEntite
extends Resource


## Complète les menus de l'inspecteur depuis les catalogues de `GameConstants` : le script est `@tool`, donc
## l'inspecteur appelle cette fonction avant d'afficher la propriété. Les noms des palettes vivent dans
## `GameConstants.NOMS_DES_PALETTES`, à côté des couleurs (voir `MenusDeLInspecteur`).
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"palette":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.NOMS_DES_PALETTES)
		# Les trois champs d'état parlent le vocabulaire des états, pas celui des types : des identifiants de
		# `Statuts` (« poison », « sleep »), jamais un type de dégâts.
		"statuts_immunises":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		"statuts_au_depart":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		"statut_inflige":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		# La croissance du DD est une formule : le menu propose les règles connues, le champ reste OUVERT — une
		# règle inconnue du catalogue s'écrit quand même (voir MenusDeLInspecteur).
		"scaling_dd":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CROISSANCES_DE_DD)
		# Les dictionnaires de pouvoirs tirent leur menu des capacités connues de la fiche (innées, grimoire,
		# objets portés, talents, dons, compétences — voir `get_capacites_connues`), et non des 219 du catalogue.
		# Sans capacité, `completer_le_menu` ne touche à rien : le champ reste libre.
		"usages_max_capacites", "cout_capacites", "attaque_de_base_capacites", "reessais_de_parchemin":
			MenusDeLInspecteur.completer_le_menu(
				propriete, MenusDeLInspecteur.identifiants_des_capacites(get_capacites_connues())
			)
		# Les compétences viennent du catalogue : une fiche règle parfois une compétence qu'elle n'a pas encore
		# choisie (le degré d'un personnage créé à la main).
		"degres_competences", "rangs_competences", "bonus_competences_kits", "maitrises_des_kits":
			MenusDeLInspecteur.completer_le_menu(propriete, Competences.get_ids_du_systeme(int(systeme)))
		# Les trois jets de sauvegarde : le vocabulaire vit dans `GameConstants.SAUVEGARDES`.
		"sauvegardes_maitrisees":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.SAUVEGARDES)
		# La caractéristique qui porte chaque sauvegarde maîtrisée : les six du d20, prises au catalogue — une
		# faute de frappe y serait silencieuse.
		"caracteristiques_maitrisees":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.STATS_SYSTEME_D20)
		# Les résistances parlent le vocabulaire des types de dégâts, et leurs clés sont des CHIFFRES dans les
		# fiches (« 3 » est Feu) : un chiffre faux donnerait une résistance au mauvais élément, en silence.
		"resistances", "reduction":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_noms_des_types_de_degats())
		# L'équipement nomme ses emplacements : ses clés s'écrivent en CHIFFRES dans les fiches (« 5 » pose la
		# pièce sur la TÊTE). Le menu propose les slots nommés avec leur rang, lu sur la clé de `NOMS_SLOTS`.
		"equipement":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_noms_des_slots())
		# L'édition se choisit avec ses mots, y compris celui de la classe : le champ est un ENTIER dont -1 veut
		# dire « je n'écris rien » (voir EDITION_SELON_LA_CLASSE). Le menu porte ses valeurs en clair
		# (mot:nombre) : l'inspecteur écrit -1, 0, 1 ou 2, jamais la PLACE du mot dans la liste. Les libellés
		# viennent du catalogue (`get_nom_edition`).
		"edition":
			propriete.hint = PROPERTY_HINT_ENUM
			var editions := PackedStringArray([Traduction.texte("ENTITE_VALIDATE_PROPERTY_TEXT") % EDITION_SELON_LA_CLASSE])
			for valeur in [
				GameConstants.EditionD20.EDITION_3,
				GameConstants.EditionD20.EDITION_4,
				GameConstants.EditionD20.EDITION_5,
			]:
				editions.append("%s:%d" % [GameConstants.get_nom_edition(valeur), valeur])
			propriete.hint_string = ",".join(editions)

@export_group("Identité")
## Le nom de la créature, tel qu'il s'affiche dans les combats, le journal et sa fiche.
@export var nom: String = "Gobelin"
## Le nom qu'on lui donne faute de le connaître : affiché à la place du vrai nom tant que la connaissance n'a
## pas ouvert l'IDENTITÉ (voir DescriptionAdversaire). C'est le pendant de `FicheItem.nom_non_identifie`, et une
## silhouette se décrit (« Forme voûtée, à quatre pattes ») même quand on ignore à quoi on a affaire.
## Vide, on retombe sur « ??? » — la règle du zéro, comme partout (0/AUCUNE = je ne dis rien).
@export var nom_inconnu: String = ""
## Ce que la créature est, en quelques mots : le texte d'ambiance lu dans sa fiche, pas ses statistiques
## (elles ont leurs quatre sections, avec leurs seuils — voir DescriptionAdversaire).
## Ne se montre qu'une fois l'identité ouverte (rang ≥ 1).
@export_multiline var description: String = ""

## D'où vient cette créature : le chemin de son MODÈLE dans le catalogue, et c'est lui qui l'identifie pour la
## mémoire de la partie (voir Identification.get_cle). `Resource.duplicate()` ne copie pas `resource_path` :
## sans ce champ, `Identification` retombe sur le NOM et l'espèce se mémorise par individu.
##
## Rempli par `GroupeEnnemis` quand une créature entre en scène ; vide pour un modèle du catalogue ou pour une
## créature montée en code (une invocation).
@export var modele_source: String = ""
## L'icône de la créature : la voie des fiches écrites à la main (le portrait choisi en jeu voyage par son chemin).
@export var icon: Texture2D
## Le chemin du portrait choisi en jeu. C'est lui qui traverse la sauvegarde, pas la texture : une image de
## `user://portraits` n'est pas importée par Godot (`load()` échoue dessus) et une texture fabriquée à la main
## ne se sauvegarde pas dans un `.tres`. `get_portrait()` essaie d'abord le chemin, puis `icon`.
@export var chemin_du_portrait: String = ""
## Le sprite de l'écran classique : la créature de PROFIL. Pour un personnage, il montre le DOS, ce qui le rend
## inutilisable sur la grille du plateau : `get_sprite_tactique()` saute ce champ pour tout ce qui n'est pas un
## monstre (`est_un_monstre`).
@export var sprite: Texture2D
## Le sprite propre au combat tactique.
##
## Chaîne de repli du combat, tenue par `get_sprite_tactique()` et par elle seule :
##   1. `sprite_tactique` — la vue de dessus, quand la créature en a une ;
##   2. `sprite` — UNIQUEMENT POUR UN MONSTRE (voir `est_un_monstre`) : sa vue de profil fait une vue de dessus
##      acceptable ;
##   3. `get_portrait()` — le portrait, en dernier recours.
## Un personnage saute l'étape 2. Aucun des trois : null, et l'écran affiche son vide. Le combat classique ne lit
## jamais ce champ (`get_sprite_classique()` l'ignore) : une vue de dessus y serait un mensonge.
@export var sprite_tactique: Texture2D

## La série d'animations de cette créature sur l'écran classique.
##
## Les deux jeux d'animations ne se remplacent pas, contrairement aux sprites : celles-ci sont vues de profil,
## celles du plateau de dessus. `get_animations_classiques()` ne rend que ce champ-ci,
## `get_animations_tactiques()` que l'autre. Vide, chacune ne change rien.
@export var animations: SpriteFrames = null

## La série d'animations de cette créature sur le plateau : un `SpriteFrames`, que le plateau joue avec un
## `AnimatedSprite2D` dès que la créature en a une (`combat_tactical.gd`, `_creer_les_images`). Voir
## `get_animations_tactiques()`, la porte de lecture. Vide, elle ne change rien : le plateau dessine un `Sprite2D` nu.
##
## Les états se cherchent par leur nom, avec tolérance, et chacun accepte des VARIANTES :
##   • le nom de base d'abord — `idle` / `repos`, `walk` / `marche`, `attack` / `attaque`, `hurt` / `touche` /
##     `blesse`, `cast` / `incantation` / `sort`, `die` / `mort` / `dead` ;
##   • sinon n'importe quelle variante de la famille (`attack2`, `attack3`, `attack_griffes`…), TIRÉE AU HASARD à
##     chaque fois ;
##   • sinon la PREMIÈRE animation de la série.
## L'état se dit en anglais ou en français (`walk` / `marche`) ; quand la famille demandée n'existe pas, c'est le
## REPOS de la série qui se joue avant la première animation (voir `AnimationsDeCreature`).
@export var animations_tactiques: SpriteFrames = null

## La série par catégorie d'arme, sur le plateau : la clé est la catégorie de l'arme (`FicheItem.srpg_categorie`,
## une chaîne libre — « épée », « lance », « hache »…), la valeur la série à jouer. Sans entrée pour l'arme tenue,
## c'est `animations_tactiques` qui répond. La comparaison est celle du triangle (casse et espaces ignorés, accents
## respectés, voir `_serie_de_la_categorie`) : la catégorie s'écrit deux fois, sur l'objet et en clé de cette table.
##
## Typée : `Dictionary[String, SpriteFrames]`. Ses clés n'ont pas de menu : il n'existe aucune liste des catégories
## d'ANIMATION dans le projet (`GameConstants.CATEGORIES_SRPG` mêle les armes et les six éléments).
@export var animations_par_categorie: Dictionary[String, SpriteFrames] = {}

## La même table, pour l'écran classique (vue de profil) — voir `animations_par_categorie`.
## Les deux tables ne se remplacent pas, comme les deux séries ordinaires : une catégorie déclarée d'un seul côté
## laisse l'autre écran sur sa série ordinaire. Typée elle aussi, et sans menu de clés.
@export var animations_tactiques_par_categorie: Dictionary[String, SpriteFrames] = {}

## La palette de cette unité : une variante de couleur de tissu, prise dans `GameConstants.PALETTES_DE_TISSU` — le
## nombre est l'indice dans cette liste, 0 étant « aucune » (le sprite garde ses couleurs).
##
## Le shader `Assets/Shaders/teinte_du_tissu.gdshader` ne touche que la famille de teinte du tissu (le bleu de
## l'armure) et garde la saturation et la luminosité de chaque pixel ; la peau, le trait et l'acier ne bougent pas.
## C'est une couleur, pas une règle : ni caractéristiques, ni dégâts, ni équipement.
##
## La liste des noms vient de `GameConstants.NOMS_DES_PALETTES`, dans le même ordre que les couleurs, et le menu se
## calcule (voir `_validate_property` en tête de fichier). 0 = aucune teinte, et donc aucun matériau posé.
@export var palette: int = 0


## La série de cet écran pour l'arme que cette créature tient en main droite. Seule porte de cette règle : la
## création d'un pion sur le plateau, son rafraîchissement après un changement d'arme et la fenêtre d'un duel
## passent par elle. La catégorie se lit sur l'arme tenue (`get_arme_equipee`, qui écarte le bouclier et rend null
## sur une main vide).
func serie_pour_l_arme(tactique: bool) -> SpriteFrames:
	var table: Dictionary = animations_tactiques_par_categorie if tactique else animations_par_categorie
	var serie := _serie_de_la_categorie(table)
	if serie != null:
		return serie
	return get_animations_tactiques() if tactique else get_animations_classiques()


## L'entrée de la catégorie de l'arme tenue dans une table — null quand il n'y en a pas (main vide, catégorie non
## écrite, ou aucune entrée pour elle).
## La comparaison ignore la casse et les espaces autour, et rien de plus : c'est celle du triangle des armes
## (`FicheItem.est_efficace_contre`), et les deux doivent rester d'accord. Les accents comptent des deux côtés.
func _serie_de_la_categorie(table: Dictionary) -> SpriteFrames:
	var arme := get_arme_equipee()
	if arme == null:
		return null
	var categorie := arme.srpg_categorie.strip_edges()
	if categorie.is_empty():
		return null
	for cle in table:
		if String(cle).strip_edges().nocasecmp_to(categorie) == 0:
			var serie := table[cle] as SpriteFrames
			if serie != null:
				return serie
	return null


## Le portrait à montrer : `chemin_du_portrait` (le choix en jeu) d'abord, `icon` (la fiche écrite à la main)
## ensuite. Null quand le personnage n'en a aucun ; l'écran affiche alors son vide.
func get_portrait() -> Texture2D:
	if not chemin_du_portrait.is_empty():
		var choisi := Portraits.charger(chemin_du_portrait)
		if choisi != null:
			return choisi
	return icon


## Le sprite de l'écran classique : `sprite` d'abord, le portrait ensuite — pour l'image posée comme pour la
## taille qu'elle occupe. Ignore `sprite_tactique` : une vue de dessus n'a rien à faire de profil.
func get_sprite_classique() -> Texture2D:
	if sprite != null:
		return sprite
	return get_portrait()


## Est-ce un monstre ? C'est la RACE qui répond, pas la classe : un monstre peut porter BOSS, CLERC, GUERRIER,
## MAGE, NINJA, VOLEUR, MINION ou MONSTRE, et un personnage porte son propre nom comme classe (ALYS, RIKA…).
##
## Dit « monstre », pas « ennemi » : c'est l'écran qui dit qui est dans quel camp (voir `JournalDeCombat.nom_de`).
## Ici, on ne parle que de la FORME des images (voir `get_sprite_tactique`).
func est_un_monstre() -> bool:
	return race == GameConstants.Races.MONSTRE


## Cette entité est-elle du type visé ? `ALL` d'un côté comme de l'autre laisse passer (voir la règle unique
## `GameConstants.type_entite_correspond`). C'est la porte que lisent le ciblage et l'application des effets.
func est_du_type_entite(type_vise: GameConstants.TypeEntite) -> bool:
	return GameConstants.type_entite_correspond(type_vise, type_entite)


## Le sprite du combat tactique : `sprite_tactique` d'abord (la vue de dessus), `sprite` à défaut — MAIS SEULEMENT
## POUR UN MONSTRE, qui regarde vers l'avant et dont la vue de profil fait une vue de dessus acceptable — puis le
## portrait. Un personnage montre son DOS : le poser sur la grille serait le mensonge que `get_sprite_classique()`
## refuse déjà dans l'autre sens.
##
## La chaîne complète est écrite sur `sprite_tactique` ; c'est elle que le plateau pose
## (`ReglesTactiques.image_de` ne fait que la relayer).
func get_sprite_tactique() -> Texture2D:
	if sprite_tactique != null:
		return sprite_tactique
	if est_un_monstre() and sprite != null:
		return sprite
	return get_portrait()


## Les animations de l'écran classique : `animations`, et rien d'autre. Celles du plateau ne s'y jouent pas
## (une vue de dessus ne se joue pas de profil, voir `animations`).
func get_animations_classiques() -> SpriteFrames:
	return animations


## Les animations du plateau : `animations_tactiques`, et rien d'autre. Celles de l'écran classique ne s'y
## jouent pas (voir `animations_tactiques`).
func get_animations_tactiques() -> SpriteFrames:
	return animations_tactiques
## La taille de la créature au sens de D&D (voir GameConstants.Gabarit). Elle se DÉDUIT de la plus grande
## dimension du sprite à l'import — les monstres du classeur n'ont pas de taille écrite — puis reste modifiable à
## la main. Défaut « Moyenne » (un humain).
@export var gabarit: GameConstants.Gabarit = GameConstants.Gabarit.MOYENNE
## La CLASSE de la créature (`GameConstants.Classes` — MONSTRE, pour un monstre).
@export var classe: GameConstants.Classes = GameConstants.Classes.MONSTRE
## La RACE de la créature (`GameConstants.Races` — MONSTRE, pour un monstre).
@export var race: GameConstants.Races = GameConstants.Races.MONSTRE
## Le passé de ce personnage : l'identifiant de son background (`DefinitionBackground`), ou rien.
##
## Ce qu'il était AVANT d'embrasser sa classe (un acolyte, un soldat, un criminel) : il s'y ajoute. C'est une
## chaîne libre et non un énuméré : un background est de la DONNÉE, rangée au catalogue comme un sort ou un objet,
## donc ajoutable, renommable et retirable sans toucher au code. Vide = « pas de passé », ce qui est normal.
##
## Sauvegardé dans la fiche : un personnage garde son passé toute sa vie, même si la fiche du catalogue est retirée
## (il ne reçoit alors simplement plus rien). Voir `appliquer_background()`, l'unique porte d'entrée.
@export var background: String = ""
## La sous-classe de ce personnage : l'identifiant de sa « semi-classe » (`DefinitionSousClasse`), ou rien.
##
## La voie qu'il a choisie parmi celles que sa classe ouvre (le domaine d'un clerc, l'école d'un mage…) : elle se
## lit EN PLUS de la classe (voir `appliquer_sous_classe`), jamais à sa place. Elle arrive par un CHOIX, pas à la
## création (sauf si `niveau = 1`) : une entrée de type « sous_classe » vient dans `choix_en_attente`, et c'est
## `choisir_sous_classe` qui l'écrit ici. Vide, la fiche ne reçoit rien d'elle.
##
## Chaîne libre, sauvegardée, comme le background : gardée même si la sous-classe sort du catalogue.
@export var sous_classe: String = ""
## L'ALIGNEMENT de la créature (`GameConstants.Alignements`).
@export var alignement: GameConstants.Alignements = GameConstants.Alignements.NEUTRAL
## Le type de créature de cette entité (`GameConstants.TypeEntite`) — ce qu'elle EST au sens des types de créature
## du d20 (humanoïde, mort-vivant, dragon, aberration…), et non sa classe ni sa race.
##
## Défaut `HUMANOIDE`. C'est aux données (bestiaire, monstres importés) d'écrire leur vrai type quand il diffère.
## `ALL`, dans le même énuméré, est un joker : l'entité répond alors à tous les types visés.
@export var type_entite: GameConstants.TypeEntite = GameConstants.TypeEntite.HUMANOIDE

@export_group("Caractéristiques")
## La FORCE de la créature — une BASE : les objets équipés, les états et les dons s'y ajoutent à la lecture (voir `get_stat_totale`).
@export var force: int = 10
## La DEXTÉRITÉ de la créature (elle s'ajoute à la Classe d'armure à la lecture, comme la Constitution aux PV).
@export var dexterite: int = 10
## La CONSTITUTION de la créature (elle s'ajoute aux PV à la lecture : voir `pv_max`).
@export var constitution: int = 10
## L'INTELLIGENCE de la créature.
@export var intelligence: int = 10
## La SAGESSE de la créature.
@export var sagesse: int = 10
## La CHANCE de la créature.
@export var chance: int = 10
## Le d100 se sert de l'Agilité (toucher, esquive, compétences) et du Mental (défense
## magique) ; le d20 ne les lit pas. Voir GameConstants.STATS_SYSTEME_D20 / _D100.
@export var agilite: int = 10
## Le MENTAL de la créature : la défense contre la magie, l'une des deux caractéristiques du d100 (voir le commentaire juste au-dessus).
@export var mental: int = 10
## Réserves : deux caractéristiques encore sans règle, à leur place sauvegardée pour que les fiches n'aient pas à
## changer de forme le jour où elles serviront.
@export var stat_9: int = 10
## La 10ᵉ caractéristique de la créature, réservée comme `stat_9` : aucune règle ne la lit encore (voir le commentaire juste au-dessus).
@export var stat_10: int = 10

@export_group("Défenses")
## La CLASSE D'ARMURE de la créature.
##
## C'est le SOCLE de la formule, et elle vaut pour tout le monde : la CA jouée vaut CE CHAMP + la Dextérité du
## moment + l'armure naturelle de la race, puis le terme de l'édition, les objets, les états et les dons (voir
## `get_stat_totale`). Sa valeur par défaut, 10, est la base du d20.
##
## Une créature y écrit donc sa CA NETTE : la valeur du compendium MOINS sa Dextérité et son armure naturelle, que
## le moteur rajoute à la lecture (voir `Outils/ca_nette_des_monstres.gd`) — jamais un total, qui ne se combinerait
## pas avec la Dextérité.
@export var classe_armure: int = 10
## Le bonus de jet de SAUVEGARDE de Vigueur.
@export var vigueur: int = 0
## Le bonus de jet de SAUVEGARDE de Réflexes.
@export var reflexe: int = 0
## Le bonus de jet de SAUVEGARDE de Volonté.
@export var volonte: int = 0
## La résistance MAGIQUE de la créature : la RM des sorts qui FRAPPENT, ceux qui enlèvent des PV — l'autre RM, celle des états subis, est décrite juste en dessous.
@export var mr: int = 0
## La résistance magique aux états — le SECOND des deux chiffres « MagicResist% » du bestiaire de Wizardry V : un
## POURCENTAGE de chances que la cible RÉSISTE ENTIÈREMENT à un état subi (sommeil, pétrification, mort subite,
## drain), tiré au d100 quand l'état se pose (voir ReglesCombat.resister_aux_statuts). 0 (le défaut) n'esquive rien
## et ne consomme aucun dé ; au-delà de 100 elle résiste toujours, en dessous de 0 jamais.
##
## Là où `mr` est la RM des sorts qui FRAPPENT, celle-ci est celle des sorts qui INFLIGENT un état — rien à voir avec
## la DISSIMULATION juste en dessous, qui fait rater un COUP avant son jet de touche. Deux gardes dans
## `appliquer_statut` : l'état doit être SUBI (`Statut.positif` faux) et venir d'un EFFET SUBI (l'argument
## `resistible`). Elle se lit en TOTAL : objets équipés (`FicheItem.bonus_statuts_resistance`), états et dons
## passifs s'y ajoutent.
@export var statuts_resistance: int = 0
## La dissimulation (le « concealment » des anciennes éditions) : un POURCENTAGE de chances qu'une attaque QUI FAIT
## UN JET DE TOUCHE rate automatiquement, sans même que le dé soit lancé (50 = une attaque sur deux). Elle ne touche
## QUE les attaques à jet de touche : une capacité `no_attack` (boule de feu, souffle) n'en subit rien, et en d100
## ni un soin ni un renfort (voir ReglesCombat.dissimule et ses deux appelants).
##
## Ce champ est la BASE de la fiche ; `get_stat_totale("dissimulation")` y ajoute les objets équipés
## (`FicheItem.bonus_dissimulation`), les états (« Flou », « Dissimulation » — cible `EffectTarget.DISSIMULATION`)
## et les dons passifs. C'est ce TOTAL que lit `ReglesCombat.dissimule` — jamais ce champ seul.
@export var dissimulation: int = 0
## Une défense d'import (« SR »), comme `dr` juste en dessous : aucun script du projet ne la lit aujourd'hui.
@export var sr: int = 0
## La RÉDUCTION DE DÉGÂTS de la fiche (« DR n », l'import d'un bloc de statistiques de d20) : des POINTS retirés
## aux trois types PHYSIQUES, jamais des pourcentages (voir `get_reduction_totale`). Elle s'ADDITIONNE à celle des
## effets visant `EffectTarget.DR` (« Peau de fer ») et des objets équipés (`FicheItem.bonus_reductions`).
@export var dr: int = 0
## Le niveau à partir duquel la « DR n » de la fiche est franchie : une CATÉGORIE DE NIVEAU prise dans
## `GameConstants.Rarete`, lue comme le « DR n/magie » des blocs de statistiques — une source d'une catégorie ÉGALE
## OU SUPÉRIEURE ignore la DR entière. `AUCUN` (0, le défaut) : la DR n'est jamais franchie ; `MAGIQUE` (2) :
## l'écriture de « DR n/magie » — toute arme ou tout effet d'au moins cette catégorie passe ; `RARE`, `EPIQUE`… : la
## DR tient bon devant plus bas qu'elle.
##
## Le seuil est INCLUSIF, contrairement à `GameConstants.rarete_perce` (il exige une catégorie STRICTEMENT
## supérieure) : le nombre NOMME le premier niveau qui franchit. Il garde la DR de la fiche ENTIÈRE — `dr` et les
## effets qui le visent, que `get_stat_totale("dr")` totalise ensemble. À zéro, rien n'est franchi.
@export var drlevel: int = 0
## La matière qui franchit la « DR n » de la fiche : le pendant de `drlevel` sur le second axe
## (`GameConstants.Matiere`), lu comme le « DR 5/argent » d'un bloc de statistiques. `AUCUNE` (le défaut) veut dire
## « aucune matière ne la franchit ».
##
## Quand `drlevel` et `drmatiere` sont tous deux nommés, il faut les deux pour franchir la DR — c'est le ET des
## protections (voir `_la_dr_est_franchie`, la seule à poser la question). Elle ne touche pas à l'ER, qui reste un
## pourcentage avec `erlevel` pour seul seuil.
@export var drmatiere: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
## La « ER n » de la fiche : une RÉSISTANCE ÉLÉMENTAIRE sur la catégorie ER — les CINQ éléments du d20 d'un seul
## coup, voir `GameConstants.TYPES_ELEMENTAIRES` (feu, froid, électricité, acide, poison). « ER 50 » veut donc dire
## la moitié des dégâts des cinq.
##
## Elle est en POURCENTAGE, pas en points, là où `dr` retire des points aux TROIS types physiques (voir
## `get_reduction_totale`) : c'est `get_resistance_totale` qui la lit, et les effets visant `EffectTarget.ER`
## (« Cape élémentaire ») s'y ADDITIONNENT, comme « Peau de fer » avec `dr`.
@export var er: int = 0
## Le niveau à partir duquel la « ER n » de la fiche est franchie — le pendant de `drlevel`, sur la même échelle
## `GameConstants.Rarete` : une source d'une catégorie ÉGALE OU SUPÉRIEURE ignore l'ER de la fiche entière.
## `AUCUN` (0, le défaut) : jamais franchie ; `MAGIQUE` (2) : « ER n/magie » ; `RARE`, `EPIQUE`… : l'ER tient bon.
##
## Le seuil est INCLUSIF, comme pour `drlevel` et contrairement à `GameConstants.rarete_perce`. Il garde l'ER de la
## fiche ENTIÈRE — `er` et les effets visant `EffectTarget.ER`. Les protections d'un OBJET suivent au contraire la
## catégorie de l'objet (`GameConstants.rarete_perce` sur `FicheItem.bonus_resistances`).
@export var erlevel: int = 0
## Ce que la fiche ENCAISSE, par type de dégâts : une résistance en POURCENTAGE, lue par
## `get_resistance_totale`. Les deux dictionnaires partent VIDES : les types qui comptent sont ceux du SYSTÈME de la
## partie (13 en d20, 24 en d100 — voir GameConstants.get_types_du_systeme), et l'onglet Status les énumère TOUS.
##
## FORME DES DEUX : `{ int: int }`
##    • CLÉ — l'INDEX du type de dégâts (`GameConstants.TypeDegats` : 0 TRANCHANT, 1 PERFORANT, 2 CONTONDANT,
##      3 FEU… 12 POISON). Écrire le NOM (« Poison ») crée une clé texte qui ne sera JAMAIS lue ; le menu de
##      l'inspecteur NOMME les clés (voir `MenusDeLInspecteur`), et l'écran signale les clés inconnues
##      (voir PopupFichePerso._cles_de_type_inconnues). Un type absent vaut 0.
##    • VALEUR — un int : pour `resistances`, un POURCENTAGE (50 = la moitié encaissée, 100 = immunité,
##      150 = absorption) ; pour `reduction`, une RÉDUCTION FIXE en POINTS retirés à chaque coup.
##    • Exemple : `{ GameConstants.TypeDegats.FEU: 50, GameConstants.TypeDegats.CONTONDANT: 100 }`
@export var resistances: Dictionary[int, int] = {}
## La RÉDUCTION FIXE par type de dégâts : `{ GameConstants.TypeDegats: int }`, des POINTS retirés à chaque coup (5 = on encaisse 5 de moins). C'est le pendant chiffré de `resistances`, qui est un pourcentage.
@export var reduction: Dictionary[int, int] = {}
## Les ÉTATS auxquels cette fiche est INSENSIBLE, écrits en toutes lettres : les identifiants du catalogue `Statuts`
## (« sleep », « poison », « paralysis », « charmed »…). C'est ici qu'on immunise un monstre monté à la main.
##
## Une des trois sources : `get_immunites()` y ajoute celles de la RACE et celles des EFFETS des capacités PASSIVES,
## et `appliquer_statut()`, le passage unique des états, les fait respecter.
@export var statuts_immunises: PackedStringArray = []
## Les états qu'elle porte en entrant en combat : les identifiants du catalogue `Statuts` (« plot », « hidden »…).
## C'est ce qui remplace le « masque d'états » du classeur, et ce qui protège les deux premières formes du Profound
## Darkness : un patron ne parle qu'à son tour de jeu, leurs états sont donc posés dès le premier coup.
##
## Posés par `appliquer_les_statuts_au_depart()`, que les écrans de combat appellent à l'ouverture : vide, il ne se
## passe rien (le cas de la quasi-totalité des créatures).
@export var statuts_au_depart: PackedStringArray = []
## Il n'y a PAS de dictionnaire « absorption » : c'est une résistance AU-DELÀ de 100 % (voir
## `get_resistance_totale` et `ReglesCombat.mitiger`). Absorber 50 % du feu s'écrit donc 150 % de résistance au feu.

@export_group("Combat")
## Le NIVEAU de la créature.
@export var level: int = 1
## Le bonus d'INITIATIVE de la créature : il décide de son ordre dans le tour.
@export var initiative: int = 0
## Les DÉS DE VIE de la créature (« 3d8 », « 18d10+36 ») : la formule dont on tire ses PV.
##
## VIDE est une réponse : une fiche qui n'écrit RIEN ici annonce qu'elle ne donne pas de dés de vie, et ses PV
## écrits font alors foi (voir `tirer_les_pv_de_ses_des_de_vie`). C'est le cas de tout le bestiaire du d100.
@export var hd: String = ""
## Les PV ACTUELS de la créature : ce qui lui reste (son maximum, lui, est `pv_max`, décrit juste en dessous).
@export var pv_actuels: int = 10
## Les PV MAXIMUM sont une BASE, pas un total : le champ ne porte que la somme des dés de vie gagnés, et la
## Constitution (niveau × modificateur) s'ajoute À LA LECTURE dans `get_stat_totale`, comme la Dextérité à la CA
## (voir `classe_armure`). Un changement de Constitution déplace donc les PV à n'importe quel niveau, sans qu'aucun
## écran ait à recalculer quoi que ce soit.
##
## NE JAMAIS LIRE CE CHAMP SEUL : `get_pv_max_totale()` est le point de lecture.
@export var pv_max: int = 10
## Les points de MAGIE actuels — le d100 appelle cette réserve des TP, c'est la même (`GameConstants.get_nom_reserve_magie`).
@export var mp_actuels: int = 0
## Le maximum de points de magie de la créature.
@export var mp_max: int = 0
## Les points de VIGUEUR (l'endurance) actuels.
@export var sp_actuels: int = 0
## Le maximum de points de vigueur.
@export var sp_max: int = 0
## Le bonus d'ATTAQUE de la créature — DEUX MÉTIERS selon le système : au d20 il s'ajoute au jet de TOUCHE, au d100 (et en mode stratégique) aux DÉGÂTS.
@export var bonus_attaque: int = 0
## Le bonus aux DÉGÂTS (d20) : ce que cette créature ajoute à TOUT ce qu'elle inflige, coup d'épée comme sort.
## C'est une statistique comme les autres (objets équipés, états et dons s'y ajoutent), donc une « Bénédiction »
## qui la vise vaut pour toutes les méthodes.
##
## Le d100 n'en a pas besoin : il augmente ses dégâts par sa valeur d'Attaque (voir ReglesD100.valeurs_degats) et un
## monstre par sa Force.
@export var bonus_degats: int = 0
## L'attaque sournoise : les dégâts SUPPLÉMENTAIRES qu'une classe ajoute à un coup porté DEPUIS la cachette (voir
## Discretion). 0 pour qui n'a pas cet entraînement (le voleur et le roublard la portent). Elle ne compte QUE depuis
## la cachette : une fois découvert, le personnage frappe normalement.
@export var attaque_sournoise: String = ""
## Pénétration de sorts (le « SP » du d20) : ce que le personnage oppose à la RM d'un défenseur. C'est une
## statistique comme les autres : la fiche, les objets équipés (`bonus_penetration_sorts`) et les effets la donnent.
@export var penetration_sorts: int = 0
## Bonus PROPRES des trois autres dérivées du d100 : le classeur les écrit dans ses colonnes « B-Mag », « B-Def »
## et « B-Mdf » (« Def 11 = Con 6 + E-Def 5 »). Un personnage les reçoit de son équipement (colonnes E-*) ; un
## monstre, qui n'a pas d'équipement, les porte ici.
@export var bonus_magie: int = 0
## Le bonus de DÉFENSE pour le d100 (le « B-Def » du classeur) — voir le commentaire du groupe juste au-dessus.
@export var bonus_classe_armure: int = 0 # Le bonus défense pour le d100
## Le bonus de MDF pour le d100 (le « B-Mdf » du classeur), le dernier des trois décrits juste au-dessus.
@export var bonus_mdf: int = 0
## Combien de coups porte une action « attaquer avec une arme ». Vient de la table de la
## CLASSE (voir DefinitionClasse.get_attaques) et monte avec le niveau ; un monstre peut le
## régler dans sa propre fiche (2 morsures, 3 griffes...). Toujours au moins 1.
@export var nb_attaques: int = 1
## Le nombre d'actions STANDARD que cette créature peut dépenser pendant son tour (1 par défaut, réglable par
## créature : un boss à deux actions, une créature lente à zéro). C'est le PLAFOND ; ce qu'il en reste pendant le
## tour vit dans `actions_restantes`, remis à neuf à chaque tour par `ActionsDeCombat.reinitialiser_le_tour`.
@export_range(0, 99, 1) var actions: int = 1
## Le nombre d'actions MINEURES que cette créature peut dépenser pendant son tour (1 par défaut). Une capacité dont
## `FicheCapacite.type_action` vaut MINEURE consomme cette réserve-là, sans toucher aux actions standard. Même
## couple que ci-dessus : ce plafond, et `minor_actions_restantes` pour le reste du tour.
@export_range(0, 99, 1) var minor_actions: int = 1
## Les attaques de la MAIN SECONDAIRE (d20 seulement, voir `get_attaques_de_la_main_secondaire`) : une par défaut,
## pour qui tient une arme LÉGÈRE dans chaque main. Se lit comme une statistique
## (`EffectTarget.ATTAQUES_MAIN_SECONDAIRE`), pas directement : un don ou un état s'y ajoute.
@export var attaques_main_secondaire: int = 1
## La pénalité du jet de la MAIN SECONDAIRE. Elle se lit comme une statistique
## (`EffectTarget.PENALITE_MAIN_SECONDAIRE`), pas directement : un don, un objet ou un état S'Y AJOUTE — une valeur
## négative est donc un bonus.
##
## Elle n'est soustraite que du jet de la GAUCHE (voir `get_bonus_attaque_arme`) et vaut 0 par défaut : le d20 de la
## 5e ne connaît pas de pénalité à deux armes. La 3e frappait à −4 (sa variante à −2) : c'est une classe ou une
## édition qui l'écrit, jamais le moteur.
@export var penalite_main_secondaire: int = 0
## La caractéristique d'INCANTATION de cette créature : ce que la CLASSE dit pour un personnage, la fiche peut le
## dire elle-même — nécessaire pour un MONSTRE, qui porte la même classe que les autres alors que le compendium
## donne à chacun la sienne. `NONE` (le défaut) = la classe parle.
##
## Le spécifique l'emporte : un EFFET qui déclare la sienne (`stat_dd`) la garde (voir `EffetCapacite.get_dd`, dont
## la chaîne est l'effet, puis cette fiche, puis la classe).
@export var caracteristique_incantation: GameConstants.Abilities = GameConstants.Abilities.NONE
## La croissance du DD des sorts de cette créature — une FORMULE : un monstre n'a pas de classe à lui, et sans ce
## réglage ses sorts gardaient un DD de 10 + le niveau du sort, du niveau 1 à 20.
##
## La formule VIDE (le défaut) laisse la classe parler ; « niveau / 2 », « niveau » ou DD_BONUS_DE_MAITRISE disent la
## règle, et une règle neuve s'écrit sans toucher au moteur. `niveau` y est le NIVEAU DU LANCEUR — voir
## GameConstants.CROISSANCES_DE_DD pour celles que le menu propose. Là encore, l'effet qui déclare la sienne la garde.
@export var scaling_dd: String = ""

@export_group("Système")
## À quel SYSTÈME DE RÈGLES cette fiche appartient : les PV, les dégâts et les caractéristiques d'un combattant
## d100 n'ont rien à voir avec ceux d'un d20. Une partie ne joue QU'UN système
## (GameConstants.SYSTEME_DE_REGLES), mais un bestiaire se construit pour les deux : ce champ sert à l'ÉDITEUR,
## pas au code.
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## La valeur de `edition` qui veut dire « cette fiche n'écrit rien : elle suit celle de sa CLASSE » (voir
## `get_edition`). Elle permet à une classe réglée en 4e d'entraîner TOUTES ses fiches muettes.
const EDITION_SELON_LA_CLASSE: int = -1
## L'édition du d20 de cette fiche, et c'est elle qui l'emporte quand elle l'écrit : c'est elle, et pas un réglage
## de la partie, qui décide de ce que le niveau ajoute aux nombres. Sans effet hors du d20, et SAUVEGARDÉE.
##
## « Je n'écris rien » est une valeur à part entière (`EDITION_SELON_LA_CLASSE`, le défaut) : la fiche suit alors
## l'édition de sa CLASSE.
##
## NE JAMAIS LIRE CE CHAMP DIRECTEMENT : passer par `get_edition()`, sans quoi la sentinelle voyage dans les calculs.
@export var edition: int = EDITION_SELON_LA_CLASSE
## Ce que cette fiche ajoute à son attaque, en plus de la table de sa classe. Même contrat que `scaling_dd` : la
## fiche parle si elle NOMME, sa classe parle sinon — le vide (le défaut) ne dit rien de plus. Voir
## `get_terme_attaque` et `get_terme_edition`.
@export var terme_attaque: String = ""
## Les sauvegardes MAÎTRISÉES de la créature (5e : deux seulement, celles de sa classe). Elles
## reçoivent le bonus de maîtrise de l'édition ; les autres n'ont que la table `sauvegardes`.
@export var sauvegardes_maitrisees: Array[String] = []
## Quelle caractéristique porte chacune de ces sauvegardes — pour les CRÉATURES VENUES D'UN CLASSEUR (un monstre
## importé) ; la règle qui la lit est dans `get_part_de_caracteristique_de_sauvegarde`. Un compendium de 5e écrit un
## jet par CARACTÉRISTIQUE et ne connaît ni Vigueur, ni Réflexes, ni Volonté. Quand une sauvegarde est MAÎTRISÉE
## (`sauvegardes_maitrisees`) et que ce champ nomme l'une de ses deux caractéristiques
## (`GameConstants.CARACTERISTIQUES_DE_SAUVEGARDE`), c'est ELLE qui donne la part ; une sauvegarde non maîtrisée garde
## la meilleure des deux.
##
## Les champs `vigueur`/`reflexe`/`volonte` ne portent donc que l'ÉCART, jamais le total (même écriture que
## `classe_armure`). On la remplit avec les six caractéristiques du d20 (`GameConstants.STATS_SYSTEME_D20`) ; un
## HÉROS LA LAISSE VIDE, c'est `sauvegardes_maitrisees` que sa classe lui pose (voir `appliquer_definition_classe`).
@export var caracteristiques_maitrisees: Array[String] = []
## Le DEGRÉ de maîtrise par compétence : 0.0 = aucune, 0.5 = à demi, 1.0 = maîtrise, 2.0 = expertise
## (les quatre états de la 5e édition). La 4e considère toute compétence écrite comme maîtrisée, la
## 5e lit ce degré, et la 3e paie ses compétences en POINTS — le champ n'est donc lu que par la 5e.
##
## FORME : `{ String: float }`
##    • CLÉ — l'identifiant de la compétence, tel qu'il est écrit dans `GameConstants.COMPETENCES`
##      (« perception », « crochetage », « investigation »…).
##    • VALEUR — le degré, un float : `0.0` aucune, `0.5` à demi, `1.0` maîtrise, `2.0` expertise.
##    • Exemple : `{ "perception": 1.0, "discretion": 2.0 }`
@export var degres_competences: Dictionary[String, float] = {}
## Les compétences qu'un KIT a apprises — le PASSÉ : c'est le pendant de `bonus_competences_kits` pour les DEGRÉS,
## ce que la classe, la race et le background AJOUTENT sans que ce soit un choix du joueur ni une dépense de points.
##
## Elle est à part de `degres_competences` parce que `get_competences_maitrisees()` compte les degrés qui y sont
## écrits pour savoir combien de choix la CLASSE a consommés, et parce qu'un degré s'efface (décocher,
## `definir_degre_competence(cle, 0.0)`) alors qu'un passé reste : l'écran le montre coché sans le rendre cliquable.
##
## FORME : `Array[String]`, en identifiants NORMALISÉS (`GameConstants.competence_principale`) — « desamorcage »
## s'écrit « crochetage ». SAUVEGARDÉE (comme `bonus_competences_kits`) : c'est elle qui dit que la maîtrise vient
## d'un kit et non d'un choix.
@export var maitrises_des_kits: Array[String] = []

@export_group("Attaque naturelle")
## Les DÉGÂTS de l'attaque NATURELLE de la créature (« 1d2 »), celle qui frappe quand aucune arme n'est tenue.
@export var degats: String = "1d2"
## Le TYPE de ces dégâts (`GameConstants.TypeDegats` — contondant par défaut, comme une morsure ou un coup de poing).
@export var type_effet: GameConstants.TypeDegats = GameConstants.TypeDegats.CONTONDANT
## La PORTÉE de cette attaque naturelle, en cases : 1 = mêlée, plus de 1 = à distance.
@export var portee: int = 1 # 1 = Mêlée, >1 = Distance/Ligne arrière
## État infligé par l'attaque NATURELLE de la fiche, quand elle n'a pas d'arme : le venin d'un rat malade, une
## morsure qui saigne. Avec une arme, c'est `FicheItem.statut_inflige` qui parle. Même vocabulaire que
## `EffetCapacite.statuts_infliges`.
@export var statut_inflige: String = ""
## Le niveau d'effet de cet état (voir EffetCapacite.formule_effective) : le venin d'un rat n'est pas celui d'un
## serpent. 0 = aucun niveau, comme partout.
@export var niveau_effet: int = 0
## Tenue à deux mains d'une arme versatile (ignoré pour les autres armes).
## Se bascule avec definir_tenue_deux_mains() : c'est un état de combat, pas une donnée d'objet.
@export var tenue_deux_mains: bool = false

## L'animation de l'attaque par défaut, une par écran : le geste de la CRÉATURE elle-même quand aucune arme ne
## frappe (les griffes d'un loup, les crocs d'un rat, le coup de poing d'un héros). Deux champs parce qu'il y a deux
## écrans. Elle parle À DÉFAUT : quand une arme est tenue, c'est son animation qui se joue
## (`FicheItem.anim_standard` / `anim_tactical`), comme pour `portee` juste au-dessus. L'écran tactique les lit à
## chaque coup (`combat_tactical.gd`, `_l_animation_d_un_coup`, l'arme tenue d'abord). Un champ vide ne joue rien.
@export var anim_standard: PackedScene = null
## L'animation de l'attaque par défaut POUR L'ÉCRAN TACTIQUE — l'autre écran a la sienne (`anim_standard`), parce qu'un sprite de grille ne se pose pas comme un portrait de couloir (voir le commentaire ci-dessus).
@export var anim_tactical: PackedScene = null

@export_group("Magie & Capacités")
## Le nombre d'EMPLACEMENTS DE SORTS, un par niveau de sort (index 0 = niveau 1) : le maximum, l'autre tableau dit ce qu'il en reste.
@export var spell_slots_max: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
## Les emplacements de sorts QUI RESTENT, un par niveau de sort (voir `spell_slots_max` juste au-dessus).
@export var spell_slots_actuels: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
## LES CAPACITÉS INNÉES de la créature : celles qu'elle peut lancer sans grimoire ni préparation (les pouvoirs d'un monstre). Leur régime — à volonté, par rencontre, par jour — vient du COÛT de chaque capacité (`FicheCapacite.cost`).
@export var capacites_innées: Array[FicheCapacite] = []
## LES CHOIX QUE LA MONTÉE DE NIVEAU A OUVERTS et que le joueur n'a pas encore faits, une entrée
## par choix : { "type": "don" | "sort", "nombre": 2, "niveau": 4, "candidats": ["id", …] }.
##
## FORME (une entrée par choix, chacune un Dictionary) :
##    `{ "type": String, "nombre": int, "niveau": int, "candidats": Array[String] }`
##    • « type » — « don » ou « sort » ; « nombre » — combien il en reste à choisir ;
##    • « niveau » — le niveau qui a ouvert le choix ; « candidats » — les identifiants proposés.
##
## Les candidats sont FIGÉS au moment de la montée : une classe retouchée en cours de partie ne doit pas changer
## une liste déjà ouverte. Donnée de la fiche, donc dans la sauvegarde (voir SaveData.guilde_personnages).
@export var choix_en_attente: Array = []
## LE GRIMOIRE du personnage : les sorts qu'il a appris et écrits — à ne pas confondre avec sa préparation du jour (`sorts_a_preparer`).
@export var grimoire_sorts: Array[FicheCapacite] = []
## Quand ce personnage pourra réessayer un sort qu'il a raté (voir Parchemins et
## `GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES`) : un échec de recopie épargne l'objet, mais le même SORT ne se
## retente pas avant le délai. Donnée d'instance : deux personnages qui étudient le même sort ont chacun leur
## attente, et elle voyage dans la sauvegarde avec la fiche.
##
## FORME : `{ String: float }` — CLÉ : l'identifiant du sort (ex. « fireball ») ; VALEUR : les minutes totales
## (`TempsJeu.get_minutes_totales()`) à partir desquelles on peut retenter.
@export var reessais_de_parchemin: Dictionary[String, float] = {}
## Les sorts qu'un PARCHEMIN a appris : ce que la CLASSE demande est un compte de ce qu'elle fait apprendre, ce
## qu'une RECOPIE ajoute est un EXTRA payé par l'étude d'un objet. Les deux se rangent au grimoire, et seul ce
## champ dit d'où vient chacun : `apprendre_sort` est la porte de la recopie (voir Parchemins.recopier),
## `apprendre_capacite` celle de la classe et de ses choix.
##
## FORME : `Array[String]` — les IDENTIFIANTS des sorts recopiés (mêmes clés que `reessais_de_parchemin`). Donnée
## d'instance, dans la sauvegarde avec la fiche : un sort appris ainsi reste un EXTRA toute sa vie (voir
## FicheEntite.get_nb_sorts_connus).
@export var sorts_de_parchemin: Array[String] = []
## Nombre d'usages propre à CETTE fiche pour une capacité limitée : le classeur d'origine donne ce nombre par
## MONSTRE, pour des pouvoirs partagés. Vide, c'est `FicheCapacite.usages_max` qui décide.
##
## FORME : `{ String: int }`
##    • CLÉ — l'identifiant de la capacité (celui du catalogue, ex. « fireball »).
##    • VALEUR — le nombre d'usages, un int (au moins 1).
##    • Exemple : `{ "fireball": 3, "heal": 1 }`
@export var usages_max_capacites: Dictionary[String, int] = {}
## Le SYSTÈME DE COÛT que cette fiche impose à une capacité PARTAGÉE : le même « boule de feu » se paie en
## emplacement pour un magicien, se lance à volonté pour un pit fiend, et s'épuise en trois usages par jour pour un
## autre. Vide, ou sans entrée pour la capacité, c'est `FicheCapacite.cost` qui décide.
##
## FORME : `{ String: GameConstants.AbilityCost }`
##    • CLÉ — l'identifiant de la capacité ; VALEUR — son mode de paiement, l'énuméré
##      `GameConstants.AbilityCost` : `MANA` (des MP), `STAMINA` (des SP), `SLOTS` (un emplacement de sort),
##      `ENCOUNTER` (N usages par rencontre) ou `DAILY` (N usages par jour).
##    • Exemple : `{ "fireball": GameConstants.AbilityCost.SLOTS }`
@export var cout_capacites: Dictionary[String, int] = {}
## Les capacités que CETTE fiche compte comme une ATTAQUE DE BASE, quand le drapeau de la capacité ne suffit pas :
## un pouvoir est PARTAGÉ par tout un catalogue (le « Attack » du classeur sert soixante-neuf monstres), le marquer
## sur sa ressource en ferait l'attaque de base de tous ses porteurs.
##
## La VALEUR compte : `true` l'ajoute, `false` la RETIRE ; une entrée absente laisse `FicheCapacite.basic_attack`
## décider.
##
## FORME : `{ String: bool }` — CLÉ : l'identifiant de la capacité.
## Exemple : `{ "bite": true, "fire_breath": false }`
@export var attaque_de_base_capacites: Dictionary[String, bool] = {}
## Vrai pour un lanceur qui doit PRÉPARER ses sorts (magicien, prêtre à l'ancienne) : un sort du grimoire ne peut
## être lancé que s'il a été mémorisé au camp. Faux (sorcier, ensorceleur), tous les sorts connus sont lançables
## tant qu'il reste un emplacement du bon niveau.
@export var memorisation_requise: bool = false
## Sorts préparés pour la sortie en cours (voir memoriser() / est_memorise())
@export var sorts_memorises: Array[FicheCapacite] = []
## La PRÉPARATION EN ATTENTE : la liste que le prochain repos appliquera.
##
## Deux listes : `sorts_memorises` est ce qui part AUJOURD'HUI (l'incantation ne lit que lui, voir
## `est_memorise`), `sorts_a_preparer` ce qui partira APRÈS LA NUIT. Le joueur écrit sa liste au camp ou à
## l'auberge, et elle prend effet quand il dort.
##
## `preparation_en_attente` dit s'il y a quelque chose à appliquer : une liste à venir VIDE et sans ce drapeau veut
## dire « ne touche à rien », là où un joueur qui a vidé sa liste a le droit de ne plus rien préparer.
@export var sorts_a_preparer: Array[FicheCapacite] = []
## Y a-t-il une PRÉPARATION à appliquer ? Sans ce booléen, « rien à préparer » et « le joueur a vidé sa liste » seraient indiscernables (voir juste au-dessus).
@export var preparation_en_attente: bool = false
## LES TALENTS venus de la CLASSE — des capacités, comme partout.
@export var talents_classe: Array[FicheCapacite] = []
## LES TALENTS venus de la RACE (vision dans le noir, résistances…), même forme que ceux de la classe.
@export var talents_race: Array[FicheCapacite] = []
## LES DONS du personnage (le catalogue des dons du système).
@export var dons: Array[FicheCapacite] = []
## Les capacités de type COMPÉTENCE que la créature possède — à ne pas confondre avec les bonus chiffrés du groupe « Compétences » juste en dessous.
@export var competences: Array[FicheCapacite] = []

@export_group("Compétences")
## BONUS de compétence — plus des pourcentages. Un test se joue « d20 + modificateur de caractéristique + bonus
## contre une difficulté cible » : `ReglesD20.resoudre_competence()` décide quelle caractéristique va avec quelle
## compétence, et ReglesD100 convertit ces bonus en seuil de pourcentage. Un bonus peut être négatif.
@export var crochetage: int = 0       # Pour ouvrir les coffres et les serrures
## Le bonus de la compétence DÉSAMORÇAGE (repérer et désamorcer les pièges) — un bonus chiffré, qui peut être négatif.
@export var desamorcage: int = 0      # Pour repérer et désamorcer les pièges
## Le bonus de la compétence PERCEPTION (les passages secrets, et ce qui se cache en général).
@export var perception: int = 0       # Pour les passages secrets, et ce qui se cache en général
## Les HUIT AUTRES compétences de la liste commune (GameConstants.COMPETENCES) : mêmes règles que les trois du
## dessus — la classe et la race y versent des bonus FIXES, et la progression (les points de la 3e, le degré de la
## 4e/5e) s'y ajoute par-dessus.
##
## « Crochetage » et « Désamorçage » sont DEUX champs pour UNE compétence : deux gestes, un même savoir (voir
## GameConstants.COMPETENCES). Leurs bonus fixes restent distincts, mais leur progression est commune.
@export var athletisme: int = 0
## Le bonus de la compétence ACROBATIES (voir le commentaire du groupe juste au-dessus).
@export var acrobaties: int = 0
## Le bonus de la compétence DISCRÉTION.
@export var discretion: int = 0
## Le bonus de la compétence INVESTIGATION.
@export var investigation: int = 0
## Le bonus de la compétence CONNAISSANCES.
@export var connaissances: int = 0
## Le bonus de la compétence MÉDECINE.
@export var medecine: int = 0
## Le bonus de la compétence SURVIE.
@export var survie: int = 0
## Le bonus de la compétence PERSONNALITÉ.
@export var personnalite: int = 0

## Les POINTS investis dans chaque compétence — la progression de la 3e édition. La 4e et la 5e lisent le DEGRÉ
## (`degres_competences`) : les deux dictionnaires sont complémentaires, jamais concurrents.
##
## FORME : `{ String: int }`
##    • CLÉ — l'identifiant de la compétence (voir `GameConstants.COMPETENCES`).
##    • VALEUR — le nombre de POINTS investis, un int (le « rang » de la 3e édition).
##    • Exemple : `{ "perception": 4, "crochetage": 2 }`
@export var rangs_competences: Dictionary[String, int] = {}

## Les compétences que le moteur sait lire (l'ordre est celui de l'affichage). Elle doit correspondre EXACTEMENT
## au catalogue GameConstants.COMPETENCES : c'est la liste des noms que get_bonus_competence accepte.
const COMPETENCES_CONNUES: Array[String] = [
	"athletisme", "acrobaties", "crochetage", "desamorcage", "discretion", "investigation",
	"connaissances", "medecine", "perception", "survie", "personnalite",
]

## Apport de la CLASSE et de la RACE dans chaque compétence, tel qu'il a été appliqué la dernière fois : c'est ce
## qui permet d'appliquer par ÉCART (rappeler la répartition ne cumule jamais deux fois, et un bonus ajusté à la
## main sur la fiche est conservé). Mémoire de ce qui a déjà été appliqué, pas une donnée à écrire à la main.
##
## FORME : `{ String: int }` — CLÉ : l'identifiant de la compétence ; VALEUR : le bonus que la classe et la race
## ont apporté, un int (peut être négatif). Exemple : `{ "perception": 1, "desamorcage": 2 }`.
##
## Son NOM garde le mot « kits » de l'époque où un réglage de partie décidait : ce nom est écrit dans les
## sauvegardes, on ne le renomme donc pas.
@export var bonus_competences_kits: Dictionary[String, int] = {}

## La pénalité d'ARMURE que le personnage porte : la somme des `penalite_armure` des objets ÉQUIPÉS — une armure
## encombrante gêne, ce qu'on a dans le sac non.
func get_penalite_armure() -> int:
	var total := 0
	for objet: FicheItem in equipement.values():
		if objet != null:
			total += objet.penalite_armure
	return total


## La résistance au coup critique de cette fiche, en POUR CENT : deux sources additionnées puis plafonnées à 100,
## les OBJETS ÉQUIPÉS (`FicheItem.resistance_critique`) et les EFFETS QUI S'APPLIQUENT
## (`EffetCapacite.resistance_critique`, portés comme état ou venus d'une capacité PASSIVE).
##
## 100 veut dire « plus jamais de critique », pas « insaisissable » : un critique annulé reste un coup qui touche.
## Aucun dé n'est tiré ici : c'est la RÈGLE qui tire, et seulement quand ce total n'est pas nul (voir ReglesD20).
func get_resistance_au_critique() -> int:
	var total := 0
	for objet: FicheItem in equipement.values():
		if objet != null:
			total += objet.resistance_critique
	for entree in etats_actifs:
		var effet: EffetCapacite = entree.get("effet")
		if effet != null:
			total += effet.resistance_critique
	for capacite in get_capacites_passives():
		if capacite == null:
			continue
		for effet in capacite.get_effets_pour(true):
			if effet != null:
				total += effet.resistance_critique
	return clampi(total, 0, 100)


## Le bonus de sauvegarde que cette fiche tire de ses objets, de sa classe et de sa race, contre ces types-là :
## pendant « fiche » du bonus conditionnel des effets, la règle du jet additionne les deux (voir
## `ReglesD20.bonus_de_sauvegarde_contre`). Chaque clé d'un dictionnaire porte SON montant, comparée aux types subis
## en minuscules, sans espaces autour (`ReglesD20.le_bonus_contre_types`).
##
## Une seule classe par personnage (`get_definition_classe`) et une seule race (`get_definition_race`) ; un objet
## rangé au sac ne compte pas, seul l'équipement parle.
func get_bonus_de_sauvegarde_contre(types: Array[String]) -> int:
	var total := 0
	for objet: FicheItem in equipement.values():
		if objet == null:
			continue
		total += ReglesD20.le_bonus_contre_types(objet.bonus_sauvegarde_contre, types)
	# La CLASSE puis la RACE s'ajoutent comme les objets : les TROIS dictionnaires s'ADDITIONNENT. Aucun dé : ce
	# sont des entiers de fiche, et un dictionnaire vide rend 0 sans rien dire.
	var def_classe := get_definition_classe()
	if def_classe != null:
		total += ReglesD20.le_bonus_contre_types(def_classe.bonus_sauvegarde_contre, types)
	var def_race := get_definition_race()
	if def_race != null:
		total += ReglesD20.le_bonus_contre_types(def_race.bonus_sauvegarde_contre, types)
	return total


## Le bonus de classe d'armure contre certains types d'effet ou de dégâts : le pendant « CA » de
## `get_bonus_de_sauvegarde_contre`. Seuls les OBJETS ÉQUIPÉS en portent (`bonus_classe_armure_contre`), lus avec la
## même comparaison de types (`ReglesD20.le_bonus_contre_types`) sur ceux de l'attaque subie.
func get_bonus_de_classe_armure_contre(types: Array[String]) -> int:
	var total := 0
	for objet: FicheItem in equipement.values():
		if objet == null:
			continue
		total += ReglesD20.le_bonus_contre_types(objet.bonus_classe_armure_contre, types)
	return total


## Les quatre bonus d'objet « contre un type d'entité » : chacun lit le dictionnaire de même nom sur l'équipement
## porté, et compare sa clé au type fourni par `GameConstants.type_entite_correspond` (`ALL` laisse passer).
func get_bonus_de_sauvegarde_contre_type(type_entite: GameConstants.TypeEntite) -> int:
	return _bonus_des_objets_contre_type("bonus_sauvegarde_contre_type", type_entite)


func get_bonus_de_classe_armure_contre_type(type_entite: GameConstants.TypeEntite) -> int:
	return _bonus_des_objets_contre_type("bonus_classe_armure_contre_type", type_entite)


func get_bonus_d_attaque_contre_type(type_entite: GameConstants.TypeEntite) -> int:
	return _bonus_des_objets_contre_type("bonus_attaque_contre_type", type_entite)


func get_bonus_de_degats_contre_type(type_entite: GameConstants.TypeEntite) -> int:
	return _bonus_des_objets_contre_type("bonus_degats_contre_type", type_entite)


## LE POINT UNIQUE DES QUATRE LECTURES CI-DESSUS : un objet équipé, son dictionnaire, et le type en face. Un nom de
## champ inconnu ou un dictionnaire vide rend 0 sans bruit, comme tout le reste des bonus d'objet.
func _bonus_des_objets_contre_type(champ: String, type_entite: GameConstants.TypeEntite) -> int:
	var total := 0
	for objet: FicheItem in equipement.values():
		if objet == null:
			continue
		var brut: Variant = objet.get(champ)
		if not (brut is Dictionary):
			continue
		var dico: Dictionary = brut
		for cle in dico.keys():
			if GameConstants.type_entite_correspond(int(cle), type_entite):
				total += int(dico[cle])
	return total


## Ce que la pénalité d'armure retire à cette compétence : zéro si elle ne se joue pas sur la DEXTÉRITÉ, la
## pénalité portée sinon. La question se pose au CATALOGUE (GameConstants.COMPETENCES) : acrobaties, discrétion et
## crochetage/désamorçage répondent oui, et une compétence ajoutée ou déplacée suivra toute seule.
func get_penalite_competence(competence: String) -> int:
	if not GameConstants.competence_utilise_la_dexterite(competence):
		return 0
	return get_penalite_armure()


## Bonus de compétence d'une compétence nommée ("perception", "desamorcage", "crochetage"). Point UNIQUE de
## lecture : le moteur ne connaît pas les champs, il demande le bonus.
##
## Il rend le TOTAL, pas le champ : les apports des objets, des états et des DONS s'ajoutent, comme pour une
## caractéristique (voir `get_stat_totale`). C'est ici, et nulle part ailleurs, que se retranche la PÉNALITÉ
## D'ARMURE, seul point par lequel passent les tests de compétence des DEUX systèmes (ReglesD20.resoudre_competence
## et ReglesD100.seuil_competence) : une armure encombrante gêne donc partout une seule fois.
func get_bonus_competence(competence: String) -> int:
	if not COMPETENCES_CONNUES.has(competence):
		return 0
	return get_stat_totale(competence) - get_penalite_competence(competence)


## La valeur de BASE (le champ seul) d'une compétence, sans les points investis, les objets, les états, les dons
## ni la pénalité d'armure : ce que `_poser_competence` écrit. La répartition des compétences de naissance la
## relit pour travailler PAR ÉCART sans graver un autre étage dans le champ.
func get_competence_base(competence: String) -> int:
	match competence:
		"crochetage":
			return crochetage
		"desamorcage":
			return desamorcage
		"perception":
			return perception
		"athletisme":
			return athletisme
		"acrobaties":
			return acrobaties
		"discretion":
			return discretion
		"investigation":
			return investigation
		"connaissances":
			return connaissances
		"medecine":
			return medecine
		"survie":
			return survie
		"personnalite":
			return personnalite
	return 0


## Le total qu'un joueur lit sur sa fiche — celui qu'il jettera vraiment :
##   • d20 : « 1d20 + modificateur de la CARACTÉRISTIQUE + le bonus de la compétence » ;
##   • d100 (et SRPG) : « stat base + compétence + bonus » — la caractéristique prise comme un TOUT (valeur
##     brute, sans modificateur d20) plus le bonus de compétence (champ + points + objets, états et dons).
##
## En d20, Total d'AFFICHAGE : `get_bonus_competence()` reste la part de la compétence, et c'est elle que les
## règles additionnent à la caractéristique — mettre le modificateur des deux côtés le compterait deux fois.
func get_total_competence(competence: String) -> int:
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		var nom_stat := GameConstants.get_stat_caracteristique_competence(competence)
		return get_stat_totale(nom_stat) + get_bonus_competence(competence)
	return get_bonus_competence(competence) + get_modificateur(
		GameConstants.get_stat_caracteristique_competence(competence)
	)


## Le petit mot qui explique d'où vient le total ci-dessus : d20 « FOR +4 » (le modificateur de la
## caractéristique), d100 « MEN 7 » (sa valeur brute, prise comme un tout). Vide quand la caractéristique
## n'apporte rien — c'est le pendant de `get_marque_competence`, qui explique la part de la COMPÉTENCE.
func get_explication_competence(competence: String) -> String:
	var nom_stat := GameConstants.get_stat_caracteristique_competence(competence)
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		var valeur := get_stat_totale(nom_stat)
		if valeur == 0:
			return ""
		return "%s %d" % [GameConstants.get_abrege_stat(nom_stat), valeur]
	var modificateur := get_modificateur(nom_stat)
	if modificateur == 0:
		return ""
	return "%s %s" % [
		GameConstants.get_abrege_stat(nom_stat),
		GameConstants.formater_modificateur(modificateur)
	]


## Écrit un bonus de compétence par son NOM : c'est l'inverse de get_bonus_competence(), et
## le seul endroit qui écrit ces champs.
func _poser_competence(competence: String, valeur: int) -> void:
	match competence:
		"crochetage":
			crochetage = valeur
		"desamorcage":
			desamorcage = valeur
		"perception":
			perception = valeur
		"athletisme":
			athletisme = valeur
		"acrobaties":
			acrobaties = valeur
		"discretion":
			discretion = valeur
		"investigation":
			investigation = valeur
		"connaissances":
			connaissances = valeur
		"medecine":
			medecine = valeur
		"survie":
			survie = valeur
		"personnalite":
			personnalite = valeur


## ==============================================================================
## ATTRIBUER LES COMPÉTENCES : LES POINTS DE LA 3e, LE CHOIX DE LA 4e ET DE LA 5e
## ==============================================================================
## C'est le SEUL endroit qui écrit la progression (rangs_competences / degres_competences), et c'est la CLASSE qui
## décide : on ne monte que ce qu'elle enseigne (sa liste `competences_de_classe`), et elle seule dit COMBIEN.
## Monter une compétence hors de sa classe coûte le même prix qu'une autre (la 3e du livre en demande deux).

## Le premier niveau vaut quatre fois plus de points qu'un autre (règle de la 3e).
const MULTIPLICATEUR_PREMIER_NIVEAU: int = 4
## La 4e entraîne ses compétences : un bonus FIXE, qui ne grandit pas avec le niveau.
const BONUS_ENTRAINEMENT_EDITION_4: int = 5


## La liste des compétences que la CLASSE enseigne (vide si elle n'en annonce aucune).
func get_competences_de_classe() -> Array[String]:
	var def_classe := get_definition_classe()
	if def_classe == null:
		return [] as Array[String]
	return def_classe.competences_de_classe.duplicate()


## La classe enseigne-t-elle cette compétence ? (« désamorçage » est de la classe dès que
## « crochetage » l'est : c'est la même compétence.)
func competence_est_de_classe(competence: String) -> bool:
	var def_classe := get_definition_classe()
	if def_classe == null:
		return false
	return def_classe.competences_de_classe.has(GameConstants.competence_principale(competence))


## LES POINTS de compétence reçus depuis le niveau 1 (3e édition). Le premier niveau en donne
## MULTIPLICATEUR_PREMIER_NIVEAU fois plus, comme le livre.
func get_points_competences_totaux() -> int:
	var def_classe := get_definition_classe()
	if def_classe == null or def_classe.points_competences_par_niveau <= 0:
		return 0
	var niveaux := maxi(1, level)
	return def_classe.points_competences_par_niveau * (MULTIPLICATEUR_PREMIER_NIVEAU + niveaux - 1)


## Les points DÉJÀ investis.
func get_points_competences_depenses() -> int:
	var total := 0
	for rang in rangs_competences.values():
		total += int(rang)
	return total


## Ce qu'il reste à distribuer. Jamais négatif : une fiche qui rétrécit (classe changée, niveau
## baissé) GARDE ses rangs, elle ne « doit » rien.
func get_points_competences_disponibles() -> int:
	return maxi(0, get_points_competences_totaux() - get_points_competences_depenses())


## Le rang qu'une compétence ne peut pas dépasser : niveau + 3, comme la 3e.
func get_rang_maximum() -> int:
	return maxi(1, level) + 3


## Investit des points dans une compétence (3e). Refusé si la classe ne l'enseigne pas, si le
## rang dépasserait le plafond, ou s'il n'y a pas assez de points à dépenser.
func depenser_points_competence(competence: String, points: int = 1) -> bool:
	var cle := GameConstants.competence_principale(competence)
	if points <= 0 or not competence_est_de_classe(cle):
		return false
	if get_rang_competence(cle) + points > get_rang_maximum():
		return false
	if points > get_points_competences_disponibles():
		return false
	rangs_competences[cle] = get_rang_competence(cle) + points
	return true


## RETIRE des points investis (3e) : le joueur se ravise. Jamais sous zéro, et jamais toucher aux
## autres compétences — le rang est la seule chose qui bouge.
func retirer_points_competence(competence: String, points: int = 1) -> bool:
	var cle := GameConstants.competence_principale(competence)
	if points <= 0 or get_rang_competence(cle) < points:
		return false
	var reste := get_rang_competence(cle) - points
	if reste <= 0:
		rangs_competences.erase(cle)
	else:
		rangs_competences[cle] = reste
	return true


## Les compétences se paient-elles en POINTS pour cette fiche ? En d100 (et SRPG), TOUJOURS : il n'y a pas
## de maîtrise hors du d20. En d20, c'est l'édition qui décide — la 3e seule paie en points, la 4e et la 5e
## choisissent des maîtrises.
func utilise_des_points_de_competence() -> bool:
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		return true
	return get_edition() == GameConstants.EditionD20.EDITION_3


## LE CHOIX DE LA 4e ET DE LA 5e : combien de compétences la classe laisse maîtriser. 0 hors du d20 (pas de
## maîtrise en d100 : les compétences s'y paient en points).
func get_competences_maitrisables() -> int:
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		return 0
	var def_classe := get_definition_classe()
	return 0 if def_classe == null else def_classe.competences_maitrisables


## Les compétences DÉJÀ choisies (degré non nul).
func get_competences_maitrisees() -> Array[String]:
	var choisies: Array[String] = []
	for cle in degres_competences:
		if float(degres_competences[cle]) > 0.0:
			choisies.append(str(cle))
	return choisies


func get_competences_maitrisables_restantes() -> int:
	return maxi(0, get_competences_maitrisables() - get_competences_maitrisees().size())


## Les EXPERTISES : le second choix de la 5e, à part de celui des maîtrises.
##
## Le nombre vient de la CLASSE, par niveau (le voleur : une à la création, une seconde au niveau 6), et une
## expertise se choisit PARMI ce qui est déjà maîtrisé — elle double la maîtrise (voir `get_terme_edition`). Aucun
## menu de degrés n'est donc offert : on coche des maîtrises, l'expertise est un geste de plus.
func get_expertises_accordees() -> int:
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		return 0
	var def_classe := get_definition_classe()
	if def_classe == null:
		return 0
	var total := 0
	for niveau in def_classe.expertises:
		if int(niveau) <= maxi(1, level):
			total += int(def_classe.expertises[niveau])
	return total


## Les compétences déjà passées en expertise.
func get_competences_expertes() -> Array[String]:
	var expertes: Array[String] = []
	for cle in degres_competences:
		if float(degres_competences[cle]) >= EXPERTISE:
			expertes.append(str(cle))
	return expertes


func get_expertises_restantes() -> int:
	return maxi(0, get_expertises_accordees() - get_competences_expertes().size())


## LE GESTE D'EXPERTISE, et le SEUL qui écrive le degré 2.0. Refusé pour une compétence qui n'est
## pas déjà maîtrisée, ou quand la classe a déjà donné toutes les expertises de ce niveau.
## Décocher (false) retombe sur la MAÎTRISE : l'expertise se perd, la compétence reste sue.
func definir_expertise_competence(competence: String, expert: bool) -> bool:
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		return false
	var cle := GameConstants.competence_principale(competence)
	if not expert:
		if not competence_est_expertisee(cle):
			return false
		degres_competences[cle] = MAITRISE
		return true
	if not competence_est_maitrisee(cle) or competence_est_expertisee(cle):
		return false
	if get_expertises_restantes() <= 0:
		return false
	degres_competences[cle] = EXPERTISE
	return true


## Fixe le degré d'une compétence : 0.5 = à demi, 1.0 = maîtrise, 2.0 = expertise (5e ; la 4e n'en connaît qu'un
## seul, « entraînée », auquel elle donne un bonus fixe). Refusé hors de la liste de la classe, et refusé au-delà
## du nombre de choix autorisé — mettre à zéro reste toujours permis.
##
## C'est le point d'écriture BAS NIVEAU, et il reste permissif (les règles du moteur, un don, une sauvegarde) : un
## ÉCRAN ne s'en sert que pour cocher une MAÎTRISE. Le degré 2.0 a son geste à lui
## (`definir_expertise_competence`) et la demi-maîtrise ne s'écrit jamais : elle se lit sur la classe.
func definir_degre_competence(competence: String, degre: float) -> bool:
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		return false
	var cle := GameConstants.competence_principale(competence)
	if degre < 0.0 or degre > 2.0 or not competence_est_de_classe(cle):
		return false
	var deja := float(degres_competences.get(cle, 0.0))
	if degre > 0.0 and deja <= 0.0 and get_competences_maitrisables_restantes() <= 0:
		return false
	if degre <= 0.0:
		degres_competences.erase(cle)
	else:
		degres_competences[cle] = degre
	return true


## Efface toute la progression des deux éditions : ce qu'un écran appelle quand le joueur
## recommence sa répartition.
func reinitialiser_competences() -> void:
	rangs_competences.clear()
	degres_competences.clear()


## Répartit les bonus de compétence de la CLASSE, de la RACE et du BACKGROUND sur la fiche, PAR ÉCART (voir
## `bonus_competences_kits`) : les trois s'additionnent, et rappeler cette fonction ne double jamais rien. Renvoie la
## phrase de journal de ce qui vient d'être accordé.
##
## Elle est donc rejouable : la classe est relue AU NIVEAU COURANT (`get_competence` accepte le niveau), si bien
## qu'un bonus écrit en FORMULE — « 2+niveau/3 » — progresse tout seul, tandis qu'un bonus fixe ne bouge pas. La
## race et le background ne dépendent pas du niveau. C'est l'ÉCART entre la somme des TROIS sources et ce qui a déjà
## été accordé qui est reposé : une quatrième source s'ajouterait à cette somme, jamais une porte de plus.
func appliquer_competences_de_naissance() -> Array[String]:
	var logs: Array[String] = []
	var def_classe := get_definition_classe()
	var def_race := get_definition_race()
	var def_background := get_definition_background()
	var apports := PackedStringArray()
	for competence in COMPETENCES_CONNUES:
		var apport := 0
		if def_classe != null:
			apport += def_classe.get_competence(competence, level)
		if def_race != null:
			apport += def_race.get_competence(competence)
		if def_background != null:
			apport += def_background.get_competence(competence)
		var ancien := int(bonus_competences_kits.get(competence, 0))
		if apport != ancien:
			_poser_competence(competence, get_competence_base(competence) - ancien + apport)
			bonus_competences_kits[competence] = apport
		if apport != 0:
			apports.append("%s %s" % [competence, GameConstants.formater_modificateur(apport)])
	if not apports.is_empty():
		logs.append(Traduction.texte("ENTITE_COMPETENCES_DE_NAISSANCE_TEXT") + ", ".join(apports))
	return logs


## Le profil de caractéristiques de la CLASSE, relu à ce niveau : c'est le pendant de
## `appliquer_competences_de_naissance` pour les caractéristiques — la classe est relue AU NIVEAU ATTEINT, et c'est
## l'ÉCART entre les deux niveaux qui est ajouté à la base.
##
## L'ÉCART, JAMAIS LA VALEUR : une montée ne doit pas écraser ce qu'un objet, un don, la croissance ou le joueur y
## ont mis. Pour une classe qui écrit des NOMBRES FIXES, l'écart vaut 0. Une classe ne rend pas non plus une
## caractéristique qu'une RACE refuse (voir DefinitionRace.sans_caracteristiques).
func _appliquer_profil_de_classe(niveau_precedent: int, niveau: int) -> Array[String]:
	var logs: Array[String] = []
	var def_classe := get_definition_classe()
	if def_classe == null:
		return logs
	var def_race := get_definition_race()
	var changes := PackedStringArray()
	for stat in def_classe.modificateurs_stats:
		if def_race != null and def_race.n_a_pas(stat):
			continue
		var gain := (
			def_classe.get_modificateur(stat, niveau)
			- def_classe.get_modificateur(stat, niveau_precedent)
		)
		if gain == 0:
			continue
		_ajouter_stat_base(stat, gain)
		changes.append("%s %s" % [stat, GameConstants.formater_modificateur(gain)])
	if not changes.is_empty():
		logs.append(Traduction.texte("ENTRAINEMENT_INFOS_CLASSE_TEXT_EMPTY") % ", ".join(changes))
	return logs

@export_group("Monstres")
## Où ce monstre aime se tenir en combat (voir GameConstants.Distance). C'est le placement par
## DÉFAUT : une rencontre qui le tire peut le surcharger (colonne « distanceX » du classeur).
@export var distance: GameConstants.Distance = GameConstants.Distance.CLOSE
## La VITESSE, EN CASES PAR ROUND. « 0 » veut dire « je ne dis rien », comme partout : aucune créature du crawler
## n'écrit cette valeur. Un jeu en temps réel la lit par `get_pixels_par_seconde()`.
@export var vitesse_cases: float = 0.0


## La vitesse en pixels par seconde : des cases par round, converties par les DEUX facteurs du jeu (voir
## GameConstants.PIXELS_PAR_CASE et SECONDES_PAR_ROUND). Rend 0 quand aucune vitesse n'est déclarée ou qu'un round
## vaut 0 seconde : un appelant doit traiter ce 0 comme « immobile », jamais comme une erreur.
func get_pixels_par_seconde() -> float:
	if vitesse_cases <= 0.0 or GameConstants.SECONDES_PAR_ROUND <= 0.0:
		return 0.0
	return GameConstants.pixels_de_cases(vitesse_cases) / GameConstants.SECONDES_PAR_ROUND


## Combien de cases cette créature parcourt dans son tour — la lecture du plateau tactique (voir
## ReglesTactiques.points_de_mouvement), et la SEULE à lire. Trois sources, dans cet ordre :
##   1. LA BASE — `vitesse_cases` si la fiche en déclare une, sinon SA RACE (`DefinitionRace.deplacement_base`,
##      6 par défaut) ;
##   2. LE MODIFICATEUR DE SA CLASSE (`DefinitionClasse.modificateur_deplacement`) ;
##   3. ce que les OBJETS et les EFFETS y ajoutent, par `get_stat_totale("vitesse_cases")` (« Hâte » allonge le pas).
## Le total est un entier de cases. La race et la classe se lisent EN DIRECT sur leur définition : les retoucher
## profite aux personnages déjà créés.
func get_vitesse_cases_totale() -> int:
	var base := int(vitesse_cases) if vitesse_cases > 0.0 else _deplacement_de_la_race()
	return maxi(0, base + _modificateur_de_deplacement_de_la_classe() + get_stat_totale("vitesse_cases"))


## La base de déplacement de sa race (`DefinitionRace.deplacement_base`), ou le pas de départ du jeu quand elle n'en
## dit rien : « 0 » veut dire « je ne dis rien », et `CASES_DE_MOUVEMENT_PAR_DEFAUT` reste la dernière roue. Lue EN
## DIRECT (voir `_definition_de_race`, qui garde le cache) : une race retouchée profite aussitôt aux personnages
## déjà créés.
func _deplacement_de_la_race() -> int:
	var def_race := _definition_de_race()
	if def_race == null or def_race.deplacement_base <= 0:
		return GameConstants.CASES_DE_MOUVEMENT_PAR_DEFAUT
	return def_race.deplacement_base


## Le modificateur de déplacement de sa classe (`DefinitionClasse.modificateur_deplacement`) : les classes qui
## marchent plus vite — ou plus lentement — que les autres, utile au SRPG où le pas décide des portées. Lue EN
## DIRECT. Un personnage sans définition de classe (un monstre) rend 0.
func _modificateur_de_deplacement_de_la_classe() -> int:
	var def_classe := get_definition_classe()
	return 0 if def_classe == null else def_classe.modificateur_deplacement
## Ce qu'un monstre laisse derrière lui : son or, et l'objet qu'il laisse parfois. L'XP qu'il RAPPORTE est
## `xp_donnee`. Deux colonnes du CLASSEUR, deux métiers :
##   • `Drop`     : « or//chance//tirages//table ». Le jeu n'en prend que l'OR (le premier champ), et cet or TOMBE À
##                  CHAQUE FOIS : la « drop chance » ne le concerne pas ;
##   • `GameDrop` : « chance//objet ». C'est LE TRÉSOR DU JEU : une seule chance, pour UN seul objet — la colonne
##                  que lisent `chance_de_tresor` et la table.
@export var xp_donnee: int = 25 # XP rapportée par ce monstre lorsqu'il est vaincu
## L'or laissé, en expression de dés (« 3d10+5 ») ou en nombre. Il tombe à CHAQUE victoire : la « drop chance »
## ne le concerne pas. Vide, l'or vient de `fiche_tresor`. ⚠️ DÉFAUT « 0 » (28 déc. 2026) : une créature neuve ne
## donne RIEN tant qu'on ne lui écrit pas son or — les monstres d20_wizardry qui ne l'écrivent pas ne lâchent
## donc plus 1d6 po chacun, et la règle « le trésor du niveau en repli s'il n'y a RIEN avant » n'est plus
## bloquée par un or par défaut.
@export var goldvalue: String = "0"
## Sa table par défaut : une `FicheTresor` du catalogue (`res://Resources/Treasures`), partagée par toutes les
## créatures qui la citent. Elle ne sert que si la créature n'a pas sa propre table — le spécifique prime.
@export var fiche_tresor: FicheTresor = null
## La chance, EN POUR CENT, que le monstre tire dans sa TABLE (`table_de_tresor`) — colonne « GameDrop » du
## classeur. 0 = jamais, 100 = à tous les coups. Elle ne concerne QUE la table : l'or tombe toujours.
@export_range(0, 100, 1) var chance_de_tresor: int = 100
## Combien de tirages dans la table (« 1d2 », « 3 »…). Au d100, le classeur ne donnait qu'UNE chance
## pour UN objet : sa table n'a donc qu'une entrée, et l'on tire une fois.
@export var tirages_de_tresor: String = "1d1"
## La TABLE DE BUTIN : des entrées pondérées, la même forme que `FicheTresor.entrees` et
## `FicheRencontre.table_de_tresor`. Une table d'UNE SEULE entrée est le cas du d100 (la colonne « GameDrop » ne nomme qu'un
## objet) ; un jeu d20 peut en déclarer plusieurs.
##
## FORME (une entrée par objet possible) :
##    `{ "item": FicheItem, "poids": int, "qte": String, "toujours": bool }`
##    • « item » — la ressource `FicheItem` (obligatoire : une entrée sans objet est ignorée) ;
##    • « poids » — un int : la fréquence relative (30 sort trois fois plus souvent qu'un 10) ; 0 = JAMAIS, comme
##      pour les pouvoirs de l'IA (voir `IaDeMonstre.tirer_selon_poids`) ;
##    • « qte » — une EXPRESSION de dés en String (« 1 », « 1d3 ») ; absente = un exemplaire ;
##    • « toujours » — un bool : `true` = donnée à CHAQUE fois, sans tirage (la récompense fixe).
##    • Exemple : `{ "item": <FicheItem>, "poids": 30, "qte": "1d3", "toujours": false }`
@export var table_de_tresor: Array[Dictionary] = []
## Les tables de butin pondérées : les tables commune, peu commune, rare, épique et légendaire SÉPARÉES, chacune
## avec ses propres taux.
##
##     `poids_des_tables[0]`     = le poids de N'AVOIR AUCUNE TABLE
##     `poids_des_tables[1]`     = le poids de `tables_de_tresor[0]`
##     `poids_des_tables[i + 1]` = le poids de `tables_de_tresor[i]`
##
## Il y a donc UN POIDS DE PLUS QUE DE TABLES : une table SANS poids ne tombe JAMAIS, et si AUCUN poids n'est
## écrit, c'est `fiche_tresor` qui répond. Les deux listes ne sont lues que par `choisir_une_table_de_tresor()`,
## que `Butin.tirer_butin` n'appelle PAS — il passe par `fiche_tresor` et `table_de_tresor`.
@export var tables_de_tresor: Array[FicheTresor] = []
## Les poids, UN DE PLUS que les tables : le premier est le poids de n'avoir aucune table (voir ci-dessus).
@export var poids_des_tables: Array[int] = []


## La table de butin de ce personnage, tirée sur ses poids — `null` quand le sort dit « rien ». Elle ne choisit
## QUE la table, et c'est la table qui sait ce qu'elle contient (voir `FicheTresor.tirer_butin`).
##
## Elle a un repli : quand aucune table n'est déclarée, ou aucun poids, elle rend `fiche_tresor`, la table par
## défaut de la créature. Le hasard passe par `FicheRencontre.tirer_entree_ponderee` ; les entrées à poids nul sont
## écartées AVANT le tirage, car un poids de 0 y deviendrait 1 alors que « 0 = jamais » est la règle des butins.
func choisir_une_table_de_tresor() -> FicheTresor:
	if tables_de_tresor.is_empty():
		return fiche_tresor

	var entrees: Array[Dictionary] = []
	var poids_de_rien := int(poids_des_tables[0]) if poids_des_tables.size() > 0 else 0
	if poids_de_rien > 0:
		entrees.append({ "table": null, "poids": poids_de_rien })
	for i in range(tables_de_tresor.size()):
		if tables_de_tresor[i] == null:
			continue
		var poids := int(poids_des_tables[i + 1]) if poids_des_tables.size() > i + 1 else 0
		if poids > 0:
			entrees.append({ "table": tables_de_tresor[i], "poids": poids })

	if entrees.is_empty():
		return fiche_tresor
	return FicheRencontre.tirer_entree_ponderee(entrees).get("table", null) as FicheTresor


## ==============================================================================
## LE TRÉSOR D'UN MONSTRE (ce qu'il laisse en tombant)
## ==============================================================================

## Qui commande ? La table propre de la créature si elle en a une (`table_de_tresor`), sinon celle de sa fiche de
## butin par défaut (`fiche_tresor`) : le spécifique prime sur le général, et cela vaut pour tout le BLOC — entrées,
## CHANCE et TIRAGES viennent du même endroit. Une table dont tous les poids sont à 0 ne compte pas comme une table
## propre, et la fiche par défaut reprend la main.
func a_une_table_propre() -> bool:
	return Butin.a_une_table_propre(table_de_tresor)


## ⭐⭐⭐ CETTE CRÉATURE PORTE-T-ELLE UN TRÉSOR À ELLE ? (Table propre, fiche de trésor citée non vide, ou or qui
## donne quelque chose — voir `Butin.a_un_tresor`.) C'est la question du maillon « FicheEntite » des chaînes de
## priorité (`ButinDuCombat`) : pour un boss, si aucun de ses monstres n'a de trésor, le trésor du niveau sert
## de REPLI. ⚠️ Avec le défaut `goldvalue = "0"`, une créature neuve répond NON : c'est voulu.
func a_un_tresor() -> bool:
	return Butin.a_un_tresor(goldvalue, table_de_tresor, fiche_tresor)


## La chance de tirer, celle du bloc qui commande. 0 = jamais.
func get_chance_effective() -> int:
	return Butin.get_chance_effective(table_de_tresor, fiche_tresor, chance_de_tresor)


## Les tirages, ceux du bloc qui commande.
func get_tirages_effectifs() -> String:
	return Butin.get_tirages_effectifs(table_de_tresor, fiche_tresor, tirages_de_tresor)


## L'OR : celui de la créature s'il est renseigné, sinon celui de sa fiche de butin. Il tombe de
## toute façon — mais une expression vide ne donne rien.
func get_or_effectif() -> String:
	return Butin.get_or_effectif(goldvalue, fiche_tresor)


## Tire ce que ce monstre laisse derrière lui : `{ "gold": int, "items": Array[FicheItem] }`.
##
## L'OR TOMBE À CHAQUE FOIS ; seul l'OBJET a une chance (la colonne « GameDrop » du classeur). Un objet marqué
## `droppable = false` n'est jamais rendu. La même forme que `FicheTresor.tirer_butin()` et `FicheRencontre.tirer_butin()`.
func tirer_butin() -> Dictionary:
	return Butin.tirer_butin(goldvalue, table_de_tresor, fiche_tresor, chance_de_tresor, tirages_de_tresor)


## Les entrées que l'on peut réellement tirer ici : celles de SA table si elle en a une, sinon celles de sa fiche
## de butin par défaut. Un poids de 0 écarte une entrée pour de bon (voir `FicheRencontre.get_entrees_tirables`), donc
## une table écrite en ligne sur une créature se comporte comme une `FicheTresor`.
func get_entrees_tirables() -> Array[Dictionary]:
	return Butin.get_entrees_tirables(table_de_tresor, fiche_tresor)
## La chance de lancer un POUVOIR plutôt que d'attaquer, en pourcentage : c'est le « AI-bit » du classeur. À
## chaque tour, l'IA tire un d100 ; si le tirage est INFÉRIEUR OU ÉGAL à ce nombre, la créature tente un de ses
## pouvoirs — lequel se tire au POIDS de chacun (voir FicheCapacite.poids_ia) — sinon elle enchaîne ses attaques.
##
##   0   = elle n'en lance jamais (elle peut encore se SOIGNER ou se RENFORCER : ces deux priorités ne passent pas
##         par ce nombre) ; 100 = dès qu'un pouvoir est disponible ; 50 = le défaut du moteur.
##
## Ce n'est PAS une règle de système : en d20 comme en d100, une créature est bavarde ou pas.
@export var ai_bit: int = 50
## Le BAVARDAGE de l'IA, en second : une liste de couples [nom du pouvoir, poids] — la même intention que `ai_bit` (décrit juste au-dessus), pour un pouvoir nommé.
@export var ai_block: Array[Array] = [["",0]] ## Array of ["powername",weight]

## L'IA SPÉCIFIQUE DE CETTE CRÉATURE : le nom du patron que le classeur appelle à son tour, tel quel — « SC_Zio »,
## « SC_Juza »… (colonne « Script »). Vide = IA normale. Voir Engine/patrons/ia_specifiques.gd : le carrefour, les
## patrons, et ce qu'ils ont le droit de faire sur le combat.
@export var script_ia: String = ""

## Les deux mémoires d'un patron : les bits `STATE_SCRIPT_1` (128) et `STATE_SCRIPT_2` (256) du classeur. Un patron
## à phases y range où il en est — c'est tout ce qu'il a pour se souvenir d'un tour à l'autre. Ce ne sont PAS des
## états du catalogue : pas de durée, pas d'icône, pas de jet pour s'en libérer. Le combat les remet à zéro au début
## de chaque rencontre (voir Combat.remettre_les_usages_a_neuf).
@export var script_1: bool = false
## La seconde mémoire d'un patron (le bit `STATE_SCRIPT_2`) ; `script_1` est l'autre (voir juste au-dessus).
@export var script_2: bool = false

@export_group("Inventaire")
## Le SAC de la créature : ce qu'elle porte sans l'avoir équipé.
@export var inventaire: Array[FicheItem] = []
## L'or PORTÉ (un personnage, un marchand), distinct du butin d'un monstre (`goldvalue`).
@export var gold: int = 0


@export_group("Équipement de départ")
## L'objet équipé à la MAIN DROITE — ces champs et le dictionnaire `equipement` (juste en dessous) sont le miroir l'un de l'autre : c'est le setter qui tient l'autre à jour.
@export var slot_main_d: FicheItem:
	set(val):
		slot_main_d = val
		_maj_slot(GameConstants.SlotType.MAIN_D, val)
## L'objet équipé à la MAIN GAUCHE.
@export var slot_main_g: FicheItem:
	set(val):
		slot_main_g = val
		_maj_slot(GameConstants.SlotType.MAIN_G, val)
## L'objet équipé au TORSE.
@export var slot_torse: FicheItem:
	set(val):
		slot_torse = val
		_maj_slot(GameConstants.SlotType.TORSE, val)
## L'objet équipé à la TÊTE.
@export var slot_tete: FicheItem:
	set(val):
		slot_tete = val
		_maj_slot(GameConstants.SlotType.TETE, val)
## L'objet équipé aux ÉPAULES.
@export var slot_epaules: FicheItem:
	set(val):
		slot_epaules = val
		_maj_slot(GameConstants.SlotType.EPAULES, val)
## L'objet équipé aux BRAS.
@export var slot_bras: FicheItem:
	set(val):
		slot_bras = val
		_maj_slot(GameConstants.SlotType.BRAS, val)
## L'objet équipé aux MAINS.
@export var slot_mains: FicheItem:
	set(val):
		slot_mains = val
		_maj_slot(GameConstants.SlotType.MAINS, val)
## L'objet équipé à la TAILLE.
@export var slot_taille: FicheItem:
	set(val):
		slot_taille = val
		_maj_slot(GameConstants.SlotType.TAILLE, val)
## L'objet équipé aux JAMBES.
@export var slot_jambes: FicheItem:
	set(val):
		slot_jambes = val
		_maj_slot(GameConstants.SlotType.JAMBES, val)
## L'objet équipé aux PIEDS.
@export var slot_pieds: FicheItem:
	set(val):
		slot_pieds = val
		_maj_slot(GameConstants.SlotType.PIEDS, val)
## L'anneau équipé à la main GAUCHE.
@export var slot_anneau_g: FicheItem:
	set(val):
		slot_anneau_g = val
		_maj_slot(GameConstants.SlotType.ANNEAU_G, val)
## L'anneau équipé à la main DROITE.
@export var slot_anneau_d: FicheItem:
	set(val):
		slot_anneau_d = val
		_maj_slot(GameConstants.SlotType.ANNEAU_D, val)
## L'AMULETTE équipée.
@export var slot_amulette: FicheItem:
	set(val):
		slot_amulette = val
		_maj_slot(GameConstants.SlotType.AMULETTE, val)

## FORME : `{ GameConstants.SlotType: FicheItem }`, typé `Dictionary[int, FicheItem]`.
##    • CLÉ — un SLOT de l'énuméré, écrit par son nom dans l'inspecteur (MAIN_D, MAIN_G, TORSE, TETE, EPAULES,
##      BRAS, MAINS, TAILLE, JAMBES, PIEDS, ANNEAU_G, ANNEAU_D, AMULETTE) ;
##    • VALEUR — la `FicheItem` équipée, ou `null` quand le slot est vide.
##
## C'est le MIROIR des champs `slot_*` ci-dessus : on écrit les `slot_*` et ce dictionnaire suit tout seul
## (`_maj_slot`). Une valeur d'un autre type est REFUSÉE à l'écriture, et le champ des clés propose les slots
## nommés (leur RANG dans `GameConstants.NOMS_SLOTS`, jamais la place du mot dans sa table).
@export var equipement: Dictionary[int, FicheItem] = {
	GameConstants.SlotType.MAIN_D: null,
	GameConstants.SlotType.MAIN_G: null,
	GameConstants.SlotType.TORSE: null,
	GameConstants.SlotType.TETE: null,
	GameConstants.SlotType.EPAULES: null,
	GameConstants.SlotType.BRAS: null,
	GameConstants.SlotType.MAINS: null,
	GameConstants.SlotType.TAILLE: null,
	GameConstants.SlotType.JAMBES: null,
	GameConstants.SlotType.PIEDS: null,
	GameConstants.SlotType.ANNEAU_G: null,
	GameConstants.SlotType.ANNEAU_D: null,
	GameConstants.SlotType.AMULETTE: null
}
# Structure d'un état actif :
# { "nom": String, "effet": EffetCapacite, "valeur": int, "tours_restants": int,
#   "statut": String (identifiant du catalogue Statuts, "" si l'état n'en vient pas) }
var etats_actifs: Array[Dictionary] = []

## Miroir EXPORTÉ des états : c'est lui qui part dans la sauvegarde. Il est reconstruit juste avant l'écriture et
## relu juste après la lecture (voir synchroniser_etats / restaurer_etats, plus bas).
##
## FORME (une entrée par état) :
##    `{ "statut": String, "nom": String, "effet": EffetCapacite, "valeur": int, "tours": int }`
##    • « statut » — l'identifiant du catalogue `Statuts` (« poison », « blessing »…), "" si l'état n'en vient
##      pas ; « nom » — ce qu'on affiche ;
##    • « effet » — la ressource `EffetCapacite`, ou `null` pour un état du catalogue (retrouvé par son identifiant,
##      donc une retouche d'équilibrage profite aux parties sauvegardées) ;
##    • « valeur » — un int (la force de l'effet) ; « tours » — un int (voir `GameConstants.PERMANENT`).
@export var etats_sauvegardes: Array[Dictionary] = []

## Les PV temporaires en cours : la liste des EMPRUNTS que la fiche doit rendre (voir `ajouter_pv_temporaires`).
## Exportée telle quelle : une entrée ne porte qu'un nom, un montant et un temps.
## Une entrée : { "nom": String, "valeur": int, "tours": int } (PERMANENT = jamais repris).
@export var pv_temporaires: Array[Dictionary] = []

# Usages des capacités à coût ENCOUNTER / DAILY, comptés par capacité.
# FORME DES DEUX : { String: int } — Clé = FicheCapacite.get_identifiant() (l'id du sort, ou son nom) ; Valeur = les
# usages QUI RESTENT. Ce ne sont pas des données de fiche : ils sont remis à zéro au début d'un combat (ENCOUNTER) et
# au repos (DAILY).
var usages_rencontre: Dictionary = {}
var usages_jour: Dictionary = {}

# L'ÉCONOMIE DU TOUR EN COURS : ce qu'il RESTE des réserves que `actions` et `minor_actions` définissent. Pas des
# données de fiche : `ActionsDeCombat.reinitialiser_le_tour` les remet à neuf à l'ouverture de chaque tour.
# `mouvement_utilise` dit qu'une action de MOUVEMENT a déjà consommé le déplacement du tour (le plateau gère en plus
# son budget de cases ; en classique, ce booléen est toute la réserve de mouvement).
var actions_restantes: int = 1
var minor_actions_restantes: int = 1
var mouvement_utilise: bool = false

## LE NOMBRE DE CRÉATURES DE CE PION EN COMBAT D'ARMÉE (mode TACTIQUE) : 1 = la créature seule,
## N = un groupe de N créatures du même modèle sous un même sprite. Le pion est cette fiche (son
## chef) ; les autres membres sont ses copies, créées à l'entrée en scène par `CombatTactical`.
## Écrit par l'arène de mise au point (la case « nombre » d'une rangée de la troupe), lu par le
## seul écran tactique, et ignoré partout ailleurs. Pas une donnée de fiche : il ne part pas
## dans une sauvegarde.
var nombre_dans_l_unite: int = 1

## La FATIGUE accumulée (voir `Fatigue`) : elle monte avec les heures marchées et redescend au repos. C'est une
## VALEUR FINE, jamais arrondie par le calcul — un pas de donjon vaut 0,17 point, et c'est leur SOMME qui compte
## (trente pas = une heure = 5). Seul l'affichage arrondit ; les malus sont des états actifs posés par `Fatigue.rafraichir()`.
@export var fatigue: float = 0.0


##--- Fonctions ---##

func _maj_slot(slot: GameConstants.SlotType, item: FicheItem) -> void:
	equipement[slot] = item
	notify_property_list_changed() # Rafraîchit le dictionnaire dans l'inspecteur.

## Nom de l'export correspondant à chaque emplacement. L'équipement existe sous deux formes qui doivent rester
## d'accord : le dictionnaire `equipement` (utilisé par tout le jeu) et les exports `slot_xxx` (sérialisés dans les
## sauvegardes).
const CHAMPS_SLOTS: Dictionary = {
	GameConstants.SlotType.MAIN_D: "slot_main_d",
	GameConstants.SlotType.MAIN_G: "slot_main_g",
	GameConstants.SlotType.TORSE: "slot_torse",
	GameConstants.SlotType.TETE: "slot_tete",
	GameConstants.SlotType.EPAULES: "slot_epaules",
	GameConstants.SlotType.BRAS: "slot_bras",
	GameConstants.SlotType.MAINS: "slot_mains",
	GameConstants.SlotType.TAILLE: "slot_taille",
	GameConstants.SlotType.JAMBES: "slot_jambes",
	GameConstants.SlotType.PIEDS: "slot_pieds",
	GameConstants.SlotType.ANNEAU_G: "slot_anneau_g",
	GameConstants.SlotType.ANNEAU_D: "slot_anneau_d",
	GameConstants.SlotType.AMULETTE: "slot_amulette"
}

## Écrit un emplacement dans les DEUX représentations à la fois. Passer par set() déclenche le setter de l'export,
## qui remet `equipement` à jour : sans ça une sauvegarde rechargée ressuscite l'ancien contenu de l'emplacement
## (l'export est relu après le dictionnaire et réécrit dedans), ce qui duplique l'objet.
func _definir_slot(slot: GameConstants.SlotType, item: FicheItem) -> void:
	# L'ÉTAT QUE L'OBJET DONNE À QUI LE PORTE s'en va et vient avec lui (voir FicheItem.statut_porte). C'est ICI
	# qu'il se pose et se retire, parce que c'est le SEUL endroit qui écrit un emplacement.
	_retirer_etat_porte(slot)
	var champ: String = CHAMPS_SLOTS.get(slot, "")
	if champ.is_empty():
		equipement[slot] = item
	else:
		set(champ, item)
	_appliquer_etat_porte(item)
	# Un objet qui porte un bonus de Constitution ou de PV_MAX déplace le plafond des PV en entrant comme
	# en sortant : s'il baisse, les PV actuels sont ramenés dessous (voir borner_les_pv_actuels).
	borner_les_pv_actuels()


## Pose sur le porteur l'état que l'objet donne (voir FicheItem.statut_porte). L'état est PERMANENT : il ne se
## décompte pas, il tient tant que l'objet est porté — le retrait se fait au déséquipement (voir `_definir_slot`).
## La FORCE vient de l'objet quand il en annonce une, comme pour une arme qui inflige un état (voir
## Combat.effet_de_l_etat_de_l_arme) ; sans force écrite, c'est celle du catalogue qui s'applique.
func _appliquer_etat_porte(item: FicheItem) -> void:
	if item == null or item.statut_porte.is_empty():
		return
	var force_ecrite := item.statut_porte_valeur.strip_edges()
	var source: EffetCapacite = null
	if not force_ecrite.is_empty():
		source = EffetCapacite.new()
		source.declencher_chaque_tour = true
		source.formule = force_ecrite
		source.type_degats = item.effet_type
	appliquer_statut(item.statut_porte, 0, item.get_nom_affiche(), source, true)


## Retire l'état que l'objet PRÉSENT sur cet emplacement donnait. Il est lu AVANT d'être remplacé :
## c'est le seul instant où l'on sait encore ce qu'il faut enlever.
func _retirer_etat_porte(slot: GameConstants.SlotType) -> void:
	var ancien: FicheItem = equipement.get(slot)
	if ancien != null and not ancien.statut_porte.is_empty():
		retirer_statut(ancien.statut_porte)

## Désolidarise le matériel possédé : chaque objet porté ou rangé devient un exemplaire propre à ce personnage.
## À appeler après avoir chargé une fiche (guilde de départ, sauvegarde, monstre instancié) : sans ça, deux
## porteurs du même modèle .tres partagent la même Resource.
##
## C'est aussi là que les charges se tirent (voir FicheItem.rouler_les_charges) : le MODÈLE porte la déclaration
## (« 3d10 »), l'EXEMPLAIRE porte ce qu'il a tiré. Un exemplaire qui vit déjà garde le sien.
func rendre_objets_uniques() -> void:
	for slot in equipement.keys():
		var item: FicheItem = equipement.get(slot)
		if item != null:
			_definir_slot(slot, _exemplaire_de(item))

	for i in range(inventaire.size()):
		if inventaire[i] != null:
			inventaire[i] = _exemplaire_de(inventaire[i])


## La copie possédée d'un objet. Le tirage des charges appartient à la NAISSANCE de l'exemplaire et vit dans
## `FicheItem.creer_copie` : un objet acheté, fabriqué ou ramassé arrive prêt à servir.
func _exemplaire_de(item: FicheItem) -> FicheItem:
	return item.creer_copie()

func _init() -> void:
	# Assure que le dictionnaire est prêt dès la création de la ressource
	synchroniser_equipement()

## Appelle cette fonction au chargement ou dans _init() pour lier les exports au dictionnaire
func synchroniser_equipement() -> void:
	equipement = {
		GameConstants.SlotType.MAIN_D: slot_main_d,
		GameConstants.SlotType.MAIN_G: slot_main_g,
		GameConstants.SlotType.TORSE: slot_torse,
		GameConstants.SlotType.TETE: slot_tete,
		GameConstants.SlotType.EPAULES: slot_epaules,
		GameConstants.SlotType.BRAS: slot_bras,
		GameConstants.SlotType.MAINS: slot_mains,
		GameConstants.SlotType.TAILLE: slot_taille,
		GameConstants.SlotType.JAMBES: slot_jambes,
		GameConstants.SlotType.PIEDS: slot_pieds,
		GameConstants.SlotType.ANNEAU_G: slot_anneau_g,
		GameConstants.SlotType.ANNEAU_D: slot_anneau_d,
		GameConstants.SlotType.AMULETTE: slot_amulette
	}

func subir_degats(montant: int) -> void:
	var avant := pv_actuels
	pv_actuels = max(0, pv_actuels - montant)
	tomber_si_mort(avant)

## Rend des PV, sans jamais dépasser le maximum. Renvoie ce qui a été réellement rendu (0 si la fiche était déjà
## au complet). Nommé « rendre_pv » et non « soigner » : se_reposer() a déjà un paramètre de ce nom.
##
## Le PLAFOND n'est pas un plancher : au-dessus du maximum — pendant un emprunt de PV temporaires — un soin ne rend
## RIEN, et le `maxi(0, …)` évite qu'un soin RETIRE des PV.
func rendre_pv(montant: int) -> int:
	var avant := pv_actuels
	var rendu: int = maxi(0, mini(get_pv_max_totale(), pv_actuels + maxi(0, montant)) - pv_actuels)
	pv_actuels += rendu
	revenir_si_releve(avant)
	return rendu


## ==============================================================================
## LES PV TEMPORAIRES (l'emprunt — voir FicheCapacite / EffectTarget.PV_TEMPORAIRES)
## ==============================================================================
##
## Les PV temporaires se CRÉDITENT aux PV courants — qui peuvent donc DÉPASSER le maximum — et le même montant
## est REPRIS quand leur temps est écoulé. Ce sont des points EMPRUNTÉS :
##   • ils sont les DERNIERS de la réserve, donc les PREMIERS que les dégâts retirent ;
##   • l'échéance reprend le montant de l'EMPRUNT, pas ce qu'il en reste ;
##   • c'est ce qui peut TUER : à 12 PV avec un emprunt de 15 en cours, l'échéance ramène la fiche à 0.

## Le total des emprunts en cours : ce qu'il faudra rendre, et ce que l'écran affiche.
func get_pv_temporaires() -> int:
	var total := 0
	for emprunt in pv_temporaires:
		total += maxi(0, int(emprunt.get("valeur", 0)))
	return total


## Crédite des PV temporaires : les PV COURANTS montent — au-delà du maximum, c'est voulu — et l'emprunt est inscrit
## avec son échéance. Rend la phrase du journal ("" si le montant est nul).
##
## `tours` : la durée en TOURS DE COMBAT (décomptée par traiter_debut_tour). 0 ou moins = PERMANENT : un emprunt
## sans échéance n'est jamais repris. C'est à la DONNÉE de donner une durée.
func ajouter_pv_temporaires(montant: int, nom_source: String = "", tours: int = 0) -> String:
	var gain := maxi(0, montant)
	if gain <= 0:
		return ""
	pv_actuels += gain
	pv_temporaires.append({
		"nom": nom_source,
		"valeur": gain,
		"tours": tours if tours > 0 else PERMANENT,
	})
	var duree := "" if tours <= 0 else Traduction.texte("ENTITE_PV_TEMPORAIRES_TEXT_TOUR") % [
		tours, "" if tours == 1 else Traduction.texte("COMMON_PLURIEL_TEXT")
	]
	return Traduction.texte("ENTITE_PV_TEMPORAIRES_TEXT_GAGNE_PV") % [nom, gain, duree]


## L'ÉCHÉANCE DES EMPRUNTS. `seulement_echus` = le décompte d'un tour de combat : chaque emprunt perd un tour et
## ceux qui arrivent à zéro sont REPRIS. Faux = on rembourse TOUT (le repos). Rend les phrases du journal, mort
## comprise. C'est le SEUL endroit qui reprend des PV par le temps : tout ce qui efface un emprunt passe par ici.
func rembourser_les_pv_temporaires(seulement_echus: bool) -> Array[String]:
	var logs: Array[String] = []
	for i in range(pv_temporaires.size() - 1, -1, -1):
		var emprunt: Dictionary = pv_temporaires[i]
		var restant := int(emprunt.get("tours", PERMANENT))
		if seulement_echus:
			if restant == PERMANENT:
				continue
			restant -= 1
			emprunt["tours"] = restant
			if restant > 0:
				continue
		pv_temporaires.remove_at(i)
		var rendu := maxi(0, int(emprunt.get("valeur", 0)))
		if rendu <= 0:
			continue
		var avant := pv_actuels
		pv_actuels = maxi(0, pv_actuels - rendu)
		var source := str(emprunt.get("nom", ""))
		logs.append(Traduction.texte("ENTITE_REMBOURSER_LES_PV_TEMPORAIRES_TEXT_REND_PV") % [
			nom, rendu, "" if source.is_empty() else " (%s)" % source
		])
		if avant > 0 and pv_actuels <= 0:
			# LA MORT PAR L'ÉCHÉANCE : les points n'étaient que prêtés.
			logs.append(Traduction.texte("ENTITE_REMBOURSER_LES_PV_TEMPORAIRES_TEXT_AVANT") % nom)
			tomber_si_mort(avant)
	return logs

func est_vivant() -> bool:
	return pv_actuels > 0


## Une caractéristique qui tombe à ZÉRO TUE. Comme la mort par les PV, elle passe par `tomber_si_mort` — le SEUL
## endroit où la mort s'inscrit dans la fiche.
##
## `avant` est le portrait pris JUSTE AVANT la perte (voir `_portrait_des_caracteristiques`) : c'est lui qui
## distingue une CHUTE d'une valeur qui était DÉJÀ à zéro. Rend la phrase à journaliser, ou "" quand tout va bien.
##
## La question se pose sur les CARACTÉRISTIQUES DU SYSTÈME de la partie (`get_stats_du_systeme`), et jamais sur une
## valeur DÉRIVÉE (la CA, l'Attaque), qui peut légitimement tomber à zéro. Cette vérification n'a rien à faire dans
## `get_stat_totale` : un lecteur ne doit pas tuer.
func verifier_mort_par_les_caracteristiques(avant: Dictionary) -> String:
	if not est_vivant():
		return ""
	for cle in GameConstants.get_stats_du_systeme(GameState.get_systeme_de_regles()):
		if get_stat_totale(cle) > 0:
			continue
		if avant.has(cle) and not bool(avant[cle]):
			continue
		var pv_avant := pv_actuels
		pv_actuels = 0
		tomber_si_mort(pv_avant)
		# ET SI ELLE NE MEURT PAS, ON NE L'ANNONCE PAS : l'Intrigue peut retenir une fiche au bord de la tombe
		# (voir tomber_si_mort et GameConstants.States.PLOT), et `tomber_si_mort` est le juge qu'on interroge ici.
		# On CONTINUE la boucle : les autres caractéristiques ont le droit d'être jugées elles aussi.
		if est_vivant():
			continue
		return Traduction.texte("ENTITE_MORT_PAR_LES_CARACTERISTIQUES_TEXT") % [nom, GameConstants.get_nom_caracteristique(cle)]
	return ""


## Le portrait des caractéristiques du SYSTÈME de la partie, « positive ou non » : le témoin qu'on
## donne à `verifier_mort_par_les_caracteristiques` pour savoir ce qui vient de tomber.
func _portrait_des_caracteristiques() -> Dictionary:
	var portrait := {}
	for cle in GameConstants.get_stats_du_systeme(GameState.get_systeme_de_regles()):
		portrait[cle] = get_stat_totale(cle) > 0
	return portrait


## Pose les états d'entrée en combat (voir `statuts_au_depart`), le masque d'états du classeur dont l'Intrigue des
## deux premières formes du Profound Darkness. Appelée par les écrans de combat à l'ouverture, sur les deux camps.
## On passe par `appliquer_statut` : les immunités, la durée et l'affichage suivent la règle de tout le monde, et un
## état déjà porté n'est pas posé deux fois. Un identifiant vide est ignoré.
func appliquer_les_statuts_au_depart() -> void:
	for id in statuts_au_depart:
		var propre := id.strip_edges()
		if propre.is_empty() or a_le_statut(propre):
			continue
		appliquer_statut(propre)


## TOMBER : la fiche vient de passer de vivante à 0 PV. C'est le SEUL endroit où la mort s'inscrit dans la fiche —
## les deux chemins qui baissent les PV (les dégâts, l'échéance d'un emprunt) passent par ici.
##
## Les états du corps s'effacent, puis la mort se NOMME : l'état « Mort » (voir Statuts) est posé, ce qui la rend
## visible et donne tout son sens au `statut_soigne = "dead"` des réveils (voir LancementsDeCamp.lancer).
##
## `est_vivant()` (PV > 0) reste la seule vérité du jeu : l'état « Mort » la NOMME, il ne la remplace pas. Les
## RENFORTS (un effet à durée, la colonne « M-<stat> » du classeur) ne sont PAS des états et gardent leur échéance.
func tomber_si_mort(avant: int) -> void:
	if avant <= 0 or pv_actuels > 0:
		return
	# L'INTRIGUE (le `STATE_PLOT` du classeur) : la fiche ne meurt pas — elle encaisse et reste à 1 PV. ICI, ET
	# NULLE PART AILLEURS, parce que c'est le SEUL endroit où la mort s'inscrit : coups, mort subite
	# (`Effect.EXECUTION` appelle `subir_degats(pv_actuels)`), caractéristique tombée à zéro et échéance d'un
	# emprunt y passent tous. La famille se lit sur l'état, par son énuméré (`States.PLOT`) et non par
	# l'identifiant du catalogue : renommer le `.tres` ne casserait rien.
	if a_une_famille_de_statut(GameConstants.States.PLOT):
		pv_actuels = 1
		return
	# 1. LE CORPS NE PORTE QUE SA MORT : les boosts et malus temporaires s'en vont avec elle, et les états
	#    s'effacent AVANT que la mort ne pose le sien — l'ordre compte. Rien ne se perd pour autant : les paliers
	#    de fatigue sont recalculés au chargement (voir GameState), un état porté par une CAPACITÉ PASSIVE est
	#    reposé à chaque début de tour (voir traiter_debut_tour), et les états de naissance des héros sont vides
	#    (`statuts_au_depart`).
	etats_actifs.clear()
	# 2. La mort se NOMME : « Mort » (Statuts), permanente — un héros tombé le reste.
	appliquer_statut("dead")
	# 3. LE CORPS PASSE EN DERNIÈRE LIGNE : la position dans l'équipe décide de qui attire les coups
	# (Combat.choisir_cible_equipe_ponderee pèse les vivants sur leur INDEX, voir
	# GameState.mettre_les_morts_en_dernier). Un MONSTRE n'appartient à aucune équipe : `get_equipe_de` rend null,
	# et il ne se passe rien — c'est le cas le plus fréquent, puisque chaque créature tuée passe par ici.
	GameState.mettre_les_morts_en_dernier(GameState.get_equipe_de(self))
	# 4. LA QUÊTE QUI ATTENDAIT CETTE CRÉATURE LE SAIT (voir `Quetes.signaler`, et `modele_source` pour l'identité
	# de l'espèce). UN HÉROS N'EST PAS UNE CRÉATURE : il appartient à une équipe, et « tuer cinq gobelins » ne doit
	# pas compter la mort des siens.
	if GameState.get_equipe_de(self) == null:
		Quetes.signaler(int(GameConstants.TypeObjectif.TUER), modele_source)
	# 5. LE SON DE LA MORT : le `son_mort` propre à la fiche s'il en déclare un, sinon le son GÉNÉRIQUE de la
	#    configuration du jeu — celui des monstres ou celui des personnages (voir `FicheEntite.est_un_monstre`).
	#    Ici, comme la mort elle-même : coups, mort subite, piège et échéance d'un emprunt y passent tous. Sans
	#    donnée, rien n'est joué.
	var son_de_la_mort: AudioStream = son_mort
	if son_de_la_mort == null:
		var configuration := ConfigurationPartie.get_active()
		son_de_la_mort = configuration.son_mort_monstre if est_un_monstre() else configuration.son_mort_personnage
	Son.jouer_son(son_de_la_mort)


## REVENIR : le MIROIR de tomber_si_mort. La fiche vient de repasser au-dessus de zéro : les états que le catalogue
## RÉSERVE AUX MORTS s'effacent, sinon elle en porterait qui contredisent ses PV — morte, et debout. C'est la même
## règle que `est_vivant()`, vue de l'autre côté : PV > 0 ⇒ aucun état réservé aux morts. Un réveil (MoonDew,
## SolDew : voir LancementsDeCamp), un soin ordinaire qui relève un corps et le temple passent tous par ici.
##
## Elle les prend au catalogue, et tous (« Mort », « Cendres », « Détruit » — voir `Statuts.get_reserves_aux_morts`),
## au lieu du seul « dead » écrit en dur.
func revenir_si_releve(avant: int) -> void:
	if avant > 0 or pv_actuels <= 0:
		return
	for statut in Statuts.get_reserves_aux_morts():
		retirer_statut(statut.id)

# --- LOGIQUE D'ÉQUIPEMENT ---
## Tente d'équiper un objet. Retourne un dictionnaire { "succes": bool, "message": String }.
##
## `slot` range l'objet à l'emplacement DEMANDÉ (un écran qui montre une ligne par emplacement). Laissé à AUCUN,
## le défaut, la fiche choisit elle-même (voir `_emplacement_pour`) : c'est le cas d'un « Équiper » cliqué sur un
## objet du sac. Une arme à une main se porte des deux mains (voir FicheItem.peut_aller_dans) : sans emplacement
## demandé, la deuxième arme prend la main LIBRE au lieu de remplacer la première.
func equiper_item(item: FicheItem, slot: GameConstants.SlotType = GameConstants.SlotType.AUCUN) -> Dictionary:
	if item == null:
		return { "succes": false, "message": Traduction.texte("ENTITE_EQUIPER_ITEM_TEXT_OBJET_INVALIDE") }
		
	if item.emplacement == GameConstants.SlotType.AUCUN:
		return { "succes": false, "message": Traduction.texte("ENTITE_EQUIPER_ITEM_TEXT_AUCUN") }
		
	# 1. LES RESTRICTIONS, PAR LA SEULE RÈGLE QUI EXISTE : `raison_de_ne_pas_porter` regarde le groupe de classes,
	# la liste de classes, la race, l'alignement ET les prérequis de caractéristiques — c'est aussi elle qu'un
	# écran interroge pour dire ce qu'un personnage peut porter, et elle qui parle au joueur.
	var raison_du_refus: String = item.raison_de_ne_pas_porter(self)
	if not raison_du_refus.is_empty():
		return { "succes": false, "message": raison_du_refus }

	# L'EMPLACEMENT VISÉ : celui qu'on demande, ou celui que la fiche choisit. Une arme à deux mains n'a pas de main
	# à elle : « DEUX_MAINS » dit qu'elle occupe les deux, et la fiche la range dans la droite.
	var cible: GameConstants.SlotType = slot
	if item.emplacement == GameConstants.SlotType.DEUX_MAINS:
		cible = GameConstants.SlotType.MAIN_D
	elif cible == GameConstants.SlotType.AUCUN:
		cible = _emplacement_pour(item)

	if not item.peut_aller_dans(cible):
		return { "succes": false, "message": Traduction.texte("ENTITE_EQUIPER_ITEM_TEXT_PORTE_LA") % item.get_nom_affiche() }

	# 2. Gestion spéciale des armes à DEUX MAINS : elles prennent les deux mains.
	# La DROITE d'abord : si elle est maudite, on refuse AVANT d'avoir vidé la gauche.
	if item.emplacement == GameConstants.SlotType.DEUX_MAINS:
		var res_droite_2m := desequiper_slot(GameConstants.SlotType.MAIN_D)
		if not res_droite_2m.succes:
			return res_droite_2m # Bloqué par un objet maudit !
			
		var res_gauche := desequiper_slot(GameConstants.SlotType.MAIN_G)
		if not res_gauche.succes:
			return res_gauche # Bloqué par un objet maudit !
			
		_definir_slot(GameConstants.SlotType.MAIN_D, item)
		inventaire.erase(item)
		rafraichir_charge()
		return { "succes": true, "message": item.get_nom_affiche() + Traduction.texte("ENTITE_EQUIPER_ITEM_TEXT_DEUX_MAINS") }
		
	# 3. Une arme à deux mains occupe les DEUX prises : si l'on vise la gauche et que la droite en
	# tient une, elle est reposée d'abord. C'est ce qui permet de poser une deuxième arme à une main
	# sur une fiche qui tenait une arme à deux mains.
	if cible == GameConstants.SlotType.MAIN_G:
		var arme_droite: FicheItem = equipement.get(GameConstants.SlotType.MAIN_D)
		if arme_droite != null and arme_droite.emplacement == GameConstants.SlotType.DEUX_MAINS \
				and arme_droite != item:
			var res_2mains := desequiper_slot(GameConstants.SlotType.MAIN_D)
			if not res_2mains.succes:
				return res_2mains
				
	# 4. Équipement standard : on retire d'abord l'objet déjà présent sur ce slot
	var res_desequip := desequiper_slot(cible)
	if not res_desequip.succes:
		return res_desequip # Bloqué par un objet maudit !
		
	_definir_slot(cible, item)
	inventaire.erase(item)
	rafraichir_charge()
	return { "succes": true, "message": item.get_nom_affiche() + Traduction.texte("ENTITE_EQUIPER_ITEM_TEXT_EQUIPE") }


## Où va cet objet quand l'écran ne le dit pas : le « Équiper » du sac, la création d'un personnage, un import. Un
## objet a son emplacement ; une ARME À UNE MAIN prend la main LIBRE — la droite d'abord, puis la gauche — pour
## qu'une deuxième arme s'AJOUTE au lieu de remplacer la première (voir FicheItem.peut_aller_dans). Les deux prises
## occupées, elle reprend la droite et remplace.
func _emplacement_pour(item: FicheItem) -> GameConstants.SlotType:
	# UN ANNEAU PREND LE DOIGT LIBRE (le droit d'abord) : un deuxième anneau s'AJOUTE au lieu de remplacer le
	# premier. Les deux emplacements sont interchangeables (voir FicheItem.peut_aller_dans) : un anneau du
	# catalogue (ANNEAU_D) et un anneau du classeur (ANNEAU_G) se valent.
	if item.emplacement == GameConstants.SlotType.ANNEAU_G \
			or item.emplacement == GameConstants.SlotType.ANNEAU_D:
		if equipement.get(GameConstants.SlotType.ANNEAU_D) == null:
			return GameConstants.SlotType.ANNEAU_D
		if equipement.get(GameConstants.SlotType.ANNEAU_G) == null:
			return GameConstants.SlotType.ANNEAU_G
		return GameConstants.SlotType.ANNEAU_D # les deux doigts pris : le deuxième remplace, comme avant
	# UN BOUCLIER PREND LA MAIN LIBRE, comme une arme à une main : SA MAIN DÉCLARÉE D'ABORD (la gauche), puis
	# l'autre, pour qu'il s'AJOUTE au premier au lieu de le remplacer. Les deux prises occupées, il reprend la
	# gauche et remplace (voir FicheItem.peut_aller_dans, qui autorise ce geste).
	if item.emplacement == GameConstants.SlotType.MAIN_G and item.type == GameConstants.TypeItem.BOUCLIER:
		if equipement.get(GameConstants.SlotType.MAIN_G) == null:
			return GameConstants.SlotType.MAIN_G
		if equipement.get(GameConstants.SlotType.MAIN_D) == null:
			return GameConstants.SlotType.MAIN_D
		return GameConstants.SlotType.MAIN_G
	if item.emplacement != GameConstants.SlotType.MAIN_D or not item.est_une_arme():
		return item.emplacement
	if equipement.get(GameConstants.SlotType.MAIN_D) == null:
		return GameConstants.SlotType.MAIN_D
	if equipement.get(GameConstants.SlotType.MAIN_G) == null:
		return GameConstants.SlotType.MAIN_G
	return GameConstants.SlotType.MAIN_D


## Tente de déséquiper un emplacement (bloque si l'objet est maudit, sauf si force_retrait = true)
func desequiper_slot(slot: GameConstants.SlotType, force_retrait: bool = false) -> Dictionary:
	if not equipement.has(slot) or equipement[slot] == null:
		return { "succes": true, "message": "" }
		
	var item_actuel: FicheItem = equipement[slot]
	
	# Vérification de malédiction (style Wizardry !)
	if item_actuel.est_maudit and not force_retrait:
		return { "succes": false, "message": Traduction.texte("ENTITE_DESEQUIPER_SLOT_TEXT_IMPOSSIBLE") + item_actuel.get_nom_affiche() + Traduction.texte("ENTITE_DESEQUIPER_SLOT_TEXT_MAUDIT") }
		
	if not inventaire.has(item_actuel): # Évite de dupliquer l'objet s'il traîne déjà dans le sac
		inventaire.append(item_actuel)
	_definir_slot(slot, null)
	rafraichir_charge()
	return { "succes": true, "message": item_actuel.get_nom_affiche() + Traduction.texte("ENTITE_DESEQUIPER_SLOT_TEXT_RETIRE") }


## Reçoit un objet : le SEUL chemin par lequel une fiche prend un objet en main sans passer par le commerce ni par
## l'équipement (ce dont un événement de voyage a besoin, « Guerrier1 trouve : Shortsword »). La charge suit,
## comme partout ; c'est le pendant de `donner_item`, qui le fait d'une fiche à l'autre.
##
## Rend faux quand il n'y a rien à recevoir, jamais d'erreur : un événement de route ne doit pas s'interrompre.
func recevoir_item(item: FicheItem) -> bool:
	if item == null:
		return false
	inventaire.append(item)
	rafraichir_charge()
	return true


## Retire un objet du sac : le pendant de `recevoir_item`, pour ce qui PART (voir Voyage.tirer_objet_a_perdre).
## La charge suit. Rend faux quand l'objet n'était pas dans ce sac, jamais d'erreur.
func retirer_item(item: FicheItem) -> bool:
	if item == null or not inventaire.has(item):
		return false
	inventaire.erase(item)
	rafraichir_charge()
	return true


## L'objet est-il porté ? `equipement` est le magasin — les `slot_*` n'en sont que le miroir pour l'inspecteur
## (voir `_maj_slot`). C'est ce que demande la règle d'une mésaventure de voyage : « un objet non équipé ».
func est_equipe(item: FicheItem) -> bool:
	return item != null and equipement.values().has(item)


func donner_item(item: FicheItem, destinataire: FicheEntite) -> Dictionary:
	if item == null:
		return { "succes": false, "message": Traduction.texte("ENTITE_EQUIPER_ITEM_TEXT_OBJET_INVALIDE") }
	if destinataire == null:
		return { "succes": false, "message": Traduction.texte("ENTITE_ITEM_TEXT_DESTINATAIRE_INVALID") }
	if destinataire == self:
		return { "succes": false, "message": Traduction.texte("ENTITE_ITEM_TEXT_IMPOSSIBLE_DONNER") }
	if not inventaire.has(item):
		return { "succes": false, "message": Traduction.texte("ENTITE_ITEM_TEXT_SAC") % [nom, item.get_nom_affiche()] }

	inventaire.erase(item)
	destinataire.inventaire.append(item)
	# Les deux fiches ont changé de charge : celle qui donne s'allège, celle qui reçoit s'alourdit.
	rafraichir_charge()
	destinataire.rafraichir_charge()
	return { "succes": true, "message": Traduction.texte("ENTITE_ITEM_TEXT_DONNE") % [nom, item.get_nom_affiche(), destinataire.nom] }


## La base d'attaque de la CLASSE : la table (ou la maîtrise) telle qu'elle est ÉCRITE, sans ce que l'équipement et
## les états y ajoutent. C'est la part commune à TOUTES les attaques du personnage, arme comme sorts (voir
## FicheCapacite.get_attaque_de_sort) : un « +1 » d'épée n'aide donc pas un rayon ardent.
##
##   • en d20, c'est le champ `bonus_attaque` (la table de la classe, ou l'attaque d'un monstre) ;
##   • en d100, c'est la Force plus son bonus d'attaque — l'attaque EST la Force dans ce système.
func get_base_d_attaque() -> int:
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.D100:
		return get_stat_totale("attaque")
	return bonus_attaque + get_terme_edition("attaque")


## La caractéristique d'incantation de cette créature — celle de sa FICHE d'abord (le spécifique : un monstre la
## porte là, sans quoi deux lanceurs de sorts ne pourraient pas différer), celle de sa CLASSE ensuite (le général).
## C'est le dernier recours de tout calcul magique, le jet d'attaque d'un sort comme son DD.
##
## La fiche ne parle que si elle NOMME (`NONE`, le défaut, laisse la classe décider), et le SPÉCIFIQUE d'un EFFET
## l'emporte sur les deux (voir EffetCapacite.stat_dd : l'effet, puis cette fiche, puis la classe).
func get_caracteristique_incantation() -> GameConstants.Abilities:
	if caracteristique_incantation != GameConstants.Abilities.NONE:
		return caracteristique_incantation
	var def_classe := get_definition_classe()
	if def_classe != null and def_classe.caracteristique_incantation != GameConstants.Abilities.NONE:
		return def_classe.caracteristique_incantation
	# ET SA SOUS-CLASSE EN DERNIER : c'est ce qui donne une caractéristique d'incantation à une classe qui n'en a
	# aucune — un GUERRIER dont la voie ouvre la magie lance alors ses sorts sur ce que la voie déclare
	# (`DefinitionSousClasse.caracteristique_incantation`).
	var def_sous_classe := get_definition_sous_classe()
	if def_sous_classe != null:
		return def_sous_classe.caracteristique_incantation
	return GameConstants.Abilities.NONE


## La CROISSANCE DU DD de cette créature (voir DefinitionClasse.scaling_dd) : celle de sa FICHE d'abord — un monstre
## n'a pas de classe à lui —, celle de sa CLASSE ensuite, la formule VIDE quand ni l'une ni l'autre n'en déclare
## (elle vaut 0). L'effet qui déclare la sienne l'emporte sur les deux (voir EffetCapacite.scaling_dd).
func get_scaling_dd() -> String:
	if not scaling_dd.strip_edges().is_empty():
		return scaling_dd
	var def_classe := get_definition_classe()
	if def_classe != null and not def_classe.scaling_dd.strip_edges().is_empty():
		return def_classe.scaling_dd
	# ET SA SOUS-CLASSE EN DERNIER, comme la caractéristique d'incantation : c'est la voie qui dit comment le DD
	# grandit quand la classe ne le dit pas.
	var def_sous_classe := get_definition_sous_classe()
	return def_sous_classe.scaling_dd if def_sous_classe != null else ""


## L'ATTAQUE MAGIQUE de ce personnage — le jet d'attaque de ses sorts, et la ligne que sa fiche affiche en tête de
## sa liste de sorts : la base de la classe (sa table, ou sa maîtrise) + le modificateur de sa caractéristique
## d'incantation + ce qui ne vaut que pour la magie.
##
##  • `get_base_d_attaque()` est la BASE, la part commune à toutes ses attaques : un sort « touche comme une
##    attaque » sans emprunter le « +1 » d'une épée ;
##  • `ability` est la caractéristique DÉCLARÉE par la capacité qui lance — le spécifique ; `NONE`, le cas normal,
##    prend celle de la CLASSE ;
##  • `get_stat_totale("attaque_sort")` : ce qui ne vaut que pour la magie — la baguette d'un objet
##    (`FicheItem.spell_attack_bonus`), un état, le malus d'ACTION de la fatigue comme ailleurs.
##
## Un bonus d'ARME n'entre pas ici (voir GameConstants.EffectTarget.ATTAQUE_SORT).
func get_attaque_magique(ability: GameConstants.Abilities = GameConstants.Abilities.NONE) -> int:
	var caracteristique := ability
	if caracteristique == GameConstants.Abilities.NONE:
		caracteristique = get_caracteristique_incantation()
	var total := get_base_d_attaque()
	total += get_modificateur(nom_stat_pour_ability(caracteristique))
	total += get_stat_totale("attaque_sort")
	return total


## Le DD DE BASE de ce personnage — la difficulté qu'il impose à ses cibles, SANS le niveau de la capacité qui la
## lance : la base du catalogue + le modificateur de sa caractéristique d'incantation + les bonus de son DD + la
## croissance de sa classe.
##
## La formule COMPLÈTE vit dans `EffetCapacite.get_dd`, qui appelle celle-ci : elle en est le cas sans capacité, et
## la seule chose que l'autre y ajoute est le niveau d'emplacement. `caracteristique` et `echelle` sont les valeurs
## DÉJÀ RÉSOLUES par l'appelant ; `NONE` et la formule VIDE prennent celles de la CLASSE.
func get_dd_de_base(
	caracteristique: GameConstants.Abilities = GameConstants.Abilities.NONE,
	echelle: String = ""
) -> int:
	var stat := caracteristique
	if stat == GameConstants.Abilities.NONE:
		stat = get_caracteristique_incantation()
	var croissance := echelle
	if croissance.strip_edges().is_empty():
		croissance = get_scaling_dd()
	var dd := GameConstants.DD_BASE
	dd += get_modificateur(nom_stat_pour_ability(stat))
	dd += get_stat_totale("dd")
	# LA CROISSANCE SUIT LE NIVEAU DE LANCEUR, BONUS COMPRIS : c'est `niveau_de_lanceur()` qui est lu, et non le
	# champ `level`. C'est une FORMULE, lue ici et nulle part ailleurs : `Formules.valeur` rend 0 pour une formule
	# vide, donc le défaut « aucune croissance » ne demande aucun cas particulier.
	dd += Formules.valeur(croissance, niveau_de_lanceur(), false)
	return dd


## Le niveau de lanceur — le SEUL nombre que tout ce qui « scale » doit lire : le niveau du personnage, plus ce
## qu'un don, un objet ou un état y ajoute (`EffectTarget.NIVEAU_DE_LANCEUR`, le « caster level bonus »). Les
## formules qui scalent (`valeur_d_un_effet`, `formule_effective`), le DD (`get_dd_de_base`) et le niveau qu'un état
## posé emporte nomment ce getter, et jamais le champ.
##
## Le champ `level` n'est PAS remplacé : il reste le NIVEAU DU PERSONNAGE, et tout ce qui compte des niveaux de
## personnage — expérience, montée, PV, sorts préparables — continue de le lire. Un bonus NÉGATIF est accepté,
## mais jamais sous 0.
func niveau_de_lanceur() -> int:
	return maxi(0, level + get_stat_totale("niveau_de_lanceur"))


## La PUISSANCE D'UN SORT, EN PALIERS D'EMPLACEMENT — la porte du « slot scaling bonus » (5e).
##
## `slots_en_plus` est le nombre de NIVEAUX D'EMPLACEMENT au-dessus du minimum du sort, calculé par l'appelant
## (`ActionsDeCombat`) ; ce getter y ajoute ce que le porteur a en `EffectTarget.BONUS_DE_SCALING`, et c'est ce que
## lit `EffetCapacite.slot_scaling`.
##
## Il ne change PAS l'EMPLACEMENT PAYÉ : `niveau_d_emplacement_depense(capacite, slots_en_plus)` reçoit le nombre
## BRUT, donc la marque que l'état emporte et le seuil automatique de la levée du 5e ne bougent pas.
func slots_de_scaling(slots_en_plus: int) -> int:
	return maxi(0, slots_en_plus + get_stat_totale("bonus_de_scaling"))


## Tout ce que ce personnage ajoute au dé de sa levée d'états — le « dispel check » : celui de ses dons, de ses
## objets et de ses états (get_stat_totale, partie commune), plus SON MODIFICATEUR D'INCANTATION pour l'édition 5
## SEULEMENT.
##
## La caractéristique n'entre que dans la 5e : la 3e oppose deux NIVEAUX de lanceur (le « caster level check » du
## 3.5), quand la 5e demande un « ability check using your spellcasting ability ». D'où le PARAMÈTRE : la
## composition reste ici, pour le combat et le camp. Ni la maîtrise, ni la base d'attaque, ni le bonus de DD n'y
## entrent (voir `get_attaque_magique`). Méthode `AUCUNE` : la valeur rendue n'a aucun usage.
func bonus_de_levee(methode: GameConstants.MethodeDispel = GameConstants.MethodeDispel.AUCUNE) -> int:
	var total := get_stat_totale("jet_de_levee")
	if methode != GameConstants.MethodeDispel.EMPLACEMENT:
		return total
	var nom_stat := nom_stat_pour_ability(get_caracteristique_incantation())
	if nom_stat.is_empty():
		return total
	return total + get_modificateur(nom_stat)


## Statistiques touchées par l'équipement : [clé de libellé, stat pour get_stat_totale(), champ de
## FicheItem]. La CLÉ est traduite par _libelle_equipement() — « CA » en d20, « Déf » en d100.
const EQUIPEMENT_STATS: Array = [
	["defense", "classe_armure", "bonus_classe_armure"],
	["attaque", "attaque", "bonus_attaque"],
	["COMMON_ATT_SORTS_TEXT", "attaque_sort", "spell_attack_bonus"],
	["COMMON_MAG_TEXT", "magie", "bonus_magie"],
	["COMMON_MDF_TEXT", "mdf", "bonus_mdf"],
	["EQUIPEMENT_STAT_FOR_TEXT", "force", "bonus_force"],
	["EQUIPEMENT_STAT_DEX_TEXT", "dexterite", "bonus_dexterite"],
	["EQUIPEMENT_STAT_CON_TEXT", "constitution", "bonus_constitution"],
	["EQUIPEMENT_STAT_INT_TEXT", "intelligence", "bonus_intelligence"],
	["EQUIPEMENT_STAT_SAG_TEXT", "sagesse", "bonus_sagesse"],
	["EQUIPEMENT_STAT_CHA_TEXT", "chance", "bonus_chance"],
	["EQUIPEMENT_STAT_AGI_TEXT", "agilite", "bonus_agilite"],
	["EQUIPEMENT_STAT_MEN_TEXT", "mental", "bonus_mental"],
	["S9", "stat_9", "bonus_stat_9"],
	["S10", "stat_10", "bonus_stat_10"],
	["EQUIPEMENT_STAT_VIG_TEXT", "vigueur", "bonus_vigueur"],
	["EQUIPEMENT_STAT_REF_TEXT", "reflexe", "bonus_reflexe"],
	["EQUIPEMENT_STAT_VOL_TEXT", "volonte", "bonus_volonte"],
	["EQUIPEMENT_STAT_RM_TEXT", "mr", "bonus_mr"],
	["COMMON_RM_ETATS_TEXT", "statuts_resistance", "bonus_statuts_resistance"],
	["EQUIPEMENT_STAT_DIS_TEXT", "dissimulation", "bonus_dissimulation"],
	# L'INITIATIVE ET LES ONZE COMPÉTENCES : elles s'affichent comme le reste dans l'aperçu d'équipement. Leur
	# libellé vient du CATALOGUE des compétences (voir _libelle_equipement, qui interroge GameConstants).
	["EQUIPEMENT_STAT_INIT_TEXT", "initiative", "bonus_initiative"],
	["", "crochetage", "bonus_crochetage"],
	["", "desamorcage", "bonus_desamorcage"],
	["", "perception", "bonus_perception"],
	["", "athletisme", "bonus_athletisme"],
	["", "acrobaties", "bonus_acrobaties"],
	["", "discretion", "bonus_discretion"],
	["", "investigation", "bonus_investigation"],
	["", "connaissances", "bonus_connaissances"],
	["", "medecine", "bonus_medecine"],
	["", "survie", "bonus_survie"],
	["", "personnalite", "bonus_personnalite"]
]


## Aperçu de l'équipement : ce que l'objet changerait sur cette fiche, comparé à celui en place sur le même
## emplacement. Chaque entrée : { "texte": String, "delta": int } — delta > 0 = gain, < 0 = perte, 0 = simple
## information (changement de dés par exemple). Vide si rien ne change.
func get_apercu_equipement(item: FicheItem) -> Array[Dictionary]:
	var lignes: Array[Dictionary] = []
	if item == null or item.emplacement == GameConstants.SlotType.AUCUN:
		return lignes

	var actuel: FicheItem = equipement.get(item.emplacement)

	# 1. Statistiques dérivées (la défense, l'attaque, les caractéristiques, les jets, la RM)
	for entree in EQUIPEMENT_STATS:
		var libelle := _libelle_equipement(str(entree[0]))
		var nom_stat: String = entree[1]
		var champ: String = entree[2]
		var bonus_avant: int = actuel.get(champ) if actuel != null else 0
		var bonus_apres: int = item.get(champ)
		if bonus_avant == bonus_apres:
			continue
		var avant := get_stat_totale(nom_stat)
		var delta := bonus_apres - bonus_avant
		lignes.append({
			"texte": "%s %s   (%d → %d)" % [libelle, GameConstants.formater_modificateur(delta), avant, avant + delta],
			"delta": delta
		})

	# 2. Dégâts (armes). En d100 la section disparaît d'elle-même : get_degats_texte() rend une chaîne vide.
	if item.est_une_arme() and not item.get_degats_texte().is_empty():
		var actuel_est_arme := actuel != null and actuel.est_une_arme()
		if not actuel_est_arme or actuel.effet_value != item.effet_value or actuel.effet_ability != item.effet_ability:
			var avant_degats := Traduction.texte("ENTITE_APERCU_EQUIPEMENT_TEXT_EFFET_VALUE") if not actuel_est_arme else actuel.get_degats_texte()
			lignes.append({
				"texte": Traduction.texte("ENTITE_APERCU_EQUIPEMENT_TEXT_DEGATS") % [avant_degats, item.get_degats_texte()],
				"delta": 0
			})

	# 3. Propriétés (versatile, finesse...)
	for propriete in item.proprietes:
		if actuel == null or not actuel.possede_propriete(propriete):
			lignes.append({
				"texte": Traduction.texte("ENTITE_APERCU_EQUIPEMENT_TEXT_PROPRIETE_GAGNEE") % GameConstants.get_nom_propriete(propriete),
				"delta": 1
			})
	if actuel != null:
		for propriete in actuel.proprietes:
			if not item.possede_propriete(propriete):
				lignes.append({
					"texte": Traduction.texte("ENTITE_APERCU_EQUIPEMENT_TEXT_PROPRIETE_PERDUE") % GameConstants.get_nom_propriete(propriete),
					"delta": -1
				})

	# 4. Résistances et réductions (dictionnaires par type de dégâts). Pas d'« absorption » :
	# une absorption s'écrit comme une résistance au-dessus de 100 %.
	_apercu_dictionnaire(lignes, Traduction.texte("COMMON_RESISTANCE_TEXT"), actuel.bonus_resistances if actuel != null else {}, item.bonus_resistances)
	_apercu_dictionnaire(lignes, Traduction.texte("ENTITE_APERCU_EQUIPEMENT_TEXT_REDUCTION"), actuel.bonus_reductions if actuel != null else {}, item.bonus_reductions)

	return lignes


## Le libellé d'une ligne d'aperçu : les deux statistiques que les DEUX systèmes ne nomment pas pareil viennent de
## GameConstants (« CA »/« Déf », « Attaque »/« Att ») ; les autres portent leur abréviation. Une compétence porte
## le nom de son CATALOGUE : « Crochetage / Désamorçage », « Perception » — une compétence ajoutée demain
## s'affichera toute seule.
func _libelle_equipement(cle: String) -> String:
	match cle:
		"defense":
			return GameConstants.get_nom_defense()
		"attaque":
			return GameConstants.get_nom_attaque()
	if Competences.existe(cle):
		return GameConstants.get_nom_competence(cle)
	return Traduction.texte(cle)


func _apercu_dictionnaire(lignes: Array[Dictionary], libelle: String, avant_dico: Dictionary, apres_dico: Dictionary) -> void:
	var cles := {}
	for cle in avant_dico:
		cles[cle] = true
	for cle in apres_dico:
		cles[cle] = true

	for cle in cles:
		var avant: int = avant_dico.get(cle, 0)
		var apres: int = apres_dico.get(cle, 0)
		if avant == apres:
			continue
		lignes.append({
			"texte": "%s %s : %s → %s" % [
				libelle,
				GameConstants.get_nom_type_degats(cle),
				GameConstants.formater_modificateur(avant),
				GameConstants.formater_modificateur(apres)
			],
			"delta": apres - avant
		})


# ==============================================================================
# CALCUL DES STATISTIQUES TOTALES (Base + Équipement + États Actifs + Dons)
# ==============================================================================

## Les modificateurs qui pèsent sur les totaux : les ÉTATS ACTIFS (temporaires) puis les CAPACITÉS PASSIVES, donc
## les DONS (permanents) — un don n'est qu'un état qui ne s'arrête jamais.
##
## Entrée : { "effet": EffetCapacite, "valeur": int, "source": String } — la `valeur` est déjà SIGNÉE (négative pour
## un malus). Un effet `declencher_chaque_tour` (poison, régénération) est écarté : il se joue à chaque tour de
## combat, il ne pèse pas sur un total qu'on lit hors combat.
func _modificateurs() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for etat in etats_actifs:
		var eff: EffetCapacite = etat.effet
		if eff == null:
			continue
		# UN BOOST/CURSE À `targettype` PRÉCIS EST UNE CONDITION « CONTRE CE TYPE » : il ne compte jamais dans les
		# totaux généraux, mais seulement au coup face à une créature de ce type (voir
		# `modificateurs_contre_le_type` et `BonusConditionnels`).
		if eff.est_un_modificateur_contre_type():
			continue
		# UN EFFET PAR TOUR PÈSE SUR LES TOTAUX QUAND IL RONGE UNE VALEUR : « 1d3 PV par tour » est un poison,
		# « −1d3 de Force par tour » est une MALADIE, et c'est là qu'elle doit peser. Son entrée s'épaissit du
		# tirage du tour (voir traiter_debut_tour).
		if eff.declencher_chaque_tour and (
			eff.type == GameConstants.Effect.DAMAGE or eff.type == GameConstants.Effect.HEAL
		):
			continue
		# UNE IMMUNITÉ N'EST PAS UN MODIFICATEUR : elle PROTÈGE (voir _les_effets_qui_me_protegent). Sans ce
		# filtre, son entrée pèserait ZÉRO et pourrait remplacer un VRAI malus. Une protection ne déplace aucun total.
		if _est_une_immunite(eff.type):
			continue
		liste.append({
			"effet": eff,
			"valeur": etat.valeur if eff.type == GameConstants.Effect.BOOST else -etat.valeur,
			"source": str(etat.get("nom", "")),
			# LE NIVEAU D'EMPLACEMENT VISÉ, lu par les seuls effets EMPLACEMENTS_SORTS : c'est le NIVEAU DE
			# L'EFFET LUI-MÊME (« +2 emplacements de niveau 2 » = `niveau_effet = 2`). Sans niveau annoncé,
			# l'emplacement de BASE (1).
			"niveau": maxi(1, eff.niveau_effet),
			# D'OÙ VIENT L'ENTRÉE : c'est ce drapeau qui décide du CUMUL PAR DÉFAUT — un ÉTAT est temporaire, il
			# concourt pour la place unique de sa valeur ; un DON s'ajoute (voir _se_cumule, GameConstants.Cumul).
			"est_un_etat": true,
		})
	# Un DON modifie le personnage en PERMANENCE : c'est la fiche qui l'applique, jamais le combat.
	for cap in get_capacites_passives():
		for eff in cap.effets:
			if eff == null or eff.declencher_chaque_tour:
				continue
			# LES IMMUNITÉS NE SONT PAS DES MODIFICATEURS : une immunité aux sorts de niveau 1 dont la formule
			# vaut « 1 » ajouterait 1 à la statistique visée par défaut.
			if _est_une_immunite(eff.type):
				continue
			# MÊME RÈGLE QUE POUR LES ÉTATS : un BOOST/CURSE à type précis est conditionnel
			# (voir `modificateurs_contre_le_type`).
			if eff.est_un_modificateur_contre_type():
				continue
			liste.append({
			"effet": eff,
			"valeur": _valeur_de_don(eff, cap),
			"source": cap.nom,
			# LE MÊME NIVEAU QUE POUR UN ÉTAT (celui de l'EFFET), avec le REPLI de la forme ancienne : le
			# `niveau_slot` de la capacité. Les dons déjà écrits continuent de se lire ; un don neuf écrit le
			# niveau sur chaque effet.
			"niveau": maxi(1, eff.niveau_effet) if eff.niveau_effet > 0 else maxi(1, cap.niveau_slot),
			"est_un_etat": false,
		})
	return liste


## Les modificateurs CONDITIONNELS « contre ce type » : les BOOST/CURSE portés par les états actifs ou les
## capacités passives dont le `targettype` est précis et correspond au type EN FACE. Ils ne pèsent pas sur les
## totaux généraux, et c'est `BonusConditionnels.du_coup` qui les lit quand un adversaire de ce type est connu.
##
## Entrée : { "effet": EffetCapacite, "valeur": int SIGNÉE, "source": String, "est_un_etat": bool }. La valeur suit
## exactement la convention de `_modificateurs()` et celle de `_valeur_de_don()`.
func modificateurs_contre_le_type(type_vise: GameConstants.TypeEntite) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for etat in etats_actifs:
		var eff: EffetCapacite = etat.get("effet")
		if eff == null or not eff.est_un_modificateur_contre_type():
			continue
		if not eff.correspond_au_type(type_vise):
			continue
		var valeur := int(etat.get("valeur", 0))
		liste.append({
			"effet": eff,
			"valeur": valeur if eff.type == GameConstants.Effect.BOOST else -valeur,
			"source": str(etat.get("nom", "")),
			"est_un_etat": true,
		})
	for cap in get_capacites_passives():
		if cap == null:
			continue
		for paquet in [cap.effets, cap.effets_hit, cap.effets_miss]:
			for element in paquet:
				var eff: EffetCapacite = element
				if eff == null or eff.declencher_chaque_tour:
					continue
				if not eff.est_un_modificateur_contre_type():
					continue
				if not eff.correspond_au_type(type_vise):
					continue
				liste.append({
					"effet": eff,
					"valeur": _valeur_de_don(eff, cap),
					"source": cap.nom,
					"est_un_etat": false,
				})
	return liste


## Le seul modificateur non cumulable qui compte — « on prend le meilleur, ou le dernier quand ils s'opposent ».
##
##  • MÊME SENS : le plus fort de la famille (+5 puis +8 donnent +8 ; −2 puis −5 donnent −5) ;
##  • SENS OPPOSÉS : le DERNIER POSÉ commande et fait tomber l'autre.
##
## Un `maxi` pour un renfort et un `mini` pour un malus, dans l'ORDRE de la liste, suffisent. Cet ordre est celui
## des sources lues (voir get_stat_totale) — objets, puis états et dons, un état repassé au même nom remontant à
## la fin (voir ajouter_etat). Deux valeurs DIFFÉRENTES s'additionnent ; un renfort de « toutes les
## caractéristiques » vise CHACUNE d'elles.
static func _gagnant_des_non_cumulables(concurrents: Array[Dictionary]) -> int:
	var valeur := 0
	for concurrent in concurrents:
		var v := int(concurrent.get("valeur", 0))
		valeur = maxi(valeur, v) if v >= 0 else mini(valeur, v)
	return valeur


## Ce modificateur se cumule-t-il avec les autres, ou concourt-il pour la seule place de sa valeur (voir
## GameConstants.Cumul) ? Le DRAPEAU DE L'EFFET tranche quand il est explicite ; sinon la SOURCE parle : un DON
## est permanent, il s'ajoute ; un ÉTAT est temporaire, il prend la place.
func _se_cumule(modif: Dictionary) -> bool:
	var eff: EffetCapacite = modif.get("effet")
	if eff != null:
		if eff.cumul == GameConstants.Cumul.CUMULABLE:
			return true
		if eff.cumul == GameConstants.Cumul.NON_CUMULABLE:
			return false
	return not bool(modif.get("est_un_etat", false))


## Le bonus qu'une pièce équipée apporte à une statistique : le seul endroit qui sache quelle case d'un objet
## nourrit quelle statistique (l'aperçu d'équipement décrit ces mêmes cases, voir EQUIPEMENT_STATS). Un objet qui
## ne dit rien de cette statistique rend 0. `classe_armure` et `defense` sont la MÊME case (`bonus_classe_armure`) :
## « CA » en d20, « Déf » en d100 (voir GameConstants.get_nom_defense).
func _bonus_d_un_objet(item: FicheItem, nom_stat: String) -> int:
	match nom_stat:
		"classe_armure", "defense": return item.bonus_classe_armure
		"attaque": return item.bonus_attaque
		"attaque_sort": return item.spell_attack_bonus
		# LE NOMBRE D'ATTAQUES D'UN OBJET : c'est `get_stat_totale("nb_attaques")` qui l'additionne.
		"nb_attaques": return item.bonus_nb_attaques
		"degats": return item.bonus_degats
		"magie": return item.bonus_magie
		"mdf": return item.bonus_mdf
		"force": return item.bonus_force
		"dexterite": return item.bonus_dexterite
		"constitution": return item.bonus_constitution
		"intelligence": return item.bonus_intelligence
		"sagesse": return item.bonus_sagesse
		"chance": return item.bonus_chance
		"agilite": return item.bonus_agilite
		"mental": return item.bonus_mental
		"stat_9": return item.bonus_stat_9
		"stat_10": return item.bonus_stat_10
		"vigueur": return item.bonus_vigueur
		"reflexe": return item.bonus_reflexe
		"volonte": return item.bonus_volonte
		"mr": return item.bonus_mr
		"statuts_resistance": return item.bonus_statuts_resistance
		"dissimulation": return item.bonus_dissimulation
		"penetration_sorts": return item.bonus_penetration_sorts
		# LE DÉPLACEMENT DE L'OBJET : des bottes, une monture, une armure légère. C'est
		# `get_stat_totale("vitesse_cases")` qui l'additionne, et `get_vitesse_cases_totale` qui en fait le pas du
		# combattant, au plateau comme dans la fiche.
		"vitesse_cases": return item.modificateur_deplacement
		# L'INITIATIVE ET LES ONZE COMPÉTENCES : elles se lisent comme les caractéristiques, leur champ de fiche
		# étant la base — un objet gagné en jeu compte donc tout de suite, au combat comme dans la fouille.
		"initiative": return item.bonus_initiative
		"crochetage": return item.bonus_crochetage
		"desamorcage": return item.bonus_desamorcage
		"perception": return item.bonus_perception
		"athletisme": return item.bonus_athletisme
		"acrobaties": return item.bonus_acrobaties
		"discretion": return item.bonus_discretion
		"investigation": return item.bonus_investigation
		"connaissances": return item.bonus_connaissances
		"medecine": return item.bonus_medecine
		"survie": return item.bonus_survie
		"personnalite": return item.bonus_personnalite
	return 0


## PORTE PUBLIQUE DE `_vise_la_stat` : un autre module (`BonusConditionnels`) doit savoir quelles cibles d'effet un
## BOOST/CURSE conditionnel touche, en lisant exactement la même règle que les totaux.
func effet_vise_la_stat(effet: EffetCapacite, cible: GameConstants.EffectTarget) -> bool:
	return effet != null and _vise_la_stat(effet, cible)


## Vrai si un EFFET touche une valeur du jeu : la valeur elle-même, « toutes les caractéristiques » (qui touche
## chaque caractéristique), « tous les jets » (voir `_est_jet`) ou « toutes les sauvegardes ». C'est la question que
## se pose `get_stat_totale()` pour chaque statistique qu'on lui demande.
func _vise_la_stat(eff: EffetCapacite, cible: GameConstants.EffectTarget) -> bool:
	# AUCUN NE VISE RIEN, ET C'EST UNE GARDE : depuis que le REPLI de `_string_vers_effect_target` rend AUCUN, un
	# effet écrit « aucun » se mettrait sinon à toucher les statistiques que la table ne connaît pas.
	if cible == GameConstants.EffectTarget.AUCUN:
		return false
	if eff.cible_stat == cible:
		return true
	if eff.cible_stat == GameConstants.EffectTarget.ALL_STATS and _est_caracteristique(cible):
		return true
	if eff.cible_stat == GameConstants.EffectTarget.TOUS_JETS and _est_jet(cible):
		return true
	return eff.cible_stat == GameConstants.EffectTarget.ALL_SAVES and _est_sauvegarde(cible)


## GARDE DE RÉCURSION DES EXCEPTIONS DE CLASSE. Un don dont la valeur vient d'une CARACTÉRISTIQUE
## (EffetCapacite.stat_source — le moine et sa Sagesse) doit LIRE cette caractéristique, or `get_stat_totale`
## repasse par `_modificateurs()`, donc par ce même don. Pendant qu'on lit une source, les dons à source valent
## donc 0 ; le reste — objets, états, dons ordinaires — est lu normalement.
var _lecture_d_une_source_en_cours: bool = false


## Les dix caractéristiques, valeurs TOTALES, pour une formule (voir `Formules.mots_du_contexte`) : c'est ce que
## reçoivent « CHA » et « MOD_CHA », objets, états et dons compris — les mêmes que lit `stat_source`.
##
## SOUS LA MÊME GARDE ANTI-RÉCURSION QUE LES DONS À SOURCE : lire une caractéristique repasse par les dons, donc
## un don dont la formule la cite se relirait sans fin. Et si la garde est DÉJÀ posée, on rend un dictionnaire
## VIDE : les mots restent dans la formule, qui vaut 0.
func get_caracteristiques_pour_formule() -> Dictionary:
	if _lecture_d_une_source_en_cours:
		return {}
	_lecture_d_une_source_en_cours = true
	var valeurs: Dictionary = {}
	for name in GameConstants.CARACTERISTIQUES:
		valeurs[name] = get_stat_totale(name)
	_lecture_d_une_source_en_cours = false
	return valeurs


## La valeur d'un effet de DON, c'est-à-dire d'une capacité passive.
##
## Elle est relue à CHAQUE fois qu'on demande un total : elle doit donc être FIXE. Une notation de dés est
## refusée, signalée et compte pour 0. Un don s'écrit en entier, signe compris (« -2 »).
##
## Le signe du TYPE s'applique ensuite, comme pour un état : « 2 » avec CURSE vaut -2, et ce qui n'est ni BOOST
## ni CURSE est traité en malus.
func _valeur_de_don(eff: EffetCapacite, cap: FicheCapacite) -> int:
	# UNE EXCEPTION DE CLASSE : la valeur n'est pas écrite, c'est le MODIFICATEUR d'une caractéristique — le moine
	# ajoute sa Sagesse à sa CA, le paladin son Charisme à ses sauvegardes. `formule` n'est donc pas lue.
	if eff.stat_source != GameConstants.Abilities.NONE:
		if _lecture_d_une_source_en_cours:
			return 0
		var nom_source := nom_stat_pour_ability(eff.stat_source)
		if nom_source.is_empty():
			return 0
		_lecture_d_une_source_en_cours = true
		# Nom à part de la `valeur` du bas : GDScript avertit quand deux variables de même nom se cachent.
		var modificateur := get_modificateur(nom_source)
		_lecture_d_une_source_en_cours = false
		return modificateur
	var texte := eff.formule.strip_edges()
	# UNE FORMULE DE NIVEAU PASSE PAR `Formules`, LE POINT UNIQUE DU JEU : un don — et donc un trait racial — peut
	# écrire « niveau » ou « 2*niveau ». Elle peut aussi citer une caractéristique : « CHA » pour sa valeur totale
	# et « MOD_CHA » pour son modificateur (voir Formules.mots_du_contexte). On ne lit les caractéristiques que si
	# la formule en parle (voir Formules.a_un_mot_de_stat) : dix totaux par lecture se paieraient à chaque attaque.
	var stats: Dictionary = {}
	if Formules.a_un_mot_de_stat(texte):
		# PENDANT QU'UNE CARACTÉRISTIQUE SE LIT, ELLE-MÊME NE SE LIT PAS (voir get_caracteristiques_pour_formule) :
		# sans ce retour SILENCIEUX, le mot serait refusé comme un dé, avec un avertissement trompeur.
		if _lecture_d_une_source_en_cours:
			return 0
		stats = get_caracteristiques_pour_formule()
	# LES TIRAGES RESTENT REFUSÉS — dés ET plages (« 2@5 ») : la valeur se relit à chaque total. Le contrôle se
	# fait APRÈS le remplacement des mots, pour qu'un mot de caractéristique ne soit jamais pris pour un dé.
	var texte_du_niveau := Formules.avec_niveau(texte, level, stats)
	# LE CONTRÔLE DES TIRAGES PASSE EN PREMIER : « 1d6 » est refusé comme un dé, non comme une formule incomprise.
	if Formules.contient_un_tirage(texte_du_niveau):
		push_warning(
			"Capacité passive « %s » : « %s » se relit à chaque total, donc jamais avec des dés ni une plage. " % [cap.nom, eff.formule]
			+ "Écrire un entier (« -2 ») ou une formule (« niveau », « 2*niveau », « niveau * MOD_CHA »)."
		)
		return 0
	# IL NE DOIT PLUS RESTER UNE SEULE LETTRE : les mots connus sont partis (`niveau`, `demi_niveau`, les
	# abréviations et leurs modificateurs). Ce qui reste est une faute de frappe que le moteur de dés lirait comme
	# 0 en silence (« FORC » au lieu de « FOR »). « MOD_CHA » tout court est une formule valable.
	if Formules.contient_des_mots_inconnus(texte_du_niveau):
		push_warning(
			"Capacité passive « %s » : « %s » porte un mot que les formules ne connaissent pas. " % [cap.nom, eff.formule]
			+ "Écrire un entier (« -2 »), une formule de niveau (« niveau », « 2*niveau ») ou une "
			+ "caractéristique (« CHA », « MOD_CHA »)."
		)
		return 0
	var valeur := DiceUtils.get_value(texte_du_niveau)
	return valeur if eff.type == GameConstants.Effect.BOOST else -valeur


## Ce à quoi la 4e édition ajoute la moitié du niveau : tout ce qui se COMPARE (une attaque contre une défense,
## un test de compétence, l'initiative). Les PV, les réserves de magie et les dégâts n'y sont pas.
const STATS_DE_L_EDITION_4: Array[String] = [
	"attaque", "classe_armure", "vigueur", "reflexe", "volonte", "initiative",
]


## Le terme d'attaque de cette fiche — celui de la FICHE d'abord (le spécifique : une créature d'une autre édition
## que sa classe, un monstre qui suit une règle à lui), celui de sa CLASSE ensuite. Même contrat que
## `get_scaling_dd` : une donnée sur la fiche, une sur la classe, et le vide qui renvoie de l'une à l'autre.
func get_terme_attaque() -> String:
	var propre := terme_attaque.strip_edges()
	if not propre.is_empty():
		return propre
	var def_classe := get_definition_classe()
	if def_classe == null:
		return ""
	return String(def_classe.terme_attaque)


## L'édition que cette fiche joue : la sienne quand elle l'écrit, celle de sa classe sinon.
##
## Même contrat que `get_terme_attaque` et `get_scaling_dd` : le spécifique l'emporte, et « rien d'écrit »
## renvoie au général. Seule porte de lecture de l'édition : le champ peut porter
## `EDITION_SELON_LA_CLASSE` (-1), valeur qui n'a de sens nulle part ailleurs — à lire par `get_edition()`.
func get_edition() -> GameConstants.EditionD20:
	if edition >= 0:
		return edition
	var def_classe := get_definition_classe()
	if def_classe != null:
		return def_classe.edition
	return GameConstants.EditionD20.EDITION_5


## La table d'attaque de la classe de cette fiche, lue au niveau du personnage. 0 quand elle n'en déclare
## aucune — défaut de `DefinitionClasse.attaque`, ce que portent les classes de 4e et de 5e, où c'est le
## terme qui parle.
##
## Lue, jamais gravée : le terme la relit déjà, la graver en plus la compterait deux fois.
func _progression_d_attaque_de_la_classe() -> int:
	var def_classe := get_definition_classe()
	if def_classe == null:
		return 0
	return def_classe.get_attaque(level)


## Le terme général de l'édition, calculé sur le niveau de cette fiche — l'attaque exceptée, qui a le sien
## (voir `get_terme_edition`).
##
##   • 3e : 0 — le terme de la 3e ne vaut que pour ses trois sauvegardes, ses compétences se paient en points ;
##   • 4e : niveau / 2, arrondi vers le bas — ce que la 4e ajoute à sa CA, son initiative et ses sauvegardes ;
##   • 5e : le bonus de maîtrise — ce que la 5e ajoute à ses sauvegardes maîtrisées et à ses compétences.
##
## C'est ici, et nulle part ailleurs, que CA, sauvegardes, initiative et compétences trouvent leur terme.
## Les deux formules restent des constantes partagées (`Formules.valeur`) : aucun nombre n'est recopié.
func get_bonus_edition() -> int:
	match get_edition():
		GameConstants.EditionD20.EDITION_4:
			return Formules.valeur(GameConstants.TERME_DEMI_NIVEAU, level, false)
		GameConstants.EditionD20.EDITION_5:
			return Formules.valeur(GameConstants.DD_BONUS_DE_MAITRISE, level, false)
	return 0


## Ce que l'édition ajoute à une grandeur donnée : seul endroit qui sache quelle édition touche quoi.
##   • la CA et l'initiative : la 4e seulement ;
##   • l'attaque : les trois, par la même lecture — terme de la fiche ou de sa classe plus table de la classe ;
##   • les sauvegardes : la 3e (maîtrisée « 2+niveau/2 », ordinaire « niveau/3 »), la 4e (niveau/2 pour les
##     trois), la 5e (le seul maître-mot) ;
##   • les compétences : la 3e les paie en points (c'est le rang qui compte), la 4e les touche toutes, la 5e
##     celles dont le degré n'est pas nul, au prorata du degré (à demi = la moitié, expertise = le double).
## Le reste — PV, réserves, dégâts d'arme, résistances — n'y touche jamais.
func get_terme_edition(nom_stat: String) -> int:
	# L'attaque se lit partout de la même façon, avant tout match : le terme de l'édition — écrit sur cette
	# fiche, sinon sur sa classe, comme la croissance du DD — plus la table de la classe
	# (`DefinitionClasse.attaque`).
	# Les deux moitiés sont vides par défaut : la 3e n'écrit aucun terme et laisse parler sa table, la 4e
	# écrit « niveau / 2 » et la 5e la maîtrise, avec une table vide.
	if nom_stat == "attaque":
		return Formules.valeur(get_terme_attaque(), level, false) + _progression_d_attaque_de_la_classe()
	var est_competence := nom_stat in COMPETENCES_CONNUES
	# Par `get_edition()`, jamais par le champ : une fiche muette (le défaut) joue l'édition de sa CLASSE.
	match get_edition():
		GameConstants.EditionD20.EDITION_3:
			# La 3e donne un terme à ses sauvegardes, et à elles seules : la paire maîtrisée / ordinaire de
			# la 5e, avec d'autres nombres. Les formules vivent dans GameConstants, avec les autres
			# réglages d'édition.
			if nom_stat in GameConstants.CARACTERISTIQUES_DE_SAUVEGARDE:
				var formule := GameConstants.TERME_SAUVEGARDE_ORDINAIRE_EDITION_3
				if nom_stat in sauvegardes_maitrisees:
					formule = GameConstants.TERME_SAUVEGARDE_MAITRISEE_EDITION_3
				return Formules.valeur(formule, level, false)
			# Et rien d'autre : une compétence, en 3e, se paie en points — le niveau n'y ajoute que le
			# rang investi.
			return get_rang_competence(nom_stat) if est_competence else 0
		GameConstants.EditionD20.EDITION_4:
			# La 4e ajoute la moitié du niveau à tout ce qui se compare… compétences comprises.
			if not est_competence and not (nom_stat in STATS_DE_L_EDITION_4):
				return 0
			var total := get_bonus_edition()
			# Une compétence entraînée (degré > 0) reçoit en plus un entraînement FIXE : la 4e ne le fait
			# pas grandir avec le niveau, contrairement à la maîtrise de la 5e.
			if est_competence and get_degre_competence(nom_stat) > 0.0:
				total += BONUS_ENTRAINEMENT_EDITION_4
			return total
		GameConstants.EditionD20.EDITION_5:
			if nom_stat in sauvegardes_maitrisees:
				return get_bonus_edition()
			if est_competence:
				return int(float(get_bonus_edition()) * get_degre_competence(nom_stat))
			return 0
	return 0


## Le RANG investi dans une compétence : c'est la progression de la 3e édition. Il se lit par
## n'importe lequel des noms de la compétence — « désamorçage » lit le rang de « crochetage »,
## puisqu'un seul savoir sert les deux gestes.
func get_rang_competence(competence: String) -> int:
	return int(rangs_competences.get(GameConstants.competence_principale(competence), 0))


## Les trois degrés de la 5e, lus par `get_terme_edition` (qui multiplie la maîtrise de l'édition) et
## posés par la fiche.
const DEMI_MAITRISE := 0.5
const MAITRISE := 1.0
const EXPERTISE := 2.0


## Le degré de maîtrise d'une compétence : 0.0 quand la fiche ne dit rien, 0.5 = à demi, 1.0 =
## maîtrise, 2.0 = expertise. Même règle de lecture que le rang : les deux noms de
## « Crochetage / Désamorçage » partagent le même degré.
##
## La demi-maîtrise est un trait de classe, pas un choix : le barde en a sur tout ce qu'il ne maîtrise
## pas. Elle se lit ici et ne s'écrit jamais dans `degres_competences`, où elle compterait comme un
## choix de la classe.
func get_degre_competence(competence: String) -> float:
	var cle := GameConstants.competence_principale(competence)
	var degre := float(degres_competences.get(cle, 0.0))
	if degre > 0.0:
		return degre
	# Ce qu'un kit a appris (le passé) se lit APRÈS le dictionnaire : une expertise (degré 2.0 dans
	# `degres_competences`) doit continuer de gagner sur la maîtrise du passé.
	if maitrises_des_kits.has(cle):
		return MAITRISE
	var def_classe := get_definition_classe()
	# La demi-maîtrise est une règle de la 5e (« touche-à-tout ») : en 4e, le terme de l'édition lit
	# « degré > 0 » pour l'entraînement fixe, et 0.5 y donnerait +5 sur toutes les compétences.
	if (
		def_classe != null
		and def_classe.demi_maitrise
		and get_edition() == GameConstants.EditionD20.EDITION_5
	):
		return DEMI_MAITRISE
	return 0.0


## Vrai si la compétence est DÉJÀ maîtrisée — l'exigence d'une expertise : celle-ci double une
## maîtrise, elle ne la remplace pas.
func competence_est_maitrisee(competence: String) -> bool:
	return get_degre_competence(competence) >= MAITRISE


## Vrai si c'est un kit qui a appris cette compétence (le passé du personnage).
##
## Question que pose l'écran (voir `SelecteurCompetences`) pour ne pas laisser décocher un savoir de
## passé : `definir_degre_competence(cle, 0.0)` efface un degré mais n'efface pas un passé.
func est_une_maitrise_de_kit(competence: String) -> bool:
	return maitrises_des_kits.has(GameConstants.competence_principale(competence))


## Pose une maîtrise venue d'un kit (le passé) : elle s'ajoute à la liste en identifiant normalisé et ne
## touche jamais `degres_competences` — elle ne consomme donc aucun choix de la classe.
##
## Replayable : une compétence déjà apprise n'est pas doublée, une expertise déjà posée n'est pas rabaissée.
## Rend false quand il n'y avait rien à faire, y compris pour un nom de compétence inconnu (ignoré en
## silence).
func poser_maitrise_de_kit(competence: String) -> bool:
	var cle := GameConstants.competence_principale(competence)
	if not COMPETENCES_CONNUES.has(cle):
		return false
	if maitrises_des_kits.has(cle):
		return false
	maitrises_des_kits.append(cle)
	return true


## Vrai si la compétence est passée en EXPERTISE (le double de la maîtrise).
func competence_est_expertisee(competence: String) -> bool:
	return get_degre_competence(competence) >= EXPERTISE


## Le sigle qui explique un bonus de compétence sur une ligne de fiche : le rang de la 3e, le degré de
## la 4e/5e — « R3 », « D » (à demi), « M » (maîtrise), « E » (expertise). Vide quand il n'y a rien à
## dire (simple bonus de la classe ou de la race).
##
## Règle d'affichage, pas de mise en forme : c'est pour ça qu'elle vit ici, avec les nombres qu'elle
## décrit.
func get_marque_competence(competence: String) -> String:
	# Hors du d20, pas de maîtrise ni de sigle d'édition : la compétence se lit par son total.
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		return ""
	if get_edition() == GameConstants.EditionD20.EDITION_3:
		var rang := get_rang_competence(competence)
		return "R%d" % rang if rang > 0 else ""
	if get_edition() == GameConstants.EditionD20.EDITION_4:
		return "M" if get_degre_competence(competence) > 0.0 else ""
	var degre := get_degre_competence(competence)
	if degre >= EXPERTISE:
		return "E"
	if degre >= MAITRISE:
		return "M"
	if degre >= DEMI_MAITRISE:
		return "D"
	return ""


## Le plafond de Dextérité de la CA : le plus restrictif des objets portés (voir
## `FicheItem.max_dexterity_bonus`), ou -1 quand rien ne limite. Jamais la somme.
func get_plafond_de_dexterite() -> int:
	var plafond := -1
	for item: FicheItem in equipement.values():
		if item == null or item.max_dexterity_bonus < 0:
			continue
		plafond = item.max_dexterity_bonus if plafond < 0 \
			else mini(plafond, item.max_dexterity_bonus)
	return plafond


## Ce que la Dextérité donne à la CA, plafond des armures compris. Seul endroit qui applique ce
## plafond, et il ne touche pas la caractéristique : un personnage en armure lourde garde sa Dextérité
## pour ses sauvegardes, ses compétences et son initiative (voir `FicheItem.max_dexterity_bonus`).
func get_modificateur_dexterite_pour_la_ca() -> int:
	var modificateur := get_modificateur("dexterite")
	var plafond := get_plafond_de_dexterite()
	return modificateur if plafond < 0 else mini(modificateur, plafond)


## Valeur par défaut du socle de la CA (10) : le défaut que porte toute fiche neuve et que la création de
## personnage écrit (`creation_personnage.creer`).
##
## Elle n'entre pas dans la formule : la CA d'un héros vaut le champ `classe_armure` + la Dextérité du
## moment + l'armure naturelle de sa race (voir la branche « classe_armure » de `get_stat_totale`).
const BASE_DE_LA_CA: int = 10


## La part caractéristique d'une sauvegarde du d20 : la meilleure de ses deux caractéristiques
## (Vigueur = Force OU Constitution, Réflexes = Intelligence OU Dextérité, Volonté = Sagesse OU
## Charisme ; voir `GameConstants.CARACTERISTIQUES_DE_SAUVEGARDE`).
## Une sauvegarde sans source (le d100, un nom inconnu) rend 0.
func get_modificateur_de_sauvegarde(sauvegarde: String) -> int:
	var caracteristiques := GameConstants.get_caracteristiques_de_sauvegarde(sauvegarde)
	if caracteristiques.is_empty():
		return 0
	var meilleur := get_modificateur(str(caracteristiques[0]))
	for index in range(1, caracteristiques.size()):
		meilleur = maxi(meilleur, get_modificateur(str(caracteristiques[index])))
	return meilleur


## La part de caractéristique d'une sauvegarde, lue en direct, comme la CA lit sa Dextérité. Le champ
## `vigueur` / `reflexe` / `volonte` d'une fiche ne porte qu'un ÉCART, et c'est ici que la caractéristique
## s'ajoute (voir `get_stat_totale`). Un monstre se calcule comme un héros : sa fiche porte l'écart que le
## moteur ajoute, pas le total de son compendium.
##
## Deux cas (`caracteristiques_maitrisees`) : la fiche NOMME sa caractéristique quand elle maîtrise la
## sauvegarde et que ce champ nomme une des deux — « Dex +9 » du compendium reste « Dex +9 » ; sinon la
## MEILLEURE des deux. Hors jeu : une partie dont le système n'est pas le d20, ses nombres étant des totaux.
func get_part_de_caracteristique_de_sauvegarde(sauvegarde: String) -> int:
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		return 0
	if sauvegarde in sauvegardes_maitrisees:
		for nom in GameConstants.get_caracteristiques_de_sauvegarde(sauvegarde):
			if caracteristiques_maitrisees.has(str(nom)):
				return get_modificateur(str(nom))
	return get_modificateur_de_sauvegarde(sauvegarde)


## La cible porte-t-elle une armure ? — un objet ÉQUIPÉ qui donne une défense (`bonus_classe_armure`,
## la colonne « E-Def » du classeur comme l'armure du d20). Ce qui est dans le sac ne compte pas.
##
## `sauf` répond à « en porte-t-elle une AUTRE que celle-ci ? » : sans cela, un objet à +2 de CA se
## prendrait lui-même pour une armure. Voir `FicheItem.stack_with_armor`, `EffetCapacite.stack_with_armor`.
func porte_une_armure(sauf: FicheItem = null) -> bool:
	for objet: FicheItem in equipement.values():
		if objet != null and objet != sauf and objet.bonus_classe_armure > 0:
			return true
	return false


func get_stat_totale(nom_stat: String) -> int:
	var total: int = 0
	var cible_enum: GameConstants.EffectTarget = _string_vers_effect_target(nom_stat)
	
	# 1. Stat de base
	#
	# « attaque », « magie », « defense » et « mdf » sont les dérivées du d100
	# (`GameConstants.STATS_DERIVEES_D100`) : elles partent d'une caractéristique TOTALE, pas d'une
	# table. En d20, l'attaque seule fait exception : la table de la classe est la valeur.
	# La récursion sur `get_stat_totale` s'arrête toujours sur une vraie caractéristique, qui lit son
	# champ ; les bonus propres de la dérivée (E-Mag, un buff de Magie) s'ajoutent ensuite, une fois.
	match nom_stat:
		"classe_armure":
			# Un seul calcul pour tout le monde : la CA vaut le champ (le SOCLE), plus la Dextérité du moment
			# (plafonnée par les armures), plus l'armure NATURELLE de la race. Le terme de l'édition, les
			# objets, les états et les dons s'ajoutent ensuite, comme pour toute statistique. Le d100 ne lit
			# pas ce champ (sa défense est « Constitution + bonus »).
			#
			# Un monstre se calcule comme un héros : sa fiche porte la valeur NETTE de son compendium,
			# `champ − (Dextérité + armure de race)`. Un import doit donc écrire la CA NETTE lui aussi
			# (voir `Outils/ca_nette_des_monstres.gd` et les deux outils d'import).
			#
			# La valeur par défaut du champ est 10, base du d20 : une fiche dont la Dextérité vaut 10
			# (modificateur 0) et dont la race ne dit rien joue exactement son champ.
			if GameState.systeme_de_regles == GameConstants.SystemeRegles.D100:
				total = classe_armure
			else:
				total = classe_armure + get_modificateur_dexterite_pour_la_ca() \
					+ get_classe_armure_de_la_race()
		"attaque":
			# Le SRPG se lit comme le d100 : sa source est la FORCE. Seul le d20 garde l'autre lecture — là,
			# la table de la classe EST la valeur.
			if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20:
				total = bonus_attaque
			else:
				# Le classeur écrit « Att 13 = For 6 + B-Att 7 » : le bonus de la fiche s'ajoute à sa
				# source.
				total = get_stat_totale("force") + bonus_attaque
		"magie": total = get_stat_totale("intelligence") + bonus_magie
		"defense": total = get_stat_totale("constitution") + bonus_classe_armure
		"mdf": total = get_stat_totale("mental") + bonus_mdf
		"force": total = force
		"dexterite": total = dexterite
		"constitution": total = constitution
		"intelligence": total = intelligence
		"sagesse": total = sagesse
		"chance": total = chance
		"agilite": total = agilite
		"mental": total = mental
		"stat_9": total = stat_9
		"stat_10": total = stat_10
		# Un ÉCART plus la caractéristique, lue en direct (voir
		# `get_part_de_caracteristique_de_sauvegarde`) : ainsi une ceinture de Constitution ou un buff
		# compte dans la sauvegarde. Chez une créature importée, c'est la caractéristique maîtrisée qui
		# parle (`caracteristiques_maitrisees`) — six jets de compendium tiennent dans trois sauvegardes.
		"vigueur": total = vigueur + get_part_de_caracteristique_de_sauvegarde("vigueur")
		"reflexe": total = reflexe + get_part_de_caracteristique_de_sauvegarde("reflexe")
		"volonte": total = volonte + get_part_de_caracteristique_de_sauvegarde("volonte")
		"mr": total = mr
		# La résistance magique aux ÉTATS : un POURCENTAGE dont le champ est la BASE, objets, états et
		# dons s'y ajoutent aux étapes 2 à 4. Total lu par `ReglesCombat.resister_aux_statuts`.
		"statuts_resistance": total = statuts_resistance
		# La DISSIMULATION, comme la RM, est un POURCENTAGE dont le champ est la BASE ; objets, états et
		# dons s'y ajoutent aux étapes 2 à 4. Total lu par `ReglesCombat.dissimule`.
		"dissimulation": total = dissimulation
		"penetration_sorts": total = penetration_sorts
		# Le DD et l'attaque des sorts partent de ZÉRO : ces valeurs se calculent ailleurs (voir
		# `EffetCapacite.get_dd`, `FicheCapacite.get_attaque_de_sort`). Le champ ne porte que les BONUS
		# qui s'y ajoutent — un don « +1 au DD de vos sorts », l'arme d'un mage, le malus de fatigue.
		"dd": total = 0
		"attaque_sort": total = 0
		# La statistique de la levée d'états : elle ne porte que des bonus et a un seul lecteur
		# (`bonus_de_levee`). Les emplacements supplémentaires sont ailleurs (`EMPLACEMENTS_SORTS`, lu
		# par `get_slots_max(niveau)`) : deux mécaniques différentes.
		"jet_de_levee": total = 0
		# Les deux grandeurs de l'édition : elles ne portent que des bonus, chacune avec un seul lecteur —
		# `niveau_de_lanceur()` pour la première (le « caster level bonus » du 3e), `slots_de_scaling(...)`
		# pour la seconde (le « slot scaling bonus » du 5e, jamais l'emplacement payé).
		"niveau_de_lanceur": total = 0
		"bonus_de_scaling": total = 0
		"sr": total = sr
		"dr": total = dr
		"er": total = er
		# Les compétences se lisent comme des caractéristiques : leur champ est la base, états et dons
		# s'y ajoutent à l'étape 3.
		"crochetage": total = crochetage
		"desamorcage": total = desamorcage
		"perception": total = perception
		"athletisme": total = athletisme
		"acrobaties": total = acrobaties
		"discretion": total = discretion
		"investigation": total = investigation
		"connaissances": total = connaissances
		"medecine": total = medecine
		"survie": total = survie
		"personnalite": total = personnalite
		# L'initiative, le nombre d'attaques et les trois maxima des réserves : le champ est le cas de
		# base, états et dons s'y ajoutent à l'étape 3.
		# Le bonus aux DÉGÂTS : le champ est sa base, tout le reste s'y ajoute aux étapes suivantes.
		# C'est la valeur que lisent l'attaque et les sorts — une seule lecture pour les deux.
		"degats": total = bonus_degats
		"initiative": total = initiative
		"nb_attaques": total = nb_attaques
		# Les réserves d'actions du tour : le champ est la BASE, états, dons et objets s'y ajoutent aux
		# étapes 3 et 4. Total versé par `ActionsDeCombat.reinitialiser_le_tour` dans `actions_restantes`
		# et `minor_actions_restantes`.
		"actions": total = actions
		"actions_mineures": total = minor_actions
		"attaques_main_secondaire": total = attaques_main_secondaire
		# La pénalité de la main secondaire : son champ est la BASE, ce qui permet à un DON de la réduire
		# sans toucher à la fiche (voir `EffectTarget.PENALITE_MAIN_SECONDAIRE`).
		"penalite_main_secondaire": total = penalite_main_secondaire
		# Les PV : le champ est la BASE (la somme de tous les dés de vie), le reste s'y ajoute à la
		# LECTURE — « niveau × modificateur » de Constitution (`get_pv_de_constitution`) et bonus de PV
		# par niveau de la race (`get_pv_bonus_de_race`).
		"pv_max": total = pv_max + get_pv_de_constitution() + get_pv_bonus_de_race()
		"mp_max": total = mp_max
		"sp_max": total = sp_max
		
	# 1bis. LA PROGRESSION DES COMPÉTENCES, SELON LE SYSTÈME
	#
	#   • d20 : le terme de l'ÉDITION (rang de la 3e, degré de la 4e/5e, maîtrise), calculé sur le niveau de
	#     CETTE fiche ;
	#   • d100 (et SRPG) : les POINTS investis (`rangs_competences`) — il n'y a pas de maîtrise hors du d20.
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20:
		total += get_terme_edition(nom_stat)
	elif nom_stat in COMPETENCES_CONNUES:
		total += get_rang_competence(nom_stat)

	# 2. LES OBJETS ÉQUIPÉS, 3. LES ÉTATS ACTIFS, 4. LES DONS — la question n'est plus « d'où vient le
	#    modificateur » mais « SE CUMULE-T-IL ».
	#
	# Règle : `total = la base + TOUS les cumulables + UN SEUL non cumulable`. Un OBJET et un DON se
	# cumulent par défaut ; un ÉTAT, non — c'est le plus fort de la famille du dernier posé. Voir
	# `GameConstants.Cumul`, `EffetCapacite.cumul` et `FicheItem.cumulable`.
	#
	# L'ordre de lecture est celui de la liste des concurrents : objets, puis états, puis dons (ordre de
	# `_modificateurs`).
	var cumulables := 0
	var concurrents: Array[Dictionary] = []
	for item: FicheItem in equipement.values():
		if item == null:
			continue
		# L'armure déjà portée, côté objet : une pièce qui refuse de se poser sur une armure est écartée
		# AVANT la règle de cumul (voir `FicheItem.stack_with_armor`). `porte_une_armure(item)` ignore la
		# pièce elle-même : sinon ses propres +2 de CA la déclareraient « armure ».
		if not item.stack_with_armor and nom_stat in ["classe_armure", "defense"] and porte_une_armure(item):
			continue
		var bonus := _bonus_d_un_objet(item, nom_stat)
		if bonus == 0:
			continue
		if item.cumulable:
			cumulables += bonus
		else:
			concurrents.append({"valeur": bonus})
	# Un seul passage sur `_modificateurs()` : il rend les ÉTATS ACTIFS (temporaires) puis les
	# CAPACITÉS PASSIVES, c'est-à-dire les DONS — un don n'est qu'un état qui ne s'arrête jamais. Les
	# deux familles se décident par la même règle.
	for modif in _modificateurs():
		var eff: EffetCapacite = modif.get("effet")
		if eff == null or not _vise_la_stat(eff, cible_enum):
			continue
		# L'armure déjà portée, côté effet : un effet qui monte la DÉFENSE et refuse l'armure ne compte
		# pas sur une cible armée, et il est écarté avant la règle de cumul (voir
		# `EffetCapacite.stack_with_armor`). Seules les valeurs qui SONT une défense sont concernées :
		# la CA du d20 et la Défense du d100.
		if not eff.stack_with_armor and nom_stat in ["classe_armure", "defense"] and porte_une_armure():
			continue
		var valeur := int(modif.get("valeur", 0))
		if _se_cumule(modif):
			cumulables += valeur
		else:
			concurrents.append({"valeur": valeur})
	total += cumulables + _gagnant_des_non_cumulables(concurrents)

	return total


## La valeur de base d'une caractéristique : celle que la FICHE porte — création, race, montée de
## niveau —, sans ce que les objets équipés, les états et les dons y ajoutent. C'est la moitié gauche
## du « FOR : 16 (+2) » de l'écran, et le seul endroit qui nomme ces champs.
## Seules les caractéristiques du système (`GameConstants.get_stats_du_systeme()`) ont une base : une
## DÉRIVÉE part d'une autre valeur et rend 0.
func get_stat_base(nom_stat: String) -> int:
	match nom_stat:
		"force": return force
		"dexterite": return dexterite
		"constitution": return constitution
		"intelligence": return intelligence
		"sagesse": return sagesse
		"chance": return chance
		"agilite": return agilite
		"mental": return mental
		"stat_9": return stat_9
		"stat_10": return stat_10
	return 0


## Ce que tout le reste ajoute à une caractéristique : objets équipés, états en cours, dons passifs et
## terme d'édition du d20 — le « (+2) » de l'écran. Le signe compte : une pénalité rend un négatif.
func get_bonus_de_stat(nom_stat: String) -> int:
	return get_stat_totale(nom_stat) - get_stat_base(nom_stat)


## ==============================================================================
## LES MAXIMUMS DES RÉSERVES (PV, magie, SP), modificateurs compris
## ==============================================================================
##
## C'est ICI qu'il faut lire un maximum de réserve — jamais le champ `pv_max` seul : un don « +10 PV »
## (ou un état) écrit `cible_stat = PV_MAX`, et sans passer par ces trois fonctions le bonus ne serait
## vu ni par les soins, ni par le repos, ni par les barres des cartes.
## Elles ne donnent pas la réserve mais sa PLACE : le « 20/30 » se remplit en se soignant ou au repos.
## C'est aussi ce qui permet à un don de race de compter dès la création (voir
## `appliquer_definition_classe`, qui remplit sur ces totaux).

## PV maximum.
func get_pv_max_totale() -> int:
	return maxi(0, get_stat_totale("pv_max"))


## Ramène les PV ACTUELS sous le plafond EFFECTIF.
##
## Le maximum se calcule à la demande (Constitution, objets, états, dons : voir `get_pv_max_totale`), donc
## une baisse de Constitution ne touche pas d'elle-même la réserve : sans cette borne, un personnage plein
## se retrouverait à « 23 / 20 » jusqu'au prochain soin. Elle est appelée à chaque geste qui déplace le
## plafond (ajout, tic, retrait ou expiration d'un état, équipement, caractéristique de base, restauration).
##
## ⚠️ L'EMPRUNT DE PV TEMPORAIRES RESTE DÛ : `pv_actuels` a le droit de dépasser le maximum du montant
## emprunté (voir `ajouter_pv_temporaires`), le plafond est donc le maximum PLUS `get_pv_temporaires()`.
## Rend vrai si les PV actuels ont été abaissés.
func borner_les_pv_actuels() -> bool:
	var plafond := maxi(0, get_pv_max_totale()) + get_pv_temporaires()
	if pv_actuels <= plafond:
		return false
	pv_actuels = plafond
	return true


## Tirer les PV d'un ennemi qui entre en scène.
##
## Seule porte de cette règle : elle lit le réglage (`Options.get_pv_des_ennemis_tires`), lance les dés de
## vie de la créature — un jet, jamais un maximum — et la remplit au maximum de ce qu'elle vient de tirer.
## Sans dés de vie ÉCRITS (`hd`, vide par défaut), la fiche n'est pas touchée et ses PV font foi : tout le
## bestiaire du d100 est dans ce cas.
## Appelée pour toute créature qui entre en scène, à un seul endroit : `GroupeEnnemis.instance_de` (bandes
## d'une rencontre, renfort d'IA, allié invoqué, nouvelle forme d'une métamorphose). Jamais pour un héros.
func tirer_les_pv_de_ses_des_de_vie() -> void:
	if not Options.get_pv_des_ennemis_tires():
		return
	var formule := hd.strip_edges()
	if DiceUtils.get_nombre_de_des(formule) <= 0:
		return
	pv_max = maxi(1, DiceUtils.get_value(formule, false))
	pv_actuels = pv_max


## Ce que la Constitution ajoute aux PV : « niveau × modificateur », le modificateur étant relu à chaque
## fois (base + objets + états + dons, voir `get_modificateur`).
##
## Seulement si la classe le prévoit (`DefinitionClasse.pv_bonus_constitution`, vrai pour les classes du
## d20 ; absent du classeur du d100) : c'est la donnée qui tranche, jamais le système de règles. La classe
## MONSTRE ne le verse pas, le bestiaire écrivant ses PV finaux (« 135 (18d10+36) »).
##
## Les dés de vie de la RACE comptent comme des niveaux : le multiplicateur est « niveau du personnage +
## dés de vie de sa race » (voir `get_niveaux_de_race`).
func get_pv_de_constitution() -> int:
	return (level + get_niveaux_de_race()) * get_pv_de_constitution_par_niveau()


## Le même apport, pour UN SEUL NIVEAU. Sert aussi à la montée de niveau, qui doit faire monter les PV
## ACTUELS du même montant, sinon le héros paraîtrait avoir perdu des PV.
func get_pv_de_constitution_par_niveau() -> int:
	var def_classe := get_definition_classe()
	if def_classe == null or not def_classe.pv_bonus_constitution:
		return 0
	return get_modificateur("constitution")


## Les niveaux que la race ajoute (`DefinitionRace.dv_race`) : ses dés de vie comptent comme des niveaux
## là où la Constitution se multiplie. Seul le NOMBRE de dés compte.
## Lue en direct sur la définition de la race. Ce n'est pas le niveau du personnage : ni ses tables de
## classe, ni ses capacités, ni le prix de sa montée ne bougent.
func get_niveaux_de_race() -> int:
	var def_race := get_definition_race()
	if def_race == null:
		return 0
	return DiceUtils.get_nombre_de_des(def_race.dv_race)


## Les dés de vie de la race, lancés : leur somme entre dans la BASE des PV, avec celle du dé de vie de
## la classe (voir `appliquer_definition_classe`). Écriture du moteur : « 4d8 », « 2d6+1d8 ».
##
## Ils suivent le réglage des PV de niveau 1 comme le dé de la classe (`Options.get_pv_max_niveau_1()`) :
## au maximum quand il le demande, lancés sinon.
## Affaire de CRÉATION : ces dés ne se relancent pas (la montée de niveau ne lance que celui de la classe,
## voir `augmenter_niveau`).
func lancer_les_des_de_vie_de_race() -> int:
	var def_race := get_definition_race()
	if def_race == null:
		return 0
	return maxi(0, DiceUtils.get_value(def_race.dv_race, Options.get_pv_max_niveau_1()))


## Ce qu'un personnage de roster reçoit en arrivant (voir `GameState.charger_guilde_initiale`) : ses PV
## pleins, et la règle de préparation de sa CLASSE.
##
## Un `.tres` de roster est un instantané : ce qui s'ajoute à la LECTURE (part de Constitution, bonus de
## PV de la race) n'y est pas écrit, et ce que la CLASSE dit aujourd'hui (`memorisation_requise`) peut
## avoir changé. Même geste que la création (`appliquer_definition_classe`), posé APRÈS la hissée du
## niveau de départ. Ce qui est cumulable ne se réécrit jamais au chargement.
func arriver_du_roster() -> void:
	var def_classe := get_definition_classe()
	if def_classe != null:
		memorisation_requise = def_classe.memorisation_requise
	arriver_plein()
	# Et ses sorts : la naissance et la montée de niveau donnent les sorts d'une classe, mais une fiche
	# écrite à la main (ou importée) traverse l'une sans l'autre et gardait le grimoire de son instantané.
	rattraper_les_sorts_manquants()
	# Et son signe de chance (d20 seulement), tiré en entrant en jeu comme pour une recrue du centre
	# d'entraînement. C'est ici parce que c'est le seul endroit de ce rattrapage (voir
	# `GameState.charger_guilde_initiale`).
	SignesDeChance.donner_a(self)


## Un personnage qui arrive quelque part entre PLEIN.
##
## Le maximum d'une fiche ne se stocke pas, il se LIT (`get_pv_max_totale` — niveau, Constitution, race,
## objets portés), alors qu'un modèle de roster est un INSTANTANÉ : une copie montée au niveau 5 gardait
## sinon l'écart de PV de l'instantané.
##
## Deux arrivées, une seule règle : la guilde de départ en jeu (`GameState.charger_guilde_initiale`, par
## `arriver_du_roster`) et un combattant préparé par l'arène (voir `combat_debug._fiche_preparee`).
## Inconditionnelle : un blessé volontaire se règle après l'arrivée, dans la boîte « PV » de l'atelier
## (voir `editeur_combattant`). Rend ce qui a été rendu.
func arriver_plein() -> int:
	var avant := pv_actuels
	pv_actuels = get_pv_max_totale()
	# Un arrivant à zéro PV se relève de fait : c'est la même prudence que la montée de niveau, qui fait suivre
	# l'état « Mort » (voir revenir_si_releve).
	revenir_si_releve(avant)
	return pv_actuels - avant


## Le bonus de PV par niveau de la race (`DefinitionRace.pv_bonus`), relu à chaque fois comme la part de
## Constitution : un niveau gagné ou une formule retouchée se voit aussitôt sur le maximum.
##
## Il passe par `Formules`, le point unique des formules : la formule connaît `niveau` et `demi_niveau`.
## `niveau_demande` sert à la MONTÉE de niveau, qui a besoin de la valeur d'ARRIVÉE avant que le niveau ne
## soit écrit (voir `augmenter_niveau`) ; -1 lit celui de la fiche.
func get_pv_bonus_de_race(niveau_demande: int = -1) -> int:
	var def_race := get_definition_race()
	if def_race == null:
		return 0
	var pour_niveau := niveau_demande if niveau_demande >= 0 else level
	return Formules.valeur(def_race.pv_bonus, pour_niveau)


## L'armure naturelle de la race (`DefinitionRace.classe_armure_naturelle`), relue à chaque fois comme son
## bonus de PV : une valeur retouchée se voit aussitôt, même sur un personnage déjà créé ou un monstre
## importé (qui n'appelle jamais `appliquer_race()`).
##
## Elle n'entre que dans la CA du d20 (voir la branche « classe_armure » de `get_stat_totale`). « 0 » veut
## dire que la race ne dit rien : c'est le défaut.
func get_classe_armure_de_la_race() -> int:
	var def_race := get_definition_race()
	if def_race == null:
		return 0
	return def_race.classe_armure_naturelle


## Réserve de MAGIE maximum. Le classeur du d100 l'appelle TP, le d20 MP : même chiffre, seul le nom
## affiché change (`GameConstants.get_nom_reserve_magie`).
func get_mp_max_totale() -> int:
	return maxi(0, get_stat_totale("mp_max"))


## SP maximum (la SECONDE réserve, voir `GameConstants.get_nom_reserve_sp`).
## À ne pas confondre avec la SAUVEGARDE de Vigueur (`FicheEntite.vigueur`), qui est une défense.
func get_sp_max_totale() -> int:
	return maxi(0, get_stat_totale("sp_max"))


## Calcule la résistance totale (%) à un type de dégâts donné.
##
## Seule grandeur défensive par type : négative elle aggrave, jusqu'à 100 % elle réduit, au-delà la cible
## SE NOURRIT de l'élément (voir `ReglesCombat.mitiger`). « Absorber » un élément, c'est le dépasser de 100.
##
## `categorie_de_la_source` et `matiere_de_la_source` sont les deux axes de ce qui frappe
## (`GameConstants.rarete_perce`, `Matiere`, `protection_percee`) : une source strictement supérieure à la
## protection l'ignore, une protection qui nomme les DEUX exige les DEUX, et le défaut ne perce rien. Le
## dictionnaire `resistances` et les résistances d'une RACE n'ont pas de catégorie et tiennent toujours ;
## celles d'un EFFET et d'un OBJET (`bonus_resistances`) en portent une. `EffectTarget.ER` couvre les cinq
## éléments et se franchit par `erlevel` (voir `_l_er_est_franchie`).
func get_resistance_totale(
	type_degat: GameConstants.TypeDegats,
	categorie_de_la_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN,
	matiere_de_la_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
) -> int:
	var total: int = resistances.get(type_degat, 0)

	# Les résistances de la RACE se lisent ici, en direct : ce qui vient de l'ESPÈCE se lit sur l'espèce, et le
	# dictionnaire de la fiche reste pour ce qui lui est PERSONNEL — un don, un objet, une malédiction (voir
	# l'équipement et `_modificateurs`).
	# La définition est cachée, pas rechargée : cette fonction est sur le chemin de chaque coup, et
	# `DefinitionsPersonnage.get_race` refabrique ses tables quand elles sont vides (voir `_definition_de_race`).
	var def_race := _definition_de_race()
	if def_race != null:
		total += int(def_race.resistances.get(type_degat, 0))
	
	# Équipement
	# La catégorie de l'objet est celle de sa protection : une source d'artefact traverse la résistance d'une
	# armure commune, l'inverse non. Un objet muet (AUCUN, le défaut du catalogue) ne se perce jamais.
	for item: FicheItem in equipement.values():
		if item != null and item.bonus_resistances.has(type_degat) \
				and not GameConstants.rarete_perce(categorie_de_la_source, item.rarete):
			total += item.bonus_resistances[type_degat]
			
	# La « ER n » de cette fiche est-elle franchie ? Question posée une seule fois pour ses deux lecteurs : les
	# effets qui visent ER (juste en dessous) et son propre champ `er` (après la boucle), comme `drlevel` pour
	# la DR. Une ER franchie ne compte pas d'un point, d'où qu'elle vienne.
	var er_franchie := _l_er_est_franchie(categorie_de_la_source)

	# États actifs (ex: Sort "Protection contre les éléments" -> ALL_RESISTANCES) et dons : une
	# peau de fer, une malédiction de famille, une bénédiction permanente.
	for modif in _modificateurs():
		var eff: EffetCapacite = modif.effet
		if eff == null:
			continue

		# La protection percée ne compte pas d'un point : c'est ici, une seule fois pour les quatre branches qui
		# suivent. Les deux axes de la protection sont ceux de son effet (`eff.rarete`,
		# `eff.matiere_qui_perce`), ceux de la source viennent de l'appelant ; `protection_percee` est la règle
		# unique — une protection qui ne se prononce sur aucun des deux n'est jamais percée.
		if GameConstants.protection_percee(
				categorie_de_la_source, matiere_de_la_source, eff.rarete, eff.matiere_qui_perce):
			continue

		var modificateur: int = modif.valeur
		if eff.cible_stat == GameConstants.EffectTarget.ALL_RESISTANCES:
			total += modificateur
		elif eff.cible_stat == GameConstants.EffectTarget.ABSORPTION:
			# L'absorption porte ses types, et ils sont OBLIGATOIRES : elle ne touche que ceux qu'elle NOMME —
			# c'est ce qui rend « Peau de flammes » au feu.
			# Elle lit la liste `types_degats_proteges` — la même que la RÉSISTANCE et l'IMMUNITE_TYPE_DEGATS —
			# et peut donc en nommer PLUSIEURS. Une liste VIDE n'absorbe RIEN.
			# « Absorption » s'écrit encore dans les données, mais elle ne dit plus qu'une chose : une résistance
			# AU-DELÀ de 100 % (+50 = +150, soit la moitié des dégâts bruts rendue en PV).
			if eff.types_degats_proteges.has(type_degat):
				total += signi(modificateur) * (100 + absi(modificateur))
		elif eff.cible_stat == GameConstants.EffectTarget.ER and not er_franchie \
				and type_degat in GameConstants.TYPES_ELEMENTAIRES:
			# ER est une catégorie, pas un type : elle couvre les CINQ éléments du d20 d'un coup
			# (`GameConstants.TYPES_ELEMENTAIRES`, la même liste que la « ER n » de la fiche) et son propre
			# `type_degats` n'est PAS lu. DR est l'autre catégorie, celle des trois types physiques, et elle
			# vit dans `get_reduction_totale` (des points, pas des pourcents).
			total += modificateur
		elif eff.cible_stat == GameConstants.EffectTarget.RESISTANCE:
			# La résistance aux types de l'effet : exactement la règle de l'absorption — elle ne touche que les
			# types qu'elle NOMME, et lit elle aussi la liste `types_degats_proteges` (les « Potion of …
			# Resistance » du catalogue nomment ainsi leur élément). Une liste VIDE ne protège de RIEN : à
			# écrire explicitement dans l'inspecteur.
			if eff.types_degats_proteges.has(type_degat):
				total += modificateur
		# Le cas DR n'est pas ici : une réduction de dégâts retire des POINTS, pas des pourcents. Il vit
		# dans `get_reduction_totale`, avec les types physiques.

	# La « ER n » de la fiche entre dans la même catégorie que les effets du dessus — les cinq éléments, en
	# pourcentage — et se franchit au niveau qu'annonce `erlevel`. Le champ brut `er`, et non
	# `get_stat_totale("er")` : les effets sont déjà comptés dans la boucle qui précède.
	if not er_franchie and type_degat in GameConstants.TYPES_ELEMENTAIRES:
		total += er
			
	return total


## La définition de la race de cette fiche — ou `null` (aucune race déclarée, ou une race absente des
## tables). Elle est CACHÉE, et c'est voulu : `get_resistance_totale` l'appelle à chaque coup, et
## `DefinitionsPersonnage.get_race` reconstruit ses tables quand elles sont vides. Le cache se vide de
## lui-même si la RACE change. Une race inconnue des tables n'est pas une erreur : la fonction rend `null`.
var _race_du_jeu: DefinitionRace = null
var _race_du_jeu_id: int = -1

func _definition_de_race() -> DefinitionRace:
	if race == GameConstants.Races.ALL:
		return null
	if _race_du_jeu == null or _race_du_jeu_id != int(race):
		_race_du_jeu = DefinitionsPersonnage.get_race(race)
		_race_du_jeu_id = int(race)
	return _race_du_jeu


## Calcule la réduction fixe de dégâts pour un type donné : des POINTS retirés au coup, jamais des
## pourcentages (ceux-là sont l'affaire de `get_resistance_totale`).
##
## C'est ici que vit le DR : un effet qui vise `EffectTarget.DR` — « Peau de fer », la réduction d'un
## mort-vivant — retire des points aux types PHYSIQUES (tranchant, perforant, contondant), comme le
## « DR 5 » du d20. Un DR NÉGATIF est une vulnérabilité : il AJOUTE des dégâts, comme une résistance
## négative.
## `categorie_source` et `matiere_source` franchissent la « DR n » de la fiche — par `drlevel` et `drmatiere`,
## les deux ensemble quand la DR annonce les deux (voir `_la_dr_est_franchie`) ; le défaut ne franchit rien.
## La RÉDUCTION d'un OBJET (`bonus_reductions`) suit la catégorie de l'OBJET.
func get_reduction_totale(
	type_degat: GameConstants.TypeDegats,
	categorie_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN,
	matiere_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
) -> int:
	var total: int = reduction.get(type_degat, 0)

	for item: FicheItem in equipement.values():
		if item != null and item.bonus_reductions.has(type_degat) \
				and not GameConstants.rarete_perce(categorie_source, item.rarete):
			total += item.bonus_reductions[type_degat]
	# La RÉDUCTION DE DÉGÂTS (DR) : le champ `dr` de la fiche et les effets qui le visent, que
	# `get_stat_totale` additionne déjà (voir `_la_dr_est_franchie`).
	if type_degat in [
		GameConstants.TypeDegats.TRANCHANT, GameConstants.TypeDegats.PERFORANT,
		GameConstants.TypeDegats.CONTONDANT] \
			and not _la_dr_est_franchie(categorie_source, matiere_source):
		total += get_stat_totale("dr")

	return total


## La « DR n » de cette fiche est-elle franchie ? — la question de `drlevel`, et le seul endroit où elle se
## pose (voir la doc du champ, qui dit ce que vaut son nombre).
##
## Le seuil est INCLUSIF (`>=`), à la différence de `GameConstants.rarete_perce` : le nombre NOMME le premier
## niveau qui franchit, c'est l'écriture du « DR n/magie » (`drlevel = MAGIQUE` ⇒ toute source au moins magique
## passe). `drlevel` à zéro — le défaut — veut dire « jamais franchie ».
## Elle porte les deux axes (`drlevel` ET `drmatiere`), avec un ET : chaque axe que la DR NOMME est une
## condition à remplir. La matière est une ÉGALITÉ (`matiere_perce`). Aucun des deux nommés ⇒ la DR n'est
## franchie par personne.
func _la_dr_est_franchie(
	categorie_source: GameConstants.Rarete,
	matiere_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
) -> bool:
	var par_la_rarete := drlevel > 0
	var par_la_matiere := drmatiere != GameConstants.Matiere.AUCUNE
	if not par_la_rarete and not par_la_matiere:
		return false
	if par_la_rarete and int(categorie_source) < drlevel:
		return false
	if par_la_matiere and not GameConstants.matiere_perce(matiere_source, drmatiere):
		return false
	return true


## La « ER n » de cette fiche est-elle franchie ? — la question de `erlevel`, pendant de
## `_la_dr_est_franchie` : même échelle (`GameConstants.Rarete`), même seuil inclusif, même zéro qui veut dire
## « jamais franchie ».
## Elle tient l'ER de la fiche ENTIÈRE — son champ `er` et les effets qui visent `EffectTarget.ER`, les deux
## endroits de `get_resistance_totale` qui l'interrogent. Les protections d'un OBJET ne passent pas par ici :
## elles suivent la catégorie de l'objet (`GameConstants.rarete_perce`).
func _l_er_est_franchie(categorie_source: GameConstants.Rarete) -> bool:
	if erlevel <= 0:
		return false
	return int(categorie_source) >= erlevel


# --- OUTILS INTERNES DE CORRESPONDANCE ---

func _string_vers_effect_target(nom_stat: String) -> GameConstants.EffectTarget:
	match nom_stat:
		"classe_armure": return GameConstants.EffectTarget.AC
		"force": return GameConstants.EffectTarget.FOR
		"dexterite": return GameConstants.EffectTarget.DEX
		"constitution": return GameConstants.EffectTarget.CON
		"intelligence": return GameConstants.EffectTarget.INT
		"sagesse": return GameConstants.EffectTarget.SAG
		"chance": return GameConstants.EffectTarget.LUC
		"degats": return GameConstants.EffectTarget.DEGATS
		"agilite": return GameConstants.EffectTarget.AGI
		"mental": return GameConstants.EffectTarget.MEN
		"stat_9": return GameConstants.EffectTarget.STAT_9
		"stat_10": return GameConstants.EffectTarget.STAT_10
		"vigueur": return GameConstants.EffectTarget.VIG
		"reflexe": return GameConstants.EffectTarget.REF
		"volonte": return GameConstants.EffectTarget.VOL
		"mr": return GameConstants.EffectTarget.MR
		# La résistance aux ÉTATS : le nom par lequel un effet BOOST/CURSE l'atteint (voir
		# `statuts_resistance`).
		"statuts_resistance": return GameConstants.EffectTarget.STATUTS_RESISTANCE
		# La vitesse en cases du plateau tactique : le nom par lequel un effet BOOST/CURSE l'atteint (voir
		# `get_vitesse_cases_totale`).
		"vitesse_cases": return GameConstants.EffectTarget.VITESSE_CASES
		# La résistance AU TYPE DE L'EFFET : un effet BOOST/CURSE l'atteint par ce nom (voir
		# `get_resistance_totale`, qui la lit avec son type de dégâts, comme l'absorption).
		"resistance": return GameConstants.EffectTarget.RESISTANCE
		# La dissimulation : le nom par lequel un effet BOOST/CURSE l'atteint (voir les états
		# « Flou » et « Dissimulation » du catalogue).
		"dissimulation": return GameConstants.EffectTarget.DISSIMULATION
		"sr": return GameConstants.EffectTarget.SR
		# DR est une réduction PLATE (des points), ER une résistance en pourcentage : voir
		# `get_reduction_totale` et `get_resistance_totale`.
		"dr": return GameConstants.EffectTarget.DR
		"er": return GameConstants.EffectTarget.ER
		# Le DD des sorts et l'attaque des sorts : les deux valeurs magiques de la fiche, lues comme des
		# statistiques (voir `EffetCapacite.get_dd`, `FicheCapacite.get_attaque_de_sort`), donc qu'un don,
		# un objet ou un état peut modifier (et que la fatigue abaisse, voir `CIBLES_DE_JET`).
		"dd": return GameConstants.EffectTarget.DD
		"attaque_sort": return GameConstants.EffectTarget.ATTAQUE_SORT
		# Le « dispel check » de la levée d'états : un don, un objet ou un état l'atteint par ce nom, même
		# patron que le DD et l'attaque des sorts.
		"jet_de_levee": return GameConstants.EffectTarget.JET_DE_LEVEE
		# Les deux grandeurs de l'édition : le « caster level bonus » du 3e (le NIVEAU du lanceur) et le
		# « slot scaling bonus » du 5e (la PUISSANCE d'un sort, pas l'emplacement payé). Elles se lisent comme
		# des statistiques.
		"niveau_de_lanceur": return GameConstants.EffectTarget.NIVEAU_DE_LANCEUR
		"bonus_de_scaling": return GameConstants.EffectTarget.BONUS_DE_SCALING
		# La pénétration des sorts : c'est par ce nom que `get_stat_totale` la trouve, et par
		# cette cible qu'un effet BOOST/CURSE peut la modifier.
		"penetration_sorts": return GameConstants.EffectTarget.PEN
		# Les quatre dérivées du d100 : un pouvoir peut renforcer l'Attaque sans toucher à la
		# Force (c'est ce que déclarent EffAtt / EffBon / EffDef du classeur).
		"attaque": return GameConstants.EffectTarget.ATTAQUE
		"magie": return GameConstants.EffectTarget.MAGIE
		"defense": return GameConstants.EffectTarget.DEFENSE
		"mdf": return GameConstants.EffectTarget.MDF
		# Les compétences : un don peut les viser comme une caractéristique — et elles sont
		# TOUTES dans la table, la liste commune comprise (voir GameConstants.COMPETENCES).
		"crochetage": return GameConstants.EffectTarget.CROCHETAGE
		"desamorcage": return GameConstants.EffectTarget.DESAMORCAGE
		"perception": return GameConstants.EffectTarget.PERCEPTION
		"athletisme": return GameConstants.EffectTarget.ATHLETISME
		"acrobaties": return GameConstants.EffectTarget.ACROBATIES
		"discretion": return GameConstants.EffectTarget.DISCRETION
		"investigation": return GameConstants.EffectTarget.INVESTIGATION
		"connaissances": return GameConstants.EffectTarget.CONNAISSANCES
		"medecine": return GameConstants.EffectTarget.MEDECINE
		"survie": return GameConstants.EffectTarget.SURVIE
		"personnalite": return GameConstants.EffectTarget.PERSONNALITE
		# L'initiative, le nombre d'attaques et les trois MAXIMUMS des réserves : un effet peut les viser
		# comme le reste.
		"initiative": return GameConstants.EffectTarget.INITIATIVE
		"nb_attaques": return GameConstants.EffectTarget.NB_ATTAQUES
		# Les réserves d'actions du tour : même lecture que partout — la fiche est la BASE, les effets s'y
		# ajoutent (voir get_actions_max_totales / get_actions_mineures_max_totales).
		"actions": return GameConstants.EffectTarget.ACTIONS
		"actions_mineures": return GameConstants.EffectTarget.ACTIONS_MINEURES
		"attaques_main_secondaire": return GameConstants.EffectTarget.ATTAQUES_MAIN_SECONDAIRE
		"penalite_main_secondaire": return GameConstants.EffectTarget.PENALITE_MAIN_SECONDAIRE
		"pv_max": return GameConstants.EffectTarget.PV_MAX
		"mp_max": return GameConstants.EffectTarget.MP_MAX
		"sp_max": return GameConstants.EffectTarget.SP_MAX
		# « emplacements_sorts » n'est pas ici, volontairement : un total n'a pas de niveau, et c'est le
		# niveau qui décide (`get_slots_max(niveau)` lit les modificateurs lui-même).
		# « AUCUN APPORT » a deux orthographes, et les deux mènent ici : la chaîne VIDE (ce que portent les
		# .tres déjà écrits quand une colonne du classeur est à « Nul ») et le mot « aucun », sélectionnable
		# dans la liste déroulante. AUCUN ne lit aucune statistique : `get_stat_totale` rend 0.
		"", "aucun": return GameConstants.EffectTarget.AUCUN
		# Le repli est AUCUN, le vrai neutre : un nom de statistique inconnu de cette table n'est lu par
		# aucun total (voir `_vise_la_stat`, qui refuse de le faire correspondre à quoi que ce soit). Un
		# repli sur HP ferait se déverser sur les PV tout effet qui vise une statistique inconnue.
		_: return GameConstants.EffectTarget.AUCUN

func _est_caracteristique(cible: GameConstants.EffectTarget) -> bool:
	return cible in [
		GameConstants.EffectTarget.FOR, GameConstants.EffectTarget.DEX,
		GameConstants.EffectTarget.CON, GameConstants.EffectTarget.INT,
		GameConstants.EffectTarget.SAG, GameConstants.EffectTarget.LUC,
		GameConstants.EffectTarget.AGI, GameConstants.EffectTarget.MEN,
		GameConstants.EffectTarget.STAT_9, GameConstants.EffectTarget.STAT_10
	]

func _est_sauvegarde(cible: GameConstants.EffectTarget) -> bool:
	return cible in [
		GameConstants.EffectTarget.VIG, GameConstants.EffectTarget.REF,
		GameConstants.EffectTarget.VOL
	]

## Ce qu'un personnage FAIT, par opposition à ce qu'il EST : les jets de dés et les valeurs qu'on leur
## oppose. C'est ce que vise « tous les jets » (`EffectTarget.TOUS_JETS`), le malus d'action de la fatigue
## par exemple. On y trouve l'attaque des deux systèmes (et des sorts), la Magie du d100, les défenses (CA
## du d20, Déf et Mdf du d100, ses trois sauvegardes), l'initiative, les dégâts, le DD des sorts et des
## capacités, et les ONZE compétences (voir `get_bonus_competence`).
##
## Ni la dissimulation ni la pénétration des sorts (des défenses qu'on oppose au personnage, pas des
## gestes), ni une caractéristique (voir `_est_caracteristique`), ni une réserve, un emplacement de sorts
## ou une résistance : ce ne sont pas des jets. Un dictionnaire, pas une liste : la question est posée à
## chaque lecture de statistique dès qu'un état est posé (voir `_vise_la_stat`).
const CIBLES_DE_JET := {
	GameConstants.EffectTarget.ATTAQUE: true,
	GameConstants.EffectTarget.MAGIE: true,
	GameConstants.EffectTarget.DEFENSE: true,
	GameConstants.EffectTarget.MDF: true,
	GameConstants.EffectTarget.AC: true,
	GameConstants.EffectTarget.VIG: true,
	GameConstants.EffectTarget.REF: true,
	GameConstants.EffectTarget.VOL: true,
	GameConstants.EffectTarget.INITIATIVE: true,
	GameConstants.EffectTarget.DEGATS: true,
	GameConstants.EffectTarget.DD: true,
	GameConstants.EffectTarget.ATTAQUE_SORT: true,
	# Le jet de la levée d'états est un GESTE comme les autres : le « dispel check » subit donc le malus
	# d'action de la fatigue. Le « slot level », lui, n'en est pas : il ne se jette pas, il se compte.
	GameConstants.EffectTarget.JET_DE_LEVEE: true,
	GameConstants.EffectTarget.CROCHETAGE: true,
	GameConstants.EffectTarget.DESAMORCAGE: true,
	GameConstants.EffectTarget.PERCEPTION: true,
	GameConstants.EffectTarget.ATHLETISME: true,
	GameConstants.EffectTarget.ACROBATIES: true,
	GameConstants.EffectTarget.DISCRETION: true,
	GameConstants.EffectTarget.INVESTIGATION: true,
	GameConstants.EffectTarget.CONNAISSANCES: true,
	GameConstants.EffectTarget.MEDECINE: true,
	GameConstants.EffectTarget.SURVIE: true,
	GameConstants.EffectTarget.PERSONNALITE: true,
}


func _est_jet(cible: GameConstants.EffectTarget) -> bool:
	return CIBLES_DE_JET.has(cible)

func get_toutes_capacites() -> Array[FicheCapacite]:
	var liste := capacites_innées.duplicate()
	liste.append_array(grimoire_sorts)
	for item: FicheItem in equipement.values():
		if item != null:
			for cap in item.capacites_octroyees:
				if not liste.has(cap):
					liste.append(cap)
	return liste


## L'OBJET QUI OCTROIE UNE CAPACITÉ, s'il vient d'un objet porté : c'est lui qui porte les charges,
## la recharge journalière et la chance de casse de ses pouvoirs (voir FicheItem). Rend null pour
## une capacité innée, un sort de grimoire, un don, une compétence.
func get_objet_octroyant(cap: FicheCapacite) -> FicheItem:
	if cap == null:
		return null
	for item: FicheItem in equipement.values():
		if item != null and item.capacites_octroyees.has(cap):
			return item
	return null


## L'INDEX d'une capacité dans les pouvoirs octroyés d'un objet : c'est lui qui relie les trois
## tableaux de charges de FicheItem (`power_charges[index]`, `power_daily_recharge[index]`,
## `power_break_chance_on_use[index]`). -1 si cet objet ne l'octroie pas.
func get_index_octroye(item: FicheItem, cap: FicheCapacite) -> int:
	if item == null or cap == null:
		return -1
	return item.capacites_octroyees.find(cap)


## La charge d'un pouvoir octroyé se dépense ici — et l'objet peut CASSER à cet usage, contrepartie du
## pouvoir qu'il donne. La règle vit dans l'objet (voir `FicheItem.payer_le_pouvoir`) : lui seul connaît ses
## régimes, sa réserve et ses compteurs. Ici on lui demande de payer, et on range ce qu'il a à dire.
func _depenser_charge_octroyee(cap: FicheCapacite) -> void:
	var objet := get_objet_octroyant(cap)
	if objet == null:
		return
	var index := get_index_octroye(objet, cap)
	if index < 0:
		return
	_ranger_le_paiement_de_l_objet(objet, objet.payer_le_pouvoir(index))


## Ce que l'objet a à dire après avoir payé : sa phrase part dans la file de la fiche (le journal la montre
## sans qu'aucun écran ait à s'en occuper), et un objet DÉTRUIT quitte le personnage. Seul endroit qui
## interprète le compte rendu d'un paiement : les deux chemins y passent, un objet se comporte pareil partout.
func _ranger_le_paiement_de_l_objet(objet: FicheItem, compte_rendu: Dictionary) -> void:
	if objet == null:
		return
	var phrase := str(compte_rendu.get("phrase", ""))
	if not phrase.is_empty():
		messages_a_annoncer.append(phrase)
	if bool(compte_rendu.get("detruit", false)):
		detruire_objet(objet)


## « Casser » un pouvoir, pas l'objet : l'exemplaire porté par un personnage est une COPIE
## (`FicheItem.creer_copie`), donc retirer le pouvoir de sa liste suffit — l'objet garde ses dégâts, ses
## bonus et ses autres pouvoirs, et perd celui-là définitivement.
## La règle vit dans l'objet (voir `FicheItem.briser_le_pouvoir`).
func casser_pouvoir_octroye(objet: FicheItem, index: int) -> String:
	if objet == null:
		return ""
	return objet.briser_le_pouvoir(index)


## La file des phrases que la fiche a à dire, hors d'un retour de fonction : le combat la vide juste avant
## d'écrire sa ligne de journal, donc la phrase rejoint l'action qui l'a produite. Même contrat que
## `appliquer_statut()`, qui REND ses phrases — ici l'appelant (`payer_cout`) rend déjà un booléen.
var messages_a_annoncer: Array[String] = []


## Vide la file et la rend : à appeler quand on peut écrire au journal.
func vider_messages() -> Array[String]:
	var phrases := messages_a_annoncer.duplicate()
	messages_a_annoncer.clear()
	return phrases


## Le jour qui passe regarde ce que les objets ont à regagner : leur RÉSERVE (`daily_recharge`) et chacun
## de leurs POUVOIRS octroyés (`power_daily_recharge`). Les deux lisent la même échelle :
##
##   • « -1 »          : on recharge TOUT (la réserve remonte à son plafond tiré, un pouvoir à son N) ;
##   • « 0 » ou vide   : rien ne revient — l'usage est limité, un point c'est tout ;
##   • « 3 », « 1d3+1 »: on en regagne autant (l'aléatoire se relance chaque jour).
##
## Le plafond d'un pouvoir est le N TIRÉ à la création de l'exemplaire (`plafond_des_pouvoirs`), non la
## déclaration : sans lui, une baguette « 1d4 » se rechargerait à l'infini.
func recharger_pouvoirs_octroyes() -> Array[String]:
	var logs: Array[String] = []
	for item: FicheItem in equipement.values():
		if item == null:
			continue
		# 1. LA RÉSERVE DE L'OBJET, d'abord : c'est elle que les pouvoirs du régime « 0 » dépensent.
		if item.charges_plafond > 0:
			var gagnees := _gain_du_jour(item.daily_recharge, item.charges_plafond)
			if gagnees > 0 and item.charges_actuelles < item.charges_plafond:
				var avant_reserve := item.charges_actuelles
				item.charges_actuelles = mini(item.charges_actuelles + gagnees, item.charges_plafond)
				logs.append(Traduction.texte("ENTITE_RECHARGER_POUVOIRS_OCTROYES_TEXT_GAGNEES") % [
					item.get_nom_affiche(), item.charges_actuelles - avant_reserve, item.charges_actuelles
				])
		# 2. PUIS CHAQUE POUVOIR, selon son régime de recharge.
		for i in range(item.capacites_octroyees.size()):
			var regime := item.get_regime_de_pouvoir(i)
			if regime <= 0:
				continue  # à volonté : rien à recharger ; la réserve : rechargée juste au-dessus
			var plafond := regime
			if i < item.plafond_des_pouvoirs.size() and item.plafond_des_pouvoirs[i] > 0:
				plafond = item.plafond_des_pouvoirs[i]
			var gagnees_pouvoir := _gain_du_jour(item.power_daily_recharge[i], plafond)
			if gagnees_pouvoir <= 0 or i >= item.usages_restants.size():
				continue
			var avant := item.usages_restants[i]
			item.usages_restants[i] = mini(avant + gagnees_pouvoir, plafond)
			if item.usages_restants[i] != avant:
				logs.append(Traduction.texte("ENTITE_RECHARGER_POUVOIRS_OCTROYES_TEXT_RECHARGE_USAGE") % [
					item.get_nom_affiche(), item.usages_restants[i] - avant,
					item.capacites_octroyees[i].nom, item.usages_restants[i],
				])
	return logs


## Ce qu'une formule de recharge rend pour ce jour, dans les trois régimes : la réserve et les pouvoirs y
## passent tous les deux, pour qu'une seule échelle veuille dire une seule chose.
## `plafond` est ce à quoi « -1 » revient : la réserve de l'objet, ou le N tiré du pouvoir.
func _gain_du_jour(formule: String, plafond: int) -> int:
	var texte := formule.strip_edges()
	if texte.is_empty():
		return 0
	var valeur := Formules.valeur(texte, 0)
	if valeur < 0:
		return maxi(0, plafond)
	return valeur


## ==============================================================================
## COÛT DES CAPACITÉS (mana, SP, emplacements de sorts, usages, à volonté)
## ==============================================================================
# La mécanique de magie vient de la DONNÉE, jamais d'un réglage global : chaque
# capacité déclare son FicheCapacite.cost. Un mage peut donc dépenser des emplacements
# de sorts, un prêtre du mana, un voleur des SP et un monstre lancer à volonté
# dans la même partie. Tout le reste du jeu passe par les fonctions ci-dessous.

## Les pouvoirs réactifs des objets portés : ceux qui partent quand le porteur est TOUCHÉ par une attaque,
## ou CIBLÉ par une capacité ennemie (voir `FicheItem`).
##
## Les objets ÉQUIPÉS seulement : ce qu'on a dans le sac ne riposte pas, comme il ne gêne pas (voir
## `get_penalite_armure`). Aucun contrôle de coût ici : `peut_lancer` puis `payer_cout` décident à l'instant
## du déclenchement. Cette fonction ne fait que dire CE QU'ON PORTE.
func get_capacites_reactives(par_capacite: bool) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for objet: FicheItem in equipement.values():
		if objet == null:
			continue
		var porteuses: Array[FicheCapacite] = (
			objet.capacites_quand_cible if par_capacite else objet.capacites_quand_touche
		)
		for cap in porteuses:
			if cap != null:
				liste.append(cap)
	return liste


## Les ripostes à déclencher quand on est TOUCHÉ par une attaque (« touché même avec 0 dégât »).
func get_capacites_quand_touche() -> Array[FicheCapacite]:
	return get_capacites_reactives(false)


## Les ripostes à déclencher quand on est CIBLÉ par une capacité ennemie.
func get_capacites_quand_cible() -> Array[FicheCapacite]:
	return get_capacites_reactives(true)


## Toutes les capacités connues (innées, grimoire, objets portés, talents de classe ET DE RACE,
## compétences et dons).
##
## À utiliser pour AFFICHER ; pour savoir ce qui est LANÇABLE, voir get_capacites_utilisables(),
## et pour ce qui MODIFIE le personnage en permanence, get_capacites_passives().
func get_capacites_connues() -> Array[FicheCapacite]:
	var liste := get_toutes_capacites()
	# Les conteneurs que `get_toutes_capacites()` ne couvre pas : un don ou un talent de race est une
	# capacité connue au même titre qu'un sort du grimoire.
	for conteneur: Array[FicheCapacite] in [talents_classe, talents_race, competences, dons]:
		for cap in conteneur:
			if cap != null and not liste.has(cap):
				liste.append(cap)
	return liste


## Capacités réellement lançables maintenant (réserves suffisantes, sort préparé...). C'est ce que l'IA et
## l'interface doivent utiliser pour ne proposer que du possible.
##
## C'est le `type` qui décide, PAS le conteneur : un don ACTIF — le souffle d'un dragonborn — se lance comme
## un sort et doit donc y être. Seules les capacités PASSIVES sont écartées.
## Les RITUELS n'y sont pas non plus (voir `FicheCapacite.est_utilisable_en_combat`) : cette liste est celle
## des actions d'un combat. Voir `get_capacites_connues()` pour l'affichage et `get_capacites_de_camp()`.
func get_capacites_utilisables() -> Array[FicheCapacite]:
	var utilisables: Array[FicheCapacite] = []
	for cap in get_capacites_connues():
		if cap.type != GameConstants.TypeCapacite.ACTIF or not cap.est_utilisable_en_combat():
			continue
		if peut_lancer(cap):
			utilisables.append(cap)
	return utilisables


## Ce que la liste d'actions du combat montre : les capacités ACTIVES qui se lancent en combat — ni les
## passives, ni les RITUELS, qui restent sur la fiche au camp (`FicheCapacite.est_utilisable_en_combat`) —
## et celles qu'on ne peut pas payer que si `GameConstants.AFFICHER_LES_CAPACITES_INUTILISABLES` le
## demande : grisées, elles disent pourquoi une action manque ; masquées, la liste ne propose que ce qui
## part. À ne pas confondre avec `get_capacites_utilisables()`, le verrou de l'IA, qui ne rend jamais une
## capacité impayable quel que soit le réglage.
##
## `sans_les_objets` — pour un écran qui a déjà une liste d'objets à côté : le combat classique montre deux
## listes, et un pouvoir porté par un objet y figurait deux fois. On n'écarte que ce que la liste d'objets
## sert déjà : la capacité n'est retirée que si elle n'existe PAS sur la fiche elle-même — un sort que le
## personnage connaît ET qu'un bâton porte reste dans sa liste.
func get_capacites_a_proposer_en_combat(sans_les_objets: bool = false) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	var propres: Array[FicheCapacite] = get_capacites_propres()
	for cap in get_capacites_connues():
		if cap.type != GameConstants.TypeCapacite.ACTIF or not cap.est_utilisable_en_combat():
			continue
		# Les aptitudes ont leur propre menu : l'exclusion est ici, et pas dans un écran, parce que cette
		# fonction est ce que les DEUX écrans lisent pour leurs sorts (la liste du classique, le menu du
		# plateau) — une aptitude y ferait doublon avec le menu « Compétences & Aptitudes ».
		if cap.est_une_aptitude():
			continue
		if sans_les_objets and not propres.has(cap):
			continue
		if not GameConstants.AFFICHER_LES_CAPACITES_INUTILISABLES and not peut_lancer(cap):
			continue
		liste.append(cap)
	return liste


## Les capacités que la fiche porte elle-même : son grimoire, ses sorts innés, ses dons, ses talents, ses
## compétences — tout ce qui n'existe pas parce qu'un objet le donne. Face « propres » de
## `get_capacites_connues()`, à montrer à un écran qui a déjà une liste d'objets (voir
## `get_capacites_a_proposer_en_combat`, `sans_les_objets`).
## L'équipement n'est pas une source ici : un pouvoir de bâton reste un pouvoir de bâton, même porté.
func get_capacites_propres() -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for conteneur: Array[FicheCapacite] in [
		capacites_innées, grimoire_sorts, talents_classe, talents_race, competences, dons
	]:
		for cap in conteneur:
			if cap != null and not liste.has(cap):
				liste.append(cap)
	return liste


## Les capacités que la fiche peut lancer AU CAMP (dans le donjon, hors des combats) : soins, bénédictions,
## restauration de mana, délivrance — la section « sorts de camp » de la fiche de personnage.
##
## La règle est écrite sur la CAPACITÉ (`FicheCapacite.est_utilisable_au_camp`) et nulle part ailleurs : un
## sort de soin s'y trouve parce qu'il se lance AUSSI au camp, un RITUEL parce qu'il ne se lance QUE là.
##
## Contrairement à `get_capacites_utilisables()`, celle-ci ne demande PAS `peut_lancer()` : au camp on
## propose le sort et on laisse le bouton éteint si la réserve manque (le repos la rend).
## Un sort qui exige la préparation n'y est pas tant qu'il n'est pas préparé (`memorisation_requise`).
func get_capacites_de_camp() -> Array[FicheCapacite]:
	var sorts: Array[FicheCapacite] = []
	for cap in get_capacites_connues():
		if cap.type != GameConstants.TypeCapacite.ACTIF:
			continue
		if memorisation_requise and not est_memorise(cap):
			continue
		if cap.est_utilisable_au_camp():
			sorts.append(cap)
	return sorts


## Ce que le sac peut servir (la colonne « OnUse » du classeur, lue par `FicheItem.capacite_utilisation`) :
## une entrée par COUPLE (objet, capacité) — c'est la CAPACITÉ que le joueur lance, l'objet n'étant que son
## moyen. Ces pouvoirs ne sont pas dans `get_capacites_connues()`, qui ne regarde que les objets PORTÉS :
## un consommable ne s'équipe pas (« OnUse » reste au sac, emplacement AUCUN).
##
## `au_camp` : la même chose HORS COMBAT — une potion de soin s'y boit, un pouvoir de combat n'y sert à
## rien, un RITUEL ne sert QUE là (voir `FicheCapacite.est_utilisable_au_camp`). Les trois filtres sont
## ceux de la liste des sorts : capacité ACTIVE, utilisable à l'endroit demandé, coût payable par l'objet
## (voir `_capacite_payable_par_un_objet`). Une ligne par POUVOIR servable, que l'objet soit au sac ou
## porté ; une pile identique ne fait qu'une ligne (« ×3 », voir `Combat._libelle_objet`).
func get_utilisations_disponibles(au_camp: bool = false) -> Array[Dictionary]:
	var utilisations: Array[Dictionary] = []
	var vues: Array[String] = []
	# Le SAC ET L'ÉQUIPEMENT, dans cet ordre : un objet porté n'est pas « ailleurs », il est sur soi.
	var sources: Array[FicheItem] = []
	for item: FicheItem in inventaire:
		if item != null:
			sources.append(item)
	for item: FicheItem in equipement.values():
		if item != null:
			sources.append(item)
	for item: FicheItem in sources:
		for cap: FicheCapacite in get_pouvoirs_de_l_objet(item):
			if not peut_utiliser_objet(item, cap, au_camp):
				continue
			var marque := "%s|%s" % [_cle_d_un_objet(item), cap.get_identifiant()]
			if vues.has(marque):
				continue
			vues.append(marque)
			utilisations.append({ "objet": item, "capacite": cap })
	return utilisations


## Vrai si CET objet a le droit de servir MAINTENANT : il est SUR SOI (au sac ou porté — un bâton en main
## sert ses pouvoirs comme une potion du sac), la capacité est bien la sienne, et elle passe les trois
## filtres de `get_utilisations_disponibles()`. `au_camp` dit de quel côté on se place :
## `est_utilisable_en_combat` ou `est_utilisable_au_camp`.
func peut_utiliser_objet(item: FicheItem, cap: FicheCapacite, au_camp: bool = false) -> bool:
	if item == null or cap == null:
		return false
	if not (inventaire.has(item) or est_equipe(item)):
		return false
	var permis := cap.est_utilisable_au_camp() if au_camp else cap.est_utilisable_en_combat()
	if cap.type != GameConstants.TypeCapacite.ACTIF or not permis:
		return false
	# Deux sortes de pouvoirs, deux façons de payer : la capacité D'UTILISATION (le sort d'un parchemin,
	# l'effet d'une potion), payée par `_capacite_payable_par_un_objet` ; et un pouvoir OCTROYÉ, qu'il ne
	# sert que PORTÉ (les trois sorts d'un bâton), payé par `peut_lancer` avec lui comme porteur.
	if item.capacite_utilisation.has(cap):
		return _capacite_payable_par_un_objet(item, cap)
	if est_equipe(item) and item.capacites_octroyees.has(cap):
		return peut_lancer(cap, 0, item)
	return false


## Les pouvoirs qu'un objet peut servir : ses capacités D'UTILISATION (le sort écrit sur un parchemin,
## l'effet d'une potion) et, pour un objet PORTÉ, ses capacités OCTROYÉES — ce qu'il DONNE à son porteur.
## Les octroyées ne comptent que portées (voir `get_toutes_capacites`, `get_objet_octroyant`).
## Elle sert aussi à nommer ce qu'on choisit : un objet qui en porte plusieurs fait plusieurs lignes, et
## l'écran a besoin de savoir combien pour dire le nom du pouvoir (voir `Combat._libelle_objet`).
func get_pouvoirs_de_l_objet(item: FicheItem) -> Array[FicheCapacite]:
	var pouvoirs: Array[FicheCapacite] = []
	if item == null:
		return pouvoirs
	for cap: FicheCapacite in item.capacite_utilisation:
		if cap != null and not pouvoirs.has(cap):
			pouvoirs.append(cap)
	if est_equipe(item):
		for cap: FicheCapacite in item.capacites_octroyees:
			if cap != null and not pouvoirs.has(cap):
				pouvoirs.append(cap)
	return pouvoirs


## L'objet paie son pouvoir, et le personnage ne paie rien : l'objet paie à sa place (voir
## `FicheItem.peut_payer_la_capacite`), et une capacité garde donc SON coût réel — un parchemin portant un
## vrai sort ne fait plus payer l'emplacement ni le mana du buveur.
##
## Le coût n'est regardé que pour l'objet qui n'a RIEN à donner (ni réserve, ni disparition) : là
## seulement, un pouvoir gratuit (NONE, ATWILL) garde sa place.
func _capacite_payable_par_un_objet(item: FicheItem, cap: FicheCapacite) -> bool:
	if item != null and item.peut_payer_la_capacite(cap):
		return true
	var cout := get_cout_effectif(cap)
	return cout == GameConstants.AbilityCost.NONE or cout == GameConstants.AbilityCost.ATWILL


## L'objet détruit par sa propre réserve (voir `FicheItem.detruire_si_vide`) quitte le personnage, d'où
## qu'il soit : du SAC (un consommable) ou d'un EMPLACEMENT (la baguette qui se consume à sec).
## Un objet PORTÉ doit passer par `_definir_slot`, seul à retirer aussi l'état que la pièce donnait.
func detruire_objet(item: FicheItem) -> bool:
	if item == null:
		return false
	for slot in equipement.keys():
		if equipement.get(slot) == item:
			_definir_slot(slot, null)
			return true
	return epuiser_objet(item)


## L'usage d'un objet est payé par l'objet : un consommable s'épuise, donc l'exemplaire quitte le sac
## (voir `FicheItem.est_consommable`). Rend vrai quand l'objet a bel et bien quitté le sac.
func epuiser_objet(item: FicheItem) -> bool:
	if item == null or not item.est_consommable():
		return false
	var rang := inventaire.find(item)
	if rang < 0:
		return false
	inventaire.remove_at(rang)
	return true


## Combien de fois cet objet est au sac : le nombre d'exemplaires IDENTIQUES (« une pile de potions »),
## et non celui des objets qui lui ressemblent — voir `_cle_d_un_objet`, qui porte la règle.
func get_exemplaires_de(objet: FicheItem) -> int:
	if objet == null:
		return 0
	var cle := _cle_d_un_objet(objet)
	var total := 0
	for item: FicheItem in inventaire:
		if item != null and _cle_d_un_objet(item) == cle:
			total += 1
	return total


## L'identité d'un objet, pour savoir s'il s'empile. Deux exemplaires sont « les mêmes » quand ils sont le
## MÊME OBJET DU CATALOGUE : c'est son identifiant qui le dit, et lui seul.
##
## Surtout pas son FICHIER : deux copies du même objet arrivent par des chemins différents (menu de debug,
## événement de voyage, coffre) et l'une peut perdre son chemin de fichier en route. Le chemin ne sert donc
## que de SECOURS, pour un objet sans identifiant. Un objet écrit à la main (ni identifiant, ni fichier)
## reste unique par nature : c'est son INSTANCE.
func _cle_d_un_objet(objet: FicheItem) -> String:
	if not objet.id.is_empty():
		return "id:" + objet.id
	if not objet.resource_path.is_empty():
		return objet.resource_path
	return "instance:%d" % objet.get_instance_id()


## Vrai si CETTE fiche porte la capacité comme une ATTAQUE DE BASE : la capacité peut le déclarer (voir
## `FicheCapacite.basic_attack`), et la fiche peut le dire autrement (`attaque_de_base_capacites`) — c'est
## le SEUL lecteur de la règle.
## Une entrée du dictionnaire est la parole du PORTEUR, vrai comme faux (un même « Attack » partagé par
## plusieurs monstres n'est une attaque de base que pour ceux dont le classeur le dit) ; absente, c'est le
## drapeau de la capacité qui décide.
func est_attaque_de_base(cap: FicheCapacite) -> bool:
	if cap == null:
		return false
	var surcharge: Variant = attaque_de_base_capacites.get(cap.get_identifiant(), null)
	if surcharge == null:
		return cap.basic_attack
	return bool(surcharge)


## Les attaques de base de la fiche : ses capacités connues qu'elle porte comme telles (voir
## `est_attaque_de_base`) et qu'elle peut frapper MAINTENANT. L'attaque par défaut de la fiche
## (`attaquer_avec_arme`) ne sert plus qu'aux monstres les plus simples.
##
## L'ordre est celui de `get_capacites_connues()`, donc stable d'un tour à l'autre : c'est lui qui donne
## son tour de passage à chaque attaque dans une salve (voir `get_attaque_de_base`).
## Une attaque de base se lance en combat : une capacité de RITUEL (voir `FicheCapacite.rituel`) n'a rien à
## faire dans une salve.
func get_attaques_de_base() -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for cap in get_capacites_connues():
		if cap == null or not est_attaque_de_base(cap):
			continue
		if cap.type != GameConstants.TypeCapacite.ACTIF or not cap.est_utilisable_en_combat():
			continue
		if peut_lancer(cap):
			liste.append(cap)
	return liste


## L'attaque de base du `coup`-ième coup d'une salve, prise À TOUR DE RÔLE : une multiattaque montre ainsi
## TOUTES les attaques de la créature au lieu de répéter la même.
## Rend null quand la fiche n'en déclare aucune : l'appelant frappe alors de son attaque par défaut.
func get_attaque_de_base(coup: int) -> FicheCapacite:
	var attaques := get_attaques_de_base()
	if attaques.is_empty():
		return null
	return attaques[posmod(coup, attaques.size())]


## Les capacités PASSIVES du personnage : celles qui ne se lancent pas mais le MODIFIENT en permanence.
## C'est la fiche qui les applique (voir `_modificateurs`), jamais le combat.
## Elles se reconnaissent à leur `type`, et à rien d'autre : un don peut être actif ou passif, ce n'est
## pas le conteneur où il est rangé qui décide de son usage. Pour ce qu'il POSSÈDE, voir
## `get_dons_et_talents()`.
func get_capacites_passives() -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for cap in get_capacites_connues():
		if cap.type == GameConstants.TypeCapacite.PASSIF:
			liste.append(cap)
	return liste


## Les DONS et TALENTS du personnage : ce qu'il tient de son ESPÈCE ou de son MÉTIER plutôt que de son
## grimoire — la même chose rangée dans `dons`, `talents_classe` et `talents_race`. Un don peut être
## PASSIF (la résistance au poison d'un nain) ou ACTIF (le souffle d'un dragonborn, qui se lance et se
## paie comme un sort).
## Cette liste sert à MONTRER ce qu'il possède : `get_capacites_passives()` dit ce qui s'applique en
## permanence, `get_capacites_utilisables()` ce qui se lance — un don peut figurer dans les deux vues.
func get_dons_et_talents() -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for conteneur: Array[FicheCapacite] in [dons, talents_classe, talents_race]:
		for cap in conteneur:
			if cap != null and not liste.has(cap):
				liste.append(cap)
	return liste


## Vrai si un état en cours FERME LA MAGIE (le « Sceau » de Seals) : les capacités payantes ne
## partent plus, celles qui ne coûtent rien (coups, dons innés, potions) continuent.
func est_empeche_de_magie() -> bool:
	for id in get_statuts_actifs():
		var statut := Statuts.get_statut(id)
		if statut != null and statut.bloque_magie:
			return true
	return false


## Le système de coût effectif d'une capacité : la FICHE peut surcharger celui de la capacité (voir
## cout_capacites), sinon c'est la capacité qui décide.
## Tout passe par ici (moteur, fiche du personnage, camp, combat) : seul endroit qui sait qu'un pouvoir
## PARTAGÉ peut se payer autrement selon qui le lance.
func get_cout_effectif(cap: FicheCapacite) -> GameConstants.AbilityCost:
	if cap == null:
		return GameConstants.AbilityCost.NONE
	var surcharge: Variant = cout_capacites.get(cap.get_identifiant(), null)
	if surcharge == null:
		return cap.cost
	return int(surcharge) as GameConstants.AbilityCost


## Le nombre d'usages autorisé pour une capacité limitée : la FICHE peut surcharger celui de la
## capacité (le classeur donne un compte par monstre pour des pouvoirs partagés), sinon c'est
## celui de la capacité qui s'applique.
func _get_usages_max(cap: FicheCapacite) -> int:
	if cap == null:
		return 1
	var surcharge: int = int(usages_max_capacites.get(cap.get_identifiant(), 0))
	return surcharge if surcharge > 0 else maxi(1, cap.usages_max)


## Vrai si la réserve demandée par la capacité est disponible. Ne modifie rien.
##
## `niveau_slot` choisit l'emplacement d'un sort (0 = le plus bas possible, voir
## `niveau_d_emplacement_pour`) : un sort de niveau 1 jeté dans un emplacement de niveau 3, c'est ce
## NIVEAU-LÀ qui décide de la puissance réelle de l'effet.
## L'objet sert-il cette capacité, par ses propres moyens et maintenant ? Deux chemins, un seul paiement :
## sa CAPACITÉ D'USAGE (le parchemin, la potion — voir `FicheItem.peut_payer_la_capacite`) ou le POUVOIR
## qu'il OCTROIE (voir `FicheItem.peut_servir_pouvoir`, qui tient compte de `power_charge_cost`). Les deux
## se paient sur l'objet, donc dispensent du coût du personnage.
func _objet_sert_la_capacite(objet: FicheItem, cap: FicheCapacite) -> bool:
	if objet == null or cap == null:
		return false
	if objet.peut_payer_la_capacite(cap):
		return true
	var index := get_index_octroye(objet, cap)
	return index >= 0 and objet.peut_servir_pouvoir(index)


func peut_lancer(cap: FicheCapacite, niveau_slot: int = 0, objet_porteur: FicheItem = null) -> bool:
	if cap == null:
		return false

	# Une capacité hors règles ne se lance pas (voir `FicheCapacite.unused_placeholder`) : elle est gardée
	# pour mémoire sur la fiche — un trait de monstre, un sort qu'aucun effet n'a pu traduire — et ce refus
	# l'écarte du menu de magie, des capacités utilisables, des attaques de base et de l'IA.
	if cap.unused_placeholder:
		return false

	# Un objet qui sert la capacité dispense du coût du personnage : c'est LUI qui paie, donc un mage à
	# court d'emplacements peut lire son parchemin — le sort n'en garde pas moins SON coût réel.
	#
	# Un objet NOMMÉ qui porte la capacité décide seul : s'il peut la servir, le personnage ne paie rien ;
	# s'il ne peut pas, la capacité ne part pas, même si le personnage en aurait les moyens (voir
	# `power_charge_cost` : un bâton vide ne rend pas sa boule de feu gratuite à un mage).
	if objet_porteur != null:
		var porte_la_capacite := objet_porteur.capacite_utilisation.has(cap)
		if porte_la_capacite or get_index_octroye(objet_porteur, cap) >= 0:
			return _objet_sert_la_capacite(objet_porteur, cap)

	# Les composantes de sort se paient SUR LA PARTIE, pas sur la fiche. Posées ici parce que
	# `peut_lancer` est le verrou par lequel passent le menu de magie, les attaques de base, la liste des
	# capacités utilisables et l'IA : un sort qu'on ne peut pas payer n'apparaît pas comme lançable.
	if not GameState.peut_lancer_les_composantes(cap):
		return false

	# Les charges d'un pouvoir octroyé : c'est l'OBJET qui sait s'il peut encore le servir (son régime, sa
	# réserve, ses usages du jour — voir `FicheItem.peut_servir_pouvoir`). Un objet épuisé ne propose donc
	# plus son pouvoir, ni au menu du joueur, ni à l'IA du monstre.
	var objet_octroyant := get_objet_octroyant(cap)
	if objet_octroyant != null:
		var index := get_index_octroye(objet_octroyant, cap)
		if index >= 0 and not objet_octroyant.peut_servir_pouvoir(index):
			return false

	# Le coût EFFECTIF : la fiche peut imposer une autre mécanique à une capacité partagée (voir
	# cout_capacites), donc les règles lisent celui-là et jamais cap.cost directement.
	var cout := get_cout_effectif(cap)

	# Un sceau ferme la magie : seules les capacités qui demandent du mana (ou un emplacement de
	# sort) sont concernées.
	if est_empeche_de_magie() and (cout == GameConstants.AbilityCost.MP \
			or cout == GameConstants.AbilityCost.SLOT):
		return false

	match cout:
		GameConstants.AbilityCost.MP:
			return mp_actuels >= cap.cout_mana
		GameConstants.AbilityCost.SP:
			return sp_actuels >= cap.cout_stamina
		GameConstants.AbilityCost.SLOT:
			# Un sort de NIVEAU 0 (un tour de magie) ne consomme rien : voir _ne_coute_rien.
			if _ne_coute_rien(cap):
				return true
			return niveau_d_emplacement_pour(cap, niveau_slot) >= 1
		GameConstants.AbilityCost.ENCOUNTER, GameConstants.AbilityCost.RECHARGE:
			# Les deux comptent dans la MÊME table (« par rencontre ») : une capacité de RECHARGE n'est
			# jamais sauvegardée en cours de recharge, un nouveau combat la retrouve prête (voir
			# `reinitialiser_usages_rencontre`).
			return _get_usages(cap, false) < _get_usages_max(cap)
		GameConstants.AbilityCost.DAILY:
			return _get_usages(cap, true) < _get_usages_max(cap)
		_:
			# NONE : gratuit. ATWILL : autant de fois qu'on veut.
			return true


## Déduit le coût de la capacité. Renvoie false SANS rien déduire si la réserve est insuffisante :
## l'appelant n'a donc jamais à connaître le détail des systèmes.
##
## `niveau_slot` choisit l'emplacement dépensé par un sort (0 = le plus bas possible) : c'est lui qui
## décide de la puissance réelle de l'effet, voir `EffetCapacite.formule_effective`.
##
## Un objet paie à la place du personnage quand la capacité vient de lui (pouvoir octroyé ou capacité
## d'usage) : les réserves du personnage ne sont pas touchées, et un parchemin peut porter le SORT RÉEL
## avec son coût écrit sur sa fiche. `objet_porteur` est l'exemplaire que l'appelant a SOUS LA MAIN (deux
## parchemins du même sort sont deux réserves) ; laissé nul, on retrouve l'objet par `get_objet_octroyant`.
func payer_cout(cap: FicheCapacite, niveau_slot: int = 0, objet_porteur: FicheItem = null) -> bool:
	if not peut_lancer(cap, niveau_slot, objet_porteur):
		return false

	# Les composantes se paient avec le coût : débitées ici, avant tout le reste, pour que rien ne soit
	# entamé si la réserve a fondu entre la vérification et le paiement. La ligne part dans la file de la
	# fiche (`messages_a_annoncer`), donc dans le journal du combat.
	var composantes := GameState.get_cout_en_composantes(cap)
	if not GameState.payer_les_composantes(cap):
		return false
	if composantes > 0:
		messages_a_annoncer.append(Traduction.texte("ENTITE_PAYER_COUT_TEXT") % [nom, composantes])

	# L'objet paie, le personnage non : on s'arrête AVANT le coût ordinaire — sans quoi un parchemin de
	# Boule de feu ferait dépenser un emplacement de niveau 3 à son lecteur.
	if objet_porteur != null and objet_porteur.capacite_utilisation.has(cap):
		_ranger_le_paiement_de_l_objet(objet_porteur, objet_porteur.payer_la_capacite(cap))
		return true

	# Le même objet paie aussi le pouvoir qu'il octroie, quand l'appelant le NOMME : sinon une baguette
	# du SAC retomberait sur le coût du personnage, puisque `get_objet_octroyant` ne regarde que le
	# matériel PORTÉ.
	if objet_porteur != null:
		var index_du_pouvoir := get_index_octroye(objet_porteur, cap)
		if index_du_pouvoir >= 0:
			_ranger_le_paiement_de_l_objet(
				objet_porteur, objet_porteur.payer_le_pouvoir(index_du_pouvoir)
			)
			return true

	# La charge de l'objet qui octroie le pouvoir part avec le coût : c'est la contrepartie du pouvoir
	# qu'il donne (voir `_depenser_charge_octroyee`).
	if get_objet_octroyant(cap) != null:
		_depenser_charge_octroyee(cap)
		return true

	match get_cout_effectif(cap):
		GameConstants.AbilityCost.MP:
			mp_actuels = maxi(0, mp_actuels - cap.cout_mana)
		GameConstants.AbilityCost.SP:
			sp_actuels = maxi(0, sp_actuels - cap.cout_stamina)
		GameConstants.AbilityCost.SLOT:
			# Un tour de magie ne retire RIEN de la réserve : la table des emplacements n'a pas de
			# niveau 0.
			if not _ne_coute_rien(cap):
				_consommer_slot(cap, niveau_d_emplacement_pour(cap, niveau_slot))
		GameConstants.AbilityCost.ENCOUNTER, GameConstants.AbilityCost.RECHARGE:
			# Une capacité de RECHARGE s'USE : c'est ce compteur que tenter_recharges() remet à
			# zéro quand le tirage du début de tour passe.
			_ajouter_usage(cap, false)
		GameConstants.AbilityCost.DAILY:
			_ajouter_usage(cap, true)
	return true


## Combat d'armée : quand le membre ACTIF d'un pion tombe, son successeur reprend les réserves
## PARTAGÉES du groupe — MP/SP, emplacements de sorts, usages par rencontre/jour, charges et usages
## des objets équipés, et l'économie d'actions du tour. Ses PV restent les SIENS : une créature
## fraîche ne rapporte pas de nouvelles réserves au paquet (sinon chaque relève rendrait des
## emplacements et des usages pleins, ce qui avantagerait les groupes nombreux).
func reprendre_les_reserves_partagees_de(source: FicheEntite) -> void:
	if source == null:
		return
	mp_actuels = source.mp_actuels
	sp_actuels = source.sp_actuels
	spell_slots_actuels.clear()
	for slot in source.spell_slots_actuels:
		spell_slots_actuels.append(slot)
	usages_rencontre = source.usages_rencontre.duplicate(true)
	usages_jour = source.usages_jour.duplicate(true)
	actions_restantes = source.actions_restantes
	minor_actions_restantes = source.minor_actions_restantes
	mouvement_utilise = source.mouvement_utilise
	for slot in equipement.keys():
		var sien: FicheItem = source.equipement.get(slot)
		var mien: FicheItem = equipement.get(slot)
		if sien == null or mien == null:
			continue
		mien.charges_actuelles = sien.charges_actuelles
		mien.usages_restants.clear()
		for usage in sien.usages_restants:
			mien.usages_restants.append(usage)


## Le poids d'un pouvoir pour cette créature, prêt à servir au tirage de l'IA.
##
## La table `ai_block` a le DERNIER MOT : si elle nomme ce pouvoir (par son nom ou son identifiant — la
## casse et les espaces autour n'y font rien), c'est SON nombre qui compte, et un 0 ÉCARTE le pouvoir du
## tirage. Sinon — le cas de toutes les fiches, le défaut étant [["",0]] — c'est le poids de la capacité
## (`FicheCapacite.poids_ia`, colonne « RandomVal » du classeur), un poids nul ou négatif valant 1.
## La table existe parce que `poids_ia` vit sur la CAPACITÉ : régler le souffle d'un dragon le règle pour
## tous les dragons qui partagent ce pouvoir.
func get_poids_ia(capacite: FicheCapacite) -> int:
	if capacite == null:
		return 0
	var index := _index_du_poids(capacite)
	if index >= 0:
		return clampi(int(ai_block[index][1]), 0, 999)
	return maxi(1, capacite.poids_ia)


## Règle le poids de ce pouvoir pour cette créature : la table `ai_block` reçoit son entrée, ou met la
## sienne à jour. Pendant ÉCRITURE de `get_poids_ia`, avec la même clé. 0 = le pouvoir ne sera jamais tiré.
func regler_le_poids_ia(capacite: FicheCapacite, poids: int) -> void:
	if capacite == null:
		return
	var index := _index_du_poids(capacite)
	if index >= 0:
		ai_block[index][1] = clampi(poids, 0, 999)
		return
	_nettoyer_les_entrees_vides()
	ai_block.append([capacite.nom, clampi(poids, 0, 999)])


## Retire la surcharge : le pouvoir repart au poids de sa capacité. La table peut redevenir vide —
## c'est son état par défaut, celui qui ne change rien.
func oublier_le_poids_ia(capacite: FicheCapacite) -> void:
	if capacite == null:
		return
	var index := _index_du_poids(capacite)
	if index >= 0:
		ai_block.remove_at(index)
	_nettoyer_les_entrees_vides()
	# Une table qui ne dit plus rien retrouve sa forme par défaut : une entrée vide unique, la même que
	# sur une fiche jamais réglée.
	if ai_block.is_empty():
		var vide: Array[Array] = [["", 0]]
		ai_block = vide


## L'indice de l'entrée qui nomme ce pouvoir dans `ai_block`, ou -1 : clé commune de la lecture
## (`get_poids_ia`) et des deux écritures (régler, oublier). La reconnaissance se fait sur le NOM et sur
## l'IDENTIFIANT, en minuscules et sans espaces autour ; une entrée VIDE ne correspond à rien.
func _index_du_poids(capacite: FicheCapacite) -> int:
	var noms := PackedStringArray([
		capacite.nom.strip_edges().to_lower(),
		capacite.get_identifiant().strip_edges().to_lower(),
	])
	for i in range(ai_block.size()):
		var entree: Array = ai_block[i]
		if entree == null or entree.size() < 2:
			continue
		var cle := str(entree[0]).strip_edges().to_lower()
		if cle.is_empty() or not noms.has(cle):
			continue
		return i
	return -1


## Retire les entrées de DÉCOR — celles qui ne nomment rien : une table qui règle vraiment quelque
## chose ne doit pas garder la ligne vide du défaut à côté de ses vraies lignes.
func _nettoyer_les_entrees_vides() -> void:
	var gardees: Array[Array] = []
	for entree in ai_block:
		if entree == null or entree.size() < 2 or str(entree[0]).strip_edges().is_empty():
			continue
		gardees.append(entree)
	ai_block = gardees


## Coût de la capacité, prêt à afficher : "5 TP", "slot n2", "à volonté", "1/jour"...
## La réserve de magie porte le nom de son SYSTÈME : le d100 l'appelle TP (les points de technique du
## classeur), le d20 MP. Affichage pur, la mécanique est la même.
func get_cout_texte(cap: FicheCapacite) -> String:
	if cap == null:
		return ""
	if cap.unused_placeholder:
		# Une capacité hors règles ne se paie pas : on le DIT (voir `FicheCapacite.unused_placeholder`).
		return Traduction.texte("ENTITE_COUT_TEXTE_TEXT_HORS_REGLES")
	match get_cout_effectif(cap):
		GameConstants.AbilityCost.MP:
			return "%d %s" % [cap.cout_mana, GameConstants.get_nom_reserve_magie()]
		GameConstants.AbilityCost.SP:
			return Traduction.texte("ENTITE_COUT_TEXTE_TEXT_SP") % cap.cout_stamina
		GameConstants.AbilityCost.SLOT:
			if _ne_coute_rien(cap):
				return Traduction.texte("ENTITE_COUT_TEXTE_TEXT_VOLONTE")
			return Traduction.texte("ENTITE_COUT_TEXTE_TEXT_SLOT") % maxi(1, cap.niveau_slot)
		GameConstants.AbilityCost.ATWILL:
			return Traduction.texte("ENTITE_COUT_TEXTE_TEXT_VOLONTE")
		GameConstants.AbilityCost.ENCOUNTER:
			return Traduction.texte("ENTITE_COUT_TEXTE_TEXT_RENCONTRE") % _get_usages_max(cap)
		GameConstants.AbilityCost.RECHARGE:
			# « %% » : le pour cent LITTÉRAL dans une chaîne de format.
			return Traduction.texte("ENTITE_COUT_TEXTE_TEXT_RECHARGE") % cap.recharge_rate
		GameConstants.AbilityCost.DAILY:
			# « X/Y » et non « X/jour » : c'est la convention de la RÉSERVE (voir `get_reserve_texte` :
			# « 12/15 MP ») — ce qu'il RESTE devant, le MAXIMUM derrière. Le sous-menu l'affiche tel quel
			# (« Hijammer (2/2) », « Barrier (1/1) »).
			return "%d/%d" % [maxi(0, _get_usages_max(cap) - _get_usages(cap, true)), _get_usages_max(cap)]
		_:
			return Traduction.texte("ENTITE_COUT_TEXTE_TEXT_GRATUIT")


## État actuel de la réserve mobilisée : "12/15 MP", "1 slot n1 restant(s)", "1/2 ce combat"...
func get_reserve_texte(cap: FicheCapacite) -> String:
	if cap == null:
		return ""
	match get_cout_effectif(cap):
		GameConstants.AbilityCost.MP:
			return "%d/%d %s" % [mp_actuels, get_mp_max_totale(), GameConstants.get_nom_reserve_magie()]
		GameConstants.AbilityCost.SP:
			return "%d/%d %s" % [sp_actuels, get_sp_max_totale(), GameConstants.get_nom_reserve_sp()]
		GameConstants.AbilityCost.SLOT:
			if _ne_coute_rien(cap):
				return Traduction.texte("ENTITE_COUT_TEXTE_TEXT_VOLONTE")
			# On affiche l'emplacement qui SERA dépensé, pas celui du sort : à court de sorts de niveau 1,
			# un lanceur jette le même sort depuis un emplacement de niveau 2.
			var niveau := niveau_d_emplacement_pour(cap)
			if niveau < 1:
				return Traduction.texte("ENTITE_RESERVE_TEXTE_TEXT_NIVEAU") % maxi(1, cap.niveau_slot)
			return Traduction.texte("ENTITE_RESERVE_TEXTE_TEXT_SLOT") % [get_slots_libres(niveau), niveau]
		GameConstants.AbilityCost.ENCOUNTER:
			return Traduction.texte("ENTITE_RESERVE_TEXTE_TEXT_CE_COMBAT") % [_get_usages(cap, false), _get_usages_max(cap)]
		GameConstants.AbilityCost.RECHARGE:
			if _get_usages(cap, false) <= 0:
				return Traduction.texte("ENTITE_RESERVE_TEXTE_TEXT_PRET")
			return Traduction.texte("ENTITE_RESERVE_TEXTE_TEXT_RECHARGE") % cap.recharge_rate
		GameConstants.AbilityCost.DAILY:
			return Traduction.texte("ENTITE_RESERVE_TEXTE_TEXT_AUJOURD_HUI") % [_get_usages(cap, true), _get_usages_max(cap)]
		_:
			return get_cout_texte(cap)


## --- Emplacements de sorts (cost = SLOT) ---

## Emplacements encore disponibles à un niveau de sort donné (1 = niveau 1...)
##
## Borné par le MAXIMUM modifié (voir `get_slots_max`) : un don qui ajoute un emplacement en donne un de
## plus à remplir, pas un tout de suite — sans cette borne, un bonus momentané laisserait des
## emplacements en trop après sa disparition.
func get_slots_libres(niveau: int) -> int:
	# Le niveau 0 n'existe PAS : les tours de magie ne consomment rien, et l'index 0 du tableau est le
	# niveau 1. Sans ce garde-fou, une question sur le niveau 0 lirait le niveau 1.
	if niveau <= 0 or spell_slots_actuels.is_empty():
		return 0
	return mini(
		spell_slots_actuels[clampi(niveau - 1, 0, spell_slots_actuels.size() - 1)],
		get_slots_max(niveau)
	)


## Emplacements MAXIMUM à un niveau donné (remplis par la progression de classe), plus ce qu'un
## don ou un état y ajoute.
##
## « +2 emplacements de niveau 3 » s'écrit `cible_stat = EMPLACEMENTS_SORTS`, `formule = "2"` (le
## NOMBRE) et `niveau_effet = 3` sur l'effet lui-même (le NIVEAU) : deux effets d'une même capacité
## peuvent donc viser deux niveaux différents. Le `niveau_slot` de la CAPACITÉ ne survit que comme
## REPLI de lecture (les dons déjà écrits, sans `niveau_effet`) : un effet neuf n'a jamais à s'en servir.
## C'est ce que lit aussi le menu de camp, donc un don augmente le nombre de sorts préparables.
func get_slots_max(niveau: int) -> int:
	var total: int = 0
	# Même garde-fou que get_slots_libres : le niveau 0 n'a pas d'emplacement.
	if niveau <= 0:
		return 0
	if not spell_slots_max.is_empty():
		total = spell_slots_max[clampi(niveau - 1, 0, spell_slots_max.size() - 1)]
	for modif in _modificateurs():
		var eff: EffetCapacite = modif.effet
		if eff == null:
			continue
		if eff.cible_stat == GameConstants.EffectTarget.EMPLACEMENTS_SORTS \
				and int(modif.get("niveau", 1)) == maxi(1, niveau):
			total += int(modif.valeur)
	# Puis les emplacements bonus de la caractéristique d'incantation (règle de la 3e), LUS EN DIRECT : ils
	# ne sont jamais rangés dans la table, donc une caractéristique qui monte les déplace sans réécriture
	# (voir `get_bonus_d_emplacements` et `_rattraper_les_emplacements_bonus`).
	return maxi(0, total + get_bonus_d_emplacements(niveau))


## Combien d'emplacements bonus la caractéristique d'incantation donne à ce niveau de sort — seule porte
## de cette règle, qui évalue la formule écrite dans la classe ou la sous-classe :
##     max(0, (4 + mod_incantation - niveau_slot) / 4)
## `mod_incantation` est le modificateur de la caractéristique d'incantation, `niveau_slot` le NIVEAU DU
## SORT (1 à 9) — jamais celui du personnage, qui garde le mot `niveau`. La formule est lue par
## `Formules.valeur`, donc elle dispose de tout son vocabulaire (`min`/`max`, parenthèses, division entière).
##
## Trois garde-fous : la formule et la caractéristique doivent être écrites
## (`_formule_des_emplacements_bonus`) ; il faut déjà au moins un emplacement de ce niveau (`base`, la
## ligne de la CLASSE ET DE SA VOIE, jamais les dons) ; le résultat est plafonné à zéro. À -1, `base`
## vient de la table du personnage.
func get_bonus_d_emplacements(niveau: int, base: int = -1) -> int:
	if niveau <= 0:
		return 0
	if base < 0:
		base = 0
		if not spell_slots_max.is_empty():
			base = spell_slots_max[clampi(niveau - 1, 0, spell_slots_max.size() - 1)]
	if base <= 0:
		return 0
	var formule := _formule_des_emplacements_bonus()
	if formule.is_empty():
		return 0
	var caracteristique := get_caracteristique_incantation()
	if caracteristique == GameConstants.Abilities.NONE:
		return 0
	var modificateur := get_modificateur(nom_stat_pour_ability(caracteristique))
	return maxi(0, Formules.valeur(
		formule, level, false, get_caracteristiques_pour_formule(), Formules.mots_du_slot(niveau, modificateur)
	))


## La formule de cette règle pour ce personnage, ou une chaîne vide : celle de la CLASSE si elle en écrit
## une, celle de sa SOUS-CLASSE sinon, jamais les deux — même ordre de lecture que la caractéristique
## d'incantation (la fiche, puis la classe, puis la voie).
func _formule_des_emplacements_bonus() -> String:
	var def_classe := get_definition_classe()
	if def_classe != null and not def_classe.formule_des_emplacements_bonus.strip_edges().is_empty():
		return def_classe.formule_des_emplacements_bonus
	var def_sous_classe := get_definition_sous_classe()
	if def_sous_classe != null and not def_sous_classe.formule_des_emplacements_bonus.strip_edges().is_empty():
		return def_sous_classe.formule_des_emplacements_bonus
	return ""


## Ce qui fait arriver PLEINS les emplacements bonus d'un niveau qui vient d'en gagner : un maximum qui
## monte ne remplit rien, et un personnage qui gagne son PREMIER emplacement de niveau 3 verrait « 1/2 »
## sans pouvoir lancer son sort avant le prochain repos. Même règle que `_ajuster_emplacements`.
##
## `base_avant` et `base_apres` sont les lignes de la classe et de sa voie AVANT et APRÈS le changement
## (montée de niveau, arrivée d'une voie) : c'est par elles que le bonus se compare.
func _rattraper_les_emplacements_bonus(base_avant: Array[int], base_apres: Array[int]) -> void:
	for i in range(spell_slots_max.size()):
		var avant := get_bonus_d_emplacements(i + 1, base_avant[i] if i < base_avant.size() else 0)
		var apres := get_bonus_d_emplacements(i + 1, base_apres[i] if i < base_apres.size() else 0)
		if apres <= avant:
			continue
		while spell_slots_actuels.size() <= i:
			spell_slots_actuels.append(0)
		spell_slots_actuels[i] = maxi(0, spell_slots_actuels[i] + (apres - avant))


## Avec quel emplacement ce sort peut-il partir ? Renvoie le niveau à dépenser, 0 quand la capacité n'est
## pas un sort à emplacement, et -1 quand aucune réserve ne le permet.
##
## `niveau_slot` force un niveau précis — le choix du joueur dans la liste des sorts du combat. À 0, on
## prend le plus BAS possible : le niveau du sort s'il en reste un, sinon le premier niveau AU-DESSUS qui
## a encore un emplacement. Un lanceur à court de sorts de niveau 1 peut donc jeter le même sort depuis un
## emplacement de niveau 2 (voir `EffetCapacite.slot_scaling` pour la montée en puissance).
## La préparation (`memorisation_requise`) se vérifie ici, et une seule fois : elle appartient au SORT.
func niveau_d_emplacement_pour(cap: FicheCapacite, niveau_slot: int = 0) -> int:
	if cap == null or get_cout_effectif(cap) != GameConstants.AbilityCost.SLOT:
		return 0
	# Un tour de magie n'a RIEN à dépenser : 0 veut dire « aucun emplacement à prendre », et surtout pas
	# « le niveau 1 » (l'index 0 de la table des emplacements est le niveau 1).
	if cap.niveau_slot <= 0:
		return 0
	if memorisation_requise and not est_memorise(cap):
		return -1
	var minimum := maxi(1, cap.niveau_slot)
	if niveau_slot > 0:
		if niveau_slot < minimum or get_slots_libres(niveau_slot) <= 0:
			return -1
		return niveau_slot
	for niveau in range(minimum, _nb_niveaux_de_slots() + 1):
		if get_slots_libres(niveau) > 0:
			return niveau
	return -1


## Tous les niveaux d'emplacement où ce sort peut partir MAINTENANT, du plus bas au plus haut :
## c'est la liste que le joueur choisit dans le combat (un sort de niveau 1 peut partir dans un
## emplacement de niveau 1, 2, 3… selon ce qu'il reste).
func get_niveaux_de_slot_possibles(cap: FicheCapacite) -> Array[int]:
	var niveaux: Array[int] = []
	if cap == null or get_cout_effectif(cap) != GameConstants.AbilityCost.SLOT:
		return niveaux
	# Un tour de magie ne se choisit pas : il ne consomme rien, donc il n'y a pas de niveau à offrir.
	if cap.niveau_slot <= 0:
		return niveaux
	if memorisation_requise and not est_memorise(cap):
		return niveaux
	for niveau in range(maxi(1, cap.niveau_slot), _nb_niveaux_de_slots() + 1):
		if get_slots_libres(niveau) > 0:
			niveaux.append(niveau)
	return niveaux


## La capacité ne consomme RIEN : gratuite (NONE), à volonté (ATWILL), ou sort de NIVEAU 0.
##
## Un sort de niveau 0 est un TOUR DE MAGIE : `spell_slots_actuels[0]` EST le niveau 1, donc un sort de
## niveau 0 qui déclarerait `cost = SLOT` ne doit pas prendre un emplacement de niveau 1 — la règle est
## ici pour que la donnée ne puisse pas la casser.
func _ne_coute_rien(cap: FicheCapacite) -> bool:
	if cap == null:
		return false
	var cout := get_cout_effectif(cap)
	if cout == GameConstants.AbilityCost.NONE or cout == GameConstants.AbilityCost.ATWILL:
		return true
	return cout == GameConstants.AbilityCost.SLOT and cap.niveau_slot <= 0


## Le nombre de niveaux d'emplacements que la fiche connaît : les tables de classe en portent neuf,
## et une fiche sans magie n'en a aucun.
func _nb_niveaux_de_slots() -> int:
	return maxi(maxi(spell_slots_actuels.size(), spell_slots_max.size()), 1)


## Retire un emplacement. `niveau` est celui qui part réellement (celui du sort par défaut) : c'est
## ce qui permet de dépenser un emplacement supérieur, voir niveau_d_emplacement_pour.
func _consommer_slot(cap: FicheCapacite, niveau: int = 0) -> void:
	if spell_slots_actuels.is_empty():
		return
	var choisi := niveau if niveau > 0 else maxi(1, cap.niveau_slot)
	var index := clampi(choisi - 1, 0, spell_slots_actuels.size() - 1)
	spell_slots_actuels[index] = maxi(0, spell_slots_actuels[index] - 1)


## Le sort est-il préparé pour la sortie en cours ?
func est_memorise(cap: FicheCapacite) -> bool:
	return sorts_memorises.has(cap)


## Sorts déjà préparés à un niveau donné
func get_sorts_memorises(niveau: int) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for cap in sorts_memorises:
		if cap != null and maxi(1, cap.niveau_slot) == maxi(1, niveau):
			liste.append(cap)
	return liste


## Combien de sorts sont préparés, TOUS NIVEAUX CONFONDUS : c'est le numérateur du compte de préparation
## (voir get_nb_sorts_preparables). Un membre nul ne compte pas.
func get_nb_sorts_memorises() -> int:
	var total := 0
	for cap in sorts_memorises:
		if cap != null:
			total += 1
	return total


## La liste qui s'appliquera au prochain repos — et, tant qu'aucune n'est en attente, celle qui part
## aujourd'hui. C'est ce que les écrans de préparation éditent et montrent, sans deux vérités à l'écran.
func get_preparation_prevue() -> Array[FicheCapacite]:
	if not preparation_en_attente:
		return sorts_memorises
	return sorts_a_preparer


## Le compte de la liste ci-dessus — l'équivalent de `get_nb_sorts_memorises()` pour la préparation en attente.
## C'est LUI qui borne : le refus de `memoriser` compte la liste à venir, jamais l'ancienne.
func get_nb_sorts_prevus() -> int:
	var total := 0
	for cap in get_preparation_prevue():
		if cap != null:
			total += 1
	return total


## Ce sort est-il dans la liste qui s'appliquera au prochain repos ? Ce n'est PAS « peut-il être lancé ? »
## (voir `est_memorise`) : ici, la question est celle d'un écran qui montre ce qu'on prépare.
func est_prevu(cap: FicheCapacite) -> bool:
	return get_preparation_prevue().has(cap)


## Y a-t-il une préparation écrite qui attend le prochain repos ?
func a_une_preparation_en_attente() -> bool:
	return preparation_en_attente


## Le premier geste ouvre la liste à venir sur ce qui est préparé aujourd'hui : une liste qui partirait
## vide effacerait, sans le dire, tout ce que le joueur avait préparé.
func _ouvrir_la_preparation() -> void:
	if preparation_en_attente:
		return
	sorts_a_preparer = [] as Array[FicheCapacite]
	sorts_a_preparer.assign(sorts_memorises)
	preparation_en_attente = true


## Combien de sorts ce lanceur prépare pour la sortie : « niveau + modificateur d'incantation ». Il dépense
## ensuite ses EMPLACEMENTS librement pour les lancer, mais ne choisit que parmi ses sorts préparés.
##
## C'est un compte GLOBAL, pas un compte par niveau : les emplacements bornent l'INCANTATION, pas la
## PRÉPARATION (voir `niveau_d_emplacement_pour`). Le niveau est celui de la CLASSE (voir
## `get_niveau_de_classe`), le modificateur celui de SA caractéristique d'incantation (0 si absente).
## `definition` sert à interroger une classe sans l'appliquer à la fiche ; sans elle, c'est celle de la
## fiche qui répond.
func get_nb_sorts_preparables(definition: DefinitionClasse = null) -> int:
	return maxi(0, get_niveau_de_classe() + get_bonus_incantation(definition))


## Le niveau de la CLASSE — aujourd'hui le niveau du personnage, puisqu'il n'y a pas de multiclassage.
## Seul endroit à changer le jour où un personnage aura plusieurs classes : tout ce qui compte des sorts
## de classe passe par ici.
func get_niveau_de_classe() -> int:
	return maxi(1, level)


## Prépare un sort pour la sortie QUI SUIVRA LE PROCHAIN REPOS (voir `sorts_a_preparer`) : ce geste écrit une
## liste à venir, et c'est le repos qui l'applique (`appliquer_la_preparation`).
##
## Le sort doit être CONNU, et le compte (« niveau + modificateur d'incantation ») borne la liste à venir.
## Un sort DÉJÀ dans la liste n'est jamais un refus : il n'est pas compté deux fois.
func memoriser(cap: FicheCapacite) -> bool:
	if cap == null or not get_capacites_connues().has(cap):
		return false
	_ouvrir_la_preparation()
	if sorts_a_preparer.has(cap):
		return true
	if get_nb_sorts_prevus() >= get_nb_sorts_preparables():
		return false
	sorts_a_preparer.append(cap)
	return true


## Retire un sort de la liste à venir : le sort reste préparé (et donc lançable) jusqu'au prochain repos.
func oublier(cap: FicheCapacite) -> void:
	_ouvrir_la_preparation()
	sorts_a_preparer.erase(cap)


## Le repos applique la préparation — seul endroit qui remplace la liste entière, et il rend la ligne à
## raconter : un changement de sorts muet laisserait croire que rien n'a bougé.
##
## Sans préparation en attente, il ne se passe rien : la liste d'aujourd'hui reste celle de demain.
## Les deux listes sont comparées par RESSOURCE (`has`) : deux copies d'un même sort sont le même sort.
func appliquer_la_preparation() -> Array[String]:
	var logs: Array[String] = []
	if not preparation_en_attente:
		return logs
	var gagnes := PackedStringArray()
	for cap in sorts_a_preparer:
		if cap != null and not sorts_memorises.has(cap):
			gagnes.append(cap.nom)
	var perdus := PackedStringArray()
	for cap in sorts_memorises:
		if cap != null and not sorts_a_preparer.has(cap):
			perdus.append(cap.nom)
	sorts_memorises.assign(sorts_a_preparer)
	preparation_en_attente = false
	if gagnes.is_empty() and perdus.is_empty():
		logs.append(Traduction.texte("ENTITE_PREPARATION_TEXT_APPLIQUE_SA") % nom)
		return logs
	var morceaux := PackedStringArray()
	if not gagnes.is_empty():
		morceaux.append(Traduction.texte("ENTITE_PREPARATION_TEXT_PREPARE") % ", ".join(gagnes))
	if not perdus.is_empty():
		morceaux.append(Traduction.texte("ENTITE_PREPARATION_TEXT_LAISSE_COTE") % ", ".join(perdus))
	logs.append("%s %s." % [nom, (" %s " % Traduction.texte("COMMON_ET_TEXT")).join(morceaux)])
	return logs


## --- Usages limités (cost = ENCOUNTER / DAILY) ---

func _get_usages(cap: FicheCapacite, par_jour: bool) -> int:
	var table: Dictionary = usages_jour if par_jour else usages_rencontre
	return int(table.get(cap.get_identifiant(), 0))


func _ajouter_usage(cap: FicheCapacite, par_jour: bool) -> void:
	var table: Dictionary = usages_jour if par_jour else usages_rencontre
	var cle := cap.get_identifiant()
	table[cle] = int(table.get(cle, 0)) + 1


## À appeler au début d'un combat : les capacités « par rencontre » redeviennent disponibles.
## C'est aussi ce qui remet les capacités de RECHARGE prêtes (voir `tenter_recharges`).
func reinitialiser_usages_rencontre() -> void:
	usages_rencontre.clear()


## --- Recharge (cost = RECHARGE) ---
## À appeler au DÉBUT DE CHACUN DE SES TOURS (voir combat.gd, phase d'exécution) : chaque capacité de
## RECHARGE déjà dépensée retente sa chance, et un 1d100 STRICTEMENT inférieur à son taux la rend
## disponible pour le tour suivant. On ne relance QUE ce qui a été dépensé : une capacité prête ne change
## pas.
## Rend les capacités redevenues prêtes, un tirage par capacité : deux souffles rechargent indépendamment.
func tenter_recharges() -> Array[FicheCapacite]:
	var pretes: Array[FicheCapacite] = []
	for cap in get_capacites_connues():
		if cap == null or get_cout_effectif(cap) != GameConstants.AbilityCost.RECHARGE:
			continue
		var cle := cap.get_identifiant()
		if int(usages_rencontre.get(cle, 0)) <= 0:
			continue
		if DiceUtils.random_int(1, 100) < cap.recharge_rate:
			usages_rencontre.erase(cle)
			pretes.append(cap)
	return pretes


## Complète le compte d'usages JOURNALIERS des pouvoirs qui n'en ont pas encore : le pouvoir-SIGNATURE de
## la classe démarre au nombre de sa définition (`DefinitionClasse.usages_depart`), tout autre pouvoir
## journalier démarre à UNE utilisation.
## Idempotent : un compte déjà posé n'est jamais écrasé, puisque c'est lui que la croissance des usages
## (« DailyGrowth ») fait ensuite monter de niveau en niveau.
func initialiser_usages_journaliers() -> void:
	var def_classe := get_definition_classe()
	var departs: Dictionary = def_classe.usages_depart if def_classe != null else {}
	for cap in get_capacites_connues():
		if cap == null or get_cout_effectif(cap) != GameConstants.AbilityCost.DAILY:
			continue
		var cle := cap.get_identifiant()
		if usages_max_capacites.has(cle):
			continue
		usages_max_capacites[cle] = maxi(1, int(departs.get(cle, 1)))


## À appeler À L'AUBE (voir GameState.avancer_le_temps) : les capacités « par jour »
## redeviennent disponibles. Le repos (`se_reposer_selon`) fait la même chose.
func reinitialiser_usages_jour() -> void:
	usages_jour.clear()


## Ajoute (ou retire, avec un montant négatif) de la fatigue, bornée à `FATIGUE_MAX`, puis remet à jour le
## palier correspondant. Renvoie la nouvelle valeur.
## On n'arrondit rien : `montant` est une valeur fine, et c'est l'ACCUMULATION qui donne son sens au
## rythme. Les rythmes et les paliers vivent dans `Fatigue` / `GameConstants` : ici on ne fait que compter.
func ajouter_fatigue(montant: float) -> float:
	# En d100, on n'accumule rien : le système ignore la fatigue (voir `Fatigue.est_geree`) — et c'est
	# ici, au seul endroit qui écrit le compteur, que la règle se tient.
	if not Fatigue.est_geree() or is_zero_approx(montant):
		return fatigue
	fatigue = clampf(fatigue + montant, 0.0, float(Fatigue.FATIGUE_MAX))
	Fatigue.rafraichir(self)
	return fatigue


## La charge : ce qu'il porte (le poids en d20, ses objets de sac en d100) contre ce qu'il peut porter.
## À appeler dès que le sac ou l'équipement a bougé (voir `Charge`).
func rafraichir_charge() -> void:
	Charge.rafraichir(self)


## Retire tous les états actifs venus d'une source donnée (par exemple les paliers de
## fatigue, qu'il ne faut jamais cumuler). Renvoie le nombre d'états retirés.
func retirer_etats_de_source(nom_source: String) -> int:
	var retires := 0
	for i in range(etats_actifs.size() - 1, -1, -1):
		if str(etats_actifs[i].get("nom", "")) == nom_source:
			etats_actifs.remove_at(i)
			retires += 1
	borner_les_pv_actuels()
	return retires


## Vrai si la fiche porte un objet maudit, où que ce soit — équipement ou sac. C'est ce que la levée de
## malédiction du temple doit trouver pour valoir son prix (voir `ServicesDuTemple`).
func porte_un_objet_maudit() -> bool:
	for objet in _tous_les_objets():
		var item: FicheItem = objet
		if item != null and item.est_maudit:
			return true
	return false


## Combien d'ÉTATS maudits pèsent sur la fiche : les entrées dont l'effet est de type CURSE — la notion
## de malédiction du moteur, celle que lève déjà tout effet DISPEL.
## On lit les entrées BRUTES (`etats_actifs`) et non `get_effets_actifs()` : cette dernière FUSIONNE les
## effets d'un même état et n'en montrerait qu'un (la malédiction d'une « Rage » y disparaîtrait).
func nb_etats_maudits() -> int:
	var nb := 0
	for etat in etats_actifs:
		var effet: EffetCapacite = etat.get("effet")
		if effet != null and effet.type == GameConstants.Effect.CURSE:
			nb += 1
	return nb


## Les marques du lancement déjà posées pour un état du catalogue : le plus fort `niveau_lanceur`, le plus
## fort `niveau_slot` et le plus fort `niveau_sort` parmi ses entrées (voir `ajouter_etat`). Utiles quand une
## réapplication n'est PAS la plus forte : c'est l'ancienne entrée qui reste (voir `appliquer_statut`), donc
## c'est SON lanceur qui doit rester avec elle.
func _marques_du_statut(id_statut: String) -> Dictionary:
	var marques := {"niveau_lanceur": 0, "niveau_slot": -1, "niveau_sort": 0}
	for etat in etats_actifs:
		if str(etat.get("statut", "")) != id_statut:
			continue
		marques["niveau_lanceur"] = maxi(int(marques["niveau_lanceur"]), int(etat.get("niveau_lanceur", 0)))
		marques["niveau_slot"] = maxi(int(marques["niveau_slot"]), int(etat.get("niveau_slot", -1)))
		# Le niveau du sort suit la même règle : une réapplication plus faible ne doit pas le changer.
		marques["niveau_sort"] = maxi(int(marques["niveau_sort"]), int(etat.get("niveau_sort", 0)))
	return marques


## Le niveau d'emplacement qu'un lancement dépense : celui de la capacité, plus ceux qu'on a mis au-dessus
## (`slots_en_plus`) — ou -1 quand le lancement n'en dépense AUCUN, la sentinelle du projet pour « aucun »
## (voir `appliquer_effet_hors_combat`, `ApplicationEffets`).
##
## Un tour de magie vaut 0, et ce n'est pas « aucun » : il n'occupe pas d'emplacement, mais c'est bien un
## lancement de sort (la levée du 5e compare l'emplacement du dispel à celui de l'effet).
## C'est la DONNÉE qui tranche (le coût déclaré par la capacité), jamais le système : un pouvoir à usage
## journalier du d100 n'a pas d'emplacement, et rend donc -1.
func niveau_d_emplacement_depense(capacite: FicheCapacite, slots_en_plus: int = 0) -> int:
	if capacite == null or get_cout_effectif(capacite) != GameConstants.AbilityCost.SLOT:
		return -1
	# Aucun bonus n'entre ici : un « boost » d'emplacement est une RÉSERVE (`EMPLACEMENTS_SORTS`, lue par
	# `get_slots_max(niveau)`) qui donne des emplacements à REMPLIR, pas un changement du niveau avec
	# lequel on lance. Ce nombre-ci mesure ce qu'un lancement DÉPENSE — le seul seuil de la levée du 5e.
	return maxi(0, capacite.niveau_slot) + maxi(0, slots_en_plus)


## La levée d'états, en un seul endroit : le combat et la fiche l'appellent tous les deux.
##
## `categories` dit ce que la levée sait prendre (`EffetCapacite.categories_dispel`) :
##   • VIDE ⇒ UNIVERSELLE : tout tombe, sauf ce qui échappe (voir `_etat_echappe_a_la_levee` : effet
##     `dispellable = false`, état marqué de même, ou état réservé aux morts) ;
##   • SINON ⇒ seules les entrées dont UNE catégorie est annoncée (voir `_categories_de_l_etat`).
## `methode` dit comment elle décide (voir `GameConstants.MethodeDispel`, `_la_levee_passe`) : AUCUNE, le
## défaut, ne jette aucun dé et prend tout ce qu'elle sait prendre. `niveau_lanceur`, `niveau_slot` et
## `bonus_du_jet` décrivent la levée elle-même, un lancement comme un autre (voir `ajouter_etat`).
## `statuts_nommes` est la visée la plus précise : les identifiants d'états que la levée nomme
## (`EffetCapacite.statuts_leves`), pris quelles que soient leurs catégories — un `dispellable = false` ou
## un état réservé aux morts y échappent encore. `journal` recueille ce qui a RÉSISTÉ ; rend le compte.
func dissiper_les_etats(categories: PackedStringArray = PackedStringArray(),
		methode: GameConstants.MethodeDispel = GameConstants.MethodeDispel.AUCUNE,
		niveau_lanceur: int = 0, niveau_slot: int = -1, bonus_du_jet: int = 0,
		statuts_nommes: PackedStringArray = PackedStringArray(),
		journal: Array[String] = []) -> int:
	var universel := categories.is_empty()
	var levees := 0
	for i in range(etats_actifs.size() - 1, -1, -1):
		var etat: Dictionary = etats_actifs[i]
		if _etat_echappe_a_la_levee(etat, categories, statuts_nommes):
			continue
		if not universel:
			# Nommer l'état l'emporte sur les catégories : une levée restrictive peut donc encore prendre
			# ce qu'elle annonce explicitement.
			var prise := statuts_nommes.has(str(etat.get("statut", "")))
			if not prise:
				for categorie in _categories_de_l_etat(etat):
					if categories.has(categorie):
						prise = true
						break
			if not prise:
				continue
		# Tout ce qui passe les filtres n'est pas forcément pris : c'est ici que les deux éditions séparent
		# leurs règles, et que la méthode AUCUNE laisse tout tomber.
		if not _la_levee_passe(etat, methode, niveau_lanceur, niveau_slot, bonus_du_jet, journal):
			continue
		etats_actifs.remove_at(i)
		levees += 1
	borner_les_pv_actuels()
	return levees


## La question posée une seule fois : cet état précis tombe-t-il ? Les deux éditions sont deux règles
## séparées, chacune dans sa fonction — celle-ci n'est que l'aiguillage.
##
## `AUCUNE` répond toujours oui et ne jette aucun dé : c'est le défaut de toute la donnée du catalogue.
func _la_levee_passe(etat: Dictionary, methode: GameConstants.MethodeDispel, niveau_lanceur: int,
		niveau_slot: int, bonus_du_jet: int, journal: Array[String]) -> bool:
	match methode:
		GameConstants.MethodeDispel.NIVEAU_DU_LANCEUR:
			return _levee_par_le_niveau_du_lanceur(etat, niveau_lanceur, bonus_du_jet, journal)
		GameConstants.MethodeDispel.EMPLACEMENT:
			return _levee_par_l_emplacement(etat, niveau_slot, bonus_du_jet, journal)
	return true


## L'édition 3 : le jet de NIVEAU DE LANCEUR — le « caster level check » du 3.5.
##
##     le dé + le niveau de QUI LANCE la levée   contre   `DD_DE_LA_LEVEE_3E` + le niveau de QUI A POSÉ l'état
##
## La caractéristique du lanceur n'entre pas dans ce jet : on oppose deux NIVEAUX de lanceur, jamais deux
## modificateurs d'incantation — c'est pourquoi le bonus reçu est le seul « dispel check » (voir
## `bonus_de_levee`). La difficulté part de `GameConstants.DD_DE_LA_LEVEE_3E` (11 + le niveau), non de
## `DD_BASE`. Un état posé par le monde (`niveau_lanceur` = 0) garde la difficulté de base.
func _levee_par_le_niveau_du_lanceur(etat: Dictionary, niveau_lanceur: int, bonus_du_jet: int,
		journal: Array[String]) -> bool:
	var niveau_de_l_etat := maxi(0, int(etat.get("niveau_lanceur", 0)))
	var dd := GameConstants.DD_DE_LA_LEVEE_3E + niveau_de_l_etat
	var de := DiceUtils.random_int(1, 20)
	var total := de + maxi(0, niveau_lanceur) + bonus_du_jet
	if total >= dd:
		return true
	journal.append(_refus_de_la_levee(etat, total, dd))
	return false


## L'édition 5, où le upscale d'un dispel se règle sur un niveau de sort :
##
##   • l'état ne vient PAS d'un sort (`niveau_sort` = 0) ⇒ il tombe : aucun niveau à lui opposer ;
##   • le NOMBRE du sort est INFÉRIEUR OU ÉGAL à l'emplacement que la levée dépense ⇒ il tombe
##     AUTOMATIQUEMENT (seuil déplacé par le surclassement : voir `niveau_d_emplacement_depense`) ;
##   • au-delà ⇒ un jet : le dé + le modificateur d'incantation du lanceur contre `DD_BASE` + ce niveau (le
##     DD qu'un sort de ce niveau impose — voir `EffetCapacite.get_dd`).
##
## La comparaison porte sur le NIVEAU DU SORT, non sur l'emplacement payé : `niveau_sort` est celui que la
## règle lit, `niveau_slot` reste la trace de ce qui a été dépensé. 0 veut dire « pas de niveau de sort »,
## et le -1 de la capacité est ramené à 0 par l'appelant (voir `ApplicationEffets`). Le jet est une
## CARACTÉRISTIQUE : `bonus_du_jet` est le modificateur seul, plus le « dispel check » (voir `bonus_de_levee`).
func _levee_par_l_emplacement(etat: Dictionary, niveau_slot: int, bonus_du_jet: int,
		journal: Array[String]) -> bool:
	var niveau_du_sort := int(etat.get("niveau_sort", 0))
	if niveau_du_sort <= 0:
		return true
	if niveau_du_sort <= maxi(0, niveau_slot):
		return true
	var dd := GameConstants.DD_BASE + niveau_du_sort
	var de := DiceUtils.random_int(1, 20)
	var total := de + bonus_du_jet
	if total >= dd:
		return true
	journal.append(_refus_de_la_levee(etat, total, dd))
	return false


## La phrase d'un état qui RÉSISTE : elle dit le jet ET la difficulté, tout ce que le joueur peut vérifier.
func _refus_de_la_levee(etat: Dictionary, total: int, dd: int) -> String:
	return Traduction.texte("ENTITE_REFUS_DE_LA_LEVEE_INVALID_RESISTE_LEVEE") % [str(etat.get("nom", Traduction.texte("ENTITE_REFUS_DE_LA_LEVEE_INVALID_ETAT"))), total, dd]


## Les catégories d'une entrée d'état : celle de son ÉTAT au catalogue (`Statut.categorie`), plus celle de
## son GENRE quand il en a un qui se nomme — un effet CURSE est `GameConstants.CATEGORIE_CURSE`.
func _categories_de_l_etat(etat: Dictionary) -> PackedStringArray:
	var categories := PackedStringArray()
	var statut := Statuts.get_statut(str(etat.get("statut", "")))
	if statut != null and not statut.categorie.is_empty():
		categories.append(statut.categorie)
	var effet: EffetCapacite = etat.get("effet")
	if effet != null:
		# La catégorie que l'EFFET nomme lui-même (`EffetCapacite.categorie_de_levee`) : une protection ou une
		# immunité posée par un sort n'a aucun état du catalogue (`statut` vide), et son genre, juste en
		# dessous, dit seulement « renfort » ou « malédiction » — jamais « protection magique ».
		var nommee := effet.categorie_de_levee.strip_edges()
		if not nommee.is_empty():
			categories.append(nommee)
		var categorie := GameConstants.get_categorie_du_genre(effet.type)
		if not categorie.is_empty():
			categories.append(categorie)
	return categories


## Vrai si l'état échappe à CETTE levée-là. Quatre raisons :
##   • son EFFET est marqué `dispellable = false` — le cas des paliers de fatigue ;
##   • son ÉTAT au catalogue l'est aussi (`Statut.dispellable = false`) ;
##   • il est réservé aux morts (`reserve_aux_morts` — un mort ne se dissipe pas) ;
##   • il exige qu'on le nomme : `dispellable_seulement_si_nomme` n'accepte d'être levé que par une levée qui
##     annonce une de ses catégories (`categories`), ou qui le nomme dans `statuts_nommes`.
## `categories` est ce que la levée sait prendre, vide pour une universelle. `statuts_nommes` est la seconde
## façon de nommer, la plus précise : un état nommé ne peut plus exiger qu'on le nomme, mais un
## `dispellable = false` et un état réservé aux morts échappent même à une levée qui les nomme.
func _etat_echappe_a_la_levee(etat: Dictionary, categories: PackedStringArray,
		statuts_nommes: PackedStringArray = PackedStringArray()) -> bool:
	var effet: EffetCapacite = etat.get("effet")
	if effet != null and not effet.dispellable:
		return true
	var statut := Statuts.get_statut(str(etat.get("statut", "")))
	if statut == null:
		# Un état fabriqué en code (aucune entrée au catalogue) : son effet a déjà parlé, et il n'a ni
		# catégorie ni condition à opposer.
		return false
	if not statut.dispellable or statut.reserve_aux_morts:
		return true
	if statut.dispellable_seulement_si_nomme:
		if statuts_nommes.has(str(etat.get("statut", ""))):
			return false
		for categorie in _categories_de_l_etat(etat):
			if categories.has(categorie):
				return false
		return true
	return false


## Vrai si un état maudit pèse sur la fiche (voir nb_etats_maudits).
func porte_un_etat_maudit() -> bool:
	return nb_etats_maudits() > 0


## La levée des malédictions d'objets : un objet maudit (`FicheItem.est_maudit`) colle aux mains de son
## porteur et refuse d'être retiré. Le temple l'en délivre : l'objet RESTE en place, mais redevient retirable.
##
## Couvre l'ÉQUIPEMENT ET LE SAC, et ne dit qu'une fois ce qu'elle a levé. Rend les phrases du journal —
## vide s'il n'y avait rien à lever.
func lever_les_maledictions_d_objets() -> Array[String]:
	var logs: Array[String] = []
	var deja_vus := {}
	for objet in _tous_les_objets():
		var item: FicheItem = objet
		if item == null or not item.est_maudit or deja_vus.has(item.get_instance_id()):
			continue
		deja_vus[item.get_instance_id()] = true
		item.est_maudit = false
		logs.append(Traduction.texte("ENTITE_LEVER_LES_MALEDICTIONS_D_OBJETS_TEXT") % [nom, item.get_nom_affiche()])
	return logs


## Tous les objets que la fiche porte, équipement et sac mêlés.
func _tous_les_objets() -> Array:
	var liste: Array = inventaire.duplicate()
	liste.append_array(equipement.values())
	return liste


## Repos selon une QUALITÉ DE SERVICE (voir `Repos.get_qualites()`) : les PV et les MP (au JET ou au
## POURCENTAGE selon le réglage de la partie — voir `Repos.get_type_de_repos`), le SP, les emplacements de
## sorts jusqu'au niveau annoncé, les usages limités et la fatigue dépendent d'elle. C'est ici, et nulle
## part ailleurs, que le repos s'écrit.
##
## Le repos ne soigne ni les états ni la mort : il ne retire AUCUN état et ne relève jamais un tombé (0 PV),
## quelle que soit la qualité. Ce qui guérit une maladie, un poison ou une malédiction, c'est le TEMPLE ;
## ce qui relève un mort, c'est la résurrection (voir `ServicesDuTemple`). Renvoie les phrases du journal.
func se_reposer_selon(qualite: QualiteRepos) -> Array[String]:
	var logs: Array[String] = []
	if qualite == null:
		return logs

	# Le jour qui passe regarde aussi les pouvoirs octroyés : certains objets se regagnent des charges au
	# repos, d'une valeur aléatoire par jour (voir `recharger_pouvoirs_octroyes`).
	logs.append_array(recharger_pouvoirs_octroyes())

	# Dormir autorise la montée quand la partie le demande (mode REPOS — voir `GameConstants.ModeMontee` et
	# `a_l_autorisation_de_monter`) : l'XP peut s'accumuler pendant des jours de donjon, mais un niveau se
	# prend en se couchant. En mode IMMEDIATE, ce drapeau ne sert à rien.
	montee_autorisee = true

	# Un repos rembourse les emprunts : une nuit ne rend pas définitif ce qui n'était que prêté. Le
	# remboursement passe AVANT les soins, si bien qu'un personnage ramené à zéro par l'échéance est ensuite
	# relevé (ou pas) par la qualité du repos, comme un tombé.
	logs.append_array(rembourser_les_pv_temporaires(false))

	# Un tombé (0 PV) ne se relève pas en dormant : on ne le relève qu'au temple, par une résurrection. On le
	# DIT, sans quoi le joueur chercherait pourquoi son héros ne se réveille pas.
	if pv_actuels <= 0:
		logs.append(Traduction.texte("ENTITE_SE_REPOSER_SELON_TEXT_PV_ACTUELS") % nom)
	elif pv_actuels < get_pv_max_totale():
		# Le maximum MODIFIÉ (un don « +10 PV »), jamais le champ : un personnage qui reçoit des PV maximum
		# les remplit en se reposant.
		var rendus := _repos_rendu(pv_actuels, get_pv_max_totale(), qualite)
		if rendus > 0:
			pv_actuels += rendus
			logs.append(Traduction.texte("ENTITE_SE_REPOSER_SELON_TEXT_RECUPERE_PV") % [
				nom, rendus, pv_actuels, get_pv_max_totale()
			])

	if get_mp_max_totale() > 0:
		var mp_rendus := _repos_rendu(mp_actuels, get_mp_max_totale(), qualite)
		if mp_rendus > 0:
			mp_actuels += mp_rendus
			logs.append(Traduction.texte("ENTITE_SE_REPOSER_SELON_TEXT_RECUPERE") % [
				nom, mp_rendus, GameConstants.get_nom_reserve_magie(),
				mp_actuels, get_mp_max_totale(),
			])

	if get_sp_max_totale() > 0:
		# LE SP n'a que son ratio : ni jet, ni modificateur — les deux modes le traitent pareil.
		var sp_rendus := (
			get_sp_max_totale() - sp_actuels if qualite.rend_tout
			else _repos_recuperer(sp_actuels, get_sp_max_totale(), qualite.ratio_sp)
		)
		if sp_rendus > 0:
			sp_actuels += sp_rendus
			logs.append(Traduction.texte("ENTITE_SE_REPOSER_SELON_TEXT_RECUPERE") % [
				nom, sp_rendus, GameConstants.get_nom_reserve_sp(), sp_actuels, get_sp_max_totale(),
			])

	# La préparation écrite pendant la journée s'applique ici, et nulle part ailleurs : à partir d'ici,
	# `est_memorise` répond sur la nouvelle liste.
	# Avant les emplacements : le joueur doit lire ce qu'il préparera ET retrouver ses emplacements dans le
	# même souffle.
	logs.append_array(appliquer_la_preparation())

	# Les emplacements de sorts : on rend ceux dont le NIVEAU ne dépasse pas `slots_max` (-1 = tous les
	# niveaux, 0 = aucun).
	if qualite.slots_max != 0 and not spell_slots_actuels.is_empty():
		var slots_rendus := false
		# L'index 0 EST le niveau 1 (la table n'a pas de niveau 0), et le maximum est le maximum MODIFIÉ du
		# niveau (voir `get_slots_max`).
		var jusqu_a := spell_slots_actuels.size()
		if qualite.slots_max > 0:
			jusqu_a = mini(qualite.slots_max, jusqu_a)
		for i in range(jusqu_a):
			var maximum := get_slots_max(i + 1)
			if spell_slots_actuels[i] < maximum:
				slots_rendus = true
			spell_slots_actuels[i] = maximum
		if slots_rendus:
			logs.append(
				Traduction.texte("ENTITE_SE_REPOSER_SELON_TEXT") % nom if qualite.slots_max < 0
				else Traduction.texte("ENTITE_SE_REPOSER_SELON_TEXT_2") % [nom, qualite.slots_max]
			)

	if qualite.rend_usages:
		usages_jour.clear()
		usages_rencontre.clear()

	# Un effet de la sortie (bénédiction, malédiction) court jusqu'à sa propre échéance, comme une maladie
	# qui garde son calendrier horaire ; ce qui l'enlève, c'est le TEMPLE (voir `ServicesDuTemple`).

	# La fatigue : la nuit en efface une part (`ratio_fatigue`), sans arrondi, puis le palier est remis à
	# jour (voir `Fatigue.rafraichir`).
	# En d100, la question ne se pose pas : le système ignore la fatigue (voir `Fatigue.est_geree`).
	if Fatigue.est_geree() and fatigue > 0.0 and qualite.ratio_fatigue > 0.0:
		fatigue = clampf(fatigue - fatigue * qualite.ratio_fatigue, 0.0, float(Fatigue.FATIGUE_MAX))
		logs.append(Traduction.texte("ENTITE_SE_REPOSER_SELON_TEXT_GEREE") % [nom, Fatigue.get_texte(fatigue)])
	Fatigue.rafraichir(self)

	return logs


## Repos : mana, SP, emplacements de sorts et usages quotidiens reviennent au maximum.
## `soigner` est le raccourci historique : vrai = repos complet, faux = camp de fortune. Pour choisir un
## vrai service (dortoir, chambre, suite...), voir `se_reposer_selon()`.
func se_reposer(soigner: bool = false) -> Array[String]:
	return se_reposer_selon(QualiteRepos.complete() if soigner else QualiteRepos.camp())


## Part des points manquants rendue par un repos, bornée à ce qui manque réellement
static func _repos_recuperer(actuel: int, maximum: int, ratio: float) -> int:
	if ratio <= 0.0 or actuel >= maximum:
		return 0
	return clampi(roundi((maximum - actuel) * ratio), 0, maximum - actuel)


## Ce qu'une nuit rend dans une réserve (les PV ou les MP) — c'est ici que le réglage de la partie
## s'applique (voir `Repos.get_type_de_repos`) :
##   • ROLL    : un JET lu par DiceUtils (« 1 », « 1d8 », « 2d8 »…) auquel s'AJOUTE le modificateur de
##               Constitution du moment ;
##   • PERCENT : une PART de ce qui manque.
##
## Le résultat est borné par ce qui MANQUE et ne peut pas être négatif : un modificateur de Constitution
## négatif rend la nuit sans effet, il ne la transforme pas en blessure. Une qualité qui rend TOUT
## (`rend_tout`) ignore le mode.
func _repos_rendu(actuel: int, maximum: int, qualite: QualiteRepos) -> int:
	var manque := maximum - actuel
	if manque <= 0:
		return 0
	if qualite.rend_tout:
		return manque
	if Repos.get_type_de_repos() == GameConstants.RestTypeValues.ROLL:
		return clampi(
			DiceUtils.get_value(qualite.pv_roll) + get_modificateur("constitution"), 0, manque
		)
	return clampi(roundi(manque * qualite.pv_percent), 0, manque)

func get_poids_total() -> float:
	var poids: float = 0.0
	for item in inventaire:
		if item != null:
			poids += item.poids
	for item in equipement.values():
		if item != null:
			poids += item.poids
	return poids

## Nom de la statistique ("force", "dexterite"...) associée à une caractéristique.
## NONE renvoie une chaîne vide : l'objet ne dépend alors d'aucune caractéristique.
static func nom_stat_pour_ability(ability: GameConstants.Abilities) -> String:
	match ability:
		GameConstants.Abilities.STRENGTH: return "force"
		GameConstants.Abilities.DEXTERITY: return "dexterite"
		GameConstants.Abilities.CONSTITUTION: return "constitution"
		GameConstants.Abilities.INTELLIGENCE: return "intelligence"
		GameConstants.Abilities.WISDOM: return "sagesse"
		GameConstants.Abilities.AGILITY: return "agilite"
		GameConstants.Abilities.MENTAL: return "mental"
		GameConstants.Abilities.CHANCE: return "chance"
		_: return ""

## Modificateur D&D d'une statistique totale : (valeur - 10) / 2, arrondi vers le bas.
## La règle vit dans `Formules.modificateur` : c'est elle que lit aussi le mot « MOD_CHA » d'une formule,
## donc ce que la fiche affiche et ce qu'une formule calcule ne peuvent pas diverger d'un arrondi.
func get_modificateur(nom_stat: String) -> int:
	if nom_stat.is_empty():
		return 0
	return Formules.modificateur(get_stat_totale(nom_stat))

## Arme tenue en main. Une arme à deux mains occupe aussi la main droite (voir equiper_item)
func get_arme_equipee() -> FicheItem:
	var arme: FicheItem = equipement.get(GameConstants.SlotType.MAIN_D)
	# Un bouclier n'est PAS une arme : les deux mains se lisent de la même façon (voir
	# `get_arme_secondaire`). Sans arme, on frappe des DÉGÂTS NATURELS (voir `attaquer_avec_arme`) — c'est
	# `porte_deux_boucliers` qui dit quand les deux mains sont prises par la défense.
	if arme == null or not arme.est_une_arme():
		return null
	return arme


## Les deux mains sont-elles prises par des BOUCLIERS ? Contrepartie du privilège du d100 (deux boucliers
## pour la défense, l'attaque de base devenant indisponible) : les écrans posent cette question pour
## éteindre leur bouton d'attaque (voir `combat.gd::_regler_l_attaque_de`, `combat_tactical.gd`).
##
## Ce n'est pas « aucune arme » : un héros aux mains vides frappe des poings (voir `attaquer_avec_arme`), un
## monstre griffe. Seule la paire de boucliers ferme l'attaque.
func porte_deux_boucliers() -> bool:
	var droite: FicheItem = equipement.get(GameConstants.SlotType.MAIN_D)
	var gauche: FicheItem = equipement.get(GameConstants.SlotType.MAIN_G)
	return droite != null and gauche != null \
		and droite.type == GameConstants.TypeItem.BOUCLIER \
		and gauche.type == GameConstants.TypeItem.BOUCLIER

## Caractéristique qui alimente réellement l'arme tenue, propriétés comprises :
## - Finesse : on garde le meilleur modificateur entre Force et Dextérité
##   (uniquement pour une arme basée sur la Force ou la Dextérité : un bâton d'Intelligence reste sur l'Intelligence)
## - sans arme : Force (attaque naturelle)
##
## `main_secondaire` lit l'autre main (voir `get_arme_secondaire`) : l'attaque de la gauche suit la
## caractéristique de SON arme, pas de celle de la droite.
func get_caracteristique_arme(main_secondaire: bool = false) -> GameConstants.Abilities:
	var arme := get_arme_secondaire() if main_secondaire else get_arme_equipee()
	if arme == null:
		return GameConstants.Abilities.STRENGTH

	if arme.est_finesse() and arme.effet_ability in [
		GameConstants.Abilities.STRENGTH, GameConstants.Abilities.DEXTERITY
	]:
		if get_modificateur("dexterite") > get_modificateur("force"):
			return GameConstants.Abilities.DEXTERITY
		return GameConstants.Abilities.STRENGTH

	return arme.effet_ability

## Modificateur apporté par la caractéristique de l'arme (0 si elle n'en dépend pas).
## C'est lui qui alimente le jet d'attaque.
func get_modificateur_attaque(main_secondaire: bool = false) -> int:
	return get_modificateur(nom_stat_pour_ability(get_caracteristique_arme(main_secondaire)))

## Le modificateur de dégâts de l'arme, et les trois règles du d20 :
##   • une arme à UNE main ajoute UNE fois le modificateur de sa caractéristique ;
##   • tenue à DEUX mains (arme à deux mains, ou versatile prise à deux mains), UNE FOIS ET DEMIE
##     (`BONUS_DEGATS_DEUX_MAINS`) ;
##   • la MAIN SECONDAIRE n'en ajoute que la MOITIÉ (`BONUS_DEGATS_MAIN_SECONDAIRE`), jamais sur un
##     modificateur négatif, qui passe tel quel.
##
## La majoration de deux mains n'est que pour une arme de MÊLÉE : le critère est
## `FicheItem.est_de_melange()` (la PROPRIÉTÉ « À distance »), jamais l'emplacement — `DEUX_MAINS` dit que
## l'objet occupe les deux mains (l'équipement), pas la prise à deux mains pour frapper (les dégâts). Un
## ARC occupe les deux mains et se tire : il compte UNE fois sa Dextérité.
func get_modificateur_degats_arme(main_secondaire: bool = false) -> int:
	var modificateur := get_modificateur_attaque(main_secondaire)
	if main_secondaire:
		# Un modificateur NÉGATIF passe tel quel : la moitié ne s'applique qu'à un BONUS, frapper de la main
		# gauche n'aggrave pas le malus d'un personnage faible.
		if modificateur < 0:
			return modificateur
		return floori(modificateur * GameConstants.BONUS_DEGATS_MAIN_SECONDAIRE)
	var arme := get_arme_equipee()
	if est_tenue_deux_mains() and arme != null and arme.est_de_melange():
		var majore := floori(modificateur * (1.0 + GameConstants.BONUS_DEGATS_DEUX_MAINS))
		modificateur = maxi(modificateur, majore)
	return modificateur

## La maîtrise des armes — les trois règles, et le seul endroit où elles se branchent : la classe de ce
## personnage connaît-elle une des FAMILLES de l'arme qu'il tient (`FicheItem.d20_categories`, test en
## « OU » : « épée » + « martiale » se manie dès qu'on connaît l'une des deux) ?
##
##   • 3e — la maîtrise décide de la MALADRESSE : l'arme inconnue se manie à −4
##     (`GameConstants.MALUS_ARME_NON_MAITRISEE_EDITION_3`) ;
##   • 4e — l'arme CONNUE ajoute son propre bonus de maîtrise (`FicheItem.bonus_maitrise_4e`, +2 ou +3) ;
##   • 5e — la maîtrise est la CONDITION de son bonus : l'arme inconnue n'a pas le terme d'édition.
##
## Cette porte est ici, et pas dans `get_stat_totale("attaque")`, qui nourrit aussi l'attaque des SORTS.
## Sans arme, rien à reprocher ; les malus se cumulent avec la pénalité de la main secondaire.
func get_ajustement_de_maitrise_de_l_arme(main_secondaire: bool = false) -> int:
	# Hors du d20, ni maîtrise ni terme d'édition : une fiche du d100 n'a rien à faire de cette règle.
	if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D20:
		return 0
	# `main_secondaire` lit l'autre main, comme la caractéristique de l'arme (voir
	# `get_caracteristique_arme`) : chacune des deux attaques est jugée sur l'arme qu'elle emploie.
	var arme := get_arme_secondaire() if main_secondaire else get_arme_equipee()
	if arme == null:
		return 0
	if maitrise_les_familles_d_une_arme(arme.d20_categories):
		# La 4e est la seule édition où une arme CONNUE ajoute quelque chose ici (son propre bonus de
		# maîtrise) : la 3e et la 5e ne donnent rien à une arme connue.
		return arme.bonus_maitrise_4e if get_edition() == GameConstants.EditionD20.EDITION_4 else 0
	match get_edition():
		GameConstants.EditionD20.EDITION_5:
			# Le bonus de maîtrise se retire, et rien d'autre : le terme de l'édition est DÉJÀ compté dans
			# `get_stat_totale("attaque")` (voir `get_terme_edition`), donc on rend son opposé.
			return -get_terme_edition("attaque")
		GameConstants.EditionD20.EDITION_3:
			return GameConstants.MALUS_ARME_NON_MAITRISEE_EDITION_3
	return 0


## Les familles d'armes que la CLASSE de ce personnage sait manier : la liste FIGÉE de
## `DefinitionClasse.armes_maitrisees`, et rien d'autre. Une liste vide veut dire « elle n'enseigne rien » —
## c'est l'union de la race, de la classe et des dons qui décide (voir `get_familles_d_armes_maitrisees`).
func get_familles_d_armes_de_la_classe() -> Array[String]:
	var def_classe := get_definition_classe()
	if def_classe == null:
		return []
	return def_classe.armes_maitrisees.duplicate()


## Les familles qu'un EFFET enseigne : ce que porte un don, une capacité passive ou un état dont l'effet vise
## `EffectTarget.MAITRISE_CATEGORIE_ARME` — les familles s'écrivent dans `EffetCapacite.categories`, avec
## les mots du catalogue. Un don qui enseigne « les armes d'hast » n'a donc besoin d'aucune ligne de code de
## plus, et les trois éditions en profitent.
func get_familles_d_armes_enseignees_par_les_effets() -> Array[String]:
	var familles: Array[String] = []
	for modif in _modificateurs():
		var eff: EffetCapacite = modif.get("effet")
		if eff == null or eff.cible_stat != GameConstants.EffectTarget.MAITRISE_CATEGORIE_ARME:
			continue
		for famille in eff.categories:
			if not familles.has(famille):
				familles.append(famille)
	return familles


## Les familles d'armes que la RACE de ce personnage sait manier (`DefinitionRace.armes_maitrisees`) : un
## elfe qui sait l'arc, un nain qui sait la hache.
## Elle ajoute, elle ne limite jamais : la seule liste qui puisse restreindre est celle de la CLASSE (voir
## `maitrise_la_famille_d_arme`).
func get_familles_d_armes_de_la_race() -> Array[String]:
	var def_race := get_definition_race()
	if def_race == null:
		return []
	return def_race.armes_maitrisees.duplicate()


## Les familles d'armes que ce personnage sait manier — la question, posée une seule fois pour les trois
## éditions : ce que sa CLASSE déclare, plus ce que sa RACE lui a appris, plus ce que ses effets lui ont
## enseigné.
##
## L'union, et elle seule, décide : les trois sources s'ADDITIONNENT, aucune ne retire rien, et une union
## vide veut dire « aucune arme ». C'est cette liste que lisent les écrans.
func get_familles_d_armes_maitrisees() -> Array[String]:
	var familles := get_familles_d_armes_de_la_classe()
	for famille in get_familles_d_armes_de_la_race():
		if not familles.has(famille):
			familles.append(famille)
	for famille in get_familles_d_armes_enseignees_par_les_effets():
		if not familles.has(famille):
			familles.append(famille)
	return familles


## Ce personnage sait-il manier cette FAMILLE d'armes — les mots de `FicheItem.d20_categories` ?
##
## Deux seules réponses « oui » : une famille VIDE (une arme hors catégorie) n'est jamais reprochée — on ne
## peut pas ne pas connaître une famille que l'arme ne déclare pas ; et une famille que l'union des trois
## sources nomme (voir `get_familles_d_armes_maitrisees`).
##
## On ne passe pas par le « vide veut dire toutes » de `_la_liste_couvre_la_famille`, qui sert aux BONUS :
## ici, une union vide veut dire « AUCUNE arme ». La comparaison ignore la casse et les espaces autour.
func maitrise_la_famille_d_arme(famille: String) -> bool:
	if famille.strip_edges().is_empty():
		return true
	# L'union vide est une réponse, et c'est « non » : ce n'est PAS le vide de `_la_liste_couvre_la_famille`,
	# où il veut dire « toutes ». On tranche donc avant de l'appeler.
	var maitrisees := get_familles_d_armes_maitrisees()
	if maitrisees.is_empty():
		return false
	return _la_liste_couvre_la_famille(maitrisees, famille)


## Les familles d'une arme sont-elles maniées ? — le test en « OU » : une arme peut porter PLUSIEURS
## familles (une épée « épée » + « martiale »), et il suffit d'en connaître UNE — un don « armes martiales »
## couvre donc la hache, l'épée et la masse d'un coup.
##
## Une liste VIDE (arme hors de toute famille) répond « oui » : on ne reproche jamais à un personnage de ne
## pas connaître une famille que son arme ne déclare pas.
func maitrise_les_familles_d_une_arme(familles: Array[String]) -> bool:
	var ecrites: Array[String] = []
	for famille in familles:
		if not famille.strip_edges().is_empty():
			ecrites.append(famille)
	if ecrites.is_empty():
		return true
	for famille in ecrites:
		if maitrise_la_famille_d_arme(famille):
			return true
	return false


## Les bonus liés à une famille d'armes : l'effet NOMME ses familles (`EffetCapacite.categories`) et porte
## sa VALEUR ; le bonus ne compte que si l'arme tenue est de l'une d'elles — une liste VIDE vaut « toutes
## les armes » (patron de `ReglesD20.bonus_de_sauvegarde_contre`).
##
## Aucun de ces bonus n'entre dans `get_stat_totale` : leur valeur dépend de l'arme tenue, et l'attaque des
## SORTS en profiterait. Les deux appelants sont l'attaque d'arme (`get_bonus_attaque_arme`) et les dégâts
## d'arme (`attaquer_avec_arme`). Sans arme en main, rien (voir la cible `DEGATS`) ; le cumul suit
## `_se_cumule`.
func get_bonus_par_categorie_d_arme(cible: GameConstants.EffectTarget, main_secondaire: bool = false) -> int:
	var arme := get_arme_secondaire() if main_secondaire else get_arme_equipee()
	if arme == null:
		return 0
	var cumulables := 0
	var concurrents: Array[Dictionary] = []
	for modif in _modificateurs():
		var eff: EffetCapacite = modif.get("effet")
		if eff == null or eff.cible_stat != cible:
			continue
		if not _les_listes_se_croisent(eff.categories, arme.d20_categories):
			continue
		var valeur := int(modif.get("valeur", 0))
		if _se_cumule(modif):
			cumulables += valeur
		else:
			concurrents.append({"valeur": valeur})
	return cumulables + _gagnant_des_non_cumulables(concurrents)


## Le bonus à l'attaque des armes d'une famille : « +1 aux jets d'attaque avec une épée ». Il s'AJOUTE au
## jet de l'arme, et à lui seul (voir `get_bonus_par_categorie_d_arme`).
func get_bonus_d_attaque_par_categorie_d_arme(main_secondaire: bool = false) -> int:
	return get_bonus_par_categorie_d_arme(GameConstants.EffectTarget.ATTAQUE_CATEGORIE_ARME, main_secondaire)


## Bonus aux dégâts des armes d'une famille, lu par `attaquer_avec_arme` : les sorts et les attaques
## naturelles ne le voient jamais.
func get_bonus_de_degats_par_categorie_d_arme(main_secondaire: bool = false) -> int:
	return get_bonus_par_categorie_d_arme(GameConstants.EffectTarget.DEGATS_CATEGORIE_ARME, main_secondaire)


## Vrai si la liste de familles couvre celle de l'arme. Une liste VIDE vaut « toutes » (convention de
## `SAUVEGARDES_CONTRE_TYPES`) ; la comparaison ignore la casse et les espaces autour.
static func _la_liste_couvre_la_famille(familles: Array[String], famille: String) -> bool:
	if familles.is_empty():
		return true
	var cherchee := famille.strip_edges().to_lower()
	for mot in familles:
		if str(mot).strip_edges().to_lower() == cherchee:
			return true
	return false


## Vrai si les deux listes ont une famille en commun, casse et espaces autour ignorés.
##
##   • liste d'EFFET VIDE : « toutes les armes » (convention de `SAUVEGARDES_CONTRE_TYPES`) → vrai ;
##   • liste d'ARME VIDE : rien à croiser, l'effet ne s'applique pas ;
##   • sinon, UNE seule famille commune suffit.
static func _les_listes_se_croisent(familles_de_l_effet: Array[String], familles_de_l_arme: Array[String]) -> bool:
	if familles_de_l_effet.is_empty():
		return true
	for famille in familles_de_l_arme:
		if _la_liste_couvre_la_famille(familles_de_l_effet, famille):
			return true
	return false


## Bonus total pour toucher : statistique « attaque » + caractéristique de l'arme, maîtrise de l'arme
## (voir get_ajustement_de_maitrise_de_l_arme), bonus de famille (`ATTAQUE_CATEGORIE_ARME`), moins la
## pénalité de la main secondaire.
##
## `main_secondaire` lit l'arme de la GAUCHE : le jet suit la caractéristique de SON arme à pleine valeur
## (la moitié ne vaut que pour les DÉGÂTS, voir get_modificateur_degats_arme). Le malus de maîtrise
## s'ADDITIONNE à la pénalité de main secondaire (0 par défaut ; une valeur négative devient un bonus) au
## lieu de la remplacer. Les bonus de famille sont ici et non dans la statistique « attaque », pour qu'un
## bonus d'épée ne profite pas à une boule de feu (voir get_bonus_par_categorie_d_arme). Voir aussi
## DEGATS_CATEGORIE_ARME, lu par attaquer_avec_arme.
func get_bonus_attaque_arme(main_secondaire: bool = false) -> int:
	var bonus := get_stat_totale("attaque") + get_modificateur_attaque(main_secondaire)
	bonus += get_ajustement_de_maitrise_de_l_arme(main_secondaire)
	bonus += get_bonus_d_attaque_par_categorie_d_arme(main_secondaire)
	if main_secondaire:
		bonus -= get_stat_totale("penalite_main_secondaire")
	return bonus

## Vrai si l'arme est tenue à deux mains : arme à deux mains, ou arme versatile pour laquelle la prise à
## deux mains a été choisie (voir definir_tenue_deux_mains). Question d'EMPOIS, pas de dégâts : la
## majoration de dégâts demande EN PLUS une arme de mêlée (voir get_modificateur_degats_arme).
func est_tenue_deux_mains() -> bool:
	var arme := get_arme_equipee()
	if arme == null:
		return false
	if arme.emplacement == GameConstants.SlotType.DEUX_MAINS:
		return true
	return tenue_deux_mains and arme.est_versatile()

## Choisit (ou annule) la prise à deux mains. Sans effet pour une arme qui n'est pas versatile.
func definir_tenue_deux_mains(deux_mains: bool) -> void:
	var arme := get_arme_equipee()
	tenue_deux_mains = deux_mains and arme != null and arme.est_versatile()

## L'arme portée à GAUCHE (voir FicheItem.peut_aller_dans — au d20 une arme LÉGÈRE, en d100 n'importe
## quelle arme à une main). Un bouclier n'en est pas une : il protège, il ne frappe pas. Nulle quand la
## gauche est vide.
func get_arme_secondaire() -> FicheItem:
	var arme: FicheItem = equipement.get(GameConstants.SlotType.MAIN_G)
	if arme == null or not arme.est_une_arme():
		return null
	return arme


## Nombre d'attaques de la main secondaire : une par défaut, pour qui tient une arme dans chaque main.
## C'est la statistique `attaques_main_secondaire`, donc un don peut en offrir davantage (voir
## EffectTarget.ATTAQUES_MAIN_SECONDAIRE).
##
## ZÉRO dans trois cas :
##   • la droite ne tient RIEN (frapper de la seule gauche n'est pas un combat à deux armes) ;
##   • la gauche ne tient pas d'ARME (un bouclier protège, il ne frappe pas) ;
##   • le jeu est en d100 : la deuxième arme ajoute alors à l'ATTAQUE (donc aux dégâts), ce que
##     l'équipement fait déjà.
func get_attaques_de_la_main_secondaire() -> int:
	if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D20:
		return 0
	if get_arme_equipee() == null or get_arme_secondaire() == null:
		return 0
	return maxi(1, get_stat_totale("attaques_main_secondaire"))


## Ajoute le bonus aux dégâts de la créature, une seule fois pour tout le jeu : le coup d'arme (voir
## attaquer_avec_arme) et les sorts (voir combat.gd) passent par ici, donc un effet visant
## `EffectTarget.DEGATS` vaut pour les deux et les deux ne peuvent pas diverger.
##
## Il ne s'applique qu'aux DÉGÂTS : un soin, un drainage de mana ou un effet qui retire des points
## ailleurs n'en profitent pas. Avec une cible connue, les bonus d'objet `bonus_degats_contre_type`
## s'ajoutent ici (chemin des sorts et des effets, `ApplicationEffets`) ; le coup d'arme les reçoit déjà
## par `BonusConditionnels.du_coup`.
##
## Le paramètre ne s'appelle PAS `degats` : la fiche a un champ de ce nom (ses dégâts naturels), que Godot
## signalerait comme masqué.
func degats_augmentes(montant: int, cible: FicheEntite = null) -> int:
	var bonus := get_stat_totale("degats")
	if cible != null:
		bonus += get_bonus_de_degats_contre_type(cible.type_entite)
	return maxi(0, montant + bonus)


## Valeur d'un effet qu'elle lance : ses dés (avec ses deux croissances, voir
## EffetCapacite.formule_effective) PLUS le modificateur de la caractéristique que l'effet déclare dans
## `stat_effet` — ce qui écrit « 1d6 + Force » et suit les renforts, la fatigue et l'équipement du lanceur.
##
## Le MODIFICATEUR, pas la caractéristique entière : même lecture que `stat_source` (voir
## _valeur_de_don). NONE (le défaut) ne change rien : la formule seule. Ce n'est pas `degats_augmentes`,
## qui n'ajoute que le bonus aux dégâts de la créature.
##
## `niveau_de_l_effet` et non `niveau_effet` : ce dernier est le CHAMP de cette classe (l'attaque
## naturelle du monstre), et un paramètre de même nom le masquerait.
func valeur_d_un_effet(effet: EffetCapacite, niveau_lanceur: int = 0, slots_en_plus: int = 0,
		niveau_de_l_effet: int = 0) -> int:
	if effet == null:
		return 0
	# Même vocabulaire que les dons : « niveau », « demi_niveau », une caractéristique (« CHA ») et son
	# modificateur (« MOD_CHA ») se lisent ici, sur le LANCEUR.
	# La formule est déjà composée (`formule_effective` a ajouté ses paliers de niveau et d'emplacement) :
	# il ne reste qu'à remplacer les mots ; une formule sans mot n'est pas touchée.
	var formule := effet.formule_effective(niveau_lanceur, slots_en_plus, niveau_de_l_effet)
	var stats: Dictionary = {}
	if Formules.a_un_mot_de_stat(formule):
		stats = get_caracteristiques_pour_formule()
	var valeur := DiceUtils.get_value(Formules.avec_niveau(formule, niveau_lanceur, stats))
	# Caractéristique qui s'ajoute : celle que l'effet NOMME (`stat_effet`), sinon celle de la CLASSE du
	# lanceur quand l'effet le demande (`ajoute_l_incantation`) — même cascade que le DD (voir
	# EffetCapacite.get_dd) : le spécifique l'emporte sur le général.
	var caracteristique := effet.stat_effet
	if caracteristique == GameConstants.Abilities.NONE and effet.ajoute_l_incantation:
		caracteristique = get_caracteristique_incantation()
	if caracteristique == GameConstants.Abilities.NONE:
		return maxi(0, valeur)
	var nom_source := nom_stat_pour_ability(caracteristique)
	if nom_source.is_empty():
		return maxi(0, valeur)
	return maxi(0, valeur + get_modificateur(nom_source))


## Dégâts de l'arme tenue en deux morceaux : le dé, et le bonus total qui s'y ajoute — ce que la fiche écrit
## en « Arme : 1d8 +3 » (voir PopupFichePerso) et ce que `attaquer_avec_arme` infligera. La formule vient de
## `effet_value` ; le bonus réunit le modificateur de la caractéristique de l'arme (voir
## get_modificateur_degats_arme) et le bonus aux dégâts de la créature (`get_stat_totale("degats")`).
##
## SANS ARME, la main droite frappe ses dégâts NATURELS (`degats`, par exemple « 1d6+2 ») et AUCUNE
## caractéristique ne s'y ajoute ; la main secondaire rend alors une formule vide.
##
## Ce ne sont pas les dégâts d'un coup donné : un coup depuis la cachette est doublé (voir
## `Discretion.multiplier_les_degats`) et un coup fait toujours au moins 1 point.
##
## Rend `{ "formule": "1d8", "bonus": 3 }`.
func get_degats_arme(main_secondaire: bool = false) -> Dictionary:
	var arme := get_arme_secondaire() if main_secondaire else get_arme_equipee()
	if arme == null:
		if main_secondaire:
			return { "formule": "", "bonus": 0 }
		return { "formule": degats, "bonus": get_stat_totale("degats") }
	return {
		"formule": arme.effet_value,
		"bonus": get_modificateur_degats_arme(main_secondaire) + get_stat_totale("degats"),
	}


## Élément de l'attaque de base, sans rien lancer : le type de l'ARME TENUE, ou celui de la créature quand
## elle frappe à mains nues. Seule lecture de ce type, partagée avec `attaquer_avec_arme`.
##
## `main_secondaire` DÉSIGNE LA MAIN QUI FRAPPE : l'attaque de la main gauche prend le type DE SA DAGUE,
## jamais celui de la main droite.
##
## La porte existe parce que `attaquer_avec_arme` LANCE LES DÉS : demander l'élément d'un coup ne doit pas
## jeter les dégâts, sinon un aperçu décalerait tous les jets du combat. Même piège que la PORTÉE (voir
## `CombatTactique._portee_de`).
func get_type_de_l_attaque_de_base(main_secondaire: bool = false) -> GameConstants.TypeDegats:
	var arme := get_arme_secondaire() if main_secondaire else get_arme_equipee()
	return arme.effet_type if arme != null else type_effet


## Catégorie de l'attaque de base, sans rien lancer : celle de l'ARME TENUE, ou AUCUN à mains nues — une
## arme ne produit pas forcément un effet, sa catégorie sert dans tous les cas.
##
## Même raison que `get_type_de_l_attaque_de_base` : `attaquer_avec_arme` LANCE LES DÉS, donc la résolution,
## l'aperçu et l'IA passent par ici. `main_secondaire` désigne la main qui frappe, et le coup d'ARME ne se
## confond pas avec la CAPACITÉ lancée (voir `categorie_de_l_attaque`).
func get_categorie_de_l_attaque_de_base(main_secondaire: bool = false) -> GameConstants.Rarete:
	var arme := get_arme_secondaire() if main_secondaire else get_arme_equipee()
	return arme.rarete if arme != null else GameConstants.Rarete.AUCUN


## Matière de l'attaque de base, sans rien lancer : celle de l'ARME TENUE (une épée ARGENTÉE), ou AUCUNE à
## mains nues. Pendant de `get_categorie_de_l_attaque_de_base` : même raison, `attaquer_avec_arme` LANCE LES
## DÉS. `main_secondaire` désigne la main qui frappe.
func get_matiere_de_l_attaque_de_base(main_secondaire: bool = false) -> GameConstants.Matiere:
	var arme := get_arme_secondaire() if main_secondaire else get_arme_equipee()
	return arme.matiere if arme != null else GameConstants.Matiere.AUCUNE


## Catégorie de ce qui frappe : celle de la CAPACITÉ quand elle en lance une (`FicheCapacite.rarete`), celle
## de SON ARME sinon (un coup d'arme n'a pas de capacité). Elle descend jusqu'aux protections de la cible
## (voir `GameConstants.rarete_perce`, `FicheEntite.get_resistance_totale` et
## `est_immunise_au_type_de_degats`).
##
## AUCUN (le défaut) veut dire « cette source ne se prononce pas » : elle ne perce alors RIEN, quelle que
## soit la protection en face.
func categorie_de_l_attaque(capacite: FicheCapacite = null) -> GameConstants.Rarete:
	if capacite != null:
		return capacite.rarete
	return get_categorie_de_l_attaque_de_base()


## Matière de ce qui frappe : pendant de `categorie_de_l_attaque` pour le second axe — `FicheCapacite.matiere`
## pour la capacité, `FicheItem.matiere` pour l'arme. Elle descend jusqu'aux protections de la cible (voir
## `GameConstants.matiere_perce` et `GameConstants.protection_percee`). AUCUNE (le défaut) veut dire « cette
## source ne se prononce pas » : elle ne perce aucune protection qui nomme une matière.
func matiere_de_l_attaque(capacite: FicheCapacite = null) -> GameConstants.Matiere:
	if capacite != null:
		return capacite.matiere
	return get_matiere_de_l_attaque_de_base()


## Effectue une attaque avec l'arme équipée (ou les dégâts naturels/innés de l'entité).
## `main_secondaire` frappe de l'arme de la GAUCHE : ses dés, sa portée et son type viennent d'elle,
## et son modificateur de dégâts est celui de la main secondaire (voir get_modificateur_degats_arme).
func attaquer_avec_arme(main_secondaire: bool = false) -> Dictionary:
	var arme := get_arme_secondaire() if main_secondaire else get_arme_equipee()
	if arme != null:
		# Dégâts = dés de l'objet (effet_value) + modificateur de sa caractéristique (effet_ability,
		# finesse, prise à deux mains et main secondaire comprises) + le bonus aux dégâts de la créature,
		# appliqué par degats_augmentes (même porte que les sorts) + le bonus de la famille de cette arme,
		# donc jamais sur une attaque naturelle (voir get_bonus_par_categorie_d_arme).
		var damage := degats_augmentes(
			arme.lancer_effet() + get_modificateur_degats_arme(main_secondaire)
				+ get_bonus_de_degats_par_categorie_d_arme(main_secondaire)
		)
		return {
			# Un coup porté DEPUIS LA CACHETTE est doublé (voir Discretion) ; la fonction rend les dégâts
			# tels quels quand on n'est pas caché.
			"degats": max(1, Discretion.multiplier_les_degats(self, damage)),
			"type": get_type_de_l_attaque_de_base(main_secondaire),
			# La CATÉGORIE de l'arme part avec le coup : c'est elle qui traverse une protection d'un type de
			# dégâts inférieur (voir GameConstants.rarete_perce), lue sans rien lancer — même porte que le type.
			"rarete": get_categorie_de_l_attaque_de_base(main_secondaire),
			# La MATIÈRE de l'arme part aussi (une lame d'argent perce ce que la magie ne perce pas) : même
			# porte que la rareté, sans rien lancer.
			"matiere": get_matiere_de_l_attaque_de_base(main_secondaire),
			"portee": arme.portee
		}
	else:
		# Dégâts naturels de la fiche (ex: "1d6+2" pour un Gobelin, ou "1d2" pour un héros sans arme), avec
		# le bonus aux dégâts comme sur une arme.
		var degats_base := degats_augmentes(DiceUtils.get_value(degats))
		return {
			"degats": max(1, degats_base),
			"type": get_type_de_l_attaque_de_base(main_secondaire),
			# Une attaque NATURELLE n'a pas d'arme : aucune catégorie ne se prononce (voir la porte ci-dessus).
			"rarete": get_categorie_de_l_attaque_de_base(main_secondaire),
			# …ni aucune matière (le défaut AUCUNE, comme la catégorie).
			"matiere": get_matiere_de_l_attaque_de_base(main_secondaire),
			"portee": portee
		}

## La sentinelle de durée d'un état qui ne se dissipe PAS tout seul (voir `ajouter_etat`).
const PERMANENT: int = -1


## Ripostes inscrites par un effet — la SECONDE porte de la riposte ; l'autre est l'ÉTAT (voir
## Statut.effets_riposte), et les deux se lisent dans ApplicationEffets._les_ripostes_de.
##
## Chaque entrée : { "effet": EffetCapacite, "nom": String, "tours_restants": int }.
## `effet` est une COPIE en DAMAGE dont la formule a été RÉSOLUE À L'INSCRIPTION (voir ajouter_riposte) : elle
## grandit avec le lanceur, tandis que le dé reste un dé et se retirera à chaque riposte. `tours_restants`
## vaut PERMANENT quand l'effet ne déclare aucune durée, et `retirer_etats_temporaires` la range à la fin.
var ripostes_actives: Array[Dictionary] = []


## Inscrit une riposte sur cette fiche — ce qu'un effet de type RIPOSTE laisse derrière lui en tombant. La
## formule est résolue ICI, une fois pour toutes (paliers de niveau et emplacements compris, voir
## EffetCapacite.formule_effective). Rend la phrase du journal, ou "" si l'effet n'est pas une riposte.
func ajouter_riposte(
		effet: EffetCapacite, nom_source: String, niveau_lanceur: int = 0,
		slots_en_plus: int = 0, niveau_effet: int = 0
) -> String:
	if effet == null or effet.type != GameConstants.Effect.RIPOSTE:
		return ""
	var rendu := EffetCapacite.new()
	rendu.type = GameConstants.Effect.DAMAGE
	rendu.cible_stat = effet.cible_stat
	rendu.type_degats = effet.type_degats
	rendu.formule = effet.formule_effective(niveau_lanceur, slots_en_plus, niveau_effet)
	# Les états que la riposte inflige partent avec elle. On passe par la porte de l'effet : le champ
	# singulier n'existe plus, un effet en porte autant qu'il veut.
	rendu.statuts_infliges = effet.les_etats_infliges()
	# INSTANT ne dure rien : une riposte instantanée ne s'inscrit nulle part. PERMANENT tient toute la
	# rencontre.
	if effet.duree_type == GameConstants.EffectDuration.INSTANT:
		return ""
	var base := effet.duree_tours
	var tours: int = effet.duree_effective(niveau_lanceur, base)
	if tours < 0:
		tours = base if base > 0 else PERMANENT
	ripostes_actives.append({ "effet": rendu, "nom": nom_source, "tours_restants": tours })
	var duree := Traduction.texte("ENTITE_RIPOSTE_TEXT_TANT_RENCONTRE") if tours == PERMANENT else Traduction.texte("ENTITE_RIPOSTE_TEXT_TOUR") % tours
	return Traduction.texte("ENTITE_RIPOSTE_TEXT_PRET_RIPOSTER") % [nom, nom_source, duree]


## Ripostes que cette fiche rend encore — ce que lit ApplicationEffets._les_ripostes_de, aux côtés de
## celles que portent ses états et ses capacités passives.
func get_ripostes_actives() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for entree in ripostes_actives:
		liste.append(entree)
	return liste

## Durée d'un effet traduite en horloges — le seul endroit où la doctrine des durées se lit, pour TOUS les
## effets, d20 comme d100 :
##
##   • INSTANT   : aucune durée prise en compte, l'effet agit sur-le-champ ;
##   • ROUNDS    : des tours de combat, et HORS COMBAT des minutes d'horloge (`MINUTES_PAR_ROUND`) ;
##   • HOURS     : des heures de l'horloge de partie ; le combat ne les consomme pas, chaque rencontre y
##                 ajoute `MINUTES_COMBAT` en se terminant (voir `FinDeCombat.clore_la_rencontre`) ;
##   • PERMANENT : sans échéance — jusqu'à une délivrance si `dispellable`, jamais sinon ;
##   • et l'option `temporaire`, SEULE EXCEPTION : l'effet est levé à la fin du combat, quelle que soit la
##                 durée annoncée (voir `retirer_etats_temporaires`).
##
## Rend { "tours": int, "heures": float }. Un `heures` > 0 veut dire que c'est l'HORLOGE qui décide, et
## `tours` vaut alors PERMANENT pour que le combat n'y touche pas. `tours` à 0 veut dire « rien à tenir ».
## Le TYPE décide de l'UNITÉ, jamais de l'EXISTENCE : un effet qui écrit une valeur sans poser son type
## compte bien ces tours ; seul INSTANT sans valeur ne tient rien.
static func horloges_d_une_duree(duree_type: int, valeur: int, hors_combat: bool = false) -> Dictionary:
	if duree_type == GameConstants.EffectDuration.PERMANENT:
		return { "tours": PERMANENT, "heures": 0.0 }
	if valeur <= 0:
		return { "tours": 0, "heures": 0.0 }
	if duree_type == GameConstants.EffectDuration.HOURS:
		return { "tours": PERMANENT, "heures": float(valeur) }
	if hors_combat:
		return {
			"tours": PERMANENT,
			"heures": float(valeur) * GameConstants.MINUTES_PAR_ROUND / 60.0,
		}
	return { "tours": valeur, "heures": 0.0 }


## Le nombre de TOURS que valent des heures d'horloge : une heure = 60 minutes, et un tour vaut
## MINUTES_PAR_ROUND minutes (un créneau de route de quatre heures en fait donc 240). C'est ce qui ramène
## une durée écrite en tours sur l'horloge de la carte, sans changer l'unité : voir avancer_le_temps.
static func tours_de_duree(heures: float) -> int:
	if heures <= 0.0:
		return 0
	return maxi(1, roundi(heures * 60.0 / GameConstants.MINUTES_PAR_ROUND))


## Pose un effet durable — un renfort, un affaiblissement — avec sa durée traduite en horloges. C'est LE
## point de pose des effets qui durent, en combat (`ApplicationEffets`) comme au camp : deux façons de
## poser un renfort feraient deux vérités sur sa durée. Rend "" quand l'effet ne tient rien.
##
## Rend la phrase de la MORT PAR LES CARACTÉRISTIQUES, comme `ajouter_etat`, ou "" s'il n'y a rien à dire.
func poser_un_effet_durable(nom_source: String, effet: EffetCapacite, valeur: int, niveau: int = 0,
		hors_combat: bool = false, niveau_lanceur: int = 0, niveau_slot: int = -1,
		niveau_sort: int = 0) -> String:
	if effet == null:
		return ""
	var horloges := horloges_d_une_duree(effet.duree_type, effet.duree_tours, hors_combat)
	var tours := int(horloges.tours)
	var heures := float(horloges.heures)
	if tours == 0 and heures <= 0.0:
		# Un renfort qui n'annonce aucune durée tient la sortie hors combat, et rien du tout en combat (un
		# renfort instantané n'a pas de sens). `DUREE_LONGUE_HORS_COMBAT` vaut la sortie entière, jusqu'à une
		# délivrance ou un repos.
		if not hors_combat:
			return ""
		tours = DUREE_LONGUE_HORS_COMBAT
	var debut := etats_actifs.size()
	var mort := ajouter_etat(nom_source, effet, valeur, -1, "", tours == PERMANENT, niveau,
			niveau_lanceur, niveau_slot, niveau_sort)
	for i in range(debut, etats_actifs.size()):
		etats_actifs[i]["tours_restants"] = tours
		if heures > 0.0:
			etats_actifs[i]["heures_restantes"] = heures
	return mort


## Hors combat, une durée écrite en ROUNDS se compte en minutes. Appelée à la fin d'une rencontre : ce qui
## restait de tours passe à l'horloge, et le combat ne le consomme plus.
##
## Sans elle, le compteur est gelé hors combat (`traiter_debut_tour` ne tourne qu'en combat) et les tours
## restants reviendraient tels quels dans la rencontre suivante.
func convertir_les_rounds_restants_en_minutes() -> void:
	for etat in etats_actifs:
		if etat.has("heures_restantes"):
			continue
		var restant := int(etat.get("tours_restants", PERMANENT))
		if restant == PERMANENT or restant <= 0:
			continue
		etat["heures_restantes"] = float(restant) * GameConstants.MINUTES_PAR_ROUND / 60.0
		etat["tours_restants"] = PERMANENT


## Ajoute un effet persistant (Buff, Debuff, Poison, etc.) sur l'entité.
## tours_restants : durée forcée (utile hors combat, où le décompte par tour n'a pas
## encore commencé). Sans valeur, c'est la durée de l'effet qui s'applique.
## `statut` : identifiant du statut du catalogue quand l'effet vient d'un état nommé
## (Poison, Bénédiction...) — c'est ce qui permet de l'afficher et de le retirer d'un coup.
##
## `effet` peut être NUL : c'est le cas des états qui sont une RÈGLE et non un modificateur (Charmé,
## Confus, Aveugle, un état de script) ; l'entrée porte alors l'identifiant du statut, qui fait vivre
## `a_le_statut()`, l'affichage et la sauvegarde. `permanent` l'emporte sur les deux durées, via la
## sentinelle PERMANENT que `traiter_debut_tour()` ne décompte jamais.
##
## `niveau` est le NIVEAU D'EFFET porté par l'entrée (voir EffetCapacite.formule_effective) : la valeur
## arrive déjà calculée, il voyage pour qu'un effet qui ronge le relise à chaque tic. 0 = aucun niveau.
## `niveau_lanceur` (niveau du personnage qui a lancé l'effet) et `niveau_slot` (EMPLACEMENT dépensé)
## voyagent sans servir encore : ils attendent la levée sélective. Sentinelles distinctes :
## `niveau_lanceur = 0` veut dire « personne » (piège, autel, potion), `niveau_slot = -1` « aucun
## emplacement dépensé » — un TOUR DE MAGIE en dépense un de niveau 0.
func ajouter_etat(nom_source: String, effet: EffetCapacite, valeur_calculee: int, tours_restants: int = -1, statut: String = "", permanent: bool = false, niveau: int = 0, niveau_lanceur: int = 0, niveau_slot: int = -1, niveau_sort: int = 0) -> String:
	var duree := tours_restants
	if permanent:
		duree = PERMANENT
	elif duree <= 0:
		duree = effet.duree_tours if effet != null else PERMANENT
	# Toute entrée posée passe par ici : c'est ici que se constate la mort par une caractéristique vidée
	# (une malédiction qui met une Force à zéro emporte sa victime sur-le-champ). Le portrait est pris
	# AVANT d'ajouter l'entrée — c'est la CHUTE qui tue. La phrase remonte à l'appelant, qui la journalise.
	var portrait := _portrait_des_caracteristiques()
	etats_actifs.append({
		"nom": nom_source,
		"effet": effet,
		"valeur": valeur_calculee,
		"tours_restants": duree,
		"statut": statut,
		# Le niveau d'effet voyage avec l'entrée (voir ajouter_etat) : un poison de niveau 3 ronge trois
		# fois sa formule, et deux doses du même état peuvent coexister.
		"niveau": niveau,
		# Les deux marques du lancement (voir ajouter_etat) attendent la levée sélective ; la sauvegarde
		# les emporte avec l'entrée.
		"niveau_lanceur": niveau_lanceur,
		"niveau_slot": niveau_slot,
		# Le niveau du SORT, que la levée de l'édition 5 compare à l'emplacement dépensé. 0 veut dire « ceci
		# n'est pas un sort » (piège, dalle, morsure) : le -1 de la capacité est ramené à 0 par l'appelant
		# (voir ApplicationEffets, « niveau_du_sort », et FicheCapacite.niveau_slot).
		# `niveau_slot` reste la TRACE de ce que le lanceur a PAYÉ (surclassement compris) : les deux nombres
		# diffèrent (un sort de niveau 3 lancé en emplacement 5).
		"niveau_sort": niveau_sort
	})
	var mort := verifier_mort_par_les_caracteristiques(portrait)
	borner_les_pv_actuels()
	return mort


## Jet qui résiste à un tic — il ne soigne PAS l'état : la victime échappe au tic de la période et
## l'état continue son œuvre (voir Statut.resiste_au_tic).
##
## Les mêmes champs que la libération, et c'est le système de la partie qui tranche :
##   • d100 : la CARACTÉRISTIQUE de l'état (`jet_stat`, Constitution par défaut) contre son `jet_seuil`,
##     un pourcentage — jet `1d100 + Fix(caractéristique / 4)` ;
##   • d20 : le TYPE de sauvegarde (`jet_sauvegarde`) contre le même `jet_seuil`, un degré de difficulté.
## Un seuil à 0 veut dire qu'il n'y a rien à jouer.
func _resiste_au_tic(statut: Statut, etat: Dictionary = {}) -> bool:
	if statut == null:
		return false
	# La sauvegarde ÉCRITE PAR LA SOURCE l'emporte sur celle du catalogue : l'entrée garde l'instantané
	# (`jet_sauvegarde`/`jet_seuil`, voir appliquer_statut), ce qui permet à un même état de demander
	# DD 16 ici et DD 14 ailleurs sans dupliquer sa ressource.
	var seuil: int = statut.jet_seuil
	if int(etat.get("jet_seuil", 0)) > 0:
		seuil = int(etat["jet_seuil"])
	if seuil <= 0:
		return false
	var type_du_jet: GameConstants.TypeSauvegarde = statut.jet_sauvegarde
	if etat.has("jet_sauvegarde"):
		var type_de_la_source := etat["jet_sauvegarde"] as GameConstants.TypeSauvegarde
		if type_de_la_source != GameConstants.TypeSauvegarde.AUCUNE:
			type_du_jet = type_de_la_source
	# Le mode part avec le système : en partie STRATÉGIQUE, une fiche qui juge un jet lit les mêmes règles que
	# le combat (voir ReglesStrategiques) ; le mode stratégique ÉTEND le d100.
	var regles := ReglesCombat.pour_systeme(GameState.get_systeme_de_regles(), GameState.mode_de_combat())
	var regles_d100 := regles as ReglesD100
	if regles_d100 != null:
		var cle := statut.jet_stat if not statut.jet_stat.is_empty() else "constitution"
		return regles_d100.jet_de_sauvegarde(get_stat_totale(cle), seuil)
	if type_du_jet == GameConstants.TypeSauvegarde.AUCUNE:
		return false
	var effet := EffetCapacite.new()
	effet.sauvegarde = type_du_jet
	return regles.jet_de_sauvegarde_d_effet(self, effet, seuil)


## Vrai pour un effet qui S'ÉPAISSIT à chaque tic — la maladie, un renfort qui monte : la valeur de son
## entrée est un COMPTEUR, et sa valeur de départ est donc ZÉRO — il ronge à sa première échéance.
func _ronge_a_chaque_tic(eff: EffetCapacite) -> bool:
	if eff == null or not eff.declencher_chaque_tour:
		return false
	return eff.type == GameConstants.Effect.CURSE or eff.type == GameConstants.Effect.BOOST


## ==============================================================================
## ÉTATS NOMMÉS (le catalogue Statuts : Poison, Paralysie, Bénédiction...)
## ==============================================================================
## Un état nommé s'installe dans `etats_actifs` : un effet = une entrée, chacune gardant l'identifiant
## de son statut. Dégâts/soins par tour et décompte des tours sont déjà gérés par traiter_debut_tour() :
## un état ne demande donc aucun code de plus.

## États auxquels cette fiche est INSENSIBLE (l'immunité au sommeil d'un elfe, celle au poison d'un
## mort-vivant). Rend les identifiants du CATALOGUE (Statuts), sans doublon, dans l'ordre des sources.
##
## TROIS SOURCES : le champ `statuts_immunises` de la fiche (monstre monté à la main, héros, créatures du
## bestiaire) ; celui de sa RACE, lu EN DIRECT sur sa définition, si bien qu'une retouche du .tres vaut
## aussi pour un personnage déjà créé ; les capacités PASSIVES qu'elle connaît (dons, talents de classe et
## de race, objets portés) et leurs EFFETS — seules les passives comptent, une immunité ne se lance pas.
##
## La capacité n'a plus de champ à elle : ce qu'elle protège est ce que ses EFFETS protègent. La seule
## forme lue est la liste `statuts_immunises` d'un effet ; le champ singulier `type_statuts` a été retiré.
func get_immunites() -> Array[String]:
	var liste: Array[String] = []
	_ajouter_immunites(liste, statuts_immunises)
	var def_race := get_definition_race()
	if def_race != null:
		_ajouter_immunites(liste, def_race.statuts_immunises)
	# Les immunités se lisent sur les EFFETS des capacités PASSIVES, dans leurs trois paquets, quel que
	# soit leur type : `_les_effets_qui_me_protegent` ne suffit pas ici, il ne retient que les effets dont
	# le TYPE est une immunité (un don qui rend insensible au sommeil reste un don).
	for cap in get_capacites_passives():
		if cap == null:
			continue
		for paquet in [cap.effets, cap.effets_hit, cap.effets_miss]:
			for element in paquet:
				var effet_passif: EffetCapacite = element
				if effet_passif != null:
					_ajouter_immunites(liste, effet_passif.statuts_immunises)
	# Les immunités écrites comme effets (un don qui porte IMMUNITE_STATUTS, une protection lancée, un état
	# du catalogue qui protège) rejoignent la MÊME liste que le champ `statuts_immunises`. C'est ce qui fait
	# de `est_immunise_contre` — et de `appliquer_statut`, son unique appelant — le seul juge.
	for effet in _les_effets_qui_me_protegent():
		# La liste de l'effet, lue QUEL QUE SOIT SON TYPE : ce qu'un pouvoir protège n'a pas à être
		# lui-même une « immunité ». C'est la seule forme ; `IMMUNITE_CAPACITE` lit `types_capacites`, son
		# pendant pour les capacités.
		_ajouter_immunites(liste, effet.statuts_immunises)
	return liste


## Verse les identifiants d'un paquet dans la liste, en sautant les vides et les doublons.
func _ajouter_immunites(liste: Array[String], paquet: PackedStringArray) -> void:
	for id: String in paquet:
		if not id.is_empty() and not liste.has(id):
			liste.append(id)


## Vrai si un état du catalogue ne peut PAS être posé sur cette fiche (voir get_immunites).
func est_immunise_contre(id_statut: String) -> bool:
	return not id_statut.is_empty() and get_immunites().has(id_statut)


## Immunités portées par un effet (voir GameConstants.Effect). Une immunité est un effet comme un autre
## (IMMUNITE_TYPE_DEGATS, IMMUNITE_STATUTS, IMMUNITE_CAPACITE, IMMUNITE_SORT_NIVEAU) : elle se POSE sur la
## cible le temps de sa durée (voir poser_un_effet_durable), ou vient gratuitement d'une capacité PASSIVE
## ou d'un ÉTAT du catalogue. Cette fonction réconcilie les trois sources et elle est la SEULE à savoir où
## chercher.
##
## Les trois listes d'une capacité comptent, comme `contient_un_effet` : une immunité importée peut vivre
## dans `effets_hit`. Pour un ÉTAT, c'est l'effet RETENU écrit dans l'entrée (voir appliquer_statut).
func _les_effets_qui_me_protegent() -> Array[EffetCapacite]:
	var liste: Array[EffetCapacite] = []
	for etat in etats_actifs:
		var effet: EffetCapacite = etat.get("effet")
		if effet != null and _est_une_immunite(effet.type):
			liste.append(effet)
	for cap in get_capacites_passives():
		if cap == null:
			continue
		for paquet in [cap.effets, cap.effets_hit, cap.effets_miss]:
			for element in paquet:
				var effet: EffetCapacite = element
				if effet != null and _est_une_immunite(effet.type):
					liste.append(effet)
	return liste


## Vrai si ce type d'effet est une PROTECTION — celles-ci, et rien d'autre. Un seul endroit, pour qu'une
## protection ajoutée soit vue par tous ses lecteurs (`_modificateurs`, `ApplicationEffets`, ici).
##
## Elle sert aussi de filtre : être de cette famille, c'est ne compter dans AUCUN total — une protection
## n'est pas un bonus (voir `_modificateurs`, qui les écarte). Le paramètre ne s'appelle PAS `type_effet` :
## la fiche a déjà un champ de ce nom (le type de dégâts de son attaque naturelle).
static func _est_une_immunite(type_d_effet: int) -> bool:
	return type_d_effet == GameConstants.Effect.IMMUNITE_TYPE_DEGATS \
		or type_d_effet == GameConstants.Effect.IMMUNITE_STATUTS \
		or type_d_effet == GameConstants.Effect.IMMUNITE_CAPACITE \
		or type_d_effet == GameConstants.Effect.IMMUNITE_SORT_NIVEAU \
		or type_d_effet == GameConstants.Effect.IMMUNITE_TYPES \
		or type_d_effet == GameConstants.Effect.PROTECTION_MAGIQUE


## Le mot qui protège cette fiche, ou "" : une immunité qu'elle porte refuse l'un des TYPES D'ATTAQUE
## présentés. C'est le juge de `Effect.IMMUNITE_TYPES` : `ApplicationEffets` lui passe les mots d'un effet
## qui arrive (`ReglesCombat.types_de_l_effet`) et écarte CET effet-là — la seule immunité qui refuse
## l'effet ENTIER.
##
## Il rend le MOT, et pas seulement oui ou non : c'est ce mot que le journal annonce. Comparaison en
## minuscules, sans espaces autour (voir `ReglesCombat._ajouter_un_type`) ; un mot vide est ignoré.
func mot_immunise_parmi(des_types: Array[String]) -> String:
	for effet in _les_effets_qui_me_protegent():
		if effet.type != GameConstants.Effect.IMMUNITE_TYPES:
			continue
		for mot in des_types:
			var cherche := str(mot).strip_edges().to_lower()
			if cherche.is_empty():
				continue
			for immunise in effet.types_immunises:
				if str(immunise).strip_edges().to_lower() == cherche:
					return cherche
	return ""


## Vrai si une immunité portée par cette fiche protège de ce TYPE DE DÉGÂTS. C'est ce que lit
## `ReglesCombat.mitiger` en premier : rien ne passe, et l'absorption ne rend rien.
##
## Elle lit la liste `types_degats_proteges` de l'effet, qui peut nommer PLUSIEURS types — un ÉLÉMENT (feu,
## poison…) et un TYPE D'ATTAQUE (tranchant, perforant…) — la même liste que lisent une RÉSISTANCE et une
## ABSORPTION. `EffetCapacite.type_degats` n'est lu par aucune protection : il reste l'élément des dégâts
## INFLIGÉS.
##
## `categorie_de_la_source` et `matiere_de_la_source` sont la CATÉGORIE et la MATIÈRE de ce qui frappe : une
## immunité s'ouvre devant une source STRICTEMENT supérieure à la sienne (`GameConstants.protection_percee`),
## et chaque axe qu'elle annonce doit être rempli. Les deux côtés sont exigés : une immunité qui ne se
## prononce pas (AUCUN/AUCUNE, le défaut) n'est JAMAIS percée, et une source muette ne perce rien.
func est_immunise_au_type_de_degats(
	type_degat: GameConstants.TypeDegats,
	categorie_de_la_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN,
	matiere_de_la_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
) -> bool:
	for effet in _les_effets_qui_me_protegent():
		if effet.type == GameConstants.Effect.IMMUNITE_TYPE_DEGATS \
				and effet.types_degats_proteges.has(type_degat) \
				and not GameConstants.protection_percee(
					categorie_de_la_source, matiere_de_la_source, effet.rarete, effet.matiere_qui_perce):
			return true
	return false


## Vrai si cette fiche écarte une CAPACITÉ ENTIÈRE — immunisée à cette capacité-là, ou aux sorts de ce
## niveau d'emplacement.
##
## `niveau_depense` : le niveau d'emplacement réellement dépensé, ou -1 quand la question ne se pose pas
## (pouvoir du classeur, arme, piège). « Insensible aux sorts de niveau 0 » doit marcher : 0 n'est donc PAS
## la valeur « je ne sais pas » — c'est -1, et c'est pour cela qu'elle est le défaut.
func ecarte_la_capacite(capacite: FicheCapacite, niveau_depense: int = -1) -> bool:
	if capacite == null:
		return false
	for effet in _les_effets_qui_me_protegent():
		if effet.type == GameConstants.Effect.IMMUNITE_CAPACITE:
			# Une protection peut nommer PLUSIEURS capacités, et il suffit qu'UNE des capacités nommées soit
			# celle qui arrive.
			for capacite_nommee in effet.types_capacites:
				if _est_la_meme_capacite(capacite_nommee, capacite):
					return true
		elif effet.type == GameConstants.Effect.IMMUNITE_SORT_NIVEAU and niveau_depense >= 0:
			if _niveau_vise(effet.formule) == niveau_depense:
				return true
	# Elle ne dit RIEN de la protection anti-magie, volontairement : c'est une question GRATUITE, posée pour
	# savoir si un effort servirait à quelque chose (l'IA la pose à chaque cible), alors que la protection,
	# elle, SE DÉPENSE. Les deux questions vivent séparément :
	#   • ici — « ce sort me fait-il quelque chose ? » (les immunités), sans conséquence ;
	#   • `protection_magique_contre`, juste en dessous — « j'arrête ce sort, et voilà ce que ça me coûte ».
	return false


## Ce que la protection anti-magie fait de ce sort — PROTEGE, RENVOIE, ABSORBE —, ou `AUCUNE` quand rien ne
## s'y oppose. Pendant CONSOMMANT de `ecarte_la_capacite`, appelé par `ApplicationEffets` au moment où le
## sort tombe.
##
## APPELER CETTE FONCTION, C'EST DÉPENSER LA PROTECTION : elle retire du sort son niveau de la valeur qui lui
## reste et la DISSIPE quand il n'en reste plus. Pour savoir sans rien coûter, voir `ecarte_la_capacite`.
## La valeur vit sur l'ENTRÉE DE L'ÉTAT (`etat["valeur"]`) et non sur l'effet, donnée PARTAGÉE par tout le
## jeu : elle est ainsi INDIVIDUELLE et voyage avec la sauvegarde (voir `synchroniser_etats`).
##
## Un sort d'un niveau au-dessus du maximum de la protection passe sans rien entamer. `niveau_depense` :
## l'emplacement réellement payé (voir `niveau_d_emplacement_depense`) ; une valeur négative — pouvoir,
## arme, piège : rien n'est dépensé — ne rencontre jamais de protection.
func protection_magique_contre(niveau_depense: int) -> GameConstants.ProtectionMagique:
	if niveau_depense < 0:
		return GameConstants.ProtectionMagique.AUCUNE
	# On parcourt DU DERNIER AU PREMIER : une entrée peut disparaître en marchant (la protection se dissipe).
	for i in range(etats_actifs.size() - 1, -1, -1):
		var etat: Dictionary = etats_actifs[i]
		var effet: EffetCapacite = etat.get("effet")
		if effet == null or effet.type != GameConstants.Effect.PROTECTION_MAGIQUE:
			continue
		if niveau_depense > maxi(0, effet.niveau_max_du_sort):
			continue
		# La valeur diminue du niveau du sort. Une protection à 0 (le défaut) ne protège de RIEN : elle
		# s'épuise au premier sort — c'est ce qui la distingue d'une immunité.
		var restant: int = int(etat.get("valeur", 0)) - niveau_depense
		etat["valeur"] = restant
		var quoi: GameConstants.ProtectionMagique = effet.protection_magique
		if restant <= 0:
			etats_actifs.remove_at(i)
		return quoi
	return GameConstants.ProtectionMagique.AUCUNE


## Deux capacités sont-elles LA MÊME ? Par identité d'abord (donnée partagée), sinon par IDENTIFIANT : un
## objet ou un pouvoir COPIÉ est un autre objet en mémoire (voir FicheItem.creer_copie).
static func _est_la_meme_capacite(a: FicheCapacite, b: FicheCapacite) -> bool:
	if a == null or b == null:
		return false
	if a == b:
		return true
	return not a.id.is_empty() and a.id == b.id


## Le NIVEAU qu'une formule d'immunité annonce (IMMUNITE_SORT_NIVEAU). AUCUN DÉ N'EST LANCÉ ICI : cette
## lecture a lieu à chaque coup encaissé et tirer un dé déplacerait la suite des tirages d'un combat. Une
## formule qui n'est pas un nombre rend -1 : aucune immunité ne peut viser un niveau négatif.
static func _niveau_vise(formule: String) -> int:
	var texte := formule.strip_edges()
	return texte.to_int() if texte.is_valid_int() else -1


## Applique un statut du catalogue à cette fiche. `tours` = -1 pour prendre la durée du statut.
## Renvoie les phrases de journal (« Ragnar : Poison (6 tours) »).
##
## Un état déjà en place est REMPLACÉ, pas empilé : la dernière relance la durée (sinon un poison
## deviendrait un arrêt de mort).
##
## C'est le point de passage UNIQUE des états : les quatre sources (capacité, arme, attaque naturelle,
## événement ou piège) viennent ici, et c'est donc ici que l'immunité d'un don s'applique.
##
## Le niveau le plus fort parmi les instances DÉJÀ POSÉES de cet état (0 s'il n'y en a aucune) : il fait
## que réappliquer un état ne l'affaiblit jamais, et la durée se relance sans perdre la force acquise.
func _niveau_le_plus_fort(id_statut: String) -> int:
	for etat in etats_actifs:
		if str(etat.get("statut", "")) == id_statut:
			return maxi(0, int(etat.get("niveau", 0)))
	return 0


## `niveau` est le NIVEAU D'EFFET que la source donne à cet état (voir EffetCapacite.formule_effective) : il
## multiplie la formule de base des effets de l'état et voyage avec l'entrée (0 = aucun niveau).
## `resistible` DIT QUE CET ÉTAT VIENT D'UN EFFET SUBI : la cible tente alors sa RÉSISTANCE MAGIQUE AUX
## ÉTATS (voir `statuts_resistance` et ReglesCombat.resister_aux_statuts). FAUX par défaut, ce qui PROTÈGE
## ce que le moteur pose lui-même (état de départ d'un combat, objet porté, la mort) ; un état FAVORABLE ne
## se résiste jamais, c'est le CATALOGUE qui le dit.
##
## Écrasement selon le catalogue : `Statut.cumulable` VRAI, chaque application vit à côté des autres ;
## sinon UNE SEULE INSTANCE, LA PLUS ÉLEVÉE — le niveau le plus fort reste, et la durée est relancée.
func appliquer_statut(id: String, tours: int = -1, nom_source: String = "", source: EffetCapacite = null,
		force_permanent: bool = false, niveau: int = 0, resistible: bool = false,
		niveau_lanceur: int = 0, niveau_slot: int = -1, niveau_sort: int = 0) -> Array[String]:
	var logs: Array[String] = []
	var statut := Statuts.get_statut(id)
	if statut == null:
		logs.append(Traduction.texte("ENTITE_STATUT_TEXT_ETAT_INCONNU") % id)
		return logs
	if est_immunise_contre(id):
		# Rien n'est posé, et le journal le DIT : sans quoi le joueur croirait à un poison qui n'a pas pris.
		logs.append(Traduction.texte("ENTITE_STATUT_TEXT_IMMUNISE_CONTRE") % [nom, statut.nom])
		return logs

	# La résistance magique aux états vient APRÈS l'immunité (voir `statuts_resistance`) : l'immunité est une
	# promesse ABSOLUE, la résistance un POURCENTAGE qu'on TENTE. Une cible insensible ne tire donc rien du
	# tout, et c'est l'ordre des deux phrases au journal.
	# `resistible` est déclaré par l'APPELANT (les quatre chemins qui portent un état hostile) ; le défaut
	# (faux) protège tout ce que le moteur pose lui-même — la mort, les résistances de naissance, la seconde
	# forme d'un patron. C'est la même prudence que la liste `statuts_au_depart`.
	# AUCUN DÉ N'EST CONSOMMÉ QUAND LA VALEUR EST NULLE : l'ordre des tirages d'un combat est INCHANGÉ.
	if resistible and ReglesCombat.resister_aux_statuts(self, statut):
		logs.append(Traduction.texte("ENTITE_STATUT_TEXT_RESISTE") % [nom, statut.nom])
		return logs

	# Poser « Mort » sur un vivant, c'est le faire mourir : `Statut.reserve_aux_morts` dit déjà que « Mort » et
	# « Cendres » sont ceux « qu'un VIVANT ne peut pas porter ». Une créature vivante ne peut donc pas les
	# RECEVOIR — le seul sens est qu'elle tombe.
	#
	# La mort s'écrit à UN SEUL ENDROIT (`tomber_si_mort`) : on met les PV à zéro et c'est LUI qui pose l'état,
	# efface les autres, range le corps et signale la quête. Pas de récursion : au retour, `est_vivant()` est
	# faux, donc la garde laisse passer la pose faite par la chute.
	if statut.reserve_aux_morts and est_vivant():
		var pv_avant := pv_actuels
		pv_actuels = 0
		tomber_si_mort(pv_avant)
		logs.append("%s : %s" % [nom, statut.nom])
		return logs

	# Ce qui arrive à l'état déjà posé, selon le CATALOGUE (voir Statut.cumulable) :
	#   • CUMULABLE : on ne retire RIEN, la nouvelle application vit à côté, avec SA force et son compteur
	#     de tic à elle ;
	#   • NON CUMULABLE : on retire, MAIS LE NIVEAU LE PLUS FORT RESTE — réappliquer un état ne l'affaiblit
	#     jamais. Tout ce qui suit utilise donc `niveau_retenu`, et non `niveau`.
	var niveau_retenu := niveau
	# Les marques suivent la même règle que la force (voir ajouter_etat) : quand l'application précédente
	# était la plus forte, c'est ELLE qui reste, donc le lanceur le plus fort. On les relit AVANT de retirer.
	var lanceur_retenu := niveau_lanceur
	var slot_retenu := niveau_slot
	# Le niveau du sort, pour la même raison : c'est lui que la levée du 5e compare, donc il doit être celui
	# de l'instance QUI RESTE.
	var sort_retenu := niveau_sort
	if statut.cumulable:
		pass
	else:
		var marques_posees := _marques_du_statut(id)
		niveau_retenu = maxi(niveau, _niveau_le_plus_fort(id))
		lanceur_retenu = maxi(niveau_lanceur, int(marques_posees.get("niveau_lanceur", 0)))
		slot_retenu = maxi(niveau_slot, int(marques_posees.get("niveau_slot", -1)))
		sort_retenu = maxi(niveau_sort, int(marques_posees.get("niveau_sort", 0)))
		retirer_statut(id)

	var permanent: bool = force_permanent
	var duree: int = PERMANENT if force_permanent else statut.duree_tours
	var en_heures: bool = false
	var heures_annoncees: float = 0.0
	# La durée vient du POUVOIR quand il en annonce une (5e écrit « for 1 minute », « for 1 hour ») : elle
	# prend le pas sur celle du catalogue, et un état que le catalogue dit PERMANENT cesse de l'être le temps
	# du pouvoir. `force_permanent` l'emporte sur TOUT (état d'un OBJET, qui tient tant qu'on le porte).
	# Son TYPE dit comment elle se compte (voir horloges_d_une_duree) : ROUNDS donne des tours, HOURS des
	# heures d'horloge, PERMANENT aucune échéance ; INSTANT laisse vivre l'état la durée de son catalogue.
	if force_permanent:
		permanent = true
		duree = PERMANENT
	elif source != null and source.duree_type != GameConstants.EffectDuration.INSTANT:
		# `tours > 0` : une durée déjà calculée par les paliers de niveau ; sinon la valeur déclarée par l'effet.
		var valeur: int = tours if tours > 0 else source.duree_tours
		match source.duree_type:
			GameConstants.EffectDuration.PERMANENT:
				permanent = true
				duree = PERMANENT
			GameConstants.EffectDuration.HOURS:
				if valeur > 0:
					permanent = false
					en_heures = true
					heures_annoncees = float(valeur)
				elif statut.duree_heures > 0.0:
					permanent = false
					en_heures = true
					heures_annoncees = statut.duree_heures
				elif statut.duree == GameConstants.EffectDuration.PERMANENT:
					permanent = true
					duree = PERMANENT
				else:
					duree = statut.duree_tours
			_:
				# ROUNDS : une valeur > 0 remplace celle du catalogue, même si l'état vit d'habitude en heures.
				if valeur > 0:
					permanent = false
					duree = valeur
				elif statut.duree == GameConstants.EffectDuration.PERMANENT:
					permanent = true
					duree = PERMANENT
				elif statut.duree_heures > 0.0 and tours <= 0:
					permanent = false
					en_heures = true
					heures_annoncees = statut.duree_heures
				else:
					permanent = false
					duree = tours if tours > 0 else statut.duree_tours
	else:
		# Aucun pouvoir ne se prononce : la durée du catalogue (ou celle que l'appelant a déjà calculée).
		if statut.duree == GameConstants.EffectDuration.PERMANENT:
			permanent = true
			duree = PERMANENT
		elif tours > 0:
			duree = tours
		elif statut.duree_heures > 0.0:
			en_heures = true
			heures_annoncees = statut.duree_heures
		else:
			duree = statut.duree_tours
	var periode_retenue: float = statut.periode_heures
	if source != null and source.periode_de_l_etat_heures > 0.0:
		periode_retenue = source.periode_de_l_etat_heures
	var nom_etat := nom_source if not nom_source.is_empty() else statut.nom
	var debut := etats_actifs.size()
	var mort := ""
	for effet in statut.effets:
		if effet == null:
			continue
		# Les dégâts par tour viennent de la SOURCE quand elle en annonce : la formule (1d6) et l'ÉLÉMENT
		# (froid) sont ceux de l'ARME ou du POUVOIR qui a posé l'état. Sinon l'état suit son catalogue.
		var retenu := _effet_par_tour(effet, source)
		# Ce qui ronge ne ronge pas d'avance : un effet qui s'ÉPAISSIT à chaque tic part de ZÉRO, son premier
		# point tombe à sa PREMIÈRE ÉCHÉANCE ; un malus ordinaire est tiré tout de suite.
		# Le niveau d'effet entre ici : la valeur part de la formule EFFECTIVE — un poison de niveau 3
		# applique trois fois son « 1d3 » sans dupliquer d'entrée du catalogue.
		var depart := 0 if _ronge_a_chaque_tic(retenu) else DiceUtils.get_value(retenu.formule_effective(0, 0, niveau_retenu))
		var phrase := ajouter_etat(nom_etat, retenu, depart, duree, id, permanent, niveau_retenu,
				lanceur_retenu, slot_retenu, sort_retenu)
		if mort.is_empty():
			mort = phrase

	# Un état SANS effet est une RÈGLE (Charmé, Confus, Aveugle, un état de script) : il lui faut tout de
	# même son entrée, sans quoi `a_le_statut()` ne le verrait pas, l'affichage l'ignorerait et la
	# sauvegarde le perdrait.
	if statut.effets.is_empty():
		var phrase := ajouter_etat(nom_etat, null, 0, duree, id, permanent, niveau_retenu,
				lanceur_retenu, slot_retenu, sort_retenu)
		if mort.is_empty():
			mort = phrase

	# La sauvegarde qui libère, recopiée du POUVOIR sur ce qui vient d'être posé : le type, la difficulté
	# ÉCRITE (« DC 14 ») et l'intention de la rejouer à chaque tour. Un instantané, non un lien : l'entrée
	# survit à la sauvegarde sans traîner la capacité entière. C'est ce que relit
	# `tenter_sauvegardes_d_etats`, et deux paralysies de sources différentes peuvent différer.
	if source != null:
		for i in range(debut, etats_actifs.size()):
			etats_actifs[i]["jet_sauvegarde"] = source.sauvegarde
			etats_actifs[i]["jet_seuil"] = source.dd_fixe
			etats_actifs[i]["par_tour"] = source.sauvegarde_par_tour
			# L'option temporaire du pouvoir vit SUR L'ENTRÉE, parce que l'effet posé vient du CATALOGUE :
			# sans cette copie, un état « juste pour cette rencontre » ne se distinguerait pas de l'état
			# de catalogue qui porte le même identifiant.
			if source.temporaire:
				etats_actifs[i]["temporaire"] = true

	# Un état qui vit en HEURES tient sur l'horloge (PERMANENT côté tours) : le combat ne le consomme pas, et
	# la fin d'une rencontre ajoute ses MINUTES_COMBAT à l'horloge (voir FinDeCombat.clore_la_rencontre).
	if en_heures:
		for i in range(debut, etats_actifs.size()):
			etats_actifs[i]["tours_restants"] = PERMANENT
			etats_actifs[i]["heures_restantes"] = heures_annoncees
			etats_actifs[i]["heures_depuis_le_tic"] = 0.0
			etats_actifs[i]["periode_heures"] = periode_retenue

	if en_heures:
		logs.append("%s : %s (%s)" % [nom, statut.nom, get_texte_heures(heures_annoncees)])
	else:
		logs.append("%s : %s%s" % [
			nom, statut.nom, "" if permanent or duree <= 0 else Traduction.texte("ENTITE_STATUT_TEXT_TOURS") % duree
		])

	# Une caractéristique tombée à zéro tue — la phrase vient des entrées elles-mêmes (`ajouter_etat`), ici
	# on ne fait que la reporter au journal.
	if not mort.is_empty():
		logs.append(mort)
	return logs


## Pose un état pour une durée en HEURES DE JEU (le temps de ville), celle des sacrements du temple :
## « une bénédiction tient 24 h ». Elle est mesurée par l'horloge de la partie (`GameState.temps`) et non
## par les tours de combat : voir `avancer_le_temps`.
##
## La durée en tours reste celle, longue, de la sortie : un combat n'use donc pas l'état.
func appliquer_statut_pour_heures(id: String, heures: float, nom_source: String = "") -> Array[String]:
	var debut := etats_actifs.size()
	var logs := appliquer_statut(id, DUREE_LONGUE_HORS_COMBAT, nom_source)
	if etats_actifs.size() == debut:
		# Rien n'a été posé (immunité, état inconnu, durée nulle) : le journal qui l'explique est déjà écrit.
		return logs
	for i in range(debut, etats_actifs.size()):
		etats_actifs[i]["tours_restants"] = PERMANENT
		etats_actifs[i]["heures_restantes"] = heures
	if not logs.is_empty():
		logs[logs.size() - 1] = "%s : %s (%s)" % [nom, Statuts.get_nom(id), get_texte_heures(heures)]
	return logs


## Le temps de ville passe — une route, une nuit, un pas de donjon : tout passe par
## `GameState.avancer_le_temps`, qui appelle ceci pour chaque membre de la guilde. Les états posés EN
## HEURES s'égrènent et s'effacent à l'échéance. Renvoie les phrases à journaliser.
##
## `tours_ecoules` est le nombre de TOURS DE COMBAT que ce temps représente hors combat : un pas de donjon
## (ou une fouille, un geste) en vaut UN (`GameState.avancer_de_minutes(..., 1)`), et une ÉTAPE DE ROUTE
## vaut 60 × heures / MINUTES_PAR_ROUND tours (voir `tours_de_duree` et worldmap._clore_le_creneau — quatre
## heures de marche font 240 tours). Chaque tour rejoue alors `traiter_debut_tour` : les états qui MORDENT à
## chaque tour (poison, dégâts continus, régénération) font leur tic et perdent un tour, exactement comme en
## combat ; les états passés à l'horloge en minutes à la fin d'un combat mordent aussi, chacun autant de fois
## que leurs minutes restantes le permettent. Sans `tours_ecoules` (nuit, artisanat), seuls les états en
## heures s'égrènent — les autres restent gelés pour le prochain combat.
func avancer_le_temps(heures: float, tours_ecoules: int = 0) -> Array[String]:
	var logs: Array[String] = []
	if heures <= 0.0 and tours_ecoules <= 0:
		return logs
	# 1. LES TOURS ÉCOULÉS HORS COMBAT (un pas = un tour) : même porte que le début de tour d'un combat.
	# `true` : les états qui vivent SUR L'HORLOGE (heures_restantes) sont tirés à part juste après, pour
	# n'être comptés qu'autant que leur horloge le permet (voir _tic_des_etats_en_heures).
	for _tour in range(maxi(0, tours_ecoules)):
		if not est_vivant():
			break
		logs.append_array(traiter_debut_tour(true))
	# 2. LES ÉTATS D'HORLOGE QUI MORDENT À CHAQUE TOUR : un poison sorti du combat (durée passée en minutes)
	# mord une fois par tour écoulé, MAIS jamais au-delà de ses minutes restantes — sinon 240 tours d'étape
	# feraient frapper 240 fois un poison qui n'en avait que cinq. Le tic tombe avant l'échéance d'horloge.
	_tic_des_etats_en_heures(tours_ecoules, logs)
	if heures <= 0.0:
		return logs
	var eteints := {}
	for i in range(etats_actifs.size() - 1, -1, -1):
		var etat: Dictionary = etats_actifs[i]
		if not etat.has("heures_restantes"):
			continue
		# Le tic d'abord, l'échéance ensuite, et il peut y en avoir PLUSIEURS : une nuit de huit heures fait
		# ronger DEUX fois une maladie qui sévit toutes les six. L'accumulateur vit sur l'ENTRÉE
		# (`heures_depuis_le_tic`) : il survit donc à une sauvegarde, comme la valeur rongée.
		var periode := float(etat.get("periode_heures", 0.0))
		if periode > 0.0 and etat.effet != null:
			var depuis := float(etat.get("heures_depuis_le_tic", 0.0)) + heures
			while depuis >= periode:
				depuis -= periode
				_tic_d_un_etat(etat, logs)
			etat["heures_depuis_le_tic"] = depuis
		var reste := float(etat["heures_restantes"]) - heures
		if reste > 0.0:
			etat["heures_restantes"] = reste
			continue
		# Plusieurs entrées peuvent porter le même état (une par effet) : on ne l'annonce qu'une fois.
		eteints[str(etat.get("nom", ""))] = true
		etats_actifs.remove_at(i)
	for nom_etat in eteints:
		logs.append(Traduction.texte("ENTITE_AVANCER_LE_TEMPS_TEXT") % [nom_etat, nom])
	borner_les_pv_actuels()
	return logs


## Le tic des états portés SUR L'HORLOGE (`heures_restantes`) qui mordent à chaque tour (un poison sorti
## du combat, dont la durée est passée en minutes — un tour vaut MINUTES_PAR_ROUND minutes) : ils mordent
## une fois par tour écoulé, tant que leur horloge leur laisse des tours. Un état qui a déjà épuisé son
## horloge ne frappe donc PAS dans le vide avant que l'échéance ne le retire (voir avancer_le_temps).
##
## Les états à PÉRIODE d'heures (une maladie) ne passent pas par ici : c'est `avancer_le_temps` qui les joue
## à leur rythme, sur les heures.
func _tic_des_etats_en_heures(tours_ecoules: int, logs: Array[String]) -> void:
	if tours_ecoules <= 0 or not est_vivant():
		return
	for etat in etats_actifs:
		if not est_vivant():
			return
		var eff: EffetCapacite = etat.get("effet")
		if eff == null or not eff.declencher_chaque_tour:
			continue
		if not etat.has("heures_restantes") or float(etat.get("periode_heures", 0.0)) > 0.0:
			continue
		var tours_restants := maxi(0, roundi(
			float(etat["heures_restantes"]) * 60.0 / GameConstants.MINUTES_PAR_ROUND
		))
		for _tour in range(mini(tours_ecoules, tours_restants)):
			if not est_vivant():
				return
			_tic_d_un_etat(etat, logs)


## Les EFFETS NÉFASTES portés par cette fiche dont la durée restante se compte EN TOURS et qui vont S'ACHEVER
## dans les `tours` prochains tours : de quoi PRÉVENIR le joueur avant un créneau de route (voir
## `GameState.get_avertissement_des_effets_en_tours`). Une entrée par effet : `{ "nom", "tours_restants" }`,
## les doublons d'un même effet fondus à la durée la plus longue.
##
## « En tours » veut dire : un état qui se décompte en tours de combat (`tours_restants` positif), ou un état
## passé à l'horloge en minutes à la fin d'une rencontre (`heures_restantes`, sans période) — ses minutes
## redeviennent des tours pour l'avertissement, un tour valant MINUTES_PAR_ROUND minutes. Les états qui ne
## nuisent pas (renforts, bénédictions) sont ignorés : seuls les dégâts et les états subis préviennent.
func get_effets_nefastes_en_tours(tours: int) -> Array[Dictionary]:
	var resultat: Array[Dictionary] = []
	if tours <= 0 or not est_vivant():
		return resultat
	var par_nom := {}
	for etat in etats_actifs:
		var restant := _tours_restants_comptes(etat)
		if restant <= 0 or restant > tours:
			continue
		if not _etat_est_nefaste(etat):
			continue
		var nom_effet := _nom_affiche_de_l_etat(etat)
		if not par_nom.has(nom_effet):
			par_nom[nom_effet] = restant
		else:
			par_nom[nom_effet] = maxi(int(par_nom[nom_effet]), restant)
	for nom_effet in par_nom:
		resultat.append({ "nom": nom_effet, "tours_restants": int(par_nom[nom_effet]) })
	return resultat


## Le nombre de TOURS que cet état a encore à vivre, quand sa durée se lit en tours ; 0 pour un état
## permanent, un état en HEURES à période (une maladie, jouée à l'heure) ou un état instantané.
func _tours_restants_comptes(etat: Dictionary) -> int:
	if etat.has("heures_restantes"):
		if float(etat.get("periode_heures", 0.0)) > 0.0:
			return 0
		return maxi(0, roundi(
			float(etat["heures_restantes"]) * 60.0 / GameConstants.MINUTES_PAR_ROUND
		))
	var restant := int(etat.get("tours_restants", PERMANENT))
	if restant <= 0:
		return 0
	return restant


## Cet état NUIT-il à son porteur ? Le CATALOGUE tranche quand l'état y est (`Statut.positif`), sinon la
## nature de l'effet (dégâts ou malédiction). Jamais un nom d'état écrit ici.
func _etat_est_nefaste(etat: Dictionary) -> bool:
	var statut := Statuts.get_statut(str(etat.get("statut", "")))
	if statut != null:
		return not statut.positif
	var effet: EffetCapacite = etat.get("effet")
	if effet == null:
		return false
	return effet.type == GameConstants.Effect.DAMAGE or effet.type == GameConstants.Effect.CURSE


## Le nom que le joueur lit pour un état : celui du catalogue, sinon son identifiant, sinon son nom de source
## — la même lecture que `get_effets_actifs`.
func _nom_affiche_de_l_etat(etat: Dictionary) -> String:
	var statut := Statuts.get_statut(str(etat.get("statut", "")))
	if statut != null:
		return statut.nom
	var id := str(etat.get("statut", ""))
	return id if not id.is_empty() else str(etat.get("nom", ""))


## L'effet RETENU pour un état posé : celui du catalogue, sauf quand la SOURCE le personnalise.
##
## DEUX VOIES, la seconde l'emporte :
##   • la voie historique — un effet marqué `declencher_chaque_tour` (le venin d'une morsure glaciale)
##     donne sa `formule` et son `type_degats`, et ne touche à rien d'autre ;
##   • les RÉGLAGES DE L'ÉTAT POSÉ (`EffetCapacite.formule_de_l_etat`, `remplacer_le_type_de_degats_de_l_etat`,
##     `remplacer_la_cible_de_l_etat`) : explicites, ils marchent même sans `declencher_chaque_tour` et
##     remplacent champ par champ ce que le catalogue déclare (une maladie qui ronge la Constitution,
##     un `ongoing` de froid, une formule propre à la source).
##
## Un effet qui ne se déclenche PAS chaque tour et ne porte aucun réglage est ignoré : ce sont les riders de
## l'import 5e, dont les dés sont ceux du COUP — sans quoi un rider à « 0 » dégât annulerait un poison. La
## copie est OBLIGATOIRE : l'effet du catalogue est partagé par tout le jeu, on n'écrit pas dedans.
func _effet_par_tour(effet_catalogue: EffetCapacite, source: EffetCapacite) -> EffetCapacite:
	if source == null:
		return effet_catalogue
	var formule_etat: String = source.formule_de_l_etat.strip_edges()
	var a_des_reglages: bool = not formule_etat.is_empty() \
			or source.remplacer_le_type_de_degats_de_l_etat \
			or source.remplacer_la_cible_de_l_etat
	if not source.declencher_chaque_tour and not a_des_reglages:
		return effet_catalogue
	var melange := effet_catalogue.duplicate() as EffetCapacite
	if not formule_etat.is_empty():
		melange.formule = formule_etat
	elif source.declencher_chaque_tour and not source.formule.strip_edges().is_empty():
		melange.formule = source.formule
	if source.remplacer_le_type_de_degats_de_l_etat:
		melange.type_degats = source.type_degats_de_l_etat
	elif source.declencher_chaque_tour:
		melange.type_degats = source.type_degats
	if source.remplacer_la_cible_de_l_etat:
		melange.cible_stat = source.cible_de_l_etat
	return melange


## Enlève un statut et tous ses effets. Renvoie le nombre d'entrées retirées.
func retirer_statut(id: String) -> int:
	var retires := 0
	for i in range(etats_actifs.size() - 1, -1, -1):
		if _etat_est_du_statut(etats_actifs[i], id):
			etats_actifs.remove_at(i)
			retires += 1
	borner_les_pv_actuels()
	return retires


func a_le_statut(id: String) -> bool:
	for etat in etats_actifs:
		if _etat_est_du_statut(etat, id):
			return true
	return false


## États qui mettent cette fiche HORS DE PORTÉE D'UN POUVOIR : ceux que le CATALOGUE déclare tels
## (`Statut.relevable_par_un_pouvoir`, faux pour « Cendres » seul) et qu'elle porte vraiment.
##
## AUCUN NOM D'ÉTAT N'EST ÉCRIT ICI : en ajouter ou en basculer un se fait dans son `.tres`. Les
## identifiants rendus sont ceux du CATALOGUE, confrontés par `est_atteignable_par` à ce que la capacité
## prétend lever.
func etats_hors_de_portee_des_pouvoirs() -> PackedStringArray:
	var trouves := PackedStringArray()
	for statut in Statuts.get_etats_hors_de_portee_des_pouvoirs():
		if a_le_statut(statut.id):
			trouves.append(statut.id)
	return trouves


## Un pouvoir peut-il encore atteindre cette fiche ? Trois réponses, dans cet ordre :
##   • elle ne porte rien hors de portée — le cas ordinaire, VIVANT COMME MORT : oui ;
##   • elle porte « Cendres » et `cap` est vide (la question du catalogue) : non ;
##   • elle porte « Cendres » et la capacité LÈVE cet état — « * » comme la SolDew, qui relève tout, ou
##     l'état écrit en toutes lettres : oui.
##
## Seconde moitié de la question de ciblage d'un corps, l'autre étant `FicheCapacite.cible_les_morts`.
## Elle ne NOMME AUCUN ÉTAT : `Statut.relevable_par_un_pouvoir` dit lesquels sont hors de portée, et
## `FicheCapacite.get_statuts_a_lever` (« * » lève tout, « all-status_alive » respecte les morts) dit si la
## capacité les arrache. Un état PORTÉ sous une forme VOISINE (variante de famille) ne s'y reconnaît pas.
func est_atteignable_par(cap: FicheCapacite = null) -> bool:
	var hors_de_portee := etats_hors_de_portee_des_pouvoirs()
	if hors_de_portee.is_empty():
		return true
	if cap == null:
		return false
	var levees := cap.get_statuts_a_lever(get_statuts_actifs())
	for identifiant in hors_de_portee:
		if levees.has(identifiant):
			return true
	return false


## Vrai si la fiche porte une FAMILLE D'ÉTATS, pas un nom précis. L'identifiant canonique d'une famille
## est son `etat` en minuscules (« disease »), et ses VARIANTES éventuelles suivent librement
## (voir Statuts) : un remède qui soigne « la maladie » ne peut pas nommer ce qu'il soigne
## (voir ServicesDuTemple, « Soin des maladies »).
##
## Un état posé À LA MAIN (sans identifiant de catalogue, comme un palier de fatigue) n'appartient à
## aucune famille : le remède l'ignore.
func a_une_famille_de_statut(famille: GameConstants.States) -> bool:
	for id in get_statuts_actifs():
		if _statut_est_de_la_famille(str(id), famille):
			return true
	return false


## Lève TOUTE une famille d'états, variantes comprises. Renvoie le nombre d'entrées retirées — le même
## contrat que retirer_statut, dont c'est le pendant « au pluriel ».
func retirer_les_statuts_de_famille(famille: GameConstants.States) -> int:
	var retires := 0
	for i in range(etats_actifs.size() - 1, -1, -1):
		if _statut_est_de_la_famille(str(etats_actifs[i].get("statut", "")), famille):
			etats_actifs.remove_at(i)
			retires += 1
	borner_les_pv_actuels()
	return retires


## Vrai si cet identifiant d'état appartient à la famille demandée. C'est le CATALOGUE qui répond (le
## même renseignement que _etat_est_du_statut, mais par famille au lieu du nom).
func _statut_est_de_la_famille(id: String, famille: GameConstants.States) -> bool:
	if id.is_empty():
		return false
	var statut := Statuts.get_statut(id)
	return statut != null and statut.etat == famille


## Identifiants des statuts en cours, sans doublon, dans l'ordre d'application.
func get_statuts_actifs() -> PackedStringArray:
	var ids := PackedStringArray()
	for etat in etats_actifs:
		var id := str(etat.get("statut", ""))
		if not id.is_empty() and not ids.has(id):
			ids.append(id)
	return ids


## Vrai si un état en cours empêche d'agir (Paralysie, Sommeil, Étourdissement).
## combat.gd s'en sert pour sauter le tour du personnage : il est donc immobilisé mais
## continue de subir les dégâts par tour, et le décompte de ses états continue.
func est_incapable_d_agir() -> bool:
	return not get_raison_blocage().is_empty()


## Nom du statut qui empêche d'agir, ou "" si l'entité agit normalement. Sert au journal
## de combat (« paralysé » plutôt qu'un vague « ne peut pas agir »).
func get_raison_blocage() -> String:
	for id in get_statuts_actifs():
		var statut := Statuts.get_statut(id)
		if statut != null and statut.bloque_action:
			return statut.nom
	return ""


## Ce qu'il faut afficher pour les états en cours : un dictionnaire par état (ses effets
## multiples sont fusionnés), dans l'ordre d'application. C'est la source des pastilles
## des cartes de héros et de la ligne « États » de la fiche.
func get_effets_actifs() -> Array[Dictionary]:
	var par_nom := {}
	# Combien de fois chaque état a été posé. ON NE COMPTE PAS LES ENTRÉES : une pose en écrit UNE PAR
	# EFFET de l'état (voir appliquer_statut), donc un drain à trois effets posé deux fois en écrirait six
	# — on lirait « six drains » là où il y en a deux. On compte donc, POUR CHAQUE EFFET, combien de fois
	# ce MÊME effet apparaît.
	var poses := {}
	for etat in etats_actifs:
		var effet_pose: EffetCapacite = etat.get("effet")
		var cle_pose := "%s|%s|%s" % [
			str(etat.get("nom", "")), str(etat.get("statut", "")),
			str(effet_pose.get_instance_id()) if effet_pose != null else "sans",
		]
		poses[cle_pose] = int(poses.get(cle_pose, 0)) + 1
	for etat in etats_actifs:
		# Un état SANS EFFET existe (la CACHETTE : voir Discretion) : il DOIT s'afficher comme les autres,
		# sinon se cacher ne se voyait nulle part (ni pastille, ni info-bulle).
		# Sans effet, il n'y a AUCUNE polarité à lire : l'entrée se déclare NEUTRE, et l'affichage lui donne
		# sa troisième couleur au lieu de la peindre en malus.
		var effet: EffetCapacite = etat.get("effet")
		var nom_etat := str(etat.get("nom", ""))
		var id := str(etat.get("statut", ""))
		var statut := Statuts.get_statut(id)
		# La clé est l'ÉTAT, plus seulement sa source : le catalogue nomme l'état (`Statut.nom`, le même mot
		# que le journal), la source reste dans `source`. Avec le seul nom de la source, les trois états
		# qu'une même attaque pose se fondaient en UNE entrée et le second disparaissait de partout.
		var cle_entree := "%s|%s" % [nom_etat, id]
		var entree: Dictionary = par_nom.get(cle_entree, {})
		if entree.is_empty():
			entree = {
				"nom": statut.nom if statut != null else (id if not id.is_empty() else nom_etat),
				"source": nom_etat,
				# Un état SANS EFFET mais AVEC UN STATUT n'est pas neutre : c'est le CATALOGUE qui dit
				# s'il aide ou s'il nuit (`Statut.positif` — la cachette aide). « Neutre » ne reste que
				# pour une RÈGLE sans définition, qui n'a aucun avis à donner.
				"neutre": effet == null and statut == null,
				"sigle": statut.sigle if statut != null else _sigle_libre(nom_etat),
				# La polarité se lit sur l'effet, pas sur le statut : la Rage donne de la
				# Force (un bonus) et retire de la défense (un malus), et chacun doit se
				# voir pour ce qu'il est.
				"positif": (
					effet != null and (
						effet.type == GameConstants.Effect.BOOST
						or effet.type == GameConstants.Effect.HEAL
					)
				) or (effet == null and statut != null and statut.positif),
				"description": statut.description if statut != null else "",
				"statut": id,
				"effets": 1
			}
		else:
			entree["effets"] = int(entree["effets"]) + 1
		# Ce qui MORD à chaque tour porte sa formule et son TYPE DE DÉGÂTS effectifs : la fiche du
		# personnage peut ainsi annoncer « 1d3 contondant » plutôt qu'un simple nom d'état. La copie
		# retenue dans l'entrée est celle que `_effet_par_tour` a déjà choisie (formule et élément de
		# la source quand elle en annonce, sinon ceux du catalogue).
		if effet != null and effet.declencher_chaque_tour and effet.type == GameConstants.Effect.DAMAGE:
			if not entree.has("formule_par_tour"):
				entree["formule_par_tour"] = effet.formule
			if not entree.has("type_degats_par_tour"):
				entree["type_degats_par_tour"] = int(effet.type_degats)
		# Le nombre d'instances de cette entrée : c'est le PLUS GRAND de ses effets qui parle, car si l'un
		# d'eux a été écarté (immunité partielle), le compte le plus haut dit la vérité.
		entree["instances"] = maxi(
			int(entree.get("instances", 1)),
			int(poses.get("%s|%s|%s" % [
				nom_etat, id, str(effet.get_instance_id()) if effet != null else "sans",
			], 1))
		)
		# La durée annoncée est la plus longue : l'état vit tant qu'un de ses effets vit.
		# La sentinelle PERMANENT (-1) ne passe pas par un maxi : mêlée à un 0, elle deviendrait « 0 tours »
		# et l'affichage annoncerait une durée à ce qui n'en a pas. Permanent l'emporte donc sur tout.
		var tours_etat := int(etat.get("tours_restants", 0))
		if not entree.has("tours_restants"):
			entree["tours_restants"] = tours_etat
		elif tours_etat == PERMANENT or int(entree["tours_restants"]) == PERMANENT:
			entree["tours_restants"] = PERMANENT
		else:
			entree["tours_restants"] = maxi(int(entree["tours_restants"]), tours_etat)
		# Le NIVEAU D'EFFET des entrées fusionnées : c'est le PLUS FORT qui est annoncé, comme la durée est
		# la plus longue. 0 laisse l'affichage inchangé (voir _texte_etat).
		entree["niveau"] = maxi(int(entree.get("niveau", 0)), int(etat.get("niveau", 0)))
		# La durée EN HEURES (le temps de ville) suit la même règle : c'est la plus longue qui reste. Sa
		# seule présence suffit à ce que l'affichage la préfère aux tours.
		if etat.has("heures_restantes"):
			entree["heures_restantes"] = maxf(
				float(entree.get("heures_restantes", 0.0)), float(etat["heures_restantes"])
			)
		par_nom[cle_entree] = entree

	var liste: Array[Dictionary] = []
	for cle_fusion in par_nom:
		var entree: Dictionary = par_nom[cle_fusion]
		entree["texte"] = _texte_etat(entree)
		liste.append(entree)
	return liste


## L'avantage que la fiche donne aux jets de touche (voir Statut.avantage_attaque et
## Statut.avantage_adversaire), lus sur les ÉTATS PORTÉS :
##
##   • `get_avantage_attaque()`     : ce que la fiche accorde à SES PROPRES attaques (un aveugle : −1) ;
##   • `get_avantage_adversaire()`  : ce qu'elle offre à QUI LA VISE (paralysée, étourdie : +1).
##
## ON COMPTE UNE FOIS PAR POSE, et c'est `instances` qui le dit (une pose écrit une entrée par effet).
## Le TOTAL N'EST PAS BORNÉ ICI : la règle du jet de touche le ramène à ±1 (voir
## Discretion.avantage_total).
func get_avantage_attaque() -> int:
	return _avantage_du_aux_etats(true)


func get_avantage_adversaire() -> int:
	return _avantage_du_aux_etats(false)


func _avantage_du_aux_etats(pour_mes_propres_attaques: bool) -> int:
	var total := 0
	for entree in get_effets_actifs():
		var statut := Statuts.get_statut(str(entree.get("statut", "")))
		if statut == null:
			continue
		var valeur := statut.avantage_attaque if pour_mes_propres_attaques else statut.avantage_adversaire
		if valeur != 0:
			total += valeur * int(entree.get("instances", 1))
	return total


## « Poison (3 tours) », « Bénédiction (24 h) », ou juste le nom pour un effet de longue durée.
##
## Une durée en HEURES passe avant le décompte par tours : c'est le temps de ville qui la mesure (voir
## appliquer_statut_pour_heures).
func _texte_etat(entree: Dictionary) -> String:
	# Le NIVEAU D'EFFET se voit : l'affichage devient « État (X) », et SEULEMENT quand un niveau a été
	# donné. À 0 (le défaut), le texte est celui d'avant : « Poison (3 tours) ».
	var niveau := int(entree.get("niveau", 0))
	# `nom_etat` et non `nom` : `nom` est le NOM DE LA FICHE (un membre de cette classe), et le masquer
	# fait lever Godot.
	var nom_etat := str(entree.get("nom", ""))
	# Les instances cumulées se voient : un état posé trois fois s'annonce « ×3 » à côté de son nom, et
	# SEULEMENT là.
	var instances := int(entree.get("instances", 1))
	var nom_affiche := nom_etat if instances <= 1 else "%s ×%d" % [nom_etat, instances]
	var duree := ""
	if entree.has("heures_restantes"):
		duree = get_texte_heures(float(entree["heures_restantes"]))
	else:
		var tours := int(entree.get("tours_restants", 0))
		# On n'annonce que des tours qu'il reste vraiment : PERMANENT (-1, la sentinelle) et 0 (un état
		# instantané ou épuisé) ne disent rien — sans cette borne, la cachette s'affichait « Caché (0 tours) ».
		if tours > 0 and tours < DUREE_LONGUE_HORS_COMBAT:
			duree = Traduction.texte("ENTITE_TEXTE_ETAT_TEXT") % tours
	# Ce qui mord à chaque tour annonce AUSSI ce qu'il inflige : la formule et son type de dégâts
	# effectifs (« 1d3 contondant »), tels que la source les a laissés sur l'entrée.
	var detail_degats := ""
	var formule_degats := str(entree.get("formule_par_tour", "")).strip_edges()
	var type_degats_brut := int(entree.get("type_degats_par_tour", GameConstants.TypeDegats.AUCUN))
	if not formule_degats.is_empty() or type_degats_brut != int(GameConstants.TypeDegats.AUCUN):
		var nom_type := ""
		if type_degats_brut != int(GameConstants.TypeDegats.AUCUN):
			nom_type = GameConstants.get_nom_type_degats(type_degats_brut).to_lower()
		if formule_degats.is_empty():
			detail_degats = nom_type
		elif nom_type.is_empty():
			detail_degats = formule_degats
		else:
			detail_degats = "%s %s" % [formule_degats, nom_type]
	if not detail_degats.is_empty():
		var morceaux_degats := PackedStringArray()
		if niveau > 0:
			morceaux_degats.append(str(niveau))
		morceaux_degats.append(detail_degats)
		if not duree.is_empty():
			morceaux_degats.append(duree)
		return "%s (%s)" % [nom_affiche, ", ".join(morceaux_degats)]
	if niveau <= 0:
		if duree.is_empty():
			return nom_affiche
		return "%s (%s)" % [nom_affiche, duree]
	if duree.is_empty():
		return "%s (%d)" % [nom_affiche, niveau]
	return "%s (%d), %s" % [nom_affiche, niveau, duree]


## Une durée en heures de jeu, écrite comme le fait l'horloge : « 24 h », « 1 h 30 », « 45 min ».
## C'est la même écriture que TempsJeu.get_heure_texte, vue d'une DURÉE et non d'un instant.
static func get_texte_heures(heures: float) -> String:
	var total_minutes := int(round(maxf(0.0, heures) * 60.0))
	@warning_ignore("integer_division")
	var h := total_minutes / 60
	var m := total_minutes % 60
	if h == 0:
		return Traduction.texte("INTERET_TEXTE_DE_MINUTES_TEXT") % m
	if m == 0:
		return Traduction.texte("COMMON_DUREE_HEURES_TEXT") % h
	return Traduction.texte("COMMON_DUREE_HEURES_MINUTES_TEXT") % [h, m]


## Sigle de secours pour un état qui n'est pas au catalogue : ses trois premières lettres.
func _sigle_libre(nom_etat: String) -> String:
	return nom_etat.substr(0, mini(3, nom_etat.length())).to_upper()


## Vrai si l'entrée d'état correspond au statut demandé (par identifiant, ou par nom pour
## un état posé à la main, comme ceux du palier de fatigue).
func _etat_est_du_statut(etat: Dictionary, id: String) -> bool:
	var id_etat := str(etat.get("statut", ""))
	if not id_etat.is_empty():
		return id_etat == id
	var statut := Statuts.get_statut(id)
	return statut != null and str(etat.get("nom", "")) == statut.nom


## ==============================================================================
## SAUVEGARDE DES ÉTATS
## ==============================================================================
## `etats_actifs` n'est pas exporté : il contient des Resources et surtout des états DÉRIVÉS (les paliers
## de fatigue, recalculés au chargement). On sauvegarde donc l'essentiel dans `etats_sauvegardes` —
## l'identifiant du catalogue quand l'état vient de là (« poison »), sinon l'effet lui-même — et on repose
## tout au chargement.
##
## GameState appelle synchroniser_etats() juste avant d'écrire le fichier et restaurer_etats() juste après
## l'avoir relu : le miroir est reconstruit plutôt que tenu à jour à chaque modification.

## Reconstruit `etats_sauvegardes` depuis les états en cours. Renvoie ce qui a été gardé.
func synchroniser_etats() -> int:
	etats_sauvegardes.clear()
	var par_statut := {}
	for etat in etats_actifs:
		var effet: EffetCapacite = etat.get("effet")
		if effet == null:
			continue
		# La fatigue se recalcule au chargement (Fatigue.rafraichir, d'après le compteur `fatigue` qui est
		# exporté) : la sauvegarder poserait deux fois les mêmes malus.
		if str(etat.get("nom", "")) == Fatigue.SOURCE:
			continue

		var id := str(etat.get("statut", ""))
		if not id.is_empty():
			# Un état du catalogue tient en UNE entrée, même s'il porte plusieurs effets (la Rage en a
			# deux) : il sera reconstruit entièrement depuis le catalogue. Sa durée est la plus longue de
			# ses effets.
			var deja: Dictionary = par_statut.get(id, {})
			# La valeur accumulée est sauvée : une maladie qui ronge la Force depuis quatre tours ne doit
			# pas repartir de zéro. On garde la plus forte des entrées du même état.
			par_statut[id] = {
				"statut": id,
				"nom": str(etat.get("nom", "")),
				"effet": null,
				"valeur": maxi(int(deja.get("valeur", 0)), int(etat.get("valeur", 0))),
				"tours": maxi(int(deja.get("tours", 0)), int(etat.get("tours_restants", 0))),
				# Son horloge aussi : le temps qu'il lui restait et le temps écoulé depuis son dernier tic,
				# sans quoi une maladie rechargée repartirait pour trois jours pleins et rongerait à
				# contretemps.
				"heures": maxf(float(deja.get("heures", 0.0)), float(etat.get("heures_restantes", 0.0))),
				"tic": maxf(float(deja.get("tic", 0.0)), float(etat.get("heures_depuis_le_tic", 0.0))),
				# Les deux marques du lancement voyagent avec l'état (voir ajouter_etat) : sans elles, un
				# renfort lancé au camp perdrait son lanceur en traversant une sauvegarde. On garde la plus
				# forte, comme la force et la durée.
				"niveau_lanceur": maxi(int(deja.get("niveau_lanceur", 0)), int(etat.get("niveau_lanceur", 0))),
				"niveau_slot": maxi(int(deja.get("niveau_slot", -1)), int(etat.get("niveau_slot", -1))),
				# Le niveau du sort, que la levée du 5e compare à l'emplacement dépensé : il traverse la
				# sauvegarde comme les deux autres, plus fort lui aussi (voir _marques_du_statut).
				"niveau_sort": maxi(int(deja.get("niveau_sort", 0)), int(etat.get("niveau_sort", 0)))
			}
			continue

		# Un état hors catalogue (un buff de sort, une malédiction de monstre) garde son
		# effet : c'est la seule façon de le refaire à l'identique.
		etats_sauvegardes.append({
			"statut": "",
			"nom": str(etat.get("nom", "")),
			"effet": effet,
			"valeur": int(etat.get("valeur", 0)),
			"tours": int(etat.get("tours_restants", 0)),
			# Les deux marques du lancement, comme pour un état du catalogue (voir ajouter_etat).
			"niveau_lanceur": int(etat.get("niveau_lanceur", 0)),
			"niveau_slot": int(etat.get("niveau_slot", -1)),
			# Le niveau du sort, comme pour un état du catalogue.
			"niveau_sort": int(etat.get("niveau_sort", 0))
		})

	# Les états du catalogue à la suite des autres, dans leur ordre d'application
	for id in par_statut:
		etats_sauvegardes.append(par_statut[id])
	return etats_sauvegardes.size()


## Repose les états d'une sauvegarde. Renvoie le nombre d'entrées reconstruites.
## Les états du catalogue sont refaits À PARTIR DU CATALOGUE : une retouche d'équilibrage
## s'applique donc aussi aux parties déjà sauvegardées.
func restaurer_etats() -> int:
	etats_actifs.clear()
	var restaures := 0
	for entree in etats_sauvegardes:
		var id := str(entree.get("statut", ""))
		var tours := int(entree.get("tours", 0))
		if not id.is_empty() and Statuts.existe(id):
			var premier_effet := etats_actifs.size()
			# Les marques du lancement se reposent avec l'état (voir ajouter_etat) : le catalogue redonne
			# l'état, la sauvegarde lui rend SON lanceur et SON emplacement.
			appliquer_statut(id, tours, "", null, false, 0, false,
					int(entree.get("niveau_lanceur", 0)), int(entree.get("niveau_slot", -1)),
					int(entree.get("niveau_sort", 0)))
			# Ce qui s'était accumulé se repose tel quel : le catalogue redonne l'état et sa formule, et
			# c'est la valeur sauvegardée qui rend à la maladie les points déjà rongés.
			var valeur_sauvee := int(entree.get("valeur", 0))
			if valeur_sauvee != 0:
				for i in range(premier_effet, etats_actifs.size()):
					etats_actifs[i]["valeur"] = valeur_sauvee
			# Son horloge aussi : le catalogue redonne l'état avec sa durée PLEINE, alors ce qu'il lui
			# restait vraiment est dans la sauvegarde, à reposer AVANT le prochain pas de temps.
			var heures_sauvees := float(entree.get("heures", 0.0))
			if heures_sauvees > 0.0:
				for i in range(premier_effet, etats_actifs.size()):
					etats_actifs[i]["heures_restantes"] = heures_sauvees
					etats_actifs[i]["heures_depuis_le_tic"] = float(entree.get("tic", 0.0))
			restaures += 1
			continue
		# Un état qui ne vient pas du catalogue (un buff de sort, une malédiction lancée
		# par un monstre) est reposé tel quel, avec son effet et sa valeur d'origine.
		var effet: EffetCapacite = entree.get("effet")
		if effet != null:
			ajouter_etat(str(entree.get("nom", "")), effet, int(entree.get("valeur", 0)), tours, id,
					false, 0, int(entree.get("niveau_lanceur", 0)), int(entree.get("niveau_slot", -1)),
					int(entree.get("niveau_sort", 0)))
			restaures += 1
	borner_les_pv_actuels()
	return restaures

## À appeler au début ou à la fin du tour de l'entité en combat.
##
## `sans_les_etats_en_heures` : appelé par `avancer_le_temps` pour ses tours groupés, il laisse les états
## portés sur l'horloge (`heures_restantes`) à `_tic_des_etats_en_heures`, qui les compte sans dépasser leur
## échéance ; le combat, lui, garde le comportement d'origine (un poison en heures mord à chaque round).
func traiter_debut_tour(sans_les_etats_en_heures: bool = false) -> Array[String]:
	var logs: Array[String] = []
	# L'échéance des PV empruntés passe en premier : les points prêtés se remboursent avant que le tour ne
	# commence, et une fiche que l'échéance ramène à zéro tombe ici même (voir
	# FicheEntite.rembourser_les_pv_temporaires).
	logs.append_array(rembourser_les_pv_temporaires(true))

	# Une capacité passive applique ce qu'elle porte, EN PERMANENCE — elle ne se rejoue pas chaque tour.
	# Au début de chaque tour, on MAINTIENT donc ce que la passive applique, et rien de plus :
	#   • un effet qui POSE UN ÉTAT (`statut_inflige`) le pose ici, PERMANENT, sur son porteur seul. La
	#     FORCE de l'état vient de l'effet qui l'applique (voir `_effet_par_tour`), et c'est L'ÉTAT qui
	#     travaille ensuite, à SON rythme : un soin par round comme le poison, une fois pour toutes comme
	#     la cachette ;
	#   • tout le reste — un « +2 en Force » — n'a RIEN à faire ici : `_modificateurs` le lit en permanence,
	#     et le jouer au tour le compterait deux fois.
	# ON NE REPOSE PAS un état déjà là : sa durée repartirait à chaque tour. `resistible` reste FAUX : ce
	# n'est pas une infliction SUBIE, c'est la créature elle-même qui la porte (voir appliquer_statut).
	for passive in get_capacites_passives():
		if passive == null:
			continue
		# Les trois listes d'effets, comme `contient_un_effet` : une Régénération importée range son effet
		# dans `effets_hit`.
		for liste in [passive.effets, passive.effets_hit, passive.effets_miss]:
			for element in liste:
				var effet: EffetCapacite = element
				if effet == null:
					continue
				# Un effet peut porter PLUSIEURS ÉTATS : l'ancien champ singulier n'existe plus, et c'est la
				# porte de l'effet qui les rend — un par état, sans doublon.
				for etat_de_la_passive in effet.les_etats_infliges():
					if a_le_statut(etat_de_la_passive):
						continue
					logs.append_array(appliquer_statut(
						etat_de_la_passive, -1, passive.nom, effet, true, effet.niveau_effet, false
					))

	# Les ripostes inscrites par un effet se décomptent comme les états : une protection « durée X rounds »
	# doit tomber au bout de X tours, sans quoi elle tiendrait toute la partie. PERMANENT ne bouge jamais —
	# c'est la règle des états, juste en dessous.
	for i in range(ripostes_actives.size() - 1, -1, -1):
		var riposte: Dictionary = ripostes_actives[i]
		if int(riposte.tours_restants) == PERMANENT:
			continue
		riposte.tours_restants = int(riposte.tours_restants) - 1
		if int(riposte.tours_restants) <= 0:
			logs.append(Traduction.texte("ENTITE_TRAITER_DEBUT_TOUR_TEXT_RIPOSTE_ETEINT") % str(riposte.nom))
			ripostes_actives.remove_at(i)

	# Une seule ligne par état : `etats_actifs` porte UNE ENTRÉE PAR EFFET, et l'état « Défense » en a DEUX
	# (+2 en CA, +2 aux sauvegardes) — chacune se décomptait et s'annonçait, mot pour mot la même phrase. On
	# continue de décompter ENTRÉE PAR ENTRÉE (elles vivent et tombent ensemble), mais le JOURNAL ne répète
	# pas ce qu'il vient de dire.
	var deja_dits := {}
	for i in range(etats_actifs.size() - 1, -1, -1):
		var etat: Dictionary = etats_actifs[i]
		var eff: EffetCapacite = etat.effet
		
		# 1. Le tic de ce qui dure (Poison, Saignement, Régén, MALADIE) — SEULEMENT s'il se compte en TOURS :
		# un état qui a une PÉRIODE EN HEURES (une maladie) se joue sur l'horloge de ville, jamais au round
		# (voir avancer_le_temps).
		# `eff` peut être nul : un état qui n'est qu'une RÈGLE (Charmé, Aveugle) n'a aucun effet à dérouler —
		# seule sa durée court.
		if eff != null and eff.declencher_chaque_tour and float(etat.get("periode_heures", 0.0)) <= 0.0:
			if not (sans_les_etats_en_heures and etat.has("heures_restantes")):
				_tic_d_un_etat(etat, logs)
				
		# 2. Décompte de la durée. PERMANENT ne bouge JAMAIS : c'est ce qui distingue une paralysie
		# (que seule une capacité lève) d'un étourdissement (qui passe tout seul).
		if etat.tours_restants != PERMANENT:
			etat.tours_restants -= 1
			if etat.tours_restants <= 0:
				var phrase := Traduction.texte("ENTITE_TRAITER_DEBUT_TOUR_TEXT_EFFET_DISSIPE") % [etat.nom, nom]
				if not deja_dits.has(phrase):
					deja_dits[phrase] = true
					logs.append(phrase)
				# La fiche a pu mourir pendant ce tic (`_tic_d_un_etat` l'appelle) : sa chute a VIDÉ la liste
				# (voir tomber_si_mort), qui ne contient plus que sa mort — sans cette garde, l'index i
				# désignerait la mort elle-même.
				if est_vivant() and i < etats_actifs.size():
					etats_actifs.remove_at(i)
			
	borner_les_pv_actuels()
	return logs


## Le tic d'un effet qui dure — le même code pour les deux horloges : un poison le joue au tour de combat
## (`traiter_debut_tour`), une maladie toutes les six heures de ville (`avancer_le_temps`). Seul le RYTHME
## change, jamais la façon de frapper, de soigner ou de ronger :
##
##   • `DAMAGE` : des dégâts, qui traversent les mêmes défenses qu'un coup d'épée, absorption comprise ;
##   • `HEAL` : des PV rendus, jamais au-delà du maximum (`rendre_pv`) ;
##   • `CURSE` / `BOOST` : la valeur de l'entrée S'ÉPAISSIT du tirage, lue par `_modificateurs`.
##
## La valeur est TIRÉE À CHAQUE TIC, contrairement à un bonus posé une fois pour toutes. Ce qui a été rongé
## REVIENT quand l'état se dissipe ; deux états sur la même valeur ne se cumulent PAS (voir
## _gagnant_des_non_cumulables).
func _tic_d_un_etat(etat: Dictionary, logs: Array[String]) -> void:
	var eff: EffetCapacite = etat.effet
	if eff == null:
		return
	# ON NE TIC PLUS SUR UN CORPS : une maladie qui vient d'emporter sa victime a déjà effacé les états
	# (`tomber_si_mort`), mais la boucle peut encore tenir l'entrée — sans cette garde, elle annoncerait un
	# dernier « il se dégrade » après la mort.
	if not est_vivant():
		return
	# Le jet qui résiste au tic : la victime peut échapper à CETTE période sans guérir pour autant.
	var statut := Statuts.get_statut(str(etat.get("statut", "")))
	if statut != null and statut.resiste_au_tic and _resiste_au_tic(statut, etat):
		logs.append(Traduction.texte("ENTITE_TIC_D_UN_ETAT_TEXT_RESISTE_TIC") % [nom, statut.nom])
		return
	var valeur_du_tour: int = etat.valeur
	if not eff.formule.is_empty():
		# Le niveau d'effet est relu ici, sur l'ENTRÉE (voir ajouter_etat) : un poison de niveau 3 ronge
		# trois fois sa formule à chaque tic. `niveau_de_l_effet` : `niveau_effet` est un CHAMP de cette
		# classe, on ne le masque pas.
		var niveau_de_l_effet := int(etat.get("niveau", 0))
		valeur_du_tour = maxi(0, DiceUtils.get_value(eff.formule_effective(0, 0, niveau_de_l_effet)))
	if eff.type == GameConstants.Effect.DAMAGE:
		# Le poison, la brûlure ou le saignement traversent les MÊMES défenses qu'un coup d'épée : on ne
		# brûle pas un élémentaire de feu. Seule l'absorption rend des PV (voir ReglesCombat.mitiger).
		# L'état qui ronge porte sa propre CATÉGORIE, qui descend avec ses dégâts (voir
		# EffetCapacite.categorie_de_la_source et GameConstants.rarete_perce).
		var defenses := ReglesCombat.mitiger(
			valeur_du_tour, eff.type_degats, self, eff.categorie_de_la_source())
		if defenses.degats > 0:
			subir_degats(defenses.degats)
			logs.append(Traduction.texte("ENTITE_TIC_D_UN_ETAT_TEXT_SUBIT_DEGATS") % [nom, defenses.degats, etat.nom])
		else:
			logs.append(Traduction.texte("ENTITE_TIC_D_UN_ETAT_TEXT_SINON") % [nom, etat.nom])
		if defenses.soins > 0:
			rendre_pv(defenses.soins)
			logs.append(Traduction.texte("ENTITE_TIC_D_UN_ETAT_TEXT_ABSORBE_PV") % [nom, defenses.soins, etat.nom])
	elif eff.type == GameConstants.Effect.HEAL:
		# `rendre_pv`, jamais le plafond écrit à la main : au-dessus du maximum (un emprunt de PV
		# temporaires), une régénération ne rend RIEN — et elle ne doit pas retirer des PV.
		var rendus := rendre_pv(valeur_du_tour)
		logs.append(Traduction.texte("ENTITE_TIC_D_UN_ETAT_TEXT_HEAL") % [nom, rendus, etat.nom])
	elif eff.type == GameConstants.Effect.CURSE or eff.type == GameConstants.Effect.BOOST:
		var portrait := _portrait_des_caracteristiques()
		etat.valeur += valeur_du_tour
		var sens := Traduction.texte("ENTITE_TIC_D_UN_ETAT_TEXT_DEGRADE") if eff.type == GameConstants.Effect.CURSE else Traduction.texte("ENTITE_TIC_D_UN_ETAT_TEXT_RENFORCE")
		logs.append("%s %s : %s %s%d (%s)." % [
			nom, sens, GameConstants.get_nom_cible_effet(eff.cible_stat),
			"-" if eff.type == GameConstants.Effect.CURSE else "+",
			valeur_du_tour, etat.nom,
		])
		# Ronger peut tuer : une caractéristique qui TOMBE à zéro emporte la victime, sur-le-champ.
		var mort := verifier_mort_par_les_caracteristiques(portrait)
		borner_les_pv_actuels()
		if not mort.is_empty():
			logs.append(mort)


## Le jet qui libère, au début du tour : un état dont le catalogue donne un seuil peut se dissiper ici —
## « Ragnar se libère de Paralysie ! ».
##
## Le seuil vient de l'ÉTAT ; le JET appartient au système : chacun a son `jet_de_sauvegarde_d_effet`, et le
## d100 a en plus son `jet_de_sauvegarde(valeur, seuil)`.
##
## En d20, seule la 5e ÉDITION honore ce jet : la 3e et la 4e ne connaissent que la durée, et c'est
## l'édition de la FICHE qui tranche.
func tenter_sauvegardes_d_etats(regles: ReglesCombat) -> Array[String]:
	var logs: Array[String] = []
	if regles == null:
		return logs
	var regles_d100 := regles as ReglesD100
	var regles_d20 := regles as ReglesD20
	if regles_d100 == null and edition != GameConstants.EditionD20.EDITION_5:
		return logs

	for i in range(etats_actifs.size() - 1, -1, -1):
		var etat: Dictionary = etats_actifs[i]
		var eff: EffetCapacite = etat.effet
		var statut := Statuts.get_statut(str(etat.get("statut", "")))
		if statut == null:
			continue
		# Un état qui résiste à ses tics ne se libère pas par son jet : sa sauvegarde sert à échapper au
		# tic de la période (voir _resiste_au_tic), jamais à se soigner — il faut un remède.
		if statut.resiste_au_tic:
			continue
		var reussi := false
		if regles_d100 != null:
			if statut.jet_seuil <= 0:
				continue
			# La caractéristique que l'état désigne (Constitution, Mental) : le jet y ajoute
			# Fix(caractéristique / 4), comme tout jet de sauvegarde du d100.
			var cle := statut.jet_stat if not statut.jet_stat.is_empty() else "constitution"
			reussi = regles_d100.jet_de_sauvegarde(get_stat_totale(cle), statut.jet_seuil)
		elif regles_d20 != null:
			# La sauvegarde du POUVOIR d'abord : c'est elle qui a jugé l'état au moment où il a été posé,
			# avec SA caractéristique et SA difficulté écrite. « Repeat the saving throw at the end of each
			# of its turns » n'a de sens qu'avec elles ; sans répétition, la sauvegarde a eu lieu une fois
			# pour toutes (l'état tient alors sa durée).
			var type_jet := GameConstants.TypeSauvegarde.AUCUNE
			var seuil := 0
			var venu_du_pouvoir := etat.has("jet_sauvegarde")
			if venu_du_pouvoir:
				type_jet = etat["jet_sauvegarde"] as GameConstants.TypeSauvegarde
				seuil = int(etat.get("jet_seuil", 0))
				if not bool(etat.get("par_tour", false)):
					continue
			if type_jet == GameConstants.TypeSauvegarde.AUCUNE:
				# À défaut (état posé par une arme, un piège, la main d'un auteur), le couple du
				# catalogue ; la difficulté, elle, reste celle de la formule habituelle.
				type_jet = statut.jet_sauvegarde
				seuil = eff.dd_fixe if eff != null and eff.dd_fixe > 0 else 10 + level
			if type_jet == GameConstants.TypeSauvegarde.AUCUNE:
				continue
			if seuil <= 0:
				seuil = 10 + level
			reussi = regles_d20.jet_de_sauvegarde_contre(
				self, str(ReglesD20.NOMS_DE_SAUVEGARDE.get(type_jet, "vigueur")), seuil
			)
		else:
			continue
		if reussi:
			# TOUTES les entrées de l'état, pas seulement celle-ci : un état pose une entrée PAR EFFET (une
			# paralysie en a trois), et n'en retirer qu'une laisserait ses malus derrière elle.
			var id_etat := str(etat.get("statut", ""))
			if not id_etat.is_empty():
				retirer_statut(id_etat)
			else:
				etats_actifs.remove_at(i)
			logs.append(Traduction.texte("ENTITE_TENTER_SAUVEGARDES_D_ETATS_TEXT_REUSSI") % [nom, statut.nom])
		else:
			logs.append(Traduction.texte("ENTITE_TENTER_SAUVEGARDES_D_ETATS_TEXT_SINON") % [nom, statut.nom])
	borner_les_pv_actuels()
	return logs


## La fin du combat : les états TEMPORAIRES s'effacent (le RemoveTemporaryStatus du classeur : Défense,
## Sommeil, Sceau, les états de script). Les autres — poison, paralysie, maladie, une malédiction —
## RESTENT après la bataille et demandent un soin ou une nuit de repos. Rend le nom des états levés.
func retirer_etats_temporaires() -> PackedStringArray:
	var leves := PackedStringArray()
	for statut in Statuts.get_temporaires():
		if retirer_statut(statut.id) > 0:
			leves.append(statut.nom)
	# Les effets que leur propre DURÉE désigne comme temporaires : `EffetCapacite.temporaire` est l'UNIQUE
	# exception de la doctrine des durées. Elle couvre ce qu'aucun état du catalogue ne nomme — un renfort
	# fabriqué par les colonnes du classeur n'a AUCUN identifiant d'état, donc rien d'autre ne pouvait le
	# lever. `dispellable` garde le dernier mot : ce qui refuse une délivrance n'est pas emporté non plus.
	for i in range(etats_actifs.size() - 1, -1, -1):
		var effet: EffetCapacite = etats_actifs[i].get("effet")
		var marque_temporaire: bool = bool(etats_actifs[i].get("temporaire", false)) \
			or (effet != null and effet.temporaire)
		if not marque_temporaire:
			continue
		if _etat_echappe_a_la_levee(etats_actifs[i], PackedStringArray()):
			continue
		leves.append(str(etats_actifs[i].get("nom", "")))
		etats_actifs.remove_at(i)
	# Les ripostes inscrites par un effet ne survivent pas à la rencontre, comme les États temporaires
	# (voir ajouter_riposte) : une protection de combat est une protection de combat.
	for riposte in ripostes_actives:
		leves.append(str(riposte.nom))
	ripostes_actives.clear()
	borner_les_pv_actuels()
	return leves


## Durée (en tours de combat) donnée à un effet à durée longue lancé hors combat : il tient donc toute la
## sortie.
##
## Un état peut aussi se compter EN HEURES (`heures_restantes`, voir appliquer_statut_pour_heures) : c'est ce
## que font les sacrements du temple, et cette durée-là passe avant celle-ci, à l'affichage comme à
## l'échéance.
const DUREE_LONGUE_HORS_COMBAT: int = 999

## Applique un effet de capacité hors combat (au camp) : soins, restauration de mana/vigueur, bénédiction,
## malédiction, délivrance. Renvoie une phrase pour le journal, ou "" si l'effet n'a pas de sens hors combat
## (les dégâts, par exemple).
##
## Les marques du lancement (voir `ajouter_etat`) : le niveau de qui lance et l'emplacement qu'il dépense — la
## même information que la levée lira (`dissiper_les_etats`), car c'est le même lancement.
## `bonus_du_jet` est le modificateur d'incantation du lanceur, pour le jet de la levée de l'édition 5 : celui
## qui tient le personnage le donne (voir LancementsDeCamp) ; un service du monde, qui n'est le lancement de
## personne, le laisse à 0.
func appliquer_effet_hors_combat(effet: EffetCapacite, nom_source: String,
		niveau_lanceur: int = 0, niveau_slot: int = -1, bonus_du_jet: int = 0,
		niveau_sort: int = 0) -> String:
	if effet == null:
		return ""
	# Le TYPE D'ENTITÉ de l'effet : un effet qui vise un type précis ne touche pas les autres entités, hors
	# combat comme en combat (camp, temple, événement de voyage, piège, terrain).
	if not effet.s_applique_a_l_entite(self):
		return ""

	# La FORMULE EFFECTIVE, et non la formule nue : hors combat comme en combat, une valeur de sort suit le
	# NIVEAU DE SON LANCEUR, donc un soin de camp lancé par un personnage de haut niveau rend plus. Ce niveau
	# ARRIVE PAR L'APPELANT (voir LancementsDeCamp) ; les appelants sans lanceur — la fatigue, la charge, un
	# piège, un service du temple — passent 0. Aucun palier d'emplacement ici : le camp ne surclasse pas.
	var valeur := DiceUtils.get_value(effet.formule_effective(niveau_lanceur, 0, 0))

	# La FATIGUE : un DAMAGE l'AUGMENTE, un HEAL la fait redescendre — même règle qu'en combat (voir
	# `EffectTarget.FATIGUE`). Un système qui l'ignore (le d100) ne bouge rien et ne dit rien.
	if effet.cible_stat == GameConstants.EffectTarget.FATIGUE and (
			effet.type == GameConstants.Effect.DAMAGE or effet.type == GameConstants.Effect.HEAL):
		if not Fatigue.est_geree():
			return ""
		var avant_fatigue := fatigue
		var sens := 1.0 if effet.type == GameConstants.Effect.DAMAGE else -1.0
		ajouter_fatigue(sens * float(valeur))
		var gagnee := fatigue - avant_fatigue
		if effet.type == GameConstants.Effect.DAMAGE:
			if gagnee > 0.0:
				return Traduction.texte("ENTITE_EFFET_HORS_COMBAT_TEXT_GAGNE_FATIGUE") % [nom, roundi(gagnee), nom_source]
			return Traduction.texte("ENTITE_EFFET_HORS_COMBAT_TEXT_DAMAGE") % nom
		if gagnee < 0.0:
			return Traduction.texte("ENTITE_EFFET_HORS_COMBAT_TEXT_RECUPERE_FATIGUE") % [nom, roundi(-gagnee)]
		return Traduction.texte("ENTITE_EFFET_HORS_COMBAT_TEXT_FATIGUE_RECUPERER") % nom

	match effet.type:
		GameConstants.Effect.HEAL:
			# Soins : on n'annonce jamais "0 PV", on dit que la réserve est déjà pleine
			match effet.cible_stat:
				GameConstants.EffectTarget.MP:
					if mp_actuels >= get_mp_max_totale():
						return Traduction.texte("ENTITE_EFFET_HORS_COMBAT_TEXT_MP_MAX_TOTALE") % [nom, GameConstants.get_nom_reserve_magie()]
					var rendu_mp := mini(get_mp_max_totale() - mp_actuels, maxi(1, valeur))
					mp_actuels += rendu_mp
					return Traduction.texte("ENTITE_EFFET_HORS_COMBAT_TEXT_MP") % [nom, rendu_mp, GameConstants.get_nom_reserve_magie()]
				GameConstants.EffectTarget.SP:
					if sp_actuels >= get_sp_max_totale():
						return Traduction.texte("ENTITE_EFFET_HORS_COMBAT_TEXT_MP_MAX_TOTALE") % [nom, GameConstants.get_nom_reserve_sp()]
					var rendu_sp := mini(get_sp_max_totale() - sp_actuels, maxi(1, valeur))
					sp_actuels += rendu_sp
					return Traduction.texte("ENTITE_EFFET_HORS_COMBAT_TEXT_SP") % [nom, rendu_sp]
				GameConstants.EffectTarget.PV_TEMPORAIRES:
					# Un emprunt se prend AUSSI au camp (un rituel, une potion de vigueur) : il tient
					# toute la sortie comme les autres effets de durée longue (voir
					# DUREE_LONGUE_HORS_COMBAT).
					var duree_temp := effet.duree_tours
					if effet.duree_type in [GameConstants.EffectDuration.HOURS,
							GameConstants.EffectDuration.PERMANENT]:
						duree_temp = DUREE_LONGUE_HORS_COMBAT
					return ajouter_pv_temporaires(maxi(1, valeur), nom_source, maxi(duree_temp, 1))
				_:
					if pv_actuels >= get_pv_max_totale():
						return Traduction.texte("ENTITE_EFFET_HORS_COMBAT_TEXT_PV_MAX_TOTALE") % nom
					var avant_pv := pv_actuels
					var rendu_pv := mini(get_pv_max_totale() - pv_actuels, maxi(1, valeur))
					pv_actuels += rendu_pv
					# Un soin qui relève un corps défait aussi sa mort (voir revenir_si_releve) : cela se
					# dit avant la phrase des PV.
					var releve := avant_pv <= 0
					revenir_si_releve(avant_pv)
					var phrase_pv := Traduction.texte("ENTITE_EFFET_HORS_COMBAT_TEXT_RECUPERE_PV") % [nom, rendu_pv]
					return Traduction.texte("ENTITE_EFFET_HORS_COMBAT_TEXT_REVIENT_LUI") % [nom, phrase_pv] if releve else phrase_pv

		GameConstants.Effect.BOOST, GameConstants.Effect.CURSE:
			# La durée suit la doctrine (voir horloges_d_une_duree) et se traduit au MÊME endroit qu'en
			# combat : `poser_un_effet_durable`. Hors combat, ROUNDS se compte en MINUTES d'horloge, HOURS en
			# heures, PERMANENT n'a pas d'échéance, et `temporaire` reste l'exception levée en fin de rencontre.
			# Une condition qui doit survivre à une rencontre se pose en PERMANENT non dissipable
			# (`Fatigue._malus` pose ses paliers ainsi).
			poser_un_effet_durable(nom_source, effet, valeur, 0, true, niveau_lanceur, niveau_slot,
					niveau_sort)
			var signe := GameConstants.formater_modificateur(valeur)
			if effet.type == GameConstants.Effect.CURSE:
				signe = GameConstants.formater_modificateur(-valeur)
				return Traduction.texte("ENTITE_EFFET_HORS_COMBAT_TEXT_CURSE") % [nom, nom_source, signe]
			return Traduction.texte("ENTITE_EFFET_HORS_COMBAT_TEXT_BENEFICIE") % [nom, nom_source, signe]

		GameConstants.Effect.CURE_STATUT:
			# La levée qui ne prend que ce qu'elle nomme (voir GameConstants.Effect), la forme que portait
			# depuis toujours la fiche d'une capacité.
			# ELLE NE LÈVE RIEN ICI, ET C'EST VOULU : au camp, c'est `LancementsDeCamp.lancer` qui retire les
			# états et qui le DIT, état par état — une levée faite ici lui laisserait les mains vides et le
			# joueur ne lirait plus qu'une ligne là où il en lisait quatre. La levée EN COMBAT est faite par
			# ApplicationEffets et par la porte de la capacité.
			return ""

		GameConstants.Effect.DISPEL:
			# La même règle qu'ailleurs (voir dissiper_les_etats) : c'est l'EFFET qui dit ce que sa levée sait
			# prendre — liste vide = universelle, sinon ses catégories. Elle passe ses propres marques : une
			# levée est un LANCEMENT, avec son niveau de lanceur, son emplacement dépensé et le modificateur
			# de sa caractéristique, sans quoi les deux règles de levée n'auraient rien à comparer.
			var refus: Array[String] = []
			var nb_levees := dissiper_les_etats(effet.categories_dispel, effet.methode_dispel,
					niveau_lanceur, niveau_slot, bonus_du_jet, effet.statuts_leves, refus)
			# RIEN À DIRE QUAND RIEN N'EST LEVÉ : un remède qui nomme l'état qu'il guérit (voir
			# `EffetCapacite.statuts_leves`) n'a rien à retirer, et « délivré (0 malédiction levée) » serait
			# absurde — c'est l'ÉTAT qui parlera juste après (voir LancementsDeCamp.lancer). On compte des
			# ÉTATS, pas seulement des malédictions. SAUF SI QUELQUE CHOSE A RÉSISTÉ : là, la phrase est la
			# seule qui explique pourquoi l'état est toujours là.
			var phrases: Array[String] = []
			if nb_levees > 0:
				phrases.append(Traduction.texte("ENTITE_EFFET_HORS_COMBAT_TEXT_NB_LEVEES") % [nom, nb_levees])
			phrases.append_array(refus)
			return " ".join(phrases)

	# Les dégâts ne s'appliquent pas au camp : il n'y a personne à frapper
	return ""

## Vérifie si un effet (via son EffectTarget) s'applique à la statistique demandée
func _correspond_a_stat(cible_effet: GameConstants.EffectTarget, nom_stat: String) -> bool:
	match nom_stat:
		"classe_armure":
			return cible_effet == GameConstants.EffectTarget.AC
		"force":
			return cible_effet in [GameConstants.EffectTarget.FOR, GameConstants.EffectTarget.ALL_STATS]
		"dexterite":
			return cible_effet in [GameConstants.EffectTarget.DEX, GameConstants.EffectTarget.ALL_STATS]
		"constitution":
			return cible_effet in [GameConstants.EffectTarget.CON, GameConstants.EffectTarget.ALL_STATS]
		"intelligence":
			return cible_effet in [GameConstants.EffectTarget.INT, GameConstants.EffectTarget.ALL_STATS]
		"sagesse":
			return cible_effet in [GameConstants.EffectTarget.SAG, GameConstants.EffectTarget.ALL_STATS]
		"chance":
			return cible_effet in [GameConstants.EffectTarget.LUC, GameConstants.EffectTarget.ALL_STATS]
		"agilite":
			return cible_effet in [GameConstants.EffectTarget.AGI, GameConstants.EffectTarget.ALL_STATS]
		"mental":
			return cible_effet in [GameConstants.EffectTarget.MEN, GameConstants.EffectTarget.ALL_STATS]
		"stat_9":
			return cible_effet in [GameConstants.EffectTarget.STAT_9, GameConstants.EffectTarget.ALL_STATS]
		"stat_10":
			return cible_effet in [GameConstants.EffectTarget.STAT_10, GameConstants.EffectTarget.ALL_STATS]
		"vigueur":
			return cible_effet in [GameConstants.EffectTarget.VIG, GameConstants.EffectTarget.ALL_SAVES]
		"reflexe":
			return cible_effet in [GameConstants.EffectTarget.REF, GameConstants.EffectTarget.ALL_SAVES]
		"volonte":
			return cible_effet in [GameConstants.EffectTarget.VOL, GameConstants.EffectTarget.ALL_SAVES]
		"mr":
			return cible_effet == GameConstants.EffectTarget.MR
		"statuts_resistance":
			return cible_effet == GameConstants.EffectTarget.STATUTS_RESISTANCE
		"dissimulation":
			return cible_effet == GameConstants.EffectTarget.DISSIMULATION
		"sr":
			return cible_effet == GameConstants.EffectTarget.SR
		_:
			return false

# ==============================================================================
# DÉFINITIONS DE CLASSE / DE RACE ET MONTÉE DE NIVEAU
# ==============================================================================
# Les tables de progression vivent dans la CLASSE (DefinitionClasse — et son .tres quand elle en a un ; le
# code n'est que le défaut). Ici on ne fait que les APPLIQUER à une fiche concrète, en travaillant toujours
# par ÉCART entre deux niveaux : une montée de niveau n'écrase donc jamais ce qui vient des objets, des dons
# ou d'une autre source.

## L'XP ACQUISE par cette fiche (un personnage qui monte de niveau). Le second champ, plus bas, est l'XP
## qu'un MONSTRE rapporte : deux choses différentes.
@export var xp_actuelle: int = 0
## Le REPOS a-t-il autorisé la montée ? En d100 la règle est immédiate et ce champ ne sert à rien ; ailleurs
## il faut avoir dormi : l'auberge ou le campement du donjon le posent à vrai (voir
## FicheEntite.se_reposer_selon), et une montée le consomme — un repos, un niveau.
@export var montee_autorisee: bool = false

@export_group("Audio")
## Le SON D'IMPACT de l'ATTAQUE NATURELLE de cette créature (mains nues, griffes, morsure) : joué quand elle frappe
## sans arme et que le coup TOUCHE. Une arme tenue joue le sien (`FicheItem.son_impact`) en premier. VIDE = rien.
@export var son_impact: AudioStream = null
## Le SON de la créature BLESSÉE : joué quand un coup la touche et qu'elle survit (voir
## `ActionsDeCombat.resoudre_un_coup`). VIDE = rien.
@export var son_blessure: AudioStream = null
## Le SON de la créature QUI TOMBE : joué quand un coup la met à terre. VIDE = rien.
@export var son_mort: AudioStream = null


## Tables de progression de la classe de cette fiche
func get_definition_classe() -> DefinitionClasse:
	return DefinitionsPersonnage.get_classe(classe)


## Définition de sa race
func get_definition_race() -> DefinitionRace:
	return DefinitionsPersonnage.get_race(race)


## La définition de son background, ou null — et c'est le CAS NORMAL, pas un défaut.
##
## NULL A DEUX CAUSES, AUCUNE N'EST UNE ERREUR : la fiche ne nomme aucun passé (tout le bestiaire), ou elle en
## nomme un que le catalogue ne porte plus. Les portes de la création n'ajoutent alors RIEN, et
## `appliquer_background` n'a pas de ligne « définition absente » à écrire, contrairement à `appliquer_race`.
func get_definition_background() -> DefinitionBackground:
	return DefinitionsPersonnage.get_background(background)


## La définition de sa sous-classe, ou null — le cas normal d'un personnage qui n'en a pas.
##
## NULL A DEUX CAUSES, AUCUNE N'EST UNE ERREUR : la fiche n'en nomme aucune (sous-classe pas encore choisie), ou
## elle en nomme une que le catalogue ne porte plus. Les portes qui la lisent n'ajoutent alors RIEN à ce que la
## classe donne.
func get_definition_sous_classe() -> DefinitionSousClasse:
	return DefinitionsPersonnage.get_sous_classe(sous_classe)


## Ce personnage a-t-il déjà choisi sa voie ?
func a_une_sous_classe() -> bool:
	return get_definition_sous_classe() != null


## La race autorise-t-elle cette classe ? C'est SA règle, et elle seule : `DefinitionRace.classes_autorisees`,
## écrite dans le fichier de la race. Une liste vide — le cas des races qui ne disent rien — ouvre tout.
func classe_autorisee() -> bool:
	return DefinitionsPersonnage.peut_embrasser(race, classe)


## Le nombre de coups qu'une action « attaquer avec une arme » porte : la table de la classe, plus ce que les
## objets et les états y ajoutent (voir combat.gd, executer_et_annoncer_salve). Jamais moins d'un coup.
##
## On passe par get_stat_totale : un don ou un état peut viser `EffectTarget.NB_ATTAQUES`. C'est le SEUL
## point de lecture : combat.gd et la fiche s'y adressent tous les deux.
func get_nb_attaques() -> int:
	return maxi(1, get_stat_totale("nb_attaques"))


## Le nombre d'actions STANDARD du tour, effets compris — la seule porte de lecture de `actions`. Un effet
## BOOST/CURSE qui vise `EffectTarget.ACTIONS` s'ajoute à la base de la fiche, et
## `ActionsDeCombat.reinitialiser_le_tour` verse ce total dans `actions_restantes`. Jamais négatif : une
## malédiction qui retire l'action laisse zéro action, pas un tour en dette.
func get_actions_max_totales() -> int:
	return maxi(0, get_stat_totale("actions"))


## Le nombre d'actions MINEURES du tour, effets compris — pendant du précédent pour
## `EffectTarget.ACTIONS_MINEURES` et `minor_actions_restantes`.
func get_actions_mineures_max_totales() -> int:
	return maxi(0, get_stat_totale("actions_mineures"))


## Applique les tables de la classe à un personnage de NIVEAU 1 : attaque, sauvegardes,
## mana / SP / emplacements de départ, style de coût des sorts et mémorisation.
## À appeler à la création du personnage (pas à chaque chargement).
func appliquer_definition_classe() -> Array[String]:
	var logs: Array[String] = []
	var def_classe := get_definition_classe()
	if def_classe == null:
		logs.append(Traduction.texte("ENTITE_DEFINITION_CLASSE_TEXT_DEFINITION_CLASSE") % nom)
		return logs

	level = 1
	xp_actuelle = 0

	# Les modificateurs de DÉPART de la classe : même mécanique que ceux d'une race (écrits dans les
	# caractéristiques de base), et AVANT les PV — la Constitution de départ compte dans les PV du niveau 1
	# quand la classe le prévoit (pv_bonus_constitution).
	var changes := PackedStringArray()
	var def_race := get_definition_race()
	for stat in def_classe.modificateurs_stats:
		# Ce qu'une race n'a pas reste à ZÉRO : le profil d'une classe ne rend pas un esprit à un cyborg
		# (voir DefinitionRace.sans_caracteristiques). La classe s'applique APRÈS la race à la création.
		if def_race != null and def_race.n_a_pas(stat):
			continue
		var delta := def_classe.get_modificateur(stat, 1)
		if delta == 0:
			continue
		_ajouter_stat_base(stat, delta)
		changes.append("%s %s" % [stat, GameConstants.formater_modificateur(delta)])
	if not changes.is_empty():
		logs.append(Traduction.texte("ENTRAINEMENT_INFOS_CLASSE_TEXT_EMPTY") % ", ".join(changes))

	# La table d'attaque ne se grave plus en d20 : elle est LUE, par le terme (`get_terme_edition("attaque")`
	# rend le terme de la fiche ou de sa classe PLUS cette table — voir `terme_attaque`). La graver ici EN
	# PLUS la comptait deux fois.
	# LES AUTRES SYSTÈMES LA GARDENT : le d100 et le SRPG ne passent PAS par le terme d'édition (leur attaque
	# part de la Force et de ce champ — voir get_stat_totale), et leurs classes ne déclarent aucune table.
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		bonus_attaque = def_classe.get_attaque(1)
	# Les attaques par action, par ÉCART autour d'une base de 1 : une fiche qui en porte déjà davantage (un
	# monstre à trois griffes, un objet qui en donne une) garde son avance.
	nb_attaques = maxi(1, nb_attaques + def_classe.get_attaques(1) - 1)
	vigueur = def_classe.get_sauvegarde("vigueur", 1)
	reflexe = def_classe.get_sauvegarde("reflexe", 1)
	volonte = def_classe.get_sauvegarde("volonte", 1)
	# Les trois champs ne portent que la table de la classe — rien d'autre. La CARACTÉRISTIQUE se lit EN
	# DIRECT dans get_stat_totale (voir get_part_de_caracteristique_de_sauvegarde), comme la Dextérité de la
	# CA : la Vigueur prend la meilleure de la Force et de la Constitution, les Réflexes de l'Intelligence et
	# de la Dextérité, la Volonté de la Sagesse et du Charisme.
	# NE PAS LA GRAVER ICI : elle serait comptée deux fois ET figée à la création. La MAÎTRISE de la classe ne
	# s'écrit pas ici non plus : c'est get_terme_edition qui l'ajoute, seulement à ce qui est maîtrisé.

	# La réserve magique du niveau 1 : une valeur FIXE d'abord, puis la table `mana`, puis le dé `de_mp` —
	# dont on prend le MAXIMUM, comme pour le dé de vie.
	if def_classe.tp_depart > 0:
		mp_max = def_classe.tp_depart
	elif not def_classe.mana.is_empty():
		mp_max = def_classe.get_mana(1)
	elif not def_classe.de_mp.is_empty():
		mp_max = maxi(1, DiceUtils.get_value(def_classe.de_mp, Options.get_pv_max_niveau_1()))
	mp_actuels = get_mp_max_totale()

	# Le SP, sur le même principe : `sp_depart`, puis la table `sp`, puis le dé `de_sp`.
	if def_classe.sp_depart > 0:
		sp_max = def_classe.sp_depart
	elif not def_classe.sp.is_empty():
		sp_max = def_classe.get_sp(1)
	elif not def_classe.de_sp.is_empty():
		sp_max = maxi(1, DiceUtils.get_value(def_classe.de_sp, Options.get_pv_max_niveau_1()))
	sp_actuels = get_sp_max_totale()
	# La porte de la FICHE, plus celle de la classe seule : elle SOMME la classe et sa sous-classe, ce qui fait
	# qu'un GUERRIER dont la voie ouvre la magie reçoit ses emplacements dès la naissance (voir
	# get_emplacements_du_niveau et a_des_emplacements_de_sorts).
	if a_des_emplacements_de_sorts():
		spell_slots_max = get_emplacements_du_niveau(1)
		spell_slots_actuels = spell_slots_max.duplicate()
		# Un don qui ajoute des emplacements compte DÈS LA CRÉATION : le personnage peut s'en servir tout de
		# suite (voir get_slots_max, et le repos qui les remplit ensuite).
		for i in range(spell_slots_actuels.size()):
			spell_slots_actuels[i] = get_slots_max(i + 1)

	memorisation_requise = def_classe.memorisation_requise

	# PV de départ : le maximum du dé de vie de la classe, ou un jet — c'est le RÉGLAGE
	# `Options.get_pv_max_niveau_1()` qui tranche, et il retombe sur `GameConstants.PV_MAX_AU_NIVEAU_1` tant
	# que le joueur n'a rien choisi. Les montées de niveau, elles, lancent toujours le dé (voir
	# augmenter_niveau).
	var pv_depart := maxi(1, DiceUtils.get_value(def_classe.de_vie, Options.get_pv_max_niveau_1()))
	# La CONSTITUTION ne se cuit plus ici : le champ ne porte QUE le dé de vie, et « niveau × modificateur »
	# s'ajoute à la lecture (voir get_pv_de_constitution et get_stat_totale) — sans quoi un anneau de
	# Constitution ne faisait bouger les PV que d'un cran.
	# Un PV de départ FIXE (le classeur du d100 : 25 pour Chaz) passe avant tout le reste.
	if def_classe.pv_depart > 0:
		pv_depart = def_classe.pv_depart
	pv_max = pv_depart
	# Les dés de vie de la RACE s'ajoutent aux siens : une race « puissante » commence avec ses propres dés
	# de vie, lancés une fois comme celui de la classe. Le champ reste la SOMME des dés de vie, et la part de
	# Constitution les compte comme des niveaux (voir get_pv_de_constitution).
	# C'EST ICI, ET NULLE PART AILLEURS : appliquer_race() pose les caractéristiques, mais c'est cette
	# fonction qui ÉCRIT les PV — une somme posée avant elle serait écrasée.
	pv_max += lancer_les_des_de_vie_de_race()
	# Les maxima MODIFIÉS : un don de race « +10 PV » compte dès la création (voir get_pv_max_totale).
	pv_actuels = get_pv_max_totale()

	# Les capacités du niveau 1 : le classeur donne à chaque héros un pouvoir-SIGNATURE dès le premier niveau
	# (le « Earth » de Chaz, le « Recover » des androïdes), et quelques classes un don de naissance. C'est le
	# même chemin que la montée de niveau, donc la même source.
	for id_cap in def_classe.get_ids_capacites(1):
		var apprise := apprendre_capacite(id_cap)
		if apprise != null:
			logs.append(Traduction.texte("ENTITE_DEFINITION_CLASSE_TEXT_CAPACITE_NAISSANCE") % apprise.nom)
	# …et leurs usages : le pouvoir-signature démarre au nombre de sa définition, les autres à 1.
	initialiser_usages_journaliers()

	# La LISTE ENTIÈRE, dès la naissance (voir DefinitionClasse.connait_toute_sa_liste) : une classe qui
	# connaît tous ses sorts les reçoit ICI MÊME, sans attendre sa première montée.
	for appris in appliquer_sorts_de_liste():
		logs.append(Traduction.texte("ENTITE_DEFINITION_CLASSE_TEXT_SORT_CONNU") % appris.nom)

	# La naissance ouvre les MÊMES CHOIX qu'une montée : une classe qui APPREND PAR CHOIX — `choix_sorts`,
	# le mage du d20 : `{ 1: "4+2*niveau" }` — recevait les capacités de sa LISTE mais jamais la demande de
	# choisir ses sorts, et commençait donc avec un grimoire VIDE.
	# `_ouvrir_les_choix` garde le clerc : une classe qui CONNAÎT TOUTE SA LISTE vient de recevoir tous ses
	# sorts et n'ouvre donc aucun choix (sinon elle apprendrait deux fois).
	_ouvrir_les_choix(def_classe, 1, logs)

	# Les MAÎTRISES de la classe, recopiées sur la FICHE : c'est elle qui fait foi en jeu (elle est
	# sauvegardée), ce qui permet à deux créatures d'éditions différentes de se battre dans le même combat.
	# L'ÉDITION N'EST PAS RECOPIÉE ICI : la fiche reste MUETTE (`EDITION_SELON_LA_CLASSE`) tant qu'elle ne dit
	# rien, et c'est sa CLASSE qui parle — régler une classe en 4e entraîne donc toutes ses fiches.
	sauvegardes_maitrisees.assign(def_classe.sauvegardes_maitrisees)
	logs.append(Traduction.texte("ENTITE_DEFINITION_CLASSE_TEXT_NIVEAU") % [nom, def_classe.nom])
	# La ligne de magie tient compte de la VOIE : une classe sans magie dont la voie en apporte est un
	# lanceur. Ici la voie n'est pas encore choisie (elle s'ouvre dans `_ouvrir_les_choix` plus bas) : la
	# ligne se recalculera à la prochaine montée.
	logs.append(def_classe.get_resume(est_lanceur_par_sa_voie()))
	logs.append_array(appliquer_competences_de_naissance())
	return logs


## Applique les modificateurs de la race, UNE SEULE FOIS (à la création) : ils sont
## écrits dans les caractéristiques de base de la fiche.
func appliquer_race() -> Array[String]:
	var logs: Array[String] = []
	var def_race := get_definition_race()
	if def_race == null:
		logs.append(Traduction.texte("ENTITE_RACE_TEXT_DEFINITION_RACE") % nom)
		return logs

	var changes := PackedStringArray()
	for stat in def_race.modificateurs:
		var delta := int(def_race.modificateurs[stat])
		if delta == 0:
			continue
		_ajouter_stat_base(stat, delta)
		changes.append("%s %s" % [stat, GameConstants.formater_modificateur(delta)])
	if not changes.is_empty():
		logs.append("%s : %s" % [def_race.nom, ", ".join(changes)])

	# Les caractéristiques qu'elle n'a pas : 0, et rien ne les relève. C'est la règle de la RACE
	# (DefinitionRace.sans_caracteristiques — les cyborgs du d100 n'ont ni Intelligence ni Mental) ; elle
	# s'applique APRÈS les modificateurs, qu'un « +2 en Intelligence » ne compense pas.
	for stat in def_race.sans_caracteristiques:
		_ajouter_stat_base(stat, -int(get(stat)))
		logs.append(Traduction.texte("ENTITE_RACE_TEXT_RACE") % [def_race.nom, stat])

	# Défenses de base de la race : résistances et absorptions passent par ici.
	for ligne in appliquer_defenses_de_race(def_race):
		logs.append("%s %s" % [def_race.nom, ligne])
	logs.append_array(appliquer_competences_de_naissance())
	logs.append_array(appliquer_talents_de_race(def_race))
	logs.append_array(appliquer_capacites_de_race(def_race))
	return logs


## Applique le passé du personnage, une seule fois (à la création, juste après sa classe).
##
## Un background ne porte que trois choses — compétences, capacités, objets — et les deux premières se
## donnent comme celles d'une race ou d'une classe ; les objets passent par la dotation de la création
## (`CreationPersonnage.donner_l_equipement_de_depart`, qui lit la classe ET le background).
##
## RIEN N'EST DOUBLÉ quand on la rappelle : `apprendre_capacite` ne range jamais deux fois la même capacité
## et les compétences passent par l'écart de `appliquer_competences_de_naissance`.
##
## Elle ne touche NI AUX CARACTÉRISTIQUES, NI AUX PV, NI AUX SAUVEGARDES, NI AUX EMPLACEMENTS DE SORTS : un
## background ne modifie pas la PROGRESSION (voir DefinitionBackground) ; ce qu'il ajoute de plus s'écrit dans
## une CAPACITÉ PASSIVE du catalogue, nommée dans ses `capacites`.
func appliquer_background() -> Array[String]:
	var logs: Array[String] = []
	var def_background := get_definition_background()
	if def_background == null:
		# AUCUNE LIGNE DE JOURNAL ICI (voir get_definition_background) : « pas de passé » est le cas de tout le
		# bestiaire — le signaler remplirait le journal d'une phrase inutile.
		return logs

	for identifiant in def_background.capacites:
		var apprise := apprendre_capacite(identifiant)
		if apprise == null:
			# MÊME RÈGLE QUE POUR UNE CLASSE : un identifiant introuvable se DIT (c'est une faute de frappe
			# dans un .tres) et ne fait pas échouer la création pour autant.
			logs.append(Traduction.texte("ENTITE_BACKGROUND_TEXT") % identifiant)
			continue
		logs.append(Traduction.texte("ENTITE_BACKGROUND_TEXT_2") % apprise.nom)

	# Les compétences qu'il a apprises : la MAÎTRISE de la 4ᵉ et de la 5ᵉ, posée à part du dictionnaire des
	# degrés — elle ne consomme AUCUN des choix de la classe (voir maitrises_des_kits).
	var apprises := PackedStringArray()
	for competence in def_background.competences_maitrisees:
		if poser_maitrise_de_kit(competence):
			apprises.append(GameConstants.get_nom_competence(competence))
	if not apprises.is_empty():
		logs.append(Traduction.texte("ENTITE_BACKGROUND_TEXT_EMPTY") % ", ".join(apprises))

	# Les compétences viennent de la porte COMMUNE aux trois sources (classe + race + background) : elle rend sa
	# propre phrase de journal, et c'est elle qui pose la somme.
	logs.append_array(appliquer_competences_de_naissance())
	return logs


## Les TALENTS de la race : ses `talents` sont des identifiants du catalogue des capacités
## (`Resources/Powers/`), résolus ici et rangés dans `talents_race` — le conteneur des capacités qui viennent
## de l'ESPÈCE (voir get_dons_et_talents). C'est par là qu'une race porte un don, une résistance ou une
## IMMUNITÉ : « Sang elfique » avec `statuts_immunises = ["sleep"]`.
##
## Un identifiant introuvable est SIGNALÉ (une faute de frappe dans un .tres doit se voir) et laissé de côté.
## Rappeler cette fonction ne double rien.
func appliquer_talents_de_race(def_race: DefinitionRace) -> Array[String]:
	var logs: Array[String] = []
	if def_race == null:
		return logs
	for identifiant: String in def_race.talents:
		var capacite := CatalogueCapacites.get_capacite(identifiant)
		if capacite == null:
			push_warning("%s : talent racial inconnu « %s »" % [def_race.nom, identifiant])
			logs.append(Traduction.texte("ENTITE_TALENTS_DE_RACE_TEXT_TALENT_INTROUVABLE") % identifiant)
			continue
		if talents_race.has(capacite):
			continue
		talents_race.append(capacite)
		logs.append(Traduction.texte("ENTITE_TALENTS_DE_RACE_TEXT_TALENT_RACIAL") % capacite.nom)
	return logs


## Les capacités qu'une race donne — DEUX CHEMINS, comme la liste d'une classe en a deux :
##   • `DefinitionRace.capacites` — de VRAIES ressources, données en direct, sans avoir besoin d'un arbre du
##     catalogue (voir CatalogueCapacites.DOSSIERS_RACINES) ;
##   • les POUVOIRS DU CATALOGUE QUI SE DÉCLARENT DE CETTE RACE (`FicheCapacite.race` / `.races`, lus par
##     `appartient_a_la_race`) : un trait n'a pas à être recopié dans la fiche de la race.
##
## Les deux arrivent dans `talents_race`, le conteneur des capacités qui viennent de l'ESPÈCE : un don PASSIF
## y agit en permanence, un don ACTIF s'y lance. Rappeler cette fonction ne double rien.
func appliquer_capacites_de_race(def_race: DefinitionRace) -> Array[String]:
	var logs: Array[String] = []
	if def_race == null:
		return logs
	for capacite in def_race.capacites:
		if capacite == null or talents_race.has(capacite):
			continue
		talents_race.append(capacite)
		logs.append(Traduction.texte("ENTITE_CAPACITES_DE_RACE_TEXT") % capacite.nom)
	# Puis les pouvoirs qui se déclarent de cette race, dans le catalogue : la CATÉGORIE est vide, donc TOUTES
	# passent (un trait racial est le plus souvent un don PASSIF), et c'est le SYSTÈME de la race qui filtre,
	# pour ne pas mêler d20 et d100. Un pouvoir déjà connu n'est pas réajouté.
	for capacite in CatalogueCapacites.get_par_categorie("", def_race.systeme):
		if capacite == null or talents_race.has(capacite):
			continue
		if not capacite.appartient_a_la_race(def_race.id):
			continue
		talents_race.append(capacite)
		logs.append(Traduction.texte("ENTITE_CAPACITES_DE_RACE_TEXT") % capacite.nom)
	return logs


## Applique les défenses de base d'une définition de race : ses résistances par type de dégâts (une valeur
## au-delà de 100 % fait que la race se nourrit de l'élément). Séparé de appliquer_race() pour être
## vérifiable sans dépendre des tables de races du jeu.
##
## RIEN N'EST RECOPIÉ DANS LA FICHE : `get_resistance_totale` lit la race EN DIRECT, et recopier ici
## compterait deux fois — avec deux comportements selon que le héros est créé ou chargé. Une seule source,
## l'espèce. Elle DIT au joueur ce que sa race lui donne (le journal de création affiche ses lignes).
func appliquer_defenses_de_race(def_race: DefinitionRace) -> Array[String]:
	var logs: Array[String] = []
	if def_race == null:
		return logs

	# Un dictionnaire JETABLE comme cible : on ne veut que la MISE EN FORME des ajouts (« Mécanique +100 »),
	# sans rien écrire dans les défenses de la fiche. Les valeurs à zéro sont ignorées.
	var ajouts := _ajouter_defenses_base(def_race.resistances, {})
	if not ajouts.is_empty():
		logs.append(Traduction.texte("ENTITE_DEFENSES_DE_RACE_TEXT") % ", ".join(ajouts))
	return logs


## Ajoute un dictionnaire { type de dégâts: valeur } aux défenses de la fiche, en ignorant
## les zéros. Renvoie les ajouts mis en forme (« Feu +20 »).
func _ajouter_defenses_base(ajouts: Dictionary, cible: Dictionary) -> PackedStringArray:
	var texte := PackedStringArray()
	for type_degat in ajouts:
		var valeur := int(ajouts[type_degat])
		if valeur == 0:
			continue
		cible[type_degat] = int(cible.get(type_degat, 0)) + valeur
		texte.append("%s %s" % [
			GameConstants.get_nom_type_degats(type_degat), GameConstants.formater_modificateur(valeur)
		])
	return texte


## Modifie une caractéristique de BASE (celle que lisent les tables et get_stat_totale)
func _ajouter_stat_base(nom_stat: String, delta: int) -> void:
	match nom_stat:
		"force": force += delta
		"dexterite": dexterite += delta
		"constitution": constitution += delta
		"intelligence": intelligence += delta
		"sagesse": sagesse += delta
		"chance": chance += delta
		"agilite": agilite += delta
		"mental": mental += delta
		"stat_9": stat_9 += delta
		"stat_10": stat_10 += delta
		"vigueur": vigueur += delta
		"reflexe": reflexe += delta
		"volonte": volonte += delta
		"mr": mr += delta
		"statuts_resistance": statuts_resistance += delta
		"dissimulation": dissimulation += delta
	# Une base qui baisse (la Constitution, au premier chef) fait baisser le plafond des PV : on ramène
	# les PV actuels dessous ici, pour que l'atelier comme la création ne laissent jamais « 23 / 20 ».
	borner_les_pv_actuels()


## --- Condition de montée de niveau ---

## XP totale nécessaire pour atteindre le niveau suivant (0 = plus de progression)
func xp_requis_prochain_niveau() -> int:
	var def_classe := get_definition_classe()
	return def_classe.get_xp_requis(level + 1) if def_classe != null else 0


## Or demandé pour s'entraîner et gagner le niveau suivant
func cout_entrainement() -> int:
	var def_classe := get_definition_classe()
	return def_classe.get_cout_entrainement(level + 1) if def_classe != null else 0


## Plafond de niveau : celui de la CLASSE, resserré par celui que la RACE écrit dans SON fichier (0 = aucun).
## Aucun réglage de partie n'en impose : ce qui n'est pas écrit ne plafonne rien.
func niveau_maximum() -> int:
	var def_classe := get_definition_classe()
	var def_race := get_definition_race()
	var plafond := def_classe.niveau_max if def_classe != null else 0
	if def_race != null and def_race.niveau_max > 0:
		plafond = def_race.niveau_max if plafond <= 0 else mini(plafond, def_race.niveau_max)
	return plafond


func plafond_atteint() -> bool:
	var plafond := niveau_maximum()
	return plafond > 0 and level >= plafond


## L'XP est-elle là, sans rien savoir du repos ni de la règle de montée ? C'est la moitié « chiffres » de la
## question, et la seule que regarde le centre d'entraînement.
func a_de_l_xp_en_attente() -> bool:
	return not plafond_atteint() and xp_actuelle >= xp_requis_prochain_niveau()


## LA RÈGLE DE LA PARTIE autorise-t-elle la montée ici et maintenant ?
##   • IMMEDIATE    : oui, dès que l'XP suffit — même en pleine exploration ;
##   • REPOS        : il faut avoir reposé (l'auberge ou le campement posent `montee_autorisee`), ce qui fait
##                    qu'un gain d'XP en exploration s'ACCUMULE ;
##   • ENTRAINEMENT : jamais ici — la montée s'achète au centre d'entraînement (voir
##                    CreationPersonnage.entrainer).
func a_l_autorisation_de_monter() -> bool:
	match DefinitionsPersonnage.get_mode_montee():
		GameConstants.ModeMontee.IMMEDIATE:
			return true
		GameConstants.ModeMontee.REPOS:
			return montee_autorisee
		_:
			return false


## Le personnage peut-il monter de niveau MAINTENANT ? La PARTIE donne la montée à l'XP (une partie à
## entraînement passe par le centre d'entraînement, qui a son propre écran), l'XP suffit, et le système
## l'autorise.
func peut_monter_maintenant() -> bool:
	if plafond_atteint():
		return false
	if DefinitionsPersonnage.get_mode_montee() == GameConstants.ModeMontee.ENTRAINEMENT:
		return false
	if not a_de_l_xp_en_attente():
		return false
	return a_l_autorisation_de_monter()


## Amène la fiche à un niveau donné en montant UNE FOIS par niveau manquant : c'est ainsi que l'arène de
## debug fabrique la variante « niveau 12 » d'un monstre ou d'un héros, en respectant le plafond de la classe
## et de la race comme le fait une partie.
##
## Ne DESCEND jamais : un personnage qu'on demanderait plus bas garde son niveau. Renvoie tout ce que les
## montées ont écrit au journal. `muet` (voir augmenter_niveau) traverse jusqu'à chaque montée : une unité
## fabriquée se hisse SANS rien annoncer aux quêtes.
func passer_au_niveau(niveau_vise: int, muet: bool = false) -> Array[String]:
	var logs: Array[String] = []
	# On avance sur le NIVEAU, pas sur un compteur : une montée qui refuse (classe introuvable,
	# plafond) ne doit pas boucler indéfiniment.
	while level < niveau_vise and not plafond_atteint():
		var avant := level
		logs.append_array(augmenter_niveau(muet))
		if level <= avant:
			break
	return logs


## Le niveau de DÉPART (voir GameConstants.NIVEAU_DEPART) : hisse une fiche NEUVE au niveau du réglage. À
## 1 — le défaut — elle ne touche à RIEN. C'est un raccourci de DEBUG.
##
## C'est `passer_au_niveau` qui monte, une VRAIE montée par niveau (dés, tables, capacités, choix) : jamais
## un `level` posé à la main. Une fiche déjà plus haute n'est jamais redescendue.
##
## `niveau_vise` existe pour les tests et pour l'arène : le réglage est une CONSTANTE que seul le code
## change. `muet` sert aux unités fabriquées : la montée est vraie (dés, capacités, réserves) mais n'annonce
## rien aux quêtes.
func appliquer_le_niveau_de_depart(niveau_vise: int = GameConstants.NIVEAU_DEPART, muet: bool = false) -> Array[String]:
	return passer_au_niveau(niveau_vise, muet)


## Le personnage peut-il payer sa montée, ici ? L'XP EST TOUJOURS NÉCESSAIRE : la PARTIE décide seulement
## OÙ et QUAND on la dépense (voir a_l_autorisation_de_monter, et le bouton de la fiche), et le centre
## d'entraînement y ajoute son prix quand la CLASSE en déclare un.
##
## L'XP n'est pas dépensée : elle est un SEUIL (voir a_de_l_xp_en_attente), pas une monnaie — le palier
## suivant est celui du niveau d'après.
func peut_monter_niveau(or_disponible: int = 0) -> bool:
	if not a_de_l_xp_en_attente():
		return false
	if DefinitionsPersonnage.get_mode_montee() == GameConstants.ModeMontee.ENTRAINEMENT:
		return or_disponible >= cout_entrainement()
	return true


## Ajoute de l'XP. La montée est automatique quand la PARTIE la donne à l'XP ET que le système l'autorise
## (le d100 monte tout de suite) ; ailleurs l'XP s'ACCUMULE, et c'est le repos qui ouvrira la montée (voir
## peut_monter_maintenant), ou le centre d'entraînement qui la vendra.
func gagner_xp(montant: int) -> bool:
	xp_actuelle += montant
	if DefinitionsPersonnage.get_mode_montee() == GameConstants.ModeMontee.ENTRAINEMENT:
		return false
	if plafond_atteint() or xp_actuelle < xp_requis_prochain_niveau():
		return false
	if not a_l_autorisation_de_monter():
		return false
	augmenter_niveau()
	return true


## Montée de niveau : réserves, caractéristiques, progressions de table, capacités apprises et choix
## ouverts. Renvoie les phrases à écrire dans le journal.
##
## C'est le SYSTÈME DE LA CLASSE qui décide de la marche à suivre :
##   • d100 : les caractéristiques montent par la CROISSANCE (des pourcentages), et AUCUNE table ne parle
##     — ni attaque (elle vient de sa Force), ni sauvegardes ;
##   • d20 : les TABLES donnent l'attaque, les sauvegardes, les réserves et les emplacements, et la
##     croissance — si la classe en déclare une — ajoute les caractéristiques.
## Les RÉSERVES (PV, réserve magique, SP) viennent toujours du DÉ DE LA CLASSE (`de_vie`, `de_mp`, `de_sp`)
## ou de ses TABLES, jamais de la croissance (voir Croissance).
##
## `muet` : montée des UNITÉS FABRIQUÉES — une unité ennemie hissée à l'entrée en scène ne doit RIEN
## annoncer au monde (elle ne compte pas pour les quêtes du joueur). Le reste est IDENTIQUE à une vraie
## montée ; le défaut est FAUX.
func augmenter_niveau(muet: bool = false) -> Array[String]:
	var logs: Array[String] = []
	var def_classe := get_definition_classe()
	if def_classe == null:
		logs.append(Traduction.texte("ENTITE_AUGMENTER_NIVEAU_TEXT_DEFINITION_CLASSE") % nom)
		return logs
	if plafond_atteint():
		logs.append(Traduction.texte("CREATION_ENTRAINER_TEXT_ATTEINT_NIVEAU") % [nom, niveau_maximum()])
		return logs

	var niveau_precedent := level
	var est_d100 := def_classe.systeme == GameConstants.SystemeRegles.D100
	var croissance := def_classe.croissance

	# La montée ne fait pas perdre la place qu'elle donne : le maximum grandit PLUSIEURS fois pendant une
	# montée (le dé, puis le niveau qui relit la Constitution, puis les CAPACITÉS du niveau), donc on retient
	# l'ÉCART, pas un montant — ce qui manquait au héros avant de monter, rendu à la fin. Un héros plein y
	# reste ; un BLESSÉ garde exactement sa distance au maximum.
	var manque_avant := maxi(0, get_pv_max_totale() - pv_actuels)

	# Un SEUL tirage de croissance pour ce niveau : les CARACTÉRISTIQUES qu'elle donne.
	var gains: Dictionary = {}
	if croissance != null:
		gains = croissance.tirer_gains(niveau_precedent + 1)

	# 1. POINTS DE VIE : le DÉ DE VIE DE LA CLASSE (« 1d8+2 » du classeur, qui porte son propre bonus), plus
	# le modificateur de Constitution quand la classe le prévoit. Le classeur du d100, lui, ne veut PAS du
	# modificateur en plus — son « +2 » EST l'effet de la Constitution, et DefinitionsPersonnage éteint
	# `pv_bonus_constitution` pour ces classes.
	#
	# Le dé se lance, ou se prend au maximum : c'est le RÉGLAGE `Options.get_pv_max_a_la_montee` qui tranche,
	# et il retombe sur `GameConstants.PV_MAX_A_LA_MONTEE` tant que le joueur n'a rien choisi. Le réglage est
	# lu ICI, à chaque montée (il vaut donc pour les parties EN COURS), et il ne gouverne QUE les PV : les
	# réserves MP/SP viennent des TABLES de la classe.
	# Une CROISSANCE peut donner les PV elle-même, au pourcentage : elle le DIT (`donne_la_reserve`) puis dit
	# COMBIEN, et un gain de ZÉRO est un vrai résultat — le « reste » d'un tirage —, donc il ne passe NI par
	# le plancher de 1, NI par les dés.
	var pv_gagnes := 0
	if croissance != null and croissance.donne_la_reserve("pv"):
		pv_gagnes = int(croissance.tirer_gains_de_reserves(niveau_precedent + 1).get("pv", 0))
	else:
		pv_gagnes = maxi(1, DiceUtils.get_value(def_classe.de_vie, Options.get_pv_max_a_la_montee()))
	# Le niveau monte, donc la part de Constitution monte avec lui : seul le DÉ s'écrit dans le champ, la
	# Constitution se lisant « niveau × modificateur » (voir get_pv_de_constitution). Le bonus de PV de la
	# RACE (DefinitionRace.pv_bonus) suit la même règle, lu pour le niveau d'ARRIVÉE : c'est l'ÉCART entre les
	# deux niveaux qui rejoint les PV actuels.
	# La montée fait remonter des PV : un héros à terre se relève de fait, et l'état « Mort » suit ses PV
	# (voir revenir_si_releve).
	pv_max += pv_gagnes
	var avant_montee := pv_actuels
	var bonus_de_race_du_niveau := get_pv_bonus_de_race(level + 1) - get_pv_bonus_de_race()
	pv_actuels += pv_gagnes + get_pv_de_constitution_par_niveau() + bonus_de_race_du_niveau
	revenir_si_releve(avant_montee)

	level += 1
	# Un repos, UN niveau : la montée consomme l'autorisation que le repos avait donnée (sans
	# effet en d100, dont la règle est immédiate — le drapeau n'y est jamais posé).
	montee_autorisee = false
	# La quête qui attendait ce niveau le sait (voir `Quetes.signaler`) : c'est le niveau ATTEINT qui part,
	# pas « un niveau de plus » — un objectif « atteindre le niveau 5 » est un PALIER.
	# Sauf quand la montée est muette (`muet`) : les unités fabriquées ne sont pas les héros du joueur.
	if not muet:
		Quetes.signaler(int(GameConstants.TypeObjectif.NIVEAU), "", float(level))

	# 2. CARACTÉRISTIQUES. Tout ce que le tirage a donné en est une : les POURCENTAGES du d100 comme les
	# gains FIXES du d20 passent par ici — les réserves, elles, ne passent JAMAIS par le tirage.
	var montees := PackedStringArray()
	for cle in gains:
		_ajouter_stat_base(str(cle), int(gains[cle]))
		montees.append("%s %s" % [
			GameConstants.get_abrege_stat(str(cle)),
			GameConstants.formater_modificateur(int(gains[cle])),
		])

	# 2bis. Ce que la CLASSE donne elle-même, relu à ce niveau : son profil de caractéristiques
	# (`modificateurs_stats`) et ses bonus de compétence (`competences`). Les deux travaillent PAR ÉCART, donc
	# rien n'est écrasé ni compté deux fois ; un profil peut ainsi s'écrire en formule (« 2+niveau/3 »), et
	# pour une classe à nombres fixes l'écart vaut 0.
	logs.append_array(_appliquer_profil_de_classe(niveau_precedent, level))
	logs.append_array(appliquer_competences_de_naissance())

	var delta_mp := 0
	var delta_sp := 0
	if not est_d100:
		# 3. Les TABLES de la classe, en ÉCART entre les deux niveaux : attaque, attaques par action et jets
		# de sauvegarde. Un d100 n'en lit AUCUNE — son attaque se DÉDUIT de sa Force (Att = For, Def = Con).
		# L'ATTAQUE N'EST PLUS GRAVÉE EN d20 : le terme la relit (voir `get_terme_edition`). Les autres
		# systèmes la gardent.
		if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
			bonus_attaque += def_classe.get_attaque(level) - def_classe.get_attaque(niveau_precedent)
		# Les attaques par action montent par le même écart : au niveau où la table en donne une deuxième,
		# le personnage la gagne — sans écraser ce qu'un objet lui a donné.
		nb_attaques = maxi(1, nb_attaques + def_classe.get_attaques(level) - def_classe.get_attaques(niveau_precedent))
		vigueur += def_classe.get_sauvegarde("vigueur", level) - def_classe.get_sauvegarde("vigueur", niveau_precedent)
		reflexe += def_classe.get_sauvegarde("reflexe", level) - def_classe.get_sauvegarde("reflexe", niveau_precedent)
		volonte += def_classe.get_sauvegarde("volonte", level) - def_classe.get_sauvegarde("volonte", niveau_precedent)

		# 3ter. Les emplacements de sorts (une table, ou la formule) : les nouveaux arrivent pleins, ceux déjà
		# dépensés le restent. La fiche SOMME la classe et sa sous-classe (voir get_emplacements_du_niveau).
		var emplacements_avant := get_emplacements_du_niveau(niveau_precedent)
		var emplacements_apres := get_emplacements_du_niveau(level)
		if emplacements_apres != emplacements_avant:
			_ajuster_emplacements(emplacements_avant, emplacements_apres)
			# La part du modificateur suit le même chemin (voir get_bonus_d_emplacements) : un palier qui ouvre
			# le PREMIER emplacement d'un niveau de sort ouvre du même coup ses emplacements bonus, pleins.
			_rattraper_les_emplacements_bonus(emplacements_avant, emplacements_apres)

	# 3bis. LES RÉSERVES. Leur règle ne dépend PAS du système — une classe du d100 a une réserve magique
	# elle aussi, le classeur l'appelle des TP. Un seul endroit : la TABLE de la classe (l'écart entre les
	# deux niveaux), sinon son DÉ (`de_mp` / `de_sp`). Voir DefinitionClasse.get_gain_mp.
	delta_mp = def_classe.get_gain_mp(niveau_precedent, level)
	delta_sp = def_classe.get_gain_sp(niveau_precedent, level)
	# La réserve magique suit la même règle que les PV : une croissance qui en écrit les pourcentages la donne
	# elle-même, à la place de la table et du dé de la classe — et « rien ce niveau » y est un vrai résultat.
	if croissance != null and croissance.donne_la_reserve("mp"):
		delta_mp = int(croissance.tirer_gains_de_reserves(niveau_precedent + 1).get("mp", 0))
	# La seconde réserve (les SP, la « stamina ») suit la même règle : sans ces lignes, une croissance qui
	# écrit « sp » dans ses réserves serait lue par personne (voir CroissanceD100.reserves).
	if croissance != null and croissance.donne_la_reserve("sp"):
		delta_sp = int(croissance.tirer_gains_de_reserves(niveau_precedent + 1).get("sp", 0))

	# 4. Le modificateur de la caractéristique de lancement s'ajoute, à CHAQUE niveau, aux réserves que la
	# classe possède VRAIMENT : un personnage sans réserve magique n'en gagne pas parce qu'il est intelligent.
	var bonus_lancement := get_bonus_incantation(def_classe)
	if bonus_lancement != 0:
		if def_classe.a_des_mp():
			delta_mp += bonus_lancement
		if def_classe.a_des_sp():
			delta_sp += bonus_lancement

	# 5. On inscrit les réserves : celles du DÉ de la classe comme celles de ses TABLES.
	if delta_mp != 0:
		mp_max = maxi(0, mp_max + delta_mp)
		mp_actuels = maxi(0, mp_actuels + delta_mp)
	if delta_sp != 0:
		sp_max = maxi(0, sp_max + delta_sp)
		sp_actuels = maxi(0, sp_actuels + delta_sp)

	logs.append(Traduction.texte("ENTITE_AUGMENTER_NIVEAU_TEXT_PASSE_NIVEAU") % [
		nom, level, pv_gagnes, GameConstants.formater_modificateur(bonus_attaque)
	])
	if delta_mp != 0:
		logs.append(Traduction.texte("ENTITE_AUGMENTER_NIVEAU_TEXT_TOTAL") % [
			delta_mp, GameConstants.get_nom_reserve_magie(), get_mp_max_totale(),
		])
	if delta_sp != 0:
		logs.append(Traduction.texte("ENTITE_AUGMENTER_NIVEAU_TEXT_SP_TOTAL") % [delta_sp, get_sp_max_totale()])
	if not montees.is_empty():
		logs.append(Traduction.texte("ENTITE_AUGMENTER_NIVEAU_TEXT_EMPTY") % ", ".join(montees))

	# 5bis. LA CROISSANCE DES USAGES JOURNALIERS : chaque pouvoir journalier DÉJÀ CONNU a, à ce niveau, son
	# pourcentage de chances de gagner une utilisation de plus par jour.
	# AVANT les capacités apprises à ce niveau, et c'est voulu : un pouvoir qu'on vient d'apprendre démarre à
	# UNE utilisation. TOUS LES NIVEAUX FRANCHIS comptent, pas seulement celui d'arrivée (voir
	# DefinitionClasse.get_ids_capacites_entre).
	var apprises_maintenant := def_classe.get_ids_capacites_entre(niveau_precedent + 1, level)
	for cap in get_capacites_connues():
		if cap == null or get_cout_effectif(cap) != GameConstants.AbilityCost.DAILY:
			continue
		var cle_usage := cap.get_identifiant()
		if apprises_maintenant.has(cle_usage):
			continue
		var pourcentage := int(def_classe.croissance_usages.get(cle_usage, 0))
		if pourcentage > 0 and DiceUtils.random_int(1, 100) <= pourcentage:
			usages_max_capacites[cle_usage] = int(usages_max_capacites.get(cle_usage, 0)) + 1
			logs.append(Traduction.texte("ENTITE_AUGMENTER_NIVEAU_TEXT_POURCENTAGE") % [
				cap.nom, usages_max_capacites[cle_usage],
			])

	# 6. Capacités gagnées : la classe donne des IDENTIFIANTS, le catalogue les résout (voir
	# CatalogueCapacites) et la CATÉGORIE de chacune dit où la ranger.
	# TOUS LES NIVEAUX FRANCHIS comptent : demander le seul niveau d'arrivée sauterait les intermédiaires d'une
	# montée de deux niveaux et plus. ET CELLES DE LA VOIE, dans le même passage (une sous-classe donne ses
	# capacités par palier, voir DefinitionSousClasse.capacites) : les DEUX listes sont réunies AVANT de les
	# apprendre, pour que le journal les lise dans l'ordre des niveaux et qu'une capacité nommée des deux
	# côtés ne soit apprise — et annoncée — qu'une fois.
	var ids_a_apprendre := def_classe.get_ids_capacites_entre(niveau_precedent + 1, level)
	var def_sous_classe := get_definition_sous_classe()
	if def_sous_classe != null:
		for id_cap in def_sous_classe.get_ids_capacites_entre(niveau_precedent + 1, level):
			if not ids_a_apprendre.has(id_cap):
				ids_a_apprendre.append(id_cap)
	for id_cap in ids_a_apprendre:
		var apprise := apprendre_capacite(id_cap)
		if apprise == null:
			logs.append(Traduction.texte("ENTITE_AUGMENTER_NIVEAU_TEXT_CAPACITE_INTROUVABLE") % id_cap)
		else:
			logs.append(Traduction.texte("ENTITE_AUGMENTER_NIVEAU_TEXT_SINON") % apprise.nom)

	# Les usages des capacités qui viennent d'arriver : UNE utilisation pour un pouvoir journalier
	# appris en cours de jeu (voir initialiser_usages_journaliers).
	initialiser_usages_journaliers()

	# 6bis. LA LISTE ENTIÈRE : une classe qui connaît tous ses sorts les reçoit à ce niveau, dès qu'elle a
	# les emplacements correspondants (voir appliquer_sorts_de_liste). Elle n'ouvre alors AUCUN choix de
	# sorts — c'est _ouvrir_les_choix qui s'en assure.
	for appris in appliquer_sorts_de_liste():
		logs.append(Traduction.texte("ENTITE_DEFINITION_CLASSE_TEXT_SORT_CONNU") % appris.nom)

	# 7. Les choix ouverts à ce niveau attendent que le joueur tranche (écran de la fiche).
	_ouvrir_les_choix(def_classe, level, logs)

	# Le PLEIN SUIT LE MAXIMUM, et c'est la dernière ligne qui compte (voir `manque_avant`, retenu en tête de la
	# montée) : le dé, la part de Constitution, le bonus de la race et les CAPACITÉS apprises sont arrivés
	# avant.
	pv_actuels = maxi(pv_actuels, get_pv_max_totale() - manque_avant)

	return logs


## ==============================================================================
## MONTÉE DE NIVEAU : CAPACITÉS APPRISES ET CHOIX OUVERTS
## ==============================================================================

## Le modificateur de la caractéristique de lancement de cette créature : celui de sa FICHE si elle en nomme
## une (un monstre, dont la classe ne dit rien), sinon celui de sa classe. C'est lui qui s'ajoute, à chaque
## niveau, aux réserves que la classe possède vraiment. 0 sans caractéristique de lancement (NONE), et 0 pour
## une caractéristique que le moteur ne sait pas nommer.
##
## `definition` reste utile quand la classe n'est pas encore posée sur la fiche (la création d'un
## personnage) : la FICHE parle d'abord, puis la définition reçue, puis celle de la fiche.
func get_bonus_incantation(definition: DefinitionClasse = null) -> int:
	var stat := caracteristique_incantation
	if stat == GameConstants.Abilities.NONE:
		var def_classe: DefinitionClasse = definition if definition != null else get_definition_classe()
		# NI LA CLASSE NI LA FICHE NE PARLENT : c'est SA SOUS-CLASSE qui décide, et seulement elle (voir
		# get_caracteristique_incantation) — une classe qui n'a jamais lancé de sorts avant sa voie.
		if def_classe == null or def_classe.caracteristique_incantation == GameConstants.Abilities.NONE:
			var def_sous_classe := get_definition_sous_classe()
			if def_sous_classe == null:
				return 0
			stat = def_sous_classe.caracteristique_incantation
		else:
			stat = def_classe.caracteristique_incantation
	return get_modificateur(nom_stat_pour_ability(stat))


## Fait ENTRER une capacité dans le personnage depuis son identifiant (« black_wave ») : le
## catalogue la retrouve, et sa CATÉGORIE dit où la ranger. Renvoie null quand l'identifiant ne
## correspond à rien — une classe a le droit de nommer un pouvoir qui n'existe pas encore.
func apprendre_capacite(identifiant: String) -> FicheCapacite:
	var cap := CatalogueCapacites.get_capacite(identifiant)
	if cap == null:
		return null
	_ranger_capacite(cap)
	return cap


## La LISTE ENTIÈRE : une classe qui a accès à tous les sorts de sa liste dont elle a les emplacements ne
## choisit pas à chaque niveau — dès qu'elle a les emplacements N2, elle a tous les N2 de sa liste.
##
## Rend les sorts qui viennent d'entrer, pour que la naissance et la montée les annoncent au journal. Pour
## les autres classes, elle ne fait RIEN : ce sont leurs choix qui remplissent leur grimoire.
##
## Elle se rejoue à chaque niveau et ne fait entrer que ce qui manque : `_ranger_capacite` ne double jamais
## un sort déjà connu.
func appliquer_sorts_de_liste() -> Array[FicheCapacite]:
	var arrives: Array[FicheCapacite] = []
	var def_classe := get_definition_classe()
	if def_classe == null:
		return arrives
	# DEUX SOURCES, l'une après l'autre : la CLASSE (le clerc, qui connaît toute sa liste) et sa SOUS-CLASSE
	# (un domaine qui connaît la sienne). `_ranger_capacite` ne range jamais deux fois le même sort, donc une
	# liste commune n'entre qu'une fois.
	if def_classe.connait_toute_sa_liste:
		_recevoir_la_liste(def_classe.sorts_disponibles, def_classe.id, def_classe, arrives)
	var def_sous_classe := get_definition_sous_classe()
	if def_sous_classe != null and def_sous_classe.connait_toute_sa_liste:
		# `ALL` POUR L'APPARTENANCE : un sort ne connaît que des CLASSES (son champ `classe`), jamais une
		# sous-classe — c'est la LISTE de la sous-classe qui parle, et elle seule. L'ÉDITION reste celle de la
		# classe : la voie d'un guerrier de 5e ouvre des sorts de 5e.
		_recevoir_la_liste(
			def_sous_classe.sorts_disponibles, GameConstants.Classes.ALL, def_classe, arrives
		)
	return arrives


## Le geste d'une liste entière, pour la classe comme pour la sous-classe : on parcourt les sorts du système,
## on garde ce qui est de CETTE liste et qui est VRAIMENT UN SORT, on écarte ce qui ne fait rien et ce qu'on
## ne peut pas encore lancer faute d'emplacement, et on range le reste au grimoire.
##
## Extraite pour que les deux listes suivent la même règle, mot pour mot.
func _recevoir_la_liste(
	pool: Array[String],
	id_pour_appartenance: GameConstants.Classes,
	def_classe: DefinitionClasse,
	arrives: Array[FicheCapacite]
) -> void:
	for cap in CatalogueCapacites.get_par_categorie("Sort", def_classe.systeme):
		if cap == null or not _est_dans_la_liste(cap, pool, id_pour_appartenance, def_classe):
			continue
		# Ce qui n'est pas un SORT n'entre pas dans une liste de sorts : la sentinelle -1 de `niveau_slot` (son
		# défaut) range là les effets qu'un OBJET porte (potion, fiole) ; sans ce verrou, ils tomberaient dans
		# le grimoire d'un clerc et se lanceraient GRATUITEMENT (voir FicheCapacite.n_est_pas_un_sort et
		# FicheEntite._ne_coute_rien).
		if not _est_vraiment_un_sort(cap, def_classe):
			continue
		# Ce qui ne fait rien n'entre pas dans un répertoire non plus : un sort sans effet ne se lance pas, il
		# n'a rien à faire dans un grimoire tant que ses effets ne sont pas écrits.
		# C'est sans danger pour la suite : la porte SE REJOUE à chaque niveau, donc une coquille traduite
		# entre d'elle-même (voir rattraper_les_sorts_manquants).
		if not cap.a_des_effets_reels():
			continue
		# « Dont ils ont les slots » : un sort de niveau 2 n'entre qu'avec un emplacement de niveau 2. Un tour
		# de magie (niveau d'emplacement 0) est à la classe dès son premier niveau.
		if cap.niveau_slot > 0 and get_slots_max(cap.niveau_slot) <= 0:
			continue
		if get_capacites_connues().has(cap):
			continue
		_ranger_capacite(cap)
		arrives.append(cap)


## Ce qu'un personnage qui ARRIVE doit encore à sa classe en fait de sorts. DEUX GESTES, dans cet ordre :
##   1. SA LISTE ENTIÈRE, pour une classe qui connaît la sienne (`connait_toute_sa_liste` — le clerc) :
##      `appliquer_sorts_de_liste`, le geste même de la naissance et de la montée ;
##   2. SES SORTS MANQUANTS, pour une classe qui apprend par CHOIX : ce que sa classe exige au total à son
##      niveau, moins ce qu'il connaît, lui est OUVERT AU CHOIX (voir get_nb_sorts_a_choisir).
##
## IL N'OUVRE QUE DES SORTS : les autres choix d'un niveau (DONS, POINTS DE CARACTÉRISTIQUE) se donnent au
## MOMENT de la montée, et les rouvrir les donnerait une seconde fois à un personnage écrit à la main (voir
## arriver_du_roster). Rend le nombre de sorts ouverts au choix — 0 s'il n'y avait rien à rattraper.
func rattraper_les_sorts_manquants() -> int:
	var def_classe := get_definition_classe()
	if def_classe == null:
		return 0
	appliquer_sorts_de_liste()
	# Sa liste vient de lui être donnée d'un coup : il n'a rien à choisir (voir _ouvrir_les_choix, qui garde
	# la même règle à la naissance et à la montée). LA QUESTION SE POSE À LA FICHE, plus à la classe seule :
	# une voie qui apprend par choix garde son dû, même si la classe connaît toute sa liste (voir
	# get_sorts_dus, qui écarte chaque source selon son propre drapeau).
	var manquants := get_nb_sorts_a_choisir(level)
	if manquants <= 0:
		return 0
	var logs: Array[String] = []
	_ouvrir_un_choix("sort", manquants, get_pool_de_sorts(), level, logs)
	return manquants


## Ce sort est-il de la LISTE de cette classe ? DEUX SOURCES, et les deux comptent : le sort dit lui-même à
## qui il appartient (`FicheCapacite.appartient_a_la_classe`), et la classe peut l'inscrire chez elle par son
## identifiant ou son nom (`DefinitionClasse.sorts_disponibles`).
##
## ICI, UNE LISTE VIDE VEUT DIRE « RIEN DE PLUS » — et non « tout le catalogue », comme pour le POOL D'UN
## CHOIX (voir _ouvrir_un_choix) : une classe qui connaît toute sa liste et ne déclare rien ne doit pas se
## retrouver avec les sorts de tout le jeu, c'est le champ `classe` des sorts qui parle.
func _est_de_la_liste(cap: FicheCapacite, def_classe: DefinitionClasse) -> bool:
	return _est_dans_la_liste(cap, def_classe.sorts_disponibles, def_classe.id, def_classe)


## Le même « oui », pour la liste d'une VOIE — et c'est la seule lecture qui vaut pour elle. Un sort ne connaît
## que des CLASSES (`FicheCapacite.classes`), jamais une sous-classe : une voie nomme donc ses propres sorts
## (`sorts_disponibles`) ou dit de QUELLE CLASSE elle emprunte la liste
## (`DefinitionSousClasse.classe_de_sorts`), la CLASSE gardant la main sur l'édition.
##
## `classe_de_sorts = ALL` (le défaut) veut dire « je n'emprunte rien » : sa liste vide ne laisse rien passer
## du catalogue. Troisième source : la voie ELLE-MÊME — un sort du compendium qui l'étiquette par son
## identifiant (« Cleric (Light) » → `light`) est de sa liste (voir FicheCapacite.sous_classes).
func _est_de_la_liste_de_la_voie(cap: FicheCapacite, def_sous_classe: DefinitionSousClasse) -> bool:
	return _est_dans_la_liste(
		cap, def_sous_classe.sorts_disponibles, def_sous_classe.classe_de_sorts, get_definition_classe(),
		def_sous_classe.id
	)


## Ce sort est-il de ce PERSONNAGE — de sa CLASSE ou de sa VOIE ? C'est la question que pose le POOL d'un
## choix (voir `_ajouter_candidat`), et la seule réponse qui empêche un mage de se voir proposer les sorts
## d'un clerc.
##
## LES DEUX SOURCES SONT INDÉPENDANTES ET SE RÉUNISSENT : la classe (champ `classe`/`classes` des sorts,
## plus sa liste), puis la voie (sa liste et la classe qu'elle emprunte). Un sort de la liste d'une voie reste
## donc proposable même si aucune classe ne le revendique.
## Et un sort qui ne dit AUCUNE classe ne ferme rien : `get_classes()` vide (`classe = ALL`, « proposé à tout
## le monde ») reste proposable — dans le catalogue actuel, aucun sort de niveau (`niveau_slot >= 0`) n'est
## sans étiquette, les seuls qui le sont portent la sentinelle -1 et sont déjà écartés.
func _est_un_sort_de_ce_personnage(cap: FicheCapacite) -> bool:
	var def_classe := get_definition_classe()
	if def_classe != null and _est_de_la_liste(cap, def_classe):
		return true
	var def_sous_classe := get_definition_sous_classe()
	if def_sous_classe != null and _est_de_la_liste_de_la_voie(cap, def_sous_classe):
		return true
	return cap.get_classes().is_empty()


## La même question, posée à une liste QUELCONQUE — le corps est ici, et les DEUX listes qui peuvent vivre
## sur une fiche l'appellent : celle de la CLASSE et celle de sa SOUS-CLASSE.
##
## TROIS SOURCES POUR UN « OUI » :
##   • le sort dit lui-même à quelle CLASSE il appartient (`FicheCapacite.appartient_a_la_classe`) — `ALL`
##     veut dire « ne pose pas cette question » ;
##   • la LISTE le nomme, par son identifiant ou par son nom ;
##   • le sort peut NOMMER LA VOIE ELLE-MÊME : `id_de_voie`, l'identifiant de la sous-classe dont on interroge
##     la liste (« Cleric (Light) » → `light`, voir FicheCapacite.sous_classes) ; un identifiant VIDE — une
##     liste de CLASSE — ne demande rien.
## Et l'ÉDITION doit être la même des deux côtés : c'est le jeu de la classe qui décide (voir
## _est_de_l_edition_de_la_classe, à qui on passe la CLASSE, même pour une liste de sous-classe).
func _est_dans_la_liste(
	cap: FicheCapacite,
	pool: Array[String],
	id_pour_appartenance: GameConstants.Classes,
	def_classe: DefinitionClasse,
	id_de_voie: String = ""
) -> bool:
	if not _est_de_l_edition_de_la_classe(cap, def_classe):
		return false
	if id_pour_appartenance != GameConstants.Classes.ALL and cap.appartient_a_la_classe(id_pour_appartenance):
		return true
	if cap.appartient_a_la_sous_classe(id_de_voie):
		return true
	for identifiant in pool:
		if cap.id == identifiant or cap.nom == identifiant:
			return true
	return false


## Ce sort se joue-t-il dans l'ÉDITION de cette classe ? C'est la règle du champ `FicheCapacite.edition`, ici
## une seule fois parce que DEUX portes la demandent : la liste d'une classe (`_est_de_la_liste`, donc ce
## qu'un clerc reçoit et ce qu'un parchemin sait lire) et les candidats d'un choix de niveau.
##
## DEUX CAS NE FILTRENT RIEN, ET C'EST VOULU : aucune classe (fiche sans définition : don, pouvoir de race ou
## d'objet) n'a d'édition à comparer ; un autre système que le d20 n'a pas d'édition (voir
## GameConstants.EditionD20), donc son catalogue garde tout.
##
## La comparaison est celle de la DONNÉE : `def_classe.edition` parle, la 5e étant le défaut des deux côtés
## (voir FicheCapacite.edition, pris de DefinitionClasse.edition).
func _est_de_l_edition_de_la_classe(cap: FicheCapacite, def_classe: DefinitionClasse = null) -> bool:
	if cap == null:
		return false
	if def_classe == null:
		def_classe = get_definition_classe()
	if def_classe == null or def_classe.systeme != GameConstants.SystemeRegles.D20:
		return true
	return int(cap.edition) == int(def_classe.edition)


## Ce « sort » est-il VRAIMENT un sort, pour le système de cette classe ? C'est la porte de la SENTINELLE -1 de
## `niveau_slot`, ici une seule fois parce que DEUX portes la demandent : les candidats d'un choix de niveau
## (`_ajouter_candidat`) et la liste qu'une classe reçoit d'un bloc (`appliquer_sorts_de_liste`). Elle répond
## NON pour ce qui porte la catégorie « Sort » sans en être (voir FicheCapacite.n_est_pas_un_sort).
##
## ELLE NE PARLE QUE DU d20 : le d100 paie ses sorts en TP et n'a AUCUNE notion d'emplacement — lire son
## `niveau_slot` comme une sentinelle écarterait TOUS ses sorts. Un autre système que le d20 garde donc tout son
## catalogue, et aucune classe (fiche sans définition) ne filtre rien non plus.
func _est_vraiment_un_sort(cap: FicheCapacite, def_classe: DefinitionClasse = null) -> bool:
	if cap == null:
		return false
	if def_classe == null:
		def_classe = get_definition_classe()
	if def_classe == null or def_classe.systeme != GameConstants.SystemeRegles.D20:
		return true
	return not cap.n_est_pas_un_sort()


## Ce sort est-il de la LISTE DE LA CLASSE de ce personnage ? C'est la question que pose un parchemin
## (voir Parchemins) : « si le sort est dans la liste de la classe et que le personnage a le niveau requis,
## pas besoin de jet ». Public, et c'est le SEUL point de lecture : la règle reste _est_de_la_liste.
func sort_de_sa_liste(cap: FicheCapacite) -> bool:
	var def_classe := get_definition_classe()
	if cap == null or def_classe == null:
		return false
	if _est_de_la_liste(cap, def_classe):
		return true
	# Et la liste de sa SOUS-CLASSE compte aussi : un chevalier occultiste recopie un parchemin de SA liste, pas
	# seulement de celle du guerrier. `ALL` : voir _est_dans_la_liste.
	var def_sous_classe := get_definition_sous_classe()
	if def_sous_classe == null:
		return false
	return _est_dans_la_liste(
		cap, def_sous_classe.sorts_disponibles, GameConstants.Classes.ALL, def_classe, def_sous_classe.id
	)


## Fait entrer un SORT au grimoire — le pendant PUBLIC de apprendre_capacite, pour une capacité qu'on tient
## DÉJÀ (le sort qu'on vient de recopier) et non un identifiant du catalogue. Rend faux quand on la connaît
## déjà : on n'apprend pas deux fois la même chose.
func apprendre_sort(cap: FicheCapacite) -> bool:
	if cap == null or get_capacites_connues().has(cap):
		return false
	_ranger_capacite(cap)
	# Et ce sort s'inscrit comme appris par un PARCHEMIN : cette porte est celle de la RECOPIE, la classe n'y
	# est pour rien — le sort ne comptera donc pas dans ce qu'elle demande (voir sorts_de_parchemin et
	# get_nb_sorts_connus). Un sort venu de la classe passe par `apprendre_capacite`.
	if not sorts_de_parchemin.has(cap.id):
		sorts_de_parchemin.append(cap.id)
	return true


## Quand ce SORT redevient étudiable, en minutes totales de jeu : 0 quand aucune attente ne court (voir
## reessais_de_parchemin). La fiche ne lit JAMAIS l'horloge : c'est la règle qui lui passe l'heure.
func get_reessai_de_parchemin(sort: FicheCapacite) -> float:
	if sort == null:
		return 0.0
	return float(reessais_de_parchemin.get(sort.id, 0.0))


## On vient de rater ce sort : il s'oublie jusqu'à `minutes` + le délai. `minutes` vient de
## `TempsJeu.get_minutes_totales()`, lu par l'appelant (voir Parchemins).
func noter_echec_de_parchemin(sort: FicheCapacite, minutes: float) -> void:
	if sort == null:
		return
	reessais_de_parchemin[sort.id] = minutes + GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES * 60.0


## L'attente n'a plus lieu d'être — le sort est entré au grimoire : on l'efface, pour ne pas laisser derrière
## soi une trace qui ferait attendre sans raison.
func oublier_l_echec_de_parchemin(sort: FicheCapacite) -> void:
	if sort != null:
		reessais_de_parchemin.erase(sort.id)


## Range une capacité dans le conteneur que sa CATÉGORIE désigne : les dons chez les dons, les sorts au
## grimoire, le reste chez les capacités innées.
##
## « Compétence » n'est PAS une compétence ici : le catalogue du classeur range là ses pouvoirs GRATUITS, qui
## ne coûtent rien. Une vraie compétence n'est pas une capacité — elle se déclare dans
## DefinitionClasse.competences, un dictionnaire de bonus.
func _ranger_capacite(cap: FicheCapacite) -> void:
	if get_capacites_connues().has(cap):
		return
	match cap.categorie:
		"Don":
			dons.append(cap)
		"Sort":
			grimoire_sorts.append(cap)
		_:
			capacites_innées.append(cap)


## Les sorts que ce personnage connaît déjà — son GRIMOIRE, tours de magie compris.
##
## C'EST LE GRIMOIRE, ET RIEN D'AUTRE : ce qu'un objet octroie (`get_capacites_connues` les compte aussi) n'est
## pas un sort APPRIS, et ce qui porte la catégorie « Sort » sans en être un reste dehors (voir
## FicheCapacite.n_est_pas_un_sort).
## Ce qu'un PARCHEMIN a appris reste dehors aussi : sa classe demande un compte de ce qu'ELLE fait apprendre,
## une recopie est un extra (voir `sorts_de_parchemin` et `get_nb_sorts_a_choisir`).
func get_nb_sorts_connus() -> int:
	var total := 0
	for cap in grimoire_sorts:
		if cap == null or cap.n_est_pas_un_sort():
			continue
		# Ce qu'un parchemin a appris ne compte pas (voir `sorts_de_parchemin`) : il reste au grimoire et se
		# lance, mais il ne dispense pas le mage des sorts que sa classe lui demande.
		if sorts_de_parchemin.has(cap.id):
			continue
		total += 1
	return total


## Combien de sorts ce personnage doit encore CHOISIR à ce niveau — la DIFFÉRENCE, et non le nombre de sa
## classe.
##
## Sa classe (`DefinitionClasse.choix_sorts`) dit ce qu'il doit connaître AU TOTAL à ce niveau ; ce qui lui est
## proposé est ce total moins ce qu'il connaît, moins ce qui l'attend déjà :
##   • niveau 1, un mage qui n'a rien : 6 sorts à choisir ;
##   • niveau 2, ce même mage qui a choisi ses 6 : 8 − 6 = 2 à choisir ;
##   • un mage de ROSTER de niveau 1 qui n'en connaît que 3 : les 3 qui manquent (voir arriver_du_roster).
##
## Un CHOIX DÉJÀ OUVERT COMPTE AUSSI (voir _sorts_deja_en_attente) : deux montées sans choisir restent justes.
func get_nb_sorts_a_choisir(niveau: int) -> int:
	var def_classe := get_definition_classe()
	if def_classe == null:
		return 0
	# Le DÛ VIENT DE LA FICHE, plus de la classe seule : elle somme la classe ET sa sous-classe, et écarte
	# celles des deux qui connaissent toute leur liste (voir get_sorts_dus).
	return maxi(0, get_sorts_dus(niveau) - get_nb_sorts_connus() - _sorts_deja_en_attente())


## ==============================================================================
## LA SOUS-CLASSE : CE QU'ELLE AJOUTE À LA CLASSE
## ==============================================================================
## UNE SEULE RÈGLE : la classe, PUIS sa sous-classe, et là où les deux comptent, elles S'ADDITIONNENT. Les portes
## ci-dessous sont celles qui la font parler : les emplacements, les sorts à connaître, les pools de choix, et
## les capacités par palier.
##
## C'EST LE SEUL ENDROIT QUI SOMME : les portes de la CLASSE et celles de la SOUS-CLASSE gardent leur règle
## propre, et c'est la FICHE qui réunit les deux — une seule d'entre elles peut manquer (null).

## Les emplacements de sorts de ce personnage à ce niveau — LA SOMME de ceux de sa CLASSE et de ceux de sa
## SOUS-CLASSE.
##
## S'ILS S'AJOUTENT AU LIEU DE SE REMPLACER, C'EST TOUT L'INTÉRÊT : un GUERRIER n'a AUCUN emplacement (sa ligne
## vaut neuf zéros), et sa voie de chevalier occultiste lui en donne — la somme vaut alors ceux de la voie.
##
## C'est le POINT DE LECTURE UNIQUE des trois endroits qui posaient la ligne d'emplacements : la naissance
## (`appliquer_definition_classe`), la montée de niveau (`augmenter_niveau`, par écart) et le choix d'une voie
## (`appliquer_sous_classe`). Une quatrième porte lira cette fonction, jamais `DefinitionClasse.get_emplacements`.
func get_emplacements_du_niveau(niveau_demande: int) -> Array[int]:
	var total: Array[int] = []
	var def_classe := get_definition_classe()
	var def_sous_classe := get_definition_sous_classe()
	var de_la_classe: Array[int] = []
	var de_la_sous_classe: Array[int] = []
	if def_classe != null:
		de_la_classe = def_classe.get_emplacements(niveau_demande)
	if def_sous_classe != null:
		de_la_sous_classe = def_sous_classe.get_emplacements(niveau_demande)
	# `get_emplacements` rend TOUJOURS les neuf nombres ; la garde couvre le cas où une définition manquerait.
	for i in range(maxi(de_la_classe.size(), de_la_sous_classe.size())):
		var part_classe := int(de_la_classe[i]) if i < de_la_classe.size() else 0
		var part_sous_classe := int(de_la_sous_classe[i]) if i < de_la_sous_classe.size() else 0
		total.append(part_classe + part_sous_classe)
	return total


## Ce personnage a-t-il des emplacements de sorts, D'OÙ QU'ILS VIENNENT ? `DefinitionClasse.a_des_emplacements` ne
## suffit pas (elle ne connaît que la classe) : une voie qui en apporte fait de lui un lanceur.
func a_des_emplacements_de_sorts() -> bool:
	var def_classe := get_definition_classe()
	if def_classe != null and def_classe.a_des_emplacements():
		return true
	var def_sous_classe := get_definition_sous_classe()
	return def_sous_classe != null and def_sous_classe.a_des_emplacements()


## Ce personnage est-il un LANCEUR, voie comprise ? C'est la question de la FICHE :
## `DefinitionClasse.est_lanceur()` ne lit que la classe, et un GUERRIER dont la voie ouvre les emplacements (le
## chevalier occultiste) est bien un lanceur. La règle est la même qu'ailleurs : la CLASSE d'abord, puis ce que
## la VOIE apporte.
##
## ELLE EST AUSSI CE QU'UN AFFICHAGE DOIT LIRE, et JAMAIS `get_definition_classe().est_lanceur()` : une voie non
## plus n'apporte que des emplacements (`DefinitionSousClasse` n'a ni mana ni SP), donc la seule chose à ajouter
## à la classe est `a_des_emplacements_de_sorts()`.
func est_lanceur() -> bool:
	var def_classe := get_definition_classe()
	if def_classe != null and def_classe.est_lanceur():
		return true
	return a_des_emplacements_de_sorts()


## …et sa magie lui vient-elle ENTIÈREMENT DE SA VOIE ? C'est ce que doit dire le RÉSUMÉ de sa classe (voir
## `DefinitionClasse.get_resume`, dont c'est l'argument `par_sa_voie`).
func est_lanceur_par_sa_voie() -> bool:
	var def_classe := get_definition_classe()
	if def_classe != null and def_classe.est_lanceur():
		return false
	return a_des_emplacements_de_sorts()


## Le total de sorts que ce personnage doit connaître à ce niveau — la CLASSE plus sa SOUS-CLASSE.
##
## Elles s'additionnent parce que le grimoire est UN SEUL livre (voir `grimoire_sorts`) : le compte « ce qu'il
## connaît déjà » est commun aux deux, ce qui fait marcher `get_nb_sorts_a_choisir`.
func get_sorts_dus(niveau_demande: int) -> int:
	var total := 0
	for source: Variant in [get_definition_classe(), get_definition_sous_classe()]:
		if source == null:
			continue
		# Celle qui CONNAÎT TOUTE SA LISTE n'entre pas dans ce compte : elle vient de recevoir tous ses sorts
		# d'un bloc (voir appliquer_sorts_de_liste), et lui ouvrir un choix la ferait apprendre deux fois.
		if source.connait_toute_sa_liste:
			continue
		total += source.get_sorts_dus(niveau_demande)
	return maxi(0, total)


## Le NOMBRE DE DONS QUE CE PERSONNAGE CHOISIT à ce niveau : la classe plus la sous-classe (les paliers de dons
## s'additionnent, un don ne se reprend pas — voir DefinitionClasse.choix_dons).
func get_nb_choix_dons(niveau_demande: int) -> int:
	var total := 0
	var def_classe := get_definition_classe()
	if def_classe != null:
		total += def_classe.get_nb_choix_dons(niveau_demande)
	var def_sous_classe := get_definition_sous_classe()
	if def_sous_classe != null:
		total += def_sous_classe.get_nb_choix_dons(niveau_demande)
	return maxi(0, total)


## Le POOL des choix de sorts : les listes de la CLASSE et de la SOUS-CLASSE réunies (une seule fois chacune).
##
## Si les deux sont vides, le pool est vide — ce qui veut dire « tout le grimoire du système » (la règle d'un
## pool, voir `_ouvrir_un_choix`). Dès qu'UNE des deux déclare une liste, la réunion parle et l'autre, muette,
## n'élargit rien : sinon un guerrier verrait sa voie occultiste lui proposer tout le catalogue du jeu.
func get_pool_de_sorts() -> Array[String]:
	var pool: Array[String] = []
	for source: Variant in [get_definition_classe(), get_definition_sous_classe()]:
		if source == null:
			continue
		for identifiant in source.sorts_disponibles:
			if not pool.has(identifiant):
				pool.append(identifiant)
	return pool


## Les dons proposés : les mêmes règles que `get_pool_de_sorts`, sur les dons (voir DefinitionClasse.dons_disponibles).
func get_pool_de_dons() -> Array[String]:
	var pool: Array[String] = []
	for source: Variant in [get_definition_classe(), get_definition_sous_classe()]:
		if source == null:
			continue
		for identifiant in source.dons_disponibles:
			if not pool.has(identifiant):
				pool.append(identifiant)
	return pool


## Le choix de sa VOIE s'ouvre-t-il maintenant ? Un personnage n'a qu'UNE sous-classe dans sa vie : la porte se
## tait dès qu'il en a une, et ne redemande pas ce qui attend déjà une réponse (voir
## `_sorts_deja_en_attente`).
##
## C'EST LA SOUS-CLASSE QUI DIT SON NIVEAU (`DefinitionSousClasse.niveau`) : à 1 elle s'ouvre à la naissance, à 3
## à la troisième montée. Le choix porte sur les voies que la CLASSE liste et que la SOUS-CLASSE acceptent
## (`get_sous_classes_de_classe`, qui dit aussi les incohérences).
func _ouvrir_le_choix_de_sous_classe(def_classe: DefinitionClasse, niveau: int, logs: Array[String]) -> void:
	if def_classe == null or a_une_sous_classe():
		return
	for choix in choix_en_attente:
		if choix is Dictionary and str(choix.get("type", "")) == "sous_classe":
			return
	var candidats: Array[String] = []
	for def_sous_classe in DefinitionsPersonnage.get_sous_classes_de_classe(def_classe.id, def_classe.systeme):
		if not def_sous_classe.proposable or not def_sous_classe.est_accessible_au(niveau):
			continue
		candidats.append(def_sous_classe.id)
	if candidats.is_empty():
		return
	_ouvrir_un_choix("sous_classe", 1, candidats, niveau, logs)


## Les voies que ce choix propose — les fiches résolues depuis les identifiants FIGÉS dans le choix, comme pour
## un don : une sous-classe retouchée en cours de partie ne doit pas changer une liste déjà ouverte.
func get_candidats_sous_classes(index: int) -> Array[DefinitionSousClasse]:
	var liste: Array[DefinitionSousClasse] = []
	if index < 0 or index >= choix_en_attente.size():
		return liste
	var choix: Dictionary = choix_en_attente[index]
	if str(choix.get("type", "")) != "sous_classe":
		return liste
	for identifiant in choix.get("candidats", []):
		var def_sous_classe := DefinitionsPersonnage.get_sous_classe(str(identifiant))
		if def_sous_classe != null:
			liste.append(def_sous_classe)
	return liste


## Le geste du joueur qui choisit sa voie : on l'écrit sur la fiche (donnée SAUVEGARDÉE), on retire le choix, et
## on lui donne tout de suite ce que la voie apporte pour son niveau actuel — elle peut se choisir longtemps
## après s'être ouverte (voir `appliquer_sous_classe`).
##
## REFUSÉ quand ce n'est pas un choix de voie, ou quand l'identifiant n'est pas un de ses candidats.
func choisir_sous_classe(index: int, id_sous_classe: String) -> bool:
	if index < 0 or index >= choix_en_attente.size():
		return false
	var choix: Dictionary = choix_en_attente[index]
	if str(choix.get("type", "")) != "sous_classe":
		return false
	var pool: Array = choix.get("candidats", [])
	if not pool.has(id_sous_classe):
		return false
	sous_classe = id_sous_classe
	choix_en_attente.remove_at(index)
	appliquer_sous_classe()
	return true


## Applique la voie choisie — ce que le joueur reçoit à l'instant où il la tranche. TROIS CHOSES, dans cet
## ordre :
##   1. SES CAPACITÉS, des niveaux traversés JUSQU'AU SIEN (elle peut s'ouvrir au niveau 3 et se choisir au 6 :
##      les capacités des trois paliers arrivent ensemble) ;
##   2. SES EMPLACEMENTS, par écart — c'est ce qui ouvre la magie à une classe qui n'en avait aucune ;
##   3. SA LISTE DE SORTS, une fois les emplacements là (« dont ils ont les slots » : `appliquer_sorts_de_liste`
##      écarte ce qu'on ne peut pas encore lancer, donc l'ordre compte), puis ce qu'elle EXIGE EN PLUS.
##
## ELLE EST REPLAYABLE SANS DOUBLER : `apprendre_capacite` et `_ranger_capacite` ne rangent jamais deux fois la
## même capacité, et les emplacements se posent par ÉCART (voir `_ajuster_emplacements`).
func appliquer_sous_classe() -> Array[String]:
	var logs: Array[String] = []
	var def_sous_classe := get_definition_sous_classe()
	if def_sous_classe == null:
		return logs
	logs.append(Traduction.texte("ENTITE_SOUS_CLASSE_TEXT_VOIE") % def_sous_classe.nom)
	for id_cap in def_sous_classe.get_ids_capacites_entre(1, level):
		var apprise := apprendre_capacite(id_cap)
		if apprise == null:
			logs.append(Traduction.texte("ENTITE_SOUS_CLASSE_TEXT_CAPACITE_VOIE") % id_cap)
		else:
			logs.append(Traduction.texte("ENTITE_SOUS_CLASSE_TEXT_SINON") % apprise.nom)
	initialiser_usages_journaliers()

	var avant := spell_slots_max.duplicate()
	var apres := get_emplacements_du_niveau(level)
	_ajuster_emplacements(avant, apres)
	# Les emplacements bonus de la caractéristique : une voie qui écrit la caractéristique d'incantation d'une
	# classe qui n'en avait aucune ouvre, du même geste, les emplacements bonus de la règle de la 3e — et ils
	# arrivent PLEINS, comme ceux de la table (voir get_bonus_d_emplacements).
	_rattraper_les_emplacements_bonus(avant, apres)
	for appris in appliquer_sorts_de_liste():
		logs.append(Traduction.texte("ENTITE_DEFINITION_CLASSE_TEXT_SORT_CONNU") % appris.nom)

	# Ce qu'elle EXIGE EN PLUS attend une réponse (dons et sorts), comme à une montée. Les deux passent par les
	# portes de la FICHE (qui somment la classe et la voie) : un don déjà demandé au même niveau par la classe
	# ne sera pas demandé deux fois (voir `_ouvrir_un_choix`).
	_ouvrir_un_choix("don", def_sous_classe.get_nb_choix_dons(level), get_pool_de_dons(), level, logs)
	_ouvrir_un_choix("sort", get_nb_sorts_a_choisir(level), get_pool_de_sorts(), level, logs)
	return logs


## ==============================================================================
## CHOIX EN ATTENTE (dons, sorts, points, et la voie)
## ==============================================================================

## Le nombre de sorts qu'un choix DÉJÀ ouvert attend encore (les entrées de type « sort » de
## `choix_en_attente`). Un personnage qui n'a pas encore tranché ne se voit pas proposer les mêmes.
func _sorts_deja_en_attente() -> int:
	var total := 0
	for choix in choix_en_attente:
		if choix is Dictionary and str(choix.get("type", "")) == "sort":
			total += int(choix.get("nombre", 0))
	return total


## Ouvre les choix d'un niveau, s'il y en a : « tu dois choisir 1 don », « tu as 2 points à
## répartir ». Trois genres, un seul mécanisme — voir choisir_capacite et choisir_caracteristique.
func _ouvrir_les_choix(def_classe: DefinitionClasse, niveau: int, logs: Array[String]) -> void:
	# LES DONS ET LES SORTS VIENNENT DE LA FICHE, plus de la classe seule : ce sont ses portes qui somment la
	# CLASSE et sa SOUS-CLASSE (get_nb_choix_dons, get_sorts_dus) et qui réunissent leurs listes
	# (get_pool_de_dons, get_pool_de_sorts).
	_ouvrir_un_choix("don", get_nb_choix_dons(niveau), get_pool_de_dons(), niveau, logs)
	# UNE CLASSE QUI CONNAÎT TOUTE SA LISTE N'APPREND RIEN PAR CHOIX (voir
	# DefinitionClasse.connait_toute_sa_liste) : ses sorts sont déjà arrivés juste avant (voir
	# appliquer_sorts_de_liste). Ce qui lui est proposé est la DIFFÉRENCE entre ce qu'elle doit connaître au
	# TOTAL et ce qu'elle connaît déjà (voir get_nb_sorts_a_choisir). La garde du « connaît toute sa liste » est
	# dans la somme du dû (get_sorts_dus), sinon elle empêcherait une voie apprenant par choix de demander ses sorts.
	_ouvrir_un_choix("sort", get_nb_sorts_a_choisir(niveau), get_pool_de_sorts(), niveau, logs)
	# Puis la VOIE, au niveau qu'ELLE déclare (voir _ouvrir_le_choix_de_sous_classe) : une fois dans la vie du
	# personnage, et seulement si sa classe en ouvre et qu'il n'en a pas déjà une.
	_ouvrir_le_choix_de_sous_classe(def_classe, niveau, logs)
	# Les POINTS À RÉPARTIR de la croissance (voir CroissanceParPoints) : un choix, comme les autres. La liste
	# des caractéristiques est FIGÉE ici, comme celle des dons : c'est le SYSTÈME DE LA CLASSE qui dit
	# lesquelles il a.
	_ouvrir_un_choix(
		"caracteristique",
		def_classe.get_points_de_caracteristiques(niveau),
		GameConstants.get_stats_du_systeme(def_classe.systeme),
		niveau,
		logs,
	)


## Ouvre un choix, ou le complète. LA RÉUNION PLUTÔT QUE L'EMPILEMENT : depuis qu'une SOUS-CLASSE peut demander
## les mêmes choses qu'une classe, deux entrées « un don au niveau 3 » peuvent naître du même niveau — une
## entrée du même type ET du même niveau reçoit donc le compte en plus, et sa liste s'élargit. Les sorts, eux,
## étaient déjà dédoublonnés (voir _sorts_deja_en_attente, qui retranche ce qui attend du dû).
##
## UNE LISTE VIDE VEUT DIRE « TOUT LE CATALOGUE » (la règle d'un pool) : quand l'une des deux est vide, la
## réunion reste VIDE, sinon la source muette restreindrait ce que l'autre ouvrait.
func _ouvrir_un_choix(type: String, nombre: int, pool: Array[String], niveau: int, logs: Array[String]) -> void:
	if nombre <= 0:
		return
	for choix in choix_en_attente:
		if not (choix is Dictionary):
			continue
		if str(choix.get("type", "")) != type or int(choix.get("niveau", 0)) != niveau:
			continue
		choix["nombre"] = int(choix.get("nombre", 0)) + nombre
		var anciens: Array = choix.get("candidats", [])
		if anciens.is_empty() or pool.is_empty():
			anciens.clear()
		else:
			for identifiant in pool:
				if not anciens.has(identifiant):
					anciens.append(identifiant)
		_logger_le_choix(type, nombre, logs, true)
		return
	choix_en_attente.append({
		"type": type,
		"nombre": nombre,
		"niveau": niveau,
		"candidats": pool.duplicate(),
	})
	_logger_le_choix(type, nombre, logs, false)


## La phrase du journal qui annonce un choix — UNE seule, pour les deux gestes (celui qui ouvre et celui qui complète),
## afin que l'écran ne puisse pas dire deux choses différentes de la même chose.
func _logger_le_choix(type: String, nombre: int, logs: Array[String], en_plus: bool) -> void:
	var morceau := Traduction.texte("ENTITE_LOGGER_LE_CHOIX_TEXT") if en_plus else ""
	if type == "caracteristique":
		logs.append(Traduction.texte("ENTITE_LOGGER_LE_CHOIX_TEXT_REPARTIR_POINT") % [
			nombre,
			Traduction.texte("COMMON_PLURIEL_TEXT") if nombre > 1 else "",
			" " + morceau if en_plus else "",
		])
	elif type == "sous_classe":
		# Une voie ne se compte pas comme une capacité : le journal dit ce que le joueur doit trancher.
		logs.append(Traduction.texte("ENTITE_LOGGER_LE_CHOIX_TEXT_CHOISIR_TA"))
	else:
		var mot_type := (
			Traduction.texte("COMMON_DON_MINUSCULE_TEXT")
			if type == "don"
			else Traduction.texte("COMMON_SORT_MINUSCULE_TEXT")
		)
		logs.append(Traduction.texte("ENTITE_LOGGER_LE_CHOIX_TEXT_SINON") % [
			nombre, mot_type,
			Traduction.texte("COMMON_PLURIEL_TEXT") if nombre > 1 else "",
			" " + morceau if en_plus else "",
		])


## Le joueur a-t-il des choix à faire avant de continuer ?
func a_des_choix_en_attente() -> bool:
	return not choix_en_attente.is_empty()


## Les candidats d'un choix, FILTRÉS : ce que le personnage possède déjà sort de la liste, comme ce qui demande
## un niveau plus haut. Le pool est celui de la classe, ou tout le catalogue de la catégorie quand elle n'en
## déclare aucun — dans le système de la classe, et lui seul.
func get_candidats_choix(index: int) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	if index < 0 or index >= choix_en_attente.size():
		return liste
	var choix: Dictionary = choix_en_attente[index]
	var type: String = str(choix.get("type", ""))
	# Un choix de POINTS ne puise dans aucun catalogue : il se lit avec get_stats_choisissables.
	if type == "caracteristique":
		return liste
	var categorie := "Don" if type == "don" else "Sort"
	var def_classe := get_definition_classe()
	var possedes := get_capacites_connues()
	var pool: Array = choix.get("candidats", [])
	if pool.is_empty():
		var systeme_classe := int(def_classe.systeme) if def_classe != null else -1
		for cap in CatalogueCapacites.get_par_categorie(categorie, systeme_classe):
			_ajouter_candidat(liste, cap, possedes)
		return liste
	for id_cap in pool:
		_ajouter_candidat(liste, CatalogueCapacites.get_capacite(str(id_cap)), possedes)
	return liste


func _ajouter_candidat(liste: Array[FicheCapacite], cap: FicheCapacite, possedes: Array[FicheCapacite]) -> void:
	if cap == null or liste.has(cap) or possedes.has(cap):
		return
	if cap.niveau_requis > level:
		return
	# QUATRE RÈGLES DE PLUS, ET ELLES NE VALENT QUE POUR UN SORT : un don ou une aptitude se proposent
	# exactement comme avant.
	if cap.categorie == "Sort":
		var def_classe := get_definition_classe()
		# (1) Ce qui n'est pas un SORT ne se propose pas comme un sort : la SENTINELLE -1 de `niveau_slot`
		# (le défaut du champ) range là l'effet d'une potion, une fiole d'acide, la riposte d'une arme — ils
		# portent la catégorie « Sort » parce qu'ils se lancent comme des sorts. La règle est sur la fiche
		# (voir FicheCapacite.n_est_pas_un_sort), et `_est_vraiment_un_sort` dit si elle parle (le d100 n'a
		# pas d'emplacements).
		if not _est_vraiment_un_sort(cap, def_classe):
			return
		# (2) L'ÉDITION DE LA CLASSE, ET RIEN D'AUTRE : un mage réglé en 3e ne se voit proposer que des sorts
		# de 3e (voir _est_de_l_edition_de_la_classe et ses exceptions, dont le d100 qui garde tout).
		if not _est_de_l_edition_de_la_classe(cap, def_classe):
			return
		# (2bis) Un sort d'une autre CLASSE ne se propose pas à celle-ci : le pool d'un choix vaut « tout le
		# catalogue » dès que la classe ne déclare aucune liste (le cas du mage), et rien ne demandait à qui le
		# sort APPARTIENT, alors que le catalogue le dit (le champ `classe`/`classes` de chaque .tres).
		# La règle est celle de la liste d'une classe (`_est_de_la_liste`) : le sort s'inscrit lui-même chez
		# ses classes, et la classe peut en plus inscrire les siens (`DefinitionClasse.sorts_disponibles`) ou en
		# emprunter une (`DefinitionSousClasse.classe_de_sorts`).
		# Elle ne parle que du d20 : les sorts de l'autre jeu n'ont pas de classe à eux (leurs « pouvoirs » sont
		# tagués « aucune classe »), et leur catalogue doit rester entier.
		if (
			def_classe != null
			and def_classe.systeme == GameConstants.SystemeRegles.D20
			and not _est_un_sort_de_ce_personnage(cap)
		):
			return
		# (3) Un sort qui ne fait rien ne se propose pas (voir FicheCapacite.a_des_effets_reels) : les
		# coquilles de l'import se gardent au catalogue, jamais dans un choix.
		if not cap.a_des_effets_reels():
			return
		# (4) Le même filtre que la liste du clerc (voir appliquer_sorts_de_liste) : un sort n'entre qu'avec les
		# EMPLACEMENTS de son niveau (`niveau_requis` ne dit rien d'un sort). La garde `a_des_emplacements` est
		# essentielle : une classe qui n'a PAS d'emplacements (tout le d100) garde tout son catalogue.
		if (
			a_des_emplacements_de_sorts()
			and cap.niveau_slot > 0
			and get_slots_max(cap.niveau_slot) <= 0
		):
			return
	liste.append(cap)


## Tranche un choix : la capacité rejoint le personnage, et le choix se referme quand son compte
## tombe à zéro. Renvoie la capacité retenue, ou null si l'identifiant n'est pas un candidat — le
## choix n'est alors PAS consommé.
func choisir_capacite(index: int, identifiant: String) -> FicheCapacite:
	for cap in get_candidats_choix(index):
		if cap.get_identifiant() == identifiant or cap.id == identifiant:
			_ranger_capacite(cap)
			var choix: Dictionary = choix_en_attente[index]
			choix["nombre"] = int(choix.get("nombre", 1)) - 1
			if int(choix["nombre"]) <= 0:
				choix_en_attente.remove_at(index)
			return cap
	return null


## Les CARACTÉRISTIQUES qu'un choix de POINTS propose, dans l'ordre où elles s'affichent — la liste
## que la MONTÉE a figée (celle du système de la classe), jamais une liste relue à l'écran.
##
## Un choix d'un autre genre n'en propose AUCUNE : c'est ainsi que l'écran sait quel genre de choix
## il a sous les yeux, et que choisir_caracteristique refuse tout ce qui ne vient pas de là.
func get_stats_choisissables(index: int) -> Array[String]:
	var liste: Array[String] = []
	if index < 0 or index >= choix_en_attente.size():
		return liste
	var choix: Dictionary = choix_en_attente[index]
	if str(choix.get("type", "")) != "caracteristique":
		return liste
	var pool: Array = choix.get("candidats", [])
	if pool.is_empty():
		# Une fiche dont le choix ne dit rien garde la règle du moteur : les six de son système.
		var def_classe := get_definition_classe()
		var systeme_de_la_classe := GameConstants.SystemeRegles.D20 if def_classe == null else def_classe.systeme
		liste.assign(GameConstants.get_stats_du_systeme(systeme_de_la_classe))
		return liste
	for cle in pool:
		var nom_stat := str(cle)
		if nom_stat in GameConstants.CARACTERISTIQUES:
			liste.append(nom_stat)
	return liste


## PLACE un point d'un choix de caractéristiques : +1 à la BASE de la fiche, par le même chemin que
## les gains de croissance — une montée n'écrase JAMAIS ce qu'un objet ou un don a donné.
##
## Renvoie faux, sans rien consommer, si ce choix n'est pas un choix de points ou si la
## caractéristique n'est pas une des siennes : un clic à côté ne doit pas coûter un point.
func choisir_caracteristique(index: int, nom_stat: String) -> bool:
	if not get_stats_choisissables(index).has(nom_stat):
		return false
	_ajouter_stat_base(nom_stat, 1)
	var choix: Dictionary = choix_en_attente[index]
	choix["nombre"] = int(choix.get("nombre", 1)) - 1
	if int(choix["nombre"]) <= 0:
		choix_en_attente.remove_at(index)
	return true


## Les nouveaux emplacements de sorts arrivent pleins ; ceux déjà dépensés le restent.
func _ajuster_emplacements(avant: Array[int], apres: Array[int]) -> void:
	spell_slots_max = apres.duplicate()
	while spell_slots_actuels.size() < spell_slots_max.size():
		spell_slots_actuels.append(0)
	for i in range(spell_slots_max.size()):
		var gagnes: int = spell_slots_max[i] - (avant[i] if i < avant.size() else 0)
		spell_slots_actuels[i] = maxi(0, spell_slots_actuels[i] + maxi(0, gagnes))


## « Gue N1 » : la CLASSE ET LE NIVEAU en abrégé, pour les tableaux d'écran (voir
## GameConstants.get_abrege_classe, et DefinitionClasse.get_abrege pour celle que la classe écrit). Une fiche
## sans définition — un monstre — n'est pas muette pour autant : l'abréviation vient du code, sur son
## identifiant de classe.
func get_classe_et_niveau() -> String:
	var def_classe := get_definition_classe()
	var abrege := DefinitionsPersonnage.abrege_de_classe(classe)
	if def_classe != null:
		abrege = def_classe.get_abrege()
	return Traduction.texte("ENTITE_CLASSE_ET_NIVEAU_ABREGE_TEXT") % [abrege, level]


## Résumé lisible de la progression, pour une future interface
func get_progression_texte() -> String:
	var def_classe := get_definition_classe()
	if def_classe == null:
		return Traduction.texte("ENTITE_PROGRESSION_TEXTE_TEXT") % [nom, level]

	var morceaux := PackedStringArray()
	morceaux.append(Traduction.texte("ENTITE_PROGRESSION_TEXTE_TEXT_2") % [def_classe.nom, level])
	if plafond_atteint():
		morceaux.append(Traduction.texte("ENTITE_PROGRESSION_TEXTE_TEXT_NIVEAU_MAXIMUM"))
	else:
		morceaux.append(Traduction.texte("ENTITE_PROGRESSION_TEXTE_XP_COMPTE") % [
			xp_actuelle, xp_requis_prochain_niveau()
		])
		# Le coût d'entraînement ne s'affiche que là où il compte : au centre d'entraînement, et
		# seulement si la classe en déclare un (sans table, la montée y est gratuite).
		if DefinitionsPersonnage.get_mode_montee() == GameConstants.ModeMontee.ENTRAINEMENT \
				and cout_entrainement() > 0:
			morceaux.append(Traduction.texte("ENTITE_PROGRESSION_TEXTE_TEXT_ENTRAINEMENT_PO") % cout_entrainement())
	morceaux.append(Traduction.texte("ENTITE_PROGRESSION_TEXTE_PV_COMPTE") % [
		pv_actuels, get_pv_max_totale()
	])
	if get_mp_max_totale() > 0:
		morceaux.append("%s %d/%d" % [
			GameConstants.get_nom_reserve_magie(), mp_actuels, get_mp_max_totale(),
		])
	if get_sp_max_totale() > 0:
		morceaux.append("%s %d/%d" % [
			GameConstants.get_nom_reserve_sp(), sp_actuels, get_sp_max_totale(),
		])

	var emplacements := PackedStringArray()
	for i in range(DefinitionClasse.NIVEAUX_SORTS):
		if get_slots_max(i + 1) > 0:
			emplacements.append(Traduction.texte("ENTITE_PROGRESSION_TEXTE_EMPLACEMENT") % [
				i + 1, get_slots_libres(i + 1), get_slots_max(i + 1)
			])
	if not emplacements.is_empty():
		morceaux.append(Traduction.texte("ENTITE_PROGRESSION_TEXTE_TEXT_EMPTY") + ", ".join(emplacements))

	return " · ".join(morceaux)
