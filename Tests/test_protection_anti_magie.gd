extends Node

## ⭐⭐⭐⭐⭐ LA PROTECTION ANTI-MAGIE (26 déc. 2026) — les mots de l'auteur :
## « un style de protection particulier contre la magie qui fonctionnerait selon 3 paramètres : le type de
## protection : protect/reflect/absorp (protect = annule le sort sur le personnage, reflect = renvoie l'effet sur le
## lanceur, absorb = protect + nourrit les slots du personnage du niveau de sort absorbé (sans dépasser son maximum
## évidemment). La protection reste individuelle, les autres personnages eux sont atteints normalement. la "valeur"
## totale que cette protection est capable de "supporter" […] à chaque fois que la protection protège d'un sort, sa
## valeur diminue du niveau du sort. Tant que sa valeur est > 0 la protction fonctionne, à 0 ou quand sa durée est
## expirée, elle se dissipe. ce qu'elle affecte (niveau max des sort affecté par la protection, les autres
## traversent sans problème). »
##
## CE QU'ON ÉPROUVE — LE MÉCANISME, JAMAIS UNE VALEUR DU CATALOGUE :
##   • elle ARRÊTE le sort, et elle s'USE : un sort de niveau N lui coûte N, et à zéro elle se dissipe ;
##   • un sort d'un niveau AU-DESSUS de son maximum PASSE — et ne lui coûte rien ;
##   • elle ne protège que ce qui COÛTE UN EMPLACEMENT (un pouvoir sans emplacement traverse) ;
##   • « absorb » REND un emplacement DU NIVEAU ABSORBÉ, sans jamais dépasser le maximum ;
##   • « reflect » RENVOIE le sort à son lanceur — et deux protections ne se le renvoient pas sans fin ;
##   • elle est INDIVIDUELLE : le voisin encaisse tout ce que son porteur a arrêté.
##
## ⚠️ RIEN N'EST SAUVEGARDÉ : aucun essai de ce fichier n'écrit sur le disque.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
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


## Un SORT monté ici : il coûte l'emplacement que l'appelant annonce (`niveau_slot`), et c'est ce niveau que le
## moteur lit partout (voir FicheEntite.niveau_d_emplacement_depense). ⚠️ Aucune donnée du catalogue n'est lue.
func _sort(niveau: int, degats: String) -> FicheCapacite:
	var sort := FicheCapacite.new()
	sort.id = "essai_protection"
	sort.nom = "Trait d'essai"
	sort.niveau_slot = niveau
	# ⚠️ LE COÛT DÉCLARÉ EST CE QUI TRANCHE (voir FicheEntite.niveau_d_emplacement_depense) : sans un coût
	# d'EMPLACEMENT, un lancement ne dépense rien (-1) et la protection n'a rien à arrêter. Un sort d'essai est
	# donc un sort à emplacement, comme ceux du jeu.
	sort.cost = GameConstants.AbilityCost.SLOT
	sort.effets = [
		_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, degats),
	] as Array[EffetCapacite]
	return sort


