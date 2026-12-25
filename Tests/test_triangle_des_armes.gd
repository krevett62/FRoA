extends Node

## ⭐⭐⭐ LE TRIANGLE DES ARMES (22 déc. 2026, demande de l'auteur : « on va avoir besoin de rajouter les fameuses
## catégories sur les items et capacités pour le "triangle" des armes. Il nous faudra une variable srpg_categorie et deux
## array srpg_effective_vs et srpg_weak_vs (des string dans lesquels je pourrais taper ce que je veux) »).
##
## ⚠️⚠️ CE QUE CE TEST VERROUILLE N'EST PAS UN TRIANGLE : c'est la LECTURE. La donnée dit QUI est favori, jamais de
## combien — la valeur de l'avantage (« +1 dégât », « ×1,5 », « +15 % de toucher ») appartient à la règle, qui n'est pas
## encore écrite, et c'est l'auteur qui l'équilibrera. Un essai qui affirmerait « la hache bat la lance donc +2 dégâts »
## tomberait le jour où il change d'avis.
##
## ⚠️⚠️ ET IL FABRIQUE TOUT CE QU'IL ÉPROUVE : un objet et un pouvoir montés ici, avec des catégories qui n'existent
## nulle part au catalogue (« zzz-lance-essai »…). Le vocabulaire est LIBRE — c'est la règle de l'auteur —, donc copier
## une vraie catégorie du catalogue ne prouverait rien de plus et casserait le jour où il la renomme.
##
## ⚠️ LES CATÉGORIES DE L'ESSAI SONT PRÉFIXÉES PAR « zzz » ET COLLÉES À LEUR GENRE (« zzz-lance-essai ») : deux
## catégories distinctes ne doivent JAMAIS se contenir l'une l'autre, et un test qui écrirait « hache » et
## « hache de jet » finirait par se tromper de cible en relisant ses propres attendus.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [titre, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])


## UNE ARME D'ESSAI : sa catégorie, ce contre quoi elle est favorisée, ce contre quoi elle est défavorisée.
## ⚠️ Tout est construit ici, rien n'est emprunté au catalogue.
##
## ⚠️⚠️ LA FORME A CHANGÉ LE 22 DÉC. 2026, ET C'EST L'AUTEUR QUI L'A DEMANDÉE : les deux tableaux de mots
## (`srpg_effective_vs` / `srpg_weak_vs`) disaient QUI est favori, et leur VALEUR restait à écrire dans le code. Ils sont
## remplacés par des ENTRÉES (`EffetConditionnel`), qui portent la condition ET les effets. L'essai garde ses deux mots
## d'entrée (efficace / faible) et les traduit, parce que c'est ce que l'essai éprouve : la LECTURE, pas la valeur.
func _un_objet(categorie: String, efficaces: Array[String], faibles: Array[String]) -> FicheItem:
	var arme := FicheItem.new()
	arme.nom = "Arme d'essai"
	arme.srpg_categorie = categorie
	arme.effets_conditionnels = _les_entrees(efficaces, faibles)
	return arme


## LES DEUX ENTRÉES DE L'ANCIENNE PAIRE (fort / faible), montées ici. ⚠️ Elles ne portent AUCUN effet : ce fichier
## n'éprouve pas la valeur de l'avantage (voir la note en tête), et une entrée peut très bien ne rien faire.
func _les_entrees(efficaces: Array[String], faibles: Array[String]) -> Array[EffetConditionnel]:
	var entrees: Array[EffetConditionnel] = []
	if not efficaces.is_empty():
		entrees.append(_une_entree(EffetConditionnel.Avantage.FORT, efficaces))
	if not faibles.is_empty():
		entrees.append(_une_entree(EffetConditionnel.Avantage.FAIBLE, faibles))
	return entrees


func _une_entree(avantage: EffetConditionnel.Avantage, mots: Array[String]) -> EffetConditionnel:
	var entree := EffetConditionnel.new()
	entree.avantage = avantage
	entree.categories = mots
	return entree


