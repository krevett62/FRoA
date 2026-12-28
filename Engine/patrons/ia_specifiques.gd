class_name IaSpecifiques
extends RefCounted

## ==============================================================================
## LES IA SPÉCIFIQUES — les patrons de monstre du classeur VBA (les « SC_… »)
## ==============================================================================
##
## DE QUOI IL S'AGIT. La colonne « Script » de la table des monstres nomme, pour certaines créatures,
## une fonction que le classeur appelle À LEUR TOUR et AVANT l'IA par défaut (ArenaCombat.frm:430) :
##
##     script = wksheet.Cells(actor, GetCol("Script", wksheet)).Value2
##     If Len(script) <> 0 Then If Application.Run(script, actor, Target, wksheet) Then GoTo NextActor
##     pow = GetDefaultAI(actor)
##
## Autrement dit : **vrai = « j'ai joué, le tour est consommé »**, **faux = « je n'ai rien fait » —
## ou « j'ai fait quelque chose DE PLUS » — et l'IA par défaut joue ensuite**. C'est CE contrat que le
## moteur reprend à la lettre, pour que chaque patron se relise à côté du VBA.
##
## OÙ ÇA SE BRANCHE : `Combat._resoudre_action_monstre`, au moment où le monstre agit — donc APRÈS le
## test de paralysie, exactement comme le classeur (un monstre paralysé ne joue pas son patron).
##
## COMMENT ON ÉCRIT UN PATRON. Une fonction par patron, dans ce fichier, avec la ligne du VBA
## au-dessus : dans deux ans, on doit pouvoir comparer les deux côte à côte.
##
##     ## GameScripts.bas:1248 — Forceflash sur toute l'équipe dès qu'il tombe sous 25 % de PV.
##     static func _juza(combat: Node, monstre: FicheEntite) -> bool:
##         if pourcentage_de_pv(monstre) <= 25 and DiceUtils.random_int(1, 100) <= 70:
##             await lancer_pouvoir(combat, monstre, "Forceflash", les_joueurs(combat))
##             return true
##         return false
##
## ⚠️ TOUT EST ASYNCHRONE : `dire()` attend que le joueur valide la ligne du journal, `lancer_pouvoir`
## attend la résolution complète. Un patron est donc une COROUTINE, et on l'appelle avec `await` —
## d'où le `await` devant chaque branche de `a_joue`.
##
## ⚠️ ET ILS N'ONT PAS LE COMBAT ENTIER, seulement les PORTES de ce fichier. Le classeur leur donnait
## la feuille de calcul complète (`wksheet`) : ici, une surface étroite existe pour que l'écran de
## combat puisse changer sans casser les patrons — et pour qu'on voie d'un coup d'œil ce qu'un patron
## peut faire.
##
## ⚠️ Les noms des patrons sont ceux du CLASSEUR (« SC_Zio »), pas des nôtres : ce sont des DONNÉES,
## écrites dans le champ `script_ia` de la fiche.

## Les noms de patrons déjà signalés comme inconnus : un patron qu'on n'a pas encore écrit ne doit pas
## remplir le journal d'un avertissement à chaque tour (voir a_joue).
static var _signales := {}

## ⭐⭐⭐ OÙ POSER UNE CRÉATURE INVOQUÉE — ET QUI EN DÉCIDE (17 déc. 2026).
##
## Le classeur posait ses invocations, ses fusions et ses métamorphoses « à la place 1 ou 2 DERRIÈRE la créature » :
## une LIGNE de cinq emplacements, celle du couloir du combat classique — et il n'y a pas de « derrière » sur une
## grille. ⭐⭐⭐ C'EST L'AUTEUR QUI A TRANCHÉ (17 déc. 2026) : « une case LIBRE à une distance de 2-3 cases de
## l'invocateur », et pour les fusions « on l'exécute si elles sont dans un rayon de déplacement (6 cases) l'une de
## l'autre ? ».
##
## Ces trois questions — je fais naître où ? je remplace à quelle place ? les deux pendants sont-ils à portée ? — sont
## donc posées à l'ÉCRAN, par trois portes que chaque écran écrit à sa géométrie :
##   • `faire_naitre_pres_de(monstre, modele)` — où poser une créature invoquée (rend null s'il n'y a pas de place) ;
##   • `remplacer_par(monstre, modele)` — la métamorphose, qui se pose À LA PLACE de l'ancienne ;
##   • `les_deux_peuvent_fusionner(a, b)` — deux pendants peuvent-ils se rejoindre ?
##   • le COULOIR (`Scenes/Battle/combat.gd`) : la place 1 ou 2 derrière l'invocateur, la règle du classeur ;
##   • la GRILLE (`Scenes/Battle/Tactical/combat_tactical.gd`) : une case libre à 2 ou 3 cases de l'invocateur, la
##     forme obtenue sur les mêmes cases, et deux pendants à portée de déplacement.
## ⚠️ AUCUN PATRON NE SE TAIT PLUS FAUTE DE GRILLE : les dix-neuf jouent leur tour sur les deux écrans, chacun à la
## façon de son terrain. C'était la demande de l'auteur, et c'est le classeur qui y gagne — ses patrons ne
## connaissaient qu'une ligne, ils connaissent maintenant les deux terrains.

## Le dossier où un patron va chercher une créature PAR SON NOM (voir `_monstre`) : c'est celui du
## classeur, puisque les patrons sont ceux de son bestiaire.
const DOSSIER_DES_MONSTRES := "res://Resources/Monsters"

## LE NOM DU POUVOIR DES DRAGONS, ÉCRIT UNE SEULE FOIS : c'est celui que leurs fiches portent, celui que
## leur `ai_block` écarte du tirage de l'IA, et celui que le patron va chercher. Trois lectures d'un même
## mot — elles doivent nommer la même chose (voir `_frightful_presence`).
const NOM_DE_LA_PRESENCE := "Frightful Presence"

## L'index des créatures, par leur nom en minuscules — construit une fois, gardé (voir `_monstre`).
static var _catalogue := {}


## ==============================================================================
## 1. LE CARREFOUR
## ==============================================================================

## LA question du crochet : cette créature a-t-elle joué son tour elle-même ?
##
## Vrai = le tour est CONSOMMÉ (le combat ne joue pas l'intention de l'IA).
## Faux = rien, ou rien de plus : l'IA par défaut joue — c'est le cas de tout monstre sans script, et
## celui des patrons qu'on n'a pas encore écrits.
static func a_joue(combat: Node, monstre: FicheEntite) -> bool:
	if monstre == null:
		return false
	var script := monstre.script_ia.strip_edges()
	if script.is_empty():
		return false
	# ⚠️ PLUS AUCUNE BARRIÈRE DE TERRAIN ICI (17 déc. 2026) : les patrons qui POSENT une créature demandent à
	# l'écran OÙ la poser (voir l'en-tête, et `faire_naitre_pres_de` / `remplacer_par` / `les_deux_peuvent_fusionner`).
	# Le couloir répond « la place 1 ou 2 derrière », la grille « une case libre à 2-3 cases » : les dix-neuf patrons
	# jouent donc leur tour PARTOUT.
	match script:
		# ---------------------------------------------------------------------------------------
		# LES DIX-NEUF PATRONS DU CLASSEUR — dans l'ordre de `Docs/VBA/GameScripts.bas`, la ligne du
		# classeur en commentaire de chacun. Tous ceux qui se jouent en combat sont portés (voir §4).
		#
		# ⚠️ Le seul qui manque est `SC_Ryuka` : il ne se joue PAS dans un combat (il renvoie l'équipe à
		# sa ville de départ, `MovePlayer(StartingRow, StartingCol, ...)`), et aucun monstre de d100 ne
		# le porte. Sa place est du côté du monde, le jour où une rencontre nommera ce script.
		#
		#   "SC_Ryuka":         hors combat, et porté par personne (# 1356)
		#
		# ⚠️ Un script inconnu (une faute de frappe dans une fiche, un patron du d20 à venir) est signalé
		# UNE fois par nom dans le journal (voir `_signales`), puis son tour revient à l'IA normale :
		# rien ne se casse, rien ne se tait.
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
		# ⭐⭐⭐ ET UN PATRON QUI N'EST PAS DU CLASSEUR : la présence terrifiante des dragons de 5e
		# (demande de l'auteur, 21 déc. 2026). Il suit EXACTEMENT le même contrat que les dix-neuf
		# autres — c'est tout l'intérêt d'avoir écrit ce carrefour une fois pour toutes.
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

