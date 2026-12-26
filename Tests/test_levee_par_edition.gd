extends Node

## ⭐⭐⭐⭐⭐ LA LEVÉE D'ÉTATS SELON L'ÉDITION (demande de l'auteur, 25 déc. 2026) : « méthode "3e" est la plus
## facile à implémenter des deux ; en revanche 5e, ce qui m'inquiétait, c'est que le upscale pour un dispel
## affecte une valeur "slot", chose qu'on n'exprime pas dans les valeurs d'effets ».
##
## Les deux règles sont SÉPARÉES, et le choix se fait PAR DISPEL (`EffetCapacite.methode_dispel`) :
##   • `AUCUNE` — le défaut de TOUTE la donnée existante : aucun dé, exactement comme avant ;
##   • `NIVEAU_DU_LANCEUR` (3e) — `le dé + le niveau de QUI LANCE + le « dispel check »` contre
##     `DD_DE_LA_LEVEE_3E (11) + le niveau de QUI A POSÉ` ;
##   • `EMPLACEMENT` (5e) — AUTOMATIQUE jusqu'à l'emplacement que la levée dépense, un jet au-delà, la
##     comparaison portant sur le NIVEAU DU SORT de l'état.
##
## ⭐⭐⭐⭐⭐ ET LA « DISPEL CHECK » QUE L'AUTEUR A DEMANDÉE EST LÀ (25 déc. 2026) : `EffectTarget.JET_DE_LEVEE`,
## que les DEUX éditions ajoutent à leur dé. C'est une STATISTIQUE : un don, un état ou un objet la porte comme
## il porterait un bonus de Force.
##
## ⚠️⚠️ ET « DONNER UN SLOT DE NIVEAU X EN BONUS » EST AUTRE CHOSE — la correction de l'auteur : « par bonus je
## pensais à un ajout de la quantité de slots maxi au niveau correspondant pour le personnage. Ex un objet/don
## avec boost, valeur 1, confère à son porteur 1 slot de niveau 1 supplémentaire. » **Ça existe déjà** : c'est
## `EffectTarget.EMPLACEMENTS_SORTS` — et ce sont des emplacements À REMPLIR, jamais un niveau de lancement.
## ⭐⭐⭐⭐⭐ ET SON NIVEAU VIT SUR L'EFFET (correctif du 25 déc. 2026, sa question : « pourquoi la valeur doit être 1
## si on veut augmenter les slots de niveau 3 et pourquoi l'effet qui porte ce boost lit son niveau en tant que
## valeur ? si mon don veut incorporer 2 effets, un qui donne un slot de niveau 1 et le second un de niveau 2,
## le tout dans la même capacité ? ») : la VALEUR est le NOMBRE (« 2 » = deux emplacements), le NIVEAU est
## `EffetCapacite.niveau_effet` SUR CHAQUE EFFET — donc deux effets d'une même capacité visent deux niveaux.
##
## ⭐⭐⭐⭐⭐ ET LES DEUX GRANDEURS QUE L'AUTEUR A NOMMÉES EXISTENT DEPUIS CE JOUR-LÀ : `NIVEAU_DE_LANCEUR` (le
## « caster level bonus » du 3e, lu par FicheEntite.niveau_de_lanceur) et `BONUS_DE_SCALING` (le « slot scaling
## bonus » du 5e, lu par FicheEntite.slots_de_scaling) — voir Tests/test_bonus_de_lanceur_et_de_scaling.gd.
##
## ⚠️⚠️ CE QU'ON ÉPROUVE EST LE MÉCANISME, JAMAIS UNE VALEUR : les niveaux et les emplacements de ces essais
## sont des PARAMÈTRES du mécanisme, et on les choisit EXTRÊMES pour que le dé ne puisse ni sauver ni condamner
## ce qu'on mesure — un bonus de -1000 prouve qu'une levée est AUTOMATIQUE, puisqu'elle passe quand même.
##
## ⚠️ AUCUN EFFET DISPEL DU CATALOGUE N'EST LU NI COMPTÉ ICI, et rien n'écrit dans une sauvegarde.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _une_cible() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Témoin"
	fiche.pv_max = 40
	fiche.pv_actuels = 40
	return fiche


