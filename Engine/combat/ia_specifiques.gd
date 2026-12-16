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
	match script:
		# ---------------------------------------------------------------------------------------
		# LA CARTE DES PATRONS — les dix-neuf fonctions `SC_…` du classeur, dans l'ordre de
		# `Docs/VBA/GameScripts.bas`, avec leur ligne. Une ligne restée en commentaire est un patron
		# qu'on n'a PAS encore porté : un monstre qui le porte le dit UNE fois dans le journal (voir
		# `_signales`), puis joue son IA normale en attendant — rien ne se casse, rien ne se tait.
		#
		#   "SC_Igglanova":     await _igglanova(combat, monstre)      # 819   invoque un Xanafalgue
		#   "SC_Gilguenova":    await _gilguenova(combat, monstre)     # 854   invoque un Gicefalgue
		#   "SC_ZolSlug":       await _zol_slug(combat, monstre)       # 889   fusion -> Meta Slug
		#   "SC_Bladeright":    await _bladeright(combat, monstre)     # 922   fusion -> Twinarms
		#   "SC_Hakenleft":     await _hakenleft(combat, monstre)      # 955   fusion -> Twinarms
		#   "SC_Arthropod":     await _arthropod(combat, monstre)      # 988   fusion -> Lifedeleter
		#   "SC_Wiredine":      await _wiredine(combat, monstre)       # 1021  fusion -> Lifedeleter
		#   "SC_InfantWorm":    await _infant_worm(combat, monstre)    # 1054  devient un ver des sables
		# ---------------------------------------------------------------------------------------
		"SC_Floatmine":
			return await _floatmine(combat, monstre)
		"SC_Vorpalsphere":
			return await _vorpalsphere(combat, monstre)
		#   "SC_Commandball":   await _commandball(combat, monstre)    # 1118  commande ses mines
		#   "SC_Tower":         await _tower(combat, monstre)          # 1168  invoque un Floatmine
		#   "SC_Craytube":      await _craytube(combat, monstre)       # 1202  invoque un SatMinion
		"SC_Juza":
			return await _juza(combat, monstre)
		"SC_Zio":
			return await _zio(combat, monstre)
		"SC_Xeathoul":
			return await _xeathoul(combat, monstre)
		"SC_Lashiec":
			return await _lashiec(combat, monstre)
		#   "SC_PDarknessI":    await _p_darkness_i(combat, monstre)   # 1328  devient P. Darkness II
		#   "SC_PDarknessII":   await _p_darkness_ii(combat, monstre)  # 1342  devient P. Darkness III
		#   "SC_Ryuka":         hors combat : renvoie l'équipe à la ville de départ (# 1356), et
		#                       aucun monstre de `d100_ps4` ne le porte.
		# ---------------------------------------------------------------------------------------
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
		var cible := cible_du_groupe(combat)
		if cible != null:
			visees = [cible] as Array[FicheEntite]
	await combat.lancer_et_annoncer(monstre, pouvoir, visees)
	return true


## FAIRE NAÎTRE une créature dans un emplacement du champ de bataille (0…4, le même index que celui
## des groupes). `position` négative l'ajoute à la fin du groupe. Rend l'instance créée — un DOUBLON
## du modèle, jamais la ressource du catalogue.
static func faire_naitre(combat: Node, modele: FicheEntite, index_slot: int,
		position: int = -1) -> FicheEntite:
	var groupe := groupe_du_slot(combat, index_slot)
	if groupe == null:
		return null
	var bete := groupe.accueillir(modele, position)
	combat.rafraichir_l_affichage()
	return bete


## REMPLACER une créature par une autre, À SA PLACE : la métamorphose du classeur (l'infant worm qui
## devient un ver des sables, Profound Darkness I qui devient II). La nouvelle forme arrive avec ses
## PV pleins — c'est ce que fait le classeur, qui recopie la ligne du monstre neuf.
static func remplacer_par(combat: Node, monstre: FicheEntite, modele: FicheEntite) -> FicheEntite:
	var groupe := le_groupe_de(combat, monstre)
	if groupe == null:
		return null
	var index := groupe.membres.find(monstre)
	if index < 0:
		return null
	var nouvelle := groupe.remplacer(index, modele)
	combat.rafraichir_l_affichage()
	return nouvelle


