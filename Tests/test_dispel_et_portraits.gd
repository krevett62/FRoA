extends Node

## ⭐⭐ LA LEVÉE D'ÉTATS PAR CATÉGORIES, ET LES PORTRAITS (demande de l'auteur, 7 déc. 2026).
##
## 1. LA LEVÉE. L'auteur : « l'effet dispel est universel et retire tout il me semble, mais un sort en
##    faisant usage peut parfois être restreint à certaines catégories d'effet ou de statuts (certains
##    statuts ne peuvent être retirés qu'avec des moyens bien spécifiques) ». Il y a désormais UNE règle
##    (`FicheEntite.dissiper_les_etats`), appelée par le combat ET par la fiche, et une seule question :
##    ce que la levée ANNONCE (`EffetCapacite.categories_dispel`).
##      • liste VIDE ⇒ UNIVERSELLE : tout tombe, sauf ce que le catalogue RÉSERVE (`reserve_aux_morts`) ;
##      • sinon ⇒ seules les entrées dont une catégorie est annoncée : celle de l'ÉTAT
##        (`Statut.categorie`) ou celle de son GENRE (un effet CURSE est `CATEGORIE_CURSE`, et c'est ce
##        qui laisse le dispel des fiches existantes lever exactement ce qu'il levait).
##
## 2. LE PORTRAIT. Un personnage créé au centre d'entraînement n'en a aucun. Il se choisit parmi les
##    images de DEUX dossiers (celui du jeu et celui des données de l'utilisateur), et c'est le CHEMIN
##    qui est rangé sur la fiche — jamais la texture (voir FicheEntite.chemin_du_portrait).

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	print("--- %s ---" % nom_test)


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


## Une victime EN VIE : un état ne se pose que sur un vivant.
func _vivante() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Témoin"
	fiche.pv_max = 10
	fiche.pv_actuels = 10
	return fiche


func _effet(genre: GameConstants.Effect, cible: GameConstants.EffectTarget, formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = genre
	effet.cible_stat = cible
	effet.formule = formule
	return effet


## TROIS ÉTATS SUR LA MÊME FICHE, et chacun doit pouvoir partir (ou non) pour une raison DIFFÉRENTE :
##   • « la malédiction » : un effet CURSE — sa catégorie est celle de son GENRE, elle n'est écrite nulle part ;
##   • « la maladie » : un état du CATALOGUE dont on emprunte la catégorie (on la rend en partant) ;
##   • « l'état réservé » : un effet CURSE dont l'état est RÉSERVÉ par le catalogue — même une levée
##     universelle ne doit pas y toucher (« un mort ne se dissipe pas »).
## Rend [la fiche, l'état emprunté] — l'appelant rend l'état à la fin (un `.tres` du catalogue est PARTAGÉ).
func _trois_etats() -> Array:
	var fiche := _vivante()
	fiche.ajouter_etat("Malédiction", _effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.ATTAQUE, "2"), 0, 5, "")

	# ⚠️ LA MALADIE PORTE DES DÉGÂTS PAR TOUR, PAS UN CURSE : sans quoi elle appartiendrait AUSSI à la
	# catégorie « curse » (celle de son genre), et le test ne prouverait plus rien sur les catégories.
	var emprunte := _un_etat_du_catalogue()
	if emprunte != null:
		emprunte.categorie = "maladie"
		fiche.ajouter_etat("Maladie", _effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "1"), 1, 5, emprunte.id)

	var reserve := _un_etat_du_catalogue(emprunte)
	if reserve != null:
		reserve.reserve_aux_morts = true
		fiche.ajouter_etat("État réservé", _effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.FOR, "1"), 0, 5, reserve.id)
	return [fiche, emprunte, reserve]


## Un état du catalogue, trouvé par sa PROPRIÉTÉ et jamais par son identifiant — en sautant celui qu'on
## a déjà pris, pour que les deux ne soient pas le même.
func _un_etat_du_catalogue(deja_pris: Statut = null) -> Statut:
	for etat in Statuts.get_tous():
		if etat != null and etat != deja_pris and not etat.reserve_aux_morts:
			return etat
	return null


## ==============================================================================
## 1. LA LEVÉE
## ==============================================================================

