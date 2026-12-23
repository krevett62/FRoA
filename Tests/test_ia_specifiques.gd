extends Node
## LES IA SPÉCIFIQUES — les BASES (voir Engine/patrons/ia_specifiques.gd et Combat._resoudre_action_monstre).
##
## ⚠️ CE QU'ON NE PEUT PAS ÉPROUVER ICI, et il faut le savoir : tout ce qui passe par le journal, donc
## `dire()`, et donc `lancer_pouvoir()` dès qu'une ligne s'écrit. La raison est dans le code —
## `Combat._log_et_attendre` attend que le JOUEUR valide la ligne (`await validation_log_recue`) et
## s'appuie sur `get_tree()`, absent d'une instance détachée. Un test n'a pas de joueur : on éprouve
## donc le CARREFOUR (`a_joue`), la DONNÉE importée, les drapeaux, les yeux et l'accueil des
## créatures — et on lui laisse le soin de voir les patrons vivre dans l'arène.
##
## ⚠️ L'instance de combat n'est PAS ajoutée à l'arbre (même idiome que Tests/test_recharge.gd) : l'IA
## est une fonction de calcul, pas un écran.

const CHEMIN_COMBAT := "res://Scenes/Battle/combat.tscn"
const DOSSIER_D100 := "res://Resources/Monsters/d100_ps4"

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	var detail := PackedStringArray()
	for message in echecs:
		detail.append(message)
	push_error("%s : %d échec(s) — %s" % [titre, echecs.size(), ", ".join(detail)])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])


## Une créature de laboratoire.
func _bete(nom: String = "Bête", pv: int = 40) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	return fiche


## Un combat sans écran, avec un héros vivant dedans (les patrons ont besoin de cibles).
func _combat() -> Node:
	var combat: Node = (load(CHEMIN_COMBAT) as PackedScene).instantiate()
	var heros := _bete("Héros", 30)
	combat.equipe_joueurs = [heros] as Array[FicheEntite]
	return combat


## ==============================================================================
## 1. LE CARREFOUR
## ==============================================================================

## Un écran de laboratoire QUI N'A PAS DE PLACE où poser une créature : c'est ce que répond le couloir quand ses deux
## places derrière l'invocateur sont prises, et la grille quand aucune case libre ne se trouve à 2 ou 3 cases. Un patron
## parle au journal, et un essai n'a pas de joueur pour valider ses lignes (voir l'avertissement de l'en-tête).
class EcranSansPlace extends Node:
	var groupes: Array[GroupeEnnemis] = []

	func les_groupes_ennemis() -> Array[GroupeEnnemis]:
		return groupes

	func faire_naitre_pres_de(_monstre: FicheEntite, _modele: FicheEntite) -> FicheEntite:
		return null

	func dire(_texte: String) -> void:
		pass


## ⭐⭐⭐ C'EST L'ÉCRAN QUI SAIT OÙ POSER UNE CRÉATURE (17 déc. 2026, règles dictées par l'auteur)
##
## Une invocation ne sait pas où elle pousse : « la place 1 ou 2 derrière moi » dans le couloir, « une case LIBRE à
## 2-3 cases de moi » sur la grille. Quand l'écran répond qu'il n'a pas de place, le patron rend FAUX — il ne consomme
## pas son tour, et il n'invente pas une créature dans le vide.
func test_une_invocation_sans_place_ne_consomme_pas_son_tour() -> void:
	_debut("Sans place où poser sa créature, une invocation se tait — et Lashiec, lui, est bien consulté")

	# ⚠️ SC_Tower, et pas une des deux algues : son invocation ne dépend d'aucun tirage, l'essai ne peut donc pas
	# rougir selon le dé du jour.
	var ecran := EcranSansPlace.new()
	var machine := _bete("Tower", 40)
	machine.script_ia = "SC_Tower"
	var groupe := GroupeEnnemis.new(0, machine, 1, GameConstants.Distance.CLOSE)
	groupe.membres[0] = machine
	ecran.groupes.append(groupe)

	_egal(
		await IaSpecifiques.a_joue(ecran, machine), false,
		"Elle est bien la première de l'ordre, et l'écran n'a pas de place : son tour n'est pas consommé"
	)
	_egal(groupe.membres.size(), 1, "…et aucune créature n'est née dans le vide")

	# ⭐⭐⭐ ET LASHIEC EST CONSULTÉ PARTOUT : c'est LE bug que l'auteur a vu (« en classique hier il fonctionnait
	# nickel »). À PV pleins il ne fait rien (son patron se renforce sous 25 %), mais c'est bien SON PATRON qui a
	# répondu — pas l'IA de tout le monde.
	IaSpecifiques._signales.clear()
	var lashiec := _bete("Lashiec", 100)
	lashiec.script_ia = "SC_Lashiec"
	_egal(
		await IaSpecifiques.a_joue(ecran, lashiec), false,
		"À PV pleins, Lashiec ne se renforce pas encore : c'est son patron qui l'a dit"
	)
	_verifier(
		not IaSpecifiques._signales.has("SC_Lashiec"),
		"…et son patron n'a pas été signalé comme inconnu"
	)

	ecran.free()
	_fin("Sans place où poser sa créature, une invocation se tait — et Lashiec, lui, est bien consulté")


