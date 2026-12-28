@tool
class_name FicheCapacite
extends Resource


## ⭐⭐⭐⭐⭐ LES MENUS QUE CETTE FICHE PROPOSE À L'ÉDITEUR, CALCULÉS DEPUIS LEUR CATALOGUE (25 déc. 2026).
##
## ⚠️⚠️ ELLE EST `@tool` POUR CELA, ET RIEN D'AUTRE : l'inspecteur de Godot ne construit pas d'instance d'un script qui
## ne l'est pas, donc il n'appellerait jamais cette fonction — et sans elle, les deux champs ci-dessous n'auraient AUCUN
## menu, leur liste n'étant plus recopiée dans une annotation. ⭐ L'auteur a mesuré que ça marche (« Le @tool
## fonctionne! »), après l'essai fait sur `EffetCapacite`, et a demandé de généraliser.
##
## ⭐ DEUX CHAMPS ICI, DEUX CATALOGUES : les TYPES (les mots du moteur PLUS les états écrits, réunis par
## `Statuts.get_vocabulaire_des_types_d_effet`) et la CATÉGORIE DU TRIANGLE SRPG (`GameConstants.CATEGORIES_SRPG`).
## Voir `MenusDeLInspecteur` pour l'écriture du `hint_string`.
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"types":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_vocabulaire_des_types_d_effet())
		"srpg_categorie":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CATEGORIES_SRPG)
		# ⭐⭐⭐⭐⭐ CETTE FICHE N'A PLUS AUCUN MENU D'ÉTAT, ET C'EST VOULU (5 janv. 2027) : `statut_inflige` a fermé le
		# ban, puis `statut_soigne`, `statuts_soignes` et `statuts_immunises` le même jour. Un état vit DÉSORMAIS
		# DANS L'EFFET qui le porte (voir EffetCapacite, qui porte leurs trois menus), et la fiche ne décrit plus que
		# la capacité elle-même : son nom, ses coûts, son ciblage, sa catégorie. Les deux menus ci-dessus sont donc
		# les seuls qui lui restent, parce qu'ils parlent de la CAPACITÉ et non de ses effets.
		_: pass

@export_group("Général")
## L'identifiant de la capacité (le slug) : c'est lui que les fiches, les dons, les objets, les patrons et les sauvegardes citent.
@export var id: String = ""
## Le nom que le joueur lit (menu des sorts ou des aptitudes, journal, info-bulle).
@export var nom: String = "Boule de feu"
## Ce que le joueur lit sur la fiche de la capacité.
@export_multiline var description: String = "Inflige des dégâts de feu à un groupe d'ennemis."
## ⭐⭐⭐ LES APTITUDES (décision de l'auteur, 18 déc. 2026 : « oui on peut essayer comme ça, mais je pense que
## certaines capacités devront être codées en dur, peut-être en utilisant le champ de script comme pour les IA
## spécifiques »). Une aptitude est une CAPACITÉ DU CATALOGUE comme les autres : elle se donne par la classe
## (`DefinitionClasse.capacites`) ou par un don, elle a un nom, un coût — et sa CATÉGORIE la range dans le menu
## « Compétences & Aptitudes » au lieu de la liste des sorts.
##
## ⭐⭐⭐ TOUT SE JOUE SUR CE MOT : `categorie` = « Aptitude », et le reste du jeu suit — l'entrée n'apparaît plus
## dans les sorts (voir FicheEntite.get_capacites_a_proposer_en_combat), elle apparaît dans les aptitudes (voir
## ActionsDeCombat.aptitudes_possibles). ⚠️ La valeur s'ajoute EN FIN : c'est une chaîne, donc rien à convertir,
## mais on garde l'ordre pour que le menu de l'inspecteur ne bouge pas sous les doigts de l'auteur.
const CATEGORIE_APTITUDE: String = "Aptitude"

