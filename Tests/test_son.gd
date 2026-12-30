extends Node

## ⭐⭐⭐ LE SON ET LA MUSIQUE — LE PORTIER `Son`, SANS AUCUN FICHIER AUDIO DU PROJET.
##
## Ce que cette suite éprouve, c'est le MÉCANISME, pas une donnée : le projet n'a encore aucune musique ni aucun
## son rangés, et « sans donnée, rien n'est joué ». Les flux de l'essai sont donc fabriqués en mémoire
## (`AudioStreamWAV` d'échantillons nuls : un flux qui a une durée, sans un octet de plus).
##
## Ce qu'elle vérifie :
##   • sans donnée, rien n'est joué (un flux nul ne réveille aucun lecteur) ;
##   • le MÊME flux redemandé ne redémarre pas — c'est ce qui laisse la musique d'une ville survivre d'un écran
##     à l'autre ;
##   • la musique d'événement remplace la musique de fond en fondu puis la remet ;
##   • les volumes viennent de `Options` (fichier d'essai redirigé) et règlent les bus ;
##   • la musique d'un combat vient de la rencontre, sinon du dossier de réserve (vide → rien) ;
##   • le clic de bouton est branché une seule fois, globalement (configuration du jeu) ;
##   • un coup qui touche joue l'impact de l'arme tenue ; un coup raté ne joue rien.

const DOSSIER_ESSAI: String = "user://test_tmp/son"

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.rendre()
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


## Le fichier d'options de l'essai : jamais celui du joueur.
func _isoler_les_options() -> void:
	DirAccess.make_dir_recursive_absolute(DOSSIER_ESSAI)
	Options.chemin = DOSSIER_ESSAI.path_join("options_test.cfg")
	if FileAccess.file_exists(Options.chemin):
		DirAccess.remove_absolute(Options.chemin)


func _rendre_les_options() -> void:
	if FileAccess.file_exists(Options.chemin):
		DirAccess.remove_absolute(Options.chemin)
	Options.chemin = Options.CHEMIN_DEFAUT
	Son.appliquer_volumes()


## Un flux en mémoire : `duree` secondes d'échantillons nuls, éventuellement en boucle.
func _un_flux(duree: float = 0.6, boucle: bool = false) -> AudioStreamWAV:
	var flux := AudioStreamWAV.new()
	flux.format = AudioStreamWAV.FORMAT_16_BITS
	flux.mix_rate = 22050
	flux.stereo = false
	var nb_echantillons := maxi(1, int(duree * float(flux.mix_rate)))
	var octets := PackedByteArray()
	octets.resize(nb_echantillons * 2)
	flux.data = octets
	if boucle:
		flux.loop_mode = AudioStreamWAV.LOOP_FORWARD
		flux.loop_begin = 0
		flux.loop_end = nb_echantillons
	return flux


## ==============================================================================
## 1. SANS DONNÉE, RIEN N'EST JOUÉ
## ==============================================================================