func test_la_levee_suit_ce_qu_elle_annonce() -> void:
	_debut("Une levée ne prend que ce qu'elle annonce, et rien ne touche un état réservé")
	var jeu: Array = _trois_etats()
	var fiche: FicheEntite = jeu[0]
	_egal(fiche.etats_actifs.size(), 3, "Les trois états sont posés (la victime était vivante)")

	# --- LE DÉFAUT EST UNIVERSELLE : un effet DISPEL neuf ne nomme RIEN, et prend donc tout. ---
	var neuf := EffetCapacite.new()
	neuf.type = GameConstants.Effect.DISPEL
	_egal(neuf.categories_dispel.size(), 0, "Un effet DISPEL neuf ne nomme aucune catégorie (donc universel)")

	# --- LA LEVÉE DES SEULES MALÉDICTIONS : c'est ce qu'écrit un « Remove Curse ». ---
	var levees := fiche.dissiper_les_etats(PackedStringArray([GameConstants.CATEGORIE_CURSE]))
	_egal(levees, 1, "Une levée « curse » ne prend QUE la malédiction")
	_egal(fiche.etats_actifs.size(), 2, "…et laisse la maladie et l'état réservé en place")

	# --- SCOPÉE SUR LA MALADIE : c'est ce que l'auteur décrit (tel sort ne lève que sa catégorie). ---
	levees = fiche.dissiper_les_etats(PackedStringArray(["maladie"]))
	_egal(levees, 1, "Une levée « maladie » prend la maladie")
	_egal(fiche.etats_actifs.size(), 1, "…et rien d'autre")

	# --- UNIVERSELLE : tout, SAUF l'état réservé. ---
	levees = fiche.dissiper_les_etats()
	_egal(levees, 0, "Même universelle, elle ne touche pas un état que le catalogue réserve")
	_egal(fiche.etats_actifs.size(), 1, "…l'état réservé est toujours là")

	_rendre_les_etats(jeu)
	_fin("Une levée ne prend que ce qu'elle annonce, et rien ne touche un état réservé")


func test_une_levee_universelle_prend_tout_le_reste() -> void:
	_debut("Une levée sans catégorie annoncée emporte tout ce qui n'est pas réservé")
	var jeu: Array = _trois_etats()
	var fiche: FicheEntite = jeu[0]
	var levees := fiche.dissiper_les_etats(PackedStringArray())
	_egal(levees, 2, "La levée universelle prend la malédiction ET la maladie")
	_egal(fiche.etats_actifs.size(), 1, "…et laisse le seul état réservé")
	_rendre_les_etats(jeu)
	_fin("Une levée sans catégorie annoncée emporte tout ce qui n'est pas réservé")


## On rend au CATALOGUE ce qu'on lui a emprunté : un `.tres` d'état est partagé par tout le jeu.
func _rendre_les_etats(jeu: Array) -> void:
	for etat in [jeu[1], jeu[2]]:
		if etat != null:
			etat.categorie = ""
			etat.reserve_aux_morts = false


## ==============================================================================
## CE QUI NE SE DISSIPE PAS
## ==============================================================================