## ⭐⭐⭐ LA CINQUIÈME CATÉGORIE : « Objet » (21 déc. 2026 — demande de l'auteur : « le type objet dont je ne suis
## pas sûr comment le faire paraître comme "provenant" d'un objet »). Un pouvoir qu'un OBJET porte — la dynamite,
## une baguette — se déclare ici, et le moteur en déduit tout seul le mot « objet » dans ses types (voir
## `ReglesCombat.types_de_l_effet`) : une sauvegarde forcée par cet objet est donc reconnue par un bonus qui
## écrit « objet », exactement comme un sort l'est par « spell ».
##
## ⚠️ ELLE S'AJOUTE EN FIN, comme la constante des aptitudes le rappelle : c'est une chaîne, donc rien à
## convertir, mais l'ordre du menu de l'inspecteur ne doit pas bouger sous les doigts de l'auteur.
@export_enum("Sort", "Compétence", "Don", "Aptitude", "Objet") var categorie: String = "Sort"
## ⭐⭐⭐ LE PATRON D'UNE CAPACITÉ CODÉE EN DUR (18 déc. 2026) : le NOM du comportement que le moteur connaît,
## exactement comme `FicheEntite.script_ia` porte « SC_Zio » pour l'IA d'un monstre. Le carrefour est
## `Engine/patrons/patrons_de_capacite.gd` — c'est lui qui dit ce que chaque patron produit, et les deux écrans l'interrogent.
##
## ⭐⭐⭐ SON CONTRAT EST CELUI DU CLASSEUR, mot pour mot (voir `Engine/patrons/ia_specifiques.gd`, qui le cite) :
##     • VRAI  = le patron a TOUT fait — l'exécution s'arrête là (le coût, les résistances et les effets génériques
##       ne s'ajoutent pas) ;
##     • FAUX  = le patron a fait SA part — ou rien —, et le générique continue EN PLUS (les effets de la fiche, une
##       IA normale, ce qu'un objet porte…).
## C'est ce qui permet à un sort vraiment particulier de n'être que du code, à une capacité ordinaire de mélanger
## les deux, et à un objet d'être « scripté » en lui donnant une capacité à patron.
##
## ⚠️ VIDE = CAPACITÉ PUREMENT DE DONNÉES (le cas de tout le catalogue aujourd'hui), et ce champ NE PEUT PAS
## s'appeler « script » : Godot le réserve sur toute Resource, et `@export var script: String` REFUSE de compiler.
@export var patron: String = ""
## ⭐⭐⭐ L'ICÔNE DE LA CAPACITÉ (demande de l'auteur, 18 déc. 2026 : « si on veut attribuer une icône dans les
## sous-menus on ajoute un champ icon dans la ficheCapacite exactement comme pour la ficheItem »). ⚠️ ELLE EST
## FACULTATIVE ET VIDE PARTOUT AUJOURD'HUI : une capacité sans image s'affiche comme avant, avec son seul mot.
## Le pendant exact est `FicheItem.icon`, et les deux sont lus au même endroit — les entrées du menu des pouvoirs.
@export var icon: Texture2D
## ACTIF (on la lance) ou PASSIVE (elle s'applique tant qu'on la porte) — voir `GameConstants.TypeCapacite`.
@export var type: GameConstants.TypeCapacite = GameConstants.TypeCapacite.ACTIF
## Système de coût de la capacité. C'est LUI qui choisit la mécanique :
## MP (mana), SP (stamina), SLOT (emplacement de sort, à la D&D/Wizardry),
## ATWILL (gratuit, sans limite), ENCOUNTER et DAILY (usages limités),
## RECHARGE (usages puis regagnée au fil des tours), NONE (aucun coût).
## Aucune de ces règles n'est codée ailleurs : voir FicheEntite.peut_lancer / payer_cout.
@export var cost: GameConstants.AbilityCost = GameConstants.AbilityCost.SLOT
## ⭐⭐⭐⭐⭐ LE TYPE D'ACTION QUE CETTE CAPACITÉ CONSOMME PENDANT UN TOUR (11 janv. 2027) :
## AUCUNE (gratuite), MOUVEMENT (le déplacement du tour), MINEURE (une action mineure) ou STANDARD (une action
## standard, le défaut). ⚠️ Le défaut est STANDARD pour que tout le catalogue existant garde exactement le
## comportement qu'il avait avant ce mécanisme — une capacité qui ne dit rien coûte l'action standard du tour,
## comme autrefois `action_prise`. La dépense elle-même est dans `ActionsDeCombat` (`peut_payer_l_action`,
## `payer_l_action`), et les deux écrans de combat l'appellent sans la réécrire.
@export var type_action: GameConstants.TypeAction = GameConstants.TypeAction.STANDARD
## Le niveau minimum pour se la voir proposer (1 = accessible tout de suite).
@export var niveau_requis: int = 1
## ⭐⭐⭐⭐⭐ LA CATÉGORIE DE CETTE CAPACITÉ (7 janv. 2027 — voir `GameConstants.Rarete`) : le SORT lui-même — un sort
## de haut niveau n'est pas un tour de magie, et le trait d'une créature n'est pas un artefact.
##
## ⚠️⚠️ C'EST ELLE QUE LISENT SES EFFETS QUAND ILS N'EN ANNONCENT PAS (voir
## `EffetCapacite.categorie_de_la_source`) : une capacité légendaire frappe donc en légendaire sans qu'on coche quoi
## que ce soit sur chacun de ses effets.
## ⚠️ Elle ne perce une protection qu'à la condition d'être STRICTEMENT supérieure à la sienne, et jamais quand l'un
## des deux vaut AUCUN — le défaut (voir `GameConstants.rarete_perce`).
## ⚠️ Un coup d'ARME n'a pas de capacité : sa catégorie est celle de l'arme (`FicheItem.rarete`).
@export var rarete: GameConstants.Rarete = GameConstants.Rarete.AUCUN
## ⭐⭐⭐⭐⭐ LA MATIÈRE DE CETTE CAPACITÉ (10 janv. 2027 — voir `GameConstants.Matiere`) : le SECOND axe, à côté de
## `rarete`, et jamais mélangé avec elle. C'est ce qui permet à un trait de créature de dire que ses coups comptent
## comme une arme d'argent ou d'adamantine (5e, Ogremoch : « slam attacks are treated as magical and ADAMANTINE »).
## ⚠️ « AUCUNE » (le défaut) veut dire « cette capacité ne se prononce pas » : elle ne perce alors aucune protection
## qui nomme une matière, et rien de ce qui existe aujourd'hui ne change.
## ⚠️ Un coup d'ARME n'a pas de capacité : sa matière est celle de l'arme (`FicheItem.matiere`).
@export var matiere: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
## La classe de cette capacité, en UNE seule (`ALL` = toutes) : la forme simple, à côté de la liste `classes` — les deux se lisent ensemble (voir `get_classes`).
@export var classe: GameConstants.Classes = GameConstants.Classes.ALL
## ⭐⭐ LES CLASSES DONT CE SORT FAIT PARTIE, EN PLUS (demande de l'auteur, 9 déc. 2026 : « il faudrait
## élargir le champ "classe" des capacités à un Array car un même sort peut faire partie de plusieurs
## listes »). `classe` reste la forme SIMPLE — une seule classe, celle qu'écrivent les fichiers déjà
## importés — et les deux se lisent ENSEMBLE : voir get_classes.
@export var classes: Array[GameConstants.Classes] = []
## ⭐⭐⭐⭐⭐ LES SOUS-CLASSES ET DOMAINES DONT CE SORT FAIT PARTIE, EN PLUS DE SES CLASSES (7 janv. 2027, réponse de
## l'auteur : « oui il faut rajouter les éventuelles sous-classes et domaines maintenant qu'on peut les programmer
## (tant qu'elles n'existent pas ça ne changera rien) »).
##
## C'EST LE PENDANT DE `classes` POUR LA VOIE (`DefinitionSousClasse` — la « semi-classe » que la classe liste et que la
## fiche choisit). Le compendium 5e nomme les sous-classes de ses sorts entre parenthèses, et il y en a 28 :
##     • les neuf DOMAINES du clerc : Arcana, Death, Knowledge, Life, Light, Nature, Tempest, Trickery, War ;
##     • les huit CERCLES du druide : Arctic, Coast, Desert, Forest, Grassland, Mountain, Swamp, Underdark ;
##     • les cinq SERMENTS du paladin : Ancients, Crown, Devotion, Oathbreaker, Vengeance ;
##     • les quatre PATRONS du sorcier : Archfey, Fiend, Great Old One, Undying ;
##     • et les deux voies du guerrier et du voleur : Eldritch Knight, Arcane Trickster.
##
## ⚠️⚠️ LA VALEUR EST L'IDENTIFIANT DE LA VOIE (`DefinitionSousClasse.id`), écrit EN CLAIR — le libellé du compendium en
## minuscules, les espaces en tirets bas : « Light » → `light`, « Eldritch Knight » → `eldritch_knight`,
## « Great Old One » → `great_old_one`.
##
## ⭐ CE QU'ELLE DÉCIDE : une voie dont l'identifiant est écrit ici REPREND ces sorts, sans avoir à les nommer un par un
## dans `DefinitionSousClasse.sorts_disponibles` — c'est la troisième source de `FicheEntite._est_de_la_liste_de_la_voie`,
## et elle est lue APRÈS l'édition, l'appartenance à la classe et la liste de la voie.
## ⚠️ UNE VOIE QUI N'EXISTE PAS ENCORE LAISSE TOUT INCHANGÉ : une étiquette qui ne nomme aucune voie est simplement
## MUETTE — c'est le cas de tout le catalogue aujourd'hui, et c'est ce que l'auteur a demandé (« tant qu'elles n'existent
## pas ça ne changera rien »). C'est donc une donnée d'ATTENTE, écrite une fois pour toutes.
##
## ⚠️ ELLE VIENT DU COMPENDIUM, jamais d'une main : les 409 sorts de `Resources/Spells` la portent déjà (7 janv. 2027),
## et c'est le seul champ de cette fiche qui ne se relit pas dans un écran de jeu.
@export var sous_classes: Array[String] = []
## ⭐⭐ LA RACE DONT CE POUVOIR EST LE TRAIT, EN UNE SEULE (`ALL` = aucune en particulier, le défaut du
## catalogue) : la forme SIMPLE, à côté de la liste `races` — les deux se lisent ENSEMBLE (voir `get_races`),
## exactement comme `classe` et `classes`.
@export var race: GameConstants.Races = GameConstants.Races.ALL
## ⭐⭐ LES RACES DONT CE POUVOIR EST LE TRAIT, EN PLUS : le pendant de `classes` pour l'ESPÈCE, un même trait
## pouvant appartenir à plusieurs peuples. ⚠️ `ALL` n'y entre pas non plus — « aucune race en particulier »,
## et non « toutes » — c'est la même règle que pour les classes (voir `appartient_a_la_race`).
@export var races: Array[GameConstants.Races] = []
## À quel SYSTÈME DE RÈGLES ce pouvoir appartient (d20 ou d100). Les deux ne se mélangent pas
## dans une partie, mais un catalogue se construit pour les deux et se range par système :
## c'est ce champ qui les distingue. En d100, les paramètres du groupe « Second système »
## ci-dessous sont lus par le moteur ; en d20, ils sont ignorés.
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## ⭐⭐⭐⭐⭐ L'ÉDITION DU d20 À LAQUELLE CE POUVOIR APPARTIENT (demande de l'auteur, 6 janv. 2027 : « ajouter edition
## (sous systeme) pour les capacités également, afin de proposer uniquement les sorts de la même édition que la
## classe (3ème/4ème/5ème) -> défaut sur 5e comme pour le reste »).
##
## C'est le PENDANT EXACT de `DefinitionClasse.edition`, et son défaut est le MÊME — la 5e : un pouvoir qui ne dit
## rien se joue en 5e, exactement comme une classe qui ne dit rien (voir GameConstants.EditionD20).
##
## ⭐⭐⭐⭐⭐ CE QU'ELLE DÉCIDE : une classe ne propose et ne reçoit que les SORTS de SON édition (voir
## FicheEntite._est_de_l_edition_de_la_classe). Un mage réglé en 3e puise donc dans les sorts de 3e, et un sort
## écrit pour la 5e ne vient pas s'y mêler — c'est tout l'objet de ce champ, les trois éditions ayant chacune sa
## liste de sorts.
##
## ⚠️ ELLE NE PARLE QUE DU d20 : l'édition est une notion de ses trois variantes, et le d100 comme le jeu
## stratégique l'IGNORENT (voir `systeme`, juste au-dessus, qui dit à quel jeu le pouvoir appartient). Le
## catalogue du classeur la garde donc à sa valeur par défaut, et rien ne s'en sert pour lui.
##
## ⚠️ LE FILTRE NE VAUT QUE POUR UN SORT (`categorie == "Sort"`) : un don, une aptitude, une compétence ou un
## pouvoir d'objet se proposent comme avant, sans que l'édition soit regardée — ils ne puisent pas dans les
## listes de sorts, et les filtrer reviendrait à retirer des choix qui n'ont rien à voir avec une édition.
@export var edition: GameConstants.EditionD20 = GameConstants.EditionD20.EDITION_5
## ⭐ CAPACITÉ HORS RÈGLES (le « placeholder ») : elle est GARDÉE POUR MÉMOIRE, et le moteur ne la
## touche jamais.
##
## Elle sert à ce qu'on ne sait pas encore reproduire : un trait de monstre de 5e (« Magic
## Resistance », « Legendary Resistance »), une action qui n'est pas une attaque, un sort dont aucun
## effet n'a pu être lu (« Prestidigitation », « Light », « Mage Armor »). Ces capacités sont
## ÉCRITES sur la fiche avec leur description — la fiche doit pouvoir les montrer — mais elles ne se
## lancent pas, ne se paient pas, ne partent jamais dans une salve, et l'IA ne les voit pas.
##
## ⚠️ LE SEUL VERROU EST FicheEntite.peut_lancer(), qui rend faux : par lui passent la liste des
## capacités utilisables, le menu de magie, les attaques de base et le repli de l'IA. Il n'y a donc
## AUCUN test à ajouter ailleurs pour qu'une capacité hors règles se tienne tranquille — et le jour
## où le moteur saura la jouer, il suffira d'effacer ce drapeau.
## ⚠️⚠️ DEUX EXCEPTIONS, TROUVÉES LE 5 JANV. 2027 : ce verrou ne dit rien de l'APPRENTISSAGE. Une coquille
## ne se lance pas, mais elle pouvait encore être PROPOSÉE au choix d'une montée de niveau — un mage
## apprenait un sort sans effet, puis s'apercevait qu'il ne se lance pas. C'est `a_des_effets_reels()`
## ci-dessous que la liste des candidats interroge (voir FicheEntite._ajouter_candidat).
@export var unused_placeholder: bool = false


## ⭐⭐⭐⭐⭐ CE SORT PORTE-T-IL QUELQUE CHOSE ? (5 janv. 2027)
##
## Un sort importé du compendium arrive presque toujours en COQUILLE — `unused_placeholder`, et ZÉRO effet
## — en attendant que ses effets soient traduits (mesuré ce jour-là : 224 des 225 fiches de
## `Resources/Spells/d20_custom`). Ces coquilles SERVENT : un monstre les référence, une fiche les montre.
## Mais elles ne s'apprennent pas : proposer « un sort qui ne fait rien » à un joueur qui dépense un choix
## est un piège, et c'est la même règle que l'import du wizardry (« les placeholders du catalogue ne
## servent rien » — voir Outils/wizardry_vers_tres.gd, qui pioche ses sorts ainsi).
##
## ⚠️ ELLE EST ICI, ET UNE SEULE FOIS : le catalogue les garde (pour le référencement), le lancement les
## refuse (`FicheEntite.peut_lancer`, le verrou historique), et l'apprentissage s'en écarte par celle-ci.
func a_des_effets_reels() -> bool:
	return not unused_placeholder and not effets.is_empty()


## ⭐⭐⭐⭐⭐ CE « SORT » DU CATALOGUE EN EST-IL VRAIMENT UN ? (6 janv. 2027)
##
## LA QUESTION SE POSE POUR TOUT CE QUI PORTE LA CATÉGORIE « Sort » SANS EN ÊTRE : l'effet d'une potion, une
## fiole d'acide, la riposte d'une arme — des capacités qu'un OBJET porte, rangées au catalogue avec les sorts
## parce qu'elles se lancent comme eux. Elles étaient jusqu'ici indiscernables d'un sort de niveau 1 (le champ
## `niveau_slot` valait 1 partout, faute d'être écrit), donc proposées à l'apprentissage d'un mage.
##
## ⭐⭐⭐ C'EST `niveau_slot` QUI RÉPOND, ET LUI SEUL : sa SENTINELLE -1 (le défaut du champ) veut dire « ce
## n'est pas un sort », 0 est un tour de magie, et 1 à 9 sont de vrais sorts. ⚠️ La règle vit ici, une fois, et
## ses appelants la demandent au lieu de comparer le champ eux-mêmes (voir FicheEntite._ajouter_candidat).
##
## ⚠️ ELLE NE DIT RIEN DE LA CATÉGORIE : un don, une aptitude ou une compétence a la même sentinelle et rend
## donc vrai — c'est exact, ce n'est pas un sort non plus. C'est à l'APPELANT de ne la poser que sur ce qui
## prétend être un sort, sans quoi il refuserait les dons.
func n_est_pas_un_sort() -> bool:
	return niveau_slot < 0

