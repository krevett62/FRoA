@tool
class_name DefinitionClasse
extends Resource


## ⭐⭐⭐⭐⭐ LES MENUS QUE CETTE DÉFINITION PROPOSE À L'ÉDITEUR, CALCULÉS DEPUIS LEUR CATALOGUE (25 déc. 2026).
##
## ⚠️⚠️ ELLE EST `@tool` POUR CELA, ET RIEN D'AUTRE : l'inspecteur de Godot ne construit pas d'instance d'un script qui
## ne l'est pas, donc il n'appellerait jamais cette fonction — et sans elle, les champs ci-dessous n'auraient AUCUN
## menu, leurs listes n'étant plus recopiées. ⭐ L'auteur a mesuré que ça marche (« Le @tool fonctionne! »), après
## l'essai fait sur `EffetCapacite`, et a demandé de généraliser.
##
## ⭐ QUATRE CHAMPS, QUATRE CATALOGUES (25 déc. 2026) : les TYPES de son bonus de sauvegarde (les mots du moteur PLUS les
## états écrits, réunis par `Statuts.get_vocabulaire_du_bonus_de_sauvegarde`), les FAMILLES D'ARMES qu'elle sait manier
## (`GameConstants.CATEGORIES_D20`), les COMPÉTENCES qu'elle enseigne (`GameConstants.get_ids_des_competences`) et les DONS
## qu'elle propose.
##
## ⚠️⚠️ LE MENU DES DONS SE LIT SUR `CatalogueCapacites`, QUI EST CE QUE LE JEU LIT LUI-MÊME quand `dons_disponibles` est
## vide (voir `FicheEntite.get_candidats_choix`). Proposer autre chose écrirait des identifiants que la montée de niveau ne
## saurait pas résoudre : ⚠️ les « signes de chance » de d20, rangés dans `Resources/Feats`, ne sont PAS dans ce catalogue
## (mesuré le 25 déc. 2026 : il ne fouille que `Resources/Powers`, et il n'y a aujourd'hui AUCUN don dedans).
## ⚠️ Ce catalogue se charge en entier la première fois qu'on demande ses dons (219 fiches, 261 ms mesurés) — une fois par
## processus, puis il est gardé.
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		# ⭐⭐⭐ LA CROISSANCE DU DD DE CETTE CLASSE EST UNE FORMULE (5 janv. 2027) : le menu propose les règles
		# connues, et le champ reste OUVERT — la règle d'une édition qui n'existe pas encore s'y écrit quand
		# même (voir MenusDeLInspecteur).
		"scaling_dd":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CROISSANCES_DE_DD)
		"terme_attaque":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.TERMES_D_ATTAQUE)
		"bonus_sauvegarde_contre":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_vocabulaire_du_bonus_de_sauvegarde())
		"armes_maitrisees":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CATEGORIES_D20)
		"competences", "competences_de_classe":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_ids_des_competences())
		"dons_disponibles":
			MenusDeLInspecteur.completer_le_menu(propriete, _les_identifiants_des_dons())
		# ⭐⭐⭐⭐⭐ LES CLÉS D'UN DICTIONNAIRE, NOMMÉES PAR LEUR CATALOGUE (25 déc. 2026) : les caractéristiques viennent du
		# SYSTÈME de la classe — la même liste que celle de ses points à répartir —, et les trois jets de sauvegarde de
		# `GameConstants.SAUVEGARDES`. ⚠️ Une clé fausse y était SILENCIEUSE : « viguer » ne maîtrisait rien et « volontee »
		# ne recevait aucun bonus, sans un mot nulle part.
		"points_de_depart", "exigences", "modificateurs_stats":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_stats_du_systeme(int(systeme)))
		"sauvegardes", "sauvegardes_maitrisees":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.SAUVEGARDES)
		# ⭐ LES DEUX DICTIONNAIRES D'USAGES parlent des capacités QUE CETTE CLASSE ACCORDE (`capacites`), pas des 219 du
		# catalogue : c'est la même idée que pour une créature (voir `FicheEntite`).
		"usages_depart", "croissance_usages":
			MenusDeLInspecteur.completer_le_menu(propriete, _mes_capacites())
		# ⭐⭐⭐⭐⭐ `modificateurs_stats`, `competences` ET `sauvegardes` ONT MAINTENANT UN MENU DE CLÉS (25 déc. 2026), et
		# c'est POSSIBLE parce qu'ils sont DEMI-TYPÉS : `Dictionary[String, Variant]` annonce ses clés — donc une faute y
		# est impossible — et laisse ses VALEURS libres, donc l'inspecteur accepte toujours une formule ou une table.
		# ⭐ C'est la demande de l'auteur (« peut-on avoir des dictionnaires avec uniquement un type sur la clé ou la valeur
		# et l'autre en libre ? ») : oui — et c'est même la seule façon d'avoir le menu SANS interdire les formules.


## LES IDENTIFIANTS DES DONS DU SYSTÈME DE CETTE CLASSE, tels que le catalogue des capacités les connaît — le pool exact
## dans lequel la montée de niveau puise quand `dons_disponibles` est vide. Vide aujourd'hui (aucun don dans ce catalogue) :
## `MenusDeLInspecteur` ne touche alors à RIEN, et la liste de choix d'une classe reste celle qu'elle écrit.
func _les_identifiants_des_dons() -> Array[String]:
	var ids: Array[String] = []
	for capacite in CatalogueCapacites.get_par_categorie("Don", int(systeme)):
		ids.append(capacite.id)
	return ids


## LES IDENTIFIANTS DES CAPACITÉS QUE CETTE CLASSE ACCORDE, quel que soit le niveau où elle les donne : `capacites` est un
## `{ niveau: [identifiants] }`, et le menu d'un usage ou d'une croissance d'usages n'a pas à savoir à quel niveau le
## pouvoir arrive — il veut la liste des siens. ⚠️ ON APLATIT D'ABORD, ON DÉDOUBLONNE ENSUITE : un pouvoir accordé au
## niveau 1 ET au niveau 3 était proposé deux fois (mesuré le 25 déc. 2026), ce qui laisserait croire à deux pouvoirs.
func _mes_capacites() -> Array[String]:
	var toutes: Array = []
	for niveau in capacites:
		var liste: Variant = capacites[niveau]
		if liste is Array:
			toutes.append_array(liste)
	return MenusDeLInspecteur.identifiants_des_capacites(toutes)

## Définition d'une classe, côté MOTEUR : dé de vie, progressions (attaque, sauvegardes,
## mana, SP, emplacements de sorts), capacités apprises et règles de montée de niveau.
##
## ⭐ C'EST ELLE QUI DÉCIDE DE CE QU'ELLE FAIT : son style de magie (mana, emplacements, mixte), sa
## mémorisation, ses réserves et son plafond de niveau. Les tables sont construites EN CODE
## (Engine/fiches/definitions_personnage.gd) comme DÉFAUT, et un fichier de `Resources/Classes` REMPLACE
## cette construction pour le même identifiant : c'est donc le .tres qui fait foi dès qu'il existe.
##
## Convention des tables : index 0 = niveau 1 du personnage. Les tableaux courts sont
## tolérés (clampés), donc une classe peut ne définir que ses premiers niveaux.

const NIVEAUX_MAX: int = 10
const NIVEAUX_SORTS: int = 9


## --- Identité ---
@export var id: GameConstants.Classes = GameConstants.Classes.ALL
## Le nom de la classe, tel que le joueur le lit (création de personnage, fiche, écrans).
@export var nom: String = "Aventurier"
## ⭐ L'ABRÉVIATION DU NOM (trois lettres), pour les tableaux d'écran où la place est comptée :
## « Gue N1 » plutôt que « Guerrier · niveau 1 ». VIDE = c'est le code qui décide (voir
## GameConstants.get_abrege_classe) : une classe qui ne dit rien s'affiche quand même, donc les
## classes déjà écrites n'ont rien à changer.
@export var abrege: String = ""
## Le dé de vie de la classe (« 1d8 ») : ce qu'un niveau lui rapporte de PV.
@export var de_vie: String = "1d8"
## ⭐⭐⭐ LES VALEURS DE DÉPART DES CARACTÉRISTIQUES (21 déc. 2026, demande de l'auteur : « j'aurais besoin de définir
## une valeur de départ pour les stats sous forme 1dX+Y qu'on sait déjà lire grâce à nos DiceUtils »).
##
## ⭐ FORME : `{ String: String }` — la clé est une caractéristique du MOTEUR (« force », « dexterite », « agilite »,
## « constitution », « intelligence », « mental », et « chance » qui n'existe qu'en d20), la valeur une FORMULE lue
## par DiceUtils : « 1d6+4 », ou un simple nombre (« 7 »), les deux passant par le même lecteur.
##
## ⚠️⚠️ VIDE VEUT DIRE « RIEN DE PLUS QUE LA BASE », ET C'EST LA PROMESSE DE CE CHAMP : une classe qui n'écrit rien
## se construit exactement comme avant — `GameConstants.get_base_sans_repartition(systeme)` partout, puis les
## modificateurs de la race et son propre profil. AUCUNE classe existante ne change d'un point.
##
## ⚠️ CE QU'ELLE REMPLACE EST LA BASE, PAS LE RESTE : la race et `modificateurs_stats` s'ajoutent TOUJOURS
## par-dessus, comme avant. Une classe du mode stratégique, qui donne tout d'un coup, laisse donc son profil vide.
##
## ⚠️⚠️ UN DÉ SE RELANCE À CHAQUE LECTURE (la règle est écrite plus bas, pour les formules de progression) : ces
## formules doivent donc être tirées UNE FOIS, à la naissance du personnage — c'est `rouler_les_points_de_depart`
## qui s'en charge, et qui dit aussi ce qu'on fait d'une clé mal écrite.
@export var points_de_depart: Dictionary[String, String] = {}
## 0 = pas de plafond. ⚠️ C'est CE champ qui décide : une race peut écrire le sien
## (DefinitionRace.niveau_max), et quand les deux existent c'est le plus bas qui s'applique — mais
## aucun réglage de partie n'en impose.
@export var niveau_max: int = 0
## ⭐⭐⭐⭐⭐ LE BONUS DE SAUVEGARDE CONTRE CERTAINS TYPES, EN UN SEUL DICTIONNAIRE (21 déc. 2026 pour le champ, 25 déc.
## 2026 pour sa FORME — demande de l'auteur : « on est actuellement sur 2 variables dans les races/classes et il faut
## passer ça sur une seule en dictionnaire (on peut très bien avoir un bonus sur un type et un malus sur un autre) »).
## La classe peut donc dire « +2 contre la peur » ou « +2 contre les sorts » sans qu'un don ni un objet s'en mêle :
## c'est un trait de CLASSE, lu au moment du jet comme celui d'un objet (voir `ReglesD20.bonus_de_sauvegarde_contre`).
##
## FORME : `{ String: int }` — la clé est le type VISÉ, la valeur son MONTANT, SIGNE COMPRIS. « +2 contre la peur, -1
## contre le feu » s'écrit donc `{ "fear": 2, "feu": -1 }` dans ce seul champ, ce que l'ancien couple (un montant unique
## pour toute une liste de types) ne savait pas faire.
##
## ⭐⭐⭐⭐⭐ LES CLÉS PARLENT LA MÊME LANGUE QUE LES EFFETS (voir `EffetCapacite.types_vises`) : les identifiants d'ÉTATS
## du catalogue (« poison », « fear »), les types de dégâts (« feu », « froid ») et les mots libres (« spell »,
## « objet »…). ⚠️ ET LA CLÉ `tout` (`GameConstants.MOT_DE_TOUS_LES_TYPES`) veut dire « contre TOUTES les sauvegardes » :
## c'est l'héritière de l'ancienne liste vide, et elle est proposée comme les autres.
##
## ⚠️⚠️ LE MENU SE CALCULE DEPUIS LE CATALOGUE (25 déc. 2026) : c'est `Statuts.get_vocabulaire_du_bonus_de_sauvegarde()`
## qui dit les clés, et cette définition le lui demande dans son `_validate_property` (voir `MenusDeLInspecteur`). Plus
## aucune recopie : un ÉTAT NOUVEAU apparaît dans les menus tout seul, et un mot hors menu se range quand même.
##
## ⚠️ UN DICTIONNAIRE VIDE VEUT DIRE « LA CLASSE NE DIT RIEN » (l'ancien montant à 0), et aucune classe du catalogue ne
## le remplit aujourd'hui : rien ne change d'un point en jeu. Lu par `FicheEntite.get_bonus_de_sauvegarde_contre`, jugé
## par `ReglesD20.le_bonus_contre_types`, et S'ADDITIONNE à ceux de la race et des objets.
@export var bonus_sauvegarde_contre: Dictionary[String, int] = {}

