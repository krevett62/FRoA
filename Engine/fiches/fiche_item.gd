@tool
class_name FicheItem
extends Resource


## Les menus que cette fiche propose à l'éditeur, calculés depuis leur catalogue.
##
## La fiche est `@tool` pour cela : l'inspecteur ne construit pas d'instance d'un script qui ne l'est
## pas, donc il n'appellerait jamais cette fonction et ces champs n'auraient aucun menu.
##
## Catalogues : les TYPES d'un bonus de sauvegarde ou de CA contre les effets (mots du moteur et états
## écrits réunis par `Statuts.get_vocabulaire_du_bonus_de_sauvegarde`), les TYPES D'ENTITÉ des quatre
## bonus « contre type » (`GameConstants.NOMS_TYPES_ENTITES`), les FAMILLES D'ARMES du d20
## (`CATEGORIES_D20`) et la CATÉGORIE DU TRIANGLE SRPG (`CATEGORIES_SRPG`). Voir `MenusDeLInspecteur`.
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		# Le bonus conditionnel est un dictionnaire : son menu est celui de ses clés. C'est
		# `MenusDeLInspecteur` qui écrit le `hint_string` d'un dictionnaire (« 4/2:mots;2: »), et la clé
		# `tout` en fait partie comme les autres mots.
		"bonus_sauvegarde_contre", "bonus_classe_armure_contre":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_vocabulaire_du_bonus_de_sauvegarde())
		# Les quatre bonus « contre type d'entité » : leurs clés sont les valeurs de
		# `GameConstants.TypeEntite`, proposées par leur NOM français avec leur rang (`NOMS_TYPES_ENTITES`).
		"bonus_sauvegarde_contre_type", "bonus_classe_armure_contre_type", \
				"bonus_attaque_contre_type", "bonus_degats_contre_type":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.NOMS_TYPES_ENTITES.values())
		"d20_categories":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CATEGORIES_D20)
		"srpg_categorie":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CATEGORIES_SRPG)
		# Ces deux champs d'état parlent le vocabulaire des états, pas celui des types : des identifiants
		# de `Statuts` (« poison », « sleep »), jamais un type de dégâts.
		"statut_inflige":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		"statut_porte":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		# Les types de dégâts d'un objet, nommés : les clés d'une résistance s'écrivent en CHIFFRES dans les
		# fiches (« 3 » est Feu, « 5 » est Acide) et un chiffre faux donne un bonus au mauvais élément, en
		# silence. Le menu lit `GameConstants.get_noms_des_types_de_degats()`, donc l'énuméré lui-même.
		"bonus_resistances", "bonus_reductions":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_noms_des_types_de_degats())

# --- INFORMATIONS GÉNÉRALES ---
@export_group("Identité")
## L'identifiant de l'objet (le slug) — c'est LUI qui compte ailleurs, pas le nom du fichier.
@export var id: String = ""
## Le suffixe que le dossier du modèle impose à sa clé de traduction (`_ps4` pour le classeur d100, vide pour
## le d20) : posé sur la copie par `creer_copie()`, il fait que l'exemplaire possédé — qui n'a plus de chemin
## de fichier — porte la même clé que son modèle. Ne se remplit pas à la main (voir Traduction.suffixe_du_chemin).
@export var suffixe_de_cle: String = ""
## L'icône de l'objet : listes, sac, fiche.
@export var icon: Texture2D
## Le nom de l'objet tel que le joueur le lit une fois l'objet reconnu — sinon, c'est `nom_non_identifie`.
@export var nom: String = Traduction.texte("OBJET_VALIDATE_PROPERTY_TEXT_NOUVEL_OBJET")
## Le nom qu'on lit AVANT d'avoir reconnu l'objet (voir `dd_identification` et `est_identifie`).
@export var nom_non_identifie: String = Traduction.texte("OBJET_VALIDATE_PROPERTY_TEXT_OBJET_INCONNU")
## L'état de CET exemplaire : faux tant qu'on ne l'a pas reconnu (le parchemin qu'on a déchiffré, la potion qu'on a goûtée). Le DD, lui, est une propriété du MODÈLE : deux épées identiques le portent, mais l'une peut être reconnue et l'autre pas.
@export var est_identifie: bool = true
## Le DD pour reconnaître l'objet : le seuil qu'un jet de compétence — Connaissance — doit atteindre
## pour que le personnage sache ce que l'objet est vraiment. 0 veut dire « je ne dis rien », comme
## partout dans ce projet : un objet sans DD est identifié d'emblée et le jet est inutile.
##
## Ce fichier ne lance aucun dé : le jet appartient à la règle, pas à la donnée (voir
## DescriptionAdversaire pour ce que la connaissance découvre, et nom_non_identifie pour ce qu'on lit
## en attendant).
@export var dd_identification: int = 0


## Y a-t-il quelque chose à RECONNAÎTRE ? Faux quand l'objet ne demande rien (DD 0) et faux quand il est
## déjà reconnu : dans les deux cas, aucun jet n'est à faire. Seul endroit qui décide qu'un jet a lieu.
func doit_etre_identifie() -> bool:
	return dd_identification > 0 and not est_identifie
## Ce que le joueur lit de l'objet une fois reconnu — sinon, c'est `description_non_identifiee`.
@export_multiline var description: String = ""
## Ce qu'on lit de l'objet quand on ne l'a pas encore reconnu : la description d'attente, pendant de
## `nom_non_identifie`. Vide, on retombe sur la description complète (voir get_description_affichee).
@export_multiline var description_non_identifiee: String = ""
## Le TYPE d'objet (`GameConstants.TypeItem` : arme, armure, potion…).
@export var type: GameConstants.TypeItem = GameConstants.TypeItem.ARME
## Le prix de base de l'objet, en pièces d'or.
@export var valeur_or: int = 10
## La catégorie de cet objet (voir `GameConstants.Rarete`) : ce que l'objet EST, indépendamment de qui le
## porte.
##
## Elle se lit aux deux endroits où l'objet agit en son nom : le COUP D'ARME (voir
## `FicheEntite.categorie_de_l_attaque`) et ses RÉSISTANCES FIXES (`bonus_resistances`, voir
## `FicheEntite.get_resistance_totale`). Un pouvoir OCTROYÉ par l'objet ne la lit pas : ce pouvoir a sa
## propre capacité (`FicheCapacite.rarete`).
## « AUCUN » (le défaut) veut dire « cette donnée ne se prononce pas » : la rareté n'est pas obligatoire,
## et un objet qui se tait ne perce rien et n'est percé par rien.
@export var rarete: GameConstants.Rarete = GameConstants.Rarete.AUCUN
## La matière de cet objet (voir `GameConstants.Matiere`) : le SECOND axe, à côté de `rarete`, jamais
## mélangé avec elle. Une épée ARGENTÉE blesse les lycanthropes et la plupart des diables, une arme en
## ADAMANTINE les golems, même ordinaire.
## Sur une arme, c'est la matière DU COUP (voir `FicheEntite.get_matiere_de_l_attaque_de_base`). Une
## résistance fixe (`bonus_resistances`) se perce par la RARETÉ de l'objet, car c'est l'ATTAQUANT qui
## apporte la sienne (voir `FicheEntite.get_resistance_totale`).
## « AUCUNE » (le défaut) veut dire « cet objet ne se prononce pas » : il ne perce alors aucune
## protection qui nomme une matière.
@export var matiere: GameConstants.Matiere = GameConstants.Matiere.AUCUNE
## L'objet peut-il SORTIR de l'inventaire ? C'est CE champ seul qui décide de la sortie : jeté à la main
## (`peut_etre_jete`), lâché par un monstre ou un trésor (voir `Butin`), perdu en voyage. Faux = l'objet ne
## quitte jamais le sac (un objet de quête). La VENTE, elle, ne regarde que `sellable`.
@export var droppable: bool = true
## Peut-on le VENDRE ? C'est CE champ seul qui décide de la vente (voir `Marche.peut_vendre`). Faux = invendable ;
## l'objet reste jetable tant que `droppable` est vrai — c'est le cas de la dotation d'une classe, que
## `creation_personnage` marque `sellable = false` sans toucher à `droppable`.
@export var sellable: bool = true
## Le poids unitaire, pour l'encombrement.
@export var poids: float = 1.0


## L'objet se jette-t-il ? C'est `droppable` qui le dit : un objet de QUÊTE ne peut sortir de l'inventaire
## par aucun chemin (ni jeté, ni lâché, ni vendu en pratique — ses données portent aussi `sellable = false`).
##
## Ne pas confondre avec la DOTATION D'UNE CLASSE (voir DefinitionClasse.equipement_de_depart) : elle
## est donnée `sellable = false` mais RESTE jetable, car la vente et la sortie du sac sont deux champs
## distincts (`sellable` pour `Marche.peut_vendre`, `droppable` ici).
func peut_etre_jete() -> bool:
	return droppable


## Pourquoi cet objet ne se jette pas — la phrase que lit le joueur (vide s'il se jette).
func raison_de_ne_pas_etre_jete() -> String:
	if peut_etre_jete():
		return ""
	return Traduction.texte("OBJET_RAISON_DE_NE_PAS_ETRE_JETE_TEXT") % get_nom_affiche()


## Combien d'exemplaires tiennent dans une pile de cet objet : `max_pile` (au moins 1) quand il est
## `empilable`, 1 sinon — un objet non empilable ne forme jamais de pile, chaque exemplaire a sa case.
func get_taille_de_pile_max() -> int:
	if not empilable:
		return 1
	return maxi(1, max_pile)

# --- INVENTAIRE & ÉQUIPEMENT ---
@export_group("Inventaire et Équipement")
## Peut-on en porter plusieurs dans une même case du sac ? Ce drapeau dit si des exemplaires de MÊME
## identifiant forment une PILE : `FicheEntite.get_exemplaires_de` les compte ensemble (une ligne « ×N »),
## `FicheEntite._cle_d_un_objet` les reconnaît comme le même objet. Faux (le défaut) = chaque exemplaire est
## unique, même à identifiant égal — deux épées identiques ne font pas une pile.
@export var empilable: bool = false
## Combien d'exemplaires tiennent dans UNE pile, quand `empilable` est coché (voir `get_taille_de_pile_max`).
## Le plafond se respecte à la RÉCEPTION d'un objet (`FicheEntite.peut_recevoir_item`, lu par
## `recevoir_item` et `Charge.peut_recevoir`) : au-delà, l'objet ne rentre pas dans ce sac.
@export var max_pile: int = 1
## L'emplacement où l'objet s'équipe (`GameConstants.SlotType` : main droite, torse, anneau…). AUCUN = un objet qu'on ne porte pas, comme une potion.
@export var emplacement: GameConstants.SlotType = GameConstants.SlotType.AUCUN
## Objet MAUDIT : on ne peut plus s'en défaire sans un sort qui lève la malédiction.
@export var est_maudit: bool = false

