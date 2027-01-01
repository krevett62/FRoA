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
	_egal(ConfigurationPartie.new().son_impact_generique, null, "configuration neuve : pas d'impact générique")
	_egal(ConfigurationPartie.new().son_esquive_generique, null, "configuration neuve : pas de son de coup raté")
	_egal(ConfigurationPartie.new().son_critique_generique, null, "configuration neuve : pas de son de critique")
	_egal(ConfigurationPartie.new().son_effet_degats, null, "configuration neuve : pas de son d'effet de dégâts")
	_egal(ConfigurationPartie.new().son_site_generique, null, "configuration neuve : pas de générique de site")
	_egal(ConfigurationPartie.new().son_evenement_majeur_generique, null, "configuration neuve : pas de générique d'événement majeur")
	_egal(ConfigurationPartie.new().son_evenement_mineur_generique, null, "configuration neuve : pas de générique d'événement mineur")
	_egal(ConfigurationPartie.new().son_cast_generique, null, "configuration neuve : pas de son de cast générique")
	_egal(ConfigurationPartie.new().son_effet_soin, null, "configuration neuve : pas de son d'effet de soin")
	_egal(ConfigurationPartie.new().son_effet_boost, null, "configuration neuve : pas de son d'effet de renfort")
	_egal(ConfigurationPartie.new().son_effet_malediction, null, "configuration neuve : pas de son d'effet de malédiction")
	_egal(FicheCapacite.new().son_effet, null, "capacité neuve : pas de son d'effet")
	_egal(FicheSite.new().evenement_reussite, null, "site neuf : pas d'événement de réussite")
	_egal(FicheSite.new().musique_reussite, null, "site neuf : pas de son de réussite")
	_egal(FicheSite.new().musique_echec, null, "site neuf : pas de son d'échec")
	_egal(FichePlaceable.new().son_usage, null, "placeable neuf : pas de son d'usage")
	_egal(FichePlaceable.new().son_verrouille, null, "placeable neuf : pas de son de verrou")
	_egal(FichePlaceable.new().son_piege, null, "placeable neuf : pas de son de piège")
	_egal(FichePiege.new().son, null, "piège neuf : pas de son")
	_egal(ConfigurationPartie.new().son_porte_generique, null, "configuration neuve : pas de son de porte générique")
	_egal(ConfigurationPartie.new().son_verrouille_generique, null, "configuration neuve : pas de son de verrou générique")
	_egal(ConfigurationPartie.new().son_piege_generique, null, "configuration neuve : pas de son de piège générique")
	_egal(ConfigurationPartie.new().son_indice_generique, null, "configuration neuve : pas de son d'indice générique")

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

	# Sans son_clic configuré : le clic est silencieux (on retire celui de la configuration du temps de l'essai,
	# car le jeu du projet en a peut-être un).
	configuration.son_clic = null
	Son.oublier_le_dernier_son()
	var silencieux := Button.new()
	add_child(silencieux)
	silencieux.pressed.emit()
	_egal(Son.get_dernier_son_joue(), null, "sans son_clic configuré, le clic ne joue rien")
	silencieux.queue_free()
	configuration.son_clic = clic_avant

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


## ==============================================================================
## 8. LES SONS GÉNÉRIQUES DE LA CONFIGURATION : MORT ET MONTÉE DE NIVEAU
## ==============================================================================

func test_le_son_de_la_mort_est_generique_ou_celui_de_la_fiche() -> void:
	_debut("La mort joue le son générique de la configuration — héros ou monstre — sauf le son_mort de la fiche")
	Son.tout_arreter()
	var configuration := ConfigurationPartie.get_active()
	var avant_heros := configuration.son_mort_personnage
	var avant_monstre := configuration.son_mort_monstre
	var quetes_avant := GameState.quetes.duplicate(true)
	var son_heros := _un_flux(0.2)
	var son_monstre := _un_flux(0.2)
	configuration.son_mort_personnage = son_heros
	configuration.son_mort_monstre = son_monstre

	# Un PERSONNAGE (une race autre que MONSTRE) qui tombe joue le son des personnages.
	var heros := FicheEntite.new()
	heros.nom = "Le héros"
	heros.race = GameConstants.Races.HUMAIN
	heros.pv_max = 10
	heros.pv_actuels = 10
	Son.oublier_le_dernier_son()
	heros.subir_degats(heros.pv_actuels + 1)
	var joue_heros := Son.get_dernier_son_joue()

	# Un MONSTRE qui tombe joue le son des monstres.
	var monstre := FicheEntite.new()
	monstre.nom = "Le monstre"
	monstre.pv_max = 10
	monstre.pv_actuels = 10
	Son.oublier_le_dernier_son()
	monstre.subir_degats(monstre.pv_actuels + 1)
	var joue_monstre := Son.get_dernier_son_joue()

	# Une fiche qui déclare SON son_mort le joue à la place du générique.
	var propre := _un_flux(0.2)
	var creature := FicheEntite.new()
	creature.nom = "La créature"
	creature.pv_max = 10
	creature.pv_actuels = 10
	creature.son_mort = propre
	Son.oublier_le_dernier_son()
	creature.subir_degats(creature.pv_actuels + 1)
	var joue_propre := Son.get_dernier_son_joue()

	# Rendre la configuration, l'état des quêtes et la fin de l'essai.
	configuration.son_mort_personnage = avant_heros
	configuration.son_mort_monstre = avant_monstre
	GameState.quetes = quetes_avant
	_egal(joue_heros, son_heros, "un personnage qui tombe joue son_mort_personnage")
	_egal(joue_monstre, son_monstre, "un monstre qui tombe joue son_mort_monstre")
	_egal(joue_propre, propre, "le son_mort de la fiche prime sur le générique")

	_fin("La mort joue le son générique de la configuration — héros ou monstre — sauf le son_mort de la fiche")
	Son.tout_arreter()


func test_la_montee_possible_s_annonce_et_le_seuil_ne_se_repete_pas() -> void:
	_debut("Assez d'XP sans montée immédiate : le bilan l'annonce, et un combat suivant ne le répète pas")
	Son.tout_arreter()
	var configuration := ConfigurationPartie.get_active()
	var mode_avant: GameConstants.ModeMontee = configuration.mode_montee
	var butin_avant: ButinDuCombat = GameState.butin_du_combat
	var drapeau_avant: bool = GameState.dernier_combat_gagne
	var bourse_avant: int = GameState.gold
	# Un mode où la montée attend un repos : c'est le cas que l'essai éprouve.
	configuration.mode_montee = GameConstants.ModeMontee.REPOS
	GameState.butin_du_combat = null

	var survivant := FicheEntite.new()
	survivant.nom = "Le promu"
	survivant.pv_max = 20
	survivant.pv_actuels = 20
	# Le montant qui franchit EXACTEMENT le seuil : il est LU sur la fiche, jamais recopié.
	var manque: int = maxi(1, survivant.xp_requis_prochain_niveau() - survivant.xp_actuelle)
	var ennemi := FicheEntite.new()
	ennemi.nom = "Le donneur"
	ennemi.xp_donnee = manque

	var rapport := FinDeCombat.terminer([ennemi], [survivant], true)
	_verifier(rapport.montees.is_empty(), "en mode repos, le héros ne monte pas tout de suite")
	_verifier(rapport.montees_possibles.has(survivant), "le bilan annonce qu'il peut monter")
	# La phrase qui le dit est celle du catalogue : tant que son texte n'est pas importé, la clé revient telle
	# quelle (sans `%s`) — on ne vérifie donc le nom QUE quand le modèle le porte.
	if Traduction.texte("FIN_COMBAT_MONTER_POSSIBLE_TEXT").contains("%s"):
		_verifier(
			rapport.lignes.any(func(ligne: String) -> bool: return ligne.contains(survivant.nom)),
			"la phrase du bilan le nomme"
		)

	# Le seuil est déjà franchi : un combat suivant ne le réannonce pas.
	var suivant := FinDeCombat.terminer([], [survivant], true)
	_verifier(suivant.montees_possibles.is_empty(), "un combat suivant ne réannonce pas le même seuil")

	configuration.mode_montee = mode_avant
	GameState.butin_du_combat = butin_avant
	GameState.dernier_combat_gagne = drapeau_avant
	GameState.gold = bourse_avant
	_fin("Assez d'XP sans montée immédiate : le bilan l'annonce, et un combat suivant ne le répète pas")
	Son.tout_arreter()


## ==============================================================================
## 9. LA FIN D'UN COMBAT : LA MUSIQUE S'ÉTEINT, LE SON DE L'ISSUE JOUE
## ==============================================================================