## Un état qui TIENT : une malédiction à durée en tours, en malus d'attaque — assez pour durer, trop petit pour
## tuer qui que ce soit. C'est ce que la levée aura à décider.
func _un_etat_qui_dure() -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.CURSE
	effet.cible_stat = GameConstants.EffectTarget.ATTAQUE
	effet.formule = "-1"
	effet.duree_type = GameConstants.EffectDuration.ROUNDS
	effet.duree_tours = 5
	return effet


## L'état posé, avec ses TROIS marques de lancement : c'est la PORTE RÉELLE du jeu
## (voir FicheEntite.poser_un_effet_durable), donc elles arrivent exactement comme un sort les fait arriver.
##
## `niveau_lanceur` = qui l'a posé ; `niveau_slot` = l'emplacement que ce lanceur a PAYÉ (surclassement
## compris) ; `niveau_sort` = le NIVEAU DU SORT lui-même (0 = « ce n'est pas un sort ») — c'est ce dernier que
## la levée de l'édition 5 compare, et les deux autres voyagent avec lui sans qu'aucune règle ne les lise.
func _poser(fiche: FicheEntite, niveau_lanceur: int = 0, niveau_slot: int = -1,
		niveau_sort: int = 0) -> void:
	fiche.poser_un_effet_durable("État d'essai", _un_etat_qui_dure(), -1, 1, false,
			niveau_lanceur, niveau_slot, niveau_sort)


## La levée, par sa porte réelle — universelle (aucune catégorie annoncée), avec sa méthode, ses propres
## marques et son « dispel check ». `journal` recueille ce qui a résisté.
func _lever(fiche: FicheEntite, methode: GameConstants.MethodeDispel, niveau_lanceur: int = 0,
		niveau_slot: int = -1, bonus_du_jet: int = 0, journal: Array[String] = [],
		categories: PackedStringArray = PackedStringArray(),
		statuts_nommes: PackedStringArray = PackedStringArray()) -> int:
	return fiche.dissiper_les_etats(categories, methode, niveau_lanceur, niveau_slot,
			bonus_du_jet, statuts_nommes, journal)


## LES ÉTATS DU CATALOGUE QUI SE LAISSENT LEVER, trouvés PAR LEURS PROPRIÉTÉS et jamais par leur nom : les data
## bougent (« les constantes sont amenées à être modifiées »), et un essai qui citerait « poison » tomberait le jour où
## l'auteur le réserve aux morts. `nombre` en demande plusieurs, le premier convient souvent.
func _etats_qui_se_levent(nombre: int) -> Array[Statut]:
	var trouves: Array[Statut] = []
	for id in Statuts.get_ids_des_fichiers():
		var statut: Statut = Statuts.get_statut(str(id))
		if statut == null or not statut.dispellable or statut.reserve_aux_morts:
			continue
		if statut.dispellable_seulement_si_nomme:
			continue
		trouves.append(statut)
		if trouves.size() >= nombre:
			break
	return trouves


## Un « dispel check » permanent sur cette fiche : c'est la porte d'un DON, d'un ÉTAT ou d'un OBJET, et elle
## est la même pour les trois (voir FicheEntite.get_stat_totale, étape 3).
func _donner_un_dispel_check(fiche: FicheEntite, valeur: int) -> void:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = GameConstants.EffectTarget.JET_DE_LEVEE
	effet.formule = str(valeur)
	fiche.ajouter_etat("Dispel check d'essai", effet, valeur, 6)


## UN EFFET QUI AJOUTE DES EMPLACEMENTS À UN NIVEAU (voir EffectTarget.EMPLACEMENTS_SORTS) : la VALEUR est le
## NOMBRE, et le NIVEAU est `niveau_effet` SUR L'EFFET — c'est ce qui permet à une même capacité d'en viser
## plusieurs (voir le dernier essai de ce fichier).
func _un_effet_d_emplacement(niveau: int, combien: int) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = GameConstants.EffectTarget.EMPLACEMENTS_SORTS
	effet.formule = str(combien)
	effet.niveau_effet = niveau
	return effet