# --- RESTRICTIONS (Style Old School) ---
@export_group("Restrictions")
## Les prérequis pour pouvoir l'utiliser, dans l'ordre : Force, Dextérité, Constitution, Intelligence, Sagesse, Chance, puis le NIVEAU. 0 = aucune exigence.
@export var stats_requirements: Array[int] = [0,0,0,0,0,0,0]
## Laisser vide ou mettre [ALL] si toutes les classes peuvent l'utiliser.
##
## Cette liste est FIXE : elle décrit la CLASSE, pas le NIVEAU (« un guerrier peut porter une hache » est vrai
## au niveau 1 comme au niveau 20). Une restriction qui dépend de la progression ne peut donc pas vivre
## sur l'objet — le porteur seul connaît son niveau. Si une classe débloque des armes en progressant,
## c'est `DefinitionClasse` qui les portera par niveau, et les deux se liront ENSEMBLE.
@export var classes_autorisees: Array[GameConstants.Classes] = [GameConstants.Classes.ALL]
## Laisser vide ou mettre [ALL] si tous les alignements sont autorisés
@export var alignements_autorises: Array[GameConstants.Alignements] = [GameConstants.Alignements.ALL]
## Optionnel : restriction par race (ex: Hache réservée aux Nains)
@export var races_autorisees: Array[GameConstants.Races] = [GameConstants.Races.ALL]
## Le GROUPE DE CLASSES QUI PEUT PORTER L'OBJET : une restriction rapide, sans avoir à taper chaque
## classe individuellement. ALL (le défaut) laisse passer tout le monde.
## Il S'AJOUTE aux restrictions ci-dessus (classes, races, alignements, prérequis) : elles doivent toutes
## passer. Les listes de classes de chaque groupe sont un réglage : GameConstants.GROUPES_DE_CLASSES — les
## six groupes croisés (MARTIAL_ARCANE, EXPERT_DIVINE…) s'en déduisent, on ne les règle pas à part.
@export var restriction_groupe: GameConstants.GroupeRestriction = GameConstants.GroupeRestriction.ALL

# --- COMBAT & EFFETS (Dés style D&D : ex 1d8 + 2) ---
@export_group("Combat et Effets")
## Le TYPE de dégâts de l'objet (`GameConstants.TypeDegats` : tranchant, feu…).
@export var effet_type: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT
## Les DÉGÂTS de l'objet, en dés (« 1d8+2 »), lus par DiceUtils.
@export var effet_value: String = "1d6"
## La caractéristique dont le modificateur s'ajoute aux dégâts (Force par défaut).
@export var effet_ability: GameConstants.Abilities = GameConstants.Abilities.STRENGTH
## La DURÉE de l'effet que l'objet applique (`GameConstants.EffectDuration` : instantané, par tour…).
@export var duration_type: GameConstants.EffectDuration = GameConstants.EffectDuration.INSTANT
## Combien de temps dure cet effet (« 1 » par défaut), en unités de `duration_type`.
@export var duration_value: String = "1"
## La PORTÉE de l'objet, en cases : 1 = mêlée, plus de 1 = arme de jet ou à distance.
@export var portee: int = 1
## État infligé à la cible par une attaque RÉUSSIE avec cet objet (identifiant du catalogue
## Statuts) : épée empoisonnée, morsure venimeuse d'une araignée, coup qui fait saigner.
## Vide = aucun état. Même vocabulaire que FicheEntite.statut_inflige et EffetCapacite.statuts_infliges.
@export var statut_inflige: String = ""
## Le NIVEAU D'EFFET DE CET ÉTAT (voir EffetCapacite.formule_effective) : une épée empoisonnée peut
## infliger un venin PLUS FORT qu'une autre, sans qu'on écrive deux états au catalogue. 0 = aucun niveau.
@export var niveau_effet: int = 0
## L'ÉTAT QUE L'OBJET DONNE À QUI LE PORTE, tant qu'il est porté : l'anneau de régénération,
## l'amulette de protection. Identifiant du catalogue Statuts, "" = aucun.
##
## C'est le pendant PASSIF de `statut_inflige` : celui-là vise la CIBLE d'un coup, celui-ci le PORTEUR,
## posé à l'équipement et retiré au déséquipement (voir FicheEntite._definir_slot). L'état est PERMANENT
## tant que l'objet est porté : aucune durée à écrire.
@export var statut_porte: String = ""
## La FORCE de cet état — une formule (« 1d6 »), lue par `DiceUtils.get_value`. Vide = la valeur du
## catalogue de l'état. Même vocabulaire que `effet_value` : une régénération de 2 par tour et une de
## 1d6 ne sont qu'une formule différente.
@export var statut_porte_valeur: String = ""
## Propriétés spéciales de l'arme (versatile, finesse...). Vide pour une arme normale.
## Rien à coder ici : les règles sont dans FicheEntite, ce tableau ne fait que déclarer.
@export var proprietes: Array[GameConstants.ProprieteArme] = []
## L'ARME FRAPPE TOUT UN GROUPE (bit `W_MULTITARGET` du classeur, colonne « BitField ») : le boomerang
## et les sept « slashers », les trois « pulse » à deux mains. Une attaque avec elle tombe sur TOUS les
## adversaires encore debout du groupe visé, au lieu du seul premier (voir combat.gd, « Multi attack »
## dans le classeur).
##
## Faux pour les armes ordinaires et pour les armes à deux mains : être à deux mains ne dit rien de ce
## qu'on touche. Une attaque de base qui doit tomber sur un groupe se déclare par la `cible` de sa
## CAPACITÉ.
@export var attaque_le_groupe: bool = false

# --- CATÉGORIE D'ARME (d20) ---
@export_group("Catégorie d'arme (d20)")
## La FAMILLE DE CETTE ARME POUR LE d20 : c'est elle qu'une CLASSE cite dans la liste des armes qu'elle
## MAÎTRISE, et c'est de cette comparaison que viennent les trois règles de maîtrise du d20 (5e : le
## terme d'édition ne s'ajoute qu'aux armes connues ; 4e : l'arme donne son bonus de maîtrise à qui la
## connaît ; 3e : une arme inconnue se manie à −4).
##
## C'est une CHAÎNE, et non un `enum`, exactement comme `srpg_categorie` : un `.tres` garde la VALEUR de
## l'énuméré, donc une famille insérée au MILIEU re-pointerait en silence les armes déjà réglées ; une
## chaîne s'élargit dans n'importe quel ordre. La liste vit dans `GameConstants.CATEGORIES_D20` et la
## fiche la demande dans son `_validate_property` (voir `MenusDeLInspecteur`), ce qui en fait un menu
## déroulant — la valeur enregistrée reste la chaîne. Sans rapport avec `srpg_categorie` ci-dessous
## (triangle des armes et ANIMATION jouée). Liste VIDE (le défaut) = arme hors de toute famille, donc
## jamais pénalisée (voir `FicheEntite.maitrise_les_familles_d_une_arme`).
##
## PLUSIEURS FAMILLES POUR UNE MÊME ARME, et le test est un « OU » : une arme « épée » + « martiale » est
## maniée par qui connaît l'UNE OU L'AUTRE, chacune continuant de porter sa famille précise. Un
## GROUPEMENT (« martiale », « simple », « de guerre »…) s'écrit ici comme n'importe quelle famille : on
## élargit `GameConstants.CATEGORIES_D20` et les autres champs qui la proposent suivent.
## `FicheEntite.get_ajustement_de_maitrise_de_l_arme` compare ces familles à `DefinitionClasse.armes_maitrisees`,
## et un BONUS d'effet (`ATTAQUE_CATEGORIE_ARME`, `DEGATS_CATEGORIE_ARME`) se pose dès qu'UNE famille de
## l'arme est dans la sienne (voir `FicheEntite.get_bonus_par_categorie_d_arme`).
@export var d20_categories: Array[String] = []
## Le BONUS DE MAÎTRISE DE CETTE ARME EN 4e ÉDITION : en 4e c'est l'ARME qui porte le bonus, pas la
## classe (+2 pour une arme simple, +3 pour une arme de guerre). Un personnage dont la CLASSE connaît la
## famille de cette arme ajoute ce nombre à son jet d'attaque
## (`FicheEntite.get_ajustement_de_maitrise_de_l_arme`) ; celui qui ne la connaît pas n'en profite pas.
##
## Zéro par défaut. Il ne vaut qu'en 4e : aux mains d'un personnage de 3e ou de 5e, il ne le touche pas
## — c'est le bonus de MAÎTRISE de la 4e, pas un bonus d'arme universel.
@export var bonus_maitrise_4e: int = 0

# --- TRIANGLE DES ARMES (SRPG) ---
@export_group("Triangle des armes (SRPG)")
## La CATÉGORIE DE CETTE ARME pour le triangle des armes du SRPG.
##
## C'est une CHAÎNE, et non un `enum`, pour la même raison que `d20_categories` : un `.tres` garde la
## VALEUR de l'énuméré, donc une catégorie insérée au MILIEU re-pointerait en silence les objets déjà
## réglés. La liste vit dans `GameConstants.CATEGORIES_SRPG`, proposée en menu par `_validate_property`
## (voir `MenusDeLInspecteur`) ; la valeur enregistrée reste la chaîne.
##
## Elle choisit aussi l'ANIMATION : une classe qui sait manier plusieurs armes porte plusieurs planches,
## et cette valeur dit laquelle jouer (voir `FicheEntite.serie_pour_l_arme`, et sa table
## `animations_par_categorie`). Vide (le défaut) = objet hors du triangle : ni avantage, ni faiblesse,
## aucune influence sur l'animation.
@export var srpg_categorie: String = ""
## Les EFFETS CONDITIONNELS DE CETTE ARME : ce qu'elle gagne ou perd selon CE QU'ELLE AFFRONTE — une
## catégorie du triangle, une race, une classe. Voir `EffetConditionnel`, qui porte la donnée et son
## explication : la condition ET l'effet vivent sur la fiche, rien n'est en dur.
## Une arme sans entrée n'entre ni dans le triangle ni ailleurs : rien ne change pour elle.
@export var effets_conditionnels: Array[EffetConditionnel] = []


## Cette arme est-elle favorisée contre cette catégorie ? La réponse se lit dans les entrées
## conditionnelles de l'arme.
func est_efficace_contre(categorie: String) -> bool:
	return l_avantage_contre(EffetConditionnel.Avantage.FORT, categorie)


## … et défavorisée contre celle-ci ? Le pendant exact, lu par la même règle.
func est_faible_contre(categorie: String) -> bool:
	return l_avantage_contre(EffetConditionnel.Avantage.FAIBLE, categorie)


## Cette arme parle-t-elle de cette catégorie, de ce côté-là ? Interroge les entrées
## (`EffetConditionnel.parle_de_cette_categorie`) — donc les mêmes mots, comparés pareil.
func l_avantage_contre(avantage_voulu: EffetConditionnel.Avantage, categorie: String) -> bool:
	for entree in effets_conditionnels:
		if entree != null and entree.parle_de_cette_categorie(avantage_voulu, categorie):
			return true
	return false


## La comparaison d'un mot à une liste. Une catégorie VIDE ne se compare à rien : elle rend faux.
func _la_categorie_est_dans(liste: Array[String], categorie: String) -> bool:
	var cherche := categorie.strip_edges()
	if cherche.is_empty():
		return false
	for entree in liste:
		if entree.strip_edges().nocasecmp_to(cherche) == 0:
			return true
	return false