## ⭐⭐ Demande de l'auteur (8 déc. 2026) : « il faudrait un bool dispellable car la fatigue crée un effet
## CURSE qui pourrait être dissipé avec un sort ».
##
## Deux marques, UNE règle : si l'EFFET posé (`EffetCapacite.dispellable`) ou l'ÉTAT du catalogue
## (`Statut.dispellable`) dit non, l'entrée échappe à TOUTE levée — même universelle. C'est la marque
## des contraintes qui ne se soignent pas à la magie.
func test_ce_qui_ne_se_dissipe_pas() -> void:
	_debut("Un état non dissipable échappe à toute levée — les paliers de fatigue d'abord")

	# --- LES PALIERS DE FATIGUE, dans la DONNÉE elle-même ---
	var palier := _un_palier_avec_malus()
	_verifier(palier != null, "Le catalogue de fatigue a un palier qui porte un malus")
	if palier == null:
		_fin("Un état non dissipable échappe à toute levée — les paliers de fatigue d'abord")
		return
	var marques := 0
	for malus in palier.effets:
		if malus != null and not malus.dispellable:
			marques += 1
	_egal(marques, palier.effets.size(), "Tous les malus de palier portent dispellable = false")

	# --- ET UNE LEVÉE UNIVERSELLE LES LAISSE EN PLACE ---
	var fiche := _vivante()
	for malus in palier.effets:
		if malus != null:
			fiche.ajouter_etat(Fatigue.SOURCE, malus, 0, 5, "")
	_verifier(not fiche.etats_actifs.is_empty(), "Le malus de palier s'est posé sur la fiche")
	var levees := fiche.dissiper_les_etats()
	_egal(levees, 0, "Une levée universelle ne prend RIEN d'un palier de fatigue")
	_egal(fiche.etats_actifs.size(), palier.effets.size(), "…toutes ses entrées sont encore là")
	_egal(fiche.dissiper_les_etats(PackedStringArray([GameConstants.CATEGORIE_CURSE])), 0,
		"…et une levée « curse » non plus, malgré le genre de l'effet")

	# --- UN ÉTAT DU CATALOGUE MARQUÉ SE CONDUIT PAREIL (on emprunte, on rend) ---
	var emprunte := _un_etat_du_catalogue()
	if emprunte != null:
		var etait := emprunte.dispellable
		emprunte.dispellable = false
		var fiche2 := _vivante()
		fiche2.ajouter_etat("Scellé", _effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.FOR, "2"), 0, 5, emprunte.id)
		_egal(fiche2.dissiper_les_etats(), 0, "Un ÉTAT marqué non dissipable résiste aussi")
		_egal(fiche2.dissiper_les_etats(PackedStringArray([GameConstants.CATEGORIE_CURSE])), 0,
			"…même à une levée qui annonce son genre")
		emprunte.dispellable = etait

	_fin("Un état non dissipable échappe à toute levée — les paliers de fatigue d'abord")


## ⭐⭐ LA COEXISTENCE — la question exacte de l'auteur : « comment cela fonctionnerait si j'ai un effet
## curse dispellable=true + de la fatigue ? »
##
## Réponse, MESURÉE : ce sont DEUX ENTRÉES distinctes. La levée prend la malédiction dissipable et LAISSE
## la fatigue ; et comme les deux visent la même valeur, elles CONCOURENT pour la place unique (voir
## get_stat_totale) — le total est celui de la PLUS FORTE. Une malédiction plus faible que la fatigue ne
## change donc rien au total, et sa levée non plus : la fatigue continue de peser, exactement comme il
## faut. ⚠️ Si la malédiction était la plus forte, la lever ferait REMONTER le total jusqu'à la fatigue.
func test_la_fatigue_et_une_malediction_dissipable() -> void:
	_debut("La fatigue et une malédiction dissipable coexistent, et le total dit laquelle pèse")
	var palier := _un_palier_avec_malus()
	if palier == null or palier.effets.is_empty():
		_fin("La fatigue et une malédiction dissipable coexistent, et le total dit laquelle pèse")
		return
	var fiche := _vivante()
	var fatigue_seule := 0
	for malus in palier.effets:
		if malus != null:
			fiche.ajouter_etat(Fatigue.SOURCE, malus, 0, 5, "")
	fatigue_seule = fiche.get_stat_totale("attaque")

	# Une malédiction DISSIPABLE sur la MÊME valeur, et volontairement plus faible que la fatigue.
	var faible := _effet(GameConstants.Effect.CURSE, palier.effets[0].cible_stat, "1")
	faible.duree_tours = 5
	var effets: Array[EffetCapacite] = [faible]
	var cibles: Array[FicheEntite] = [fiche]
	ApplicationEffets.appliquer(effets, cibles, null, false, 0, "", "Maudissement léger")
	_egal(fiche.etats_actifs.size(), palier.effets.size() + 1, "La malédiction s'ajoute à la fatigue")
	# ⭐⭐ MESURÉ, ET C'EST LA RÉPONSE À SA QUESTION : le malus d'un palier est PERMANENT
	# (`Fatigue._malus`), et un modificateur PERMANENT **S'AJOUTE** au lieu de concourir — c'est la
	# règle de `GameConstants.Cumul.SELON_LA_SOURCE` : « un DON s'ajoute (il est permanent), un ÉTAT
	# concourt pour la place unique (il est temporaire) ». La malédiction passagère compte donc EN PLUS
	# de la fatigue, et non à sa place.
	_egal(fiche.get_stat_totale("attaque"), fatigue_seule - 1,
		"…et les deux comptent : la fatigue, permanente, s'ajoute au lieu de concourir")

	# --- LA LEVÉE PREND LA MALÉDICTION ET LAISSE LA FATIGUE ---
	var levees := fiche.dissiper_les_etats()
	_egal(levees, 1, "La levée universelle ne prend que la malédiction (une seule entrée)")
	_egal(fiche.etats_actifs.size(), palier.effets.size(), "…la fatigue est intacte")
	_egal(fiche.get_stat_totale("attaque"), fatigue_seule, "…et le total remonte à celui de la fatigue seule")

	_fin("La fatigue et une malédiction dissipable coexistent, et le total dit laquelle pèse")