## ⭐⭐⭐ « j'ai fait un combat en mode_debug la musique joue mais ne s'arrête pas à la fin du combat » (auteur,
## 30 déc. 2026). En jeu normal la scène de retour (ville, carte, donjon) redemande sa musique, ce qui masquait
## le défaut ; l'arène de mise au point n'en demande aucune et laissait donc la musique de combat tourner.
## La fin d'un combat éteint désormais la musique elle-même, et joue le son de l'issue (configuration du jeu).
func test_la_fin_d_un_combat_eteint_la_musique_et_sonne_l_issue() -> void:
	_debut("La fin d'un combat éteint la musique et joue le son de l'issue : victoire, fuite ou défaite")
	Son.tout_arreter()
	var configuration := ConfigurationPartie.get_active()
	var victoire_avant := configuration.son_victoire
	var defaite_avant := configuration.son_defaite
	var fuite_avant := configuration.son_fuite
	var son_victoire := _un_flux(0.2)
	var son_defaite := _un_flux(0.2)
	var son_fuite := _un_flux(0.2)
	configuration.son_victoire = son_victoire
	configuration.son_defaite = son_defaite
	configuration.son_fuite = son_fuite

	var musique_de_combat := _un_flux(3.0, true)

	# Victoire.
	Son.jouer_musique(musique_de_combat, 0.0)
	_verifier(Son.est_musique_en_lecture(), "la musique de combat joue avant la fin")
	Son.oublier_le_dernier_son()
	Son.terminer_le_combat(true)
	var joue_victoire := Son.get_dernier_son_joue()
	var voulue_victoire := Son.get_musique_voulue()

	# Fuite : c'est SON son qui joue, pas celui de la victoire (fuir n'est pas gagner).
	Son.jouer_musique(musique_de_combat, 0.0)
	Son.oublier_le_dernier_son()
	Son.terminer_le_combat(false, true)
	var joue_fuite := Son.get_dernier_son_joue()
	var voulue_fuite := Son.get_musique_voulue()

	# Défaite.
	Son.jouer_musique(musique_de_combat, 0.0)
	Son.oublier_le_dernier_son()
	Son.terminer_le_combat(false)
	var joue_defaite := Son.get_dernier_son_joue()
	var voulue_defaite := Son.get_musique_voulue()

	# Le fondu sortant se termine : plus aucun lecteur de musique en marche — c'est le cas de l'arène de mise au
	# point, qui ne redemande aucune musique au retour.
	await get_tree().create_timer(GameConstants.SON_FONDU_MUSIQUE_SECONDES + 0.2).timeout
	var eteinte := not Son.est_musique_en_lecture()

	# La scène suivante (ville, carte, donjon) redemande sa musique : elle repart, le silence n'est pas un blocage.
	var musique_suivante := _un_flux(2.0, true)
	Son.jouer_musique(musique_suivante, 0.0)
	var suivante_jouee := Son.get_musique_jouee()

	# Sans son de fin configuré : silence, sans erreur.
	configuration.son_victoire = null
	configuration.son_defaite = null
	configuration.son_fuite = null
	Son.oublier_le_dernier_son()
	Son.terminer_le_combat(true)
	var joue_sans_donnee := Son.get_dernier_son_joue()

	configuration.son_victoire = victoire_avant
	configuration.son_defaite = defaite_avant
	configuration.son_fuite = fuite_avant
	_egal(joue_victoire, son_victoire, "une victoire joue son_victoire")
	_egal(joue_fuite, son_fuite, "une fuite joue son_fuite")
	_egal(joue_defaite, son_defaite, "une défaite joue son_defaite")
	_egal(voulue_victoire, null, "la victoire éteint la musique de combat")
	_egal(voulue_fuite, null, "la fuite éteint la musique de combat")
	_egal(voulue_defaite, null, "la défaite éteint la musique de combat")
	_verifier(eteinte, "après le fondu, la musique de combat ne joue plus")
	_egal(suivante_jouee, musique_suivante, "la musique de la scène suivante repart normalement")
	_egal(joue_sans_donnee, null, "sans son de fin configuré, rien ne joue")

	_fin("La fin d'un combat éteint la musique et joue le son de l'issue : victoire, fuite ou défaite")
	Son.tout_arreter()


## Le BRANCHEMENT dans l'écran de combat : c'est lui qui appelle `Son.terminer_le_combat` quand le bilan paraît
## (l'écran monté NU, comme dans `test_fin_du_combat_standard` : le bilan ne construit que de l'interface).
## Le second passage éprouve le verrou : la fin peut tomber au milieu d'une action et le tour repasse par
## `_afficher_ecran_fin_combat` — sans le verrou, le panneau et le son de l'issue tombaient deux fois.
func test_l_ecran_de_combat_standard_termine_la_musique_et_sonne_le_resultat() -> void:
	_debut("L'écran de combat classique éteint la musique de combat et joue le son de la défaite à son bilan")
	Son.tout_arreter()
	var configuration := ConfigurationPartie.get_active()
	var defaite_avant := configuration.son_defaite
	var quetes_avant := GameState.quetes.duplicate(true)
	var jour_avant: int = GameState.temps.jour
	var heure_avant: float = GameState.temps.heure
	var son_defaite := _un_flux(0.2)
	configuration.son_defaite = son_defaite
	var musique_de_combat := _un_flux(3.0, true)
	var aucun_survivant: Array[FicheEntite] = []

	var ecran: Node = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	Son.jouer_musique(musique_de_combat, 0.0)
	Son.oublier_le_dernier_son()
	ecran._afficher_ecran_fin_combat(false, aucun_survivant)
	var joue := Son.get_dernier_son_joue()
	var voulue := Son.get_musique_voulue()
	var panneaux_apres_un := ecran.get_child_count()
	Son.oublier_le_dernier_son()
	ecran._afficher_ecran_fin_combat(false, aucun_survivant)
	var joue_encore := Son.get_dernier_son_joue()
	var panneaux_apres_deux := ecran.get_child_count()

	ecran.free()
	configuration.son_defaite = defaite_avant
	GameState.quetes = quetes_avant
	GameState.temps.jour = jour_avant
	GameState.temps.heure = heure_avant
	_egal(joue, son_defaite, "le bilan de défaite joue son_defaite")
	_egal(voulue, null, "…et la musique de combat est éteinte")
	_egal(joue_encore, null, "un second passage par la fin ne rejoue pas le son")
	_egal(panneaux_apres_deux, panneaux_apres_un, "…ni ne monte un second bilan")

	_fin("L'écran de combat classique éteint la musique de combat et joue le son de la défaite à son bilan")
	Son.tout_arreter()


## ==============================================================================
## 10. LES SONS GÉNÉRIQUES DE REPLI DU COMBAT, ET LE SON D'EFFET D'UNE CAPACITÉ
## ==============================================================================

## Une capacité d'essai qui porte UN effet, de la nature demandée : c'est le mécanisme de `get_nature_sonore` qu'on
## éprouve, jamais une fiche du catalogue.
func _une_capacite_d_effet(type_effet: GameConstants.Effect) -> FicheCapacite:
	var effet := EffetCapacite.new()
	effet.type = type_effet
	var cap := FicheCapacite.new()
	cap.nom = "Capacité de l'essai"
	cap.effets = [effet] as Array[EffetCapacite]
	return cap