## Un DON qui en ajoute : le don n'annonce plus aucun niveau (son `niveau_slot` reste à 0), c'est chaque EFFET
## qui porte le sien.
func _un_don_qui_donne_des_emplacements(niveau: int, combien: int) -> FicheCapacite:
	var don := FicheCapacite.new()
	don.nom = "Don d'essai"
	don.type = GameConstants.TypeCapacite.PASSIF
	don.effets.append(_un_effet_d_emplacement(niveau, combien))
	return don


## ==============================================================================
## 1. LE DÉFAUT : AUCUNE MÉTHODE NE CHANGE RIEN
## ==============================================================================

func test_aucune_ne_change_rien_et_ignore_les_marques() -> void:
	_debut("La méthode AUCUNE prend tout, sans regarder les marques")
	var cible := _une_cible()
	# Des marques ABSURDES, exprès : la méthode qui ne jette rien ne doit pas même les regarder.
	_poser(cible, 99, 99, 99)
	_poser(cible, 0, -1, 0)

	_egal(_lever(cible, GameConstants.MethodeDispel.AUCUNE), 2,
		"Les deux états tombent — aucune marque ne peut les sauver")
	_egal(cible.etats_actifs.size(), 0, "…et il ne reste rien")

	# ET LA MÊME CHOSE SANS RIEN PASSER DU TOUT : c'est l'appel d'hier, mot pour mot.
	_poser(cible, 99, 99, 99)
	_egal(cible.dissiper_les_etats(), 1, "L'appel d'hier (aucun argument) se conduit pareil")
	_fin("La méthode AUCUNE prend tout, sans regarder les marques")


## ==============================================================================
## 2. L'ÉDITION 3 : LE NIVEAU DU LANCEUR CONTRE LE NIVEAU DE QUI A POSÉ
## ==============================================================================

## ⭐⭐ UNE SEULE VARIABLE : la levée est deux fois la même (niveau 20), et seule la marque de l'état change.
func test_l_edition_3_lit_le_niveau_de_qui_a_pose() -> void:
	_debut("En 3e, c'est le niveau de qui a posé l'état qui est opposé")
	var faible := _une_cible()
	_poser(faible, 1, 3, 1)
	_egal(_lever(faible, GameConstants.MethodeDispel.NIVEAU_DU_LANCEUR, 20), 1,
		"Un lanceur de niveau 20 lève un état posé par un niveau 1")

	var fort := _une_cible()
	_poser(fort, 40, 3, 1)
	var journal: Array[String] = []
	_egal(_lever(fort, GameConstants.MethodeDispel.NIVEAU_DU_LANCEUR, 20, -1, 0, journal), 0,
		"…et le MÊME lanceur échoue contre un état posé par un niveau 40")
	_egal(fort.etats_actifs.size(), 1, "…l'état est toujours là")
	_verifier(not journal.is_empty(), "…et le journal dit pourquoi (sinon le joueur croit à un oubli)")
	_fin("En 3e, c'est le niveau de qui a posé l'état qui est opposé")


## ⭐⭐⭐ LA CORRECTION DE L'AUTEUR (« j'ai fait une erreur pour la troisième, c'est 11 + le niveau du lanceur »)
## : la difficulté part de `DD_DE_LA_LEVEE_3E`, et un « dispel check » peut donc la surmonter — ici un bonus
## énorme, qui fait passer un lancement de niveau 1 contre un état posé par un niveau 40.
func test_l_edition_3_accepte_le_dispel_check() -> void:
	_debut("En 3e, le « dispel check » s'ajoute au dé")
	var cible := _une_cible()
	_poser(cible, 40, 3, 1)
	_egal(_lever(cible, GameConstants.MethodeDispel.NIVEAU_DU_LANCEUR, 1), 0,
		"Un lanceur de niveau 1 échoue contre un niveau 40")
	_egal(_lever(cible, GameConstants.MethodeDispel.NIVEAU_DU_LANCEUR, 1, -1, 1000), 1,
		"…et le MÊME, avec un « dispel check » énorme, passe")
	_verifier(GameConstants.DD_DE_LA_LEVEE_3E > GameConstants.DD_BASE,
		"⚠️ La difficulté de la 3e est bien celle que l'auteur a corrigée (11, et non 10)")
	_fin("En 3e, le « dispel check » s'ajoute au dé")


