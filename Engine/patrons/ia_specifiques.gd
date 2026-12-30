class_name IaSpecifiques
extends RefCounted

## ==============================================================================
## LES IA SPÉCIFIQUES — les patrons de monstre du classeur VBA (les « SC_… »)
## ==============================================================================
##
## La colonne « Script » de la table des monstres nomme, pour certaines créatures, une fonction que le
## classeur appelle À LEUR TOUR et AVANT l'IA par défaut. Contrat : vrai = le tour est consommé ; faux =
## rien, ou rien de plus, et l'IA par défaut joue ensuite.
##
## ÇA SE BRANCHE dans `Combat._resoudre_action_monstre`, après le test de paralysie : un monstre paralysé
## ne joue pas son patron.
##
## Un patron = une fonction de ce fichier, avec la ligne du VBA au-dessus pour comparer les deux côte à
## côte. C'est une COROUTINE (`dire()` et `lancer_pouvoir` attendent) : on l'appelle avec `await`.
## Un patron ne voit du combat que les PORTES de ce fichier. Ses noms sont ceux du CLASSEUR
## (« SC_Zio »), écrits dans `FicheEntite.script_ia`.

## Les noms de patrons déjà signalés comme inconnus : un patron non écrit n'avertit qu'une fois (voir `a_joue`).
static var _signales := {}

## OÙ POSER UNE CRÉATURE INVOQUÉE — l'écran en décide, pas ce fichier.
##
## Le classeur posait ses invocations « à la place 1 ou 2 DERRIÈRE la créature » (une ligne de cinq
## emplacements) ; sur une grille il n'y a pas de « derrière ». Chaque écran répond donc par trois portes :
##   • `faire_naitre_pres_de(monstre, modele)` — où poser une créature invoquée (null s'il n'y a pas de place) ;
##   • `remplacer_par(monstre, modele)` — la métamorphose, À LA PLACE de l'ancienne ;
##   • `les_deux_peuvent_fusionner(a, b)` — deux pendants peuvent-ils se rejoindre.
## COULOIR (`Scenes/Battle/combat.gd`) : place 1 ou 2 derrière l'invocateur. GRILLE
## (`Scenes/Battle/combat_tactical.gd`) : case libre à 2 ou 3 cases, forme sur les mêmes cases, fusion à
## portée de déplacement. Les dix-neuf patrons jouent leur tour sur les deux écrans.

## Le dossier où un patron va chercher une créature PAR SON NOM (voir `_monstre`) : c'est celui du
## classeur, puisque les patrons sont ceux de son bestiaire.
const DOSSIER_DES_MONSTRES := "res://Resources/Monsters"

## Le nom du pouvoir des dragons : celui que leurs fiches portent, que leur `ai_block` écarte du tirage de
## l'IA et que le patron va chercher (voir `_frightful_presence`) — trois lectures d'un même mot.
const NOM_DE_LA_PRESENCE := "Frightful Presence"

## L'index des créatures, par leur nom en minuscules — construit une fois, gardé (voir `_monstre`).
static var _catalogue := {}


## ==============================================================================
## 1. LE CARREFOUR
## ==============================================================================

## LA question du crochet : cette créature a-t-elle joué son tour elle-même ?
##
## Vrai = le tour est CONSOMMÉ (le combat ne joue pas l'intention de l'IA). Faux = rien, ou rien de plus :
## l'IA par défaut joue — le cas de tout monstre sans script et des patrons non écrits.
static func a_joue(combat: Node, monstre: FicheEntite) -> bool:
	if monstre == null:
		return false
	var script := monstre.script_ia.strip_edges()
	if script.is_empty():
		return false
	# Aucune barrière de terrain ici : les patrons qui POSENT une créature demandent à l'écran OÙ la poser
	# (voir l'en-tête et `faire_naitre_pres_de` / `remplacer_par` / `les_deux_peuvent_fusionner`).
	match script:
		# ---------------------------------------------------------------------------------------
		# LES DIX-NEUF PATRONS DU CLASSEUR — dans l'ordre de `Docs/VBA/GameScripts.bas`, la ligne du
		# classeur en commentaire de chacun. `SC_Ryuka` manque : hors combat (il renvoie l'équipe à sa
		# ville de départ, `MovePlayer(StartingRow, StartingCol, ...)`) et porté par aucun monstre de d100.
		# Un script inconnu (faute de frappe dans une fiche, patron du d20 à venir) est signalé UNE fois
		# par nom dans le journal (voir `_signales`), puis son tour revient à l'IA normale.
		# ---------------------------------------------------------------------------------------
		"SC_Igglanova":
			return await _igglanova(combat, monstre)
		"SC_Gilguenova":
			return await _gilguenova(combat, monstre)
		"SC_ZolSlug":
			return await _zol_slug(combat, monstre)
		"SC_Bladeright":
			return await _bladeright(combat, monstre)
		"SC_Hakenleft":
			return await _hakenleft(combat, monstre)
		"SC_Arthropod":
			return await _arthropod(combat, monstre)
		"SC_Wiredine":
			return await _wiredine(combat, monstre)
		"SC_InfantWorm":
			return await _infant_worm(combat, monstre)
		"SC_Floatmine":
			return await _floatmine(combat, monstre)
		"SC_Vorpalsphere":
			return await _vorpalsphere(combat, monstre)
		"SC_Commandball":
			return await _commandball(combat, monstre)
		"SC_Tower":
			return await _tower(combat, monstre)
		"SC_Craytube":
			return await _craytube(combat, monstre)
		"SC_Juza":
			return await _juza(combat, monstre)
		"SC_Zio":
			return await _zio(combat, monstre)
		"SC_Xeathoul":
			return await _xeathoul(combat, monstre)
		"SC_Lashiec":
			return await _lashiec(combat, monstre)
		"SC_PDarknessI":
			return await _p_darkness_i(combat, monstre)
		"SC_PDarknessII":
			return await _p_darkness_ii(combat, monstre)
		# ---------------------------------------------------------------------------------------
		# UN PATRON HORS CLASSEUR : la présence terrifiante des dragons de 5e, même contrat que les
		# dix-neuf autres.
		# ---------------------------------------------------------------------------------------
		"SC_FrightfulPresence":
			return await _frightful_presence(combat, monstre)
		_:
			if not _signales.has(script):
				_signales[script] = true
				push_warning(
					"IA spécifique inconnue : « %s » (%s) — son tour est joué par l'IA normale." % [
						script, monstre.nom
					]
				)
			return false


## ==============================================================================
## 2. LES PORTES — ce qu'un patron a le droit de faire
## ==============================================================================

## Dire une phrase et attendre qu'elle soit lue : c'est la ligne de journal du combat.
## Elle BLOQUE tant que le joueur n'a pas validé — un test ne peut donc pas appeler cette porte.
static func dire(combat: Node, texte: String) -> void:
	await combat.dire(texte)