## Dire une phrase, et attendre qu'elle soit lue : c'est la ligne de journal du combat.
## ⚠️ Elle BLOQUE tant que le joueur n'a pas validé — c'est ce qu'on veut d'un patron qui annonce son
## attaque, et c'est aussi pourquoi un test ne peut pas appeler cette porte.
static func dire(combat: Node, texte: String) -> void:
	await combat.dire(texte)


## LANCER UN POUVOIR PAR SON NOM, qu'il soit ou non dans les capacités connues de la créature : c'est
## le `GetPowerData("Forceflash")` du classeur. Indispensable, parce que les patrons lancent des
## pouvoirs que la fiche ne liste pas — la « Black wave (powered) » de Zio n'existe que là.
## Sans cible donnée, le pouvoir part sur une cible tirée de l'équipe.
## Rend faux — et le DIT — si le nom ne correspond à rien au catalogue.
static func lancer_pouvoir(combat: Node, monstre: FicheEntite, nom: String,
		cibles: Array[FicheEntite] = []) -> bool:
	var pouvoir := CatalogueCapacites.get_capacite(nom)
	if pouvoir == null:
		push_warning("Patron d'IA : pouvoir introuvable au catalogue, « %s » (%s)" % [nom, monstre.nom])
		return false
	var visees := cibles
	if visees.is_empty():
		# ⭐⭐⭐⭐⭐ LA CATÉGORIE DU POUVOIR PART AVEC LE TIRAGE (7 janv. 2027) : c'est ICI qu'on la connaît — le pouvoir
		# est déjà tiré — donc l'IA ne s'interdit plus une cible que ce pouvoir-là traverse (voir
		# GameConstants.rarete_perce et IaDeMonstre.cible_ponderee_dans).
		var cible := cible_du_groupe(
			combat, GameConstants.TypeDegats.TRANCHANT, monstre.categorie_de_l_attaque(pouvoir),
			monstre.matiere_de_l_attaque(pouvoir))
		if cible != null:
			visees = [cible] as Array[FicheEntite]
	await combat.lancer_et_annoncer(monstre, pouvoir, visees)
	return true


## ⚠️ FAIRE NAÎTRE UNE CRÉATURE NE SE DÉCIDE PLUS ICI (17 déc. 2026) : l'écran sait où poser, et la règle vit chez
## lui — `Combat.faire_naitre_pres_de` pour le couloir (la place 1 ou 2 derrière l'invocateur), la même porte sur le
## plateau (une case libre à 2-3 cases). Les patrons l'appellent DIRECTEMENT, il n'y a pas de relais.


## ⚠️ LA MÉTAMORPHOSE NE SE DÉCIDE PLUS ICI (17 déc. 2026) : les patrons empruntent directement la porte de l'écran
## (`Combat.remplacer_par` / sur le plateau la même), qui sait poser la nouvelle forme À LA PLACE de l'ancienne —
## sur une place de la ligne comme sur les cases d'un corps.


## RETIRER une créature du champ (une mine qui explose, un pendant absorbé par une fusion). ⚠️ Elle tombe simplement
## à zéro PV : le combat constate la mort juste après l'action (`_verifier_fin_combat`, appelé à la fin
## de chaque tour d'acteur) — on n'invente pas une seconde façon de mourir.
##
## ⭐⭐⭐ ET ELLE QUITTE VRAIMENT LE TERRAIN (17 déc. 2026) : sur une LIGNE, il n'y a rien à libérer (le classeur écrit
## par-dessus un cadavre, voir `Combat.place_libre_derriere`) ; sur une GRILLE, ses CASES se rouvrent et son image
## s'en va — sinon une mine qui a explosé continuerait de bloquer le passage. C'est l'écran qui sait lequel des deux
## il est (voir `enlever_du_champ`).
static func retirer_du_plateau(combat: Node, monstre: FicheEntite) -> void:
	if monstre == null:
		return
	monstre.pv_actuels = 0
	combat.enlever_du_champ(monstre)
	combat.rafraichir_l_affichage()


## TROUVER UNE CRÉATURE PAR SON NOM — le `GetLine("Twinarms", msheet)` du classeur, qui allait chercher
## la ligne d'un monstre dans sa feuille « Monster data ».
##
## ⚠️ ON CHERCHE PAR LE NOM DE LA FICHE, jamais par le nom de son fichier : c'est la règle du projet, et
## c'est ce qui laisse ranger un `.tres` où l'on veut. La comparaison ignore la casse et les espaces de
## bord, donc le « Sand worm » du classeur retrouve bien « Sand Worm ».
## ⚠️ L'index est construit UNE fois et gardé : les fusions l'appellent à chaque manche, et relire le
## catalogue entier à chaque fois serait un crime.
## Un nom absent rend null ET le dit — un patron muet serait pire qu'un avertissement.
static func _monstre(nom: String) -> FicheEntite:
	var cle := nom.strip_edges().to_lower()
	if _catalogue.is_empty():
		# ⚠️⚠️ ON DESCEND D'UN NIVEAU, ET C'EST INDISPENSABLE : `FileUtils.get_files_in_dir` NE DESCEND PAS
		# (mesuré) et les créatures vivent dans un sous-dossier par système (`d100_ps4`, `d20_custom`…).
		# Sans cette descente, le lecteur ne trouvait RIEN : `_fusion` rendait alors faux, et les deux Zol
		# Slug restaient deux Zol Slug — un patron muet, exactement ce que ce fichier veut éviter.
		_ajouter_au_catalogue(DOSSIER_DES_MONSTRES)
		for sous_dossier in DirAccess.get_directories_at(DOSSIER_DES_MONSTRES):
			_ajouter_au_catalogue(DOSSIER_DES_MONSTRES + "/" + sous_dossier)
	if not _catalogue.has(cle):
		push_warning("Patron d'IA : aucune créature nommée « %s » dans le catalogue." % nom)
		return null
	return _catalogue[cle]


## Verse les fiches d'un dossier dans l'index, par leur nom en minuscules. ⚠️ Le PREMIER nommé gagne :
## deux créatures du même nom dans deux systèmes ne se disputent pas l'entrée, et l'ordre de lecture est
## celui du disque (les dossiers sont triés par `get_directories_at`).
static func _ajouter_au_catalogue(dossier: String) -> void:
	for chemin in FileUtils.get_files_in_dir(dossier, ["tres"]):
		var fiche: FicheEntite = load(chemin)
		if fiche == null or fiche.nom.strip_edges().is_empty():
			continue
		var connu := fiche.nom.strip_edges().to_lower()
		if not _catalogue.has(connu):
			_catalogue[connu] = fiche


## CONSOMMER UNE CRÉATURE : elle quitte le plateau sans rien rapporter. C'est le
## « wksheet.Cells(i, 3).Value2 = 0 » du classeur, qui met à zéro l'XP d'une créature que le patron
## absorbe — les deux Zol Slug d'une fusion, l'infant worm qui devient un ver.
##
## ⚠️ SANS CES ZÉROS, UNE FUSION RAPPORTERAIT DEUX FOIS : l'XP de ses deux parents ET celle de la forme
## obtenue. Le classeur écrit ces deux lignes exprès, et c'est ce qui garde la récompense honnête.
static func _consommer(combat: Node, monstre: FicheEntite) -> void:
	if monstre == null:
		return
	monstre.xp_donnee = 0
	retirer_du_plateau(combat, monstre)