# --- MODIFICATEURS DE STATISTIQUES ---
@export_group("Bonus passifs (Une fois équipé)")
## Le bonus de CLASSE D'ARMURE apporté par la pièce (positif ou négatif selon le système — au d100, c'est aussi la Défense de l'objet).
@export var bonus_classe_armure: int = 0
## La PÉNALITÉ D'ARMURE : le MALUS que l'objet inflige à qui le PORTE, retranché aux tests de compétence
## utilisant la dextérité (acrobaties, discrétion, crochetage/désamorçage). 0 (le défaut) ne change rien.
## Elle est soustraite en UN SEUL endroit (FicheEntite.get_bonus_competence), par lequel passent les tests
## de compétence des deux systèmes, la fouille, les serrures et les pièges.
@export var penalite_armure: int = 0
## La DEXTÉRITÉ MAXIMALE (d20 seulement) : ce que cette pièce laisse passer du bonus de Dextérité dans
## la CA. -1 = aucune limite (le défaut), 0 = la Dextérité ne compte plus du tout pour la défense. La
## valeur est le MODIFICATEUR autorisé, pas la caractéristique : « Dextérité max +2 ».
##
## Elle ne touche jamais la caractéristique : un personnage en armure lourde garde sa Dextérité pour ses
## jets de sauvegarde, ses compétences et son initiative ; c'est sa CA qui n'en profite plus, et c'est la
## pièce la PLUS restrictive qui l'emporte (voir FicheEntite.get_plafond_de_dexterite).
@export var max_dexterity_bonus: int = -1
## Le BONUS D'ATTAQUE DE L'OBJET — deux systèmes, deux métiers :
##   • d20 : le bonus « TO HIT » de l'objet, ajouté au dé d'attaque (« +1 épée longue ») ;
##   • d100 et mode stratégique : un bonus aux DÉGÂTS — le d100 compare une valeur d'attaque à une Défense,
##     et le stratégique touche en pourcentage sur la Dextérité, la Vitesse et la Chance (voir
##     ReglesStrategiques.chances_de_toucher).
## Les deux se cumulent : `bonus_attaque` fait MAL, `bonus_toucher` TOUCHE.
@export var bonus_attaque: int = 0
## Le BONUS DE TOUCHER, EN POUR CENTAGE — mode stratégique uniquement.
##
## Il s'ajoute au pourcentage du toucher de ce mode (voir ReglesStrategiques.chances_de_toucher) : les
## autres modes ne le lisent pas. Ce n'est pas `bonus_attaque` : celui-ci touche, celui-là frappe.
@export var bonus_toucher: int = 0
## Le BONUS DE CRITIQUE, EN POUR CENTAGE — mode stratégique uniquement.
##
## Il s'ajoute au pourcentage de critique de ce mode (voir ReglesStrategiques.chances_de_critique) ; comme
## `bonus_toucher`, aucun autre mode ne le lit. Il n'a d'effet que sur un coup qui BLESSE : un pouvoir
## sans dégâts voit son critique sans influence.
@export var bonus_critique: int = 0
## Le BONUS DE PRÉCISION MAGIQUE, EN POUR CENTAGE — mode stratégique uniquement.
##
## C'est le pendant magique de `bonus_toucher` : il s'ajoute à la touche d'un POUVOIR (voir
## ReglesStrategiques.chances_de_toucher_du_pouvoir) et compte pour un sort, jamais pour un coup d'épée. La
## fiche de personnage le montre dans sa ligne PWR.
## Il appartient à l'objet TENU EN MAIN PRINCIPALE, comme `bonus_toucher` et `bonus_critique` : c'est le
## bâton, le grimoire ou le focaliseur qui rend un sort plus sûr. Aucun autre mode ne le lit.
@export var bonus_power: int = 0


## Le NOMBRE D'ATTAQUES PAR ACTION que l'objet ajoute.
##
## Il se lit comme une CARACTÉRISTIQUE (`FicheEntite.get_nb_attaques`, sous le nom « nb_attaques ») : le champ
## de la fiche est la base, et un objet, un don ou un état s'y ajoutent — même mécanique que
## `modificateur_deplacement`.
@export var bonus_nb_attaques: int = 0
## Le DÉPLACEMENT QUE CETTE PIÈCE APPORTE, EN CASES — pour tous les systèmes.
##
## Il se lit comme une CARACTÉRISTIQUE (`FicheEntite._bonus_d_un_objet`, sous le nom « vitesse_cases »), et
## `FicheEntite.get_vitesse_cases_totale` en fait le déplacement total : base de la race + classe + objets +
## effets. Un objet rangé au sac ne compte pas — seul l'équipement parle. Il peut être NÉGATIF : une armure
## lourde ralentit.
@export var modificateur_deplacement: int = 0
## Le BONUS AUX JETS D'ATTAQUE DES SORTS (d20) : la baguette, le focaliseur, la main sûre du mage.
## Il n'aide QUE les sorts qui demandent un jet de touche (voir FicheCapacite.is_spell_attack et
## get_attaque_de_sort), jamais un coup d'épée — chaque bonus a son domaine.
@export var spell_attack_bonus: int = 0
## Le BONUS AUX DÉGÂTS (d20) : l'arme magique qui frappe plus fort, l'anneau qui rend les coups plus
## lourds. Il s'ajoute à TOUT ce que le porteur inflige — ses coups comme ses sorts — car il n'est lu
## qu'au moment où les dégâts partent (voir FicheEntite.bonus_degats).
@export var bonus_degats: int = 0
## Le bonus de FORCE tant que la pièce est portée.
@export var bonus_force: int = 0
## Le bonus de DEXTÉRITÉ tant que la pièce est portée.
@export var bonus_dexterite: int = 0
## Le bonus de CONSTITUTION tant que la pièce est portée.
@export var bonus_constitution: int = 0
## Le bonus d'INTELLIGENCE tant que la pièce est portée.
@export var bonus_intelligence: int = 0
## Le bonus de SAGESSE tant que la pièce est portée.
@export var bonus_sagesse: int = 0
## Le bonus de CHANCE tant que la pièce est portée (une caractéristique du d20).
@export var bonus_chance: int = 0
## Le d100 lit l'Agilité (toucher, esquive) et le Mental (défense magique) ; les deux
## dernières sont des réserves, comme sur les fiches.
@export var bonus_agilite: int = 0
## Le bonus de MENTAL (d100) : la défense du porteur contre la magie.
@export var bonus_mental: int = 0
## Le bonus à la 9ᵉ caractéristique du système — un emplacement neutre, pour les systèmes qui dépassent les sept habituelles.
@export var bonus_stat_9: int = 0
## Le bonus à la 10ᵉ caractéristique du système, comme `bonus_stat_9`.
@export var bonus_stat_10: int = 0
## Le bonus au jet de SAUVEGARDE de Vigueur, comme les trois sauvegardes de la fiche.
@export var bonus_vigueur: int = 0
## Le bonus au jet de SAUVEGARDE de Réflexes.
@export var bonus_reflexe: int = 0
## Le bonus au jet de SAUVEGARDE de Volonté.
@export var bonus_volonte: int = 0
## Le BONUS DE SAUVEGARDE CONTRE CERTAINS TYPES, EN UN SEUL DICTIONNAIRE : le pendant « objet » du bonus
## conditionnel des effets (voir `ReglesD20.bonus_de_sauvegarde_contre`), lu au moment du jet.
##
## FORME : `{ String: int }` — la clé est le type VISÉ, la valeur son MONTANT, SIGNE COMPRIS. Mêmes mots que
## pour la CLASSE, la RACE et les effets (`DefinitionClasse.bonus_sauvegarde_contre`,
## `DefinitionRace.bonus_sauvegarde_contre`, `EffetCapacite.types_vises`) : identifiants d'ÉTATS du catalogue
## (« poison », « fear »), types de dégâts (« feu », « froid »), mots libres (« spell », « objet »…), plus la
## clé `tout` (`GameConstants.MOT_DE_TOUS_LES_TYPES`) qui veut dire « contre TOUTES les sauvegardes ».
## Le menu des clés se calcule depuis le catalogue : `Statuts.get_vocabulaire_du_bonus_de_sauvegarde()`, via
## `_validate_property` (voir `MenusDeLInspecteur`).
##
## Un dictionnaire VIDE veut dire « l'objet ne dit rien ». Lu par
## `FicheEntite.get_bonus_de_sauvegarde_contre`, jugé par `ReglesD20.le_bonus_contre_types`, et
## S'ADDITIONNE à ceux de la classe et de la race.
@export var bonus_sauvegarde_contre: Dictionary[String, int] = {}
## Le BONUS DE CLASSE D'ARMURE CONTRE CERTAINS TYPES D'EFFET OU DE DÉGÂTS : le pendant « CA » du
## dictionnaire ci-dessus (« +2 de CA contre le feu, -1 contre le froid »).
##
## FORME : `{ String: int }` — mêmes clés que `bonus_sauvegarde_contre`, valeur = MONTANT SIGNÉ.
##
## Ce que la cible subit se déduit comme pour une sauvegarde (voir `ReglesCombat.types_de_la_capacite` et
## `ReglesCombat.types_de_l_effet`) : types de la capacité/effet qui frappe, son type de dégâts, les états
## qu'elle inflige et sa catégorie (« spell »/« objet »), ou pour un coup d'arme le type de dégâts de l'arme
## tenue. Lu par `FicheEntite.get_bonus_de_classe_armure_contre`, jugé par `ReglesD20.le_bonus_contre_types`,
## et entre par `BonusConditionnels.du_coup` dans la CA du d20 comme dans la Défense du d100 et l'aperçu.
## Vide = l'objet ne dit rien.
@export var bonus_classe_armure_contre: Dictionary[String, int] = {}
## Le BONUS DE SAUVEGARDE CONTRE UN TYPE D'ENTITÉ (« +2 aux sauvegardes contre les morts-vivants ») :
## second axe du « contre » — `bonus_sauvegarde_contre` ci-dessus parle des types d'EFFET ou de DÉGÂTS,
## celui-ci du TYPE DE LA CRÉATURE QUI AGIT (`FicheEntite.type_entite` : `GameConstants.TypeEntite`).
##
## FORME : `{ GameConstants.TypeEntite: int }` — la clé est le type de l'ADVERSAIRE ou de la SOURCE de
## l'effet, la valeur le montant signé. `TypeEntite.ALL` (« Tous ») est un joker des deux côtés
## (`type_entite_correspond`).
## Il s'applique à TOUTES les sauvegardes du porteur quand l'attaque ou l'effet vient de ce type :
## `ReglesD20.bonus_de_sauvegarde_contre` le lit quand le lanceur est connu
## (`details_jet_de_sauvegarde(..., source_entite)`), et `BonusConditionnels.du_coup` le range sous
## `ALL_SAVES` pour une attaque qui vise une défense de sauvegarde.
@export var bonus_sauvegarde_contre_type: Dictionary[int, int] = {}
## Le BONUS DE CLASSE D'ARMURE CONTRE UN TYPE D'ENTITÉ (« +2 de CA contre les morts-vivants »). Même
## forme et même règle d'appariement que `bonus_sauvegarde_contre_type` ; lu par
## `FicheEntite.get_bonus_de_classe_armure_contre_type` et par `BonusConditionnels.du_coup`, il vaut
## pour la CA du d20 ET la Défense du d100.
@export var bonus_classe_armure_contre_type: Dictionary[int, int] = {}
## Le BONUS D'ATTAQUE CONTRE UN TYPE D'ENTITÉ (« +1 pour toucher les morts-vivants »). Forme et
## appariement identiques à `bonus_sauvegarde_contre_type`. Lu par
## `FicheEntite.get_bonus_d_attaque_contre_type` et versé par `BonusConditionnels.du_coup` dans `ATTAQUE`
## (et `MAGIE` pour le d100).
@export var bonus_attaque_contre_type: Dictionary[int, int] = {}
## Le BONUS DE DÉGÂTS CONTRE UN TYPE D'ENTITÉ (« +2 aux dégâts contre les morts-vivants »). Même forme
## et même règle que les trois précédents. Lu par `FicheEntite.get_bonus_de_degats_contre_type` ; il entre
## dans les dégâts d'arme par `BonusConditionnels.du_coup`, dans ceux des sorts/effets par
## `FicheEntite.degats_augmentes(montant, cible)`, et dans le d100 par `ReglesD100.valeurs_degats`.
@export var bonus_degats_contre_type: Dictionary[int, int] = {}
## La RÉSISTANCE AU COUP CRITIQUE, EN POUR CENT : avec 50 %, un critique a une chance sur deux de
## devenir un coup normal.
##
## Ce n'est pas une réduction : le critique ANNULÉ devient un coup NORMAL — les dégâts sont recalculés
## comme tels (sans le ×1,5), et la touche ne se distingue plus d'une touche ordinaire.
## 0 = rien, et c'est le défaut : dans ce cas aucun dé n'est tiré (voir
## `FicheEntite.get_resistance_au_critique`).
@export_range(0, 100) var resistance_critique: int = 0
## La « MagicResist % » de la pièce : la résistance de la PERSONNE à la magie, en pourcentage (voir
## `bonus_statuts_resistance` juste en dessous).
@export var bonus_mr: int = 0
## La RÉSISTANCE AUX ÉTATS apportée par la pièce : le second chiffre « MagicResist% » de Wizardry, en
## pourcentage (voir FicheEntite.statuts_resistance). C'est la même famille que `bonus_mr` — la résistance
## de la personne, pas une résistance par type de dégâts — et c'est par elle qu'une amulette, un anneau ou
## le porteur d'un sort de barrière magique échappe à un sommeil, à une pétrification ou à une mort
## subite. 0 = rien.
@export var bonus_statuts_resistance: int = 0
## Pénétration de sorts (le « SP » du d20) : ce que l'objet apporte pour percer la RM d'un
## défenseur. C'est la même famille que bonus_mr, en face.
@export var bonus_penetration_sorts: int = 0
## La DISSIMULATION apportée par la pièce : le pourcentage de chances qu'une attaque rate AVANT son jet
## de touche (voir FicheEntite.dissimulation et ReglesCombat.dissimule) — la cape qui déplace l'image.
## C'est le pendant OFFENSIF de bonus_mr, un pourcentage comme lui : 20, 50…
@export var bonus_dissimulation: int = 0
## Les quatre statistiques DÉRIVÉES du d100 (voir GameConstants.STATS_DERIVEES_D100) : un objet peut
## renforcer l'Attaque sans toucher à la Force (c'est le « E-Att » du classeur, distinct de son « E-For »).
## E-Def s'écrit dans `bonus_classe_armure`.
@export var bonus_magie: int = 0
## Le bonus de MDF (d100) : l'une des quatre statistiques dérivées du système (voir le commentaire juste au-dessus).
@export var bonus_mdf: int = 0
## L'INITIATIVE (d20) : ce que la pièce ajoute à l'ordre du combat. Elle se lit par
## `FicheEntite.get_stat_totale("initiative")`, le même chemin que n'importe quelle statistique — donc
## `ReglesD20.jet_initiative` comme la fiche du personnage la voient d'un seul coup.
## Un objet de 5e qui donne « l'avantage au jet d'initiative » écrit +2 : c'est la valeur retenue pour
## tout « advantage on X ».
@export var bonus_initiative: int = 0
## Les ONZE COMPÉTENCES de GameConstants.COMPETENCES, exactement comme les caractéristiques : la base
## vit sur la fiche du personnage, la pièce ajoute ici. Un objet de 5e qui donne « l'avantage à un test
## de Perception » écrit donc `bonus_perception = 2` (voir bonus_initiative pour le +2).
## Tout passe par FicheEntite.get_bonus_competence — seul point de lecture, celui qui retranche aussi la
## pénalité d'armure.
@export var bonus_crochetage: int = 0
## Le bonus à la compétence DÉSAMORÇAGE tant que la pièce est portée (tout passe par `FicheEntite.get_bonus_competence`).
@export var bonus_desamorcage: int = 0
## Le bonus à la compétence PERCEPTION tant que la pièce est portée.
@export var bonus_perception: int = 0
## Le bonus à la compétence ATHLÉTISME tant que la pièce est portée.
@export var bonus_athletisme: int = 0
## Le bonus à la compétence ACROBATIES tant que la pièce est portée.
@export var bonus_acrobaties: int = 0
## Le bonus à la compétence DISCRÉTION tant que la pièce est portée.
@export var bonus_discretion: int = 0
## Le bonus à la compétence INVESTIGATION tant que la pièce est portée.
@export var bonus_investigation: int = 0
## Le bonus à la compétence CONNAISSANCES tant que la pièce est portée.
@export var bonus_connaissances: int = 0
## Le bonus à la compétence MÉDECINE tant que la pièce est portée.
@export var bonus_medecine: int = 0
## Le bonus à la compétence SURVIE tant que la pièce est portée.
@export var bonus_survie: int = 0
## Le bonus à la compétence PERSONNALITÉ tant que la pièce est portée.
@export var bonus_personnalite: int = 0
## FORME DES DEUX (`bonus_resistances` ET `bonus_reductions`) : `{ GameConstants.TypeDegats: int }`
##    • CLÉ — un type de dégâts de l'énuméré, écrit par son NOM dans l'inspecteur (FEU, FROID,
##      PERFORANT, NECROTIQUE…). Une seule clé par type qui compte.
##    • VALEUR — pour `bonus_resistances` un POUR CENTAGE, qui s'AJOUTE à la résistance de la fiche
##      (100 = immunité, au-delà = absorption) ; pour `bonus_reductions` une RÉDUCTION FIXE, en points
##      retirés à chaque coup.
##    • Exemple : `{ GameConstants.TypeDegats.FEU: 20 }`
@export var bonus_resistances: Dictionary[int, int] = {}
## Un objet qui absorbe un élément porte une RÉSISTANCE supérieure à 100 % (absorber la moitié du feu,
## c'est 150 % de résistance).
@export var bonus_reductions: Dictionary[int, int] = {}