## LANCER UN POUVOIR PAR SON NOM, qu'il soit ou non dans les capacités connues : le
## `GetPowerData("Forceflash")` du classeur — les patrons lancent des pouvoirs que la fiche ne liste pas
## (la « Black wave (powered) » de Zio n'existe que là). Sans cible donnée, le pouvoir part sur une cible
## tirée de l'équipe. Rend faux — et le DIT — si le nom ne correspond à rien au catalogue.
static func lancer_pouvoir(combat: Node, monstre: FicheEntite, nom: String,
		cibles: Array[FicheEntite] = []) -> bool:
	var pouvoir := CatalogueCapacites.get_capacite(nom)
	if pouvoir == null:
		push_warning("Patron d'IA : pouvoir introuvable au catalogue, « %s » (%s)" % [nom, monstre.nom])
		return false
	var visees := cibles
	if visees.is_empty():
		# La catégorie du pouvoir part avec le tirage : le pouvoir est déjà tiré ici, donc l'IA ne
		# s'interdit plus une cible que ce pouvoir-là traverse (voir GameConstants.rarete_perce et
		# IaDeMonstre.cible_ponderee_dans).
		var cible := cible_du_groupe(
			combat, GameConstants.TypeDegats.TRANCHANT, monstre.categorie_de_l_attaque(pouvoir),
			monstre.matiere_de_l_attaque(pouvoir))
		if cible != null:
			visees = [cible] as Array[FicheEntite]
	await combat.lancer_et_annoncer(monstre, pouvoir, visees)
	return true


## FAIRE NAÎTRE UNE CRÉATURE se décide chez l'écran : les patrons appellent DIRECTEMENT
## `Combat.faire_naitre_pres_de` (couloir : place 1 ou 2 derrière l'invocateur ; plateau : case libre à
## 2-3 cases), sans relais ici.


## LA MÉTAMORPHOSE se décide chez l'écran : les patrons appellent `Combat.remplacer_par`, qui pose la
## nouvelle forme À LA PLACE de l'ancienne (place de la ligne ou cases d'un corps).


## RETIRER une créature du champ (une mine qui explose, un pendant absorbé par une fusion). Elle tombe
## simplement à zéro PV : le combat constate la mort juste après l'action (`_verifier_fin_combat`, appelé
## à la fin de chaque tour d'acteur) — pas de seconde façon de mourir.
## Sur une GRILLE ses CASES se rouvrent et son image s'en va, sinon une mine explosée continuerait de
## bloquer le passage ; sur une LIGNE il n'y a rien à libérer, le classeur écrit par-dessus un cadavre
## (voir `Combat.place_libre_derriere`). C'est l'écran qui sait lequel des deux il est (`enlever_du_champ`).
static func retirer_du_plateau(combat: Node, monstre: FicheEntite) -> void:
	if monstre == null:
		return
	monstre.pv_actuels = 0
	combat.enlever_du_champ(monstre)
	combat.rafraichir_l_affichage()


## TROUVER UNE CRÉATURE PAR SON NOM — le `GetLine("Twinarms", msheet)` du classeur.
##
## On cherche par le NOM DE LA FICHE, jamais par le nom de son fichier : la comparaison ignore la casse
## et les espaces de bord, donc le « Sand worm » du classeur retrouve « Sand Worm ». L'index est
## construit UNE fois et gardé. Un nom absent rend null ET le dit.
static func _monstre(nom: String) -> FicheEntite:
	var cle := nom.strip_edges().to_lower()
	if _catalogue.is_empty():
		# On descend d'un niveau, c'est indispensable : `FileUtils.get_files_in_dir` NE DESCEND PAS et les
		# créatures vivent dans un sous-dossier par système (`d100_ps4`, `d20_custom`…). Sans cette
		# descente le catalogue est vide et `_fusion` rend faux.
		_ajouter_au_catalogue(DOSSIER_DES_MONSTRES)
		for sous_dossier in DirAccess.get_directories_at(DOSSIER_DES_MONSTRES):
			_ajouter_au_catalogue(DOSSIER_DES_MONSTRES + "/" + sous_dossier)
	if not _catalogue.has(cle):
		push_warning("Patron d'IA : aucune créature nommée « %s » dans le catalogue." % nom)
		return null
	return _catalogue[cle]


## Verse les fiches d'un dossier dans l'index, par leur nom en minuscules. Le PREMIER nommé gagne :
## l'ordre de lecture est celui du disque (dossiers triés par `get_directories_at`).
static func _ajouter_au_catalogue(dossier: String) -> void:
	for chemin in FileUtils.get_files_in_dir(dossier, ["tres"]):
		var fiche: FicheEntite = load(chemin)
		if fiche == null or fiche.nom.strip_edges().is_empty():
			continue
		var connu := fiche.nom.strip_edges().to_lower()
		if not _catalogue.has(connu):
			_catalogue[connu] = fiche


## CONSOMMER UNE CRÉATURE : elle quitte le plateau sans rien rapporter — le
## « wksheet.Cells(i, 3).Value2 = 0 » du classeur, qui met à zéro l'XP d'une créature que le patron
## absorbe (les deux Zol Slug d'une fusion, l'infant worm qui devient un ver).
##
## Sans ces zéros, une fusion rapporterait deux fois : l'XP de ses deux parents ET celle de la forme
## obtenue.
static func _consommer(combat: Node, monstre: FicheEntite) -> void:
	if monstre == null:
		return
	monstre.xp_donnee = 0
	retirer_du_plateau(combat, monstre)


## ==============================================================================
## 3. LES YEUX — ce qu'un patron a le droit de LIRE
## ==============================================================================

## Une cible dans l'équipe du joueur, tirée comme le fait l'IA (résistances comprises).
## À appeler SEULEMENT si le patron a besoin d'une cible : le classeur en tirait une d'avance pour tous
## les patrons, ce qui consommait un tirage même quand le script s'en moquait.
## `categorie_source` : la catégorie de ce qui va frapper, quand le patron la connaît ; laissée à son
## défaut, le tirage reste celui d'avant.
static func cible_du_groupe(combat: Node,
		element: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT,
		categorie_source: GameConstants.Rarete = GameConstants.Rarete.AUCUN,
		matiere_source: GameConstants.Matiere = GameConstants.Matiere.AUCUNE) -> FicheEntite:
	return combat.choisir_cible_equipe_ponderee(
		combat.les_joueurs_du_combat(), element, categorie_source, matiere_source)


## Les membres VIVANTS de l'équipe du joueur (le « on frappe tout le monde » du classeur).
static func les_joueurs(combat: Node) -> Array[FicheEntite]:
	var vivants: Array[FicheEntite] = []
	for membre in combat.les_joueurs_du_combat():
		if membre != null and membre.est_vivant():
			vivants.append(membre)
	return vivants