## Un état que le MONDE a posé — un piège, une dalle, un autel — n'a aucun lanceur à opposer : sa difficulté
## est donc celle de base, et un lanceur de bon niveau le prend.
func test_l_edition_3_et_un_etat_du_monde() -> void:
	_debut("En 3e, un état que le monde a posé n'a que la difficulté de base")
	var cible := _une_cible()
	_poser(cible)  # aucune marque : le monde
	_egal(_lever(cible, GameConstants.MethodeDispel.NIVEAU_DU_LANCEUR, 20), 1,
		"Un lanceur de niveau 20 lève ce qu'un piège a posé")
	_fin("En 3e, un état que le monde a posé n'a que la difficulté de base")


## ==============================================================================
## 3. L'ÉDITION 5 : LE NIVEAU DU SORT ET L'EMPLACEMENT DÉPENSÉ
## ==============================================================================

## ⭐⭐⭐⭐ LE BONUS EST POUSSÉ À −1000 : SI CETTE LEVÉE JETAIT UN DÉ, ELLE PERDRAIT À COUP SÛR. Elle passe
## quand même — c'est la preuve, et non une probabilité, que l'emplacement atteint rend la levée AUTOMATIQUE.
func test_l_edition_5_est_automatique_jusqu_a_son_emplacement() -> void:
	_debut("En 5e, un sort de niveau couvert tombe sans jet")
	var ajuste := _une_cible()
	_poser(ajuste, 5, 3, 3)
	_egal(_lever(ajuste, GameConstants.MethodeDispel.EMPLACEMENT, 5, 3, -1000), 1,
		"Un sort de niveau 3 tombe devant une levée d'emplacement 3")

	var au_dessous := _une_cible()
	_poser(au_dessous, 5, 5, 1)
	_egal(_lever(au_dessous, GameConstants.MethodeDispel.EMPLACEMENT, 5, 5, -1000), 1,
		"…et un sort PLUS BAS tombe aussi (c'est « ou moins »)")
	_fin("En 5e, un sort de niveau couvert tombe sans jet")


## Au-delà du seuil, il y a bien un JET, et il ajoute le « dispel check » du lanceur : avec un bonus impossible
## il échoue, avec un bonus énorme il passe — même état, même emplacement payé, une seule variable.
func test_l_edition_5_jet_au_dela_du_seuil() -> void:
	_debut("En 5e, au-delà du seuil, un jet décide — et le « dispel check » y compte")
	var cible := _une_cible()
	_poser(cible, 5, 3, 25)
	_egal(_lever(cible, GameConstants.MethodeDispel.EMPLACEMENT, 5, 3), 0,
		"Un sort de niveau 25 ne tombe pas devant une levée d'emplacement 3")
	_egal(cible.etats_actifs.size(), 1, "…il est toujours là")

	var journal: Array[String] = []
	_egal(_lever(cible, GameConstants.MethodeDispel.EMPLACEMENT, 5, 3, 1000, journal), 1,
		"…le MÊME appel avec un « dispel check » énorme passe : le jet existe, et il l'ajoute")
	_fin("En 5e, au-delà du seuil, un jet décide — et le « dispel check » y compte")