## Ce que cette pièce fait quand une autre source touche la même VALEUR.
##
## Une pièce est CUMULABLE par défaut : deux anneaux de protection +1 donnent bien +2.
##
## Décochée, elle ne s'AJOUTE plus à ce que les autres donnent : elle PREND la place, exactement comme un
## état (deux anneaux du même type, la cape et l'anneau de protection). La plus forte compte, et le
## dernier posé l'emporte quand les valeurs s'opposent — voir FicheEntite._gagnant_des_non_cumulables.
@export var cumulable: bool = true

## Cette pièce se pose-t-elle PAR-DESSUS l'armure qu'on porte ? — le pendant, pour un OBJET, du réglage
## d'EffetCapacite du même nom.
##   • VRAI (le défaut) : la pièce compte comme toutes les autres, armure ou pas.
##   • FAUX : ce qu'elle donne à la DÉFENSE (`bonus_classe_armure` — la CA du d20, la Défense du d100) ne
##     compte QUE si le porteur ne porte aucune AUTRE pièce donnant une défense. C'est le « bracers of
##     defense » de 5e : +2 de CA à qui n'a pas d'armure, rien à qui en porte une.
## La pièce ne se compte jamais elle-même comme armure (FicheEntite.porte_une_armure sait l'ignorer), et
## seules les deux valeurs qui SONT une défense sont concernées.
@export var stack_with_armor: bool = true

# --- LIEN AVEC TES CAPACITÉS ---
@export_group("Capacités liées")
## Sort lancé lors de l'utilisation (ex: Parchemin, Potion, Bâton)
##
## C'EST LA MÊME CAPACITÉ QUE CELLE DU PERSONNAGE, et non une copie : un parchemin de Boule de feu range
## LE SORT du catalogue, dont le coût d'emplacement reste écrit sur sa fiche, et c'est l'OBJET qui paie à
## sa place (voir `peut_payer_la_capacite` et FicheEntite._capacite_payable_par_un_objet).
@export var capacite_utilisation: Array[FicheCapacite] = []

## La RÉSERVE DE L'OBJET (le « pool ») : une FORMULE, lue quand l'exemplaire entre en jeu par
## `Formules.valeur(charges_max)` — « 1 » pour une potion ou un parchemin, « 3d10 » pour une baguette
## dont les charges varient d'un exemplaire à l'autre. Vide ou « 0 » = l'objet n'a pas de réserve.
## L'INFINI se dit par le RÉGIME d'un pouvoir (voir `power_charges`, « -1 »), et la disparition à l'usage
## par le TYPE (un consommable s'épuise) ou par `detruire_si_vide`.
@export var charges_max: String = ""

## Ce que la RÉSERVE REGAGNE CHAQUE JOUR — la même échelle que `power_daily_recharge` :
##   • « -1 »           : on la remplit à ras bord ;
##   • « 0 » ou vide    : rien ne revient ;
##   • « 3 », « 1d3+1 » : on en regagne autant (l'aléatoire se relance chaque jour).
@export var daily_recharge: String = ""

## La chance, EN POUR CENT, que l'objet se détruise quand sa réserve tombe à zéro : 0 = jamais (le
## défaut), 100 = à coup sûr — le cas de la potion et du parchemin, qui disparaissent en servant.
## C'était un booléen : `true` voulait dire « il se détruit » et vaut maintenant 1 %.
@export var detruire_si_vide: int = 0
## Les SORTS QU'UN OBJET PEUT AJOUTER À UN GRIMOIRE : le parchemin qu'on recopie, la tablette qu'on
## déchiffre. C'est l'usage d'ÉTUDE de l'objet, à ne pas confondre avec `capacite_utilisation` (l'objet
## qu'on LANCE) : ce sort-ci n'entre au grimoire que par un JET, et seule une classe qui a le droit
## d'enrichir son grimoire peut y prétendre (voir DefinitionClasse.peut_enrichir_son_grimoire et
## Parchemins). Vide (le défaut) = cet objet n'apprend rien à personne.
@export var sorts_recopiables: Array[FicheCapacite] = []
## Cet objet a-t-il une UTILISATION ALTERNATIVE : on peut soit s'en servir, soit en RECOPIER le sort dans
## son grimoire. Faux (le défaut) = l'objet se contente de son usage ordinaire.
@export var utilisable_en_parchemin: bool = false
## Le DD de cette utilisation alternative (la recopie, et le lancer d'un sort qu'on ne maîtrise pas) : le
## seuil qu'un jet de la caractéristique d'incantation du personnage doit atteindre.
## 0 (le défaut) = « je ne dis rien » : aucune difficulté, donc un jet qui réussit toujours.
@export var difficulte_parchemin: int = 0