## Tous les monstres VIVANTS, tous groupes confondus : c'est le `GetNumAlive(enemy)` du classeur, qui
## compte les ennemis du champ de bataille entier (les Xe-a-thoul s'en servent pour vérifier qu'ils
## sont bien trois).
static func les_monstres_vivants(combat: Node) -> Array[FicheEntite]:
	var vivants: Array[FicheEntite] = []
	for groupe: GroupeEnnemis in combat.les_groupes_ennemis():
		vivants.append_array(groupe.get_vivants())
	return vivants


## Combien de monstres vivants sur le champ de bataille.
static func vivants_ennemis(combat: Node) -> int:
	return les_monstres_vivants(combat).size()


## LE VIVANT QUI SUIT, dans l'ordre du champ de bataille — le `GetNextAlive(i)` du classeur. Rend null
## s'il n'y a plus personne après lui.
##
## Les patrons regardent la BANDE, pas la case voisine : le classeur lisait `i + 1`, `i + 2` sur la feuille,
## où les lignes voisines étaient les camarades du même groupe ; ici l'ordre est celui des groupes et de
## leurs membres (`les_monstres_vivants`). On ne boucle pas : après le dernier, il n'y a personne.
static func le_vivant_apres(combat: Node, monstre: FicheEntite) -> FicheEntite:
	var vivants := les_monstres_vivants(combat)
	var index := vivants.find(monstre)
	if index < 0 or index + 1 >= vivants.size():
		return null
	return vivants[index + 1]


## Combien de vivants dans SON groupe : le test des créatures qui se métamorphosent quand la meute est
## morte (l'infant worm du classeur).
static func vivants_du_groupe(combat: Node, monstre: FicheEntite) -> int:
	var groupe := le_groupe_de(combat, monstre)
	return 0 if groupe == null else groupe.get_vivants().size()


## Le groupe auquel appartient cette créature (ou null si elle n'est plus sur le plateau).
static func le_groupe_de(combat: Node, monstre: FicheEntite) -> GroupeEnnemis:
	for groupe: GroupeEnnemis in combat.les_groupes_ennemis():
		if groupe.membres.has(monstre):
			return groupe
	return null


## L'emplacement d'un groupe, par son index (0…4).
static func groupe_du_slot(combat: Node, index_slot: int) -> GroupeEnnemis:
	for groupe: GroupeEnnemis in combat.les_groupes_ennemis():
		if groupe.index_slot == index_slot:
			return groupe
	return null


## Les PV d'une créature, en pourcentage ENTIER tronqué — le `GetHPPercent` du classeur.
static func pourcentage_de_pv(monstre: FicheEntite) -> int:
	if monstre == null:
		return 0
	return int(100.0 * float(monstre.pv_actuels) / float(maxi(1, monstre.get_pv_max_totale())))


## Une statistique d'une créature, TOTALE (base + objets + états), par sa clé du moteur
## (« force », « agilite », « defense »…) — la lecture du « E-For » du classeur.
static func lire_une_stat(monstre: FicheEntite, cle: String) -> int:
	if monstre == null:
		return 0
	return monstre.get_stat_totale(cle)


## --- Les deux mémoires d'un patron (les `STATE_SCRIPT_1/2` du classeur) ---
##
## `numero` vaut 1 ou 2. Le combat les remet à zéro au début de chaque rencontre (voir
## Combat.remettre_les_usages_a_neuf).
##
## Ce sont les `STATE_SCRIPT_1/2` du classeur et ils ne portent AUCUNE règle de jeu : ce que « le n°1 est
## posé » veut dire appartient au patron qui les lit (voir `_zio`), jamais à ce fichier.

static func poser_le_drapeau(monstre: FicheEntite, numero: int) -> void:
	if not _drapeau_valide(monstre, numero):
		return
	if numero == 1:
		monstre.script_1 = true
	else:
		monstre.script_2 = true


static func lever_le_drapeau(monstre: FicheEntite, numero: int) -> void:
	if not _drapeau_valide(monstre, numero):
		return
	if numero == 1:
		monstre.script_1 = false
	else:
		monstre.script_2 = false


static func a_le_drapeau(monstre: FicheEntite, numero: int) -> bool:
	if not _drapeau_valide(monstre, numero):
		return false
	return monstre.script_1 if numero == 1 else monstre.script_2


## Un drapeau qui n'existe pas est une faute de frappe dans un patron : on le dit plutôt que de la
## laisser passer pour un faux silencieux.
static func _drapeau_valide(monstre: FicheEntite, numero: int) -> bool:
	if monstre == null:
		return false
	if numero != 1 and numero != 2:
		push_warning("Patron d'IA : le drapeau n°%d n'existe pas (1 ou 2, voir STATE_SCRIPT_1/2)." % numero)
		return false
	return true


## ==============================================================================
## 4. LES PATRONS
## ==============================================================================
##
## Un patron par fonction, avec la ligne du classeur au-dessus (voir l'en-tête de ce fichier).

## LA CRÉATURE EST-ELLE EN TÊTE ? — le « i <> GetLine("Enemy", wksheet) + 1 » du classeur (« must be first
## monster in order! ») : est-elle la PREMIÈRE vivante du champ de bataille.
##
## C'est la garde des cinq patrons d'invocation : sans elle, chaque créature de la bande invoquerait à
## son tour et la rencontre se remplirait toute seule.
static func _est_en_tete(combat: Node, monstre: FicheEntite) -> bool:
	var vivants := les_monstres_vivants(combat)
	return not vivants.is_empty() and vivants[0] == monstre


## La « première place libre derrière » vit chez le COULOIR (`Combat.place_libre_derriere`), sa réponse à
## la porte `faire_naitre_pres_de` ; sur une grille la même question se pose autrement (case libre à 2 ou
## 3 cases de l'invocateur).


## Poser une créature à la place choisie appartient à `faire_naitre_pres_de`. Deux règles valent pour les
## deux terrains :
##
## La créature arrive NEUVE (PV pleins, sa propre XP, `GroupeEnnemis.accueillir`), que la place soit vide
## ou qu'un CADAVRE l'occupe — le dernier paramètre `True` du `CopyDataObject(...)` du classeur.
##
## L'XP du cadavre écrasé n'est pas perdue, elle est déjà comptée : un mort a versé la sienne à sa mort, il
## n'y a rien à rattraper — et surtout pas un second versement, qui doublerait la récompense.