func test_sans_donnee_rien_n_est_joue() -> void:
	_debut("Sans donnée, rien n'est joué")
	Son.tout_arreter()

	# Un flux nul ne réveille aucun lecteur, et surtout ne lève rien.
	Son.jouer_musique(null, 0.0)
	_egal(Son.get_musique_voulue(), null, "musique nulle : aucune musique demandée")
	_verifier(not Son.est_musique_en_lecture(), "musique nulle : aucun lecteur en marche")

	Son.jouer_son(null)
	_egal(Son.get_dernier_son_joue(), null, "effet nul : rien de joué")

	Son.musique_d_evenement(null)
	_verifier(not Son.est_evenement_en_lecture(), "événement nul : rien de joué")

	# Les fiches neuves n'ont aucune donnée sonore : c'est le défaut du projet.
	_egal(FicheRegion.new().musique, null, "région neuve : pas de musique")
	_egal(FicheSite.new().musique, null, "site neuf : pas de musique")
	_egal(DonjonEtage.new().musique, null, "étage neuf : pas de musique")
	_egal(FicheRencontre.new().musique, null, "rencontre neuve : pas de musique")
	_egal(EvenementVoyage.new().musique, null, "événement neuf : pas de musique")
	_egal(FicheCapacite.new().son, null, "capacité neuve : pas de son")
	_egal(FicheItem.new().son_impact, null, "objet neuf : pas de son d'impact")
	_egal(FicheEntite.new().son_impact, null, "créature neuve : pas de son d'impact")
	_egal(ConfigurationPartie.new().son_clic, null, "configuration neuve : pas de clic")

	# La réserve des musiques de combat, quand son dossier n'existe pas ou est vide : rien.
	MusiquesDeCombat.dossier = DOSSIER_ESSAI.path_join("musiques_vides")
	DirAccess.make_dir_recursive_absolute(MusiquesDeCombat.dossier)
	MusiquesDeCombat.vider_le_cache()
	_egal(MusiquesDeCombat.de_reserve(), null, "dossier de réserve vide : aucune musique de combat")
	_egal(MusiquesDeCombat.pour(null), null, "combat sans fiche : la réserve vide ne donne rien")

	_fin("Sans donnée, rien n'est joué")
	Son.tout_arreter()


## ==============================================================================
## 2. LE MÊME FLUX NE REDÉMARRE PAS
## ==============================================================================

func test_le_meme_flux_ne_redemarre_pas() -> void:
	_debut("Le même flux redemandé ne redémarre pas")
	Son.tout_arreter()
	var premier := _un_flux(2.0)
	var second := _un_flux(2.0)

	Son.jouer_musique(premier, 0.0)
	_egal(Son.get_musique_voulue(), premier, "la musique demandée est la première")
	_verifier(Son.est_musique_en_lecture(), "la première musique joue")

	await get_tree().create_timer(0.2).timeout
	var position_avant: float = Son.get_position_musique()
	# La même musique redemandée (l'écran suivant d'une ville, par exemple) : elle CONTINUE.
	Son.jouer_musique(premier, 0.0)
	await get_tree().create_timer(0.1).timeout
	var position_apres: float = Son.get_position_musique()
	_egal(Son.get_musique_jouee(), premier, "le lecteur porte toujours la première")
	_verifier(
		position_apres > position_avant,
		"la lecture a continué sans repartir de zéro (avant %.3f s, après %.3f s)" % [position_avant, position_apres]
	)

	# Une AUTRE musique remplace la première (fondu sortant puis entrant : on lui laisse le temps).
	Son.jouer_musique(second, 0.1)
	await get_tree().create_timer(0.3).timeout
	_egal(Son.get_musique_voulue(), second, "la deuxième musique est demandée")
	_egal(Son.get_musique_jouee(), second, "le lecteur porte la deuxième")

	# Plus de musique déclarée : le silence (sans donnée, rien n'est joué).
	Son.jouer_musique(null, 0.0)
	_egal(Son.get_musique_voulue(), null, "silence demandé")
	_verifier(not Son.est_musique_en_lecture(), "plus aucun lecteur de musique en marche")

	_fin("Le même flux redemandé ne redémarre pas")
	Son.tout_arreter()


## ==============================================================================
## 3. LA MUSIQUE D'ÉVÉNEMENT : FONDU, REMPLACEMENT, REPRISE
## ==============================================================================