@export_group("Coût & Ciblage")
## Le mana dépensé au lancement, quand le coût de la capacité est MP (voir `cost`).
##
## ⭐⭐⭐⭐⭐ LE DÉFAUT EST 0, ET C'EST UNE DÉCISION DE L'AUTEUR (6 janv. 2027 : « coût mana a pour défaut 5, le
## défaut devrait être à 0 »). Un pouvoir qui ne dit rien est donc GRATUIT : le prix ne s'invente pas, c'est la
## DONNÉE qui le chiffre.
##
## ⚠️⚠️ LA CONSÉQUENCE EST À CONNAÎTRE, et elle est chiffrée : un `.tres` qui n'écrivait pas `cout_mana` valait
## 5 par héritage du défaut, et vaut désormais 0. Mesuré le 6 janv. 2027 sur les 628 fiches du catalogue : QUATRE pouvoirs sont dans ce cas — les sorts d100 `arows`, `deban`, `gelun` et `rimpa` —, et ce
## sont eux qu'il faut éditer pour leur rendre leur prix (tous les autres l'écrivent noir sur blanc).
@export var cout_mana: int = 0
## L'endurance dépensée au lancement, quand le coût de la capacité est SP (voir `cost`).
@export var cout_stamina: int = 0
## ⭐⭐⭐ COMPOSANTES DE SORT consommées au lancement (demande de l'auteur, 6 déc. 2026) : « pour lancer un
## sort qui coûterait des composantes on doit avoir au moins X composantes en réserve (et le sort les
## consomme) ; ce sera utile pour limiter les sorts trop puissants ».
## ⚠️ 0 = ce sort n'en veut pas, et c'est le cas de TOUS les pouvoirs du catalogue : le verrou ne sert
## qu'aux sorts qu'on décide de limiter (voir GameState.get_cout_en_composantes).
@export var cout_composantes: int = 0
## Niveau de l'emplacement de sort dépensé (cost = SLOT).
##
## ⭐⭐⭐⭐⭐ TROIS VALEURS, TROIS SENS — ET LE DÉFAUT EST -1 (décision de l'auteur, 6 janv. 2027 : « niveau slot a
## pour défaut 1 ce qui ne va pas [pour] les sorts qui n'en sont pas vraiment (effets de potion, etc... sont
## également proposés), on devrait avoir un défaut sur -1 ») :
##   • -1 (LE DÉFAUT) — « CE N'EST PAS UN SORT » : un effet de potion, un trait de monstre, une aptitude, une
##     arme. Rien ne le propose comme un sort à apprendre, et il ne se prépare pas (voir `n_est_pas_un_sort`,
##     qui est la seule porte de cette question) ;
##   • 0 — un TOUR DE MAGIE : gratuit, il ne dépense aucun emplacement (voir FicheEntite._ne_coute_rien) ;
##   • 1 à 9 — le NIVEAU du sort, c'est-à-dire l'emplacement qu'il demande pour partir.
##
## ⚠️⚠️ LA CONSÉQUENCE EST À CONNAÎTRE, ET ELLE EST ASSUMÉE : un `.tres` qui n'écrit PAS `niveau_slot` valait 1
## par héritage du défaut, et vaut -1 désormais. Un VRAI sort de niveau 1 doit donc l'écrire — sans quoi il passe
## pour un sort mineur gratuit et disparaît de la préparation. L'auteur l'a demandé ainsi (« et du coup tous les
## sorts réels de niveau 1 à éditer ») : mesuré le 6 janv. 2027, 33 sorts de `Resources/Spells/d20_edited` sont
## dans ce cas (plus 34 coquilles de niveau 1 de `Spells/d20_custom`, qui ne se proposent de toute façon jamais,
## voir `a_des_effets_reels`).
##
## ⚠️ LA SENTINELLE NE SE CONFOND PAS AVEC CELLE D'UN ÉTAT : sur une entrée d'état, c'est 0 qui veut dire « ceci
## n'est pas un sort » (voir FicheEntite._levee_par_l_emplacement, qui lit un `niveau_sort` déjà ramené à 0).
@export var niveau_slot: int = -1
## Nombre d'usages autorisés par rencontre ou par jour (cost = ENCOUNTER / DAILY).
## ⚠️ Lu aussi par RECHARGE : c'est le nombre d'usages avant de devoir regagner la capacité.
@export var usages_max: int = 1
## TAUX DE RECHARGE, en pourcentage (cost = RECHARGE) : au début de chacun de ses tours, le porteur
## de la capacité lance 1d100, et un résultat STRICTEMENT inférieur à ce taux la lui rend pour le
## tour suivant. 0 % = jamais regagnée (une seule fois par combat), 100 % = à tous les coups (sauf
## un 100 pile).
##
## C'est la mécanique des souffles et des pouvoirs de monstre « recharge 5-6 » : sur un d6, 5 ou 6
## font 2 chances sur 6, soit 33 %. Ignoré pour tous les autres coûts.
@export_range(0, 100) var recharge_rate: int = 0
## QUI la capacité vise dans l'écran de choix : un ennemi, un groupe d'ennemis, un allié, soi-même, tout le camp… (`GameConstants.Target`). Voir `cible_plateau`, qui dit ce que le PLATEAU prend case par case.
@export var cible: GameConstants.Target = GameConstants.Target.ENEMY_GROUP
## ⭐⭐⭐⭐⭐ LE TYPE D'ENTITÉ QUE CETTE CAPACITÉ PEUT PRENDRE (`GameConstants.TypeEntite`) : `ALL` par défaut — la
## capacité prend tout le monde, comme avant. Un type précis (MORT_VIVANT, HUMANOIDE…) la limite aux créatures de
## ce type, aussi bien pour le ciblage (écrans, IA, camp) que pour l'application (la couche ne touche personne
## d'autre).
##
## ⚠️ CE CHAMP EST CELUI DE LA **CAPACITÉ** ; chaque EFFET porte le sien (`EffetCapacite.targettype`), ce qui permet
## à un sort de prendre tout le monde tout en réservant un de ses effets à un type particulier. ⚠️ ET C'EST ICI UN
## FILTRE DE CIBLE, TOUJOURS : pour un EFFET `BOOST` ou `CURSE`, son propre `targettype` n'est pas un filtre mais une
## condition « bonus/malus CONTRE ce type », qui ne compte que face aux créatures de ce type (voir
## `EffetCapacite.est_un_modificateur_contre_type`).
@export var targettype: GameConstants.TypeEntite = GameConstants.TypeEntite.ALL
## PORTÉE de la capacité, en LIGNES de combat (voir GameConstants.Distance, dont les commentaires
## donnent exactement cette lecture) : CLOSE n'atteint que le contact, MEDIUM va jusqu'à la seconde
## ligne, LONG porte partout. LONG est le défaut, et c'est celui de la magie.
##
## ⚠️ La portée appartient à la CAPACITÉ, pas à son porteur : une boule de feu garde la même portée
## que ce soit un magicien ou un pit fiend qui la lance. Ce qui change de porteur à porteur, c'est ce
## qu'elle COÛTE — voir FicheEntite.cout_capacites.
@export var portee: GameConstants.Distance = GameConstants.Distance.LONG
## Poids d'utilisation par l'IA : quand une créature connaît plusieurs pouvoirs, c'est ce nombre
## qui départage les tirages (la colonne « RandomVal » du classeur d'origine). 1 = neutre.
@export var poids_ia: int = 1

# --- TRIANGLE DES ARMES (SRPG) ---
@export_group("Triangle des armes (SRPG)")
## ⭐⭐⭐⭐ LA CATÉGORIE DE CE POUVOIR, POUR LE TRIANGLE (demande de l'auteur, 22 déc. 2026 : « on va avoir besoin de
## rajouter les fameuses catégories sur les items et capacités pour le "triangle" des armes. Il nous faudra une variable
## srpg_categorie et deux array srpg_effective_vs et srpg_weak_vs (des string dans lesquels je pourrais taper ce que je
## veux) »).
##
## ⚠️⚠️ C'EST UNE CHAÎNE, COMME SUR LES OBJETS, ET ELLE LE RESTE (22 déc. 2026) : un vrai `enum` (des entiers) se
## heurterait à la RÈGLE DES ÉNUMÉRÉS DE CE PROJET (« on ajoute à la fin »), parce qu'un `.tres` garde la VALEUR de
## l'énuméré — insérer une catégorie au milieu re-pointerait en silence tout ce qui est déjà réglé. Une chaîne s'élargit
## dans n'importe quel ordre.
## ⭐⭐ ET L'ÉDITEUR EN FAIT UN MENU DÉROULANT, CALCULÉ DEPUIS LE CATALOGUE (25 déc. 2026) : c'est ce qui supprime le
## seul piège du vocabulaire libre — une faute de frappe ne casse rien, elle fait que l'avantage ne se déclenche JAMAIS,
## en silence. ⚠️ La liste vit dans `GameConstants.CATEGORIES_SRPG` et NULLE PART AILLEURS : la fiche la demande dans son
## `_validate_property` (voir `MenusDeLInspecteur`), et `Tests/test_triangle_des_armes.gd` vérifie que les trois champs
## qui la proposent s'accordent bien avec elle.
##
## ⚠️ ELLE EST LE PENDANT EXACT DE `FicheItem.srpg_categorie` : les deux se lisent ENSEMBLE, et c'est ce qui permet à un
## même triangle de parler d'une épée comme d'une boule de feu (la règle qui les comparera — l'arme tenue en main droite
## contre ce que la cible encaisse — n'est pas encore écrite, et c'est voulu : elle attend l'équilibrage de l'auteur).
##
## ⚠️ LAISSER LA CASE VIDE (le défaut) TIENT LE POUVOIR EN DEHORS DU TRIANGLE : ni avantage, ni faiblesse. C'est le cas
## de TOUT le catalogue d'aujourd'hui, qui ne change donc pas d'un pouce.
@export var srpg_categorie: String = ""
## ⭐⭐⭐⭐⭐ LES EFFETS CONDITIONNELS DE CE POUVOIR (22 déc. 2026) : ce qu'il gagne ou perd selon CE QU'IL AFFRONTE —
## une catégorie du triangle, une race, une classe. C'est le pendant exact de `FicheItem.effets_conditionnels`, et le
## même objet de données (`EffetConditionnel`) : le triangle doit se lire pareil des deux côtés.
##
## ⚠️⚠️ ILS REMPLACENT `srpg_effective_vs` / `srpg_weak_vs` (décision de l'auteur, 22 déc. 2026) : ces tableaux
## disaient QUI est favori, la VALEUR restait dans le code, et c'est ce qu'il a refusé.
@export var effets_conditionnels: Array[EffetConditionnel] = []


## ⭐⭐⭐ CE POUVOIR EST-IL FAVORISÉ CONTRE CETTE CATÉGORIE ? L'ancienne porte, gardée telle quelle : même question,
## même nom, mais la réponse se lit maintenant dans les entrées conditionnelles du pouvoir.
func est_efficace_contre(categorie: String) -> bool:
	return l_avantage_contre(EffetConditionnel.Avantage.FORT, categorie)


## ⭐⭐⭐ …ET DÉFAVORISÉ CONTRE CELLE-CI ? Le pendant exact, lu par la même règle.
func est_faible_contre(categorie: String) -> bool:
	return l_avantage_contre(EffetConditionnel.Avantage.FAIBLE, categorie)


## CETTE CATÉGORIE PARLE-T-ELLE DE CE POUVOIR, DE CE CÔTÉ-LÀ ? Une seule lecture pour les deux portes ci-dessus, et
## elle interroge les entrées — donc les mêmes mots, comparés pareil que sur les objets.
func l_avantage_contre(avantage_voulu: EffetConditionnel.Avantage, categorie: String) -> bool:
	for entree in effets_conditionnels:
		if entree != null and entree.parle_de_cette_categorie(avantage_voulu, categorie):
			return true
	return false


## La comparaison d'un mot à une liste — écrite une seule fois pour les deux listes (voir `est_efficace_contre`).
## ⚠️ Une catégorie VIDE ne se compare à rien : elle rend faux au lieu de tomber sur les lignes vides d'une liste.
func _la_categorie_est_dans(liste: Array[String], categorie: String) -> bool:
	var cherche := categorie.strip_edges()
	if cherche.is_empty():
		return false
	for entree in liste:
		if entree.strip_edges().nocasecmp_to(cherche) == 0:
			return true
	return false