## ==============================================================================
## 3. LES YEUX — ce qu'un patron a le droit de LIRE
## ==============================================================================

## Une cible dans l'équipe du joueur, tirée comme le fait l'IA (et qui tient compte des résistances).
## ⚠️ À appeler SEULEMENT si le patron a besoin d'une cible : le classeur en tirait une d'avance pour
## tous les patrons, ce qui consommait un tirage même quand le script s'en moquait.
## ⭐⭐⭐⭐⭐ `categorie_source` (7 janv. 2027) : la catégorie de ce qui va frapper, quand le patron la connaît — un
## patron qui n'a pas encore de pouvoir en main la laisse à son défaut, et le tirage reste celui d'avant.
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
## ⚠️ LES PATRONS REGARDENT LA BANDE, PAS LA CASE VOISINE. Le classeur lisait `i + 1`, `i + 2` sur la
## feuille : les lignes voisines étaient les camarades du même groupe. Ici, l'ordre est celui des groupes
## et de leurs membres (`les_monstres_vivants`), ce qui veut dire la même chose sans dépendre d'une mise
## en page. On ne boucle pas : après le dernier, il n'y a personne (le classeur ne boucle pas non plus).
static func le_vivant_apres(combat: Node, monstre: FicheEntite) -> FicheEntite:
	var vivants := les_monstres_vivants(combat)
	var index := vivants.find(monstre)
	if index < 0 or index + 1 >= vivants.size():
		return null
	return vivants[index + 1]


## Combien de vivants dans SON groupe : « suis-je le dernier de ma bande ? » — c'est le test des
## créatures qui se métamorphosent quand la meute est morte (l'infant worm du classeur).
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


## Les PV d'une créature, en pourcentage ENTIER tronqué — le `GetHPPercent` du classeur, tel quel
## (c'est lui qui dit « sous 25 % », « sous 10 % »).
static func pourcentage_de_pv(monstre: FicheEntite) -> int:
	if monstre == null:
		return 0
	return int(100.0 * float(monstre.pv_actuels) / float(maxi(1, monstre.get_pv_max_totale())))


## Une statistique d'une créature, TOTALE (base + objets + états), par sa clé du moteur
## (« force », « agilite », « defense »…). C'est la lecture du « E-For » du classeur.
static func lire_une_stat(monstre: FicheEntite, cle: String) -> int:
	if monstre == null:
		return 0
	return monstre.get_stat_totale(cle)


## --- Les deux mémoires d'un patron (les `STATE_SCRIPT_1/2` du classeur) ---
##
## ⚠️ `numero` vaut 1 ou 2. Le combat les remet à zéro au début de chaque rencontre (voir
## Combat.remettre_les_usages_a_neuf) : un patron à phases ne peut pas se croire au milieu de son
## histoire parce qu'il s'est battu il y a trois donjons.
##
## ⚠️ Les drapeaux 1 et 2 sont les `STATE_SCRIPT_1/2` du classeur, et ils ne portent AUCUNE règle de jeu :
## ce que « le n°1 est posé » veut dire appartient au patron qui les lit (voir `_zio`), jamais à ce
## fichier. C'est ce qui permet à deux patrons de s'en servir sans se marcher dessus.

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
## laisser passer pour un « faux » silencieux.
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
## Un patron par fonction, avec la ligne du classeur au-dessus — c'est ce qui permet de les relire côte à
## côte dans deux ans (voir l'un des principes de l'en-tête de ce fichier).

## LA CRÉATURE EST-ELLE EN TÊTE ? — le « i <> GetLine("Enemy", wksheet) + 1 » du classeur, qui annonce
## « must be first monster in order! ». Autrement dit : est-elle la PREMIÈRE vivante du champ de bataille.
##
## ⚠️ C'EST LA GARDE DES CINQ PATRONS D'INVOCATION, et elle n'est pas décorative : sans elle, chaque
## créature de la bande invoquerait à son tour et la rencontre se remplirait toute seule. Le classeur ne
## voulait qu'un reproducteur — celui de devant.
static func _est_en_tete(combat: Node, monstre: FicheEntite) -> bool:
	var vivants := les_monstres_vivants(combat)
	return not vivants.is_empty() and vivants[0] == monstre


## ⚠️ LA « PREMIÈRE PLACE LIBRE DERRIÈRE » A QUITTÉ CE FICHIER (17 déc. 2026) : elle est la réponse du COULOIR à la
## porte `faire_naitre_pres_de`, et elle vit donc chez lui (`Combat.place_libre_derriere`). Sur une grille, la même
## question se pose autrement : une case libre à 2 ou 3 cases de l'invocateur.


## ⚠️ POSER UNE CRÉATURE À LA PLACE CHOISIE A QUITTÉ CE FICHIER (17 déc. 2026) : voir la porte
## `faire_naitre_pres_de`. Ce qui la portait reste vrai et vaut pour les deux terrains :
##
## ⚠️ LA CRÉATURE ARRIVE NEUVE — PV pleins, sa propre XP, `GroupeEnnemis.accueillir` s'en charge — que la place soit
## vide ou qu'un CADAVRE l'occupe : c'est le dernier paramètre `True` du `CopyDataObject(...)` du classeur,
## « réinitialise la copie ».
##
## ⚠️ L'XP DU CADAVRE ÉCRASÉ N'EST PAS PERDUE, ELLE EST DÉJÀ COMPTÉE. Le classeur la reprend à la main
## (`Label1.Caption + wksheet.Cells(...).Value2`) parce que son pot d'XP vivait dans une étiquette ; chez
## nous, un mort a versé la sienne à sa mort. Il n'y a donc rien à rattraper — et surtout pas un second
## versement, qui doublerait la récompense.