## ⭐⭐⭐⭐⭐ L'ESSAI DU SURCLASSEMENT — la crainte de l'auteur, mise à l'épreuve.
##
## MÊME état (son sort est de niveau 25), MÊME bonus impossible, MÊME méthode : les deux appels ne diffèrent
## QUE par l'emplacement que la levée dépense. Payer 3 ne suffit pas, payer 25 suffit — donc dépenser un
## emplacement au-dessus relève le seuil automatique, sans qu'aucune VALEUR D'EFFET n'ait eu à porter ce nombre.
func test_le_surclassement_releve_le_seuil_automatique() -> void:
	_debut("Surclasser la levée relève son seuil automatique, et rien d'autre n'a à le porter")
	var sans_surclassement := _une_cible()
	_poser(sans_surclassement, 5, 3, 25)
	_egal(_lever(sans_surclassement, GameConstants.MethodeDispel.EMPLACEMENT, 5, 3, -1000), 0,
		"Un emplacement 3 ne couvre pas un sort de niveau 25 : il faudrait un jet, et il est perdu")

	var surclasse := _une_cible()
	_poser(surclasse, 5, 3, 25)
	_egal(_lever(surclasse, GameConstants.MethodeDispel.EMPLACEMENT, 5, 25, -1000), 1,
		"…mais payer 25 le couvre AUTOMATIQUEMENT, sans qu'aucun dé soit jeté")
	_fin("Surclasser la levée relève son seuil automatique, et rien d'autre n'a à le porter")


## Un état qui n'est PAS un sort — un piège, une dalle, une morsure empoisonnée, un pouvoir à usage
## journalier — n'a aucun niveau à opposer : c'est ce que dit la sentinelle 0.
func test_l_edition_5_et_un_etat_qui_n_est_pas_un_sort() -> void:
	_debut("En 5e, un état qui n'est pas un sort n'a aucun niveau à opposer")
	var cible := _une_cible()
	_poser(cible, 5, -1, 0)
	_egal(_lever(cible, GameConstants.MethodeDispel.EMPLACEMENT, 5, -1, -1000), 1,
		"Il tombe : il n'y a aucun niveau de sort à comparer")
	_fin("En 5e, un état qui n'est pas un sort n'a aucun niveau à opposer")


## ==============================================================================
## 4. LES DEUX GRANDEURS DEMANDÉES PAR L'AUTEUR
## ==============================================================================

## ⭐⭐⭐⭐⭐ « UN OBJET/DON AVEC BOOST, VALEUR 1, CONFÈRE 1 SLOT DE NIVEAU 1 EN PLUS » — la précision de l'auteur
## (25 déc. 2026), et la réponse est que **ça existe déjà** : `EffectTarget.EMPLACEMENTS_SORTS`, dont le NIVEAU
## se lit dans le `niveau_slot` de la capacité qui porte l'effet (voir FicheEntite.get_slots_max).
##
## ⚠️⚠️ ET C'EST UNE AUTRE CHOSE QUE L'EMPLACEMENT QU'UN LANCEMENT DÉPENSE : ce don donne des emplacements À
## REMPLIR (c'est le repos qui les remplit), il ne change PAS le niveau avec lequel on lance — et c'est
## pourquoi `niveau_d_emplacement_depense`, le seul seuil de la levée du 5e, n'en sait rien. Les confondre
## ferait lancer tous les sorts du porteur un cran plus haut, ce qui n'est pas la même règle (ce serait un
## « bonus au niveau du lanceur », en 3e).
func test_un_don_donne_des_emplacements_et_pas_un_niveau_de_lancement() -> void:
	_debut("Un don qui donne « +2 emplacements de niveau 3 » : des emplacements, pas un niveau de lancement")
	var perso := _un_lanceur_de_classe()
	perso.dons = [_un_don_qui_donne_des_emplacements(3, 2)] as Array[FicheCapacite]

	_egal(perso.get_slots_max(3), 2, "Les deux emplacements sont au niveau 3 — celui de l'EFFET")
	_egal(perso.get_slots_max(1), 0, "…et le niveau 1 n'est pas touché : c'est le niveau de l'effet qui décide")
	_egal(perso.get_slots_libres(3), 0, "⚠️ Un maximum ne DONNE rien : il faut un repos pour le remplir")

	var capacite := FicheCapacite.new()
	capacite.nom = "Sort d'essai"
	capacite.cost = GameConstants.AbilityCost.SLOT
	capacite.niveau_slot = 3
	_egal(perso.niveau_d_emplacement_depense(capacite), 3,
		"…et l'emplacement qu'un lancement DÉPENSE ne bouge pas d'un cran : deux règles, deux mécaniques")

	# ⭐⭐⭐⭐⭐ ET LE CAS QUE L'AUTEUR A POSÉ LUI-MÊME (25 déc. 2026) : « si mon don/objet veut incorporer 2 effets,
	# un qui donne un slot de niveau 1 en bonus et le second effet qui donne un slot de niveau 2, le tout dans la
	# même capacité ? » — c'est exactement ce que le niveau PAR EFFET permet, et la forme ancienne l'interdisait
	# (les deux effets auraient pris le niveau de la capacité, donc le même).
	var deux_niveaux := FicheCapacite.new()
	deux_niveaux.nom = "Don d'essai"
	deux_niveaux.type = GameConstants.TypeCapacite.PASSIF
	deux_niveaux.effets.append(_un_effet_d_emplacement(1, 1))
	deux_niveaux.effets.append(_un_effet_d_emplacement(2, 1))
	perso.dons = [deux_niveaux] as Array[FicheCapacite]

	_egal(perso.get_slots_max(1), 1, "Le premier effet donne son emplacement au niveau 1")
	_egal(perso.get_slots_max(2), 1, "…et le second au niveau 2, DANS LA MÊME CAPACITÉ")
	_egal(perso.get_slots_max(3), 0, "…et aucun des deux ne déborde sur un troisième niveau")
	_fin("Un don qui donne « +2 emplacements de niveau 3 » : des emplacements, pas un niveau de lancement")