func test_la_musique_d_evenement_baisse_puis_reprend() -> void:
	_debut("Musique d'événement : la musique de fond baisse, l'événement joue, la musique revient")
	Son.tout_arreter()
	var fond := _un_flux(3.0, true)
	# Un événement plus long que le fondu de baisse : on voit la musique de fond baisser AVANT qu'il ne finisse.
	var duree_evenement: float = GameConstants.SON_FONDU_EVENEMENT_SECONDES + 0.4
	var evenement := _un_flux(duree_evenement)

	Son.jouer_musique(fond, 0.0)
	Son.musique_d_evenement(evenement)
	_verifier(Son.est_evenement_en_lecture(), "l'événement joue sur son lecteur")
	_egal(Son.get_musique_voulue(), fond, "la musique de fond reste la musique demandée")

	# Le fondu de baisse s'est déroulé, l'événement joue encore : la musique de fond est baissée.
	await get_tree().create_timer(GameConstants.SON_FONDU_EVENEMENT_SECONDES + 0.15).timeout
	_verifier(Son.est_evenement_en_lecture(), "l'événement joue toujours pendant la baisse")
	_verifier(
		Son.get_volume_musique_db() < -1.0,
		"la musique de fond a baissé pendant l'événement (%.1f dB)" % Son.get_volume_musique_db()
	)

	# L'événement finit, puis la musique de fond remonte en fondu : on lui laisse le temps de se terminer.
	var reste: float = maxf(0.2, duree_evenement - GameConstants.SON_FONDU_EVENEMENT_SECONDES) \
		+ GameConstants.SON_FONDU_EVENEMENT_SECONDES + 0.4
	await get_tree().create_timer(reste).timeout
	_verifier(not Son.est_evenement_en_lecture(), "l'événement court est terminé")
	_verifier(Son.est_musique_en_lecture(), "la musique de fond a repris")
	_verifier(
		Son.get_volume_musique_db() > -1.0,
		"le volume de la musique de fond est remonté (%.1f dB)" % Son.get_volume_musique_db()
	)

	# Une musique de contexte demandée pendant l'événement l'interrompt (changement de scène ou combat).
	var autre := _un_flux(2.0, true)
	Son.musique_d_evenement(evenement)
	Son.jouer_musique(autre, 0.0)
	_verifier(not Son.est_evenement_en_lecture(), "l'événement est interrompu par une musique de contexte")
	_egal(Son.get_musique_voulue(), autre, "la musique de contexte l'emporte")

	_fin("Musique d'événement : la musique de fond baisse, l'événement joue, la musique revient")
	Son.tout_arreter()


## ==============================================================================
## 4. LES VOLUMES VIENNENT DES OPTIONS
## ==============================================================================

func test_les_volumes_viennent_des_options() -> void:
	_debut("Les volumes viennent d'Options et règlent les bus Musique et Effets")
	_isoler_les_options()
	Son.appliquer_volumes()

	var index_musique := AudioServer.get_bus_index(Son.BUS_MUSIQUE)
	var index_effets := AudioServer.get_bus_index(Son.BUS_EFFETS)
	_verifier(index_musique >= 0, "le bus Musique existe")
	_verifier(index_effets >= 0, "le bus Effets existe")

	# Sans fichier d'options : les défauts des constantes.
	_egal(Options.get_volume_musique(), GameConstants.SON_VOLUME_MUSIQUE_DEFAUT, "volume musique par défaut")
	_egal(Options.get_volume_effets(), GameConstants.SON_VOLUME_EFFETS_DEFAUT, "volume effets par défaut")

	Options.set_volume_musique(50)
	Options.set_volume_effets(25)
	Son.appliquer_volumes()
	_verifier(not AudioServer.is_bus_mute(index_musique), "Musique n'est pas muet à 50 %")
	_verifier(
		is_equal_approx(AudioServer.get_bus_volume_db(index_musique), linear_to_db(0.5)),
		"le bus Musique est à 50 %% (%.2f dB)" % AudioServer.get_bus_volume_db(index_musique)
	)
	_verifier(
		is_equal_approx(AudioServer.get_bus_volume_db(index_effets), linear_to_db(0.25)),
		"le bus Effets est à 25 %% (%.2f dB)" % AudioServer.get_bus_volume_db(index_effets)
	)

	# Zéro : muet sur ce bus-là seulement.
	Options.set_volume_musique(0)
	Son.appliquer_volumes()
	_verifier(AudioServer.is_bus_mute(index_musique), "Musique est muet à 0 %")
	_verifier(not AudioServer.is_bus_mute(index_effets), "Effets n'est pas muet quand Musique l'est")

	# Hors bornes : ramené entre 0 et 100.
	Options.set_volume_musique(150)
	_egal(Options.get_volume_musique(), 100, "un volume au-dessus de 100 est ramené à 100")
	Options.set_volume_musique(-5)
	_egal(Options.get_volume_musique(), 0, "un volume négatif est ramené à 0")

	_rendre_les_options()
	_fin("Les volumes viennent d'Options et règlent les bus Musique et Effets")