## Cet objet peut-il servir de PARCHEMIN — receler un sort à recopier ? Il faut le DRAPEAU ET LA LISTE :
## une case cochée sur un objet qui n'emporte aucun sort ne proposerait rien.
func est_parchemin() -> bool:
	return utilisable_en_parchemin and not sorts_recopiables.is_empty()


## Le DD de l'usage alternatif, jamais négatif. 0 veut dire « aucune difficulté » (voir Parchemins) : il ne
## se confond donc pas avec un DD réel, comme le `dd_identification` ci-dessus.
func difficulte_de_parchemin() -> int:
	return maxi(0, difficulte_parchemin)
##Capacités statiques
@export var capacites_octroyees: Array[FicheCapacite] = []
## Les POUVOIRS QUI SE DÉCLENCHENT QUAND CET OBJET TOUCHE (colonne « OnHit » du classeur) : ils ne se
## LANCENT pas, ils partent d'eux-mêmes au premier coup qui porte — à la différence de
## capacites_octroyees, qui donne des sorts qu'on choisit de lancer.
@export var capacites_sur_touche: Array[FicheCapacite] = []
## Les POUVOIRS QUI SE DÉCLENCHENT QUAND CET OBJET EST ATTEINT : le pendant de `capacites_sur_touche`,
## dans l'autre sens — « quand JE suis touché ».
##
## Deux moments, deux listes : capacites_quand_touche quand le porteur est TOUCHÉ par une ATTAQUE (même
## avec 0 dégât, un coup qui PORTE déclenche), capacites_quand_cible quand il est CIBLÉ par une CAPACITÉ
## d'un ennemi — c'est le fait d'être visé qui compte.
##
## La SOURCE DE LA RIPOSTE EST LE PERSONNAGE, PAS L'OBJET : ce sont donc SON niveau, SA caractéristique
## d'incantation et SON DD qui s'appliquent, et la réaction se paie sur SES réserves. Elles ne se LANCENT
## pas : elles partent d'elles-mêmes, sur un ENNEMI seulement, et jamais sur une autre riposte (voir
## Scenes/Battle/combat.gd, _declencher_ripostes). Le RÉGIME (à volonté, une fois par combat, une fois par
## jour) ne se règle pas ici : il vient du COÛT DE LA CAPACITÉ (FicheCapacite.cost : ATWILL / ENCOUNTER /
## DAILY). Le verrou est le même que pour un sort : FicheEntite.peut_lancer / payer_cout.
@export var capacites_quand_touche: Array[FicheCapacite] = []
## Les capacités qui partent quand le porteur est CIBLÉ par la capacité d'un ennemi (voir
## `capacites_quand_touche`).
@export var capacites_quand_cible: Array[FicheCapacite] = []

# --- L'ÉTAT DE CET EXEMPLAIRE ---
## La DÉCLARATION d'un côté, l'ÉTAT de l'autre : `charges_max` dit ce qu'un MODÈLE peut porter, ces
## quatre champs-ci disent ce qu'il RESTE à CET exemplaire-là. Deux baguettes du même .tres tirent donc
## leurs charges chacune de son côté.
##
## `@export` est OBLIGATOIRE : c'est ce qui fait voyager l'état dans la sauvegarde.
@export_group("L'état de cet exemplaire")
## Les charges qui RESTENT dans la réserve.
@export var charges_actuelles: int = 0
## Ce que la réserve a TIRÉ à la création de l'exemplaire (voir rouler_les_charges) : c'est le plafond
## du régime « -1 », et il ne se relance jamais — sans quoi une baguette se rechargerait à l'infini.
@export var charges_plafond: int = 0
## Le N TIRÉ de chaque pouvoir octroyé, PARALLÈLE à capacites_octroyees (0 = sans objet : le pouvoir est
## à volonté, ou il tire sur la réserve).
@export var plafond_des_pouvoirs: Array[int] = []
## Ce qu'il RESTE de chaque pouvoir octroyé, PARALLÈLE à capacites_octroyees.
@export var usages_restants: Array[int] = []

# --- LES POUVOIRS OCTROYÉS ET LEURS RÉGIMES ---
## Les TROIS TABLEAUX SONT PARALLÈLES À `capacites_octroyees` : le même index parle du même pouvoir, et
## `power_charges[index]` dit surtout SON RÉGIME, le même pour toutes les capacités :
##
##   • « -1 » → À VOLONTÉ : l'objet ne paie rien (sa colonne « Charges » du classeur vaut 0) ;
##   • « 0 »  → LA RÉSERVE DE L'OBJET : chaque usage prend une charge de `charges_actuelles` ;
##   • « >0 » → N USAGES PAR JOUR, avec un compteur propre à chaque pouvoir ; une FORMULE y est permise
##              (« 1d4 »), tirée UNE fois à la création de l'exemplaire.
##
## Un index absent (tableau plus court que capacites_octroyees) vaut « à volonté ».
##
## `power_use` est la DÉCLARATION — une formule par pouvoir ; l'ancien `power_charges`, un tableau
## d'entiers, reste LU quand `power_use` est muet (le catalogue porte [-1] partout). Une RÉIMPORTATION
## réécrira les deux : c'est `power_use` qui fait foi.
@export var power_use: Array[String] = []
## Combien de CHARGES ce pouvoir prend à la RÉSERVE, en FORMULE (défaut : « 1 ») — le bâton de feu du
## classeur : « burning hands (1 charge), fireball (3 charges), wall of fire (4 charges) ».
##
## Il ne compte que pour le régime « RÉSERVE » : un pouvoir à volonté ne paie rien, un pouvoir
## journalier paie avec SES usages. Un index absent vaut 1.
@export var power_charge_cost: Array[String] = []
## La déclaration ancienne : -1 à volonté, sinon un nombre de charges qui se dépensait. Lu seulement quand
## `power_use` ne dit rien pour ce pouvoir (voir get_regime_de_pouvoir).
@export var power_charges: Array[int] = []
## Ce que ce pouvoir REGAGNE CHAQUE JOUR :
##   • « -1 »           : on recharge TOUS ses usages journaliers (retour au N tiré) ;
##   • « 0 » ou vide    : rien ne revient — `power_break_chance_on_use` juste en dessous peut alors
##                        briser l'objet ;
##   • « 3 », « 1d3+1 » : on en regagne autant.
##
## Elle n'est pas redondante avec `power_charges` : l'une dit COMBIEN d'usages, l'autre COMBIEN en
## reviennent. Un pouvoir qui tire sur le pool se recharge par `daily_recharge` (la réserve de l'objet).
@export var power_daily_recharge: Array[String] = []
## Le pourcentage de chance que l'objet CASSE à cet usage précis (100 = à chaque fois).
@export var power_break_chance_on_use: Array[int] = []

## Variables implémentées pour plus tard (pas d'utilisation pour le moment)
@export var durabilite_actuelle: float = 0.0
## L'endurance maximale de la pièce — aucun système de durabilité ne la lit aujourd'hui (voir le commentaire juste au-dessus).
@export var durabilite_max: float = 0.0
## La pièce ne peut pas être détruite — même remarque que `durabilite_max` : rien ne la lit aujourd'hui.
@export var indestructible: bool = true

## ==============================================================================
## TEMPS RÉEL (préparation d'un mode temps réel)
## ==============================================================================
##
## Rien ne lit ces valeurs aujourd'hui : le crawler est au tour par tour, et aucun objet du projet ne les
## écrit. Elles sont là pour qu'un action-RPG bâti sur ce même moteur ait déjà ses unités.

@export_group("Temps réel (préparation)")
## Un FACTEUR SUR LA VITESSE D'ACTION DE L'OBJET, pour l'initiative pendant le round : 2.0 = deux fois
## plus vite, 0.5 = deux fois plus lent.
##
## « 0 » veut dire « je ne dis rien » (la convention du projet) : un appelant doit la lire comme « aucun
## effet », jamais comme un objet à vitesse nulle.
@export var speed_factor: float = 0.0
## La PORTÉE DE L'OBJET, EN CASES : l'allonge d'une arme, la distance d'un objet qu'on jette. C'est la
## même unité que la vitesse d'une créature, et le même facteur la convertit en pixels pour un jeu en
## temps réel (voir GameConstants.pixels_de_cases et PIXELS_PAR_CASE).
##
## « 0 » veut dire « je ne dis rien » : l'objet n'impose rien.
@export var range_squares: int = 0
## La PORTÉE MINIMALE DE L'OBJET, EN CASES — une règle du mode STRATÉGIQUE : un arc, par exemple, ne tire
## pas au corps à corps.
##
## « 0 » veut dire « je ne dis rien » (la convention du projet) : l'objet reste utilisable au contact.
## Un arc écrit `range_squares_min = 2` : il tire de deux cases et plus, et refuse le corps à corps.
##
## C'est une règle de MODE, pas de SYSTÈME : les trois SYSTÈMES sont d20, d100 et srpg, les trois MODES
## sont classique, tactique et stratégique. Seul le mode STRATÉGIQUE lit ce champ (voir
## `ReglesStrategiques.peut_frapper_a_distance`).
@export var range_squares_min: int = 0
## L'OBJET OFFRE-T-IL UNE RIPOSTE ? (mode STRATÉGIQUE) : vrai veut dire qu'une attaque portée AVEC cet
## objet ouvre une CONTRE-ATTAQUE à qui la reçoit.
##
## FAUX PAR DÉFAUT : à allumer objet par objet.
##
## À ne pas confondre avec la RIPOSTE D'UN EFFET (`ApplicationEffets`, « Riposte de X ! »), qui inflige ses
## dégâts et ses états SANS jet sur une attaque au corps à corps. Ici, c'est un NOUVEAU JET D'ATTAQUE avec
## sa propre animation et sa propre ligne de journal, juste après la première (voir
## `ReglesStrategiques.ouvre_une_contre_attaque`).
@export var riposte_active: bool = false


## ==============================================================================
## ANIMATION
## ==============================================================================
##
## DEUX ANIMATIONS PAR OBJET, UNE PAR ÉCRAN : le combat standard aligne des portraits dans un couloir, le
## combat tactique pose des sprites sur une grille de cases. D'où DEUX champs, un par écran, plus le
## projectile.
##
## Une `PackedScene`, comme pour les capacités (voir FicheCapacite.effet_visuel, et son anim_tactical) : le
## moteur ne connaît aucune animation — il instancie la scène liée, lui dit de se jouer si elle sait le
## faire, et la retire. Vide = rien ne se joue.
##   • anim_standard : l'écran de combat classique (`Scenes/Battle/combat.gd`) ;
##   • anim_tactical : l'écran tactique (`Scenes/Battle/combat_tactical.gd` — `_frapper` pour un coup,
##     `_lancer_sur` pour un pouvoir).