@export_group("Liste des Effets")
## Les effets de la capacité — la liste que lit le moteur quand elle porte (voir `get_effets_pour`, qui choisit selon l'issue du coup).
@export var effets: Array[EffetCapacite] = []
## Effets qui ne s'appliquent QUE si le coup a porté (le jet de touche a réussi). Une capacité
## qui ne fait aucun jet les applique comme les autres : voir get_effets_pour().
@export var effets_hit: Array[EffetCapacite] = []
## Effets qui ne s'appliquent QUE si le coup a raté : la traînée de feu d'un sort manqué, le
## poison qui gicle d'une lame qui mord à côté. Vide = un coup raté ne fait rien de plus.
@export var effets_miss: Array[EffetCapacite] = []
## ⭐⭐⭐⭐⭐ OÙ VIT L'ÉTAT QU'UNE CAPACITÉ POSE (5 janv. 2027) : il n'y a PLUS de champ d'état sur cette fiche —
## l'ancien `statut_inflige` a été RETIRÉ après la passe qui a porté les états des 22 pouvoirs du classeur dans leur
## groupe d100, puis celle qui a vidé les 166 effets du d20. Un état vit donc dans L'EFFET qui le porte
## (`EffetCapacite.statuts_infliges`, qui lui donne sa chance, sa sauvegarde et sa vie propres, et qui permet à un
## même coup d'en poser plusieurs — « paralysie 30 %, mort 5 % »), ou, pour un pouvoir du CLASSEUR, dans le groupe de
## ses paramètres d100 (`ParametresD100.statut_principal`).
##
## ⚠️ LA SEULE QUESTION QU'UN APPELANT SE POSE EST « QUEL ÉTAT CETTE CAPACITÉ POSE-T-ELLE ? », et la réponse est
## `get_etat_pose()`, plus bas : personne n'a à connaître les deux systèmes, ni la forme d'aucun champ.
##
## ⭐⭐⭐⭐⭐ LES CHAMPS D'ÉTAT DE CETTE FICHE ONT FERMÉ LE BAN, L'UN APRÈS L'AUTRE (5 janv. 2027) : `statut_inflige`
## d'abord, puis `niveau_effet`, `statuts_soignes` / `statut_soigne`, `statuts_immunises` et
## `soigne_tous_les_statuts`. L'auteur, mot pour mot : « Toutes ces variables peuvent en théorie s'exprimer dans un
## EffetCapacite aucune raison de l'avoir à la racine (la Capacité se décrit: nom, couts, utilisation, ciblage,
## categorie triangle, etc..) les EffetCapacite eux représentent ce que fait une capacité. »
##
## OÙ ILS SONT MAINTENANT — et chacun derrière SA porte, parce qu'aucun appelant n'a à connaître la forme d'un champ :
##   • POSER un état       → `EffetCapacite.statuts_infliges` (porte : `les_etats_infliges`), ou le groupe d100 d'un
##                           pouvoir du classeur (`ParametresD100.statut_principal`) — porte : `get_etat_pose` ;
##   • LEVER un état       → `EffetCapacite.statuts_leves`, porté par un effet `CURE_STATUT` (qui ne prend que ce
##                           qu'il nomme) — la fiche délègue la règle à `EffetCapacite.etats_leves_par` ;
##   • ÊTRE INSENSIBLE à   → les deux LISTES d'un effet : `EffetCapacite.statuts_immunises` (les états) et
##                           `EffetCapacite.types_capacites` (les capacités). ⭐⭐⭐⭐⭐ Et c'est la seule forme depuis le
##                           7 janv. 2027 : les champs singuliers `type_statuts` et `type_capacite` ont été retirés
##   • LE NIVEAU d'un état → `EffetCapacite.niveau_effet`, qui gagnait DÉJÀ sur celui d'ici.
##
## ⚠️ DEUX SENTINELLES RESTENT ICI, ET CE SONT DES MOTS, PAS DES DONNÉES : `TOUS_LES_STATUTS` (« tout ») et
## `TOUS_LES_STATUTS_DES_VIVANTS` (« tout sauf ce qui appartient aux morts ») s'écrivent dans une LISTE d'états —
## celle d'un effet comme celle que la fiche réunit. Leur règle vit dans `EffetCapacite.etats_leves_par`.
##
## ⚠️ La fiche ne VÉRIFIE pas ces identifiants (un état inconnu ne lève simplement rien) : c'est
## `Tests/test_catalogue_pouvoirs.gd` qui les confronte au catalogue, sur tout le catalogue.
const TOUS_LES_STATUTS := "*"
const TOUS_LES_STATUTS_DES_VIVANTS := "all-status_alive"
## La capacité peut VISER UN MORT (le P_DEAD du classeur, le `target_dead` des listes d'états) :
## un sort qui relève, une parole qui interroge un cadavre, une résurrection. Sans ce drapeau, une
## cible à 0 PV est simplement refusée par les règles (« valide = false ») — c'est le cas de toutes
## les attaques ordinaires, qui n'ont rien à faire sur un corps.
@export var cible_les_morts: bool = false

@export_group("Résistance magique & méthode de touche")
## La cible peut RÉSISTER ENTIÈREMENT, avant même qu'on lance l'attaque : un tirage de
## pourcentage contre sa Résistance Magique. Une RM de 25 = 25 % de chances de résister, et une
## cible qui résiste n'est tout simplement pas touchée (les autres cibles du groupe le sont).
## Un sort de soin laisse ceci à false.
@export var rm_enabled: bool = false
## Résistance aux sorts (d20 SEULEMENT) : la cible oppose à la capacité son niveau de RM
## (1d20 + niveau de l'attaquant + son bonus de SP contre la RM du défenseur + son bonus de RM).
## Une cible qui résiste n'est pas affectée du tout, mais les autres le sont normalement.
## Le d100 n'a pas cette notion : son RM ci-dessus EST la résistance.
@export var sr_enabled: bool = false
## Ajuste la RM de la cible POUR CE POUVOIR SEULEMENT (la fiche de la cible n'est jamais
## modifiée) : la valeur effective vaut « RM de la cible − mr_modifier ».
##   • +25 : le pouvoir est difficile à résister et transperce une RM de 100 % (elle tombe à 75).
##   • −10 : le pouvoir est au contraire plus facile à résister (100 devient 110).
## Une RM effective au-delà de 100 résiste toujours, en dessous de 0 jamais : aucun bornage.
## 0 = aucun ajustement, le cas courant.
@export var mr_modifier: int = 0
## La capacité ne fait AUCUN jet d'attaque (boule de feu, souffle de dragon). L'attaque ordinaire
## et cette variante coexistent, capacité par capacité — c'est un choix de conception, pas une
## exception. La capacité atteint alors simplement sa cible : ce sont les EFFETS qui se défendent
## chacun pour soi (EffetCapacite.sauvegarde), comme dans le VBA — une capacité peut passer ses
## dégâts pendant que son effet de statut est résisté.
@export var no_attack: bool = false
## La DÉFENSE que la capacité attaque, quand elle fait un jet d'attaque (méthode 1) : la classe
## d'armure, ou une défense de sauvegarde — les règles d20 valent « 10 + la sauvegarde ».
## Sans objet pour une capacité en no_attack : là, ce sont les effets qui portent leur sauvegarde.
@export_enum("classe_armure", "vigueur", "reflexe", "volonte") var defense_ciblee: String = "classe_armure"
## ⭐⭐⭐ LES TYPES DE CETTE CAPACITÉ, pour tous ses effets qui n'en déclarent pas (18 déc. 2026 — décision de
## l'auteur : « les deux, l'effet l'emporte s'il en a une »). C'est la commodité d'un sort qui n'a qu'un effet :
## on écrit « psychique » une fois ici plutôt que de le répéter effet par effet.
##
## ⚠️ UN EFFET QUI A SA PROPRE LISTE L'EMPORTE ENTIÈREMENT (voir `EffetCapacite.types`) : on ne FUSIONNE pas les
## deux, sinon un effet ne pourrait plus jamais RETIRER un mot donné par sa capacité.
##
## ⭐⭐⭐⭐⭐ CE QUE LE MOTEUR EN DÉDUIT : `ReglesCombat.types_de_l_effet` — c'est ainsi qu'un « +2 contre le feu » ou
## une immunité trouve sa cible.
##
## ⭐⭐⭐⭐⭐ ET LE MENU SE CALCULE DEPUIS LE CATALOGUE, LES DEUX MOITIÉS À LA SUITE (25 déc. 2026 — demandes de l'auteur :
## « tu pourrais passer la liste des types pour les jets de sauvegardes/effets en liste "fixée" pour éviter les erreurs
## de frappe ? », puis, l'édition dans l'inspecteur étant impossible pour les états : « on ne peut pas faire ça comme les
## types d'armes? ») :
##   • les mots du CODE — `GameConstants.TYPES_D_EFFET` — d'abord ;
##   • les identifiants d'ÉTATS du catalogue (`Resources/Statuts`) ensuite, dans l'ordre de `Statuts.get_ids()`.
##
## ⚠️⚠️ IL A D'ABORD FALLU LES RECOPIER ICI, ET C'EST CE QU'ON A CRU DÉFINITIF : sans `@tool`, l'inspecteur de Godot ne
## construit pas d'instance de cette fiche, donc n'appelle jamais `_validate_property`, et ne lit QUE l'annotation. ⭐
## L'essai du 25 déc. 2026 sur `EffetCapacite` a montré qu'AVEC `@tool` ça marche (l'auteur : « Le @tool fonctionne! ») :
## la recopie a donc disparu PARTOUT, et le catalogue est la SEULE source — `Statuts.get_vocabulaire_des_types_d_effet()`
## dit ce que le menu doit porter, et cette fiche le lui demande en tête de fichier.
##
## ⚠️ C'est une aide à la saisie, PAS UN VERROU : un mot absent du menu reste permis et se range tel quel — c'est le
## cas d'un état renommé ou retiré du catalogue, dont une fiche garde la trace.
@export var types: Array[String] = []