## UN POUVOIR D'ESSAI, monté comme l'arme ci-dessus : le triangle doit se lire pareil des deux côtés.
func _un_pouvoir(categorie: String, efficaces: Array[String], faibles: Array[String]) -> FicheCapacite:
	var pouvoir := FicheCapacite.new()
	pouvoir.nom = "Pouvoir d'essai"
	pouvoir.srpg_categorie = categorie
	pouvoir.effets_conditionnels = _les_entrees(efficaces, faibles)
	return pouvoir


## UNE SÉRIE D'ESSAI MINUSCULE : un seul clip de repos d'une image — juste de quoi distinguer une planche d'une autre
## (les essais d'ici ne regardent pas ce qu'elle contient, seulement LAQUELLE répond).
func _une_serie(teinte: float) -> SpriteFrames:
	var serie := SpriteFrames.new()
	serie.remove_animation(&"default")
	var image := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(Color(teinte, 0.5, 0.9, 1.0))
	serie.add_animation(&"idle")
	serie.add_frame(&"idle", ImageTexture.create_from_image(image))
	return serie


## ==============================================================================
## 1. LES DÉFAUTS : RIEN N'ENTRE DANS LE TRIANGLE TANT QUE L'AUTEUR N'A RIEN ÉCRIT
## ==============================================================================

## ⭐⭐⭐ (22 déc. 2026) LE CATALOGUE D'AUJOURD'HUI N'A AUCUNE CATÉGORIE, ET C'EST LE CAS LE PLUS IMPORTANT À TENIR : un
## objet neuf — et donc TOUT ce qui existe déjà — ne doit être ni efficace ni faible contre quoi que ce soit. Sans cette
## garantie, ajouter trois champs aurait changé le comportement de mille fiches d'un coup.
func test_un_objet_sans_categorie_n_entre_pas_dans_le_triangle() -> void:
	_debut("Un objet neuf, et donc tout le catalogue d'aujourd'hui, reste en dehors du triangle")
	var arme := FicheItem.new()
	_egal(arme.srpg_categorie, "", "Une arme neuve n'a pas de catégorie")
	_egal(arme.effets_conditionnels.size(), 0, "…ni d'effet conditionnel : elle n'entre donc dans RIEN")
	_verifier(
		not arme.est_efficace_contre("zzz-lance-essai"),
		"⭐ Et elle n'est donc efficace contre RIEN — c'est ce qui protège tout le catalogue existant"
	)
	_verifier(
		not arme.est_faible_contre("zzz-lance-essai"),
		"⭐ …et faible contre rien non plus"
	)
	var pouvoir := FicheCapacite.new()
	_egal(pouvoir.srpg_categorie, "", "Un pouvoir neuf n'a pas de catégorie, comme une arme")
	_verifier(
		not pouvoir.est_efficace_contre("zzz-lance-essai"),
		"⭐ …et il est donc, lui aussi, en dehors du triangle"
	)
	_fin("L'objet neuf hors du triangle")


## ==============================================================================
## 2. LA LECTURE DU TRIANGLE, DES DEUX CÔTÉS (OBJET ET POUVOIR)
## ==============================================================================

## ⭐⭐⭐ (22 déc. 2026) LA QUESTION SE POSE À LA FICHE, dans les deux sens : « suis-je efficace contre cette
## catégorie ? » et « suis-je faible contre elle ? ». Les deux listes sont INDÉPENDANTES — une arme peut être efficace
## contre l'une sans être faible contre l'autre, et n'avoir aucune des deux réponses ailleurs.
func test_la_fiche_repond_du_bon_cote() -> void:
	_debut("Chaque liste du triangle répond pour elle-même, sur un objet comme sur un pouvoir")
	var arme := _un_objet("zzz-hache-essai", ["zzz-lance-essai"], ["zzz-epee-essai"])
	_verifier(
		arme.est_efficace_contre("zzz-lance-essai"),
		"⭐⭐ Une arme efficace contre une catégorie le dit"
	)
	_verifier(
		not arme.est_faible_contre("zzz-lance-essai"),
		"⚠️ …et l'efficacité ne se confond PAS avec la faiblesse : chaque liste répond pour elle-même"
	)
	_verifier(
		arme.est_faible_contre("zzz-epee-essai"),
		"⭐⭐ …et elle est faible contre ce que sa seconde liste nomme"
	)
	_verifier(
		not arme.est_efficace_contre("zzz-epee-essai"),
		"…sans que sa faiblesse la rende efficace pour autant"
	)
	_verifier(
		not arme.est_efficace_contre("zzz-arc-essai"),
		"⭐ Une catégorie que PERSONNE ne nomme ne reçoit aucune des deux réponses"
	)
	var pouvoir := _un_pouvoir("zzz-feu-essai", ["zzz-glace-essai"], ["zzz-eau-essai"])
	_verifier(
		pouvoir.est_efficace_contre("zzz-glace-essai") and pouvoir.est_faible_contre("zzz-eau-essai"),
		"⭐⭐ Le pouvoir se lit exactement comme l'arme : c'est le MÊME triangle"
	)
	_fin("Les deux listes du triangle")