@export_group("Animation")
## L'ANIMATION DANS LE COMBAT CLASSIQUE : ce que le joueur voit se poser au moment où l'objet sert.
##
## PAS ENCORE JOUÉE : l'écran classique ne lit aucune animation d'objet — il joue seulement l'impact de la
## CAPACITÉ que l'objet porte (`Combat.jouer_effet_visuel`).
@export var anim_standard: PackedScene = null

## L'ANIMATION DANS LE COMBAT TACTIQUE : la même intention, posée sur une case au lieu d'un portrait.
##
## Elle est LUE en deux temps : l'ARME tenue d'abord (`FicheItem.anim_tactical`), la CRÉATURE qui frappe à
## défaut (`FicheEntite.anim_tactical`) — voir `_l_animation_d_un_coup`. Un objet utilisé comme POUVOIR
## passe par l'animation de la capacité qu'il porte.
@export var anim_tactical: PackedScene = null

## Le PROJECTILE DE CET OBJET, DANS LE COMBAT TACTIQUE : une flèche pour un arc, une dague pour une dague
## lancée. Même règle que pour une capacité (`FicheCapacite.effet_de_projectile`) : il PART DE
## L'ATTAQUANT, tourné vers le défenseur, et l'impact (`anim_tactical`) tombe à l'arrivée — le trajet
## durant exactement la durée du clip du projectile.
##
## Vide est normal : sans projectile, l'impact se joue sur place. Ce champ ne concerne que le plateau, pas
## le combat classique.
@export var effet_de_projectile: PackedScene = null

## Combien de PROJECTILES PAR COUP PORTÉ : 1 par défaut, 3 pour une arme qui tire une salve.
##
## Ce nombre est PUREMENT VISUEL : il ne change aucune règle. Le nombre de COUPS portés, les jets, les
## dégâts et les états restent l'affaire du système.
@export_range(1, 10) var projectiles_par_cible: int = 1

@export_group("Audio")
## Le SON D'IMPACT de cette arme : joué quand un coup porté avec elle TOUCHE (`ActionsDeCombat.resoudre_un_coup`,
## donc les deux écrans de combat). Un coup raté ne le joue pas. VIDE (le défaut) = rien n'est joué ; une créature
## qui frappe sans arme joue son propre `FicheEntite.son_impact`.
@export var son_impact: AudioStream = null


## ==============================================================================
## LES RÉGIMES D'UN POUVOIR, ET LE FAIT QUE L'OBJET PAIE
## ==============================================================================
## UNE SEULE RÈGLE POUR TOUT LE JEU : c'est l'OBJET qui paie l'usage de ce qu'il porte, et JAMAIS les
## réserves du personnage. C'est ce qui permet à un parchemin de servir le sort RÉEL — dont le coût
## d'emplacement, sur la fiche d'un mage, ne regarde pas la potion.

## Les TROIS RÉGIMES SONT DES CONSTANTES DU JEU, PAS D'ICI : elles vivent en haut de
## `Engine/utils/constants.gd` — GameConstants.REGIME_A_VOLONTE (-1, à volonté) et
## GameConstants.REGIME_RESERVE (0, la réserve de l'objet). On ne les recopie jamais.


## Le régime du pouvoir d'index `index` : -1 à volonté, 0 la réserve de l'objet, >0 N usages par jour.
##
## Il se lit dans `power_use` d'abord, puis dans l'ancien `power_charges` — un objet jamais réimporté garde
## donc le comportement qu'il avait ([-1] = à volonté).
func get_regime_de_pouvoir(index: int) -> int:
	if index < 0:
		return GameConstants.REGIME_A_VOLONTE
	if index < power_use.size():
		var ecrit := power_use[index].strip_edges()
		if not ecrit.is_empty():
			return Formules.valeur(ecrit, 0)
	if index < power_charges.size():
		return power_charges[index]
	return GameConstants.REGIME_A_VOLONTE


## Combien de charges ce pouvoir prend à la réserve — 1 quand rien n'est déclaré, et jamais moins (une
## formule qui donnerait 0 ou moins n'offre pas un pouvoir gratuit : le régime « à volonté » sert à ça).
func get_cout_en_charges(index: int) -> int:
	if index < 0 or index >= power_charge_cost.size():
		return 1
	var ecrit := power_charge_cost[index].strip_edges()
	if ecrit.is_empty():
		return 1
	return maxi(1, Formules.valeur(ecrit, 1))


## Combien d'usages il reste à ce pouvoir : -1 quand il est à volonté (il ne s'épuise pas), sinon le
## compteur de l'exemplaire.
func get_usages_restants(index: int) -> int:
	if get_regime_de_pouvoir(index) == GameConstants.REGIME_A_VOLONTE:
		return GameConstants.REGIME_A_VOLONTE
	if index < 0 or index >= usages_restants.size():
		return 0
	return usages_restants[index]


## L'objet peut-il servir ce pouvoir maintenant ? La question est posée ici, pour tous les appelants — la
## liste du sac, le combat, l'IA : un objet n'a qu'une façon de dire oui.
##   • à volonté      → toujours ;
##   • la réserve     → s'il reste une charge (`charges_actuelles`) ;
##   • N usages/jour  → s'il reste un usage ;
##   • un CONSOMMABLE → toujours : il paiera en disparaissant.
func peut_servir_pouvoir(index: int) -> bool:
	if est_consommable():
		return true
	var regime := get_regime_de_pouvoir(index)
	if regime == GameConstants.REGIME_A_VOLONTE:
		return true
	if regime == GameConstants.REGIME_RESERVE:
		return charges_actuelles >= get_cout_en_charges(index)
	return get_usages_restants(index) > 0


## L'objet peut-il servir cette capacité d'usage (voir capacite_utilisation) ? Elle n'a pas de régime à
## elle : c'est la bourse de l'objet qui décide — sa disparition (consommable) ou sa réserve.
## Ce que la CAPACITÉ coûte n'entre pas ici : un pouvoir gratuit qu'aucun objet ne peut payer s'écarte
## ailleurs (voir FicheEntite._capacite_payable_par_un_objet).
func peut_payer_la_capacite(cap: FicheCapacite) -> bool:
	if cap == null or not capacite_utilisation.has(cap):
		return false
	return est_consommable() or charges_actuelles > 0


## L'objet paie l'usage de la capacité qu'il vient de servir, et il peut CASSER ce faisant.
##
## Rend un compte rendu que l'appelant doit distinguer : la phrase à annoncer (vide s'il n'y a rien à
## dire) et la DESTRUCTION de l'objet (sa réserve est tombée à zéro sur un objet qui se détruit). C'est
## l'appelant qui retire l'objet de l'inventaire : la fiche ne connaît pas son porteur.
func payer_la_capacite(cap: FicheCapacite) -> Dictionary:
	if cap == null or not capacite_utilisation.has(cap):
		return { "phrase": "", "detruit": false }
	return _payer_usage(-1)


## Le même geste, pour un POUVOIR OCTROYÉ : c'est son index qui dit son régime.
func payer_le_pouvoir(index: int) -> Dictionary:
	return _payer_usage(index)


func _payer_usage(index: int) -> Dictionary:
	var compte_rendu := { "phrase": "", "detruit": false }
	# 1. La charge, selon le régime. Un consommable ne paie rien ici : il paiera en disparaissant.
	var regime := get_regime_de_pouvoir(index) if index >= 0 else GameConstants.REGIME_RESERVE
	if not est_consommable():
		if regime == GameConstants.REGIME_RESERVE:
			charges_actuelles = maxi(0, charges_actuelles - get_cout_en_charges(index))
		elif regime > 0 and index >= 0 and index < usages_restants.size():
			usages_restants[index] = maxi(0, usages_restants[index] - 1)
	# 2. La casse du POUVOIR, après la dépense : l'usage a eu lieu, et c'est lui qui a pu le briser.
	var risque := 0
	if index >= 0 and index < power_break_chance_on_use.size():
		risque = power_break_chance_on_use[index]
	if risque > 0 and DiceUtils.random_int(1, 100) <= risque:
		compte_rendu["phrase"] = briser_le_pouvoir(index)
		return compte_rendu
	# 3. La réserve VIDÉE : c'est l'OBJET qui peut se détruire, selon son pourcentage.
	if charges_plafond > 0 and charges_actuelles <= 0 and detruire_si_vide > 0:
		if DiceUtils.random_int(1, 100) <= detruire_si_vide:
			compte_rendu["detruit"] = true
			compte_rendu["phrase"] = Traduction.texte("OBJET_PAYER_USAGE_TEXT") % get_nom_affiche()
	return compte_rendu


## Rouler les charges d'un exemplaire : la déclaration devient un état, UNE SEULE FOIS, quand l'objet
## entre en jeu (voir FicheEntite.rendre_objets_uniques). C'est ce qui donne à deux baguettes du même
## modèle des réserves différentes (« 3d10 »), et ce qui fige le N des pouvoirs journaliers — sans quoi
## un « 1d4 » se relancerait à chaque lecture.
##
## À ne pas relancer sur un exemplaire qui vit déjà : son état est sa vérité.
func rouler_les_charges() -> void:
	charges_plafond = maxi(0, Formules.valeur(charges_max, 0))
	charges_actuelles = charges_plafond
	plafond_des_pouvoirs.clear()
	usages_restants.clear()
	for i in range(capacites_octroyees.size()):
		var regime := get_regime_de_pouvoir(i)
		if regime == GameConstants.REGIME_A_VOLONTE:
			plafond_des_pouvoirs.append(0)
			usages_restants.append(GameConstants.REGIME_A_VOLONTE)
		elif regime == GameConstants.REGIME_RESERVE:
			plafond_des_pouvoirs.append(0)
			usages_restants.append(0)
		else:
			plafond_des_pouvoirs.append(regime)
			usages_restants.append(regime)


## Casser un POUVOIR, pas l'objet : l'exemplaire porté est une COPIE (voir creer_copie), donc retirer le
## pouvoir de sa liste suffit — l'objet garde tout le reste (ses dégâts, ses bonus, ses autres pouvoirs)
## et perd celui-là, DÉFINITIVEMENT.
##
## Les tableaux sont PARALLÈLES à capacites_octroyees : on retire le MÊME index dans CHACUN, sinon les
## charges des pouvoirs suivants glisseraient sur les mauvais pouvoirs.
##
## Rend la phrase à annoncer.
func briser_le_pouvoir(index: int) -> String:
	if index < 0 or index >= capacites_octroyees.size():
		return ""
	var pouvoir: FicheCapacite = capacites_octroyees[index]
	var nom_pouvoir := Traduction.texte("OBJET_BRISER_LE_POUVOIR_TEXT_POUVOIR")
	if pouvoir != null and not pouvoir.nom.is_empty():
		nom_pouvoir = pouvoir.nom
	capacites_octroyees.remove_at(index)
	if index < power_use.size():
		power_use.remove_at(index)
	if index < power_charge_cost.size():
		power_charge_cost.remove_at(index)
	if index < power_charges.size():
		power_charges.remove_at(index)
	if index < power_daily_recharge.size():
		power_daily_recharge.remove_at(index)
	if index < power_break_chance_on_use.size():
		power_break_chance_on_use.remove_at(index)
	if index < plafond_des_pouvoirs.size():
		plafond_des_pouvoirs.remove_at(index)
	if index < usages_restants.size():
		usages_restants.remove_at(index)
	return Traduction.texte("OBJET_BRISER_LE_POUVOIR_TEXT_BRISE_LIBERANT") % [
		get_nom_affiche(), nom_pouvoir
	]