## ==============================================================================
## 5. LA MUSIQUE DE COMBAT : LA RENCONTRE D'ABORD, LE DOSSIER ENSUITE
## ==============================================================================

func test_la_musique_de_combat_vient_de_la_rencontre_puis_de_la_reserve() -> void:
	_debut("La musique d'un combat vient de la rencontre, sinon du dossier de réserve")
	var musique_de_rencontre := _un_flux()

	# Une rencontre qui porte sa musique : c'est elle, quel que soit le dossier.
	var rencontre := FicheRencontre.new()
	rencontre.musique = musique_de_rencontre
	MusiquesDeCombat.dossier = DOSSIER_ESSAI.path_join("musiques_vides")
	DirAccess.make_dir_recursive_absolute(MusiquesDeCombat.dossier)
	MusiquesDeCombat.vider_le_cache()
	_egal(
		MusiquesDeCombat.pour(ButinDuCombat.d_une_rencontre(rencontre)),
		musique_de_rencontre,
		"la rencontre déclare sa musique : c'est elle qui joue"
	)

	# Une rencontre sans musique : la réserve répond (vide ici → rien).
	var sans_musique := FicheRencontre.new()
	_egal(
		MusiquesDeCombat.pour(ButinDuCombat.d_une_rencontre(sans_musique)),
		null,
		"rencontre sans musique et réserve vide : rien n'est joué"
	)

	# Le dossier fait la liste : on y dépose DEUX fichiers audio (des marqueurs vides, on ne les charge pas) —
	# `musiques_disponibles` les voit tous les deux, et rien d'autre (le .txt est ignoré).
	var dossier := DOSSIER_ESSAI.path_join("musiques")
	DirAccess.make_dir_recursive_absolute(dossier)
	for nom in ["a.ogg", "b.wav", "notes.txt"]:
		var fichier := FileAccess.open(dossier.path_join(nom), FileAccess.WRITE)
		if fichier != null:
			fichier.store_string("")
			fichier.close()
	MusiquesDeCombat.dossier = dossier
	MusiquesDeCombat.vider_le_cache()
	var liste := MusiquesDeCombat.musiques_disponibles()
	_egal(liste.size(), 2, "le dossier liste ses deux musiques, et ignore le fichier texte")
	_verifier(liste[0].ends_with("a.ogg"), "les chemins sont triés (premier : a.ogg)")

	# Le dossier de réserve du projet n'existe pas encore : aucune erreur, liste vide.
	MusiquesDeCombat.dossier = GameConstants.DOSSIER_MUSIQUES_DE_COMBAT
	MusiquesDeCombat.vider_le_cache()
	if not DirAccess.dir_exists_absolute(GameConstants.DOSSIER_MUSIQUES_DE_COMBAT):
		_egal(MusiquesDeCombat.musiques_disponibles().size(), 0, "dossier de réserve absent : liste vide")

	_fin("La musique d'un combat vient de la rencontre, sinon du dossier de réserve")
	MusiquesDeCombat.dossier = GameConstants.DOSSIER_MUSIQUES_DE_COMBAT
	MusiquesDeCombat.vider_le_cache()


## ==============================================================================
## 6. LE CLIC DE BOUTON EST BRANCHÉ GLOBALEMENT
## ==============================================================================