## ⭐⭐⭐⭐⭐ CE QUI EST TOLÉRÉ, ET CE QUI NE L'EST PAS (22 déc. 2026). L'auteur tape ses catégories à la main, dans une
## case d'inspecteur : la casse et les espaces autour ne peuvent pas décider du triangle. Mais la comparaison ne doit
## RIEN deviner — sinon deux catégories distinctes se mettraient à répondre l'une pour l'autre, et le défaut serait
## introuvable (une valeur qui « marche » pour une mauvaise raison).
func test_la_forme_est_tolerante_mais_pas_le_sens() -> void:
	_debut("Le triangle tolère la casse et les espaces, mais ne devine jamais le sens")
	var arme := _un_objet("zzz-hache-essai", [" ZZZ-Lance-Essai "], [])
	_verifier(
		arme.est_efficace_contre("zzz-lance-essai"),
		"⭐⭐ La casse et les espaces autour ne changent rien : « Hache » vaut « hache »"
	)
	_verifier(
		arme.est_efficace_contre("  zzz-lance-essai  "),
		"⭐⭐ …et la catégorie qu'on INTERROGE est nettoyée de la même façon"
	)
	_verifier(
		not arme.est_efficace_contre("zzz-lance-de-jet-essai"),
		"⭐⭐⭐ MAIS ON NE DEVINE RIEN : une catégorie qui CONTIENT l'autre reste distincte"
	)
	_verifier(
		not arme.est_efficace_contre(""),
		"⚠️ Et une catégorie VIDE ne tombe pas sur les lignes vides d'une liste — elle ne répond rien du tout"
	)
	var avec_une_ligne_vide := _un_objet("zzz-hache-essai", ["", "  "], [])
	_verifier(
		not avec_une_ligne_vide.est_efficace_contre(""),
		"⚠️ …même quand la liste de l'auteur contient des lignes vides"
	)
	# ⚠️ LES ACCENTS, EUX, COMPTENT — et l'essai le dit pour que ce soit un choix VISIBLE, pas une surprise : le
	# vocabulaire est libre, donc « épée » et « epee » sont deux catégories différentes, et c'est à l'auteur de les
	# écrire partout de la même façon (le jour où il préfère l'inverse, c'est cette vérification qu'il fait changer).
	var accentuee := _un_objet("zzz-hache-essai", ["zzz-épée-essai"], [])
	_verifier(
		accentuee.est_efficace_contre("ZZZ-ÉPÉE-ESSAI"),
		"⚠️ La casse est tolérée jusque sur les lettres accentuées"
	)
	_verifier(
		not accentuee.est_efficace_contre("zzz-epee-essai"),
		"⚠️⚠️ Mais « épée » n'est PAS « epee » : la comparaison ne devine rien, elle compare"
	)
	_fin("La forme tolérée, le sens respecté")


## ==============================================================================
## 3. LA CHAÎNE DE BOUT EN BOUT : DE LA MAIN DROITE DU COMBATTANT À SA CATÉGORIE
## ==============================================================================