## --- Déplacement ---
## ⭐⭐⭐ CE QUE CETTE CLASSE AJOUTE AU PAS DE SES MEMBRES (21 déc. 2026, demande de l'auteur : « aux définitions de
## classe tu ajoute un modificateur_déplacement (ce sera utile pour certaines classes en mode srpg) »).
##
## ⚠️⚠️ IL S'AJOUTE À LA BASE DE LA RACE (`DefinitionRace.deplacement_base`, 6 par défaut) et AVANT ce que les objets et
## les effets y mettent — la somme est faite à UN seul endroit, `FicheEntite.get_vitesse_cases_totale`, et c'est le seul
## chiffre que le plateau lit (`ReglesTactiques.points_de_mouvement`).
##
## ⚠️ IL PEUT ÊTRE NÉGATIF : une classe lourde, un chevalier en plaques, se déplace moins vite que les autres — et c'est
## bien là son intérêt en SRPG, où le pas décide des portées et des engagements.
##
## ⚠️ LU EN DIRECT sur la définition de la classe, jamais recopié sur la fiche : retoucher ce fichier profite aux
## personnages déjà créés, comme les immunités d'une race.
@export var modificateur_deplacement: int = 0

## --- Magie ---
## Comment cette classe paie ses capacités (voir GameConstants.StyleMagie).
@export var style_magie: GameConstants.StyleMagie = GameConstants.StyleMagie.MANA
## Doit-elle préparer ses sorts (voir FicheEntite.memoriser) ?
@export var memorisation_requise: bool = false
## ⭐⭐⭐ LA CLASSE CONNAÎT TOUTE SA LISTE (règle de l'auteur, 9 déc. 2026) : « on a également des classes
## qui ont accès à tous les sorts de leur liste dont ils ont les slots correspondants — ils n'apprennent
## pas, ils ne choisissent pas à chaque niveau : dès qu'ils ont les slots N2, ils ont tous les N2 de leur
## liste ». Vraie : la fiche se remplit toute seule (voir FicheEntite.appliquer_sorts_de_liste) et
## `choix_sorts` ne lui ouvre AUCUN choix. Fausse (le défaut) : elle apprend sort par sort, comme un mage
## qui remplit son grimoire.
@export var connait_toute_sa_liste: bool = false
## ⭐⭐ …ET ELLE PEUT ENRICHIR SON GRIMOIRE (même demande) : c'est ce drapeau qui autorise la classe à
## ajouter un sort à son grimoire grâce à un OBJET — le parchemin qu'on recopie (voir
## FicheItem.sorts_recopiables). Fausse (le défaut) : les sorts de la classe ne s'acquièrent que par ses
## propres choix, et un objet ne lui apprend rien.
@export var peut_enrichir_son_grimoire: bool = false

## --- L'attaque sournoise (voir Discretion) ---
## ⭐⭐⭐ CE QU'UNE CLASSE AJOUTE AUX DÉGÂTS D'UN COUP PORTÉ DEPUIS LA CACHETTE (décision de l'auteur,
## 8 déc. 2026 : « la classe en base, et la classe doit pouvoir la faire progresser »). C'est une
## FORMULE — « utiliser une String pour Get_value et non un int » — et le mot `niveau` y est remplacé
## par le niveau du personnage avant évaluation, donc elle PROGRESSE : « 1d6 », « 2+niveau »,
## « niveau/2 » (voir Discretion.get_attaque_sournoise).
## ⚠️ VIDE = cette classe n'en a pas ; la fiche du personnage peut toujours ajouter la sienne
## (`FicheEntite.attaque_sournoise`), et les deux s'additionnent.
@export var attaque_sournoise: String = ""

## --- Progressions (index 0 = niveau 1) ---
## ⭐⭐⭐ UNE PROGRESSION PEUT S'ÉCRIRE DE DEUX FAÇONS (demande de l'auteur, 8 déc. 2026 : « les tables
## de progression peuvent être remplacées par des formules avec le niveau … si on les lit dans les tables
## c'est top ») : la TABLE habituelle, ou une FORMULE qui cite `niveau` — « 2+niveau/4 », « niveau*2 »,
## « 1d6+niveau ». Les deux passent par le MÊME lecteur (`_valeur`, via
## `Formules.valeur_de_progression`), donc une classe existante ne change RIEN à ses tableaux : elle peut
## en convertir une seule, quand elle veut, et garder les autres.
## C'est ce qui permet une courbe impossible à tabuler proprement : non linéaire sur les premiers
## niveaux, linéaire ensuite.
## ⚠️ Un DÉ dans une formule se relance à CHAQUE lecture : parfait pour ce qui se GAGNE (« +1d4 par
## niveau », voir get_gain_mp), faux pour un TOTAL qu'on relit dix fois dans le même écran.
## ⚠️ Les quatre progressions d'un coup : `attaque`, `attaques`, `mana`, `sp` — plus chaque valeur de
## `sauvegardes`. ⚠️ `emplacements` a son propre lecteur (`_motif_du_niveau`, voir `get_emplacements`),
## mais c'est le même moteur de formules qui l'évalue.
##
## ⭐⭐⭐⭐⭐ `attaque` EST LA PROGRESSION D'ATTAQUE DE LA CLASSE, ET ELLE EST VIDE PAR DÉFAUT (5 janv. 2027).
## C'est elle que lit la 3e ÉDITION (`FicheEntite.get_terme_edition`), et elle accepte une TABLE comme une
## FORMULE — « niveau » pour le combattant, « niveau * 3 / 4 » pour le clerc, « niveau / 2 » pour le magicien
## (voir GameConstants.PROGRESSIONS_D_ATTAQUE_3E, dont le menu propose les trois).
##
## ⚠️⚠️ VIDE, ET NON LA TABLE DU BONUS DE MAÎTRISE : ce défaut était `[2, 2, 2, 2, 3, …]`, la table de la 5e.
## Elle ne servait à personne — les cinq classes du projet portent `[]` (mesuré le 5 janv. 2027) —, mais depuis
## que ce champ est LU par le terme d'attaque (voir `terme_attaque` juste après), une classe qui ne déclarait
## rien gagnait +2 dès le niveau 1 : la règle promet exactement le contraire (« une classe qui ne déclare rien
## ne gagne rien »). ⭐ Le défaut vide dit cela, sans un mot.
@export var attaque: Variant = []