## Un PALIER DE FATIGUE qui porte des malus, trouvé dans le CATALOGUE (jamais écrit à la main : les
## seuils et les effets sont des données que l'auteur règle — voir Fatigue.get_paliers).
func _un_palier_avec_malus() -> PalierFatigue:
	for palier in Fatigue.get_paliers():
		if palier != null and not palier.effets.is_empty():
			return palier
	return null


## ==============================================================================
## 3. UN AUTEL BÉNIT, UNE STATUE MAUDIT
## ==============================================================================

## ⭐⭐ Demande de l'auteur (8 déc. 2026) : « on peut très bien être maudit par un autel ou béni par une
## statue non ? » — si, et c'était même écrit en tête d'`ApplicationEffets` (« un autel qui bénit, une
## statue qui maudit ») sans que le code le fasse : BOOST, CURSE et DISPEL étaient écartés du chemin des
## pièges et des placeables. Ils s'y posent maintenant comme des ÉTATS, exactement comme en combat.
##
## ⭐ Et c'est là qu'on voit l'intérêt des CATÉGORIES : une levée qui annonce « boost » retire la
## bénédiction en LAISSANT la malédiction — la levée des renforts et celle des malédictions sont deux
## gestes distincts (le classeur les réunit, `SpecificFunctions.bas:443`).
func test_un_autel_benit_et_une_statue_maudit() -> void:
	_debut("Un placeable pose ses renforts et ses malédictions, et sa levée sait choisir")
	var cible := _vivante()
	var avant := cible.get_stat_totale("attaque")

	# --- UNE STATUE QUI BÉNIT : +2 en Attaque, cinq tours ---
	var benediction := _effet(GameConstants.Effect.BOOST, GameConstants.EffectTarget.ATTAQUE, "2")
	benediction.duree_tours = 5
	var effets: Array[EffetCapacite] = [benediction]
	var cibles: Array[FicheEntite] = [cible]
	var phrases := ApplicationEffets.appliquer(effets, cibles, null, false, 0, "", "Statue bénie")
	_egal(cible.etats_actifs.size(), 1, "La bénédiction s'est posée en état")
	_egal(cible.get_stat_totale("attaque"), avant + 2, "…et elle compte dans le total")
	_verifier(not phrases.is_empty(), "…et le journal le dit")

	# --- UN AUTEL QUI MAUDIT : −3 en CLASSE D'ARMURE. ⚠️ Une AUTRE statistique, et exprès : deux états
	# qui touchent la MÊME valeur CONCOURENT pour la place unique (voir FicheEntite.get_stat_totale) —
	# une bénédiction ne s'additionne pas à une malédiction. Ici on veut voir les deux agir. ---
	var ac_avant := cible.get_stat_totale("classe_armure")
	var malediction := _effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.AC, "3")
	malediction.duree_tours = 5
	effets = [malediction] as Array[EffetCapacite]
	ApplicationEffets.appliquer(effets, cibles, null, false, 0, "", "Autel maudit")
	_egal(cible.etats_actifs.size(), 2, "La malédiction s'est ajoutée à la bénédiction")
	_egal(cible.get_stat_totale("attaque"), avant + 2, "…la bénédiction tient toujours")
	_egal(cible.get_stat_totale("classe_armure"), ac_avant - 3, "…et la malédiction retire bien 3")

	# --- UNE LEVÉE QUI N'ANNOUNCE QUE LES RENFORTS : la bénédiction tombe, la malédiction reste. ---
	var purge := _effet(GameConstants.Effect.DISPEL, GameConstants.EffectTarget.HP, "0")
	purge.categories_dispel = PackedStringArray([GameConstants.CATEGORIE_BOOST])
	effets = [purge] as Array[EffetCapacite]
	ApplicationEffets.appliquer(effets, cibles, null, false, 0, "", "Bassin purificateur")
	_egal(cible.etats_actifs.size(), 1, "La levée « boost » n'a pris que la bénédiction")
	_egal(cible.get_stat_totale("attaque"), avant, "…et l'attaque revient à sa valeur de départ")
	_egal(cible.get_stat_totale("classe_armure"), ac_avant - 3, "…tandis que la malédiction pèse encore")

	# --- UNE LEVÉE UNIVERSELLE (aucune catégorie annoncée) : il ne reste rien. ---
	var tout := _effet(GameConstants.Effect.DISPEL, GameConstants.EffectTarget.HP, "0")
	effets = [tout] as Array[EffetCapacite]
	ApplicationEffets.appliquer(effets, cibles, null, false, 0, "", "Grande purification")
	_egal(cible.etats_actifs.size(), 0, "Une levée sans catégorie emporte tout ce qui reste")
	_egal(cible.get_stat_totale("classe_armure"), ac_avant, "…et la classe d'armure revient à sa valeur")

	_fin("Un placeable pose ses renforts et ses malédictions, et sa levée sait choisir")