## L'INVOCATION PAR HASARD — les deux algues, qui ne poussent que sur un tirage.
##
##     a = RandomInt(1, 100)                    ' tiré AVANT la sanity check
##     If i <> GetLine("Enemy", wksheet) + 1 Then Exit Function
##     If wksheet.Cells(i + 1, j).Value2 = 0 And a < 75 Then ...   ' sinon la 3e place (i + 2)
##
## Le tirage passe AVANT TOUT, même avant la sanity check, et n'est fait QU'UNE fois pour le tour : `a < 75`
## est écrit dans les deux branches mais `a` n'est tiré qu'une fois, et l'ordre des tirages est sacré. Sous
## le seuil, la créature ne fait rien du tout (la fonction rend faux) : ce n'est pas une action.
##
## RÉSOUDRE UNE INVOCATION D'EFFET (l'effet `INVOCATION`, un dictionnaire « formule → fiche ») : une CLÉ au
## hasard, sa formule, et AUTANT de créatures que la formule le dit — la valeur de la clé étant la fiche de
## ce qui vient. Chaque créature naît par la PORTE DE L'ÉCRAN (`faire_naitre_pres_de`), qui dit non quand il
## n'y a plus de place ; la case visée doit être LIBRE. Sur la grille, la CAPACITÉ part avec l'appel et donne
## sa portée (celle de sa fiche : `range_squares`, ou la bande `portee` à défaut), là où les patrons d'IA
## gardent leur règle à eux (2-3 cases de l'invocateur).
##
## Rend les PHRASES à journaliser, comme toute capacité (voir `Combat.executer_capacite`) : l'écran les ajoute
## à son tour. D'où une fonction SYNCHRONE, là où `_invoquer_par_hasard` attend l'animation d'un message.
static func resoudre_une_invocation(ecran: Node, lanceur: FicheEntite, effet: EffetCapacite,
		capacite: FicheCapacite = null, cases_visees: Array[Vector2i] = [] as Array[Vector2i]) -> Array[String]:
	var phrases: Array[String] = []
	if ecran == null or lanceur == null or effet == null or effet.invocations.is_empty():
		return phrases
	var cles: Array = effet.invocations.keys()
	var cle: Variant = cles[DiceUtils.random_int(0, cles.size() - 1)]
	var modele: FicheEntite = effet.invocations[cle] as FicheEntite
	if modele == null:
		return phrases
	var combien := maxi(0, DiceUtils.get_value(str(cle)))
	var nes := 0
	for i in range(combien):
		if ecran.faire_naitre_pres_de(lanceur, modele, capacite, cases_visees) == null:
			break
		nes += 1
	if nes <= 0:
		return phrases
	if nes == 1:
		phrases.append(Traduction.texte("PATRON_IA_INVOCATION_TEXT_APPARAIT") % modele.nom)
	else:
		phrases.append(Traduction.texte("PATRON_IA_INVOCATION_TEXT_SINON") % [nes, modele.nom])
	return phrases


static func _invoquer_par_hasard(combat: Node, monstre: FicheEntite, nom_de_la_creature: String,
		message: String, chance: int) -> bool:
	var tirage := DiceUtils.random_int(1, 100)
	if not _est_en_tete(combat, monstre) or tirage > chance:
		return false
	# Où elle pousse se décide chez l'écran : place 1 ou 2 derrière dans le couloir, case LIBRE à 2-3 cases
	# sur la grille. La porte rend null quand il n'y a pas de place, et le patron dit alors faux — c'est ce
	# faux que le Commandball lit comme « j'ai mes deux mines ».
	var creature := _monstre(nom_de_la_creature)
	if creature == null or combat.faire_naitre_pres_de(monstre, creature) == null:
		return false
	await dire(combat, message % monstre.nom)
	return true


## L'INVOCATION DES TROIS MACHINES — pas de tirage du tout : la créature arrive dès qu'il y a de la place
## derrière elles.
##
##     SC_Tower = False
##     If i <> GetLine("Enemy", wksheet) + 1 Then Exit Function
##     k = GetCol("HP", wksheet)
##     If wksheet.Cells(i + 1, k).Value2 = 0 Then ... "Floatmine1" ...
##     ElseIf wksheet.Cells(i + 2, k).Value2 = 0 Then ... "Floatmine2" ...
##
## Elle rend faux quand elle n'est pas en tête, et faux aussi quand ses deux places sont prises : c'est ce
## second faux que `SC_Commandball` et `SC_Craytube` lisent comme « j'ai mes deux créatures ».
static func _invoquer_sans_hasard(combat: Node, monstre: FicheEntite, nom_de_la_creature: String,
		message: String) -> bool:
	if not _est_en_tete(combat, monstre):
		return false
	# Où elle se pose est la réponse de l'écran (voir `_invoquer_par_hasard`) ; son « pas de place » garde
	# sa seconde lecture : le Commandball et la Craytube y voient « j'ai déjà mes deux créatures ».
	var creature := _monstre(nom_de_la_creature)
	if creature == null or combat.faire_naitre_pres_de(monstre, creature) == null:
		return false
	await dire(combat, message % monstre.nom)
	return true


## GameScripts.bas:819 — « <nom> is growing a xanafalgue from its body! » : 75 % par tour, en 2e ou 3e place.
static func _igglanova(combat: Node, monstre: FicheEntite) -> bool:
	return await _invoquer_par_hasard(combat, monstre, "Xanafalgue",
		Traduction.texte("PATRON_IA_IGGLANOVA_TEXT"), 75)


## GameScripts.bas:854 — la même chose en gicefalgue : c'est tout ce qui sépare les deux sœurs.
static func _gilguenova(combat: Node, monstre: FicheEntite) -> bool:
	return await _invoquer_par_hasard(combat, monstre, "Gicefalgue",
		Traduction.texte("PATRON_IA_GILGUENOVA_TEXT"), 75)


## LE CŒUR D'UNE FUSION — les cinq patrons de ce moule ne diffèrent que par deux mots : le script que
## porte LE PENDANT, et le nom de la forme obtenue.
##
## Le classeur, une fois pour toutes (`SC_Bladeright`, 922 ; `SC_ZolSlug`, 889 ; `SC_Arthropod`, 988) :
##
##     j = GetNumAlive(enemy)
##     If j = 2 Then                                          ' il ne reste QUE deux ennemis vivants
##         j = GetNextAlive(i)                                ' le vivant qui suit
##         If i <> j And wksheet.Cells(j, n).Value2 = "SC_Hakenleft" Then   ' c'est bien mon pendant
##             ... "are fusioning!" ... XP et PV des deux à zéro (Cells(i, 3) et Cells(i, n)) ...
##             Call CopyDataObject(GetLine("Twinarms", msheet), GetLine("Enemy", wksheet) + 1, ...)
##
## Il rend faux quand la fusion n'a pas lieu : le monstre joue alors son tour normalement.
## Après la fusion les deux parents sont morts, la forme obtenue arrive avec ses PV pleins et sa propre
## XP : le classeur met leur XP à zéro JUSTE AVANT, la récompense est la forme obtenue.
## Le classeur ne regarde que le vivant qui suit (`GetNextAlive`) : la fusion part donc quand les deux
## pendants se suivent dans l'ordre — on ne boucle pas pour rattraper un pendant placé avant soi.
static func _fusion(combat: Node, monstre: FicheEntite, script_du_pendant: String,
		nom_de_la_forme: String) -> bool:
	if vivants_ennemis(combat) != 2:
		return false
	var pendant := le_vivant_apres(combat, monstre)
	if pendant == null or pendant.script_ia.strip_edges() != script_du_pendant:
		return false
	# Il faut aussi qu'ils puissent se rejoindre : la DISTANCE appartient au terrain (le couloir n'en
	# connaît pas, ses places se suivent ; la grille compte les cases), donc c'est l'écran qui répond — et
	# il répond toujours VRAI dans le couloir, où la fusion garde sa règle du « vivant qui suit ».
	if not combat.les_deux_peuvent_fusionner(monstre, pendant):
		return false
	var forme := _monstre(nom_de_la_forme)
	if forme == null:
		# Une donnée manquante ne doit pas tuer les deux parents pour rien : on ne fusionne pas, et le
		# monstre joue son tour normalement.
		return false
	await dire(combat, Traduction.texte("PATRON_IA_FUSION_TEXT") % [monstre.nom, pendant.nom])
	_consommer(combat, monstre)
	_consommer(combat, pendant)
	# La forme obtenue prend la place du premier des deux — le « GetLine("Enemy") + 1 » du classeur, la
	# première place du champ de bataille, que le premier parent occupe. Sur une grille, elle prend SES
	# CASES : une fusion ne déplace pas la créature obtenue.
	combat.remplacer_par(monstre, forme)
	return true