## L'INVOCATION PAR HASARD — les deux algues, qui ne poussent que sur un tirage.
##
##     SC_Igglanova = False
##     a = RandomInt(1, 100)                                   ' tiré AVANT la sanity check
##     'Sanity check (must be first monster in order!)
##     If i <> GetLine("Enemy", wksheet) + 1 Then Exit Function
##     'Spawn xanafalgue with 75% chance and store accumulated xp from killed xanafalgues (use only adjacent slots)
##     If wksheet.Cells(i + 1, j).Value2 = 0 And a < 75 Then
##         ... " is growing a xanafalgue from its body!" ...
##         If wksheet.Cells(i + 1, 1).Value2 = vbNullString Then      'add a new creature
##             Call CopyDataObject(GetLine("Xanafalgue", msheet), i + 1, ..., "Xanafalgue1", False, False, True)
##         Else                                                       'copy over previous creature
##             ArenaCombat.Label1.Caption = ArenaCombat.Label1.Caption + wksheet.Cells(i + 1, 3).Value2
##             Call CopyDataObject(GetLine("Xanafalgue", msheet), i + 1, ..., "Xanafalgue1", True, False, True)
##         End If
##         SC_Igglanova = True
##     ElseIf wksheet.Cells(i + 2, j).Value2 = 0 And a < 75 Then      ' sinon la 3e place
##         ... (la même chose, en i + 2) ...
##     End If
##
## ⚠️ LE TIRAGE PASSE AVANT TOUT, MÊME AVANT LA SANITY CHECK, ET IL N'EST FAIT QU'UNE FOIS pour le tour —
## y compris quand les deux places seront essayées (`And a < 75` est écrit dans les deux branches, mais
## `a` n'est tiré qu'une fois). C'est l'ordre du classeur, et l'ordre des tirages est sacré : celui des
## actions suivantes doit tomber au même endroit.
## ⚠️ SOUS LE SEUIL, ELLE NE FAIT RIEN DU TOUT ET JOUE SON TOUR NORMALEMENT (la fonction rend faux, et sans
## rien dire) : le classeur laisse une invocation au hasard, ce n'est pas une action.
## ⭐⭐⭐ RÉSOUDRE UNE INVOCATION D'EFFET (21 déc. 2026 — demande de l'auteur : l'effet `INVOCATION`, un
## dictionnaire « formule → fiche » dont on tire une clé au hasard).
##
## LA RÈGLE : une CLÉ au hasard, sa formule, et AUTANT de créatures que la formule le dit — la valeur de la clé
## étant la fiche de ce qui vient. Chaque créature naît par la PORTE DE L'ÉCRAN (`faire_naitre_pres_de`) : c'est
## elle qui sait où poser quelqu'un, et elle qui dit non quand il n'y a plus de place. Les conditions de l'auteur
## viennent donc du TERRAIN, pas de l'effet.
##
## ⭐⭐⭐ ET SUR LA GRILLE, C'EST LA CAPACITÉ QUI DIT JUSQU'OÙ (21 déc. 2026, demande de l'auteur : « il faut inclure
## le range de la capacité qui invoque, à la différence des scripts IA spécifiques — ici on peut donner un range à
## la capacité »). La `capacite` part donc AVEC l'appel : ses patrons d'IA ont leur règle à eux (deux cases à trois
## cases de l'invocateur, écrite pour le classeur), tandis qu'un POUVOIR d'invocation porte SA portée — celle de sa
## fiche (`range_squares`, ou la bande `portee` à défaut). Les deux écrans en font ce qu'ils savent faire.
##
## ⚠️ ET LA CASE VISÉE DOIT ÊTRE LIBRE : « on n'invoque pas sur une case occupée » (l'auteur). Quand l'écran
## reçoit des cases à viser — le clic du joueur, le choix de l'IA — il ne garde que celles qui sont vraiment vides.
##
## Rend les PHRASES à journaliser, comme toute capacité (voir `Combat.executer_capacite`) : l'écran les ajoute à son
## tour, il n'y a rien à afficher ici — et c'est pour cela que la fonction est SYNCHRONE, là où `_invoquer_par_hasard`
## attend l'animation d'un message.
##
## ⚠️ UNE INVOCATION QUI N'A PLUS OÙ NAÎTRE S'ARRÊTE LÀ, sans erreur : le couloir a deux places, pas cinq, et le
## journal ne dit que ce qui est vraiment arrivé. C'est la retenue du classeur, dont les invocations ratées ne
## coûtaient rien.
## ⚠️ AUCUN DÉ QUAND LE DICTIONNAIRE EST VIDE OU SANS FICHE : rien n'est tiré, rien n'est dit, le tour continue.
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
		phrases.append("%s apparaît" % modele.nom)
	else:
		phrases.append("%d %s apparaissent" % [nes, modele.nom])
	return phrases


static func _invoquer_par_hasard(combat: Node, monstre: FicheEntite, nom_de_la_creature: String,
		message: String, chance: int) -> bool:
	var tirage := DiceUtils.random_int(1, 100)
	if not _est_en_tete(combat, monstre) or tirage > chance:
		return false
	# ⭐⭐⭐ OÙ ELLE POUSSE, C'EST L'ÉCRAN QUI LE SAIT (17 déc. 2026, règle de l'auteur) : « la place 1 ou 2 derrière
	# moi » dans le couloir, « une case LIBRE à une distance de 2-3 cases de moi » sur la grille. La porte rend null
	# quand il n'y a pas de place — et le patron dit alors FAUX, Exactement comme le classeur quand ses deux places
	# étaient prises : c'est ce faux que le Commandball lit comme « j'ai mes deux mines ».
	var creature := _monstre(nom_de_la_creature)
	if creature == null or combat.faire_naitre_pres_de(monstre, creature) == null:
		return false
	await dire(combat, message % monstre.nom)
	return true


## L'INVOCATION DES TROIS MACHINES — elles n'ont pas de tirage du tout : la créature arrive dès qu'il y a
## de la place derrière elles.
##
##     SC_Tower = False
##     'Sanity check (must be first monster in order!)
##     If i <> GetLine("Enemy", wksheet) + 1 Then Exit Function
##     k = GetCol("HP", wksheet)
##     'Spawn floatmine and store accumulated xp from killed bombs
##     If wksheet.Cells(i + 1, k).Value2 = 0 Then ... " emits a warning!" ... "Floatmine1" ...
##     ElseIf wksheet.Cells(i + 2, k).Value2 = 0 Then ... " emits a warning!" ... "Floatmine2" ...
##     End If
##
## ⚠️ ELLE REND FAUX QUAND ELLE N'EST PAS EN TÊTE, ET FAUX AUSSI QUAND SES DEUX PLACES SONT PRISES. C'est
## ce second faux que `SC_Commandball` et `SC_Craytube` lisent comme « j'ai mes deux créatures » — c'est
## pour cela que la fonction qui les fait naître dit exactement où elle s'est arrêtée.
static func _invoquer_sans_hasard(combat: Node, monstre: FicheEntite, nom_de_la_creature: String,
		message: String) -> bool:
	if not _est_en_tete(combat, monstre):
		return false
	# ⭐⭐⭐ OÙ ELLE SE POSE EST LA RÉPONSE DE L'ÉCRAN (voir `_invoquer_par_hasard`) — et son « pas de place » garde sa
	# seconde lecture, celle du classeur : le Commandball et la Craytube y voient « j'ai déjà mes deux créatures ».
	var creature := _monstre(nom_de_la_creature)
	if creature == null or combat.faire_naitre_pres_de(monstre, creature) == null:
		return false
	await dire(combat, message % monstre.nom)
	return true


## GameScripts.bas:819 — « <nom> is growing a xanafalgue from its body! » : 75 % par tour, en 2e ou 3e place.
static func _igglanova(combat: Node, monstre: FicheEntite) -> bool:
	return await _invoquer_par_hasard(combat, monstre, "Xanafalgue",
		"%s fait pousser un xanafalgue de son corps !", 75)


## GameScripts.bas:854 — la même chose en gicefalgue : c'est tout ce qui sépare les deux sœurs, et le
## classeur écrit bel et bien les deux fonctions en entier plutôt que d'en partager une.
static func _gilguenova(combat: Node, monstre: FicheEntite) -> bool:
	return await _invoquer_par_hasard(combat, monstre, "Gicefalgue",
		"%s fait pousser un gicefalgue de son corps !", 75)