## ⭐⭐⭐ Demande de l'auteur (30 déc. 2026) : « generic_hit, generic_cast, generic_effect_damage,
## generic_effect_heal, generic_effect_boost, generic_effect_curse (qui serviraient de repli par défaut par exemple
## pour déjà avoir une base de son ?) » et « un son de cast mais pas de son d'effet après l'animation ? ».
##
## Ce qui est éprouvé ici, c'est le MÉCANISME : chaque générique prend le relais quand la fiche se tait, le son de
## la fiche PRIME sur le générique, et le son d'effet d'une capacité choisit selon ce que la capacité FAIT.
func test_les_replis_generiques_du_combat_et_le_son_d_effet() -> void:
	_debut("Les génériques de repli du combat prennent le relais, et une capacité a son son d'effet en plus du cast")
	Son.tout_arreter()
	var configuration := ConfigurationPartie.get_active()
	var impact_avant: AudioStream = configuration.son_impact_generique
	var cast_avant: AudioStream = configuration.son_cast_generique
	var degats_avant: AudioStream = configuration.son_effet_degats
	var soin_avant: AudioStream = configuration.son_effet_soin
	var boost_avant: AudioStream = configuration.son_effet_boost
	var malediction_avant: AudioStream = configuration.son_effet_malediction
	var impact_generique := _un_flux(0.2)
	var cast_generique := _un_flux(0.2)
	var effet_degats := _un_flux(0.2)
	var effet_soin := _un_flux(0.2)
	var effet_boost := _un_flux(0.2)
	var effet_malediction := _un_flux(0.2)
	configuration.son_impact_generique = impact_generique
	configuration.son_cast_generique = cast_generique
	configuration.son_effet_degats = effet_degats
	configuration.son_effet_soin = effet_soin
	configuration.son_effet_boost = effet_boost
	configuration.son_effet_malediction = effet_malediction

	# --- 1. L'IMPACT D'UN COUP QUI TOUCHE : arme, sinon créature, sinon générique de la configuration.
	var regles: ReglesCombat = GameState.get_regles()
	var attaquant := FicheEntite.new()
	attaquant.nom = "Le frappeur muet"
	attaquant.pv_max = 20
	attaquant.pv_actuels = 20
	attaquant.bonus_attaque = 40
	attaquant.portee = 1
	attaquant.degats = "1d2"
	# Ni arme ni `son_impact` sur la fiche : c'est le générique qui sonne.
	var touche_generique := false
	for _essai in range(30):
		var cible := FicheEntite.new()
		cible.nom = "La cible"
		cible.pv_max = 50
		cible.pv_actuels = 50
		cible.classe_armure = -100
		Son.oublier_le_dernier_son()
		var rapport := ActionsDeCombat.resoudre_un_coup(regles, attaquant, cible)
		if bool(rapport["touche"]):
			touche_generique = true
			_egal(
				Son.get_dernier_son_joue(), impact_generique,
				"un coup dont la fiche n'a aucun son joue son_impact_generique"
			)
			break
	_verifier(touche_generique, "l'attaque de l'essai a fini par toucher")

	var propre_a_la_creature := _un_flux(0.2)
	attaquant.son_impact = propre_a_la_creature
	Son.oublier_le_dernier_son()
	Son.jouer_le_son_d_impact(null, attaquant)
	var joue_creature := Son.get_dernier_son_joue()

	var propre_a_l_arme := _un_flux(0.2)
	var arme := FicheItem.new()
	arme.son_impact = propre_a_l_arme
	Son.oublier_le_dernier_son()
	Son.jouer_le_son_d_impact(arme, attaquant)
	var joue_arme := Son.get_dernier_son_joue()

	# --- 2. LE CAST : son de la fiche, sinon générique.
	var cap_sans_son := FicheCapacite.new()
	cap_sans_son.nom = "Le sort muet"
	cap_sans_son.cost = GameConstants.AbilityCost.ATWILL
	Son.oublier_le_dernier_son()
	Son.jouer_le_son_de_cast(cap_sans_son)
	var joue_cast_generique := Son.get_dernier_son_joue()

	var propre_cast := _un_flux(0.2)
	var cap_avec_son := FicheCapacite.new()
	cap_avec_son.nom = "Le sort parlant"
	cap_avec_son.cost = GameConstants.AbilityCost.ATWILL
	cap_avec_son.son = propre_cast
	Son.oublier_le_dernier_son()
	Son.jouer_le_son_de_cast(cap_avec_son)
	var joue_cast_propre := Son.get_dernier_son_joue()

	# La COUCHE de combat réellement appelée : un lancement au sort sans son joue le générique.
	var lanceur := FicheEntite.new()
	lanceur.nom = "Le mage"
	lanceur.pv_max = 30
	lanceur.pv_actuels = 30
	var victime := FicheEntite.new()
	victime.nom = "La victime"
	victime.pv_max = 40
	victime.pv_actuels = 40
	var effet_de_degats := EffetCapacite.new()
	effet_de_degats.type = GameConstants.Effect.DAMAGE
	effet_de_degats.cible_stat = GameConstants.EffectTarget.HP
	effet_de_degats.formule = "1d4"
	cap_sans_son.effets = [effet_de_degats] as Array[EffetCapacite]
	Son.oublier_le_dernier_son()
	var lancement := ActionsDeCombat.lancer_une_capacite(regles, lanceur, cap_sans_son, [victime])
	var joue_lancement := Son.get_dernier_son_joue()
	_verifier(bool(lancement["valide"]), "la capacité de l'essai est bien partie")

	# --- 3. LE SON D'EFFET D'UNE CAPACITÉ : celui de la fiche d'abord, sinon le générique de sa NATURE.
	var propre_effet := _un_flux(0.2)
	var cap_effet_propre := _une_capacite_d_effet(GameConstants.Effect.HEAL)
	cap_effet_propre.son_effet = propre_effet
	var cap_degats := _une_capacite_d_effet(GameConstants.Effect.DAMAGE)
	var cap_soin := _une_capacite_d_effet(GameConstants.Effect.HEAL)
	var cap_boost := _une_capacite_d_effet(GameConstants.Effect.BOOST)
	var cap_malediction := _une_capacite_d_effet(GameConstants.Effect.CURSE)
	var cap_sans_nature := _une_capacite_d_effet(GameConstants.Effect.STATUT)
	var joues: Array = []
	for cap in [cap_effet_propre, cap_degats, cap_soin, cap_boost, cap_malediction, cap_sans_nature]:
		Son.oublier_le_dernier_son()
		Son.jouer_le_son_d_effet(cap)
		joues.append(Son.get_dernier_son_joue())

	# Un pouvoir du CLASSEUR (d100) qui ne déclare pas d'effet dans sa fiche lit sa colonne « Type ».
	var du_classeur := FicheCapacite.new()
	var params := ParametresD100.new()
	params.porte_une_valeur = true
	params.type_effet = GameConstants.Effect.CURSE
	du_classeur.parametres_d100 = params
	var nature_classeur: int = du_classeur.get_nature_sonore()
	params.porte_une_valeur = false
	var nature_sans_valeur: int = du_classeur.get_nature_sonore()

	configuration.son_impact_generique = impact_avant
	configuration.son_cast_generique = cast_avant
	configuration.son_effet_degats = degats_avant
	configuration.son_effet_soin = soin_avant
	configuration.son_effet_boost = boost_avant
	configuration.son_effet_malediction = malediction_avant

	_egal(joue_creature, propre_a_la_creature, "le son_impact de la créature prime sur le générique")
	_egal(joue_arme, propre_a_l_arme, "le son_impact de l'arme prime sur celui de la créature")
	_egal(joue_cast_generique, cast_generique, "une capacité sans son joue son_cast_generique")
	_egal(joue_cast_propre, propre_cast, "le son de la capacité prime sur le générique du cast")
	_egal(joue_lancement, cast_generique, "la couche de combat joue bien le cast de repli")
	_egal(joues[0], propre_effet, "le son_effet de la fiche prime sur le générique")
	_egal(joues[1], effet_degats, "une capacité de dégâts joue son_effet_degats")
	_egal(joues[2], effet_soin, "une capacité de soin joue son_effet_soin")
	_egal(joues[3], effet_boost, "une capacité de renfort joue son_effet_boost")
	_egal(joues[4], effet_malediction, "une capacité d'affaiblissement joue son_effet_malediction")
	_egal(joues[5], null, "une capacité sans nature sonore (état seul) ne joue pas d'effet")
	_egal(nature_classeur, GameConstants.Effect.CURSE, "un pouvoir du classeur lit sa colonne Type")
	_egal(nature_sans_valeur, -1, "un pouvoir du classeur sans valeur ne sonne pas d'effet")

	_fin("Les génériques de repli du combat prennent le relais, et une capacité a son son d'effet en plus du cast")
	Son.tout_arreter()


## ⭐⭐⭐ Demande de l'auteur (30 déc. 2026) : « generic_miss et generic_critical », et pour les sorts « caler sur
## l'impact et ne pas jouer si le sort est raté ».
##
## Ce qui est éprouvé : un coup RATÉ joue le son de raté générique et aucun impact ; un coup CRITIQUE joue l'impact
## ET le son de critique ; `ActionsDeCombat.le_sort_a_porte` (la condition du son d'effet d'un sort) dit vrai quand
## une cible a réellement reçu quelque chose, faux quand tout a raté ou résisté ; et `EffetsVisuels.lancer` rappelle
## au moment de l'impact, même sans scène de projectile ni d'impact (un pouvoir sans visuel a quand même son son).
func test_les_sons_de_coup_rate_critique_et_le_sort_qui_rate() -> void:
	_debut("Coup raté, coup critique, et le sort raté qui ne sonne pas son effet")
	Son.tout_arreter()
	var configuration := ConfigurationPartie.get_active()
	var impact_avant: AudioStream = configuration.son_impact_generique
	var esquive_avant: AudioStream = configuration.son_esquive_generique
	var critique_avant: AudioStream = configuration.son_critique_generique
	var impact_generique := _un_flux(0.2)
	var esquive_generique := _un_flux(0.2)
	var critique_generique := _un_flux(0.2)
	configuration.son_impact_generique = impact_generique
	configuration.son_esquive_generique = esquive_generique
	configuration.son_critique_generique = critique_generique

	var regles: ReglesCombat = GameState.get_regles()
	var attaquant := FicheEntite.new()
	attaquant.nom = "Le frappeur"
	attaquant.pv_max = 20
	attaquant.pv_actuels = 20
	attaquant.bonus_attaque = 40
	attaquant.portee = 1
	attaquant.degats = "1d2"

	# --- 1. UN COUP RATÉ : son de raté générique, et AUCUN impact.
	var rate_vu := false
	for _essai in range(60):
		var cible := FicheEntite.new()
		cible.nom = "L'intouchable"
		cible.pv_max = 50
		cible.pv_actuels = 50
		cible.classe_armure = 999
		Son.oublier_le_dernier_son()
		var rapport := ActionsDeCombat.resoudre_un_coup(regles, attaquant, cible)
		if not bool(rapport["touche"]):
			rate_vu = true
			_egal(Son.get_dernier_son_joue(), esquive_generique, "un coup raté joue son_esquive_generique, et aucun impact")
			break
	_verifier(rate_vu, "l'essai a fini par trouver un coup raté")

	# --- 2. UN COUP CRITIQUE : l'impact ET le son de critique (les dés sont de vrais dés : on cherche un critique
	# parmi plusieurs coups, comme le reste de la suite).
	# ⚠️ ON CHERCHE LES DEUX SANS PARIER SUR L'ORDRE : exiger un coup ordinaire AVANT le premier critique rougissait
	# quand le premier dé sortait un 20 (constaté le 30 déc. 2026). La boucle continue donc jusqu'à avoir vu
	# l'un ET l'autre.
	var critique_vu := false
	var touche_ordinaire_vue := false
	for _essai in range(500):
		if critique_vu and touche_ordinaire_vue:
			break
		var proie := FicheEntite.new()
		proie.nom = "La proie"
		proie.pv_max = 50
		proie.pv_actuels = 50
		proie.classe_armure = -100
		Son.oublier_le_dernier_son()
		var coup := ActionsDeCombat.resoudre_un_coup(regles, attaquant, proie)
		if bool(coup["critique"]):
			critique_vu = true
			_egal(Son.get_dernier_son_joue(), critique_generique, "un coup critique joue son_critique_generique par-dessus l'impact")
		elif bool(coup["touche"]):
			touche_ordinaire_vue = true
			_egal(Son.get_dernier_son_joue(), impact_generique, "un coup qui touche sans être critique ne joue que l'impact")
	_verifier(critique_vu, "l'essai a fini par trouver un coup critique")
	_verifier(touche_ordinaire_vue, "…et des coups ordinaires pour comparer")

	# --- 3. LE SORT QUI RATE NE SONNE PAS SON EFFET : la condition `le_sort_a_porte`.
	_verifier(not ActionsDeCombat.le_sort_a_porte({}), "un rapport vide n'a rien porté")
	_verifier(
		not ActionsDeCombat.le_sort_a_porte({ "valide": true, "par_cible": [] }),
		"un sort valide sans aucune cible n'a rien porté"
	)
	_verifier(
		not ActionsDeCombat.le_sort_a_porte({ "valide": true, "par_cible": [{ "resiste": true }] }),
		"une cible qui résiste n'a rien reçu"
	)
	# Une cible touchée mais aucun chiffre ni phrase (un effet qui ne produit rien) : rien non plus.
	var ligne_muette := {
		"degats": 0, "soins": 0, "perdu": 0, "temporaires": 0, "mort": false, "phrases": [],
		"etats_poses": PackedStringArray(), "resiste": false,
	}
	_verifier(
		not ActionsDeCombat.le_sort_a_porte({
			"valide": true, "par_cible": [{ "resiste": false, "lignes": [ligne_muette] }]
		}),
		"un sort qui ne produit rien ne sonne pas"
	)
	var ligne_degats := ligne_muette.duplicate()
	ligne_degats["degats"] = 7
	_verifier(
		ActionsDeCombat.le_sort_a_porte({
			"valide": true, "par_cible": [{ "resiste": false, "lignes": [ligne_degats] }]
		}),
		"des dégâts reçus : le sort a porté"
	)
	var ligne_soin := ligne_muette.duplicate()
	ligne_soin["soins"] = 4
	_verifier(
		ActionsDeCombat.le_sort_a_porte({
			"valide": true, "par_cible": [{ "resiste": false, "lignes": [ligne_soin] }]
		}),
		"un soin rendu : le sort a porté"
	)
	var ligne_etat := ligne_muette.duplicate()
	ligne_etat["etats_poses"] = PackedStringArray(["poison"])
	_verifier(
		ActionsDeCombat.le_sort_a_porte({
			"valide": true, "par_cible": [{ "resiste": false, "lignes": [ligne_etat] }]
		}),
		"un état posé : le sort a porté"
	)
	_verifier(
		ActionsDeCombat.le_sort_a_porte({ "valide": true, "par_cible": [{ "resiste": false, "etat_pose": true }] }),
		"l'état de la capacité posé : le sort a porté"
	)
	var ligne_parlante := ligne_muette.duplicate()
	ligne_parlante["phrases"] = ["La cible est renforcée !"]
	_verifier(
		ActionsDeCombat.le_sort_a_porte({
			"valide": true, "par_cible": [{ "resiste": false, "lignes": [ligne_parlante] }]
		}),
		"un renfort sans chiffre mais qui dit sa phrase : le sort a porté"
	)

	# --- 4. LE RAPPEL D'IMPACT de `EffetsVisuels.lancer` : sans projectile ni scène d'impact, il est appelé tout de
	# suite (c'est là que le plateau accroche le son d'effet d'une capacité).
	var impact_sonne := [false]
	var pose := EffetsVisuels.lancer(
		self, null, null, Vector2.ZERO, Vector2(64, 0), 1.0, 1.0, false,
		func() -> void: impact_sonne[0] = true
	)
	_egal(pose, null, "sans scène d'impact, rien n'est posé à l'écran")
	_verifier(impact_sonne[0], "…mais le rappel d'impact est appelé : le son d'effet sonne quand même")

	configuration.son_impact_generique = impact_avant
	configuration.son_esquive_generique = esquive_avant
	configuration.son_critique_generique = critique_avant
	_fin("Coup raté, coup critique, et le sort raté qui ne sonne pas son effet")
	Son.tout_arreter()