## ⭐⭐⭐⭐⭐ (22 déc. 2026) C'EST LA PHRASE DE L'AUTEUR QUI EST ÉPROUVÉE ICI : « on pourra lire ces valeurs pour calculer
## les avantages/désavantages selon ce que chaque combattant porte en main droite ». L'arme tenue se lit par
## `get_arme_equipee()`, et la catégorie est donc atteignable depuis n'importe quelle fiche de combattant — c'est ce qui
## permettra à la règle de ne regarder QUE les deux mains droites, sans rien connaître des écrans.
##
## ⚠️ L'ESSAI POSE L'ARME DANS LE SLOT COMME LE FAIT L'ÉQUIPEMENT DU JEU (`SlotType.MAIN_D`, la même clé que
## `get_arme_equipee` lit), et n'emprunte aucune donnée du catalogue.
func test_la_categorie_se_lit_depuis_l_arme_en_main_droite() -> void:
	_debut("La catégorie du triangle se lit depuis l'arme tenue en main droite")
	var combattant := FicheEntite.new()
	combattant.nom = "Combattant d'essai"
	var arme := _un_objet("zzz-hache-essai", ["zzz-lance-essai"], ["zzz-epee-essai"])
	combattant.equipement[GameConstants.SlotType.MAIN_D] = arme
	var tenue := combattant.get_arme_equipee()
	_verifier(tenue != null, "⭐ L'arme posée en main droite est bien celle qu'on relit")
	if tenue != null:
		_egal(tenue.srpg_categorie, "zzz-hache-essai", "⭐⭐ …et sa catégorie suit l'arme")
		_verifier(
			tenue.est_efficace_contre("zzz-lance-essai") and tenue.est_faible_contre("zzz-epee-essai"),
			"⭐⭐⭐⭐ Le triangle se lit donc depuis la MAIN DROITE du combattant, sans rien savoir des écrans"
		)
	# ⚠️ SANS ARME EN MAIN DROITE, IL N'Y A RIEN À LIRE — et c'est un cas NORMAL (une créature qui frappe à mains
	# nues, un personnage qui a rangé son arme) : la règle devra le traiter, donc l'essai le fixe.
	var desarme := FicheEntite.new()
	_verifier(
		desarme.get_arme_equipee() == null,
		"⭐ Une main droite vide ne rend aucune arme — la règle du triangle aura à le prévoir"
	)
	_fin("Le triangle lu depuis la main droite")


## ==============================================================================
## 4. LA CATÉGORIE CHOISIT AUSSI LA PLANCHE (LA SECONDE MOITIÉ DE LA DEMANDE)
## ==============================================================================