func _un_effet(type: GameConstants.Effect, cible: GameConstants.EffectTarget, formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type
	effet.cible_stat = cible
	effet.formule = formule
	return effet


## Une protection POSÉE à la main sur son porteur — le chemin d'une protection qui SE LANCE (`poser_un_effet_durable`
## est celui du combat, comme pour les immunités). ⚠️ Sa `formule` est sa VALEUR TOTALE : c'est elle que la pose
## écrit dans l'entrée de l'état, et c'est là que la protection se dépense.
func _proteger(porteur: FicheEntite, quoi: GameConstants.ProtectionMagique, valeur: int,
		niveau_max: int) -> EffetCapacite:
	var garde := _un_effet(GameConstants.Effect.PROTECTION_MAGIQUE, GameConstants.EffectTarget.HP, str(valeur))
	garde.protection_magique = quoi
	garde.niveau_max_du_sort = niveau_max
	garde.duree_type = GameConstants.EffectDuration.ROUNDS
	garde.duree_tours = 5
	porteur.poser_un_effet_durable("Protection d'essai", garde, valeur)
	return garde


## Ce qui reste à la protection — lu sur l'ENTRÉE DE L'ÉTAT, là où la valeur vit (elle est individuelle, et c'est
## la sauvegarde qui l'emporte). -1 quand il n'y a plus d'entrée du tout : c'est la protection dissipée.
func _reste(porteur: FicheEntite) -> int:
	for etat in porteur.etats_actifs:
		var effet: EffetCapacite = etat.get("effet")
		if effet != null and effet.type == GameConstants.Effect.PROTECTION_MAGIQUE:
			return int(etat.get("valeur", 0))
	return -1


## Le passage par la porte ordinaire, exactement comme un sort de combat.
func _lancer(sort: FicheCapacite, cible: FicheEntite, lanceur: FicheEntite) -> ResultatEffets:
	var cibles: Array[FicheEntite] = [cible]
	return ApplicationEffets.appliquer_et_rendre(
		sort.effets, cibles, GameState.get_regles(), false, 0, "", sort.nom,
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, lanceur, 0, [], sort
	)


## ==============================================================================
## 1. ELLE ARRÊTE LE SORT, ET ELLE S'USE DU NIVEAU DU SORT
## ==============================================================================

func test_une_protection_arrete_le_sort_et_s_use_du_niveau_du_sort() -> void:
	_debut("Une protection arrête le sort, et sa valeur descend du niveau du sort")

	var niveau := 2
	var valeur := 5
	var cible := _fiche("La protégée", 40)
	var lanceur := _fiche("Le mage", 40)
	_proteger(cible, GameConstants.ProtectionMagique.PROTEGE, valeur, niveau + 1)
	var sort := _sort(niveau, "7")

	var rendu := _lancer(sort, cible, lanceur)

	_egal(cible.pv_actuels, 40, "Le sort ne touche pas la protégée")
	_verifier(_dit(rendu.phrases, "protégé"), "…et le journal dit qu'elle l'est : %s" % str(rendu.phrases))
	_egal(_reste(cible), valeur - niveau, "La protection a consommé le niveau du sort")

	# ⭐⭐⭐ ET ELLE SE DISSIPE QUAND ELLE N'A PLUS RIEN : c'est la seconde moitié de la règle de l'auteur.
	# ⚠️ TANT QU'IL LUI EN RESTE, ELLE PROTÈGE ENCORE — même si le sort coûte plus que ce qu'il lui reste : c'est
	# le « tant que sa valeur est > 0 » de la demande, et c'est ce qui la fait tenir jusqu'au sort de trop.
	var reste_du_premier := _reste(cible)
	_lancer(sort, cible, lanceur)
	_egal(cible.pv_actuels, 40, "Elle arrête encore un second sort")
	_egal(_reste(cible), reste_du_premier - niveau, "…et son reste a fondu d'autant")
	_lancer(sort, cible, lanceur)
	_egal(cible.pv_actuels, 40, "…et un troisième, avec le peu qu'il lui restait")
	_egal(_reste(cible), -1, "…puis elle se dissipe : il ne lui en restait plus assez")
	_lancer(sort, cible, lanceur)
	_egal(cible.pv_actuels, 33, "Le sort suivant passe : la protection n'est plus là")

	_fin("Une protection arrête le sort, et sa valeur descend du niveau du sort")


## ==============================================================================
## 2. UN SORT TROP FORT TRAVERSE, ET NE COÛTE RIEN
## ==============================================================================

func test_un_sort_au_dessus_de_son_maximum_traverse_sans_rien_lui_couter() -> void:
	_debut("Un sort au-dessus du maximum traverse, et ne coûte rien à la protection")

	var surplus := 1
	var cible := _fiche("La protégée", 40)
	var lanceur := _fiche("Le mage", 40)
	_proteger(cible, GameConstants.ProtectionMagique.PROTEGE, 20, 3)
	var avant := _reste(cible)

	_lancer(_sort(3 + surplus, "6"), cible, lanceur)

	_egal(cible.pv_actuels, 34, "Le sort trop fort touche normalement")
	_egal(_reste(cible), avant, "…et il n'entame pas la protection d'un seul point")

	# ⭐ ET ELLE SERT ENCORE, POUR CE QU'ELLE SAIT ARRÊTER : rien n'a été gâché.
	_lancer(_sort(3, "6"), cible, lanceur)
	_egal(cible.pv_actuels, 34, "Un sort de son niveau est bien arrêté, ensuite")

	_fin("Un sort au-dessus du maximum traverse, et ne coûte rien à la protection")


## ==============================================================================
## 3. ELLE NE PROTÈGE QUE CE QUI COÛTE UN EMPLACEMENT
## ==============================================================================

## Un pouvoir du classeur, une arme, un piège : rien n'est dépensé. C'est la règle de l'immunité aux sorts d'un
## niveau, et la protection la suit — sans quoi elle arrêterait aussi les coups de dague.
func test_ce_qui_ne_coute_aucun_emplacement_traverse() -> void:
	_debut("Ce qui ne coûte aucun emplacement traverse la protection")

	var cible := _fiche("La protégée", 40)
	var lanceur := _fiche("Le mage", 40)
	_proteger(cible, GameConstants.ProtectionMagique.PROTEGE, 20, 5)
	# ⚠️ UN POUVOIR DU CLASSEUR : son coût n'est PAS un emplacement, donc le lancement n'en dépense aucun (-1).
	# C'est cela, « ce qui ne coûte aucun emplacement » — et ce n'est pas la même chose qu'un TOUR DE MAGIE, qui
	# vaut 0 et qu'une protection arrête (voir l'essai du niveau maximum, où 0 est un niveau qui existe).
	var pouvoir := _sort(0, "9")
	pouvoir.id = "essai_pouvoir"
	pouvoir.cost = GameConstants.AbilityCost.MP

	_lancer(pouvoir, cible, lanceur)

	_egal(cible.pv_actuels, 31, "Un effet qui ne dépense aucun emplacement passe")
	_egal(_reste(cible), 20, "…et la protection n'y a rien consommé")

	_fin("Ce qui ne coûte aucun emplacement traverse la protection")


## ==============================================================================
## 4. ABSORBER REND UN EMPLACEMENT DU NIVEAU ABSORBÉ
## ==============================================================================

func test_absorber_rend_un_emplacement_sans_depasser_le_maximum() -> void:
	_debut("Absorber rend un emplacement du niveau absorbé, sans dépasser le maximum")

	var niveau := 2
	var maximum := 3
	var cible := _fiche("L'absorbeuse", 40)
	var lanceur := _fiche("Le mage", 40)
	cible.spell_slots_max = [0, maximum, 0, 0, 0, 0, 0, 0, 0, 0]
	cible.spell_slots_actuels = [0, 1, 0, 0, 0, 0, 0, 0, 0, 0]
	_proteger(cible, GameConstants.ProtectionMagique.ABSORBE, 20, niveau)

	_lancer(_sort(niveau, "6"), cible, lanceur)

	_egal(cible.pv_actuels, 40, "Le sort est absorbé")
	_egal(cible.spell_slots_actuels[niveau - 1], 2, "…et un emplacement du niveau absorbé est revenu")

	# ⚠️ ET JAMAIS AU-DELÀ DU MAXIMUM : une réserve pleine ne se remplit pas plus.
	_lancer(_sort(niveau, "6"), cible, lanceur)
	_egal(cible.spell_slots_actuels[niveau - 1], 3, "Elle remplit jusqu'au maximum…")
	_lancer(_sort(niveau, "6"), cible, lanceur)
	_egal(cible.spell_slots_actuels[niveau - 1], maximum, "…et jamais au-delà de ce qu'elle peut avoir")

	_fin("Absorber rend un emplacement du niveau absorbé, sans dépasser le maximum")


## ==============================================================================
## 5. RENVOYER LE SORT À SON LANCEUR — ET UNE SEULE FOIS
## ==============================================================================

func test_renvoyer_le_sort_a_son_lanceur() -> void:
	_debut("Un sort renvoyé frappe son lanceur, et non sa cible")

	var cible := _fiche("La renvoyeuse", 40)
	var lanceur := _fiche("Le mage", 40)
	_proteger(cible, GameConstants.ProtectionMagique.RENVOIE, 20, 3)

	var rendu := _lancer(_sort(2, "8"), cible, lanceur)

	_egal(cible.pv_actuels, 40, "La cible ne reçoit rien")
	_egal(lanceur.pv_actuels, 32, "…et son lanceur encaisse son propre sort")
	_verifier(_dit(rendu.phrases, "renvoie"), "Le journal raconte le renvoi : %s" % str(rendu.phrases))

	_fin("Un sort renvoyé frappe son lanceur, et non sa cible")


## ⚠️⚠️ LE GARDE-FOU, ET IL COMPTE : deux protections qui se renvoient un sort se le renverraient sans fin. Le
## renvoi n'a lieu qu'UNE fois, puis la seconde protection se contente d'arrêter le sort.
func test_deux_protections_ne_se_renvoient_pas_le_sort_sans_fin() -> void:
	_debut("Deux protections ne se renvoient pas le sort sans fin")

	var cible := _fiche("La renvoyeuse", 40)
	var lanceur := _fiche("Le mage renvoyeur", 40)
	_proteger(cible, GameConstants.ProtectionMagique.RENVOIE, 20, 3)
	_proteger(lanceur, GameConstants.ProtectionMagique.RENVOIE, 20, 3)

	_lancer(_sort(2, "8"), cible, lanceur)

	_egal(cible.pv_actuels, 40, "La cible est toujours protégée")
	_egal(lanceur.pv_actuels, 40, "…et le lanceur aussi : le sort s'arrête au premier renvoi")

	_fin("Deux protections ne se renvoient pas le sort sans fin")


## ==============================================================================
## 6. ELLE EST INDIVIDUELLE
## ==============================================================================

## ⚠️⚠️ LA DEMANDE LE DIT MOT POUR MOT : « la protection reste individuelle, les autres personnages eux sont atteints
## normalement ». C'est ce qui la distingue d'un réglage de groupe — et c'est vrai de toute protection du moteur.
func test_la_protection_est_individuelle() -> void:
	_debut("La protection de l'une n'abrite pas sa voisine")

	var cible := _fiche("La protégée", 40)
	var voisine := _fiche("La voisine", 40)
	var lanceur := _fiche("Le mage", 40)
	_proteger(cible, GameConstants.ProtectionMagique.PROTEGE, 20, 3)
	var sort := _sort(2, "8")

	var cibles: Array[FicheEntite] = [cible, voisine]
	var rendu := ApplicationEffets.appliquer_et_rendre(
		sort.effets, cibles, GameState.get_regles(), false, 0, "", sort.nom,
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, lanceur, 0, [], sort
	)

	_egal(cible.pv_actuels, 40, "La protégée ne reçoit rien")
	_egal(voisine.pv_actuels, 32, "…et la voisine encaisse le sort entier")
	_verifier(_dit(rendu.phrases, "protégé"), "Le journal ne le dit que pour l'une : %s" % str(rendu.phrases))

	_fin("La protection de l'une n'abrite pas sa voisine")