func test_le_clic_de_bouton_est_branche_globalement() -> void:
	_debut("Le clic de bouton est branché une fois, pour tous les boutons, par la configuration du jeu")
	Son.tout_arreter()
	var configuration := ConfigurationPartie.get_active()
	var clic_avant := configuration.son_clic
	var clic := _un_flux(0.2)
	configuration.son_clic = clic

	var bouton := Button.new()
	add_child(bouton)
	Son.oublier_le_dernier_son()
	bouton.pressed.emit()
	var joue := Son.get_dernier_son_joue()
	# Un bouton qui entre deux fois dans l'arbre ne doit pas sonner deux fois : la connexion est protégée.
	Son.oublier_le_dernier_son()
	bouton.pressed.emit()
	var joue_encore := Son.get_dernier_son_joue()
	bouton.queue_free()

	configuration.son_clic = clic_avant
	_egal(joue, clic, "le clic d'un bouton joue le son_clic de la configuration")
	_egal(joue_encore, clic, "un seul clic, un seul son")

	# Sans son_clic configuré (le défaut du projet) : le clic est silencieux.
	Son.oublier_le_dernier_son()
	var silencieux := Button.new()
	add_child(silencieux)
	silencieux.pressed.emit()
	_egal(Son.get_dernier_son_joue(), null, "sans son_clic configuré, le clic ne joue rien")
	silencieux.queue_free()

	_fin("Le clic de bouton est branché une fois, pour tous les boutons, par la configuration du jeu")
	Son.tout_arreter()


## ==============================================================================
## 7. UN COUP QUI TOUCHE JOUE LE SON DE L'ARME
## ==============================================================================

func test_un_coup_qui_touche_joue_le_son_de_l_arme() -> void:
	_debut("Un coup qui touche joue l'impact de l'arme tenue — un coup raté ne joue rien")
	Son.tout_arreter()
	var regles: ReglesCombat = GameState.get_regles()

	var impact := _un_flux(0.2)
	var arme := FicheItem.new()
	arme.type = GameConstants.TypeItem.ARME
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.effet_value = "1d4"
	arme.son_impact = impact

	var attaquant := FicheEntite.new()
	attaquant.nom = "Le frappeur"
	attaquant.pv_max = 20
	attaquant.pv_actuels = 20
	attaquant.bonus_attaque = 40
	attaquant.portee = 1
	attaquant.equipement[GameConstants.SlotType.MAIN_D] = arme
	_egal(attaquant.get_arme_equipee(), arme, "l'arme est bien équipée")

	# La cible a une défense dérisoire : le coup doit porter au premier essai (on laisse quand même plusieurs
	# jets, le d20 gardant la règle du 1 naturel).
	var touche_vu := false
	for _essai in range(30):
		var defenseur := FicheEntite.new()
		defenseur.nom = "La cible"
		defenseur.pv_max = 50
		defenseur.pv_actuels = 50
		defenseur.classe_armure = -100
		Son.oublier_le_dernier_son()
		var rapport := ActionsDeCombat.resoudre_un_coup(regles, attaquant, defenseur)
		if bool(rapport["touche"]):
			touche_vu = true
			_egal(Son.get_dernier_son_joue(), impact, "un coup qui touche joue l'impact de l'arme")
			break
		_egal(Son.get_dernier_son_joue(), null, "un coup raté ne joue aucun impact")
	_verifier(touche_vu, "l'attaque de l'essai a fini par toucher")

	# Une créature sans arme joue SON attaque naturelle (`FicheEntite.son_impact`).
	var impact_naturel := _un_flux(0.2)
	var griffe := FicheEntite.new()
	griffe.nom = "La griffe"
	griffe.pv_max = 20
	griffe.pv_actuels = 20
	griffe.bonus_attaque = 40
	griffe.portee = 1
	griffe.degats = "1d2"
	griffe.son_impact = impact_naturel
	var touche_naturelle := false
	for _essai in range(30):
		var cible := FicheEntite.new()
		cible.nom = "La proie"
		cible.pv_max = 50
		cible.pv_actuels = 50
		cible.classe_armure = -100
		Son.oublier_le_dernier_son()
		var rapport := ActionsDeCombat.resoudre_un_coup(regles, griffe, cible)
		if bool(rapport["touche"]):
			touche_naturelle = true
			_egal(
				Son.get_dernier_son_joue(), impact_naturel,
				"une créature sans arme joue son propre son d'impact"
			)
			break
	_verifier(touche_naturelle, "l'attaque naturelle de l'essai a fini par toucher")

	_fin("Un coup qui touche joue l'impact de l'arme tenue — un coup raté ne joue rien")
	Son.tout_arreter()