## ⭐⭐⭐ CETTE CAPACITÉ SE BAT-ELLE COMME UNE ARME ? — **MODE STRATÉGIQUE UNIQUEMENT** (21 déc. 2026).
##
## Le mode stratégique juge un POUVOIR sur la Magie et la Résistance (voir
## ReglesStrategiques.chances_de_toucher_du_pouvoir) — c'est la règle des sorts. Mais une TECHNIQUE MARTIALE, écrite
## comme une capacité, doit pouvoir se juger comme un coup d'épée : avec ce drapeau à vrai, elle passe sur
## Skill contre Speed, le profil de l'ATTAQUE DE BASE (voir ReglesStrategiques.chances_de_toucher).
##
## ⚠️ Aucun autre mode ne le lit : le d20 et le d100 jugent une capacité par ses propres seuils (ParametresD100).
@export var attaque_physique: bool = false
## ⭐⭐⭐ LE BONUS DE TOUCHER DE CE POUVOIR, EN POUR CENTAGE — **MODE STRATÉGIQUE UNIQUEMENT** (21 déc. 2026).
##
## Il s'ajoute au pourcentage du toucher du pouvoir dans ce mode (voir
## ReglesStrategiques.chances_de_toucher_du_pouvoir). ⚠️ C'est le pendant, pour une capacité, de
## `FicheItem.bonus_toucher` : un pouvoir ne tient pas son bonus d'une arme, et les deux champs se répondent.
## Aucun autre mode ne le lit — le d20 lit `is_spell_attack` et `get_attaque_de_sort()`, le d100 ses seuils.
@export var bonus_toucher: int = 0
## ⭐⭐⭐ LE BONUS DE CRITIQUE DE CE POUVOIR, EN POUR CENTAGE — **MODE STRATÉGIQUE UNIQUEMENT** (21 déc. 2026).
##
## ⚠️ IL N'A D'EFFET QUE SUR UN POUVOIR QUI BLESSE : l'auteur l'a dit — « pour un pouvoir portant seulement un
## effet/état sans dégât, le critique n'aura aucune influence ». Le pourcentage est calculé quand même (l'écran
## peut l'afficher), mais le résultat reste une simple touche (voir ReglesStrategiques._issue_de_touche).
@export var bonus_critique: int = 0
## ⭐ LE SORT DEMANDE UN JET D'ATTAQUE (le « Firebolt », un rayon de givre) : il vise alors une
## DÉFENSE (`defense_ciblee`, la classe d'armure le plus souvent) comme n'importe quelle arme, et
## son bonus d'attaque ne vient PAS de l'arme tenue mais du sort lui-même — voir
## get_attaque_de_sort().
##
## ⚠️ Laisser FAUX pour tout ce qui n'en demande pas : une boule de feu, un souffle, un soin. Une
## telle capacité atteint sa cible, et ce sont ses EFFETS qui se défendent chacun pour soi.
## ⚠️ C'est le pendant de `no_attack`, et les deux ne se contredisent pas : celui-là dit « aucun jet
## d'attaque », celui-ci dit « et quand il y en a un, il est magique ».
@export var is_spell_attack: bool = false
## ⭐⭐⭐⭐ CETTE CAPACITÉ FRAPPE-T-ELLE AVEC L'ARME EN MAIN ? (demande de l'auteur, 25 déc. 2026 : « tout ce qui
## utilise l'arme (les capacités incluse on devrait peut être ajouter un bool la dessus "utilise l'arme"). On a déjà
## sur les effets "dégâts de l'arme", mais la capacité en elle même je pense que rien n'indique si c'est une capacité
## utilisant l'arme en main »).
##
## LA QUESTION, ET RIEN D'AUTRE : le coup part-il de l'ARME équipée ? Une botte secrète, un « coup brutal » qui prend
## l'arme et y ajoute ses propres dégâts, un assaut monté — oui. Une boule de feu, un souffle, un soin — non.
##
## ⚠️⚠️ C'EST CE DRAPEAU QUI DIRA AUX RÈGLES DE MAÎTRISE SI L'ARME COMPTE POUR CETTE CAPACITÉ : en 5e le terme
## d'édition ne s'ajoute qu'aux armes connues, en 4e l'arme donne son bonus de maîtrise à qui la connaît, en 3e une
## arme inconnue se manie à −4 (voir `FicheItem.d20_categories` pour les familles, et `FicheEntite.get_bonus_attaque_arme`
## pour le seul endroit où ces règles se brancheront). Un sort qui ne frappe pas avec l'épée ne doit RIEN payer de tout
## cela — c'est toute la raison de ce champ.
##
## ⚠️ À NE PAS CONFONDRE AVEC `Effect.WEAPON_DAMAGE`, qui dit « tant de pour cent des dégâts d'ARME » : celui-là est
## un EFFET, celui-ci est la CAPACITÉ. Une capacité peut porter l'un, l'autre, ou les deux : elle peut manger l'arme
## sans être un coup d'arme (un sort qui prend les dégâts de l'épée pour les jeter en zone) et être un coup d'arme sans
## en tirer les dégâts (une botte qui ne fait que renverser).
##
## ⚠️ FAUX PARTOUT AUJOURD'HUI, ET RIEN NE LE LIT ENCORE : le champ est posé pour que l'auteur le règle dès maintenant
## sur ses capacités, et les trois règles ci-dessus l'allumeront le jour où elles arriveront.
@export var utilise_l_arme: bool = false
## ⭐⭐⭐⭐⭐ LA CARACTÉRISTIQUE AVEC LAQUELLE CETTE CAPACITÉ ATTAQUE (5 janv. 2027, décision de l'auteur :
## « on a caracteristique incantation sur la capacité qui au final ne sert pas […] si c'est le cas : renommer
## la variable en "stat_attaque" et modifier son commentaire en conséquence »). Un nom qui dit ce qu'elle
## fait, parce qu'elle ne sert PAS qu'à la magie : la Dextérité du gobelin et de sa dague, la Force du
## hobgoblin et de sa lame, l'Intelligence de la liche et de son contact paralysant.
##
## C'est ELLE que lit le JET D'ATTAQUE de la capacité (voir get_attaque_de_sort) : la base vient de la fiche
## ou de la classe, et son modificateur d'ici — exactement comme la Force d'une épée pour un coup d'arme.
##
## ⭐ `NONE` (le défaut) = « comme d'habitude » : la capacité ne dit rien, et l'attaque suit le chemin
## ordinaire — l'arme équipée, ou la Force à défaut d'arme (voir FicheEntite.get_caracteristique_arme).
##
## ⚠️ La remplir est le CAS PARTICULIER, et c'est le SPÉCIFIQUE qui l'emporte sur le général : une attaque
## naturelle qui ne suit pas la Force, une attaque de sort qui obéit à la magie de son porteur, un pouvoir
## conféré par la race ou par un objet.
##
## ⚠️⚠️ LE DD D'UN EFFET NE LA LIT PLUS (5 janv. 2027) : sa chaîne est `EffetCapacite.stat_dd`, puis la
## caractéristique de la FICHE du lanceur, puis celle de sa CLASSE (voir EffetCapacite.get_dd). Une capacité
## qui n'a pas d'effet, comme la Fiole d'acide, n'a donc aucun DD à déclarer ici.
@export var stat_attaque: GameConstants.Abilities = GameConstants.Abilities.NONE
## La capacité est une ATTAQUE DE BASE : le coup que la créature porte elle-même — ses griffes, ses
## crocs, la masse qu'elle tient — et non un pouvoir qu'elle lance. Le pit fiend du compendium en
## déclare trois (« Bite », « Claw », « Mace ») : ce sont elles qui font sa multiattaque.
##
## ⚠️ Une fiche qui déclare une ou plusieurs attaques de base N'UTILISE PLUS son attaque par défaut
## (FicheEntite.attaquer_avec_arme), celle qui reste pour les monstres les plus simples : à chaque
## coup d'une salve, le combattant prend l'une des siennes À TOUR DE RÔLE (voir
## FicheEntite.get_attaques_de_base), donc il mord, griffe puis frappe à la masse au lieu de répéter
## trois fois la même attaque.
@export var basic_attack: bool = false

@export_group("Hors combat")
## Lançable au camp (dans le donjon, hors des combats) : soins, bénédictions,
## restauration de mana, délivrance... C'est ce qui alimente la liste des sorts
## de camp de la fiche de personnage.
@export var sort_de_camp: bool = false
## ⭐ LE RITUEL : la capacité ne se lance PAS pendant un combat. Elle est donc absente de la liste des
## actions du tour (voir Combat._remplir_liste_sorts) et l'IA ne la voit même pas (FicheEntite.
## get_capacites_utilisables). C'est l'autre face de `sort_de_camp` :
##   • `sort_de_camp` : « se lance AUSSI au camp » — le soin de 5e, qui combat ET repose ;
##   • `rituel`       : « ne se lance QU'au camp » — un rappel, une carte du donjon, un repos. C'est
##                      le rituel au sens propre : il se pratique hors du combat, posément.
## ⚠️ Les deux alimentent la liste des sorts de camp de la fiche (voir est_utilisable_au_camp) :
## cocher ici suffit, et c'est ce qu'on veut — une capacité qui ne servirait ni en combat ni au camp
## n'aurait aucune raison d'être dans le jeu.
##
## ⚠️ Le verrou n'est PAS FicheEntite.peut_lancer() : au camp, la fiche lance ses sorts par le même
## `peut_lancer` (voir popup_fiche_perso), et un rituel doit rester lançable là-bas. Ce qui l'écarte
## d'un combat est la LISTE, et rien d'autre.
@export var rituel: bool = false
## Téléportation offerte par la capacité : « Hinas » ressort du donjon, « Ryuka » ramène dans un
## lieu déjà connu. Le pouvoir ne fait que DÉCLARER la destination ; c'est le jeu qui l'exécute.
@export var teleportation: GameConstants.Teleportation = GameConstants.Teleportation.AUCUNE

@export_group("Second système (d100)")
## Paramètres de la capacité dans le système d100 (seuils, facteurs, variance, élément).
## Laissé vide, le système utilise ses valeurs par défaut. Le système d20 les ignore.
@export var parametres_d100: ParametresD100 = null

@export_group("Animation")
## ⭐ L'IMPACT EN COMBAT CLASSIQUE (le couloir) : ce que le joueur voit se poser sur la cible — l'explosion
## de flammes d'une boule de feu, une gerbe de soin, un éclair.
##
## Une `PackedScene`, et non une simple texture : une explosion est une petite scène à elle (AnimatedSprite2D,
## CPUParticles2D, AnimationPlayer, un shader...), et chacun monte la sienne sans que le moteur ait à la connaître.
## Vide = rien ne se joue, et c'est le cas de tout ce qui existe aujourd'hui.
##
## ⚠️ C'est l'écran CLASSIQUE qui la joue, et lui seul (`Combat.jouer_effet_visuel`) : posée sur la cible, jouée si
## elle sait se jouer toute seule, puis effacée — un effet visuel n'est pas un état, il ne laisse rien derrière lui.
## ⚠️ Sans objet hors des combats : le camp n'a pas d'écran de bataille sur lequel la poser.
## ⭐⭐ EN TACTIQUE, ELLE SERT DE REPLI à `anim_tactical` (juste plus bas) : un pouvoir qui ne déclare que celle-ci
## se voit donc dans les DEUX écrans.
## ⚠️ AUCUN PROJECTILE DANS CET ÉCRAN (décision de l'auteur, 16 déc. 2026) : il ne joue que l'impact.
## `effet_de_projectile` ne concerne que le plateau.
@export var effet_visuel: PackedScene = null