## ⭐⭐⭐⭐⭐ CE QUE L'ÉDITION AJOUTE À L'ATTAQUE — LE TERME, EN DONNÉE, COMME LA CROISSANCE DU DD (5 janv. 2027,
## décision de l'auteur : « j'aurais plutôt posé le terme_attaque_edition comme on a fait pour le scaling_DD
## (sur la definition de classe ET la ficheEntite) avec un défaut à "" […] plutôt que d'avoir les termes
## enregistrés dans constant.gd avec des calculs compliqués, faire comme le DD »).
##
## L'ATTAQUE SE LIT PARTOUT DE LA MÊME FAÇON : le TERME (ce champ, ou celui de la FICHE, qui l'emporte) PLUS la
## TABLE de la classe (`attaque` ci-dessus). Ce que chaque édition y écrit :
##
##   • 3e : RIEN — le vide vaut 0, et c'est la TABLE qui parle, elle seule ;
##   • 4e : « niveau / 2 » ;
##   • 5e : le bonus de maîtrise (« 2 + (niveau - 1) / 4 », la constante du DD).
##
## ⚠️ AUCUNE DES DEUX MOITIÉS N'EST UN CALCUL DU MOTEUR : le code ne sait plus quelle édition ajoute quoi, il lit
## ce qu'on lui donne. C'est ce qui permet à une classe de dire « +1 de plus que les autres » sans qu'un seul
## fichier de moteur ne bouge.
## ⚠️ VIDE PAR DÉFAUT, donc rien ne change pour qui n'écrit rien — et c'est LE cas de toutes les classes de 3e,
## où seule la table doit parler. Le menu propose les formules connues (`GameConstants.TERMES_D_ATTAQUE`) sans
## jamais enfermer le champ.
@export var terme_attaque: String = ""
## Combien de coups porte une action « attaquer avec une arme », index 0 = niveau 1.
## Un combattant en gagne une deuxième en cours de carrière, un lanceur jamais : voir
## combat.gd (executer_et_annoncer_salve) et FicheEntite.get_nb_attaques().
@export var attaques: Variant = [1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1]
## Jets de sauvegarde : { "vigueur": [...], "reflexe": [...], "volonte": [...] }
##
## ⭐ FORME : `{ String: Array|String }`
##    • CLÉ — le nom de la sauvegarde : « vigueur », « reflexe » ou « volonte » (le vocabulaire de
##      `GameConstants.TypeSauvegarde`, en minuscules).
##    • VALEUR — la SUITE des valeurs de cette sauvegarde : un `Array` dont l'index 0 est le
##      NIVEAU 1 (même convention que `attaque` et `attaques` ci-dessus) — ou une FORMULE citant
##      `niveau` (« 2+niveau/4 »). Les deux voisinent sans problème : une sauvegarde peut passer en
##      formule et ses deux voisines rester des tables.
##    • Exemple : `{ "vigueur": [2, 3, 4], "reflexe": "niveau/4", "volonte": [0, 0, 0] }`
## ⭐⭐⭐⭐⭐ CLÉS TYPÉES, VALEURS LIBRES (25 déc. 2026, demande de l'auteur) : `get_sauvegarde` lit chaque valeur par
## `valeur_de(...)` — une TABLE par niveau ou une FORMULE —, donc les VALEURS restent libres ; mais les CLÉS sont les trois
## jets de sauvegarde, et une faute y était SILENCIEUSE (« viguer » ne maîtrisait rien, « volontee » ne recevait aucun
## bonus, sans un mot nulle part). Elles ont leur menu, et `GameConstants.SAUVEGARDES` est le seul endroit qui les nomme.
@export var sauvegardes: Dictionary[String, Variant] = {}
## Réserves utilisées quand les capacités coûtent MP / SP : `mana` porte la MAGIE (les MP) et `sp`
## l'ENDURANCE (les SP, que les écrans appellent « stamina »).
##
## ⚠️ Le SP s'appelait `vigueur` — le même mot que la SAUVEGARDE de Vigueur, qui vit dans
## `sauvegardes["vigueur"]` et vaut mieux que Constitution (voir FicheEntite.vigueur) : deux choses
## différentes sous un seul nom, d'où le changement. Ailleurs dans le moteur, le SP s'appelle déjà
## ainsi (`sp_depart`, `de_sp`, `FicheEntite.sp_max`, `EffectTarget.SP`).
##
## ⭐ FORME : `Array|String`
##    • la SUITE des valeurs par niveau de personnage (index 0 = NIVEAU 1), comme `attaque` :
##      `[0, 4, 9, 15]`. ⚠️ C'est la VALEUR TOTALE de la réserve à ce niveau, pas ce qu'elle gagne :
##      c'est `get_gain_mp` / `get_gain_sp` qui font l'écart entre deux niveaux ;
##    • ou une FORMULE citant `niveau` (« 4+niveau*2 »), lue par le même lecteur que les progressions ;
##    • VIDE (le défaut) = pas de table : la réserve ne monte alors que par son DÉ (`de_mp` / `de_sp`)
##      et par la croissance, et elle n'existe pas au niveau 1.
##    • Exemple : `[0, 4, 9, 15]` ou `"niveau*niveau+3"`
@export var mana: Variant = []
## La table des SP (l'endurance) par niveau de personnage — les mêmes DEUX formes que `mana` juste au-dessus.
@export var sp: Variant = []
## Emplacements de sorts. DEUX FORMES s'écrivent dans ce même champ, et c'est la PREMIÈRE ENTRÉE qui
## les sépare (voir get_emplacements) :
##
## ⭐ FORME A — une LIGNE par NIVEAU DE PERSONNAGE, chaque ligne portant les neuf nombres :
##    `[ [0,0,0,0,0,0,0,0,0], [2,0,0,0,0,0,0,0,0], … ]` (index 0 = niveau 1 du personnage).
##    • Exemple : `[ [2,0,0], [3,0,0], [3,2,0] ]` = « niveau 1 : deux sorts de niveau 1 ;
##      niveau 3 : trois de niveau 1 et deux de niveau 2 ».
##
## ⭐ FORME B (8 déc. 2026, celle du mage et du clerc) — une ENTRÉE par NIVEAU DE SORT, chacune une
## RÈGLE lue au niveau du PERSONNAGE : un ENTIER, un MOTIF `{debut, depart, tous_les, max}`, ou une
## FORMULE citant `niveau` (voir _motif_du_niveau). C'est de loin la plus courte à écrire :
##    • Exemple : `[ "min(5, max(0, 2+niveau))", "min(5, max(0, (niveau-1)/2))" ]` = « les
##      emplacements de niveau 1 suivent 2+niveau, plafonnés à 5 ; ceux de niveau 2 arrivent un
##      niveau plus tard, à un tous les deux niveaux, plafonnés à 5 ».
##    ⭐⭐⭐⭐⭐ IL N'Y A PLUS DE SECOND CHAMP POUR LA FORMULE (5 janv. 2027, demande de l'auteur :
##    « emplacements_formule dans la definition de classe peut aussi disparaître, on peut utiliser
##    des formules déjà dans emplacements ») : LA FORME B EST la façon d'écrire une formule, et elle
##    tient dans CE champ. L'ancien `emplacements_formule` est supprimé — aucune donnée ne s'en
##    servait (mesuré), et son repli lisait déjà le même `_motif_du_niveau`.
##    ⚠️ LE MOTIF tient en quatre clés : `{ "debut": 5, "depart": 1, "tous_les": 2, "max": 3 }` = « les
##    emplacements de ce niveau de sort arrivent au niveau 5, on en a 1 tout de suite, puis un de plus
##    tous les deux niveaux, sans jamais dépasser 3 ». Et un motif s'écrit AUSSI en formule maintenant
##    que le moteur a le PLANCHER et le PLAFOND : `"min(3, max(0, (niveau-3)/2))"` dit la même chose
##    (la division tronque vers zéro, d'où le 3 et non le 5).
##
## ⚠️ La division TRONQUE VERS ZÉRO (comme le `Fix()` du classeur) : `(5-5)/2` vaut 0, et
## `(4-5)/2` vaut 0 lui aussi — d'où les décalages des formules ci-dessus.
@export var emplacements: Array = []

## ⭐⭐⭐⭐⭐ LES EMPLACEMENTS BONUS DE LA CARACTÉRISTIQUE D'INCANTATION — LA FORMULE EST LA VÔTRE (7 janv. 2027 : « il
## faut changer le type de variable … car j'aimerais pouvoir personnaliser la formule »).
##
## LA FORMULE DE RÉFÉRENCE, celle de l'auteur :
##     max(0, (4 + mod_incantation - niveau_slot) / 4)
##
## LES TROIS MOTS QU'ELLE PEUT CITER, et il n'y en a pas d'autres ici :
##   • `mod_incantation` — le MODIFICATEUR de la caractéristique d'incantation du lanceur ;
##   • `niveau_slot`     — le NIVEAU DU SORT dont on compte les emplacements (1 à 9) ;
##   • `niveau`          — le niveau du PERSONNAGE, le sens habituel du projet (et les mots de caractéristiques,
##     `MOD_INT` compris, sont là aussi — voir `Formules`).
## Le reste est le vocabulaire du moteur : `min`/`max`, parenthèses, `+ - * /` (division ENTIÈRE, tronquée vers zéro).
##
## CE QUE CETTE FORMULE DONNE, vérifié (ce sont ses exemples) :
##     +1 → 1 emplacement de niveau 1, rien au-delà
##     +5 → 2 de niveau 1, puis 1 pour les niveaux 2 à 5
##     +9 → 3 de niveau 1, 2 pour les niveaux 2 à 5, 1 pour les niveaux 6 à 9
##
## ⚠️⚠️ UNE FORMULE VIDE EST LA RÈGLE ÉTEINTE : c'est l'option, et elle s'allume CLASSE PAR CLASSE (ou par voie).
## ET LES TROIS GARDE-FOUS, tous dans `FicheEntite.get_bonus_d_emplacements`, qui est la SEULE porte :
##   • IL FAUT DÉJÀ AU MOINS UN EMPLACEMENT de ce niveau (règle de l'auteur : « ces slots bonus requièrent que le
##     personnage en ait déjà acquis au moins 1 du niveau équivalent ») — une classe sans table d'emplacements, comme le
##     guerrier, n'en reçoit donc aucun ;
##   • une CARACTÉRISTIQUE D'INCANTATION doit être écrite : sans elle, `mod_incantation` n'existe pas ;
##   • LE RÉSULTAT EST PLAFONNÉ À ZÉRO par la fiche (`maxi(0, …)`), donc un modificateur négatif n'en donne aucun — la
##     formule de référence le dit déjà par son propre `max(0, …)`, et la fiche ne s'y fie pas pour autant.
##
## ⭐ LE BONUS EST LU EN DIRECT, jamais rangé dans la table : il suit le modificateur du moment, comme la Constitution
## suit les PV. Un personnage qui gagne un point de caractéristique — ou un anneau — voit ses emplacements bonus
## bouger sans qu'aucune donnée ne soit réécrite. Voir `Tests/test_emplacements_bonus.gd` (l'essai) et
## `Tests/vue_emplacements_bonus.tscn` (l'écran).
@export var formule_des_emplacements_bonus: String = ""
## --- Compétences et système de règles ---
## Bonus de compétence que la classe apporte : { "perception": 1, "crochetage": 3, ... }.
## Ce sont les bonus lus par FicheEntite.get_bonus_competence() — le moteur ne connaît pas
## les champs, il demande le bonus. Un bonus peut être négatif.
##
## ⭐ FORME : `{ String: int|String }`
##    • CLÉ — l'identifiant de la compétence (`GameConstants.COMPETENCES` : « perception »,
##      « crochetage », « athletisme »…).
##    • VALEUR — le bonus : un int (peut être négatif), ou une FORMULE citant `niveau`.
##    • Exemple : `{ "perception": 1, "crochetage": "2+niveau/3" }`
##
## ⭐⭐ DEPUIS LE 8 DÉCEMBRE 2026, UNE FORMULE PROGRESSE POUR DE VRAI : la fiche relit ce champ À
## CHAQUE MONTÉE (voir FicheEntite.appliquer_competences_de_naissance, qui travaille par écart et se
## rejoue sans rien doubler). Un bonus écrit en nombre ne bouge donc jamais — l'écart est nul — et un
## bonus en formule suit le niveau, exactement comme les progressions.
## ⭐⭐⭐⭐⭐ CLÉS TYPÉES, VALEURS LIBRES, POUR LA MÊME RAISON QUE `modificateurs_stats` (25 déc. 2026) : `get_competence` lit
## chaque valeur par `valeur_de(...)`, donc un nombre OU une formule citant `niveau` — « niveau/2 » est une progression de
## compétence aussi légitime qu'un « 2 » écrit en clair. ⭐ Les CLÉS sont des compétences du catalogue : elles ont leur menu.
@export var competences: Dictionary[String, Variant] = {}
## ⭐ LA LISTE DES COMPÉTENCES DE LA CLASSE, par leur identifiant (voir GameConstants.COMPETENCES).
## C'est dedans que le joueur CHOISIT (4e et 5e) et c'est ce que la classe a le droit de monter
## (3e). Vide = la classe n'enseigne rien : elle ne touche alors qu'aux compétences que son
## archétype lui donne en bonus fixes.
@export var competences_de_classe: Array[String] = []
## ⭐ 3e ÉDITION : les POINTS de compétence que la classe reçoit à CHAQUE niveau (le premier
## niveau en donne quatre fois plus, comme le livre — voir FicheEntite.MULTIPLICATEUR_PREMIER_NIVEAU).
## 0 = la classe ne distribue rien, quel que soit son niveau.
@export var points_competences_par_niveau: int = 0
## ⭐ 4e ET 5e ÉDITIONS : le nombre de compétences que le joueur CHOISIT dans la liste
## ci-dessus, une fois pour toutes à la création. La 4e donne un « entraînement » (+5 fixe), la
## 5e un degré de maîtrise (la maîtrise de l'édition, ou son double en expertise) — c'est le même
## choix, seul le prix change. 0 = aucun choix.
@export var competences_maitrisables: int = 0
## ⭐ LA DEMI-MAÎTRISE : un TRAIT de classe, qui ne se choisit JAMAIS. Le barde connaît la moitié
## de la maîtrise sur tout ce qu'il ne maîtrise pas (les livres l'appellent « touche-à-tout »),
## dans sa liste de classe comme en dehors — voir FicheEntite.get_degre_competence, qui la lit ici.
@export var demi_maitrise: bool = false
## ⭐ LES EXPERTISES : combien la classe en laisse choisir, PAR NIVEAU — { 1: 1, 6: 1 } pour le
## voleur (une à la création, une seconde au niveau 6). Une expertise se choisit PARMI les
## compétences DÉJÀ maîtrisées et double la maîtrise (voir FicheEntite.get_terme_edition).
## Vide pour une classe qui n'en accorde aucune : la fiche n'offre alors aucune case d'expertise.
##
## ⭐ FORME : `{ int: int }`
##    • CLÉ — un NIVEAU de personnage (int).
##    • VALEUR — combien d'expertises ce niveau accorde (int).
##    • Exemple : `{ 1: 1, 6: 1 }` (le voleur : une à la création, une seconde au niveau 6)
## ⚠️ CLÉS ENTIÈRES : ce sont les NIVEAUX où la classe accorde une expertise (« au niveau 6, une de plus »), pas un nom.
@export var expertises: Dictionary[int, int] = {}
## Le système de règles avec lequel cette classe se joue : c'est celui du JEU
## (GameConstants.SYSTEME_DE_REGLES), et une définition d'un autre système ne doit pas être
## utilisée. Le champ est là pour que la ressource dise d'elle-même à quel jeu elle appartient.
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## ⭐ L'ÉDITION du d20 avec laquelle cette classe se joue (voir GameConstants.EditionD20). Elle
## décide de ce que le NIVEAU ajoute aux nombres : la 4e ajoute la moitié du niveau partout, la 5e
## n'ajoute le bonus de maîtrise qu'à l'attaque et à ce qui est maîtrisé, et la 3e ajoute les termes
## de ses sauvegardes et de son attaque — ce dernier s'écrit dans le champ `attaque` ci-dessous.
## ⚠️ Elle est RECOPIÉE sur la fiche à la création : c'est la fiche qui fait foi en jeu, pour
## qu'un personnage de 3e et un de 5e puissent se battre dans le même combat.
@export var edition: GameConstants.EditionD20 = GameConstants.EditionD20.EDITION_5
## ⭐⭐⭐⭐ LA PROGRESSION D'ATTAQUE DE LA 3e ÉDITION SE LIT DANS LE CHAMP `attaque` DE LA CLASSE (5 janv.
## 2027, décision de l'auteur : « progression_attaque_3e n'a même plus besoin d'exister »).
##
## Il n'y a donc PLUS de champ dédié ni d'énuméré : la classe écrit sa progression comme toutes les
## autres — « niveau » (+1 par niveau, le combattant), « niveau * 3 / 4 » (trois niveaux sur quatre, le
## clerc), « niveau / 2 » (un niveau sur deux, le magicien), ou toute autre formule —, et une formule VIDE
## vaut 0, ce qui est le défaut (comportement d'avant, donc aucune classe ne bouge).
## ⭐⭐⭐ ELLE SERT LES TROIS ÉDITIONS, ET SANS INTERMÉDIAIRE (5 janv. 2027) : `FicheEntite.get_terme_edition`
## rend `terme_attaque` PLUS cette table, quelle que soit l'édition — c'est l'auteur qui l'a voulu ainsi
## (« on lit ensuite l'attaque quelle que soit l'édition (3e/4e/5e) : terme + table »). En 3e le terme est vide
## et la table fait tout ; en 4e et 5e la table est vide et c'est le terme qui parle.
##
## ⚠️⚠️ LA TABLE N'EST DONC PLUS GRAVÉE NULLE PART : elle est LUE, une seule fois, au même endroit que le terme.
## Ce qui a disparu avec cela : la gravure dans `FicheEntite.bonus_attaque` à la création (et par écarts aux
## montées), qui la comptait DEUX fois — mesuré le 5 janv. 2027, une classe déclarant « niveau / 2 » donnait
## 4 au niveau 5 au lieu de 2, et « 1 » donnait 2 au lieu de 1.
## ⭐ Les sauvegardes MAÎTRISÉES de la classe : deux sauvegardes en 5e édition, et c'est le seul
## endroit d'où vient ce maître-mot. Les autres éditions ont la table `sauvegardes` qui porte tout.
@export var sauvegardes_maitrisees: Array[String] = []