## ⭐⭐⭐ Demande de l'auteur (30 déc. 2026) : « Les musiques sont elles en mode loop (ville, exploration donjon,
## combat) ? »
##
## Les musiques du projet sont importées SANS boucle (`loop=false` dans leur `.import`). Le portier pose donc la
## boucle à la lecture, pour toute musique de CONTEXTE — elle tourne au-delà de sa durée —, et l'enlève pour une
## musique d'ÉVÉNEMENT, qui doit finir pour rendre la main à la musique de fond (même si le même flux avait été
## bouclé avant).
func test_les_musiques_de_contexte_bouclent_et_pas_les_evenements() -> void:
	_debut("Une musique de contexte boucle ; une musique d'événement joue une fois")
	Son.tout_arreter()
	var fond := _un_flux(0.3)
	_egal(fond.loop_mode, AudioStreamWAV.LOOP_DISABLED, "le flux d'essai part sans boucle, comme les .import du projet")

	Son.jouer_musique(fond, 0.0)
	_egal(fond.loop_mode, AudioStreamWAV.LOOP_FORWARD, "une musique de contexte est mise en boucle à la lecture")
	_egal(fond.loop_begin, 0, "…depuis le début")
	_verifier(fond.loop_end > 0, "…jusqu'à la fin du flux (loop_end=%d, sinon AudioStreamWAV ne boucle pas)" % fond.loop_end)

	# La musique dépasse sa durée (0,3 s) et joue toujours : elle a rebouclé.
	await get_tree().create_timer(0.55).timeout
	_verifier(Son.est_musique_en_lecture(), "la musique de contexte joue toujours après sa durée")
	_verifier(
		Son.get_position_musique() < 0.3,
		"…elle a rebouclé (position %.2f s)" % Son.get_position_musique()
	)

	# L'événement, lui, joue UNE FOIS : sa boucle est retirée, même sur un flux qui venait de boucler.
	var evenement := _un_flux(0.3)
	Son.musique_d_evenement(evenement)
	_egal(evenement.loop_mode, AudioStreamWAV.LOOP_DISABLED, "une musique d'événement joue sans boucle")
	await get_tree().create_timer(0.55).timeout
	_verifier(not Son.est_evenement_en_lecture(), "…et elle s'arrête à sa fin, pour rendre la main à la musique de fond")

	var partage := _un_flux(0.3)
	# Un fondu entre deux flux différents (même de durée nulle) passe par le tween du portier : une frame plus tard.
	Son.jouer_musique(partage, 0.0)
	await get_tree().process_frame
	_egal(partage.loop_mode, AudioStreamWAV.LOOP_FORWARD, "un flux de contexte est bouclé")
	Son.musique_d_evenement(partage)
	_egal(
		partage.loop_mode, AudioStreamWAV.LOOP_DISABLED,
		"le même flux passé en événement est remis hors boucle"
	)
	await get_tree().create_timer(0.55).timeout
	_verifier(not Son.est_evenement_en_lecture(), "l'événement sur ce flux partagé s'arrête bien à sa fin")

	_fin("Une musique de contexte boucle ; une musique d'événement joue une fois")
	Son.tout_arreter()


## ⭐⭐⭐ Bug signalé par l'auteur (30 déc. 2026) : « Quand on ouvre un menu avec sélection de choix, la musique
## s'arrête. »
##
## Ouvrir un `ConfirmationDialog`, un `PopupMenu`… envoie `WM_WINDOW_FOCUS_OUT` à la fenêtre principale alors que
## l'APPLICATION a toujours le focus : `Son` mettait la musique en pause à chaque menu, et elle n'en revenait
## jamais (à la fermeture, un lecteur gelé par `stream_paused` ne répond plus `playing`, la reprise ne le
## touchait donc pas). Seul `APPLICATION_FOCUS_OUT/IN` (alt-tab, un clic dans une autre application) gèle la
## musique — et elle reprend au retour.
func test_la_musique_ne_se_met_en_pause_que_si_l_application_perd_le_focus() -> void:
	_debut("La musique ne se met en pause que si l'application perd le focus")
	Son.tout_arreter()
	var fond := _un_flux(3.0)
	Son.jouer_musique(fond, 0.0)
	_verifier(Son.est_musique_en_lecture(), "la musique joue")
	_verifier(not Son.est_musique_en_pause(), "…et n'est pas gelée")

	# OUVRIR UN MENU (un dialogue de choix, un menu déroulant) : la fenêtre principale reçoit WM_WINDOW_FOCUS_OUT,
	# mais l'application garde le focus — la musique ne doit pas bouger.
	Son._notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_verifier(not Son.est_musique_en_pause(), "un menu ouvert ne met PAS la musique en pause")
	_verifier(Son.est_musique_en_lecture(), "…elle joue toujours pendant le menu")
	Son._notification(NOTIFICATION_WM_WINDOW_FOCUS_IN)
	_verifier(not Son.est_musique_en_pause(), "…et fermer le menu ne la touche pas non plus")
	_verifier(Son.est_musique_en_lecture(), "…elle joue toujours après le menu")

	# L'APPLICATION perd le focus (alt-tab) : là, la musique se gèle.
	Son._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_verifier(Son.est_musique_en_pause(), "application en arrière-plan : la musique est gelée")
	_egal(Son.get_musique_voulue(), fond, "…sans être oubliée")

	# Un menu qui s'ouvre et se ferme pendant que l'application est en arrière-plan ne la relance pas.
	Son._notification(NOTIFICATION_WM_WINDOW_FOCUS_IN)
	_verifier(Son.est_musique_en_pause(), "un menu refermé en arrière-plan ne relance pas la musique")

	# L'application revient : la musique reprend à la même place — c'est CE retour qui ne marchait pas.
	Son._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_verifier(not Son.est_musique_en_pause(), "au retour de l'application, la musique reprend")
	_verifier(Son.est_musique_en_lecture(), "…et elle joue de nouveau")

	_fin("La musique ne se met en pause que si l'application perd le focus")
	Son.tout_arreter()