## ⭐⭐⭐ COMBIEN D'IMPACTS POUR UN MÊME SORT, DANS L'ÉCRAN CLASSIQUE (16 déc. 2026, demande de l'auteur, ses mots :
## « Ajout d'un champ int dans animation sous effet visuel (qui concerne le mode classique) -> nombre d'impacts
## (j'aimerais en mode classique on puisse afficher plusieurs impacts avec un court délai entre eux sur certains
## sorts) -> défaut à 1 purement visuel bien sûr (un peu comme le nombre de projectiles en tactique) »).
##
## 1 par défaut : un seul impact, exactement comme avant ce champ. 3 montre le MÊME effet trois fois de suite,
## espacées de `GameConstants.DELAI_ENTRE_LES_IMPACTS_EN_CLASSIQUE` — une pluie de météores, une volée d'éclairs,
## un sort qui frappe plusieurs fois.
##
## ⚠️⚠️ PUREMENT VISUEL, ET ÇA DOIT LE RESTER : ce nombre ne change AUCUNE règle. Le nombre de coups portés, les
## jets, les dégâts et les états sont déjà réglés quand l'effet se pose — ne jamais s'en servir pour compter quoi
## que ce soit. C'est le pendant exact de `projectiles_par_cible` (juste en bas), que seul le plateau lit.
## ⚠️ Sans objet hors du combat classique : c'est le SEUL écran qui joue `effet_visuel`.
@export_range(1, 10) var nombre_d_impacts: int = 1

## ⭐⭐⭐ L'IMPACT EN COMBAT TACTIQUE (le plateau) : la même intention, posée sur une CASE au lieu d'un portrait.
##
## Le combat standard aligne des portraits dans un couloir, le combat tactique pose des sprites sur une grille : un
## même effet ne se pose ni au même endroit, ni à la même échelle. D'où un champ par écran, et non un seul qui
## devrait servir aux deux.
##
## ⚠️ ELLE EST LUE D'ABORD, `effet_visuel` prenant le relais SI ELLE EST VIDE (voir `_l_effet_d_un_pouvoir`) : un
## pouvoir qui ne déclare que la scène de l'autre écran se voit quand même, jamais l'inverse.
## ⚠️ `effet_visuel` GARDE SON NOM, et c'est délibéré : renommer un champ @export fait perdre la valeur écrite dans
## les `.tres` qui s'en servent. Deux noms pour deux écrans, jamais deux champs pour la même chose.
## ⭐⭐⭐ OÙ ELLE TOMBE : sur CHAQUE CRÉATURE TOUCHÉE si `impact_global` est faux (le défaut), une seule fois sur la
## zone s'il est vrai. Vide = rien ne se joue.
@export var anim_tactical: PackedScene = null

## ⭐⭐⭐ LE PROJECTILE DU COMBAT TACTIQUE : « flèche, rayon, boule » qui PART DU LANCEUR vers sa cible, l'impact
## (`anim_tactical`) tombant à l'arrivée.
##
## ⭐⭐⭐ LE TRAJET DURE EXACTEMENT LA DURÉE DU CLIP DE CE PROJECTILE, et c'est tout l'intérêt : une boule de feu
## (clip court) file et explose, tandis qu'un SOUFFLE (clip long, dont le visuel EST le projectile) prend tout son
## temps pour atteindre sa victime — c'est l'auteur qui l'a demandé ainsi, et ça évite d'écrire une vitesse.
##
## ⚠️⚠️ LAISSER CETTE CASE VIDE EST NORMAL ET SANS RISQUE : sans projectile, l'impact se joue sur place, comme
## avant ce champ. Aucun des `.tres` existants n'a à être touché.
## ⚠️⚠️ AUCUN PROJECTILE DANS LE COMBAT CLASSIQUE (décision de l'auteur, 16 déc. 2026) : cet écran ne joue que
## l'impact. Ce champ ne concerne que le plateau — et un projectile ne part JAMAIS sur soi-même, ni quand la zone
## ne prend personne : dans ces deux cas, seul l'impact se joue.
@export var effet_de_projectile: PackedScene = null

## ⭐⭐⭐ COMBIEN DE PROJECTILES PAR CIBLE VISE (16 déc. 2026, demande de l'auteur : « un ou plusieurs projectile par
## adversaire ciblé (ce serait bien d'avoir un nombre réglable ici) »). 1 par défaut : un seul projectile par
## créature touchée. 3 donne une salve de trois vers chacune.
##
## ⚠️⚠️ CE NOMBRE EST PUREMENT VISUEL : il ne change AUCUNE règle. Le nombre de COUPS portés, les jets, les dégâts
## et les états restent l'affaire du système (`multi_attack`, les effets) — ces projectiles ne sont que ce que
## l'œil voit. Ne jamais s'en servir pour compter quoi que ce soit.
@export_range(1, 10) var projectiles_par_cible: int = 1

## ⭐⭐⭐ L'IMPACT COUVRE-T-IL LA ZONE, OU TOMBE-T-IL SUR CHAQUE CIBLE ? (16 déc. 2026, demande de l'auteur :
## « avoir les deux solutions serait top … juste un bool en dessous, impact global, faux par défaut ».)
##
## FAUX (le défaut) : UN IMPACT PAR CRÉATURE TOUCHÉE, posé sur elle — un soin de groupe sur trois alliés se voit
## sur les trois, une boule de feu sur trois ennemis explose sur les trois.
## VRAI : UN SEUL IMPACT, au centre de la zone, GROSSI par sa taille (`CROISSANCE_DE_L_IMPACT_PAR_CASE`, à côté de
## `ECHELLE_DES_EFFETS` dans l'écran tactique) — la lecture « le sort couvre la zone ».
##
## ⚠️ Ne change rien aux règles ni à la liste des victimes : seulement OÙ l'impact se pose.
## ⚠️ Un impact de zone ne « rapetisse » jamais sous l'échelle normale du plateau (voir la constante).
@export var impact_global: bool = false


## ==============================================================================
## TEMPS RÉEL (préparation d'un mode temps réel, 12 déc. 2026)
## ==============================================================================
##
## ⚠️⚠️ RIEN NE LIT CES DEUX VALEURS AUJOURD'HUI : aucune capacité du projet ne les écrit, et le tour par tour
## se sert de `portee` (l'énuméré Distance) comme il l'a toujours fait. Elles donnent au même pouvoir ses
## unités CHIFFRÉES, pour un jeu à grille.

@export_group("Temps réel (préparation)")
## ⭐⭐⭐ UN FACTEUR SUR LA VITESSE DE LANCEMENT, pour l'initiative pendant le round (demande de l'auteur,
## 12 déc. 2026) : 2.0 = deux fois plus vite, 0.5 = deux fois plus lent (un sort lent part après les autres).
##
## ⚠️ « 0 » VEUT DIRE « JE NE DIS RIEN » (la convention du projet) : c'est la valeur de TOUT l'existant, et un
## appelant doit la lire comme « aucun effet », jamais comme un sort à vitesse nulle.
@export var speed_factor: float = 0.0
## ⭐⭐⭐ LA PORTÉE EN CASES : le pendant CHIFFRÉ de `portee` (à qui les bandes CLOSE / MOYENNE / LONGUE
## suffisent aujourd'hui). C'est la même unité que la vitesse d'une créature, et le même facteur la convertit
## en pixels pour un jeu à grille (voir GameConstants.pixels_de_cases).
##
## ⚠️ « 0 » veut dire « je ne dis rien » : la bande de `portee` reste alors la seule à parler.
@export var range_squares: int = 0
## ⭐⭐⭐ LA PORTÉE MINIMALE, EN CASES — une règle du mode STRATÉGIQUE (le pendant de `FicheItem.range_squares_min`,
## où le pourquoi est écrit en entier) : un pouvoir de tir qui ne se lance pas au contact.
## ⚠️ « 0 » = « je ne dis rien », et seul le mode stratégique la lit (`ReglesStrategiques.peut_frapper_a_distance`).
@export var range_squares_min: int = 0
## ⭐⭐⭐ CE POUVOIR OFFRE-T-IL UNE RIPOSTE ? (mode STRATÉGIQUE) : vrai veut dire qu'une attaque menée AVEC ce
## pouvoir ouvre une CONTRE-ATTAQUE à celui qui la reçoit — le pendant exact du champ d'objet, et l'auteur a
## demandé les deux (« tout item ou capacité qui a le bool `riposte_active` sur vrai »).
## ⚠️ FAUX PAR DÉFAUT : rien ne change tant qu'il n'est pas allumé, donnée par donnée (voir
## `FicheItem.riposte_active`, qui dit aussi en quoi la contre-attaque diffère de la riposte d'un effet).
@export var riposte_active: bool = false

## ⭐⭐⭐ LA FORME DE LA ZONE, ET SON CÔTÉ EN CASES (demande de l'auteur, 14 déc. 2026). `forme_de_zone` dit ce
## que le pouvoir couvre, et `taille_de_zone` son côté — voir GameConstants.FormeDeZone, où les quatre formes
## sont écrites noir sur blanc (single, blast, burst, wall : les formes de D&D 4e, comme il l'a demandé).
##
## ⚠️⚠️ « 0 » POUR LA TAILLE VEUT DIRE « je ne dis rien », la convention du projet : la forme retombe alors sur
## SINGLE, c'est-à-dire UNE créature — exactement ce que faisaient toutes les capacités avant que ce champ
## existe. Une capacité qui ne l'écrit pas ne change donc PAS de comportement.
##
## ⚠️ LA PORTÉE DE LANCEMENT EST `range_squares` (juste au-dessus), ET C'EST UN AUTRE NOMBRE : en 4e on écrit
## « area burst 2 within 10 » — dix de portée, deux de forme (donc un carré de 5 × 5). Et « 0 » de portée veut
## dire « la zone se pose SUR LE LANCEUR », ce que l'auteur a écrit lui-même : « pour la portée 0 = self ».
@export var forme_de_zone: GameConstants.FormeDeZone = GameConstants.FormeDeZone.SINGLE
## La TAILLE de la forme ci-dessus : 0 = « je ne dis rien » et la forme retombe sur SINGLE (une créature). ⚠️ La portée de lancement, elle, est `range_squares`.
@export var taille_de_zone: int = 0

## ⭐⭐⭐ QUI CE POUVOIR PEUT TOUCHER **SUR LE PLATEAU**, ET C'EST UN CHAMP À PART (15 déc. 2026, décision de
## l'auteur : « je préfère un champ dédié car certains pouvoirs touchant un groupe d'ennemis dans le mode actuel
## pourraient toucher tout le monde en mode plateau (boule de feu par exemple), je ne veux pas que les deux
## puissent se marcher dessus »).
##
## ⚠️⚠️ IL NE REMPLACE PAS `cible`, IL VIT À CÔTÉ (juste au-dessus) : `cible` dit ce que le classeur visait, dans
## l'écran où l'on choisit un GROUPE ; celui-ci dit ce que le plateau prend, CASE PAR CASE. La boule de feu en est
## l'exemple exact : un groupe de monstres d'un côté, tout le monde dans le cercle de l'autre.
## ⚠️⚠️⚠️ ET SON DÉFAUT EST « ENNEMI », COMME L'AUTEUR L'A DEMANDÉ. Conséquence à connaître : tant qu'une capacité
## ne l'écrit pas, elle ne prend QUE des ennemis sur le plateau — un soin devra donc dire ALLY, un sort de zone
## bienveillant ALL_ALLY. C'est le prix du défaut qu'il a choisi, et il le paie en une ligne de données.
@export var cible_plateau: GameConstants.Target = GameConstants.Target.ENEMY