## ⭐⭐⭐⭐ LES FAMILLES D'ARMES QUE CETTE CLASSE SAIT MANIER (règle de l'auteur, 25 déc. 2026 : « 1. sur la classe
## oui, je pense qu'on peut la figer si on veut en ajouter spécifiquement, on passera par les capacités (dons) »).
##
## ⭐ LA LISTE VIT ICI, SUR LA CLASSE, ET ELLE EST FIGÉE : c'est sa décision. Une arme qu'une classe doit manier
## SEULE — ou au contraire qui lui est interdite — se règle donc sur l'OBJET (`FicheItem.classes_autorisees`, ses
## restrictions et sa raison de ne pas porter) ; et c'est par une CAPACITÉ qu'un personnage apprendra un jour une
## famille de plus (le chantier annoncé : les effets qui touchent les armes — un don donnant la maîtrise d'une
## famille, un bonus d'attaque ou de dégâts sur une famille).
##
## ⭐ LES FAMILLES SONT CELLES DE `GameConstants.CATEGORIES_D20` (« épée », « hache », « bâton »…), écrites avec les
## MÊMES MOTS que `FicheItem.d20_categories`. ⚠️ Le menu déroulant SE CALCULE depuis cette constante (25 déc. 2026 —
## voir `_validate_property` en tête de fichier et `MenusDeLInspecteur`) : plus rien n'est recopié, et
## `Tests/test_categories_d_arme.gd` vérifie que les quatre champs proposent bien cette liste-là.
##
## ⚠️⚠️ UNE LISTE VIDE VEUT DIRE « ELLE N'ENSEIGNE RIEN » (25 déc. 2026 — la convention a CHANGÉ) : ce qu'un personnage
## sait manier est l'UNION de sa race, de sa classe et de ses dons, et c'est l'union ENTIÈRE qui est vide qui veut dire
## « aucune arme » (voir `FicheEntite.maitrise_la_famille_d_arme`). ⭐ RIEN NE BOUGE POUR AUTANT tant que les OBJETS ne
## déclarent pas de famille : une arme sans famille n'est JAMAIS reprochée (le garde-fou juste en dessous). ⚠️ Et l'ordre
## du chantier compte, comme l'auteur l'a dit : « avant de mettre des types dans les objets il faut donner les maitrises
## aux classes et races dans un premier temps ».
## ⚠️ ET UNE ARME SANS FAMILLE (une liste VIDE sur l'arme) n'est JAMAIS pénalisée : on ne peut pas reprocher à un
## personnage de ne pas connaître une famille que son arme ne déclare pas. C'est le second garde-fou de cette règle.
## ⚠️ Une arme qui en porte PLUSIEURS (une épée « épée » + « martiale ») est maniée dès qu'UNE d'elles est ici : le
## test est un « OU », c'est ce qui fait marcher les groupements génériques.
##
## ⚠️ ELLE EST LUE PAR LES TROIS ÉDITIONS, chacune à sa façon (voir `FicheEntite.get_ajustement_de_maitrise_de_l_arme`,
## le seul endroit qui en fasse quelque chose) : la 5e retire son bonus de maîtrise à l'arme inconnue, la 4e ajoute le
## bonus de l'arme connue, la 3e donne −4 à l'inconnue.
## ⭐ ET SON MENU SE CALCULE DEPUIS LE CATALOGUE (25 déc. 2026) : `GameConstants.CATEGORIES_D20` en est la seule source,
## la définition le lui demande dans son `_validate_property` (voir `MenusDeLInspecteur`), et rien n'est recopié ici.
@export var armes_maitrisees: Array[String] = []

## --- Création ---
## Statistiques minimum pour embrasser la classe : { "force": 9, ... }
##
## ⭐ FORME : `{ String: int }`
##    • CLÉ — le nom d'une caractéristique (`GameConstants.CARACTERISTIQUES` : « force »,
##      « intelligence »…).
##    • VALEUR — le MINIMUM exigé, un int.
##    • Exemple : `{ "force": 9, "constitution": 8 }`
@export var exigences: Dictionary[String, int] = {}


## ⭐ LA DOTATION DE LA CLASSE : ce qu'elle remet à l'aventurier qui l'embrasse — l'épée du
## guerrier, le grimoire du mage — en plus de son or.
##
## ⭐ FORME (une entrée par marchandise, la même que le rayon d'une boutique) :
##    • « item » — la ressource `FicheItem` (obligatoire : une ligne sans objet est ignorée) ;
##    • « quantite » — un int : les exemplaires remis (0 ou absent = 1).
##    • Exemple : `{ "item": <FicheItem>, "quantite": 1 }`
##
## ⚠️⚠️ CES PIÈCES SONT REMISES **NON VENDABLES** (`sellable = false`, posé sur la COPIE et non sur
## la ressource : voir CreationPersonnage.donner_l_equipement_de_depart). Sans cela, créer un
## personnage et revendre sa dotation donnerait de l'or INFINI — le loop que l'auteur a signalé.
## Elles restent JETABLES : c'est par là qu'on s'en débarrasse (voir FicheItem.peut_etre_jete).
@export var equipement_de_depart: Array[Dictionary] = []