## Ce que la réserve a à dire, en une ligne pour la fiche ou le journal : « 3 / 5 charges ».
## Vide quand l'objet n'a pas de réserve.
func get_charges_texte() -> String:
	if charges_plafond <= 0:
		return ""
	return Traduction.texte("OBJET_CHARGES_TEXT") % [charges_actuelles, charges_plafond]

# --- FONCTIONS UTILITAIRES ---

## Retourne le nom affiché selon si l'objet est identifié ou non
func get_nom_affiche() -> String:
	if est_identifie:
		return Traduction.texte_de(self, "nom", nom)
	return Traduction.texte_de(self, "nom_non_identifie", nom_non_identifie)


## Ce qu'on lit de l'objet : sa description d'attente tant qu'il n'est pas reconnu (voir
## `description_non_identifiee`), la vraie une fois identifié — le pendant exact de get_nom_affiche.
## Un objet identifié, ou dont l'attente n'est pas écrite, rend la description complète.
func get_description_affichee() -> String:
	if est_identifie or description_non_identifiee.strip_edges().is_empty():
		return Traduction.texte_de(self, "description", description)
	return Traduction.texte_de(self, "description_non_identifiee", description_non_identifiee)


## Copie possédable de l'objet, avec ses propres dictionnaires et tableaux.
## Un objet chargé depuis un .tres est un MODÈLE : deux personnages à qui on le donne pointeraient vers la
## même Resource, et modifier l'exemplaire de l'un modifierait celui de l'autre. Tout exemplaire possédé
## est donc une copie (voir FicheEntite.rendre_objets_uniques, appelé au chargement d'une fiche).
##
## C'EST ICI QUE NAÎT L'EXEMPLAIRE, DONC C'EST ICI QUE SA RÉSERVE SE TIRE (voir rouler_les_charges) : tous
## les chemins qui donnent un objet à quelqu'un — artisanat, coffre de guilde, création de personnage,
## butin, chargement de partie — passent par une copie.
## Un MODÈLE garde sa déclaration intacte (rien de tiré) : deux copies du même `.tres` ont des réserves
## différentes (« 3d10 »).
func creer_copie() -> FicheItem:
	var copie: FicheItem = duplicate() as FicheItem
	# La copie perd son chemin de fichier : elle reçoit donc ici le suffixe de clé que ce chemin imposait, sinon
	# un objet du classeur d100 prendrait la clé de l'objet de même `id` du d20 (voir Traduction.identifiant_de).
	copie.suffixe_de_cle = Traduction.suffixe_du_chemin(resource_path) if not resource_path.is_empty() \
		else suffixe_de_cle
	copie.proprietes = proprietes.duplicate()
	copie.stats_requirements = stats_requirements.duplicate()
	copie.classes_autorisees = classes_autorisees.duplicate()
	copie.alignements_autorises = alignements_autorises.duplicate()
	copie.races_autorisees = races_autorisees.duplicate()
	copie.bonus_resistances = bonus_resistances.duplicate()
	copie.bonus_reductions = bonus_reductions.duplicate()
	copie.capacite_utilisation = capacite_utilisation.duplicate()
	copie.capacites_octroyees = capacites_octroyees.duplicate()
	copie.capacites_sur_touche = capacites_sur_touche.duplicate()
	copie.capacites_quand_touche = capacites_quand_touche.duplicate()
	copie.capacites_quand_cible = capacites_quand_cible.duplicate()
	copie.power_use = power_use.duplicate()
	copie.power_charge_cost = power_charge_cost.duplicate()
	copie.power_charges = power_charges.duplicate()
	copie.power_daily_recharge = power_daily_recharge.duplicate()
	copie.power_break_chance_on_use = power_break_chance_on_use.duplicate()
	copie.plafond_des_pouvoirs = plafond_des_pouvoirs.duplicate()
	copie.usages_restants = usages_restants.duplicate()
	copie.rouler_les_charges()
	return copie

## Vrai si l'objet possède la propriété donnée
func possede_propriete(propriete: GameConstants.ProprieteArme) -> bool:
	return propriete in proprietes

## Utilisable à une ou deux mains : la prise change les dégâts (voir FicheEntite)
func est_versatile() -> bool:
	return possede_propriete(GameConstants.ProprieteArme.VERSATILE)

## Utilise le meilleur modificateur entre Force et Dextérité
func est_finesse() -> bool:
	return possede_propriete(GameConstants.ProprieteArme.FINESSE)

## Vrai pour une arme de MÊLÉE — tout ce qui se frappe de PRÈS, par opposition à ce qui SE TIRE.
##
## La seule donnée qui puisse le dire est la propriété `ProprieteArme.DISTANCE` : ni la `portee` (une
## hallebarde, une pique et un bâton sont à 2 comme les arcs, et 43 armes à distance aussi) ni la
## CARACTÉRISTIQUE (l'arc long et les deux arbalètes du catalogue frappent à la FORCE, comme une grande
## hache) ne séparent quoi que ce soit.
##
## Tant que la propriété n'est pas posée sur le catalogue, un repli prend le relais : une arme TENUE À DEUX
## MAINS qui frappe à la DEXTÉRITÉ se tire (jamais une rapière, qui reste une arme de mêlée à une main).
##
## Ce que ça décide : la majoration de deux mains (`FicheEntite.get_modificateur_degats_arme`) — un arc
## compte UNE fois sa Dextérité, une hallebarde une fois et demie sa Force.
func est_de_melange() -> bool:
	if not est_une_arme():
		return false
	if possede_propriete(GameConstants.ProprieteArme.DISTANCE):
		return false
	return not (
		emplacement == GameConstants.SlotType.DEUX_MAINS
		and effet_ability == GameConstants.Abilities.DEXTERITY
	)

## Propriétés mises en forme pour l'affichage (ex: "Versatile, Finesse")
func get_nom_proprietes() -> String:
	var noms := PackedStringArray()
	for propriete in proprietes:
		noms.append(GameConstants.get_nom_propriete(propriete))
	return ", ".join(noms)

## Vrai si l'objet s'utilise comme une arme (dégâts + caractéristique associée)
func est_une_arme() -> bool:
	return type == GameConstants.TypeItem.ARME


## Vrai si l'objet disparaît en servant : c'est son TYPE qui le dit. Un consommable — la potion, la
## dynamite, l'antidote — s'épuise à l'usage.
##
## Ce n'est PAS `charges_max` qui décide : la colonne « Charges » du classeur vaut 0 sur ses pouvoirs
## d'usage (voir Docs/VBA/items_vers_tres.gd), et `charges_max` ne parle que des pouvoirs OCTROYÉS par un
## objet porté (la baguette à trois charges).
func est_consommable() -> bool:
	return type == GameConstants.TypeItem.CONSOMMABLE


## Vrai si cet objet peut se porter à cet emplacement — la seule règle qui le dise : l'atelier de l'arène,
## la fiche et le sac doivent tous répondre la même chose.
##
## Le classeur ne connaît qu'UN emplacement de main : une arme à une main se déclare « MAIN_D » mais peut
## se porter dans la GAUCHE (deux armes), et `equiper_item` respecte cette règle. « DEUX_MAINS » n'est pas
## une main : c'est une FAÇON de tenir une arme, et elle occupe la droite.
##
## Et ça dépend du SYSTÈME :
##   • d20 : la gauche frappe EN PLUS, mais seulement avec une arme LÉGÈRE (ProprieteArme.LEGERE) —
##     une rapière ou une épée longue ne se manient pas à la gauche ;
##   • d100 : une deuxième arme ajoute à l'ATTAQUE (donc aux dégâts), sans coup supplémentaire : toutes les
##     armes à une main conviennent.
func peut_aller_dans(slot: GameConstants.SlotType) -> bool:
	if emplacement == slot:
		return true
	if slot == GameConstants.SlotType.MAIN_D and emplacement == GameConstants.SlotType.DEUX_MAINS:
		return true
	if slot == GameConstants.SlotType.MAIN_G and emplacement == GameConstants.SlotType.MAIN_D:
		if not est_une_arme():
			return false
		if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D20:
			return true
		return possede_propriete(GameConstants.ProprieteArme.LEGERE)
	# Un BOUCLIER se porte aussi dans la DROITE, en d100 : deux boucliers (un dans chaque main) doublent la
	# défense, en contrepartie l'attaque de base devient indisponible.
	#
	# C'est la même frontière de système que la deuxième arme juste au-dessus : c'est une règle du classeur
	# (le d100), là où le d20 ne fait rien d'un second bouclier.
	if slot == GameConstants.SlotType.MAIN_D and emplacement == GameConstants.SlotType.MAIN_G:
		if type != GameConstants.TypeItem.BOUCLIER:
			return false
		return GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D20
	# Un ANNEAU se porte aux DEUX DOIGTS, comme l'arme à une main se porte aux deux mains : aucun des deux
	# jeux n'a plus d'un emplacement d'anneau (le classeur écrit « ITEM_RING » et le mappe sur ANNEAU_G,
	# l'import du compendium fait pareil, le catalogue du d100 est écrit en ANNEAU_D).
	# Les deux doigts sont INTERCHANGEABLES : un anneau ne frappe pas, il n'y a ni main « forte » ni
	# propriété LÉGÈRE à exiger.
	if slot == GameConstants.SlotType.ANNEAU_D and emplacement == GameConstants.SlotType.ANNEAU_G:
		return true
	if slot == GameConstants.SlotType.ANNEAU_G and emplacement == GameConstants.SlotType.ANNEAU_D:
		return true
	return false

## Ligne de dégâts d'une arme : "1d8 + FOR (finesse)". Vide si l'objet n'est pas une arme — et
## vide AUSSI dans un jeu du d100 : son système ne lance aucun dé pour frapper, il compare
## l'Attaque à la Défense (le classeur ne donne d'ailleurs aucun dé à ses armes, d'où l'«
## effet_value = 0 » des imports). Afficher « 0 + FOR » ferait croire à une arme inerte.
func get_degats_texte() -> String:
	if not est_une_arme():
		return ""
	if GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D100:
		return ""
	var texte := effet_value
	var abrege := GameConstants.get_abrege_caracteristique(effet_ability)
	if not abrege.is_empty():
		texte += " + " + abrege
	if est_finesse():
		texte += Traduction.texte("OBJET_DEGATS_TEXTE_TEXT")
	return texte