## ⭐⭐⭐⭐⭐ (22 déc. 2026) L'AUTRE USAGE DE LA CATÉGORIE, mot pour mot celui de l'auteur : « on pourra également se
## référer à cette valeur pour utiliser le bon sprite (le warrior par exemple peut utiliser une hache ou une hache de jet
## qui a une autre animation) », puis « il faut lire l'objet équipé en main_D pour le personnage. Et sur l'animation de
## la carte il faudra ajouter une entrée qui peut "modifier" le sprite (l'animation en fait) utilisé quand on utilise le
## menu équipement et qu'on change d'arme ».
##
## ⚠️⚠️ CE QUI EST VERROUILLÉ ICI, C'EST LA CHAÎNE ENTIÈRE : la fiche porte une table par catégorie (une pour le combat,
## une pour la carte), la clé se lit sur l'ARME EN MAIN DROITE, et sans entrée pour cette arme on retombe sur la série
## ordinaire de l'écran. C'est ce dernier point qui protège tout le catalogue d'aujourd'hui — et c'est aussi ce qui fait
## qu'un changement d'arme au menu Équiper peut redessiner un pion (voir `CombatTactique._rafraichir_l_image_de`, qui
## rappelle la même porte).
##
## ⚠️ ET LES DEUX ÉCRANS NE SE REMPLACENT JAMAIS (règle du 17 déc. 2026, déjà verrouillée ailleurs) : une entrée écrite
## du seul côté COMBAT ne sert pas le plateau, et l'inverse non plus. Un soldat vu de dessus n'est pas un soldat vu de
## profil.
func test_la_categorie_choisit_la_planche_de_l_arme() -> void:
	_debut("La planche jouée suit la catégorie de l'arme tenue, sur le plateau comme en combat")
	var ordinaire := _une_serie(0.4)
	var pour_hache := _une_serie(0.9)
	var combattant := FicheEntite.new()
	combattant.nom = "Combattant d'essai"
	combattant.animations = ordinaire
	combattant.animations_par_categorie = {"hache": pour_hache}
	combattant.animations_tactiques = ordinaire
	# ⚠️ LA CLÉ EST ÉCRITE « Hache » ICI, ET L'ARME DIT « hache » : c'est exprès — deux écritures du même mot ne doivent
	# pas se manquer, comme dans le triangle (voir `FicheEntite._serie_de_la_categorie`).
	combattant.animations_tactiques_par_categorie = {"Hache": pour_hache}

	# 1. SANS ARME EN MAIN DROITE, LA SÉRIE ORDINAIRE — le cas de tout le catalogue d'aujourd'hui, et donc celui qu'il ne
	# faut pas casser.
	_verifier(
		combattant.serie_pour_l_arme(true) == ordinaire,
		"⭐ Sans arme en main droite, la série ordinaire de l'écran répond"
	)

	# 2. AVEC L'ARME DE LA CATÉGORIE, C'EST LA SIENNE — et c'est la MÊME lecture des deux côtés.
	combattant.equipement[GameConstants.SlotType.MAIN_D] = _un_objet("hache", [], [])
	_verifier(
		combattant.serie_pour_l_arme(true) == pour_hache,
		"⭐⭐ La planche de la CATÉGORIE de l'arme tenue est jouée sur le plateau"
	)
	_verifier(
		combattant.serie_pour_l_arme(false) == pour_hache,
		"⭐⭐ …et la même catégorie donne la sienne en combat : les deux tables se lisent pareil"
	)

	# 3. UNE CATÉGORIE QUE LA FICHE NE DÉCLARE PAS RETOMBE SUR L'ORDINAIRE — jamais sur celle d'une autre arme.
	combattant.equipement[GameConstants.SlotType.MAIN_D] = _un_objet("lance", [], [])
	_verifier(
		combattant.serie_pour_l_arme(true) == ordinaire and combattant.serie_pour_l_arme(false) == ordinaire,
		"⭐⭐ Une catégorie sans entrée laisse la série ordinaire, des deux côtés"
	)

	# 4. LES DEUX ÉCRANS RESTENT SÉPARÉS : une entrée du seul côté combat ne sert pas le plateau.
	var combat_seul := FicheEntite.new()
	combat_seul.animations = ordinaire
	combat_seul.animations_par_categorie = {"hache": pour_hache}
	combat_seul.equipement[GameConstants.SlotType.MAIN_D] = _un_objet("hache", [], [])
	_verifier(
		combat_seul.serie_pour_l_arme(false) == pour_hache,
		"⭐⭐ Une entrée du côté COMBAT est bien jouée en combat"
	)
	_verifier(
		combat_seul.serie_pour_l_arme(true) == null,
		"⚠️⚠️ …et NE SERT PAS le plateau : les deux écrans ne se remplacent jamais"
	)
	_fin("La catégorie choisit la planche")


## ==============================================================================
## 5. LE VOCABULAIRE PROPOSÉ PAR L'ÉDITEUR (MENU DÉROULANT)
## ==============================================================================