## LE CŒUR D'UNE FUSION — les cinq patrons de ce moule ne diffèrent que par deux mots : le script que
## porte LE PENDANT, et le nom de la forme obtenue.
##
## Le classeur, une fois pour toutes (`SC_Bladeright`, 922 ; `SC_ZolSlug`, 889 ; `SC_Arthropod`, 988) :
##
##     SC_Bladeright = False
##     j = GetNumAlive(enemy)
##     If j = 2 Then                                          ' il ne reste QUE deux ennemis vivants
##         n = GetCol("Script", wksheet)
##         j = GetNextAlive(i)                                ' le vivant qui suit
##         If i <> j And wksheet.Cells(j, n).Value2 = "SC_Hakenleft" Then    ' c'est bien mon pendant
##             Call SetBattleLabel(... & " and " & ... & " are fusioning!", ...)
##             wksheet.Cells(i, 3).Value2 = 0 : wksheet.Cells(j, 3).Value2 = 0   ' leur XP
##             wksheet.Cells(i, n).Value2 = 0 : wksheet.Cells(j, n).Value2 = 0   ' leurs PV
##             Call CopyDataObject(GetLine("Twinarms", msheet), GetLine("Enemy", wksheet) + 1, ...)
##             SC_Bladeright = True
##         End If
##     End If
##
## ⚠️ IL REND FAUX QUAND LA FUSION N'A PAS LIEU — le `SC_Bladeright = False` du début : le monstre joue
## alors son tour normalement, et c'est le cas de toute la manche où la bande n'est pas réduite à deux.
## ⚠️ ET APRÈS LA FUSION, LES DEUX PARENTS SONT MORTS : la forme obtenue arrive avec ses PV pleins et sa
## propre XP. Le classeur met leur XP à zéro JUSTE AVANT — la récompense de la rencontre, c'est la forme
## obtenue, pas les deux créatures absorbées.
## ⚠️ LE CLASSEUR NE REGARDE QUE LE VIVANT QUI SUIT (`GetNextAlive`) : la fusion part donc quand les deux
## pendants se suivent dans l'ordre, ce qui est le cas des duos du bestiaire. On ne « boucle » pas pour
## rattraper un pendant placé avant soi — le classeur ne le fait pas non plus.
static func _fusion(combat: Node, monstre: FicheEntite, script_du_pendant: String,
		nom_de_la_forme: String) -> bool:
	if vivants_ennemis(combat) != 2:
		return false
	var pendant := le_vivant_apres(combat, monstre)
	if pendant == null or pendant.script_ia.strip_edges() != script_du_pendant:
		return false
	# ⭐⭐⭐ ET IL FAUT QU'ILS PUISSENT SE REJOINDRE (17 déc. 2026) — la question de l'auteur : « Pour les fusions de
	# créatures, on l'exécute si elles sont dans un rayon de déplacement (6 cases) l'une de l'autre ? ». C'est la même
	# division du travail que pour les invocations : la DISTANCE appartient au terrain (le couloir n'en connaît pas,
	# ses places se suivent ; la grille compte les cases), c'est donc l'écran qui répond, et il répond toujours VRAI
	# dans le couloir — la fusion du classeur y garde sa règle, « le vivant qui suit ».
	if not combat.les_deux_peuvent_fusionner(monstre, pendant):
		return false
	var forme := _monstre(nom_de_la_forme)
	if forme == null:
		# ⚠️ Une donnée manquante ne doit pas tuer les deux parents pour rien : on ne fusionne pas, et le
		# monstre joue son tour normalement.
		return false
	await dire(combat, "%s et %s fusionnent !" % [monstre.nom, pendant.nom])
	_consommer(combat, monstre)
	_consommer(combat, pendant)
	# ⭐ La forme obtenue prend la place du premier des deux — le « GetLine("Enemy") + 1 » du classeur,
	# c'est-à-dire la première place du champ de bataille, que le premier parent occupe. Sur une grille, elle
	# prend SES CASES : une fusion ne déplace pas la créature obtenue.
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
##     'If only 1 infant worm remaining
##     If j = 1 Then
##         Call SetBattleLabel(... & " is morphing into a sand worm!", ...)
##         'Kill remaining infant worm and set its xp value to 0
##         j = GetCol("HP", wksheet)
##         wksheet.Cells(i, 3).Value2 = 0
##         wksheet.Cells(i, j).Value2 = 0
##         'Create sand worm in first pos and set picture size
##         Call CopyDataObject(GetLine("Sand worm", msheet), GetLine("Enemy", wksheet) + 1, msheet, wksheet, "Sand worm", False, False, True)
##         SC_InfantWorm = True
##     End If
##
## ⚠️ « GetNumAlive(enemy) = 1 » VEUT DIRE : il est le DERNIER ENNEMI VIVANT DE LA RENCONTRE — pas le
## dernier de sa bande. Ses petits frères doivent tous être morts, où qu'ils soient sur le plateau.
## ⚠️ LES TROIS LIGNES SONT DANS CET ORDRE : l'XP à zéro, les PV à zéro, puis la créature neuve. Le ver des
## sables arrive donc avec ses PV pleins et sa propre XP, et l'asticot ne rapporte rien — sans quoi le
## dernier ver de la rencontre paierait deux fois.
## ⚠️ LE VER NAÎT À LA PREMIÈRE PLACE (`GetLine("Enemy") + 1`), comme les formes des fusions. Comme
## l'asticot est le seul vivant, cette première place est la sienne : il se métamorphose sur place.
## Le reste du classeur, à cet endroit, ne fait que redimensionner l'image du monstre dans le formulaire :
## c'est de la mise en page, pas du jeu, et ce fichier n'en porte rien.
static func _infant_worm(combat: Node, monstre: FicheEntite) -> bool:
	if vivants_ennemis(combat) != 1:
		return false
	var ver := _monstre("Sand Worm")
	if ver == null:
		return false
	await dire(combat, "%s se transforme en ver des sables !" % monstre.nom)
	_consommer(combat, monstre)
	# ⭐ La première place, qui est la sienne puisqu'il est le dernier vivant : la métamorphose se pose À SA PLACE —
	# sa place de la ligne, ou ses cases sur une grille (voir la porte de l'écran).
	combat.remplacer_par(monstre, ver)
	return true


## L'ORDRE D'UN COMMANDEUR — le classeur regardait les trois premières lignes ennemies pour vérifier
## qu'il s'agissait bien de « un Commandball, une mine, une mine » (`SC_Commandball`, puis `SC_Floatmine`
## deux fois). C'est la garde de `_floatmine` : sous un commandeur, les mines attendent son ordre.
## ⚠️ On lit le `script_ia` des trois premiers VIVANTS, dans l'ordre du champ de bataille — pas une case.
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
##     'Check if there's a commandball in first position and two floatmines
##     If wksheet.Cells(k, n) = "SC_Commandball" And [k+1] = "SC_Floatmine" And [k+2] = "SC_Floatmine" Then isCommand = True
##     If (a < 75 And Not isCommand) Then
##         Call SetBattleLabel(... & " explode on " & ..., ...)
##         Call ApplyPower(i, j, GetPowerData("Explosion"))
##         wksheet.Cells(i, 3).Value2 = 0      ' l'XP qu'elle donnait
##         wksheet.Cells(i, n).Value2 = 0      ' elle-même, à zéro PV
##     Else
##         Call SetBattleLabel(... & " is waiting!", ...)
##     End If
##
## ⚠️ ELLE REND TOUJOURS VRAI : le `SC_Floatmine = True` est écrit AVANT le tirage, donc dans les deux
## branches. Une mine qui attend CONSOMME son tour — elle ne joue jamais l'IA par défaut, et c'est voulu.
## ⚠️ ET LA GARDE `isCommand` : une mine rangée derrière son commandeur n'explose pas toute seule — c'est
## lui qui la fait sauter (voir la carte des patrons, `SC_Commandball`). Sans la garde, elles partiraient
## avant l'ordre.
static func _floatmine(combat: Node, monstre: FicheEntite) -> bool:
	if DiceUtils.random_int(1, 100) < 75 and not _la_bande_est_commande(combat):
		var cible := cible_du_groupe(combat)
		await dire(combat, "%s explose sur %s !" % [
			monstre.nom, cible.nom if cible != null else "son adversaire"])
		var visees: Array[FicheEntite] = []
		if cible != null:
			visees = [cible] as Array[FicheEntite]
		await lancer_pouvoir(combat, monstre, "Explosion", visees)
		retirer_du_plateau(combat, monstre)
		return true
	await dire(combat, "%s attend." % monstre.nom)
	return true