## ==============================================================================
## 5. L'ÉTAT QU'UNE LEVÉE NOMME — LE PENDANT d20 DE « statut leve »
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA DEMANDE DE L'AUTEUR (26 déc. 2026) : « dans les capaciteD100, on a statut inflige et statut leve son
## opposé ; dans les effets du d20 on a statut inflige mais on n'a pas son opposé ». C'est `EffetCapacite.statuts_leves`,
## et ces deux essais éprouvent ce qu'il apporte : une levée peut viser UN état, quelles que soient ses catégories — et
## cette visée satisfait l'état qui exigeait d'être nommé.
func test_une_levee_qui_nomme_un_etat_ne_prend_que_lui() -> void:
	_debut("Une levée qui NOMME un état ne prend que lui, même si ses catégories ne le prennent pas")
	var deux := _etats_qui_se_levent(2)
	if deux.size() < 2:
		# ⚠️ Sans deux états levables au catalogue, il n'y a rien à mesurer — et ce N'EST PAS un échec : cet essai
		# éprouve un MÉCANISME, pas la donnée de l'auteur.
		print("  (le catalogue ne porte pas deux états levables : rien à mesurer)")
		_fin("Une levée qui NOMME un état ne prend que lui, même si ses catégories ne le prennent pas")
		return

	var cible := _une_cible()
	cible.appliquer_statut(deux[0].id, 5, "essai")
	cible.appliquer_statut(deux[1].id, 5, "essai")

	# ⚠️ La levée est RESTRICTIVE, et sur une catégorie qui n'existe pas : seule la visée par le NOM peut la faire
	# passer. Si elle passait par accident, cet essai ne prouverait rien — c'est pour cela qu'elle n'annonce rien de vrai.
	var levees := _lever(cible, GameConstants.MethodeDispel.AUCUNE, 0, -1, 0, [],
			PackedStringArray(["cette_categorie_n_existe_pas"]),
			PackedStringArray([deux[0].id]))
	_verifier(levees > 0, "⭐ L'état NOMMÉ est levé, malgré les catégories annoncées")
	_egal(cible.a_le_statut(deux[0].id), false, "…il n'est plus porté")
	_egal(cible.a_le_statut(deux[1].id), true, "…et l'autre, non nommé, est intact")

	# ⚠️ ET SANS LE NOM, LA MÊME LEVÉE NE PREND RIEN : c'est ce qui distingue ce champ d'une catégorie.
	_egal(_lever(cible, GameConstants.MethodeDispel.AUCUNE, 0, -1, 0, [],
			PackedStringArray(["cette_categorie_n_existe_pas"])), 0,
		"…et la même levée SANS le nom ne prend rien du tout")
	_egal(cible.a_le_statut(deux[1].id), true, "…l'autre état est toujours là")
	_fin("Une levée qui NOMME un état ne prend que lui, même si ses catégories ne le prennent pas")