## ⭐⭐⭐ Demande de l'auteur (30 déc. 2026) : « Quand on dort à la taverne le son se joue par-dessus mais on
## l'entend peu. C'est possible de réduire le fond de la musique quand le son se joue. »
##
## `Son.jouer_son_sur_la_musique` joue le son et baisse la musique de fond à `SON_VOLUME_SOUS_UN_SON_DB` en fondu ;
## quand le son a fini, la musique remonte à son niveau d'avant. Sans musique (ou pendant un événement qui l'a déjà
## fait taire), le son joue simplement.
func test_la_musique_baisse_sous_un_son_puis_remonte() -> void:
	_debut("La musique baisse sous un son posé par-dessus, puis remonte à sa fin")
	Son.tout_arreter()
	var fond := _un_flux(3.0, true)
	var duree_son: float = GameConstants.SON_FONDU_BAISSE_SECONDES + 0.4
	var son := _un_flux(duree_son)
	Son.jouer_musique(fond, 0.0)

	var lecteur := Son.jouer_son_sur_la_musique(son)
	_verifier(lecteur != null, "le son est joué sur un lecteur du pool")
	_egal(Son.get_dernier_son_joue(), son, "…c'est bien ce son-là")

	# La baisse s'est faite, le son joue encore : la musique est descendue au niveau prévu.
	await get_tree().create_timer(GameConstants.SON_FONDU_BAISSE_SECONDES + 0.15).timeout
	_verifier(lecteur != null and lecteur.playing, "le son joue toujours pendant la baisse")
	_verifier(
		Son.get_volume_musique_db() <= GameConstants.SON_VOLUME_SOUS_UN_SON_DB + 1.0,
		"la musique de fond est descendue sous le son (%.1f dB, attendu %.1f dB)" % [
			Son.get_volume_musique_db(), GameConstants.SON_VOLUME_SOUS_UN_SON_DB
		]
	)
	_verifier(Son.est_musique_en_lecture(), "…et elle joue toujours")

	# Le son finit, la baisse se défait en fondu : la musique remonte à son niveau d'avant.
	var reste: float = maxf(0.1, duree_son - (GameConstants.SON_FONDU_BAISSE_SECONDES + 0.15)) \
		+ GameConstants.SON_FONDU_BAISSE_SECONDES + 0.35
	await get_tree().create_timer(reste).timeout
	_verifier(Son.est_musique_en_lecture(), "la musique de fond joue toujours après le son")
	_verifier(
		Son.get_volume_musique_db() > -1.0,
		"la musique de fond est remontée à son niveau (%.1f dB)" % Son.get_volume_musique_db()
	)

	# Sans musique en cours : le son joue quand même, sans rien casser. Sans flux : rien.
	Son.tout_arreter()
	var seul := Son.jouer_son_sur_la_musique(_un_flux(0.2))
	_verifier(seul != null, "sans musique en cours, le son joue simplement")
	_egal(Son.jouer_son_sur_la_musique(null), null, "sans flux, rien n'est joué")

	_fin("La musique baisse sous un son posé par-dessus, puis remonte à sa fin")
	Son.tout_arreter()


## ⭐⭐⭐ Demande de l'auteur (30 déc. 2026) : « Sur la carte un site arrête la musique et ne joue pas la sienne.
## Normalement la musique devrait se mettre en pause, on joue la musique du site évènement puis une fois
## l'événement terminé, on reprend la musique de zone. »
##
## La carte est montée pour de vrai (comme dans `test_points_d_interet`) : elle demande sa musique de zone à
## l'ouverture (`FicheRegion.musique`) ; quand l'événement d'un point d'intérêt se résout, le son de RÉUSSITE de la
## fiche (`FicheSite.musique_reussite`) joue UNE FOIS par-dessus la musique de zone, baissée en fondu, puis la
## musique de zone revient (et elle boucle). Un site sans son de réussite ni générique ne touche à rien : la zone
## continue.
func test_la_musique_d_un_site_evenement_joue_puis_la_carte_reprend() -> void:
	_debut("La carte : la musique d'un site événement joue une fois, puis la musique de zone revient")
	Son.tout_arreter()
	# ⚠️ Les génériques de repli de la carte sont une DONNÉE que l'auteur remplit : l'essai les neutralise le
	# temps de vérifier que « sans musique du site et sans générique, rien ne joue », et les rend à la fin.
	var configuration := ConfigurationPartie.get_active()
	var site_generique_avant: AudioStream = configuration.son_site_generique
	configuration.son_site_generique = null
	# ⚠️ Les chemins d'écriture d'un essai (règle du projet) : la carte lit et pose `GameState.region`.
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://regions_test"

	var membre := FicheEntite.new()
	membre.nom = "Témoin"
	membre.pv_max = 20
	membre.pv_actuels = 20
	var equipe := GameState.creer_equipe("Les Tests")
	GameState.ajouter_membre(equipe, membre)
	GameState.definir_equipe_active(equipe)

	var fond := _un_flux(3.0)
	var duree_evenement: float = GameConstants.SON_FONDU_EVENEMENT_SECONDES + 0.4
	var evenement := _un_flux(duree_evenement)
	var region := FicheRegion.new()
	region.id = "region_d_essai"
	region.musique = fond
	GameState.region = region

	var carte: Node = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	_egal(Son.get_musique_jouee(), fond, "la carte joue la musique de sa région à l'ouverture")
	_egal(fond.loop_mode, AudioStreamWAV.LOOP_FORWARD, "…et elle boucle")

	# Un site événement avec son son de RÉUSSITE (`FicheSite.musique_reussite`) : on le résout comme la carte le fait.
	var site := FicheSite.new()
	site.id = "site_evenement_essai"
	site.type = GameConstants.TYPE_SITE.SITE
	site.musique_reussite = evenement
	carte.call("_resoudre_le_point_d_interet", site)
	_verifier(Son.est_evenement_en_lecture(), "la réussite de l'événement du site joue son son de réussite")
	_egal(Son.get_musique_voulue(), fond, "…pendant que la musique de zone reste la musique demandée")

	# La baisse s'est faite, l'événement joue encore : la musique de zone est descendue.
	await get_tree().create_timer(GameConstants.SON_FONDU_EVENEMENT_SECONDES + 0.15).timeout
	_verifier(Son.est_evenement_en_lecture(), "la musique du site joue toujours pendant la baisse")
	_verifier(
		Son.get_volume_musique_db() < -1.0,
		"la musique de zone a baissé sous l'événement (%.1f dB)" % Son.get_volume_musique_db()
	)

	# L'événement finit : la musique de zone remonte, et elle joue toujours.
	var reste: float = maxf(0.2, duree_evenement - GameConstants.SON_FONDU_EVENEMENT_SECONDES) \
		+ GameConstants.SON_FONDU_EVENEMENT_SECONDES + 0.4
	await get_tree().create_timer(reste).timeout
	_verifier(not Son.est_evenement_en_lecture(), "la musique du site est terminée")
	_verifier(Son.est_musique_en_lecture(), "la musique de zone a repris")
	_verifier(
		Son.get_volume_musique_db() > -1.0,
		"…à son volume normal (%.1f dB)" % Son.get_volume_musique_db()
	)

	# Un site sans son de réussite : la musique de zone continue, rien ne s'arrête.
	var muet := FicheSite.new()
	muet.id = "site_muet_essai"
	muet.type = GameConstants.TYPE_SITE.SITE
	carte.call("_resoudre_le_point_d_interet", muet)
	_verifier(not Son.est_evenement_en_lecture(), "un site sans son de réussite ne fait jouer aucun événement")
	_egal(Son.get_musique_voulue(), fond, "…et laisse la musique de zone demandée")
	_verifier(Son.est_musique_en_lecture(), "…qui joue toujours")

	# ⚠️ PAS DE REPLI GÉNÉRIQUE À LA RÉUSSITE (auteur, 30 déc. 2026) : même avec `son_site_generique` configuré, un
	# site sans son de réussite ne joue rien ici — le générique est le son de l'ARRIVÉE sur le lieu.
	var generique_de_site := _un_flux(GameConstants.SON_FONDU_EVENEMENT_SECONDES + 0.4)
	configuration.son_site_generique = generique_de_site
	carte.call("_resoudre_le_point_d_interet", muet)
	_verifier(
		not Son.est_evenement_en_lecture(),
		"un site sans son de réussite ne joue rien, même avec un générique configuré"
	)
	_egal(Son.get_musique_voulue(), fond, "…et la musique de zone reste demandée")

	configuration.son_site_generique = site_generique_avant
	carte.queue_free()
	await get_tree().process_frame
	GameState.region = null
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	Options.chemin = Options.CHEMIN_DEFAUT
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	GameState.reinitialiser_partie()
	_fin("La carte : la musique d'un site événement joue une fois, puis la musique de zone revient")
	Son.tout_arreter()


