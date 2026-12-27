extends Node

## ⭐⭐⭐ LES QUATRE IMMUNITÉS PORTÉES PAR UN EFFET (demande de l'auteur, 21 déc. 2026) : « j'aimerais qu'on
## ajoute de nouvelles possibilités d'effet (après riposte donc dans l'enum) : immunité_type_dégâts (prends en
## compte type_degats juste en dessous), immunite_statuts (prends en compte type_statuts à ajouter en dessous),
## immunité_capacité (prends en compte une ficheCapacité à ajouter en dessous type_capacite), immunité_sort_niveau
## (prends en compte le champ existant formule pour la valeur) — immunise contre les sorts utilisant un slot de ce
## niveau (niveau 0 étant existant si slot = 0) ».
##
## ⭐⭐⭐⭐⭐ ET LES DEUX CHAMPS SINGULIERS DE CETTE DEMANDE ONT ÉTÉ REGROUPÉS PAR LES LISTES (7 janv. 2027) : l'auteur,
## devant l'inspecteur — « si les deux servent le même but et que typeStatut ne sert nulle part on n'en a plus
## besoin » et « si tu peux passer typeCapacite en array plutot qu'en simple valeur comme le reste des immunites ».
## `type_statuts` est donc devenu `statuts_immunises` (une liste d'états, lue quel que soit le type de l'effet) et
## `type_capacite` est devenu `types_capacites` (une liste de capacités). ⚠️ Ces essais n'en éprouvent pas moins :
## ils passent simplement par les champs qui restent.
##
## Ce que ces essais éprouvent, et qui n'est pas évident :
##   • l'immunité passe AVANT tout le reste, et l'ABSORPTION ne la perce pas (une résistance de 100 %, elle, laisse
##     l'absorption parler) ;
##   • une immunité se POSE comme un renfort, donc elle tient la durée de la doctrine des durées ;
##   • une capacité écartée n'est même pas prise pour cible, et le journal DIT l'insensibilité ;
##   • « aucun emplacement dépensé » n'est pas « niveau 0 » ;
##   • et lire le niveau d'une formule ne lance AUCUN dé (voir Tests/test_ordre_des_des.gd).
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : les états et les capacités sont montés ici. Rien n'est sauvé.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ LES ÉTATS MONTÉS PAR CE FICHIER NE RESTENT PAS DANS LE CATALOGUE (24 déc. 2026, mesuré) : il en
	# pose (« Statuts._ajouter », parce que la règle éprouvée passe par le catalogue) et la suite voisine
	# (`test_statuts::test_catalogue`) les visitait ensuite — trois noms sont tombés pour cette seule raison.
	# On purge donc ceux du fichier précédent avant de commencer (voir SocleDuProjet.purger_les_etats_d_essai).
	SocleDuProjet.purger_les_etats_d_essai()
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


func _dit(phrases: Variant, extrait: String) -> bool:
	return String("\n".join(PackedStringArray(phrases))).contains(extrait)