## RETIRER une créature du plateau (une mine qui explose et disparaît). ⚠️ Elle tombe simplement à
## zéro PV : le combat constate la mort juste après l'action (`_verifier_fin_combat`, appelé à la fin
## de chaque tour d'acteur) — on n'invente pas une seconde façon de mourir.
static func retirer_du_plateau(combat: Node, monstre: FicheEntite) -> void:
	if monstre == null:
		return
	monstre.pv_actuels = 0
	combat.rafraichir_l_affichage()


## ==============================================================================
## 3. LES YEUX — ce qu'un patron a le droit de LIRE
## ==============================================================================

## Une cible dans l'équipe du joueur, tirée comme le fait l'IA (et qui tient compte des résistances).
## ⚠️ À appeler SEULEMENT si le patron a besoin d'une cible : le classeur en tirait une d'avance pour
## tous les patrons, ce qui consommait un tirage même quand le script s'en moquait.
static func cible_du_groupe(combat: Node,
		element: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT) -> FicheEntite:
	return combat.choisir_cible_equipe_ponderee(combat.equipe_joueurs, element)


## Les membres VIVANTS de l'équipe du joueur (le « on frappe tout le monde » du classeur).
static func les_joueurs(combat: Node) -> Array[FicheEntite]:
	var vivants: Array[FicheEntite] = []
	for membre in combat.equipe_joueurs:
		if membre != null and membre.est_vivant():
			vivants.append(membre)
	return vivants


## Tous les monstres VIVANTS, tous groupes confondus : c'est le `GetNumAlive(enemy)` du classeur, qui
## compte les ennemis du champ de bataille entier (les Xe-a-thoul s'en servent pour vérifier qu'ils
## sont bien trois).
static func les_monstres_vivants(combat: Node) -> Array[FicheEntite]:
	var vivants: Array[FicheEntite] = []
	for groupe: GroupeEnnemis in combat.groupes_ennemis:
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
	for groupe: GroupeEnnemis in combat.groupes_ennemis:
		if groupe.membres.has(monstre):
			return groupe
	return null


## L'emplacement d'un groupe, par son index (0…4).
static func groupe_du_slot(combat: Node, index_slot: int) -> GroupeEnnemis:
	for groupe: GroupeEnnemis in combat.groupes_ennemis:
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
## À FAIRE, le jour où un patron en aura besoin (le `E-Agi = 0` de Zio) : `regler_une_stat()`. Poser
## une statistique de base demande de décider ce que ça veut dire chez nous — une valeur écrasée, ou
## un état d'affaiblissement ? — et ce n'est pas à une porte de le deviner.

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


## GameScripts.bas:1248 — Forceflash sur toute l'équipe, sous 25 % de PV et sur un jet de 70 %.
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
## ⚠️ À FAIRE, ET C'EST UNE QUESTION DE RÈGLES, PAS DE CODE : le classeur écrit `E-Agi = 0` avant de
## lancer la barrière (« il ne peut plus esquiver »). Traduire cela chez nous demande de décider ce que
## « Agilité à zéro » veut dire — une statistique écrasée, ou un état d'affaiblissement — et il n'y a
## aucune porte pour ça aujourd'hui (voir la note des drapeaux). Zio pose donc sa barrière sans ce détail.
static func _zio(combat: Node, monstre: FicheEntite) -> bool:
	if lire_une_stat(monstre, "force") >= 255:
		if a_le_drapeau(monstre, 2):
			var cible := cible_du_groupe(combat)
			await dire(combat, "%s lance une onde d'énergie noire sur %s !" % [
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
		await dire(combat, "%s lance sa barrière de magie !" % monstre.nom)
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