## ⭐⭐⭐ Demande de l'auteur (30 déc. 2026) : « La musique enregistrée sur un site (autre qu'une ville) doit se
## jouer à l'arrivée sur le site immédiatement, comme un événement. »
##
## `Son.musique_de_site_a_l_arrivee` : la musique du site (`FicheSite.musique`), sinon le générique
## `son_site_generique`, joue une fois par-dessus la musique de zone dès l'arrivée sur la carte — jamais pour une
## ville. La carte l'appelle dans `_arriver_a_destination`.
## ⚠️ L'ÉVÉNEMENT DE RÉUSSITE EST À PART DE L'ARRIVÉE (auteur, 30 déc. 2026) : ni `FicheSite.musique_reussite`
## ni `evenement_reussite.musique` ne jouent ici — ils jouent quand l'événement se résout.
func test_la_musique_d_un_site_joue_des_l_arrivee() -> void:
	_debut("La carte : la musique d'un site joue dès l'arrivée, jamais pour une ville")
	Son.tout_arreter()
	var configuration := ConfigurationPartie.get_active()
	var site_generique_avant: AudioStream = configuration.son_site_generique
	configuration.son_site_generique = _un_flux(0.2)

	var propre := _un_flux(GameConstants.SON_FONDU_EVENEMENT_SECONDES + 0.4)
	var musique_reussite := _un_flux(GameConstants.SON_FONDU_EVENEMENT_SECONDES + 0.4)

	# --- DIRECTEMENT PAR LA PORTE : ce que chaque sorte de site donne à l'arrivée.
	var site := FicheSite.new()
	site.type = GameConstants.TYPE_SITE.SITE
	site.musique = propre
	Son.tout_arreter()
	Son.musique_de_site_a_l_arrivee(site)
	_verifier(Son.est_evenement_en_lecture(), "un site avec musique joue sa musique dès l'arrivée")
	_egal(Son.get_evenement_joue(), propre, "…c'est celle de sa fiche")

	# ⚠️ L'ÉVÉNEMENT DE RÉUSSITE EST À PART DE L'ARRIVÉE : même avec un son de réussite sur la fiche et une
	# musique sur l'événement de réussite, c'est la musique du SITE qui joue à l'arrivée.
	site.musique_reussite = musique_reussite
	site.evenement_reussite = EvenementVoyage.new()
	site.evenement_reussite.musique = musique_reussite
	Son.tout_arreter()
	Son.musique_de_site_a_l_arrivee(site)
	_egal(
		Son.get_evenement_joue(), propre,
		"à l'arrivée, c'est la musique du SITE qui joue — pas celle de la réussite"
	)
	site.evenement_reussite = null
	site.musique_reussite = null

	# Une ville : RIEN, jamais — sa musique est celle de son écran.
	var ville := FicheSite.new()
	ville.type = GameConstants.TYPE_SITE.TOWN
	ville.musique = propre
	Son.tout_arreter()
	Son.musique_de_site_a_l_arrivee(ville)
	_verifier(not Son.est_evenement_en_lecture(), "une ville ne joue pas de musique d'événement à l'arrivée")

	# Un site SANS musique : le repli `son_site_generique` prend le relais, comme pour l'événement du site.
	var muet := FicheSite.new()
	muet.type = GameConstants.TYPE_SITE.SITE
	Son.tout_arreter()
	Son.musique_de_site_a_l_arrivee(muet)
	_egal(
		Son.get_evenement_joue(), configuration.son_site_generique,
		"un site sans musique joue son_site_generique à l'arrivée"
	)
	# Sans générique configuré non plus : rien.
	var generique_de_site: AudioStream = configuration.son_site_generique
	configuration.son_site_generique = null
	Son.tout_arreter()
	Son.musique_de_site_a_l_arrivee(muet)
	_verifier(
		not Son.est_evenement_en_lecture(),
		"un site sans musique et sans générique configuré ne joue rien à l'arrivée"
	)
	configuration.son_site_generique = generique_de_site
	Son.musique_de_site_a_l_arrivee(null)
	_verifier(not Son.est_evenement_en_lecture(), "sans site, rien")

	# --- PAR LA CARTE : `_arriver_a_destination` la demande pour un site non-ville… et pas pour une ville.
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://regions_test"
	var membre := FicheEntite.new()
	membre.nom = "Témoin"
	membre.pv_max = 20
	membre.pv_actuels = 20
	var equipe := GameState.creer_equipe("Les Tests")
	GameState.ajouter_membre(equipe, membre)
	GameState.definir_equipe_active(equipe)
	var fond := _un_flux(3.0)
	var region := FicheRegion.new()
	region.id = "region_d_essai"
	region.musique = fond
	GameState.region = region

	var carte: Node = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	_egal(Son.get_musique_jouee(), fond, "la carte joue la musique de sa région à l'ouverture")

	Son.tout_arreter()
	Son.jouer_musique(fond, 0.0)
	carte.set("_voyage_destination", site)
	var logs: Array[String] = []
	carte.call("_arriver_a_destination", logs)
	_verifier(Son.est_evenement_en_lecture(), "arriver sur un site joue sa musique immédiatement")
	_egal(Son.get_evenement_joue(), propre, "…c'est celle du site")
	_egal(Son.get_musique_voulue(), fond, "…pendant que la musique de zone reste demandée")

	Son.tout_arreter()
	Son.jouer_musique(fond, 0.0)
	carte.set("_voyage_destination", ville)
	var logs_ville: Array[String] = []
	carte.call("_arriver_a_destination", logs_ville)
	_verifier(not Son.est_evenement_en_lecture(), "arriver dans une ville ne joue aucune musique d'événement")

	carte.queue_free()
	await get_tree().process_frame
	configuration.son_site_generique = site_generique_avant
	GameState.region = null
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	Options.chemin = Options.CHEMIN_DEFAUT
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	GameState.reinitialiser_partie()
	_fin("La carte : la musique d'un site joue dès l'arrivée, jamais pour une ville")
	Son.tout_arreter()


## ⭐⭐⭐ Demande de l'auteur (30 déc. 2026) : « après un combat oui je veux également jouer la musique de réussite
## du site au moment de la récompense ».
##
## Un lieu dont la résolution est un COMBAT ne joue rien au moment où le combat est proposé (le combat a sa propre
## musique) ; au retour sur la carte, une fois le combat GAGNÉ, `worldmap._livrer_le_butin_attendu` verse la
## récompense et joue la même porte de réussite que l'épreuve (`Son.musique_d_evenement_de_site`) :
## `evenement_reussite.musique` d'abord, sinon `FicheSite.musique_reussite`. Une fuite ou une défaite ne
## consomme rien et ne joue rien.
func test_la_musique_de_reussite_joue_apres_un_combat_gagne() -> void:
	_debut("La carte : la musique de réussite du site joue quand le butin est livré après un combat gagné")
	Son.tout_arreter()
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://regions_test"
	var membre := FicheEntite.new()
	membre.nom = "Témoin"
	membre.pv_max = 20
	membre.pv_actuels = 20
	var equipe := GameState.creer_equipe("Les Tests")
	GameState.ajouter_membre(equipe, membre)
	GameState.definir_equipe_active(equipe)
	var region := FicheRegion.new()
	region.id = "region_essai"
	region.musique = _un_flux(3.0)
	GameState.region = region

	# ⚠️ UN LIEU DU CATALOGUE PAR SA PROPRIÉTÉ (le premier point d'intérêt), jamais par son identifiant :
	# `_livrer_le_butin_attendu` lit `DefinitionsSites.get_site(id)`. Sa musique de réussite est posée en mémoire
	# le temps de l'essai, puis rendue.
	var temoin: FicheSite = null
	for site in DefinitionsSites.get_tous():
		if site.est_un_point_d_interet():
			temoin = site
			break
	_verifier(temoin != null, "Le catalogue porte au moins un point d'intérêt (sinon l'essai ne mesure rien)")
	if temoin == null:
		GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
		GameState.slot_actuel = GameState.SLOT_AUCUN
		Options.chemin = Options.CHEMIN_DEFAUT
		DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
		GameState.reinitialiser_partie()
		_fin("La carte : la musique de réussite du site joue quand le butin est livré après un combat gagné")
		return
	_verifier(
		DefinitionsSites.get_site(temoin.id) == temoin,
		"Le catalogue rend la même instance (l'essai pose sa musique en mémoire)"
	)
	var reussite_avant: AudioStream = temoin.musique_reussite
	var musique_du_lieu := _un_flux(GameConstants.SON_FONDU_EVENEMENT_SECONDES + 0.4)
	temoin.musique_reussite = musique_du_lieu
	# La musique de l'événement de réussite passe devant `musique_reussite` : c'est celle-là qu'on attend si ce
	# lieu-là en déclare une.
	var attendu: AudioStream = musique_du_lieu
	if temoin.evenement_reussite != null and temoin.evenement_reussite.musique != null:
		attendu = temoin.evenement_reussite.musique

	# --- 1. LE COMBAT EST PERDU (ou fui) : rien n'est livré, aucune musique de réussite ne joue.
	GameState.butin_en_attente = temoin.id
	GameState.dernier_combat_gagne = false
	Son.tout_arreter()
	var carte_perdue: Node = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte_perdue)
	_verifier(
		not Son.est_evenement_en_lecture(),
		"Perdre le combat ne joue AUCUNE musique de réussite du site"
	)
	carte_perdue.queue_free()
	await get_tree().process_frame

	# --- 2. LE COMBAT EST GAGNÉ : au retour, le butin est versé et la musique de réussite joue.
	GameState.butin_en_attente = temoin.id
	GameState.dernier_combat_gagne = true
	Son.tout_arreter()
	var carte_gagnee: Node = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte_gagnee)
	_egal(
		Son.get_evenement_joue(), attendu,
		"Après un combat GAGNÉ, la musique de réussite du site joue quand la récompense est versée"
	)
	_egal(
		Son.get_musique_voulue(), region.musique,
		"…par-dessus la musique de zone, qui reste la musique demandée"
	)
	carte_gagnee.queue_free()
	await get_tree().process_frame

	temoin.musique_reussite = reussite_avant
	GameState.region = null
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	Options.chemin = Options.CHEMIN_DEFAUT
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	GameState.reinitialiser_partie()
	_fin("La carte : la musique de réussite du site joue quand le butin est livré après un combat gagné")
	Son.tout_arreter()