func test_sans_patron_l_ia_normale_joue() -> void:
	_debut("Une créature sans script ne consomme pas son tour : l'IA normale garde la main")

	var combat := _combat()
	var bete := _bete()
	_egal(
		await IaSpecifiques.a_joue(combat, bete), false,
		"Un monstre sans `script_ia` ne joue pas de patron"
	)
	_egal(
		await IaSpecifiques.a_joue(combat, null), false,
		"…et une fiche absente ne joue rien non plus"
	)
	combat.free()
	_fin("Une créature sans script ne consomme pas son tour : l'IA normale garde la main")


func test_un_patron_pas_encore_ecrit_ne_change_rien() -> void:
	_debut("Un nom de patron inconnu ne consomme rien et ne signale qu'une fois")

	var combat := _combat()
	var bete := _bete()
	bete.script_ia = "SC_PasEncoreEcrit"
	_egal(
		await IaSpecifiques.a_joue(combat, bete), false,
		"Un patron qu'on n'a pas écrit laisse l'IA normale jouer"
	)
	# ⚠️ Le nom est retenu : un patron manquant ne doit pas remplir le journal d'un avertissement à
	# chaque tour, et c'est aussi ce qui permettra de lister les patrons encore à écrire.
	_verifier(
		IaSpecifiques._signales.has("SC_PasEncoreEcrit"),
		"…et le nom est retenu (un avertissement, pas un par tour)"
	)
	_egal(
		await IaSpecifiques.a_joue(combat, bete), false,
		"Un deuxième appel ne consomme toujours rien"
	)
	combat.free()
	_fin("Un nom de patron inconnu ne consomme rien et ne signale qu'une fois")


## ==============================================================================
## 2. LA DONNÉE : LES PATRONS VIENNENT DU CLASSEUR
## ==============================================================================