## ⭐⭐ LE JET D'ATTAQUE DE CE SORT — la MÊME forme que celui d'une arme, et c'est voulu :
##
##     la base de la classe (sa table d'attaque, ou sa maîtrise) + le modificateur de la
##     caractéristique d'incantation + les bonus qui ne valent que pour les sorts
##
## ⭐ C'est `FicheEntite.get_attaque_magique` qui calcule, et elle prend la caractéristique de CETTE
## capacité quand elle en déclare une, sinon celle de la CLASSE du lanceur — le général. Un sort qui
## ne dit rien n'a donc rien à dire : un magicien lance à l'Intelligence, et c'est tout.
##
## ⚠️ Un bonus d'ARME n'entre pas ici (GameConstants.EffectTarget.ATTAQUE_SORT) : le « +1 » d'une
## épée n'aide pas un rayon ardent.
func get_attaque_de_sort(lanceur: FicheEntite) -> int:
	if lanceur == null:
		return 0
	return lanceur.get_attaque_magique(stat_attaque)


## Clé stable pour compter les usages (ENCOUNTER / DAILY) : l'id si renseigné, sinon le nom.
func get_identifiant() -> String:
	return id if not id.is_empty() else nom


## ⭐⭐ TOUTES LES CLASSES DONT CE SORT FAIT PARTIE : la forme SIMPLE (`classe`) et la LISTE (`classes`)
## réunies, sans doublon. ⚠️ `ALL` — le défaut — n'y entre pas : c'est « aucune classe en particulier »,
## et non « toutes les classes » (voir appartient_a_la_classe).
func get_classes() -> Array[GameConstants.Classes]:
	var liste: Array[GameConstants.Classes] = []
	if classe != GameConstants.Classes.ALL:
		liste.append(classe)
	for id_classe in classes:
		if id_classe != GameConstants.Classes.ALL and not liste.has(id_classe):
			liste.append(id_classe)
	return liste


## Ce sort appartient-il à CETTE classe — au sens STRICT : elle est écrite dans le champ `classe` du
## sort, ou dans sa liste `classes`.
##
## ⚠️ Un sort dont AUCUNE classe n'est écrite n'appartient à personne ici : « ALL » veut dire « proposé à
## tout le monde », pas « dans la liste de tout le monde » — sinon chaque sort sans étiquette tomberait
## dans la liste de toutes les classes, et une classe qui connaît sa liste connaîtrait le catalogue.
## C'est la CLASSE qui inscrit ses sorts chez elle (voir DefinitionClasse.sorts_disponibles).
func appartient_a_la_classe(id_classe: GameConstants.Classes) -> bool:
	return get_classes().has(id_classe)


## ⭐⭐⭐⭐⭐ Ce sort appartient-il à CETTE sous-classe (cette voie, ce domaine) — au sens STRICT, exactement comme
## `appartient_a_la_classe` : l'identifiant est écrit dans la liste `sous_classes` du sort (voir ce champ, où les 28
## libellés du compendium et leur écriture sont décrits).
##
## ⚠️⚠️ LA QUESTION EST CELLE DE LA VOIE, JAMAIS D'UNE CLASSE : un sort peut n'appartenir à AUCUNE classe par ce champ et
## être pourtant le sort d'un domaine — le compendium écrit « Cleric (Light) » sans nommer le clerc, et une classe qui
## nomme ses sorts ailleurs garde son mot à dire. Les deux listes (`classes` et `sous_classes`) sont INDÉPENDANTES.
##
## ⚠️ UN IDENTIFIANT VIDE NE RÉPOND JAMAIS OUI : une fiche sans voie (le cas de presque tout le monde) ne doit pas
## reprendre les sorts de toutes les voies du catalogue.
func appartient_a_la_sous_classe(id_sous_classe: String) -> bool:
	var identifiant := id_sous_classe.strip_edges()
	return not identifiant.is_empty() and sous_classes.has(identifiant)


## ⭐⭐⭐ TOUTES LES RACES DONT CE POUVOIR EST LE TRAIT : la forme SIMPLE (`race`) et la LISTE (`races`) réunies,
## sans doublon — le pendant EXACT de `get_classes()` pour l'espèce. ⚠️ `ALL` — le défaut — n'y entre pas :
## c'est « aucune race en particulier », et non « toutes les races » (voir `appartient_a_la_race`).
func get_races() -> Array[GameConstants.Races]:
	var liste: Array[GameConstants.Races] = []
	if race != GameConstants.Races.ALL:
		liste.append(race)
	for id_race in races:
		if id_race != GameConstants.Races.ALL and not liste.has(id_race):
			liste.append(id_race)
	return liste


## Ce pouvoir est-il le trait de CETTE race — au sens STRICT : elle est écrite dans le champ `race` du pouvoir,
## ou dans sa liste `races`.
##
## ⚠️ ET `ALL` NE VEUT PAS DIRE « TOUT LE MONDE », exactement comme pour les classes : un pouvoir sans race
## écrite n'appartient à aucune, sinon chaque trait sans étiquette deviendrait le trait de toutes les espèces.
## Une race désigne donc SES traits (`DefinitionRace.capacites` / `.talents`) — et
## `FicheEntite.appliquer_capacites_de_race` va en plus chercher ceux qui se DÉCLARENT d'elle, par ici.
func appartient_a_la_race(id_race: GameConstants.Races) -> bool:
	return get_races().has(id_race)


## ⭐⭐⭐⭐⭐ LES ÉTATS QUE CETTE CAPACITÉ LÈVE, NOMMÉS — la réunion des listes `statuts_leves` de tous ses effets
## (5 janv. 2027 : la fiche n'a plus de liste à elle, elle les réunit). C'est la seule porte qui réponde à « quels
## états cette capacité annonce-t-elle lever ? ».
##
## ⚠️ ELLE NE FILTRE RIEN : ni ce que la cible porte (c'est `get_statuts_a_lever`), ni les sentinelles — « * » et
## « all-status_alive » sont rendues TELLES QUELLES, comme les mots qu'elles sont. C'est la règle de l'effet qui
## les interprète (voir `EffetCapacite.etats_leves_par`, l'unique copie).
##
## ⚠️ ELLE NE DIT PAS LE « TOUT » DU CLASSEUR (le `SOIGNER_TOUT` du second effet, la SolDew) : celui-là n'est pas
## une liste, il vient du groupe d100, et c'est `get_statuts_a_lever` qui le rejoint aux autres.
func get_statuts_soignes() -> PackedStringArray:
	var liste := PackedStringArray()
	for effet in get_effets_pour(true):
		if effet == null:
			continue
		for identifiant in effet.statuts_leves:
			var propre := identifiant.strip_edges()
			if not propre.is_empty() and not liste.has(propre):
				liste.append(propre)
	return liste


## ⭐⭐⭐ LE SECOND EFFET DU CLASSEUR LÈVE-T-IL TOUT ? — la colonne 22 du classeur, gardée en enum dans
## `ParametresD100.type_effet_secondaire`, y répond par `SOIGNER_TOUT` (« Cure status »). Le VBA met
## alors le masque d'états de la cible À ZÉRO, tout d'un coup (`Cells(defpos, GetCol("Status")).Value2 = 0`).
##
## ⚠️ C'est LA MÊME CHOSE que le drapeau le plus large de la fiche (`soigne_tous_les_statuts`, la
## SolDew) et c'est pour ça que les deux se rejoignent ici : la fiche est lue par le COMBAT et par le
## CAMP, et aucun des deux n'a à connaître la forme de l'autre. L'auteur pose ce champ à la main,
## pouvoir par pouvoir, sans passer par un import.
func _le_second_effet_leve_tout() -> bool:
	return parametres_d100 != null \
		and parametres_d100.type_effet_secondaire == GameConstants.EffetDuClasseur.SOIGNER_TOUT


## ⭐⭐⭐⭐⭐ CE QUE LA CAPACITÉ LÈVE, sur les états qu'une cible PORTE (`FicheEntite.get_statuts_actifs`) — et
## c'est le SEUL endroit où le combat et le camp l'apprennent (défaut mesuré le 16 déc. 2026 : le camp levait les
## états, le combat non).
##
## ⚠️⚠️ LA RÈGLE N'EST PAS ICI, ELLE EST SUR L'EFFET (5 janv. 2027) : cette fonction réunit la liste, puis la
## confie à `EffetCapacite.etats_leves_par`, qui rend **les identifiants dans l'ORDRE où la cible les porte, et
## seulement ceux qu'elle porte vraiment** — un état nommé mais absent ne se dit pas, un état inconnu du catalogue
## ne lève rien, et « ne me lève jamais » passe avant tout. Une seule copie de cette règle, donc : celle de l'effet.
##
## ELLE RÉUNIT TROIS SOURCES, et rien d'autre :
##   • les `statuts_leves` de ses EFFETS — un effet `CURE_STATUT` nomme ce qu'il soigne ;
##   • le statut de son GROUPE d100 (`ParametresD100.statut_leve`, la colonne « Target » d'un pouvoir « Dispel ») ;
##   • le « tout » du CLASSEUR (`SOIGNER_TOUT` du second effet), qui devient la sentinelle « * ».
func get_statuts_a_lever(portes: PackedStringArray) -> PackedStringArray:
	var nommes := get_statuts_soignes()
	if parametres_d100 != null:
		var leve := Statuts.id_du_statut(parametres_d100.statut_leve)
		if not leve.is_empty() and not nommes.has(leve):
			nommes.append(leve)
	# ⭐⭐⭐⭐ LE PLUS LARGE GAGNE : « Cure status » du classeur lève tout — la SolDew relève même un mort — et il
	# s'écrit ici comme la sentinelle que la règle de l'effet connaît déjà, plutôt que comme un cas à part.
	if _le_second_effet_leve_tout():
		nommes.append(TOUS_LES_STATUTS)
	return EffetCapacite.etats_leves_par(nommes, portes)


## La capacité atteint-elle un groupe qui se tient à cette distance ? La ligne du CONTACT est à la
## portée de tout le monde ; viser plus loin demande une portée au moins égale. C'est la règle que le
## combat applique des deux côtés — le joueur qui vise un groupe ennemi, et le monstre qui choisit un
## pouvoir offensif depuis sa propre ligne.
func atteint(distance: GameConstants.Distance) -> bool:
	return int(distance) <= int(portee)


## La capacité se lance-t-elle AU CAMP (dans le donjon, hors des combats) ? C'est ce que demande la
## liste des sorts de camp de la fiche (voir FicheEntite.get_capacites_de_camp) : `sort_de_camp`
## l'autorise EN PLUS du combat, `rituel` ne l'autorise QU'ICI. Une capacité marquée des deux côtés ne
## se lance donc qu'au camp, ce qui est cohérent — le drapeau le plus strict gagne.
func est_utilisable_au_camp() -> bool:
	return sort_de_camp or rituel


## La capacité a-t-elle sa place dans les listes d'ACTION d'un combat — le menu de magie du joueur
## (Combat._remplir_liste_sorts), les pouvoirs d'un monstre et le choix de l'IA
## (FicheEntite.get_capacites_utilisables) ? Un rituel n'en est pas une : c'est ici, et nulle part
## ailleurs, que `rituel` se lit. La fiche, elle, continue de la MONTRER.
## ⭐⭐ CETTE CAPACITÉ EST-ELLE UNE APTITUDE ? ⚠️ La question se pose ICI, et une seule fois : la fiche, les deux
## écrans et le carrefour des patrons la lisent par cette porte (voir FicheEntite.get_capacites_a_proposer_en_combat
## et ActionsDeCombat.aptitudes_possibles). Comparer la chaîne à la main dans trois fichiers ferait trois vérités,
## et la première fiche mal orthographiée passerait entre les mailles sans que rien ne le dise.
func est_une_aptitude() -> bool:
	return categorie == CATEGORIE_APTITUDE