## Le PROFIL DE DÉPART que la classe impose : { "force": 2, "mental": -1, ... }. Même genre que
## les modificateurs d'une race, mais c'est la classe qui dessine les forces et les faiblesses
## du personnage — avec la création « aucune répartition » du d100 (GameConstants
## .MethodeCaracteristiques.AUCUNE), la fiche part de la base (10) et c'est cette table qui
## fait tout. Vide pour une classe d20, où la répartition de points fait le travail.
##
## ⭐ FORME : `{ String: int|String }`
##    • CLÉ — le nom d'une caractéristique (« force », « mental »…).
##    • VALEUR — le modificateur appliqué, un int (peut être négatif), sur la même échelle que les
##      modificateurs d'une race — ou une FORMULE citant `niveau`.
##    • Exemple : `{ "force": 2, "mental": -1 }` ou `{ "force": "2+niveau/3" }`
##
## ⭐⭐ DEPUIS LE 8 DÉCEMBRE 2026, UNE FORMULE PROGRESSE POUR DE VRAI : la fiche relit ce champ À
## CHAQUE MONTÉE, par ÉCART entre les deux niveaux (voir FicheEntite._appliquer_profil_de_classe) —
## rien n'est jamais écrasé, et un profil écrit en nombres ne bouge pas du tout (l'écart est nul).
## ⭐⭐⭐⭐⭐ CLÉS TYPÉES, VALEURS LIBRES (`Dictionary[String, Variant]`, 25 déc. 2026, demande de l'auteur : « peut-on avoir
## des dictionnaires avec uniquement un type sur la clé ou la valeur et l'autre en libre ? ») : `get_modificateur` lit
## chaque valeur par `valeur_de(...)`, qui accepte un NOMBRE comme une FORMULE citant `niveau` (« 2+niveau ») — demande
## explicite de l'auteur du 8 déc. 2026. Typer les VALEURS en `int` refuserait une progression légitime : l'essai
## `test_montee_niveau.gd::test_le_profil_de_classe_suit_le_niveau` l'a démasqué le jour même où je l'avais fait, en ne
## compilant plus. ⭐ Les CLÉS, elles, sont des caractéristiques — elles ont leur menu, et une faute y était silencieuse.
@export var modificateurs_stats: Dictionary[String, Variant] = {}
## Capacités gagnées par niveau : { 2: ["id_capacite", ...], ... } (résolues par le data)
##
## ⭐ FORME : `{ int: Array[String] }`
##    • CLÉ — un NIVEAU de personnage (int).
##    • VALEUR — la LISTE des identifiants de capacités gagnées à ce niveau (`Array[String]`, les
##      identifiants du catalogue de pouvoirs).
##    • Exemple : `{ 2: ["sneak_attack"], 5: ["second_wind", "action_surge"] }`
## ⭐⭐⭐⭐⭐ CLÉS TYPÉES (25 déc. 2026) : les clés sont des NIVEAUX, donc des ENTIERS — « quatre » ou « niv. 4 » n'ont plus
## leur place —, et les valeurs restent des tableaux : `Dictionary[int, Array]` est la seule forme que GDScript accepte pour
## un dictionnaire de listes (une collection typée IMBRIQUÉE, elle, est refusée par le moteur).
@export var capacites: Dictionary[int, Array] = {}
## ⭐⭐⭐⭐⭐ LES SOUS-CLASSES QUE CETTE CLASSE OUVRE — leurs IDENTIFIANTS, pas les fiches (6 janv. 2027).
##
## ⚠️⚠️ C'EST LA CLASSE QUI DIT QUI ELLE PEUT DEVENIR, ET C'EST LE CHOIX DU SENS QUE L'AUTEUR M'A DEMANDÉ DE TRANCHER :
## l'écran a la classe en main quand il propose (« ce mage peut devenir… »), donc la liste vit là où la question se
## pose. Le NIVEAU du choix, lui, vit sur la SOUS-CLASSE (`DefinitionSousClasse.niveau`) : c'est une règle de la
## sous-classe (certaines se prennent à la création, d'autres au niveau 3), et deux endroits pour la même vérité
## auraient fini par se contredire.
##
## ⭐⭐⭐ ET LA SOUS-CLASSE DÉCLARE SA CLASSE PARENTE (`classe_parente`) : c'est le GARDE-FOU de la double déclaration —
## une fiche accrochée à la mauvaise classe se voit et se dit, au lieu de fonctionner à moitié. Voir
## `DefinitionsPersonnage.get_sous_classes_de_classe`, qui lit les DEUX et signale une incohérence.
##
## ⚠️ FORME : `Array[String]` — les identifiants du catalogue des sous-classes (`Resources/SousClasses`). Vide = la
## classe n'en ouvre aucune, et AUCUN choix de sous-classe ne s'ouvre jamais pour elle (les cinq classes du projet
## aujourd'hui).
@export var sous_classes: Array[String] = []
## LES USAGES JOURNALIERS DE NAISSANCE : { "id_capacite": nombre, ... }. Le pouvoir-SIGNATURE d'une
## classe du classeur (le « Earth » de Chaz, le « Recover » des androïdes) est connu dès le niveau 1
## avec ce nombre d'utilisations — les colonnes « Daily » / « DailyMax » de party_data.tsv. Un
## pouvoir journalier appris EN COURS DE PARTIE démarre, lui, à une seule utilisation.
##
## ⭐ FORME : `{ String: int }`
##    • CLÉ — l'identifiant de la capacité (celui du catalogue).
##    • VALEUR — le nombre d'utilisations par jour à la NAISSANCE, un int.
##    • Exemple : `{ "earth": 3, "recover": 1 }`
@export var usages_depart: Dictionary[String, int] = {}
## CROISSANCE DES USAGES JOURNALIERS (« DailyGrowth » de la feuille) : { "id_capacite": pourcentage }.
## À chaque niveau SUIVANT celui où le pouvoir a été appris, il a ce pourcentage de chances de
## gagner une utilisation journalière de plus. Chaz apprend Crosscut au niveau 6 avec une seule
## utilisation, puis a 65 % par niveau d'en monter la réserve.
##
## ⚠️ C'est une donnée de CLASSE, jamais de capacité : le même Spark vaut 65 % pour Wren et 60 %
## pour Demi. Ne pas confondre avec `FicheCapacite.usages_max`, qui n'est que la valeur de repli
## quand la fiche ne dit rien (voir FicheEntite.usages_max_capacites).
##
## ⭐ FORME : `{ String: int }`
##    • CLÉ — l'identifiant de la capacité.
##    • VALEUR — la CHANCE, en pour cent, de gagner une utilisation de plus à chaque niveau suivant
##      l'apprentissage (un int de 0 à 100).
##    • Exemple : `{ "crosscut": 65 }`
@export var croissance_usages: Dictionary[String, int] = {}
## Le modificateur de Constitution s'ajoute-t-il aux PV gagnés à la montée ?
@export var pv_bonus_constitution: bool = false

## --- Les choix d'un niveau ---
## Combien de DONS le joueur choisit à ce niveau : { 4: 1, 8: 1, 12: 1 }. La fiche ouvre alors un
## choix « en attente », que l'écran de la fiche fait trancher — la liste est triée à ce
## moment-là, avec ce que le personnage possède déjà et le niveau requis (voir
## FicheEntite.get_candidats_choix).
##
## ⭐ FORME : `{ int|String: int|String }`
##    • CLÉ — un NIVEAU de personnage (int), ou le mot `"tous_les"` pour un RYTHME (voir
##      get_nb_choix_dons : `{ "tous_les": { "debut": 12, "tous_les": 4, "depart": 1 } }`).
##    • VALEUR — combien de dons le joueur y choisit : un int, ou une FORMULE citant `niveau`.
##    • Exemple : `{ 4: 1, 8: 1, 12: 1 }`
## ⭐⭐⭐⭐⭐ CLÉS LIBRES, ET C'EST OBLIGATOIRE (correctif du 5 janv. 2027) : la clé peut être un NIVEAU (un
## entier) **ou** le mot « tous_les » — un dictionnaire typé `Dictionary[int, Variant]` REFUSE ce mot, et
## pire, l'assignation est alors ignorée EN SILENCE (aucune erreur, la valeur reste celle d'avant). Un rythme
## écrit là ne serait donc jamais lu. ⚠️ Le prix, assumé : l'éditeur de données ne sait pas éditer un
## dictionnaire libre — il le DIT au lieu d'écraser ses valeurs.
@export var choix_dons: Dictionary = {}
## COMBIEN DE SORTS LE PERSONNAGE DOIT CONNAÎTRE à ce niveau — le TOTAL de son grimoire, et non combien il en
## apprend à ce niveau-là. C'est le pendant de `choix_dons` pour un lanceur qui puise dans son grimoire, et le
## complément de `capacites` (les sorts que la classe donne sans rien demander).
##
## ⭐⭐⭐⭐⭐ UN TOTAL, PAS UN GAIN (6 janv. 2027, retour de l'auteur : « les personnages du roster devraient
## avoir un choix/ajout de sorts si leur liste actuelle est plus petite que ce dont ils ont le droit […]
## et en montant au niveau 2, le système lui en propose 8 ! »). Le nombre écrit ici est donc ce que la classe
## EXIGE au personnage à ce niveau-là, et ce qui lui est PROPOSÉ est la DIFFÉRENCE avec ce qu'il connaît déjà
## (voir `get_sorts_dus` et FicheEntite.get_nb_sorts_a_choisir) :
##   • `{ "tous_les": "4+2*niveau" }` — 6 sorts à connaître au niveau 1, 8 au niveau 2 : le magicien en
##     apprend donc DEUX par niveau, comme le classeur du compendium ;
##   • `{ 1: 2, 3: 4, 5: 6 }` — 2 sorts au niveau 1, puis 4 à partir du niveau 3 et 6 à partir du niveau 5 :
##     le palier le plus récent REMPLACE le précédent, parce qu'une table de sorts décrit une progression.
##     ⚠️ Une table de DONS, elle, s'additionne (voir `choix_dons`) : un don gagné ne se reprend pas.
##
## ⭐ FORME : `{ int|String: int|String }`
##    • CLÉ — un NIVEAU de personnage (int), ou le mot `"tous_les"` pour un RYTHME (comme
##      `choix_dons`, et dans le même vocabulaire que le motif `{debut, depart, tous_les, max}`).
##    • VALEUR — le TOTAL dû à ce niveau : un int, ou une FORMULE citant `niveau`.
## ⭐⭐⭐⭐⭐ CLÉS LIBRES, POUR LA MÊME RAISON QUE `choix_dons` (5 janv. 2027) : un palier est un niveau, mais
## « tous_les » est un RYTHME, et le type entier interdisait ce mot.
@export var choix_sorts: Dictionary = {}
## Les dons que cette classe propose (identifiants du catalogue). Vide = tout le catalogue des
## dons du système.
@export var dons_disponibles: Array[String] = []
## Les sorts que cette classe propose (identifiants du catalogue). Vide = tout le grimoire du
## système.
@export var sorts_disponibles: Array[String] = []

## --- Réserves de départ ---
## Le classeur du d100 donne les PV et les TP du NIVEAU 1 en clair (Chaz 25 PV / 10 TP, Gryz
## 36 / 6, Rune 18 / 32) : une valeur fixe ici prend le pas sur les règles normales.
## 0 = pas de valeur fixe : les PV viennent du dé de vie maximisé (+ Constitution si la classe
## le prévoit, `pv_bonus_constitution`) et les TP de la table `mana`.
@export var pv_depart: int = 0
## Les TP DE DÉPART : la valeur fixe de niveau 1 de la réserve magique, comme `pv_depart` pour les PV. 0 = pas de valeur fixe (les TP viennent alors de la table `mana`).
@export var tp_depart: int = 0
## Le DÉ d'une réserve, gagné à CHAQUE niveau et écrit comme le dé de vie : « 1d4 » fait gagner
## 1 à 4 points de magie par montée. Le d100 appelle cette réserve des TP — c'est la même, seul
## l'affichage change (GameConstants.get_nom_reserve_magie).
##
## ⚠️ Il prend le relais de la TABLE `mana` quand celle-ci n'est pas écrite : comme partout
## ailleurs, ce qui est écrit gagne. Vide (le défaut) = la réserve ne monte que par la table ou
## par la CROISSANCE, et elle n'existe pas au niveau 1.
@export var de_mp: String = ""
## Le dé des SP (la réserve d'endurance), sur le même principe que `de_mp`.
@export var de_sp: String = ""
## Les SP de DÉPART : l'équivalent de `pv_depart` et `tp_depart` pour l'endurance — une valeur
## fixe au niveau 1, qui passe avant la table `sp` et le dé `de_sp`. 0 = rien de fixe.
@export var sp_depart: int = 0

## --- La montée de niveau ---
## CE QUI SE LANCE à chaque niveau : les dés de PV, de réserve magique et de SP, et la façon
## dont les CARACTÉRISTIQUES grandissent. QUATRE variantes — et le TYPE de la ressource EST le
## choix, il n'y a donc aucun interrupteur à tenir synchronisé avec autre chose :
##
##   • CroissanceD100 — les POURCENTAGES du classeur (85 % de +1, 15 % de +2, sinon rien) ;
##   • CroissanceFixe — des gains FIXES par niveau (« +1 en Force à chaque niveau ») ;
##   • CroissanceParPoints — des POINTS que le joueur RÉPARTIT, tous les N niveaux : la croissance
##     n'écrit alors rien elle-même, elle ouvre un choix (voir get_points_de_caracteristiques) ;
##   • CroissanceParFormule — une FORMULE par caractéristique, lue au NIVEAU ATTEINT (ajout du
##     8 déc. 2026) : « 1 », « niveau/4 », « min(3, max(0, (niveau-2)/3)) ». C'est le mode qui sait
##     écrire un gain qui grandit, s'espace, ou n'arrive qu'à partir d'un certain niveau sans table.
##
## `null` = AUCUNE croissance : les réserves viennent des tables ci-dessus (mana / sp) et les
## PV du dé de vie. C'est le d20 « à tables », et c'est ce que portent les classes d'aujourd'hui —
## rien n'a donc changé pour elles.
##
## ⚠️ La marche à suivre à la montée se décide sur le SYSTÈME de la classe, jamais sur la présence
## d'une croissance : une classe d20 qui déclare une croissance du d100 garde ses tables d'attaque
## et de sauvegardes, elle ne devient pas une classe du d100 pour autant.
@export var croissance: Croissance = null