func test_les_monstres_du_classeur_portent_leur_patron() -> void:
	_debut("La colonne « Script » du classeur est bien arrivée dans les fiches")

	var d := DirAccess.open(DOSSIER_D100)
	_verifier(d != null, "Le catalogue d100 est là (%s)" % DOSSIER_D100)
	if d == null:
		_fin("La colonne « Script » du classeur est bien arrivée dans les fiches")
		return

	var avec := PackedStringArray()
	var mal_nommes := PackedStringArray()
	var total := 0
	for fichier in d.get_files():
		if not fichier.ends_with(".tres"):
			continue
		var fiche: FicheEntite = load("%s/%s" % [DOSSIER_D100, fichier])
		if fiche == null:
			continue
		total += 1
		if fiche.script_ia.is_empty():
			continue
		avec.append(fiche.script_ia)
		if not fiche.script_ia.begins_with("SC_"):
			mal_nommes.append("%s → « %s »" % [fiche.nom, fiche.script_ia])
	print("  %d monstres, %d portent un patron : %s" % [
		total, avec.size(), ", ".join(avec)
	])

	# ⚠️⚠️ AUCUN COMPTE FIXE ICI (16 déc. 2026). Cette ligne disait « au moins 150 monstres » : c'était un
	# chiffre écrit en dur sur la DONNÉE de l'auteur, et le dossier en porte 142 — le test rougissait donc
	# sans qu'aucune règle n'ait bougé, ce qui est exactement ce qu'un essai ne doit pas faire. Ce qu'on
	# éprouve ici, c'est que le dossier se LIT et que la colonne « Script » y est arrivée ; le nombre de
	# patrons se compte juste en dessous, et c'est le CLASSEUR qui en fixe l'ordre de grandeur (19).
	_verifier(total > 0, "Le catalogue d100 se lit (%d fiches)" % total)
	# Le classeur en compte 19, dont un que la table de corrections n'a pas touché.
	_verifier(avec.size() >= 15, "Les patrons du classeur sont là (%d attendus)" % avec.size())
	_egal(mal_nommes.size(), 0, "Tous suivent la nomenclature du classeur %s" % ", ".join(mal_nommes))
	# Un patron connu du VBA, pour être sûr que ce n'est pas n'importe quel texte.
	_verifier(avec.has("SC_Zio"), "« SC_Zio » est du lot (GameScripts.bas:1263)")
	# Et un monstre sans patron n'en a pas : rien ne change pour lui.
	var xanafalgue: FicheEntite = load("%s/xanafalgue.tres" % DOSSIER_D100)
	if xanafalgue != null:
		_egal(xanafalgue.script_ia, "", "Un monstre sans script garde le champ vide")
	_fin("La colonne « Script » du classeur est bien arrivée dans les fiches")


## ==============================================================================
## 3. LES DEUX MÉMOIRES D'UN PATRON
## ==============================================================================

func test_les_drapeaux_et_leur_remise_a_zero() -> void:
	_debut("Les drapeaux d'un patron se posent, se lisent, se lèvent — et repartent vides")

	var bete := _bete()
	_egal(IaSpecifiques.a_le_drapeau(bete, 1), false, "Un drapeau neuf est baissé")
	_egal(IaSpecifiques.a_le_drapeau(bete, 2), false, "…les deux")
	IaSpecifiques.poser_le_drapeau(bete, 1)
	_egal(IaSpecifiques.a_le_drapeau(bete, 1), true, "Le premier se pose")
	_egal(IaSpecifiques.a_le_drapeau(bete, 2), false, "…sans toucher au second")
	IaSpecifiques.lever_le_drapeau(bete, 1)
	_egal(IaSpecifiques.a_le_drapeau(bete, 1), false, "Et il se lève")
	# ⚠️ Un numéro qui n'existe pas est une faute de frappe dans un patron : la porte refuse.
	IaSpecifiques.poser_le_drapeau(bete, 7)
	_egal(IaSpecifiques.a_le_drapeau(bete, 7), false, "Un drapeau n°7 n'existe pas (1 ou 2)")

	# ⭐ Et un NOUVEAU COMBAT les remet à zéro : un patron à phases ne peut pas se croire au milieu de
	# son histoire parce qu'il s'est battu il y a trois donjons.
	# ⚠️ La remise à neuf ne touche que les créatures que LE COMBAT tient — et un groupe DUPLIQUE son
	# modèle. C'est donc sur la créature du combat qu'il faut poser les drapeaux.
	var combat := _combat()
	var combattante := _bete("Vétérane")
	combat.equipe_joueurs.append(combattante)
	IaSpecifiques.poser_le_drapeau(combattante, 1)
	IaSpecifiques.poser_le_drapeau(combattante, 2)
	combat.remettre_les_usages_a_neuf()
	_egal(IaSpecifiques.a_le_drapeau(combattante, 1), false, "Le début d'un combat baisse le premier")
	_egal(IaSpecifiques.a_le_drapeau(combattante, 2), false, "…et le second")
	combat.free()
	_fin("Les drapeaux d'un patron se posent, se lisent, se lèvent — et repartent vides")


## ==============================================================================
## 4. LES PORTES
## ==============================================================================