func est_utilisable_en_combat() -> bool:
	return not rituel


## Les effets à appliquer selon l'ISSUE du jet de touche : toujours ceux de base, plus ceux de
## touche ou ceux de raté. C'est le point de lecture UNIQUE — les règles décident si le coup a
## porté, la capacité déclare ce qui s'ensuit, et l'appelant ne fait que lire le résultat.
func get_effets_pour(a_touche: bool) -> Array[EffetCapacite]:
	var liste: Array[EffetCapacite] = []
	liste.append_array(effets)
	liste.append_array(effets_hit if a_touche else effets_miss)
	return liste


## ⭐⭐⭐ CETTE CAPACITÉ ACCEPTE-T-ELLE CE TYPE D'ENTITÉ ? `ALL` des deux côtés laisse passer ; sinon il faut le
## même type. C'est la porte unique du ciblage de capacité.
func accepte_le_type(type_entite: GameConstants.TypeEntite) -> bool:
	return GameConstants.type_entite_correspond(targettype, type_entite)

## Le pendant sur une entité déjà montée : `accepte_le_type` lit son `type_entite`.
func accepte_l_entite(entite: FicheEntite) -> bool:
	return entite != null and accepte_le_type(entite.type_entite)


## ⭐⭐⭐ LE TYPE DE DÉGÂTS QUE CETTE CAPACITÉ INFLIGE, TEL QUE SA FICHE LE DÉCLARE — LU, JAMAIS TIRÉ.
##
## ⚠️⚠️ POURQUOI ELLE EXISTE, ET CE QU'ELLE NE FAIT SURTOUT PAS : `ReglesD100.element_effectif` répond la même
## chose pour un pouvoir du classeur, mais il passe par `attaquer_avec_arme()` quand le pouvoir porte l'élément
## de l'arme — et CETTE fonction-là lance les dés de dégâts. Une décision qui n'est pas un coup (l'IA qui
## cherche où poser sa zone, une infobulle) ne doit pas décaler la suite des tirages : ici on LIT la fiche de
## l'arme tenue (`FicheItem.effet_type`), on ne la fait pas frapper. C'est le même piège que la portée de
## l'attaque, lue sur l'arme tenue et jamais par `attaquer_avec_arme()`.
##
## D'OÙ VIENT L'ÉLÉMENT, et les deux systèmes ne le rangent pas au même endroit :
##   • d100 : dans les COLONNES du pouvoir (`ParametresD100.element`) — ou l'élément de l'ARME TENUE quand le
##     mot-clé « Weapon » le demande (`element_de_l_arme`) ;
##   • d20 : sur l'EFFET qui frappe (`EffetCapacite.type_degats`), qui est ce qui décide de la résistance.
##
## ⚠️ `TypeDegats.AUCUN` QUAND RIEN NE FRAPPE : un renfort, une malédiction ou un soin ne résiste à rien, et
## personne n'y résiste — c'est la réponse honnête, et elle vaut mieux qu'un élément inventé.
func get_element_declare(porteur: FicheEntite = null) -> GameConstants.TypeDegats:
	var params := parametres_d100
	if params != null:
		if not params.element_de_l_arme:
			return params.element
		# « Weapon » : l'élément vient de ce qui frappe RÉELLEMENT — l'arme tenue, ou l'attaque NATURELLE de la
		# créature quand elle n'en tient aucune. C'est exactement la lecture d'`attaquer_avec_arme()`, sans son
		# jet de dés. Sans porteur, la colonne du pouvoir reste la seule réponse honnête.
		if porteur != null:
			var arme := porteur.get_arme_equipee()
			return arme.effet_type if arme != null else porteur.type_effet
		return params.element
	for effet in get_effets_pour(true):
		if effet != null and effet.type == GameConstants.Effect.DAMAGE:
			return effet.type_degats
	return GameConstants.TypeDegats.AUCUN


## ⭐⭐⭐⭐⭐ L'ÉTAT QUE CETTE CAPACITÉ POSE, QUEL QUE SOIT LE SYSTÈME — sa SEULE question, et une seule
## réponse pour tous ses appelants : le CLASSEUR répond par son groupe (`ParametresD100.statut_principal`),
## le d20 par le premier effet qui en porte un (`EffetCapacite.statuts_infliges`).
##
## ⚠️⚠️ ELLE EXISTE POUR QU'AUCUN APPELANT N'AIT À CHOISIR ENTRE LES DEUX SYSTÈMES : `ActionsDeCombat` s'en
## sert pour déposer l'état d'un pouvoir du classeur (voir son « pas de double pose »), et les deux journaux
## pour dire « X résiste ». Deux copies de cette règle auraient fini par diverger — c'est exactement ce qui
## est arrivé le 5 janv. 2027, quand les 22 pouvoirs du classeur ont quitté le champ de leur fiche pour leur
## groupe et que l'un des deux journaux a continué de lire le champ devenu vide.
##
## ⚠️ ELLE NE REND QUE LE PREMIER ÉTAT, parce qu'elle répond à « y a-t-il un état ? » : la POSE et les
## SIGLES, eux, passent par les effets, un état à la fois (voir `ApplicationEffets` et l'écran de combat).
func get_etat_pose() -> String:
	if parametres_d100 != null:
		var principal := Statuts.id_de_l_effet_du_classeur(parametres_d100.statut_principal)
		if not principal.is_empty():
			return principal
	for effet in get_effets_pour(true):
		if effet == null:
			continue
		for identifiant in effet.les_etats_infliges():
			return identifiant
	return ""


## L'EFFET QUI JUGE L'ÉTAT : celui qui porte la sauvegarde décidant du sort de l'état posé.
## C'est lui que le combat transmet à la fiche au moment où l'état tombe, pour que l'entrée d'état
## garde la DIFFICULTÉ ÉCRITE du compendium (« DC 14 »), la caractéristique, la DURÉE annoncée
## (« for 1 minute ») et l'intention de rejouer le jet à chaque tour.
##
## ⚠️ La sauvegarde se cherche dans les DEUX listes, et l'ordre compte : un pouvoir à sauvegarde la
## porte dans `effets` (il n'y a aucun coup à porter), une attaque à rider dans `effets_hit` (le
## coup doit porter d'abord — c'est le coup qui décide si le venin a une raison d'exister).
##
## Rend null quand la capacité n'annonce aucune sauvegarde : l'état tombe alors tel quel, avec la
## durée de son catalogue, comme les états du classeur.
func get_effet_de_l_etat() -> EffetCapacite:
	for effet in effets:
		if effet != null and effet.sauvegarde != GameConstants.TypeSauvegarde.AUCUNE:
			return effet
	for effet in effets_hit:
		if effet != null and effet.sauvegarde != GameConstants.TypeSauvegarde.AUCUNE:
			return effet
	return null


## L'EFFET QUI DÉCRIT LA VIE DE L'ÉTAT que la capacité inflige : sa formule (la QUANTITÉ, lue par
## `DiceUtils.get_value` à chaque tour), son ÉLÉMENT et sa DURÉE. C'est le pendant exact de ce qu'une
## ARME annonce de son état (voir Combat.effet_de_l_etat_de_l_arme) : une capacité peut donc dire la
## force de ce qu'elle pose — « Régénération 1d6 », « Brûlure 2d4 » — au lieu de subir celle du
## catalogue. Sans elle, l'état suit son catalogue : c'est le cas courant, et il n'y a rien à décrire.
##
## ⭐ L'ORDRE DE PRÉFÉRENCE EST LA RÈGLE : l'effet qui porte la SAUVEGARDE passe d'abord (c'est lui qui
## juge l'état, voir get_effet_de_l_etat, et il porte souvent déjà la formule), et à défaut le premier
## effet qui se DÉCLENCHE CHAQUE TOUR — celui dont la formule EST la force de l'état, un poison qu'on
## distille ou une régénération qu'on entretient.
func get_source_de_l_etat() -> EffetCapacite:
	var juge := get_effet_de_l_etat()
	if juge != null:
		return juge
	for effet in effets:
		if effet != null and effet.declencher_chaque_tour:
			return effet
	for effet in effets_hit:
		if effet != null and effet.declencher_chaque_tour:
			return effet
	# ⭐⭐⭐ À DÉFAUT, LE POUVOIR DU CLASSEUR DIT LA SIENNE (21 déc. 2026) : sa capacité d100 porte une durée —
	# le type, la valeur, l'option temporaire — et elle gouverne ce qu'il pose, l'état compris. Sans cette
	# source, l'état d'un pouvoir d100 gardait celle de son catalogue et la durée du pouvoir ne servait à rien.
	# ⚠️ UNE VALEUR ABSENTE NE DIT RIEN : sans valeur écrite (0), l'état reste à son catalogue — c'est ce qui
	# garde les pouvoirs déjà importés inchangés, le défaut du champ étant PERMANENT.
	# ⚠️ SAUF L'OPTION `temporaire`, qui n'a pas besoin de valeur pour parler : elle est lue par la fin de
	# rencontre (voir FicheEntite.retirer_etats_temporaires), et un pouvoir qui la coche veut exactement cela.
	if parametres_d100 != null and (parametres_d100.duree_valeur > 0 or parametres_d100.temporaire):
		var venant_du_pouvoir := EffetCapacite.new()
		venant_du_pouvoir.duree_type = parametres_d100.duree_type
		venant_du_pouvoir.duree_tours = parametres_d100.duree_valeur
		venant_du_pouvoir.temporaire = parametres_d100.temporaire
		return venant_du_pouvoir
	return null


## ⭐⭐⭐⭐⭐ LE NIVEAU QUE L'ÉTAT D'UNE CAPACITÉ REÇOIT (5 janv. 2027) : celui de l'EFFET QUI PORTE CET ÉTAT —
## le premier, dans `effets` puis `effets_hit`, qui le nomme dans ses `statuts_infliges` ET qui annonce un
## niveau. ⚠️ À défaut, c'est le juge de la sauvegarde (ou la source de l'état) qui dit le sien, comme le
## module le fait (`ApplicationEffets` : « if effet.niveau_effet > 0 ») : un état du classeur ne nomme pas
## toujours l'effet qui le pose. Et 0 quand personne n'annonce rien — exactement ce que le champ de la fiche
## valait dans TOUT le catalogue (mesuré le 5 janv. 2027 : ZÉRO fiche s'en servait).
func get_niveau_de_l_etat() -> int:
	var pose := get_etat_pose()
	if not pose.is_empty():
		for paquet in [effets, effets_hit]:
			for element in paquet:
				var effet: EffetCapacite = element
				if effet != null and effet.niveau_effet > 0 and effet.statuts_infliges.has(pose):
					return effet.niveau_effet
	var source := get_source_de_l_etat()
	return source.niveau_effet if source != null else 0