## La caractéristique qui NOURRIT les réserves : son modificateur s'ajoute, à chaque niveau, à la
## réserve magique et aux SP que la classe possède vraiment. `NONE` (le défaut) = aucun
## bonus, exactement l'équivalent de `pv_bonus_constitution` pour les points de vie.
@export var caracteristique_incantation: GameConstants.Abilities = GameConstants.Abilities.NONE

## ⭐⭐ LA CROISSANCE DU DD DES SORTS DE CETTE CLASSE — UNE FORMULE (voir GameConstants.CROISSANCES_DE_DD),
## la règle GÉNÉRALE de tous ses lanceurs. VIDE par défaut, comme la 3e édition : c'est elle qui décide si
## la difficulté des sorts d'un magicien monte avec son niveau, ou reste la même du niveau 1 à 20.
##
## ⚠️⚠️ ELLE S'ÉCRIT EN FORMULE, plus en énuméré (décision de l'auteur, 5 janv. 2027) : « niveau / 2 »,
## « niveau », DD_BONUS_DE_MAITRISE — et n'importe quelle autre règle, le champ est ouvert.
##
## ⚠️ C'est le GÉNÉRAL, et le SPÉCIFIQUE l'emporte : une capacité ou un effet qui déclare la sienne la
## garde (voir EffetCapacite.scaling_dd).
## ⚠️ `dd_fixe` n'existe PAS ici, et c'est voulu : une difficulté ÉCRITE (« DC 18 ») appartient à une
## capacité de monstre ou d'objet, jamais à une classe dont les sorts suivent leur lanceur.
@export var scaling_dd: String = ""

## --- Disponibilité ---
## ⚠️ Pour RETIRER une classe du jeu, ne commente JAMAIS son entrée dans l'énuméré : les
## valeurs sont séquentielles et les sauvegardes stockent l'index (tout ce qui suit se
## rebrancherait), sans compter que le code qui la nomme ne compilerait plus. Mets-la ici à
## `false` : elle garde son identifiant et ses tables, mais disparaît des listes proposées.
@export var disponible: bool = true

## ⭐ LA PROPOSITION AU JOUEUR — à ne pas confondre avec `disponible` juste au-dessus :
##   • `disponible = false` → la classe QUITTE LE JEU : elle n'existe plus pour personne ;
##   • `proposable = false`  → la classe EXISTE (les monstres s'en servent, une race peut
##     l'autoriser, les sauvegardes la portent) mais ne se propose JAMAIS à la création.
##
## C'est le cas des créatures : leur dé de vie, leurs tables et leur montée de niveau sont ceux
## d'une vraie classe — le bestiaire en a besoin — et l'écran de création n'en veut pas. Baisser ce
## drapeau suffit donc à ajouter un monstre, un second monstre avec un autre dé de vie, ou un
## archétype réservé, SANS toucher au code : c'est ce que lit CreationPersonnage.get_classes_jouables.
@export var proposable: bool = true


## ==============================================================================
## LECTURE DES TABLES
## ==============================================================================

## ⭐ L'ABRÉVIATION À AFFICHER : celle que la RESSOURCE écrit, sinon les trois premières lettres de SON nom.
## ⚠️⚠️ ELLE NE LIT PLUS AUCUNE TABLE DU CODE (16 déc. 2026, décision de l'auteur : « ça doit DEGAGER ! On utilise
## une ressource et point ») : il n'y avait donc plus qu'une source, la donnée.
## ⚠️ Sans nom, il n'y a pas d'abréviation à inventer : c'est `DefinitionsPersonnage.abrege_de_classe` qui répond
## alors, et elle SIGNALE la ressource manquante (voir là-bas).
func get_abrege() -> String:
	if not abrege.strip_edges().is_empty():
		return abrege.strip_edges()
	if nom.strip_edges().is_empty():
		return ""
	return nom.strip_edges().substr(0, 3)


## ⭐⭐⭐ LE LECTEUR DES PROGRESSIONS, ET LE SEUL : une TABLE (index 0 = niveau 1, borné à la table), une
## FORMULE qui cite `niveau` (« 2+niveau/4 »), ou un NOMBRE fixe. Tout ce qui lit une progression de
## cette classe passe par ici — c'est ce qui fait qu'un champ peut changer d'écriture sans que le
## moindre appelant s'en aperçoive.
static func valeur_de(table: Variant, niveau: int) -> int:
	return Formules.valeur_de_progression(table, niveau)


func get_attaque(niveau: int) -> int:
	return valeur_de(attaque, niveau)


## Les attaques portées par une action « attaquer avec une arme » à ce niveau. Jamais moins
## d'une : on attaque toujours au moins une fois.
func get_attaques(niveau: int) -> int:
	return maxi(1, valeur_de(attaques, niveau))


## Le plus grand nombre d'attaques que cette classe atteindra (pour la présentation : « jusqu'à 2
## attaques »). ⚠️ Une FORMULE se relit niveau par niveau (jusqu'au plafond de la classe, ou 20 sans
## plafond) : c'est le seul endroit qui doit parcourir, les autres lisent un niveau précis.
func get_attaques_maximum() -> int:
	var maximum := 1
	if attaques is Array:
		for valeur in attaques:
			maximum = maxi(maximum, int(valeur))
		return maximum
	if attaques is String:
		var borne := niveau_max if niveau_max > 0 else 20
		for n in range(1, borne + 1):
			maximum = maxi(maximum, get_attaques(n))
	return maximum


## Modificateur de départ de la classe sur une caractéristique ("force", "mental"…).
## 0 quand elle n'y touche pas.
##
## ⭐⭐ UNE VALEUR PEUT ÊTRE UNE FORMULE (8 déc. 2026, demande de l'auteur) : elle passe par le lecteur
## commun (voir `_valeur`), donc « 2 », « niveau/4 » ou une formule de dés sont également acceptés.
## ⚠️ ELLE EST LUE AU NIVEAU QU'ON LUI DONNE, et l'appelant habituel est la CRÉATION (niveau 1) : une
## formule citant `niveau` y vaut donc sa valeur de niveau 1. Un bonus qui doit GRANDIR avec le
## personnage demanderait que la fiche relise ce champ à chaque montée — ce n'est pas ce qu'elle fait
## aujourd'hui : c'est donc, en pratique, une écriture pour un bonus FIXE.
func get_modificateur(nom_stat: String, niveau: int = 1) -> int:
	return valeur_de(modificateurs_stats.get(nom_stat, 0), niveau)


## Jets de sauvegarde : "vigueur", "reflexe", "volonte" — chacun une table ou une formule (voir
## `_valeur`). ⚠️ Le dictionnaire reste le même : c'est SA VALEUR qui peut changer d'écriture, donc une
## classe qui n'en convertit qu'une garde les deux voisines en table.
func get_sauvegarde(nom_stat: String, niveau: int) -> int:
	return valeur_de(sauvegardes.get(nom_stat, []), niveau)


func get_mana(niveau: int) -> int:
	return valeur_de(mana, niveau)


func get_sp(niveau: int) -> int:
	return valeur_de(sp, niveau)


## Ce qu'un niveau rapporte à la réserve magique : la TABLE si elle est écrite (l'écart entre les
## deux niveaux, comme l'attaque et les sauvegardes), sinon le dé `de_mp`. 0 quand la classe n'a
## ni l'une ni l'autre.
##
## ⚠️ C'est le point de passage des DEUX systèmes : une classe du d100 a une réserve magique elle
## aussi (le classeur l'appelle des TP), et sa réserve ne se lit pas dans une table de vingt
## lignes — « +1d4 TP par niveau » est ce que la feuille décrit.
func get_gain_mp(niveau_precedent: int, niveau: int) -> int:
	if not mana.is_empty():
		return get_mana(niveau) - get_mana(niveau_precedent)
	if de_mp.is_empty():
		return 0
	return DiceUtils.get_value(de_mp)


## La même chose pour les SP : la table `sp` d'abord, le dé `de_sp` ensuite.
func get_gain_sp(niveau_precedent: int, niveau: int) -> int:
	if not sp.is_empty():
		return get_sp(niveau) - get_sp(niveau_precedent)
	if de_sp.is_empty():
		return 0
	return DiceUtils.get_value(de_sp)


## Emplacements de sorts à un niveau de personnage : [n1, n2, ... n9].
##
## LES DEUX FORMES VIVENT DANS LE MÊME CHAMP `emplacements`, décrites sur lui : une LIGNE par niveau
## de personnage, ou une RÈGLE par niveau de sort. Il n'y a plus de champ séparé pour la seconde
## depuis le 5 janv. 2027 — une formule s'écrit là où sont les emplacements, point.
func get_emplacements(niveau: int) -> Array[int]:
	return emplacements_du_niveau(emplacements, niveau)


## ⭐⭐⭐⭐⭐ LES EMPLACEMENTS D'UN JEU D'EMPLACEMENTS, LUS AU NIVEAU DEMANDÉ (6 janv. 2027) — LE CORPS EST ICI, ET
## NULLE PART AILLEURS : la CLASSE et la SOUS-CLASSE l'appellent toutes les deux (une sous-classe qui ouvre la magie à
## une classe qui n'en a pas, le chevalier occultiste d'un guerrier, écrit ses propres `emplacements`).
##
## ⚠️⚠️ C'est la règle de l'auteur appliquée à un LECTEUR : deux copies de cette fonction auraient divergé le jour où
## une troisième forme d'écriture arrive. Elle est `static` parce qu'elle ne lit QUE le tableau qu'on lui donne.
##
## ⚠️ LA GARDE RESTE : un jeu d'emplacements VIDE n'a rien à lire, et la suite lirait `emplacements[0]`.
static func emplacements_du_niveau(emplacements: Array, niveau: int) -> Array[int]:
	var ligne: Array[int] = []
	for i in range(NIVEAUX_SORTS):
		ligne.append(0)
	if emplacements.is_empty():
		return ligne
	# ⭐⭐⭐ DEUX FORMES COHABITENT, ET C'EST LA PREMIÈRE ENTRÉE QUI LES SÉPARE (8 déc. 2026) :
	#
	#   • LA VIEILLE FORME — une LIGNE par NIVEAU DE PERSONNAGE, chaque ligne étant les neuf nombres :
	#       [ [0,0,0,…], [2,0,0,…], … ]   → index 0 = niveau 1 du personnage
	#   • LA FORME NEUVE — une ENTRÉE par NIVEAU DE SORT, chacune une règle lue au niveau du
	#     PERSONNAGE (c'est ce que porte déjà la classe du mage, et celle du clerc) :
	#       [ "min(5, max(0, 2+niveau))", …, "min(1, max(0, (niveau-15)/2))" ]
	#
	# ⚠️ AVANT, la seconde forme faisait PLANTER la lecture : la fonction prenait l'entrée pour un
	# tableau de neuf nombres, lisait un caractère de la formule, et le moteur refusait d'écrire une
	# chaîne dans un `Array` (« Trying to assign value of type 'String' to a variable of type
	# 'Array' »). Un mage n'avait donc AUCUN emplacement, partout où l'on demande la ligne.
	# ⚠️ Les deux formes s'écrivent dans le MÊME champ : on regarde le TYPE de la première entrée.
	var premiere: Variant = emplacements[0]
	if premiere is Array:
		var source: Array = emplacements[clampi(niveau - 1, 0, emplacements.size() - 1)]
		for i in range(mini(source.size(), NIVEAUX_SORTS)):
			ligne[i] = int(source[i])
		return ligne
	# La forme neuve : chaque entrée est une règle — un entier, un motif, ou une formule (voir
	# _motif_du_niveau), évaluée au niveau de PERSONNAGE.
	for i in range(mini(emplacements.size(), NIVEAUX_SORTS)):
		ligne[i] = valeur_du_motif(emplacements[i], niveau)
	return ligne