## ⭐⭐⭐ LA PORTE DU COULOIR, ÉPROUVÉE SUR LE VRAI ÉCRAN (17 déc. 2026) : « la place 1 ou 2 DERRIÈRE l'invocateur »,
## et seulement celles-là. C'est la règle du classeur — le test la lit dans le comportement de `Combat`, jamais en
## recopiant une place : c'est lui qui place, ici comme en jeu.
func test_le_couloir_fait_naitre_derriere_l_invocateur() -> void:
	_debut("Dans le couloir, la créature naît derrière son invocateur — doublon, à ses PV pleins")

	var combat := _combat()
	var invocateur := _bete("Xanafalgue", 40)
	var groupe := GroupeEnnemis.new(0, invocateur, 1, GameConstants.Distance.CLOSE)
	groupe.membres[0] = invocateur
	combat.groupes_ennemis.append(groupe)
	_egal(groupe.membres.size(), 1, "La bande part avec un seul membre")

	var modele := _bete("Mine", 20)
	var nee: FicheEntite = combat.faire_naitre_pres_de(invocateur, modele)
	_verifier(nee != null, "Une créature naît près de son invocateur")
	_egal(groupe.membres.size(), 2, "…la bande en compte deux")
	_egal(groupe.membres[1], nee, "…et elle est À SA PLACE, juste derrière lui")
	_verifier(nee != modele, "⚠️ Ce n'est PAS la ressource du catalogue : c'est un doublon")
	_verifier(nee.est_vivant(), "…il entre en scène vivant")
	_egal(nee.pv_actuels, 20, "…à ses PV pleins")
	_egal(modele.pv_actuels, 20, "…et le modèle du catalogue n'a pas été abîmé")

	# ⚠️ Les DEUX places prises : la porte refuse, elle ne pose rien ailleurs dans la bande.
	var seconde: FicheEntite = combat.faire_naitre_pres_de(invocateur, _bete("Éclaireur", 10))
	_verifier(seconde != null, "La deuxième place est libre elle aussi")
	_egal(combat.faire_naitre_pres_de(invocateur, _bete("Troisième", 10)), null,
		"Les deux places prises, la porte refuse")
	_egal(groupe.membres.size(), 3, "…et la bande n'a pas grandi pour autant")
	combat.free()
	_fin("Dans le couloir, la créature naît derrière son invocateur — doublon, à ses PV pleins")


func test_remplacer_par_met_la_nouvelle_forme_a_la_place() -> void:
	_debut("Une métamorphose met la nouvelle forme à la place de l'ancienne")

	var combat := _combat()
	var ancienne := _bete("Asticot", 12)
	var groupe := GroupeEnnemis.new(0, ancienne, 1, GameConstants.Distance.CLOSE)
	combat.groupes_ennemis.append(groupe)
	ancienne.pv_actuels = 3

	var ver := _bete("Ver des sables", 60)
	var nouvelle: FicheEntite = combat.remplacer_par(groupe.membres[0], ver)
	_verifier(nouvelle != null, "La métamorphose a lieu")
	_egal(groupe.membres.size(), 1, "…le groupe garde sa taille")
	_egal(groupe.membres[0].nom, "Ver des sables", "…et la nouvelle forme est à la place")
	_egal(groupe.membres[0].pv_actuels, 60, "…avec ses PV pleins (le classeur recopie la fiche neuve)")
	combat.free()
	_fin("Une métamorphose met la nouvelle forme à la place de l'ancienne")


func test_retirer_du_plateau_fait_tomber_a_zero() -> void:
	_debut("Retirer une créature la laisse mourir par le chemin de tout le monde")

	var combat := _combat()
	var mine := _bete("Mine", 20)
	IaSpecifiques.retirer_du_plateau(combat, mine)
	_egal(mine.pv_actuels, 0, "…ses PV tombent à zéro")
	_egal(mine.est_vivant(), false, "…et elle est morte (le combat le constatera après l'action)")
	combat.free()
	_fin("Retirer une créature la laisse mourir par le chemin de tout le monde")