## GameScripts.bas:1101 — la sphère vorpale : la même vie qu'une mine, en pouvoir cyanique.
##
##     SC_Vorpalsphere = True
##     If a < 75 Then
##         Call SetBattleLabel(... & " explode on " & ..., ...)
##         Call ApplyPower(i, j, GetPowerData("Cyanicbomb"))
##         wksheet.Cells(i, 3).Value2 = 0
##         wksheet.Cells(i, j).Value2 = 0
##     Else
##         Call SetBattleLabel(... & " is waiting!", ...)
##     End If
##
## ⚠️ Elle n'a pas de commandeur : la garde de la mine n'existe pas ici. Et son tour est consommé dans les
## deux cas, comme elle (`True` écrit avant le tirage).
static func _vorpalsphere(combat: Node, monstre: FicheEntite) -> bool:
	if DiceUtils.random_int(1, 100) < 75:
		var cible := cible_du_groupe(combat)
		await dire(combat, "%s explose sur %s !" % [
			monstre.nom, cible.nom if cible != null else "son adversaire"])
		var visees: Array[FicheEntite] = []
		if cible != null:
			visees = [cible] as Array[FicheEntite]
		await lancer_pouvoir(combat, monstre, "Cyanicbomb", visees)
		retirer_du_plateau(combat, monstre)
		return true
	await dire(combat, "%s attend." % monstre.nom)
	return true


## GameScripts.bas:1118 — le commandeur : une mine, une deuxième, puis la détonation de toute la bande.
##
##     SC_Commandball = False
##     'Sanity check (must be first monster in order!)
##     If i <> GetLine("Enemy", wksheet) + 1 Then Exit Function
##     k = GetCol("HP", wksheet)
##     'Spawn floatmine and store accumulated xp from killed bombs
##     If wksheet.Cells(i + 1, k).Value2 = 0 Then ... " emits a warning!" ... "Floatmine1" ...
##     ElseIf wksheet.Cells(i + 2, k).Value2 = 0 Then ... " emits a warning!" ... "Floatmine2" ...
##     'Make all floatmine detonate on party and set their xp to 0
##     Else
##         'Sanity check
##         n = GetCol("Script", wksheet)
##         j = GetLine("Enemy", wksheet) + 1
##         If [j] = "SC_Commandball" And [j+1] = "SC_Floatmine" And [j+2] = "SC_Floatmine" Then isCommand = True
##         If Not isCommand Then Exit Sub
##         Call SetBattleLabel(... & " send a detonation command!", ...)
##         For j = 1 To party(0)
##             If wksheet.Cells(party(j), k).Value2 > 0 Then Call ApplyPower(i, party(j), GetPowerData("Detonation"))
##         Next
##         wksheet.Cells(i + 1, 3).Value2 = 0 : wksheet.Cells(i + 1, k).Value2 = 0
##         wksheet.Cells(i + 2, 3).Value2 = 0 : wksheet.Cells(i + 2, k).Value2 = 0
##         SC_Commandball = True
##     End If
##
## ⚠️ LE « ELSE » EST SA VRAIE RAISON D'ÊTRE : quand ses deux mines sont en place, le commandeur ne cherche
## plus à en poser une troisième — il fait tout sauter, mines comprises. Sans ce cas, une bande de
## Commandball ne serait qu'une fabrique de mines, et son `isCommand` (voir `_floatmine`) n'aurait jamais
## de sens : les mines attendent SON ordre, il faut donc qu'il finisse par le donner.
## ⚠️ LA DÉTONATION NE PART QUE SI LA BANDE EST BIEN « commandeur, mine, mine » — la sanity check du
## classeur redit ce que la place libre vient de nous apprendre, on la relit donc avec `_la_bande_est_commande`.
## ⚠️ LES DEUX MINES MEURENT DANS L'EXPLOSION, ET SANS XP (les quatre zéros de la fin) : c'est la seule
## façon, dans ce classeur, de voir une mine mourir sans qu'elle ait explosé elle-même.
## ⚠️ LE MESSAGE DU CLASSEUR EST « send a detonation command! » — le « send » sans S est de lui. On ne
## corrige pas sa phrase, on la traduit.
static func _commandball(combat: Node, monstre: FicheEntite) -> bool:
	if await _invoquer_sans_hasard(combat, monstre, "Floatmine", "%s émet un avertissement !"):
		return true
	if not _la_bande_est_commande(combat):
		return false
	var mines := les_monstres_vivants(combat)
	await dire(combat, "%s envoie un ordre de détonation !" % monstre.nom)
	await lancer_pouvoir(combat, monstre, "Detonation", les_joueurs(combat))
	_consommer(combat, mines[1])
	_consommer(combat, mines[2])
	return true


## GameScripts.bas:1168 — la tour : exactement le commandeur, sans le « Else ». Elle pose ses mines et n'en
## fait rien d'autre — le VBA est identique à `SC_Commandball` moins le bloc de la détonation.
static func _tower(combat: Node, monstre: FicheEntite) -> bool:
	return await _invoquer_sans_hasard(combat, monstre, "Floatmine", "%s émet un avertissement !")


## GameScripts.bas:1202 — la lampe à rayons : un SatMinion, un deuxième, puis le canon à charge sur toute
## l'équipe.
##
##     SC_Craytube = False
##     'Sanity check (must be first monster in order!)
##     If i <> GetLine("Enemy", wksheet) + 1 Then Exit Function
##     k = GetCol("HP", wksheet)
##     'Spawn satminion and store accumulated xp from killed one
##     If wksheet.Cells(i + 1, k).Value2 = 0 Then ... " emits a warning!" ... "SatMinion1" ...
##     ElseIf wksheet.Cells(i + 2, k).Value2 = 0 Then ... " emits a warning!" ... "SatMinion2" ...
##     'Use charge canon
##     Else
##         'Sanity check
##         n = GetCol("Script", wksheet)
##         j = GetLine("Enemy", wksheet) + 1
##         If [j] = "SC_Craytube" And InStr(1, Cells(j + 1, 1), "SatMinion") And InStr(1, Cells(j + 1, 1), "SatMinion") Then isCommand = True
##         If Not isCommand Then Exit Sub
##         Call SetBattleLabel(... & " is using his charge cannon!", ...)
##         For j = 1 To party(0)
##             If wksheet.Cells(party(j), k).Value2 > 0 Then Call ApplyPower(i, party(j), GetPowerData("ChargeCanon"))
##         Next
##         SC_Craytube = True
##     End If
##
## ⚠️ LE CLASSEUR ÉCRIT DEUX FOIS DE SUITE LA MÊME CASE (`Cells(j + 1, 1)`) : c'est une coquille, il voulait
## de toute évidence la case j+1 PUIS j+2 — c'est la seule lecture qui a un sens, puisque sa ligne de
## condition est « moi, un SatMinion, un SatMinion ». On lit donc bien les DEUX créatures qui suivent.
## ⚠️ LE CANON NE TUE PAS LES SATMINION : contrairement aux mines du commandeur, le classeur ne touche pas
## à leurs PV ici. La lampe tire, et sa suite reste debout pour le tour suivant.
static func _craytube(combat: Node, monstre: FicheEntite) -> bool:
	if await _invoquer_sans_hasard(combat, monstre, "SatMinion", "%s émet un avertissement !"):
		return true
	if not _est_en_tete(combat, monstre):
		return false
	var suite := les_monstres_vivants(combat)
	if suite.size() < 3 or not suite[1].nom.contains("SatMinion") or not suite[2].nom.contains("SatMinion"):
		return false
	await dire(combat, "%s utilise son canon à charge !" % monstre.nom)
	await lancer_pouvoir(combat, monstre, "ChargeCanon", les_joueurs(combat))
	return true