## ⭐⭐⭐ Bug signalé par l'auteur (30 déc. 2026) : « le son Event-minor se joue toujours même quand il n'y a
## aucun évènement mineur » — sur une route calme, l'étape affichait « La route est calme. » et le son jouait
## quand même.
##
## Cause : `Voyage.tirer_evenement_de_route_calme` pose l'identifiant de l'événement tiré AVANT le jet de
## compétence ; un jet raté (ou personne pour tenter) laisse `reussi = false` sans aucun récit, mais la carte ne
## regardait que l'identifiant. Le son ne joue donc plus que si `reussi` est vrai.
##
## ⚠️ Le catalogue des événements mineurs est un dossier que la partie CHOISIT (`dossier_evenements_voyage`) :
## l'essai fabrique le sien dans un dossier de test — aucun fichier de l'auteur n'est lu. Le hasard ne décide de
## rien : en d20, un DD de 999 échoue toujours et un DD de 0 réussit toujours.
func test_l_evenement_mineur_ne_sonne_que_s_il_a_reussi() -> void:
	_debut("La carte : le son d'un événement mineur ne joue que si l'événement a réussi")
	Son.tout_arreter()
	var configuration := ConfigurationPartie.get_active()
	var mineur_avant: AudioStream = configuration.son_evenement_mineur_generique
	var dossier_avant: String = configuration.dossier_evenements_voyage
	var dossier_essai: String = DOSSIER_ESSAI.path_join("evenements_minor")
	var sous_dossier: String = dossier_essai.path_join(EvenementsVoyage.SOUS_DOSSIER_MINEURS)
	DirAccess.make_dir_recursive_absolute(sous_dossier)
	var chemin: String = sous_dossier.path_join("ev_minor_essai.tres")
	var competences := Competences.get_ids()
	_verifier(not competences.is_empty(), "Le catalogue propose au moins une compétence pour l'épreuve")
	if competences.is_empty():
		_fin("La carte : le son d'un événement mineur ne joue que si l'événement a réussi")
		return
	var evenement := EvenementVoyage.new()
	evenement.id = "ev_minor_essai"
	evenement.nom = "L'épreuve de l'essai"
	evenement.competences.append(competences[0])
	evenement.dd = 999
	_egal(ResourceSaver.save(evenement, chemin), OK, "L'événement mineur d'essai est écrit dans le dossier de test")
	configuration.son_evenement_mineur_generique = _un_flux(0.2)
	configuration.dossier_evenements_voyage = dossier_essai
	EvenementsVoyage.vider_le_cache()
	_egal(EvenementsVoyage.get_mineurs().size(), 1, "Le catalogue d'essai a un événement mineur")

	# La carte, un trajet en cours, une région qui ne déclenche AUCUN événement majeur : la route calme est jugée.
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	GameState.slot_actuel = 8
	Options.chemin = "user://sauvegardes_test/options_test.cfg"
	DefinitionsRegions.dossier_regions = "user://regions_test"
	var membre := FicheEntite.new()
	membre.nom = "Témoin"
	membre.pv_max = 20
	membre.pv_actuels = 20
	var equipe := GameState.creer_equipe("Les Tests")
	GameState.ajouter_membre(equipe, membre)
	GameState.definir_equipe_active(equipe)
	var region := FicheRegion.new()
	region.id = "region_essai"
	region.chance_evenement_par_heure = 0.0
	# ⭐ La chance de NUIT est ABSOLUE depuis le 8 jan. 2027 (plus de multiplicateur) : à zéro elle aussi, sinon
	# un essai lancé de nuit tirerait vraiment un événement et le son partirait pour une autre raison.
	region.chance_evenement_par_heure_nuit = 0.0
	GameState.region = region
	var destination := FicheSite.new()
	destination.id = "destination_essai"
	destination.type = GameConstants.TYPE_SITE.SITE

	var carte: Node = (load(GameConstants.WORLDMAP) as PackedScene).instantiate()
	add_child(carte)
	equipe.voyage_depart = "depart_essai"
	equipe.voyage_arrivee = "arrivee_essai"
	equipe.voyage_distance_totale = 1000.0
	equipe.voyage_distance_parcourue = 0.0
	carte.set("_voyage_destination", destination)
	carte.set("_voyage_heures_restantes", 10.0)
	# ⭐⭐⭐ Le déplacement est FLUIDE depuis le 8 jan. 2027 : ce qui juge les événements d'une portion de marche,
	# c'est la clôture du créneau (worldmap._clore_le_creneau), sur les heures de marche accumulées
	# (`_heures_du_creneau`) — l'ancien `_faire_une_etape` n'existe plus.
	var creneau := minf(region.get_heures_par_creneau(false), 10.0)

	# --- 1. LE JET RATE (DD 999) : la route reste calme, et le son d'un événement mineur ne DOIT PAS jouer.
	Son.tout_arreter()
	carte.set("_heures_du_creneau", creneau)
	carte.call("_clore_le_creneau", true)
	_verifier(
		not Son.est_evenement_en_lecture(),
		"Un événement mineur RATÉ ne joue aucun son (la route est calme)"
	)
	_egal(Son.get_evenement_joue(), null, "…aucun flux d'événement n'a été demandé")

	# --- 2. LE JET REUSSIT (DD 0) : l'événement est vécu, sa musique courte (ici le générique) joue.
	evenement.dd = 0
	ResourceSaver.save(evenement, chemin)
	EvenementsVoyage.vider_le_cache()
	Son.tout_arreter()
	equipe.voyage_distance_parcourue = 0.0
	carte.set("_voyage_heures_restantes", 10.0)
	carte.set("_heures_du_creneau", creneau)
	carte.call("_clore_le_creneau", true)
	_egal(
		Son.get_evenement_joue(), configuration.son_evenement_mineur_generique,
		"Un événement mineur RÉUSSI joue la musique des événements mineurs"
	)

	carte.queue_free()
	await get_tree().process_frame
	configuration.dossier_evenements_voyage = dossier_avant
	EvenementsVoyage.vider_le_cache()
	configuration.son_evenement_mineur_generique = mineur_avant
	var dossier := DirAccess.open(sous_dossier)
	if dossier != null:
		for fichier in dossier.get_files():
			DirAccess.remove_absolute(sous_dossier.path_join(fichier))
	DirAccess.remove_absolute(sous_dossier)
	DirAccess.remove_absolute(dossier_essai)
	GameState.region = null
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	GameState.slot_actuel = GameState.SLOT_AUCUN
	Options.chemin = Options.CHEMIN_DEFAUT
	DefinitionsRegions.dossier_regions = DefinitionsRegions.DOSSIER_REGIONS
	GameState.reinitialiser_partie()
	_fin("La carte : le son d'un événement mineur ne joue que si l'événement a réussi")
	Son.tout_arreter()