func _fiche(nom: String, pv: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	return fiche


## Une protection DRESSÉE à la main, posée sur son porteur : c'est le chemin d'une immunité qui SE LANCE
## (voir ApplicationEffets pour celui qui tombe d'une capacité, et le test 5).
func _proteger(porteur: FicheEntite, type_effet: int, duree: int) -> EffetCapacite:
	var garde := EffetCapacite.new()
	garde.type = type_effet
	garde.duree_type = duree
	porteur.poser_un_effet_durable("Protection d'essai", garde, 0)
	return garde


## ==============================================================================
## 1. INSONSIBLE À UN TYPE DE DÉGÂTS
## ==============================================================================

## ⚠️⚠️ LE POINT DÉLICAT, ET C'EST CELUI QUI MÉRITE UN ESSAI : l'immunité doit passer AVANT l'absorption. Une
## résistance de plus de 100 % transforme les dégâts en PV rendus ; une immunité, elle, est une promesse.
func test_insensible_a_un_type_de_degats() -> void:
	_debut("Insensible à un type de dégâts — l'absorption ne perce pas l'immunité")

	var cible := _fiche("Le golem", 60)
	var feu: GameConstants.TypeDegats = GameConstants.TypeDegats.FEU
	var froid: GameConstants.TypeDegats = GameConstants.TypeDegats.FROID
	var degats := 20

	var nu := ReglesCombat.mitiger(degats, feu, cible)
	_egal(nu.degats, degats, "Sans protection, le feu frappe")
	_verifier(not nu.immunise, "…et ce n'est pas une immunité")

	# ⭐⭐⭐⭐⭐ LA LISTE, ET ELLE EN PORTE DEUX (7 janv. 2027) : c'est elle — et non plus `type_degats` — qui dit de quoi
	# on ne subit rien. Un ÉLÉMENT et un TYPE D'ATTAQUE dans la même immunité, et un troisième type qui doit passer.
	var tranchant: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT
	var acide: GameConstants.TypeDegats = GameConstants.TypeDegats.ACIDE
	var garde := _proteger(cible, GameConstants.Effect.IMMUNITE_TYPE_DEGATS, GameConstants.EffectDuration.PERMANENT)
	var deux_types: Array[GameConstants.TypeDegats] = [feu, tranchant]
	garde.types_degats_proteges = deux_types
	_verifier(cible.est_immunise_au_type_de_degats(feu), "La fiche se dit insensible au feu")
	_verifier(cible.est_immunise_au_type_de_degats(tranchant), "…et au tranchant, sans un second effet")
	_verifier(not cible.est_immunise_au_type_de_degats(froid), "…et à rien d'autre")
	_verifier(not cible.est_immunise_au_type_de_degats(acide), "…ni à l'acide, qui n'est pas nommé")

	var tranche := ReglesCombat.mitiger(degats, tranchant, cible)
	_egal(tranche.degats, 0, "Une arme qui tranche ne passe pas davantage")
	_verifier(tranche.immunise, "…et le journal peut le dire, comme pour le feu")

	var protege := ReglesCombat.mitiger(degats, feu, cible)
	_egal(protege.degats, 0, "Le feu ne passe plus du tout")
	_verifier(protege.immunise, "…et la fiche le dit : c'est une immunité, pas une résistance")

	# ⚠️⚠️ L'ABSORPTION NE LA PERCE PAS : +50 d'absorption au feu vaudrait 150 % de résistance, donc des PV
	# rendus — c'est exactement ce que l'auteur appelle « l'immunité est absolue ».
	# ⚠️⚠️ ET ELLE NOMME SES TYPES DANS LA LISTE (7 janv. 2027) : `type_degats` n'est PLUS lu par une absorption —
	# c'est `types_degats_proteges` qui porte les types dont elle protège, la même liste que pour une résistance et
	# pour une immunité (la face 6 en nomme deux d'un coup).
	var absorbante := EffetCapacite.new()
	absorbante.type = GameConstants.Effect.BOOST
	absorbante.cible_stat = GameConstants.EffectTarget.ABSORPTION
	var du_feu: Array[GameConstants.TypeDegats] = [feu]
	absorbante.types_degats_proteges = du_feu
	absorbante.formule = "50"
	absorbante.duree_type = GameConstants.EffectDuration.PERMANENT
	cible.poser_un_effet_durable("Peau de flammes", absorbante, 50)
	_verifier(
		cible.get_resistance_totale(feu) > 100,
		"L'absorption monte bien au-dessus de 100 %% (%d)" % cible.get_resistance_totale(feu)
	)
	var les_deux := ReglesCombat.mitiger(degats, feu, cible)
	_egal(les_deux.degats, 0, "L'absorption ne rouvre pas ce que l'immunité a fermé")
	_egal(les_deux.soins, 0, "…et elle ne nourrit personne : une immunité est une promesse")

	_fin("Insensible à un type de dégâts — l'absorption ne perce pas l'immunité")


## ==============================================================================
## 2. INSONSIBLE À UN ÉTAT
## ==============================================================================

## L'immunité aux états rejoint la liste que le moteur interrogeait déjà (celle des fiches, des races et des
## capacités passives) : c'est `appliquer_statut` qui juge, et il n'y a qu'un juge.
func test_insensible_a_un_etat() -> void:
	_debut("Insensible à un état — poser ne pose rien, mais le dit")

	# L'état de l'essai est monté ici : aucun identifiant du catalogue n'est recopié.
	Statuts.get_tous()
	var etat := Statut.new()
	etat.id = "essai_immunite"
	etat.nom = "Malédiction d'essai"
	etat.duree = GameConstants.EffectDuration.ROUNDS
	etat.duree_tours = 3
	Statuts._ajouter(etat)

	var cible := _fiche("Le protégé", 40)
	var garde := _proteger(cible, GameConstants.Effect.IMMUNITE_STATUTS, GameConstants.EffectDuration.PERMANENT)
	garde.statuts_immunises = PackedStringArray([etat.id])
	_verifier(cible.est_immunise_contre(etat.id), "L'immunité rejoint la liste des insensibilités")

	var logs := cible.appliquer_statut(etat.id, 3, "Araignée d'essai")
	_verifier(not cible.a_le_statut(etat.id), "L'état ne se pose pas")
	_verifier(_dit(logs, "insensible"), "…et le journal dit pourquoi : %s" % str(logs))

	# ⚠️ ET UNE AUTRE CIBLE N'EST PAS PROTÉGÉE : l'immunité est celle de son porteur, pas un réglage global.
	var temoin := _fiche("Le témoin", 40)
	temoin.appliquer_statut(etat.id, 3, "Araignée d'essai")
	_verifier(temoin.a_le_statut(etat.id), "Sans la protection, l'état se pose normalement")

	_fin("Insensible à un état — poser ne pose rien, mais le dit")


## ==============================================================================
## 3. INSONSIBLE À UNE CAPACITÉ
## ==============================================================================

## Une capacité écartée ne tombe pas — et la cible ne la reçoit pas du tout, pas même un état. ⚠️ Et la
## comparaison se fait par IDENTITÉ puis par IDENTIFIANT : un pouvoir ou un objet COPIÉ est un autre objet.
func test_insensible_a_une_capacite() -> void:
	_debut("Insensible à une capacité — rien ne tombe, et le journal le dit")

	var cible := _fiche("La protégée", 40)
	var sort := FicheCapacite.new()
	sort.id = "essai_sort"
	sort.nom = "Trait de feu d'essai"
	# ⭐⭐⭐⭐⭐ UNE PROTECTION PEUT EN NOMMER PLUSIEURS (7 janv. 2027) : le second sort est monté ici, et c'est LUI qui
	# prouve que la liste se parcourt EN ENTIER — avec le champ singulier d'hier, il n'aurait jamais été écarté.
	var second := FicheCapacite.new()
	second.id = "essai_second"
	second.nom = "Trait de givre d'essai"
	var garde := _proteger(cible, GameConstants.Effect.IMMUNITE_CAPACITE, GameConstants.EffectDuration.PERMANENT)
	var nommees: Array[FicheCapacite] = [sort, second]
	garde.types_capacites = nommees
	_verifier(cible.ecarte_la_capacite(sort), "La première capacité nommée est écartée (la même ressource)")
	_verifier(cible.ecarte_la_capacite(second), "…et la SECONDE aussi : la liste est parcourue en entier")

	var copie := sort.duplicate() as FicheCapacite
	copie.id = sort.id
	_verifier(cible.ecarte_la_capacite(copie), "…et la copie de l'une des deux aussi, par son identifiant")
	var autre := FicheCapacite.new()
	autre.id = "essai_autre"
	_verifier(not cible.ecarte_la_capacite(autre), "…mais pas une capacité que la liste ne nomme pas")

	var degats := EffetCapacite.new()
	degats.type = GameConstants.Effect.DAMAGE
	degats.cible_stat = GameConstants.EffectTarget.HP
	degats.formule = "10"
	var effets: Array[EffetCapacite] = [degats]
	var cibles: Array[FicheEntite] = [cible]
	var lanceur := _fiche("Le lanceur", 40)
	var rendu := ApplicationEffets.appliquer_et_rendre(
		effets, cibles, GameState.get_regles(), false, 0, "", sort.nom,
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, lanceur, 0, [], sort
	)
	_egal(cible.pv_actuels, 40, "Les points de vie ne bougent pas")
	_verifier(_dit(rendu.phrases, "insensible"), "…et le journal le dit : %s" % str(rendu.phrases))

	_fin("Insensible à une capacité — rien ne tombe, et le journal le dit")


## ==============================================================================
## 4. INSONSIBLE AUX SORTS D'UN NIVEAU D'EMPLACEMENT
## ==============================================================================

## Le niveau vient de la FORMULE, et « ne coûte aucun emplacement » n'est pas « niveau 0 » : un pouvoir du
## classeur, une arme ou un piège passent toujours. ⚠️ Et la lecture ne lance AUCUN dé.
func test_insensible_aux_sorts_d_un_niveau() -> void:
	_debut("Insensible aux sorts d'un niveau — et aucun dé n'est tiré pour le savoir")

	var niveau := 3
	var cible := _fiche("L'anti-magie", 40)
	var garde := _proteger(cible, GameConstants.Effect.IMMUNITE_SORT_NIVEAU, GameConstants.EffectDuration.PERMANENT)
	garde.formule = str(niveau)
	var sort := FicheCapacite.new()
	sort.id = "essai_sort"
	_verifier(cible.ecarte_la_capacite(sort, niveau), "Un sort dépensé à ce niveau est écarté")
	_verifier(not cible.ecarte_la_capacite(sort, niveau + 1), "…et pas un sort d'un autre niveau")
	_verifier(not cible.ecarte_la_capacite(sort, -1), "…et pas ce qui ne coûte aucun emplacement")

	# ⭐ LE NIVEAU 0 EXISTE : c'est le tour de magie, et « rien dépensé » (-1) ne se confond pas avec lui.
	var anti_tour := _fiche("L'anti-tour", 40)
	var tour := _proteger(anti_tour, GameConstants.Effect.IMMUNITE_SORT_NIVEAU, GameConstants.EffectDuration.PERMANENT)
	tour.formule = "0"
	_verifier(anti_tour.ecarte_la_capacite(sort, 0), "Le niveau 0 se protège aussi")
	_verifier(not anti_tour.ecarte_la_capacite(sort, -1), "…et « aucun emplacement » n'est pas le niveau 0")

	# ⚠️ UNE FORMULE QUI N'EST PAS UN NOMBRE NE DIT RIEN — et surtout, elle ne lance pas de dé : cette lecture a
	# lieu à chaque coup encaissé, un tirage ici déplacerait toute la suite d'un combat.
	_egal(FicheEntite._niveau_vise("1d6"), -1, "Une formule à dés ne dit aucun niveau, et ne lance rien")
	_egal(FicheEntite._niveau_vise(" 3 "), 3, "Un nombre, même entouré d'espaces, se lit")

	_fin("Insensible aux sorts d'un niveau — et aucun dé n'est tiré pour le savoir")


## ==============================================================================
## 5. UNE IMMUNITÉ SE POSE, ET TIENT SA DURÉE
## ==============================================================================

## Une immunité est un effet comme un autre : elle passe par la doctrine des durées, donc une protection posée
## par une capacité en combat tient ses tours et s'éteint toute seule.
func test_une_immunite_posee_tient_sa_duree() -> void:
	_debut("Une immunité posée tient sa durée, comme un renfort")

	var cible := _fiche("Le protégé", 40)
	var tours := 2
	var garde := EffetCapacite.new()
	garde.type = GameConstants.Effect.IMMUNITE_TYPE_DEGATS
	var du_froid: Array[GameConstants.TypeDegats] = [GameConstants.TypeDegats.FROID]
	garde.types_degats_proteges = du_froid
	garde.duree_type = GameConstants.EffectDuration.ROUNDS
	garde.duree_tours = tours
	var protec: Array[EffetCapacite] = [garde]
	var cibles: Array[FicheEntite] = [cible]
	var lanceur := _fiche("Le lanceur", 40)
	ApplicationEffets.appliquer_et_rendre(
		protec, cibles, GameState.get_regles(), false, 0, "", "Peau de givre",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, lanceur
	)
	_verifier(
		cible.est_immunise_au_type_de_degats(GameConstants.TypeDegats.FROID),
		"La protection tombe sur la cible"
	)
	for i in tours:
		cible.traiter_debut_tour()
	_verifier(
		not cible.est_immunise_au_type_de_degats(GameConstants.TypeDegats.FROID),
		"…et elle s'éteint au bout de sa durée"
	)

	_fin("Une immunité posée tient sa durée, comme un renfort")


## ==============================================================================
## 6. UNE PROTECTION QUI NOMME PLUSIEURS TYPES
## ==============================================================================

## ⭐⭐⭐⭐⭐ Demande de l'auteur (7 janv. 2027) : après l'immunité passée en liste, « pour ton idée sur les
## résistances ok ça paraît bien aussi ». ⚠️ C'EST LE MÊME CHAMP QUI SERT AUX TROIS PROTECTIONS
## (`types_degats_proteges`) : le TYPE de l'effet et sa `cible_stat` disent ce que la liste vaut — ici une
## RÉSISTANCE et une ABSORPTION qui protègent chacune de DEUX types, et un troisième qui doit passer intact.
func test_une_protection_qui_nomme_plusieurs_types() -> void:
	_debut("Une résistance et une absorption qui nomment deux types protègent des deux")

	var cible := _fiche("Le protégé", 60)
	var feu: GameConstants.TypeDegats = GameConstants.TypeDegats.FEU
	var froid: GameConstants.TypeDegats = GameConstants.TypeDegats.FROID
	var acide: GameConstants.TypeDegats = GameConstants.TypeDegats.ACIDE
	var degats := 20
	var les_deux: Array[GameConstants.TypeDegats] = [feu, froid]

	# ① LA RÉSISTANCE : la moitié des dégâts sur les DEUX types nommés, rien du tout sur le troisième.
	var abri := EffetCapacite.new()
	abri.type = GameConstants.Effect.BOOST
	abri.cible_stat = GameConstants.EffectTarget.RESISTANCE
	abri.formule = "50"
	abri.types_degats_proteges = les_deux
	abri.duree_type = GameConstants.EffectDuration.PERMANENT
	# ⚠️ LA VALEUR SE PASSE À LA POSE (c'est elle que lit la branche RESISTANCE), comme pour l'absorption en face 1 :
	# la formule de l'effet n'est qu'une trace écrite, la fiche porte le nombre.
	cible.poser_un_effet_durable("Manteau d'essai", abri, 50)
	_egal(cible.get_resistance_totale(feu), 50, "Le feu est résisté par UN SEUL effet (50 %)")
	_egal(cible.get_resistance_totale(froid), 50, "…et le froid l'est aussi, par le même")
	_egal(cible.get_resistance_totale(acide), 0, "…et l'acide, non nommé, n'est pas protégé")
	_egal(ReglesCombat.mitiger(degats, feu, cible).degats, 10, "…ce que la mitigation confirme (20 → 10)")

	# ② L'ABSORPTION : au-delà de 100 sur les deux, et RIEN sur le troisième.
	var absorbe := EffetCapacite.new()
	absorbe.type = GameConstants.Effect.BOOST
	absorbe.cible_stat = GameConstants.EffectTarget.ABSORPTION
	absorbe.formule = "50"
	absorbe.types_degats_proteges = les_deux
	absorbe.duree_type = GameConstants.EffectDuration.PERMANENT
	cible.poser_un_effet_durable("Peau double", absorbe, 50)
	_verifier(
		cible.get_resistance_totale(froid) > 100,
		"Le froid passe au-delà de 100 %% (%d)" % cible.get_resistance_totale(froid)
	)
	_egal(cible.get_resistance_totale(acide), 0, "…et l'acide reste sans absorption, à côté d'elle")
	_egal(ReglesCombat.mitiger(degats, froid, cible).soins, degats, "…et une cible qui s'en nourrit le dit")

	# ③ LA MÊME LISTE VAUT POUR UNE IMMUNITÉ : le type de l'effet décide de ce qu'elle vaut, rien d'autre.
	var garde := EffetCapacite.new()
	garde.type = GameConstants.Effect.IMMUNITE_TYPE_DEGATS
	garde.types_degats_proteges = les_deux
	garde.duree_type = GameConstants.EffectDuration.PERMANENT
	cible.poser_un_effet_durable("Insensible aux deux", garde, 0)
	_verifier(cible.est_immunise_au_type_de_degats(feu), "Le feu ne passe plus du tout")
	_verifier(cible.est_immunise_au_type_de_degats(froid), "…le froid non plus")
	_verifier(not cible.est_immunise_au_type_de_degats(acide), "…et l'acide, toujours pas nommé, frappe")
	_egal(ReglesCombat.mitiger(degats, feu, cible).degats, 0, "Une immunité est absolue, même sur 100 %")
	_egal(ReglesCombat.mitiger(degats, acide, cible).degats, degats, "…et le type non nommé encaisse tout")

	_fin("Une résistance et une absorption qui nomment deux types protègent des deux")


## ==============================================================================
## 7. INSONSIBLE À UN TYPE D'ATTAQUE (LES MOTS D'UN EFFET)
## ==============================================================================

## ⭐⭐⭐⭐⭐ La SECONDE MOITIÉ de la phrase de l'auteur — « des immunités à un type de dégâts **ou d'attaque** » —,
## qu'il a validée quand on lui a proposé d'être insensible non plus à un ÉLÉMENT mais à la NATURE de ce qui arrive :
## « Alors je ne pensais pas aux types d'attaque mais c'est une bonne idée tu peux l'ajouter ».
##
## ⚠️⚠️ CE QUI LA SÉPARE DES AUTRES IMMUNITÉS : elle arrête l'effet ENTIER — ni dégâts, ni état, ni renfort ne
## passent —, et elle se demande EFFET PAR EFFET. Les mots qu'elle compare sont ceux de `ReglesCombat.types_de_l_effet`.
func test_insensible_a_un_type_d_attaque() -> void:
	_debut("Insensible à un type d'attaque — l'effet entier est refusé, effet par effet")

	var cible := _fiche("La protégée", 40)
	var garde := _proteger(cible, GameConstants.Effect.IMMUNITE_TYPES, GameConstants.EffectDuration.PERMANENT)
	garde.types_immunises = PackedStringArray(["psychique"])
	var mots: Array[String] = ["psychique"]

	var psy := EffetCapacite.new()
	psy.type = GameConstants.Effect.DAMAGE
	psy.cible_stat = GameConstants.EffectTarget.HP
	psy.formule = "10"
	psy.types = mots
	_egal(
		cible.mot_immunise_parmi(ReglesCombat.types_de_l_effet(psy)), "psychique",
		"⭐⭐⭐ Le mot de l'effet réveille l'immunité, et c'est LUI que le juge rend"
	)
	# ⚠️ ET UN MOT QUE PERSONNE NE NOMME NE PROTÈGE DE RIEN : l'immunité est celle de son porteur, mot pour mot.
	var muet := EffetCapacite.new()
	muet.type = GameConstants.Effect.DAMAGE
	_egal(cible.mot_immunise_parmi(ReglesCombat.types_de_l_effet(muet)), "", "…et aucun autre mot ne la réveille")

	var cibles: Array[FicheEntite] = [cible]
	var effets: Array[EffetCapacite] = [psy]
	var lanceur := _fiche("Le lanceur", 40)
	var rendu := ApplicationEffets.appliquer_et_rendre(
		effets, cibles, GameState.get_regles(), false, 0, "", "Assaut psychique",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, lanceur
	)
	_egal(cible.pv_actuels, 40, "Les points de vie ne bougent pas")
	_verifier(_dit(rendu.phrases, "insensible"), "…et le journal le dit : %s" % str(rendu.phrases))

	# ② LE MÊME EFFET, SUR UNE CIBLE SANS L'IMMUNITÉ, PASSE : c'est le MOT qui protège, pas l'effet.
	var temoin := _fiche("Le témoin", 40)
	var rendu_temoin := ApplicationEffets.appliquer_et_rendre(
		effets, [temoin] as Array[FicheEntite], GameState.get_regles(), false, 0, "", "Assaut psychique",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, lanceur
	)
	_egal(temoin.pv_actuels, 30, "Sans l'immunité, le même effet frappe (10 dégâts)")
	_verifier(not _dit(rendu_temoin.phrases, "insensible"), "…et le journal ne dit pas qu'elle y est insensible")

	# ③ ET LE REFUS VAUT POUR L'EFFET ENTIER, MÊME CELUI QUI NE FAIT AUCUN DÉGÂT : l'état qu'il pose ne se pose pas.
	var murmure := EffetCapacite.new()
	murmure.type = GameConstants.Effect.STATUT
	murmure.statuts_infliges = PackedStringArray(["sleep"])
	murmure.types = mots
	var rendu_murmure := ApplicationEffets.appliquer_et_rendre(
		[murmure] as Array[EffetCapacite], cibles, GameState.get_regles(), false, 0, "", "Murmure",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, lanceur
	)
	_verifier(not cible.a_le_statut("sleep"), "Un effet psychique qui endort est refusé lui aussi")
	_verifier(_dit(rendu_murmure.phrases, "insensible"), "…et le journal le dit encore")

	_fin("Insensible à un type d'attaque — l'effet entier est refusé, effet par effet")