##
##     SC_Juza = False
##     j = GetHPPercent(i, wksheet)
##     If j <= 25 And RandomInt(1, 100) <= 70 Then
##         Call SetBattleLabel(... & " is using Forceflash on the party!", ...)
##         For a = 1 To party(0)          ' toute l'équipe ENCORE VIVANTE
##             If wksheet.Cells(party(a), j).Value2 > 0 Then Call ApplyPower(i, party(a), GetPowerData("Forceflash"))
##         Next
##         SC_Juza = True
##     End If
##
## ⚠️ IL REND FAUX QUAND IL NE DÉCLENCHE PAS : l'IA par défaut joue alors son tour à sa place — c'est ce
## qui le sépare des bombes, qui consomment toujours. Et le pourcentage de PV est lu AVANT le jet.
static func _juza(combat: Node, monstre: FicheEntite) -> bool:
	if pourcentage_de_pv(monstre) <= 25 and DiceUtils.random_int(1, 100) <= 70:
		await dire(combat, "%s utilise Forceflash sur toute l'équipe !" % monstre.nom)
		await lancer_pouvoir(combat, monstre, "Forceflash", les_joueurs(combat))
		return true
	return false


## GameScripts.bas:1263 — la barrière de magie, puis le pouvoir de Dark Force.
##
##     SC_Zio = False
##     If wksheet.Cells(i, GetCol("For", wksheet)).Value2 >= 255 Then   ' la barrière est debout
##         If GetStatus(i, STATE_SCRIPT_2) Then
##             Call ApplyPower(i, j, GetPowerData("Black wave (powered)"))
##         Else
##             Call ApplyStatus(i, STATE_SCRIPT_2)
##         End If
##         SC_Zio = True
##     ElseIf Not GetStatus(i, STATE_SCRIPT_1) Then
##         wksheet.Cells(i, GetCol("E-Agi", wksheet)).Value2 = 0
##         Call ApplyPower(i, i, GetPowerData("Magic barrier"))
##         Call ApplyStatus(i, STATE_SCRIPT_1)
##         SC_Zio = True
##     End If
##
## ⚠️ LA BARRIÈRE SE LIT À LA FORCE (>= 255) : ce n'est pas une élégance du classeur, c'est ainsi que le
## sort « Magic barrier » se fait reconnaître — il pousse la Force au maximum. On lit donc la MÊME chose
## que lui, `lire_une_stat(monstre, "force")`, et le jour où la donnée du sort change, ce patron suit.
## ⚠️ IL EST LE SEUL À SE SERVIR DES DEUX DRAPEAUX : le n°1 dit « la barrière est posée », le n°2 dit
## « j'ai chargé mon pouvoir ». Barrière debout + n°2 = il frappe ; barrière debout sans n°2 = il charge.
## ⭐⭐⭐ LE `E-Agi` EST COMPRIS (auteur, 16 déc. 2026), ET IL N'Y A RIEN À CODER : le préfixe « E- » veut
## dire l'effet d'un pouvoir sur une statistique. Zio a 28 d'Agilité et sa barrière lui en donne 255 de
## plus : sa fiche porte donc 283, et il ouvre TOUJOURS le combat (« quand on le rencontre il agit toujours
## en 1er sur le 1er round »). « Magic barrier » est un renfort (type BOOST) qui vise TOUTES les
## statistiques (AllStats) à +255 : c'est pourquoi la Force au maximum est la signature de la barrière
## debout, et c'est exactement ce que lit la première ligne de ce patron — la même chose que le classeur.
##
## ⭐ ET LE `E-Agi = 0` DU CLASSEUR N'EST PAS UNE MESURE À PRENDRE, C'EST UNE ÉCRITURE DE CONSTANTE : elle
## tombe à zéro QUAND LA BARRIÈRE EST CASSÉE. L'objet qui la casse — le PsychoWand de la seconde rencontre
## — est un Dispel qui « réinitialise toutes les valeurs temporaires données par un effet à 0 », donc la
## Force retombe de 255 à sa base. Le patron le constate tout seul, sans une ligne de plus : plus de
## barrière ⇒ le drapeau n°1 est déjà posé ⇒ il rend FAUX, et Zio joue alors une IA NORMALE — exactement
## ce que l'auteur décrit (« si la barrière est dissipée, il exécute une IA normale ! »).
static func _zio(combat: Node, monstre: FicheEntite) -> bool:
	if lire_une_stat(monstre, "force") >= 255:
		if a_le_drapeau(monstre, 2):
			var cible := cible_du_groupe(combat)
			await dire(combat, "%s lance une vague d'énergie noire sur %s !" % [
				monstre.nom, cible.nom if cible != null else "son adversaire"])
			var visees: Array[FicheEntite] = []
			if cible != null:
				visees = [cible] as Array[FicheEntite]
			await lancer_pouvoir(combat, monstre, "Black wave (powered)", visees)
		else:
			await dire(combat, "%s invoque la puissance de Dark Force !" % monstre.nom)
			poser_le_drapeau(monstre, 2)
		return true
	if not a_le_drapeau(monstre, 1):
		await dire(combat, "%s érige sa barrière magique !" % monstre.nom)
		await lancer_pouvoir(combat, monstre, "Magic barrier", [monstre] as Array[FicheEntite])
		poser_le_drapeau(monstre, 1)
		return true
	return false


## GameScripts.bas:1285 — l'attaque combinée des trois Xe-A-Thoul.
##
##     SC_Xeathoul = False
##     If j = 3 And Not GetStatus(i, STATE_SCRIPT_1) Then
##         j = GetNextAlive(i) : k = GetNextAlive(j)
##         If i <> j And j <> k And i <> k And [les trois portent "SC_Xeathoul"] Then
##             Call SetBattleLabel("Xe-A-Thoul are combining their power in a thunderblast attack!", ...)
##             Call ApplyStatus(j, STATE_SCRIPT_1)     ' les DEUX AUTRES sont marqués
##             Call ApplyStatus(k, STATE_SCRIPT_1)
##             For j = 1 To party(0) : Call ApplyPower(i, party(j), GetPowerData("Thunderblast")) : Next
##             SC_Xeathoul = True
##         End If
##     ElseIf j = 3 Then
##         Call RemoveStatus(i, STATE_SCRIPT_1)
##         SC_Xeathoul = True
##     End If
##
## ⭐⭐ TOUT LE SEL EST DANS LE DRAPEAU, ET IL SE LIT BIEN : dès qu'il n'en reste que trois et que ce sont
## bien trois Xe-A-Thoul, le PREMIER à jouer combine les pouvoirs ET MARQUE LES DEUX AUTRES — qui, à leur
## tour, trouvent leur marque posée, l'effacent et passent (`ElseIf`). La combinaison part donc UNE fois
## par manche, jamais trois.
## ⚠️ ET LA MARQUE TOMBE SUR LES AUTRES, PAS SUR SOI : le combinateur garde son drapeau vierge, ce qui lui
## permettra de recommencer à la manche suivante.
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
	# ⚠️ L'ORDRE rend les trois DISTINCTS par construction (`deuxieme` suit `monstre`, `troisieme` suit
	# `deuxieme`) : le « i <> j <> k » du classeur n'a plus rien à vérifier. Reste à vérifier la BANDE.
	if deuxieme.script_ia.strip_edges() != "SC_Xeathoul" \
			or troisieme.script_ia.strip_edges() != "SC_Xeathoul":
		return false
	await dire(combat, "Les Xe-A-Thoul combinent leur puissance en une attaque d'éclair !")
	poser_le_drapeau(deuxieme, 1)
	poser_le_drapeau(troisieme, 1)
	await lancer_pouvoir(combat, monstre, "Thunderblast", les_joueurs(combat))
	return true