## LE MOTIF D'UN NIVEAU — « combien à ce niveau-là ? », pour un niveau de SORT comme pour un palier de
## DON. Trois écritures, lues par la même règle :
##   { "debut": 5, "depart": 1, "tous_les": 2, "max": 3 }
##   → rien avant le niveau 5, puis 1, 1, 2, 2, 3… sans jamais dépasser 3.
## ⚠️ Un ENTIER : autant à tous les niveaux (un objet, un monstre qui ne progresse pas). Une FORMULE
## citant `niveau` : pour les courbes que le motif ne sait pas dire.
##
## ⭐⭐⭐⭐⭐ ELLE EST STATIQUE DEPUIS LE 6 JANVIER 2027, comme les autres lecteurs de tables : une SOUS-CLASSE lit ses
## propres paliers par la MÊME règle (voir DefinitionSousClasse), et deux copies auraient fini par diverger.
static func valeur_du_motif(reglage: Variant, niveau: int) -> int:
	if reglage is String:
		return maxi(0, Formules.valeur(str(reglage), niveau))
	if not (reglage is Dictionary):
		return maxi(0, int(reglage))
	var regle: Dictionary = reglage
	var debut := maxi(1, int(regle.get("debut", 1)))
	if niveau < debut:
		return 0
	var tous_les := maxi(1, int(regle.get("tous_les", 1)))
	var depart := maxi(0, int(regle.get("depart", 1)))
	var gagnes := depart + int(float(niveau - debut) / float(tous_les))
	var maximum := int(regle.get("max", 0))
	if maximum > 0:
		gagnes = mini(gagnes, maximum)
	return maxi(0, gagnes)


## Bonus de cette classe dans une compétence ("perception", "desamorcage", "crochetage").
## 0 quand elle n'y touche pas.
##
## ⭐⭐ UNE VALEUR PEUT ÊTRE UNE FORMULE (8 déc. 2026, demande de l'auteur) : même lecteur que les
## progressions (voir `_valeur`). ⚠️ Comme `get_modificateur`, elle est lue au niveau qu'on lui donne —
## et la fiche la lit À LA CRÉATION (niveau 1) : la formule y vaut donc sa valeur de niveau 1.
func get_competence(nom_competence: String, niveau: int = 1) -> int:
	return valeur_de(competences.get(nom_competence, 0), niveau)


## Identifiants des capacités gagnées à ce niveau (le catalogue les résoudra en FicheCapacite)
func get_ids_capacites(niveau: int) -> Array[String]:
	return get_ids_capacites_entre(niveau, niveau)


## Identifiants des capacités gagnées ENTRE DEUX NIVEAUX, bornes comprises (niveau 1 = naissance).
##
## ⭐⭐⭐ POURQUOI UNE PLAGE, ET PAS SEULEMENT LE NIVEAU D'ARRIVÉE (correctif du 15 déc. 2026, bug
## joué par l'auteur : « Kyra ne semble pas gagner gires au 13 ») : une montée de niveau ne fait pas
## toujours +1. Le centre d'entraînement et les tables d'XP en donnent plusieurs d'un coup, et
## l'ancien appel (`get_ids_capacites(level)`, le seul niveau d'ARRIVÉE) SAUTAIT alors les niveaux
## traversés — Kyra passait du 12 au 14 et n'apprenait jamais le « gires » du 13, pourtant bien
## écrit dans sa fiche. La règle est ici, et une seule fois : les niveaux se lisent en ASCENDANT,
## pour que les journaux de montée se lisent dans l'ordre où le héros les a vécus.
func get_ids_capacites_entre(debut: int, fin: int) -> Array[String]:
	return capacites_entre(capacites, debut, fin)


## ⭐⭐⭐⭐⭐ LE CORPS EST ICI, ET LES DEUX DÉFINITIONS QUI DONNENT DES CAPACITÉS PAR PALIER L'APPELLENT (6 janv. 2027) :
## la CLASSE et la SOUS-CLASSE. ⚠️ Les niveaux se lisent en ASCENDANT, pour que les journaux de montée se lisent dans
## l'ordre où le héros les a vécus, et une capacité nommée à deux paliers n'est rendue qu'une fois.
static func capacites_entre(capacites: Dictionary, debut: int, fin: int) -> Array[String]:
	var resultat: Array[String] = []
	for niveau in range(maxi(1, mini(debut, fin)), maxi(debut, fin) + 1):
		var gagnees: Array = capacites.get(niveau, [])
		for id_cap in gagnees:
			var identifiant := str(id_cap)
			if not resultat.has(identifiant):
				resultat.append(identifiant)
	return resultat


## Combien de DONS le joueur choisit à ce niveau (« 0 = rien à choisir »).
##
## ⭐⭐ LES CLÉS PEUVENT ÊTRE CALCULÉES (8 déc. 2026, demande de l'auteur « ajoute aussi des clés
## calculées »). En plus des paliers exacts, une entrée dont la CLÉ est le mot `tous_les` porte un
## RYTHME, dans le même vocabulaire que le motif `{debut, depart, tous_les, max}` :
##
##   { 4: 1, "tous_les": { "debut": 12, "tous_les": 4, "depart": 1 } }
##     = un don au niveau 4, puis un tous les 4 niveaux à partir du 12.
##
## ⚠️ La VALEUR d'un palier exact est un nombre ou une FORMULE citant `niveau` (« 2 », « niveau/4 ») ;
## celle d'une clé calculée est le motif lui-même.
func get_nb_choix_dons(niveau: int) -> int:
	return choix_du_niveau(choix_dons, niveau)


## ⭐⭐⭐⭐⭐ LES SORTS QUE CETTE CLASSE EXIGE À CE NIVEAU — LE TOTAL qu'un personnage doit connaître, et non
## combien il en apprend (voir `choix_sorts`, dont la lecture a changé le 6 janv. 2027).
##
## ⚠️⚠️ DEUX ÉCRITURES, UNE SEULE QUESTION : un RYTHME `tous_les` dit le total de ce niveau-là
## (`{ "tous_les": "4+2*niveau" }` → 6 au niveau 1, 8 au niveau 2), une TABLE de paliers dit à partir de quand
## ce total monte (`{ 1: 2, 3: 4 }` → 2 jusqu'au niveau 2, 4 ensuite), et une classe qui écrit les deux ne
## redescend jamais : c'est le PLUS EXIGEANT qui gagne.
## ⚠️ La valeur d'un rythme est une FORMULE, lue au niveau demandé comme partout dans cette fiche
## (`_motif_du_niveau`) ; un motif `{debut, depart, tous_les, max}` y serait lu, lui, comme le compte d'UNE
## occurrence — ce n'est pas ce qu'un total demande.
##
## ⚠️ `get_nb_choix_dons`, LUI, N'A PAS BOUGÉ : un DON est un gain qui ne se reprend pas, donc ses paliers
## s'additionnent (voir _choix_du_niveau) — un mage et un guerrier ne lisent pas leurs tables de la même façon,
## et c'est voulu.
func get_sorts_dus(niveau: int) -> int:
	return sorts_dus_de(choix_sorts, niveau)


## ⭐⭐⭐⭐⭐ LE CORPS DU TOTAL EST ICI, ET LES DEUX DÉFINITIONS QUI PEUVENT EXIGER DES SORTS L'APPELLENT (6 janv.
## 2027) : la CLASSE et la SOUS-CLASSE (un chevalier occultiste exige les siens). ⚠️ Une seule règle, donc un seul
## endroit — c'est lui qui dit qu'un RYTHME donne un total et qu'une TABLE de paliers donne le plus récent.
static func sorts_dus_de(choix_sorts: Dictionary, niveau: int) -> int:
	var total := 0
	for cle in choix_sorts:
		if cle is String:
			total = maxi(total, valeur_du_motif(choix_sorts[cle], niveau))
		elif int(cle) <= niveau:
			total = maxi(total, valeur_de(choix_sorts[cle], niveau))
	return maxi(0, total)


## Ce qu'un niveau ouvre comme CHOIX : les paliers exacts de la table, plus ses clés calculées.
## ⚠️ Une clé String n'est pas un niveau, c'est un RYTHME — et c'est le seul moyen d'écrire « un don
## tous les 4 niveaux » sans dérouler vingt lignes de table. La forme
## `{ "tous_les": { "debut": 12, "tous_les": 4, "depart": 1 } }` est imposée par GDScript : un
## Dictionary n'est pas hachable, il ne peut donc pas être une CLÉ — c'est le mot qui l'est, et le motif
## vient en valeur.
static func choix_du_niveau(choix: Dictionary, niveau: int) -> int:
	var total := 0
	for cle in choix:
		if cle is String:
			total += valeur_du_motif(choix[cle], niveau)
		elif int(cle) == niveau:
			total += valeur_de(choix[cle], niveau)
	return maxi(0, total)


## Combien de POINTS DE CARACTÉRISTIQUE ce niveau donne au joueur — 0 quand ce n'est pas un palier.
## C'est la CROISSANCE qui le sait : une classe sans croissance n'en donne jamais, et une classe à
## pourcentages du d100 non plus (voir CroissanceParPoints).
func get_points_de_caracteristiques(niveau: int) -> int:
	if croissance == null:
		return 0
	return maxi(0, croissance.points_du_niveau(niveau))


## --- Montée de niveau ---
## XP totale nécessaire pour ÊTRE à ce niveau (index 0 = niveau 1 = 0)
@export var xp_par_niveau: Array[int] = [0,300,900,2700,6500,14000,23000,34000,48000,64000,85000,100000,120000,140000,165000,195000,225000,265000,305000,355000]
## --- La COURBE, quand la table s'arrête avant le plafond ---
##
## Les trois « cellules » D2/D3/D4 de la feuille de l'auteur : elles calculent le palier suivant
## à partir du précédent, exactement comme sa colonne B (qui est récursive) :
##
##   niveau 2   : `D2`                                        (le point de départ, XP TOTALE)
##   niveau 3   : `ARRONDI(B2 × (2 × (3/2)^(3 − D3) − D4))`
##   niveau ≥ 4 : `ARRONDI(B(n−1) × (2 × (n/(n−1))^(2n/(n−1) − D3) − 1))`
##
## Elle sert À PARTIR DE LA FIN de `xp_par_niveau` — et seule si la table est vide. C'est ce qui
## permet au d20 de continuer après son niveau 20 sans écrire une table de 10 km, et au d100
## d'avoir une courbe PAR PERSONNAGE au lieu d'une courbe commune.
##
## ⚠️ `D2 = 0` (le défaut) veut dire « pas de courbe » : la table est alors la seule vérité et
## son dernier palier ne bouge plus. Les classes déjà écrites ne changent donc pas de
## comportement — mais une classe SANS plafond (`niveau_max = 0`) qui s'arrête dans sa table
## reste bloquée sur son dernier palier : c'est à la courbe de prendre le relais.
@export var xp_courbe_d2: int = 52
## L'exposant `D3` de la courbe d'XP (voir la formule juste au-dessus) : il règle la VITESSE à laquelle la montée en régime s'installe.
@export var xp_courbe_d3: float = 0.225
## Le décalage `D4` de la courbe d'XP, qui ne joue qu'au niveau 3 (voir la formule juste au-dessus). 0 = aucun décalage.
@export var xp_courbe_d4: float = 0.0
## Or demandé pour passer du niveau précédent à ce niveau (style entraînement)
@export var cout_entrainement: Array[int] = []