## GameScripts.bas:889 — « <nom> and <nom> are fusioning! » : les deux Zol Slug deviennent un Meta Slug.
##     'Sanity check to be sure it's a second zol slug that remains
##     If i <> j And wksheet.Cells(j, n).Value2 = "SC_ZolSlug" Then ... "Meta Slug" ...
static func _zol_slug(combat: Node, monstre: FicheEntite) -> bool:
	return await _fusion(combat, monstre, "SC_ZolSlug", "Meta Slug")


## GameScripts.bas:922 — Bladeright + Hakenleft deviennent un Twinarms.
##     'Sanity check to be sure it's a hakenleft that remains
##     If i <> j And wksheet.Cells(j, n).Value2 = "SC_Hakenleft" Then ... "Twinarms" ...
static func _bladeright(combat: Node, monstre: FicheEntite) -> bool:
	return await _fusion(combat, monstre, "SC_Hakenleft", "Twinarms")


## GameScripts.bas:955 — le même, dans l'autre sens : c'est le Hakenleft qui fusionne avec le Bladeright.
##     'Sanity check to be sure it's a bladeright that remains
##     If i <> j And wksheet.Cells(j, n).Value2 = "SC_Bladeright" Then ... "Twinarms" ...
static func _hakenleft(combat: Node, monstre: FicheEntite) -> bool:
	return await _fusion(combat, monstre, "SC_Bladeright", "Twinarms")


## GameScripts.bas:988 — Arthropod + Wiredine deviennent un Lifedeleter.
##     'Sanity check to be sure it's a wiredine that remains
##     If i <> j And wksheet.Cells(j, n).Value2 = "SC_Wiredine" Then ... "Lifedeleter" ...
static func _arthropod(combat: Node, monstre: FicheEntite) -> bool:
	return await _fusion(combat, monstre, "SC_Wiredine", "Lifedeleter")


## GameScripts.bas:1021 — le même, de l'autre bord.
##     'Sanity check to be sure it's an arthropod that remains
##     If i <> j And wksheet.Cells(j, n).Value2 = "SC_Arthropod" Then ... "Lifedeleter" ...
static func _wiredine(combat: Node, monstre: FicheEntite) -> bool:
	return await _fusion(combat, monstre, "SC_Arthropod", "Lifedeleter")


## GameScripts.bas:1054 — « <nom> is morphing into a sand worm! » : le dernier des siens devient un ver.
##
##     SC_InfantWorm = False
##     j = GetNumAlive(enemy)
##     If j = 1 Then
##         Call SetBattleLabel(... & " is morphing into a sand worm!", ...)
##         wksheet.Cells(i, 3).Value2 = 0 : wksheet.Cells(i, j).Value2 = 0   ' XP puis PV à zéro
##         Call CopyDataObject(GetLine("Sand worm", msheet), GetLine("Enemy", wksheet) + 1, ...)
##         SC_InfantWorm = True
##     End If
##
## « GetNumAlive(enemy) = 1 » veut dire : il est le DERNIER ENNEMI VIVANT DE LA RENCONTRE, pas le dernier de
## sa bande. Les trois lignes sont dans cet ordre : XP à zéro, PV à zéro, puis la créature neuve — le ver
## arrive avec ses PV pleins et sa propre XP, l'asticot ne rapporte rien.
## Le ver naît à la première place (`GetLine("Enemy") + 1`), comme les formes des fusions ; comme l'asticot
## est le seul vivant, cette place est la sienne. Le reste du VBA ne fait que redimensionner l'image du
## monstre : de la mise en page, pas du jeu.
static func _infant_worm(combat: Node, monstre: FicheEntite) -> bool:
	if vivants_ennemis(combat) != 1:
		return false
	var ver := _monstre("Sand Worm")
	if ver == null:
		return false
	await dire(combat, Traduction.texte("PATRON_IA_INFANT_WORM_TEXT") % monstre.nom)
	_consommer(combat, monstre)
	# La première place, qui est la sienne puisqu'il est le dernier vivant : la métamorphose se pose À SA
	# PLACE — sa place de la ligne, ou ses cases sur une grille (voir la porte de l'écran).
	combat.remplacer_par(monstre, ver)
	return true


## L'ORDRE D'UN COMMANDEUR — le classeur regardait les trois premières lignes ennemies pour vérifier
## qu'il s'agissait bien de « un Commandball, une mine, une mine ». C'est la garde de `_floatmine` : sous un
## commandeur, les mines attendent son ordre. On lit le `script_ia` des trois premiers VIVANTS, dans
## l'ordre du champ de bataille — pas une case.
static func _la_bande_est_commande(combat: Node) -> bool:
	var vivants := les_monstres_vivants(combat)
	if vivants.size() < 3:
		return false
	return vivants[0].script_ia.strip_edges() == "SC_Commandball" \
		and vivants[1].script_ia.strip_edges() == "SC_Floatmine" \
		and vivants[2].script_ia.strip_edges() == "SC_Floatmine"