## ⭐⭐⭐ Demande de l'auteur (30 déc. 2026) : « Pour ce qui est générique dans la configuration ajoute pour les
## replis : site_generic (pour les sites en exploration, pas pour les villes), event_major_generic (pour un
## évènement majeur), event_minor_generic (un petit son pour les évènements mineurs) ».
##
## Le repli appartient à `Son` : chacun cède devant la musique de la fiche, et ne joue JAMAIS pour ce qui n'est
## pas son cas (une ville ou un donjon ne prennent pas `son_site_generique`). Sans générique configuré, rien.
func test_les_replis_generiques_de_la_carte() -> void:
	_debut("Les replis génériques de la carte : site en exploration, événement majeur, événement mineur")
	Son.tout_arreter()
	var configuration := ConfigurationPartie.get_active()
	var site_avant: AudioStream = configuration.son_site_generique
	var majeur_avant: AudioStream = configuration.son_evenement_majeur_generique
	var mineur_avant: AudioStream = configuration.son_evenement_mineur_generique
	var generique_site := _un_flux(0.2)
	var generique_majeur := _un_flux(0.2)
	var generique_mineur := _un_flux(0.2)
	configuration.son_site_generique = generique_site
	configuration.son_evenement_majeur_generique = generique_majeur
	configuration.son_evenement_mineur_generique = generique_mineur
	var propre := _un_flux(0.2)

	# --- SITE EN EXPLORATION (point d'intérêt) À LA RÉUSSITE : son son de réussite (`musique_reussite`), sinon RIEN
	# — pas de repli générique (auteur, 30 déc. 2026 : « pour la réussite ou l'échec, s'il n'y a pas de musique
	# n'utilise pas de repli »). La musique du SITE (`FicheSite.musique`) est celle de l'ARRIVÉE : elle ne rejoue
	# pas ici ; `son_site_generique` est le repli de l'ARRIVÉE, pas celui de la résolution.
	var site := FicheSite.new()
	site.id = "site_essai"
	site.type = GameConstants.TYPE_SITE.SITE
	Son.tout_arreter()
	Son.musique_d_evenement_de_site(site)
	_verifier(
		not Son.est_evenement_en_lecture() and Son.get_evenement_joue() == null,
		"un site sans son de réussite ne joue RIEN (pas de repli générique)"
	)
	site.musique = propre
	Son.musique_d_evenement_de_site(site)
	_verifier(
		not Son.est_evenement_en_lecture(),
		"la musique du site (celle de l'arrivée) n'est pas rejouée à la résolution"
	)
	site.musique_reussite = propre
	Son.musique_d_evenement_de_site(site)
	_egal(
		Son.get_evenement_joue(), propre,
		"…c'est le son de réussite (`musique_reussite`) qui joue"
	)
	# La musique de l'événement de RÉUSSITE passe avant `musique_reussite` (voir `FicheSite.evenement_reussite`).
	var avec_reussite := FicheSite.new()
	avec_reussite.id = "site_reussite_essai"
	avec_reussite.type = GameConstants.TYPE_SITE.SITE
	avec_reussite.musique_reussite = propre
	avec_reussite.evenement_reussite = EvenementVoyage.new()
	var musique_reussite := _un_flux(0.2)
	avec_reussite.evenement_reussite.musique = musique_reussite
	Son.musique_d_evenement_de_site(avec_reussite)
	_egal(
		Son.get_evenement_joue(), musique_reussite,
		"la musique de l'événement de réussite l'emporte sur `musique_reussite`"
	)
	avec_reussite.evenement_reussite.musique = null
	Son.musique_d_evenement_de_site(avec_reussite)
	_egal(Son.get_evenement_joue(), propre, "…sans elle, c'est `musique_reussite` qui revient")

	# --- PAS POUR LES VILLES NI LES DONJONS : le générique de site n'est pas pour eux.
	Son.tout_arreter()
	var ville := FicheSite.new()
	ville.type = GameConstants.TYPE_SITE.TOWN
	Son.musique_d_evenement_de_site(ville)
	_verifier(not Son.est_evenement_en_lecture(), "une ville ne joue jamais son_site_generique")
	Son.musique_d_evenement_d_echec_de_site(ville)
	_verifier(not Son.est_evenement_en_lecture(), "…pas même à l'échec d'une épreuve")
	var donjon := FicheSite.new()
	donjon.type = GameConstants.TYPE_SITE.DONJON
	Son.musique_d_evenement_de_site(donjon)
	_verifier(not Son.est_evenement_en_lecture(), "un donjon non plus")

	# --- ÉCHEC D'UNE ÉPREUVE DE SITE : la musique de l'événement d'échec, sinon `musique_echec`, sinon RIEN (pas de
	# repli générique, comme pour la réussite).
	var echec := FicheSite.new()
	echec.id = "echec_essai"
	echec.type = GameConstants.TYPE_SITE.SITE
	echec.evenement_echec = EvenementVoyage.new()
	Son.tout_arreter()
	Son.musique_d_evenement_d_echec_de_site(echec)
	_verifier(
		not Son.est_evenement_en_lecture() and Son.get_evenement_joue() == null,
		"un échec de site sans son d'échec ne joue RIEN (pas de repli générique)"
	)
	var musique_d_echec := _un_flux(0.2)
	echec.evenement_echec.musique = musique_d_echec
	Son.musique_d_evenement_d_echec_de_site(echec)
	_egal(Son.get_evenement_joue(), musique_d_echec, "la musique de l'événement d'échec joue")
	echec.evenement_echec.musique = null
	echec.musique = propre
	# Le flux d'essai précédent (0,2 s) joue encore : on l'arrête pour que « rien ne joue » veuille dire quelque chose.
	Son.tout_arreter()
	Son.musique_d_evenement_d_echec_de_site(echec)
	_verifier(
		not Son.est_evenement_en_lecture(),
		"la musique du site n'est pas un son d'échec"
	)
	echec.musique_echec = propre
	Son.musique_d_evenement_d_echec_de_site(echec)
	_egal(Son.get_evenement_joue(), propre, "…c'est le son d'échec (`musique_echec`) qui joue")

	# --- ÉVÉNEMENT MAJEUR : sa musique, sinon son_evenement_majeur_generique.
	Son.tout_arreter()
	var majeur := EvenementVoyage.new()
	Son.musique_d_evenement_majeur(majeur)
	_egal(
		Son.get_evenement_joue(), generique_majeur,
		"un événement majeur sans musique joue son_evenement_majeur_generique"
	)
	majeur.musique = propre
	Son.musique_d_evenement_majeur(majeur)
	_egal(Son.get_evenement_joue(), propre, "…et sa propre musique l'emporte")

	# --- ÉVÉNEMENT MINEUR (route calme) : sa musique, sinon son_evenement_mineur_generique.
	Son.tout_arreter()
	var mineur := EvenementVoyage.new()
	Son.musique_d_evenement_mineur(mineur)
	_egal(
		Son.get_evenement_joue(), generique_mineur,
		"un événement mineur sans musique joue son_evenement_mineur_generique"
	)
	mineur.musique = propre
	Son.musique_d_evenement_mineur(mineur)
	_egal(Son.get_evenement_joue(), propre, "…et sa propre musique l'emporte")

	# --- SANS GÉNÉRIQUE CONFIGURÉ : rien n'est joué.
	configuration.son_site_generique = null
	configuration.son_evenement_majeur_generique = null
	configuration.son_evenement_mineur_generique = null
	Son.tout_arreter()
	var nu := FicheSite.new()
	nu.type = GameConstants.TYPE_SITE.SITE
	Son.musique_d_evenement_de_site(nu)
	_verifier(not Son.est_evenement_en_lecture(), "sans générique configuré, un site d'exploration ne joue rien")
	Son.musique_d_evenement_majeur(EvenementVoyage.new())
	_verifier(not Son.est_evenement_en_lecture(), "sans générique configuré, un événement majeur ne joue rien")
	Son.musique_d_evenement_mineur(EvenementVoyage.new())
	_verifier(not Son.est_evenement_en_lecture(), "sans générique configuré, un événement mineur ne joue rien")

	configuration.son_site_generique = site_avant
	configuration.son_evenement_majeur_generique = majeur_avant
	configuration.son_evenement_mineur_generique = mineur_avant
	_fin("Les replis génériques de la carte : site en exploration, événement majeur, événement mineur")
	Son.tout_arreter()


## ==============================================================================
## 8. LES REPLIS GÉNÉRIQUES DU DONJON : PORTE, VERROU, PIÈGE
## ==============================================================================

## Demande de l'auteur (31 déc. 2026) : « Je veux en profiter également pour installer dans les replis
## génériques : porte_generic, verrouille_generic et piege_generic ». Chacun cède devant la fiche :
##   • la PORTE : son du placeable (`son_usage`), sinon celui de l'étage (`DonjonEtage.son_porte`), sinon
##     `son_porte_generique` ;
##   • le VERROU : celui du placeable (`son_verrouille`), sinon `son_verrouille_generique` ;
##   • le PIÈGE : celui du placeable (`son_piege`), sinon celui de la fiche (`FichePiege.son`), sinon
##     `son_piege_generique`. Sans aucune donnée : rien.
func test_les_replis_generiques_des_portes_des_verrous_et_des_pieges() -> void:
	_debut("Les replis génériques du donjon : porte, verrou, piège")
	Son.tout_arreter()
	var configuration := ConfigurationPartie.get_active()
	var porte_avant: AudioStream = configuration.son_porte_generique
	var verrou_avant: AudioStream = configuration.son_verrouille_generique
	var piege_avant: AudioStream = configuration.son_piege_generique
	var generique_porte := _un_flux(0.2)
	var generique_verrou := _un_flux(0.2)
	var generique_piege := _un_flux(0.2)
	var propre := _un_flux(0.2)
	var du_placeable := _un_flux(0.2)
	configuration.son_porte_generique = generique_porte
	configuration.son_verrouille_generique = generique_verrou
	configuration.son_piege_generique = generique_piege

	# --- LA PORTE FRANCHIE ---
	Son.oublier_le_dernier_son()
	Son.jouer_le_son_de_porte(null, null)
	_egal(Son.get_dernier_son_joue(), generique_porte, "une porte sans placeable ni son d'étage joue son_porte_generique")
	var etage := DonjonEtage.new()
	etage.son_porte = propre
	Son.jouer_le_son_de_porte(null, etage)
	_egal(Son.get_dernier_son_joue(), propre, "le son de l'étage (`DonjonEtage.son_porte`) l'emporte sur le générique")
	var porte := FichePlaceable.new()
	porte.son_usage = du_placeable
	Son.jouer_le_son_de_porte(porte, etage)
	_egal(Son.get_dernier_son_joue(), du_placeable, "le son de la fiche de la porte l'emporte sur celui de l'étage")

	# --- LE VERROU QUI TIENT ---
	Son.jouer_le_son_de_verrouille(null)
	_egal(Son.get_dernier_son_joue(), generique_verrou, "un verrou sans fiche joue son_verrouille_generique")
	porte.son_verrouille = propre
	Son.jouer_le_son_de_verrouille(porte)
	_egal(Son.get_dernier_son_joue(), propre, "…et le son de verrou de la fiche l'emporte")

	# --- LE PIÈGE QUI SE DÉCLENCHE ---
	Son.jouer_le_son_de_piege(null, null)
	_egal(Son.get_dernier_son_joue(), generique_piege, "un piège sans fiche joue son_piege_generique")
	var fiche_piege := FichePiege.new()
	fiche_piege.son = propre
	Son.jouer_le_son_de_piege(null, fiche_piege)
	_egal(Son.get_dernier_son_joue(), propre, "le son de la fiche du piège l'emporte sur le générique")
	porte.son_piege = du_placeable
	Son.jouer_le_son_de_piege(porte, fiche_piege)
	_egal(Son.get_dernier_son_joue(), du_placeable, "…et celui du placeable piégé l'emporte sur celui de la fiche")

	# --- SANS AUCUNE DONNÉE NI GÉNÉRIQUE : rien n'est joué ---
	configuration.son_porte_generique = null
	configuration.son_verrouille_generique = null
	configuration.son_piege_generique = null
	Son.oublier_le_dernier_son()
	Son.jouer_le_son_de_porte(null, null)
	Son.jouer_le_son_de_verrouille(null)
	Son.jouer_le_son_de_piege(null, null)
	_egal(Son.get_dernier_son_joue(), null, "sans donnée ni générique, porte, verrou et piège restent muets")

	configuration.son_porte_generique = porte_avant
	configuration.son_verrouille_generique = verrou_avant
	configuration.son_piege_generique = piege_avant
	_fin("Les replis génériques du donjon : porte, verrou, piège")
	Son.tout_arreter()