func get_xp_requis(niveau: int) -> int:
	if niveau <= 1:
		return 0
	if niveau <= xp_par_niveau.size():
		return valeur_de(xp_par_niveau, niveau)
	if not a_une_courbe_xp():
		return valeur_de(xp_par_niveau, niveau)
	return xp_de_la_courbe(niveau)


## La classe déclare-t-elle une COURBE d'XP (voir xp_courbe_d2) ? Sans elle, la table est la
## seule vérité : un niveau au-delà d'elle garde son dernier palier, et un personnage sans
## plafond ne progresse plus.
func a_une_courbe_xp() -> bool:
	return xp_courbe_d2 > 0


## Le palier d'un niveau au-delà de la table, calculé DE PROCHE EN PROCHE depuis le dernier
## palier CONNU : c'est la récursion de la feuille (chaque ligne part de la précédente). On
## repart donc de la fin de la table quand il y en a une, et de `D2` quand il n'y en a pas — ce
## qui donne la CONTINUITÉ : la courbe prolonge les chiffres écrits, elle ne les remplace pas.
func xp_de_la_courbe(niveau: int) -> int:
	if not a_une_courbe_xp():
		return 0
	var depart := maxi(2, xp_par_niveau.size())
	var palier := xp_courbe_d2 if depart <= 2 else valeur_de(xp_par_niveau, depart)
	for n in range(depart + 1, niveau + 1):
		palier = _palier_suivant(palier, n)
	return palier


## Un palier à partir du précédent : la formule du classeur, ligne par ligne.
##   niveau 3   : `B3 = ARRONDI(B2 × (2 × (3/2)^(3 − D3) − D4))`
##   niveau ≥ 4 : `Bn = ARRONDI(B(n−1) × (2 × (n/(n−1))^(2n/(n−1) − D3) − 1))`
##
## ⚠️ L'`ARRONDI` d'Excel arrondit le DEMI vers le HAUT (101,5 → 102), comme `roundi` — et non
## comme `DiceUtils.arrondi_banquier` (101,5 → 102 aussi, mais 2,5 → 2), qui reproduit le `Round`
## du VBA. Ici, c'est la feuille qui parle.
##
## Le palier ne redescend JAMAIS : une courbe qui le ferait (coefficients mal réglés) ferait
## monter de niveau en boucle, ce que le moteur ne doit pas permettre.
func _palier_suivant(palier: int, niveau: int) -> int:
	var rapport := float(niveau) / float(niveau - 1)
	var exposant := 2.0 * rapport - xp_courbe_d3
	var facteur := 2.0 * pow(rapport, exposant) - (xp_courbe_d4 if niveau == 3 else 1.0)
	return maxi(palier, roundi(float(palier) * facteur))


func get_cout_entrainement(niveau: int) -> int:
	return valeur_de(cout_entrainement, niveau)


## ==============================================================================
## MAGIE
## ==============================================================================

## Cette classe a-t-elle une réserve magique (sa table `mana` ou son dé `de_mp`) ?
## Les réserves vivent ICI, sur la classe, et nulle part ailleurs — voir Croissance.
func a_des_mp() -> bool:
	return not mana.is_empty() or not de_mp.is_empty()


## …et une réserve de SP (sa table `sp` ou son dé `de_sp`) ?
func a_des_sp() -> bool:
	return not sp.is_empty() or not de_sp.is_empty()


## …et des emplacements de sorts (une table ou une formule) ?
func a_des_emplacements() -> bool:
	return not emplacements.is_empty()


## Cette CLASSE a-t-elle une réserve de magie (mana ou emplacements) ?
##
## ⚠️⚠️ C'EST LA QUESTION DE LA CLASSE SEULE, ET ELLE NE PEUT PAS RÉPONDRE POUR UN PERSONNAGE : une classe sans aucune magie
## devient LANCEUSE par sa VOIE, dont les emplacements S'AJOUTENT aux siens (voir FicheEntite.get_emplacements_du_niveau) —
## une définition ne lit que ses propres champs, elle ne connaît pas la voie de la fiche. La question du personnage est
## `FicheEntite.est_lanceur()`, et c'est elle que lit l'affichage (7 janv. 2027, réponse de l'auteur : « pour est_lanceur()
## oui il doit prendre la sous-classe en compte si elle procure des emplacements »).
func est_lanceur() -> bool:
	return a_des_mp() or a_des_emplacements()


## ==============================================================================
## DÉPART
## ==============================================================================

## LES VALEURS DE DÉPART TIRÉES de cette classe : { "force": 9, … }, un tirage PAR caractéristique annoncée dans
## `points_de_depart`. Rend {} quand la classe n'annonce rien — l'appelant garde alors la base du système, sans
## rien avoir à savoir de plus.
##
## ⚠️⚠️ C'EST LE SEUL MOMENT OÙ CES FORMULES SE TIRENT : un dé se relance à chaque lecture, donc une valeur relue
## plus tard ne serait plus la même. On tire UNE FOIS, à la naissance, et c'est le RÉSULTAT qui devient la
## caractéristique du personnage.
## ⚠️ ET UNE CLÉ MAL ÉCRITE EST IGNORÉE, PAS DEVINÉE : une caractéristique qui n'existe pas dans la liste DU SYSTÈME DE
## CETTE CLASSE (voir GameConstants.est_une_caracteristique_de_classe, qui demande le système depuis le 21 déc. 2026) ne
## créera jamais un champ que personne ne lira. ⚠️ C'est bien SON système qu'on interroge, pas celui de la partie : une
## classe d100 peut très bien être lue pendant qu'on joue à autre chose (l'arène fait exactement ça).
func rouler_les_points_de_depart() -> Dictionary:
	var valeurs := {}
	for cle in points_de_depart:
		var nom := str(cle)
		if not GameConstants.est_une_caracteristique_de_classe(nom, systeme):
			continue
		var formule := str(points_de_depart[cle]).strip_edges()
		if formule.is_empty():
			continue
		valeurs[nom] = DiceUtils.get_value(formule)
	return valeurs


## Cette classe donne-t-elle ses propres valeurs de départ ? La question que pose un appelant qui peut choisir
## entre la base du système et la sienne (voir rouler_les_points_de_depart, et l'écran de création).
func a_des_points_de_depart() -> bool:
	for cle in points_de_depart:
		if str(points_de_depart[cle]).strip_edges() != "":
			return true
	return false


## ==============================================================================
## INTERFACE
## ==============================================================================

## ⭐⭐⭐⭐⭐ `par_sa_voie` (7 janv. 2027, réponse de l'auteur : « pour est_lanceur() oui il doit prendre la sous-classe en
## compte si elle procure des emplacements ») : LA LIGNE DE MAGIE D'UN PERSONNAGE QUI N'EST LANCEUR QUE PAR SA VOIE.
##
## ⚠️⚠️ LA DÉFINITION NE PEUT PAS LE DEVINER — elle ne lit que ses propres champs, jamais la voie de la fiche —, donc
## c'est l'APPELANT qui le lui dit (voir `FicheEntite.est_lanceur_par_sa_voie`, et son seul appelant, le journal de
## naissance) : au lieu d'annoncer « pas de magie » à un chevalier occultiste qui en a, la ligne dit d'où elle lui vient.
## ⚠️ Le défaut (`false`) laisse le résumé EXACTEMENT tel qu'avant pour tout le catalogue d'aujourd'hui — c'est ce que
## lisent la bibliothèque de classes et les essais, qui n'ont pas de personnage en main.
## ⚠️ Elle est lue par `Tests/test_sous_classes.gd` (les deux faces : « sans voie, rien ne change » et le cas de l'auteur).
func get_resume(par_sa_voie: bool = false) -> String:
	var morceaux := PackedStringArray()
	morceaux.append("%s · dé de vie %s" % [nom, de_vie])
	morceaux.append("attaque %s" % GameConstants.formater_modificateur(get_attaque(1)))
	if get_attaques_maximum() > 1:
		morceaux.append("jusqu'à %d attaques" % get_attaques_maximum())
	if niveau_max > 0:
		morceaux.append("niveau max %d" % niveau_max)
	# COMMENT la classe grandit (pourcentages, gains fixes, points à répartir) : c'est la croissance
	# qui en parle, et elle seule le sait. Une classe sans croissance n'ajoute rien du tout.
	if croissance != null:
		var croissance_texte := croissance.get_resume()
		if not croissance_texte.is_empty():
			morceaux.append(croissance_texte)
	match style_magie:
		GameConstants.StyleMagie.SLOTS:
			morceaux.append("magie à emplacements" + (" (mémorisation)" if memorisation_requise else ""))
		GameConstants.StyleMagie.MIXTE:
			morceaux.append("magie mixte" + (" (mémorisation)" if memorisation_requise else ""))
		_:
			# ⚠️⚠️ TROIS RÉPONSES, ET PAS DEUX (7 janv. 2027) : la classe peut ne pas être lanceuse ELLE-MÊME et l'être par
			# sa voie — c'est l'auteur, mot pour mot, et la ligne le dit au lieu de se taire (voir la doc de `par_sa_voie`).
			if est_lanceur():
				morceaux.append("magie à mana")
			elif par_sa_voie:
				morceaux.append("magie par sa voie")
			else:
				morceaux.append("pas de magie")
	if not competences.is_empty():
		var comps := PackedStringArray()
		for nom_competence in competences:
			var bonus := int(competences[nom_competence])
			if bonus != 0:
				comps.append("%s %s" % [nom_competence, GameConstants.formater_modificateur(bonus)])
		if not comps.is_empty():
			morceaux.append("compétences " + ", ".join(comps))
	# ⭐⭐⭐ LE TRAIT DE SAUVEGARDE CONDITIONNEL (25 déc. 2026 — demande de l'auteur : « oui c'est toujours intéressant
	# de l'avoir dans le résumé ») : « sauvegarde +2 contre Peur ». ⚠️ La phrase est écrite par le CATALOGUE
	# (`Statuts.formater_le_bonus_contre`, qui sait nommer un type) et une classe dont le dictionnaire est VIDE n'ajoute
	# AUCUNE ligne — même règle que pour la race, qui a le même champ.
	var bonus_conditionnel := Statuts.formater_le_bonus_contre(bonus_sauvegarde_contre)
	if not bonus_conditionnel.is_empty():
		morceaux.append("sauvegarde " + bonus_conditionnel)
	if systeme != GameConstants.SystemeRegles.D20:
		morceaux.append("règles " + GameConstants.get_nom_systeme(systeme))
	if not exigences.is_empty():
		var prerequis := PackedStringArray()
		for stat in exigences:
			prerequis.append("%s %d" % [stat, int(exigences[stat])])
		morceaux.append("prérequis " + ", ".join(prerequis))
	return " · ".join(morceaux)