## GameScripts.bas:1080 — une mine : « <nom> explode on <cible> » ou « <nom> is waiting! ».
##
##     SC_Floatmine = True
##     a = RandomInt(1, 100)
##     If [k] = "SC_Commandball" And [k+1] = "SC_Floatmine" And [k+2] = "SC_Floatmine" Then isCommand = True
##     If (a < 75 And Not isCommand) Then
##         ... GetPowerData("Explosion") ...
##         wksheet.Cells(i, 3).Value2 = 0      ' l'XP qu'elle donnait
##         wksheet.Cells(i, n).Value2 = 0      ' elle-même, à zéro PV
##     Else
##         ... " is waiting!" ...
##     End If
##
## Elle rend TOUJOURS vrai : `SC_Floatmine = True` est écrit AVANT le tirage, donc une mine qui attend
## CONSOMME son tour — elle ne joue jamais l'IA par défaut.
## La garde `isCommand` : une mine rangée derrière son commandeur n'explose pas toute seule, c'est lui qui
## la fait sauter (voir `SC_Commandball`).
static func _floatmine(combat: Node, monstre: FicheEntite) -> bool:
	if DiceUtils.random_int(1, 100) < 75 and not _la_bande_est_commande(combat):
		var cible := cible_du_groupe(combat)
		await dire(combat, Traduction.texte("PATRON_IA_FLOATMINE_TEXT_EXPLOSE") % [
			monstre.nom, cible.nom if cible != null else Traduction.texte("PATRON_IA_FLOATMINE_TEXT_ADVERSAIRE")])
		var visees: Array[FicheEntite] = []
		if cible != null:
			visees = [cible] as Array[FicheEntite]
		await lancer_pouvoir(combat, monstre, "Explosion", visees)
		retirer_du_plateau(combat, monstre)
		return true
	await dire(combat, Traduction.texte("PATRON_IA_FLOATMINE_TEXT_ATTEND") % monstre.nom)
	return true


## GameScripts.bas:1101 — la sphère vorpale : la même vie qu'une mine, en pouvoir cyanique.
##
##     SC_Vorpalsphere = True
##     If a < 75 Then ... GetPowerData("Cyanicbomb") ... XP puis PV à zéro ...
##     Else ... " is waiting!" ...
##
## Elle n'a pas de commandeur : la garde de la mine n'existe pas ici. Son tour est consommé dans les deux
## cas, comme elle (`True` écrit avant le tirage).
static func _vorpalsphere(combat: Node, monstre: FicheEntite) -> bool:
	if DiceUtils.random_int(1, 100) < 75:
		var cible := cible_du_groupe(combat)
		await dire(combat, Traduction.texte("PATRON_IA_FLOATMINE_TEXT_EXPLOSE") % [
			monstre.nom, cible.nom if cible != null else Traduction.texte("PATRON_IA_FLOATMINE_TEXT_ADVERSAIRE")])
		var visees: Array[FicheEntite] = []
		if cible != null:
			visees = [cible] as Array[FicheEntite]
		await lancer_pouvoir(combat, monstre, "Cyanicbomb", visees)
		retirer_du_plateau(combat, monstre)
		return true
	await dire(combat, Traduction.texte("PATRON_IA_FLOATMINE_TEXT_ATTEND") % monstre.nom)
	return true


## GameScripts.bas:1118 — le commandeur : une mine, une deuxième, puis la détonation de toute la bande.
##
##     SC_Commandball = False
##     If i <> GetLine("Enemy", wksheet) + 1 Then Exit Function
##     If wksheet.Cells(i + 1, k).Value2 = 0 Then ... "Floatmine1" ...
##     ElseIf wksheet.Cells(i + 2, k).Value2 = 0 Then ... "Floatmine2" ...
##     Else
##         If [j] = "SC_Commandball" And [j+1] = "SC_Floatmine" And [j+2] = "SC_Floatmine" Then isCommand = True
##         If Not isCommand Then Exit Sub
##         ... GetPowerData("Detonation") sur chaque vivant de l'équipe ...
##         wksheet.Cells(i + 1, 3).Value2 = 0 : wksheet.Cells(i + 1, k).Value2 = 0
##         wksheet.Cells(i + 2, 3).Value2 = 0 : wksheet.Cells(i + 2, k).Value2 = 0
##         SC_Commandball = True
##     End If
##
## Le « Else » est sa vraie raison d'être : quand ses deux mines sont en place, le commandeur ne cherche
## plus à en poser une troisième — il fait tout sauter, mines comprises. Sans ce cas, les mines
## attendraient un ordre qui ne vient jamais.
## La détonation ne part que si la bande est bien « commandeur, mine, mine » : on la relit avec
## `_la_bande_est_commande`. Les deux mines meurent dans l'explosion, et sans XP (les quatre zéros de la
## fin). Le message du classeur est « send a detonation command! », le « send » sans S est de lui.
static func _commandball(combat: Node, monstre: FicheEntite) -> bool:
	if await _invoquer_sans_hasard(combat, monstre, "Floatmine", Traduction.texte("PATRON_IA_COMMANDBALL_TEXT_EMET_AVERTISSEMENT")):
		return true
	if not _la_bande_est_commande(combat):
		return false
	var mines := les_monstres_vivants(combat)
	await dire(combat, Traduction.texte("PATRON_IA_COMMANDBALL_TEXT_ENVOIE_ORDRE") % monstre.nom)
	await lancer_pouvoir(combat, monstre, "Detonation", les_joueurs(combat))
	_consommer(combat, mines[1])
	_consommer(combat, mines[2])
	return true


## GameScripts.bas:1168 — la tour : exactement le commandeur, sans le « Else ». Elle pose ses mines et n'en
## fait rien d'autre.
static func _tower(combat: Node, monstre: FicheEntite) -> bool:
	return await _invoquer_sans_hasard(combat, monstre, "Floatmine", Traduction.texte("PATRON_IA_COMMANDBALL_TEXT_EMET_AVERTISSEMENT"))


## GameScripts.bas:1202 — la lampe à rayons : un SatMinion, un deuxième, puis le canon à charge sur toute
## l'équipe.
##
##     SC_Craytube = False
##     If i <> GetLine("Enemy", wksheet) + 1 Then Exit Function
##     If wksheet.Cells(i + 1, k).Value2 = 0 Then ... "SatMinion1" ...
##     ElseIf wksheet.Cells(i + 2, k).Value2 = 0 Then ... "SatMinion2" ...
##     Else
##         If [j] = "SC_Craytube" And InStr(1, Cells(j + 1, 1), "SatMinion") And InStr(1, Cells(j + 1, 1), "SatMinion") Then isCommand = True
##         If Not isCommand Then Exit Sub
##         ... GetPowerData("ChargeCanon") sur chaque vivant de l'équipe ...
##         SC_Craytube = True
##     End If
##
## Le classeur écrit deux fois de suite la même case (`Cells(j + 1, 1)`) : c'est une coquille, il voulait
## de toute évidence j+1 PUIS j+2 — sa ligne de condition est « moi, un SatMinion, un SatMinion ». On lit
## donc bien les DEUX créatures qui suivent.
## Le canon ne tue pas les SatMinion : contrairement aux mines du commandeur, le classeur ne touche pas à
## leurs PV ici. La lampe tire, et sa suite reste debout pour le tour suivant.
static func _craytube(combat: Node, monstre: FicheEntite) -> bool:
	if await _invoquer_sans_hasard(combat, monstre, "SatMinion", Traduction.texte("PATRON_IA_COMMANDBALL_TEXT_EMET_AVERTISSEMENT")):
		return true
	if not _est_en_tete(combat, monstre):
		return false
	var suite := les_monstres_vivants(combat)
	if suite.size() < 3 or not suite[1].nom.contains("SatMinion") or not suite[2].nom.contains("SatMinion"):
		return false
	await dire(combat, Traduction.texte("PATRON_IA_CRAYTUBE_TEXT_UTILISE_CANON") % monstre.nom)
	await lancer_pouvoir(combat, monstre, "ChargeCanon", les_joueurs(combat))
	return true
