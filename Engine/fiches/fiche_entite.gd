@tool # Permet au script de s'exécuter dans l'éditeur quand tu modifies l'inspecteur
class_name FicheEntite
extends Resource


## ⭐⭐⭐⭐⭐ LE MENU DE LA PALETTE, CALCULÉ DEPUIS LE CATALOGUE (25 déc. 2026).
##
## ⚠️ LA FICHE ÉTAIT DÉJÀ `@tool` (elle s'exécute dans l'éditeur), donc rien d'autre à faire : l'inspecteur CONSTRUIT son
## instance et appelle cette fonction avant d'afficher la propriété. Les noms des vingt variantes étaient recopiés dans
## le `@export_enum` de `palette` ; ils vivent maintenant dans `GameConstants.NOMS_DES_PALETTES`, à côté des couleurs, et
## `Tests/test_palettes.gd` vérifie que le menu proposé est bien cette liste-là (voir `MenusDeLInspecteur`).
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"palette":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.NOMS_DES_PALETTES)
		# ⚠️⚠️ LES TROIS CHAMPS D'ÉTAT PARLENT LE VOCABULAIRE DES ÉTATS, PAS CELUI DES TYPES (25 déc. 2026) : des
		# identifiants de `Statuts` (« poison », « sleep »), jamais un type de dégâts. ⭐ La fiche D'UNE CRÉATURE est
		# celle qu'on règle le plus souvent dans l'inspecteur : immunités, états du début, et l'état qu'elle inflige.
		"statuts_immunises":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		"statuts_au_depart":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		"statut_inflige":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		# ⭐⭐⭐ LA CROISSANCE DU DD DE CETTE CRÉATURE EST UNE FORMULE, DONC LE MENU PROPOSE LES RÈGLES CONNUES
		# (5 janv. 2027) : le catalogue propose, le champ reste OUVERT — une règle qu'il ne connaît pas s'écrit
		# quand même (voir MenusDeLInspecteur). C'est le champ qu'on règle sur une fiche de monstre.
		"scaling_dd":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CROISSANCES_DE_DD)
		# ⭐⭐⭐⭐⭐ LES DICTIONNAIRES QUI PARLENT DES POUVOIRS DE CETTE FICHE (25 déc. 2026 — demande de l'auteur) : leur
		# menu découle de SES CAPACITÉS CONNUES (innées, grimoire, objets portés, talents, dons, compétences — voir
		# `get_capacites_connues`), et non des 219 du catalogue. ⭐ Il se recalcule donc quand on lui ajoute un pouvoir :
		# une créature réglée d'abord, ses usages ensuite — dans l'ordre où on écrit vraiment une fiche.
		# ⚠️ Une fiche sans capacité ne produit AUCUN menu (`completer_le_menu` ne touche à rien quand la liste est vide) :
		# le champ reste libre plutôt que de proposer une liste inventée.
		"usages_max_capacites", "cout_capacites", "attaque_de_base_capacites", "reessais_de_parchemin":
			MenusDeLInspecteur.completer_le_menu(
				propriete, MenusDeLInspecteur.identifiants_des_capacites(get_capacites_connues())
			)
		# ⚠️ LES COMPÉTENCES, ELLES, VIENNENT DU CATALOGUE : une fiche règle parfois une compétence qu'elle n'a pas encore
		# choisie (le degré d'un personnage créé à la main), et la liste de ses propres compétences serait alors vide.
		"degres_competences", "rangs_competences", "bonus_competences_kits", "maitrises_des_kits":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_ids_des_competences())
		# LES TROIS JETS DE SAUVEGARDE : le vocabulaire vit dans `GameConstants.SAUVEGARDES` (« viguer » ne maîtrisait rien).
		"sauvegardes_maitrisees":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.SAUVEGARDES)
		# ⭐ LA CARACTÉRISTIQUE QUI PORTE CHAQUE SAUVEGARDE MAÎTRISÉE (5 janv. 2027) : les six du d20, prises au
		# catalogue — une faute de frappe y serait silencieuse, exactement comme pour les sauvegardes.
		"caracteristiques_maitrisees":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.STATS_SYSTEME_D20)
		# ⚠️⚠️ LES RÉSISTANCES PARLENT LE VOCABULAIRE DES TYPES DE DÉGÂTS, ET LEURS CLÉS SONT DES CHIFFRES dans les fiches
		# (« 3 » est Feu) : un chiffre faux donnait une résistance au mauvais élément, en silence. Le menu les nomme.
		"resistances", "reduction":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_noms_des_types_de_degats())
		# ⭐⭐⭐⭐⭐ L'ÉQUIPEMENT NOMME SES EMPLACEMENTS (25 déc. 2026) : ses clés s'écrivent en CHIFFRES dans les fiches
		# (« 5 » pose la pièce sur la TÊTE), et un chiffre faux habillait le mauvais membre en silence. Le menu propose
		# les slots nommés AVEC LEUR RANG, lu sur la clé de `NOMS_SLOTS` — pas sur la place du mot dans sa table.
		"equipement":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_noms_des_slots())
		# ⭐⭐⭐⭐⭐ L'ÉDITION SE CHOISIT AVEC SES MOTS, Y COMPRIS « CELLE DE MA CLASSE » (5 janv. 2027) : le champ
		# est un ENTIER dont -1 veut dire « je n'écris rien » (voir EDITION_SELON_LA_CLASSE), donc un menu
		# automatique afficherait « -1 » sans rien expliquer. ⚠️ LE MENU PORTE SES VALEURS EN CLAIR (mot:nombre) :
		# l'inspecteur écrit alors -1, 0, 1 ou 2 — jamais la PLACE du mot dans la liste, qui se serait décalée
		# au premier ajout. Les trois libellés viennent du catalogue (`get_nom_edition`).
		"edition":
			propriete.hint = PROPERTY_HINT_ENUM
			var editions := PackedStringArray(["selon la classe:%d" % EDITION_SELON_LA_CLASSE])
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
## ⭐⭐⭐ LE NOM QU'ON LUI DONNE FAUTE DE LE CONNAÎTRE (demande de l'auteur, 8 déc. 2026) : « une variable
## nom_inconnu qu'on affiche à la place du vrai nom de la créature quand elle n'est pas encore au seuil 1
## minimum ». Tant que la connaissance n'a pas ouvert l'IDENTITÉ (voir DescriptionAdversaire), c'est LUI
## qui s'affiche — et ça vaut mieux qu'un « ??? » : une silhouette se décrit (« Forme voûtée, à quatre
## pattes ») même quand on ignore à quoi on a affaire.
##
## ⭐ C'est le pendant de `FicheItem.nom_non_identifie` : là où l'objet cache son nom, la créature cache le
## sien. ⚠️ Vide, on retombe sur « ??? » — la règle du zéro, comme partout (0/AUCUNE = je ne dis rien).
@export var nom_inconnu: String = ""
## ⭐⭐ CE QUE LA CRÉATURE EST, EN QUELQUES MOTS (demande de l'auteur, 10 déc. 2026 : « par précaution
## ajoute également un champ Description comme les items ») : le texte d'ambiance de la créature, celui
## qu'on lit dans sa fiche. ⚠️ PAS ses statistiques : elles ont leurs quatre sections, avec leurs seuils
## (voir DescriptionAdversaire).
## ⚠️ ELLE NE SE MONTRE QU'UNE FOIS L'IDENTITÉ OUVERTE (rang ≥ 1) : une description d'espèce en dit plus
## long que n'importe quel nom.
@export_multiline var description: String = ""

## ⭐⭐⭐ D'OÙ VIENT CETTE CRÉATURE — le chemin de son MODÈLE dans le catalogue, et c'est LUI qui l'identifie
## pour la mémoire de la partie (voir Identification.get_cle).
##
## ⚠️⚠️ MESURÉ (10 déc. 2026) : `Resource.duplicate()` NE COPIE PAS `resource_path`. Les instances d'un
## groupe arrivaient donc SANS chemin, et `Identification` retombait sur leur NOM — « Skeleton A »,
## « Skeleton B » : l'espèce se mémorisait PAR INDIVIDU, deux jets pour deux squelettes, et le savoir du
## premier n'apprenait rien au second (défaut signalé par l'auteur, son journal montrait les deux lignes).
##
## C'est `GroupeEnnemis` qui remplit ce champ, à l'instant où une créature entre en scène ; un modèle du
## catalogue le laisse vide, et une créature montée en code (un test, une invocation) n'a que son nom.
@export var modele_source: String = ""
## L'icône de la créature : la voie des fiches écrites À LA MAIN (le portrait choisi en jeu, lui, voyage par son chemin — voir le commentaire juste en dessous).
@export var icon: Texture2D
## ⭐⭐ LE CHEMIN DU PORTRAIT CHOISI EN JEU (demande de l'auteur, 7 déc. 2026). C'est LUI qui traverse la
## sauvegarde, et non la texture : une image déposée dans `user://portraits` n'est pas importée par
## Godot, donc `load()` échoue sur elle (mesuré), et une texture fabriquée à la main ne se sauvegarde
## pas dans un `.tres`. Un chemin, lui, est une simple chaîne — il ne perd rien.
## ⚠️ `icon` reste la voie des fiches ÉCRITES À LA MAIN (le monstre d'un import, une fiche du projet) :
## `get_portrait()` essaie d'abord le chemin, puis l'icône.
@export var chemin_du_portrait: String = ""
## ⭐⭐⭐ LE SPRITE DE L'ÉCRAN CLASSIQUE : la créature de PROFIL, celle que le combat classique pose.
##
## ⚠️⚠️ POUR UN PERSONNAGE, IL MONTRE LE DOS (c'est ainsi que le dessinateur l'a fait, et le combat classique s'en
## accommode depuis toujours) — ce qui le rend INUTILISABLE sur la grille du plateau. Voir `get_sprite_tactique()`,
## qui saute ce champ pour tout ce qui n'est pas un monstre (`est_un_monstre`).
@export var sprite: Texture2D
## ⭐⭐⭐ LE SPRITE PROPRE AU COMBAT TACTIQUE (17 déc. 2026, standardisation demandée par l'auteur : « un
## champ sprite (utilisé en combat classique), un champ sprite_tactique (utilisé en combat tactique) »).
##
## ⭐ LA CHAÎNE DE REPLI DU COMBAT, tenue par `get_sprite_tactique()` et par elle seule :
##   1. `sprite_tactique` — la vue de dessus, quand la créature en a une ;
##   2. `sprite` — ⚠️⚠️ **UNIQUEMENT POUR UN MONSTRE** (voir `est_un_monstre`) : le monstre du classeur regarde
##      vers l'avant, donc sa vue de profil fait une vue de dessus acceptable ;
##   3. `get_portrait()` — le portrait, en dernier recours (un héros n'a souvent que lui).
## Aucun des trois : null, et l'écran affiche son vide, comme partout.
##
## ⚠️⚠️ UN PERSONNAGE SAUTE L'ÉTAPE 2 (demande de l'auteur, 17 déc. 2026 : « les sprites des personnages sont
## toujours de dos donc pas utilisables en tactique ») : ses images sont donc `sprite_tactique`, puis le portrait.
##
## ⚠️⚠️ LE COMBAT CLASSIQUE NE LIT JAMAIS CE CHAMP (`get_sprite_classique()` ignore `sprite_tactique`) : une
## vue de dessus sur l'écran de profil serait un mensonge. Une créature n'a donc besoin que d'un `sprite`
## pour se battre partout, et d'un `sprite_tactique` que si elle doit se voir de dessus sur la grille.
@export var sprite_tactique: Texture2D

## ⭐⭐⭐ LA SÉRIE D'ANIMATIONS DE CETTE CRÉATURE SUR L'ÉCRAN CLASSIQUE (17 déc. 2026, avec la même
## standardisation : « un champ animations (utilisées en combat classique), un champ animations_tactiques
## (utilisées en combat tactique) »).
##
## ⚠️⚠️ LES DEUX JEUX D'ANIMATIONS NE SE REMPLACENT PAS, contrairement aux sprites : celles-ci sont vues de
## profil, celles du plateau sont vues de dessus, et une vue de profil jouée sur la grille serait le même
## mensonge. `get_animations_classiques()` ne rend donc que ce champ-ci, `get_animations_tactiques()` que
## l'autre. Vide, chacune ne change rien.
@export var animations: SpriteFrames = null

## ⭐⭐⭐ LA SÉRIE D'ANIMATIONS DE CETTE CRÉATURE SUR LE PLATEAU (16 déc. 2026, trou de schéma signalé par
## l'auteur : « on a aucun moyen d'assigner potentiellement une série d'animations au sprite2D »). Un `Sprite2D`
## ne sait pas animer — une série d'animations NAMMÉES, dans Godot, c'est un `SpriteFrames` — et le plateau
## fabrique alors un `AnimatedSprite2D` au lieu du `Sprite2D` d'aujourd'hui.
##
## ⭐⭐ LES ÉTATS SE CHERCHENT PAR LEUR NOM, avec tolérance, et chacun accepte des VARIANTES :
##   • le nom de base d'abord — `idle` / `repos`, `walk` / `marche`, `attack` / `attaque`, `hurt` / `touche` /
##     `blesse`, `cast` / `incantation` / `sort`, `die` / `mort` / `dead` — pour qu'un clip précis ait la priorité ;
##   • sinon n'importe quelle variante de la famille (`attack2`, `attack3`, `attack_griffes`…), TIRÉE AU HASARD à
##     chaque fois : trois attaques déclarées font trois coups différents, sans une ligne à écrire ;
##   • sinon la PREMIÈRE animation de la série : une créature à un seul clip s'anime quand même.
## ⭐⭐ L'ÉTAT SE DIT EN ANGLAIS OU EN FRANÇAIS (`walk` / `marche`, `idle` / `repos`), et quand la famille demandée
## n'existe pas, c'est le REPOS de la série qui se joue avant la première animation (voir `AnimationsDeCreature`).
##
## ⚠️⚠️ VIDE, ELLE NE CHANGE RIEN : le plateau dessine exactement le `Sprite2D` d'avant. Aucun `.tres` existant
## n'a à être touché, et une créature sans animations ne perd rien.
##
## ⭐⭐ ELLE EST LUE DEPUIS — ce commentaire (mesuré le 17 déc. 2026) est périmé : `_creer_les_images` ne pose
## plus un `Sprite2D` nu, mais un `AnimatedSprite2D` dès que la créature a une série (`combat_tactical.gd`, l. 1740 :
## `sprite_frames = AnimationsDeCreature.serie_de(…, true)`) — c'est ce que l'auteur attendait de ce champ depuis
## le 16 déc. 2026. Voir aussi `get_animations_tactiques()`, la porte de lecture.
@export var animations_tactiques: SpriteFrames = null

## ⭐⭐⭐⭐ LA SÉRIE PAR CATÉGORIE D'ARME, SUR LE PLATEAU (22 déc. 2026, demande de l'auteur : « sur l'animation de la
## carte il faudra ajouter une entrée qui peut "modifier" le sprite (l'animation en fait) utilisé quand on utilise le
## menu équipement et qu'on change d'arme »).
##
## ⚠️⚠️ LA CLÉ EST LA CATÉGORIE DE L'ARME (`FicheItem.srpg_categorie`, une chaîne libre — « épée », « lance », « hache »…)
## et la valeur la série à jouer : une classe qui sait manier trois armes range donc ici ses trois planches de plateau.
## Sans entrée pour l'arme tenue, c'est `animations_tactiques` qui répond — c'est ce qui laisse tout le catalogue
## d'aujourd'hui intact, et une fiche sans table ne change pas d'un pouce.
##
## ⚠️⚠️ LA COMPARAISON EST CELLE DU TRIANGLE (casse et espaces ignorés, accents respectés, voir `_serie_de_la_categorie`) :
## la catégorie est tapée DEUX FOIS par l'auteur — sur l'objet, et en clé de cette table — et deux écritures du même mot
## ne doivent pas se manquer.
##
## ⭐⭐⭐⭐⭐ TYPÉE (25 déc. 2026) : `Dictionary[String, SpriteFrames]` — y ranger autre chose qu'une SÉRIE (le nom d'un
## clip, un simple mot) se voit refuser À L'ÉCRITURE, au lieu de faire tomber le pion à l'écran une fois la fiche livrée.
## ⚠️⚠️ SES CLÉS N'ONT PAS DE MENU, ET C'EST VOULU : il n'existe AUCUNE liste des catégories d'ANIMATION dans le projet.
## Celle des armes (`GameConstants.CATEGORIES_SRPG`) mêle les armes et les six éléments, dont l'auteur a dit qu'ils ne
## sont PAS des catégories d'animation — un menu proposerait donc des mots qui n'en sont pas. Le jour où cette liste
## existera quelque part, le menu suivra tout seul.
@export var animations_par_categorie: Dictionary[String, SpriteFrames] = {}

## LA MÊME TABLE, POUR L'ÉCRAN CLASSIQUE (vue de profil) — voir `animations_par_categorie`, mot pour mot.
## ⚠️⚠️ LES DEUX TABLES NE SE REMPLACENT PAS, comme les deux séries ordinaires : une catégorie déclarée d'un seul côté
## laisse l'autre écran sur sa série ordinaire (une vue de dessus posée de profil serait le même mensonge).
## ⚠️ TYPÉE ELLE AUSSI, ET SANS MENU DE CLÉS : voir `animations_par_categorie`, mot pour mot.
@export var animations_tactiques_par_categorie: Dictionary[String, SpriteFrames] = {}

## ⭐⭐⭐⭐⭐ LA PALETTE DE CETTE UNITÉ (22 déc. 2026, question de l'auteur : « godot est-il capable de changer les
## colorations d'un sprite si on lui donne je ne sais pas un paramètre sur l'unité/personnage afin d'avoir de la variété
## dans les couleurs (un peu comme le réglage "hue" dans photoshop) ? »).
##
## ⭐⭐ C'EST LE PARAMÈTRE QU'IL DEMANDAIT, ET IL TIENT EN UN SEUL CHOIX : une variante de couleur de tissu, prise dans
## `GameConstants.PALETTES_DE_TISSU` — le nombre est l'indice dans cette liste, 0 étant « aucune » (le sprite garde ses
## couleurs, comme tout le catalogue d'aujourd'hui).
##
## ⚠️⚠️ CE QUE ÇA CHANGE RÉELLEMENT : le shader `Assets/Shaders/teinte_du_tissu.gdshader` ne touche QUE la famille de
## teinte du tissu (le bleu de l'armure chez tous les sprites de Fire Emblem) et il garde la saturation et la luminosité
## de chaque pixel — les ombres et les reflets survivent donc, et c'est ce qui distingue une vraie palette d'un aplat de
## peinture. ⚠️ La peau, le trait et l'acier ne bougent pas d'un pixel.
##
## ⚠️ C'EST UNE COULEUR, PAS UNE RÈGLE : elle ne change ni les caractéristiques, ni les dégâts, ni l'équipement — rien
## qu'un dessin. Deux chevaliers identiques peuvent donc se distinguer à l'œil dans la même rencontre.
##
## ⚠️ LA LISTE DES NOMS VIENT DE `GameConstants.NOMS_DES_PALETTES`, DANS LE MÊME ORDRE QUE LES COULEURS, ET LE MENU SE
## CALCULE : plus rien n'est recopié ici (voir `_validate_property` en tête de fichier), et `Tests/test_palettes.gd`
## vérifie que l'éditeur propose bien cette liste-là. ⚠️ 0 = aucune teinte, et donc aucun matériau posé sur les images.
@export var palette: int = 0


## ⭐⭐⭐⭐ LA SÉRIE DE CET ÉCRAN, POUR L'ARME QUE CETTE CRÉATURE TIENT EN MAIN DROITE (22 déc. 2026).
##
## ⚠️⚠️ C'EST LA SEULE PORTE DE CETTE RÈGLE, et les trois appelants passent par elle : la création d'un pion sur le
## plateau, son rafraîchissement après un changement d'arme, et la fenêtre d'un duel. Deux chemins qui se séparent
## finissent toujours par diverger, et le défaut ne se verrait qu'après un changement d'arme — c'est-à-dire presque
## jamais en essai.
##
## ⚠️ LA CATÉGORIE SE LIT SUR L'ARME TENUE (`get_arme_equipee`, qui écarte déjà le bouclier et rend null sur une main
## vide) : c'est la seule chose que le jeu demande à l'équipement pour choisir une planche.
func serie_pour_l_arme(tactique: bool) -> SpriteFrames:
	var table: Dictionary = animations_tactiques_par_categorie if tactique else animations_par_categorie
	var serie := _serie_de_la_categorie(table)
	if serie != null:
		return serie
	return get_animations_tactiques() if tactique else get_animations_classiques()


## L'ENTRÉE DE LA CATÉGORIE DE L'ARME TENUE DANS UNE TABLE — null quand il n'y en a pas (main vide, catégorie non
## écrite, ou aucune entrée pour elle).
##
## ⚠️⚠️ LA COMPARAISON IGNORE LA CASSE ET LES ESPACES AUTOUR, et rien de plus : c'est celle du triangle des armes
## (`FicheItem.est_efficace_contre`), et les deux doivent rester d'accord — une table qui répondrait « oui » là où le
## triangle répond « non » serait introuvable. ⚠️ Les accents, eux, comptent des deux côtés.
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


## ⭐⭐ LE PORTRAIT À MONTRER (demande de l'auteur, 7 déc. 2026) : le chemin choisi EN JEU d'abord
## (`chemin_du_portrait`, celui que l'écran de choix range), l'icône écrite dans la fiche ensuite
## (`icon`, la voie des fiches rédigées à la main). Rend null quand le personnage n'en a aucun — c'est
## le cas d'un personnage créé au centre d'entraînement, et l'écran affiche alors son vide.
func get_portrait() -> Texture2D:
	if not chemin_du_portrait.is_empty():
		var choisi := Portraits.charger(chemin_du_portrait)
		if choisi != null:
			return choisi
	return icon


## ⭐⭐ LE SPRITE DE L'ÉCRAN CLASSIQUE (17 déc. 2026) : `sprite` d'abord, le portrait ensuite. C'est la chaîne
## que le combat classique joue — pour l'image posée comme pour la taille qu'elle occupe, les deux devant
## dire la même chose. ⚠️ Elle ignore `sprite_tactique` : une vue de dessus n'a rien à faire de profil.
func get_sprite_classique() -> Texture2D:
	if sprite != null:
		return sprite
	return get_portrait()


## ⭐⭐⭐ EST-CE UN MONSTRE ? (17 déc. 2026, écrit pour la chaîne d'images du plateau — voir `get_sprite_tactique`).
##
## ⚠️⚠️ C'EST LA **RACE** QUI RÉPOND, PAS LA CLASSE. Mesuré sur tout le catalogue : les 1053 fiches de
## `Resources/Monsters` ont `race = MONSTRE`, et AUCUNE des 15 fiches de `Resources/Characters`. La CLASSE, elle,
## ne dit rien — un monstre peut porter BOSS, CLERC, GUERRIER, MAGE, NINJA, VOLEUR, MINION ou MONSTRE (64 fiches de
## monstres portent une classe de héros), et un personnage porte son propre nom comme classe (ALYS, RIKA…).
##
## ⚠️ ELLE DIT « MONSTRE », PAS « ENNEMI » : un personnage du mauvais côté reste un personnage, c'est l'écran qui
## dit qui est dans quel camp (voir `JournalDeCombat.nom_de`). Ici, on ne parle que de la FORME des images.
func est_un_monstre() -> bool:
	return race == GameConstants.Races.MONSTRE


## ⭐⭐⭐ CETTE ENTITÉ EST-ELLE DU TYPE VISÉ ? `ALL` d'un côté comme de l'autre laisse passer (voir la règle unique
## `GameConstants.type_entite_correspond`). C'est la porte que lisent le ciblage et l'application des effets.
func est_du_type_entite(type_vise: GameConstants.TypeEntite) -> bool:
	return GameConstants.type_entite_correspond(type_vise, type_entite)


## ⭐⭐ LE SPRITE DU COMBAT TACTIQUE (17 déc. 2026) : `sprite_tactique` d'abord (la vue de dessus), `sprite` à
## défaut — ⚠️⚠️ MAIS SEULEMENT POUR UN MONSTRE — puis le portrait.
##
## ⭐ Demande de l'auteur, 17 déc. 2026, mot pour mot : « pour un personnage : sprite tactique -> icon (car en
## classique les sprites des personnages sont toujours de dos donc pas utilisables en tactique contrairement aux
## monstres qui sont de face et utilisables) ». Un monstre regarde vers l'avant, donc sa vue de profil fait une
## vue de dessus acceptable ; un personnage montre son DOS, et le poser sur la grille serait le mensonge que
## `get_sprite_classique()` refuse déjà dans l'autre sens.
##
## La chaîne complète est écrite sur `sprite_tactique` ; c'est ELLE que le plateau pose (`ReglesTactiques.image_de`
## ne fait que la relayer).
func get_sprite_tactique() -> Texture2D:
	if sprite_tactique != null:
		return sprite_tactique
	if est_un_monstre() and sprite != null:
		return sprite
	return get_portrait()


## ⭐⭐ LES ANIMATIONS DE L'ÉCRAN CLASSIQUE (17 déc. 2026) : `animations`, et rien d'autre. ⚠️ Celles du plateau
## ne s'y jouent pas — une vue de dessus ne se joue pas de profil (voir `animations`).
func get_animations_classiques() -> SpriteFrames:
	return animations


## ⭐⭐ LES ANIMATIONS DU PLATEAU (17 déc. 2026) : `animations_tactiques`, et rien d'autre. ⚠️ Celles de l'écran
## classique ne s'y jouent pas (voir `animations_tactiques`).
func get_animations_tactiques() -> SpriteFrames:
	return animations_tactiques
## La taille de la créature au sens de D&D (voir GameConstants.Gabarit). Elle se DÉDUIT de la plus
## grande dimension du sprite à l'import — les monstres du classeur n'ont pas de taille écrite, et
## le compendium 5e, lui, en donne une — puis reste modifiable à la main. Un humain est « Moyenne » :
## c'est le défaut du champ, il ne change donc rien à ce que les fiches qui l'ignorent faisaient.
@export var gabarit: GameConstants.Gabarit = GameConstants.Gabarit.MOYENNE
## La CLASSE de la créature (`GameConstants.Classes` — MONSTRE, pour un monstre).
@export var classe: GameConstants.Classes = GameConstants.Classes.MONSTRE
## La RACE de la créature (`GameConstants.Races` — MONSTRE, pour un monstre).
@export var race: GameConstants.Races = GameConstants.Races.MONSTRE
## ⭐⭐⭐⭐⭐ LE PASSÉ DE CE PERSONNAGE — l'identifiant de son background (`DefinitionBackground`), ou RIEN.
##
## C'est ce qu'il était AVANT d'embrasser sa classe : un acolyte, un soldat, un criminel. Il s'ajoute à la classe,
## il ne la remplace pas — voir `appliquer_background()`, qui est son unique porte d'entrée.
##
## ⚠️⚠️ UNE CHAÎNE LIBRE, ET PAS UN ÉNUMÉRÉ (comme `classe` et `race` juste au-dessus, et c'est la différence
## importante) : une classe et une race sont des valeurs du MOTEUR, dont l'index est sauvegardé ; un background est
## de la DONNÉE, rangée au catalogue comme un sort ou un objet. On peut donc en ajouter, en renommer et en retirer
## sans jamais toucher au code — et une fiche dont la valeur est vide (tout le bestiaire, et tout personnage créé
## dans un jeu qui n'en déclare aucun) est parfaitement normale : elle s'appelle « pas de passé », elle ne se
## signale pas, et rien ne change pour elle.
##
## ⭐⭐ ELLE EST SAUVEGARDÉE (c'est un champ de la fiche, pas un calcul), donc un personnage garde son passé toute
## sa vie — y compris si l'auteur retire la fiche du catalogue : il ne reçoit simplement plus rien de ce côté-là.
@export var background: String = ""
## ⭐⭐⭐⭐⭐ LA SOUS-CLASSE DE CE PERSONNAGE — l'identifiant de sa « semi-classe » (`DefinitionSousClasse`), ou RIEN.
##
## C'est la voie qu'il a choisie PARMI celles que sa classe ouvre : le domaine d'un clerc, l'école d'un mage, le
## chevalier occultiste d'un guerrier. Elle se lit EN PLUS de la classe (voir `appliquer_sous_classe`), jamais à sa
## place.
##
## ⚠️⚠️ ELLE ARRIVE PAR UN CHOIX, PAS À LA CRÉATION (sauf si `niveau = 1`) : le jour où la classe l'ouvre, une entrée
## de type « sous_classe » vient dans `choix_en_attente`, et c'est `choisir_sous_classe` qui l'écrit ici. Tant qu'elle
## est vide, la fiche ne reçoit rien d'elle — ni capacités, ni sorts, ni emplacements.
##
## ⚠️ UNE CHAÎNE LIBRE, SAUVEGARDÉE, comme le background : de la donnée pure, qui voyage dans la sauvegarde et qu'une
## fiche garde même si l'auteur retire la sous-classe du catalogue (elle n'ajoute alors simplement plus rien).
@export var sous_classe: String = ""
## L'ALIGNEMENT de la créature (`GameConstants.Alignements`).
@export var alignement: GameConstants.Alignements = GameConstants.Alignements.NEUTRAL
## ⭐⭐⭐⭐⭐ LE TYPE DE CRÉATURE DE CETTE ENTITÉ (`GameConstants.TypeEntite`) — ce qu'elle EST au sens des types
## de créature du d20 (humanoïde, mort-vivant, dragon, aberration…), et non sa classe ni sa race.
##
## ⚠️ LE DÉFAUT EST `HUMANOIDE` : une fiche existante qui ne l'écrit pas est un humanoïde, et le moteur ne change
## donc rien à ce qu'elle faisait avant. C'est aux données (bestiaire, monstres importés) d'écrire leur vrai type
## quand il diffère — les morts-vivants, par exemple.
## ⚠️ `ALL` (dans le même énuméré) est un joker : une entité qui le porte répond à tous les types visés.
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
## Réserves : deux caractéristiques encore sans règle, là pour que les fiches n'aient pas à
## changer de forme le jour où elles serviront (elles occupent déjà leur place sauvegardée).
@export var stat_9: int = 10
## La 10ᵉ caractéristique de la créature, réservée comme `stat_9` : aucune règle ne la lit encore (voir le commentaire juste au-dessus).
@export var stat_10: int = 10

@export_group("Défenses")
## La CLASSE D'ARMURE de la créature.
##
## ⭐⭐⭐⭐⭐ C'EST LE **SOCLE** DE LA FORMULE, ET ELLE VAUT POUR TOUT LE MONDE (5 janv. 2027 — décision de l'auteur :
## « ok on va unifier tout le monde dans la façon d'écrire la CA… l'erreur au départ c'est d'être parti lors de
## l'import sur valeur = CA totale alors qu'elle aurait dû déduire le modificateur de dextérité »).
##
## La CA jouée vaut : CE CHAMP + la Dextérité du moment + l'armure naturelle de la race, puis le terme de l'édition,
## les objets, les états et les dons (voir get_stat_totale). Sa valeur par défaut, 10, est la base du d20.
##
## ⚠️⚠️ CE QU'ELLE CORRIGE, EN DEUX TEMPS : la formule partait de la CONSTANTE `BASE_DE_LA_CA` (10) et **IGNORAIT ce
## champ** — écrire 12 ne servait à rien (mesuré : 10, 12, 15 et 18 donnaient tous 12). Une fois le champ lu, il
## restait la branche `classe == MONSTRE`, qui prenait le champ pour un TOTAL : il **fallait** alors y écrire la CA du
## compendium. C'est cette écriture-là qui était l'erreur — elle ne se combinera jamais avec la Dextérité.
##
## ⭐⭐ DONC UNE CRÉATURE ÉCRIT SA CA **NETTE** : la valeur du compendium MOINS sa Dextérité (moins l'armure
## naturelle de sa race). Le moteur rajoute ces deux parts à la lecture, et la créature joue exactement la CA de son
## compendium. La passe du 5 janv. 2027 a réécrit les 563 fiches du bestiaire d20 ainsi (voir
## `Outils/ca_nette_des_monstres.gd`) : leur CA jouée n'a pas bougé d'un point.
@export var classe_armure: int = 10
## Le bonus de jet de SAUVEGARDE de Vigueur.
@export var vigueur: int = 0
## Le bonus de jet de SAUVEGARDE de Réflexes.
@export var reflexe: int = 0
## Le bonus de jet de SAUVEGARDE de Volonté.
@export var volonte: int = 0
## La résistance MAGIQUE de la créature : la RM des sorts qui FRAPPENT, ceux qui enlèvent des PV — l'autre RM, celle des états subis, est décrite juste en dessous.
@export var mr: int = 0
## ⭐⭐⭐ LA RÉSISTANCE MAGIQUE AUX ÉTATS — le SECOND des deux chiffres « MagicResist% » du bestiaire de
## Wizardry V (correction de l'auteur, 17 déc. 2026 : « les valeurs que nous avons associées à MR/DIS
## sont en fait ainsi »).
##
## Là où `mr` est la RM des sorts qui FRAPPENT (Halito, Tiltowait — ceux qui enlèvent des PV), celle-ci
## est la RM des sorts qui INFLIGENT un état subi : le sommeil (Katino), la pétrification (Bolatu), la
## mort subite (Makanito), un drain. C'est un POURCENTAGE de chances que la cible RÉSISTE ENTIÈREMENT,
## tiré au d100 à l'instant où l'état se pose — voir ReglesCombat.resister_aux_statuts.
##
##   0  (le défaut de tout ce qui existe) : elle n'esquive rien, et AUCUN dé n'est consommé ;
##   50 : un état sur deux n'atteint même pas la cible ;
##   au-delà de 100 : elle résiste toujours ; en dessous de 0, jamais — comme la RM, le calcul n'est pas
##   borné, et c'est voulu.
##
## ⚠️⚠️ ELLE N'A RIEN À VOIR AVEC LA DISSIMULATION juste en dessous, même si le fichier de Wizardry
## colle les deux chiffres l'un derrière l'autre : la dissimulation fait rater un COUP avant son jet de
## touche, celle-ci annule un ÉTAT. (C'est l'erreur corrigée : l'import écrivait le second chiffre dans
## `dissimulation`.)
##
## ⭐⭐ DEUX GARDES, toutes deux dans `appliquer_statut`, et elles viennent du CATALOGUE et de l'APPELANT :
##   • l'état doit être SUBI (`Statut.positif` faux) : on ne résiste pas à une bénédiction, et le
##     catalogue le dit déjà pour ses pastilles vertes — rien à régler sur une capacité ;
##   • l'état doit venir d'un EFFET SUBI (l'argument `resistible`) : l'état de départ d'un combat, celui
##     qu'un objet porté donne, la mort, l'intrigue qu'un patron repose sont posés par le MOTEUR, et
##     une créature ne résiste pas à sa propre mort ni à sa propre seconde forme.
##
## ⭐ ELLE SE LIT EN TOTAL, comme la RM et la dissimulation : les objets équipés
## (`FicheItem.bonus_statuts_resistance`), les états et les dons passifs s'y ajoutent. C'est ce qui
## permet à un sort de barrière magique d'en donner 100 % le temps qu'il dure.
@export var statuts_resistance: int = 0
## ⭐ LA DISSIMULATION (le « concealment » des anciennes éditions) : un POURCENTAGE de chances
## qu'une attaque QUI FAIT UN JET DE TOUCHE rate automatiquement, sans même que le dé soit lancé.
## 50 = une attaque sur deux passe à côté. C'est le pendant OFFENSIF de la RM : la RM annule un
## SORT avant qu'il parte, la dissimulation fait rater un COUP avant d'être résolu.
##
## ⚠️ Elle ne touche QUE les attaques à jet de touche : une capacité `no_attack` (une boule de feu,
## un souffle) n'en subit rien, et en d100 ni un soin ni un renfort — c'est le SYSTÈME qui répond à
## « est-ce une attaque ? » (voir ReglesCombat.dissimule et ses deux appelants).
##
## ⭐⭐⭐ LES OBJETS ET LES ÉTATS L'ALIMENTENT DÉJÀ, comme la RM (commentaire corrigé le 10 déc. 2026 : il
## annonçait le contraire, et parlait d'un « jour où un sort de Blur devra la donner » qui est arrivé).
## `dissimulation` est la BASE de la fiche, et c'est `get_stat_totale("dissimulation")` qui fait le reste :
## les objets équipés (`FicheItem.bonus_dissimulation`), les états (« Flou », « Dissimulation » — la cible
## `EffectTarget.DISSIMULATION`) et les dons passifs s'y ajoutent. C'est ce TOTAL que lit
## `ReglesCombat.dissimule` — jamais ce champ seul.
@export var dissimulation: int = 0
## Une défense d'import (« SR »), comme `dr` juste en dessous. ⚠️ MESURÉ : aucun script du projet ne la lit aujourd'hui.
@export var sr: int = 0
## La RÉDUCTION DE DÉGÂTS de la fiche (« DR n », l'import d'un bloc de statistiques de d20) : des POINTS retirés
## aux trois types PHYSIQUES, jamais des pourcentages (voir `get_reduction_totale`, la seule à la lire).
## ⚠️ ELLE S'ADDITIONNE à celle des effets qui visent `EffectTarget.DR` (« Peau de fer ») et à celle des objets
## équipés (`FicheItem.bonus_reductions`) : un seul total, un seul endroit.
@export var dr: int = 0
## ⭐⭐⭐⭐⭐ LE NIVEAU À PARTIR DUQUEL LA « DR n » DE LA FICHE EST FRANCHIE (7 janv. 2027 — « tu pourras également
## câbler drlevel, c'est un paramètre qu'on a mais qui n'a jamais été câblé »).
##
## C'EST UNE CATÉGORIE DE NIVEAU, prise dans l'échelle `GameConstants.Rarete` — la même que celle des effets, des
## armes et des protections — et il se lit comme le « DR n/magie » des blocs de statistiques : une source d'une
## catégorie ÉGALE OU SUPÉRIEURE ignore la DR entière, comme si la fiche n'en avait aucune.
##
##   • `AUCUN` (0, LE DÉFAUT) : la DR n'est JAMAIS franchie. C'est ce que porte tout ce qui existe aujourd'hui, donc
##     rien ne change tant que l'auteur ne remplit pas ce champ ;
##   • `MAGIQUE` (2) : c'est l'écriture de « DR n/magie » — toute arme ou tout effet d'au moins cette catégorie passe ;
##   • `RARE`, `EPIQUE`… : la DR tient bon devant plus bas qu'elle.
##
## ⚠️⚠️ LE SEUIL EST INCLUSIF, contrairement à `GameConstants.rarete_perce` (une protection est franchie par une
## catégorie STRICTEMENT supérieure) : ici, le nombre NOMME le premier niveau qui franchit. Les deux se lisent sur la
## même échelle, et c'est voulu — mais deux questions différentes, donc deux comparaisons.
## ⚠️ ELLE GARDE LA DR DE LA FICHE ENTIÈRE — son champ `dr` et les effets qui le visent, que `get_stat_totale("dr")`
## totalise ensemble. Une DR portée par un effet se franchit donc par CE niveau-ci, et non (encore) par la catégorie
## de l'effet lui-même. Reste à zéro : rien n'est franchi, personne n'est lésé.
@export var drlevel: int = 0
## ⭐⭐⭐⭐⭐ LA MATIÈRE QUI FRANCHIT LA « DR n » DE LA FICHE (10 janv. 2027, demande de l'auteur : « as-tu aussi ajouté la
## matière au dr ? ») : le PENDANT DE `drlevel` SUR LE SECOND AXE (`GameConstants.Matiere`).
##
## Elle se lit comme le « DR 5/argent » d'un bloc de statistiques : une source de CETTE matière ignore la DR de la fiche
## entière, comme si elle n'en avait aucune.
## ⚠️⚠️ QUAND `drlevel` ET `drmatiere` SONT TOUS DEUX NOMMÉS, IL FAUT LES DEUX POUR FRANCHIR LA DR — c'est le ET des
## protections, ici comme ailleurs (voir `_la_dr_est_franchie`, la seule à poser la question).
## ⚠️ `AUCUNE` — le défaut de tout ce qui existe — veut dire « aucune matière ne la franchit » : la DR tient devant tout
## ce qui n'est pas nommé, et rien ne change pour les données d'aujourd'hui.
## ⚠️⚠️ ELLE NE TOUCHE PAS À L'ER : la résistance élémentaire reste un pourcentage et garde `erlevel` pour seul seuil
## (décision de l'auteur : « uniquement le dr évidemment rien à voir avec er cette fois »).
@export var drmatiere: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
## ⭐⭐⭐⭐⭐ LA « ER n » DE LA FICHE (7 janv. 2027 — demande de l'auteur : « pour er et erlevel oui on peut faire ») :
## une RÉSISTANCE ÉLÉMENTAIRE, sur la catégorie ER — les CINQ éléments du d20 d'un seul coup, voir
## `GameConstants.TYPES_ELEMENTAIRES` (feu, froid, électricité, acide, poison).
##
## « ER 50 » veut donc dire la moitié des dégâts de feu, de froid, d'électricité, d'acide ET de poison.
##
## ⚠️⚠️ ELLE EST EN POURCENTAGE, PAS EN POINTS, et c'est toute la différence avec `dr` juste au-dessus : les deux sont
## les CATÉGORIES de protections, mais DR retire des points aux TROIS types physiques (voir `get_reduction_totale`) là
## où ER prend un pourcentage sur les CINQ éléments (voir `get_resistance_totale`, la seule à la lire).
## ⭐ Elle a EXACTEMENT l'échelle des effets qui visent `EffectTarget.ER` — « Cape élémentaire » à 50 et ce champ à 50
## disent la même chose — et les deux s'ADDITIONNENT dans ce total, comme le champ `dr` avec « Peau de fer ».
@export var er: int = 0
## ⭐⭐⭐⭐⭐ LE NIVEAU À PARTIR DUQUEL LA « ER n » DE LA FICHE EST FRANCHIE — le pendant EXACT de `drlevel`, demandé le
## même jour que lui (« pour er et erlevel oui on peut faire »).
##
## C'EST UNE CATÉGORIE DE NIVEAU, prise dans l'échelle `GameConstants.Rarete` — la même que celle des effets, des armes
## et des protections — et il se lit comme un « ER n/magie » : une source d'une catégorie ÉGALE OU SUPÉRIEURE ignore
## l'ER de la fiche entière, comme si la fiche n'en avait aucune.
##
##   • `AUCUN` (0, LE DÉFAUT) : l'ER n'est JAMAIS franchie. C'est ce que porte tout ce qui existe aujourd'hui, donc rien
##     ne change tant que l'auteur ne remplit pas ce champ ;
##   • `MAGIQUE` (2) : c'est l'écriture du « ER n/magie » — toute source d'au moins cette catégorie passe ;
##   • `RARE`, `EPIQUE`… : l'ER tient bon devant plus bas qu'elle.
##
## ⚠️⚠️ LE SEUIL EST INCLUSIF, comme celui de `drlevel` et contrairement à `GameConstants.rarete_perce` (qui exige une
## catégorie STRICTEMENT supérieure) : ici, le nombre NOMME le premier niveau qui franchit — deux questions différentes,
## deux comparaisons, une seule échelle.
## ⚠️ ELLE GARDE L'ER DE LA FICHE ENTIÈRE — son champ `er` ET les effets qui visent `EffectTarget.ER`, exactement comme
## `drlevel` garde celle de `dr` et de ses effets. Les protections d'un OBJET, elles, ne passent pas par ici : elles
## suivent la catégorie de l'objet (`GameConstants.rarete_perce` sur `FicheItem.bonus_resistances`), inchangé.
@export var erlevel: int = 0
## Ce que la fiche ENCAISSE, par type de dégâts : une résistance en POURCENTAGE (voir
## get_resistance_totale). Les deux dictionnaires partent VIDES, et c'est voulu : les types qui
## comptent sont ceux du SYSTÈME de la partie (13 en d20, 24 en d100 — voir
## GameConstants.get_types_du_systeme), et l'onglet Status les énumère TOUS, écrits ou non.
##
## ⚠️ Ils portaient les treize types du d20 : une fiche du d100 héritait donc d'une liste qui
## n'était pas la sienne, dans l'inspecteur comme dans le .tres. Écrire ici (ou sur une race, un
## objet, une capacité) ne demande plus que la clé du type voulu.
##
## ⭐ FORME DES DEUX : `{ int: int }`
##    • CLÉ — le type de dégâts de l'énuméré (`GameConstants.TypeDegats`, voir son ordre en tête de
##      `constants.gd` : 0 TRANCHANT, 1 PERFORANT, 2 CONTONDANT, 3 FEU… 12 POISON). ⚠️ C'est
##      l'INDEX qu'on écrit, et c'est lui que le moteur cherche : mettre le NOM (« Poison ») crée une
##      clé texte qui ne sera JAMAIS lue — le champ est un dictionnaire libre, l'inspecteur ne
##      l'interdit donc pas, et l'écran le signale (voir PopupFichePerso._cles_de_type_inconnues).
##      Une seule clé par type qui compte : les types absents valent 0.
##    • VALEUR — un int. Pour `resistances`, c'est un POUR CENTAGE : 50 = la moitié encaissée,
##      100 = immunité, **150 = absorption** (voir la note ci-dessous). Pour `reduction`, c'est une
##      RÉDUCTION FIXE, en POINTS retirés à chaque coup (5 = on encaisse 5 de moins).
##    • Exemple : `{ GameConstants.TypeDegats.FEU: 50, GameConstants.TypeDegats.CONTONDANT: 100 }`
## ⚠️ CLÉS = UN TYPE DE DÉGÂTS (`GameConstants.TypeDegats`, un énuméré : « 3 » est Feu), VALEUR = un pourcentage. Le
## menu de l'inspecteur les NOMME (voir `MenusDeLInspecteur` et `get_noms_des_types_de_degats`) : un chiffre faux donne
## une résistance au mauvais élément, et rien ne le dit.
@export var resistances: Dictionary[int, int] = {}
## La RÉDUCTION FIXE par type de dégâts : `{ GameConstants.TypeDegats: int }`, des POINTS retirés à chaque coup (5 = on encaisse 5 de moins). C'est le pendant chiffré de `resistances`, qui est un pourcentage.
@export var reduction: Dictionary[int, int] = {}
## Les ÉTATS auxquels cette fiche est INSENSIBLE, écrits en toutes lettres : les identifiants du
## catalogue `Statuts` (« sleep », « poison », « paralysis », « charmed »…). C'est ici qu'on
## immunise un monstre monté à la main — sans avoir à lui inventer une capacité pour ça.
##
## ⚠️ Ce n'est qu'UNE des trois sources : `get_immunites()` y ajoute celles de la RACE (lue en
## direct sur sa définition) et celles des EFFETS des capacités PASSIVES (le don « Sang elfique », un
## pouvoir qui protège celui qu'il touche). Toutes aboutissent au même endroit, et c'est
## `appliquer_statut()` — le passage unique des états — qui les fait respecter.
@export var statuts_immunises: PackedStringArray = []
## ⭐⭐⭐ LES ÉTATS QU'ELLE PORTE EN ENTRANT EN COMBAT : les identifiants du catalogue `Statuts`
## (« plot », « hidden »…). C'est le pendant du `statuts_immunises` ci-dessus, et c'est ce qui remplace le
## « masque d'états » du classeur : sa feuille de monstres a des colonnes d'états, donc une créature les
## porte DÈS LE PREMIER COUP — avant même d'avoir joué son premier tour.
##
## ⚠️ DEMANDE DE L'AUTEUR (16 déc. 2026), et c'est ce qui protège les deux premières formes du Profound
## Darkness : leur patron repose l'état d'Intrigue à chaque tour (fidélité au `ApplyStatus(i, STATE_PLOT)`
## du classeur), mais un patron ne parle qu'à SON tour de jeu. Un coup surpuissant à la première manche,
## avant qu'elles aient joué, les tuerait — et tout l'objet de ce garde-fou est justement de l'empêcher.
##
## ⚠️ Posés par `appliquer_les_statuts_au_depart()`, que les écrans de combat appellent à l'ouverture :
## vide, il ne se passe rien (le cas de la quasi-totalité des créatures).
@export var statuts_au_depart: PackedStringArray = []
## ⚠️ Il n'y a PAS de dictionnaire « absorption » : l'absorption n'est pas une seconde
## mécanique, c'est une résistance AU-DELÀ de 100 % (voir get_resistance_totale et
## ReglesCombat.mitiger). Une race, un objet ou un sort qui « absorbe » un élément écrit donc
## simplement une résistance de 100 + la part voulue : absorber 50 % du feu, c'est 150 % de
## résistance au feu.

@export_group("Combat")
## Le NIVEAU de la créature.
@export var level: int = 1
## Le bonus d'INITIATIVE de la créature : il décide de son ordre dans le tour.
@export var initiative: int = 0
## Les DÉS DE VIE de la créature (« 3d8 », « 18d10+36 ») : la formule dont on tire ses PV.
##
## ⚠️⚠️ VIDE EST UNE RÉPONSE, PAS UN TROU (défaut changé le 25 déc. 2026, en même temps que les PV tirés des
## ennemis) : une fiche qui n'écrit RIEN ici annonce qu'elle ne donne pas de dés de vie, et ses PV écrits font
## alors foi (voir `tirer_les_pv_de_ses_des_de_vie`). C'est le cas de tout le bestiaire du d100, qui n'en écrit
## jamais — et avec l'ancien défaut « 1d10 », ces créatures héritaient d'un dé qu'aucune d'elles n'avait écrit,
## donc un réglage de PV tirés les aurait fait tomber de 70 à 1-10 PV.
@export var hd: String = ""
## Les PV ACTUELS de la créature : ce qui lui reste (son maximum, lui, est `pv_max`, décrit juste en dessous).
@export var pv_actuels: int = 10
## ⭐⭐⭐ LES PV MAXIMUM SONT UNE **BASE**, PAS UN TOTAL (règle de l'auteur, 9 déc. 2026 : « il nous faut
## calculer uniquement le total des dés pour la BASE des pv max. Ensuite viennent s'ajouter
## niveau * modificateur de constitution »).
##
## Le champ ne porte donc QUE la somme des dés de vie gagnés. La Constitution (niveau × modificateur)
## s'ajoute À LA LECTURE, dans `get_stat_totale` — exactement comme la Dextérité s'ajoute à la CA (voir la branche
## « classe_armure », même correction, même motif).
##
## ⚠️ C'est ce qui fait qu'un changement de Constitution déplace les PV de tout le monde, à n'importe quel
## niveau (« un changement de constitution doit se refléter sur les pv quel que soit le niveau ! ») : un
## anneau, une bénédiction, une malédiction — et sans qu'aucun écran ait à recalculer quoi que ce soit.
##
## ⚠️⚠️ NE JAMAIS LIRE CE CHAMP SEUL : `get_pv_max_totale()` est le point de lecture. Il l'était déjà,
## il devient le seul juste.
@export var pv_max: int = 10
## Les points de MAGIE actuels — le d100 appelle cette réserve des TP, c'est la même (`GameConstants.get_nom_reserve_magie`).
@export var mp_actuels: int = 0
## Le maximum de points de magie de la créature.
@export var mp_max: int = 0
## Les points de VIGUEUR (l'endurance) actuels.
@export var sp_actuels: int = 0
## Le maximum de points de vigueur.
@export var sp_max: int = 0
## Le bonus d'ATTAQUE de la créature — ⚠️ DEUX MÉTIERS selon le système : au d20 il s'ajoute au jet de TOUCHE, au d100 (et en mode stratégique) il s'ajoute aux DÉGÂTS.
@export var bonus_attaque: int = 0
## ⭐ LE BONUS AUX DÉGÂTS (d20) : ce que cette créature ajoute à TOUT ce qu'elle inflige — le coup
## d'épée comme le sort. C'est une statistique comme les autres (le champ est la base, et les
## objets équipés, les états et les dons s'y ajoutent), donc une « Bénédiction » qui la vise vaut
## pour toutes les méthodes d'un seul coup — c'est exactement ce qu'on lui demande.
##
## ⚠️ Le d100 n'en a pas besoin : il augmente ses dégâts par sa valeur d'Attaque (voir
## ReglesD100.valeurs_degats) et un monstre par sa Force. Personne ne l'écrit donc dans une partie
## en d100, et le champ y reste à 0 sans rien gêner.
@export var bonus_degats: int = 0
## ⭐⭐⭐ L'ATTAQUE SOURNOISE (demande de l'auteur, 8 déc. 2026) : les dégâts SUPPLÉMENTAIRES qu'une
## classe ajoute à un coup porté DEPUIS la cachette (voir Discretion). 0 pour qui n'a pas cet
## entraînement — le voleur et le roublard la portent, les autres non.
## ⚠️ Elle ne compte QUE depuis la cachette : une fois découvert, le personnage frappe normalement.
@export var attaque_sournoise: String = ""
## Pénétration de sorts (le « SP » du d20) : ce que le personnage oppose à la RM d'un défenseur.
## Comme la vigueur ou la RM, c'est une statistique à part entière : elle vient de la fiche,
## des objets équipés (`bonus_penetration_sorts`) et des effets — jamais d'un champ spécial.
@export var penetration_sorts: int = 0
## Bonus PROPRES des trois autres dérivées du d100 : le classeur les écrit dans ses colonnes
## « B-Mag », « B-Def » et « B-Mdf » (« Def 11 = Con 6 + E-Def 5 »). Un personnage les reçoit de
## son équipement (les colonnes E-*) ; un monstre, qui n'a pas d'équipement, les porte ici.
@export var bonus_magie: int = 0
## Le bonus de DÉFENSE pour le d100 (le « B-Def » du classeur) — voir le commentaire du groupe juste au-dessus.
@export var bonus_classe_armure: int = 0 # Le bonus défense pour le d100
## Le bonus de MDF pour le d100 (le « B-Mdf » du classeur), le dernier des trois décrits juste au-dessus.
@export var bonus_mdf: int = 0
## Combien de coups porte une action « attaquer avec une arme ». Vient de la table de la
## CLASSE (voir DefinitionClasse.get_attaques) et monte avec le niveau ; un monstre peut le
## régler dans sa propre fiche (2 morsures, 3 griffes...). Toujours au moins 1.
@export var nb_attaques: int = 1
## ⭐⭐⭐⭐⭐ LE NOMBRE D'ACTIONS STANDARD QUE CETTE CRÉATURE PEUT DÉPENSER PENDANT SON TOUR (11 janv. 2027).
## 1 par défaut : le comportement d'avant ce mécanisme. RÉGLABLE par créature — un boss à deux actions, une
## créature lente à zéro action. ⚠️ C'est le PLAFOND ; ce qu'il en reste pendant le tour en cours vit dans
## `actions_restantes`, remis à neuf à l'ouverture de chaque tour par `ActionsDeCombat.reinitialiser_le_tour`.
@export_range(0, 99, 1) var actions: int = 1
## ⭐⭐⭐⭐⭐ LE NOMBRE D'ACTIONS MINEURES QUE CETTE CRÉATURE PEUT DÉPENSER PENDANT SON TOUR (11 janv. 2027).
## 1 par défaut. Une capacité dont `FicheCapacite.type_action` vaut MINEURE consomme cette réserve-là, sans
## toucher aux actions standard. Même couple que ci-dessus : `minor_actions` est le plafond, le reste du tour
## vit dans `minor_actions_restantes`.
@export_range(0, 99, 1) var minor_actions: int = 1
## ⭐ LES ATTAQUES DE LA MAIN SECONDAIRE (d20 seulement, voir get_attaques_de_la_main_secondaire) :
## une par défaut, pour qui tient une arme LÉGÈRE dans chaque main. C'est ce chiffre qu'un DON
## augmente — il se lit comme n'importe quelle statistique (« attaques_main_secondaire », donc
## EffectTarget.ATTAQUES_MAIN_SECONDAIRE), et pas directement : un don ou un état s'y ajoute.
@export var attaques_main_secondaire: int = 1
## ⭐⭐⭐ LA PÉNALITÉ DU JET DE LA MAIN SECONDAIRE (18 déc. 2026, demande de l'auteur : « j'aimerais qu'on
## définisse également un “Pénalité attaque main secondaire” — ça permet par la suite des dons améliorant ce
## style de combat »). Elle se lit comme n'importe quelle statistique (« penalite_main_secondaire », donc
## `EffectTarget.PENALITE_MAIN_SECONDAIRE`), et pas directement : un don, un objet ou un état S'Y AJOUTE —
## une valeur négative est donc un bonus, et c'est exactement ainsi qu'un don améliore ce style.
##
## ⚠️⚠️ ELLE N'EST SOUSTRAITE QUE DU JET DE LA GAUCHE (voir get_bonus_attaque_arme) et vaut 0 par défaut : le
## d20 de la 5e ne connaît pas de pénalité à deux armes, donc RIEN ne change pour les fiches existantes. La 3e
## frappait à −4 (sa variante à −2) : c'est une classe ou une édition qui l'écrira, jamais le moteur.
@export var penalite_main_secondaire: int = 0
## ⭐⭐⭐⭐⭐ LA CARACTÉRISTIQUE D'INCANTATION DE CETTE CRÉATURE (5 janv. 2027) : ce que la CLASSE dit pour
## un personnage, la fiche peut le dire elle-même — et pour un MONSTRE c'est nécessaire : il porte la même
## classe que les autres, alors que le compendium donne à chacun la sienne (« the spellcasting ability is
## Charisma »). `NONE` (le défaut) = la classe parle : rien ne change pour les personnages ni pour les
## fiches déjà écrites.
## ⚠️ C'est le GÉNÉRAL, et le spécifique l'emporte : un EFFET qui déclare la sienne (`stat_dd`) la garde
## (voir `EffetCapacite.get_dd`, dont la chaîne est l'effet, puis cette fiche, puis la classe).
@export var caracteristique_incantation: GameConstants.Abilities = GameConstants.Abilities.NONE
## ⭐⭐⭐⭐⭐ LA CROISSANCE DU DD DES SORTS DE CETTE CRÉATURE — UNE FORMULE (5 janv. 2027) : même raison que la
## caractéristique ci-dessus — un monstre n'a pas de classe à lui, et sans ce réglage ses sorts gardaient un
## DD de 10 + le niveau du sort, du niveau 1 à 20.
##
## ⚠️⚠️ ELLE S'ÉCRIT EN FORMULE, PLUS EN ÉNUMÉRÉ (décision de l'auteur : « on a utilisé un enum pour le
## DD_scaling un peu partout alors qu'on aurait pu simplement utiliser une formule comme on le faisait déjà
## ailleurs ») : la formule VIDE (le défaut) laisse la classe parler, « niveau / 2 », « niveau » ou
## DD_BONUS_DE_MAITRISE disent la règle, et une règle NEUVE s'écrit sans qu'on touche au moteur. `niveau` y
## est le NIVEAU DU LANCEUR — voir GameConstants.CROISSANCES_DE_DD pour celles que le menu propose.
## ⚠️ Là encore le spécifique l'emporte : l'effet qui déclare la sienne la garde.
@export var scaling_dd: String = ""

@export_group("Système")
## À quel SYSTÈME DE RÈGLES cette fiche appartient : les PV, les dégâts et les caractéristiques
## d'un combattant d100 n'ont rien à voir avec ceux d'un d20 (ils sont plus élevés). Une partie
## ne joue QU'UN système (GameConstants.SYSTEME_DE_REGLES), mais un bestiaire se construit pour
## les deux : ce champ dit lequel, pour pouvoir trier et retrouver les ressources d'un système
## quand on en prépare deux. Il ne sert pas au code — il sert à l'ÉDITEUR.
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## LA VALEUR DE `edition` QUI VEUT DIRE « CETTE FICHE N'ÉCRIT RIEN : elle suit CELLE DE SA CLASSE » (voir
## `get_edition`). ⚠️ C'est ce qui permet à une classe réglée en 4e d'entraîner TOUTES ses fiches muettes sans
## qu'aucune ne soit réécrite — et à une fiche de dire le contraire de sa classe quand elle le veut.
const EDITION_SELON_LA_CLASSE: int = -1
## ⭐⭐⭐⭐⭐ L'ÉDITION DU d20 DE CETTE FICHE, ET C'EST ELLE QUI L'EMPORTE QUAND ELLE L'ÉCRIT (décision de l'auteur,
## 5 janv. 2027 : « laisse la fiche en prioritaire si elle l'écrit »). C'est elle — et pas un réglage de la
## partie — qui décide de ce que le niveau ajoute aux nombres : un monstre de 3e et un héros de 5e se battent
## donc dans le même combat, chacun avec sa règle. Sans effet hors du d20, et SAUVEGARDÉE.
## ⚠️⚠️« JE N'ÉCRIS RIEN » EST UNE VALEUR À PART ENTIÈRE (`EDITION_SELON_LA_CLASSE`, le défaut) : la fiche suit
## alors l'édition de sa CLASSE. Sans elle, on ne saurait pas distinguer « 5e » de « pas d'avis » — et une fiche
## muette serait figée en 5e au lieu de suivre une classe passée en 4e.
## ⚠️ NE JAMAIS LIRE CE CHAMP DIRECTEMENT : passer par `get_edition()`, sans quoi la sentinelle voyage dans les
## calculs. Les deux fiches du bestiaire Wizardry qui déclarent leur édition (3e et 4e) montrent l'usage.
@export var edition: int = EDITION_SELON_LA_CLASSE
## ⭐⭐⭐⭐⭐ CE QUE CETTE FICHE AJOUTE À SON ATTAQUE, EN PLUS DE LA TABLE DE SA CLASSE (5 janv. 2027).
## Même contrat que `scaling_dd` : la FICHE parle si elle NOMME, et c'est sa CLASSE qui parle sinon — le vide
## (le défaut) ne dit donc rien de plus. Une créature d'une autre édition que sa classe, ou un monstre qui suit
## une règle à lui, l'écrit ICI. Voir `get_terme_attaque` et `get_terme_edition`.
@export var terme_attaque: String = ""
## Les sauvegardes MAÎTRISÉES de la créature (5e : deux seulement, celles de sa classe). Elles
## reçoivent le bonus de maîtrise de l'édition ; les autres n'ont que la table `sauvegardes`.
@export var sauvegardes_maitrisees: Array[String] = []
## ⭐⭐⭐⭐⭐ QUELLE CARACTÉRISTIQUE PORTE CHACUNE DE CES SAUVEGARDES — **POUR LES CRÉATURES VENUES D'UN CLASSEUR**
## (un monstre importé). La règle qui la lit est dans `get_part_de_caracteristique_de_sauvegarde`.
##
## ⚠️⚠️ À QUOI ÇA SERT : un compendium de 5e écrit un jet par CARACTÉRISTIQUE (« Str +19, Dex +9, Wis +17 ») et ne
## connaît ni Vigueur, ni Réflexes, ni Volonté. Nos trois sauvegardes, elles, prennent la MEILLEURE de deux
## caractéristiques (voir `GameConstants.CARACTERISTIQUES_DE_SAUVEGARDE`). Sans ce champ, une sauvegarde maîtrisée
## n'aurait que deux façons de coller à son compendium, et les deux sont mauvaises : écrire le nombre à la main
## dans `vigueur`/`reflexe`/`volonte` (figé, et faux dès que la caractéristique ou le niveau bouge), ou accepter
## que le `max()` choisisse l'autre caractéristique — mesuré sur Tiamat, dont la Dextérité vaut +0 et l'Intelligence
## +8 : la sauvegarde de Réflexes donnait +17 au lieu des **+9** de son compendium.
##
## LA RÈGLE : quand une sauvegarde est MAÎTRISÉE (`sauvegardes_maitrisees`) et que ce champ nomme l'une de ses deux
## caractéristiques, c'est ELLE qui donne la part. Le compendium disait « Dextérité », la Dextérité l'emporte, même
## si l'Intelligence est plus forte. Les caractéristiques ABSENTES d'ici ne comptent pas pour une sauvegarde
## maîtrisée — c'est exactement ce que dit le compendium, qui n'écrit pas les jets qu'il ne maîtrise pas. Une
## sauvegarde NON maîtrisée, elle, garde la meilleure des deux : comme tout le monde.
##
## ⚠️ LES TROIS CHAMPS `vigueur`/`reflexe`/`volonte` NE PORTENT DONC QUE L'ÉCART, jamais le total : ils valent **0**
## quand le compendium suit sa propre formule (« Dex +9 » = Dextérité +0 plus une maîtrise de +9), et gardent le
## petit reste quand il ne la suit pas — Imix écrit « Con +13 » là où sa Constitution et sa maîtrise n'en donnent
## que 12, et son `vigueur` vaut donc +1. C'est la même écriture que le socle de la CA (voir `classe_armure`).
##
## ⭐ ON LA REMPLIT AVEC LES SIX CARACTÉRISTIQUES DU d20 (`GameConstants.STATS_SYSTEME_D20`) : « force »,
## « dexterite », « constitution », « intelligence », « sagesse », « chance ». ⚠️ UN HÉROS LA LAISSE VIDE : c'est
## `sauvegardes_maitrisees` que sa classe lui pose (voir `appliquer_definition_classe`), et sa part vient de la
## meilleure de ses deux caractéristiques.
@export var caracteristiques_maitrisees: Array[String] = []
## Le DEGRÉ de maîtrise par compétence : 0.0 = aucune, 0.5 = à demi, 1.0 = maîtrise, 2.0 = expertise
## (les quatre états de la 5e édition). La 4e considère toute compétence écrite comme maîtrisée, la
## 5e lit ce degré, et la 3e paie ses compétences en POINTS — le champ n'est donc lu que par la 5e.
##
## ⭐ FORME : `{ String: float }`
##    • CLÉ — l'identifiant de la compétence, tel qu'il est écrit dans `GameConstants.COMPETENCES`
##      (« perception », « crochetage », « investigation »…).
##    • VALEUR — le degré, un float : `0.0` aucune, `0.5` à demi, `1.0` maîtrise, `2.0` expertise.
##    • Exemple : `{ "perception": 1.0, "discretion": 2.0 }`
@export var degres_competences: Dictionary[String, float] = {}
## ⭐⭐⭐⭐⭐ LES COMPÉTENCES QU'UN KIT A APPRISES — le PASSÉ, pour l'instant (6 janv. 2027).
##
## C'est le pendant de `bonus_competences_kits` pour les DEGRÉS : ce que la classe, la race et le background
## AJOUTENT aux compétences, sans que ce soit un choix du joueur ni une dépense de points.
##
## ⚠️⚠️ POURQUOI ELLE EST À PART DE `degres_competences`, ET NON DEDANS — deux raisons, toutes deux mesurables :
##   • `get_competences_maitrisees()` compte les degrés écrits dans `degres_competences` pour savoir combien de
##     choix la CLASSE a déjà consommés. Un savoir de passé qui s'y rangerait mangerait un des deux choix d'un
##     mage ou d'un voleur, alors que la 5e les accorde EN PLUS ;
##   • et un degré s'efface (décocher, `definir_degre_competence(cle, 0.0)`), un passé ne s'efface pas : celui-là
##     reste, et l'écran le montre coché sans le rendre cliquable.
##
## ⭐ FORME : `Array[String]`, en identifiants NORMALISÉS (`GameConstants.competence_principale`) — « desamorcage »
## s'écrit « crochetage », comme partout ailleurs pour les compétences.
##
## ⚠️ ELLE EST SAUVEGARDÉE (comme `bonus_competences_kits`) : c'est elle qui dit que la maîtrise vient d'un kit et
## non d'un choix, et une fiche rechargée doit pouvoir répondre la même chose qu'une fiche fraîche.
@export var maitrises_des_kits: Array[String] = []

@export_group("Attaque naturelle")
## Les DÉGÂTS de l'attaque NATURELLE de la créature (« 1d2 »), celle qui frappe quand aucune arme n'est tenue.
@export var degats: String = "1d2"
## Le TYPE de ces dégâts (`GameConstants.TypeDegats` — contondant par défaut, comme une morsure ou un coup de poing).
@export var type_effet: GameConstants.TypeDegats = GameConstants.TypeDegats.CONTONDANT
## La PORTÉE de cette attaque naturelle, en cases : 1 = mêlée, plus de 1 = à distance.
@export var portee: int = 1 # 1 = Mêlée, >1 = Distance/Ligne arrière
## État infligé par l'attaque NATURELLE de la fiche (voir degats/type_effet), quand elle n'a
## pas d'arme : le venin d'un rat malade, une morsure qui saigne. Avec une arme, c'est
## FicheItem.statut_inflige qui parle. Même vocabulaire que `EffetCapacite.statuts_infliges`.
@export var statut_inflige: String = ""
## ⭐⭐ LE NIVEAU D'EFFET DE CET ÉTAT (voir EffetCapacite.formule_effective) : le venin d'un rat n'est
## pas celui d'un serpent, même catalogue d'état. 0 = aucun niveau, comme partout.
@export var niveau_effet: int = 0
## Tenue à deux mains d'une arme versatile (ignoré pour les autres armes).
## Se bascule avec definir_tenue_deux_mains() : c'est un état de combat, pas une donnée d'objet.
@export var tenue_deux_mains: bool = false

## ⭐⭐⭐ L'ANIMATION DE L'ATTAQUE PAR DÉFAUT, une par écran (16 déc. 2026, demande de l'auteur : « oui tu peux
## l'ajouter pour les attaques par défaut au cas où »). C'est le geste de la CRÉATURE elle-même quand aucune arme
## ne frappe : les griffes d'un loup, les crocs d'un rat, un coup de queue, un crachat — et pour un héros, le coup
## de poing de qui a les mains vides.
##
## ⚠️⚠️ DEUX CHAMPS PARCE QU'IL Y A DEUX ÉCRANS, comme pour les objets et les capacités : le combat classique
## aligne des portraits dans un couloir, le tactique pose des sprites sur une grille de cases. Une même morsure ne
## se pose ni au même endroit, ni à la même échelle.
##
## ⚠️ ELLE PARLE **À DÉFAUT**, et c'est le sens de « attaque par défaut » : quand une arme est tenue, c'est ELLE qui
## frappe, donc c'est son animation qui se joue (FicheItem.anim_standard / anim_tactical). C'est exactement la
## lecture de `portee` juste au-dessus — l'arme décide, la créature parle à défaut — et celle de `_portee_de` dans
## l'écran tactique. Une seule règle, deux endroits qui la lisent.
##
## ⭐⭐ ELLES SONT LUES DEPUIS — ce commentaire annonçait le contraire (« rien ne les lit encore »), et c'est faux
## aujourd'hui : l'écran tactique les lit À CHAQUE COUP (`combat_tactical.gd`, `_l_animation_d_un_coup` —
## l'arme tenue d'abord, `anim_tactical` de la créature à défaut), et `FicheItem.anim_tactical` suit le même
## chemin. ⚠️ Un champ vide ne joue rien : c'est ce qui rend le branchement sans risque pour tout l'existant.
@export var anim_standard: PackedScene = null
## L'animation de l'attaque par défaut POUR L'ÉCRAN TACTIQUE — l'autre écran a la sienne (`anim_standard`), parce qu'un sprite de grille ne se pose pas comme un portrait de couloir (voir le commentaire ci-dessus).
@export var anim_tactical: PackedScene = null

@export_group("Magie & Capacités")
## Le nombre d'EMPLACEMENTS DE SORTS, un par niveau de sort (index 0 = niveau 1) : le maximum, l'autre tableau dit ce qu'il en reste.
@export var spell_slots_max: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
## Les emplacements de sorts QUI RESTENT, un par niveau de sort (voir `spell_slots_max` juste au-dessus).
@export var spell_slots_actuels: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
## LES CAPACITÉS INNÉES de la créature : celles qu'elle peut lancer sans grimoire ni préparation (les pouvoirs d'un monstre). ⚠️ Leur régime — à volonté, par rencontre, par jour — vient du COÛT de chaque capacité (`FicheCapacite.cost`), jamais d'un champ ici.
@export var capacites_innées: Array[FicheCapacite] = []
## LES CHOIX QUE LA MONTÉE DE NIVEAU A OUVERTS et que le joueur n'a pas encore faits, une entrée
## par choix : { "type": "don" | "sort", "nombre": 2, "niveau": 4, "candidats": ["id", …] }.
##
## ⭐ FORME (une entrée par choix, chacune un Dictionary) :
##    `{ "type": String, "nombre": int, "niveau": int, "candidats": Array[String] }`
##    • « type » — « don » ou « sort » ; « nombre » — combien il en reste à choisir ;
##    • « niveau » — le niveau qui a ouvert le choix ; « candidats » — les identifiants proposés.
##
## ⚠️ Les candidats sont FIGÉS au moment de la montée : une classe retouchée en cours de partie ne
## doit pas changer une liste déjà ouverte sous les yeux du joueur. C'est une donnée de la fiche,
## donc elle voyage dans la sauvegarde (voir SaveData.guilde_personnages).
@export var choix_en_attente: Array = []
## LE GRIMOIRE du personnage : les sorts qu'il a appris et écrits — à ne pas confondre avec sa préparation du jour (`sorts_a_preparer`).
@export var grimoire_sorts: Array[FicheCapacite] = []
## ⭐⭐⭐ QUAND CE PERSONNAGE POURRA RÉESSAYER UN SORT QU'IL A RATÉ (voir Parchemins, et
## `GameConstants.DELAI_REESSAI_PARCHEMIN_HEURES`) : quand le réglage « un parchemin raté survit » est actif,
## un échec de recopie épargne l'objet, mais le même SORT ne se retente pas avant le délai.
##
## ⚠️⚠️ C'EST UNE DONNÉE D'INSTANCE, et c'est voulu : la RÈGLE ne retient rien (elle relit cette fiche), et
## deux personnages qui étudient le même sort ont chacun leur attente. Elle voyage donc dans la sauvegarde avec
## la fiche, comme le grimoire.
##
## ⭐ FORME : `{ String: float }`
##    • CLÉ — l'identifiant du sort (comme `usages_max_capacites`, ex. « fireball ») ;
##    • VALEUR — les minutes totales (`TempsJeu.get_minutes_totales()`) à partir desquelles on peut retenter.
@export var reessais_de_parchemin: Dictionary[String, float] = {}
## ⭐⭐⭐⭐⭐ LES SORTS QU'UN PARCHEMIN A APPRIS (6 janv. 2027, retour de l'auteur : « en prenant le "total" de
## sorts connus, le mage peut aussi apprendre depuis des parchemins et ces sorts-là ne doivent pas être
## considérés dans ce "total" »).
##
## Ce que la CLASSE demande est un compte de ce qu'ELLE fait apprendre ; ce qu'une RECOPIE ajoute est un EXTRA,
## payé par l'étude d'un objet. Les deux se rangent au même endroit — le grimoire — et seul ce champ dit d'où
## vient chacun : `apprendre_sort` est la porte de la recopie (voir Parchemins.recopier, son unique appelant),
## `apprendre_capacite` celle de la classe et de ses choix.
##
## ⭐ FORME : `Array[String]` — les IDENTIFIANTS des sorts recopiés (mêmes clés que `reessais_de_parchemin`).
## ⚠️⚠️ C'EST UNE DONNÉE D'INSTANCE, et c'est voulu : deux mages qui recopient le même parchemin ont chacun la
## leur, et elle voyage dans la sauvegarde avec la fiche, comme le grimoire. ⚠️ Un sort appris ainsi reste un
## EXTRA toute sa vie : la liste de sa classe et ses choix ne le reprennent pas, puisque le personnage le
## connaît déjà (voir FicheEntite.get_nb_sorts_connus).
@export var sorts_de_parchemin: Array[String] = []
## Nombre d'usages propre à CETTE fiche pour une capacité limitée (identifiant → nombre).
## Le classeur d'origine donne ce nombre par MONSTRE, pour des pouvoirs partagés : il ne peut
## donc pas vivre sur la capacité. Vide, c'est `FicheCapacite.usages_max` qui décide.
##
## ⭐ FORME : `{ String: int }`
##    • CLÉ — l'identifiant de la capacité (celui du catalogue, ex. « fireball »).
##    • VALEUR — le nombre d'usages, un int (au moins 1).
##    • Exemple : `{ "fireball": 3, "heal": 1 }`
@export var usages_max_capacites: Dictionary[String, int] = {}
## Le SYSTÈME DE COÛT que cette fiche impose à une capacité PARTAGÉE (identifiant → AbilityCost).
##
## Le MÊME « boule de feu » se paie en emplacement pour un magicien, se lance à volonté pour un pit
## fiend, et s'épuise en trois usages par jour pour un autre : le pouvoir est identique, seule la
## MÉCANIQUE change selon QUI le lance. Sans cette surcharge, il faudrait une ressource de boule de
## feu par usage, et le catalogue se remplirait de doublons d'un même sort.
##
## Vide — ou sans entrée pour la capacité — c'est `FicheCapacite.cost` qui décide. Le NOMBRE d'usages
## d'une capacité limitée a son propre dictionnaire, juste au-dessus.
##
## ⭐ FORME : `{ String: GameConstants.AbilityCost }`
##    • CLÉ — l'identifiant de la capacité.
##    • VALEUR — son mode de paiement : `MANA` (des MP), `STAMINA` (des SP), `SLOTS` (un emplacement
##      de sort), `ENCOUNTER` (N usages par rencontre) ou `DAILY` (N usages par jour) — c'est
##      l'énuméré `GameConstants.AbilityCost`.
##    • Exemple : `{ "fireball": GameConstants.AbilityCost.SLOTS }`
@export var cout_capacites: Dictionary[String, int] = {}
## Les capacités que CETTE fiche compte comme une ATTAQUE DE BASE (identifiant → true/false), quand le
## drapeau de la capacité ne suffit pas.
##
## ⚠️ Un pouvoir est PARTAGÉ par tout un catalogue — le « Attack » du classeur d'origine sert
## soixante-neuf monstres — donc le marquer sur sa ressource en ferait l'attaque de base de tous ses
## porteurs. Or c'est le classeur qui dit, monstre par monstre, lequel frappe avec : la surcharge vit
## ici, comme celle du coût juste au-dessus.
##
## La VALEUR compte : `true` l'ajoute, `false` la RETIRE (la capacité se lance alors comme un pouvoir
## ordinaire). Une entrée absente laisse `FicheCapacite.basic_attack` décider.
##
## ⭐ FORME : `{ String: bool }`
##    • CLÉ — l'identifiant de la capacité.
##    • VALEUR — `true` (c'est une attaque de base pour CETTE fiche) ou `false` (ce n'en est pas une).
##    • Exemple : `{ "bite": true, "fire_breath": false }`
@export var attaque_de_base_capacites: Dictionary[String, bool] = {}
## Vrai pour un lanceur qui doit PRÉPARER ses sorts (magicien, prêtre à l'ancienne) :
## un sort du grimoire ne peut être lancé que s'il a été mémorisé au camp. Faux
## (sorcier, ensorceleur), tous les sorts connus sont lançables tant qu'il reste
## un emplacement du bon niveau. Même mécanique derrière, un booléen devant.
@export var memorisation_requise: bool = false
## Sorts préparés pour la sortie en cours (voir memoriser() / est_memorise())
@export var sorts_memorises: Array[FicheCapacite] = []
## ⭐⭐⭐ LA PRÉPARATION EN ATTENTE : LA LISTE QUE LE PROCHAIN REPOS APPLIQUERA.
##
## Demande de l'auteur, 10 déc. 2026 : « quand je prépare mes sorts ils sont préparés immédiatement alors
## qu'ils ne devraient l'être qu'à mon prochain repos. De même si je modifie mes sorts préparés ils ne doivent
## changer qu'une fois reposé (le préciser) ».
##
## ⚠️⚠️ DEUX LISTES, ET C'EST TOUT L'INTÉRÊT : `sorts_memorises` est ce qui part AUJOURD'HUI — l'incantation
## ne lit que lui (voir est_memorise), `sorts_a_preparer` est ce qui partira APRÈS LA NUIT. Le joueur écrit
## donc sa liste tranquillement (au camp, à l'auberge, à la taverne), et elle prend effet quand il dort.
##
## ⚠️ `preparation_en_attente` DIT S'IL Y A QUELQUE CHOSE À APPLIQUER : une liste à venir VIDE et sans ce
## drapeau veut dire « ne touche à rien » (le cas de tout le monde au départ), là où un joueur qui a vidé sa
## liste a bien le droit de ne plus rien préparer. C'est la seule raison d'être du booléen : sans lui, les deux
## cas seraient indiscernables.
@export var sorts_a_preparer: Array[FicheCapacite] = []
## Y a-t-il une PRÉPARATION à appliquer ? ⚠️ C'est la seule raison d'être de ce booléen : sans lui, « rien à préparer » et « le joueur a vidé sa liste » seraient indiscernables (voir le commentaire juste au-dessus).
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
## BONUS de compétence — plus des pourcentages. Un test se joue « d20 + modificateur de
## caractéristique + bonus contre une difficulté cible » : c'est ReglesD20.resoudre_competence()
## qui décide quelle caractéristique va avec quelle compétence, et ReglesD100 qui convertit ces
## mêmes bonus en seuil de pourcentage. Un bonus peut être négatif.
@export var crochetage: int = 0       # Pour ouvrir les coffres et les serrures
## Le bonus de la compétence DÉSAMORÇAGE (repérer et désamorcer les pièges) — un bonus chiffré, qui peut être négatif.
@export var desamorcage: int = 0      # Pour repérer et désamorcer les pièges
## Le bonus de la compétence PERCEPTION (les passages secrets, et ce qui se cache en général).
@export var perception: int = 0       # Pour les passages secrets, et ce qui se cache en général
## ⭐ LES HUIT AUTRES compétences de la liste commune (GameConstants.COMPETENCES). Mêmes règles
## que les trois du dessus : la classe et la race y versent des bonus FIXES, et la progression
## (les points de la 3e, le degré de la 4e/5e) s'y ajoute par-dessus.
##
## ⚠️ « Crochetage » et « Désamorçage » sont DEUX champs pour UNE compétence : deux gestes, un
## même savoir (voir GameConstants.COMPETENCES). Leurs bonus fixes restent distincts — le classeur
## donne au nain une main plus sûre sur les pièges qu'un halfelin — mais leur progression est
## commune : qui apprend à crocheter apprend à désamorcer.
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

## ⭐ LES POINTS investis dans chaque compétence — c'est la progression de la 3e édition
## (identifiant de compétence → rang). La 4e et la 5e ne s'en servent pas : elles lisent le DEGRÉ
## (degres_competences). Les deux dictionnaires sont donc complémentaires, jamais concurrents.
##
## ⭐ FORME : `{ String: int }`
##    • CLÉ — l'identifiant de la compétence (voir `GameConstants.COMPETENCES`).
##    • VALEUR — le nombre de POINTS investis, un int (le « rang » de la 3e édition).
##    • Exemple : `{ "perception": 4, "crochetage": 2 }`
@export var rangs_competences: Dictionary[String, int] = {}

## Les compétences que le moteur sait lire (l'ordre est celui de l'affichage).
## ⚠️ Elle doit correspondre EXACTEMENT au catalogue GameConstants.COMPETENCES (un test le
## vérifie) : c'est la liste des noms que get_bonus_competence accepte.
const COMPETENCES_CONNUES: Array[String] = [
	"athletisme", "acrobaties", "crochetage", "desamorcage", "discretion", "investigation",
	"connaissances", "medecine", "perception", "survie", "personnalite",
]

## Apport de la CLASSE et de la RACE dans chaque compétence, tel qu'il a été appliqué la
## dernière fois. C'est ce qui permet d'appliquer par ÉCART : rappeler la répartition
## (création, montée de niveau) ne cumule donc jamais deux fois, et un
## bonus ajusté à la main sur la fiche est conservé.
##
## ⭐ FORME : `{ String: int }`
##    • CLÉ — l'identifiant de la compétence.
##    • VALEUR — le bonus que la classe et la race ont apporté, un int (peut être négatif).
##    • Exemple : `{ "perception": 1, "desamorcage": 2 }`
##    ⚠️ C'est une MÉMOIRE de ce qui a déjà été appliqué, pas une donnée à écrire à la main : c'est ce
##    qui permet à `appliquer_competences_de_naissance()` de ne jamais compter deux fois le même apport.
##    ⚠️ Son NOM garde le mot « kits » de l'époque où un réglage de partie décidait : ce nom est écrit
##    dans les sauvegardes, on ne le renomme donc pas.
@export var bonus_competences_kits: Dictionary[String, int] = {}

## ⭐⭐⭐ LA PÉNALITÉ D'ARMURE QUE LE PERSONNAGE PORTE (demande de l'auteur, 7 déc. 2026) : la somme des
## `penalite_armure` des objets ÉQUIPÉS — une armure encombrante gêne, ce qu'on a dans le sac non.
func get_penalite_armure() -> int:
	var total := 0
	for objet: FicheItem in equipement.values():
		if objet != null:
			total += objet.penalite_armure
	return total


## ⭐⭐⭐ LA RÉSISTANCE AU COUP CRITIQUE DE CETTE FICHE, EN POUR CENT (21 déc. 2026 — demande de l'auteur).
##
## DEUX SOURCES, ADDITIONNÉES PUIS PLAFONNÉES À 100 : les OBJETS ÉQUIPÉS (`FicheItem.resistance_critique` — une
## armure qui encaisse mieux les coups bien placés) et les EFFETS QUI S'APPLIQUENT (`EffetCapacite.
## resistance_critique`, qu'ils soient PORTÉS comme état ou venus d'une capacité PASSIVE — c'est ainsi qu'un don,
## une classe ou un sort l'accordent).
##
## ⚠️ 100 VEUT DIRE « PLUS JAMAIS DE CRITIQUE », PAS « INSAISISSABLE » : un critique annulé reste un coup qui
## touche, avec ses dégâts normaux.
##
## ⚠️ AUCUN DÉ N'EST TIRÉ ICI : la fonction ne fait que lire des fiches. C'est la RÈGLE qui tire, et seulement
## quand ce total n'est pas nul (voir ReglesD20, « le critique est-il annulé »).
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


## ⭐⭐⭐ LE BONUS DE SAUVEGARDE QUE CETTE FICHE TIRE DE SES OBJETS, DE SA CLASSE ET DE SA RACE, CONTRE CES TYPES-LÀ
## (21 déc. 2026 — demande de l'auteur : « un champ dans les classes/objets et effets » ; forme en DICTIONNAIRE le
## 25 déc. 2026). C'est le pendant « fiche » du bonus conditionnel des effets : la règle du jet additionne les deux (voir
## `ReglesD20.bonus_de_sauvegarde_contre`).
##
## ⚠️⚠️ LES TROIS PARLENT LA MÊME LANGUE, ET C'EST `ReglesD20.le_bonus_contre_types` QUI LA JUGE : chaque clé d'un
## dictionnaire porte SON montant, et elle est comparée aux types subis en minuscules, sans espaces autour. Chacun peut
## donc donner +2 sur un type et -1 sur un autre.
##
## ⚠️ UNE SEULE CLASSE PAR PERSONNAGE aujourd'hui (`get_definition_classe`) et une seule race (`get_definition_race`),
## donc rien à empiler de ce côté-là ; et un objet rangé au sac ne compte pas, seul l'équipement parle.
func get_bonus_de_sauvegarde_contre(types: Array[String]) -> int:
	var total := 0
	for objet: FicheItem in equipement.values():
		if objet == null:
			continue
		total += ReglesD20.le_bonus_contre_types(objet.bonus_sauvegarde_contre, types)
	# ⭐⭐⭐⭐⭐ ET LA CLASSE PARLE COMME LES OBJETS, PUIS LA RACE PARLE COMME LA CLASSE (25 déc. 2026 — le couple
	# « bonus sauvegarde contre » + ses types manquait à la définition de race) : les TROIS dictionnaires s'ADDITIONNENT,
	# donc un elfe dont la classe protège aussi des charmes reçoit les deux — comme un anneau s'ajoute à une classe.
	# ⚠️ Aucun dé : ce sont des entiers de fiche, et un dictionnaire vide rend 0 sans rien dire.
	var def_classe := get_definition_classe()
	if def_classe != null:
		total += ReglesD20.le_bonus_contre_types(def_classe.bonus_sauvegarde_contre, types)
	var def_race := get_definition_race()
	if def_race != null:
		total += ReglesD20.le_bonus_contre_types(def_race.bonus_sauvegarde_contre, types)
	return total


## ⭐⭐⭐⭐⭐ LE BONUS DE CLASSE D'ARMURE CONTRE CERTAINS TYPES D'EFFET OU DE DÉGÂTS (13 janv. 2027) : le pendant « CA »
## de `get_bonus_de_sauvegarde_contre`. Seuls les OBJETS ÉQUIPÉS en portent aujourd'hui — la fiche lit leur
## `bonus_classe_armure_contre` avec la MÊME comparaison de types (`ReglesD20.le_bonus_contre_types`), qui joint les
## types de l'attaque subie (`ReglesCombat.types_de_la_capacite` ou le type de l'arme).
func get_bonus_de_classe_armure_contre(types: Array[String]) -> int:
	var total := 0
	for objet: FicheItem in equipement.values():
		if objet == null:
			continue
		total += ReglesD20.le_bonus_contre_types(objet.bonus_classe_armure_contre, types)
	return total


## ⭐⭐⭐⭐⭐ LES QUATRE BONUS D'OBJET « CONTRE UN TYPE D'ENTITÉ » (13 janv. 2027) : chacun lit le dictionnaire de
## même nom sur l'équipement porté, et compare sa clé au type fourni par la règle unique
## `GameConstants.type_entite_correspond` (`ALL` des deux côtés laisse passer). Aucun dé, aucune donnée du catalogue.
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


## ⭐⭐⭐ CE QUE LA PÉNALITÉ D'ARMURE RETIRE À CETTE COMPÉTENCE : zéro si elle ne se joue pas sur la DEXTÉRITÉ,
## la pénalité portée sinon. ⚠️ La question se pose au CATALOGUE (GameConstants.COMPETENCES) : acrobaties,
## discrétion et crochetage/désamorçage répondent oui aujourd'hui, et une compétence ajoutée demain — ou
## déplacée d'une caractéristique à une autre — suivra toute seule.
func get_penalite_competence(competence: String) -> int:
	if not GameConstants.competence_utilise_la_dexterite(competence):
		return 0
	return get_penalite_armure()


## Bonus de compétence d'une compétence nommée ("perception", "desamorcage", "crochetage").
## Point UNIQUE de lecture : le moteur ne connaît pas les champs, il demande le bonus.
##
## ⚠️ Il rend le TOTAL, pas le champ : les apports des objets, des états et des DONS s'ajoutent,
## exactement comme pour une caractéristique (voir get_stat_totale). C'est ce qui fait qu'un don
## « Crochetage +2 » compte VRAIMENT en jeu — la fouille, les serrures et les pièges passent tous
## par ici — et pas seulement sur la fiche.
##
## ⭐⭐⭐ ET C'EST ICI, ET NULLE PART AILLEURS, QUE SE RETRANCHE LA PÉNALITÉ D'ARMURE (demande de l'auteur :
## « cette valeur se retranche aux tests de compétence utilisant la dextérité »). Ce point est le SEUL par
## lequel passent les tests de compétence des DEUX systèmes (ReglesD20.resoudre_competence et
## ReglesD100.seuil_competence), la fouille, les serrures, les pièges et le choix du spécialiste d'un groupe :
## une armure encombrante gêne donc partout d'un seul coup — et nulle part deux fois.
func get_bonus_competence(competence: String) -> int:
	if not COMPETENCES_CONNUES.has(competence):
		return 0
	return get_stat_totale(competence) - get_penalite_competence(competence)


## ⭐ LE BONUS QU'UN JOUEUR LIT SUR SA FICHE — celui qu'il jettera vraiment.
##
## En d20, un test de compétence vaut « 1d20 + modificateur de la CARACTÉRISTIQUE + le bonus de la
## compétence » (voir ReglesD20.resoudre_competence) : c'est cette SOMME que le joueur appelle
## « mon Athlétisme +4 », et c'est elle qu'il faut lui montrer. Le champ de la fiche, lui, ne porte
## que la PART de la compétence (le rang de la 3e, le degré de la 4e/5e, un don, la race) : les deux
## se lisent donc ensemble, ici et nulle part ailleurs.
##
## En d100, la feuille du classeur donne le bonus d'un bloc et le modificateur d'Agilité s'ajoute au
## moment du jet, commun à toutes les compétences : la fiche rend alors son champ tel quel.
##
## ⚠️ C'est un total d'AFFICHAGE : get_bonus_competence() reste la part de la compétence, et c'est
## elle que les règles additionnent à la caractéristique. Mettre le modificateur des deux côtés le
## compterait deux fois.
func get_total_competence(competence: String) -> int:
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		return get_bonus_competence(competence)
	return get_bonus_competence(competence) + get_modificateur(
		GameConstants.get_stat_caracteristique_competence(competence)
	)


## Le petit mot qui explique d'OÙ vient le total ci-dessus : « FOR +4 ». Vide quand la
## caractéristique n'apporte rien (un modificateur nul n'apprend rien) et hors du d20, où le
## classeur donne le bonus d'un bloc — c'est le pendant de get_marque_competence, qui explique la
## part de la COMPÉTENCE.
func get_explication_competence(competence: String) -> String:
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		return ""
	var nom_stat := GameConstants.get_stat_caracteristique_competence(competence)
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
## C'est le SEUL endroit qui écrit la progression (rangs_competences / degres_competences), et
## c'est la CLASSE qui décide : on ne monte que ce qu'elle enseigne (sa liste
## `competences_de_classe`), et elle seule dit COMBIEN.
##
## Règle de jeu assumée : la 3e du livre laisse monter une compétence hors de sa classe pour
## deux points au lieu d'un. On ne le fait pas — le coût serait le seul endroit du moteur où un
## point n'en vaut pas un autre, et le joueur n'y gagnerait qu'un menu plus long.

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


## LE CHOIX DE LA 4e ET DE LA 5e : combien de compétences la classe laisse maîtriser.
func get_competences_maitrisables() -> int:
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


## ⭐ LES EXPERTISES : le SECOND choix de la 5e, à part de celui des maîtrises.
##
## Le nombre vient de la CLASSE, par niveau (le voleur : une à la création, une seconde au
## niveau 6), et une expertise se choisit PARMI ce qui est déjà maîtrisé — elle double la maîtrise
## (voir get_terme_edition). C'est ce qui permet de n'offrir AUCUN menu de degrés : on coche des
## maîtrises, et l'expertise est un geste de plus, seulement là où la classe en accorde.
func get_expertises_accordees() -> int:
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


## Fixe le degré d'une compétence : 0.5 = à demi, 1.0 = maîtrise, 2.0 = expertise (5e ; la 4e
## n'en connaît qu'un seul, « entraînée », auquel elle donne un bonus fixe).
## Refusé hors de la liste de la classe, et refusé au-delà du nombre de choix autorisé — mettre
## à zéro reste toujours permis, c'est ainsi qu'on se ravise.
##
## ⚠️ C'est le point d'écriture BAS NIVEAU, et il reste permissif (les règles du moteur, un don,
## une sauvegarde) : un ÉCRAN ne s'en sert que pour cocher et décocher une MAÎTRISE. Le degré 2.0
## a son propre geste — voir definir_expertise_competence, qui seul connaît les expertises que la
## classe accorde — et la demi-maîtrise ne s'écrit jamais : elle se lit sur la classe.
func definir_degre_competence(competence: String, degre: float) -> bool:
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


## Répartit les bonus de compétence de la CLASSE, de la RACE et du BACKGROUND sur la fiche, PAR ÉCART
## (voir bonus_competences_kits) : les trois s'additionnent, et rappeler cette fonction — la création
## le fait trois fois, une fois par définition — ne double jamais rien.
## Renvoie la phrase de journal de ce qui vient d'être accordé.
##
## ⭐⭐ ELLE EST DONC REJOUABLE, ET C'EST CE QUE LA MONTÉE FAIT (8 déc. 2026, demande de l'auteur) :
## la classe est relue AU NIVEAU COURANT (`get_competence` accepte le niveau), si bien qu'un bonus
## écrit en FORMULE — « 2+niveau/3 » — progresse tout seul, tandis qu'un bonus fixe ne bouge pas
## (l'écart entre les deux niveaux vaut alors 0). La race et le background, eux, ne dépendent pas du
## niveau : ils gardent leur appel sans niveau.
##
## ⚠️⚠️ LA SOMME EST LE POINT IMPORTANT (6 janv. 2027, ajout du background) : c'est l'ÉCART entre la
## somme des TROIS sources et ce qui a déjà été accordé (`bonus_competences_kits`) qui est reposé. Une
## quatrième source, le jour où elle viendra, s'ajoute à cette somme — jamais une porte de plus.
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
			_poser_competence(competence, get_bonus_competence(competence) - ancien + apport)
			bonus_competences_kits[competence] = apport
		if apport != 0:
			apports.append("%s %s" % [competence, GameConstants.formater_modificateur(apport)])
	if not apports.is_empty():
		logs.append("Compétences : " + ", ".join(apports))
	return logs


## ⭐⭐⭐ LE PROFIL DE CARACTÉRISTIQUES DE LA CLASSE, RELU À CE NIVEAU (demande de l'auteur, 8 déc. 2026 :
## « oui tu peux faire ça — ça n'empêche pas d'avoir juste un bonus au niveau 1, mais aussi
## potentiellement d'avoir une progression écrite comme les autres »).
##
## C'est le pendant de `appliquer_competences_de_naissance` pour les caractéristiques : la classe est
## relue AU NIVEAU ATTEINT, et c'est l'ÉCART entre les deux niveaux qui est ajouté à la base.
##
## ⚠️ L'ÉCART, JAMAIS LA VALEUR : une montée ne doit pas écraser ce qu'un objet, un don, la croissance
## ou le joueur y ont mis — c'est déjà la règle des tables d'attaque, juste en dessous dans la montée.
## ⚠️ Pour une classe qui écrit des NOMBRES FIXES — toutes celles d'aujourd'hui — l'écart vaut 0 : cette
## relecture ne change donc RIEN tant qu'une classe n'écrit pas une formule citant `niveau`
## (« 2+niveau/3 » : +3 au niveau 1, +1 à chaque niveau ensuite).
## ⚠️ LA MÊME GARDE QU'À LA CRÉATION : une classe ne rend pas une caractéristique qu'une RACE refuse
## (voir DefinitionRace.sans_caracteristiques) — sans elle, une montée ressusciterait un « esprit ».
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
		logs.append("Caractéristiques de la classe : %s" % ", ".join(changes))
	return logs

@export_group("Monstres")
## Où ce monstre aime se tenir en combat (voir GameConstants.Distance). C'est le placement par
## DÉFAUT : une rencontre qui le tire peut le surcharger (colonne « distanceX » du classeur).
@export var distance: GameConstants.Distance = GameConstants.Distance.CLOSE
## ⭐⭐⭐ LA VITESSE, EN CASES PAR ROUND (préparation d'un mode temps réel, 12 déc. 2026 — demande de l'auteur :
## « une variable pour la vitesse (en cases, sera convertie en pixels via un facteur pour du temps réel) »).
##
## ⚠️ « 0 » VEUT DIRE « JE NE DIS RIEN », comme partout dans ce projet : aucune créature du crawler n'écrit
## cette valeur, et rien ne change donc pour lui. Un jeu en temps réel, lui, la lira par
## `get_pixels_par_seconde()` — et il n'aura qu'à donner un nombre de cases à ses créatures.
@export var vitesse_cases: float = 0.0


## ⭐ LA VITESSE EN PIXELS PAR SECONDE : des cases par round, converties par les DEUX facteurs du jeu (voir
## GameConstants.PIXELS_PAR_CASE et SECONDES_PAR_ROUND, les seuls endroits où l'échelle se règle).
##
## ⚠️ Rend 0 quand aucune vitesse n'est déclarée — ou quand une partie a réglé un round de 0 seconde. Un
## appelant doit traiter ce 0 comme « immobile », jamais comme une erreur.
func get_pixels_par_seconde() -> float:
	if vitesse_cases <= 0.0 or GameConstants.SECONDES_PAR_ROUND <= 0.0:
		return 0.0
	return GameConstants.pixels_de_cases(vitesse_cases) / GameConstants.SECONDES_PAR_ROUND


## ⭐⭐ COMBIEN DE CASES CETTE CRÉATURE PARCOURT DANS SON TOUR — la lecture que fait le plateau tactique
## (voir ReglesTactiques.points_de_mouvement), et la SEULE à lire : on ne prend pas le champ nu.
##
## Trois choses, dans cet ordre : sa `vitesse_cases` si elle en déclare une, sinon la valeur de départ du jeu
## (« 0 » veut dire « je ne dis rien », comme partout), PLUS ce que ses objets, dons et ÉTATS y ajoutent —
## c'est ainsi que « Hâte » allonge le pas (demande de l'auteur, 17 déc. 2026).
##
## ⚠️ ON N'AJOUTE PAS UNE CASE ET DEMIE : le total est un entier de cases, comme le déplacement du plateau.
##
## ⭐⭐⭐ TROIS SOURCES, DANS CET ORDRE (21 déc. 2026, demande de l'auteur : « ajoute aux définitions de race la variable
## deplacement_base […] aux définitions de classe un modificateur_déplacement […] et la même variable aux ficheItem ») :
##   1. LA BASE — la fiche si elle en déclare une, sinon SA RACE (`DefinitionRace.deplacement_base`, 6 par défaut) ;
##   2. LE MODIFICATEUR DE SA CLASSE (`DefinitionClasse.modificateur_deplacement`), pour celles qui marchent plus vite
##      ou plus lentement que les autres ;
##   3. ET CE QUE LE RESTE Y AJOUTE — les OBJETS et les EFFETS —, par `get_stat_totale("vitesse_cases")` : le bonus
##      d'un objet entre par `_bonus_d_un_objet`, et un ÉTAT par `boost->vitesse_cases` (« Hâte » allonge le pas).
##
## ⚠️ LA RACE ET LA CLASSE SE LISENT EN DIRECT sur leur définition, jamais recopiées sur la fiche : retoucher l'un de
## ces fichiers profite AUSSI aux personnages déjà créés — c'est la règle des immunités d'une race.
func get_vitesse_cases_totale() -> int:
	var base := int(vitesse_cases) if vitesse_cases > 0.0 else _deplacement_de_la_race()
	return maxi(0, base + _modificateur_de_deplacement_de_la_classe() + get_stat_totale("vitesse_cases"))


## ⭐⭐⭐ LA BASE DE DÉPLACEMENT DE SA RACE (`DefinitionRace.deplacement_base`), ou le pas de départ du jeu quand elle n'en
## dit rien : « 0 » veut dire « je ne dis rien », comme partout dans ce projet, et `CASES_DE_MOUVEMENT_PAR_DEFAUT` reste
## donc la dernière roue — une fiche SANS race (un monstre bâti à la main) garde le déplacement d'hier.
##
## ⚠️ LUE EN DIRECT (voir `_definition_de_race`, qui garde le cache) : une race retouchée profite aussitôt aux
## personnages déjà créés, et rien n'est recopié à la création.
func _deplacement_de_la_race() -> int:
	var def_race := _definition_de_race()
	if def_race == null or def_race.deplacement_base <= 0:
		return GameConstants.CASES_DE_MOUVEMENT_PAR_DEFAUT
	return def_race.deplacement_base


## ⭐⭐⭐ LE MODIFICATEUR DE DÉPLACEMENT DE SA CLASSE (`DefinitionClasse.modificateur_deplacement`) : les classes qui
## marchent plus vite — ou plus lentement — que les autres. C'est surtout utile au SRPG, où le pas décide des portées.
##
## ⚠️ LUE EN DIRECT, comme celle de la race : retoucher le fichier de la classe profite aussitôt aux personnages déjà
## créés. ⚠️ Un personnage dont la classe n'a pas de définition (un monstre) n'en a pas, et rend donc 0.
func _modificateur_de_deplacement_de_la_classe() -> int:
	var def_classe := get_definition_classe()
	return 0 if def_classe == null else def_classe.modificateur_deplacement
## Ce qu'un monstre laisse derrière lui : son or, et l'objet qu'il laisse parfois.
## L'XP qu'il RAPPORTE est `xp_donnee` — il n'y a pas de doublon ici.
##
## ⭐ DEUX COLONNES DU CLASSEUR, DEUX MÉTIERS DIFFÉRENTS — et c'est la distinction qui compte :
##   • `Drop`     : « or//chance//tirages//table ». C'était pour les tirages **SUR TABLE**, autour
##                  du jeu de rôle. **Le jeu n'en prend que l'OR** (le premier champ), et cet or
##                  TOMBE À CHAQUE FOIS : la « drop chance » ne le concerne pas ;
##   • `GameDrop` : « chance//objet ». C'est LE TRÉSOR DU JEU : **une seule chance, pour UN seul
##                  objet** — c'est la colonne que lisent `chance_de_tresor` et la table.
## ⚠️ Recopier la ligne `Drop` telle quelle ne voulait RIEN dire : le moteur ne la lisait nulle
## part, et les créatures ne laissaient donc jamais ce que le classeur leur donnait.
@export var xp_donnee: int = 25 # XP rapportée par ce monstre lorsqu'il est vaincu
## L'or laissé, en expression de dés (« 3d10+5 ») ou en nombre. ⚠️ Il tombe à CHAQUE victoire : la
## « drop chance » ne le concerne pas. Vide, l'or vient de `fiche_tresor`.
@export var goldvalue: String = "1d6"
## ⭐ SA TABLE PAR DÉFAUT : une `FicheTresor` du catalogue (`res://Resources/Treasures`), partagée
## par toutes les créatures qui la citent. ⚠️ Elle ne sert QUE si la créature n'a pas sa propre table
## ci-dessous — le spécifique prime sur le général.
@export var fiche_tresor: FicheTresor = null
## La chance, EN POUR CENT, que le monstre tire dans sa TABLE (`table_de_tresor`) — colonne
## « GameDrop » du classeur. 0 = jamais (le cas de la plupart des créatures), 100 = à tous les coups.
## ⚠️ Elle ne concerne QUE la table : l'or tombe toujours.
@export_range(0, 100, 1) var chance_de_tresor: int = 100
## Combien de tirages dans la table (« 1d2 », « 3 »…). Au d100, le classeur ne donnait qu'UNE chance
## pour UN objet : sa table n'a donc qu'une entrée, et l'on tire une fois.
@export var tirages_de_tresor: String = "1d1"
## ⭐ LA TABLE DE BUTIN : des ENTRÉES PONDÉRÉES — `{ "item": FicheItem, "poids": int, "qte": String }`,
## la même forme que `TableDonjon.objets_possibles` et `FicheTresor.entrees`.
##
## Le POIDS décide la fréquence : un 30 sort trois fois plus souvent qu'un 10, et **un poids de 0
## écarte l'entrée pour de bon** — c'est la règle des pouvoirs de l'IA (voir
## `IaDeMonstre.tirer_selon_poids`). `qte` est une expression de dés (« 1d3 ») ; sans elle, un
## exemplaire.
##
## ⚠️ Une table d'UNE SEULE entrée est le cas du d100 (la colonne « GameDrop » ne nomme qu'un objet) ;
## un jeu d20 peut en déclarer plusieurs, et c'est là tout l'intérêt de garder une TABLE.
##
## ⭐ FORME (une entrée par objet possible) :
##    `{ "item": FicheItem, "poids": int, "qte": String, "toujours": bool }`
##    • « item » — la ressource `FicheItem` (obligatoire : une entrée sans objet est ignorée) ;
##    • « poids » — un int : la fréquence relative (30 sort trois fois plus souvent qu'un 10) ;
##      **0 = JAMAIS** ;
##    • « qte » — une EXPRESSION de dés en String (« 1 », « 1d3 ») ; absente = un exemplaire ;
##    • « toujours » — un bool : `true` = donnée à CHAQUE fois, sans tirage (la récompense fixe).
##    • Exemple : `{ "item": <FicheItem>, "poids": 30, "qte": "1d3", "toujours": false }`
@export var table_de_tresor: Array[Dictionary] = []
## ⭐⭐⭐ LES TABLES DE BUTIN PONDÉRÉES (préparation, 12 déc. 2026) : le butin « à la Diablo » que l'auteur veut
## pouvoir écrire — ses tables commune, peu commune, rare, épique et légendaire SÉPARÉES, chacune avec ses
## propres taux, plutôt qu'une seule table où tout se mélange.
##
## ⚠️⚠️ LA FORME DES POIDS EST PARTICULIÈRE, et c'est la seule chose à retenir :
##
##     `poids_des_tables[0]`     = le poids de N'AVOIR AUCUNE TABLE
##     `poids_des_tables[1]`     = le poids de `tables_de_tresor[0]`
##     `poids_des_tables[i + 1]` = le poids de `tables_de_tresor[i]`
##
## ⚠️ Il y a donc UN POIDS DE PLUS QUE DE TABLES — c'est ce qui permet d'écrire « une fois sur dix, cette
## créature ne lâche rien du tout ». Une table SANS poids ne tombe JAMAIS (le « poids 0 = jamais » du projet,
## celui des butins), et si AUCUN poids n'est écrit, c'est `fiche_tresor` qui répond : une donnée muette ne
## change rien.
##
## ⭐⭐ LES DEUX LISTES NE SONT LUES QUE PAR `choisir_une_table_de_tresor()` — et c'est justement là que le
## branchement manque : le tirage de butin (`Butin.tirer_butin`) passe par `fiche_tresor` et `table_de_tresor`,
## juste au-dessus, et n'appelle PAS cette fonction. Elles serviront le jour où un butin se tirera par RARETÉ ;
## ce jour-là, c'est `tirer_butin` qu'il faudra brancher, pas ces deux champs.
@export var tables_de_tresor: Array[FicheTresor] = []
## Les poids, UN DE PLUS que les tables : le premier est le poids de n'avoir aucune table (voir ci-dessus).
@export var poids_des_tables: Array[int] = []


## ⭐⭐⭐ LA TABLE DE BUTIN DE CE PERSONNAGE, tirée sur ses poids — `null` quand le sort dit « rien ».
##
## C'est LA question que posera un butin par rareté : elle ne choisit QUE la table, et c'est la table qui sait
## ce qu'elle contient (voir `FicheTresor.tirer_butin`).
##
## ⭐ ELLE A UN REPLI : quand aucune table n'est déclarée — ou bien qu'aucun poids —, elle rend `fiche_tresor`,
## la table par défaut de la créature, déjà là. Un appelant n'a donc qu'UNE question à poser, et les créatures
## d'aujourd'hui répondent sans que rien ne change pour elles.
##
## ⚠️ Le hasard passe par `TableDonjon.tirer_entree_ponderee`, LA règle du hasard du projet. C'est pourquoi
## les entrées à poids nul sont écartées AVANT le tirage : un poids de 0 deviendrait 1 dans cette fonction,
## alors que « 0 = jamais » est la règle des butins.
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
	return TableDonjon.tirer_entree_ponderee(entrees).get("table", null) as FicheTresor


## ==============================================================================
## LE TRÉSOR D'UN MONSTRE (ce qu'il laisse en tombant)
## ==============================================================================

## ⭐ QUI COMMANDE ? La table PROPRE de la créature si elle en a une (`table_de_tresor`), sinon celle
## de sa fiche de butin par défaut (`fiche_tresor`) : **le spécifique prime sur le général**. Et cela
## vaut pour tout le BLOC — les entrées, la CHANCE et les TIRAGES viennent du même endroit : mêler la
## chance d'une créature aux entrées d'une fiche partagée ne voudrait rien dire.
##
## ⚠️ On regarde les entrées TIRABLES : une table dont tous les poids sont à 0 ne compte pas comme
## une table propre, et la fiche par défaut reprend la main.
func a_une_table_propre() -> bool:
	return Butin.a_une_table_propre(table_de_tresor)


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
## ⭐ L'OR TOMBE À CHAQUE FOIS ; seul l'OBJET a une chance. C'est la règle du classeur : sa colonne
## « GameDrop » ne dit qu'une chose — la chance de l'objet — et l'or vient d'ailleurs.
##
## ⚠️ Un objet marqué `droppable = false` n'est jamais rendu : c'est ainsi qu'une fiche reste au
## catalogue sans tomber des monstres.
##
## La même forme que `TableDonjon.tirer_butin()` et `FicheTresor.tirer_butin()` : les butins se
## cumulent sans se connaître.
func tirer_butin() -> Dictionary:
	return Butin.tirer_butin(goldvalue, table_de_tresor, fiche_tresor, chance_de_tresor, tirages_de_tresor)


## Les entrées que l'on peut réellement tirer ici : celles de SA table si elle en a une, sinon celles
## de sa fiche de butin par défaut. Un poids de 0 écarte une entrée pour de bon — le filtre est celui
## du projet (`TableDonjon.get_entrees_tirables`), si bien qu'une table écrite en ligne sur une
## créature se comporte exactement comme une `FicheTresor`.
func get_entrees_tirables() -> Array[Dictionary]:
	return Butin.get_entrees_tirables(table_de_tresor, fiche_tresor)
## ⭐ LA CHANCE DE LANCER UN POUVOIR PLUTÔT QUE D'ATTAQUER, en pourcentage : c'est le « AI-bit » du
## classeur (colonne de la table des monstres). À chaque tour, l'IA tire un d100 ; si le tirage est
## INFÉRIEUR OU ÉGAL à ce nombre, la créature tente un de ses pouvoirs — lequel se tire ensuite au
## POIDS de chacun (voir FicheCapacite.poids_ia) — sinon elle enchaîne ses attaques.
##
##   0   = elle n'en lance jamais (elle peut encore se SOIGNER ou se RENFORCER : ces deux priorités
##         ne passent pas par ce nombre, c'est aussi la règle du classeur) ;
##   100 = elle en lance un dès qu'un pouvoir est disponible ;
##   50  = le défaut du moteur, c'est-à-dire le comportement d'avant ce champ.
##
## ⚠️ Ce n'est PAS une règle de système : en d20 comme en d100, une créature est bavarde ou pas.
@export var ai_bit: int = 50
## Le BAVARDAGE de l'IA, en second : une liste de couples [nom du pouvoir, poids] — la même intention que `ai_bit` (décrit juste au-dessus), pour un pouvoir nommé.
@export var ai_block: Array[Array] = [["",0]] ## Array of ["powername",weight]

## ⭐ L'IA SPÉCIFIQUE DE CETTE CRÉATURE : le nom du patron que le classeur appelle à son tour, tel
## quel — « SC_Zio », « SC_Juza »… (colonne « Script » de sa table des monstres). Vide = IA normale,
## et c'est le cas de TOUS les monstres du projet sauf ceux qui portent un patron (19 dans le
## classeur). Voir Engine/patrons/ia_specifiques.gd : le carrefour, les patrons, et ce qu'ils ont le droit de
## faire sur le combat.
@export var script_ia: String = ""

## ⭐ LES DEUX MÉMOIRES D'UN PATRON : les bits `STATE_SCRIPT_1` (128) et `STATE_SCRIPT_2` (256) du
## classeur. Un patron à phases y range où il en est — « j'ai déjà lancé ma barrière magique », « j'ai
## déjà annoncé ma métamorphose » — et c'est tout ce qu'il a pour se souvenir d'un tour à l'autre.
## ⚠️ Ce ne sont PAS des états du catalogue : pas de durée, pas d'icône, pas de jet pour s'en
## libérer. Et le combat les remet à zéro au début de chaque rencontre (voir
## Combat.remettre_les_usages_a_neuf), comme la routine qui nettoie les états dans le classeur.
@export var script_1: bool = false
## La seconde MÉMOIRE d'un patron (le bit `STATE_SCRIPT_2`) — voir le commentaire juste au-dessus ; `script_1` est l'autre.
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

## ⭐ FORME : `{ GameConstants.SlotType: FicheItem }`
##    • CLÉ — un SLOT de l'énuméré (`GameConstants.SlotType`), écrit par son nom dans l'inspecteur
##      (MAIN_D, MAIN_G, TORSE, TETE, EPAULES, BRAS, MAINS, TAILLE, JAMBES, PIEDS, ANNEAU_G,
##      ANNEAU_D, AMULETTE).
##    • VALEUR — la `FicheItem` équipée, ou `null` quand le slot est vide.
##    ⚠️ C'est le MIROIR des champs `slot_*` ci-dessus : on écrit normalement les `slot_*`, et ce
##    dictionnaire suit tout seul (`_maj_slot`). Le donner en entier à l'inspecteur est ce qui
##    remplit d'un coup la tenue de départ d'un monstre monté à la main.
##
## ⭐⭐⭐⭐⭐ TYPÉ, ET SES CLÉS SE NOMMENT DANS L'INSPECTEUR (25 déc. 2026) : `Dictionary[int, FicheItem]` annonce ses deux
## moitiés, ce qui fait deux choses d'un coup — une valeur qui n'est pas un `FicheItem` est REFUSÉE au moment où on
## l'écrit (avant, un mot y entrait sans rien dire), et le champ des clés propose les QUATORZE slots NOMMÉS (« Tête »,
## « Anneau gauche »…) au lieu de faire taper un chiffre. ⚠️ C'est le RANG de `GameConstants.NOMS_SLOTS` qui est proposé,
## jamais la place du mot dans sa table : un chiffre faux posait une pièce d'armure au mauvais endroit, en silence.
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

## Miroir EXPORTÉ des états : c'est lui qui part dans la sauvegarde. Il est reconstruit
## juste avant l'écriture et relu juste après la lecture (voir synchroniser_etats /
## restaurer_etats, plus bas).
##
## ⭐ FORME (une entrée par état) :
##    `{ "statut": String, "nom": String, "effet": EffetCapacite, "valeur": int, "tours": int }`
##    • « statut » — l'identifiant du catalogue `Statuts` (« poison », « blessing »…), "" si l'état
##      ne vient pas du catalogue ;
##    • « nom » — ce qu'on affiche ;
##    • « effet » — la ressource `EffetCapacite`, ou `null` pour un état du catalogue (on le retrouve
##      alors par son identifiant, donc une retouche d'équilibrage profite aux parties sauvegardées) ;
##    • « valeur » — un int (la force de l'effet) ;
##    • « tours » — un int : les tours restants (voir `GameConstants.PERMANENT` pour « sans fin »).
## `effet` reste vide pour un état du catalogue — on le retrouve par son identifiant, donc
## une retouche d'équilibrage profite aussi aux parties déjà sauvegardées.
@export var etats_sauvegardes: Array[Dictionary] = []

## ⭐ LES PV TEMPORAIRES EN COURS : la liste des EMPRUNTS que la fiche doit rendre (voir
## ajouter_pv_temporaires). Elle est EXPORTÉE telle quelle — une entrée ne porte qu'un nom, un montant
## et un temps, donc rien qui doive se reconstruire depuis un catalogue comme les états.
## Une entrée : { "nom": String, "valeur": int, "tours": int } (PERMANENT = jamais repris).
@export var pv_temporaires: Array[Dictionary] = []

# Usages des capacités à coût ENCOUNTER / DAILY, comptés par capacité.
# ⭐ FORME DES DEUX : { String: int } — Clé = FicheCapacite.get_identifiant() (l'id du sort, ou son
# nom) ; Valeur = les usages QUI RESTENT (int). Ce ne sont pas des données de fiche : elles ne vivent
# que le temps d'une rencontre ou d'une journée de jeu.
# Clé = FicheCapacite.get_identifiant() (l'id du sort, ou son nom).
# Ces compteurs sont remis à zéro au début d'un combat (ENCOUNTER) et au repos (DAILY).
var usages_rencontre: Dictionary = {}
var usages_jour: Dictionary = {}

# ⭐⭐⭐⭐⭐ L'ÉCONOMIE DU TOUR EN COURS (11 janv. 2027) — ce qu'il RESTE des réserves que `actions` et
# `minor_actions` définissent. Ce ne sont pas des données de fiche : elles ne vivent que le temps d'un tour de
# combat, et `ActionsDeCombat.reinitialiser_le_tour` les remet à neuf à l'ouverture de chaque tour.
# `mouvement_utilise` dit qu'une action de MOUVEMENT a déjà consommé le déplacement du tour (le plateau gère
# en plus son budget de cases ; en classique, ce booléen est toute la réserve de mouvement).
var actions_restantes: int = 1
var minor_actions_restantes: int = 1
var mouvement_utilise: bool = false

# FATIGUE : elle monte avec les heures marchées et redescend au repos (voir Fatigue).
# Ses malus ne sont pas écrits ici : ce sont des états actifs posés par Fatigue.rafraichir().
# ⭐ C'EST UNE VALEUR FINE, jamais arrondie par le calcul : un pas de donjon vaut 0,17 point, et
# c'est leur SOMME qui compte (trente pas = une heure = 5). Seul l'affichage arrondit.
## La FATIGUE accumulée (voir `Fatigue`) : elle monte avec les heures marchées et redescend au repos. ⚠️ C'est une VALEUR FINE, jamais arrondie par le calcul — seul l'affichage arrondit.
@export var fatigue: float = 0.0


##--- Fonctions ---##

func _maj_slot(slot: GameConstants.SlotType, item: FicheItem) -> void:
	equipement[slot] = item
	notify_property_list_changed() # Force l'inspecteur à rafraîchir l'affichage du dictionnaire !

## Nom de l'export correspondant à chaque emplacement. L'équipement existe sous deux
## formes qui doivent rester d'accord : le dictionnaire `equipement` (utilisé par tout
## le jeu) et les exports `slot_xxx` (sérialisés dans les sauvegardes).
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

## Écrit un emplacement dans les DEUX représentations à la fois.
## Passer par set() déclenche le setter de l'export, qui remet `equipement` à jour :
## sans ça une sauvegarde rechargée ressuscite l'ancien contenu de l'emplacement
## (l'export est relu après le dictionnaire et réécrit dedans), ce qui duplique l'objet.
func _definir_slot(slot: GameConstants.SlotType, item: FicheItem) -> void:
	# ⭐ L'ÉTAT QUE L'OBJET DONNE À QUI LE PORTE s'en va et vient avec lui (voir FicheItem.statut_porte).
	# C'est ICI qu'il se pose et se retire, parce que c'est le SEUL endroit qui écrit un emplacement :
	# le faire dans equiper_item() aurait laissé passer les deux autres chemins — la prise à deux
	# mains et le remplacement d'un emplacement déjà occupé, qui passent tous les deux par ici.
	_retirer_etat_porte(slot)
	var champ: String = CHAMPS_SLOTS.get(slot, "")
	if champ.is_empty():
		equipement[slot] = item
	else:
		set(champ, item)
	_appliquer_etat_porte(item)


## Pose sur le porteur l'état que l'objet donne (voir FicheItem.statut_porte). L'état est PERMANENT :
## il ne se décompte pas, il tient tant que l'objet est porté — le retrait se fait au déséquipement
## (voir _definir_slot).
##
## La FORCE de l'état vient de l'objet quand il en annonce une, exactement comme celle d'une arme qui
## inflige un état (voir Combat.effet_de_l_etat_de_l_arme) : même vocabulaire, et la fiche de l'état
## n'a rien à savoir de ses clientes. Sans force écrite, c'est celle du catalogue qui s'applique.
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

## Désolidarise le matériel possédé : chaque objet porté ou rangé devient un exemplaire
## propre à ce personnage. À appeler après avoir chargé une fiche (guilde de départ,
## sauvegarde, monstre instancié) : sans ça, deux porteurs du même modèle .tres
## partagent la même Resource et modifier l'objet de l'un modifie celui de l'autre.
##
## ⭐⭐⭐ C'EST AUSSI LÀ QUE LES CHARGES SE TIRENT (voir FicheItem.rouler_les_charges) : le MODÈLE porte
## la déclaration (« 3d10 »), l'EXEMPLAIRE porte ce qu'il a tiré. Deux baguettes du même .tres ont donc
## des réserves différentes, et c'est le seul moment où la déclaration se transforme en état — un
## exemplaire qui vit déjà garde le sien.
func rendre_objets_uniques() -> void:
	for slot in equipement.keys():
		var item: FicheItem = equipement.get(slot)
		if item != null:
			_definir_slot(slot, _exemplaire_de(item))

	for i in range(inventaire.size()):
		if inventaire[i] != null:
			inventaire[i] = _exemplaire_de(inventaire[i])


## La copie possédée d'un objet. ⭐ Le tirage des charges appartient à la NAISSANCE de l'exemplaire et
## vit dans `FicheItem.creer_copie` — c'est ce qui fait qu'un objet acheté, fabriqué ou ramassé arrive
## prêt à servir, et pas seulement celui d'un roster chargé.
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

## Rend des PV, sans jamais dépasser le maximum. Renvoie ce qui a été réellement rendu
## (0 si la fiche était déjà au complet) : l'appelant peut ainsi n'annoncer que du vrai.
## Nommé « rendre_pv » et non « soigner » : se_reposer() a déjà un paramètre de ce nom.
##
## ⚠️ LE PLAFOND N'EST PAS UN PLANCHER : au-dessus du maximum — c'est le cas pendant un emprunt de PV
## temporaires — un soin ne rend RIEN. Sans le `maxi(0, …)`, la soustraction rendait un « rendu »
## négatif et un soin RETIRAIT des PV à qui en avait trop : le comble.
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
## ⭐ LA RÈGLE, telle qu'elle a été posée : les PV temporaires se CRÉDITENT aux PV courants — qui
## peuvent donc DÉPASSER le maximum — et le même montant est REPRIS quand leur temps est écoulé.
## Ce sont des points EMPRUNTÉS :
##   • ils sont les DERNIERS de la réserve, donc les PREMIERS que les dégâts retirent (l'emprunt fond
##     avant les PV réels, sans qu'aucun compteur n'ait à le dire : la fiche n'a qu'un nombre) ;
##   • l'échéance reprend le montant de l'EMPRUNT, pas ce qu'il en reste — un coup reçu pendant
##     l'emprunt l'a déjà entamé, et l'échéance le reprend en entier ;
##   • ⚠️ C'EST CE QUI PEUT TUER : à 12 PV avec un emprunt de 15 en cours, l'échéance ramène la fiche
##     à 0 et le personnage tombe. Les points n'étaient que prêtés.

## Le total des emprunts en cours : ce qu'il faudra rendre, et ce que l'écran affiche.
func get_pv_temporaires() -> int:
	var total := 0
	for emprunt in pv_temporaires:
		total += maxi(0, int(emprunt.get("valeur", 0)))
	return total


## Crédite des PV temporaires : les PV COURANTS montent — au-delà du maximum, c'est voulu — et
## l'emprunt est inscrit avec son échéance. Rend la phrase du journal ("" si le montant est nul).
##
## `tours` : la durée en TOURS DE COMBAT (décomptée par traiter_debut_tour). 0 ou moins = PERMANENT :
## un emprunt sans échéance n'est jamais repris. C'est à la DONNÉE de donner une durée — un sort qui
## prête des points sans dire quand ils se remboursent les donne pour de bon.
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
	var duree := "" if tours <= 0 else " (%d tour%s)" % [tours, "" if tours == 1 else "s"]
	return "%s gagne %d PV temporaires%s" % [nom, gain, duree]


## L'ÉCHÉANCE DES EMPRUNTS. `seulement_echus` = le décompte d'un tour de combat : chaque emprunt perd
## un tour et ceux qui arrivent à zéro sont REPRIS. Faux = on rembourse TOUT (le repos).
## Rend les phrases du journal, mort comprise.
##
## ⚠️ C'est le SEUL endroit qui reprend des PV par le temps : tout ce qui efface un emprunt doit
## passer par ici, sinon les points prêtés deviendraient des points donnés.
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
		logs.append("%s rend %d PV temporaires%s." % [
			nom, rendu, "" if source.is_empty() else " (%s)" % source
		])
		if avant > 0 and pv_actuels <= 0:
			# ⚠️ LA MORT PAR L'ÉCHÉANCE : les points n'étaient que prêtés.
			logs.append("%s succombe : les PV empruntés viennent à échéance." % nom)
			tomber_si_mort(avant)
	return logs

func est_vivant() -> bool:
	return pv_actuels > 0


## ⭐ UNE CARACTÉRISTIQUE QUI TOMBE À ZÉRO TUE (règle de l'auteur : « si l'une d'entre elles atteint
## 0 le personnage meurt »). Comme la mort par les PV, elle passe par `tomber_si_mort` — c'est le SEUL
## endroit où la mort s'inscrit dans la fiche : les états s'effacent, l'état « Mort » se pose.
##
## ⚠️ `avant` est le portrait pris JUSTE AVANT la perte (voir `_portrait_des_caracteristiques`) :
## c'est lui qui distingue une CHUTE d'une valeur qui était DÉJÀ à zéro. Une fiche de test, un
## monstre qu'on n'a pas encore chiffré, ne meurent pas d'exister — c'est DESCENDRE à zéro qui tue.
##
## Rend la phrase à journaliser, ou "" quand tout va bien : l'appelant décide de la dire, ici on
## constate. C'est ce qui permet à un tic de maladie et à une malédiction de combat de partager la
## même règle.
##
## ⚠️ La question se pose sur les CARACTÉRISTIQUES DU SYSTÈME de la partie (`get_stats_du_systeme`) :
## un d20 n'a pas les mêmes six que le d100, et une valeur d'un autre jeu à 0 ne veut rien dire ici.
## ⚠️ On ne constate JAMAIS la mort par une valeur DÉRIVÉE (la CA, l'Attaque) : elles peuvent
## légitimement tomber à zéro sans que personne ne meure.
## ⚠️ Cette vérification n'a rien à faire dans `get_stat_totale` : un lecteur ne doit pas tuer.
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
		# ⭐⭐⭐ ET SI ELLE NE MEURT PAS, ON NE L'ANNONCE PAS. Depuis que l'Intrigue peut retenir une fiche
		# au bord de la tombe (voir tomber_si_mort et GameConstants.States.PLOT), une chute de
		# caractéristique n'est plus une mort acquise : `tomber_si_mort` est le juge, et c'est LUI qu'on
		# interroge ici. Sans ce contrôle, le journal annonçait « X succombe : Force tombée à zéro » sur une
		# bête qui venait de rester debout — un mensonge, et exactement le genre que ce moteur refuse.
		# ⚠️ On CONTINUE la boucle plutôt que de rendre la main : les autres caractéristiques ont le droit
		# d'être jugées elles aussi, et la fiche protégée sortira de la boucle sans une phrase.
		if est_vivant():
			continue
		return "%s succombe : %s tombée à zéro." % [nom, GameConstants.get_nom_caracteristique(cle)]
	return ""


## Le portrait des caractéristiques du SYSTÈME de la partie, « positive ou non » : le témoin qu'on
## donne à `verifier_mort_par_les_caracteristiques` pour savoir ce qui vient de tomber.
func _portrait_des_caracteristiques() -> Dictionary:
	var portrait := {}
	for cle in GameConstants.get_stats_du_systeme(GameState.get_systeme_de_regles()):
		portrait[cle] = get_stat_totale(cle) > 0
	return portrait


## ⭐ POSER LES ÉTATS D'ENTRÉE EN COMBAT (voir `statuts_au_depart`) : le masque d'états du classeur, dont
## l'Intrigue des deux premières formes du Profound Darkness. Appelée par les écrans de combat à
## l'ouverture, sur les deux camps — un héros peut parfaitement en porter.
##
## ⚠️ ON PASSE PAR `appliquer_statut` : les immunités, la durée et l'affichage suivent donc la règle de
## tout le monde, et un état déjà porté n'est pas posé deux fois. Un identifiant vide est ignoré : une
## ligne blanche dans l'inspecteur ne doit pas faire râler le moteur.
func appliquer_les_statuts_au_depart() -> void:
	for id in statuts_au_depart:
		var propre := id.strip_edges()
		if propre.is_empty() or a_le_statut(propre):
			continue
		appliquer_statut(propre)


## ⭐ TOMBER : la fiche vient de passer de vivante à 0 PV. C'est le SEUL endroit où la mort s'inscrit
## dans la fiche — les deux chemins qui baissent les PV (les dégâts, l'échéance d'un emprunt) passent
## par ici.
##
## Ce que fait le VBA (« 'Remove status effects if character is dead! », ArenaCombat.frm:484-486) :
## il REMET À ZÉRO la colonne d'états d'un personnage tombé — ses états ne survivent pas à sa chute.
## Le moteur va plus loin et NOMME la mort : il pose l'état « Mort » (voir Statuts), ce qui la rend
## visible, la fait porter par la fiche, et donne tout son sens au `statut_soigne = "dead"` des
## réveils (le MoonDew du classeur ; voir LancementsDeCamp.lancer).
##
## ⚠️ `est_vivant()` (PV > 0) reste la seule vérité du jeu pour savoir si l'on agit : l'état « Mort »
## la NOMME, il ne la remplace pas.
##
## ⚠️ Les RENFORTS (un effet à durée, la colonne « M-<stat> » du classeur) ne sont PAS des états et
## gardent leur propre échéance : le VBA ne remet à zéro que le masque d'états, pas ses colonnes.
func tomber_si_mort(avant: int) -> void:
	if avant <= 0 or pv_actuels > 0:
		return
	# ⭐⭐⭐ L'INTRIGUE (le `STATE_PLOT` du classeur) : la fiche ne meurt pas — elle encaisse et reste à 1 PV.
	# ⚠️ ICI, ET NULLE PART AILLEURS, parce que c'est le SEUL endroit où la mort s'inscrit : les coups, la
	# MORT SUBITE (`Effect.EXECUTION` appelle `subir_degats(pv_actuels)`, voir application_effets.gd), une
	# caractéristique tombée à zéro et l'échéance d'un emprunt de PV y passent tous. Protéger ici protège
	# les quatre d'un coup, et c'est exactement ce que l'auteur a décrit : « empêche de descendre sous les
	# 1 PV (donc de mourir avec des attaques standard, les boss étant immunisés aux attaques de mort
	# instantanées type Bio/Destruction) ».
	# ⚠️ La famille se lit sur l'état, par son énuméré (`States.PLOT`), et pas par l'identifiant du
	# catalogue : un état posé par un patron, par une fiche ou par un sort vaut donc pareil, et renommer
	# le `.tres` ne casserait rien.
	if a_une_famille_de_statut(GameConstants.States.PLOT):
		pv_actuels = 1
		return
	# 1. ⭐⭐⭐ LE CORPS NE PORTE QUE SA MORT (17 déc. 2026 — retour de l'auteur : « un personnage mort est censé
	#    perdre tous ses boosts/malus qui sont temporaires », sa fiche montrait encore SAN/BAR/BLE/SHI).
	#    ⚠️⚠️ C'EST UNE DÉCISION QUI REVIENT SUR LE CLASSEUR, et elle est assumée : le VBA ne remet à zéro que son
	#    MASQUE d'états et GARDE ses colonnes de renforts — c'était écrit ici même avant ce jour. Et comme un
	#    renfort du classeur n'a AUCUN identifiant d'état (voir ParametresD100.effet_du_classeur), la ligne
	#    d'avant, qui ne retirait que les entrées PORTANT un état, laissait les quatre renforts sur le corps.
	#    ⚠️ LES ÉTATS S'EFFACENT AVANT QUE LA MORT NE POSE LE SIEN : l'ordre compte.
	#    ⚠️⚠️ RIEN NE SE PERD POUR AUTANT, et c'est ce qui rend la règle sûre : les paliers de fatigue sont des
	#    états DÉRIVÉS, recalculés au chargement (voir GameState) ; un état qu'une CAPACITÉ PASSIVE porte est
	#    reposé à chaque début de tour (voir traiter_debut_tour) ; et les états de naissance des héros du jeu sont
	#    vides (`statuts_au_depart`).
	etats_actifs.clear()
	# 2. La mort se NOMME : « Mort » (Statuts), permanente — un héros tombé le reste.
	appliquer_statut("dead")
	# 3. ⭐⭐⭐ ET LE CORPS PASSE EN DERNIÈRE LIGNE, TOUT DE SUITE. La position dans l'équipe décide de qui
	# attire les coups (Combat.choisir_cible_equipe_ponderee pèse les vivants sur leur INDEX, voir
	# GameState.mettre_les_morts_en_dernier) : un mort en tête ferait glisser tous les autres d'un cran.
	# C'est la demande de l'auteur, et c'est ici que ça se joue — `tomber_si_mort` est le SEUL endroit où la
	# mort s'inscrit dans une fiche, donc tous les chemins y passent : les coups, les pièges, un poison, une
	# caractéristique tombée à zéro.
	# ⚠️ Un MONSTRE n'appartient à aucune équipe : `get_equipe_de` rend null, et il ne se passe rien — c'est
	# le cas de très loin le plus fréquent, puisque chaque créature tuée passe par ici.
	GameState.mettre_les_morts_en_dernier(GameState.get_equipe_de(self))
	# 4. ⭐⭐⭐ ET LA QUÊTE QUI ATTENDAIT CETTE CRÉATURE LE SAIT : `tomber_si_mort` est le SEUL endroit où la
	# mort s'inscrit dans une fiche, donc un coup, un piège, un poison ou une caractéristique tombée à zéro
	# la comptent tous (voir `Quetes.signaler`, et `modele_source` pour l'identité de l'espèce).
	# ⚠️⚠️ UN HÉROS N'EST PAS UNE CRÉATURE : il appartient à une équipe, et « tuer cinq gobelins » ne doit
	# pas compter la mort des siens.
	if GameState.get_equipe_de(self) == null:
		Quetes.signaler(int(GameConstants.TypeObjectif.TUER), modele_source)


## ⭐ REVENIR : le MIROIR de tomber_si_mort. La fiche vient de repasser au-dessus de zéro : les états que le
## catalogue RÉSERVE AUX MORTS s'effacent, sinon elle en porterait qui contredisent ses PV — morte, et debout.
##
## C'est la même règle que `est_vivant()`, vue de l'autre côté : **PV > 0 ⇒ aucun état réservé aux morts**.
## Un réveil (MoonDew, SolDew : voir LancementsDeCamp), un soin ordinaire qui relève un corps et le temple qui
## rend des PV passent tous par ici.
##
## ⭐⭐⭐⭐⭐ ELLE LES PREND AU CATALOGUE, ET TOUS (7 janv. 2027) : « Mort », « Cendres » ET « Détruit » (voir
## `Statuts.get_reserves_aux_morts`), au lieu du seul « dead » écrit en dur. Sans cela, l'état ajouté au
## catalogue serait resté sur un personnage debout — exactement le défaut signalé le 17 déc. 2026 (« mon
## guerrier2 a subi mort et paralysie cependant il avait encore ses pv »).
func revenir_si_releve(avant: int) -> void:
	if avant > 0 or pv_actuels <= 0:
		return
	for statut in Statuts.get_reserves_aux_morts():
		retirer_statut(statut.id)

# --- LOGIQUE D'ÉQUIPEMENT ---
## Tente d'équiper un objet. Retourne un dictionnaire { "succes": bool, "message": String }
##
## `slot` range l'objet à l'emplacement DEMANDÉ — c'est ce que fait un écran qui montre une ligne par
## emplacement (l'atelier de l'arène) : on y choisit un objet POUR la main gauche. Laissé à AUCUN, le
## défaut, la fiche choisit elle-même (voir _emplacement_pour) : c'est le cas d'un « Équiper » cliqué
## sur un objet du sac, qui ne dit pas d'emplacement.
##
## ⭐ UNE ARME À UNE MAIN SE PORTE DES DEUX MAINS (voir FicheItem.peut_aller_dans) : sans emplacement
## demandé, la deuxième arme prend la main LIBRE au lieu de remplacer la première.
func equiper_item(item: FicheItem, slot: GameConstants.SlotType = GameConstants.SlotType.AUCUN) -> Dictionary:
	if item == null:
		return { "succes": false, "message": "Objet invalide." }
		
	if item.emplacement == GameConstants.SlotType.AUCUN:
		return { "succes": false, "message": "Cet objet ne peut pas être équipé." }
		
	# 1. ⭐⭐⭐ LES RESTRICTIONS, PAR LA SEULE RÈGLE QUI EXISTE (demande de l'auteur, 10 déc. 2026) :
	# `raison_de_ne_pas_porter` regarde le groupe de classes, la liste de classes, la race, l'alignement
	# ET les prérequis de caractéristiques — c'est aussi elle qu'un écran interroge pour dire ce qu'un
	# personnage peut porter. ⚠️ Elle était écrite deux fois, et c'est la version COURTE qui décidait ici :
	# un objet réservé à un groupe, ou demandant Force 15, s'équipait quand même, et le message ne disait
	# pas pourquoi. Une règle à un seul endroit — et c'est elle qui parle au joueur.
	var raison_du_refus: String = item.raison_de_ne_pas_porter(self)
	if not raison_du_refus.is_empty():
		return { "succes": false, "message": raison_du_refus }

	# L'EMPLACEMENT VISÉ : celui qu'on demande, ou celui que la fiche choisit. ⚠️ Une arme à deux mains
	# n'a pas de main à elle : « DEUX_MAINS » dit qu'elle occupe les deux, et la fiche la range dans la
	# droite (voir FicheItem.peut_aller_dans).
	var cible: GameConstants.SlotType = slot
	if item.emplacement == GameConstants.SlotType.DEUX_MAINS:
		cible = GameConstants.SlotType.MAIN_D
	elif cible == GameConstants.SlotType.AUCUN:
		cible = _emplacement_pour(item)

	if not item.peut_aller_dans(cible):
		return { "succes": false, "message": "%s ne se porte pas là." % item.get_nom_affiche() }

	# 2. Gestion spéciale des armes à DEUX MAINS : elles prennent les deux mains.
	# ⚠️ La DROITE d'abord : si elle est maudite, on refuse AVANT d'avoir vidé la gauche.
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
		return { "succes": true, "message": item.get_nom_affiche() + " équipé (2 mains)." }
		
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
	return { "succes": true, "message": item.get_nom_affiche() + " équipé." }


## ⭐ OÙ VA CET OBJET QUAND L'ÉCRAN NE LE DIT PAS : le « Équiper » du sac, la création d'un
## personnage, un import. Un objet a son emplacement ; une ARME À UNE MAIN prend la main LIBRE — la
## droite d'abord, c'est la main par défaut, puis la gauche — pour qu'une deuxième arme s'AJOUTE au
## lieu de remplacer la première (voir FicheItem.peut_aller_dans). Les deux prises étant occupées,
## elle reprend la droite : là, elle remplace, comme avant.
func _emplacement_pour(item: FicheItem) -> GameConstants.SlotType:
	# ⭐⭐ UN ANNEAU PREND LE DOIGT LIBRE (le droit d'abord) : un deuxième anneau s'AJOUTE au lieu de
	# remplacer le premier — c'est, pour les doigts, exactement ce qu'une arme à une main fait avec les
	# deux mains. Les deux emplacements sont interchangeables (voir FicheItem.peut_aller_dans) : un
	# anneau du catalogue (ANNEAU_D) et un anneau du classeur (ANNEAU_G) se valent.
	if item.emplacement == GameConstants.SlotType.ANNEAU_G \
			or item.emplacement == GameConstants.SlotType.ANNEAU_D:
		if equipement.get(GameConstants.SlotType.ANNEAU_D) == null:
			return GameConstants.SlotType.ANNEAU_D
		if equipement.get(GameConstants.SlotType.ANNEAU_G) == null:
			return GameConstants.SlotType.ANNEAU_G
		return GameConstants.SlotType.ANNEAU_D # les deux doigts pris : le deuxième remplace, comme avant
	# ⭐⭐⭐ UN BOUCLIER PREND LA MAIN LIBRE, comme une arme à une main (16 déc. 2026, « deux boucliers, un dans
	# chaque main »). ⚠️ SA MAIN DÉCLARÉE D'ABORD (la gauche), puis l'autre : c'est ainsi qu'un bouclier
	# s'AJOUTE au premier au lieu de le remplacer — le défaut qu'a vu l'auteur. Les deux prises sont occupées, il
	# reprend la gauche : là, il remplace, comme avant (voir FicheItem.peut_aller_dans, qui autorise ce geste).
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
		return { "succes": false, "message": "Impossible ! " + item_actuel.get_nom_affiche() + " est maudit !" }
		
	if not inventaire.has(item_actuel): # Évite de dupliquer l'objet s'il traîne déjà dans le sac
		inventaire.append(item_actuel)
	_definir_slot(slot, null)
	rafraichir_charge()
	return { "succes": true, "message": item_actuel.get_nom_affiche() + " retiré." }


## Donne un objet de l'inventaire à un autre personnage.
## Renvoie { "succes": bool, "message": String } (même convention que equiper_item).
## ⭐⭐ RECEVOIR UN OBJET : le SEUL chemin par lequel une fiche prend un objet en main sans passer par le
## commerce ni par l'équipement — ce dont un événement de voyage a besoin (« Guerrier1 trouve :
## Shortsword »). La charge suit, comme partout : c'est le pendant de `donner_item`, qui le fait d'une
## fiche à l'autre.
##
## Rend faux quand il n'y a rien à recevoir, jamais d'erreur : un événement de route ne doit pas
## s'interrompre parce qu'un objet manquait.
func recevoir_item(item: FicheItem) -> bool:
	if item == null:
		return false
	inventaire.append(item)
	rafraichir_charge()
	return true


## ⭐⭐ RETIRER UN OBJET DU SAC : le pendant de `recevoir_item`, pour ce qui PART — une mésaventure de
## route (voir Voyage.tirer_objet_a_perdre). La charge suit, comme partout. Rend faux quand l'objet
## n'était pas dans ce sac, jamais d'erreur : un événement de route ne doit pas s'interrompre.
func retirer_item(item: FicheItem) -> bool:
	if item == null or not inventaire.has(item):
		return false
	inventaire.erase(item)
	rafraichir_charge()
	return true


## ⭐⭐ L'OBJET EST-IL PORTÉ ? Une seule question, un seul endroit : `equipement` est le magasin — les
## `slot_*` n'en sont que le miroir pour l'inspecteur (voir _maj_slot). C'est exactement ce que demande
## la règle d'une mésaventure de voyage : « un objet non équipé » (voir Voyage.tirer_objet_a_perdre).
func est_equipe(item: FicheItem) -> bool:
	return item != null and equipement.values().has(item)


func donner_item(item: FicheItem, destinataire: FicheEntite) -> Dictionary:
	if item == null:
		return { "succes": false, "message": "Objet invalide." }
	if destinataire == null:
		return { "succes": false, "message": "Destinataire invalide." }
	if destinataire == self:
		return { "succes": false, "message": "Impossible de se donner un objet à soi-même." }
	if not inventaire.has(item):
		return { "succes": false, "message": "%s n'a pas %s dans son sac." % [nom, item.get_nom_affiche()] }

	inventaire.erase(item)
	destinataire.inventaire.append(item)
	# ⭐ Les deux fiches ont changé de charge : celle qui donne s'allège, celle qui reçoit s'alourdit.
	rafraichir_charge()
	destinataire.rafraichir_charge()
	return { "succes": true, "message": "%s donne %s à %s." % [nom, item.get_nom_affiche(), destinataire.nom] }


## ⭐⭐ LA BASE D'ATTAQUE DE LA CLASSE : la table (ou la maîtrise) telle qu'elle est ÉCRITE, sans ce
## que l'équipement et les états y ajoutent. C'est la part commune à TOUTES les attaques du
## personnage — celle de son arme comme celle de ses sorts (voir FicheCapacite.get_attaque_de_sort)
## — et c'est elle seule qui est « la table ou la maîtrise » : un « +1 » d'épée n'aide donc pas un
## rayon ardent, alors que la maîtrise et le terme de l'édition aident les deux.
##
##   • en d20, c'est le champ `bonus_attaque` (la table de la classe, ou l'attaque d'un monstre) ;
##   • en d100, c'est la Force plus son bonus d'attaque — l'attaque EST la Force dans ce système.
func get_base_d_attaque() -> int:
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.D100:
		return get_stat_totale("attaque")
	return bonus_attaque + get_terme_edition("attaque")


## ⭐⭐⭐⭐⭐ LA CARACTÉRISTIQUE D'INCANTATION DE CETTE CRÉATURE — celle de sa FICHE d'abord (le spécifique :
## un monstre la porte LÀ, sans quoi deux lanceurs de sorts ne pourraient pas différer), celle de sa CLASSE
## ensuite (le général, le cas normal : un magicien lance à l'Intelligence sans que ses sorts aient à le
## répéter). C'est le dernier recours de tout calcul magique, le jet d'attaque d'un sort comme son DD.
##
## ⚠️ LA FICHE NE PARLE QUE SI ELLE NOMME (`NONE`, le défaut, laisse la classe décider) : un personnage se
## conduit donc exactement comme avant, et le SPÉCIFIQUE d'un EFFET l'emporte sur les deux
## (voir EffetCapacite.stat_dd : la chaîne du DD est l'effet, puis cette fiche, puis la classe).
func get_caracteristique_incantation() -> GameConstants.Abilities:
	if caracteristique_incantation != GameConstants.Abilities.NONE:
		return caracteristique_incantation
	var def_classe := get_definition_classe()
	if def_classe != null and def_classe.caracteristique_incantation != GameConstants.Abilities.NONE:
		return def_classe.caracteristique_incantation
	# ⭐⭐⭐⭐⭐ ET SA SOUS-CLASSE EN DERNIER (6 janv. 2027) : c'est ce qui donne une caractéristique d'incantation à une
	# classe qui n'en avait aucune — un GUERRIER dont la voie ouvre la magie lance alors ses sorts sur ce que la voie
	# déclare (`DefinitionSousClasse.caracteristique_incantation`), au lieu de les lancer sur rien.
	var def_sous_classe := get_definition_sous_classe()
	if def_sous_classe != null:
		return def_sous_classe.caracteristique_incantation
	return GameConstants.Abilities.NONE


## La CROISSANCE DU DD de cette créature (voir DefinitionClasse.scaling_dd) : celle de sa FICHE d'abord —
## un monstre n'a pas de classe à lui —, celle de sa CLASSE ensuite, et la formule VIDE quand ni l'une ni
## l'autre n'en déclare (elle vaut 0 : c'est le défaut, et le cas de la 3e édition).
## ⚠️ L'effet qui déclare la sienne l'emporte sur les deux (voir EffetCapacite.scaling_dd).
func get_scaling_dd() -> String:
	if not scaling_dd.strip_edges().is_empty():
		return scaling_dd
	var def_classe := get_definition_classe()
	if def_classe != null and not def_classe.scaling_dd.strip_edges().is_empty():
		return def_classe.scaling_dd
	# ⭐⭐⭐ ET SA SOUS-CLASSE EN DERNIER (6 janv. 2027), comme la caractéristique d'incantation juste au-dessus : c'est
	# la voie qui dit comment le DD grandit quand la classe ne le dit pas.
	var def_sous_classe := get_definition_sous_classe()
	return def_sous_classe.scaling_dd if def_sous_classe != null else ""


## ⭐⭐ L'ATTAQUE MAGIQUE DE CE PERSONNAGE — le jet d'attaque de ses sorts, et la ligne que sa fiche
## affiche en tête de sa liste de sorts. C'est la MÊME forme que l'attaque d'une arme :
##
##     la base de la classe (sa table, ou sa maîtrise) + le modificateur de sa caractéristique
##     d'incantation + ce qui ne vaut que pour la magie
##
##  • `get_base_d_attaque()` est la BASE : la part commune à TOUTES ses attaques, celle dont se sert
##    déjà une arme. C'est ce qui fait qu'un sort « touche comme une attaque » sans emprunter le
##    « +1 » d'une épée ;
##  • `ability` est la caractéristique DÉCLARÉE par la capacité qui lance — le spécifique. `NONE`, le
##    cas normal, prend celle de la CLASSE — le général ;
##  • `get_stat_totale("attaque_sort")` : ce qui ne vaut que pour la magie — la baguette d'un objet
##    (`FicheItem.spell_attack_bonus`), un état. Le malus d'ACTION de la fatigue vise cette cible
##    comme les autres (voir CIBLES_DE_JET), donc un mage épuisé rate ses sorts du même nombre de
##    points qu'il raterait ses coups d'épée.
##
## ⚠️ Un bonus d'ARME n'entre pas ici (voir GameConstants.EffectTarget.ATTAQUE_SORT).
func get_attaque_magique(ability: GameConstants.Abilities = GameConstants.Abilities.NONE) -> int:
	var caracteristique := ability
	if caracteristique == GameConstants.Abilities.NONE:
		caracteristique = get_caracteristique_incantation()
	var total := get_base_d_attaque()
	total += get_modificateur(nom_stat_pour_ability(caracteristique))
	total += get_stat_totale("attaque_sort")
	return total


## ⭐⭐ LE DD DE BASE DE CE PERSONNAGE — la difficulté qu'il impose à ses cibles, SANS le niveau de la
## capacité qui la lance : c'est la ligne « DD = 13 + niveau du sort » de sa fiche des sorts.
##
##     la base du catalogue + le modificateur de sa caractéristique d'incantation
##     + les bonus de son DD + la croissance de sa classe
##
## La formule COMPLÈTE vit dans `EffetCapacite.get_dd`, qui appelle celle-ci : elle en est le cas sans
## capacité, et la seule chose que l'autre y ajoute est le niveau d'emplacement. Une seule formule,
## donc un seul endroit à corriger.
##
## `caracteristique` et `echelle` sont les valeurs DÉJÀ RÉSOLUES par l'appelant (le spécifique
## l'emportant sur le général). `NONE` et la formule VIDE — les valeurs par défaut, et le cas normal —
## prennent celles de la CLASSE.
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
	# ⭐⭐⭐⭐⭐ LA CROISSANCE SUIT LE NIVEAU DE LANCEUR, BONUS COMPRIS (25 déc. 2026) : c'est `niveau_de_lanceur()`
	# qui est lu, et non le champ `level` — un « caster level bonus » rend donc aussi le DD de son porteur plus
	# dur, sans qu'aucune formule n'ait été recopiée.
	# ⭐⭐⭐ ET ELLE EST UNE FORMULE, LUE ICI ET NULLE PART AILLEURS (5 janv. 2027) : `Formules.valeur` rend 0
	# pour une formule vide, donc le défaut « aucune croissance » ne demande aucun cas particulier, et une
	# règle neuve s'écrit dans la fiche sans qu'on touche à ce fichier. C'est la raison d'avoir quitté
	# l'énuméré : il fallait alors un `match` ici, et ne JAMAIS insérer d'option au milieu.
	dd += Formules.valeur(croissance, niveau_de_lanceur(), false)
	return dd


## ⭐⭐⭐⭐⭐ LE NIVEAU DE LANCEUR — LE SEUL NOMBRE QUE TOUT CE QUI « SCALE » DOIT LIRE (25 déc. 2026, décision
## de l'auteur : « un bonus au niveau du lanceur, ce qui fait que les sorts qui scalent avec le niveau
## deviennent plus puissants »).
##
##     le niveau du personnage, plus ce qu'un don, un objet ou un état y ajoute
##     (`EffectTarget.NIVEAU_DE_LANCEUR`, le « caster level bonus »)
##
## Elle existe pour que ce bonus n'ait QU'UN SEUL chemin : les appelants qui parlent de la PUISSANCE de
## lanceur — les formules qui scalent (`valeur_d_un_effet`, `formule_effective`), le DD (`get_dd_de_base`), et
## le niveau qu'un état posé emporte (donc la levée de l'édition 3, qui oppose deux niveaux de lanceur) —
## nomment ce getter, et jamais le champ.
##
## ⚠️⚠️ LE CHAMP `level` N'EST PAS REMPLACÉ : il reste le NIVEAU DU PERSONNAGE, et tout ce qui compte des
## niveaux de personnage — l'expérience, la montée de niveau, les PV, la table des sorts préparables — continue
## de le lire. Un anneau « +1 niveau de lanceur » ne fait donc pas gagner un niveau : il rend les sorts plus
## forts.
##
## ⚠️ Un bonus NÉGATIF (une malédiction qui baisse votre niveau de lanceur) est accepté, mais jamais sous 0.
func niveau_de_lanceur() -> int:
	return maxi(0, level + get_stat_totale("niveau_de_lanceur"))


## ⭐⭐⭐⭐⭐ LA PUISSANCE D'UN SORT, EN PALIERS D'EMPLACEMENT — la porte du « slot scaling bonus » (5e), décision
## de l'auteur du 25 déc. 2026.
##
## `slots_en_plus` est le nombre de NIVEAUX D'EMPLACEMENT au-dessus du minimum du sort, calculé par l'appelant
## (voir `ActionsDeCombat` : « c'est ce nombre que lit valeur_d_un_effet, il ne se recalcule nulle part
## ailleurs »). Ce getter y ajoute ce que le porteur a en `EffectTarget.BONUS_DE_SCALING` — l'anneau « vos sorts
## portent un cran plus haut » —, et c'est ce que lit `EffetCapacite.slot_scaling`.
##
## ⚠️⚠️ IL NE CHANGE PAS L'EMPLACEMENT PAYÉ, ET C'EST TOUTE LA DISTINCTION : `niveau_d_emplacement_depense(
## capacite, slots_en_plus)` reçoit le nombre BRUT, donc la marque que l'état emporte — et le seuil automatique
## de la levée du 5e, qui lit cette marque — ne bougent pas. Un sort lancé « un cran plus haut » frappe plus
## fort, il ne coûte pas plus cher et ne se dissipe pas plus difficilement.
func slots_de_scaling(slots_en_plus: int) -> int:
	return maxi(0, slots_en_plus + get_stat_totale("bonus_de_scaling"))


## ⭐⭐⭐⭐⭐ TOUT CE QUE CE PERSONNAGE AJOUTE AU DÉ DE SA LEVÉE D'ÉTATS — le « dispel check » (décision de
## l'auteur, 25 déc. 2026 : « on pourrait avoir "dispel check" qui permettrait d'y attribuer des bonus via
## don/item »).
##
##     le « dispel check » de ses dons, de ses objets et de ses états (get_stat_totale, partie commune)
##     + SON MODIFICATEUR D'INCANTATION — pour l'édition 5 SEULEMENT
##
## ⚠️⚠️ LA CARACTÉRISTIQUE N'ENTRE QUE DANS LA 5e, ET C'EST LA RÈGLE DES DEUX ÉDITIONS, PAS UN OUBLI : la 3e
## oppose deux NIVEAUX de lanceur (le « caster level check » du 3.5) et n'y met donc jamais de
## caractéristique, quand la 5e demande un « ability check using your spellcasting ability ». C'est pourquoi
## la méthode est un PARAMÈTRE : c'est la seule chose que l'appelant ait à en dire, et la composition reste
## ici, en un seul endroit, pour les deux portes qui jettent ce dé (le combat et le camp).
##
## ⚠️ « DISPEL CHECK » ET 5e NE SE CONFONDENT PAS : le premier est un BONUS comme un autre — un anneau, un
## don, un état — et il compte dans les DEUX éditions ; la caractéristique, elle, n'est là que pour la 5e.
## ⚠️ NI LA MAÎTRISE, NI LA BASE D'ATTAQUE, NI LE BONUS DE DD N'Y ENTRENT : un jet de caractéristique n'est
## pas un jet d'attaque — c'est la distinction que la fiche fait déjà entre son attaque magique
## (get_attaque_magique, qui y ajoute la base) et le modificateur brut d'une caractéristique.
## ⚠️ Une classe qui n'annonce aucune caractéristique d'incantation n'ajoute rien, et c'est exact : la levée
## jette alors son dé nu, plus son « dispel check ».
## ⚠️ MÉTHODE `AUCUNE` (le défaut de toute la donnée) : la valeur rendue n'a AUCUN usage, puisqu'aucun dé
## n'est jeté — elle est rendue quand même, pour que l'appelant n'ait jamais à s'en soucier.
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
	["Att. sorts", "attaque_sort", "spell_attack_bonus"],
	["Mag", "magie", "bonus_magie"],
	["Mdf", "mdf", "bonus_mdf"],
	["FOR", "force", "bonus_force"],
	["DEX", "dexterite", "bonus_dexterite"],
	["CON", "constitution", "bonus_constitution"],
	["INT", "intelligence", "bonus_intelligence"],
	["SAG", "sagesse", "bonus_sagesse"],
	["CHA", "chance", "bonus_chance"],
	["AGI", "agilite", "bonus_agilite"],
	["MEN", "mental", "bonus_mental"],
	["S9", "stat_9", "bonus_stat_9"],
	["S10", "stat_10", "bonus_stat_10"],
	["VIG", "vigueur", "bonus_vigueur"],
	["REF", "reflexe", "bonus_reflexe"],
	["VOL", "volonte", "bonus_volonte"],
	["RM", "mr", "bonus_mr"],
	["RM états", "statuts_resistance", "bonus_statuts_resistance"],
	["DIS", "dissimulation", "bonus_dissimulation"],
	# ⭐ L'INITIATIVE ET LES ONZE COMPÉTENCES (19 déc. 2026) : elles s'affichent comme le reste dans
	# l'aperçu d'équipement. Leur libellé vient du CATALOGUE des compétences (voir _libelle_equipement,
	# qui interroge GameConstants) : « Crochetage / Désamorçage », « Perception »…
	["Init", "initiative", "bonus_initiative"],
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


## Aperçu de l'équipement : ce que l'objet changerait sur cette fiche, comparé à
## l'objet actuellement en place sur le même emplacement.
## Chaque entrée : { "texte": String, "delta": int } — delta > 0 = gain, < 0 = perte,
## 0 = simple information (changement de dés par exemple). Vide si rien ne change.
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

	# 2. Dégâts (armes). ⚠️ En d100 la section disparaît d'elle-même : get_degats_texte() rend une
	# chaîne vide (son système ne lance pas de dé pour frapper), et une ligne « Dégâts :  →  »
	# n'apprendrait rien à personne.
	if item.est_une_arme() and not item.get_degats_texte().is_empty():
		var actuel_est_arme := actuel != null and actuel.est_une_arme()
		if not actuel_est_arme or actuel.effet_value != item.effet_value or actuel.effet_ability != item.effet_ability:
			var avant_degats := "aucune arme" if not actuel_est_arme else actuel.get_degats_texte()
			lignes.append({
				"texte": "Dégâts : %s → %s" % [avant_degats, item.get_degats_texte()],
				"delta": 0
			})

	# 3. Propriétés (versatile, finesse...)
	for propriete in item.proprietes:
		if actuel == null or not actuel.possede_propriete(propriete):
			lignes.append({
				"texte": "Propriété gagnée : %s" % GameConstants.get_nom_propriete(propriete),
				"delta": 1
			})
	if actuel != null:
		for propriete in actuel.proprietes:
			if not item.possede_propriete(propriete):
				lignes.append({
					"texte": "Propriété perdue : %s" % GameConstants.get_nom_propriete(propriete),
					"delta": -1
				})

	# 4. Résistances et réductions (dictionnaires par type de dégâts). Pas d'« absorption » :
	# une absorption s'écrit comme une résistance au-dessus de 100 %.
	_apercu_dictionnaire(lignes, "Résistance", actuel.bonus_resistances if actuel != null else {}, item.bonus_resistances)
	_apercu_dictionnaire(lignes, "Réduction", actuel.bonus_reductions if actuel != null else {}, item.bonus_reductions)

	return lignes


## Le libellé d'une ligne d'aperçu : les deux statistiques que les DEUX systèmes ne nomment pas
## pareil viennent de GameConstants (« CA »/« Déf », « Attaque »/« Att » — c'est le même champ
## dans les deux cas) ; les autres portent leur abréviation, qui ne change pas d'un jeu à l'autre.
##
## ⭐ ET UNE COMPÉTENCE PORTE LE NOM DE SON CATALOGUE (19 déc. 2026) : « Crochetage / Désamorçage »,
## « Perception », jamais une abréviation écrite ici — le catalogue est la seule source de ces noms,
## et une compétence ajoutée demain s'affichera toute seule.
func _libelle_equipement(cle: String) -> String:
	match cle:
		"defense":
			return GameConstants.get_nom_defense()
		"attaque":
			return GameConstants.get_nom_attaque()
	if not GameConstants.get_entree_competence(cle).is_empty():
		return GameConstants.get_nom_competence(cle)
	return cle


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

## Les modificateurs qui pèsent sur les totaux : les ÉTATS ACTIFS (temporaires) puis les
## CAPACITÉS PASSIVES, c'est-à-dire les DONS (permanents). Les deux se lisent ici parce qu'ils
## sont la même chose pour un total : un don n'est qu'un état qui ne s'arrête jamais.
##
## Entrée : { "effet": EffetCapacite, "valeur": int, "source": String } — la `valeur` est déjà
## SIGNÉE (négative pour un malus), il n'y a qu'à l'ajouter.
##
## ⚠️ Un effet `declencher_chaque_tour` (poison, régénération) est écarté : il se joue à chaque
## tour de combat, il ne pèse pas sur un total qu'on lit hors combat.
func _modificateurs() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for etat in etats_actifs:
		var eff: EffetCapacite = etat.effet
		if eff == null:
			continue
		# ⭐⭐⭐ UN BOOST/CURSE À `targettype` PRÉCIS EST UNE CONDITION « CONTRE CE TYPE » (13 janv. 2027) : il ne
		# compte jamais dans les totaux généraux, mais seulement au moment du coup face à une créature de ce type
		# (voir `modificateurs_contre_le_type` et `BonusConditionnels`). Sans cette garde, un « +2 en CA contre les
		# morts-vivants » protégerait tout le monde.
		if eff.est_un_modificateur_contre_type():
			continue
		# ⚠️ UN EFFET PAR TOUR PÈSE SUR LES TOTAUX QUAND IL RONGE UNE VALEUR : « 1d3 PV par tour »
		# est un poison (il se joue au tour, il n'a rien à faire dans un total qu'on lit hors
		# combat), mais « −1d3 de Force par tour » est une MALADIE — et c'est bien là qu'elle doit
		# peser, sinon les points qu'elle retire ne se verraient nulle part. Son entrée s'épaissit
		# du tirage du tour (voir traiter_debut_tour).
		if eff.declencher_chaque_tour and (
			eff.type == GameConstants.Effect.DAMAGE or eff.type == GameConstants.Effect.HEAL
		):
			continue
		# ⭐⭐⭐ ET UNE IMMUNITÉ N'EST PAS UN MODIFICATEUR (21 déc. 2026) : elle PROTÈGE (voir
		# _les_effets_qui_me_protegent). Sans ce filtre, son entrée pèserait ZÉRO sur la statistique visée par
		# défaut — et le plus fort l'emportant entre deux entrées non cumulables, un zéro pourrait remplacer un
		# VRAI malus. Une protection ne doit déplacer aucun total.
		if _est_une_immunite(eff.type):
			continue
		liste.append({
			"effet": eff,
			"valeur": etat.valeur if eff.type == GameConstants.Effect.BOOST else -etat.valeur,
			"source": str(etat.get("nom", "")),
			# ⭐⭐⭐ LE NIVEAU D'EMPLACEMENT VISÉ, lu par les seuls effets EMPLACEMENTS_SORTS : c'est le
			# NIVEAU DE L'EFFET LUI-MÊME (« +2 emplacements de niveau 2 » = `niveau_effet = 2`), donc deux
			# effets d'un même porteur peuvent viser DEUX niveaux différents. Un effet qui n'annonce aucun
			# niveau donne l'emplacement de BASE (1), comme partout ailleurs.
			"niveau": maxi(1, eff.niveau_effet),
			# ⭐ D'OÙ VIENT L'ENTRÉE — et c'est ce drapeau qui décide du CUMUL PAR DÉFAUT : un ÉTAT
			# est temporaire, il concourt pour la place unique de sa valeur ; un DON est permanent,
			# il s'ajoute. Voir _se_cumule et GameConstants.Cumul.
			"est_un_etat": true,
		})
	# Un DON modifie le personnage en PERMANENCE : c'est donc la fiche qui l'applique, jamais le
	# combat. Un don n'a pas de tour, pas de cible et pas de durée — il est toujours là.
	for cap in get_capacites_passives():
		for eff in cap.effets:
			if eff == null or eff.declencher_chaque_tour:
				continue
			# ⭐⭐⭐ ET LES IMMUNITÉS NE SONT PAS DES MODIFICATEURS (21 déc. 2026) : elles PROTÈGENT (voir
			# _les_effets_qui_me_protegent). Sans ce filtre, une immunité aux sorts de niveau 1 dont la
			# formule vaut « 1 » ajouterait 1 à la statistique visée par défaut — un don qui donne des PV.
			if _est_une_immunite(eff.type):
				continue
			# ⭐⭐⭐ MÊME RÈGLE QUE POUR LES ÉTATS : un BOOST/CURSE à type précis est conditionnel et ne compte
			# que contre ce type (voir `modificateurs_contre_le_type`).
			if eff.est_un_modificateur_contre_type():
				continue
			liste.append({
			"effet": eff,
			"valeur": _valeur_de_don(eff, cap),
			"source": cap.nom,
			# ⭐⭐⭐ LE MÊME NIVEAU QUE POUR UN ÉTAT (celui de l'EFFET), avec en plus le REPLI de la forme
			# ancienne : le `niveau_slot` de la capacité qui porte l'effet. C'est ainsi que les dons déjà
			# écrits continuent de se lire, sans qu'aucune donnée n'ait à bouger — et un don neuf écrit le
			# niveau sur chaque effet, ce qui lui permet d'en viser plusieurs.
			"niveau": maxi(1, eff.niveau_effet) if eff.niveau_effet > 0 else maxi(1, cap.niveau_slot),
			"est_un_etat": false,
		})
	return liste


## ⭐⭐⭐⭐⭐ LES MODIFICATEURS CONDITIONNELS « CONTRE CE TYPE » (13 janv. 2027) : les BOOST/CURSE portés par les états
## actifs ou les capacités passives dont le `targettype` est précis et correspond au type EN FACE. C'est le pendant
## typé de `_modificateurs()` : ces effets ne pèsent pas sur les totaux généraux (les deux fonctions les écartent),
## et c'est `BonusConditionnels.du_coup` qui les lit quand un adversaire de ce type est connu.
##
## Entrée : { "effet": EffetCapacite, "valeur": int SIGNÉE, "source": String, "est_un_etat": bool }.
## ⚠️ La valeur signée suit exactement la convention de `_modificateurs()` (positive pour BOOST, négative pour
## CURSE) et celle de `_valeur_de_don()` pour une capacité passive.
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


## ⭐⭐ LE SEUL MODIFICATEUR NON CUMULABLE QUI COMPTE — « on prend le meilleur, ou le dernier quand
## ils s'opposent ». C'est la règle du classeur, qui ne tient qu'UNE cellule par statistique (les
## colonnes « M-<stat> » de sa Battle sheet) et l'efface avant d'en reposer une autre.
##
##  • MÊME SENS : le plus fort de la famille — +5 puis +8 donnent +8, jamais +13 ; −2 puis −5
##    donnent −5, le pire des affaiblissements ;
##  • SENS OPPOSÉS : le DERNIER POSÉ commande et fait tomber l'autre — « on utilise le timestamp, le
##    dernier s'applique ». Un malus de fatigue posé après un renfort l'emporte donc, et un renfort
##    posé après un malus aussi.
##
## ⚠️ Un `maxi` pour un renfort et un `mini` pour un malus, dans l'ORDRE de la liste, suffisent :
## passer d'un signe à l'autre compare à une valeur de signe opposé, qui l'emporte forcément — d'où
## « le dernier commande », sans avoir besoin de lire un horodatage.
##
## L'ordre de la liste est celui des sources lues (voir get_stat_totale) : les objets, puis les
## états et les dons dans leur ordre d'application — et un état repassé au même nom remonte à la fin
## (voir ajouter_etat). Pour les états, qui sont le cas courant, c'est donc bien l'ordre où le jeu
## les a posés.
##
## ⚠️ Deux valeurs DIFFÉRENTES s'additionnent normalement (la Force et la Dextérité, par exemple), et
## un renfort de « toutes les caractéristiques » compte comme visant CHACUNE d'elles : le meilleur
## des deux s'applique alors, et non leur somme.
##
## Elle REMPLACE `_etat_le_plus_fort`, qui ne lisait que les états et rendait exactement la même
## chose tant que rien d'autre ne concourait.
static func _gagnant_des_non_cumulables(concurrents: Array[Dictionary]) -> int:
	var valeur := 0
	for concurrent in concurrents:
		var v := int(concurrent.get("valeur", 0))
		valeur = maxi(valeur, v) if v >= 0 else mini(valeur, v)
	return valeur


## ⭐ CE MODIFICATEUR SE CUMULE-T-IL avec les autres, ou concourt-il pour la seule place de sa valeur
## (voir GameConstants.Cumul) ? Le DRAPEAU DE L'EFFET tranche quand il est explicite ; sinon c'est la
## SOURCE qui parle, et sa nature dit tout : un DON est permanent, il s'ajoute ; un ÉTAT est
## temporaire, il prend la place.
func _se_cumule(modif: Dictionary) -> bool:
	var eff: EffetCapacite = modif.get("effet")
	if eff != null:
		if eff.cumul == GameConstants.Cumul.CUMULABLE:
			return true
		if eff.cumul == GameConstants.Cumul.NON_CUMULABLE:
			return false
	return not bool(modif.get("est_un_etat", false))


## ⭐ LE BONUS QU'UNE PIÈCE ÉQUIPÉE APPORTE À UNE STATISTIQUE : le seul endroit qui sache quelle case
## d'un objet nourrit quelle statistique (l'aperçu d'équipement, lui, décrit ces mêmes cases — voir
## EQUIPEMENT_STATS). Un objet qui ne dit rien de cette statistique rend 0.
##
## ⚠️ `classe_armure` et `defense` sont la MÊME case (`bonus_classe_armure`) : « CA » en d20,
## « Déf » en d100 — c'est le même champ, comme le rappelle GameConstants.get_nom_defense.
func _bonus_d_un_objet(item: FicheItem, nom_stat: String) -> int:
	match nom_stat:
		"classe_armure", "defense": return item.bonus_classe_armure
		"attaque": return item.bonus_attaque
		"attaque_sort": return item.spell_attack_bonus
		# ⭐ LE NOMBRE D'ATTAQUES D'UN OBJET (22 déc. 2026, demande de l'auteur — il manquait à la liste des bonus
		# passifs) : il se lit comme les autres, c'est `get_stat_totale("nb_attaques")` qui l'additionne.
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
		# ⭐⭐⭐ LE DÉPLACEMENT DE L'OBJET (21 déc. 2026, demande de l'auteur : « la même variable aux ficheItem pour leur
		# bonus (celle là pourra être utile dans tous les systèmes) ») : des bottes, une monture, une armure légère. Il
		# se lit comme les autres — c'est `get_stat_totale("vitesse_cases")` qui l'additionne, et
		# `get_vitesse_cases_totale` qui en fait le pas du combattant, au plateau comme dans la fiche.
		"vitesse_cases": return item.modificateur_deplacement
		# ⭐⭐ L'INITIATIVE ET LES ONZE COMPÉTENCES (19 déc. 2026) : elles se lisent exactement comme
		# les caractéristiques, leur champ de fiche étant la base — c'est ce qui fait qu'un objet
		# gagné en jeu compte TOUT DE SUITE, dans l'ordre du combat comme dans la fouille.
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


## Vrai si un EFFET touche une valeur du jeu : la valeur elle-même, « toutes les caractéristiques »
## (qui touche chaque caractéristique), « tous les jets » (qui touche ce que le personnage FAIT, voir
## _est_jet) ou « toutes les sauvegardes ». C'est la question exacte que se pose get_stat_totale()
## pour chaque statistique qu'on lui demande.
func _vise_la_stat(eff: EffetCapacite, cible: GameConstants.EffectTarget) -> bool:
	# ⚠️⚠️ AUCUN NE VISE RIEN, ET C'EST UNE GARDE, PAS UNE ÉVIDENCE : depuis que le REPLI de
	# `_string_vers_effect_target` rend AUCUN (et non plus HP, qui polluait les statistiques que la
	# table ne connaît pas), il fallait que la correspondance refuse aussi ce cas-là — sans quoi un
	# effet écrit « aucun » se serait mis à toucher exactement ces statistiques-là.
	if cible == GameConstants.EffectTarget.AUCUN:
		return false
	if eff.cible_stat == cible:
		return true
	if eff.cible_stat == GameConstants.EffectTarget.ALL_STATS and _est_caracteristique(cible):
		return true
	if eff.cible_stat == GameConstants.EffectTarget.TOUS_JETS and _est_jet(cible):
		return true
	return eff.cible_stat == GameConstants.EffectTarget.ALL_SAVES and _est_sauvegarde(cible)


## ⚠️ GARDE DE RÉCURSION DES EXCEPTIONS DE CLASSE. Un don dont la valeur vient d'une
## CARACTÉRISTIQUE (EffetCapacite.stat_source — le moine et sa Sagesse) doit LIRE cette
## caractéristique : or `get_stat_totale` repasse par `_modificateurs()`, donc par ce même don, et
## la lecture ne s'arrêterait jamais. Pendant qu'on lit une source, les dons à source valent donc 0 :
## ils n'ont aucune valeur propre. Tout le reste — objets, états, dons ordinaires — est lu
## normalement, donc la Sagesse du moine suit ses renforts et son équipement.
var _lecture_d_une_source_en_cours: bool = false


## ⭐⭐⭐ LES DIX CARACTÉRISTIQUES, VALEURS TOTALES, POUR UNE FORMULE (voir `Formules.mots_du_contexte`).
## C'est ce que reçoivent « CHA » (la valeur) et « MOD_CHA » (son modificateur) dans une formule : les
## valeurs TOTALES, objets, états et dons compris — les mêmes que lit `stat_source`, pour que le même mot
## ne dise pas deux nombres différents selon l'endroit de la fiche qui le lit.
##
## ⚠️⚠️ SOUS LA MÊME GARDE ANTI-RÉCURSION QUE LES DONS À SOURCE : lire une caractéristique repasse par
## les dons (voir `_modificateurs`), donc un don dont la formule la cite se relirait sans fin. Pendant la
## lecture, les dons à source valent 0 — la règle qui existe déjà — et un don qui cite une
## caractéristique vaut 0 aussi : il ne peut pas se définir lui-même.
## ⚠️ Et si la garde est DÉJÀ posée, on rend un dictionnaire VIDE : les mots de caractéristiques restent
## alors dans la formule, donc elle vaut 0 — plutôt qu'une valeur devinée au milieu d'une lecture.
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
## ⚠️ Elle est relue à CHAQUE fois qu'on demande un total : elle doit donc être FIXE. Une
## notation de dés donnerait une valeur différente à chaque affichage (« 12 » puis « 8 »), ce
## qui n'a aucun sens pour un effet permanent — elle est donc refusée, signalée, et compte
## pour 0. Un don s'écrit en entier, signe compris s'il en faut un (« -2 »).
##
## Le signe du TYPE s'applique ensuite, exactement comme pour un état : « 2 » avec CURSE vaut
## bien -2. Ce qui n'est ni BOOST ni CURSE est traité en malus, comme un état.
func _valeur_de_don(eff: EffetCapacite, cap: FicheCapacite) -> int:
	# ⭐ UNE EXCEPTION DE CLASSE : la valeur n'est pas écrite, c'est le MODIFICATEUR d'une
	# caractéristique — le moine ajoute sa Sagesse à sa CA, le paladin son Charisme à ses
	# sauvegardes. Elle se relit donc à chaque total, comme tout le reste, et `formule` n'est pas lue.
	if eff.stat_source != GameConstants.Abilities.NONE:
		if _lecture_d_une_source_en_cours:
			return 0
		var nom_source := nom_stat_pour_ability(eff.stat_source)
		if nom_source.is_empty():
			return 0
		_lecture_d_une_source_en_cours = true
		# ⚠️ Nom à part de la `valeur` du bas : GDScript avertit quand deux variables portent le même
		# nom dans deux blocs imbriqués, et cet avertissement s'affichait à chaque exécution.
		var modificateur := get_modificateur(nom_source)
		_lecture_d_une_source_en_cours = false
		return modificateur
	var texte := eff.formule.strip_edges()
	# ⭐⭐ UNE FORMULE DE NIVEAU PASSE PAR `Formules`, LE POINT UNIQUE DU JEU (demande de l'auteur,
	# 9 déc. 2026 : « vérifie qu'un effet puisse le faire également ») : un don — et donc un trait racial —
	# peut écrire « niveau » ou « 2*niveau » et donner ce qu'il annonce à chaque niveau.
	# ⭐⭐⭐ ET DEPUIS LE 10 DÉC. 2026 ELLE PEUT AUSSI CITER UNE CARACTÉRISTIQUE : « CHA » pour sa valeur
	# totale et « MOD_CHA » pour son modificateur, donc « niveau * MOD_CHA » s'écrit tel quel. Voir
	# Formules.mots_du_contexte, qui explique pourquoi il faut DEUX mots (l'arrondi du modificateur).
	# ⚠️ ON NE LIT LES CARACTÉRISTIQUES QUE SI LA FORMULE EN PARLE (voir Formules.a_un_mot_de_stat) : le
	# cas courant est une formule sans aucun mot, et dix totaux de fiche par lecture se paieraient à
	# chaque attaque.
	var stats: Dictionary = {}
	if Formules.a_un_mot_de_stat(texte):
		# ⚠️⚠️ PENDANT QU'UNE CARACTÉRISTIQUE SE LIT, ELLE-MÊME NE SE LIT PAS (voir
		# get_caracteristiques_pour_formule) : sans ce retour SILENCIEUX, le mot resterait dans la formule et
		# se ferait refuser comme un dé — avec un avertissement trompeur à chaque lecture. C'est la règle des
		# dons à source, appliquée au même endroit.
		if _lecture_d_une_source_en_cours:
			return 0
		stats = get_caracteristiques_pour_formule()
	# ⚠️⚠️ LES TIRAGES RESTENT REFUSÉS — dés ET plages (« 2@5 ») : la valeur se relit à chaque total, un
	# tirage y donnerait un nombre différent d'un affichage à l'autre. Et le contrôle se fait APRÈS le
	# remplacement des mots, pour qu'un mot de caractéristique ne soit jamais pris pour un dé.
	var texte_du_niveau := Formules.avec_niveau(texte, level, stats)
	# ⚠️ LE CONTRÔLE DES TIRAGES PASSE EN PREMIER : « 1d6 » se fait refuser comme un dé, et non comme une
	# formule incomprise.
	if Formules.contient_un_tirage(texte_du_niveau):
		push_warning(
			"Capacité passive « %s » : « %s » se relit à chaque total, donc jamais avec des dés ni une plage. " % [cap.nom, eff.formule]
			+ "Écrire un entier (« -2 ») ou une formule (« niveau », « 2*niveau », « niveau * MOD_CHA »)."
		)
		return 0
	# ⭐⭐⭐ ET IL NE DOIT PLUS RESTER UNE SEULE LETTRE : les mots connus sont partis — `niveau`,
	# `demi_niveau`, les abréviations et leurs modificateurs. Ce qui reste est une faute de frappe que le
	# moteur de dés lirait comme 0 en silence (« FORC » au lieu de « FOR »), et c'est donc ici qu'elle se
	# dit. ⚠️ C'EST CE QUI REMPLACE L'ANCIENNE CONDITION « un entier, ou le mot niveau » : celle-ci
	# refusait « MOD_CHA » tout court, qui est pourtant une formule parfaitement fixe.
	if Formules.contient_des_mots_inconnus(texte_du_niveau):
		push_warning(
			"Capacité passive « %s » : « %s » porte un mot que les formules ne connaissent pas. " % [cap.nom, eff.formule]
			+ "Écrire un entier (« -2 »), une formule de niveau (« niveau », « 2*niveau ») ou une "
			+ "caractéristique (« CHA », « MOD_CHA »)."
		)
		return 0
	var valeur := DiceUtils.get_value(texte_du_niveau)
	return valeur if eff.type == GameConstants.Effect.BOOST else -valeur


## ⭐ Ce à quoi la 4e édition ajoute la moitié du niveau : tout ce qui se COMPARE (une attaque
## contre une défense, un test de compétence, l'initiative). Les PV, les réserves de magie et les
## dégâts n'y sont pas — la 4e ne les gonfle pas par niveau.
const STATS_DE_L_EDITION_4: Array[String] = [
	"attaque", "classe_armure", "vigueur", "reflexe", "volonte", "initiative",
]


## LE TERME D'ATTAQUE DE CETTE FICHE — celui de la FICHE d'abord (le spécifique : une créature d'une autre
## édition que sa classe, un monstre qui suit une règle à lui), celui de sa CLASSE ensuite (le cas normal).
## ⭐⭐⭐⭐⭐ MÊME CONTRAT QUE `get_scaling_dd` POUR LA CROISSANCE DU DD (5 janv. 2027) : une donnée sur la fiche,
## une donnée sur la classe, et le vide qui renvoie de l'une à l'autre.
func get_terme_attaque() -> String:
	var propre := terme_attaque.strip_edges()
	if not propre.is_empty():
		return propre
	var def_classe := get_definition_classe()
	if def_classe == null:
		return ""
	return String(def_classe.terme_attaque)


## L'ÉDITION QUE CETTE FICHE JOUE VRAIMENT — LA SIENNE QUAND ELLE L'ÉCRIT, CELLE DE SA CLASSE SINON (décision de
## l'auteur, 5 janv. 2027 : « laisse la fiche en prioritaire si elle l'écrit »).
## ⭐⭐⭐⭐⭐ MÊME CONTRAT QUE `get_terme_attaque` ET `get_scaling_dd` : le SPÉCIFIQUE l'emporte, et « rien d'écrit »
## renvoie au GÉNÉRAL. Une classe réglée en 4e entraîne donc avec elle toutes ses fiches muettes, et une fiche qui
## déclare autre chose (les deux assassins du bestiaire Wizardry, l'un en 3e et l'autre en 4e) garde la sienne.
## ⚠️⚠️ C'EST LA SEULE PORTE DE LECTURE DE L'ÉDITION : le champ peut porter `EDITION_SELON_LA_CLASSE` (-1), une
## valeur qui n'a de sens nulle part ailleurs — ni dans un `match`, ni dans un calcul, ni à l'écran.
func get_edition() -> GameConstants.EditionD20:
	if edition >= 0:
		return edition
	var def_classe := get_definition_classe()
	if def_classe != null:
		return def_classe.edition
	return GameConstants.EditionD20.EDITION_5


## LA TABLE D'ATTAQUE DE LA CLASSE DE CETTE FICHE, lue au niveau du personnage. 0 quand elle n'en déclare
## aucune — c'est le DÉFAUT de `DefinitionClasse.attaque`, et ce que portent les classes de 4e et de 5e, où
## c'est le TERME qui parle.
##
## ⚠️⚠️ ELLE EST LUE, JAMAIS GRAVÉE (5 janv. 2027) : la graver EN PLUS la comptait deux fois, puisque le terme
## la relit — mesuré, une classe déclarant « niveau / 2 » donnait 4 au niveau 5 au lieu de 2.
func _progression_d_attaque_de_la_classe() -> int:
	var def_classe := get_definition_classe()
	if def_classe == null:
		return 0
	return def_classe.get_attaque(level)


## ⭐⭐⭐⭐ LE TERME GÉNÉRAL DE L'ÉDITION, calculé sur le NIVEAU de cette fiche — L'ATTAQUE EXCEPTÉE, qui a le sien
## (voir `get_terme_attaque` et `get_terme_edition`).
##
##   • 3e : 0 — la table d'attaque de la classe EST le bonus, et les compétences se paient en points ;
##   • 4e : niveau / 2, arrondi vers le bas — ce que la 4e ajoute à sa CA, son initiative et ses sauvegardes ;
##   • 5e : le bonus de maîtrise — ce que la 5e ajoute à ses sauvegardes MAÎTRISÉES et à ses compétences.
##
## ⚠️⚠️ L'ATTAQUE N'Y PASSE PLUS (5 janv. 2027) : elle se lit par `get_terme_edition`, qui rend le terme de la
## FICHE (ou de sa CLASSE) PLUS la table de la classe, quelle que soit l'édition. L'auteur : « le reste comme vu
## précédemment (CA, sauvegardes, initiative, compétences) pour le moment ça reste comme c'est actuellement » —
## c'est donc ICI, et nulle part ailleurs, que ces trois-là trouvent leur terme.
## ⚠️ Les deux formules restent des CONSTANTES PARTAGÉES (la 4e avec la croissance « demi-niveau » du DD, la 5e
## avec celle du DD), donc aucun nombre n'est recopié.
## ⚠️ C'EST LE TERME GÉNÉRAL, ET LE TERME DE LA 3e N'Y PASSE PAS (24 déc. 2026) : celui de la 3e ne vaut que
## pour ses trois SAUVEGARDES — son ATTAQUE se lit par `get_terme_edition`, avec la table que la CLASSE déclare.
## Ici la 3e vaut 0, et c'est voulu : une compétence de 3e se paie en points.
func get_bonus_edition() -> int:
	match get_edition():
		GameConstants.EditionD20.EDITION_4:
			return Formules.valeur(GameConstants.TERME_DEMI_NIVEAU, level, false)
		GameConstants.EditionD20.EDITION_5:
			return Formules.valeur(GameConstants.DD_BONUS_DE_MAITRISE, level, false)
	return 0


## ⭐ CE QUE L'ÉDITION AJOUTE À UNE GRANDEUR DONNÉE. C'est le SEUL endroit qui sache quelle édition
## touche quoi :
##   • la CA et l'initiative : la 4e seulement (la 5e n'y touche pas) ;
##   • l'attaque : les TROIS, et par la MÊME lecture — le TERME de la fiche ou de sa classe PLUS la TABLE de la
##     classe (voir `get_terme_attaque`, `terme_attaque` et `DefinitionClasse.terme_attaque`), lue AVANT le match
##     ci-dessous puisqu'elle ne dépend plus de l'édition ;
##   • les trois sauvegardes : la 3e (maîtrisée « 2+niveau/2 », ordinaire « niveau/3 »), la 4e (niveau/2
##     pour les trois) et la 5e (le seul maître-mot) ;
##   • les compétences : la 3e les paie en POINTS — c'est donc le RANG qui compte —, la 4e les touche
##     toutes, la 5e celles dont le degré n'est pas nul, et au prorata du degré (à demi = la moitié du
##     bonus, expertise = le double).
## Tout le reste — PV, réserves, dégâts d'arme, résistances — n'y touche jamais.
func get_terme_edition(nom_stat: String) -> int:
	# ⭐⭐⭐⭐⭐ L'ATTAQUE SE LIT PARTOUT DE LA MÊME FAÇON, AVANT TOUT MATCH (5 janv. 2027, décision de l'auteur :
	# « on lit ensuite l'attaque quelle que soit l'édition (3e/4e/5e) : terme + table ») :
	#
	#     le TERME de l'édition — écrit sur cette FICHE, sinon sur sa CLASSE, comme la croissance du DD —
	#     PLUS la TABLE de la classe (`DefinitionClasse.attaque`).
	#
	# C'est ce qui donne, EN DONNÉES : la 3e n'écrit aucun terme et laisse parler sa table ; la 4e écrit
	# « niveau / 2 » et la 5e la maîtrise, toutes deux avec une table vide. Le moteur ne sait donc plus quelle
	# édition ajoute quoi — il lit ce qu'on lui donne, et une classe qui veut « +1 de plus que les autres »
	# l'écrit sans qu'un seul fichier de code ne bouge.
	# ⚠️ LES DEUX MOITIÉS SONT VIDES PAR DÉFAUT : rien ne change pour qui n'écrit rien (mesuré le 5 janv. 2027).
	if nom_stat == "attaque":
		return Formules.valeur(get_terme_attaque(), level, false) + _progression_d_attaque_de_la_classe()
	var est_competence := nom_stat in COMPETENCES_CONNUES
	# ⚠️ PAR `get_edition()`, JAMAIS PAR LE CHAMP : une fiche muette (le défaut) joue l'édition de sa CLASSE.
	match get_edition():
		GameConstants.EditionD20.EDITION_3:
			# ⭐⭐⭐ LA 3e DONNE AUSSI UN TERME À SES SAUVEGARDES, ET À ELLES SEULES (demande de l'auteur,
			# 24 déc. 2026 : « maitrisée: 2 + niveau/2, non maitrisée: niveau/3 »). C'est la MÊME paire
			# que la 5e — la sauvegarde MAÎTRISÉE par la classe contre les autres —, seuls les nombres
			# changent : la maîtrisée suit le niveau de près, l'ordinaire de loin.
			# ⚠️ LES FORMULES SE LISENT, ELLES NE S'ÉCRIVENT PAS ICI : elles vivent dans GameConstants,
			# à côté des autres réglages d'édition, et c'est là-bas qu'on les règle.
			if nom_stat in GameConstants.CARACTERISTIQUES_DE_SAUVEGARDE:
				var formule := GameConstants.TERME_SAUVEGARDE_ORDINAIRE_EDITION_3
				if nom_stat in sauvegardes_maitrisees:
					formule = GameConstants.TERME_SAUVEGARDE_MAITRISEE_EDITION_3
				return Formules.valeur(formule, level, false)
			# ⚠️⚠️ ET RIEN D'AUTRE : une COMPÉTENCE, en 3e, se paie en POINTS — ce que le niveau y ajoute,
			# c'est donc le RANG que le joueur y a investi, et rien d'autre. Tout le reste (CA, initiative,
			# PV, réserves, dégâts) garde son terme nul.
			return get_rang_competence(nom_stat) if est_competence else 0
		GameConstants.EditionD20.EDITION_4:
			# La 4e ajoute la moitié du niveau à tout ce qui se compare… compétences comprises.
			if not est_competence and not (nom_stat in STATS_DE_L_EDITION_4):
				return 0
			var total := get_bonus_edition()
			# …et une compétence qu'elle a ENTRAÎNÉE (choisie à la création) reçoit en plus un
			# entraînement FIXE : la 4e ne le fait pas grandir avec le niveau, c'est justement
			# ce qui distingue son « entraîné » de la maîtrise de la 5e.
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


## ⭐ LES TROIS DEGRÉS DE LA 5e, en un seul endroit. Ils sont LUS par get_terme_edition (qui
## multiplie la maîtrise de l'édition) et posés par la fiche — jamais par un écran, qui ne
## connaît que deux gestes : cocher une maîtrise, puis (si la classe en donne) une expertise.
const DEMI_MAITRISE := 0.5
const MAITRISE := 1.0
const EXPERTISE := 2.0


## Le degré de maîtrise d'une compétence : 0.0 quand la fiche ne dit rien, 0.5 = à demi, 1.0 =
## maîtrise, 2.0 = expertise. Même règle de lecture que le rang : les deux noms de
## « Crochetage / Désamorçage » partagent le même degré.
##
## ⭐ LA DEMI-MAÎTRISE EST UN TRAIT DE CLASSE, PAS UN CHOIX : le barde en a sur tout ce qu'il ne
## maîtrise pas, sa liste comprise ou non. Elle se LIT donc ici et ne s'écrit jamais dans
## `degres_competences` — autrement elle compterait comme un des choix de la classe, et
## disparaîtrait au premier changement d'édition.
func get_degre_competence(competence: String) -> float:
	var cle := GameConstants.competence_principale(competence)
	var degre := float(degres_competences.get(cle, 0.0))
	if degre > 0.0:
		return degre
	# ⭐⭐⭐⭐⭐ CE QU'UN KIT A APPRIS — le passé, aujourd'hui (6 janv. 2027, demande de l'auteur : « un champ
	# compétences maîtrisées pour la 5ᵉ »). ⚠️⚠️ IL SE LIT APRÈS LE DICTIONNAIRE, ET C'EST IMPORTANT : une EXPERTISE
	# (degré 2.0, écrite dans `degres_competences`) doit continuer de gagner sur la maîtrise du passé, sinon un
	# voleur dont le passé savait déjà se cacher ne pourrait jamais y devenir expert.
	# ⚠️ Cet ordre vaut pour les TROIS lectures qui passent par ici — `get_terme_edition` (le bonus de la 5ᵉ et
	# l'entraînement de la 4ᵉ), `get_marque_competence` (la pastille M/E de la fiche) et `competence_est_maitrisee`
	# (la case de l'écran) —, donc le passé s'affiche et se jette comme n'importe quelle maîtrise.
	if maitrises_des_kits.has(cle):
		return MAITRISE
	var def_classe := get_definition_classe()
	# ⚠️ La demi-maîtrise est une règle de la 5e (« touche-à-tout ») : en 4e le terme de l'édition
	# lit « degré > 0 » pour décider de l'entraînement fixe, et un degré de 0.5 y donnerait +5 sur
	# TOUTES les compétences. En 3e, elle n'existe pas non plus (les rangs se paient).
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


## ⭐⭐⭐⭐⭐ Vrai si c'est un KIT QUI A APPRIS CETTE COMPÉTENCE — le passé d'un personnage, aujourd'hui.
##
## ⚠️⚠️ C'EST LA QUESTION QUE L'ÉCRAN POSE POUR NE PAS LAISSER DÉCOCHER CE QU'ON N'A PAS CHOISI (voir
## `SelecteurCompetences`) : la case d'un savoir de passé s'affiche cochée et RESTE cochée, parce que
## `definir_degre_competence(cle, 0.0)` efface un degré mais n'efface pas un passé. Sans cette distinction, la case
## reviendrait cochée toute seule sous le doigt du joueur, sans rien lui expliquer.
func est_une_maitrise_de_kit(competence: String) -> bool:
	return maitrises_des_kits.has(GameConstants.competence_principale(competence))


## LE GESTE QUI POSE UNE MAÎTRISE VENUE D'UN KIT (le passé) : elle s'ajoute à la liste, en identifiant normalisé, et
## ne touche JAMAIS `degres_competences` — donc elle ne consomme aucun des choix de la classe et ne peut pas être
## confondue avec un choix du joueur.
##
## ⚠️ ELLE EST REPLAYABLE : rappeler ce geste pour une compétence déjà apprise ne la double pas (c'est une liste,
## pas un compteur), et une EXPERTISE déjà posée n'est pas rabaissée (elle vit dans le dictionnaire, qui gagne).
## Rend false quand il n'y avait rien à faire — un nom de compétence que le moteur ne connaît pas est ignoré en
## silence, comme un identifiant introuvable ailleurs dans une fiche.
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


## ⭐ LE SIGLE qui explique un bonus de compétence sur une ligne de fiche : le RANG de la 3e, le
## DEGRÉ de la 4e/5e — « R3 », « D » (à demi), « M » (maîtrise), « E » (expertise). Vide quand il
## n'y a rien à dire : c'est alors le simple bonus de la classe ou de la race, et l'écrire serait du
## bruit.
##
## ⚠️ C'est une RÈGLE d'affichage, pas de la mise en forme : « R3 » ne veut rien dire en 5e et
## « maîtrisée » ne veut rien dire en 3e. Les écrans ne font que poser le sigle — c'est pour ça qu'il
## est ici, avec les nombres qu'il décrit, et pas dans un écran.
func get_marque_competence(competence: String) -> String:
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


## ⭐ LE PLAFOND DE DEXTÉRITÉ DE LA CA : le plus restrictif des objets portés (voir
## FicheItem.max_dexterity_bonus), ou -1 quand rien ne limite — un personnage sans armure n'a aucun
## plafond. C'est la pièce la PLUS restrictive qui l'emporte, jamais la somme.
func get_plafond_de_dexterite() -> int:
	var plafond := -1
	for item: FicheItem in equipement.values():
		if item == null or item.max_dexterity_bonus < 0:
			continue
		plafond = item.max_dexterity_bonus if plafond < 0 \
			else mini(plafond, item.max_dexterity_bonus)
	return plafond


## ⭐ CE QUE LA DEXTÉRITÉ DONNE À LA CA, PLAFOND DES ARMURES COMPRIS. C'est le seul endroit qui
## applique ce plafond, et il ne touche PAS la caractéristique : un personnage en armure lourde garde
## sa Dextérité pour ses jets de sauvegarde, ses compétences et son initiative — c'est sa DÉFENSE qui
## n'en profite plus (voir GameConstants.Stat et FicheItem.max_dexterity_bonus).
func get_modificateur_dexterite_pour_la_ca() -> int:
	var modificateur := get_modificateur("dexterite")
	var plafond := get_plafond_de_dexterite()
	return modificateur if plafond < 0 else mini(modificateur, plafond)


## ⭐⭐⭐ LA VALEUR PAR DÉFAUT DU SOCLE DE LA CA (10) : celle que toute fiche neuve porte et que la création de
## personnage écrit (`creation_personnage.creer`).
##
## ⚠️⚠️ ELLE N'EST PLUS UNE PARTIE DE LA FORMULE (5 janv. 2027, décision de l'auteur : « oui tu peux faire
## valeur = socle »). La CA d'un héros vaut désormais **le champ `classe_armure`** + la Dextérité du moment + l'armure
## naturelle de sa race (voir la branche « classe_armure » de get_stat_totale). Cette constante était autrefois
## ajoutée À LA PLACE du champ — ce qui rendait inopérante toute armure naturelle écrite sur une fiche (mesuré : 10,
## 12, 15 et 18 donnaient tous 12). Elle reste donc ce qu'elle doit être : le défaut du champ, et rien d'autre.
const BASE_DE_LA_CA: int = 10


## ⭐ LA PART CARACTÉRISTIQUE D'UNE SAUVEGARDE du d20 : la MEILLEURE de ses deux caractéristiques.
## La Vigueur vaut donc la Force OU la Constitution, les Réflexes l'Intelligence OU la Dextérité, la
## Volonté la Sagesse OU le Charisme (voir GameConstants.CARACTERISTIQUES_DE_SAUVEGARDE).
##
## ⚠️ C'est le MODIFICATEUR qui se compare, pas la caractéristique — mais les deux vont ensemble,
## puisque le modificateur monte avec elle. Une sauvegarde sans source (le d100, un nom inconnu)
## rend 0 : elle n'a rien à ajouter.
func get_modificateur_de_sauvegarde(sauvegarde: String) -> int:
	var caracteristiques := GameConstants.get_caracteristiques_de_sauvegarde(sauvegarde)
	if caracteristiques.is_empty():
		return 0
	var meilleur := get_modificateur(str(caracteristiques[0]))
	for index in range(1, caracteristiques.size()):
		meilleur = maxi(meilleur, get_modificateur(str(caracteristiques[index])))
	return meilleur


## ⭐⭐⭐⭐⭐ LA PART DE CARACTÉRISTIQUE D'UNE SAUVEGARDE, LUE EN DIRECT, comme la CA lit sa Dextérité.
## Le champ `vigueur` / `reflexe` / `volonte` d'une fiche ne porte qu'un ÉCART, et c'est ICI que la caractéristique
## s'ajoute (voir get_stat_totale).
##
## ⚠️⚠️ CE QU'ON RÉPARE (16 déc. 2026) : la caractéristique était GRAVÉE dans le champ à la création, comme la CA
## avant elle — « un objet, un buff, une montée de niveau ou un réglage d'atelier ne bougeaient donc plus jamais une
## sauvegarde ». C'est le même défaut, et la même correction que celle de la CA quelques lignes plus bas.
##
## ⭐⭐⭐⭐⭐ D'OÙ VIENT CETTE CARACTÉRISTIQUE — DEUX CAS (5 janv. 2027, décision de l'auteur : « champ 0 + la
## caractéristique maîtrisée », voir `caracteristiques_maitrisees`) :
##   • LA FICHE NOMME LA SIENNE — c'est le cas d'une créature venue d'un classeur, dont les SIX jets de sauvegarde
##     doivent tenir dans nos TROIS : quand elle MAÎTRISE la sauvegarde et que ce champ nomme une de ses deux
##     caractéristiques, c'est celle-là qui parle (« Dex +9 » du compendium reste « Dex +9 », même si l'Intelligence
##     de la créature est plus forte) ;
##   • SINON, LA MEILLEURE DES DEUX — un héros, et toute sauvegarde non maîtrisée : la règle de toujours.
##
## ⚠️ UNE SEULE FICHE RESTE HORS JEU : celle d'une partie dont le système n'est PAS le d20. Les nombres du classeur
## du d100 sont des totaux, et c'est sous cette condition que le champ était gravé autrefois.
##
## ⚠️⚠️ LA BRANCHE `classe == MONSTRE` A DISPARU LE 5 JANV. 2027, comme celle de la CA : un monstre se calcule
## exactement comme un héros. Sa fiche ne porte plus le TOTAL de son compendium mais l'écart que le moteur ajoute
## par-dessus — 0 quand le compendium suit sa propre formule. La passe des 734 fiches du bestiaire d20
## (`Outils/caracteristiques_maitrisees_des_monstres.gd`) a réécrit les deux à la fois sans changer un seul jet joué.
func get_part_de_caracteristique_de_sauvegarde(sauvegarde: String) -> int:
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		return 0
	if sauvegarde in sauvegardes_maitrisees:
		for nom in GameConstants.get_caracteristiques_de_sauvegarde(sauvegarde):
			if caracteristiques_maitrisees.has(str(nom)):
				return get_modificateur(str(nom))
	return get_modificateur_de_sauvegarde(sauvegarde)


## ⭐⭐ LA CIBLE PORTE-T-ELLE UNE ARMURE ? — un objet ÉQUIPÉ qui donne une défense (`bonus_classe_armure`,
## la colonne « E-Def » des objets du classeur comme l'armure du d20). C'est la question que se pose un
## effet qui refuse de se poser sur une armure : voir EffetCapacite.stack_with_armor, et get_stat_totale
## plus bas, seul endroit qui s'en sert.
##
## ⚠️ Ce qui est DANS LE SAC ne compte pas, seul l'équipé — même lecture que get_penalite_armure.
##
## ⭐⭐ `sauf` répond à une autre question : « en porte-t-il une AUTRE que celle-ci ? » C'est celle que
## se pose un OBJET qui refuse de se poser sur une armure (voir FicheItem.stack_with_armor) : sans
## cela, ses propres +2 de CA le feraient passer pour une armure et il s'annulerait lui-même.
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
	# ⚠️ « attaque », « magie », « defense » et « mdf » sont les quatre DÉRIVÉES du d100
	# (GameConstants.STATS_DERIVEES_D100) : elles partent d'une CARACTÉRISTIQUE, pas d'une table.
	# ⚠️⚠️ « ATTAQUE » EXISTE DANS LES TROIS SYSTÈMES, MAIS ELLE N'A QU'UNE SOURCE EN d20 : là, la
	# table de la classe EST la valeur, et il n'y a donc rien à ajouter. Partout ailleurs — le d100
	# et le SRPG, qui se lit comme lui (« le socle d100 ») — elle part de la FORCE.
	# Une partie ne joue qu'un système, donc le branchement est net.
	#
	# Leur source est la caractéristique TOTALE, pas son champ brut : chez Alys le classeur
	# donne « Att 10 = For 8 + E-Att 2 », et ce For 8 est déjà son total (objets et états
	# compris). On rappelle donc get_stat_totale() — la récursion s'arrête toujours sur une
	# vraie caractéristique, qui lit son champ. Les bonus PROPRES de la dérivée (E-Mag, un buff
	# de Magie) s'ajoutent ensuite, une seule fois.
	match nom_stat:
		"classe_armure":
			# ⭐⭐⭐⭐⭐ UN SEUL CALCUL POUR TOUT LE MONDE (5 janv. 2027 — décision de l'auteur : « ok on va unifier
			# tout le monde dans la façon d'écrire la CA… l'erreur au départ c'est d'être parti lors de l'import sur
			# valeur = CA totale alors qu'elle aurait dû déduire le modificateur de dextérité »).
			#
			#   • le d100 ne lit pas ce champ (sa défense est « Constitution + bonus ») ;
			#   • PARTOUT AILLEURS — un héros, une créature du bestiaire, une créature d'une autre classe de
			#     créature — la CA vaut : le champ (le SOCLE), plus la Dextérité du moment (plafonnée par les
			#     armures), plus l'armure NATURELLE de la race. Le terme de l'édition, les objets, les états et les
			#     dons s'ajoutent ensuite, comme pour toute statistique.
			#
			# ⚠️⚠️ CE QU'IL A FALLU POUR Y ARRIVER, ET DANS CET ORDRE : la formule partait de la CONSTANTE
			# `BASE_DE_LA_CA` (10) et ignorait donc le champ (10, 12, 15 et 18 donnaient tous 12). Une fois le champ
			# lu, il restait la branche `classe == MONSTRE`, qui prenait le champ pour un TOTAL : le bestiaire y
			# écrivait la CA de son compendium, et la Dextérité ne pouvait plus s'y ajouter sans la doubler. C'est
			# CETTE ÉCRITURE-LÀ qui était l'erreur, pas la lecture.
			#
			# ⭐⭐ D'OÙ LA PASSE DU 5 JANV. 2027 (`Outils/ca_nette_des_monstres.gd`) : 563 fiches du bestiaire d20
			# ont été réécrites, non pas en changeant leur CA, mais en y retirant ce que le moteur ajoute —
			# `champ − (Dextérité + armure de race)`. La CA jouée n'a pas bougé d'un point (mesuré sur les 913
			# fiches : 913 identiques), et c'est désormais leur fiche qui porte la valeur NETTE de leur compendium.
			# ⚠️ Un import doit donc écrire la CA NETTE lui aussi (voir les deux outils d'import).
			#
			# ⚠️ LA VALEUR PAR DÉFAUT DU CHAMP EST 10, ET ELLE EST LA BASE DU d20 : une fiche dont la Dextérité vaut
			# 10 (modificateur 0) et dont la race ne dit rien joue donc exactement son champ — c'est le cas des 350
			# fiches que la passe n'a pas touchées.
			if GameState.systeme_de_regles == GameConstants.SystemeRegles.D100:
				total = classe_armure
			else:
				total = classe_armure + get_modificateur_dexterite_pour_la_ca() \
					+ get_classe_armure_de_la_race()
		"attaque":
			# ⚠️⚠️ LE SRPG SE LIT COMME LE d100 (défaut signalé par l'auteur, 21 déc. 2026 : « dans la feuille la
			# dérivée attaque ne compte que l'arme on dirait » — sa fiche annonçait « Att : 2 », soit le SEUL bonus
			# de sa hache, sans sa Force de 9). Le SRPG descend du d100 (« le socle d100 ») : sa source est donc la
			# Force, et c'est la branche du d20 qui l'en privait.
			# ⚠️ SEUL LE d20 GARDE L'AUTRE LECTURE : là, la table de la classe EST la valeur (il n'y a rien à
			# ajouter). L'inversion est volontaire — un système ajouté demain doit descendre du même socle, pas
			# hériter du d20 par accident.
			if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20:
				total = bonus_attaque
			else:
				# Le classeur écrit « Att 13 = For 6 + B-Att 7 » : le bonus de la fiche s'ajoute à
				# sa source.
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
		# ⭐⭐⭐ UN ÉCART PLUS LA CARACTÉRISTIQUE, LUE EN DIRECT (voir
		# get_part_de_caracteristique_de_sauvegarde) : c'est ce qui fait qu'une ceinture de
		# Constitution, un buff ou une montée de caractéristique compte enfin dans la sauvegarde. ⭐⭐ Et chez une
		# créature importée, c'est LA CARACTÉRISTIQUE QU'ELLE MAÎTRISE qui parle (`caracteristiques_maitrisees`),
		# même si l'autre est plus forte : c'est ainsi que six jets de compendium tiennent dans trois sauvegardes.
		"vigueur": total = vigueur + get_part_de_caracteristique_de_sauvegarde("vigueur")
		"reflexe": total = reflexe + get_part_de_caracteristique_de_sauvegarde("reflexe")
		"volonte": total = volonte + get_part_de_caracteristique_de_sauvegarde("volonte")
		"mr": total = mr
		# ⭐⭐ LA RÉSISTANCE MAGIQUE AUX ÉTATS (voir le champ, tout en haut) : comme la RM, c'est un
		# POURCENTAGE, et le champ de la fiche en est la BASE. Les objets équipés, les états et les dons
		# s'y ajoutent aux étapes 2 à 4 — c'est ce TOTAL que lit ReglesCombat.resister_aux_statuts.
		"statuts_resistance": total = statuts_resistance
		# ⭐ La DISSIMULATION, comme la RM, est un POURCENTAGE : le champ de la fiche en est la BASE
		# (« Base 20 % »), et les objets équipés, les états (« Flou » 20 %, « Dissimulation » 50 %)
		# et les dons passifs s'y ajoutent aux étapes 2 à 4. C'est ce TOTAL que lit
		# ReglesCombat.dissimule — jamais le champ seul.
		"dissimulation": total = dissimulation
		"penetration_sorts": total = penetration_sorts
		# ⭐⭐ LE DD ET L'ATTAQUE DES SORTS partent de ZÉRO : ce sont des valeurs qui se CALCULENT
		# ailleurs (voir EffetCapacite.get_dd et FicheCapacite.get_attaque_de_sort), à partir de la
		# base du catalogue, de la caractéristique du lanceur et de la table de sa classe. Ce que ce
		# nom porte, ce sont les BONUS qui s'y ajoutent — un don « +1 au DD de vos sorts », l'arme
		# d'un mage, et le malus d'action de la fatigue. Les confondre avec la valeur finale
		# compterait la base deux fois.
		"dd": total = 0
		"attaque_sort": total = 0
		# ⭐⭐⭐⭐⭐ LA STATISTIQUE DE LA LEVÉE D'ÉTATS, pour la MÊME raison que les deux du dessus (décision de
		# l'auteur, 25 déc. 2026 : « on pourrait avoir "dispel check" qui permettrait d'y attribuer des bonus
		# via don/item »). Elle ne porte QUE des bonus, et elle a UN SEUL lecteur (`bonus_de_levee`) : la
		# confondre avec une valeur finale compterait la base deux fois.
		# ⚠️ LES EMPLACEMENTS SUPPLÉMENTAIRES, EUX, NE SONT PAS ICI : « +1 emplacement de niveau 3 » est
		# `EMPLACEMENTS_SORTS`, lu par `get_slots_max(niveau)` — deux choses différentes, deux mécaniques.
		"jet_de_levee": total = 0
		# ⭐⭐⭐⭐⭐ LES DEUX GRANDEURS DE L'ÉDITION (25 déc. 2026), même raison que celles du dessus : elles ne
		# portent QUE des bonus, et chacune a UN SEUL lecteur — `niveau_de_lanceur()` pour la première (le
		# « caster level bonus » du 3e : le niveau du lanceur), `slots_de_scaling(slots_en_plus)` pour la
		# seconde (le « slot scaling bonus » du 5e : la puissance d'un sort, JAMAIS l'emplacement payé).
		"niveau_de_lanceur": total = 0
		"bonus_de_scaling": total = 0
		"sr": total = sr
		"dr": total = dr
		"er": total = er
		# Les compétences se lisent comme des caractéristiques : leur champ est la base, et
		# les états et les DONS s'y ajoutent à l'étape 3 comme partout ailleurs.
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
		# L'initiative, le nombre d'attaques et les trois maxima des réserves : le CHAMP est le
		# cas de base, les états et les dons s'y ajoutent à l'étape 3 comme partout ailleurs.
		# ⭐ LE BONUS AUX DÉGÂTS : le champ est sa base, et tout le reste (objets, états, dons) s'y
		# ajoute aux étapes suivantes, comme pour n'importe quelle statistique. C'est la valeur que
		# lisent l'attaque (attaquer_avec_arme) et les sorts (combat.gd) — une seule lecture pour
		# les deux méthodes.
		"degats": total = bonus_degats
		"initiative": total = initiative
		"nb_attaques": total = nb_attaques
		# ⭐⭐⭐⭐⭐ LES RÉSERVES D'ACTIONS DU TOUR (11 janv. 2027) : le champ est la BASE, et les états, dons et
		# objets s'y ajoutent aux étapes 3 et 4 comme pour toute statistique. C'est ce total que verse
		# `ActionsDeCombat.reinitialiser_le_tour` dans `actions_restantes` / `minor_actions_restantes`.
		"actions": total = actions
		"actions_mineures": total = minor_actions
		"attaques_main_secondaire": total = attaques_main_secondaire
		# ⭐⭐⭐ LA PÉNALITÉ DE LA MAIN SECONDAIRE (18 déc. 2026) : son champ est la BASE, comme les deux du
		# dessus — c'est ce qui permet à un DON de la RÉDUIRE sans qu'on touche jamais à la fiche, et c'est
		# toute la raison d'en avoir fait une statistique (voir EffectTarget.PENALITE_MAIN_SECONDAIRE).
		"penalite_main_secondaire": total = penalite_main_secondaire
		# ⭐⭐⭐ LES PV : le champ est la BASE (la somme de TOUS les dés de vie), et le reste s'y ajoute À LA
		# LECTURE — « niveau × modificateur » de Constitution (voir get_pv_de_constitution) et le bonus de
		# PV par niveau de la race (voir get_pv_bonus_de_race). C'est ce qui rend un changement de
		# Constitution, ou un niveau gagné, vivant à n'importe quel niveau au lieu d'être figé à la création.
		"pv_max": total = pv_max + get_pv_de_constitution() + get_pv_bonus_de_race()
		"mp_max": total = mp_max
		"sp_max": total = sp_max
		
	# 1bis. LE TERME DE L'ÉDITION (d20 seulement)
	#
	# ⚠️ Il ne s'applique QUE dans une partie en d20 : une fiche du d100 porte elle aussi le champ
	# `edition` (à sa valeur par défaut), et lui ajouter un bonus de maîtrise serait un non-sens.
	# Le terme se calcule sur le NIVEAU DE CETTE FICHE, donc deux créatures d'éditions différentes
	# dans le même combat reçoivent chacune le sien.
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20:
		total += get_terme_edition(nom_stat)

	# 2. LES OBJETS ÉQUIPÉS, 3. LES ÉTATS ACTIFS, 4. LES DONS — les trois se lisent ici, et la
	#    question n'est plus « d'où vient le modificateur » mais « SE CUMULE-T-IL ».
	#
	# ⭐⭐ LA RÈGLE (décision de l'auteur) : `total = la base + TOUS les cumulables + UN SEUL
	# non cumulable`. Un OBJET et un DON se cumulent par défaut — deux anneaux +1 donnent +2, deux
	# dons se cumulent ; un ÉTAT, non : deux renforts sur la même valeur n'en laissent qu'un, et
	# c'est le plus fort de la famille du DERNIER POSÉ. Chacun peut dire le contraire — c'est le
	# « sauf cas particuliers » : voir GameConstants.Cumul, EffetCapacite.cumul et FicheItem.
	# cumulable.
	#
	# ⚠️ L'ORDRE de lecture est l'ordre de la liste des concurrents, et il compte : les objets
	# d'abord, puis les états, puis les dons (c'est l'ordre de _modificateurs, où les états sont
	# dans leur ordre d'application). C'est ce qui fait du DERNIER POSÉ le maître quand deux valeurs
	# s'opposent.
	var cumulables := 0
	var concurrents: Array[Dictionary] = []
	for item: FicheItem in equipement.values():
		if item == null:
			continue
		# ⭐⭐ L'ARMURE DÉJÀ PORTÉE, CÔTÉ OBJET (voir FicheItem.stack_with_armor) : une pièce qui refuse
		# de se poser sur une armure est écartée AVANT la règle de cumul, exactement comme un effet
		# juste en dessous — même règle, même endroit, et elle ne prend la place de personne.
		# ⚠️ `porte_une_armure(item)` ignore la pièce elle-même : sinon ses propres +2 de CA la
		# déclareraient « armure » et elle ne compterait jamais.
		if not item.stack_with_armor and nom_stat in ["classe_armure", "defense"] and porte_une_armure(item):
			continue
		var bonus := _bonus_d_un_objet(item, nom_stat)
		if bonus == 0:
			continue
		if item.cumulable:
			cumulables += bonus
		else:
			concurrents.append({"valeur": bonus})
	# ⭐ UN SEUL PASSAGE sur _modificateurs() : il rend les ÉTATS ACTIFS (temporaires) puis les
	# CAPACITÉS PASSIVES, c'est-à-dire les DONS (permanents) — un don n'est qu'un état qui ne
	# s'arrête jamais. On demandait cette liste DEUX fois autrefois, une fois par famille ; elle ne
	# se parcourt plus qu'une, et les deux se décident par la même règle.
	for modif in _modificateurs():
		var eff: EffetCapacite = modif.get("effet")
		if eff == null or not _vise_la_stat(eff, cible_enum):
			continue
		# ⭐⭐ L'ARMURE DÉJÀ PORTÉE (voir EffetCapacite.stack_with_armor) : un effet qui monte la DÉFENSE
		# et refuse l'armure ne compte pas sur une cible armée. Il est écarté AVANT la règle de cumul,
		# et pas compté comme un concurrent : il ne prend donc la place de personne.
		# ⚠️ Seules les deux valeurs qui SONT une défense sont concernées : la CA du d20 et la Défense
		# du d100 — un « +2 en Force » n'a rien à voir avec l'armure qu'on porte.
		if not eff.stack_with_armor and nom_stat in ["classe_armure", "defense"] and porte_une_armure():
			continue
		var valeur := int(modif.get("valeur", 0))
		if _se_cumule(modif):
			cumulables += valeur
		else:
			concurrents.append({"valeur": valeur})
	total += cumulables + _gagnant_des_non_cumulables(concurrents)

	return total


## LA VALEUR DE BASE d'une caractéristique : celle que la FICHE porte — création, race, montée de
## niveau —, sans ce que les objets équipés, les états et les dons y ajoutent. C'est la moitié
## gauche du « FOR : 16 (+2) » de l'écran, et le SEUL endroit qui nomme ces champs.
##
## ⚠️ Seules les CARACTÉRISTIQUES du système ont une base : une DÉRIVÉE (« défense » = la
## Constitution + l'armure) part d'une autre valeur, elle n'en a pas. Elle rend donc 0, et c'est à
## l'appelant de savoir ce qu'il demande — c'est pourquoi l'écran ne s'en sert que pour les
## caractéristiques, celles de GameConstants.get_stats_du_systeme().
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


## CE QUE TOUT LE RESTE AJOUTE à une caractéristique : les objets équipés, les états en cours, les
## dons passifs, et le terme d'édition du d20. C'est le « (+2) » de l'écran — la différence entre
## le total qu'on jette et la valeur de base.
##
## ⚠️ Le signe compte : un objet ou un état qui PÉNALISE rend un nombre négatif, et c'est ce que
## l'écran doit montrer.
func get_bonus_de_stat(nom_stat: String) -> int:
	return get_stat_totale(nom_stat) - get_stat_base(nom_stat)


## ==============================================================================
## LES MAXIMUMS DES RÉSERVES (PV, magie, SP), modificateurs compris
## ==============================================================================
##
## ⚠️ C'est ICI qu'il faut lire un maximum de réserve — jamais le champ `pv_max` seul. Un don
## « +10 PV » (ou un état) écrit `cible_stat = PV_MAX` : sans passer par ces trois fonctions,
## le bonus ne serait vu ni par les soins, ni par le repos, ni par les barres des cartes.
##
## ⚠️ Elles ne DONNENT pas la réserve : elles en donnent la PLACE. Un personnage qui reçoit des
## PV maximum voit son « 20/30 » se remplir en se soignant ou au repos — l'équivalent d'un objet
## qui augmente le maximum à la D&D. C'est aussi ce qui permet à un don de race de compter dès
## la création (voir appliquer_definition_classe, qui remplit sur ces totaux).

## PV maximum.
func get_pv_max_totale() -> int:
	return maxi(0, get_stat_totale("pv_max"))


## ⭐⭐⭐ TIRER LES PV D'UN ENNEMI QUI ENTRE EN SCÈNE (demande de l'auteur, 25 déc. 2026 : « les tirer au
## lancement de chaque rencontre ... uniquement sur une option activée ou non », et « si aucune valeur de hd,
## repli sur la valeur de pv écrite »).
##
## C'est la SEULE porte de cette règle : elle lit le RÉGLAGE (`Options.get_pv_des_ennemis_tires`), LANCE les
## dés de vie de la créature — un jet, jamais un maximum, sans quoi cinq gobelins auraient encore les mêmes
## PV —, et remplit la créature au maximum de ce qu'elle vient de tirer.
##
## ⚠️⚠️ LE REPLI EST DANS LA GARDE, et c'est lui qui rend la règle universelle : sans dés de vie ÉCRITS (voir
## `hd`, dont le défaut est vide), la fiche n'est PAS touchée et ses PV font foi. Tout le bestiaire du d100 est
## dans ce cas ; le jour où il portera un `hd`, il entrera dans la danse sans qu'une ligne ne change ici.
##
## ⚠️⚠️ ELLE EST APPELÉE POUR TOUTE CRÉATURE QUI ENTRE EN SCÈNE, et à un seul endroit : `GroupeEnnemis.instance_de`,
## la porte par laquelle passent les bandes d'une rencontre, un renfort d'IA, un ALLIÉ INVOQUÉ par la troupe et la
## nouvelle forme d'une métamorphose (demande de l'auteur, 25 déc. 2026 : « les créatures invoquées alliées comme
## ennemis devraient avoir le même traitement à partir du moment où l'option est activée »).
## ⚠️ JAMAIS POUR UN HÉROS : sa fiche EST la partie, elle ne passe pas par cette porte, et ses PV sont gagnés
## niveau après niveau.
func tirer_les_pv_de_ses_des_de_vie() -> void:
	if not Options.get_pv_des_ennemis_tires():
		return
	var formule := hd.strip_edges()
	if DiceUtils.get_nombre_de_des(formule) <= 0:
		return
	pv_max = maxi(1, DiceUtils.get_value(formule, false))
	pv_actuels = pv_max


## ⭐⭐⭐ CE QUE LA CONSTITUTION AJOUTE AUX PV : « niveau × modificateur » (règle de l'auteur, 9 déc. 2026 :
## « un changement de constitution doit se refléter sur les pv quel que soit le niveau ! »).
##
## ⚠️ LE MODIFICATEUR EST LU À CHAQUE FOIS (base + objets + états + dons, voir get_modificateur) : c'est
## tout l'intérêt. Un anneau de Constitution +2 sur un héros de niveau 5 vaut +10 PV, tout de suite.
##
## ⚠️⚠️ ET SEULEMENT SI LA CLASSE LE PRÉVOIT (`pv_bonus_constitution`, vrai pour les classes du d20 ;
## absent du classeur du d100, qui donne ses PV d'un bloc) : c'est la DONNÉE qui tranche, jamais une
## condition sur le système de règles.
##
## ⭐⭐⭐⭐⭐ C'EST LA DONNÉE QUI TRANCHE, ET RIEN D'AUTRE (unification du 5 janv. 2027). Une classe qui verse le bonus
## de Constitution (`DefinitionClasse.pv_bonus_constitution`) le verse à TOUTES ses fiches ; celle qui ne le verse pas
## n'en verse aucun — et c'est le cas de la classe MONSTRE, dont le bestiaire écrit ses PV finaux (le compendium les
## donne d'un bloc : « 135 (18d10+36) », la Constitution comprise).
##
## ⚠️⚠️ IL Y AVAIT ICI UNE BRANCHE `classe == MONSTRE` QUI RENDAIT 0, ET ELLE ÉTAIT DÉJÀ REDONDANTE : mesurée, elle
## rendait 0 dans les deux cas (les 913 fiches du bestiaire : 0 fiche recevait quoi que ce soit). Elle a été retirée
## pour qu'une SEULE règle décide — celle de la donnée de la classe —, et non une condition sur la classe en plus.
##
## ⭐⭐⭐ ET LES DÉS DE VIE DE LA RACE COMPTENT COMME DES NIVEAUX (demande de l'auteur, 9 déc. 2026 :
## « cette race en guerrier niveau 1 aurait 4d8 (race) + 1d10 pvmax de base + 5x modificateur de
## constitution, comme si elle était niveau 5 ») : le multiplicateur est donc « le niveau DU
## PERSONNAGE + les dés de vie de sa race » — voir get_niveaux_de_race.
func get_pv_de_constitution() -> int:
	return (level + get_niveaux_de_race()) * get_pv_de_constitution_par_niveau()


## Le même apport, POUR UN SEUL NIVEAU : c'est ce que la Constitution donne aux PV en montant d'un cran.
## ⚠️ Il sert aussi à la montée de niveau, qui doit faire monter les PV ACTUELS du même montant — sinon le
## héros gagnerait une place qu'il ne pourrait remplir qu'en se soignant, et paraîtrait avoir perdu des PV.
func get_pv_de_constitution_par_niveau() -> int:
	var def_classe := get_definition_classe()
	if def_classe == null or not def_classe.pv_bonus_constitution:
		return 0
	return get_modificateur("constitution")


## ⭐⭐⭐ LES NIVEAUX QUE LA RACE AJOUTE (DefinitionRace.dv_race) : ses dés de vie comptent COMME des
## niveaux là où la Constitution se multiplie — « une race à 4d8 est niveau 5 dès le niveau 1 ». Le
## NOMBRE de dés suffit : leurs faces et leur somme sont affaire de PV, pas de niveau.
##
## ⚠️ Lue EN DIRECT sur la définition de la race, comme ses immunités : une race retouchée profite donc
## aussi aux personnages déjà créés. ⚠️ Ce n'est PAS le niveau du personnage : rien d'autre ne bouge —
## ni ses tables de classe, ni ses capacités, ni le prix de sa montée.
func get_niveaux_de_race() -> int:
	var def_race := get_definition_race()
	if def_race == null:
		return 0
	return DiceUtils.get_nombre_de_des(def_race.dv_race)


## ⭐ LES DÉS DE VIE DE LA RACE, LANCÉS : leur somme entre dans la BASE des PV, avec celle du dé de vie
## de la classe (voir appliquer_definition_classe). L'écriture est celle du moteur (« 4d8 »,
## « 2d6+1d8 »).
##
## ⭐⭐⭐ ILS SUIVENT LE RÉGLAGE DES PV DE NIVEAU 1, exactement comme le dé de la classe (demande de
## l'auteur, 9 déc. 2026 : « si on choisit le max au niveau 1 on maximize tout, si on lance les dés, on
## lance tout comme par défaut ») : au MAXIMUM quand `Options.get_pv_max_niveau_1()` le demande, et
## lancés sinon. Les deux dés — celui de la classe et ceux de la race — sont donc traités PAREIL : une
## race « puissante » ne donne pas un total fixe quand tout le reste de la partie se lance.
## ⚠️ C'EST UNE AFFAIRE DE CRÉATION, comme le dé de la classe : ces dés ne se relancent pas (la montée
## de niveau ne lance que celui de la classe, voir augmenter_niveau).
func lancer_les_des_de_vie_de_race() -> int:
	var def_race := get_definition_race()
	if def_race == null:
		return 0
	return maxi(0, DiceUtils.get_value(def_race.dv_race, Options.get_pv_max_niveau_1()))


## ⭐⭐⭐ CE QU'UN PERSONNAGE DE ROSTER REÇOIT EN ARRIVANT (voir GameState.charger_guilde_initiale) :
## ses PV pleins, et la règle de préparation de sa CLASSE.
##
## ⚠️ UN `.tres` DE ROSTER EST UN INSTANTANÉ : ce qui s'ajoute à la LECTURE — la part de Constitution
## (« niveau × modificateur »), le bonus de PV de la race — n'y est pas écrit, et ce que la CLASSE dit
## AUJOURD'HUI (elle exige la préparation des sorts, ou non : voir memorisation_requise) peut avoir
## changé depuis. Un héros qui arrive doit être jouable tel quel, sinon il traîne toute sa vie une
## avance perdue (12/16 PV) ou une règle que son catalogue applique partout ailleurs.
##
## ⚠️ C'EST LE MÊME GESTE QUE LA CRÉATION (voir appliquer_definition_classe, qui pose les deux), et il
## vient APRÈS la hissée du niveau de départ, pour qu'un roster qui part plus haut arrive plein lui
## aussi. Rien d'autre n'est recopié : ce qui est CUMULABLE (un don qui ajoute une sauvegarde, une
## caractéristique montée) ne se réécrit jamais au chargement.
func arriver_du_roster() -> void:
	var def_classe := get_definition_classe()
	if def_classe != null:
		memorisation_requise = def_classe.memorisation_requise
	arriver_plein()
	# ⭐⭐⭐ ET SES SORTS (6 janv. 2027, retour de l'auteur : « le clerc a "connaît toute sa liste" de coché,
	# cependant il n'apprend aucun sort en montant de niveau automatiquement » et « les personnages du roster
	# devraient avoir un choix/ajout de sorts si leur liste actuelle est plus petite que ce dont ils ont le
	# droit — ce n'est pas le cas actuellement »).
	# ⚠️ UN PERSONNAGE DE ROSTER N'ÉTAIT JAMAIS PASSÉ PAR LÀ : la naissance et la montée de niveau donnent les
	# sorts d'une classe, mais une fiche écrite à la main (ou importée) traverse l'une sans l'autre — elle
	# gardait donc le grimoire de son instantané, soit rien du tout, soit moins que son dû.
	rattraper_les_sorts_manquants()
	# ⭐⭐⭐ ET SON SIGNE DE CHANCE (d20 seulement) : un personnage de ROSTER en tire un en entrant en jeu,
	# exactement comme une recrue du centre d'entraînement — demande de l'auteur (10 déc. 2026) : « A la
	# création au centre d'entraînement ou à l'initialisation du roster de base, chaque personnage tire une
	# capacité parmis celles listées dans le dossier "res://Resources/Feats/Lucky signs/" ».
	# ⚠️ C'EST ICI PARCE QUE C'EST LE SEUL ENDROIT DE CE RATTRAPAGE (voir GameState.charger_guilde_initiale) :
	# ce qu'un personnage de roster reçoit en arrivant se lit à un seul endroit, et celui-ci est le sien.
	SignesDeChance.donner_a(self)


## ⭐⭐⭐ UN PERSONNAGE QUI ARRIVE QUELQUE PART ENTRE PLEIN (17 déc. 2026 — retour de l'auteur : « les pv des
## personnages d20 dans l'arène ne sont pas au maximum si on change leur niveau ou leur constitution avant de
## commencer un combat »).
##
## ⚠️⚠️ CE N'EST PAS UNCONFORT, C'EST UNE NÉCESSITÉ DE LECTURE : le maximum d'une fiche ne se STOCKE pas, il se
## LIT (`get_pv_max_totale` — le niveau, la Constitution, la race, les objets portés). Un modèle de roster, lui, est
## un INSTANTANÉ : celui du guerrier d'essai dit « 9 / 13 », donc une COPIE montée au niveau 5 commence à 45 / 49 —
## mesuré le 17 déc. 2026 dans l'arène, à TOUS les niveaux, avec les mêmes quatre points manquants, et un écart qui
## s'élargit dès qu'une Constitution monte.
##
## ⚠️⚠️ DEUX ARRIVÉES, UNE SEULE RÈGLE : la guilde de départ en jeu (`GameState.charger_guilde_initiale`, par
## `arriver_du_roster`) et un combattant préparé par l'arène (voir `combat_debug._fiche_preparee`), qui recopie un
## modèle et l'amène au niveau demandé.
## ⚠️ ELLE EST DONC INCONDITIONNELLE : ce n'est PAS « si elle était pleine » — un modèle de roster n'est pas un
## blessé volontaire, c'est un instantané. Un blessé volontaire, lui, se règle APRÈS l'arrivée, dans la boîte « PV »
## de l'atelier, qui a le dernier mot (voir editeur_combattant, où le même geste respecte, lui, un blessé).
##
## Rend ce qui a été rendu, pour qu'un appelant puisse le dire s'il en a besoin.
func arriver_plein() -> int:
	var avant := pv_actuels
	pv_actuels = get_pv_max_totale()
	# Un arrivant à zéro PV se relève de fait : c'est la même prudence que la montée de niveau, qui fait suivre
	# l'état « Mort » (voir revenir_si_releve).
	revenir_si_releve(avant)
	return pv_actuels - avant


## ⭐⭐⭐ LE BONUS DE PV PAR NIVEAU DE LA RACE (DefinitionRace.pv_bonus), relu À CHAQUE FOIS comme la part
## de Constitution : c'est ce qui fait qu'un niveau gagné, ou une formule retouchée dans le fichier de
## la race, se voit aussitôt sur le maximum — même sur un personnage déjà créé.
##
## ⚠️ Il passe par `Formules`, le point unique des formules du jeu : la formule connaît donc `niveau` et
## `demi_niveau` (« niveau » vaut +1 par niveau, « 2*niveau » en vaut deux).
## ⚠️ `niveau_demande` sert à la MONTÉE de niveau, qui a besoin de la valeur du niveau d'ARRIVÉE avant
## que le niveau ne soit écrit (voir augmenter_niveau) ; -1 lit celui de la fiche.
func get_pv_bonus_de_race(niveau_demande: int = -1) -> int:
	var def_race := get_definition_race()
	if def_race == null:
		return 0
	var pour_niveau := niveau_demande if niveau_demande >= 0 else level
	return Formules.valeur(def_race.pv_bonus, pour_niveau)


## ⭐⭐⭐⭐⭐ L'ARMURE NATURELLE DE LA RACE (`DefinitionRace.classe_armure_naturelle`), relue À CHAQUE FOIS comme son
## bonus de PV : les écailles d'un dragon, la peau de pierre d'un golem. Une valeur retouchée dans le fichier de la
## race se voit donc aussitôt, même sur un personnage déjà créé — et un monstre importé, qui n'appelle jamais
## `appliquer_race()`, en profite pareil.
##
## ⚠️ ELLE N'ENTRE QUE DANS LA CA DU d20 (voir la branche « classe_armure » de get_stat_totale) : le d100 a sa
## propre défense, et un MONSTRE écrit sa CA finale dans sa fiche — ni l'un ni l'autre n'a besoin d'une part de race.
## ⚠️ « 0 » veut dire que la race ne dit rien : c'est le défaut, et aucune race du catalogue ne la remplit aujourd'hui.
func get_classe_armure_de_la_race() -> int:
	var def_race := get_definition_race()
	if def_race == null:
		return 0
	return def_race.classe_armure_naturelle


## Réserve de MAGIE maximum. Le classeur du d100 l'appelle TP, le d20 MP : c'est le même
## chiffre, seul le nom affiché change (GameConstants.get_nom_reserve_magie).
func get_mp_max_totale() -> int:
	return maxi(0, get_stat_totale("mp_max"))


## SP maximum (la SECONDE réserve, voir GameConstants.get_nom_reserve_sp).
## ⚠️ À ne pas confondre avec la SAUVEGARDE de Vigueur (`FicheEntite.vigueur`), qui est une défense.
func get_sp_max_totale() -> int:
	return maxi(0, get_stat_totale("sp_max"))


## Calcule la résistance totale (%) à un type de dégâts donné.
##
## C'EST LA SEULE GRANDEUR DÉFENSIVE PAR TYPE, et sa valeur se lit sur trois plages : négative
## elle aggrave, jusqu'à 100 % elle réduit, AU-DELÀ la cible SE NOURRIT de l'élément (les
## dégâts bruts deviennent des PV — voir ReglesCombat.mitiger). « Absorber » un élément n'est
## donc plus autre chose que le dépasser de 100 : absorber la moitié du feu, c'est 150 %.
## ⭐⭐⭐⭐⭐ `categorie_de_la_source` EST LA CATÉGORIE DE CE QUI FRAPPE (7 janv. 2027 — « une catégorie de niveau aux
## effets et armes, pour que si la source a une catégorie supérieure à celle d'une résistance ou d'une immunité à un
## type de dégâts, elle l'ignore »). Une source STRICTEMENT supérieure à la protection L'IGNORE : sa résistance ne
## compte alors pas d'un point, exactement comme si elle ne l'avait pas (voir `GameConstants.rarete_perce`, la règle).
##
## ⚠️ IL FAUT UNE CATÉGORIE DES DEUX CÔTÉS, et le défaut (AUCUN) ne perce rien : tout appelant qui ne se prononce
## pas — le poison d'un tour, un piège, l'aperçu d'un coup — obtient EXACTEMENT le total d'avant.
## ⚠️⚠️ CE QUI N'EST PAS UN EFFET NE SE PERCE PAS : le dictionnaire `resistances` de la fiche et les résistances
## d'une RACE n'ont pas de catégorie, donc elles tiennent toujours. Celles qui en ont une sont celles d'un EFFET
## (`_modificateurs`, plus bas) et celles d'un OBJET équipé (`bonus_resistances`, lu avec la catégorie de l'objet).
##
## ⭐⭐⭐⭐⭐ LA CATÉGORIE ER, ELLE, EST EN POURCENTS ET COUVRE CINQ TYPES (7 janv. 2027) : `EffectTarget.ER` — comme la
## « ER n » de la fiche, son champ `er` — protège les cinq éléments d'un seul coup (`GameConstants.TYPES_ELEMENTAIRES`),
## et se franchit par `erlevel` exactement comme la DR par `drlevel` (voir `_l_er_est_franchie`, la seule à poser la
## question). C'est le pendant de la DR, qui retire des POINTS aux trois types physiques (`get_reduction_totale`).
##
## ⭐⭐⭐⭐⭐ `matiere_de_la_source` EST LA MATIÈRE DE CE QUI FRAPPE (10 janv. 2027 — voir `GameConstants.Matiere`) : le
## SECOND axe, à côté de la catégorie, et il ne la remplace pas — une protection qui nomme les DEUX exige les DEUX
## (`GameConstants.protection_percee`, la seule règle). Le défaut AUCUNE laisse tout exactement comme avant.
func get_resistance_totale(
	type_degat: GameConstants.TypeDegats,
	categorie_de_la_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN,
	matiere_de_la_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
) -> int:
	var total: int = resistances.get(type_degat, 0)

	# ⭐⭐⭐ LES RÉSISTANCES DE LA RACE SE LISENT ICI, EN DIRECT (16 déc. 2026, décision de l'auteur : « à mettre sur
	# les races »). ⚠️⚠️ ELLES ÉTAIENT RECOPIÉES DANS LA FICHE À LA CRÉATION (`appliquer_defenses_de_race`), et PLUS
	# RIEN ne les relisait ensuite : un personnage CHARGÉ — le roster d'une partie, ou une sauvegarde — n'en avait
	# donc AUCUNE, ce que l'auteur a constaté sur ses héros (un monstre importé, lui, les porte dans sa fiche même).
	# ⭐ UNE SEULE SOURCE, LA RACE : ce qui vient de l'ESPÈCE se lit sur l'espèce, et le dictionnaire de la fiche reste
	# pour ce qui lui est PERSONNEL — un don, un objet, une malédiction (voir l'équipement et `_modificateurs`).
	#
	# ⚠️ LA DÉFINITION EST CACHÉE, PAS RECHARGÉE : cette fonction est sur le chemin de CHAQUE coup (elle est lue par
	# la mitigation, les éléments, l'affichage), et `DefinitionsPersonnage.get_race` refabrique ses tables quand elles
	# sont vides. On passe donc par `_definition_de_race` (voir juste en dessous).
	var def_race := _definition_de_race()
	if def_race != null:
		total += int(def_race.resistances.get(type_degat, 0))
	
	# Équipement
	# ⭐⭐ ET LA CATÉGORIE DE L'OBJET EST CELLE DE SA PROTECTION (7 janv. 2027) : une source d'artefact traverse la
	# résistance d'une armure commune, l'inverse non. ⚠️ Un objet muet (AUCUN, le défaut de tout le catalogue) ne se
	# perce jamais — c'est la règle des deux côtés.
	for item: FicheItem in equipement.values():
		if item != null and item.bonus_resistances.has(type_degat) \
				and not GameConstants.rarete_perce(categorie_de_la_source, item.rarete):
			total += item.bonus_resistances[type_degat]
			
	# ⭐⭐⭐⭐⭐ LA « ER n » DE CETTE FICHE EST-ELLE FRANCHIE ? La question est posée UNE SEULE FOIS, pour ses deux
	# lecteurs : les effets qui visent ER (juste en dessous) et son propre champ `er` (après la boucle). C'est
	# exactement ce que `drlevel` fait pour la DR — une ER franchie ne compte pas d'un point, d'où qu'elle vienne.
	var er_franchie := _l_er_est_franchie(categorie_de_la_source)

	# États actifs (ex: Sort "Protection contre les éléments" -> ALL_RESISTANCES) et dons : une
	# peau de fer, une malédiction de famille, une bénédiction permanente.
	for modif in _modificateurs():
		var eff: EffetCapacite = modif.effet
		if eff == null:
			continue

		# ⭐⭐⭐⭐⭐ LA PROTECTION PERCÉE NE COMPTE PAS D'UN POINT (7 janv. 2027) : c'est ICI, et une seule fois pour
		# les quatre branches qui suivent — une résistance globale, une absorption, la catégorie ER et la résistance
		# aux types nommés. Les DEUX axes de la protection sont ceux de SON EFFET (`eff.rarete` et
		# `eff.matiere_qui_perce`), ceux de la source viennent de l'appelant, et `protection_percee` est la règle
		# unique : chaque axe que la protection annonce doit être rempli (le ET de l'auteur), et une protection qui
		# ne se prononce sur aucun des deux n'est jamais percée.
		if GameConstants.protection_percee(
				categorie_de_la_source, matiere_de_la_source, eff.rarete, eff.matiere_qui_perce):
			continue

		var modificateur: int = modif.valeur
		if eff.cible_stat == GameConstants.EffectTarget.ALL_RESISTANCES:
			total += modificateur
		elif eff.cible_stat == GameConstants.EffectTarget.ABSORPTION:
			# ⭐⭐⭐ L'ABSORPTION PORTE SES TYPES, ET ILS SONT OBLIGATOIRES (auteur, 17 déc. 2026 : « absorption doit
			# spécifier un type_degats obligatoirement »). Elle ne touche donc QUE ceux qu'elle NOMME — c'est ce qui
			# rend « Peau de flammes » au feu.
			# ⚠️⚠️ AVANT, elle s'appliquait à TOUS les types sans regarder le sien (mesuré sur une fiche : feu,
			# froid, acide, tranchant, magique ET poison montaient tous à 150) — une peau de flammes absorbait
			# donc tout, poison compris.
			# ⭐⭐⭐⭐⭐ ELLE LIT `types_degats_proteges`, LA LISTE (7 janv. 2027) — et non plus `type_degats` : une
			# absorption peut couvrir PLUSIEURS types depuis que l'auteur a étendu aux résistances la liste qu'il
			# avait demandée pour les immunités (« ok ça paraît bien aussi »). ⚠️ Une liste VIDE n'absorbe RIEN, là
			# où le type unique laissé à son défaut MAGIQUE absorbait la magie — mesuré avant de changer : aucune
			# donnée du projet ne s'y fiait.
			# « Absorption » s'écrit encore dans les données, mais elle ne dit plus qu'une chose : une résistance
			# AU-DELÀ de 100 % (+50 = +150, soit la moitié des dégâts bruts rendue en PV, exactement ce que
			# l'ancienne mécanique rendait).
			if eff.types_degats_proteges.has(type_degat):
				total += signi(modificateur) * (100 + absi(modificateur))
		elif eff.cible_stat == GameConstants.EffectTarget.ER and not er_franchie \
				and type_degat in GameConstants.TYPES_ELEMENTAIRES:
			# ⭐⭐⭐ ER EST UNE CATÉGORIE, PAS UN TYPE (auteur, 17 déc. 2026 : « ER et DR c'est un poil différent,
			# en gros ce sont des catégories globales ») : elle couvre les CINQ éléments du d20 d'un coup — feu,
			# froid, électricité, acide, poison — et son propre `type_degats` n'est PAS lu. DR est l'autre
			# catégorie, celle des trois types physiques, et elle vit dans get_reduction_totale (des points, pas
			# des pourcents).
			# ⭐⭐ LA LISTE VIT DANS `GameConstants.TYPES_ELEMENTAIRES` DEPUIS LE 7 JANV. 2027 : elle était écrite ici
			# en clair, et la « ER n » de la fiche a eu besoin de la même — une seule forme pour une seule règle.
			total += modificateur
		elif eff.cible_stat == GameConstants.EffectTarget.RESISTANCE:
			# ⭐⭐⭐ LA RÉSISTANCE AUX TYPES DE L'EFFET (17 déc. 2026) — EXACTEMENT la règle de l'ABSORPTION :
			# elle ne touche que les types qu'elle NOMME. C'est le pendant, sous 100 %, de ce que l'absorption dit
			# au-dessus : la même échelle, deux mots (l'auteur l'a accepté : « ce sera redondant si on met une
			# résistance > 100, mais pas grave les deux termes existeront dans l'enum »).
			# ⭐⭐⭐⭐⭐ ELLE LIT ELLE AUSSI `types_degats_proteges`, LA LISTE (7 janv. 2027) : les dix
			# « Potion of … Resistance » du catalogue nomment ainsi leur élément, une par potion, et un sort qui
			# protégerait du feu ET du froid peut désormais le dire dans un seul effet.
			# ⚠️ Une liste VIDE ne protège de RIEN : à écrire explicitement dans l'inspecteur, comme l'absorption.
			if eff.types_degats_proteges.has(type_degat):
				total += modificateur
		# ⚠️ Le cas DR n'est PLUS ici : une réduction de dégâts retire des POINTS, pas des
		# pourcents. Il vit dans get_reduction_totale(), avec les types physiques. L'échelle des
		# résistances garde ainsi UNE seule grandeur par type, en pourcentage.

	# ⭐⭐⭐⭐⭐ LA « ER n » DE LA FICHE (7 janv. 2027) : elle entre dans la MÊME catégorie que les effets du dessus — les
	# cinq éléments, en pourcentage — et se franchit au niveau qu'annonce `erlevel`, comme la DR par `drlevel`.
	# ⚠️ Le champ brut `er`, et non `get_stat_totale("er")` : les effets sont déjà comptés dans la boucle qui précède,
	# et les additionner une seconde fois compterait double.
	if not er_franchie and type_degat in GameConstants.TYPES_ELEMENTAIRES:
		total += er
			
	return total


## ⭐⭐⭐ LA DÉFINITION DE LA RACE DE CETTE FICHE — ou `null` (aucune race déclarée, ou une race absente de ces
## tables). ⚠️⚠️ ELLE EST **CACHÉE**, ET C'EST VOULU : `get_resistance_totale` l'appelle à chaque coup (mitigation,
## éléments, affichage de la fiche), et `DefinitionsPersonnage.get_race` reconstruit ses tables quand elles sont
## vides. Le cache se vide de lui-même si la RACE change (l'identifiant n'est plus le même).
##
## ⚠️ Une race inconnue des tables n'est PAS une erreur : la fonction rend `null`, et l'appelant continue sans elle.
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
## pourcentages (ceux-là sont l'affaire de get_resistance_totale).
##
## ⚠️ C'est ICI que vit le DR : un effet qui vise `EffectTarget.DR` — « Peau de fer », la
## réduction d'un mort-vivant — retire des points aux types PHYSIQUES (tranchant, perforant,
## contondant), comme le « DR 5 » du d20. Il ne touche donc pas l'échelle des résistances, qui
## reste un pourcentage : une seule grandeur par type, de chaque côté.
##
## Un DR NÉGATIF est une vulnérabilité : il AJOUTE des dégâts, exactement comme une résistance
## négative.
## ⭐⭐⭐⭐⭐ `categorie_source` EST LA CATÉGORIE DE CE QUI FRAPPE, et elle franchit la « DR n » de la fiche à partir
## du niveau qu'annonce `drlevel` (7 janv. 2027 — le « DR n/magie » du dessus, enfin lu : le champ attendait depuis
## toujours, et c'est `_la_dr_est_franchie` qui pose la question, une seule fois).
## ⚠️⚠️ LE DÉFAUT (AUCUN) NE FRANCHIT RIEN, et `drlevel = 0` non plus : tout ce qui existe aujourd'hui garde donc
## exactement la réduction qu'il avait.
## ⚠️ La RÉDUCTION d'un OBJET (`bonus_reductions`) suit la catégorie de L'OBJET, comme sa résistance fixe : une
## protection d'artefact ne se franchit pas avec une arme commune.
## ⭐⭐⭐⭐⭐ `matiere_source` EST LA MATIÈRE DE CE QUI FRAPPE (10 janv. 2027), le SECOND axe de la DR : elle franchit la
## « DR n » quand `drmatiere` la nomme, exactement comme `categorie_source` la franchit au niveau de `drlevel` — et les
## DEUX ensemble quand la DR annonce les deux (voir `_la_dr_est_franchie`).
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
	# get_stat_totale additionne déjà — un seul calcul, donc un seul endroit à toucher le jour où
	# l'on voudra « DR n / magie » (voir FicheEntite._la_dr_est_franchie, qui est ce jour-là).
	if type_degat in [
		GameConstants.TypeDegats.TRANCHANT, GameConstants.TypeDegats.PERFORANT,
		GameConstants.TypeDegats.CONTONDANT] \
			and not _la_dr_est_franchie(categorie_source, matiere_source):
		total += get_stat_totale("dr")

	return total


## ⭐⭐⭐⭐⭐ LA « DR n » DE CETTE FICHE EST-ELLE FRANCHIE ? — la question de `drlevel`, et le SEUL endroit où elle se
## pose (voir sa doc, qui dit ce que vaut son nombre).
##
## ⚠️⚠️ LE SEUIL EST INCLUSIF (`>=`), à la différence de `GameConstants.rarete_perce`, qui exige STRICTEMENT plus
## haut qu'une protection : ici, le nombre NOMME le premier niveau qui franchit, c'est-à-dire exactement l'écriture
## du « DR n/magie » (`drlevel = MAGIQUE` ⇒ toute source au moins magique passe).
## ⚠️ `drlevel` à zéro — le défaut de tout ce qui existe — veut dire « jamais franchie » : la réduction tient, quel
## que soit ce qui frappe, et rien ne change pour les données d'aujourd'hui.
##
## ⭐⭐⭐⭐⭐ ELLE PORTE LES DEUX AXES DEPUIS LE 10 JANV. 2027 (`drlevel` ET `drmatiere`), avec le ET de l'auteur : chaque
## axe que la DR NOMME est une condition à remplir — « si on a quelque chose de spécifié en matériau et rareté on
## applique un ET il faut les 2 propriétés pour percer ». ⚠️ Le seuil de la CATÉGORIE reste INCLUSIF (`>=`, propre à
## `drlevel` : le nombre nomme le premier niveau qui franchit), là où la matière est une ÉGALITÉ (`matiere_perce`).
## ⚠️ Aucun des deux nommés (le défaut) ⇒ la DR n'est franchie par personne.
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


## ⭐⭐⭐⭐⭐ LA « ER n » DE CETTE FICHE EST-ELLE FRANCHIE ? — la question de `erlevel`, le pendant EXACT de
## `_la_dr_est_franchie` : même échelle (`GameConstants.Rarete`), même seuil INCLUSIF, même zéro qui veut dire « jamais
## franchie » (donc rien ne change pour les données d'aujourd'hui).
## ⚠️ Elle tient l'ER de la fiche ENTIÈRE — son champ `er` et les effets qui visent `EffectTarget.ER` : ce sont les deux
## endroits de `get_resistance_totale` qui l'interrogent, et il n'y en a pas d'autre. Les protections d'un OBJET, elles,
## ne passent pas par ici : elles suivent la catégorie de l'objet (`GameConstants.rarete_perce`), comme avant.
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
		# ⭐ La résistance aux ÉTATS : le nom par lequel un effet BOOST/CURSE l'atteint — un sort de
		# barrière magique, une amulette, un état qui endurcit l'esprit (voir statuts_resistance).
		"statuts_resistance": return GameConstants.EffectTarget.STATUTS_RESISTANCE
		# ⭐ La vitesse en cases du plateau tactique : par ce nom qu'un effet BOOST/CURSE l'atteint (voir
		# get_vitesse_cases_totale). « Hâte » s'en sert pour allonger le pas de deux cases.
		"vitesse_cases": return GameConstants.EffectTarget.VITESSE_CASES
		# ⭐ La résistance AU TYPE DE L'EFFET : par ce nom qu'un effet BOOST/CURSE l'atteint (voir
		# get_resistance_totale, qui la lit avec son type de dégâts — comme l'absorption).
		"resistance": return GameConstants.EffectTarget.RESISTANCE
		# La dissimulation : le nom par lequel un effet BOOST/CURSE l'atteint (voir les états
		# « Flou » et « Dissimulation » du catalogue).
		"dissimulation": return GameConstants.EffectTarget.DISSIMULATION
		"sr": return GameConstants.EffectTarget.SR
		# ⚠️ DR et ER MANQUAIENT : sans eux, un effet qui visait la réduction de dégâts ou la
		# résistance élémentaire n'était lu par aucun total — il retombait sur HP, la valeur
		# neutre, et ne faisait donc rien. DR est une réduction PLATE (des points), ER une
		# résistance en pourcentage : voir get_reduction_totale et get_resistance_totale.
		"dr": return GameConstants.EffectTarget.DR
		"er": return GameConstants.EffectTarget.ER
		# ⭐ LE DD DES SORTS ET L'ATTAQUE DES SORTS : les deux valeurs magiques de la fiche. Elles se
		# lisent comme des statistiques (voir EffetCapacite.get_dd et FicheCapacite.
		# get_attaque_de_sort), ce qui permet à un don, à un objet ou à un état de les modifier —
		# et au malus d'action de la fatigue de les baisser (FicheEntite.CIBLES_DE_JET).
		"dd": return GameConstants.EffectTarget.DD
		"attaque_sort": return GameConstants.EffectTarget.ATTAQUE_SORT
		# ⭐⭐⭐⭐⭐ LE « DISPEL CHECK » DE LA LEVÉE D'ÉTATS (25 déc. 2026) : par ce nom qu'un don, un objet ou un
		# état l'atteint — même patron que le DD et l'attaque des sorts, juste au-dessus.
		"jet_de_levee": return GameConstants.EffectTarget.JET_DE_LEVEE
		# ⭐⭐⭐⭐⭐ LES DEUX GRANDEURS DE L'ÉDITION (25 déc. 2026) : le « caster level bonus » du 3e (le NIVEAU du
		# lanceur, ce qui fait grandir tout ce qui scale) et le « slot scaling bonus » du 5e (la PUISSANCE d'un
		# sort — pas l'emplacement payé). Elles se lisent comme des statistiques, donc un don, un objet ou un
		# état les porte aussi simplement qu'un bonus de Force.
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
		# Ce qui n'était atteignable par RIEN : l'initiative (le champ existait, le combat la
		# demandait, la table ne la connaissait pas — elle rendait donc 0), le nombre d'attaques
		# et les trois MAXIMUMS des réserves. Un « +10 PV » n'avait aucun endroit où se poser.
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
		# ⚠️ « emplacements_sorts » n'est PAS ici, volontairement : un total n'a pas de niveau,
		# et c'est le niveau qui décide (get_slots_max(niveau) lit les modificateurs lui-même).
		# ⭐⭐ « AUCUN APPORT » A DEUX ORTHOGRAPHES, ET LES DEUX MÈNENT ICI : la chaîne VIDE (ce que les
		# .tres déjà écrits portent quand une colonne du classeur est à « Nul ») et le mot « aucun » (ce
		# que l'auteur choisit maintenant dans la liste déroulante — une entrée vide n'étant pas
		# sélectionnable, il ne pouvait plus RETIRER une statistique une fois posée : sa mesure du
		# 16 déc. 2026). AUCUN ne lit aucune statistique : `get_stat_totale` rend 0.
		"", "aucun": return GameConstants.EffectTarget.AUCUN
		# ⚠️⚠️ LE REPLI ÉTAIT « HP », CENSÉ ÊTRE NEUTRE — ET IL NE L'ÉTAIT PAS DU TOUT (mesuré le
		# 16 déc. 2026). Un nom de statistique que cette table ne connaît pas — « bonus_attaque »,
		# « pv_temporaires », « emplacements_sorts », « degats_arme_main_secondaire » — était donc lu
		# comme la cible HP : TOUT effet qui visait les PV (le « −5 PV par niveau drainé » du Drain de
		# niveau de l'auteur) se déversait dans ces statistiques-là, et les PV ne bougeaient pas.
		# AUCUN est le vrai neutre : voir `_vise_la_stat`, qui refuse désormais de le faire correspondre
		# à quoi que ce soit. Une statistique que les effets ne savent pas viser ne reçoit donc rien.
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

## ⭐⭐ CE QU'UN PERSONNAGE FAIT, par opposition à ce qu'il EST : les jets de dés et les valeurs qu'on
## leur oppose. C'est ce que vise « tous les jets » (EffectTarget.TOUS_JETS) — le malus d'ACTION de
## la fatigue, « −2 à tous les jets de dés, à ses défenses et à ses calculs de DD ».
##
## On y trouve l'attaque des deux systèmes (et l'attaque des sorts), la Magie du d100, les défenses
## (la CA du d20, la Déf et la Mdf du d100, ses trois sauvegardes), l'initiative, les dégâts, le DD
## des sorts et des capacités, et les ONZE compétences — elles se lisent comme des statistiques (voir
## get_bonus_competence).
##
## ⚠️ NI LA DISSIMULATION NI LA PÉNÉTRATION DES SORTS : ce ne sont pas des gestes du personnage mais
## des défenses qu'on lui oppose, et l'auteur ne les veut pas dans ce malus.
##
## ⚠️ JAMAIS une caractéristique : elles disent ce qu'il EST, et l'effort ne les change pas (voir
## _est_caracteristique). C'est toute la différence entre gêner les gestes et affaiblir le corps —
## et c'est ce qui empêche le rythme de fatigue de s'emballer sur sa propre Constitution.
## ⚠️ Et jamais une réserve (PV, magie, SP), un emplacement de sorts ni une résistance : ce ne
## sont pas des jets.
##
## ⚠️ UN DICTIONNAIRE, PAS UNE LISTE : cette question est posée à CHAQUE lecture de statistique dès
## qu'un état est posé (voir _vise_la_stat). Une table se consulte d'un coup. Mesuré : le passage par
## ici ne coûte que ~0,001 ms par lecture, quand le simple fait d'AVOIR un état en coûte déjà dix fois
## plus (c'est le prix de la mécanique d'états, pas de cette cible : un état sur la Force paie pareil).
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
	# ⭐⭐⭐ LE JET DE LA LEVÉE D'ÉTATS EST UN GESTE, comme les autres (25 déc. 2026) : le « dispel check »
	# subit donc le malus d'ACTION de la fatigue — un mage épuisé dissipe moins bien, exactement comme il
	# frappe moins bien. ⚠️ Le « slot level », lui, n'en est PAS : il ne se jette pas, il se compte.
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


## ⭐⭐⭐ LA CHARGE D'UN POUVOIR OCTROYÉ SE DÉPENSE ICI — et l'objet peut CASSER à cet usage, c'est la
## contrepartie du pouvoir qu'il donne. LA RÈGLE VIT DANS L'OBJET (voir FicheItem.payer_le_pouvoir) :
## lui seul connaît ses régimes, sa réserve et ses compteurs. Ici, on lui demande de payer, et on range
## ce qu'il a à dire.
func _depenser_charge_octroyee(cap: FicheCapacite) -> void:
	var objet := get_objet_octroyant(cap)
	if objet == null:
		return
	var index := get_index_octroye(objet, cap)
	if index < 0:
		return
	_ranger_le_paiement_de_l_objet(objet, objet.payer_le_pouvoir(index))


## ⭐⭐ CE QUE L'OBJET A À DIRE APRÈS AVOIR PAYÉ : sa phrase part dans la file de la fiche (le journal
## la montre sans qu'aucun écran ait à s'en occuper), et un objet DÉTRUIT quitte le personnage.
## C'est le seul endroit qui interprète le compte rendu d'un paiement — les deux chemins (un pouvoir
## octroyé, une capacité d'usage) y passent, et c'est voulu : un objet se comporte pareil partout.
func _ranger_le_paiement_de_l_objet(objet: FicheItem, compte_rendu: Dictionary) -> void:
	if objet == null:
		return
	var phrase := str(compte_rendu.get("phrase", ""))
	if not phrase.is_empty():
		messages_a_annoncer.append(phrase)
	if bool(compte_rendu.get("detruit", false)):
		detruire_objet(objet)


## ⭐⭐⭐ « CASSER » UN POUVOIR, PAS L'OBJET : l'exemplaire porté par un personnage est une COPIE
## (FicheItem.creer_copie), donc retirer le pouvoir de sa liste suffit — l'objet garde tout le reste
## (ses dégâts, ses bonus, ses autres pouvoirs) et perd celui-là, DÉFINITIVEMENT.
##
## ⚠️ La règle vit dans l'objet (voir FicheItem.briser_le_pouvoir), avec les tableaux qu'elle découpe :
## ici on ne fait que la lui demander, pour les appelants qui passent encore par la fiche.
func casser_pouvoir_octroye(objet: FicheItem, index: int) -> String:
	if objet == null:
		return ""
	return objet.briser_le_pouvoir(index)


## LA FILE DES PHRASES QUE LA FICHE A À DIRE, hors d'un retour de fonction : le combat la vide juste
## avant d'écrire sa ligne de journal, donc la phrase rejoint l'action qui l'a produite. C'est le
## même contrat que appliquer_statut(), qui REND ses phrases — ici l'appelant (payer_cout) rend déjà
## un booléen, d'où la file.
var messages_a_annoncer: Array[String] = []


## Vide la file et la rend : à appeler quand on peut écrire au journal.
func vider_messages() -> Array[String]:
	var phrases := messages_a_annoncer.duplicate()
	messages_a_annoncer.clear()
	return phrases


## ⭐⭐⭐ LE JOUR QUI PASSE REGARDE CE QUE LES OBJETS ONT À REGAGNER : leur RÉSERVE (`daily_recharge`) et
## chacun de leurs POUVOIRS octroyés (`power_daily_recharge`). Les deux lisent la MÊME échelle, celle
## que l'auteur a posée (10 déc. 2026) :
##
##   • « -1 »          : on recharge TOUT (la réserve remonte à son plafond tiré, un pouvoir à son N) ;
##   • « 0 » ou vide   : rien ne revient — l'usage est limité, un point c'est tout ;
##   • « 3 », « 1d3+1 »: on en regagne autant (l'aléatoire se relance chaque jour).
##
## ⚠️ Le plafond d'un pouvoir est le N TIRÉ à la création de l'exemplaire (plafond_des_pouvoirs) et non
## la déclaration : sans lui, une baguette « 1d4 » se rechargerait à l'infini, et un « -1 » ne saurait
## pas à quoi revenir.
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
				logs.append("%s se recharge de %d charge(s) (%d)." % [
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
				logs.append("%s se recharge de %d usage(s) de %s (%d)." % [
					item.get_nom_affiche(), item.usages_restants[i] - avant,
					item.capacites_octroyees[i].nom, item.usages_restants[i],
				])
	return logs


## ⭐⭐⭐ CE QU'UNE FORMULE DE RECHARGE REND POUR CE JOUR, dans les trois régimes de l'auteur. C'est LA
## fonction qui les lit — la réserve et les pouvoirs y passent tous les deux, pour qu'une seule échelle
## veuille dire une seule chose.
##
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

## ⭐⭐⭐ LES POUVOIRS RÉACTIFS DES OBJETS PORTÉS (demande de l'auteur, 7 déc. 2026) : ceux qui partent quand le
## porteur est TOUCHÉ par une attaque, ou CIBLÉ par une capacité ennemie (voir FicheItem).
##
## ⚠️ Les objets ÉQUIPÉS seulement : ce qu'on a dans le sac ne riposte pas, exactement comme il ne gêne pas
## (voir get_penalite_armure).
## ⚠️ AUCUN contrôle de coût ici : c'est `peut_lancer` puis `payer_cout` qui décident à l'instant du
## déclenchement, comme pour n'importe quel pouvoir — et c'est là que vit le régime à volonté / par combat /
## par jour, réglé sur la CAPACITÉ. Cette fonction ne fait que dire CE QU'ON PORTE.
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
	# Les conteneurs que get_toutes_capacites() ne couvre pas : un don ou un talent de race est
	# une capacité connue au même titre qu'un sort du grimoire.
	for conteneur: Array[FicheCapacite] in [talents_classe, talents_race, competences, dons]:
		for cap in conteneur:
			if cap != null and not liste.has(cap):
				liste.append(cap)
	return liste


## Capacités réellement lançables maintenant (réserves suffisantes, sort préparé...).
## C'est ce que l'IA et l'interface doivent utiliser pour ne proposer que du possible.
##
## ⚠️ C'est le `type` qui décide, PAS le conteneur : un don ACTIF — le souffle d'un dragonborn —
## se lance comme un sort et doit donc y être. Seules les capacités PASSIVES sont écartées : elles
## ne se lancent pas, elles modifient le personnage en permanence.
##
## ⚠️ …et les RITUELS n'y sont pas non plus (voir FicheCapacite.est_utilisable_en_combat) : cette
## liste est celle des ACTIONS d'un combat, et une capacité qui ne se lance qu'au camp n'en est pas
## une. La fiche continue de la montrer, elle — voir get_capacites_connues() pour l'affichage et
## get_capacites_de_camp() pour ce qui se lance au camp.
func get_capacites_utilisables() -> Array[FicheCapacite]:
	var utilisables: Array[FicheCapacite] = []
	for cap in get_capacites_connues():
		if cap.type != GameConstants.TypeCapacite.ACTIF or not cap.est_utilisable_en_combat():
			continue
		if peut_lancer(cap):
			utilisables.append(cap)
	return utilisables


## ⭐⭐⭐ CE QUE LA LISTE D'ACTIONS DU COMBAT MONTRE (demande de l'auteur, 10 déc. 2026 : « s'il est possible
## de masquer les capacités non utilisables (actuellement elles sont grisées) -> mettre un switch dans les
## constantes »).
##
## Ce sont les capacités ACTIVES qui se lancent en combat — ni les passives, ni les RITUELS, qui n'ont rien à
## faire dans une liste d'actions (ils restent sur la fiche, qui les propose au camp : voir
## FicheCapacite.est_utilisable_en_combat) — et celles qu'on ne peut PAS payer ne s'y trouvent que si
## `GameConstants.AFFICHER_LES_CAPACITES_INUTILISABLES` le demande : grisées, elles servent à vérifier
## pourquoi une action manque ; masquées, la liste ne propose que ce qui part.
##
## ⚠️ À NE PAS CONFONDRE avec get_capacites_utilisables() : celle-là est le verrou de l'IA, et elle ne rend
## JAMAIS une capacité impayable, quel que soit le réglage.
##
## ⭐⭐⭐ `sans_les_objets` — POUR UN ÉCRAN QUI A DÉJÀ UNE LISTE D'OBJETS À CÔTÉ (16 déc. 2026, retour de l'auteur,
## ses mots : « Les objets apparaissent toujours dans les deux sous-menus (sorts & capacités et objets) avec des
## notations différentes... les objets doivent être au menu objet uniquement »).
##
## Le combat classique montre DEUX listes : les capacités de la fiche, et les objets utilisables
## (get_utilisations_disponibles). Un pouvoir qu'un objet porte — les sorts d'un bâton, le pouvoir d'une arme —
## s'y trouvait donc DEUX FOIS, et sous deux noms différents : celui du pouvoir et son coût d'un côté, celui de
## l'objet et son emplacement de l'autre. Le plateau, lui, n'a qu'UNE liste d'actions : il garde le défaut, et
## c'est pourquoi ce choix se DEMANDE ici plutôt que d'être filtré dans un écran.
##
## ⚠️ Ce qu'on écarte est exactement ce que la liste d'objets sert déjà : la capacité n'est retirée que si elle
## n'existe PAS sur la fiche elle-même (grimoire, sorts innés, dons, talents, compétences). Un sort que le
## personnage connaît ET qu'un bâton porte reste donc dans sa liste de sorts — il peut le lancer par lui-même.
func get_capacites_a_proposer_en_combat(sans_les_objets: bool = false) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	var propres: Array[FicheCapacite] = get_capacites_propres()
	for cap in get_capacites_connues():
		if cap.type != GameConstants.TypeCapacite.ACTIF or not cap.est_utilisable_en_combat():
			continue
		# ⭐⭐⭐ LES APTITUDES ONT LEUR PROPRE MENU (18 déc. 2026, décision de l'auteur : « Se cacher » devient une
		# aptitude du catalogue). ⚠️ L'EXCLUSION EST ICI, ET PAS DANS UN ÉCRAN : cette fonction est ce que les DEUX
		# écrans lisent pour leurs sorts (la liste du classique, le menu du plateau), et une aptitude y ferait
		# doublon avec le menu « Compétences & Aptitudes ». La même règle écrite deux fois finirait par diverger.
		if cap.est_une_aptitude():
			continue
		if sans_les_objets and not propres.has(cap):
			continue
		if not GameConstants.AFFICHER_LES_CAPACITES_INUTILISABLES and not peut_lancer(cap):
			continue
		liste.append(cap)
	return liste


## ⭐⭐⭐ LES CAPACITÉS QUE LA FICHE PORTE ELLE-MÊME (16 déc. 2026) : son grimoire, ses sorts innés, ses dons, ses
## talents, ses compétences — tout ce qui n'existe donc PAS parce qu'un objet le donne. C'est la face « propres »
## de get_capacites_connues(), et c'est ce qu'un écran ayant DÉJÀ une liste d'objets doit montrer (voir
## get_capacites_a_proposer_en_combat, `sans_les_objets`).
##
## ⚠️ L'équipement n'est PAS une source ici, et c'est tout l'intérêt : un pouvoir de bâton reste un pouvoir de
## bâton, même quand le bâton est porté.
func get_capacites_propres() -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for conteneur: Array[FicheCapacite] in [
		capacites_innées, grimoire_sorts, talents_classe, talents_race, competences, dons
	]:
		for cap in conteneur:
			if cap != null and not liste.has(cap):
				liste.append(cap)
	return liste


## Les capacités que la fiche peut lancer AU CAMP (dans le donjon, hors des combats) : soins,
## bénédictions, restauration de mana, délivrance — ce que la fiche de personnage propose dans sa
## section « sorts de camp ».
##
## ⭐ La règle est écrite sur la CAPACITÉ (FicheCapacite.est_utilisable_au_camp) et nulle part
## ailleurs : un sort de soin s'y trouve parce qu'il se lance AUSSI au camp, un RITUEL parce qu'il ne
## se lance QUE là. Il n'y a donc qu'une seule règle à changer.
##
## ⚠️ Contrairement à get_capacites_utilisables(), celle-ci ne demande PAS peut_lancer() : au camp on
## propose le sort et on laisse le bouton éteint si la réserve manque (le repos la rend), alors
## qu'une action de combat qui ne peut pas être payée n'a rien à faire dans la liste.
##
## ⭐⭐⭐ ET UN SORT QUI EXIGE LA PRÉPARATION N'Y EST PAS TANT QU'IL N'EST PAS PRÉPARÉ (demande de l'auteur,
## 10 déc. 2026 : « ne pas afficher les sorts de camp non préparés dans la liste des sorts qu'on peut lancer »).
## ⚠️ C'est le contraire des emplacements, et c'est voulu : une réserve vide se remplit au repos, donc le sort
## mérite d'être montré ; une préparation manquante, elle, ne se rattrape que par un repos — le sort ne
## partira pas, quoi qu'on fasse, et l'afficher serait une promesse en l'air.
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


## ⭐ CE QUE LE SAC PEUT SERVIR (la colonne « OnUse » du classeur, lue par
## FicheItem.capacite_utilisation) : une entrée par COUPLE (objet, capacité), parce qu'un objet peut
## porter plusieurs pouvoirs — et c'est la CAPACITÉ que le joueur lance, l'objet n'étant que son
## moyen. C'est elle qui a une cible, une portée et des effets.
##
## ⚠️ Ces pouvoirs ne sont PAS dans get_capacites_connues() : celle-ci ne regarde que les objets
## PORTÉS (voir get_toutes_capacites), alors qu'un consommable ne s'équipe pas — il reste au sac, le
## classeur le range dans l'emplacement AUCUN. C'est pourquoi cette liste existe.
##
## ⭐ `au_camp` : la même chose HORS COMBAT. C'est le camp du donjon et le menu d'objets qui le
## demandent — une potion de soin s'y boit (FicheCapacite.sort_de_camp), là où un pouvoir de combat
## n'y sert à rien, et un RITUEL ne sert QUE là. Les deux faces sont donc le même filtre, lu dans
## l'autre sens (voir FicheCapacite.est_utilisable_au_camp / est_utilisable_en_combat).
##
## Les trois filtres sont ceux de la liste des sorts : la capacité doit être ACTIVE, utilisable à
## l'endroit demandé (un rituel en combat, non), et son coût doit être payable PAR L'OBJET (voir
## _capacite_payable_par_un_objet).
## ⭐⭐⭐ CE QU'ON PEUT UTILISER MAINTENANT, ET AVEC QUOI : une ligne par POUVOIR servable, que l'objet soit
## au SAC ou PORTÉ. Demande de l'auteur (10 déc. 2026) : « je n'ai pas les pouvoirs du bâton de débug
## (pourtant équipé en main droite) sur mon mage dans le menu objets ». Le bâton est à la main, pas dans le
## sac : cette liste ne regardait que le sac, et ses trois pouvoirs étaient donc introuvables.
##
## ⭐ UNE PILE, UNE LIGNE : trois potions identiques ne font qu'un choix — c'est le nombre d'exemplaires qui
## se lit à côté (« ×3 », voir Combat._libelle_objet), et non trois fois le même nom dans la liste.
func get_utilisations_disponibles(au_camp: bool = false) -> Array[Dictionary]:
	var utilisations: Array[Dictionary] = []
	var vues: Array[String] = []
	# ⚠️ LE SAC ET L'ÉQUIPEMENT, dans cet ordre : un objet porté n'est pas « ailleurs », il est sur soi.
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


## Vrai si CET objet a le droit de servir MAINTENANT : il est SUR SOI — au sac ou porté, un bâton en main
## sert ses pouvoirs comme une potion du sac —, la capacité est bien la sienne, et elle passe les trois
## filtres de get_utilisations_disponibles(). `au_camp` dit de quel côté on se place : au combat c'est
## `est_utilisable_en_combat` qui parle, au camp `est_utilisable_au_camp` — le même objet peut donc n'être
## bon qu'à une seule des deux choses.
func peut_utiliser_objet(item: FicheItem, cap: FicheCapacite, au_camp: bool = false) -> bool:
	if item == null or cap == null:
		return false
	if not (inventaire.has(item) or est_equipe(item)):
		return false
	var permis := cap.est_utilisable_au_camp() if au_camp else cap.est_utilisable_en_combat()
	if cap.type != GameConstants.TypeCapacite.ACTIF or not permis:
		return false
	# ⭐⭐⭐ DEUX SORTES DE POUVOIRS, DEUX FAÇONS DE PAYER :
	#   • la capacité D'UTILISATION (le sort écrit sur un parchemin, l'effet d'une potion) : elle est à lui,
	#     et c'est `_capacite_payable_par_un_objet` qui dit s'il peut la payer ;
	#   • un pouvoir OCTROYÉ, qu'il ne sert que PORTÉ (les trois sorts d'un bâton) : c'est la règle de
	#     `peut_lancer` avec lui comme porteur — exactement celle qui paie ses charges quand on le lance
	#     depuis la liste des sorts. Un objet nommé qui porte la capacité décide seul.
	if item.capacite_utilisation.has(cap):
		return _capacite_payable_par_un_objet(item, cap)
	if est_equipe(item) and item.capacites_octroyees.has(cap):
		return peut_lancer(cap, 0, item)
	return false


## ⭐⭐⭐ LES POUVOIRS QU'UN OBJET PEUT SERVIR : ses capacités D'UTILISATION (ce qu'on LANCE — le sort écrit sur
## un parchemin, l'effet d'une potion) et, pour un objet qu'on PORTE, ses capacités OCTROYÉES, c'est-à-dire ce
## qu'il DONNE à son porteur : les trois sorts d'un bâton. C'est ce que l'auteur cherchait dans le menu
## objets (« je n'ai pas les pouvoirs du bâton de débug, pourtant équipé en main droite »).
##
## ⚠️ LES OCTROYÉES NE COMPTENT QUE PORTÉES : un bâton au sac ne donne rien à personne — c'est déjà la règle
## de get_toutes_capacites et de get_objet_octroyant, qui ne regardent que l'équipement.
##
## ⭐ ELLE SERT AUSSI À NOMMER CE QU'ON CHOISIT : un objet qui en porte plusieurs fait plusieurs lignes, et
## l'écran a besoin de savoir combien pour dire le nom du pouvoir (voir Combat._libelle_objet).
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


## ⭐⭐⭐ L'OBJET PAIE SON POUVOIR, ET LE PERSONNAGE NE PAIE RIEN (demande de l'auteur, 10 déc. 2026 :
## « pour un parchemin ou une baguette contenant un sort cela oblige à dupliquer la ressource de
## capacité … ne peut-on pas faire différemment ? »).
##
## C'EST LA RÈGLE QUI ÉTAIT LA CAUSE DU DOUBLON : elle exigeait que la capacité fût « à volonté », sans
## quoi un parchemin portant un vrai sort aurait fait payer le buveur — son emplacement, son mana. La
## seule façon d'y échapper était donc de recopier la capacité avec un autre coût. Aujourd'hui l'objet
## paie à sa place (voir FicheItem.peut_payer_la_capacite), et une capacité garde donc SON coût réel.
##
## ⚠️ Le coût n'est regardé que pour l'objet qui n'a RIEN à donner : ni réserve, ni disparition. Là
## seulement, un pouvoir gratuit garde sa place — c'est ce qui fait passer les vingt-deux pouvoirs
## « à volonté » du classeur, dont aucun objet ne déclare de charges.
func _capacite_payable_par_un_objet(item: FicheItem, cap: FicheCapacite) -> bool:
	if item != null and item.peut_payer_la_capacite(cap):
		return true
	var cout := get_cout_effectif(cap)
	return cout == GameConstants.AbilityCost.NONE or cout == GameConstants.AbilityCost.ATWILL


## ⭐⭐⭐ L'OBJET DÉTRUIT PAR SA PROPRE RÉSERVE (voir FicheItem.detruire_si_vide) quitte le personnage,
## d'où qu'il soit : du SAC (un consommable, le cas courant) ou d'un EMPLACEMENT (la baguette qui se
## consume à sec).
## ⚠️ Un objet PORTÉ doit passer par _definir_slot : c'est lui qui retire aussi l'état que la pièce
## donnait à son porteur, et qui rend l'emplacement libre.
func detruire_objet(item: FicheItem) -> bool:
	if item == null:
		return false
	for slot in equipement.keys():
		if equipement.get(slot) == item:
			_definir_slot(slot, null)
			return true
	return epuiser_objet(item)


## ⭐ L'USAGE D'UN OBJET EST PAYÉ PAR L'OBJET : un consommable s'épuise, donc l'exemplaire quitte le
## sac. Un objet que son type ne dit pas consommable ne perd rien ici (voir FicheItem.est_consommable).
##
## Rend vrai quand l'objet a bel et bien quitté le sac : l'appelant sait alors qu'un exemplaire vient
## d'être consommé.
func epuiser_objet(item: FicheItem) -> bool:
	if item == null or not item.est_consommable():
		return false
	var rang := inventaire.find(item)
	if rang < 0:
		return false
	inventaire.remove_at(rang)
	return true


## ⭐ COMBIEN DE FOIS CET OBJET EST AU SAC : le nombre d'exemplaires IDENTIQUES (« une pile de
## potions »), et non celui des objets qui lui ressemblent. Deux exemplaires sont les mêmes quand ils
## sont le MÊME objet du catalogue — voir _cle_d_un_objet, qui porte la règle et son pourquoi.
func get_exemplaires_de(objet: FicheItem) -> int:
	if objet == null:
		return 0
	var cle := _cle_d_un_objet(objet)
	var total := 0
	for item: FicheItem in inventaire:
		if item != null and _cle_d_un_objet(item) == cle:
			total += 1
	return total


## ⭐⭐⭐ L'IDENTITÉ D'UN OBJET, POUR SAVOIR S'IL S'EMPILE. Deux exemplaires sont « les mêmes » quand ils
## sont le MÊME OBJET DU CATALOGUE : c'est son IDENTIFIANT qui le dit, et lui seul.
##
## ⚠️⚠️ ET SURTOUT PAS SON FICHIER. Deux copies du même objet arrivent par des chemins différents — une du
## menu de debug, une d'un événement de voyage, une d'un coffre — et l'une des deux peut perdre son chemin
## de fichier en route : elles ne s'empilaient alors plus, alors qu'elles portent le MÊME identifiant.
## C'est exactement le défaut signalé par l'auteur : « j'avais ajouté 2 fioles d'acide avec le menu debug et
## j'en ai gagné une lors d'un event de voyage : elle ne s'est pas empilée avec les autres, ce n'est pas très
## gênant mais c'est bizarre ». Le chemin ne sert donc plus que de SECOURS, pour un objet sans identifiant.
## ⚠️ Un objet écrit à la main (ni identifiant, ni fichier) reste unique par nature : c'est son INSTANCE.
func _cle_d_un_objet(objet: FicheItem) -> String:
	if not objet.id.is_empty():
		return "id:" + objet.id
	if not objet.resource_path.is_empty():
		return objet.resource_path
	return "instance:%d" % objet.get_instance_id()


## Vrai si CETTE fiche porte la capacité comme une ATTAQUE DE BASE : la capacité peut le déclarer
## (voir FicheCapacite.basic_attack), et la fiche peut le dire autrement (voir
## attaque_de_base_capacites) — c'est le SEUL lecteur de la règle.
##
## ⚠️ Une entrée du dictionnaire est la parole du PORTEUR, vrai comme faux : c'est ce qui permet au
## même « Attack », partagé par soixante-neuf monstres, de n'être une attaque de base que pour ceux
## dont le classeur le dit. Absente, c'est le drapeau de la capacité qui décide.
func est_attaque_de_base(cap: FicheCapacite) -> bool:
	if cap == null:
		return false
	var surcharge: Variant = attaque_de_base_capacites.get(cap.get_identifiant(), null)
	if surcharge == null:
		return cap.basic_attack
	return bool(surcharge)


## LES ATTAQUES DE BASE de la fiche : ses capacités connues qu'elle porte comme telles (voir
## est_attaque_de_base) et qu'elle peut frapper MAINTENANT. Une créature qui en déclare une ou
## plusieurs frappe avec elles, coup par coup ; l'attaque par défaut de sa fiche (attaquer_avec_arme)
## ne sert plus qu'aux monstres les plus simples, qui n'ont que des dégâts naturels à opposer.
##
## ⚠️ L'ORDRE est celui de get_capacites_connues(), donc stable d'un tour à l'autre : c'est lui qui
## donne son tour de passage à chaque attaque dans une salve (voir get_attaque_de_base).
##
## ⚠️ …et une attaque de base SE LANCE EN COMBAT, par définition : une capacité de RITUEL (voir
## FicheCapacite.rituel) n'a rien à faire dans une salve, même si sa fiche la déclare comme une
## attaque — le drapeau le plus strict décide, comme partout ailleurs.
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


## L'ATTAQUE DE BASE DU `coup`-ième COUP d'une salve, prise À TOUR DE RÔLE : une multiattaque montre
## ainsi TOUTES les attaques de la créature — morsure, griffe, masse — au lieu de répéter la même.
##
## Rend null quand la fiche n'en déclare aucune : l'appelant frappe alors de son attaque par défaut,
## ce qui est le cas de tous les héros et des monstres les plus simples.
func get_attaque_de_base(coup: int) -> FicheCapacite:
	var attaques := get_attaques_de_base()
	if attaques.is_empty():
		return null
	return attaques[posmod(coup, attaques.size())]


## Les capacités PASSIVES du personnage : celles qui ne se lancent pas, mais le MODIFIENT en
## permanence tant qu'il les connaît. C'est donc la fiche qui les applique (voir _modificateurs),
## jamais le combat.
##
## ⚠️ Elles se reconnaissent à leur `type`, et à RIEN d'autre : un don peut être actif (le souffle
## d'un dragonborn se lance) ou passif (l'immunité au sommeil d'un elfe agit toujours) — ce n'est
## pas le conteneur où il est rangé qui décide de son usage. Pour ce qu'il POSSÈDE, voir
## get_dons_et_talents().
func get_capacites_passives() -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for cap in get_capacites_connues():
		if cap.type == GameConstants.TypeCapacite.PASSIF:
			liste.append(cap)
	return liste


## Les DONS et TALENTS du personnage : ce qu'il tient de son ESPÈCE ou de son MÉTIER plutôt que de
## son grimoire. C'est la même chose rangée à trois endroits — `dons`, `talents_classe`,
## `talents_race` — et un don peut être PASSIF (la résistance au poison d'un nain, le port des
## haches et des armures naines quelle que soit sa classe, l'immunité au sommeil d'un elfe) ou
## ACTIF (le souffle d'un dragonborn, qui se lance et se paie comme un sort).
##
## ⚠️ Cette liste sert à MONTRER ce qu'il possède. get_capacites_passives() dit ce qui s'applique
## en permanence, get_capacites_utilisables() ce qui se lance : un don peut donc figurer dans les
## deux vues, et c'est normal — l'une dit d'où il vient, l'autre ce qu'on en fait.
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


## Le SYSTÈME DE COÛT EFFECTIF d'une capacité : la FICHE peut surcharger celui de la capacité (voir
## cout_capacites), sinon c'est la capacité qui décide.
##
## ⚠️ TOUT passe par ici — le moteur, la fiche du personnage, le camp et le combat — parce que c'est
## le seul endroit qui sait qu'un pouvoir PARTAGÉ peut se payer autrement selon qui le lance.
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
## niveau_d_emplacement_pour) : le joueur peut jeter un sort de niveau 1 dans un emplacement de
## niveau 3, et c'est ce NIVEAU-LÀ qui décide de la puissance réelle de l'effet.
## ⭐⭐ L'OBJET SERT-IL CETTE CAPACITÉ, PAR SES PROPRES MOYENS ET MAINTENANT ? Deux chemins, un seul
## paiement : sa CAPACITÉ D'USAGE (le parchemin, la potion — voir FicheItem.peut_payer_la_capacite) ou
## le POUVOIR qu'il OCTROIE (le bâton, la baguette — voir FicheItem.peut_servir_pouvoir, qui tient
## compte de `power_charge_cost` : une boule de feu à deux charges ne part pas avec une seule).
##
## Les deux se paient sur l'objet, donc les deux dispensent du coût du personnage — sans quoi un bâton
## de boule de feu exigerait de son porteur un emplacement de sort de niveau 3, c'est-à-dire exactement
## le doublon que la refonte a supprimé.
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

	# ⭐ UNE CAPACITÉ HORS RÈGLES NE SE LANCE PAS (voir FicheCapacite.unused_placeholder) : elle est
	# gardée pour mémoire sur la fiche — un trait de monstre, un sort qu'aucun effet n'a pu traduire
	# — et c'est ce refus-ci, le seul de tout le moteur, qui l'écarte du menu de magie, de la liste
	# des capacités utilisables, des attaques de base et de l'IA.
	if cap.unused_placeholder:
		return false

	# ⭐⭐⭐ UN OBJET QUI SERT LA CAPACITÉ DISPENSE DU COÛT DU PERSONNAGE (règle de l'auteur, 10 déc. 2026).
	# C'est LUI qui paie, donc un mage à court d'emplacements peut lire son parchemin — le sort n'en garde
	# pas moins SON coût réel sur sa fiche, c'est tout l'intérêt.
	# ⚠️ Sans cette porte, le doublon de capacité restait nécessaire : le sort butait sur ce verrou-ci,
	# qui est le passage de tout (le menu de magie, l'IA, la liste du sac).
	#
	# ⚠️⚠️ UN OBJET NOMMÉ QUI PORTE LA CAPACITÉ DÉCIDE SEUL : s'il peut la servir, le personnage ne paie
	# rien ; s'il ne peut PAS, la capacité ne part pas — même si le personnage en aurait les moyens. Un
	# bâton vide ne rend pas sa boule de feu gratuite à un mage (voir power_charge_cost : il peut en
	# falloir DEUX charges). C'est le sens de « l'exemplaire que l'appelant a sous la main ».
	if objet_porteur != null:
		var porte_la_capacite := objet_porteur.capacite_utilisation.has(cap)
		if porte_la_capacite or get_index_octroye(objet_porteur, cap) >= 0:
			return _objet_sert_la_capacite(objet_porteur, cap)

	# ⭐⭐⭐ LES COMPOSANTES DE SORT (demande de l'auteur : « pour lancer un sort qui coûterait des composantes
	# on doit avoir au moins X composantes en réserve »). Elles se paient SUR LA PARTIE, pas sur la fiche :
	# c'est le seul coût de ce genre, et il est posé ICI parce que `peut_lancer` est le verrou par lequel
	# passent le menu de magie, les attaques de base, la liste des capacités utilisables et l'IA — un sort
	# qu'on ne peut pas payer n'apparaît donc même pas comme lançable.
	if not GameState.peut_lancer_les_composantes(cap):
		return false

	# ⭐⭐⭐ LES CHARGES D'UN POUVOIR OCTROYÉ : c'est l'OBJET qui sait s'il peut encore le servir — son
	# régime, sa réserve, ses usages du jour (voir FicheItem.peut_servir_pouvoir). La règle vit LÀ-BAS,
	# avec les champs qu'elle lit ; ici on ne fait que la lui demander. Un objet épuisé ne propose donc
	# plus son pouvoir — ni au menu du joueur, ni à l'IA du monstre.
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
			# ⚠️ Les deux comptent dans la MÊME table (« par rencontre ») : une capacité de
			# RECHARGE n'est donc jamais sauvegardée en cours de recharge, et un nouveau combat la
			# retrouve prête (voir reinitialiser_usages_rencontre).
			return _get_usages(cap, false) < _get_usages_max(cap)
		GameConstants.AbilityCost.DAILY:
			return _get_usages(cap, true) < _get_usages_max(cap)
		_:
			# NONE : gratuit. ATWILL : autant de fois qu'on veut.
			return true


## Déduit le coût de la capacité. Renvoie false SANS rien déduire si la réserve est
## insuffisante : l'appelant n'a donc jamais à connaître le détail des systèmes.
##
## `niveau_slot` choisit l'emplacement dépensé par un sort (0 = le plus bas possible) : c'est lui
## qui décide de la puissance réelle de l'effet, voir EffetCapacite.formule_effective.
##
## ⭐⭐⭐ UN OBJET PAIE À LA PLACE DU PERSONNAGE (règle de l'auteur, 10 déc. 2026) : quand la capacité
## vient d'un OBJET — un pouvoir qu'il octroie, ou une capacité d'usage qu'il sert — c'est LUI qui
## paie, et les réserves du personnage ne sont pas touchées. C'est ce qui permet à un parchemin de
## porter le SORT RÉEL, avec son coût d'emplacement écrit sur sa fiche : son lecteur ne paie rien.
##
## ⚠️ `objet_porteur` est l'exemplaire que l'appelant a SOUS LA MAIN : le combat sait quel parchemin du
## sac a été choisi, et c'est celui-là qui doit payer — deux parchemins du même sort sont deux
## exemplaires, donc deux réserves. Laissé nul, on retrouve l'objet par la fiche (`get_objet_octroyant`),
## ce qui suffit aux pouvoirs octroyés, qui vivent sur du matériel équipé.
func payer_cout(cap: FicheCapacite, niveau_slot: int = 0, objet_porteur: FicheItem = null) -> bool:
	if not peut_lancer(cap, niveau_slot, objet_porteur):
		return false

	# ⭐⭐⭐ LES COMPOSANTES SE PAIENT AVEC LE COÛT (demande de l'auteur) : elles sont débitées ICI, avant
	# tout le reste, pour que rien ne soit entamé si la réserve a fondu entre la vérification et le
	# paiement. La ligne part dans la file de la fiche (`messages_a_annoncer`), donc le journal du combat
	# la montre sans qu'aucun écran ait à s'en occuper.
	var composantes := GameState.get_cout_en_composantes(cap)
	if not GameState.payer_les_composantes(cap):
		return false
	if composantes > 0:
		messages_a_annoncer.append("%s consomme %d composante(s) de sort." % [nom, composantes])

	# ⭐⭐⭐ L'OBJET PAIE, LE PERSONNAGE NON. On s'arrête donc AVANT le coût ordinaire — sans quoi un
	# parchemin de Boule de feu ferait dépenser un emplacement de niveau 3 à son lecteur, ce qui est
	# exactement ce que le doublon de capacité servait à contourner.
	if objet_porteur != null and objet_porteur.capacite_utilisation.has(cap):
		_ranger_le_paiement_de_l_objet(objet_porteur, objet_porteur.payer_la_capacite(cap))
		return true

	# ⭐⭐ LE MÊME OBJET PAIE AUSSI LE POUVOIR QU'IL OCTROIE, quand l'appelant le NOMME : sans cette
	# branche, une baguette du SAC retomberait sur le coût du personnage — c'est-à-dire sur rien du
	# tout, puisque `get_objet_octroyant` ne regarde que le matériel PORTÉ. Un objet nommé par l'ordre
	# qui l'a choisi doit donc payer, exactement comme celui qu'on a en main.
	if objet_porteur != null:
		var index_du_pouvoir := get_index_octroye(objet_porteur, cap)
		if index_du_pouvoir >= 0:
			_ranger_le_paiement_de_l_objet(
				objet_porteur, objet_porteur.payer_le_pouvoir(index_du_pouvoir)
			)
			return true

	# ⭐ LA CHARGE DE L'OBJET QUI OCTROIE LE POUVOIR PART AVEC LE COÛT : c'est la contrepartie du
	# pouvoir qu'il donne (voir _depenser_charge_octroyee), et c'est encore lui qui paie.
	if get_objet_octroyant(cap) != null:
		_depenser_charge_octroyee(cap)
		return true

	match get_cout_effectif(cap):
		GameConstants.AbilityCost.MP:
			mp_actuels = maxi(0, mp_actuels - cap.cout_mana)
		GameConstants.AbilityCost.SP:
			sp_actuels = maxi(0, sp_actuels - cap.cout_stamina)
		GameConstants.AbilityCost.SLOT:
			# ⚠️ Un tour de magie ne retire RIEN de la réserve : l'appelant peut payer autant de fois
			# qu'il veut, la table des emplacements n'a pas de niveau 0 à lui donner.
			if not _ne_coute_rien(cap):
				_consommer_slot(cap, niveau_d_emplacement_pour(cap, niveau_slot))
		GameConstants.AbilityCost.ENCOUNTER, GameConstants.AbilityCost.RECHARGE:
			# Une capacité de RECHARGE s'USE : c'est ce compteur que tenter_recharges() remet à
			# zéro quand le tirage du début de tour passe.
			_ajouter_usage(cap, false)
		GameConstants.AbilityCost.DAILY:
			_ajouter_usage(cap, true)
	return true


## ⭐ LE POIDS D'UN POUVOIR POUR CETTE CRÉATURE, prêt à servir au tirage de l'IA.
##
## La table `ai_block` a le DERNIER MOT : si elle nomme ce pouvoir (par son nom ou par son
## identifiant — la casse et les espaces autour n'y font rien), c'est SON nombre qui compte, et un 0
## ÉCARTE le pouvoir du tirage : la créature le connaît, l'IA ne le choisit pas.
##
## Sinon — et c'est le cas de TOUTES les fiches tant que la table reste vide, avec son défaut
## [["",0]] — c'est le poids de la capacité elle-même (`FicheCapacite.poids_ia`, la colonne
## « RandomVal » du classeur), un poids nul ou négatif valant 1 : une donnée muette ne doit ni
## écraser le tirage ni écarter un pouvoir. Rien ne change donc pour qui ne règle rien.
##
## ⚠️ C'est le POURQUOI de cette table : `poids_ia` vit sur la CAPACITÉ, donc régler le souffle d'un
## dragon le règle pour TOUS les dragons qui partagent ce pouvoir. Ici, un monstre dit « moi, ce
## souffle, je le sors plus souvent » sans toucher à la ressource partagée.
func get_poids_ia(capacite: FicheCapacite) -> int:
	if capacite == null:
		return 0
	var index := _index_du_poids(capacite)
	if index >= 0:
		return clampi(int(ai_block[index][1]), 0, 999)
	return maxi(1, capacite.poids_ia)


## ⭐ RÈGLE LE POIDS DE CE POUVOIR POUR CETTE CRÉATURE : la table `ai_block` reçoit son entrée, ou met
## la sienne à jour. C'est le pendant ÉCRITURE de get_poids_ia, avec la même clé — donc la même
## reconnaissance par nom ou par identifiant. 0 = le pouvoir ne sera JAMAIS tiré pour elle.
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
	# ⚠️ Une table qui ne dit plus rien retrouve sa forme par défaut : une entrée vide unique. C'est
	# ce qui rend le réglage transparent — une fiche qu'on n'a pas réglée se lit exactement comme
	# avant, à l'inspecteur comme dans le `.tres`.
	if ai_block.is_empty():
		var vide: Array[Array] = [["", 0]]
		ai_block = vide


## L'INDICE de l'entrée qui nomme ce pouvoir dans `ai_block`, ou -1 : c'est la clé commune de la
## lecture (get_poids_ia) et des deux écritures (régler, oublier). La reconnaissance se fait sur le
## NOM et sur l'IDENTIFIANT, en minuscules et sans espaces autour — écrire « acid breath » ou
## « Acid Breath » revient au même — et une entrée VIDE ne correspond à rien (c'est le décor du
## défaut).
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
## ⚠️ La réserve de magie porte le nom de son SYSTÈME : le d100 l'appelle TP (les points de
## technique du classeur), le d20 MP. C'est de l'affichage pur, la mécanique est la même.
func get_cout_texte(cap: FicheCapacite) -> String:
	if cap == null:
		return ""
	if cap.unused_placeholder:
		# Une capacité hors règles ne se paie pas : on le DIT, plutôt que d'afficher un coût qui ne
		# veut rien dire (voir FicheCapacite.unused_placeholder).
		return "hors règles"
	match get_cout_effectif(cap):
		GameConstants.AbilityCost.MP:
			return "%d %s" % [cap.cout_mana, GameConstants.get_nom_reserve_magie()]
		GameConstants.AbilityCost.SP:
			return "%d SP" % cap.cout_stamina
		GameConstants.AbilityCost.SLOT:
			if _ne_coute_rien(cap):
				return "à volonté"
			return "slot n%d" % maxi(1, cap.niveau_slot)
		GameConstants.AbilityCost.ATWILL:
			return "à volonté"
		GameConstants.AbilityCost.ENCOUNTER:
			return "%d/rencontre" % _get_usages_max(cap)
		GameConstants.AbilityCost.RECHARGE:
			# ⚠️ « %% » : le pour cent LITTÉRAL dans une chaîne de format.
			return "recharge %d %%" % cap.recharge_rate
		GameConstants.AbilityCost.DAILY:
			# ⭐⭐⭐ « X/Y » ET NON « X/jour » (demande de l'auteur, 16 déc. 2026 : « si tu peux afficher les
			# capacités en X/Y au lieu de X/jour dans le sous menu »). ⚠️ C'est la convention de la RÉSERVE
			# (voir get_reserve_texte : « 12/15 MP ») — ce qu'il RESTE devant, le MAXIMUM derrière — et le
			# sous-menu l'affiche tel quel (« Hijammer (2/2) », « Barrier (1/1) »). Un personnage voit donc
			# d'un coup d'œil où il en est, sans compter ses tours : « 2/jour » disait le plafond et taisait
			# ce qui restait, exactement l'inverse de ce qu'on veut lire avant de lancer.
			return "%d/%d" % [maxi(0, _get_usages_max(cap) - _get_usages(cap, true)), _get_usages_max(cap)]
		_:
			return "gratuit"


## État actuel de la réserve mobilisée : "12/15 MP", "1 slot n1 restant(s)", "1/2 ce combat"...
func get_reserve_texte(cap: FicheCapacite) -> String:
	if cap == null:
		return ""
	match get_cout_effectif(cap):
		GameConstants.AbilityCost.MP:
			return "%d/%d %s" % [mp_actuels, get_mp_max_totale(), GameConstants.get_nom_reserve_magie()]
		GameConstants.AbilityCost.SP:
			return "%d/%d SP" % [sp_actuels, get_sp_max_totale()]
		GameConstants.AbilityCost.SLOT:
			if _ne_coute_rien(cap):
				return "à volonté"
			# ⚠️ On affiche l'emplacement qui SERA dépensé, pas celui du sort : à court de sorts de
			# niveau 1, un lanceur jette le même sort depuis un emplacement de niveau 2, et c'est
			# cette réserve-là qui compte pour lui.
			var niveau := niveau_d_emplacement_pour(cap)
			if niveau < 1:
				return "aucun emplacement n%d" % maxi(1, cap.niveau_slot)
			return "%d slot(s) n%d" % [get_slots_libres(niveau), niveau]
		GameConstants.AbilityCost.ENCOUNTER:
			return "%d/%d ce combat" % [_get_usages(cap, false), _get_usages_max(cap)]
		GameConstants.AbilityCost.RECHARGE:
			if _get_usages(cap, false) <= 0:
				return "prêt"
			return "en recharge (%d %%)" % cap.recharge_rate
		GameConstants.AbilityCost.DAILY:
			return "%d/%d aujourd'hui" % [_get_usages(cap, true), _get_usages_max(cap)]
		_:
			return get_cout_texte(cap)


## --- Emplacements de sorts (cost = SLOT) ---

## Emplacements encore disponibles à un niveau de sort donné (1 = niveau 1...)
##
## ⚠️ Borné par le MAXIMUM modifié (voir get_slots_max) : un don qui ajoute un emplacement
## n'en donne pas un tout de suite, il en donne un de plus à remplir. C'est la règle du repos,
## qui remplit les emplacements — et sans cette borne, un bonus momentané laisserait des
## emplacements en trop après sa disparition.
func get_slots_libres(niveau: int) -> int:
	# ⚠️ Le niveau 0 n'existe PAS : les tours de magie ne consomment rien, et l'index 0 du tableau
	# est le niveau 1. Sans ce garde-fou, une question sur le niveau 0 lirait le niveau 1.
	if niveau <= 0 or spell_slots_actuels.is_empty():
		return 0
	return mini(
		spell_slots_actuels[clampi(niveau - 1, 0, spell_slots_actuels.size() - 1)],
		get_slots_max(niveau)
	)


## Emplacements MAXIMUM à un niveau donné (remplis par la progression de classe), plus ce qu'un
## don ou un état y ajoute.
##
## ⭐⭐⭐ « +2 emplacements de niveau 3 » s'écrit `cible_stat = EMPLACEMENTS_SORTS`, `formule = "2"`
## (le NOMBRE) et **`niveau_effet = 3`** sur l'effet lui-même (le NIVEAU). Les deux effets d'une
## même capacité peuvent donc viser deux niveaux différents — c'est le correctif du 25 déc. 2026,
## l'auteur ayant refusé la forme ancienne, où le niveau se lisait dans la capacité :
##
##     un don « +2 emplacements de niveau 3 » : formule « 2 », niveau_effet 3
##     et pour deux niveaux différents : deux effets, l'un à 1, l'autre à 2.
##
## ⚠️ Le `niveau_slot` de la CAPACITÉ ne survit que comme REPLI de lecture (les dons déjà écrits,
## qui n'ont pas de `niveau_effet`) : un effet neuf n'a jamais à s'en servir.
## ⭐ C'est ce que lit aussi le menu de camp (la préparation des sorts), donc un don augmente
## vraiment le nombre de sorts préparables.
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
	# ⭐⭐⭐⭐⭐ PUIS LES EMPLACEMENTS BONUS DE LA CARACTÉRISTIQUE D'INCANTATION (règle de la 3e, 6 janv. 2027), LUS EN
	# DIRECT : ils ne sont jamais rangés dans la table, donc une caractéristique qui monte les déplace sans réécriture
	# (voir get_bonus_d_emplacements, et `_rattraper_les_emplacements_bonus` pour ce qui les fait arriver pleins).
	return maxi(0, total + get_bonus_d_emplacements(niveau))


## ⭐⭐⭐⭐⭐ COMBIEN D'EMPLACEMENTS BONUS LA CARACTÉRISTIQUE D'INCANTATION DONNE À CE NIVEAU DE SORT — la seule porte de
## cette règle, et elle évalue LA FORMULE ÉCRITE PAR L'AUTEUR (7 janv. 2027 : « il faut changer le type de variable … car
## j'aimerais pouvoir personnaliser la formule »).
##
##     max(0, (4 + mod_incantation - niveau_slot) / 4)
##
## où `mod_incantation` est le modificateur de sa caractéristique d'incantation et `niveau_slot` le NIVEAU DU SORT (1 à 9)
## — jamais celui du personnage, qui garde le mot `niveau`. ⚠️ La formule est lue par `Formules.valeur`, donc elle
## dispose de tout le vocabulaire du moteur (`min`/`max`, parenthèses, `+ - * /` avec la division ENTIÈRE du projet).
##
## ⚠️⚠️ LES TROIS GARDE-FOUS, DANS L'ORDRE OÙ ILS SONT LUS :
##   1. LA FORMULE DOIT ÊTRE ÉCRITE (vidE = règle éteinte) ET LA CARACTÉRISTIQUE D'INCANTATION AUSSI — la classe
##      d'abord, la sous-classe ensuite (`_formule_des_emplacements_bonus`) ; sans caractéristique, `mod_incantation`
##      n'existe pas ;
##   2. IL FAUT DÉJÀ EN AVOIR AU MOINS UN DE CE NIVEAU (règle de l'auteur : « ces slots bonus requièrent que le personnage
##      en ait déjà acquis au moins 1 du niveau équivalent ») — `base` est la ligne de la CLASSE ET DE SA VOIE, jamais
##      les dons ;
##   3. LE RÉSULTAT EST PLAFONNÉ À ZÉRO : un modificateur négatif n'en donne aucun, quelle que soit la formule — celle de
##      référence le dit déjà par son propre `max(0, …)`, et la fiche ne s'y fie pas pour autant.
##
## ⚠️ `base` sert au GARDE-FOU °2 quand un appelant compare DEUX niveaux (« avant la montée », « après ») : il donne la
## ligne à lire au lieu de la table du moment. À −1, c'est la table du personnage qui parle.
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


## ⭐⭐⭐⭐⭐ LA FORMULE DE CETTE RÈGLE POUR CE PERSONNAGE, OU UNE CHAÎNE VIDE QUAND ELLE NE S'APPLIQUE PAS — celle de la
## CLASSE si elle en écrit une, celle de sa SOUS-CLASSE sinon, et jamais les deux ensemble : deux formules différentes ne
## peuvent pas se contredire, et c'est le même ordre de lecture que la caractéristique d'incantation (la fiche, puis la
## classe, puis la voie).
func _formule_des_emplacements_bonus() -> String:
	var def_classe := get_definition_classe()
	if def_classe != null and not def_classe.formule_des_emplacements_bonus.strip_edges().is_empty():
		return def_classe.formule_des_emplacements_bonus
	var def_sous_classe := get_definition_sous_classe()
	if def_sous_classe != null and not def_sous_classe.formule_des_emplacements_bonus.strip_edges().is_empty():
		return def_sous_classe.formule_des_emplacements_bonus
	return ""


## ⭐⭐⭐⭐⭐ CE QUI FAIT ARRIVER PLEINS LES EMPLACEMENTS BONUS D'UN NIVEAU QUI VIENT D'EN GAGNER — c'est exactement le
## geste de `_ajuster_emplacements`, appliqué à la part du MODIFICATEUR au lieu de la table.
##
## ⚠️⚠️ POURQUOI IL FAUT LE FAIRE, ALORS QUE LE BONUS SE LIT TOUT SEUL : parce qu'un maximum qui monte ne remplit rien.
## Un personnage qui gagne son PREMIER emplacement de niveau 3 — le garde-fou °2 s'ouvre alors — verrait « 1/2 » et ne
## pourrait pas lancer son sort avant le prochain repos. Le livre veut le contraire, et la fiche fait comme pour les
## emplacements de la table : ce qui APPARAÎT arrive plein (même règle que `_ajuster_emplacements`).
##
## `base_avant` et `base_apres` sont les lignes de la classe et de sa voie AVANT et APRÈS le changement (une montée de
## niveau, l'arrivée d'une voie) : c'est d'elles que dépend le garde-fou °2, donc c'est par elles que le bonus se compare.
func _rattraper_les_emplacements_bonus(base_avant: Array[int], base_apres: Array[int]) -> void:
	for i in range(spell_slots_max.size()):
		var avant := get_bonus_d_emplacements(i + 1, base_avant[i] if i < base_avant.size() else 0)
		var apres := get_bonus_d_emplacements(i + 1, base_apres[i] if i < base_apres.size() else 0)
		if apres <= avant:
			continue
		while spell_slots_actuels.size() <= i:
			spell_slots_actuels.append(0)
		spell_slots_actuels[i] = maxi(0, spell_slots_actuels[i] + (apres - avant))


## AVEC QUEL emplacement ce sort peut-il partir ? Renvoie le niveau à dépenser, 0 quand la
## capacité n'est pas un sort à emplacement, et -1 quand aucune réserve ne le permet.
##
## `niveau_slot` force un niveau précis — c'est le choix du joueur dans la liste des sorts du
## combat. À 0, on prend le plus BAS possible : le niveau du sort s'il en reste un, sinon le
## premier niveau AU-DESSUS qui a encore un emplacement. Un lanceur à court de sorts de niveau 1
## peut donc toujours en jeter un depuis un emplacement de niveau 2 : il n'en profite pas, sauf si
## l'effet monte en puissance (voir EffetCapacite.slot_scaling).
##
## ⚠️ La préparation (`memorisation_requise`) se vérifie ICI, et une seule fois : elle appartient
## au SORT, pas à l'emplacement où il part. Un sort préparé part aussi bien d'un emplacement
## supérieur.
func niveau_d_emplacement_pour(cap: FicheCapacite, niveau_slot: int = 0) -> int:
	if cap == null or get_cout_effectif(cap) != GameConstants.AbilityCost.SLOT:
		return 0
	# ⚠️ Un tour de magie n'a RIEN à dépenser : 0 veut dire « aucun emplacement à prendre », et
	# surtout pas « le niveau 1 » (l'index 0 de la table des emplacements est le niveau 1).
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
## ⚠️ Un sort de niveau 0 est un TOUR DE MAGIE : la table des emplacements n'a pas de niveau 0 —
## `spell_slots_actuels[0]` EST le niveau 1. Un sort de niveau 0 qui déclarerait quand même
## `cost = SLOT` ne doit donc pas prendre un emplacement de niveau 1 : la règle est ICI, pour que
## la donnée ne puisse pas la casser (l'import écrit déjà ATWILL, mais une ressource écrite à la
## main prend SLOT par défaut).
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


## ⭐⭐ LA LISTE QUI S'APPLIQUERA AU PROCHAIN REPOS — et, tant qu'aucune n'est en attente, celle qui part
## aujourd'hui. C'est CE QUE les écrans de préparation éditent et montrent : il n'y a donc jamais deux vérités
## à l'écran, et un joueur qui n'a rien écrit voit simplement ce qu'il a.
func get_preparation_prevue() -> Array[FicheCapacite]:
	if not preparation_en_attente:
		return sorts_memorises
	return sorts_a_preparer


## Le compte de la liste ci-dessus — l'équivalent de get_nb_sorts_memorises() pour la préparation en attente.
## ⚠️ C'est LUI qui borne : le refus de `memoriser` compte la liste à venir, jamais l'ancienne.
func get_nb_sorts_prevus() -> int:
	var total := 0
	for cap in get_preparation_prevue():
		if cap != null:
			total += 1
	return total


## Ce sort est-il dans la liste qui s'appliquera au prochain repos ? ⚠️ CE N'EST PAS « peut-il être lancé ? »
## (voir est_memorise) : ici, la question est celle d'un écran qui montre ce qu'on est en train de préparer.
func est_prevu(cap: FicheCapacite) -> bool:
	return get_preparation_prevue().has(cap)


## Y a-t-il une préparation écrite qui attend le prochain repos ?
func a_une_preparation_en_attente() -> bool:
	return preparation_en_attente


## ⭐ LE PREMIER GESTE OUVRE LA LISTE À VENIR, ET L'OUVRE SUR CE QUI EST PRÉPARÉ AUJOURD'HUI : on modifie à
## partir de là. Une liste qui partirait vide effacerait, sans le dire, tout ce que le joueur avait préparé.
func _ouvrir_la_preparation() -> void:
	if preparation_en_attente:
		return
	sorts_a_preparer = [] as Array[FicheCapacite]
	sorts_a_preparer.assign(sorts_memorises)
	preparation_en_attente = true


## ⭐⭐⭐ COMBIEN DE SORTS CE LANCEUR PRÉPARE POUR LA SORTIE (règle de l'auteur, 9 déc. 2026) : « un lanceur
## connaît une liste de sorts ; il mémorise chaque jour un nombre = niveau + modificateur incantation
## (intelligence, sagesse…) ». Il dépense ensuite ses EMPLACEMENTS librement pour les lancer, mais ne peut
## choisir que parmi les sorts qu'il a préparés.
##
## ⚠️ C'EST UN COMPTE GLOBAL, plus un compte par niveau : les emplacements ne bornent plus la PRÉPARATION,
## ils bornent l'INCANTATION (voir niveau_d_emplacement_pour). Un mage de niveau 5 à +4 d'Intelligence
## prépare donc 9 sorts, quels que soient leurs niveaux.
##
## ⚠️ Le niveau est celui de la CLASSE (voir get_niveau_de_classe) et le modificateur celui de SA
## caractéristique d'incantation : une classe qui n'en déclare pas n'ajoute rien (0).
##
## ⚠️ `definition` est là pour les TESTS et pour la présentation : une classe qu'on interroge sans
## l'appliquer à la fiche. Sans elle, c'est la classe de la fiche qui répond (le cas de tout le jeu).
func get_nb_sorts_preparables(definition: DefinitionClasse = null) -> int:
	return maxi(0, get_niveau_de_classe() + get_bonus_incantation(definition))


## ⭐ LE NIVEAU DE LA CLASSE — aujourd'hui le niveau du personnage, puisqu'il n'y a pas encore de
## multiclassage (décision de l'auteur, 9 déc. 2026 : « le moteur n'inclut pas le multiclasse jusqu'à
## maintenant mais prends le niveau de la classe »). ⚠️ C'est le SEUL endroit à changer le jour où un
## personnage aura plusieurs classes : tout ce qui compte des sorts de classe passe par ici.
func get_niveau_de_classe() -> int:
	return maxi(1, level)


## ⭐⭐⭐ PRÉPARER UN SORT POUR LA SORTIE — MAIS POUR CELLE QUI SUIVRA LE PROCHAIN REPOS (voir
## `sorts_a_preparer`) : l'auteur a tranché (« quand je prépare mes sorts ils sont préparés immédiatement alors
## qu'ils ne devraient l'être qu'à mon prochain repos »). Ce geste ÉCRIT donc une liste à venir, et c'est le
## repos qui l'applique (`appliquer_la_preparation`).
##
## Le refus, lui, n'a pas bougé : le sort doit être CONNU, et le compte (« niveau + modificateur
## d'incantation ») borne la liste à venir exactement comme il bornait l'ancienne.
##
## ⚠️ Un sort DÉJÀ dans la liste n'est jamais un refus : il n'est simplement pas compté deux fois.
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


## ⭐⭐ RETIRER UN SORT DE LA LISTE À VENIR — même règle, l'autre sens : le sort reste préparé (et donc
## lançable) jusqu'au prochain repos. « si je modifie mes sorts préparés ils ne doivent changer qu'une fois
## reposé » (l'auteur).
func oublier(cap: FicheCapacite) -> void:
	_ouvrir_la_preparation()
	sorts_a_preparer.erase(cap)


## ⭐⭐⭐ LE REPOS APPLIQUE LA PRÉPARATION — c'est le SEUL endroit qui remplace la liste entière, et il rend la
## ligne à raconter : un changement de sorts muet laisserait croire que rien n'a bougé.
##
## ⚠️ SANS PRÉPARATION EN ATTENTE, IL NE SE PASSE RIEN : la liste d'aujourd'hui reste celle de demain, et le
## repos ne l'efface pas (c'est exactement ce que dit `preparation_en_attente`).
## ⚠️ Les deux listes sont comparées par RESSOURCE, comme partout ailleurs dans ce moteur (`has`) : deux copies
## d'un même sort sont le même sort pour le joueur.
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
		logs.append("%s applique sa préparation : sa liste ne change pas." % nom)
		return logs
	var morceaux := PackedStringArray()
	if not gagnes.is_empty():
		morceaux.append("prépare %s" % ", ".join(gagnes))
	if not perdus.is_empty():
		morceaux.append("laisse %s de côté" % ", ".join(perdus))
	logs.append("%s %s." % [nom, " et ".join(morceaux)])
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
## C'est aussi ce qui remet les capacités de RECHARGE en état : un combat commence toujours avec
## elles prêtes (voir tenter_recharges).
func reinitialiser_usages_rencontre() -> void:
	usages_rencontre.clear()


## --- Recharge (cost = RECHARGE) ---
## À appeler au DÉBUT DE CHACUN DE SES TOURS (voir combat.gd, phase d'exécution) : chaque capacité
## de RECHARGE déjà dépensée retente sa chance, et un 1d100 STRICTEMENT inférieur à son taux la rend
## disponible pour le tour suivant. On ne relance QUE ce qui a été dépensé : une capacité prête ne
## change pas, et le porteur ne peut donc pas « perdre » son pouvoir au fil des tours.
##
## Rend les capacités redevenues prêtes, pour que le journal du combat puisse le dire. Un tirage par
## capacité, donc une capacité par tirage : deux souffles rechargent indépendamment.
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


## Complète le compte d'usages JOURNALIERS des pouvoirs journaliers qui n'en ont pas encore : le
## pouvoir-SIGNATURE de la classe démarre au nombre que sa définition donne (« Earth », 3 usages
## pour Chaz), tout autre pouvoir journalier démarre à UNE utilisation — ce que l'auteur décrit du
## Crosscut gagné au niveau 6.
##
## ⚠️ Idempotent, et c'est essentiel : un compte déjà posé n'est JAMAIS écrasé, puisque c'est lui
## que la croissance des usages (« DailyGrowth ») fait ensuite monter de niveau en niveau.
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


## Ajoute (ou retire, avec un montant négatif) de la fatigue, bornée à FATIGUE_MAX, puis
## remet à jour le palier correspondant. Renvoie la nouvelle valeur.
## ⭐ ON N'ARRONDIT RIEN : `montant` est une valeur fine (voir Fatigue), et c'est l'ACCUMULATION qui
## donne son sens au rythme — arrondir chaque pas de donjon les ramènerait tous à zéro.
## Les rythmes et les paliers vivent dans Fatigue / GameConstants : ici, on ne fait que compter.
func ajouter_fatigue(montant: float) -> float:
	# ⭐⭐ EN d100, ON N'ACCUMULE RIEN : le système ignore la fatigue (voir Fatigue.est_geree) — et
	# c'est ici, au seul endroit qui écrit le compteur, que la règle se tient.
	if not Fatigue.est_geree() or is_zero_approx(montant):
		return fatigue
	fatigue = clampf(fatigue + montant, 0.0, float(Fatigue.FATIGUE_MAX))
	Fatigue.rafraichir(self)
	return fatigue


## ⭐ LA CHARGE : ce qu'il porte (le poids en d20, ses objets de sac en d100) contre ce qu'il peut
## porter. À appeler dès que le sac ou l'équipement a bougé — c'est déjà fait par equiper_item,
## desequiper_slot et donner_item, et au chargement d'une partie (voir Charge).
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
	return retires


## Vrai si la fiche porte un objet maudit, où que ce soit — équipement ou sac. C'est ce que la levée
## de malédiction du temple doit trouver pour valoir son prix (voir ServicesDuTemple).
func porte_un_objet_maudit() -> bool:
	for objet in _tous_les_objets():
		var item: FicheItem = objet
		if item != null and item.est_maudit:
			return true
	return false


## ⭐ Combien d'ÉTATS maudits pèsent sur la fiche : les entrées dont l'effet est de type CURSE. C'est
## la notion de malédiction DU MOTEUR — celle que lève déjà tout effet DISPEL.
##
## ⚠️ On lit les entrées BRUTES (`etats_actifs`) et non `get_effets_actifs()` : cette dernière
## FUSIONNE les effets d'un même état et n'en montrerait qu'un — la malédiction d'une « Rage »
## (un bonus de Force ET un malus d'armure) y disparaîtrait, et le prêtre ne verrait rien à lever.
func nb_etats_maudits() -> int:
	var nb := 0
	for etat in etats_actifs:
		var effet: EffetCapacite = etat.get("effet")
		if effet != null and effet.type == GameConstants.Effect.CURSE:
			nb += 1
	return nb


## ⭐⭐⭐ LES MARQUES DU LANCEMENT DÉJÀ POSÉES pour un état du catalogue : le plus fort `niveau_lanceur` et
## le plus fort `niveau_slot` parmi ses entrées (voir `ajouter_etat`). Elles servent au cas où une
## réapplication n'est PAS la plus forte : c'est l'ancienne entrée qui reste (voir `appliquer_statut`), donc
## c'est SON lanceur qui doit rester avec elle.
func _marques_du_statut(id_statut: String) -> Dictionary:
	var marques := {"niveau_lanceur": 0, "niveau_slot": -1, "niveau_sort": 0}
	for etat in etats_actifs:
		if str(etat.get("statut", "")) != id_statut:
			continue
		marques["niveau_lanceur"] = maxi(int(marques["niveau_lanceur"]), int(etat.get("niveau_lanceur", 0)))
		marques["niveau_slot"] = maxi(int(marques["niveau_slot"]), int(etat.get("niveau_slot", -1)))
		# ⭐⭐⭐⭐⭐ ET LE NIVEAU DU SORT SUIT LA MÊME RÈGLE (25 déc. 2026) : une réapplication plus faible ne
		# doit pas changer le niveau du sort qui pèse.
		marques["niveau_sort"] = maxi(int(marques["niveau_sort"]), int(etat.get("niveau_sort", 0)))
	return marques


## ⭐⭐⭐ LE NIVEAU D'EMPLACEMENT QU'UN LANCEMENT DÉPENSE : celui de la capacité, plus ceux qu'on a mis
## au-dessus (`slots_en_plus`) — ou -1 quand le lancement n'en dépense AUCUN, la sentinelle du projet pour
## « aucun » (voir `FicheEntite.appliquer_effet_hors_combat` et `ApplicationEffets`, ses deux lecteurs).
##
## ⚠️⚠️ UN TOUR DE MAGIE VAUT 0, ET CE N'EST PAS « AUCUN » : il n'occupe pas d'emplacement, mais c'est bel et
## bien un lancement de sort — c'est exactement la distinction dont la levée aura besoin le jour où elle
## comparera les niveaux (l'édition 5 compare l'emplacement du dispel à celui de l'effet).
## ⚠️ C'est la DONNÉE qui tranche (le coût déclaré par la capacité), jamais une condition sur le système : un
## pouvoir à usage journalier du d100 n'a pas d'emplacement, et il rend donc -1.
func niveau_d_emplacement_depense(capacite: FicheCapacite, slots_en_plus: int = 0) -> int:
	if capacite == null or get_cout_effectif(capacite) != GameConstants.AbilityCost.SLOT:
		return -1
	# ⚠️⚠️ AUCUN BONUS N'ENTRE ICI, ET C'EST UNE CORRECTION DE L'AUTEUR (25 déc. 2026) : « par bonus je pensais à
	# un ajout de la quantité de slots maxi au niveau correspondant pour le personnage… un objet/don avec boost,
	# valeur 1, confère à son porteur 1 slot de niveau 1 supplémentaire ». C'est-à-dire une RÉSERVE, et elle
	# existe déjà (`EMPLACEMENTS_SORTS`, lue par `get_slots_max(niveau)`) : elle donne des emplacements à
	# REMPLIR, elle ne change pas le niveau avec lequel on lance.
	# ⚠️ Ce que ce nombre-ci mesure, c'est ce qu'un lancement DÉPENSE — le seul seuil de la levée du 5e. Un
	# « bonus au niveau du lanceur » (3e) ou un « slot scaling bonus » (5e) seraient d'AUTRES valeurs : elles
	# n'existent pas encore, et elles ne doivent pas se glisser ici tant qu'elles ne sont pas nommées.
	return maxi(0, capacite.niveau_slot) + maxi(0, slots_en_plus)


## ⭐⭐⭐ LA LEVÉE D'ÉTATS, EN UN SEUL ENDROIT (demande de l'auteur, 7 déc. 2026 : « regarde ce qui est
## déjà en place et ce qui est faisable »). Le combat et la fiche l'appellent tous les deux, et une
## seule règle décide de ce qui tombe.
##
## `categories` dit ce que la levée SAIT PRENDRE — c'est `EffetCapacite.categories_dispel` :
##   • VIDE ⇒ UNIVERSELLE : tout tombe, sauf ce qui ÉCHAPPE à la levée (voir
##     _etat_echappe_a_la_levee : un effet `dispellable = false` — les paliers de fatigue —, un état
##     du catalogue marqué de même, ou un état que le catalogue réserve aux morts) ;
##   • SINON ⇒ seules les entrées dont UNE catégorie est annoncée (voir _categories_de_l_etat).
##
## ⭐⭐⭐⭐ `methode` dit COMMENT elle décide, et c'est le choix de l'auteur (25 déc. 2026 : « laisser le choix
## par dispel on est obligé de séparer ») — voir `GameConstants.MethodeDispel` et `_la_levee_passe`. AUCUNE,
## le défaut de TOUTE la donnée existante, ne jette aucun dé et prend tout ce qu'elle sait prendre : c'est le
## comportement d'hier, et rien de ce qui existe ne change.
##
## ⭐⭐⭐ `niveau_lanceur`, `niveau_slot` et `bonus_du_jet` décrivent LA LEVÉE ELLE-MÊME : c'est un lancement
## comme un autre, et elle a donc les mêmes informations que le sort qu'elle vient lever — le niveau de qui la
## lance, l'emplacement qu'il dépense, et ce que sa caractéristique d'incantation ajoute à son jet. L'appelant
## les tient de la même source que les marques qu'il pose (voir `ajouter_etat`).
##
## ⭐⭐⭐⭐⭐ `statuts_nommes` EST LA VISÉE LA PLUS PRÉCISE (26 déc. 2026) : les identifiants d'états que la levée NOMME
## elle-même (`EffetCapacite.statuts_leves`), et c'est le pendant d20 de ce que la fiche d100 porte depuis toujours
## (`FicheCapacite.statut_leve` / `statuts_soignes`). Un état ainsi nommé est pris QUELLES QUE SOIENT ses catégories —
## c'est ce qui permet à un « Anti-poison » de lever exactement le poison — et il satisfait
## `Statut.dispellable_seulement_si_nomme`, qui ne demandait que d'être nommé. ⚠️ Il n'écrase pas un refus : un
## `dispellable = false` (les paliers de fatigue) et un état réservé aux morts échappent encore.
##
## `journal` recueille les phrases de ce qui a RÉSISTÉ : une levée partielle doit se dire, sinon le joueur voit
## un état rester sans savoir pourquoi.
##
## Rend le nombre d'entrées levées — l'appelant en fait sa phrase de journal.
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
			# ⚠️ NOMMER L'ÉTAT L'EMPORTE SUR LES CATÉGORIES : c'est la visée la plus précise, et c'est elle qui
			# fait qu'une levée restrictive peut encore prendre ce qu'elle annonce explicitement.
			var prise := statuts_nommes.has(str(etat.get("statut", "")))
			if not prise:
				for categorie in _categories_de_l_etat(etat):
					if categories.has(categorie):
						prise = true
						break
			if not prise:
				continue
		# ⭐⭐⭐ TOUT CE QUI PASSE LES FILTRES N'EST PAS FORCÉMENT PRIS : c'est ici que les deux éditions
		# séparent leurs règles, et que la méthode AUCUNE — le défaut — laisse tout tomber comme avant.
		if not _la_levee_passe(etat, methode, niveau_lanceur, niveau_slot, bonus_du_jet, journal):
			continue
		etats_actifs.remove_at(i)
		levees += 1
	return levees


## ⭐⭐⭐⭐⭐ LA QUESTION POSÉE UNE SEULE FOIS : cet état précis tombe-t-il ? Les deux éditions sont DEUX RÈGLES
## SÉPARÉES, chacune dans sa fonction et rien que pour elle (demande de l'auteur : « on est obligé de séparer »)
## — celle-ci n'est que l'aiguillage, et c'est ce qui laisse chaque dispel choisir la sienne sans que ni l'une
## ni l'autre n'ait à connaître la donnée de sa voisine.
##
## ⚠️ `AUCUNE` RÉPOND TOUJOURS OUI ET NE JETTE AUCUN DÉ : c'est le défaut de toute la donnée du catalogue, donc
## les 83 effets DISPEL du jeu continuent de prendre ce qu'ils savent prendre, comme leur classeur le faisait.
func _la_levee_passe(etat: Dictionary, methode: GameConstants.MethodeDispel, niveau_lanceur: int,
		niveau_slot: int, bonus_du_jet: int, journal: Array[String]) -> bool:
	match methode:
		GameConstants.MethodeDispel.NIVEAU_DU_LANCEUR:
			return _levee_par_le_niveau_du_lanceur(etat, niveau_lanceur, bonus_du_jet, journal)
		GameConstants.MethodeDispel.EMPLACEMENT:
			return _levee_par_l_emplacement(etat, niveau_slot, bonus_du_jet, journal)
	return true


## ⭐⭐⭐⭐ L'ÉDITION 3 : le jet de NIVEAU DE LANCEUR — le « caster level check » du 3.5.
##
##     le dé + le niveau de QUI LANCE la levée   contre   `DD_BASE` + le niveau de QUI A POSÉ l'état
##
## ⚠️ LA CARACTÉRISTIQUE DU LANCEUR N'ENTRE PAS DANS CE JET, et c'est la règle de cette édition : on y oppose
## deux NIVEAUX de lanceur, jamais deux modificateurs d'Incantation. C'est ce qui la distingue de la 5e — et
## c'est pourquoi le bonus qu'elle reçoit est le SEUL « dispel check » (voir FicheEntite.bonus_de_levee, qui
## ne lui donne que cela), jamais le modificateur d'incantation.
## ⚠️ LA DIFFICULTÉ PART DE `GameConstants.DD_DE_LA_LEVEE_3E` (« c'est 11 + le niveau du lanceur » — la
## correction de l'auteur), et non de `DD_BASE` : c'est le « caster level check » du 3.5, et c'est un autre
## nombre que celui de la magie qu'on LANCE.
## ⚠️ UN ÉTAT QUE LE MONDE A POSÉ (un piège, une dalle, un autel : `niveau_lanceur` = 0, « personne ») n'a aucun
## lanceur à opposer : sa difficulté est donc celle de base, et rien d'autre.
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


## ⭐⭐⭐⭐⭐ L'ÉDITION 5 — et c'est ICI que se règle ce que l'auteur craignait de ne pas pouvoir exprimer (« le
## upscale pour un dispel affecte une valeur "slot", chose qu'on n'exprime pas dans les valeurs d'effets »).
##
##   • l'état ne vient PAS d'un sort (« niveau_sort » = 0) ⇒ il tombe : il n'y a aucun niveau de sort à lui
##     opposer. C'est le cas d'un piège, d'une dalle, d'un autel, d'un objet — ce que le monde a posé ;
##   • le NOMBRE du sort est INFÉRIEUR OU ÉGAL à l'emplacement que la levée dépense ⇒ il tombe
##     AUTOMATIQUEMENT ;
##   • au-delà ⇒ un jet : le dé + le modificateur d'incantation du lanceur contre `DD_BASE` + ce niveau (c'est
##     exactement le DD qu'un sort de ce niveau impose — voir EffetCapacite.get_dd).
##
## ⭐⭐⭐⭐⭐ LA COMPARAISON PORTE SUR LE NIVEAU DU SORT, ET NON SUR L'EMPLACEMENT QUE SON LANCEUR A PAYÉ
## (correction de l'auteur, 25 déc. 2026 : « oui pour tous les sorts possédant un niveau… même si ce sort n'est
## pas lancé depuis un slot, tant qu'il est référencé comme ayant un niveau de slot »). Les deux nombres
## voyagent pourtant tous les deux avec l'état : `niveau_sort` est celui que la règle lit, `niveau_slot` reste
## la TRACE de ce que le lanceur a dépensé (un sort surclassé se reconnaît là, et rien ne le lit encore).
## ⚠️ 0 VEUT DIRE « PAS DE NIVEAU DE SORT » : un piège, une dalle, une morsure n'ont ni lanceur ni niveau, et la
## règle ci-dessous écarte donc tout ce qui est ≤ 0. ⭐⭐ LE -1 DE LA CAPACITÉ N'ARRIVE JAMAIS JUSQU'ICI :
## l'appelant le ramène à 0 (voir ApplicationEffets, « niveau_du_sort »), parce que la sentinelle du champ
## « ce n'est pas un sort » (FicheCapacite.niveau_slot) et celle de l'état « pas de niveau » disent la même
## chose, et qu'un état n'a que faire du second mot.
##
## ⭐⭐⭐⭐⭐ LE SEUIL AUTOMATIQUE N'EST PAS UNE VALEUR D'EFFET, C'EST L'EMPLACEMENT PAYÉ. C'est pour cela que le
## SURCLASSEMENT le déplace tout seul : `niveau_d_emplacement_depense` est la seule règle de ce qui est payé
## (et c'est elle qui y ajoute le « slot level » d'un objet), et la comparaison ne met donc en regard que deux
## nombres DÉJÀ connus.
## ⚠️ LE JET EST UNE CARACTÉRISTIQUE, PAS UNE ATTAQUE : la 5e demande un « ability check using your spellcasting
## ability », donc `bonus_du_jet` est le modificateur SEUL, plus le « dispel check » (voir
## FicheEntite.bonus_de_levee).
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


## La phrase d'un état qui RÉSISTE. Elle dit le jet ET la difficulté, et c'est tout ce que le joueur peut
## vérifier : sans elle, une levée qui échoue en partie resterait muette, et il croirait à un oubli du jeu.
func _refus_de_la_levee(etat: Dictionary, total: int, dd: int) -> String:
	return "%s résiste à la levée (%d contre %d)" % [str(etat.get("nom", "Un état")), total, dd]


## Les catégories d'une entrée d'état : celle de son ÉTAT au catalogue (`Statut.categorie`, écrite par
## l'auteur), plus celle de son GENRE quand il en a un qui se nomme — un effet CURSE est
## `GameConstants.CATEGORIE_CURSE`, ce qui laisse « lever les malédictions » s'écrire comme avant.
func _categories_de_l_etat(etat: Dictionary) -> PackedStringArray:
	var categories := PackedStringArray()
	var statut := Statuts.get_statut(str(etat.get("statut", "")))
	if statut != null and not statut.categorie.is_empty():
		categories.append(statut.categorie)
	var effet: EffetCapacite = etat.get("effet")
	if effet != null:
		# ⭐⭐⭐⭐⭐ LA CATÉGORIE QUE L'EFFET NOMME LUI-MÊME (26 déc. 2026 — question de l'auteur : « un effet qui
		# n'applique pas un statut mais applique juste un effet comme "protection_magique", "immunité", etc…
		# Comment lui attribuer une catégorie de dispel ? »). C'est la réponse, et voici pourquoi elle est là :
		# une protection ou une immunité POSÉE PAR UN SORT n'a aucun état du catalogue (`statut` est vide), donc
		# aucune `Statut.categorie` à lire ; et son GENRE, juste en dessous, dit seulement « renfort », « malédiction »…
		# — jamais « protection magique ». L'effet écrit donc la sienne, et elle se lit ICI, à la même place que
		# celle d'un état du catalogue : c'est la même question (« à quelle famille appartiens-tu ? »).
		var nommee := effet.categorie_de_levee.strip_edges()
		if not nommee.is_empty():
			categories.append(nommee)
		var categorie := GameConstants.get_categorie_du_genre(effet.type)
		if not categorie.is_empty():
			categories.append(categorie)
	return categories


## Vrai si l'état échappe à CETTE levée-là. Quatre raisons, et une seule question : « ce que je porte
## dit-il NON, ou dit-il « nomme-moi » ? »
##   • son EFFET est marqué `dispellable = false` — c'est le cas des PALIERS DE FATIGUE : marcher use,
##     et aucun sort ne rend le repos (demande de l'auteur, 8 déc. 2026) ;
##   • son ÉTAT au catalogue l'est aussi (`Statut.dispellable = false`) ;
##   • il est RÉSERVÉ AUX MORTS (`reserve_aux_morts` — un mort ne se dissipe pas, et la sentinelle
##     `all-status_alive` s'appuie déjà dessus pour les remèdes) ;
##   • ⭐⭐⭐ OU IL EXIGE QU'ON LE NOMME (le cran du milieu, 16 déc. 2026) : `dispellable_seulement_si_nomme`
##     accepte d'être levé, mais SEULEMENT par une levée qui annonce une de ses catégories. Un Dispel
##     universel ne peut pas le nommer — c'est même sa définition — donc il échappe. C'est ce qui
##     laisse une potion rare réparer un Drain de niveau sans qu'un « Dispel Magic » efface la perte
##     d'un revers de main.
## ⚠️ « Réservé » reste le mot du projet pour « ce qui ne se lève pas », d'où le nom.
##
## `categories` est ce que la levée SAIT PRENDRE, vide pour une universelle : c'est exactement le
## paramètre que `dissiper_les_etats` reçoit, et il est transmis tel quel.
##
## ⭐⭐⭐⭐⭐ `statuts_nommes` EST LA SECONDE FAÇON DE NOMMER, ET LA PLUS PRÉCISE (26 déc. 2026) : les identifiants d'états
## que la levée annonce elle-même. Un état nommé ne peut plus exiger qu'on le nomme — c'est déjà fait — donc
## `dispellable_seulement_si_nomme` cède devant lui. ⚠️ Mais « ne me lève JAMAIS » reste un refus, et il passe AVANT :
## un `dispellable = false` et un état réservé aux morts échappent même à une levée qui les nomme.
func _etat_echappe_a_la_levee(etat: Dictionary, categories: PackedStringArray,
		statuts_nommes: PackedStringArray = PackedStringArray()) -> bool:
	var effet: EffetCapacite = etat.get("effet")
	if effet != null and not effet.dispellable:
		return true
	var statut := Statuts.get_statut(str(etat.get("statut", "")))
	if statut == null:
		# ⚠️ Un état fabriqué en code (aucune entrée au catalogue) : son effet a déjà parlé, et il n'a
		# ni catégorie ni condition à opposer.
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


## ⭐ LA LEVÉE DES MALÉDICTIONS D'OBJETS : c'est l'AUTRE FACE du « Remove Curse » — un objet maudit
## (`FicheItem.est_maudit`) colle aux mains de son porteur et refuse d'être retiré (voir
## desequiper). Le temple l'en délivre : l'objet RESTE en place, mais redevient retirable.
##
## Elle couvre l'ÉQUIPEMENT ET LE SAC, et ne dit qu'une fois ce qu'elle a levé (un même objet peut
## traîner des deux côtés). Rend les phrases du journal — vide s'il n'y avait rien à lever.
func lever_les_maledictions_d_objets() -> Array[String]:
	var logs: Array[String] = []
	var deja_vus := {}
	for objet in _tous_les_objets():
		var item: FicheItem = objet
		if item == null or not item.est_maudit or deja_vus.has(item.get_instance_id()):
			continue
		deja_vus[item.get_instance_id()] = true
		item.est_maudit = false
		logs.append("%s n'est plus maudit : « %s » peut enfin être retiré." % [nom, item.get_nom_affiche()])
	return logs


## Tous les objets que la fiche porte, équipement et sac mêlés.
func _tous_les_objets() -> Array:
	var liste: Array = inventaire.duplicate()
	liste.append_array(equipement.values())
	return liste


## Repos selon une QUALITÉ DE SERVICE (voir Repos.get_qualites()) : les PV et les MP (au JET ou au
## POURCENTAGE, selon le RÉGLAGE DE LA PARTIE — voir Repos.get_type_de_repos), le SP, les
## emplacements de sorts jusqu'au niveau que la qualité annonce, les usages limités et la fatigue
## dépendent d'elle. C'est ici, et nulle part ailleurs, que le repos s'écrit.
##
## ⚠️⭐⭐ LE REPOS NE SOIGNE NI LES ÉTATS NI LA MORT (règle de l'auteur) : il ne retire AUCUN état de la
## fiche, et il ne relève JAMAIS un tombé (0 PV), quelle que soit la qualité. Ce qui guérit une
## maladie, un poison ou une malédiction, c'est le TEMPLE ; ce qui relève un mort, c'est la
## résurrection (voir ServicesDuTemple). Le repos, lui, ne rend que des RESSOURCES.
## Renvoie les phrases à écrire dans le journal.
func se_reposer_selon(qualite: QualiteRepos) -> Array[String]:
	var logs: Array[String] = []
	if qualite == null:
		return logs

	# ⭐ LE JOUR QUI PASSE REGARDE AUSSI LES POUVOIRS OCTROYÉS : certains objets se regagnent des
	# charges au repos, d'une valeur aléatoire par jour (voir recharger_pouvoirs_octroyes).
	logs.append_array(recharger_pouvoirs_octroyes())

	# DORMIR AUTORISE LA MONTÉE quand la PARTIE le demande (mode REPOS — voir GameConstants.ModeMontee
	# et a_l_autorisation_de_monter) : l'XP peut s'accumuler pendant des jours de donjon, mais un
	# niveau se prend en se couchant. En mode IMMEDIATE, ce drapeau ne sert à rien.
	montee_autorisee = true

	# ⭐ UN REPOS REMBOURSE LES EMPRUNTS : c'est la même échéance, appliquée d'un coup — une nuit ne
	# rend pas définitif ce qui n'était que prêté. Le remboursement passe AVANT les soins, si bien
	# qu'un personnage que l'échéance ramène à zéro est ensuite relevé (ou pas) par la qualité du
	# repos, exactement comme un tombé.
	logs.append_array(rembourser_les_pv_temporaires(false))

	# ⚠️⭐ UN TOMBÉ (0 PV) NE SE RELÈVE PAS EN DORMANT, ET AUCUNE QUALITÉ NE LE FAIT PLUS : on ne le
	# relève qu'au temple, par une résurrection. On le DIT, sans quoi la nuit se paierait sans rien
	# faire — et le joueur chercherait pourquoi son héros ne se réveille pas.
	if pv_actuels <= 0:
		logs.append("%s reste sans connaissance : le repos ne relève pas les tombés." % nom)
	elif pv_actuels < get_pv_max_totale():
		# Le maximum MODIFIÉ (un don « +10 PV »), jamais le champ : un personnage qui reçoit des
		# PV maximum les remplit en se reposant.
		var rendus := _repos_rendu(pv_actuels, get_pv_max_totale(), qualite)
		if rendus > 0:
			pv_actuels += rendus
			logs.append("%s récupère %d PV (%d/%d)." % [nom, rendus, pv_actuels, get_pv_max_totale()])

	if get_mp_max_totale() > 0:
		var mp_rendus := _repos_rendu(mp_actuels, get_mp_max_totale(), qualite)
		if mp_rendus > 0:
			mp_actuels += mp_rendus
			logs.append("%s récupère %d %s (%d/%d)." % [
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
			logs.append("%s récupère %d %s (%d/%d)." % [
				nom, sp_rendus, GameConstants.get_nom_reserve_sp(), sp_actuels, get_sp_max_totale(),
			])

	# ⭐⭐⭐ LA PRÉPARATION ÉCRITE PENDANT LA JOURNÉE S'APPLIQUE ICI, ET NULLE PART AILLEURS (demande de
	# l'auteur, 10 déc. 2026 : « ils ne devraient l'être qu'à mon prochain repos »). C'est le moment qui la
	# rend vraie : à partir d'ici, `est_memorise` répond sur la nouvelle liste.
	# ⚠️ AVANT LES EMPLACEMENTS, et ce n'est pas indifférent : le joueur doit lire ce qu'il préparera ET
	# retrouver ses emplacements dans le même souffle — l'ordre du journal est celui de ses questions.
	logs.append_array(appliquer_la_preparation())

	# ⭐⭐⭐ LES EMPLACEMENTS DE SORTS : on rend ceux dont le NIVEAU ne dépasse pas `slots_max`
	# (-1 = tous les niveaux sans exception, 0 = aucun). Les sorts MÉMORISÉS, eux, viennent d'être mis à
	# jour juste au-dessus : c'est le REPOS qui applique la préparation écrite dans la journée, et une
	# liste qu'on n'a pas touchée ne bouge pas.
	if qualite.slots_max != 0 and not spell_slots_actuels.is_empty():
		var slots_rendus := false
		# ⚠️ L'index 0 EST le niveau 1 (la table n'a pas de niveau 0), et le maximum est le maximum
		# MODIFIÉ du niveau : un don qui ajoute un emplacement de niveau 3 en donne donc un de plus à
		# remplir ici (voir get_slots_max).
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
				"%s retrouve tous ses emplacements de sorts." % nom if qualite.slots_max < 0
				else "%s retrouve ses emplacements de sorts jusqu'au niveau %d." % [nom, qualite.slots_max]
			)

	if qualite.rend_usages:
		usages_jour.clear()
		usages_rencontre.clear()

	# ⚠️⭐⭐ ICI SE TROUVAIT LA DISSIPATION DES EFFETS DE LONGUE DURÉE — ELLE EST PARTIE. Règle de
	# l'auteur : « le repos ne soigne pas les états ni la mort ». Un effet de la sortie (bénédiction,
	# malédiction) court donc jusqu'à sa propre échéance, exactement comme une maladie, qui garde son
	# calendrier horaire ; ce qui l'enlève, c'est le TEMPLE (sacrements « malediction », « poison »,
	# « maladie », « resurrection » — voir ServicesDuTemple). Le repos n'a plus rien à y faire.

	# La fatigue : la nuit en efface une part (ratio_fatigue), puis le palier est remis à
	# jour — posé en un seul endroit, jamais cumulé (voir Fatigue.rafraichir).
	# ⭐ ET SANS ARRONDI : la part effacée est fine elle aussi, sinon la nuit rendrait au joueur ce
	# que le calcul lui a pris (un centième de point de fatigue compte autant qu'un pas).
	# ⚠️ EN d100, LA QUESTION NE SE POSE PAS : le système ignore la fatigue, et une valeur héritée
	# d'ailleurs n'a rien à raconter dans le journal (voir Fatigue.est_geree).
	if Fatigue.est_geree() and fatigue > 0.0 and qualite.ratio_fatigue > 0.0:
		fatigue = clampf(fatigue - fatigue * qualite.ratio_fatigue, 0.0, float(Fatigue.FATIGUE_MAX))
		logs.append("%s récupère de sa fatigue (%s)." % [nom, Fatigue.get_texte(fatigue)])
	Fatigue.rafraichir(self)

	return logs


## Repos : mana, SP, emplacements de sorts et usages quotidiens reviennent au
## maximum, et les effets de longue durée (qui tenaient toute la sortie) se dissipent.
## `soigner` est le raccourci historique : vrai = repos complet, faux = camp de fortune.
## Pour choisir un vrai service (dortoir, chambre, suite...), voir se_reposer_selon().
func se_reposer(soigner: bool = false) -> Array[String]:
	return se_reposer_selon(QualiteRepos.complete() if soigner else QualiteRepos.camp())


## Part des points manquants rendue par un repos, bornée à ce qui manque réellement
static func _repos_recuperer(actuel: int, maximum: int, ratio: float) -> int:
	if ratio <= 0.0 or actuel >= maximum:
		return 0
	return clampi(roundi((maximum - actuel) * ratio), 0, maximum - actuel)


## ⭐⭐⭐ CE QU'UNE NUIT REND DANS UNE RÉSERVE (les PV ou les MP) — C'EST ICI QUE LE RÉGLAGE DE LA
## PARTIE S'APPLIQUE, et nulle part ailleurs (voir Repos.get_type_de_repos) :
##   • ROLL    : un JET lu par DiceUtils (« 1 », « 1d8 », « 2d8 »…) auquel s'AJOUTE le modificateur de
##               CONSTITUTION du personnage (celui de la caractéristique totale du moment) ;
##   • PERCENT : une PART de ce qui manque.
##
## ⚠️ Le résultat est borné par ce qui MANQUE — on ne dépasse jamais le maximum — et il ne peut pas
## être négatif : un modificateur de Constitution négatif ne transforme pas une nuit en blessure, il
## la rend simplement sans effet. Une qualité qui rend TOUT (`rend_tout`) ignore le mode.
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
## ⚠️ LA RÈGLE VIT DANS `Formules.modificateur` ET NULLE PART AILLEURS : c'est elle que lit aussi le mot
## « MOD_CHA » d'une formule (10 déc. 2026), donc ce que la fiche affiche et ce qu'une formule calcule ne
## peuvent pas diverger d'un arrondi (9 doit donner −1, et non 0).
func get_modificateur(nom_stat: String) -> int:
	if nom_stat.is_empty():
		return 0
	return Formules.modificateur(get_stat_totale(nom_stat))

## Arme tenue en main. Une arme à deux mains occupe aussi la main droite (voir equiper_item)
func get_arme_equipee() -> FicheItem:
	var arme: FicheItem = equipement.get(GameConstants.SlotType.MAIN_D)
	# ⭐⭐⭐ UN BOUCLIER N'EST PAS UNE ARME, ET LA MAIN DROITE NE LE DIT PAS (16 déc. 2026, avec les deux
	# boucliers) : cette fonction rendait ce qu'elle trouvait, si bien qu'un bouclier à droite aurait frappé avec
	# les dés d'un bouclier. C'est exactement ce que `get_arme_secondaire` vérifie déjà pour la gauche — les deux
	# mains se lisent donc maintenant de la même façon.
	# ⚠️ SANS ARME, on frappe des DÉGÂTS NATURELS (voir attaquer_avec_arme) : ce n'est pas un refus, et c'est
	# `porte_deux_boucliers` qui dit, lui, quand la fiche a les deux mains prises par sa défense.
	if arme == null or not arme.est_une_arme():
		return null
	return arme


## ⭐⭐⭐ LES DEUX MAINS SONT-ELLES PRISES PAR DES BOUCLIERS ? (16 déc. 2026, règle du classeur : « en d100 on est
## capable normalement d'équiper deux boucliers (un dans chaque main) pour augmenter d'autant plus sa défense, en
## contrepartie l'attaque de base devient indisponible (bouton grisé) »).
##
## ⚠️⚠️ C'EST LA CONTREPARTIE DU PRIVILÈGE, et elle se lit d'un seul endroit : la fiche est derrière DEUX mains
## occupées par leur défense, donc il n'y a plus de bras pour frapper. Les écrans posent cette question-là pour
## éteindre leur bouton d'attaque (voir combat.gd::_regler_l_attaque_de et combat_tactical.gd) — aucun des deux
## ne recompte ce que les mains portent.
##
## ⚠️ Et ce n'est pas « aucune arme » : un héros aux mains vides frappe des poings (voir attaquer_avec_arme), un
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
## ⭐ `main_secondaire` LIT L'AUTRE MAIN (voir get_arme_secondaire) : l'attaque de la gauche suit la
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

## ⭐ LE MODIFICATEUR DE DÉGÂTS DE L'ARME, et c'est ICI que vivent les trois règles du d20 :
##   • une arme à UNE main ajoute UNE fois le modificateur de sa caractéristique ;
##   • tenue à DEUX mains — une arme à deux mains, ou une arme versatile pour laquelle la prise à
##     deux mains a été choisie —, elle l'ajoute UNE FOIS ET DEMIE (BONUS_DEGATS_DEUX_MAINS) ;
##   • la MAIN SECONDAIRE n'en ajoute que la MOITIÉ (BONUS_DEGATS_MAIN_SECONDAIRE) — et JAMAIS sur un
##     modificateur négatif, qui passe tel quel (voir le corps de la fonction).
## La majoration ne dégrade jamais un modificateur négatif : un personnage faible ne perd rien à
## tenir son arme à deux mains, ni à frapper de la main gauche.
##
## ⚠️⚠️ ET LA MAJORATION DE DEUX MAINS N'EST QUE POUR UNE ARME DE MÊLÉE — décision de l'auteur (10 déc. 2026 :
## « Corps à corps seulement »), prise sur deux fiches qui montraient +4 au lieu de +3. Le critère est
## `FicheItem.est_de_melange()` — la PROPRIÉTÉ « À distance », et rien d'autre — JAMAIS l'emplacement :
## `emplacement = DEUX_MAINS` dit « cet objet occupe les deux mains » (l'ÉQUIPEMENT), pas « prise à deux mains
## pour frapper » (les DÉGÂTS). Un ARC occupe les deux mains et se tire : il compte donc UNE fois sa Dextérité,
## comme une arme à une main.
func get_modificateur_degats_arme(main_secondaire: bool = false) -> int:
	var modificateur := get_modificateur_attaque(main_secondaire)
	if main_secondaire:
		# ⭐⭐⭐ UN MODIFICATEUR NÉGATIF PASSE TEL QUEL (décision de l'auteur, 10 déc. 2026 : « pour l'arrondi
		# si valeur négative on applique juste la valeur (pas de division dans ce cas !) »). La moitié ne
		# s'applique donc qu'à un BONUS : frapper de la main gauche n'aggrave pas le malus d'un personnage
		# faible — c'est exactement ce que la prise à deux mains fait déjà, quelques lignes plus bas.
		if modificateur < 0:
			return modificateur
		return floori(modificateur * GameConstants.BONUS_DEGATS_MAIN_SECONDAIRE)
	var arme := get_arme_equipee()
	if est_tenue_deux_mains() and arme != null and arme.est_de_melange():
		var majore := floori(modificateur * (1.0 + GameConstants.BONUS_DEGATS_DEUX_MAINS))
		modificateur = maxi(modificateur, majore)
	return modificateur

## LA MAÎTRISE DES ARMES — LES TROIS RÈGLES DE L'AUTEUR (25 déc. 2026), ET LE SEUL ENDROIT OÙ ELLES SE BRANCHENT.
##
## La question est toujours la même : **la classe de ce personnage connaît-elle une des FAMILLES de l'arme qu'il
## tient ?** (`FicheItem.d20_categories` — c'est l'auteur qui a tranché pour la famille : « par famille je pense que
## c'est le plus logique », et qui a voulu qu'une arme en porte PLUSIEURS avec un test en « OU » : « épée » + « martiale »
## se manie dès qu'on connaît l'une des deux). La réponse, elle, ne sert pas la même chose selon l'édition :
##
##   • 3e — la maîtrise n'est PAS une condition pour frapper, elle décide seulement de la MALADRESSE : l'arme inconnue
##     se manie à −4 (`GameConstants.MALUS_ARME_NON_MAITRISEE_EDITION_3`) ;
##   • 4e — l'arme CONNUE ajoute son PROPRE bonus de maîtrise (`FicheItem.bonus_maitrise_4e`, +2 ou +3, une donnée du
##     catalogue) ; une famille inconnue n'ajoute rien, et la 4e ne dit pas encore de malus (non tranché) ;
##   • 5e — la maîtrise est la CONDITION de son bonus : l'arme inconnue n'a pas le terme d'édition, et on le lui retire
##     ici même.
##
## ⚠️⚠️ CETTE PORTE EST ICI, ET PAS DANS `get_stat_totale("attaque")` — c'est la remarque de l'auteur, et elle est
## juste : ce total nourrit AUSSI l'attaque des SORTS (voir get_base_d_attaque et FicheCapacite.get_attaque_de_sort), et
## une boule de feu n'a que faire de la maîtrise des armes. La question ne se pose donc que sur une ATTAQUE D'ARME, et
## c'est bien le seul endroit où la règle pouvait vivre.
##
## ⚠️ SANS ARME, RIEN À REPROCHER : un héros aux mains nues frappe des poings, un monstre griffe — l'attaque NATURELLE
## n'est jamais pénalisée (et `maitrise_la_famille_d_arme` protège en plus une arme hors catégorie).
## ⚠️ ET LES MALUS SE CUMULENT : cet ajustement s'AJOUTE au jet, la pénalité de la main secondaire s'en RETIRE
## séparément (voir get_bonus_attaque_arme) — frapper de la gauche avec une arme inconnue paie les deux, comme l'auteur
## l'a demandé : « en 3e les malus sont cumulables ».
func get_ajustement_de_maitrise_de_l_arme(main_secondaire: bool = false) -> int:
	# Hors du d20, ni maîtrise ni terme d'édition : une fiche du d100 n'a rien à faire de cette règle.
	if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D20:
		return 0
	# ⚠️ `main_secondaire` LIT L'AUTRE MAIN, exactement comme la caractéristique de l'arme (voir
	# get_caracteristique_arme) : chacune des deux attaques est jugée sur l'arme qu'elle emploie.
	var arme := get_arme_secondaire() if main_secondaire else get_arme_equipee()
	if arme == null:
		return 0
	if maitrise_les_familles_d_une_arme(arme.d20_categories):
		# ⭐ La 4e est la seule édition où une arme CONNUE ajoute quelque chose ici (son propre bonus de maîtrise) :
		# la 3e et la 5e ne donnent rien à une arme connue — elles la laissent simplement tranquille.
		return arme.bonus_maitrise_4e if get_edition() == GameConstants.EditionD20.EDITION_4 else 0
	match get_edition():
		GameConstants.EditionD20.EDITION_5:
			# ⭐⭐ LE BONUS DE MAÎTRISE SE RETIRE, ET RIEN D'AUTRE : le terme de l'édition est DÉJÀ compté dans
			# get_stat_totale("attaque") (voir get_terme_edition), donc on rend son opposé. On lit le terme au lieu
			# d'écrire « -bonus_de_maîtrise » en clair : c'est le total qui décide, pas une seconde formule.
			return -get_terme_edition("attaque")
		GameConstants.EditionD20.EDITION_3:
			return GameConstants.MALUS_ARME_NON_MAITRISEE_EDITION_3
	return 0


## ⭐⭐⭐⭐⭐ LES FAMILLES D'ARMES QUE LA CLASSE DE CE PERSONNAGE SAIT MANIER — la liste FIGÉE de
## `DefinitionClasse.armes_maitrisees` (décision de l'auteur, 25 déc. 2026 : « sur la classe oui »), et rien d'autre.
##
## ⚠️⚠️ ELLE N'EST PLUS LA SEULE QUI DÉCIDE (25 déc. 2026) : depuis que la règle est « ce qu'un personnage sait manier,
## c'est l'UNION de sa RACE, de sa CLASSE et de ses DONS » (voir `maitrise_la_famille_d_arme`), une liste vide ne veut
## plus dire « toutes » mais « elle n'enseigne RIEN » — c'est l'union ENTIÈRE qui est vide qui veut dire « aucune arme ».
## ⭐ Et ce que ses effets lui enseignent vient par-dessus (voir juste en dessous).
func get_familles_d_armes_de_la_classe() -> Array[String]:
	var def_classe := get_definition_classe()
	if def_classe == null:
		return []
	return def_classe.armes_maitrisees.duplicate()


## ⭐⭐⭐⭐ LES FAMILLES QU'UN EFFET ENSEIGNE (demande de l'auteur, 25 déc. 2026 : « on passera par les capacités
## (dons) » pour ajouter une maîtrise — sa liste de classe étant, elle, figée).
##
## Ce que porte un DON, une capacité passive ou un ÉTAT dont l'effet vise `EffectTarget.MAITRISE_CATEGORIE_ARME` :
## les familles s'écrivent dans `EffetCapacite.categories`, avec les mots du catalogue.
##
## ⚠️ C'est le point d'accroche promis : un don qui enseigne « les armes d'hast » n'a besoin d'AUCUNE ligne de code
## de plus, et les trois éditions en profitent d'un coup (la 5e y gagne son bonus de maîtrise, la 3e perd son −4, la
## 4e touche le bonus de son arme).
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


## ⭐⭐⭐⭐ LES FAMILLES D'ARMES QUE LA RACE DE CE PERSONNAGE SAIT MANIER (25 déc. 2026 — demande de l'auteur : « une
## race enseigne aussi des familles d'armes (un elfe qui sait l'arc, un nain qui sait la hache) ? »).
##
## ⚠️ ELLE AJOUTE, ELLE NE LIMITE JAMAIS : la seule liste qui puisse RESTREINDRE est celle de la CLASSE (voir
## `maitrise_la_famille_d_arme`), et c'est pour ça que cette fonction n'a pas à connaître les garde-fous de l'autre.
func get_familles_d_armes_de_la_race() -> Array[String]:
	var def_race := get_definition_race()
	if def_race == null:
		return []
	return def_race.armes_maitrisees.duplicate()


## ⭐⭐⭐⭐⭐ LES FAMILLES D'ARMES QUE CE PERSONNAGE SAIT MANIER — LA question, posée une seule fois pour les trois
## éditions : ce que sa CLASSE déclare, PLUS ce que sa RACE lui a appris, PLUS ce que ses effets lui ont enseigné (les
## trois sources, et rien d'autre). ⚠️ La RACE est arrivée le 25 déc. 2026 (« c'est la même mécanique que la classe,
## avec l'union des deux ») : un elfe qui sait l'arc le sait quelle que soit sa classe, et cela ne retire rien.
##
## ⚠️⚠️ L'UNION, ET ELLE SEULE, DÉCIDE (règle de l'auteur, 25 déc. 2026 : « armes qu'un personnage sait manier = union
## (armes.race, armes.classe, armes.dons) : si l'union est vide, il ne sait manier aucune arme ») : les trois sources
## s'ADDITIONNENT, aucune ne retire rien, et c'est cette liste-là que lisent les écrans.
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
## ⭐⭐⭐⭐⭐ LA RÈGLE DE L'AUTEUR (25 déc. 2026) : « armes qu'un personnage sait manier = union (armes.race, armes.classe,
## armes.dons) : si l'union est vide, il ne sait manier aucune arme ».
##
## ⚠️⚠️ LES DEUX SEULES RÉPONSES « OUI », et ce ne sont pas des oublis :
##   • une famille VIDE — une arme hors catégorie, l'état de TOUT le catalogue aujourd'hui — n'est jamais reprochée : on
##     ne peut pas ne pas connaître une famille que l'arme ne déclare pas. ⭐ C'est ce qui fait que la nouvelle
##     convention NE CHANGE RIEN tant que les objets ne portent pas de famille, même avec des classes et des races
##     muettes : elles ne savent rien manier, mais leurs armes ne déclarent rien non plus (l'auteur : « avant de mettre
##     des types dans les objets il faut donner les maitrises aux classes et races dans un premier temps ») ;
##   • une famille que l'UNION des trois sources nomme (voir `get_familles_d_armes_maitrisees`).
##
## ⚠️ ON NE PASSE PAS PAR LE « vide veut dire toutes » DE `_la_liste_couvre_la_famille`, qui sert aux BONUS d'un effet
## (`get_bonus_par_categorie_d_arme`, où une liste vide vaut « toutes les armes ») : ici, une union vide veut dire
## « AUCUNE arme ». C'est la seule différence entre les deux lectures, et elle est voulue.
## ⚠️ La comparaison ignore la casse et les espaces autour, comme partout dans le projet pour des mots libres.
func maitrise_la_famille_d_arme(famille: String) -> bool:
	if famille.strip_edges().is_empty():
		return true
	# ⚠️⚠️ L'UNION VIDE EST UNE RÉPONSE, ET C'EST « NON » : ce n'est PAS le vide de `_la_liste_couvre_la_famille`, où il
	# veut dire « toutes ». On tranche donc AVANT de l'appeler, sans toucher à sa convention.
	var maitrisees := get_familles_d_armes_maitrisees()
	if maitrisees.is_empty():
		return false
	return _la_liste_couvre_la_famille(maitrisees, famille)


## ⭐⭐⭐⭐ LES FAMILLES D'UNE ARME SONT-ELLES MANIÉES ? — LE TEST EN « OU » DE L'AUTEUR (25 déc. 2026 : « on pourrait
## très bien en avoir plusieurs (ex "épée", "martiale") avec un test en "or" si tu maitrise l'une des catégories à
## laquelle appartient l'arme : ça permet de créer des groupements génériques »).
##
## Une arme peut donc porter PLUSIEURS familles (une épée « épée » + « martiale »), et il suffit d'en connaître UNE :
## c'est ce qui fait qu'un don « armes martiales » couvre la hache, l'épée et la masse d'un coup.
##
## ⚠️ UNE LISTE VIDE — une arme hors de toute famille, l'état des 357 armes du catalogue — RÉPOND « OUI » : on ne
## reproche jamais à un personnage de ne pas connaître une famille que son arme ne déclare pas. Et une liste où ne
## figurent que des mots vides est traitée comme vide, pour la même raison.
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


## ⭐⭐⭐⭐⭐ LES BONUS LIÉS À UNE FAMILLE D'ARMES (demande de l'auteur, 25 déc. 2026 : « les bonus liés également »).
##
## L'effet NOMME ses familles (`EffetCapacite.categories`) et porte sa VALEUR ; le bonus ne compte que si l'arme
## tenue est de l'une d'elles — une liste VIDE vaut « toutes les armes ». C'est le patron de
## `ReglesD20.bonus_de_sauvegarde_contre` : la CIBLE de l'effet dit ce qu'on additionne, sa liste de mots dit QUAND.
##
## ⚠️⚠️ AUCUN DE CES BONUS N'ENTRE DANS `get_stat_totale` : leur valeur dépend de l'arme qu'on tient, donc un total
## ne peut pas la porter — l'attaque des SORTS en profiterait d'un bonus d'épée. Les deux appelants sont l'attaque
## d'arme (`get_bonus_attaque_arme`) et les dégâts d'arme (`attaquer_avec_arme`), et il n'y en aura pas d'autre.
##
## ⚠️ SANS ARME EN MAIN, RIEN : ni les poings d'un héros ni la griffe d'un monstre n'ont de famille — ce qu'on veut
## dire alors s'écrit avec la cible `DEGATS`, qui existe déjà.
## ⚠️ Le cumul suit la règle de tout le projet (un don s'ajoute, un état prend la place) — voir _se_cumule.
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


## ⭐ LE BONUS À L'ATTAQUE DES ARMES D'UNE FAMILLE : « +1 aux jets d'attaque avec une épée ». Il s'AJOUTE au jet de
## l'arme, et à lui seul (voir get_bonus_par_categorie_d_arme).
func get_bonus_d_attaque_par_categorie_d_arme(main_secondaire: bool = false) -> int:
	return get_bonus_par_categorie_d_arme(GameConstants.EffectTarget.ATTAQUE_CATEGORIE_ARME, main_secondaire)


## ⭐ LE BONUS AUX DÉGÂTS DES ARMES D'UNE FAMILLE : le pendant du précédent, lu par `attaquer_avec_arme` — les sorts
## et les attaques naturelles ne le voient jamais.
func get_bonus_de_degats_par_categorie_d_arme(main_secondaire: bool = false) -> int:
	return get_bonus_par_categorie_d_arme(GameConstants.EffectTarget.DEGATS_CATEGORIE_ARME, main_secondaire)


## CETTE LISTE DE FAMILLES COUVRE-T-ELLE CELLE DE L'ARME ? Une liste VIDE vaut « toutes » (la convention de
## `SAUVEGARDES_CONTRE_TYPES`), et la comparaison ignore la casse et les espaces autour — comme `_types_communs` le
## fait pour les types, et comme le veut tout le projet pour des mots libres.
static func _la_liste_couvre_la_famille(familles: Array[String], famille: String) -> bool:
	if familles.is_empty():
		return true
	var cherchee := famille.strip_edges().to_lower()
	for mot in familles:
		if str(mot).strip_edges().to_lower() == cherchee:
			return true
	return false


## LES DEUX LISTES ONT-ELLES UNE FAMILLE EN COMMUN ? — la question des BONUS (« cette arme est-elle de la famille
## que l'effet nomme ? »), et la même mécanique que partout ailleurs pour des mots libres.
##
##   • une liste d'EFFET VIDE veut dire « toutes les armes » (la convention de `SAUVEGARDES_CONTRE_TYPES`) → vrai, quelle
##     que soit l'arme ;
##   • une liste d'ARME VIDE (aucune famille déclarée) n'a rien à croiser : l'effet ne s'applique pas — à moins qu'il ne
##     nomme rien, et c'est le cas du dessus ;
##   • sinon, UNE seule famille commune suffit, et la comparaison ignore la casse et les espaces autour.
static func _les_listes_se_croisent(familles_de_l_effet: Array[String], familles_de_l_arme: Array[String]) -> bool:
	if familles_de_l_effet.is_empty():
		return true
	for famille in familles_de_l_arme:
		if _la_liste_couvre_la_famille(familles_de_l_effet, famille):
			return true
	return false


## Bonus total pour toucher : bonus d'attaque (fiche + équipement + états) + caractéristique de
## l'arme. `main_secondaire` lit l'arme de la GAUCHE : le jet de la main secondaire suit la
## caractéristique de SON arme, à sa valeur pleine — c'est aux DÉGÂTS que la moitié s'applique (voir
## get_modificateur_degats_arme).
## ⭐⭐⭐ LA PÉNALITÉ DE LA MAIN SECONDAIRE ENTRE DANS CE TOTAL (18 déc. 2026, demande de l'auteur) : elle est
## SOUSTRAITE du seul jet de la GAUCHE, et vaut 0 par défaut — donc rien ne bouge tant que rien ne l'écrit.
## C'est une statistique comme les autres, si bien qu'un don peut la RÉDUIRE (une valeur négative l'inverse en
## bonus) : c'est ainsi qu'on améliore ce style de combat, sans une ligne de code de plus.
##
## ⭐⭐⭐⭐ ET LA MAÎTRISE DES ARMES ENTRE ICI AUSSI (25 déc. 2026) : c'est le SEUL ajout de cette fonction, et il est
## séparé des deux autres termes parce que c'est une troisième raison de toucher moins bien — l'arme que la classe
## ne connaît pas (voir get_ajustement_de_maitrise_de_l_arme). ⚠️ Les deux malus s'ADDITIONNENT, ils ne se
## remplacent pas.
##
## ⭐⭐⭐⭐⭐ ET LES BONUS LIÉS À UNE FAMILLE, EUX AUSSI (25 déc. 2026, demande de l'auteur) : un don ou un état qui
## vise `ATTAQUE_CATEGORIE_ARME` ajoute sa valeur quand l'arme tenue est d'une des familles qu'il nomme — « +1 aux
## jets d'attaque avec une épée » (voir get_bonus_par_categorie_d_arme). ⚠️ IL EST ICI, ET PAS DANS LA STATISTIQUE
## « attaque » : c'est ce qui garantit qu'un bonus d'épée ne profite pas à une boule de feu.
##
## ⚠️ Les DÉGÂTS ont leur propre règle (voir get_modificateur_degats_arme, et BONUS_DEGATS_MAIN_SECONDAIRE) :
## c'est bien la TOUCHE que celle-ci corrige, pas l'appui du coup. Les deux bonus de famille, eux, se répondent :
## `DEGATS_CATEGORIE_ARME` est lu par attaquer_avec_arme.
func get_bonus_attaque_arme(main_secondaire: bool = false) -> int:
	var bonus := get_stat_totale("attaque") + get_modificateur_attaque(main_secondaire)
	bonus += get_ajustement_de_maitrise_de_l_arme(main_secondaire)
	bonus += get_bonus_d_attaque_par_categorie_d_arme(main_secondaire)
	if main_secondaire:
		bonus -= get_stat_totale("penalite_main_secondaire")
	return bonus

## Vrai si l'arme est utilisée à deux mains : arme à deux mains, ou arme versatile
## pour laquelle la prise à deux mains a été choisie (voir definir_tenue_deux_mains)
## ⚠️ C'est une question d'EMPOIS, pas de dégâts : la majoration de dégâts demande EN PLUS que l'arme soit de
## mêlée (voir get_modificateur_degats_arme). Un arc se tient bien à deux mains, mais ne frappe pas de près.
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

## ⭐ L'ARME DE LA MAIN SECONDAIRE : l'arme portée à GAUCHE (voir FicheItem.peut_aller_dans — au d20
## une arme LÉGÈRE, en d100 n'importe quelle arme à une main). Un bouclier n'en est pas une : il
## protège, il ne frappe pas. Nulle quand la gauche est vide.
func get_arme_secondaire() -> FicheItem:
	var arme: FicheItem = equipement.get(GameConstants.SlotType.MAIN_G)
	if arme == null or not arme.est_une_arme():
		return null
	return arme


## ⭐ LE NOMBRE D'ATTAQUES DE LA MAIN SECONDAIRE : une par défaut, pour qui tient une arme dans chaque
## main — et c'est `attaques_main_secondaire` qui le dit, donc un DON peut en offrir d'autres (il s'y
## ajoute comme à n'importe quelle statistique, voir EffectTarget.ATTAQUES_MAIN_SECONDAIRE).
##
## ZÉRO dans trois cas, et ils comptent :
##   • la droite ne tient RIEN (frapper de la seule gauche n'est pas un combat à deux armes) ;
##   • la gauche ne tient pas d'ARME (un bouclier protège, il ne frappe pas) ;
##   • le jeu est en d100 — là, une deuxième arme n'ajoute pas d'attaque, elle ajoute à l'ATTAQUE
##     (donc aux dégâts), et c'est déjà ce que fait l'équipement.
func get_attaques_de_la_main_secondaire() -> int:
	if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D20:
		return 0
	if get_arme_equipee() == null or get_arme_secondaire() == null:
		return 0
	return maxi(1, get_stat_totale("attaques_main_secondaire"))


## ⭐ LE BONUS AUX DÉGÂTS, APPLIQUÉ UNE SEULE FOIS POUR TOUT LE JEU : c'est ICI — et nulle part
## ailleurs — que la créature ajoute son `bonus_degats` à ce qu'elle inflige. Les deux méthodes
## passent par là (le coup d'arme, voir attaquer_avec_arme ; les sorts, voir combat.gd), donc une
## « Bénédiction » qui vise `EffectTarget.DEGATS` vaut pour les deux, et les deux ne peuvent pas
## diverger.
##
## ⚠️ Il ne s'applique qu'aux DÉGÂTS : un soin, un drainage de mana ou un effet qui retire des
## points ailleurs n'en profitent pas — un bonus aux dégâts n'est pas un bonus à tout.
##
## ⚠️ Le paramètre ne s'appelle PAS `degats` : la fiche a un champ de ce nom (ses dégâts naturels),
## et Godot signale alors un masquage.
##
## ⭐⭐⭐⭐⭐ LA CIBLE EST FACULTATIVE (13 janv. 2027) : quand on la connaît, les bonus d'objet « contre un type
## d'entité » (`bonus_degats_contre_type`) s'ajoutent ici, au même titre que `bonus_degats`. C'est le chemin des sorts
## et des effets (`ApplicationEffets`) ; le coup d'arme, lui, les reçoit déjà par `BonusConditionnels.du_coup` — sans
## cible, rien ne change pour les appelants qui ne la connaissent pas (un aperçu de fiche, un calcul de valeur seul).
func degats_augmentes(montant: int, cible: FicheEntite = null) -> int:
	var bonus := get_stat_totale("degats")
	if cible != null:
		bonus += get_bonus_de_degats_contre_type(cible.type_entite)
	return maxi(0, montant + bonus)


## ⭐ LA VALEUR D'UN EFFET QU'ELLE LANCE : ses dés (avec ses deux croissances, voir
## EffetCapacite.formule_effective), PLUS le modificateur de la caractéristique que l'effet déclare
## dans `stat_effet`. C'est ce qui écrit « 1d6 + Force » : l'effet porte « 1d6 », la caractéristique
## porte le reste — et le total suit donc les renforts, la fatigue et l'équipement du lanceur au lieu
## d'être figé dans la formule.
##
## ⚠️ Le MODIFICATEUR, pas la caractéristique : un effet qui ajouterait la Force entière (18) ferait
## trois fois les dégâts d'un coup d'épée, qui n'en ajoute que +4. C'est la même lecture que
## `stat_source` (le moine et sa Sagesse, voir _valeur_de_don).
## ⚠️ Rien à voir avec `degats_augmentes` : celui-là ajoute le BONUS AUX DÉGÂTS de la créature
## (un état, une arme magique) et ne concerne que des dégâts. Ici c'est la valeur de l'effet, quel
## qu'il soit — un soin qui lit la Sagesse de son lanceur passe par le même chemin.
## ⚠️ NONE (le défaut) ne change RIEN : c'est la formule seule, comme avant.
## ⚠️ `niveau_de_l_effet` et non `niveau_effet` : ce dernier est le CHAMP de cette classe (l'attaque
## naturelle du monstre), et un paramètre qui porte le nom d'un champ le masque — Godot le signale, et
## c'est le genre de bruit qui finit par cacher une vraie erreur.
func valeur_d_un_effet(effet: EffetCapacite, niveau_lanceur: int = 0, slots_en_plus: int = 0,
		niveau_de_l_effet: int = 0) -> int:
	if effet == null:
		return 0
	# ⭐⭐⭐ LE MÊME VOCABULAIRE QUE LES DONS (10 déc. 2026) : « niveau », « demi_niveau », une
	# caractéristique (« CHA ») et son modificateur (« MOD_CHA ») se lisent ici aussi — l'appelant a le
	# personnage sous la main, et c'est le LANCEUR, donc c'est de lui qu'il s'agit.
	# ⚠️ La formule est déjà composée (`formule_effective` a ajouté ses paliers de niveau et
	# d'emplacement) : il ne reste qu'à remplacer les mots, et rien ne bouge pour une formule qui n'en
	# porte aucun — c'est le cas de tout ce qui existe aujourd'hui.
	var formule := effet.formule_effective(niveau_lanceur, slots_en_plus, niveau_de_l_effet)
	var stats: Dictionary = {}
	if Formules.a_un_mot_de_stat(formule):
		stats = get_caracteristiques_pour_formule()
	var valeur := DiceUtils.get_value(Formules.avec_niveau(formule, niveau_lanceur, stats))
	# ⭐⭐ LA CARACTÉRISTIQUE QUI S'AJOUTE : celle que l'effet NOMME (`stat_effet`, le cas particulier
	# — « 1d6 + Force »), sinon celle de la CLASSE du lanceur quand l'effet le demande
	# (`ajoute_l_incantation`). C'est la même cascade que le DD (voir EffetCapacite.get_dd) : le
	# spécifique l'emporte sur le général, et le cas normal — un mage qui ajoute son Intelligence à
	# ses sorts — n'a rien à écrire.
	var caracteristique := effet.stat_effet
	if caracteristique == GameConstants.Abilities.NONE and effet.ajoute_l_incantation:
		caracteristique = get_caracteristique_incantation()
	if caracteristique == GameConstants.Abilities.NONE:
		return maxi(0, valeur)
	var nom_source := nom_stat_pour_ability(caracteristique)
	if nom_source.is_empty():
		return maxi(0, valeur)
	return maxi(0, valeur + get_modificateur(nom_source))


## ⭐⭐⭐ LES DÉGÂTS DE L'ARME TENUE, EN DEUX MORCEAUX — LE DÉ, ET LE BONUS TOTAL QUI S'Y AJOUTE.
##
## C'est ce que la fiche de personnage écrit (« Arme : 1d8 +3 », voir PopupFichePerso) et c'est EXACTEMENT ce
## que `attaquer_avec_arme` infligera : la formule vient des dés de l'arme (`effet_value`, précisément ce que
## `lancer_effet` jette), et le bonus réunit le modificateur de la caractéristique de l'arme — une fois, une
## fois et demie à deux mains, la moitié en main secondaire (voir get_modificateur_degats_arme) — et le BONUS AUX
## DÉGÂTS de la créature (`get_stat_totale("degats")`, la même porte que les sorts).
##
## ⚠️ SANS ARME, la main droite frappe ses dégâts NATURELS : la formule est celle de la fiche (`degats`, par
## exemple « 1d6+2 » pour un gobelin) et AUCUNE caractéristique ne s'y ajoute — c'est la règle du coup naturel,
## et l'afficher autrement ferait mentir la fiche. La main secondaire, elle, n'existe pas sans arme (voir
## get_attaques_de_la_main_secondaire) : elle rend une formule vide, et l'appelant n'écrit rien.
##
## ⚠️ Ce ne sont pas les dégâts d'un coup donné : un coup porté DEPUIS LA CACHETTE est doublé (voir
## `Discretion.multiplier_les_degats`) et un coup ne fait jamais moins de 1 point. La fiche annonce la
## fourchette NORMALE — c'est une statistique, pas un jet.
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


## ⭐⭐⭐ L'ÉLÉMENT DE L'ATTAQUE DE BASE, SANS RIEN LANCER (21 déc. 2026) : le type de l'ARME TENUE, ou celui de la
## créature quand elle frappe à mains nues. C'est la SEULE lecture de ce type, et `attaquer_avec_arme` la partage —
## sans quoi deux appels pourraient répondre deux choses différentes.
##
## ⚠️ `main_secondaire` DÉSIGNE LA MAIN QUI FRAPPE, et elle compte : une attaque de la main gauche prend le type DE SA
## DAGUE, jamais celui de la main droite. ⚠️⚠️ C'est mesuré, pas supposé : écrit d'abord sans ce paramètre, cette
## porte faisait frapper la main gauche avec le type de la droite — et `Tests/test_attaque_arme.gd` l'a vu tout de
## suite (« le type de dégâts de la dague, attendu 1, obtenu 0 »).
##
## ⚠️⚠️ ELLE EXISTE PARCE QUE `attaquer_avec_arme` LANCE LES DÉS (`arme.lancer_effet()` et `DiceUtils.get_value`) :
## demander l'élément d'un coup ne doit pas jeter les dégâts. Un APERÇU qui passerait par l'autre porte décalerait
## tous les jets du combat, et le joueur rejouerait sa partie autrement. ⚠️ Le plateau tactique connaît déjà ce piège
## pour la PORTÉE (voir `CombatTactique._portee_de`, qui lit `get_arme_equipee` pour la même raison).
func get_type_de_l_attaque_de_base(main_secondaire: bool = false) -> GameConstants.TypeDegats:
	var arme := get_arme_secondaire() if main_secondaire else get_arme_equipee()
	return arme.effet_type if arme != null else type_effet


## ⭐⭐⭐⭐⭐ LA CATÉGORIE DE L'ATTAQUE DE BASE, SANS RIEN LANCER (7 janv. 2027) : celle de l'ARME TENUE, ou « AUCUN »
## quand la créature frappe à mains nues. C'est la demande de l'auteur, ses mots : « une arme ne produit pas
## forcément un effet, elle peut juste être une arme, on a besoin de sa catégorie dans tous les cas ».
##
## ⚠️⚠️ ELLE EXISTE POUR LA MÊME RAISON QUE `get_type_de_l_attaque_de_base`, JUSTE AU-DESSUS : `attaquer_avec_arme`
## LANCE LES DÉS, et demander la catégorie d'un coup ne doit pas jeter ses dégâts. La résolution, l'aperçu et l'IA
## passent donc par ici.
## ⚠️ `main_secondaire` DÉSIGNE LA MAIN QUI FRAPPE : l'attaque de la main gauche prend la catégorie DE SA DAGUE,
## jamais celle de la main droite.
## ⚠️ Le coup d'ARME ne se confond pas avec la CAPACITÉ qu'on lance : voir `categorie_de_l_attaque`, qui choisit
## entre les deux.
func get_categorie_de_l_attaque_de_base(main_secondaire: bool = false) -> GameConstants.Rarete:
	var arme := get_arme_secondaire() if main_secondaire else get_arme_equipee()
	return arme.rarete if arme != null else GameConstants.Rarete.AUCUN


## ⭐⭐⭐⭐⭐ LA MATIÈRE DE L'ATTAQUE DE BASE, SANS RIEN LANCER (10 janv. 2027) : celle de l'ARME TENUE (une épée
## ARGENTÉE), ou « AUCUNE » quand la créature frappe à mains nues. C'est le pendant EXACT de
## `get_categorie_de_l_attaque_de_base` — même porte, même prudence : `attaquer_avec_arme` LANCE LES DÉS, et demander
## la matière d'un coup ne doit pas jeter ses dégâts.
## ⚠️ `main_secondaire` DÉSIGNE LA MAIN QUI FRAPPE : l'attaque de la main gauche prend la matière DE SA DAGUE, jamais
## celle de la main droite.
func get_matiere_de_l_attaque_de_base(main_secondaire: bool = false) -> GameConstants.Matiere:
	var arme := get_arme_secondaire() if main_secondaire else get_arme_equipee()
	return arme.matiere if arme != null else GameConstants.Matiere.AUCUNE


## ⭐⭐⭐⭐⭐ LA CATÉGORIE DE CE QUI FRAPPE, VUE DEPUIS CETTE FICHE — c'est LA question du combat, et la seule : la
## catégorie de la CAPACITÉ quand elle en lance une (`FicheCapacite.rarete`, le sort), celle de SON ARME sinon (un
## coup d'arme n'a pas de capacité). Elle descend ensuite jusqu'aux protections de la cible, qui seules savent si
## elle les traverse — voir `GameConstants.rarete_perce`, `FicheEntite.get_resistance_totale` et
## `est_immunise_au_type_de_degats`.
##
## ⚠️⚠️ « AUCUN » (le défaut) VEUT DIRE « CETTE SOURCE NE SE PRONONCE PAS » : elle ne perce alors RIEN, quelle que
## soit la protection en face — c'est la règle des deux côtés, et c'est elle qui garantit que rien du jeu d'aujourd'hui
## ne change tant que l'auteur ne remplit pas les catégories.
func categorie_de_l_attaque(capacite: FicheCapacite = null) -> GameConstants.Rarete:
	if capacite != null:
		return capacite.rarete
	return get_categorie_de_l_attaque_de_base()


## ⭐⭐⭐⭐⭐ LA MATIÈRE DE CE QUI FRAPPE, VUE DEPUIS CETTE FICHE (10 janv. 2027) : le pendant de `categorie_de_l_attaque`
## pour le second axe — la matière de la CAPACITÉ quand elle en lance une (`FicheCapacite.matiere`, le trait d'un
## monstre), celle de SON ARME sinon (`FicheItem.matiere`). Elle descend jusqu'aux protections de la cible, qui seules
## savent si elle les traverse (voir `GameConstants.matiere_perce` et `GameConstants.protection_percee`).
## ⚠️⚠️ « AUCUNE » (le défaut) VEUT DIRE « CETTE SOURCE NE SE PRONONCE PAS » : elle ne perce alors aucune protection
## qui nomme une matière, et rien du jeu d'aujourd'hui ne change.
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
		# Dégâts = dés de l'objet (effet_value) + modificateur de sa caractéristique
		# (effet_ability, finesse, prise à deux mains et main secondaire comprises)
		# ⭐ + LE BONUS AUX DÉGÂTS de la créature — un état (« Bénédiction »), un don, une arme
		# magique — appliqué par degats_augmentes, le même point de passage que les sorts.
		# ⭐⭐⭐⭐ + LE BONUS DE LA FAMILLE DE CETTE ARME (25 déc. 2026, demande de l'auteur : « les bonus liés
		# également ») : « +2 aux dégâts avec une hache » ne compte QUE sur une hache, et il se lit ici — donc
		# JAMAIS sur une attaque naturelle (voir get_bonus_par_categorie_d_arme). Le bonus aux dégâts général, lui,
		# reste dans degats_augmentes, à sa place.
		var damage := degats_augmentes(
			arme.lancer_effet() + get_modificateur_degats_arme(main_secondaire)
				+ get_bonus_de_degats_par_categorie_d_arme(main_secondaire)
		)
		return {
			# ⭐⭐⭐ UN COUP PORTÉ DEPUIS LA CACHETTE EST DOUBLÉ (voir Discretion) : la fonction rend les
			# dégâts tels quels quand on n'est pas caché, il n'y a donc rien à vérifier ici.
			"degats": max(1, Discretion.multiplier_les_degats(self, damage)),
			"type": get_type_de_l_attaque_de_base(main_secondaire),
			# ⭐⭐⭐⭐⭐ LA CATÉGORIE DE L'ARME PART AVEC LE COUP (7 janv. 2027) : c'est elle qui traverse une
			# protection d'un type de dégâts inférieur (voir GameConstants.rarete_perce), et elle se lit ici sans
			# rien lancer — la MÊME porte que le type, juste au-dessus.
			"rarete": get_categorie_de_l_attaque_de_base(main_secondaire),
			# ⭐⭐⭐⭐⭐ ET SA MATIÈRE AVEC (10 janv. 2027) : une lame d'argent perce ce que la magie ne perce pas, et
			# c'est la matière de l'arme qui le dit — même porte que la rareté, sans rien lancer.
			"matiere": get_matiere_de_l_attaque_de_base(main_secondaire),
			"portee": arme.portee
		}
	else:
		# Utilise les dégâts naturels de la fiche (ex: "1d6+2" pour un Gobelin, ou "1d2" pour un héros sans arme)
		# ⭐ Le bonus aux dégâts s'y ajoute comme sur une arme : une morsure de monstre en profite.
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


## ⭐⭐⭐ LES RIPOSTES INSCRITES PAR UN EFFET (17 déc. 2026 — c'est la SECONDE porte de la riposte ; l'autre est
## l'ÉTAT, voir Statut.effets_riposte, et les deux se lisent dans ApplicationEffets._les_ripostes_de).
##
## Demande de l'auteur, ses mots : « j'aimerais une autre porte possible (si on veut un scaling ne passant pas par
## un statut) : ce serait directement dans l'effet — un effet à l'enum qui serait "riposte"... Elle lit les
## valeurs de l'effet (type_degats, formule, statut infligé, scaling, etc.) et là ça offre beaucoup de
## possibilités (ex un bouclier de feu qui procure 50 % de résistance (fixe) et 1d6 dégâts de riposte PAR NIVEAU
## du lanceur) ».
##
## Chaque entrée : { "effet": EffetCapacite, "nom": String, "tours_restants": int }.
## ⚠️ `effet` N'EST PAS celui de la donnée : c'est une COPIE en DAMAGE dont la formule a été RÉSOLUE À
## L'INSCRIPTION (voir ajouter_riposte) — c'est ce qui la fait grandir avec le lanceur, tandis que le dé, lui,
## reste un dé et se retirera à chaque riposte.
## ⚠️ `tours_restants` vaut PERMANENT quand l'effet ne déclare aucune durée : la protection tient alors toute la
## rencontre, comme un état permanent, et c'est `retirer_etats_temporaires` qui la range à la fin.
var ripostes_actives: Array[Dictionary] = []


## ⭐ INSCRIT UNE RIPOSTE SUR CETTE FICHE — ce qu'un effet de type RIPOSTE laisse derrière lui en tombant. La
## formule est résolue ICI, une fois pour toutes (paliers de niveau du lanceur et emplacements passés compris,
## voir EffetCapacite.formule_effective). Rend la phrase du journal, ou "" si l'effet n'est pas une riposte.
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
	# ⚠️ LES ÉTATS QUE LA RIPOSTE INFLIGE PARTENT AVEC ELLE (5 janv. 2027) : c'est ce qui permettra d'embraser
	# qui frappe. ⚠️ On passe par la porte de l'effet — l'ancien champ singulier n'existe plus, et un effet en
	# porte autant qu'il veut.
	rendu.statuts_infliges = effet.les_etats_infliges()
	# ⚠️ INSTANT NE DURE RIEN (décision de l'auteur, 17 déc. 2026 : « INSTANT prend effet immédiatement quels que
	# soient ses réglages — du coup une riposte ou un effet de boost en instant ne feraient rien, et c'est
	# logique ») : une riposte instantanée ne s'inscrit donc nulle part. PERMANENT, lui, tient toute la rencontre.
	if effet.duree_type == GameConstants.EffectDuration.INSTANT:
		return ""
	var base := effet.duree_tours
	var tours: int = effet.duree_effective(niveau_lanceur, base)
	if tours < 0:
		tours = base if base > 0 else PERMANENT
	ripostes_actives.append({ "effet": rendu, "nom": nom_source, "tours_restants": tours })
	var duree := "tant que la rencontre dure" if tours == PERMANENT else "%d tour(s)" % tours
	return "%s est prêt à riposter — %s, %s" % [nom, nom_source, duree]


## LES RIPOSTES QUE CETTE FICHE REND ENCORE — ce que lit ApplicationEffets._les_ripostes_de, aux côtés de ce que
## portent ses états et ses capacités passives.
func get_ripostes_actives() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for entree in ripostes_actives:
		liste.append(entree)
	return liste

## ⭐⭐⭐ LA DURÉE D'UN EFFET, TRADUITE EN HORLOGES — LE SEUL ENDROIT où la doctrine des durées se lit, pour
## TOUS les effets, d20 comme d100 (règle de l'auteur, 21 déc. 2026) :
##
##   • **INSTANT**   : aucune durée prise en compte — l'effet agit sur-le-champ (dégâts, soins, délivrance),
##                     et un renfort instantané ne tient rien du tout, ce qui est logique ;
##   • **ROUNDS**    : des tours de combat… et HORS COMBAT, des minutes d'horloge (`MINUTES_PAR_ROUND`) : une
##                     durée écrite en rounds doit s'éteindre aussi dans un donjon, et c'est alors l'horloge
##                     de la partie qui la compte ;
##   • **HOURS**     : des heures de l'horloge de partie, et le combat ne les consomme pas — chaque rencontre
##                     y ajoute `MINUTES_COMBAT` en se terminant (voir `FinDeCombat.clore_la_rencontre`) ;
##   • **PERMANENT** : sans échéance — jusqu'à une délivrance si `dispellable`, jamais sinon (un don, une
##                     capacité passive) ;
##   • et l'option `temporaire`, SEULE EXCEPTION : l'effet est levé à la fin du combat, quelle que soit la
##                     durée qu'il annonce par ailleurs (voir `retirer_etats_temporaires`).
##
## Rend { "tours": int, "heures": float }. Un `heures` > 0 veut dire que c'est l'HORLOGE qui décide, et
## `tours` vaut alors PERMANENT pour que le combat n'y touche pas. `tours` à 0 veut dire « rien à tenir ».
##
## ⚠️⚠️ LE TYPE DÉCIDE DE L'UNITÉ, JAMAIS DE L'EXISTENCE : un effet qui écrit une valeur sans avoir posé son
## type (« duree_tours = 10 », le cas de 77 effets du catalogue au 21 déc. 2026 — les « dix tours » de 5e
## s'écrivent ainsi) compte bien dix tours. Seul INSTANT **sans valeur** ne tient rien, et c'est ce que
## l'auteur décrit : « un effet de boost en instant ne feraient rien et c'est logique ».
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


## ⭐⭐⭐ POSE UN EFFET DURABLE — un renfort, un affaiblissement — avec sa durée traduite en horloges. C'est
## LE point de pose des effets qui durent, en combat (`ApplicationEffets`) comme au camp
## (`appliquer_effet_hors_combat`) : deux façons de poser un renfort feraient deux vérités sur sa durée.
## Rend "" quand l'effet ne tient rien (instantané, ou durée annoncée sans valeur).
##
## Rend la phrase de la MORT PAR LES CARACTÉRISTIQUES, comme `ajouter_etat` (une malédiction qui met une
## Force à zéro emporte sa victime sur-le-champ), ou "" s'il n'y a rien à dire.
func poser_un_effet_durable(nom_source: String, effet: EffetCapacite, valeur: int, niveau: int = 0,
		hors_combat: bool = false, niveau_lanceur: int = 0, niveau_slot: int = -1,
		niveau_sort: int = 0) -> String:
	if effet == null:
		return ""
	var horloges := horloges_d_une_duree(effet.duree_type, effet.duree_tours, hors_combat)
	var tours := int(horloges.tours)
	var heures := float(horloges.heures)
	if tours == 0 and heures <= 0.0:
		# ⭐⭐⭐ UN RENFORT QUI N'ANNONCE AUCUNE DURÉE TIENT LA SORTIE HORS COMBAT — et rien du tout en combat,
		# où un renfort instantané n'a pas de sens (règle de l'auteur : « un effet de boost en instant ne
		# feraient rien et c'est logique »). C'est ce que le camp faisait déjà, avec un « au moins UN tour » qui
		# s'évaporait dès le premier round de la rencontre suivante — mesuré, et l'auteur l'avait corrigé sur la
		# fatigue en déclarant PERMANENT. `DUREE_LONGUE_HORS_COMBAT` dit la même chose sans ce défaut : la sortie
		# entière, jusqu'à une délivrance ou un repos.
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


## ⭐⭐⭐ HORS COMBAT, UNE DURÉE ÉCRITE EN ROUNDS SE COMPTE EN MINUTES (doctrine des durées). Appelée à la fin
## d'une rencontre : ce qui restait de tours passe à l'horloge, et le combat ne le consomme plus.
##
## ⚠️ SANS ELLE, LE COMPTEUR EST GELÉ HORS COMBAT : un renfort de dix tours dont la rencontre n'en a usé que
## trois garderait sept tours intacts — `traiter_debut_tour` ne tourne qu'en combat — et reviendrait tel quel
## dans la rencontre suivante. C'est le défaut mesuré le 21 déc. 2026 sur un boost de classeur.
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
## ⚠️ `effet` peut être NUL : c'est le cas des états qui sont une RÈGLE et non un modificateur
## (Charmé, Confus, Aveugle, un état de script). L'entrée existe alors pour porter l'identifiant du
## statut — c'est elle qui fait vivre `a_le_statut()`, l'affichage et la sauvegarde.
## ⚠️ `permanent` l'emporte sur les deux durées : PERMANENT est la sentinelle que
## `traiter_debut_tour()` ne décompte jamais.
## ⭐ `niveau` est le NIVEAU D'EFFET porté par cette entrée (voir EffetCapacite.formule_effective) : il
## ne change RIEN ici — la valeur arrive déjà calculée — mais il voyage avec l'entrée, ce qui permet à
## un effet qui ronge de le relire à chaque tic. 0 = aucun niveau, le cas de tout ce qui existe.
##
## ⭐⭐⭐ LES DEUX MARQUES DU LANCEMENT (demande de l'auteur, 25 déc. 2026) : `niveau_lanceur` est le NIVEAU
## du personnage qui a lancé l'effet, et `niveau_slot` l'EMPLACEMENT qu'il a dépensé. Elles ne servent à
## RIEN pour l'instant — elles voyagent avec l'entrée pour que la levée d'états puisse un jour comparer
## les deux niveaux, comme les éditions le demandent (« en 3e on est sur un jet comparant le niveau du
## lanceur de dispel vs 10 + le niveau du lanceur de l'effet »).
## ⚠️ LES SENTINELLES SONT DIFFÉRENTES, ET C'EST VOULU : `niveau_lanceur = 0` veut dire « personne » (un
## piège, un autel, une potion, une dalle n'ont pas de lanceur), et `niveau_slot = -1` veut dire « aucun
## emplacement dépensé » — un pouvoir à usage journalier n'en dépense pas, tandis qu'un TOUR DE MAGIE en
## dépense un de niveau 0. Les confondre ferait passer un sortilège mineur pour un pouvoir sans lanceur.
func ajouter_etat(nom_source: String, effet: EffetCapacite, valeur_calculee: int, tours_restants: int = -1, statut: String = "", permanent: bool = false, niveau: int = 0, niveau_lanceur: int = 0, niveau_slot: int = -1, niveau_sort: int = 0) -> String:
	var duree := tours_restants
	if permanent:
		duree = PERMANENT
	elif duree <= 0:
		duree = effet.duree_tours if effet != null else PERMANENT
	# ⭐ TOUTE ENTRÉE POSÉE PASSE PAR ICI, donc c'est ICI que se constate la mort par une
	# caractéristique vidée : une malédiction qui met une Force à zéro emporte sa victime sur-le-champ.
	# ⚠️ Le portrait est pris AVANT d'ajouter l'entrée : c'est la CHUTE qui tue, pas une valeur qui
	# était déjà à zéro. La phrase remonte à l'appelant (qui la journalise), et un appelant qui
	# l'ignore ne perd que la phrase — la mort, elle, a bien eu lieu.
	var portrait := _portrait_des_caracteristiques()
	etats_actifs.append({
		"nom": nom_source,
		"effet": effet,
		"valeur": valeur_calculee,
		"tours_restants": duree,
		"statut": statut,
		# ⭐ LE NIVEAU D'EFFET voyage avec l'entrée (voir ajouter_etat) : c'est lui qui permet à un
		# poison de niveau 3 de ronger trois fois sa formule, et à deux doses du même état de coexister.
		"niveau": niveau,
		# ⭐⭐⭐ ET LES DEUX MARQUES DU LANCEMENT (voir ajouter_etat) : elles attendent la règle de la levée
		# sélective, et la sauvegarde les emporte avec l'entrée.
		"niveau_lanceur": niveau_lanceur,
		"niveau_slot": niveau_slot,
		# ⭐⭐⭐⭐⭐ ET LE NIVEAU DU SORT (25 déc. 2026, demande de l'auteur : « oui pour tous les sorts possédant
		# un niveau… même si ce sort n'est pas lancé depuis un slot, tant qu'il est référencé comme ayant un
		# niveau de slot ») : c'est LUI que la levée de l'édition 5 compare à l'emplacement qu'elle dépense.
		# ⚠️ 0 veut dire « ceci n'est pas un sort » — un piège, une dalle, une morsure. ⭐⭐ LE -1 DE LA CAPACITÉ
		# NE VOYAGE PAS JUSQU'ICI : l'appelant le ramène à 0 (voir ApplicationEffets, « niveau_du_sort »),
		# parce que les deux sentinelles disent la même chose et que c'est 0 que la levée connaît (voir
		# FicheCapacite.niveau_slot, qui porte -1 sur ce qui n'est pas un sort).
		# ⚠️ `niveau_slot`, au-dessus, reste la TRACE de ce que le lanceur a PAYÉ (surclassement compris) : les
		# deux nombres voyagent ensemble, et ce n'est pas le même (un sort de niveau 3 lancé en emplacement 5).
		"niveau_sort": niveau_sort
	})
	return verifier_mort_par_les_caracteristiques(portrait)


## ⭐ LE JET QUI RÉSISTE À UN TIC — il ne soigne PAS l'état : la victime échappe au tic de la
## période, et l'état continue son œuvre. C'est ce que demande une maladie qui ronge (voir
## Statut.resiste_au_tic) : une fièvre ne se « dissipe » pas au premier jet réussi.
##
## Comment on y résiste, dans chaque système — les mêmes champs que la libération, et c'est le
## système de la partie qui tranche :
##   • d100 : la CARACTÉRISTIQUE de l'état (`jet_stat`, Constitution par défaut) contre son
##     `jet_seuil`, qui est un pourcentage — le jet du classeur, `1d100 + Fix(caractéristique / 4)` ;
##   • d20 : le TYPE de sauvegarde de l'état (`jet_sauvegarde`) contre le même `jet_seuil`, qui est
##     alors un degré de difficulté.
## Un seuil à 0 veut dire qu'il n'y a rien à jouer : on ne résiste pas à ce qui ne se chiffre pas.
func _resiste_au_tic(statut: Statut) -> bool:
	if statut == null or statut.jet_seuil <= 0:
		return false
	# ⭐ LE MODE PART AVEC LE SYSTÈME (21 déc. 2026) : dans une partie STRATÉGIQUE, une fiche qui juge un jet doit
	# lire les mêmes règles que le combat (voir ReglesStrategiques) — sinon deux règles vivraient côte à côte. Le
	# cast en dessous continue de fonctionner, le mode stratégique ÉTEND le d100.
	var regles := ReglesCombat.pour_systeme(GameState.get_systeme_de_regles(), GameState.mode_de_combat())
	var regles_d100 := regles as ReglesD100
	if regles_d100 != null:
		var cle := statut.jet_stat if not statut.jet_stat.is_empty() else "constitution"
		return regles_d100.jet_de_sauvegarde(get_stat_totale(cle), statut.jet_seuil)
	if statut.jet_sauvegarde == GameConstants.TypeSauvegarde.AUCUNE:
		return false
	var effet := EffetCapacite.new()
	effet.sauvegarde = statut.jet_sauvegarde
	return regles.jet_de_sauvegarde_d_effet(self, effet, statut.jet_seuil)


## Vrai pour un effet qui S'ÉPAISSIT à chaque tic — la maladie, un renfort qui monte : la valeur de
## son entrée est un COMPTEUR (il grandit à chaque tic), et non un montant posé une fois pour toutes.
## Sa valeur de départ est donc ZÉRO : il ronge à sa première échéance, jamais d'avance.
func _ronge_a_chaque_tic(eff: EffetCapacite) -> bool:
	if eff == null or not eff.declencher_chaque_tour:
		return false
	return eff.type == GameConstants.Effect.CURSE or eff.type == GameConstants.Effect.BOOST


## ==============================================================================
## ÉTATS NOMMÉS (le catalogue Statuts : Poison, Paralysie, Bénédiction...)
## ==============================================================================
## Un état nommé s'installe dans `etats_actifs` : un effet = une entrée, et chaque entrée
## garde l'identifiant de son statut. Les dégâts/soins par tour et le décompte des tours
## sont déjà gérés par traiter_debut_tour() : un état ne demande donc aucun code de plus.

## Les états auxquels cette fiche est INSENSIBLE : l'immunité au sommeil d'un elfe, celle au poison
## d'un mort-vivant. Rend les identifiants du CATALOGUE (Statuts), sans doublon, dans l'ordre des
## sources.
##
## TROIS SOURCES, un seul endroit :
##   • le champ `statuts_immunises` de la fiche — un monstre monté à la main, un héros, ET, DEPUIS LE 5 JANV. 2027,
##     les créatures du bestiaire : leurs « Immunités » sont redevenues un champ à elles plutôt qu'une capacité ;
##   • celui de sa RACE, lu EN DIRECT sur sa définition : une retouche du .tres vaut donc aussi
##     pour un personnage déjà créé, alors qu'une copie faite à la création ne bougerait plus ;
##   • les capacités PASSIVES qu'elle connaît (dons, talents de classe et de race, objets portés) — leurs EFFETS.
##
## ⚠️ Seules les capacités PASSIVES comptent : une immunité est permanente, elle ne se lance pas
## et ne s'achète pas avec des TP. Un don ACTIF n'en donne donc jamais.
##
## ⭐⭐⭐⭐⭐ ET LA CAPACITÉ N'A PLUS DE CHAMP À ELLE (5 janv. 2027) : ce qu'elle protège est ce que ses EFFETS
## protègent, comme ce qu'elle pose et ce qu'elle lève. ⭐⭐⭐⭐⭐ ET IL N'Y A PLUS QU'UNE FORME À LIRE (7 janv. 2027) :
## `type_statuts`, le champ singulier qui nommait l'état d'un effet `IMMUNITE_STATUTS`, a été RETIRÉ — la liste
## `statuts_immunises` le remplace mot pour mot. Une seule forme par règle, et aucun appelant à mettre à jour.
func get_immunites() -> Array[String]:
	var liste: Array[String] = []
	_ajouter_immunites(liste, statuts_immunises)
	var def_race := get_definition_race()
	if def_race != null:
		_ajouter_immunites(liste, def_race.statuts_immunises)
	# ⭐⭐⭐⭐⭐ LES IMMUNITÉS SE LISENT SUR LES EFFETS DE LA CAPACITÉ (5 janv. 2027) : la fiche n'a plus de
	# liste à elle, et `_les_effets_qui_me_protegent` NE SUFFIT PAS ICI — il ne retient que les effets dont
	# le TYPE est une immunité, alors que ce qu'une capacité protège n'a pas à être lui-même une « immunité »
	# (un don qui rend insensible au sommeil reste un don, et un objet porté aussi). On lit donc la liste des
	# effets des capacités PASSIVES, dans leurs trois paquets, quel que soit leur type.
	for cap in get_capacites_passives():
		if cap == null:
			continue
		for paquet in [cap.effets, cap.effets_hit, cap.effets_miss]:
			for element in paquet:
				var effet_passif: EffetCapacite = element
				if effet_passif != null:
					_ajouter_immunites(liste, effet_passif.statuts_immunises)
	# ⭐⭐⭐ ET LES IMMUNITÉS ÉCRITES COMME EFFETS (21 déc. 2026) : un don qui porte IMMUNITE_STATUTS, une
	# protection lancée qui tient sur la cible, un état du catalogue qui protège — les trois rejoignent la MÊME
	# liste que le champ `statuts_immunises`. C'est ce qui fait de `est_immunise_contre` — et donc de
	# `appliquer_statut`, son unique appelant — le seul juge : poser un état auquel on est insensible ne pose
	# rien, et le journal le dit.
	for effet in _les_effets_qui_me_protegent():
		# ⭐⭐⭐⭐⭐ ET LA LISTE DE L'EFFET (5 janv. 2027) : c'est la forme que portait la FICHE d'une capacité (le
		# « Immunités » d'un monstre, un pouvoir qui protège celui qu'il touche), et elle est lue ICI parce que
		# cette fonction est le seul juge — voir `est_immunise_contre`, que `appliquer_statut` consulte.
		# ⚠️ ELLE EST LUE QUEL QUE SOIT LE TYPE de l'effet : ce qu'un pouvoir protège n'a pas à être lui-même une
		# « immunité » — un don qui rend insensible au sommeil reste un don, et une protection lancée aussi.
		# ⭐⭐⭐⭐⭐ ELLE EST DONC LA SEULE FORME, ET LE CHAMP SINGULIER A DISPARU (7 janv. 2027) : `type_statuts`
		# nommait l'état d'un effet `IMMUNITE_STATUTS`, ce que cette liste fait déjà — et `IMMUNITE_CAPACITE` lit
		# `types_capacites`, son pendant pour les capacités.
		_ajouter_immunites(liste, effet.statuts_immunises)
	return liste


## Verse les identifiants d'un paquet dans la liste, en sautant les vides et les doublons. Les
## trois sources d'immunité (la fiche, la race, les capacités) passent toutes par ici.
func _ajouter_immunites(liste: Array[String], paquet: PackedStringArray) -> void:
	for id: String in paquet:
		if not id.is_empty() and not liste.has(id):
			liste.append(id)


## Vrai si un état du catalogue ne peut PAS être posé sur cette fiche (voir get_immunites).
func est_immunise_contre(id_statut: String) -> bool:
	return not id_statut.is_empty() and get_immunites().has(id_statut)


## ⭐⭐⭐ LES IMMUNITÉS PORTÉES PAR UN EFFET (demande de l'auteur, 21 déc. 2026 — voir GameConstants.Effect).
## Une immunité est un effet comme un autre (IMMUNITE_TYPE_DEGATS, IMMUNITE_STATUTS, IMMUNITE_CAPACITE,
## IMMUNITE_SORT_NIVEAU) : elle se POSE sur la cible et y tient le temps de sa durée (voir
## poser_un_effet_durable), ou elle vient gratuitement d'une capacité PASSIVE ou d'un ÉTAT du catalogue.
## C'est cette fonction qui réconcilie les trois sources, et elle est la SEULE à savoir où chercher.
##
## ⚠️ LES TROIS LISTES d'une capacité, comme `contient_un_effet` : une immunité importée peut vivre dans
## `effets_hit` (le fichier du bestiaire écrit là tout ce qui tombe quand le coup porte).
## ⚠️ POUR UN ÉTAT, c'est l'effet RETENU qui a été écrit dans l'entrée (voir appliquer_statut) : une protection
## lancée sur quelqu'un se lit donc là, et nulle part ailleurs.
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


## Vrai si ce type d'effet est une PROTECTION — celles-ci, et rien d'autre. Un seul endroit, pour que le jour
## où il s'en ajoute une, tout ce qui les lit (`_modificateurs`, `ApplicationEffets`, ici) la voie sans qu'on ait
## à retoucher quoi que ce soit.
##
## ⚠️ ELLE SERT AUSSI DE FILTRE : être de cette famille, c'est ne compter dans AUCUN total (voir `_modificateurs`,
## qui les écarte) — une protection n'est pas un bonus, et c'est la raison pour laquelle la protection anti-magie
## du 26 déc. 2026 rejoint cette liste plutôt que d'avoir la sienne.
##
## ⚠️ Le paramètre ne s'appelle PAS `type_effet` : la fiche a déjà un champ de ce nom (le type de dégâts de son
## attaque naturelle), et le masquer ferait perdre au lecteur ce qu'il a sous les yeux.
static func _est_une_immunite(type_d_effet: int) -> bool:
	return type_d_effet == GameConstants.Effect.IMMUNITE_TYPE_DEGATS \
		or type_d_effet == GameConstants.Effect.IMMUNITE_STATUTS \
		or type_d_effet == GameConstants.Effect.IMMUNITE_CAPACITE \
		or type_d_effet == GameConstants.Effect.IMMUNITE_SORT_NIVEAU \
		or type_d_effet == GameConstants.Effect.IMMUNITE_TYPES \
		or type_d_effet == GameConstants.Effect.PROTECTION_MAGIQUE


## LE MOT QUI PROTÈGE CETTE FICHE, ou "" — vrai si une immunité qu'elle porte refuse l'un des TYPES D'ATTAQUE
## qu'on lui présente.
##
## ⭐⭐⭐⭐⭐ C'EST LE JUGE DE `Effect.IMMUNITE_TYPES` (7 janv. 2027) : `ApplicationEffets` lui passe les mots d'un
## effet qui arrive (`ReglesCombat.types_de_l_effet`) et écarte CET effet-là s'il en trouve un — « insensible aux
## sorts », « insensible aux effets psychiques ». C'est la seule immunité qui refuse l'effet ENTIER.
##
## ⚠️ IL REND LE MOT, et pas seulement oui ou non : c'est ce mot que le journal annonce, sans quoi un sort qui ne
## fait rien ressemblerait à un défaut du moteur.
## ⚠️ La comparaison est celle du moteur partout ailleurs — en minuscules, sans espaces autour (voir
## `ReglesCombat._ajouter_un_type`). Un mot vide est ignoré : un effet sans type ne réveille aucune immunité.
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
## ⭐⭐⭐ ELLE LIT LA LISTE `types_degats_proteges` DE L'EFFET (7 janv. 2027) : une même immunité peut donc nommer
## PLUSIEURS types — un ÉLÉMENT (feu, poison…) et un TYPE D'ATTAQUE (tranchant, perforant…). ⚠️ C'est LA MÊME liste
## que lisent une RÉSISTANCE et une ABSORPTION (le type de l'effet dit ce qu'elle vaut), et `EffetCapacite.type_degats`
## n'est PLUS lu par aucune protection : il reste l'élément des dégâts INFLIGÉS par un effet, ou d'une riposte.
## ⭐⭐⭐⭐⭐ `categorie_de_la_source` EST LA CATÉGORIE DE CE QUI FRAPPE (7 janv. 2027, même demande que la résistance,
## et même règle) : une immunité s'ouvre devant une source STRICTEMENT supérieure à la sienne — une protection
## DIVINE arrête tout ce qui existe, une protection COMMUNE ne retient pas un sort d'artefact.
## ⚠️⚠️ ET LES DEUX CÔTÉS SONT EXIGÉS : une immunité qui ne se prononce pas (AUCUN, le défaut de tout ce qui existe
## aujourd'hui) n'est JAMAIS percée, et une source muette ne perce rien. C'est ce qui garantit que rien ne change
## tant que l'auteur ne remplit pas les catégories.
## ⭐⭐⭐⭐⭐ `matiere_de_la_source` EST LA MATIÈRE DE CE QUI FRAPPE (10 janv. 2027), le SECOND axe — même règle que la
## résistance : `GameConstants.protection_percee`, et chaque axe que l'immunité annonce doit être rempli.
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


## Vrai si cette fiche écarte une CAPACITÉ ENTIÈRE — parce qu'elle est immunisée à cette capacité-là, ou parce
## qu'elle est immunisée aux sorts de ce niveau d'emplacement.
##
## `niveau_depense` : le niveau d'emplacement réellement dépensé, ou -1 quand la question ne se pose pas (un
## pouvoir du classeur, une arme, un piège : rien n'est dépensé). ⚠️ « Insensible aux sorts de niveau 0 » doit
## marcher : 0 n'est donc PAS la valeur « je ne sais pas » — c'est -1, et c'est pour cela qu'elle est le défaut.
func ecarte_la_capacite(capacite: FicheCapacite, niveau_depense: int = -1) -> bool:
	if capacite == null:
		return false
	for effet in _les_effets_qui_me_protegent():
		if effet.type == GameConstants.Effect.IMMUNITE_CAPACITE:
			# ⭐⭐⭐⭐⭐ LA LISTE (7 janv. 2027) : une protection peut nommer PLUSIEURS capacités — c'est la demande de
			# l'auteur (« si tu peux passer typeCapacite en array plutot qu'en simple valeur comme le reste des
			# immunites ») —, et il suffit qu'UNE des capacités nommées soit celle qui arrive.
			for capacite_nommee in effet.types_capacites:
				if _est_la_meme_capacite(capacite_nommee, capacite):
					return true
		elif effet.type == GameConstants.Effect.IMMUNITE_SORT_NIVEAU and niveau_depense >= 0:
			if _niveau_vise(effet.formule) == niveau_depense:
				return true
	# ⚠️⚠️ ET ELLE NE DIT RIEN DE LA PROTECTION ANTI-MAGIE, VOLONTAIREMENT (26 déc. 2026). C'est une QUESTION
	# GRATUITE, posée pour savoir si un effort servirait à quelque chose — et l'IA la pose à chaque cible. Or une
	# protection, elle, SE DÉPENSE : la faire répondre ici l'aurait vidée pour rien, et l'appelant n'aurait plus
	# jamais su qu'il devait la consommer (mesuré : le journal disait « insensible » et la valeur ne bougeait pas).
	# ⭐ Les deux questions vivent donc séparément, et c'est le seul moyen d'avoir les deux :
	#   • ici — « ce sort me fait-il quelque chose ? » (les immunités), sans conséquence ;
	#   • `protection_magique_contre`, juste en dessous — « j'arrête ce sort, et voilà ce que ça me coûte ».
	return false


## ⭐⭐⭐⭐⭐ CE QUE LA PROTECTION ANTI-MAGIE FAIT DE CE SORT — PROTEGE, RENVOIE, ABSORBE —, OU `AUCUNE` quand rien
## ne s'y oppose. C'est le pendant CONSOMMANT de `ecarte_la_capacite`, et c'est `ApplicationEffets` qui l'appelle,
## une fois, au moment où le sort tombe (26 déc. 2026).
##
## ⚠️⚠️ APPELER CETTE FONCTION, C'EST DÉPENSER LA PROTECTION : elle retire du sort son niveau de la valeur qui lui
## reste, et la DISSIPE quand il n'en reste plus. L'appelant ne doit donc pas la poser « pour voir » — pour cela,
## il y a `ecarte_la_capacite`, qui répond sans rien coûter.
##
## ⭐⭐⭐ OÙ VIT CETTE VALEUR, ET POURQUOI C'EST LÀ : sur l'ENTRÉE DE L'ÉTAT (`etat["valeur"]`) et nulle part
## ailleurs. C'est ce qui la rend INDIVIDUELLE — l'effet, lui, est une donnée PARTAGÉE par tout le jeu : deux
## personnages qui portent la même protection doivent pouvoir en avoir usé différemment. C'est aussi ce qui la fait
## voyager avec la sauvegarde, qui emporte déjà la valeur de chaque état (voir `synchroniser_etats`).
##
## ⚠️ ELLE NE COÛTE RIEN À UN SORT D'UN NIVEAU AU-DESSUS DE SON MAXIMUM : celui-là PASSE, sans entamer quoi que ce
## soit — c'est le « les autres traversent sans problème » de la demande.
##
## `niveau_depense` : l'emplacement réellement payé, comme partout ailleurs (voir `niveau_d_emplacement_depense`,
## et la même convention dans `ecarte_la_capacite`). Une valeur négative — un pouvoir, une arme, un piège : rien
## n'est dépensé — ne rencontre jamais de protection, exactement comme pour l'immunité aux sorts d'un niveau.
func protection_magique_contre(niveau_depense: int) -> GameConstants.ProtectionMagique:
	if niveau_depense < 0:
		return GameConstants.ProtectionMagique.AUCUNE
	# On parcourt DU DERNIER AU PREMIER : une entrée peut disparaître (la protection se dissipe), et c'est le seul
	# sens de parcours qui reste juste quand on retire en marchant.
	for i in range(etats_actifs.size() - 1, -1, -1):
		var etat: Dictionary = etats_actifs[i]
		var effet: EffetCapacite = etat.get("effet")
		if effet == null or effet.type != GameConstants.Effect.PROTECTION_MAGIQUE:
			continue
		if niveau_depense > maxi(0, effet.niveau_max_du_sort):
			continue
		# ⭐ LA VALEUR DIMINUE DU NIVEAU DU SORT. ⚠️ Une protection à 0 (le défaut) ne protège de RIEN : elle
		# s'épuise au premier sort, et c'est ce qui distingue une protection d'une immunité — une donnée qui
		# oublie sa valeur ne devient pas invincible par accident.
		var restant: int = int(etat.get("valeur", 0)) - niveau_depense
		etat["valeur"] = restant
		var quoi: GameConstants.ProtectionMagique = effet.protection_magique
		if restant <= 0:
			etats_actifs.remove_at(i)
		return quoi
	return GameConstants.ProtectionMagique.AUCUNE


## Deux capacités sont-elles LA MÊME ? Par identité d'abord — le cas d'une donnée partagée —, et à défaut par
## IDENTIFIANT : un objet ou un pouvoir COPIÉ est un autre objet en mémoire, et une immunité écrite sur la copie
## ne protégerait de rien (voir FicheItem.creer_copie).
static func _est_la_meme_capacite(a: FicheCapacite, b: FicheCapacite) -> bool:
	if a == null or b == null:
		return false
	if a == b:
		return true
	return not a.id.is_empty() and a.id == b.id


## Le NIVEAU qu'une formule d'immunité annonce (IMMUNITE_SORT_NIVEAU). ⚠️ AUCUN DÉ N'EST LANCÉ ICI : cette
## lecture a lieu à chaque coup encaissé, et tirer un dé pour savoir si l'on est immunisé déplacerait toute la
## suite des tirages d'un combat (voir Tests/test_ordre_des_des.gd). Une formule qui n'est pas un nombre ne dit
## donc rien, et rend -1 : aucune immunité ne peut viser un niveau négatif.
static func _niveau_vise(formule: String) -> int:
	var texte := formule.strip_edges()
	return texte.to_int() if texte.is_valid_int() else -1


## Applique un statut du catalogue à cette fiche. `tours` = -1 pour prendre la durée du
## statut. Renvoie les phrases de journal (« Ragnar : Poison (6 tours) »).
##
## Un état déjà en place est REMPLACÉ, pas empilé : trois morsures d'araignée ne font pas
## trois poisons, la dernière relance la durée (sinon un poison deviendrait un arrêt de mort).
##
## ⚠️ C'est le point de passage UNIQUE des états : les quatre sources (capacité, arme, attaque
## naturelle, événement ou piège) viennent ici, et c'est donc ici que l'immunité d'un don
## s'applique — sinon elle ne servirait à rien.
##
## Le niveau le plus fort parmi les instances DÉJÀ POSÉES de cet état (0 s'il n'y en a aucune). C'est lui
## qui fait que réappliquer un état ne l'affaiblit jamais, et que la durée se relance sans qu'on perde
## la force acquise (voir appliquer_statut).
func _niveau_le_plus_fort(id_statut: String) -> int:
	for etat in etats_actifs:
		if str(etat.get("statut", "")) == id_statut:
			return maxi(0, int(etat.get("niveau", 0)))
	return 0


## ⭐ `niveau` est le NIVEAU D'EFFET que la source donne à cet état (voir
## EffetCapacite.formule_effective) : « je pose un poison de niveau 3 ». Il multiplie la formule de
## base des effets de l'état, et il voyage ensuite avec l'entrée — c'est ce qui permet à deux doses du
## même état d'exister, chacune avec sa force. 0 = aucun niveau, le cas de tout ce qui existe.
##
## ⭐⭐ `resistible` DIT QUE CET ÉTAT VIENT D'UN EFFET SUBI — un pouvoir, une arme, une morsure, un piège,
## un événement : les quatre chemins qui portent un état hostile le déclarent. C'est alors, et alors
## seulement, que la cible tente sa RÉSISTANCE MAGIQUE AUX ÉTATS (voir le champ `statuts_resistance` et
## ReglesCombat.resister_aux_statuts). FAUX par défaut, et ce défaut PROTÈGE tout ce que le moteur pose
## lui-même : l'état de départ d'un combat, celui qu'un objet porté donne, la mort, l'intrigue qu'un
## patron repose — sans lui, une créature résisterait à sa propre mort.
## ⚠️ Un état FAVORABLE ne se résiste jamais, même déclaré subi : c'est le CATALOGUE qui le dit.
##
## ⭐⭐ DEUX RÈGLES D'ÉCRASEMENT, selon le catalogue (demande de l'auteur, 7 déc. 2026) :
##   • `Statut.cumulable` VRAI : chaque application vit à côté des autres, aucune n'est retirée ;
##   • sinon UNE SEULE INSTANCE, LA PLUS ÉLEVÉE : réappliquer l'état ne l'affaiblit jamais — c'est le
##     niveau le plus fort qui reste, et la durée est relancée (c'est ce que veut une deuxième morsure
##     d'araignée : le poison ne redevient pas plus faible parce qu'il a remordu).
func appliquer_statut(id: String, tours: int = -1, nom_source: String = "", source: EffetCapacite = null,
		force_permanent: bool = false, niveau: int = 0, resistible: bool = false,
		niveau_lanceur: int = 0, niveau_slot: int = -1, niveau_sort: int = 0) -> Array[String]:
	var logs: Array[String] = []
	var statut := Statuts.get_statut(id)
	if statut == null:
		logs.append("État inconnu : %s" % id)
		return logs
	if est_immunise_contre(id):
		# Rien n'est posé, et le journal le DIT : sans quoi le joueur croirait à un poison qui
		# n'a pas pris, ou à un sommeil qu'il aurait raté.
		logs.append("%s : insensible à %s" % [nom, statut.nom])
		return logs

	# ⭐⭐⭐ LA RÉSISTANCE MAGIQUE AUX ÉTATS, ET ELLE VIENT APRÈS L'IMMUNITÉ (voir `statuts_resistance`) :
	# l'immunité est une promesse ABSOLUE — « jamais » —, la résistance un POURCENTAGE qu'on TENTE.
	# Une cible insensible ne tire donc rien du tout, et c'est l'ordre des deux phrases au journal.
	#
	# ⭐ `resistible` DIT QUE L'ÉTAT VIENT D'UN EFFET SUBI — un pouvoir, une arme, une morsure, un piège,
	# un événement : c'est l'APPELANT qui le déclare (les quatre chemins le font), et le défaut (faux)
	# protège tout ce que le moteur pose lui-même. Sans cette garde, une créature à 60 % résisterait à
	# sa PROPRE mort, à ses résistances de naissance, ou ne prendrait jamais la seconde forme que son
	# patron lui repose à chaque tour. C'est la même prudence que la liste `statuts_au_depart`.
	#
	# ⚠️⚠️ AUCUN DÉ N'EST CONSOMMÉ QUAND LA VALEUR EST NULLE — le cas de tout ce qui existe aujourd'hui :
	# l'ordre des tirages d'un combat est donc INCHANGÉ, et c'est ce que garde Tests/test_ordre_des_des.
	if resistible and ReglesCombat.resister_aux_statuts(self, statut):
		logs.append("%s : résiste à %s" % [nom, statut.nom])
		return logs

	# ⭐⭐⭐ POSER « MORT » SUR UN VIVANT, C'EST LE FAIRE MOURIR (17 déc. 2026 — retour de l'auteur : « mon
	# guerrier2 a subi mort et paralysie cependant il avait encore ses pv … l'état paralysie n'apparait pas
	# mais prend bien effet au début de son tour, comme s'il n'était pas mort »).
	#
	# ⚠️⚠️ LE CATALOGUE LE DIT DÉJÀ, et c'est `Statut.reserve_aux_morts` : « Mort » et « Cendres » sont ceux
	# « qu'un VIVANT ne peut pas porter ». Une créature vivante ne peut donc pas les RECEVOIR — le seul sens
	# de la demande est qu'elle tombe. Sans cette règle, l'état se posait sur une créature à PV pleins : le
	# journal écrivait « Guerrier2 : Mort », la pastille affichait MOR, et la créature jouait ses tours.
	#
	# ⭐ LA MORT S'ÉCRIT À UN SEUL ENDROIT (`tomber_si_mort`) : on met les PV à zéro et c'est LUI qui pose
	# l'état, efface les autres, range le corps et signale la quête — exactement comme un coup qui achève.
	# La fiche porte alors « Mort » PARCE QU'ELLE EST MORTE, et non l'inverse. ⚠️ Pas de récursion possible :
	# au retour, `est_vivant()` est faux, donc la garde ci-dessus laisse passer la pose faite par la chute.
	if statut.reserve_aux_morts and est_vivant():
		var pv_avant := pv_actuels
		pv_actuels = 0
		tomber_si_mort(pv_avant)
		logs.append("%s : %s" % [nom, statut.nom])
		return logs

	# ⭐⭐ CE QUI ARRIVE À L'ÉTAT DÉJÀ POSÉ, et c'est le CATALOGUE qui tranche (voir Statut.cumulable) :
	#   • CUMULABLE : on ne retire RIEN, la nouvelle application vit à côté — avec SA force et son
	#     compteur de tic à elle (deux saignements qui s'ajoutent, deux doses du même venin) ;
	#   • NON CUMULABLE : on retire, MAIS LE NIVEAU LE PLUS FORT RESTE — réappliquer un état ne
	#     l'affaiblit jamais. Tout ce qui suit utilise donc `niveau_retenu`, et non `niveau` : une
	#     deuxième morsure d'araignée relance la durée du poison sans le rendre plus faible.
	var niveau_retenu := niveau
	# ⭐⭐⭐ ET LES MARQUES SUIVENT LA MÊME RÈGLE QUE LA FORCE (voir ajouter_etat) : quand l'application
	# précédente était la plus forte, c'est ELLE qui reste — et c'est donc le lanceur le plus fort qu'il
	# faut garder, sinon un état vieilli changerait de lanceur sans raison. On les relit AVANT de retirer.
	var lanceur_retenu := niveau_lanceur
	var slot_retenu := niveau_slot
	# ⭐⭐⭐⭐⭐ ET LE NIVEAU DU SORT, pour la même raison que les deux autres : c'est lui que la levée du 5e
	# compare, donc il doit être celui de l'instance QUI RESTE.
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

	var permanent := force_permanent or statut.duree == GameConstants.EffectDuration.PERMANENT
	var duree := PERMANENT if force_permanent else (tours if tours > 0 else statut.duree_tours)
	# ⭐ LA DURÉE VIENT DU POUVOIR quand il en annonce une : 5e écrit « for 1 minute » (10 tours),
	# « for 1 hour », « until the end of its next turn ». Elle prend le pas sur celle du catalogue,
	# et un état que le catalogue dit PERMANENT cesse de l'être le temps du pouvoir : un charme de
	# dix tours n'est pas un charme éternel.
	# ⚠️ `force_permanent` l'emporte sur TOUT, y compris sur la durée du pouvoir : c'est ce que
	# demande un état porté par un OBJET, qui ne tient ni un nombre de tours ni le temps d'un sort,
	# mais tant qu'on le porte.
	# ⭐⭐⭐ ET SON TYPE DIT COMMENT ELLE SE COMPTE (doctrine des durées, 21 déc. 2026, voir
	# horloges_d_une_duree) : ROUNDS donne des tours, HOURS donne des heures d'horloge — tandis qu'INSTANT
	# et PERMANENT ne disent RIEN de la durée de l'état, qui reste celle de son catalogue. Un pouvoir qui
	# n'annonce pas de durée chiffrée laisse donc l'état vivre sa vie, exactement comme avant.
	var source_annonce_une_duree := (
		not force_permanent
		and source != null
		and tours <= 0
		and source.duree_tours > 0
		and (
			source.duree_type == GameConstants.EffectDuration.ROUNDS
			or source.duree_type == GameConstants.EffectDuration.HOURS
		)
	)
	if source_annonce_une_duree:
		duree = source.duree_tours
		permanent = false
	var nom_etat := nom_source if not nom_source.is_empty() else statut.nom
	var debut := etats_actifs.size()
	var mort := ""
	for effet in statut.effets:
		if effet == null:
			continue
		# ⭐ LES DÉGÂTS PAR TOUR VIENNENT DE LA SOURCE quand elle en annonce. Une morsure glaciale
		# n'est pas le poison du catalogue : sa formule (1d6) et son ÉLÉMENT (froid) sont ceux de
		# l'ARME ou du POUVOIR qui l'a posée. Sans cette précision, l'état suit son catalogue.
		var retenu := _effet_par_tour(effet, source)
		# ⭐ CE QUI RONGE NE RONGE PAS D'AVANCE : un effet qui s'ÉPAISSIT à chaque tic (une maladie)
		# part de ZÉRO — son premier point tombe à sa PREMIÈRE ÉCHÉANCE, pas à l'instant où on
		# l'attrape. Un malus ordinaire, lui, est tiré tout de suite : c'est tout de suite qu'il pèse.
		# ⭐⭐ LE NIVEAU D'EFFET ENTRE ICI : la valeur part de la formule EFFECTIVE — celle que l'effet
		# donne quand on lui dit son niveau — et non de la formule nue. Un poison de niveau 3 applique
		# donc trois fois son « 1d3 » sans qu'aucune entrée du catalogue ait été dupliquée.
		var depart := 0 if _ronge_a_chaque_tic(retenu) else DiceUtils.get_value(retenu.formule_effective(0, 0, niveau_retenu))
		var phrase := ajouter_etat(nom_etat, retenu, depart, duree, id, permanent, niveau_retenu,
				lanceur_retenu, slot_retenu, sort_retenu)
		if mort.is_empty():
			mort = phrase

	# Un état SANS effet est une RÈGLE (Charmé, Confus, Aveugle, un état de script) : il lui faut
	# tout de même son entrée, sans quoi il n'existerait pas — a_le_statut() ne le verrait pas,
	# l'affichage l'ignorerait et la sauvegarde le perdrait.
	if statut.effets.is_empty():
		var phrase := ajouter_etat(nom_etat, null, 0, duree, id, permanent, niveau_retenu,
				lanceur_retenu, slot_retenu, sort_retenu)
		if mort.is_empty():
			mort = phrase

	# ⭐ LA SAUVEGARDE QUI LIBÈRE, recopiée du POUVOIR sur ce qui vient d'être posé : le type, la
	# difficulté ÉCRITE (« DC 14 ») et l'intention de la rejouer à chaque tour. Un instantané, et
	# non un lien : l'entrée survit à la sauvegarde de la partie sans traîner la capacité entière.
	# C'est ce que relit `tenter_sauvegardes_d_etats`, et ce qui permet à deux paralysies de sources
	# différentes de ne pas se conduire pareil.
	if source != null:
		for i in range(debut, etats_actifs.size()):
			etats_actifs[i]["jet_sauvegarde"] = source.sauvegarde
			etats_actifs[i]["jet_seuil"] = source.dd_fixe
			etats_actifs[i]["par_tour"] = source.sauvegarde_par_tour
			# ⭐⭐⭐ ET L'OPTION TEMPORAIRE DU POUVOIR (21 déc. 2026) : elle vit SUR L'ENTRÉE, parce que l'effet
			# posé, lui, vient du CATALOGUE — sans cette copie, un pouvoir qui déclare son état « juste pour
			# cette rencontre » ne se distinguerait pas de l'état de catalogue qui porte le même identifiant.
			if source.temporaire:
				etats_actifs[i]["temporaire"] = true

	# ⭐⭐⭐ ET LE POUVOIR PEUT LA DIRE AUSSI (doctrine des durées, 21 déc. 2026) : un effet dont la durée
	# s'exprime en HOURS donne des heures d'horloge, quelle que soit celle du catalogue. C'est la même règle
	# pour les états que pour les effets, et elle est écrite une fois (voir horloges_d_une_duree).
	# ⚠️ PERMANENT, ET PLUS 999 TOURS : « on considère l'effet comme PERMANENT sur ce genre de sort » — le
	# combat ne consomme donc pas un seul tour, et c'est la fin de la rencontre qui ajoute ses MINUTES_COMBAT
	# à l'horloge (voir FinDeCombat.clore_la_rencontre).
	var en_heures := statut.duree_heures > 0.0 and not force_permanent and tours <= 0
	var heures_annoncees := statut.duree_heures
	if source_annonce_une_duree and source.duree_type == GameConstants.EffectDuration.HOURS:
		en_heures = true
		heures_annoncees = float(source.duree_tours)
	if en_heures:
		for i in range(debut, etats_actifs.size()):
			etats_actifs[i]["tours_restants"] = PERMANENT
			etats_actifs[i]["heures_restantes"] = heures_annoncees
			etats_actifs[i]["heures_depuis_le_tic"] = 0.0
			etats_actifs[i]["periode_heures"] = statut.periode_heures

	if en_heures:
		logs.append("%s : %s (%s)" % [nom, statut.nom, get_texte_heures(heures_annoncees)])
	else:
		logs.append("%s : %s%s" % [
			nom, statut.nom, "" if permanent or duree <= 0 else " (%d tours)" % duree
		])

	# ⭐ UNE CARACTÉRISTIQUE TOMBÉE À ZÉRO TUE — et la phrase vient des ENTRÉES elles-mêmes : c'est
	# `ajouter_etat` qui constate la mort, ici on ne fait que la reporter au journal.
	if not mort.is_empty():
		logs.append(mort)
	return logs


## ⭐ POSER UN ÉTAT POUR UNE DURÉE EN HEURES DE JEU (le temps de ville) : c'est la durée des
## sacrements du temple — « une bénédiction tient 24 h ». Elle est mesurée par l'horloge de la
## partie (`GameState.temps`), pas par les tours de combat : voir `avancer_le_temps`.
##
## La durée en tours reste celle, longue, de la sortie : pendant ces heures, un combat n'use donc
## pas l'état — c'est l'échéance horaire qui décide, et rien d'autre.
func appliquer_statut_pour_heures(id: String, heures: float, nom_source: String = "") -> Array[String]:
	var debut := etats_actifs.size()
	var logs := appliquer_statut(id, DUREE_LONGUE_HORS_COMBAT, nom_source)
	if etats_actifs.size() == debut:
		# Rien n'a été posé (immunité, état inconnu, durée nulle) : le journal qui l'explique est
		# déjà écrit, on le laisse tel quel.
		return logs
	for i in range(debut, etats_actifs.size()):
		etats_actifs[i]["tours_restants"] = PERMANENT
		etats_actifs[i]["heures_restantes"] = heures
	if not logs.is_empty():
		logs[logs.size() - 1] = "%s : %s (%s)" % [nom, Statuts.get_nom(id), get_texte_heures(heures)]
	return logs


## ⭐ LE TEMPS DE VILLE PASSE — une route, une nuit, un pas de donjon : tout passe par
## `GameState.avancer_le_temps`, qui appelle ceci pour chaque membre de la guilde. Les états posés
## EN HEURES s'égrènent, et s'effacent à l'échéance. Renvoie les phrases à journaliser.
##
## ⚠️ Les autres états ne sont PAS touchés : leur vie se compte en tours de combat, et le temps de
## ville n'a rien à y dire (seul le repos les dissipe, voir se_reposer_selon).
func avancer_le_temps(heures: float) -> Array[String]:
	var logs: Array[String] = []
	if heures <= 0.0:
		return logs
	var eteints := {}
	for i in range(etats_actifs.size() - 1, -1, -1):
		var etat: Dictionary = etats_actifs[i]
		if not etat.has("heures_restantes"):
			continue
		# ⭐ LE TIC D'ABORD, L'ÉCHÉANCE ENSUITE — et il peut y en avoir PLUSIEURS : une nuit de huit
		# heures fait ronger DEUX fois une maladie qui sévit toutes les six. L'accumulateur vit sur
		# l'ENTRÉE (`heures_depuis_le_tic`) : il survit donc à une sauvegarde, comme la valeur rongée.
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
		logs.append("%s se dissipe sur %s." % [nom_etat, nom])
	return logs


## L'effet qui décide des DÉGÂTS OU DES SOINS PAR TOUR : celui du catalogue, sauf quand la SOURCE
## en annonce un — un effet marqué `declencher_chaque_tour`, comme le venin d'une morsure glaciale.
## Sa formule (la QUANTITÉ) et son `type_degats` (l'ÉLÉMENT) prennent alors le pas ; tout le reste
## (la cible, le type d'effet) reste celui du catalogue, qui décrit l'état lui-même.
##
## ⚠️ Un effet qui ne se déclenche PAS chaque tour ne dit rien de l'état : c'est le cas des riders
## de l'import 5e, dont les dés sont ceux du COUP et non ceux de l'état. Il est donc ignoré, et
## l'état garde ses valeurs — sans quoi un rider à « 0 » dégât annulerait un poison.
## ⚠️ La copie est OBLIGATOIRE : l'effet du catalogue est partagé par tout le jeu, on n'écrit pas
## dedans (une bénédiction retouchée par une source le serait pour tout le monde).
func _effet_par_tour(effet_catalogue: EffetCapacite, source: EffetCapacite) -> EffetCapacite:
	if source == null or not source.declencher_chaque_tour:
		return effet_catalogue
	var melange := effet_catalogue.duplicate() as EffetCapacite
	if not source.formule.strip_edges().is_empty():
		melange.formule = source.formule
	melange.type_degats = source.type_degats
	return melange


## Enlève un statut et tous ses effets. Renvoie le nombre d'entrées retirées.
func retirer_statut(id: String) -> int:
	var retires := 0
	for i in range(etats_actifs.size() - 1, -1, -1):
		if _etat_est_du_statut(etats_actifs[i], id):
			etats_actifs.remove_at(i)
			retires += 1
	return retires


func a_le_statut(id: String) -> bool:
	for etat in etats_actifs:
		if _etat_est_du_statut(etat, id):
			return true
	return false


## ⭐⭐⭐⭐⭐ LES ÉTATS QUI METTENT CETTE FICHE HORS DE PORTÉE D'UN POUVOIR : ceux que le CATALOGUE déclare tels
## (`Statut.relevable_par_un_pouvoir`, faux pour « Cendres » seul) et qu'elle porte vraiment.
##
## ⚠️ AUCUN NOM D'ÉTAT N'EST ÉCRIT ICI : en ajouter un, ou en basculer un, se fait dans son `.tres` et nulle part
## ailleurs. Les identifiants rendus sont ceux du CATALOGUE — c'est `est_atteignable_par` qui les confronte à ce que
## la capacité, elle, prétend lever.
func etats_hors_de_portee_des_pouvoirs() -> PackedStringArray:
	var trouves := PackedStringArray()
	for statut in Statuts.get_etats_hors_de_portee_des_pouvoirs():
		if a_le_statut(statut.id):
			trouves.append(statut.id)
	return trouves


## ⭐⭐⭐⭐⭐ UN POUVOIR PEUT-IL ENCORE ATTEINDRE CETTE FICHE ? (7 janv. 2027 — l'auteur : « attention target dead ok
## pour destroyed et dead mais pas ashes »).
##
## Trois réponses, dans cet ordre :
##   • elle ne porte rien hors de portée — le cas ordinaire, VIVANT COMME MORT (un blessé, « Mort », « Détruit ») : oui ;
##   • elle porte « Cendres » et `cap` est vide (la question du catalogue, sans pouvoir en face) : non ;
##   • elle porte « Cendres » et la capacité qui se présente LÈVE cet état — « * » comme la SolDew, qui relève tout,
##     cendres comprises, ou l'état écrit en toutes lettres : oui.
##
## C'est la SECONDE moitié de la question de ciblage d'un corps, l'autre étant « la capacité déclare-t-elle viser les
## morts ? » (`FicheCapacite.cible_les_morts`, le P_DEAD du classeur). Les deux disent oui, ou la cible est refusée.
##
## ⚠️⚠️ ELLE NE NOMME AUCUN ÉTAT, et c'est la DONNÉE qui décide de tout : `Statut.relevable_par_un_pouvoir` dit
## lesquels sont hors de portée, et c'est `FicheCapacite.get_statuts_a_lever` — la règle unique de la levée, avec ses
## deux sentinelles — qui dit si la capacité les arrache. « * » lève tout, « all-status_alive » respecte les morts :
## cette fonction n'a rien à en savoir.
## ⚠️ Un état PORTÉ sous une forme VOISINE (une variante de famille) ne s'y reconnaît pas : les identifiants levés
## sont les chaînes telles qu'elles sont portées, ceux du catalogue sont celles des `.tres`. Le refus est alors plus
## strict qu'il ne devrait l'être — « Cendres » n'a pas de variante, la question ne se pose donc pas aujourd'hui.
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


## ⭐⭐ UNE FAMILLE D'ÉTATS, PAS UN NOM PRÉCIS. L'identifiant canonique d'une famille est son `etat` en
## minuscules (« disease »), et ses VARIANTES suivent librement (« disease_con », « disease_dex »… —
## voir Statuts) : un remède qui soigne « la maladie » ne peut donc pas nommer ce qu'il soigne.
## C'est le cas du temple (« Soin des maladies », voir ServicesDuTemple), et ce sera celui de n'importe
## quelle potion écrite plus tard.
##
## ⚠️ Un état posé À LA MAIN (sans identifiant de catalogue, comme un palier de fatigue) n'appartient à
## aucune famille : le remède l'ignore, exactement comme il l'a toujours fait.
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
	# ⭐⭐⭐ COMBIEN DE FOIS CHAQUE ÉTAT A ÉTÉ POSÉ (demande de l'auteur, 16 déc. 2026 : « quand il est
	# cumulatif, ce serait bien de savoir combien d'instances on a cumulées »). ⚠️⚠️ ON NE COMPTE PAS
	# LES ENTRÉES : une pose en écrit UNE PAR EFFET de l'état (voir appliquer_statut), donc un drain à
	# trois effets posé deux fois en écrirait six — on lirait « six drains » là où il y en a deux. On
	# compte donc, POUR CHAQUE EFFET, combien de fois ce MÊME effet apparaît : c'est le nombre de poses.
	var poses := {}
	for etat in etats_actifs:
		var effet_pose: EffetCapacite = etat.get("effet")
		var cle_pose := "%s|%s|%s" % [
			str(etat.get("nom", "")), str(etat.get("statut", "")),
			str(effet_pose.get_instance_id()) if effet_pose != null else "sans",
		]
		poses[cle_pose] = int(poses.get(cle_pose, 0)) + 1
	for etat in etats_actifs:
		# ⭐⭐⭐ UN ÉTAT SANS EFFET EXISTE (la CACHETTE : voir Discretion) — il occupe etats_actifs sans
		# rien changer aux nombres, et il DOIT s'afficher comme les autres : on ne le saute donc plus.
		# Sans ce retour, se cacher ne se voyait nulle part (ni pastille, ni info-bulle) alors que le
		# journal, lui, racontait tout.
		# ⚠️ Sans effet, il n'y a AUCUNE polarité à lire : l'entrée se déclare NEUTRE, et l'affichage
		# lui donne sa troisième couleur au lieu de la peindre en malus.
		var effet: EffetCapacite = etat.get("effet")
		var nom_etat := str(etat.get("nom", ""))
		var id := str(etat.get("statut", ""))
		var statut := Statuts.get_statut(id)
		# ⭐⭐⭐ LA CLÉ EST L'ÉTAT, PLUS SEULEMENT SA SOURCE (17 déc. 2026 — retour de l'auteur : « l'état
		# paralysie n'apparait ni dans sa fiche ni sur le portrait mais prend bien effet », et sa fiche
		# affichait « États : Attack 1 (3) »). ⚠️⚠️ C'ÉTAIT LE NOM DE LA SOURCE QUI SERVAIT DE CLÉ *ET*
		# D'ÉTIQUETTE : les trois états qu'une seule attaque pose (le drain, la paralysie, la mort, tous
		# « posés par Attack 1 ») se fondaient en UNE entrée, et le second disparaissait de partout.
		# Le catalogue nomme l'état (`Statut.nom`, le même mot que le journal) ; la source reste dans
		# `source`, pour qui veut savoir d'où il vient.
		var cle_entree := "%s|%s" % [nom_etat, id]
		var entree: Dictionary = par_nom.get(cle_entree, {})
		if entree.is_empty():
			entree = {
				"nom": statut.nom if statut != null else (id if not id.is_empty() else nom_etat),
				"source": nom_etat,
				# ⭐⭐ UN ÉTAT SANS EFFET MAIS AVEC UN STATUT N'EST PAS NEUTRE : c'est le CATALOGUE qui
				# dit s'il aide ou s'il nuit (`Statut.positif` — la cachette aide). « Neutre » ne reste
				# que pour une RÈGLE sans définition, qui n'a aucun avis à donner.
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
		# ⭐⭐⭐ LE NOMBRE D'INSTANCES DE CETTE ENTRÉE — et c'est le PLUS GRAND de ses effets qui parle :
		# les effets d'un état se posent ensemble, donc ils comptent pareil ; si l'un d'eux a été écarté
		# (une immunité partielle, par exemple), c'est le compte le plus haut qui dit la vérité.
		entree["instances"] = maxi(
			int(entree.get("instances", 1)),
			int(poses.get("%s|%s|%s" % [
				nom_etat, id, str(effet.get_instance_id()) if effet != null else "sans",
			], 1))
		)
		# La durée annoncée est celle qui reste la plus longue : l'état vit tant qu'un de
		# ses effets vit.
		# ⚠️ LE SENTINELLE PERMANENT (-1) NE PASSE PAS PAR UN maxi : mêlé à un 0, il deviendrait
		# « 0 tours » et l'affichage annoncerait une durée à ce qui n'en a pas. Permanent l'emporte
		# donc sur tout — un état qui ne doit jamais finir ne finit pas parce qu'une de ses entrées
		# est datée.
		var tours_etat := int(etat.get("tours_restants", 0))
		if not entree.has("tours_restants"):
			entree["tours_restants"] = tours_etat
		elif tours_etat == PERMANENT or int(entree["tours_restants"]) == PERMANENT:
			entree["tours_restants"] = PERMANENT
		else:
			entree["tours_restants"] = maxi(int(entree["tours_restants"]), tours_etat)
		# ⭐ LE NIVEAU D'EFFET des entrées fusionnées : c'est le PLUS FORT qui est annoncé, comme la
		# durée est la plus longue. 0 (aucune entrée n'en porte) laisse l'affichage inchangé : voir
		# _texte_etat.
		entree["niveau"] = maxi(int(entree.get("niveau", 0)), int(etat.get("niveau", 0)))
		# ⭐ La durée EN HEURES (le temps de ville) suit la même règle : c'est la plus longue qui
		# reste. Sa seule présence suffit à ce que l'affichage la préfère aux tours.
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


## ⭐⭐⭐ L'AVANTAGE QUE LA FICHE DONNE AUX JETS DE TOUCHE (voir Statut.avantage_attaque et
## Statut.avantage_adversaire) — les deux variables de l'auteur, lues sur les ÉTATS PORTÉS.
##
##   • `get_avantage_attaque()`     : ce que la fiche accorde à SES PROPRES attaques (un aveugle : −1) ;
##   • `get_avantage_adversaire()`  : ce qu'elle offre à QUI LA VISE (paralysée, étourdie : +1).
##
## ⚠️⚠️ ON COMPTE UNE FOIS PAR POSE, ET C'EST `instances` QUI LE DIT : une pose écrit une entrée par effet de
## l'état, donc compter les entrées multiplierait la valeur par le nombre d'effets (un drain à deux effets
## pèserait double). `instances`, lui, compte les POSES (voir get_effets_actifs).
##
## ⚠️ LE TOTAL N'EST PAS BORNÉ ICI : c'est la règle du jet de touche qui le ramène à ±1, en un seul endroit
## pour les deux systèmes (voir Discretion.avantage_total). On peut donc lire un total de +3 sur une fiche
## paralysée trois fois — c'est ce qu'elle porte — et c'est le jet qui tranche.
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


## « Poison (3 tours) », « Bénédiction (24 h) », ou juste le nom pour un effet de longue durée
## (un buff de camp, dont le décompte n'a pas de sens hors combat).
##
## ⭐ UNE DURÉE EN HEURES passe avant le décompte par tours : c'est le temps de ville qui la
## mesure (voir appliquer_statut_pour_heures), et lui seul dit la vérité au joueur.
func _texte_etat(entree: Dictionary) -> String:
	# ⭐⭐ LE NIVEAU D'EFFET SE VOIT (demande de l'auteur, 7 déc. 2026) : l'affichage devient « État (X) »
	# — et SEULEMENT quand un niveau a été donné. À 0 (le défaut de tout ce qui existe), le texte est
	# celui d'avant, au caractère près : « Poison (3 tours) ».
	var niveau := int(entree.get("niveau", 0))
	# ⚠️ `nom_etat` et non `nom` : `nom` est le NOM DE LA FICHE (un membre de cette classe), et le
	# masquer fait lever Godot — la variable d'une fonction ne doit pas porter le nom d'un champ.
	var nom_etat := str(entree.get("nom", ""))
	# ⭐⭐⭐ LES INSTANCES CUMULÉES SE VOIENT (demande de l'auteur, 16 déc. 2026 : « quand il est cumulatif,
	# ce serait bien de savoir combien d'instances on a cumulées »). Un état posé trois fois s'annonce
	# donc « ×3 », à côté de son nom — et SEULEMENT là : à une seule instance, le texte est celui d'avant,
	# au caractère près.
	var instances := int(entree.get("instances", 1))
	var nom_affiche := nom_etat if instances <= 1 else "%s ×%d" % [nom_etat, instances]
	var duree := ""
	if entree.has("heures_restantes"):
		duree = get_texte_heures(float(entree["heures_restantes"]))
	else:
		var tours := int(entree.get("tours_restants", 0))
		# ⚠️ ON N'ANNONCE QUE DES TOURS QU'IL RESTE VRAIMENT. PERMANENT (-1, la sentinelle) et 0
		# (un état instantané ou épuisé) ne disent rien : sans cette borne, la cachette s'affichait
		# « Caché (0 tours) » — un état qui ne finit pas, annoncé comme fini.
		if tours > 0 and tours < DUREE_LONGUE_HORS_COMBAT:
			duree = "%d tours" % tours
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
		return "%d min" % m
	if m == 0:
		return "%d h" % h
	return "%d h %02d" % [h, m]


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
## `etats_actifs` n'est pas exporté : il contient des Resources et surtout des états
## DÉRIVÉS (les paliers de fatigue, recalculés au chargement). On sauvegarde donc
## l'essentiel dans `etats_sauvegardes` — l'identifiant du catalogue quand l'état vient de
## là (« poison »), sinon l'effet lui-même — et on repose tout au chargement.
##
## GameState appelle synchroniser_etats() juste avant d'écrire le fichier et
## restaurer_etats() juste après l'avoir relu. Le miroir est donc reconstruit plutôt que
## tenu à jour à chaque modification : un sort qui vide les états (DISPEL en combat) ne
## peut pas le laisser mentir.

## Reconstruit `etats_sauvegardes` depuis les états en cours. Renvoie ce qui a été gardé.
func synchroniser_etats() -> int:
	etats_sauvegardes.clear()
	var par_statut := {}
	for etat in etats_actifs:
		var effet: EffetCapacite = etat.get("effet")
		if effet == null:
			continue
		# La fatigue se recalcule au chargement (Fatigue.rafraichir, d'après le compteur
		# `fatigue` qui est exporté) : la sauvegarder poserait deux fois les mêmes malus.
		if str(etat.get("nom", "")) == Fatigue.SOURCE:
			continue

		var id := str(etat.get("statut", ""))
		if not id.is_empty():
			# Un état du catalogue tient en UNE entrée, même s'il porte plusieurs effets
			# (la Rage en a deux) : il sera reconstruit entièrement depuis le catalogue.
			# Sa durée est la plus longue de ses effets : il vit tant qu'un effet vit.
			var deja: Dictionary = par_statut.get(id, {})
			# ⭐ LA VALEUR ACCUMULÉE EST SAUVÉE, elle aussi : une maladie qui ronge la Force depuis
			# quatre tours ne doit pas repartir de zéro parce qu'on a rechargé la partie. On garde
			# la plus forte des entrées du même état (un état n'a qu'une entrée, mais plusieurs de
			# ses effets peuvent en porter).
			par_statut[id] = {
				"statut": id,
				"nom": str(etat.get("nom", "")),
				"effet": null,
				"valeur": maxi(int(deja.get("valeur", 0)), int(etat.get("valeur", 0))),
				"tours": maxi(int(deja.get("tours", 0)), int(etat.get("tours_restants", 0))),
				# ⭐ ET SON HORLOGE, quand elle en a une : le temps qu'il lui restait, et le temps
				# écoulé depuis son dernier tic — sans quoi une maladie rechargée repartirait pour
				# trois jours pleins, et rongerait à contretemps.
				"heures": maxf(float(deja.get("heures", 0.0)), float(etat.get("heures_restantes", 0.0))),
				"tic": maxf(float(deja.get("tic", 0.0)), float(etat.get("heures_depuis_le_tic", 0.0))),
				# ⭐⭐⭐ LES DEUX MARQUES DU LANCEMENT VOYAGENT AVEC L'ÉTAT (voir ajouter_etat) : sans elles,
				# un renfort lancé au camp perdrait son lanceur en traversant une sauvegarde, et la levée
				# n'aurait plus rien à comparer au retour. On garde la plus forte, comme la force et la durée.
				"niveau_lanceur": maxi(int(deja.get("niveau_lanceur", 0)), int(etat.get("niveau_lanceur", 0))),
				"niveau_slot": maxi(int(deja.get("niveau_slot", -1)), int(etat.get("niveau_slot", -1))),
				# ⭐⭐⭐⭐⭐ ET LE NIVEAU DU SORT (25 déc. 2026) : la levée du 5e le compare à l'emplacement
				# qu'elle dépense, donc il doit traverser la sauvegarde comme les deux autres. Plus fort, lui
				# aussi : c'est la règle des marques (voir _marques_du_statut).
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
			# ⭐⭐⭐ ET LES DEUX MARQUES DU LANCEMENT, comme pour un état du catalogue (voir ajouter_etat).
			"niveau_lanceur": int(etat.get("niveau_lanceur", 0)),
			"niveau_slot": int(etat.get("niveau_slot", -1)),
			# ⭐⭐⭐⭐⭐ ET LE NIVEAU DU SORT, comme pour un état du catalogue.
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
			# ⭐⭐⭐ LES MARQUES DU LANCEMENT SE REPOSENT AVEC L'ÉTAT (voir ajouter_etat) : le catalogue
			# redonne l'état, la sauvegarde lui rend SON lanceur et SON emplacement.
			appliquer_statut(id, tours, "", null, false, 0, false,
					int(entree.get("niveau_lanceur", 0)), int(entree.get("niveau_slot", -1)),
					int(entree.get("niveau_sort", 0)))
			# ⭐ CE QUI S'ÉTAIT ACCUMULÉ SE REPOSE TEL QUEL : le catalogue redonne l'état et sa
			# formule (il ne sait rien du passé), et c'est la valeur sauvegardée qui rend à la
			# maladie les points qu'elle avait déjà rongés.
			var valeur_sauvee := int(entree.get("valeur", 0))
			if valeur_sauvee != 0:
				for i in range(premier_effet, etats_actifs.size()):
					etats_actifs[i]["valeur"] = valeur_sauvee
			# ⭐ ⚠️ ET SON HORLOGE : le catalogue redonne l'état avec sa durée PLEINE (trois jours de
			# maladie). Ce qu'il lui restait vraiment est dans la sauvegarde, et il faut le reposer
			# AVANT que le prochain pas de temps ne la fasse ronger.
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
	return restaures

## À appeler au début ou à la fin du tour de l'entité en combat
func traiter_debut_tour() -> Array[String]:
	var logs: Array[String] = []
	# ⭐ L'ÉCHÉANCE DES PV EMPRUNTÉS PASSE EN PREMIER : les points prêtés se remboursent avant que le
	# tour ne commence, et une fiche que l'échéance ramène à zéro tombe ici même (voir
	# FicheEntite.rembourser_les_pv_temporaires).
	logs.append_array(rembourser_les_pv_temporaires(true))

	# ⭐⭐⭐ UNE CAPACITÉ PASSIVE APPLIQUE CE QU'ELLE PORTE, EN PERMANENCE — ELLE NE SE REJOUE PAS CHAQUE
	# TOUR (correction de l'auteur, 16 déc. 2026 : « je ne disais pas que les capacités passives se
	# déclenchent à chaque tour ! Les capacités passives procurent un bonus ou un effet appliqué en
	# permanence. Ici on a l'effet regeneration appliqué (le statut) au niveau 10 -> c'est le STATUT qui
	# applique l'effet à chaque round dans sa définition comme le poison. La capacité passive applique juste
	# le statut de façon PERMANENTE. On peut très bien avoir une autre capacité passive qui donnerait +2 en
	# force (et là il n'y aurait aucun sens que ce soit chaque tour !) »).
	#
	# Donc, au début de chaque tour, on MAINTIENT ce que la passive applique — et rien de plus :
	#   • un effet qui POSE UN ÉTAT (`statut_inflige`) le pose ici, PERMANENT, sur son porteur — et sur lui
	#     seul, une passive n'appartenant qu'à lui. La FORCE de l'état vient de l'effet qui l'applique (voir
	#     `_effet_par_tour`), et c'est L'ÉTAT qui travaille ensuite, à SON rythme : un soin par round comme
	#     le poison, une fois pour toutes comme la cachette ;
	#   • tout le reste — un « +2 en Force » — n'a RIEN à faire ici : `_modificateurs` le lit en permanence,
	#     et c'est déjà fait. Le jouer au tour le compterait deux fois, sans aucun sens.
	# ⚠️ ON NE REPOSE PAS un état déjà là : le reposer relancerait sa durée à chaque tour, et empilerait ce
	# qu'un état non cumulable doit garder unique.
	# ⚠️ `resistible` reste FAUX : ce n'est pas une infliction SUBIE, c'est la créature elle-même qui la
	# porte — la même prudence que pour tout ce que le moteur pose lui-même (voir appliquer_statut).
	for passive in get_capacites_passives():
		if passive == null:
			continue
		# ⚠️ LES TROIS LISTES d'effets, comme `contient_un_effet` : une Régénération importée range son
		# effet dans `effets_hit` (le fichier du bestiaire l'écrivait comme une touche).
		for liste in [passive.effets, passive.effets_hit, passive.effets_miss]:
			for element in liste:
				var effet: EffetCapacite = element
				if effet == null:
					continue
				# ⭐⭐⭐⭐ UN EFFET PEUT PORTER PLUSIEURS ÉTATS (5 janv. 2027) : l'ancien champ singulier de la
				# fiche n'existe plus, et c'est la porte de l'effet qui les rend — un par état, sans doublon.
				for etat_de_la_passive in effet.les_etats_infliges():
					if a_le_statut(etat_de_la_passive):
						continue
					logs.append_array(appliquer_statut(
						etat_de_la_passive, -1, passive.nom, effet, true, effet.niveau_effet, false
					))

	# ⭐⭐⭐ LES RIPOSTES INSCRITES PAR UN EFFET SE DÉCOMPTENT COMME LES ÉTATS (17 déc. 2026) : une protection
	# « durée X rounds » doit tomber au bout de X tours, sans quoi elle tiendrait toute la partie. PERMANENT ne
	# bouge jamais — exactement la règle des états, juste en dessous.
	for i in range(ripostes_actives.size() - 1, -1, -1):
		var riposte: Dictionary = ripostes_actives[i]
		if int(riposte.tours_restants) == PERMANENT:
			continue
		riposte.tours_restants = int(riposte.tours_restants) - 1
		if int(riposte.tours_restants) <= 0:
			logs.append("La riposte de %s s'éteint" % str(riposte.nom))
			ripostes_actives.remove_at(i)

	# ⭐⭐⭐ UNE SEULE LIGNE PAR ÉTAT (18 déc. 2026, retour de l'auteur : « quand un personnage sort de sa
	# posture défensive la ligne de texte est écrite deux fois »).
	# ⚠️⚠️ LA CAUSE EST LA FORME MÊME DE `etats_actifs` : la liste porte UNE ENTRÉE PAR EFFET, et l'état
	# « Défense » en a DEUX (+2 en CA, +2 aux sauvegardes). Chacune se décomptait, chacune s'annonçait —
	# mot pour mot la même phrase. On continue de décompter ENTRÉE PAR ENTRÉE (elles vivent et tombent
	# ensemble), mais le JOURNAL ne répète pas ce qu'il vient de dire.
	var deja_dits := {}
	for i in range(etats_actifs.size() - 1, -1, -1):
		var etat: Dictionary = etats_actifs[i]
		var eff: EffetCapacite = etat.effet
		
		# 1. LE TIC DE CE QUI DURE (Poison, Saignement, Régén, MALADIE) — mais SEULEMENT s'il se compte
		# en TOURS : un état qui a une PÉRIODE EN HEURES (une maladie) se joue sur l'horloge de ville,
		# jamais au round (voir avancer_le_temps). Un poison mord à chaque tour, une maladie ronge
		# toutes les six heures, et les deux ne se rencontrent jamais.
		# ⚠️ `eff` peut être nul : un état qui n'est qu'une RÈGLE (Charmé, Aveugle, un état de
		# script) n'a aucun effet à dérouler — seule sa durée court.
		if eff != null and eff.declencher_chaque_tour and float(etat.get("periode_heures", 0.0)) <= 0.0:
			_tic_d_un_etat(etat, logs)
				
		# 2. Décompte de la durée. PERMANENT ne bouge JAMAIS : c'est ce qui distingue une paralysie
		# (que seule une capacité lève) d'un étourdissement (qui passe tout seul).
		if etat.tours_restants != PERMANENT:
			etat.tours_restants -= 1
			if etat.tours_restants <= 0:
				var phrase := "L'effet %s sur %s se dissipe." % [etat.nom, nom]
				if not deja_dits.has(phrase):
					deja_dits[phrase] = true
					logs.append(phrase)
				# ⚠️ LA FICHE A PU MOURIR PENDANT CE TIC (`_tic_d_un_etat` l'appelle) : sa chute a VIDÉ la liste
				# (voir tomber_si_mort), et elle ne contient plus que sa mort — une entrée de plus n'y a donc
				# plus sa place. Sans cette garde, l'index i désignerait la mort elle-même.
				if est_vivant() and i < etats_actifs.size():
					etats_actifs.remove_at(i)
			
	return logs


## ⭐ LE TIC D'UN EFFET QUI DURE — LE MÊME CODE POUR LES DEUX HORLOGES. Un poison le joue au tour de
## combat (`traiter_debut_tour`), une maladie toutes les six heures de ville (`avancer_le_temps`) :
## ce qui change est le RYTHME, jamais la façon de frapper, de soigner ou de ronger.
##
##   • `DAMAGE` : des dégâts, qui traversent les mêmes défenses qu'un coup d'épée — l'absorption
##     comprise, elle rend des PV ;
##   • `HEAL` : des PV rendus, jamais au-delà du maximum (`rendre_pv`) ;
##   • `CURSE` / `BOOST` : la valeur de l'entrée S'ÉPAISSIT du tirage. C'est ce qui fait qu'une
##     maladie s'installe au lieu de simplement repasser, et c'est `_modificateurs` qui la lit.
##
## ⚠️ La valeur est TIRÉE À CHAQUE TIC : un poison « 1d3 » ne fait pas toujours 3, une maladie ne
## ronge pas toujours autant. C'est ce qui la distingue d'un bonus posé une fois pour toutes, dont
## la valeur est tirée à l'application et ne bouge plus.
## ⚠️ Ce qui a été rongé REVIENT quand l'état se dissipe : l'entrée s'en va avec lui, et le total
## relu sur la fiche suit donc exactement la maladie. Deux états sur la même valeur ne se cumulent
## PAS — c'est le PLUS FORT qui compte, comme partout ailleurs (voir _gagnant_des_non_cumulables).
func _tic_d_un_etat(etat: Dictionary, logs: Array[String]) -> void:
	var eff: EffetCapacite = etat.effet
	if eff == null:
		return
	# ⚠️ ON NE TIC PLUS SUR UN CORPS : une maladie qui vient d'emporter sa victime a déjà effacé les
	# états (`tomber_si_mort`), mais la boucle peut encore tenir l'entrée entre ses mains — sans cette
	# garde, elle annoncerait un dernier « il se dégrade » après la mort.
	if not est_vivant():
		return
	# ⭐ LE JET QUI RÉSISTE AU TIC : la victime peut échapper à CETTE période — sans guérir pour
	# autant. C'est le cas d'une maladie qui ronge : elle laisse respirer, elle ne se dissipe pas.
	var statut := Statuts.get_statut(str(etat.get("statut", "")))
	if statut != null and statut.resiste_au_tic and _resiste_au_tic(statut):
		logs.append("%s résiste à %s : ce tic ne lui fait rien." % [nom, statut.nom])
		return
	var valeur_du_tour: int = etat.valeur
	if not eff.formule.is_empty():
		# ⭐ LE NIVEAU D'EFFET EST RELU ICI, sur l'ENTRÉE (voir ajouter_etat) : un poison de niveau 3
		# ronge trois fois sa formule à chaque tic — et « les dés sont tirés à chaque tic » reste vrai.
		# ⚠️ `niveau_de_l_effet` : `niveau_effet` est un CHAMP de cette classe, on ne le masque pas.
		var niveau_de_l_effet := int(etat.get("niveau", 0))
		valeur_du_tour = maxi(0, DiceUtils.get_value(eff.formule_effective(0, 0, niveau_de_l_effet)))
	if eff.type == GameConstants.Effect.DAMAGE:
		# Le poison, la brûlure ou le saignement traversent les MÊMES défenses qu'un coup d'épée :
		# on ne brûle pas un élémentaire de feu. Seule l'absorption rend des PV — c'est la même
		# règle qu'en combat (voir ReglesCombat.mitiger).
		# ⭐⭐⭐ L'ÉTAT QUI RONGE PORTE SA PROPRE CATÉGORIE (7 janv. 2027) : elle descend avec ses dégâts, comme
		# celle d'un sort lancé — voir EffetCapacite.categorie_de_la_source et GameConstants.rarete_perce.
		var defenses := ReglesCombat.mitiger(
			valeur_du_tour, eff.type_degats, self, eff.categorie_de_la_source())
		if defenses.degats > 0:
			subir_degats(defenses.degats)
			logs.append("%s subit %d dégâts (%s)." % [nom, defenses.degats, etat.nom])
		else:
			logs.append("%s ne subit aucun dégât (%s)." % [nom, etat.nom])
		if defenses.soins > 0:
			rendre_pv(defenses.soins)
			logs.append("%s absorbe %d PV (%s)." % [nom, defenses.soins, etat.nom])
	elif eff.type == GameConstants.Effect.HEAL:
		# ⚠️ `rendre_pv`, jamais le plafond écrit à la main : au-dessus du maximum (un emprunt de PV
		# temporaires en cours), une régénération ne rend RIEN — et elle ne doit surtout pas retirer
		# des PV. Le journal annonce ce qui a été réellement rendu.
		var rendus := rendre_pv(valeur_du_tour)
		logs.append("%s récupère %d PV (%s)." % [nom, rendus, etat.nom])
	elif eff.type == GameConstants.Effect.CURSE or eff.type == GameConstants.Effect.BOOST:
		var portrait := _portrait_des_caracteristiques()
		etat.valeur += valeur_du_tour
		var sens := "se dégrade" if eff.type == GameConstants.Effect.CURSE else "se renforce"
		logs.append("%s %s : %s %s%d (%s)." % [
			nom, sens, GameConstants.get_nom_cible_effet(eff.cible_stat),
			"-" if eff.type == GameConstants.Effect.CURSE else "+",
			valeur_du_tour, etat.nom,
		])
		# ⭐ RONGER PEUT TUER : une caractéristique qui TOMBE à zéro emporte la victime, sur-le-champ.
		var mort := verifier_mort_par_les_caracteristiques(portrait)
		if not mort.is_empty():
			logs.append(mort)


## LE JET QUI LIBÈRE, au début du tour : un état dont le catalogue donne un seuil peut se dissiper
## ici — « Ragnar se libère de Paralysie ! ».
##
## Le seuil vient de l'ÉTAT, comme dans le classeur qui l'écrit en dur (`ArenaCombat.frm:467-483` :
## Constitution contre 80 pour la paralysie, Mental contre 70 pour le sommeil). Le JET, lui,
## appartient au système : chacun a son `jet_de_sauvegarde_d_effet`, et le d100 a en plus son
## `jet_de_sauvegarde(valeur, seuil)`.
##
## ⚠️ En d20, seule la 5e ÉDITION honore ce jet : la 3e et la 4e ne connaissent que la durée —
## c'est l'édition de la FICHE qui tranche, il n'y a donc aucun réglage à dupliquer par état.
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
		# ⭐ UN ÉTAT QUI RÉSISTE À SES TICS NE SE LIBÈRE PAS PAR SON JET : sa sauvegarde sert à
		# échapper au tic de la période (voir _resiste_au_tic), jamais à se soigner — une maladie ne
		# s'arrête pas parce qu'on a bien dormi une nuit, il faut un remède.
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
			# ⭐ LA SAUVEGARDE DU POUVOIR D'ABORD : c'est celle qui a jugé l'état au moment où il a
			# été posé, avec SA caractéristique et SA difficulté écrite. « Repeat the saving throw
			# at the end of each of its turns » n'a de sens qu'avec elles — et quand le pouvoir ne
			# la répète PAS, il n'y a aucun jet à rejouer : la sauvegarde a eu lieu une fois, pour
			# toutes (l'état tient alors sa durée).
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
			# ⚠️ TOUTES les entrées de l'état, et pas seulement celle-ci : un état pose une entrée
			# PAR EFFET (une paralysie en a trois), et n'en retirer qu'une laisserait ses malus
			# derrière elle.
			var id_etat := str(etat.get("statut", ""))
			if not id_etat.is_empty():
				retirer_statut(id_etat)
			else:
				etats_actifs.remove_at(i)
			logs.append("%s se libère de %s !" % [nom, statut.nom])
		else:
			logs.append("%s reste sous l'emprise de %s." % [nom, statut.nom])
	return logs


## LA FIN DU COMBAT : les états TEMPORAIRES s'effacent (le RemoveTemporaryStatus du classeur :
## Défense, Sommeil, Sceau, les états de script). Les autres — poison, paralysie, maladie, une
## malédiction — RESTENT après la bataille, et demandent un soin ou une nuit de repos.
## Rend le nom des états levés, pour que l'écran puisse le dire.
func retirer_etats_temporaires() -> PackedStringArray:
	var leves := PackedStringArray()
	for statut in Statuts.get_temporaires():
		if retirer_statut(statut.id) > 0:
			leves.append(statut.nom)
	# ⭐⭐⭐ ET LES EFFETS QUE LEUR PROPRE DURÉE DÉSIGNE COMME TEMPORAIRES (21 déc. 2026) : la case
	# `EffetCapacite.temporaire` est L'UNIQUE exception de la doctrine des durées — « si on veut juste un effet
	# qui se termine à la fin du combat, on met PERMANENT avec la case temporaire ». Elle couvre ce qu'aucun
	# état du catalogue ne nomme : un renfort fabriqué par les colonnes du classeur (un boost de MDF, un
	# bouclier) n'a AUCUN identifiant d'état, donc rien d'autre ne pouvait le lever — mesuré le 21 déc. 2026 :
	# il suivait le héros après la bataille, indéfiniment.
	# ⚠️ `dispellable` garde le dernier mot, comme pour la levée ordinaire : ce qui refuse une délivrance (un
	# don, une passive) n'est pas non plus emporté par la fin d'une rencontre.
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
	# ⭐⭐⭐ LES RIPOSTES INSCRITES PAR UN EFFET NE SURVIVENT PAS À LA RENCONTRE, comme les états temporaires :
	# une protection de combat est une protection de combat (voir ajouter_riposte). Celles qu'un SORT permanent
	# aurait posées pour la sortie n'existent pas encore — le jour où elles existeront, c'est ici qu'il faudra
	# les distinguer, et nulle part ailleurs.
	for riposte in ripostes_actives:
		leves.append(str(riposte.nom))
	ripostes_actives.clear()
	return leves


## Durée (en tours de combat) donnée à un effet à durée longue lancé hors combat : il tient donc
## toute la sortie.
##
## ⭐ DEPUIS L'HORLOGE DE VILLE, un état peut aussi se compter EN HEURES (`heures_restantes`, voir
## appliquer_statut_pour_heures) : c'est ce que font les sacrements du temple, et cette durée-là
## passe avant celle-ci, à l'affichage comme à l'échéance.
const DUREE_LONGUE_HORS_COMBAT: int = 999

## Applique un effet de capacité hors combat (au camp) : soins, restauration de
## mana/vigueur, bénédiction, malédiction, délivrance. Renvoie une phrase pour le
## journal, ou "" si l'effet n'a pas de sens hors combat (les dégâts, par exemple).
##
## ⭐⭐⭐ LES MARQUES DU LANCEMENT (voir `ajouter_etat`) : le niveau de qui lance et l'emplacement qu'il dépense.
## C'est la MÊME information que la levée lira pour décider (`dissiper_les_etats`), parce que c'est le même
## lancement — que la cible reçoive un état ou qu'on la délivre.
## ⚠️ `bonus_du_jet` est le modificateur d'incantation du lanceur, pour le jet de la levée de l'édition 5 :
## celui qui tient le personnage le donne (voir LancementsDeCamp). Un service du monde, qui n'est le lancement
## de personne, le laisse à 0 — exactement comme il laisse les deux marques à leurs sentinelles.
func appliquer_effet_hors_combat(effet: EffetCapacite, nom_source: String,
		niveau_lanceur: int = 0, niveau_slot: int = -1, bonus_du_jet: int = 0,
		niveau_sort: int = 0) -> String:
	if effet == null:
		return ""
	# ⭐⭐⭐⭐⭐ LE TYPE D'ENTITÉ DE L'EFFET (12 janv. 2027) : un effet qui vise un type précis ne touche pas les
	# autres entités, hors combat comme en combat (camp, temple, événement de voyage, piège, terrain).
	if not effet.s_applique_a_l_entite(self):
		return ""

	# ⭐⭐⭐⭐⭐ LA FORMULE EFFECTIVE, ET NON LA FORMULE NUE (25 déc. 2026) : hors combat comme en combat, une valeur
	# de sort suit le NIVEAU DE SON LANCEUR, donc un « caster level bonus » — un soin de camp lancé par un
	# personnage de haut niveau rend plus. ⚠️ Ce niveau ARRIVE PAR L'APPELANT (voir LancementsDeCamp, qui passe
	# `niveau_de_lanceur()`), et tous les appelants qui n'ont pas de lanceur — la fatigue, la charge, un piège,
	# un événement de voyage, un service du temple — passent 0 : leur valeur ne bouge pas d'un point.
	# ⚠️ Aucun palier d'emplacement ici : le camp ne surclasse pas, il n'y a donc aucun « slots_en_plus » à lire.
	var valeur := DiceUtils.get_value(effet.formule_effective(niveau_lanceur, 0, 0))

	match effet.type:
		GameConstants.Effect.HEAL:
			# Soins : on n'annonce jamais "0 PV", on dit que la réserve est déjà pleine
			match effet.cible_stat:
				GameConstants.EffectTarget.MP:
					if mp_actuels >= get_mp_max_totale():
						return "%s a déjà toute sa réserve de %s" % [nom, GameConstants.get_nom_reserve_magie()]
					var rendu_mp := mini(get_mp_max_totale() - mp_actuels, maxi(1, valeur))
					mp_actuels += rendu_mp
					return "%s récupère %d %s" % [nom, rendu_mp, GameConstants.get_nom_reserve_magie()]
				GameConstants.EffectTarget.SP:
					if sp_actuels >= get_sp_max_totale():
						return "%s a déjà toute sa réserve de %s" % [nom, GameConstants.get_nom_reserve_sp()]
					var rendu_sp := mini(get_sp_max_totale() - sp_actuels, maxi(1, valeur))
					sp_actuels += rendu_sp
					return "%s récupère %d SP" % [nom, rendu_sp]
				GameConstants.EffectTarget.PV_TEMPORAIRES:
					# ⭐ Un emprunt se prend AUSSI au camp (un rituel, une potion de vigueur) : il y
					# tient toute la sortie comme les autres effets de durée longue, faute de
					# décompte en heures (voir DUREE_LONGUE_HORS_COMBAT).
					var duree_temp := effet.duree_tours
					if effet.duree_type in [GameConstants.EffectDuration.HOURS,
							GameConstants.EffectDuration.PERMANENT]:
						duree_temp = DUREE_LONGUE_HORS_COMBAT
					return ajouter_pv_temporaires(maxi(1, valeur), nom_source, maxi(duree_temp, 1))
				_:
					if pv_actuels >= get_pv_max_totale():
						return "%s a déjà tous ses PV" % nom
					var avant_pv := pv_actuels
					var rendu_pv := mini(get_pv_max_totale() - pv_actuels, maxi(1, valeur))
					pv_actuels += rendu_pv
					# ⭐ Un soin qui relève un corps défait aussi sa mort (voir revenir_si_releve) :
					# c'est ce que fait un réveil, et cela se dit avant la phrase des PV.
					var releve := avant_pv <= 0
					revenir_si_releve(avant_pv)
					var phrase_pv := "%s récupère %d PV" % [nom, rendu_pv]
					return "%s revient à lui ! %s" % [nom, phrase_pv] if releve else phrase_pv

		GameConstants.Effect.BOOST, GameConstants.Effect.CURSE:
			# ⭐⭐⭐ LA DURÉE SUIT LA DOCTRINE (21 déc. 2026, voir horloges_d_une_duree), et elle est traduite au
			# MÊME endroit qu'en combat : `poser_un_effet_durable`. Hors combat, une durée écrite en ROUNDS se
			# compte en MINUTES d'horloge, une durée en HOURS en heures, PERMANENT n'a pas d'échéance — et
			# l'option `temporaire` reste l'exception, levée à la fin d'une rencontre.
			#
			# ⚠️ CE QUE CE BLOC FAISAIT AVANT, et qui n'a plus lieu d'être : un effet sans durée déclarée était
			# posé pour UN tour (`maxi(duree, 1)`), et PERMANENT ne se décomptait pas du tout. La correction du
			# 20 déc. 2026 pour la FATIGUE tient toujours — `Fatigue._malus` pose son palier en PERMANENT et
			# non dissipable — et une condition qui doit survivre à une rencontre se pose de la même façon.
			poser_un_effet_durable(nom_source, effet, valeur, 0, true, niveau_lanceur, niveau_slot,
					niveau_sort)
			var signe := GameConstants.formater_modificateur(valeur)
			if effet.type == GameConstants.Effect.CURSE:
				signe = GameConstants.formater_modificateur(-valeur)
				return "%s subit %s (%s)" % [nom, nom_source, signe]
			return "%s bénéficie de %s (%s)" % [nom, nom_source, signe]

		GameConstants.Effect.CURE_STATUT:
			# ⭐⭐⭐⭐⭐ LA LEVÉE QUI NE PREND QUE CE QU'ELLE NOMME (5 janv. 2027, voir GameConstants.Effect) : c'est
			# la forme que la FICHE d'une capacité portait depuis toujours.
			# ⚠️⚠️ ELLE NE LÈVE RIEN ICI, ET C'EST VOULU : au camp, c'est `LancementsDeCamp.lancer` qui retire les
			# états et qui le DIT, état par état (« X n'a plus « poison » ») — c'est son journal, et une levée faite
			# ici lui laisserait les mains vides : elle ne trouverait plus rien à annoncer, et le joueur ne lirait
			# plus qu'« est délivré (4 états levés) » là où il lisait quatre lignes. La levée EN COMBAT, elle, est
			# faite par ApplicationEffets et par la porte de la capacité.
			return ""

		GameConstants.Effect.DISPEL:
			# ⭐⭐⭐ LA MÊME RÈGLE QU'AILLEURS (voir dissiper_les_etats) : c'est l'EFFET qui dit ce que sa
			# levée sait prendre. Liste vide = universelle ; sinon ses catégories. ⚠️ La liste des
			# dispels EXISTANTS vaut `[curse]`, donc leur sens ne change pas d'un pouce.
			# ⭐⭐⭐⭐⭐ ET ELLE PASSE SES PROPRES MARQUES (25 déc. 2026) : une levée est elle aussi un
			# LANCEMENT, donc elle a un niveau de lanceur, un emplacement dépensé et le modificateur de sa
			# caractéristique — les mêmes nombres qu'elle pose sur les états qu'elle lance, aux mêmes
			# endroits. Sans eux, les deux règles de levée n'auraient rien à comparer.
			var refus: Array[String] = []
			var nb_levees := dissiper_les_etats(effet.categories_dispel, effet.methode_dispel,
					niveau_lanceur, niveau_slot, bonus_du_jet, effet.statuts_leves, refus)
			# ⭐ RIEN À DIRE QUAND RIEN N'EST LEVÉ : un remède qui nomme l'état qu'il guérit
			# (voir `EffetCapacite.statuts_leves`, la forme qui a remplacé le champ d'une fiche) n'a aucune
			# malédiction à retirer, et « délivré
			# (0 malédiction levée) » serait une phrase absurde dans le journal. C'est l'ÉTAT qui
			# parlera, juste après (voir LancementsDeCamp.lancer).
			# ⭐ ON COMPTE DES ÉTATS, PAS SEULEMENT DES MALÉDICTIONS (demande de l'auteur) : une levée
			# peut désormais prendre une maladie ou tout autre état selon ce qu'elle annonce.
			# ⭐⭐⭐ SAUF SI QUELQUE CHOSE A RÉSISTÉ : là, il y a bien une phrase à dire, et c'est même la
			# seule qui explique pourquoi l'état est toujours là. Le silence ne vaut que pour une levée
			# qui n'avait rien à prendre.
			var phrases: Array[String] = []
			if nb_levees > 0:
				phrases.append("%s est délivré (%d état(s) levé(s))" % [nom, nb_levees])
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
# Les tables de progression vivent dans la CLASSE (DefinitionClasse — et son .tres quand elle en a
# un ; le code n'est que le défaut). Ici on ne fait que les APPLIQUER à une fiche concrète, en
# travaillant toujours par ÉCART entre deux niveaux : une montée de niveau n'écrase donc jamais ce
# qui vient des objets, des dons ou d'une autre source.

## L'XP ACQUISE par cette fiche (un personnage qui monte de niveau). Le second champ, plus bas,
## est l'XP qu'un MONSTRE rapporte : deux choses différentes, d'où deux champs et pas quatre.
@export var xp_actuelle: int = 0
## Le REPOS a-t-il autorisé la montée ? En d100 la règle est immédiate et ce champ ne sert à rien ;
## ailleurs il faut avoir dormi : l'auberge ou le campement du donjon le posent à vrai (voir
## FicheEntite.se_reposer_selon), et une montée le consomme — un repos, un niveau.
@export var montee_autorisee: bool = false


## Tables de progression de la classe de cette fiche
func get_definition_classe() -> DefinitionClasse:
	return DefinitionsPersonnage.get_classe(classe)


## Définition de sa race
func get_definition_race() -> DefinitionRace:
	return DefinitionsPersonnage.get_race(race)


## ⭐⭐⭐⭐⭐ LA DÉFINITION DE SON BACKGROUND, ou null — et c'est le CAS NORMAL, pas un défaut.
##
## ⚠️⚠️ NULL A DEUX CAUSES, ET AUCUNE N'EST UNE ERREUR : la fiche ne nomme aucun passé (tout le bestiaire, et tout
## personnage d'un jeu sans backgrounds), ou elle en nomme un que le catalogue ne porte plus (l'auteur a retiré la
## fiche). Les trois portes de la création se contentent donc de ne RIEN ajouter — c'est pour ça que
## `appliquer_background` n'a pas de ligne « définition absente » à écrire, contrairement à `appliquer_race`.
func get_definition_background() -> DefinitionBackground:
	return DefinitionsPersonnage.get_background(background)


## ⭐⭐⭐⭐⭐ LA DÉFINITION DE SA SOUS-CLASSE, ou null — le cas normal d'un personnage qui n'en a pas (tout le bestiaire,
## et tout personnage d'une classe qui n'ouvre rien).
##
## ⚠️ ⚠️ NULL A DEUX CAUSES, ET AUCUNE N'EST UNE ERREUR : la fiche n'en nomme aucune (la sous-classe n'a pas encore
## été choisie), ou elle en nomme une que le catalogue ne porte plus. Les portes qui la lisent se contentent alors de
## ne RIEN ajouter à ce que la classe donne — c'est ce qui fait qu'une fiche sans sous-classe se comporte exactement
## comme avant ce chantier.
func get_definition_sous_classe() -> DefinitionSousClasse:
	return DefinitionsPersonnage.get_sous_classe(sous_classe)


## Ce personnage a-t-il déjà choisi sa voie ?
func a_une_sous_classe() -> bool:
	return get_definition_sous_classe() != null


## La race autorise-t-elle cette classe ? ⭐ C'est SA règle, et elle seule : `DefinitionRace`
## `classes_autorisees`, écrite dans le fichier de la race. Aucune restriction n'est imposée de
## l'extérieur, et une liste vide — le cas de toutes les races qui ne disent rien — ouvre tout.
func classe_autorisee() -> bool:
	return DefinitionsPersonnage.peut_embrasser(race, classe)


## Le nombre de coups qu'une action « attaquer avec une arme » porte : la table de la classe,
## plus ce que les objets et les états y ajoutent (voir combat.gd, executer_et_annoncer_salve).
## Jamais moins d'un coup — on attaque toujours au moins une fois.
##
## ⚠️ On passe par get_stat_totale, comme pour n'importe quelle statistique : un don ou un état
## peut donc viser `EffectTarget.NB_ATTAQUES` (« ce guerrier frappe deux fois »). C'est le SEUL
## point de lecture : combat.gd et la fiche s'y adressent tous les deux.
func get_nb_attaques() -> int:
	return maxi(1, get_stat_totale("nb_attaques"))


## ⭐⭐⭐⭐⭐ LE NOMBRE D'ACTIONS STANDARD DU TOUR, EFFETS COMPRIS (11 janv. 2027) — la seule porte de lecture de
## `actions`. Un effet BOOST/CURSE qui vise `EffectTarget.ACTIONS` s'ajoute à la base de la fiche (« Hâte : +1
## action »), et `ActionsDeCombat.reinitialiser_le_tour` verse ce total dans `actions_restantes`.
## ⚠️ Jamais négatif : une malédiction qui retire l'action laisse zéro action, pas un tour en dette.
func get_actions_max_totales() -> int:
	return maxi(0, get_stat_totale("actions"))


## ⭐⭐⭐⭐⭐ LE NOMBRE D'ACTIONS MINEURES DU TOUR, EFFETS COMPRIS (11 janv. 2027) — le pendant exact du précédent
## pour `EffectTarget.ACTIONS_MINEURES` et `minor_actions_restantes`.
func get_actions_mineures_max_totales() -> int:
	return maxi(0, get_stat_totale("actions_mineures"))


## Applique les tables de la classe à un personnage de NIVEAU 1 : attaque, sauvegardes,
## mana / SP / emplacements de départ, style de coût des sorts et mémorisation.
## À appeler à la création du personnage (pas à chaque chargement).
func appliquer_definition_classe() -> Array[String]:
	var logs: Array[String] = []
	var def_classe := get_definition_classe()
	if def_classe == null:
		logs.append("%s n'a pas de définition de classe." % nom)
		return logs

	level = 1
	xp_actuelle = 0

	# Les modificateurs de DÉPART de la classe : même mécanique que ceux d'une race (ils sont
	# écrits dans les caractéristiques de base), et AVANT les PV — la Constitution de départ
	# compte dans les PV du niveau 1 quand la classe le prévoit (pv_bonus_constitution).
	var changes := PackedStringArray()
	var def_race := get_definition_race()
	for stat in def_classe.modificateurs_stats:
		# ⭐ ET CE QU'UNE RACE N'A PAS RESTE À ZÉRO : le profil d'une classe ne rend pas un esprit à
		# un cyborg (voir DefinitionRace.sans_caracteristiques). Sans cette garde, la classe — qui
		# s'applique APRÈS la race à la création — remettrait la caractéristique en place.
		if def_race != null and def_race.n_a_pas(stat):
			continue
		var delta := def_classe.get_modificateur(stat, 1)
		if delta == 0:
			continue
		_ajouter_stat_base(stat, delta)
		changes.append("%s %s" % [stat, GameConstants.formater_modificateur(delta)])
	if not changes.is_empty():
		logs.append("Caractéristiques de la classe : %s" % ", ".join(changes))

	# ⭐⭐⭐⭐⭐ LA TABLE D'ATTAQUE NE SE GRAVE PLUS EN d20 (5 janv. 2027) : elle est LUE, par le terme
	# (`get_terme_edition("attaque")` rend le terme de la fiche ou de sa classe PLUS cette table — voir
	# `terme_attaque`). La graver ici EN PLUS la comptait deux fois, puisque le terme la relit : mesuré le
	# 5 janv. 2027, une classe déclarant « niveau / 2 » donnait 4 au niveau 5 au lieu de 2, et « 1 » donnait 2.
	# ⚠️⚠️ LES AUTRES SYSTÈMES LA GARDENT : le d100 et le SRPG ne passent PAS par le terme d'édition (leur
	# attaque part de la Force et de ce champ — voir get_stat_totale), et leurs classes ne déclarent aucune
	# table aujourd'hui (mesuré) : rien ne change pour eux.
	if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
		bonus_attaque = def_classe.get_attaque(1)
	# Les attaques par action, par ÉCART autour d'une base de 1 : une fiche qui en porte déjà
	# davantage (un monstre à trois griffes, un objet qui en donne une) garde son avance.
	nb_attaques = maxi(1, nb_attaques + def_classe.get_attaques(1) - 1)
	vigueur = def_classe.get_sauvegarde("vigueur", 1)
	reflexe = def_classe.get_sauvegarde("reflexe", 1)
	volonte = def_classe.get_sauvegarde("volonte", 1)
	# ⭐⭐⭐ LES TROIS CHAMPS NE PORTENT QUE LA TABLE DE LA CLASSE — rien d'autre. La CARACTÉRISTIQUE,
	# elle, se lit EN DIRECT dans get_stat_totale (voir get_part_de_caracteristique_de_sauvegarde),
	# comme la Dextérité de la CA : la Vigueur prend la meilleure de la Force et de la Constitution,
	# les Réflexes de l'Intelligence et de la Dextérité, la Volonté de la Sagesse et du Charisme.
	# ⚠️⚠️ NE PAS LA GRAVER ICI : elle serait comptée deux fois, ET figée à la création — plus rien
	# ne la ferait suivre (ni un objet, ni un buff, ni une montée de caractéristique).
	# ⚠️ La MAÎTRISE de la classe ne s'écrit PAS ici non plus : c'est get_terme_edition qui l'ajoute,
	# et seulement à ce qui est maîtrisé (les trois sauvegardes en 4e, celles de la liste en 5e).

	# La réserve magique du niveau 1 : une valeur FIXE d'abord (le classeur du d100 donne 16 TP à
	# Alys), puis la table `mana`, puis le dé `de_mp` — dont on prend le MAXIMUM, comme pour le dé
	# de vie.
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
	# ⚠️ LA PORTE DE LA FICHE, plus celle de la classe seule (6 janv. 2027) : elle SOMME la classe et sa sous-classe, et
	# c'est ce qui fait qu'un GUERRIER dont la voie ouvre la magie reçoit ses emplacements dès la naissance (voir
	# get_emplacements_du_niveau et a_des_emplacements_de_sorts).
	if a_des_emplacements_de_sorts():
		spell_slots_max = get_emplacements_du_niveau(1)
		spell_slots_actuels = spell_slots_max.duplicate()
		# Un don qui ajoute des emplacements compte DÈS LA CRÉATION : le personnage peut s'en
		# servir tout de suite (voir get_slots_max, et le repos qui les remplit ensuite).
		for i in range(spell_slots_actuels.size()):
			spell_slots_actuels[i] = get_slots_max(i + 1)

	memorisation_requise = def_classe.memorisation_requise

	# PV de départ : le maximum du dé de vie de la classe (+ Constitution si elle
	# le prévoit), ou un jet — c'est le RÉGLAGE `Options.get_pv_max_niveau_1()` qui
	# tranche, et il retombe sur `GameConstants.PV_MAX_AU_NIVEAU_1` tant que le joueur
	# n'a rien choisi. Les montées de niveau, elles, lancent toujours le dé (voir
	# augmenter_niveau).
	var pv_depart := maxi(1, DiceUtils.get_value(def_classe.de_vie, Options.get_pv_max_niveau_1()))
	# ⭐⭐⭐ LA CONSTITUTION NE SE CUIT PLUS ICI (règle de l'auteur, 9 déc. 2026) : le champ ne porte QUE le dé
	# de vie, et « niveau × modificateur » s'ajoute à la lecture (voir get_pv_de_constitution et
	# get_stat_totale). ⚠️ Avant, un héros de niveau 5 qui gagnait un anneau de Constitution ne voyait ses
	# PV bouger que d'un cran, alors qu'il en portait cinq.
	# Un PV de départ FIXE (le classeur du d100 : 25 pour Chaz) passe avant tout le reste.
	if def_classe.pv_depart > 0:
		pv_depart = def_classe.pv_depart
	pv_max = pv_depart
	# ⭐⭐⭐ ET LES DÉS DE VIE DE LA RACE S'AJOUTENT AUX SIENS (demande de l'auteur, 9 déc. 2026) : une race
	# « puissante » commence avec ses propres dés de vie, lancés une fois comme celui de la classe. Le
	# champ reste ce qu'il est — la SOMME des dés de vie — et c'est la part de Constitution qui les compte
	# comme des niveaux (voir get_pv_de_constitution, qui ajoute get_niveaux_de_race).
	# ⚠️ C'EST ICI, ET NULLE PART AILLEURS : appliquer_race() pose les caractéristiques, mais c'est cette
	# fonction qui ÉCRIT les PV — elle les écrase, donc une somme posée avant elle serait perdue.
	pv_max += lancer_les_des_de_vie_de_race()
	# Les maxima MODIFIÉS : un don de race « +10 PV » compte dès la création, et le personnage
	# commence alors avec la place ET les PV (voir get_pv_max_totale).
	pv_actuels = get_pv_max_totale()

	# LES CAPACITÉS DU NIVEAU 1. Le classeur donne à chaque héros un pouvoir-SIGNATURE dès le
	# premier niveau (le « Earth » de Chaz, le « Recover » des androïdes), et quelques classes un
	# don de naissance : c'est le même chemin que la montée de niveau, donc la même source.
	for id_cap in def_classe.get_ids_capacites(1):
		var apprise := apprendre_capacite(id_cap)
		if apprise != null:
			logs.append("Capacité de naissance : %s" % apprise.nom)
	# …et leurs usages : le pouvoir-signature démarre au nombre de sa définition, les autres à 1.
	initialiser_usages_journaliers()

	# ⭐⭐⭐ LA LISTE ENTIÈRE, DÈS LA NAISSANCE (voir DefinitionClasse.connait_toute_sa_liste) : une classe
	# qui connaît tous ses sorts les reçoit ICI MÊME — un clerc de niveau 1 a déjà ses sorts de niveau 1,
	# sans attendre sa première montée.
	for appris in appliquer_sorts_de_liste():
		logs.append("Sort connu : %s" % appris.nom)

	# ⭐⭐⭐⭐⭐ LA NAISSANCE OUVRE LES MÊMES CHOIX QU'UNE MONTÉE (5 janv. 2027, défaut joué par l'auteur :
	# « un personnage créé n'apprend jamais de sorts, même à la création il commence avec rien »).
	# ⚠️⚠️ CE QUI MANQUAIT : une classe qui APPREND PAR CHOIX — `choix_sorts`, le mage du d20 :
	# `{ 1: "4+2*niveau" }` — n'en ouvrait AUCUN ici. Elle recevait bien les capacités de sa LISTE
	# (`get_ids_capacites(1)` ci-dessus) mais jamais la demande de choisir ses sorts : un mage créé
	# commençait donc sa vie avec un grimoire VIDE et rien à trancher, alors que sa classe lui en
	# promettait plusieurs. `augmenter_niveau` ouvrait les siens (voir `_ouvrir_les_choix`) : le
	# niveau 1 est le premier palier, la naissance suit la même règle.
	# ⚠️ C'est `_ouvrir_les_choix` qui garde le clerc : une classe qui CONNAÎT TOUTE SA LISTE vient de
	# recevoir tous ses sorts juste au-dessus et n'ouvre donc aucun choix (sinon elle apprendrait deux fois).
	_ouvrir_les_choix(def_classe, 1, logs)

	# ⭐ LES MAÎTRISES de la classe, recopiées sur la FICHE : c'est elle qui fait foi en jeu (elle est
	# sauvegardée), et c'est ce qui permet à deux créatures d'éditions différentes de se battre dans le même
	# combat avec chacune sa propre règle.
	# ⚠️⚠️ L'ÉDITION N'EST PLUS RECOPIÉE ICI (5 janv. 2027, décision de l'auteur : « laisse la fiche en
	# prioritaire si elle l'écrit ») : la fiche reste MUETTE (`EDITION_SELON_LA_CLASSE`) tant qu'elle ne dit rien,
	# et c'est sa CLASSE qui parle — régler une classe en 4e entraîne donc toutes ses fiches, sans les réécrire.
	# Recopier l'édition ici la FIGERAIT au jour de la création, comme l'attaque avant elle.
	sauvegardes_maitrisees.assign(def_classe.sauvegardes_maitrisees)
	logs.append("%s : %s, niveau 1" % [nom, def_classe.nom])
	# ⭐⭐⭐⭐⭐ ET LA LIGNE DE MAGIE TIENT COMPTE DE LA VOIE (7 janv. 2027) : une classe sans magie dont la voie en apporte
	# est un lanceur, et son résumé ne doit pas dire le contraire. Ici la voie n'est pas encore choisie (elle s'ouvre dans
	# `_ouvrir_les_choix` juste en dessous, et le joueur la prendra plus tard) : c'est la naissance d'un chevalier
	# occultiste, et la ligne se recalculera à sa prochaine montée — le mécanisme est le même, la réponse suit la fiche.
	logs.append(def_classe.get_resume(est_lanceur_par_sa_voie()))
	logs.append_array(appliquer_competences_de_naissance())
	return logs


## Applique les modificateurs de la race, UNE SEULE FOIS (à la création) : ils sont
## écrits dans les caractéristiques de base de la fiche.
func appliquer_race() -> Array[String]:
	var logs: Array[String] = []
	var def_race := get_definition_race()
	if def_race == null:
		logs.append("%s n'a pas de définition de race." % nom)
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

	# ⭐ ET LES CARACTÉRISTIQUES QU'ELLE N'A PAS : 0, et rien ne les relève. C'est la règle de la
	# RACE (DefinitionRace.sans_caracteristiques) — les cyborgs du d100 n'ont ni Intelligence ni
	# Mental — et elle s'applique APRÈS les modificateurs : un « +2 en Intelligence » sur une telle
	# race ne la lui rendrait pas.
	for stat in def_race.sans_caracteristiques:
		_ajouter_stat_base(stat, -int(get(stat)))
		logs.append("%s %s : 0 (cette race n'en a pas)" % [def_race.nom, stat])

	# Défenses de base de la race. Le champ `resistances` existait depuis le début mais
	# n'était jamais appliqué : résistances et absorptions passent maintenant par ici.
	for ligne in appliquer_defenses_de_race(def_race):
		logs.append("%s %s" % [def_race.nom, ligne])
	logs.append_array(appliquer_competences_de_naissance())
	logs.append_array(appliquer_talents_de_race(def_race))
	logs.append_array(appliquer_capacites_de_race(def_race))
	return logs


## ⭐⭐⭐⭐⭐ APPLIQUE LE PASSÉ DU PERSONNAGE, UNE SEULE FOIS (à la création, juste après sa classe).
##
## C'est la TROISIÈME source d'extras, et la plus simple : un background ne porte que trois choses — des
## compétences, des capacités, des objets —, et les deux premières se donnent exactement comme celles d'une race ou
## d'une classe. Les objets, eux, ne passent PAS par ici mais par la dotation de la création
## (`CreationPersonnage.donner_l_equipement_de_depart`, qui lit la classe ET le background en une fois) : le sac est
## une affaire de sac, pas de fiche.
##
## ⚠️⚠️ RIEN N'EST DOUBLE QUAND ON LA RAPPELLE : `apprendre_capacite` (`_ranger_capacite`) ne range jamais deux fois
## la même capacité, et les compétences passent par l'écart de `appliquer_competences_de_naissance`. La rejouer
## après coup est donc le geste d'un personnage créé sans passé à qui l'auteur en donne un.
##
## ⚠️ ELLE NE TOUCHE NI AUX CARACTÉRISTIQUES, NI AUX PV, NI AUX SAUVEGARDES, NI AUX EMPLACEMENTS DE SORTS, et ce
## n'est pas un oubli : un background ne modifie pas la PROGRESSION (voir le bandeau de DefinitionBackground). Ce
## qu'il voudrait ajouter de plus s'écrit dans une CAPACITÉ PASSIVE du catalogue, nommée dans ses `capacites`.
func appliquer_background() -> Array[String]:
	var logs: Array[String] = []
	var def_background := get_definition_background()
	if def_background == null:
		# ⚠️ AUCUNE LIGNE DE JOURNAL ICI (voir get_definition_background) : « pas de passé » est le cas de tout le
		# bestiaire et de tout personnage d'un jeu sans backgrounds — le signaler remplirait le journal de la
		# création d'une phrase que personne n'a rien à faire de lire.
		return logs

	for identifiant in def_background.capacites:
		var apprise := apprendre_capacite(identifiant)
		if apprise == null:
			# ⭐ MÊME RÈGLE QUE POUR UNE CLASSE : un identifiant introuvable se DIT (c'est une faute de frappe
			# dans un .tres, la chose la plus utile à voir) et ne fait pas échouer la création pour autant.
			logs.append("Capacité du passé introuvable : %s" % identifiant)
			continue
		logs.append("Capacité du passé : %s" % apprise.nom)

	# ⭐⭐⭐⭐⭐ LES COMPÉTENCES QU'IL A APPRISES (6 janv. 2027) : la MAÎTRISE de la 4ᵉ et de la 5ᵉ, posée à part du
	# dictionnaire des degrés — donc elle ne consomme AUCUN des choix de la classe (voir maitrises_des_kits).
	# ⚠️ Elles se disent au journal, comme les autres : c'est ce que le joueur lit à la création.
	var apprises := PackedStringArray()
	for competence in def_background.competences_maitrisees:
		if poser_maitrise_de_kit(competence):
			apprises.append(GameConstants.get_nom_competence(competence))
	if not apprises.is_empty():
		logs.append("Compétence du passé : %s" % ", ".join(apprises))

	# Les compétences viennent de la porte COMMUNE aux trois sources (classe + race + background) : elle rend sa
	# propre phrase de journal, et c'est elle qui pose la somme.
	logs.append_array(appliquer_competences_de_naissance())
	return logs


## Les TALENTS de la race : ses `talents` sont des identifiants du catalogue des capacités
## (`Resources/Powers/`), résolus ici et rangés dans `talents_race` — le conteneur des capacités
## qui viennent de l'ESPÈCE (voir get_dons_et_talents). C'est par là qu'une race porte un don, une
## résistance ou une IMMUNITÉ : « Sang elfique » avec `statuts_immunises = ["sleep"]`.
##
## ⚠️ Un identifiant introuvable est SIGNALÉ — une faute de frappe dans un .tres doit se voir — et
## laissé de côté : une race a le droit de nommer un pouvoir qui n'existe pas encore. Rappeler
## cette fonction ne double rien.
func appliquer_talents_de_race(def_race: DefinitionRace) -> Array[String]:
	var logs: Array[String] = []
	if def_race == null:
		return logs
	for identifiant: String in def_race.talents:
		var capacite := CatalogueCapacites.get_capacite(identifiant)
		if capacite == null:
			push_warning("%s : talent racial inconnu « %s »" % [def_race.nom, identifiant])
			logs.append("Talent introuvable : %s" % identifiant)
			continue
		if talents_race.has(capacite):
			continue
		talents_race.append(capacite)
		logs.append("Talent racial : %s" % capacite.nom)
	return logs


## ⭐⭐⭐ LES CAPACITÉS QU'UNE RACE DONNE — DEUX CHEMINS, comme la liste d'une classe en a deux
## (`FicheCapacite.appartient_a_la_classe` d'un côté, `DefinitionClasse.sorts_disponibles` de l'autre) :
##   • `DefinitionRace.capacites` — de VRAIES ressources, données en direct : c'est le chemin le plus
##     direct pour donner à une race une capacité rangée n'importe où (elle n'a pas besoin d'être dans un
##     arbre du catalogue, voir CatalogueCapacites.DOSSIERS_RACINES) ;
##   • les POUVOIRS DU CATALOGUE QUI SE DÉCLARENT DE CETTE RACE (`FicheCapacite.race` / `.races`, lus par
##     `appartient_a_la_race`) : un trait n'a alors pas à être recopié dans la fiche de la race.
##
## ⭐ Les deux arrivent au même endroit, `talents_race` — le conteneur des capacités qui viennent de l'ESPÈCE,
## comme celles résolues par identifiant : un don PASSIF y agit en permanence, un don ACTIF s'y lance.
## Rappeler cette fonction ne double rien (le test de présence garde les deux boucles).
func appliquer_capacites_de_race(def_race: DefinitionRace) -> Array[String]:
	var logs: Array[String] = []
	if def_race == null:
		return logs
	for capacite in def_race.capacites:
		if capacite == null or talents_race.has(capacite):
			continue
		talents_race.append(capacite)
		logs.append("Don racial : %s" % capacite.nom)
	# ⭐⭐⭐ PUIS LES POUVOIRS QUI SE DÉCLARENT DE CETTE RACE, dans le catalogue — même discipline que
	# `appliquer_sorts_de_liste` : la CATÉGORIE est vide, donc TOUTES passent (un trait racial est le plus
	# souvent un don PASSIF, pas un sort), et c'est le SYSTÈME de la race qui filtre, pour ne pas mêler d20
	# et d100. ⚠️ Un pouvoir déjà connu de la fiche n'est pas réajouté : la même garde que juste au-dessus.
	for capacite in CatalogueCapacites.get_par_categorie("", def_race.systeme):
		if capacite == null or talents_race.has(capacite):
			continue
		if not capacite.appartient_a_la_race(def_race.id):
			continue
		talents_race.append(capacite)
		logs.append("Don racial : %s" % capacite.nom)
	return logs


## Applique les défenses de base d'une définition de race : ses résistances, par type de
## dégâts (une valeur au-delà de 100 % fait que la race se nourrit de l'élément). Séparé de
## appliquer_race() pour être vérifiable sans dépendre des tables de races du jeu.
##
## ⭐⭐⭐ ON NE RECOPIE PLUS RIEN DANS LA FICHE (16 déc. 2026, décision de l'auteur : ses résistances « se situent
## dans les races du d100 »). ⚠️⚠️ LES RECOPIER ICI LES COMPTERAIT DEUX FOIS, maintenant que `get_resistance_totale`
## lit la race EN DIRECT — et pire : la fiche d'un personnage CRÉÉ porterait la copie quand celle d'un personnage
## CHARGÉ ne la porterait pas, donc deux comportements pour le même héros. ⭐ Une seule source, l'espèce.
##
## ⚠️ CE QU'ELLE GARDE, ET QUI EST LOIN D'ÊTRE RIEN : elle DIT au joueur ce que sa race lui donne — le journal de
## création affiche ses lignes —, et elle reste appelée par `appliquer_race`, donc vérifiable seule.
func appliquer_defenses_de_race(def_race: DefinitionRace) -> Array[String]:
	var logs: Array[String] = []
	if def_race == null:
		return logs

	# Un dictionnaire JETABLE comme cible : on ne veut que la MISE EN FORME des ajouts (« Mécanique +100 »), sans
	# rien écrire dans les défenses de la fiche. Les valeurs à zéro sont ignorées, comme ailleurs.
	var ajouts := _ajouter_defenses_base(def_race.resistances, {})
	if not ajouts.is_empty():
		logs.append("Résistances : %s" % ", ".join(ajouts))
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


## --- Condition de montée de niveau ---

## XP totale nécessaire pour atteindre le niveau suivant (0 = plus de progression)
func xp_requis_prochain_niveau() -> int:
	var def_classe := get_definition_classe()
	return def_classe.get_xp_requis(level + 1) if def_classe != null else 0


## Or demandé pour s'entraîner et gagner le niveau suivant
func cout_entrainement() -> int:
	var def_classe := get_definition_classe()
	return def_classe.get_cout_entrainement(level + 1) if def_classe != null else 0


## Plafond de niveau : celui de la CLASSE, resserré par celui que la RACE écrit dans SON fichier
## (0 = aucun). ⚠️ Aucun réglage de partie n'en impose : ce qui n'est pas écrit ne plafonne rien.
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


## L'XP est-elle là, sans rien savoir du repos ni de la règle de montée ? C'est la moitié « chiffres »
## de la question, et la seule que regarde le centre d'entraînement.
func a_de_l_xp_en_attente() -> bool:
	return not plafond_atteint() and xp_actuelle >= xp_requis_prochain_niveau()


## LA RÈGLE DE LA PARTIE autorise-t-elle la montée ici et maintenant ?
##   • IMMEDIATE    : oui, dès que l'XP suffit — même en pleine exploration ;
##   • REPOS        : il faut avoir reposé (l'auberge ou le campement posent `montee_autorisee`),
##                    et c'est ce qui fait qu'un gain d'XP en exploration s'ACCUMULE ;
##   • ENTRAINEMENT : jamais ici — la montée s'achète au centre d'entraînement, et lui seul sait le
##                    faire (voir CreationPersonnage.entrainer).
func a_l_autorisation_de_monter() -> bool:
	match DefinitionsPersonnage.get_mode_montee():
		GameConstants.ModeMontee.IMMEDIATE:
			return true
		GameConstants.ModeMontee.REPOS:
			return montee_autorisee
		_:
			return false


## Le personnage peut-il monter de niveau MAINTENANT ? C'est la question que pose la fiche, et elle
## réunit les trois conditions : la PARTIE donne la montée à l'XP (une partie à entraînement passe
## par le centre d'entraînement, qui a son propre écran), l'XP suffit, et le système l'autorise.
func peut_monter_maintenant() -> bool:
	if plafond_atteint():
		return false
	if DefinitionsPersonnage.get_mode_montee() == GameConstants.ModeMontee.ENTRAINEMENT:
		return false
	if not a_de_l_xp_en_attente():
		return false
	return a_l_autorisation_de_monter()


## Amène la fiche à un niveau donné en montant UNE FOIS par niveau manquant : c'est ainsi que
## l'arène de debug fabrique la variante « niveau 12 » d'un monstre ou d'un héros, en respectant le
## plafond de la classe et de la race comme le fait une partie.
##
## ⚠️ Ne DESCEND jamais : un personnage qu'on demanderait plus bas garde son niveau, on ne rejoue
## pas une progression à l'envers. Renvoie tout ce que les montées ont écrit au journal.
##
## ⭐ `muet` (voir augmenter_niveau) traverse jusqu'à chaque montée : une unité fabriquée se hisse SANS rien
## annoncer aux quêtes.
func passer_au_niveau(niveau_vise: int, muet: bool = false) -> Array[String]:
	var logs: Array[String] = []
	# ⚠️ On avance sur le NIVEAU, pas sur un compteur : une montée qui refuse (classe introuvable,
	# plafond) ne doit pas boucler indéfiniment.
	while level < niveau_vise and not plafond_atteint():
		var avant := level
		logs.append_array(augmenter_niveau(muet))
		if level <= avant:
			break
	return logs


## ⭐⭐ LE NIVEAU DE DÉPART (voir GameConstants.NIVEAU_DEPART) : hisse une fiche NEUVE au niveau du
## réglage. À 1 — le défaut — elle ne touche à RIEN. C'est un raccourci de DEBUG, pour arriver tout de
## suite à la mécanique qu'on veut essayer au lieu de jouer dix heures.
##
## ⚠️ C'est `passer_au_niveau` qui monte, une VRAIE montée par niveau (dés, tables, capacités,
## choix) : jamais un `level` posé à la main, qui laisserait la fiche sans ce qui va avec. Une fiche
## déjà plus haute n'est jamais redescendue.
##
## ⚠️ `niveau_vise` existe pour les TESTS et pour l'arène : le réglage est une CONSTANTE, que seul le
## code change, donc un test ne peut pas la bouger — il demande le niveau qu'il veut vérifier.
##
## ⭐⭐⭐ ET `muet` POUR LES UNITÉS FABRIQUÉES (21 déc. 2026, mode stratégique) : une unité hissée à l'entrée en scène
## ne doit rien annoncer aux quêtes du joueur, mais sa montée est une VRAIE montée — dés, capacités, réserves.
func appliquer_le_niveau_de_depart(niveau_vise: int = GameConstants.NIVEAU_DEPART, muet: bool = false) -> Array[String]:
	return passer_au_niveau(niveau_vise, muet)


## Le personnage peut-il payer sa montée, ici ? ⭐ **L'XP EST TOUJOURS NÉCESSAIRE** : c'est elle qui
## mesure l'expérience, et elle manquait au centre d'entraînement — on y montait donc à l'infini dès
## la création (signalé par l'auteur). La PARTIE décide seulement OÙ et QUAND on la dépense (voir
## a_l_autorisation_de_monter, et le bouton de la fiche) ; le centre y ajoute son prix quand la CLASSE
## en déclare un.
##
## ⚠️ L'XP n'est pas dépensée : elle est un SEUIL (voir a_de_l_xp_en_attente), pas une monnaie — un
## niveau atteint reste atteint, et le palier suivant est celui du niveau d'après.
func peut_monter_niveau(or_disponible: int = 0) -> bool:
	if not a_de_l_xp_en_attente():
		return false
	if DefinitionsPersonnage.get_mode_montee() == GameConstants.ModeMontee.ENTRAINEMENT:
		return or_disponible >= cout_entrainement()
	return true


## Ajoute de l'XP. La montée est automatique quand la PARTIE la donne à l'XP **et** que le système
## l'autorise (le d100 monte tout de suite) ; ailleurs l'XP s'ACCUMULE, et c'est le repos qui
## ouvrira la montée (voir peut_monter_maintenant), ou le centre d'entraînement qui la vendra.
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


## Montée de niveau : réserves, caractéristiques, progressions de table, capacités apprises et
## choix ouverts. Renvoie les phrases à écrire dans le journal.
##
## ⚠️ C'est le SYSTÈME DE LA CLASSE qui décide de la marche à suivre, jamais la présence d'une
## croissance — une classe d20 peut très bien grandir par des pourcentages du d100 et garder ses
## tables :
##   • d100 : les caractéristiques montent par la CROISSANCE (des pourcentages), et AUCUNE table
##     ne parle — ni attaque (elle vient de sa Force), ni sauvegardes ;
##   • d20 : les TABLES donnent l'attaque, les sauvegardes, les réserves et les emplacements, et
##     la croissance — si la classe en déclare une — ajoute les caractéristiques.
##
## Dans les deux cas, les RÉSERVES (PV, réserve magique, SP) viennent du DÉ DE LA CLASSE
## (`de_vie`, `de_mp`, `de_sp`) ou de ses TABLES : jamais de la croissance (voir Croissance).
## ⭐⭐⭐ `muet` : LA MONTÉE DES UNITÉS FABRIQUÉES (21 déc. 2026, mode stratégique). Une unité ennemie qu'on hisse au
## niveau 5 à l'entrée en scène ne doit RIEN annoncer au monde : elle ne compte pas pour les quêtes du joueur
## (« atteindre le niveau 5 » se déclencherait à la fabrication d'un ennemi !). Tout le reste est IDENTIQUE — les
## dés, les tables, les capacités et les réserves d'une vraie montée, niveau par niveau.
## ⚠️ Le défaut est FAUX : une montée ordinaire (XP, repos, entraînement) annonce toujours, comme avant.
func augmenter_niveau(muet: bool = false) -> Array[String]:
	var logs: Array[String] = []
	var def_classe := get_definition_classe()
	if def_classe == null:
		logs.append("%s n'a pas de définition de classe : pas de progression." % nom)
		return logs
	if plafond_atteint():
		logs.append("%s a atteint son niveau maximum (%d)." % [nom, niveau_maximum()])
		return logs

	var niveau_precedent := level
	var est_d100 := def_classe.systeme == GameConstants.SystemeRegles.D100
	var croissance := def_classe.croissance

	# ⭐⭐⭐⭐⭐ LA MONTÉE NE FAIT PAS PERDRE LA PLACE QU'ELLE DONNE (mesuré le 7 janv. 2027). La règle de l'auteur (9 déc.
	# 2026 : « ce qui est gagné doit se refléter dans les pv actuels pas seulement sur le max ») tient en une ligne,
	# mais elle ne se vérifie qu'à la TOUTE FIN : le maximum grandit PLUSIEURS fois pendant une montée — le dé, puis
	# le niveau qui relit la Constitution, puis les CAPACITÉS du niveau (un don qui donne « +2 PV par niveau ») — et
	# un remplissage posé au milieu laisse passer les derniers. Mesuré par un essai qui l'a dit, lui : « +10 sur le
	# maximum, +8 sur les actuels ».
	#
	# ⚠️⚠️ ON RETIENT DONC L'ÉCART, PAS UN MONTANT : ce qui manquait au héros avant de monter (zéro s'il était plein),
	# et on le lui rend à la fin. Un héros plein y reste ; un BLESSÉ garde exactement sa distance au maximum, il ne
	# se fait ni soigner ni creuser par une montée de niveau.
	var manque_avant := maxi(0, get_pv_max_totale() - pv_actuels)

	# Un SEUL tirage de croissance pour ce niveau : les CARACTÉRISTIQUES qu'elle donne.
	var gains: Dictionary = {}
	if croissance != null:
		gains = croissance.tirer_gains(niveau_precedent + 1)

	# 1. POINTS DE VIE : le DÉ DE VIE DE LA CLASSE (« 1d8+2 » du classeur, qui porte son propre
	# bonus), plus le modificateur de Constitution quand la classe le prévoit.
	#
	# ⚠️ Un seul endroit pour les PV, donc : le dé. Le classeur du d100, lui, ne veut PAS du
	# modificateur en plus — son « +2 » EST l'effet de la Constitution, et c'est
	# DefinitionsPersonnage qui éteint `pv_bonus_constitution` pour ces classes.
	#
	# ⭐⭐⭐ LE DÉ SE LANCE, OU SE PREND AU MAXIMUM (demande de l'auteur, 8 déc. 2026 : « je veux aussi
	# rajouter l'option des pv max à la montée de niveau »). C'est le RÉGLAGE `Options.get_pv_max_a_la_montee`
	# qui tranche — le même second argument que les PV de niveau 1, plus haut, et il retombe sur
	# `GameConstants.PV_MAX_A_LA_MONTEE` tant que le joueur n'a rien choisi.
	# ⚠️ Le réglage est lu ICI, à chaque montée : il vaut donc pour les parties EN COURS, contrairement à
	# celui du niveau 1. ⚠️⚠️ ET IL NE GOUVERNE QUE LES PV : les réserves (MP/SP) de la montée viennent des
	# TABLES de la classe (`get_gain_mp`/`get_gain_sp`, plus bas) et non d'un dé — il n'y a rien à maximiser.
	# ⭐⭐⭐ MAIS UNE CROISSANCE PEUT DONNER LES PV ELLE-MÊME, AU POURCENTAGE (21 déc. 2026, mode stratégique :
	# « X % de +1 PV, Y % de +2, le reste 0 »). Elle le DIT d'abord (`donne_la_reserve`), et alors seulement elle
	# dit COMBIEN : `de_vie` ne sert plus à rien, et un gain de ZÉRO est un vrai résultat — le « reste » d'un tirage
	# au pourcentage —, donc il ne passe NI par le plancher de 1, NI par les dés. Une croissance muette, elle, rend
	# la main à la classe : c'est le chemin d'hier, mot pour mot.
	var pv_gagnes := 0
	if croissance != null and croissance.donne_la_reserve("pv"):
		pv_gagnes = int(croissance.tirer_gains_de_reserves(niveau_precedent + 1).get("pv", 0))
	else:
		pv_gagnes = maxi(1, DiceUtils.get_value(def_classe.de_vie, Options.get_pv_max_a_la_montee()))
	# ⭐⭐⭐ LE NIVEAU MONTE, DONC LA PART DE CONSTITUTION MONTE AVEC LUI (règle de l'auteur, 9 déc. 2026) :
	# « max = max + jet de dés + modificateur de constitution » était presque ça — mais seul le DÉ s'écrit
	# dans le champ, la Constitution se lisant « niveau × modificateur » (voir get_pv_de_constitution).
	pv_max += pv_gagnes
	# ⭐ ET LE HÉROS GAGNE AUSSI LA PART DE CONSTITUTION DU NIVEAU : le maximum monte de « dé + mod », et les
	# PV actuels suivent le même montant — sinon la place gagnée ne se remplirait qu'au prochain repos.
	# ⭐⭐ ET LE BONUS DE PV DE LA RACE SUIT LA MÊME RÈGLE (DefinitionRace.pv_bonus) : il se lit pour le niveau
	# d'ARRIVÉE, puisque le niveau n'est pas encore écrit ici — c'est donc l'ÉCART entre les deux niveaux
	# qui rejoint les PV actuels, exactement comme la part de Constitution.
	# ⭐ La montée de niveau fait remonter des PV : si le héros était à terre, il se relève de fait —
	# et l'état « Mort » doit suivre ses PV (voir revenir_si_releve). PV > 0 ⇒ pas d'état « Mort ».
	var avant_montee := pv_actuels
	var bonus_de_race_du_niveau := get_pv_bonus_de_race(level + 1) - get_pv_bonus_de_race()
	pv_actuels += pv_gagnes + get_pv_de_constitution_par_niveau() + bonus_de_race_du_niveau
	revenir_si_releve(avant_montee)

	level += 1
	# Un repos, UN niveau : la montée consomme l'autorisation que le repos avait donnée (sans
	# effet en d100, dont la règle est immédiate — le drapeau n'y est jamais posé).
	montee_autorisee = false
	# ⭐⭐ ET LA QUÊTE QUI ATTENDAIT CE NIVEAU LE SAIT (voir `Quetes.signaler`) : c'est le niveau ATTEINT qui
	# part, pas « un niveau de plus » — un objectif « atteindre le niveau 5 » est un PALIER, il ne se
	# recompte pas à chaque montée.
	# ⚠️⚠️ SAUF QUAND LA MONTÉE EST MUETTE (`muet`, voir la signature) : c'est le cas des unités fabriquées à
	# l'entrée en scène, qui ne sont pas les héros du joueur et ne doivent donc rien valider.
	if not muet:
		Quetes.signaler(int(GameConstants.TypeObjectif.NIVEAU), "", float(level))

	# 2. CARACTÉRISTIQUES. TOUT ce que le tirage a donné en est une : les POURCENTAGES du d100
	# comme les gains FIXES du d20 passent par ici — les réserves, elles, ne passent JAMAIS par
	# le tirage (elles sont sur la classe, voir les dés ci-dessus), la fiche ne fait qu'appliquer.
	var montees := PackedStringArray()
	for cle in gains:
		_ajouter_stat_base(str(cle), int(gains[cle]))
		montees.append("%s %s" % [
			GameConstants.get_abrege_stat(str(cle)),
			GameConstants.formater_modificateur(int(gains[cle])),
		])

	# 2bis. ⭐⭐⭐ CE QUE LA CLASSE DONNE ELLE-MÊME, RELU À CE NIVEAU (demande de l'auteur, 8 déc. 2026).
	# Deux choses, et deux seulement, dépendent du niveau de la CLASSE : son profil de caractéristiques
	# (`modificateurs_stats`) et ses bonus de compétence (`competences`). Les deux travaillent PAR ÉCART
	# — le profil ici, les compétences par `bonus_competences_kits`, qui se rejoue sans rien doubler —
	# donc rien n'est écrasé et rien n'est compté deux fois.
	# ⚠️ C'est ce qui permet d'écrire un profil en formule (« 2+niveau/3 ») au lieu d'un nombre fixe, et
	# pour une classe à nombres fixes l'écart vaut 0 : RIEN ne change pour ce qui existe aujourd'hui.
	logs.append_array(_appliquer_profil_de_classe(niveau_precedent, level))
	logs.append_array(appliquer_competences_de_naissance())

	var delta_mp := 0
	var delta_sp := 0
	if not est_d100:
		# 3. Les TABLES de la classe, en ÉCART entre les deux niveaux : attaque, attaques par
		# action et jets de sauvegarde. Un d100 n'en lit AUCUNE — son attaque se DÉDUIT de sa
		# Force (Att = For, Def = Con) et il n'a pas de sauvegardes.
		# ⚠️⚠️ L'ATTAQUE N'EST PLUS GRAVÉE EN d20 (5 janv. 2027) : le terme la relit (voir
		# `get_terme_edition`), donc l'écrire ici la comptait deux fois. Les autres systèmes la gardent.
		if GameState.systeme_de_regles != GameConstants.SystemeRegles.D20:
			bonus_attaque += def_classe.get_attaque(level) - def_classe.get_attaque(niveau_precedent)
		# Les attaques par action montent par le même écart : au niveau où la table en donne
		# une deuxième, le personnage la gagne — sans écraser ce qu'un objet lui a donné.
		nb_attaques = maxi(1, nb_attaques + def_classe.get_attaques(level) - def_classe.get_attaques(niveau_precedent))
		vigueur += def_classe.get_sauvegarde("vigueur", level) - def_classe.get_sauvegarde("vigueur", niveau_precedent)
		reflexe += def_classe.get_sauvegarde("reflexe", level) - def_classe.get_sauvegarde("reflexe", niveau_precedent)
		volonte += def_classe.get_sauvegarde("volonte", level) - def_classe.get_sauvegarde("volonte", niveau_precedent)

		# 3ter. Les emplacements de sorts (une table, ou la formule) : les nouveaux arrivent pleins, ceux déjà dépensés
		# le restent.
		# ⚠️ LUS PAR LA FICHE, plus par la classe seule (6 janv. 2027) : elle SOMME la classe et sa sous-classe, donc une
		# voie qui en apporte les fait grandir avec le niveau (voir get_emplacements_du_niveau).
		var emplacements_avant := get_emplacements_du_niveau(niveau_precedent)
		var emplacements_apres := get_emplacements_du_niveau(level)
		if emplacements_apres != emplacements_avant:
			_ajuster_emplacements(emplacements_avant, emplacements_apres)
			# ⭐ ET LA PART DU MODIFICATEUR SUIT LE MÊME CHEMIN (voir get_bonus_d_emplacements) : un palier qui ouvre le
			# PREMIER emplacement d'un niveau de sort ouvre du même coup ses emplacements bonus, et ils arrivent pleins.
			_rattraper_les_emplacements_bonus(emplacements_avant, emplacements_apres)

	# 3bis. LES RÉSERVES. Leur règle ne dépend PAS du système — une classe du d100 a une réserve
	# magique elle aussi, le classeur l'appelle des TP. Un seul endroit, donc : la TABLE de la
	# classe (l'écart entre les deux niveaux), sinon son DÉ (`de_mp` / `de_sp`, « +1d4 TP par
	# niveau »). Voir DefinitionClasse.get_gain_mp : la croissance n'en donne jamais.
	delta_mp = def_classe.get_gain_mp(niveau_precedent, level)
	delta_sp = def_classe.get_gain_sp(niveau_precedent, level)
	# ⭐⭐⭐ ET LA RÉSERVE MAGIQUE SUIT LA MÊME RÈGLE QUE LES PV (21 déc. 2026) : une croissance qui en écrit les
	# pourcentages la donne elle-même, à la place de la table et du dé de la classe — et « rien ce niveau » y est un
	# vrai résultat. Sans ces lignes, sa ligne « mp » ne serait lue par personne.
	if croissance != null and croissance.donne_la_reserve("mp"):
		delta_mp = int(croissance.tirer_gains_de_reserves(niveau_precedent + 1).get("mp", 0))
	# ⭐⭐⭐ ET LA SECONDE RÉSERVE (les SP, la « stamina ») SUIT ENFIN LA MÊME RÈGLE (21 déc. 2026) : sans ces deux
	# lignes, une croissance qui écrit « sp » dans ses réserves serait lue par personne — et le champ aurait l'air
	# de fonctionner. C'est le genre de silence qui coûte une soirée (voir CroissanceD100.reserves, où les trois clés
	# sont écrites noir sur blanc).
	if croissance != null and croissance.donne_la_reserve("sp"):
		delta_sp = int(croissance.tirer_gains_de_reserves(niveau_precedent + 1).get("sp", 0))

	# 4. Le modificateur de la caractéristique de lancement s'ajoute, à CHAQUE niveau, aux réserves
	# que la classe possède VRAIMENT : un personnage sans réserve magique n'en gagne pas parce
	# qu'il est intelligent.
	var bonus_lancement := get_bonus_incantation(def_classe)
	if bonus_lancement != 0:
		if def_classe.a_des_mp():
			delta_mp += bonus_lancement
		if def_classe.a_des_sp():
			delta_sp += bonus_lancement

	# 5. On inscrit les réserves : celles du DÉ de la classe comme celles de ses TABLES — un seul
	# calcul, deux sources selon ce que la classe déclare.
	if delta_mp != 0:
		mp_max = maxi(0, mp_max + delta_mp)
		mp_actuels = maxi(0, mp_actuels + delta_mp)
	if delta_sp != 0:
		sp_max = maxi(0, sp_max + delta_sp)
		sp_actuels = maxi(0, sp_actuels + delta_sp)

	logs.append("%s passe au niveau %d : +%d PV, attaque %s" % [
		nom, level, pv_gagnes, GameConstants.formater_modificateur(bonus_attaque)
	])
	if delta_mp != 0:
		logs.append("+%d %s (%d au total)" % [
			delta_mp, GameConstants.get_nom_reserve_magie(), get_mp_max_totale(),
		])
	if delta_sp != 0:
		logs.append("+%d SP (%d au total)" % [delta_sp, get_sp_max_totale()])
	if not montees.is_empty():
		logs.append("Caractéristiques gagnées : %s" % ", ".join(montees))

	# 5bis. LA CROISSANCE DES USAGES JOURNALIERS (« DailyGrowth » de la feuille) : chaque pouvoir
	# journalier DÉJÀ CONNU a, à ce niveau, son pourcentage de chances de gagner une utilisation de
	# plus par jour — Chaz apprend Crosscut au niveau 6, puis a 65 % par niveau d'en monter la
	# réserve.
	#
	# ⚠️ AVANT les capacités apprises à ce niveau, et c'est voulu : un pouvoir qu'on vient
	# d'apprendre démarre à UNE utilisation, il ne tente pas son pourcentage le jour même.
	# ⭐⭐⭐ TOUS LES NIVEAUX FRANCHIS, pas seulement celui d'arrivée : une montée peut en donner
	# plusieurs d'un coup (centre d'entraînement, tables d'XP), et un pouvoir du niveau sauté doit
	# arriver quand même — voir DefinitionClasse.get_ids_capacites_entre.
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
			logs.append("%s : une utilisation de plus par jour (%d au total)" % [
				cap.nom, usages_max_capacites[cle_usage],
			])

	# 6. Capacités gagnées : la classe donne des IDENTIFIANTS, le catalogue les résout (voir
	# CatalogueCapacites) et la CATÉGORIE de chacune dit où la ranger.
	#
	# ⭐⭐⭐ TOUS LES NIVEAUX FRANCHIS (correctif du 15 déc. 2026, bug joué par l'auteur : « Kyra ne
	# semble pas gagner gires au 13 ») : demander le seul niveau d'arrivée sautait les niveaux
	# intermédiaires d'une montée de deux niveaux et plus.
	#
	# ⭐⭐⭐⭐⭐ ET CELLES DE LA VOIE, DANS LE MÊME PASSAGE (6 janv. 2027) : une sous-classe donne ses capacités par palier,
	# exactement comme une classe (DefinitionSousClasse.capacites), et une montée de plusieurs niveaux les franchit
	# toutes. ⚠️ On réunit les DEUX listes AVANT de les apprendre, pour que le journal les lise dans l'ordre des niveaux
	# et qu'une capacité nommée des deux côtés ne soit apprise — et annoncée — qu'une fois.
	var ids_a_apprendre := def_classe.get_ids_capacites_entre(niveau_precedent + 1, level)
	var def_sous_classe := get_definition_sous_classe()
	if def_sous_classe != null:
		for id_cap in def_sous_classe.get_ids_capacites_entre(niveau_precedent + 1, level):
			if not ids_a_apprendre.has(id_cap):
				ids_a_apprendre.append(id_cap)
	for id_cap in ids_a_apprendre:
		var apprise := apprendre_capacite(id_cap)
		if apprise == null:
			logs.append("Capacité introuvable : %s" % id_cap)
		else:
			logs.append("Capacité apprise : %s" % apprise.nom)

	# Les usages des capacités qui viennent d'arriver : UNE utilisation pour un pouvoir journalier
	# appris en cours de jeu (voir initialiser_usages_journaliers).
	initialiser_usages_journaliers()

	# 6bis. LA LISTE ENTIÈRE : une classe qui connaît tous ses sorts les reçoit à ce niveau, dès qu'elle a
	# les emplacements correspondants (voir appliquer_sorts_de_liste). Elle n'ouvre alors AUCUN choix de
	# sorts — c'est _ouvrir_les_choix qui s'en assure.
	for appris in appliquer_sorts_de_liste():
		logs.append("Sort connu : %s" % appris.nom)

	# 7. Les choix ouverts à ce niveau attendent que le joueur tranche (écran de la fiche).
	_ouvrir_les_choix(def_classe, level, logs)

	# ⭐⭐⭐⭐⭐ LE PLEIN SUIT LE MAXIMUM, ET C'EST LA DERNIÈRE LIGNE QUI COMPTE (voir `manque_avant`, retenu en tête de
	# la montée) : tout ce que ce niveau a fait grandir est arrivé avant — le dé, la part de Constitution, le bonus
	# de la race, et les CAPACITÉS qu'il vient d'apprendre (leur don « +2 PV par niveau », par exemple).
	pv_actuels = maxi(pv_actuels, get_pv_max_totale() - manque_avant)

	return logs


## ==============================================================================
## MONTÉE DE NIVEAU : CAPACITÉS APPRISES ET CHOIX OUVERTS
## ==============================================================================

## Le modificateur de la caractéristique de lancement de cette créature : celui de sa FICHE si elle en
## nomme une (un monstre, dont la classe ne dit rien), sinon celui de sa classe. C'est lui qui s'ajoute, à
## chaque niveau, aux réserves que la classe possède vraiment. 0 sans caractéristique de lancement (NONE) —
## et 0 vaut aussi pour une caractéristique que le moteur ne sait pas nommer.
##
## ⚠️ `definition` reste utile quand la classe n'est pas encore posée sur la fiche (la création d'un
## personnage) : la FICHE parle d'abord, puis la définition reçue, puis celle de la fiche.
func get_bonus_incantation(definition: DefinitionClasse = null) -> int:
	var stat := caracteristique_incantation
	if stat == GameConstants.Abilities.NONE:
		var def_classe: DefinitionClasse = definition if definition != null else get_definition_classe()
		# ⚠️ NI LA CLASSE NI LA FICHE NE PARLENT : c'est SA SOUS-CLASSE qui décide (6 janv. 2027), et seulement elle —
		# c'est le cas d'une classe qui n'a jamais lancé de sorts avant sa voie (voir get_caracteristique_incantation).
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


## ⭐⭐⭐ LA LISTE ENTIÈRE (règle de l'auteur, 9 déc. 2026) : « on a également des classes qui ont accès à
## TOUS les sorts de leur liste dont ils ont les slots correspondants — ils n'apprennent pas, ils ne
## choisissent pas à chaque niveau : dès qu'ils ont les slots N2, ils ont tous les N2 de leur liste ».
##
## Rend les sorts qui viennent d'entrer, pour que la naissance et la montée les annoncent au journal. Pour
## les autres classes, elle ne fait RIEN : c'est leurs choix qui remplissent leur grimoire.
##
## ⚠️ ELLE SE REJOUE À CHAQUE NIVEAU, et ne fait entrer que ce qui manque : `_ranger_capacite` ne double
## jamais un sort déjà connu, donc rappeler cette fonction est sans danger.
func appliquer_sorts_de_liste() -> Array[FicheCapacite]:
	var arrives: Array[FicheCapacite] = []
	var def_classe := get_definition_classe()
	if def_classe == null:
		return arrives
	# ⭐⭐⭐⭐⭐ DEUX SOURCES, ET ELLES S'APPELLENT L'UNE APRÈS L'AUTRE (6 janv. 2027) : la CLASSE (le clerc, qui connaît
	# toute sa liste) et sa SOUS-CLASSE (un domaine qui connaît la sienne). Chacune a sa propre liste, et `_ranger_capacite`
	# ne range jamais deux fois le même sort — donc une liste commune n'entre qu'une fois.
	if def_classe.connait_toute_sa_liste:
		_recevoir_la_liste(def_classe.sorts_disponibles, def_classe.id, def_classe, arrives)
	var def_sous_classe := get_definition_sous_classe()
	if def_sous_classe != null and def_sous_classe.connait_toute_sa_liste:
		# ⚠️ `ALL` POUR L'APPARTENANCE : un sort ne connaît que des CLASSES (son champ `classe`), jamais une
		# sous-classe — c'est donc la LISTE de la sous-classe qui parle, et elle seule. L'ÉDITION, elle, reste celle de la
		# classe : la voie d'un guerrier de 5e ouvre des sorts de 5e.
		_recevoir_la_liste(
			def_sous_classe.sorts_disponibles, GameConstants.Classes.ALL, def_classe, arrives
		)
	return arrives


## ⭐⭐⭐⭐⭐ LE GESTE D'UNE LISTE ENTIÈRE, POUR LA CLASSE COMME POUR LA SOUS-CLASSE (6 janv. 2027) : on parcourt les
## sorts du système, on garde ce qui est de CETTE liste et QUI EST VRAIMENT UN SORT, on écarte ce qui ne fait rien et ce
## qu'on ne peut pas encore lancer faute d'emplacement, et on range le reste au grimoire.
##
## ⚠️⚠️ ELLE EST EXTRAITE POUR QUE LES DEUX LISTES SUIVENT LA MÊME RÈGLE, mot pour mot — et parce que chacune des quatre
## gardes ci-dessous a coûté un défaut mesuré (voir les commentaires, qui sont ceux de la porte d'origine).
func _recevoir_la_liste(
	pool: Array[String],
	id_pour_appartenance: GameConstants.Classes,
	def_classe: DefinitionClasse,
	arrives: Array[FicheCapacite]
) -> void:
	for cap in CatalogueCapacites.get_par_categorie("Sort", def_classe.systeme):
		if cap == null or not _est_dans_la_liste(cap, pool, id_pour_appartenance, def_classe):
			continue
		# ⚠️⚠️ ET CE QUI N'EST PAS UN SORT N'ENTRE PAS DANS UNE LISTE DE SORTS (6 janv. 2027) : la sentinelle
		# -1 de `niveau_slot` (son défaut) range là les effets qu'un OBJET porte — une potion, une fiole —
		# quand cet objet les déclare de la classe. Sans ce verrou, ils tomberaient dans le grimoire d'un
		# clerc et se lanceraient GRATUITEMENT, `niveau_slot <= 0` voulant dire « aucun emplacement à
		# dépenser » (voir FicheCapacite.n_est_pas_un_sort et FicheEntite._ne_coute_rien).
		if not _est_vraiment_un_sort(cap, def_classe):
			continue
		# ⚠️⚠️ ET CE QUI NE FAIT RIEN N'ENTRE PAS DANS UN RÉPERTOIRE NON PLUS (6 janv. 2027, dans le même
		# mouvement que le choix des sorts — voir _ajouter_candidat) : la liste d'un clerc de 5e compte 159
		# sorts dont 90 sont encore des COQUILLES, et il les recevrait tous d'un coup le jour de son niveau 1
		# (35 mesurés, dont 15 muets). Un sort sans effet ne se lance pas : il n'a rien à faire dans un
		# grimoire tant que ses effets ne sont pas écrits.
		# ⭐ ET C'EST SANS DANGER POUR LA SUITE : la porte SE REJOUE à chaque niveau, donc le jour où l'auteur
		# traduit une coquille, elle entre d'elle-même — au niveau suivant, ou au rattrapage d'un roster (voir
		# rattraper_les_sorts_manquants).
		if not cap.a_des_effets_reels():
			continue
		# ⚠️ « DONT ILS ONT LES SLOTS » : un sort de niveau 2 n'entre qu'avec un emplacement de niveau 2.
		# Un tour de magie (niveau d'emplacement 0) est à la classe dès son premier niveau.
		if cap.niveau_slot > 0 and get_slots_max(cap.niveau_slot) <= 0:
			continue
		if get_capacites_connues().has(cap):
			continue
		_ranger_capacite(cap)
		arrives.append(cap)


## ⭐⭐⭐⭐⭐ CE QU'UN PERSONNAGE QUI ARRIVE DOIT ENCORE À SA CLASSE EN FAIT DE SORTS (6 janv. 2027).
##
## DEUX GESTES, DANS CET ORDRE, ET C'EST TOUT CE QU'IL FAIT :
##   1. SA LISTE ENTIÈRE, pour une classe qui connaît la sienne (`connait_toute_sa_liste` — le clerc) : c'est
##      `appliquer_sorts_de_liste`, le geste même de la naissance et de la montée, qu'un personnage de ROSTER
##      ne faisait jamais — d'où le clerc qui n'apprenait rien, jamais, même en montant (l'auteur, 6 janv.) ;
##   2. SES SORTS MANQUANTS, pour une classe qui apprend par CHOIX : ce que sa classe exige au total à son
##      niveau, moins ce qu'il connaît, lui est OUVERT AU CHOIX (voir get_nb_sorts_a_choisir).
##
## ⚠️⚠️ IL N'OUVRE QUE DES SORTS, ET C'EST TOUT SON PRIX : les autres choix d'un niveau — les DONS, les POINTS
## DE CARACTÉRISTIQUE — se donnent AU MOMENT de la montée, et les rouvrir à l'arrivée les donnerait une
## seconde fois à un personnage écrit à la main (voir arriver_du_roster, qui ne recopie jamais ce qui est
## cumulable). Ce qui peut manquer à un personnage écrit dehors, c'est sa liste de sorts : elle seule a un
## compte qui se compare.
##
## Rend le nombre de sorts ouverts au choix — 0 quand il n'y avait rien à rattraper.
func rattraper_les_sorts_manquants() -> int:
	var def_classe := get_definition_classe()
	if def_classe == null:
		return 0
	appliquer_sorts_de_liste()
	# Sa liste vient de lui être donnée d'un coup : il n'a rien à choisir (voir _ouvrir_les_choix, qui garde
	# la même règle à la naissance et à la montée). ⚠️ LA QUESTION SE POSE À LA FICHE, plus à la classe seule (6 janv.
	# 2027) : une voie qui apprend par choix garde son dû, même si la classe, elle, connaît toute sa liste (voir
	# get_sorts_dus, qui écarte chaque source selon son propre drapeau).
	var manquants := get_nb_sorts_a_choisir(level)
	if manquants <= 0:
		return 0
	var logs: Array[String] = []
	_ouvrir_un_choix("sort", manquants, get_pool_de_sorts(), level, logs)
	return manquants


## Ce sort est-il de la LISTE de cette classe ? ⭐⭐ DEUX SOURCES, ET LES DEUX COMPTENT (réponse de l'auteur,
## 9 déc. 2026 : « les deux réunis ») : le sort dit lui-même à qui il appartient
## (`FicheCapacite.appartient_a_la_classe`), et la classe peut l'inscrire chez elle par son identifiant ou
## son nom (`DefinitionClasse.sorts_disponibles`).
##
## ⚠️ ICI, UNE LISTE VIDE VEUT DIRE « RIEN DE PLUS » — et non « tout le catalogue », comme pour le POOL
## D'UN CHOIX (voir _ouvrir_un_choix) : une classe qui connaît toute sa liste et ne déclare rien ne doit
## pas se retrouver avec les sorts de tout le jeu, c'est le champ `classe` des sorts qui parle.
func _est_de_la_liste(cap: FicheCapacite, def_classe: DefinitionClasse) -> bool:
	return _est_dans_la_liste(cap, def_classe.sorts_disponibles, def_classe.id, def_classe)


## ⭐⭐⭐⭐⭐ LE MÊME « OUI », POUR LA LISTE D'UNE VOIE (6 janv. 2027) — et c'est la SEULE lecture qui vaut pour elle.
##
## ⚠️⚠️ POURQUOI ELLE A SON PROPRE LECTEUR : un sort ne connaît que des CLASSES (`FicheCapacite.classes`), jamais une
## sous-classe — la question « ce sort appartient-il à cette voie ? » n'a donc pas de sens dans le catalogue. Une voie
## se lit autrement : elle nomme ses sorts (`sorts_disponibles`), ou elle dit de QUELLE CLASSE elle emprunte la liste
## (`DefinitionSousClasse.classe_de_sorts`, le chevalier occultiste puisant dans celle du magicien). Et c'est la CLASSE
## qui garde la main sur l'édition, même ici (voir `_est_dans_la_liste`).
##
## ⚠️ `classe_de_sorts = ALL` (le défaut) veut dire « je n'emprunte rien » : c'est le cas d'une voie qui ne touche pas à
## la magie, et sa liste vide ne doit alors rien laisser passer du catalogue.
## ⭐ ET LA TROISIÈME SOURCE EST LA VOIE ELLE-MÊME (7 janv. 2027) : un sort du compendium qui l'étiquette par son
## identifiant (« Cleric (Light) » → `light`) est de sa liste, même quand ni la classe ni la voie n'écrivent rien.
func _est_de_la_liste_de_la_voie(cap: FicheCapacite, def_sous_classe: DefinitionSousClasse) -> bool:
	return _est_dans_la_liste(
		cap, def_sous_classe.sorts_disponibles, def_sous_classe.classe_de_sorts, get_definition_classe(),
		def_sous_classe.id
	)


## ⭐⭐⭐⭐⭐ CE SORT EST-IL DE CE PERSONNAGE — de sa CLASSE ou de sa VOIE ? C'est la question que pose le POOL d'un choix
## (voir `_ajouter_candidat`), et la seule réponse qui empêche un mage de se voir proposer les sorts d'un clerc.
##
## ⚠️ LES DEUX SOURCES SONT INDÉPENDANTES ET SE RÉUNISSENT : la classe (son champ `classe`/`classes` sur les sorts, plus
## sa liste), puis la voie (sa liste et la classe qu'elle emprunte). Un sort de la liste d'une voie reste donc proposable
## même si aucune classe ne le revendique.
## ⚠️ ET UN SORT QUI NE DIT AUCUNE CLASSE NE FERME RIEN : les trois « oui » ci-dessus sont ceux d'un sort ÉTIQUETÉ. Un
## sort dont aucune classe n'est écrite (`get_classes()` vide — le défaut du catalogue, et l'état d'un sort que l'auteur
## vient d'écrire) n'a rien dit qu'on puisse lui opposer : il reste proposable. C'est le sens du champ `classe = ALL`
## (« proposé à tout le monde »), et la MESURE qui autorise cette indulgence est faite : dans le catalogue d'aujourd'hui,
## AUCUN sort de niveau (`niveau_slot >= 0`) n'est sans étiquette — les seuls qui le sont (potions, fioles, riposte,
## invocation de debug) portent la sentinelle -1 et sont déjà écartés par la règle (1) ; écarter ici les sorts muets
## d'étiquette ne corrigerait donc rien du défaut de l'auteur, et fermerait la porte à tout sort qu'il écrit à la main
## sans cocher de classe — un piège silencieux, alors que le clerc, lui, ne reçoit TOUJOURS pas ces sorts (c'est
## `_est_de_la_liste` qui parle pour « connaître toute sa liste », et elle n'a pas bougé).
func _est_un_sort_de_ce_personnage(cap: FicheCapacite) -> bool:
	var def_classe := get_definition_classe()
	if def_classe != null and _est_de_la_liste(cap, def_classe):
		return true
	var def_sous_classe := get_definition_sous_classe()
	if def_sous_classe != null and _est_de_la_liste_de_la_voie(cap, def_sous_classe):
		return true
	return cap.get_classes().is_empty()


## ⭐⭐⭐⭐⭐ LA MÊME QUESTION, POSÉE À UNE LISTE QUELCONQUE (6 janv. 2027) — LE CORPS EST ICI, et les DEUX listes qui
## peuvent vivre sur une fiche l'appellent : celle de la CLASSE et celle de sa SOUS-CLASSE.
##
## ⚠️⚠️ TROIS SOURCES POUR UN « OUI », ET LES TROIS COMPTENT :
##   • le sort dit lui-même à quelle CLASSE il appartient (`FicheCapacite.appartient_a_la_classe`) — ⚠️ `ALL` veut dire
##     « ne pose pas cette question » ;
##   • la LISTE le nomme, par son identifiant ou par son nom ;
##   • ⭐⭐⭐⭐⭐ ET LE SORT PEUT NOMMER LA VOIE ELLE-MÊME (7 janv. 2027) : c'est `id_de_voie`, l'identifiant de la
##     sous-classe dont on interroge la liste — le compendium 5e étiquette ainsi ses domaines et ses sous-classes
##     (« Cleric (Light) » → `light`), et une voie qui porte cet identifiant reprend ces sorts sans rien écrire
##     (voir FicheCapacite.sous_classes). ⚠️ Un identifiant VIDE — une liste de CLASSE, qui n'a pas de voie — ne
##     demande rien : c'est ce qui laisse `_est_de_la_liste` exactement comme avant.
## Et l'ÉDITION doit être la même des deux côtés (voir _est_de_l_edition_de_la_classe, à qui on passe la CLASSE, même
## pour une liste de sous-classe : c'est le jeu de la classe qui décide).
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


## ⭐⭐⭐⭐⭐ CE SORT SE JOUE-T-IL DANS L'ÉDITION DE CETTE CLASSE ? (6 janv. 2027, demande de l'auteur : « ajouter
## edition (sous systeme) pour les capacités également, afin de proposer uniquement les sorts de la même édition
## que la classe (3ème/4ème/5ème) ».)
##
## C'est LA règle du champ `FicheCapacite.edition`, et elle est ici, une seule fois, parce que DEUX portes la
## demandent : la liste d'une classe (`_est_de_la_liste`, donc ce qu'un clerc reçoit et ce qu'un parchemin sait
## lire) et les candidats d'un choix de niveau (`_ajouter_candidat`).
##
## ⚠️⚠️ DEUX CAS NE FILTRENT RIEN, ET C'EST VOULU :
##   • AUCUNE CLASSE — une fiche sans définition (un don, un pouvoir de race ou d'objet) : il n'y a pas d'édition
##     à comparer, donc rien à écarter ;
##   • UN AUTRE SYSTÈME QUE LE d20 — l'édition est une notion des trois variantes du d20 (voir
##     GameConstants.EditionD20), et ni le d100 ni le jeu stratégique n'en ont une : leur catalogue garde donc
##     TOUT, exactement comme avant que ce champ existe.
##
## ⚠️ LA COMPARAISON EST CELLE DE LA DONNÉE, et c'est `def_classe.edition` qui parle (le défaut étant la 5e des
## DEUX côtés — voir FicheCapacite.edition, qui l'a pris de DefinitionClasse.edition) : une classe et ses sorts
## qui ne disent rien s'accordent donc sans rien écrire, et seul ce qui est écrit change quelque chose.
func _est_de_l_edition_de_la_classe(cap: FicheCapacite, def_classe: DefinitionClasse = null) -> bool:
	if cap == null:
		return false
	if def_classe == null:
		def_classe = get_definition_classe()
	if def_classe == null or def_classe.systeme != GameConstants.SystemeRegles.D20:
		return true
	return int(cap.edition) == int(def_classe.edition)


## ⭐⭐⭐⭐⭐ CE « SORT » EST-IL VRAIMENT UN SORT, POUR LE SYSTÈME DE CETTE CLASSE ? (6 janv. 2027)
##
## C'est la porte de la SENTINELLE -1 de `niveau_slot`, et elle est ici, une seule fois, parce que DEUX portes la
## demandent : les candidats d'un choix de niveau (`_ajouter_candidat`) et la liste qu'une classe reçoit d'un
## bloc (`appliquer_sorts_de_liste`). Elle répond NON pour ce qui porte la catégorie « Sort » sans en être —
## l'effet d'une potion, une fiole d'acide, la riposte d'une arme (voir FicheCapacite.n_est_pas_un_sort).
##
## ⚠️⚠️ ELLE NE PARLE QUE DU d20, ET C'EST TOUT SON PRIX : la sentinelle dit « cet objet ne dépense aucun
## emplacement de sort », or le d100 paie ses sorts en TP et n'a AUCUNE notion d'emplacement — son `niveau_slot`
## est muet, et le lire comme une sentinelle écarterait TOUS ses sorts. Mesuré le 6 janv. 2027 : sans ce verrou,
## le pool de choix d'une classe d100 tombait de ses 46 sorts à zéro (voir Tests/test_montee_niveau.gd, « le pool
## par défaut »). Un autre système que le d20 garde donc tout son catalogue, exactement comme avant.
##
## ⚠️ AUCUNE CLASSE (une fiche sans définition) ne filtre rien non plus : il n'y a pas de système à interroger.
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
## pas besoin de jet ». ⚠️ Public, et c'est le SEUL point de lecture : la règle reste _est_de_la_liste.
func sort_de_sa_liste(cap: FicheCapacite) -> bool:
	var def_classe := get_definition_classe()
	if cap == null or def_classe == null:
		return false
	if _est_de_la_liste(cap, def_classe):
		return true
	# ⭐⭐⭐⭐⭐ ET LA LISTE DE SA SOUS-CLASSE COMPTE AUSSI (6 janv. 2027) : un chevalier occultiste recopie un parchemin
	# de SA liste, pas seulement de celle du guerrier — sans quoi la voie qu'il a choisie ne lui apprendrait rien par
	# parchemin, alors qu'elle lui donne ses sorts par choix. ⚠️ `ALL` : voir _est_dans_la_liste.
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
	# ⭐⭐⭐⭐⭐ ET CE SORT S'INSCRIT COMME APPRIS PAR UN PARCHEMIN (6 janv. 2027) : cette porte est celle de la
	# RECOPIE, et la classe n'y est pour rien — le sort ne comptera donc pas dans ce qu'elle demande (voir
	# sorts_de_parchemin et get_nb_sorts_connus). Un sort venu de la classe passe, lui, par
	# `apprendre_capacite`, ou par la liste de la classe à l'arrivée.
	if not sorts_de_parchemin.has(cap.id):
		sorts_de_parchemin.append(cap.id)
	return true


## Quand ce SORT redevient étudiable, en minutes totales de jeu : 0 quand aucune attente ne court (voir
## reessais_de_parchemin). ⚠️ La fiche ne lit JAMAIS l'horloge : c'est la règle qui lui passe l'heure.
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


## Range une capacité dans le conteneur que sa CATÉGORIE désigne : les dons chez les dons, les
## sorts au grimoire, le reste chez les capacités innées.
##
## ⚠️ « Compétence » n'est PAS une compétence ici : le catalogue du classeur range là ses pouvoirs
## GRATUITS (un pouvoir qui ne coûte rien n'est ni un sort ni un don à ses yeux). Une vraie
## compétence n'est pas une capacité — elle se déclare dans DefinitionClasse.competences, un
## dictionnaire de bonus. Les deux vocabulaires ne se mélangent donc pas.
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


## ⭐⭐⭐⭐⭐ LES SORTS QUE CE PERSONNAGE CONNAÎT DÉJÀ — son GRIMOIRE, tours de magie compris.
##
## ⚠️ C'EST LE GRIMOIRE, ET RIEN D'AUTRE : ce qu'un objet octroie (`get_capacites_connues` les compte aussi)
## n'est pas un sort APPRIS, et un bâton qui lance une boule de feu ne dispense pas un mage de l'apprendre.
## ⚠️ Et ce qui porte la catégorie « Sort » sans en être un reste dehors : l'effet d'une potion, rangé au
## catalogue avec les sorts, n'entre pas dans le compte (voir FicheCapacite.n_est_pas_un_sort).
## ⚠️⚠️ ET CE QU'UN PARCHEMIN A APPRIS RESTE DEHORS AUSSI (6 janv. 2027, demande de l'auteur : « le mage peut
## aussi apprendre depuis des parchemins et ces sorts-là ne doivent pas être considérés dans ce total ») : sa
## classe demande un compte de ce qu'ELLE fait apprendre, une recopie est un extra à côté (voir
## `sorts_de_parchemin`, et `get_nb_sorts_a_choisir` qui s'appuie sur ce compte).
func get_nb_sorts_connus() -> int:
	var total := 0
	for cap in grimoire_sorts:
		if cap == null or cap.n_est_pas_un_sort():
			continue
		# ⚠️⚠️ CE QU'UN PARCHEMIN A APPRIS NE COMPTE PAS (6 janv. 2027, demande de l'auteur — voir
		# `sorts_de_parchemin`) : la classe demande un compte de ce QU'ELLE fait apprendre, et un sort recopié
		# est un extra payé par l'étude d'un objet. Il reste au grimoire, il se lance, mais il ne dispense pas
		# le mage des sorts que sa classe lui demande.
		if sorts_de_parchemin.has(cap.id):
			continue
		total += 1
	return total


## ⭐⭐⭐⭐⭐ COMBIEN DE SORTS CE PERSONNAGE DOIT ENCORE CHOISIR À CE NIVEAU — la DIFFÉRENCE, et non le nombre
## de sa classe.
##
## 6 janv. 2027, retour de l'auteur : « les personnages du roster devraient avoir un choix/ajout de sorts si
## leur liste actuelle est plus petite que ce dont ils ont le droit », et « en montant au niveau 2, le système
## lui en propose 8 ! ». Sa classe (`DefinitionClasse.choix_sorts`) dit ce qu'il doit connaître AU TOTAL à ce
## niveau ; ce qui lui est proposé est ce total moins ce qu'il connaît, moins ce qui l'attend déjà.
##
##   • niveau 1, un mage qui n'a rien : 6 sorts à choisir — c'est la naissance, comme avant ;
##   • niveau 2, ce même mage qui a choisi ses 6 : 8 − 6 = 2 à choisir ;
##   • un mage de ROSTER de niveau 1 qui n'en connaît que 3 : les 3 qui manquent, à l'instant où il entre en
##     jeu (voir arriver_du_roster).
##
## ⚠️⚠️ UN CHOIX DÉJÀ OUVERT COMPTE AUSSI (voir _sorts_deja_en_attente), et c'est ce qui rend deux montées sans
## choisir justes : le second niveau ne redemande pas ce que le premier attend encore.
func get_nb_sorts_a_choisir(niveau: int) -> int:
	var def_classe := get_definition_classe()
	if def_classe == null:
		return 0
	# ⚠️ LE DÛ VIENT DE LA FICHE, plus de la classe seule (6 janv. 2027) : c'est elle qui somme la classe ET sa
	# sous-classe, et qui écarte celles des deux qui connaissent toute leur liste (voir get_sorts_dus).
	return maxi(0, get_sorts_dus(niveau) - get_nb_sorts_connus() - _sorts_deja_en_attente())


## ==============================================================================
## LA SOUS-CLASSE : CE QU'ELLE AJOUTE À LA CLASSE (6 janv. 2027)
## ==============================================================================
## ⚠️⚠️ UNE SEULE RÈGLE, ET ELLE TIENT EN UNE PHRASE : **la classe, PUIS sa sous-classe**, et là où les deux comptent,
## elles S'ADDITIONNENT. C'est la lecture de l'auteur (« une semi-définition de classe, lue en supplément »), et les
## portes ci-dessous sont celles qui la font parler : les emplacements (le cas qu'il a cité — une classe sans aucun
## emplacement qui en gagne), les sorts à connaître, les pools de choix, et les capacités par palier.
##
## ⭐⭐⭐⭐⭐ C'EST LE SEUL ENDROIT QUI SOMME : les portes de la CLASSE et celles de la SOUS-CLASSE gardent leur règle
## propre (elles ne se connaissent pas l'une l'autre), et c'est la FICHE qui réunit les deux — parce que c'est elle qui
## a les deux, et qu'une seule d'entre elles peut manquer (null).

## ⭐⭐⭐⭐⭐ LES EMPLACEMENTS DE SORTS DE CE PERSONNAGE À CE NIVEAU — **LA SOMME** de ceux de sa CLASSE et de ceux de sa
## SOUS-CLASSE.
##
## ⚠️⚠️ S'ILS S'AJOUTENT AU LIEU DE SE REMPLACER, C'EST TOUT L'INTÉRÊT DU CHANTIER, et c'est le cas que l'auteur a cité
## lui-même : un GUERRIER n'a AUCUN emplacement (sa ligne vaut neuf zéros), et sa voie de chevalier occultiste lui en
## donne — la somme vaut alors ceux de la voie, sans qu'une seule ligne de la classe ne bouge.
##
## ⚠️ ELLE EST LE POINT DE LECTURE UNIQUE des trois endroits qui posaient la ligne d'emplacements : la naissance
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
	# ⚠️ `get_emplacements` rend TOUJOURS les neuf nombres (même sans rien déclarer), donc les deux lignes ont la même
	# taille en pratique ; la garde est là pour le cas où l'une des deux définitions manquerait.
	for i in range(maxi(de_la_classe.size(), de_la_sous_classe.size())):
		var part_classe := int(de_la_classe[i]) if i < de_la_classe.size() else 0
		var part_sous_classe := int(de_la_sous_classe[i]) if i < de_la_sous_classe.size() else 0
		total.append(part_classe + part_sous_classe)
	return total


## Ce personnage a-t-il des emplacements de sorts, D'OÙ QU'ILS VIENNENT ? C'est LA question d'une classe qui n'en a
## pas et dont la voie en apporte : `DefinitionClasse.a_des_emplacements` ne suffit plus (elle ne connaît que la
## classe), et lire la classe seule laisserait un chevalier occultiste sans emplacements, donc sans sorts.
func a_des_emplacements_de_sorts() -> bool:
	var def_classe := get_definition_classe()
	if def_classe != null and def_classe.a_des_emplacements():
		return true
	var def_sous_classe := get_definition_sous_classe()
	return def_sous_classe != null and def_sous_classe.a_des_emplacements()


## ⭐⭐⭐⭐⭐ CE PERSONNAGE EST-IL UN LANCEUR, VOIE COMPRISE ? (7 janv. 2027, réponse de l'auteur : « pour est_lanceur() oui
## il doit prendre la sous-classe en compte si elle procure des emplacements ».)
##
## ⚠️⚠️ C'EST LA QUESTION DE LA FICHE, ET ELLE N'A PAS D'AUTRE PORTE : `DefinitionClasse.est_lanceur()` ne lit que la classe,
## et un GUERRIER dont la voie ouvre les emplacements (le chevalier occultiste) est bien un lanceur, lui. La règle est la
## même qu'ailleurs, et dans le même ordre : la CLASSE d'abord (son mana, ses emplacements), puis ce que la VOIE apporte.
##
## ⚠️⚠️ ELLE EST AUSSI CE QU'UN AFFICHAGE DOIT LIRE, et JAMAIS `get_definition_classe().est_lanceur()` : une voie ne peut
## apporter que des emplacements (`DefinitionSousClasse` n'a ni mana ni SP), donc la seule chose à ajouter à la classe est
## `a_des_emplacements_de_sorts()` — la même porte que les sorts, qui lit déjà les deux.
func est_lanceur() -> bool:
	var def_classe := get_definition_classe()
	if def_classe != null and def_classe.est_lanceur():
		return true
	return a_des_emplacements_de_sorts()


## …et sa magie lui vient-elle ENTIÈREMENT DE SA VOIE ? — la seule question que se pose le RÉSUMÉ de sa classe, qui doit
## alors dire d'où elle vient au lieu d'annoncer « pas de magie » à quelqu'un qui en a (voir `DefinitionClasse.get_resume`,
## dont c'est l'argument `par_sa_voie`).
func est_lanceur_par_sa_voie() -> bool:
	var def_classe := get_definition_classe()
	if def_classe != null and def_classe.est_lanceur():
		return false
	return a_des_emplacements_de_sorts()


## ⭐⭐⭐⭐⭐ LE TOTAL DE SORTS QUE CE PERSONNAGE DOIT CONNAÎTRE À CE NIVEAU — la CLASSE plus sa SOUS-CLASSE.
##
## ⚠️⚠️ ELLES S'ADDITIONNENT ICI AUSSI, ET POUR UNE RAISON PHYSIQUE : le grimoire d'un personnage est UN SEUL livre
## (voir `grimoire_sorts`). Un mage qui prend une voie qui exige deux sorts de plus doit donc en connaître deux de plus,
## et le compte « ce qu'il connaît déjà » est commun aux deux — c'est ce qui fait marcher `get_nb_sorts_a_choisir`.
func get_sorts_dus(niveau_demande: int) -> int:
	var total := 0
	for source: Variant in [get_definition_classe(), get_definition_sous_classe()]:
		if source == null:
			continue
		# ⚠️⚠️ CELLE QUI CONNAÎT TOUTE SA LISTE N'ENTRE PAS DANS CE COMPTE : elle vient de recevoir tous ses sorts d'un
		# bloc (voir appliquer_sorts_de_liste), et lui ouvrir un choix la ferait apprendre deux fois. C'est la règle du
		# clerc, et elle vaut pour une voie qui connaît la sienne de la même façon.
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


## ⭐⭐⭐⭐⭐ LE POOL DES CHOIX DE SORTS : les listes de la CLASSE et de la SOUS-CLASSE RÉUNIES (une seule fois chacune).
##
## ⚠️⚠️ ET SI LES DEUX SONT VIDES, LE POOL EST VIDE — ce qui veut dire « tout le grimoire du système » (c'est la règle
## d'un pool, voir `_ouvrir_un_choix`, et c'est ce qu'une classe qui n'en déclare aucun a toujours fait).
## ⭐ LA RÈGLE DE CETTE FONCTION EST DONC : dès qu'UNE des deux DÉCLARE une liste, la réunion parle, et l'autre — muette —
## n'élargit rien. Sans quoi un guerrier (dont la classe ne cite aucun sort) verrait sa voie occultiste lui proposer
## tout le catalogue du jeu au lieu de SA liste.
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


## ⭐⭐⭐⭐⭐ LE CHOIX DE SA VOIE S'OUVRE-IL MAINTENANT ? (6 janv. 2027)
##
## Un personnage n'a qu'UNE sous-classe dans sa vie : la porte se tait dès qu'il en a une, et ne redemande pas ce qui
## attend déjà une réponse (même règle que les sorts, voir `_sorts_deja_en_attente`).
##
## ⚠️⚠️ C'EST LA SOUS-CLASSE QUI DIT SON NIVEAU (`DefinitionSousClasse.niveau`), et c'est ce qui répond à la question de
## l'auteur (« à la création, ou plus tard ? ») : à 1 elle s'ouvre à la naissance, à 3 à la troisième montée. Le choix
## s'ouvre pour les voies que la CLASSE liste et que la SOUS-CLASSE acceptent (`get_sous_classes_de_classe`, qui dit
## aussi les incohérences), et pour celles qui sont proposables.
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


## ⭐⭐⭐⭐⭐ LES VOIES QUE CE CHOIX PROPOSE — les fiches résolues depuis les identifiants FIGÉS dans le choix, comme les
## candidats d'un don : une classe ou une sous-classe retouchée en cours de partie ne doit pas changer une liste déjà
## ouverte sous les yeux du joueur.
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


## ⭐⭐⭐⭐⭐ LE GESTE DU JOUEUR QUI CHOISIT SA VOIE : on l'écrit sur la fiche (c'est une donnée SAUVEGARDÉE), on retire le
## choix, et on lui donne TOUT DE SUITE ce que la voie apporte POUR SON NIVEAU ACTUEL — car elle peut se choisir
## longtemps après qu'elle s'est ouverte (voir `appliquer_sous_classe`).
##
## ⚠️ REFUSÉ quand ce n'est pas un choix de voie, ou quand l'identifiant n'est pas un de ses candidats : c'est la même
## garde que les autres choix, et elle évite qu'un identifiant écrit à la main donne une voie qui n'était pas proposée.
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


## ⭐⭐⭐⭐⭐ APPLIQUE LA VOIE CHOISIE (6 janv. 2027) — ce que le joueur reçoit à l'instant où il la tranche.
##
## TROIS CHOSES, ET DANS CET ORDRE :
##   1. SES CAPACITÉS, des niveaux traversés JUSQU'AU SIEN (elle peut s'ouvrir au niveau 3 et se choisir au 6 : les
##      capacités des trois paliers arrivent alors ensemble, comme une montée de plusieurs niveaux) ;
##   2. SES EMPLACEMENTS, par écart — c'est ce qui ouvre la magie à une classe qui n'en avait aucune ;
##   3. SA LISTE DE SORTS, une fois les emplacements là (« dont ils ont les slots » : `appliquer_sorts_de_liste` écarte
##      ce qu'on ne peut pas encore lancer, donc l'ordre compte), puis CE QU'ELLE EXIGE EN PLUS de sorts à connaître.
##
## ⚠️ ELLE EST REPLAYABLE SANS DOUBLER : `apprendre_capacite` et `_ranger_capacite` ne rangent jamais deux fois la même
## capacité, et les emplacements se posent par ÉCART (voir `_ajuster_emplacements`).
func appliquer_sous_classe() -> Array[String]:
	var logs: Array[String] = []
	var def_sous_classe := get_definition_sous_classe()
	if def_sous_classe == null:
		return logs
	logs.append("Voie : %s" % def_sous_classe.nom)
	for id_cap in def_sous_classe.get_ids_capacites_entre(1, level):
		var apprise := apprendre_capacite(id_cap)
		if apprise == null:
			logs.append("Capacité de la voie introuvable : %s" % id_cap)
		else:
			logs.append("Capacité de la voie : %s" % apprise.nom)
	initialiser_usages_journaliers()

	var avant := spell_slots_max.duplicate()
	var apres := get_emplacements_du_niveau(level)
	_ajuster_emplacements(avant, apres)
	# ⭐⭐⭐⭐ ET LES EMPLACEMENTS BONUS DE LA CARACTÉRISTIQUE (6 janv. 2027) : une voie qui écrit la caractéristique
	# d'incantation d'une classe qui n'en avait aucune ouvre, du même geste, les emplacements bonus de la règle de la 3e
	# — et ils arrivent PLEINS, comme ceux de la table (voir get_bonus_d_emplacements).
	_rattraper_les_emplacements_bonus(avant, apres)
	for appris in appliquer_sorts_de_liste():
		logs.append("Sort connu : %s" % appris.nom)

	# ⭐ CE QU'ELLE EXIGE EN PLUS attend une réponse (dons et sorts), comme à une montée : c'est le même mécanisme, donc
	# le même écran. ⚠️ Les deux passent par les portes de la FICHE (qui somment la classe et la voie) : un don déjà
	# demandé au même niveau par la classe ne sera pas demandé deux fois (voir `_ouvrir_un_choix`).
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
	# ⚠️ LES DONS ET LES SORTS VIENNENT DE LA FICHE, plus de la classe seule (6 janv. 2027) : ce sont ses portes qui
	# somment la CLASSE et sa SOUS-CLASSE (get_nb_choix_dons, get_sorts_dus) et qui réunissent leurs listes
	# (get_pool_de_dons, get_pool_de_sorts). Une classe sans sous-classe lit donc exactement ce qu'elle lisait avant.
	_ouvrir_un_choix("don", get_nb_choix_dons(niveau), get_pool_de_dons(), niveau, logs)
	# ⚠️ UNE CLASSE QUI CONNAÎT TOUTE SA LISTE N'APPREND RIEN PAR CHOIX (voir
	# DefinitionClasse.connait_toute_sa_liste) : ses sorts sont déjà arrivés juste avant (voir
	# appliquer_sorts_de_liste). Lui ouvrir un choix de sorts la ferait apprendre deux fois.
	# ⭐⭐⭐⭐⭐ ET CE QUI LUI EST PROPOSÉ EST LA DIFFÉRENCE, PAS LE NOMBRE DE SA CLASSE (6 janv. 2027) : la
	# fiche dit ce qu'il doit connaître AU TOTAL à ce niveau, et soustrait ce qu'il connaît déjà (voir
	# get_nb_sorts_a_choisir — c'est là qu'est la règle, et le rattrapage d'un roster la demande aussi).
	# ⚠️ La garde du « connaît toute sa liste » n'est plus ICI : elle est dans la somme du dû (voir get_sorts_dus), sinon
	# elle empêcherait une voie qui, elle, apprend par choix de demander ses sorts.
	_ouvrir_un_choix("sort", get_nb_sorts_a_choisir(niveau), get_pool_de_sorts(), niveau, logs)
	# ⭐⭐⭐⭐⭐ PUIS LA VOIE, au niveau qu'ELLE déclare (voir _ouvrir_le_choix_de_sous_classe) : une fois dans la vie du
	# personnage, et seulement si sa classe en ouvre et qu'il n'en a pas déjà une.
	_ouvrir_le_choix_de_sous_classe(def_classe, niveau, logs)
	# ⭐ LES POINTS À RÉPARTIR de la croissance (voir CroissanceParPoints) : ce n'est pas un gain,
	# c'est un choix — il se range donc avec les autres. La liste des caractéristiques est FIGÉE ici,
	# comme celle des dons : c'est le SYSTÈME DE LA CLASSE qui dit lesquelles il a.
	_ouvrir_un_choix(
		"caracteristique",
		def_classe.get_points_de_caracteristiques(niveau),
		GameConstants.get_stats_du_systeme(def_classe.systeme),
		niveau,
		logs,
	)


## ⭐⭐⭐⭐⭐ OUVRE UN CHOIX, OU LE COMPLÈTE (6 janv. 2027).
##
## ⚠️⚠️ LA RÉUNION PLUTÔT QUE L'EMPILEMENT : depuis qu'une SOUS-CLASSE peut demander les mêmes choses qu'une classe, deux
## entrées « un don au niveau 3 » peuvent naître du même niveau — et deux entrées demanderaient la même chose DEUX FOIS
## (le joueur choisirait deux dons là où un seul était promis). Une entrée du même type ET du même niveau reçoit donc le
## compte en plus, et sa liste s'élargit.
##
## ⭐ CE QUE ÇA CHANGE POUR LES DONNÉES D'AUJOURD'HUI : rien du tout. `choix_dons` et `choix_sorts` ont une entrée par
## niveau, donc aucun chevauchement n'existe tant qu'une sous-classe n'en apporte pas — et les sorts, eux, étaient déjà
## dédoublonnés (voir _sorts_deja_en_attente, qui retranche ce qui attend du dû).
##
## ⚠️ UNE LISTE VIDE VEUT DIRE « TOUT LE CATALOGUE » (la règle d'un pool) : quand l'une des deux est vide, la réunion
## reste VIDE, sinon la source muette restreindrait ce que l'autre ouvrait.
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
	var morceau := "de plus" if en_plus else ""
	if type == "caracteristique":
		logs.append("À répartir : %d point%s de caractéristique%s" % [
			nombre, "s" if nombre > 1 else "", " " + morceau if en_plus else "",
		])
	elif type == "sous_classe":
		# ⚠️ UNE VOIE NE SE COMPTE PAS COMME UNE CAPACITÉ : le journal dit ce que le joueur doit trancher.
		logs.append("À choisir : ta voie")
	else:
		logs.append("À choisir : %d %s%s%s" % [
			nombre, type, "s" if nombre > 1 else "", " " + morceau if en_plus else "",
		])


## Le joueur a-t-il des choix à faire avant de continuer ?
func a_des_choix_en_attente() -> bool:
	return not choix_en_attente.is_empty()


## Les candidats d'un choix, FILTRÉS : ce que le personnage possède déjà sort de la liste, comme
## ce qui demande un niveau plus haut. Le pool est celui de la classe, ou tout le catalogue de la
## catégorie quand elle n'en déclare aucun — dans le système de la classe, et lui seul.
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
	# ⭐⭐⭐⭐⭐ QUATRE RÈGLES DE PLUS, ET ELLES NE VALENT QUE POUR UN SORT (5 puis 6 janv. 2027) : un don ou
	# une aptitude se proposent exactement comme avant.
	if cap.categorie == "Sort":
		var def_classe := get_definition_classe()
		# (1) CE QUI N'EST PAS UN SORT NE SE PROPOSE PAS COMME UN SORT (6 janv. 2027) : la SENTINELLE -1 de
		# `niveau_slot` — le défaut du champ depuis ce jour-là — range là l'effet d'une potion, une fiole
		# d'acide, la riposte d'une arme. Ils portent la catégorie « Sort » parce qu'ils se lancent comme
		# des sorts, et ils étaient donc proposés à l'apprentissage d'un mage comme des sorts de niveau 1.
		# ⚠️ La règle est sur la fiche (voir FicheCapacite.n_est_pas_un_sort), et la porte qui dit si elle
		# parle est `_est_vraiment_un_sort` — elle seule sait que le d100 n'a pas d'emplacements.
		if not _est_vraiment_un_sort(cap, def_classe):
			return
		# (2) L'ÉDITION DE LA CLASSE, ET RIEN D'AUTRE (6 janv. 2027) : un mage réglé en 3e ne se voit
		# proposer que des sorts de 3e (voir _est_de_l_edition_de_la_classe, la règle et ses trois
		# exceptions — dont le d100, qui garde tout son catalogue).
		if not _est_de_l_edition_de_la_classe(cap, def_classe):
			return
		# (2bis) ⭐⭐⭐⭐⭐ UN SORT D'UNE AUTRE CLASSE NE SE PROPOSE PAS À CELLE-CI (6 janv. 2027, défaut remonté par
		# l'auteur : « mon mage a dans sa liste des sorts de clerc également »).
		#
		# ⚠️⚠️ CE QUI SE PASSAIT : le pool d'un choix valait « tout le catalogue » dès que la classe ne déclarait aucune
		# liste — ce qui est le cas du mage —, et les quatre règles ci-dessus ne regardaient que le SORT (édition, effets,
		# emplacement). Rien ne demandait à qui il APPARTIENT, alors que le catalogue le dit (le champ `classe`/`classes`
		# de chaque .tres). Un mage de niveau 1 se voyait donc proposer 52 sorts, dont ceux des clercs.
		#
		# ⭐ LA RÈGLE EST CELLE QUI EXISTAIT DÉJÀ POUR LA LISTE D'UNE CLASSE (`_est_de_la_liste`) : le sort s'inscrit
		# lui-même chez ses classes, et la classe peut en plus inscrire les siens par sa liste (`DefinitionClasse.sorts_disponibles`)
		# ou en emprunter une à une classe (`DefinitionSousClasse.classe_de_sorts`). Les deux sources se réunissent.
		#
		# ⚠️ ELLE NE PARLE QUE DU d20 : les sorts de l'autre jeu n'ont pas de classe à eux (leurs « pouvoirs » sont
		# tagués « aucune classe »), et leur catalogue doit rester entier — c'est exactement la garde de la règle
		# précédente, et sans elle le d100 perdrait TOUS ses pouvoirs.
		if (
			def_classe != null
			and def_classe.systeme == GameConstants.SystemeRegles.D20
			and not _est_un_sort_de_ce_personnage(cap)
		):
			return
		# (3) UN SORT QUI NE FAIT RIEN NE SE PROPOSE PAS (voir FicheCapacite.a_des_effets_reels) : les
		# coquilles de l'import se gardent au catalogue pour le référencement, jamais dans un choix — un
		# joueur qui dépense un choix sur un sort muet ne peut même pas le lancer.
		if not cap.a_des_effets_reels():
			return
		# (4) LE MÊME FILTRE QUE LA LISTE DU CLERC (voir appliquer_sorts_de_liste) : un sort n'entre
		# qu'avec les EMPLACEMENTS de son niveau. Sans lui, un mage de niveau 1 se voyait proposer les
		# 183 sorts du catalogue, sorts de niveau 9 compris — `niveau_requis` ne dit rien d'un sort.
		# ⚠️ La garde `a_des_emplacements` est essentielle : une classe qui n'a PAS d'emplacements (tout
		# le d100, dont les sorts se paient en réserve magique) garde tout son catalogue, comme avant.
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


## ⭐ « Gue N1 » : la CLASSE ET LE NIVEAU en abrégé, pour les tableaux d'écran (voir
## GameConstants.get_abrege_classe, et DefinitionClasse.get_abrege pour celle que la classe écrit
## elle-même). Une fiche sans définition — un monstre — n'est pas muette pour autant : l'abréviation
## vient alors du code, sur son identifiant de classe.
func get_classe_et_niveau() -> String:
	var def_classe := get_definition_classe()
	var abrege := DefinitionsPersonnage.abrege_de_classe(classe)
	if def_classe != null:
		abrege = def_classe.get_abrege()
	return "%s N%d" % [abrege, level]


## Résumé lisible de la progression, pour une future interface
func get_progression_texte() -> String:
	var def_classe := get_definition_classe()
	if def_classe == null:
		return "%s (niveau %d)" % [nom, level]

	var morceaux := PackedStringArray()
	morceaux.append("%s niveau %d" % [def_classe.nom, level])
	if plafond_atteint():
		morceaux.append("niveau maximum")
	else:
		morceaux.append("XP %d/%d" % [xp_actuelle, xp_requis_prochain_niveau()])
		# Le coût d'entraînement ne s'affiche que là où il compte : au centre d'entraînement, et
		# seulement si la classe en déclare un (sans table, la montée y est gratuite).
		if DefinitionsPersonnage.get_mode_montee() == GameConstants.ModeMontee.ENTRAINEMENT \
				and cout_entrainement() > 0:
			morceaux.append("entraînement %d po" % cout_entrainement())
	morceaux.append("PV %d/%d" % [pv_actuels, get_pv_max_totale()])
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
			emplacements.append("n%d %d/%d" % [i + 1, get_slots_libres(i + 1), get_slots_max(i + 1)])
	if not emplacements.is_empty():
		morceaux.append("emplacements " + ", ".join(emplacements))

	return " · ".join(morceaux)