## ⭐⭐⭐⭐⭐ « NOMME-MOI » ET « NE ME LÈVE JAMAIS » SONT DEUX PHRASES DIFFÉRENTES, et ce champ ne les confond pas : un
## état qui exige d'être nommé (`dispellable_seulement_si_nomme`) cède devant une levée qui le nomme LUI — c'est la
## visée la plus précise qui soit — alors qu'un état qui refuse par nature résiste encore.
func test_nommer_l_etat_satisfait_le_cran_du_milieu_mais_pas_le_refus() -> void:
	_debut("Nommer l'état satisfait « seulement si nommé », jamais un « ne me lève pas »")
	# ⚠️ ON TROUVE L'ÉTAT PAR SA PROPRIÉTÉ, jamais par son nom (voir _etats_qui_se_levent).
	var protege: Statut = null
	for id in Statuts.get_ids_des_fichiers():
		var statut: Statut = Statuts.get_statut(str(id))
		if statut == null or not statut.dispellable or statut.reserve_aux_morts:
			continue
		if statut.dispellable_seulement_si_nomme:
			protege = statut
			break
	if protege == null:
		print("  (aucun état « seulement si nommé » au catalogue : rien à mesurer)")
		_fin("Nommer l'état satisfait « seulement si nommé », jamais un « ne me lève pas »")
		return

	var cible := _une_cible()
	cible.appliquer_statut(protege.id, 5, "essai")
	_egal(_lever(cible, GameConstants.MethodeDispel.AUCUNE), 0,
		"Une levée UNIVERSALLE ne le prend pas : il demandait qu'on le nomme")
	_egal(cible.a_le_statut(protege.id), true, "…il est toujours là")

	_verifier(
		_lever(cible, GameConstants.MethodeDispel.AUCUNE, 0, -1, 0, [], PackedStringArray(),
				PackedStringArray([protege.id])) > 0,
		"⭐⭐ …mais une levée qui le NOMME le prend : le cran du milieu est satisfait"
	)
	_egal(cible.a_le_statut(protege.id), false, "…et il s'en va")

	# ⚠️ LE REFUS, LUI, RESTE UN REFUS : un état marqué « ne se lève pas » (`Statut.dispellable = false`, comme les
	# paliers de fatigue) résiste même à une levée qui le NOMME — c'est ce qui fait qu'un sort ne rend pas le repos.
	var refusant: Statut = null
	for id in Statuts.get_ids_des_fichiers():
		var statut: Statut = Statuts.get_statut(str(id))
		if statut == null or statut.dispellable or statut.reserve_aux_morts:
			continue
		refusant = statut
		break
	if refusant == null:
		print("  (aucun état « ne se lève pas » au catalogue : ce dernier point n'est pas mesurable)")
	else:
		var autre := _une_cible()
		autre.appliquer_statut(refusant.id, 5, "essai")
		_egal(_lever(autre, GameConstants.MethodeDispel.AUCUNE, 0, -1, 0, [], PackedStringArray(),
				PackedStringArray([refusant.id])), 0,
			"Un état qui ne se lève pas résiste même à une levée qui le nomme")
		_egal(autre.a_le_statut(refusant.id), true, "…il est toujours porté")
	_fin("Nommer l'état satisfait « seulement si nommé », jamais un « ne me lève pas »")