##     SC_Juza = False
##     j = GetHPPercent(i, wksheet)
##     If j <= 25 And RandomInt(1, 100) <= 70 Then
##         For a = 1 To party(0)          ' toute l'équipe ENCORE VIVANTE
##             ... GetPowerData("Forceflash")
##         SC_Juza = True
##
## Il rend faux quand il ne déclenche pas : l'IA par défaut joue alors son tour à sa place — c'est ce qui le
## sépare des bombes, qui consomment toujours. Le pourcentage de PV est lu AVANT le jet.
static func _juza(combat: Node, monstre: FicheEntite) -> bool:
	if pourcentage_de_pv(monstre) <= 25 and DiceUtils.random_int(1, 100) <= 70:
		await dire(combat, Traduction.texte("PATRON_IA_JUZA_TEXT") % monstre.nom)
		await lancer_pouvoir(combat, monstre, "Forceflash", les_joueurs(combat))
		return true
	return false


## GameScripts.bas:1263 — la barrière de magie, puis le pouvoir de Dark Force.
##
##     SC_Zio = False
##     If wksheet.Cells(i, GetCol("For", wksheet)).Value2 >= 255 Then   ' la barrière est debout
##         If GetStatus(i, STATE_SCRIPT_2) Then ... GetPowerData("Black wave (powered)") ...
##         Else Call ApplyStatus(i, STATE_SCRIPT_2)
##     ElseIf Not GetStatus(i, STATE_SCRIPT_1) Then
##         wksheet.Cells(i, GetCol("E-Agi", wksheet)).Value2 = 0
##         Call ApplyPower(i, i, GetPowerData("Magic barrier")) : ApplyStatus(i, STATE_SCRIPT_1)
##     End If
##
## La barrière se lit à la FORCE (>= 255) : c'est ainsi que le sort « Magic barrier » se fait reconnaître, il
## pousse la Force au maximum. On lit donc la MÊME chose que le classeur, `lire_une_stat(monstre, "force")`.
## Il est le seul à se servir des DEUX drapeaux : n°1 « la barrière est posée », n°2 « j'ai chargé mon
## pouvoir ». Barrière debout + n°2 = il frappe ; barrière debout sans n°2 = il charge.
## « Magic barrier » est un renfort (type BOOST) qui vise TOUTES les statistiques (AllStats) à +255 : d'où la
## Force au maximum comme signature. Le `E-Agi = 0` du VBA est une écriture de constante, pas une mesure : le
## Dispel qui casse la barrière (le PsychoWand de la seconde rencontre) réinitialise les valeurs temporaires
## à 0. Le patron le constate seul : plus de barrière ⇒ drapeau n°1 déjà posé ⇒ il rend faux, et Zio joue une
## IA normale.
static func _zio(combat: Node, monstre: FicheEntite) -> bool:
	if lire_une_stat(monstre, "force") >= 255:
		if a_le_drapeau(monstre, 2):
			var cible := cible_du_groupe(combat)
			await dire(combat, Traduction.texte("PATRON_IA_ZIO_TEXT_LANCE_VAGUE") % [
				monstre.nom, cible.nom if cible != null else Traduction.texte("PATRON_IA_FLOATMINE_TEXT_ADVERSAIRE")])
			var visees: Array[FicheEntite] = []
			if cible != null:
				visees = [cible] as Array[FicheEntite]
			await lancer_pouvoir(combat, monstre, Traduction.texte("PATRON_IA_ZIO_TEXT_BLACK_WAVE"), visees)
		else:
			await dire(combat, Traduction.texte("PATRON_IA_ZIO_TEXT_SINON") % monstre.nom)
			poser_le_drapeau(monstre, 2)
		return true
	if not a_le_drapeau(monstre, 1):
		await dire(combat, Traduction.texte("PATRON_IA_ZIO_TEXT_ERIGE_SA") % monstre.nom)
		await lancer_pouvoir(combat, monstre, Traduction.texte("PATRON_IA_ZIO_TEXT_MAGIC_BARRIER"), [monstre] as Array[FicheEntite])
		poser_le_drapeau(monstre, 1)
		return true
	return false


## GameScripts.bas:1285 — l'attaque combinée des trois Xe-A-Thoul.
##
##     SC_Xeathoul = False
##     If j = 3 And Not GetStatus(i, STATE_SCRIPT_1) Then
##         j = GetNextAlive(i) : k = GetNextAlive(j)
##         If i <> j And j <> k And i <> k And [les trois portent "SC_Xeathoul"] Then
##             Call ApplyStatus(j, STATE_SCRIPT_1) : Call ApplyStatus(k, STATE_SCRIPT_1)   ' les DEUX AUTRES
##             For j = 1 To party(0) : Call ApplyPower(i, party(j), GetPowerData("Thunderblast")) : Next
##             SC_Xeathoul = True
##     ElseIf j = 3 Then
##         Call RemoveStatus(i, STATE_SCRIPT_1)
##         SC_Xeathoul = True
##     End If
##
## Tout le sel est dans le drapeau : dès qu'il n'en reste que trois et que ce sont bien trois Xe-A-Thoul, le
## PREMIER à jouer combine les pouvoirs ET MARQUE LES DEUX AUTRES — qui, à leur tour, trouvent leur marque
## posée, l'effacent et passent (`ElseIf`). La combinaison part une fois par manche, jamais trois.
## La marque tombe sur les autres, pas sur soi : le combinateur garde son drapeau vierge et peut recommencer
## à la manche suivante.
static func _xeathoul(combat: Node, monstre: FicheEntite) -> bool:
	if vivants_ennemis(combat) != 3:
		return false
	if a_le_drapeau(monstre, 1):
		# Sa marque : la combinaison de cette manche est déjà partie (c'est un autre qui l'a lancée). Il
		# efface la sienne et son tour est consommé — c'est le « RemoveStatus(i, STATE_SCRIPT_1) » du VBA.
		lever_le_drapeau(monstre, 1)
		return true
	var deuxieme := le_vivant_apres(combat, monstre)
	var troisieme := le_vivant_apres(combat, deuxieme)
	if deuxieme == null or troisieme == null:
		return false
	# L'ORDRE rend les trois DISTINCTS par construction (`deuxieme` suit `monstre`, `troisieme` suit
	# `deuxieme`) : le « i <> j <> k » du classeur n'a plus rien à vérifier. Reste à vérifier la BANDE.
	if deuxieme.script_ia.strip_edges() != "SC_Xeathoul" \
			or troisieme.script_ia.strip_edges() != "SC_Xeathoul":
		return false
	await dire(combat, Traduction.texte("PATRON_IA_XEATHOUL_TEXT"))
	poser_le_drapeau(deuxieme, 1)
	poser_le_drapeau(troisieme, 1)
	await lancer_pouvoir(combat, monstre, "Thunderblast", les_joueurs(combat))
	return true