## GameScripts.bas:1314 — « <nom> is using Reinforce on himself! ».
##
##     SC_Lashiec = False
##     If Not GetStatus(i, STATE_SCRIPT_1) Then
##         j = GetHPPercent(i, wksheet)
##         If j <= 25 Then
##             Call SetBattleLabel(... & " is using Reinforce on himself!", ...)
##             Call ApplyPower(i, i, GetPowerData("Reinforce"))
##             Call ApplyStatus(i, STATE_SCRIPT_1)
##             SC_Lashiec = True
##         End If
##     End If
##
## Autrement dit : Lashiec ne fait qu'UNE chose de tout son script — se renforcer quand il tombe à 25 % de
## PV ou moins, et UNE SEULE FOIS de la rencontre (le drapeau est ce qui l'en empêche ensuite). Le reste du
## temps il rend « faux » et l'IA par défaut joue, exactement comme les autres monstres.
##
## ⚠️ C'est le drapeau qui décide, pas les PV : un Lashiec soigné au-dessus du seuil, puis redescendu, ne
## se renforce pas deux fois — c'est le « If Not GetStatus(i, STATE_SCRIPT_1) » du classeur.
static func _lashiec(combat: Node, monstre: FicheEntite) -> bool:
	if a_le_drapeau(monstre, 1):
		return false
	if pourcentage_de_pv(monstre) > 25:
		return false
	await dire(combat, "%s utilise Renforce sur lui-même !" % monstre.nom)
	# ⚠️ « ApplyPower(i, i, …) » : la cible, c'est LUI (le patron se renforce, il ne frappe personne).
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
##     'If down to 10% hp start next transformation
##     If j <= 10 Then
##         Call SetBattleLabel(... & " is taking a new form!", ...)
##         Call CopyDataObject(GetLine("Profound Darkness II", msheet), i, msheet, wksheet, "Profound Darkness II", True, False, True)
##         SC_PDarknessI = True
##     End If
##
## ⚠️ LA TRANSFORMATION SE FAIT À SA PROPRE LIGNE (`CopyDataObject(..., i, ...)`), PAS à la première place du
## champ de bataille comme celle des fusions : la bête garde son rang dans l'ordre. Et c'est heureux, parce
## que c'est le patron d'un BOSS solitaire, pas d'un duo qui se rejoigne.
## ⚠️ AU-DESSUS DE 10 %, ELLE NE FAIT RIEN ET JOUE SON TOUR (la fonction rend faux) : soignée juste
## au-dessus du seuil, elle attend la manche suivante pour basculer. Le seuil est lu AVANT tout le reste,
## une seule fois par tour, comme chez les autres patrons de PV.
## ⚠️⚠️ LE `STATE_PLOT` DU CLASSEUR EST LAISSÉ DE CÔTÉ, ET C'EST UNE QUESTION DE RÈGLES, PAS DE CODE : les
## deux Profound Darkness l'appliquent à CHAQUE tour, avant même de regarder leurs PV. `STATE_PLOT` est un
## état du classeur qui n'existe pas chez nous, et RIEN dans ses 1627 lignes ne dit ce qu'il fait — il est
## posé là et jamais relu (mesuré : il n'apparaît nulle part ailleurs que dans ces deux appels). Traduire
## « il se passe quelque chose à chaque tour » demande de décider QUOI, et ce n'est pas à un port de le
## choisir d'office : c'est à l'auteur de trancher. Le patron est donc porté jusqu'à cette ligne, et l'état
## est signalé ici plutôt qu'inventé.
static func _prendre_une_nouvelle_forme(combat: Node, monstre: FicheEntite,
		nom_de_la_forme: String) -> bool:
	# ⭐ LE `Call ApplyStatus(i, STATE_PLOT)` DU CLASSEUR, À CHAQUE TOUR ET AVANT MÊME DE REGARDER LES PV :
	# la bête repose son Intrigue (voir GameConstants.States.PLOT et FicheEntite.tomber_si_mort). Ce n'est
	# pas une redondance : « plot » n'est PAS une immunité de combat mais un garde-fou de scénario, et le
	# patron le réaffirme à chaque tour comme le classeur le fait. La FORME OBTENUE n'hérite de rien —
	# c'est SA fiche qui décide si elle doit être protégée (la troisième ne l'est pas).
	monstre.appliquer_statut("plot")
	if pourcentage_de_pv(monstre) > 10:
		return false
	var forme := _monstre(nom_de_la_forme)
	if forme == null:
		return false
	await dire(combat, "%s prend une nouvelle forme !" % monstre.nom)
	# ⭐ LA NOUVELLE FORME SE POSE À SA PLACE (17 déc. 2026) : sur la ligne, la sienne ; sur la grille, ses cases
	# — la bête ne se téléporte pas au bout du plateau en changeant de forme.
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

## LE POUVOIR QUE LA FICHE PORTE, PAR SON NOM — « Frightful Presence » est une capacité INNÉE du dragon
## (c'est sa fiche qui la lui donne), et non un pouvoir du catalogue partagé : on la cherche donc SUR LA
## CRÉATURE, jamais par le catalogue des sorts.
## Un nom absent rend null ET le dit : un patron muet serait pire qu'un avertissement (même règle que
## `_monstre`).
static func _capacite_de_la_fiche(monstre: FicheEntite, nom: String) -> FicheCapacite:
	if monstre == null:
		return null
	for capacite in monstre.get_capacites_connues():
		if capacite != null and capacite.nom.strip_edges() == nom:
			return capacite
	push_warning("Patron d'IA : la fiche de « %s » ne porte aucun pouvoir nommé « %s »." % [monstre.nom, nom])
	return null


## ⭐⭐⭐ LA PRÉSENCE TERRIBLE DES DRAGONS DE 5e — le patron qui n'est PAS dans le classeur VBA (demande de
## l'auteur, 21 déc. 2026) : « utilise sa frightful presence en supplément de soit une attaque / soit un
## souffle et mets state_script 1 sur true (à ne faire qu'au premier tour) ».
##
## ⚠️⚠️ CE QUI FAIT TOUT MARCHER, C'EST QU'IL REND FAUX : le contrat du carrefour est celui du classeur —
## « vrai = j'ai joué, le tour est consommé ; faux = rien, OU QUELQUE CHOSE DE PLUS, et l'IA par défaut joue
## ensuite » (voir l'en-tête de ce fichier). Le dragon annonce donc sa présence terrifiante PUIS mord ou
## souffle DANS LE MÊME TOUR. Rendre vrai ici lui ferait perdre son tour — exactement ce que l'auteur
## refuse, et c'est la seule raison pour laquelle ce patron n'a rien d'autre à faire.
##
## ⚠️ LE DRAPEAU N°1 (le STATE_SCRIPT_1 du classeur) EST CE QUI LA LIMITE AU PREMIER TOUR : il est posé ici
## et remis à zéro au début de chaque rencontre (voir Combat.remettre_les_usages_a_neuf), pas à chaque
## manche — la présence part donc UNE FOIS PAR COMBAT, et jamais deux.
##
## ⚠️ LE SOUFFLE RESTE L'AFFAIRE DE L'IA NORMALE, et ce n'est pas un oubli : c'est `recharge_rate`, sur sa
## fiche, qui dit s'il est disponible. L'IA par défaut le prend quand il est rechargé, et frappe sinon.
##
## ⚠️⚠️ ET ELLE N'A AUCUN INTÉRÊT À SORTIR SEULE : une présence terrifiante ne fait aucun dégât, et
## l'auteur l'a dit — « il n'a aucun intérêt à la rejouer seule sinon il perd un tour ». C'est pourquoi les
## fiches des dragons la portent dans `ai_block` avec un poids de 0, qui l'écarte du tirage de l'IA (voir
## FicheEntite.get_poids_ia) : elle ne sort QUE d'ici, et elle sort une seule fois.
static func _frightful_presence(combat: Node, monstre: FicheEntite) -> bool:
	if a_le_drapeau(monstre, 1):
		return false
	var pouvoir := _capacite_de_la_fiche(monstre, NOM_DE_LA_PRESENCE)
	if pouvoir == null:
		return false
	poser_le_drapeau(monstre, 1)
	await dire(combat, "%s dévoile sa présence terrifiante !" % monstre.nom)
	await combat.lancer_et_annoncer(monstre, pouvoir, les_joueurs(combat))
	return false