## ⭐⭐⭐⭐⭐ (22 déc. 2026) IL EST UN SEUL, ET C'EST L'ÉDITEUR QUI LE PROPOSE. Question de l'auteur : « tu penses que je
## ferais mieux de faire un enum pour les propriétés des armes SRPG (le triangle). Quitte à l'élargir plutôt que des
## strings ? ».
##
## ⚠️⚠️ LA RÉPONSE EST DANS LES DEUX FICHES, ET ELLE TIENT EN DEUX MOTS : des CHAÎNES, mais avec un MENU DÉROULANT. Un
## vrai énuméré (des entiers) se heurterait à la règle des énumérés de ce projet — un `.tres` garde la VALEUR de
## l'énuméré, donc insérer une catégorie au MILIEU re-pointerait en silence tout ce qui est déjà réglé —, tandis qu'une
## chaîne s'élargit dans n'importe quel ordre. ⭐ Et le menu déroulant, lui, supprime le SEUL piège de ce vocabulaire
## libre : une faute de frappe (« hache de jet » au lieu de « hache », « epee » sans accent) ne casse rien, elle fait que
## l'avantage ne se déclenche JAMAIS, en silence.
##
## ⚠️⚠️ CE TEST EST LE GARDE-FOU DU MENU CALCULÉ, ET C'EST TOUT SON INTÉRÊT : les trois champs qui parlent ce vocabulaire
## le DEMANDENT à `GameConstants.CATEGORIES_SRPG` (25 déc. 2026, voir `MenusDeLInspecteur`), donc rien ne peut plus
## diverger — mais un `_validate_property` cassé ou un `@tool` oublié laisserait un champ SANS menu, en silence, et c'est
## ce que cet essai dit. ⚠️ Il ne recopie AUCUNE donnée : il lit `GameConstants` (le catalogue du CODE) et la fiche.
func test_le_vocabulaire_propose_est_le_meme_partout() -> void:
	_debut("Le vocabulaire proposé dans l'éditeur est celui de la constante, sur les deux fiches")
	_verifier(
		GameConstants.CATEGORIES_SRPG.size() >= 3,
		"⭐ Le vocabulaire du triangle est là (%d mots)" % GameConstants.CATEGORIES_SRPG.size()
	)
	# ⚠️⚠️ TROIS CHAMPS, UNE SEULE LISTE : la CONSTANTE (`GameConstants.CATEGORIES_SRPG`) est la source, et les trois
	# champs qui la proposent sont la CATÉGORIE PROPRE de chaque fiche (`srpg_categorie` — c'est elle qui choisit
	# l'animation et qui dit au triangle ce que l'autre tient) et la CONDITION des entrées
	# (`EffetConditionnel.categories`, la seule qui parle d'un adversaire). Depuis le 22 déc. 2026, les deux tableaux
	# `srpg_effective_vs` / `srpg_weak_vs` n'existent plus : la valeur de l'avantage vit dans les effets portés par les
	# entrées, et c'est l'auteur qui l'équilibre.
	for fiche in [FicheItem.new(), FicheCapacite.new(), EffetConditionnel.new()]:
		var nom := "L'entrée conditionnelle"
		var champ := "categories"
		if fiche is FicheItem:
			nom = "L'objet"
			champ = "srpg_categorie"
		elif fiche is FicheCapacite:
			nom = "Le pouvoir"
			champ = "srpg_categorie"
		_egal(
			_vocabulaire_propose(fiche, champ), GameConstants.CATEGORIES_SRPG,
			"⭐⭐ %s propose exactement le vocabulaire du triangle sur « %s »" % [nom, champ]
		)
	_fin("Le vocabulaire proposé par l'éditeur")


## LE VOCABULAIRE QUE L'ÉDITEUR PROPOSE SUR CE CHAMP, lu sur la fiche elle-même (son menu, d'où qu'il vienne : une
## annotation, ou le calcul de la fiche).
##
## ⚠️⚠️ ON PASSE PAR `hint_string`, C'EST-À-DIRE PAR CE QUE L'AUTEUR VOIT RÉELLEMENT dans son menu déroulant : c'est la
## proposition de l'éditeur qu'on éprouve, pas une constante recopiée à côté (qui pourrait être juste pendant que le
## menu, lui, a divergé).
## ⚠️ Sur un TABLEAU, la même liste est précédée du type de ses éléments (« 4/2:épée,lance,hache ») : on enlève ce
## préfixe, sinon on comparerait un type à un vocabulaire.
func _vocabulaire_propose(fiche: Object, champ: String) -> Array[String]:
	var liste: Array[String] = []
	for propriete in fiche.get_property_list():
		if str(propriete["name"]) != champ:
			continue
		var mots := str(propriete["hint_string"])
		var deux_points := mots.find(":")
		if deux_points >= 0:
			mots = mots.substr(deux_points + 1)
		for mot in mots.split(",", false):
			liste.append(mot)
		return liste
	return liste