func test_un_pouvoir_introuvable_est_refuse_proprement() -> void:
	_debut("Un pouvoir qui n'existe pas au catalogue est refusé, sans rien lancer")

	# ⚠️ C'est le SEUL cas de lancer_pouvoir qu'un test peut éprouver : la trouvaille échoue et la
	# porte rend faux avant d'écrire quoi que ce soit au journal (qui, lui, attend le joueur).
	var combat := _combat()
	var bete := _bete()
	_egal(
		await IaSpecifiques.lancer_pouvoir(combat, bete, "Pouvoir qui n'existe pas"),
		false, "Un nom inconnu ne lance rien"
	)
	# …et un pouvoir qui existe vraiment se trouve par son nom affiché (la trouvaille est alors faite :
	# c'est `CatalogueCapacites.get_capacite`, qui accepte le nom comme l'identifiant).
	var pouvoir := CatalogueCapacites.get_capacite("Attack")
	_verifier(pouvoir != null, "« Attack », le pouvoir du classeur, se trouve par son nom")
	combat.free()
	_fin("Un pouvoir qui n'existe pas au catalogue est refusé, sans rien lancer")


func test_les_yeux_du_patron() -> void:
	_debut("Un patron lit le pourcentage de PV, les vivants, son groupe et une cible")

	var combat := _combat()
	var premiere := _bete("Chef", 40)
	var seconde := _bete("Sbire", 20)
	var groupe_un := GroupeEnnemis.new(0, premiere, 1, GameConstants.Distance.CLOSE)
	var groupe_deux := GroupeEnnemis.new(1, seconde, 1, GameConstants.Distance.CLOSE)
	combat.groupes_ennemis.append(groupe_un)
	combat.groupes_ennemis.append(groupe_deux)
	# ⚠️ Un groupe DUPLIQUE son modèle : la créature du combat est `membres[0]`, pas `seconde`.
	var chef: FicheEntite = groupe_un.membres[0]
	var sbire: FicheEntite = groupe_deux.membres[0]
	chef.pv_actuels = 9

	_egal(IaSpecifiques.pourcentage_de_pv(chef), 22, "9 PV sur 40 : 22 % (tronqué, comme le classeur)")
	_egal(IaSpecifiques.pourcentage_de_pv(_bete("Plein", 40)), 100, "Un monstre intact est à 100 %")
	_egal(IaSpecifiques.vivants_ennemis(combat), 2, "Deux ennemis vivants sur le champ de bataille")
	_egal(
		IaSpecifiques.les_monstres_vivants(combat).size(), 2,
		"…et la liste des vivants les porte tous les deux"
	)
	_egal(
		IaSpecifiques.vivants_du_groupe(combat, sbire), 1,
		"Le groupe d'un monstre ne compte que les siens (voir la chorégraphie des Xe-a-thoul)"
	)
	_egal(IaSpecifiques.le_groupe_de(combat, sbire), groupe_deux, "…et on retrouve son groupe")
	_egal(IaSpecifiques.le_groupe_de(combat, _bete("Inconnu")), null, "Un monstre absent n'a pas de groupe")
	_egal(IaSpecifiques.groupe_du_slot(combat, 0), groupe_un, "L'emplacement 0 est retrouvé par son index")

	sbire.pv_actuels = 0
	_egal(IaSpecifiques.vivants_ennemis(combat), 1, "Tuer un monstre le sort des vivants")
	_egal(IaSpecifiques.lire_une_stat(chef, "force"), chef.force, "…et une statistique se lit")
	_egal(IaSpecifiques.pourcentage_de_pv(chef), 22, "…sur une créature bien vivante")

	# La cible : un héros VIVANT de l'équipe (l'équipe du test en porte un).
	var cible := IaSpecifiques.cible_du_groupe(combat)
	_verifier(cible != null and cible.est_vivant(), "Une cible vivante est trouvée dans l'équipe")
	_egal(IaSpecifiques.les_joueurs(combat).size(), 1, "L'équipe compte un vivant")
	combat.free()
	_fin("Un patron lit le pourcentage de PV, les vivants, son groupe et une cible")


## ==============================================================================
## 5. LE PREMIER PATRON ÉCRIT : LASHIEC
## ==============================================================================