## GameScripts.bas:1314 — « <nom> is using Reinforce on himself! ».
##
##     SC_Lashiec = False
##     If Not GetStatus(i, STATE_SCRIPT_1) Then
##         j = GetHPPercent(i, wksheet)
##         If j <= 25 Then ... ApplyPower(i, i, GetPowerData("Reinforce")) : ApplyStatus(i, STATE_SCRIPT_1)
##     End If
##
## Lashiec ne fait qu'UNE chose : se renforcer quand il tombe à 25 % de PV ou moins, et UNE SEULE FOIS de la
## rencontre (le drapeau est ce qui l'en empêche ensuite). Le reste du temps il rend faux et l'IA par défaut
## joue.
## C'est le drapeau qui décide, pas les PV : soigné au-dessus du seuil puis redescendu, il ne se renforce
## pas deux fois.
static func _lashiec(combat: Node, monstre: FicheEntite) -> bool:
	if a_le_drapeau(monstre, 1):
		return false
	if pourcentage_de_pv(monstre) > 25:
		return false
	await dire(combat, Traduction.texte("PATRON_IA_LASHIEC_TEXT") % monstre.nom)
	# « ApplyPower(i, i, …) » : la cible, c'est LUI (le patron se renforce, il ne frappe personne).
	await lancer_pouvoir(combat, monstre, "Reinforce", [monstre] as Array[FicheEntite])
	poser_le_drapeau(monstre, 1)
	return true


## LE CŒUR DES MÉTAMORPHOSES — Profound Darkness I et II ne diffèrent que par le nom de leur forme
## suivante : sous 10 % de PV, elles l'endossent SUR PLACE.
##
## Le classeur, une fois pour toutes (`SC_PDarknessI`, 1328 ; `SC_PDarknessII`, 1342) :
##
##     SC_PDarknessI = False
##     Call ApplyStatus(i, STATE_PLOT)
##     j = GetHPPercent(i, wksheet)
##     If j <= 10 Then
##         Call SetBattleLabel(... & " is taking a new form!", ...)
##         Call CopyDataObject(GetLine("Profound Darkness II", msheet), i, msheet, wksheet, ..., True, False, True)
##         SC_PDarknessI = True
##     End If
##
## La transformation se fait à SA PROPRE LIGNE (`CopyDataObject(..., i, ...)`), pas à la première place du
## champ de bataille comme celle des fusions : la bête garde son rang dans l'ordre.
## Au-dessus de 10 %, elle ne fait rien et joue son tour (la fonction rend faux). Le seuil est lu AVANT tout
## le reste, une seule fois par tour.
static func _prendre_une_nouvelle_forme(combat: Node, monstre: FicheEntite,
		nom_de_la_forme: String) -> bool:
	# Le `Call ApplyStatus(i, STATE_PLOT)` du classeur, à chaque tour et avant même de regarder les PV : la
	# bête repose son Intrigue (voir GameConstants.States.PLOT et FicheEntite.tomber_si_mort). « plot » n'est
	# pas une immunité de combat mais un garde-fou de scénario. La forme obtenue n'hérite de rien : c'est SA
	# fiche qui décide si elle doit être protégée (la troisième ne l'est pas).
	monstre.appliquer_statut("plot")
	if pourcentage_de_pv(monstre) > 10:
		return false
	var forme := _monstre(nom_de_la_forme)
	if forme == null:
		return false
	await dire(combat, Traduction.texte("PATRON_IA_PRENDRE_UNE_NOUVELLE_FORME_TEXT") % monstre.nom)
	# La nouvelle forme se pose à sa place : sur la ligne, la sienne ; sur la grille, ses cases.
	combat.remplacer_par(monstre, forme)
	return true


## GameScripts.bas:1328 — Profound Darkness I : sous 10 % de PV, elle devient Profound Darkness II.
static func _p_darkness_i(combat: Node, monstre: FicheEntite) -> bool:
	return await _prendre_une_nouvelle_forme(combat, monstre, "Profound Darkness II")


## GameScripts.bas:1342 — Profound Darkness II : la même chose, et sa forme suivante est la dernière.
static func _p_darkness_ii(combat: Node, monstre: FicheEntite) -> bool:
	return await _prendre_une_nouvelle_forme(combat, monstre, "Profound Darkness III")


## ==============================================================================
## 5. LES PATRONS QUI NE SONT PAS DU CLASSEUR
## ==============================================================================

## LE POUVOIR QUE LA FICHE PORTE, PAR SON NOM — « Frightful Presence » est une capacité INNÉE du dragon : on
## la cherche SUR LA CRÉATURE, jamais dans le catalogue des sorts. Un nom absent rend null ET le dit.
static func _capacite_de_la_fiche(monstre: FicheEntite, nom: String) -> FicheCapacite:
	if monstre == null:
		return null
	for capacite in monstre.get_capacites_connues():
		if capacite != null and capacite.nom.strip_edges() == nom:
			return capacite
	push_warning("Patron d'IA : la fiche de « %s » ne porte aucun pouvoir nommé « %s »." % [monstre.nom, nom])
	return null


## LA PRÉSENCE TERRIBLE DES DRAGONS DE 5e — le patron hors classeur : le dragon annonce sa présence
## terrifiante en supplément d'une attaque ou d'un souffle, une seule fois par combat.
##
## Ce qui fait tout marcher, c'est qu'il REND FAUX : au contrat du carrefour (faux = rien, ou quelque chose de
## plus), le dragon annonce sa présence PUIS mord ou souffle DANS LE MÊME TOUR. Rendre vrai ici lui ferait
## perdre son tour.
##
## Le drapeau n°1 est ce qui la limite au premier tour : il est remis à zéro au début de chaque rencontre
## (voir Combat.remettre_les_usages_a_neuf), donc la présence part UNE FOIS PAR COMBAT.
##
## Le souffle reste l'affaire de l'IA normale : `recharge_rate`, sur sa fiche, dit s'il est disponible, et
## l'IA par défaut le prend quand il est rechargé. Les fiches des dragons la portent dans `ai_block` avec un
## poids de 0, qui l'écarte du tirage de l'IA (voir FicheEntite.get_poids_ia) : elle ne sort QUE d'ici.
static func _frightful_presence(combat: Node, monstre: FicheEntite) -> bool:
	if a_le_drapeau(monstre, 1):
		return false
	var pouvoir := _capacite_de_la_fiche(monstre, NOM_DE_LA_PRESENCE)
	if pouvoir == null:
		return false
	poser_le_drapeau(monstre, 1)
	await dire(combat, Traduction.texte("PATRON_IA_FRIGHTFUL_PRESENCE_TEXT") % monstre.nom)
	await combat.lancer_et_annoncer(monstre, pouvoir, les_joueurs(combat))
	return false