## Résumé des modificateurs passifs, prêt à afficher (ex: "CA +1, FOR +2, Rés. Feu +20").
##
## Les deux premiers libellés dépendent du SYSTÈME : « CA » en d20, « Déf » en d100 (même champ,
## bonus_classe_armure) et « Attaque » / « Att ». Voir GameConstants.
func get_bonus_texte() -> String:
	var morceaux := PackedStringArray()
	_ajouter_modificateur(morceaux, GameConstants.get_nom_defense(), bonus_classe_armure)
	# La DEXTÉRITÉ MAXIMALE, quand elle est déclarée : la seule ligne qui ne donne rien — elle LIMITE.
	# -1 (le défaut) veut dire « aucune limite » et ne s'écrit donc pas.
	if max_dexterity_bonus >= 0:
		morceaux.append(Traduction.texte("OBJET_BONUS_TEXTE_TEXT_MAX_DEXTERITY_BONUS") % max_dexterity_bonus)
	_ajouter_modificateur(morceaux, GameConstants.get_nom_attaque(), bonus_attaque)
	_ajouter_modificateur(morceaux, Traduction.texte("COMMON_ATT_SORTS_TEXT"), spell_attack_bonus)
	_ajouter_modificateur(morceaux, Traduction.texte("COMMON_DEGATS_TEXT"), bonus_degats)
	_ajouter_modificateur(morceaux, "FOR", bonus_force)
	_ajouter_modificateur(morceaux, "DEX", bonus_dexterite)
	_ajouter_modificateur(morceaux, "CON", bonus_constitution)
	_ajouter_modificateur(morceaux, "INT", bonus_intelligence)
	_ajouter_modificateur(morceaux, "SAG", bonus_sagesse)
	_ajouter_modificateur(morceaux, "CHA", bonus_chance)
	_ajouter_modificateur(morceaux, "AGI", bonus_agilite)
	_ajouter_modificateur(morceaux, "MEN", bonus_mental)
	_ajouter_modificateur(morceaux, "S9", bonus_stat_9)
	_ajouter_modificateur(morceaux, "S10", bonus_stat_10)
	_ajouter_modificateur(morceaux, "VIG", bonus_vigueur)
	_ajouter_modificateur(morceaux, "REF", bonus_reflexe)
	_ajouter_modificateur(morceaux, "VOL", bonus_volonte)
	_ajouter_modificateur(morceaux, "RM", bonus_mr)
	_ajouter_modificateur(morceaux, Traduction.texte("COMMON_RM_ETATS_TEXT"), bonus_statuts_resistance)
	_ajouter_modificateur(morceaux, "DIS", bonus_dissimulation)
	_ajouter_modificateur(morceaux, "MAG", bonus_magie)
	_ajouter_modificateur(morceaux, "MDF", bonus_mdf)
	for type_degat in bonus_resistances:
		_ajouter_modificateur(morceaux, Traduction.texte("OBJET_BONUS_TEXTE_TEXT_RES") + GameConstants.get_nom_type_degats(type_degat), bonus_resistances[type_degat])
	for type_degat in bonus_reductions:
		_ajouter_modificateur(morceaux, Traduction.texte("OBJET_BONUS_TEXTE_TEXT_RED") + GameConstants.get_nom_type_degats(type_degat), bonus_reductions[type_degat])
	# L'ÉTAT QUE L'OBJET DONNE À QUI LE PORTE (voir statut_porte) : il s'annonce comme les autres lignes,
	# mais sans signe — ce n'est pas un bonus chiffré, c'est un état qui agit tout seul.
	if not statut_porte.is_empty():
		var force := statut_porte_valeur.strip_edges()
		morceaux.append("%s%s" % [
			Statuts.get_nom(statut_porte), "" if force.is_empty() else " " + force,
		])
	return ", ".join(morceaux)


func _ajouter_modificateur(morceaux: PackedStringArray, libelle: String, valeur: int) -> void:
	if valeur != 0:
		morceaux.append("%s %s" % [libelle, GameConstants.formater_modificateur(valeur)])


## Les CLASSES QUI PEUVENT PORTER CET OBJET, GROUPE COMPRIS :
##   • groupe ALL (le défaut) ⇒ la liste écrite, telle quelle (ou ALL = tout le monde) ;
##   • sinon ⇒ l'INTERSECTION : la classe doit être DANS le groupe ET dans la liste écrite.
func get_classes_autorisees_effectives() -> Array[GameConstants.Classes]:
	if restriction_groupe == GameConstants.GroupeRestriction.ALL:
		return classes_autorisees.duplicate()
	var effectives: Array[GameConstants.Classes] = []
	for classe in GameConstants.get_classes_du_groupe(restriction_groupe):
		var id_classe := classe as GameConstants.Classes
		if classes_autorisees.is_empty() \
				or GameConstants.Classes.ALL in classes_autorisees \
				or classes_autorisees.has(id_classe):
			effectives.append(id_classe)
	return effectives


## Ce personnage peut-il porter cet objet ? La question est posée ici, pour tous les chemins : le GROUPE
## de classes, la classe, la race, l'alignement, puis les prérequis de caractéristiques.
## Rend "" quand c'est PERMIS, sinon la RAISON en une phrase — la convention du projet pour un geste
## interdit (voir GameState.raison_de_ne_pas_retirer).
func raison_de_ne_pas_porter(entite: FicheEntite) -> String:
	if entite == null:
		return Traduction.texte("COMMON_PERSONNAGE_INCONNU_TEXT")
	if not GameConstants.groupe_autorise_classe(restriction_groupe, entite.classe):
		return Traduction.texte("OBJET_RAISON_DE_NE_PAS_PORTER_TEXT_RESERVE_FAIT") % [
			get_nom_affiche(), GameConstants.get_nom_groupe(restriction_groupe).to_lower(), entite.nom
		]
	if not classes_autorisees.is_empty() and not (GameConstants.Classes.ALL in classes_autorisees):
		if not classes_autorisees.has(entite.classe):
			return Traduction.texte("OBJET_RAISON_DE_NE_PAS_PORTER_TEXT_3") % [
				get_nom_affiche(), entite.nom
			]
	if not races_autorisees.is_empty() and not (GameConstants.Races.ALL in races_autorisees):
		if not races_autorisees.has(entite.race):
			return Traduction.texte("OBJET_RAISON_DE_NE_PAS_PORTER_TEXT_4") % [
				get_nom_affiche(), entite.nom
			]
	if not alignements_autorises.is_empty() and not (GameConstants.Alignements.ALL in alignements_autorises):
		if not alignements_autorises.has(entite.alignement):
			return Traduction.texte("OBJET_RAISON_DE_NE_PAS_PORTER_TEXT_RESERVE_CERTAINS") % [
				get_nom_affiche(), entite.nom
			]
	var manque := _premier_pre_requis_manquant(entite)
	if not manque.is_empty():
		return Traduction.texte("OBJET_RAISON_DE_NE_PAS_PORTER_TEXT_EMPTY") % [get_nom_affiche(), manque]
	return ""


## Les PRÉREQUIS se lisent dans l'ordre du champ `stats_requirements` : FOR, DEX, CON, INT, SAG, CHANCE,
## puis NIVEAU (la 7e case, comparée à `FicheEntite.level`). Le premier qui manque est nommé.
func _premier_pre_requis_manquant(entite: FicheEntite) -> String:
	var cles := ["force", "dexterite", "constitution", "intelligence", "sagesse", "chance"]
	for index in range(mini(cles.size(), stats_requirements.size())):
		var minimum := int(stats_requirements[index])
		if minimum <= 0:
			continue
		var valeur := entite.get_stat_totale(str(cles[index]))
		if valeur < minimum:
			return Traduction.texte("OBJET_PREMIER_PRE_REQUIS_MANQUANT_TEXT") % [
				minimum, GameConstants.get_nom_caracteristique(str(cles[index])), valeur
			]
	if stats_requirements.size() > cles.size():
		var niveau_minimum := int(stats_requirements[cles.size()])
		if niveau_minimum > 0 and entite.level < niveau_minimum:
			return Traduction.texte("OBJET_PREMIER_PRE_REQUIS_MANQUANT_TEXT") % [
				niveau_minimum, Traduction.texte("COMMON_NIVEAU_TEXT"), entite.level
			]
	return ""


## La PÉNALITÉ D'ARMURE, mise en forme pour une info-bulle (« Pénalité d'armure −2 »). Vide à zéro.
func get_penalite_texte() -> String:
	if penalite_armure == 0:
		return ""
	return Traduction.texte("OBJET_PENALITE_TEXTE_TEXT") % GameConstants.formater_modificateur(-abs(penalite_armure))


## Conditions d'utilisation mises en forme (classes, races, alignements, prérequis).
## Vide si l'objet n'a aucune restriction.
func get_restrictions_texte() -> String:
	var morceaux := PackedStringArray()

	# Le GROUPE d'abord : c'est la restriction la plus courte à lire, celle qu'un objet du commerce écrit
	# en un mot.
	if restriction_groupe != GameConstants.GroupeRestriction.ALL:
		morceaux.append(GameConstants.get_nom_groupe(restriction_groupe))
	if not classes_autorisees.is_empty() and not (GameConstants.Classes.ALL in classes_autorisees):
		var noms := PackedStringArray()
		for classe in classes_autorisees:
			noms.append(DefinitionsPersonnage.nom_de_classe(classe))
		morceaux.append(Traduction.texte("OBJET_RESTRICTIONS_TEXTE_TEXT_CLASSES") + ", ".join(noms))

	if not races_autorisees.is_empty() and not (GameConstants.Races.ALL in races_autorisees):
		var noms := PackedStringArray()
		for race in races_autorisees:
			noms.append(DefinitionsPersonnage.nom_de_race(race))
		morceaux.append(Traduction.texte("OBJET_RESTRICTIONS_TEXTE_TEXT_RACES") + ", ".join(noms))

	if not alignements_autorises.is_empty() and not (GameConstants.Alignements.ALL in alignements_autorises):
		var noms := PackedStringArray()
		for alignement in alignements_autorises:
			noms.append(GameConstants.get_nom_alignement(alignement))
		morceaux.append(Traduction.texte("OBJET_RESTRICTIONS_TEXTE_TEXT_ALIGNEMENTS") + ", ".join(noms))

	# stats_requirements = [STR, DEX, CON, INT, SAG, CHA, NIVEAU]
	var noms_prerequis := ["FOR", "DEX", "CON", "INT", "SAG", "CHA", Traduction.texte("OBJET_RESTRICTIONS_TEXTE_TEXT_NIV")]
	for i in range(mini(stats_requirements.size(), noms_prerequis.size())):
		if stats_requirements[i] > 0:
			morceaux.append(Traduction.texte("OBJET_RESTRICTIONS_TEXTE_TEXT_MIN") % [noms_prerequis[i], stats_requirements[i]])

	return "   ".join(morceaux)

## Simule le jet de dés de l'objet (ex: dégâts d'une épée ou soin d'une potion)
func lancer_effet() -> int:
	var total = DiceUtils.get_value(effet_value)
	return total

## La règle du port d'un objet est `raison_de_ne_pas_porter` (voir plus haut dans ce fichier), et elle seule :
## elle prend la fiche du personnage et dit pourquoi elle refuse. Il n'existe pas de version sans personnage,
## un écran a toujours la fiche sous la main.