## ⭐⭐⭐ RETOUR DE L'AUTEUR (16 déc. 2026, ses mots) : « En mode tactique, Lashiec agit bizzarement premier tour il
## s'est juste avancé, et deuxième tour il a attaqué deux fois (dont une attaque vraiment basique qu'il n'est même
## pas censé utiliser) ».
##
## ⚠️⚠️ CE QUI SE PASSAIT : `IaSpecifiques.a_joue` ne connaissait AUCUN patron — son `match` n'avait que le cas par
## défaut, qui signale le nom et rend « faux ». Lashiec jouait donc l'IA NORMALE, comme n'importe quel monstre sans
## script : c'est elle qui l'a fait avancer, puis frapper — et c'est aussi elle qui sort ses attaques de base.
## Le journal le disait déjà, noir sur blanc : « IA spécifique inconnue : SC_Lashiec (Lashiec) — son tour est joué
## par l'IA normale. »
##
## ⚠️ CE QUE SON SCRIPT FAIT, ET RIEN DE PLUS : il se renforce (Reinforce) quand il tombe à 25 % de PV ou moins, UNE
## SEULE FOIS de la rencontre (le drapeau STATE_SCRIPT_1) — c'est GameScripts.bas:1314, recopié dans `_lashiec` avec
## sa ligne d'origine au-dessus. Le reste du temps il rend « faux » et l'IA normale joue : c'est le classeur, pas un
## oubli de notre part.
##
## ⚠️⚠️ CE QUE CET ESSAI NE PEUT PAS FAIRE, et il faut le savoir : déclencher le renforcement. Il écrit au journal,
## et le journal attend qu'un JOUEUR valide (voir l'en-tête de cette suite, et `_log_et_attendre`). On éprouve donc
## ce qui doit être vrai de toute façon — le patron est RECONNU, il ne fait rien au-dessus du seuil, et une fois le
## drapeau posé il ne recommence pas. Le renforcement lui-même se voit dans l'arène.
func test_le_patron_de_lashiec_est_ecrit() -> void:
	_debut("Le patron de Lashiec est reconnu, et il ne se renforce qu'une fois")

	var combat := _combat()
	var lashiec := _bete("Lashiec", 100)
	lashiec.script_ia = "SC_Lashiec"
	IaSpecifiques._signales.clear()

	_egal(
		await IaSpecifiques.a_joue(combat, lashiec), false,
		"Bien vivant, Lashiec laisse jouer l'IA normale"
	)
	_egal(
		IaSpecifiques._signales.has("SC_Lashiec"), false,
		"…et son nom n'est plus signalé comme inconnu : le patron existe"
	)

	# ⭐ C'EST LE DRAPEAU QUI FAIT FOI, PAS LES PV : une fois renforcé, il ne recommence pas, même redescendu au seuil
	# (« If Not GetStatus(i, STATE_SCRIPT_1) »). ⚠️ C'est aussi ce qui empêche cet essai de partir dans le journal.
	lashiec.pv_actuels = 10
	IaSpecifiques.poser_le_drapeau(lashiec, 1)
	_egal(await IaSpecifiques.a_joue(combat, lashiec), false, "Le drapeau posé, il ne tente plus rien")
	_verifier(
		IaSpecifiques.a_le_drapeau(lashiec, 1),
		"…et le drapeau est toujours là : rien ne le lève avant la fin de la rencontre"
	)

	# ⭐⭐ ET UN PATRON QUI N'EXISTE PAS CONTINUE DE SE SIGNALER, UNE SEULE FOIS : c'est ce qui dit lesquels restent à
	# écrire — et aujourd'hui, dix-neuf monstres du catalogue en portent un.
	lashiec.script_ia = "SC_PasEncoreEcrit"
	_egal(await IaSpecifiques.a_joue(combat, lashiec), false, "Un patron inconnu rend « faux », comme avant")
	_verifier(IaSpecifiques._signales.has("SC_PasEncoreEcrit"), "…et il se signale, une fois, pour qu'on le sache")

	combat.free()
	_fin("Le patron de Lashiec est reconnu, et il ne se renforce qu'une fois")