## ==============================================================================
## 4. LES PORTRAITS
## ==============================================================================

func test_le_portrait_se_choisit_dans_les_deux_dossiers() -> void:
	_debut("Un portrait déposé par l'utilisateur est vu, se charge, et se range sur la fiche")
	# ⚠️ ON ÉCRIT UNE VRAIE IMAGE dans le dossier du joueur (un fichier à nous, effacé en partant) : c'est
	# le seul moyen de prouver que ce qu'il dépose là est réellement proposé. Mesuré : une image de
	# `user://` N'EST PAS importée par Godot — `load()` échoue sur elle, seule `Image.load_from_file` la lit.
	var dossier := GameConstants.DOSSIER_PORTRAITS_JOUEUR
	DirAccess.make_dir_recursive_absolute(dossier)
	var chemin := dossier + "ziva_sonde_portrait.png"
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.1, 0.6, 0.3, 1.0))
	_egal(image.save_png(chemin), OK, "L'image témoin s'écrit dans le dossier du joueur")

	var liste := Portraits.get_les_portraits()
	_verifier(liste.has(chemin), "Le dossier du joueur est balayé (c'est tout son intérêt)")
	_verifier(Portraits.charger(chemin) != null, "…et son image se charge sans passer par load()")
	_egal(Portraits.get_nom_du_portrait(chemin), "ziva_sonde_portrait", "…et son nom se lit sans dossier ni extension")

	# ⭐⭐ ON DESCEND DANS LES SOUS-DOSSIERS, ET C'EST LE DÉFAUT QUE L'AUTEUR A VU : les 172 portraits
	# du projet vivent dans `Assets/Portraits/Characters/` (et `PSIV/`), et ne pas descendre les cachait
	# TOUS — le sélecteur n'offrait plus que « (aucun portrait) », « aucun choix ». On fabrique donc un
	# sous-dossier à nous dans le dossier du joueur : le test ne dépend d'aucune image du projet.
	var sous_dossier := dossier + "sous_dossier/"
	DirAccess.make_dir_recursive_absolute(sous_dossier)
	var enfoui := sous_dossier + "ziva_sonde_enfouie.png"
	var image_enfouie := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image_enfouie.fill(Color(0.6, 0.3, 0.1, 1.0))
	_egal(image_enfouie.save_png(enfoui), OK, "Une image témoin s'écrit dans un SOUS-dossier")
	_verifier(
		Portraits.get_les_portraits().has(enfoui),
		"Un portrait rangé dans un sous-dossier est proposé (sinon le sélecteur paraîtrait vide)"
	)
	DirAccess.remove_absolute(enfoui)
	DirAccess.remove_absolute(sous_dossier)

	var fiche := _vivante()
	fiche.chemin_du_portrait = chemin
	_verifier(fiche.get_portrait() != null, "La fiche rend le portrait de son chemin")
	fiche.chemin_du_portrait = ""
	_verifier(fiche.get_portrait() == null, "…et rien du tout quand elle n'en a pas")

	DirAccess.remove_absolute(chemin)
	_fin("Un portrait déposé par l'utilisateur est vu, se charge, et se range sur la fiche")