## ⭐⭐⭐⭐⭐ LE « DISPEL CHECK » (sa demande : « on pourrait avoir "dispel check" qui permettrait d'y attribuer
## des bonus via don/item ») : il s'ajoute au dé des DEUX éditions, et la caractéristique d'incantation
## n'entre QUE dans la 5e — c'est la règle de chacune, pas un oubli (voir FicheEntite.bonus_de_levee).
func test_le_dispel_check_appartient_aux_deux_editions() -> void:
	_debut("Le « dispel check » compte dans les deux éditions, la caractéristique dans la 5e seulement")
	var lanceur := _un_lanceur_de_classe()
	_egal(lanceur.get_stat_totale("jet_de_levee"), 0, "Sans rien, il n'y a aucun « dispel check »")
	# ⚠️⚠️ LES DEUX VALEURS SE MESURENT **AVANT** LE BONUS — c'est son EFFET sur chacune qu'on vérifie, jamais
	# une valeur : le modificateur d'incantation de la classe est celui que le MOTEUR lui trouve, et il peut
	# être nul si elle n'en déclare aucun.
	var avant_3e := lanceur.bonus_de_levee(GameConstants.MethodeDispel.NIVEAU_DU_LANCEUR)
	var avant_5e := lanceur.bonus_de_levee(GameConstants.MethodeDispel.EMPLACEMENT)
	var nom_stat := lanceur.nom_stat_pour_ability(lanceur.get_caracteristique_incantation())
	var modificateur := 0
	if not nom_stat.is_empty():
		modificateur = lanceur.get_modificateur(nom_stat)
	_egal(avant_5e, avant_3e + modificateur,
		"…et c'est la 5e SEULE qui ajoute le modificateur de la caractéristique d'incantation")

	_donner_un_dispel_check(lanceur, 4)
	_egal(lanceur.bonus_de_levee(GameConstants.MethodeDispel.NIVEAU_DU_LANCEUR), avant_3e + 4,
		"En 3e : le « dispel check » SEUL — cette édition oppose deux niveaux de lanceur, jamais deux Incantations")
	_egal(lanceur.bonus_de_levee(GameConstants.MethodeDispel.EMPLACEMENT), avant_5e + 4,
		"En 5e : le « dispel check » PLUS le modificateur d'incantation, et rien d'autre")
	_fin("Le « dispel check » compte dans les deux éditions, la caractéristique dans la 5e seulement")


## ==============================================================================
## 5. LES GARDE-FOUS
## ==============================================================================

## ⭐⭐⭐ LES FILTRES PASSENT AVANT LE JET : un état que sa donnée REFUSE de laisser partir (`dispellable = false`
## — les paliers de fatigue) reste où il est, même devant un lanceur de niveau 20. Une méthode qui jette un dé
## ne doit pas ressusciter ce que le catalogue a mis sous clé.
func test_ce_que_la_donnee_reserve_ne_se_leve_pas_meme_a_un_jet() -> void:
	_debut("Un état que la donnée refuse ne tombe pas, même avec un jet gagné")
	var cible := _une_cible()
	var effet := _un_etat_qui_dure()
	effet.dispellable = false
	cible.poser_un_effet_durable("Contrainte d'essai", effet, -1, 1, false, 1, 1, 1)

	_egal(_lever(cible, GameConstants.MethodeDispel.NIVEAU_DU_LANCEUR, 20), 0,
		"La méthode 3e ne prend pas ce que la donnée réserve")
	_egal(_lever(cible, GameConstants.MethodeDispel.EMPLACEMENT, 20, 20), 0,
		"…et la 5e non plus, même avec un emplacement couvert")
	_egal(cible.etats_actifs.size(), 1, "…l'état est toujours là")
	_fin("Un état que la donnée refuse ne tombe pas, même avec un jet gagné")


## ==============================================================================
## 6. LES OUTILS DES CLASSES (rien du catalogue n'est recopié)
## ==============================================================================

## La CLASSE QUI INCANTE, trouvée par sa PROPRIÉTÉ : la première de l'énumération dont la définition déclare
## une caractéristique d'incantation. Aucun identifiant de classe n'est écrit ici.
func _classe_qui_incante() -> int:
	for valeur in GameConstants.Classes.values():
		var definition := DefinitionsPersonnage.get_classe(int(valeur))
		if definition != null and definition.caracteristique_incantation != GameConstants.Abilities.NONE:
			return int(valeur)
	return -1


## Un lanceur d'essai de cette classe, avec toutes les caractéristiques au même niveau : quel que soit celle
## que la classe déclare, le modificateur attendu est le même — et c'est le MOTEUR qui le dit.
func _un_lanceur_de_classe() -> FicheEntite:
	var perso := _une_cible()
	var classe := _classe_qui_incante()
	perso.classe = classe
	perso.force = 16
	perso.dexterite = 16
	perso.constitution = 16
	perso.intelligence = 16
	perso.sagesse = 16
	perso.chance = 16
	return perso
