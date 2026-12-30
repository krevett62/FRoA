class_name Quetes
extends RefCounted

## LE SYSTÈME DE QUÊTES — LE CATALOGUE, L'ÉTAT, ET LE GUICHET PAR OÙ TOUT ENTRE.
##
## UNE SEULE PORTE D'ENTRÉE : `signaler`. Tous les faits qu'une quête peut demander (créature tuée,
## case explorée, coffre ouvert, piège désamorcé, objet fabriqué, lieu utilisé, jour passé, niveau
## atteint) arrivent par cette fonction, appelée depuis l'endroit qui note déjà ce fait.
##
## L'ÉTAT VIT DANS LA PARTIE : `GameState.quetes`, un dictionnaire
## `identifiant de la quête → { statut, progres, heure_limite }` (voir SaveData.quetes) ; une quête
## ABSENTE n'a jamais été touchée et reste disponible. Ce fichier ne donne pas les récompenses :
## `remettre` rend ce qu'il y a à donner (or, objets, ressources, XP) et l'APPELANT l'applique.
## Une quête acceptée pendant la session reste connue sans fichier dans le dossier (`_de_la_session`).

const DOSSIER: String = "res://Resources/Quetes"
## L'état d'une quête JAMAIS TOUCHÉE : elle est disponible (voir GameConstants.EtatQuete).
const JAMAIS_VUE: int = -1

## Le catalogue, par identifiant : lu une fois sur le disque (voir vider_le_cache).
static var _par_id: Dictionary = {}
## Les quêtes touchées pendant la session, par identifiant.
static var _de_la_session: Dictionary = {}


## ==============================================================================
## LE CATALOGUE
## ==============================================================================

## Toutes les quêtes du dossier, triées par nom affiché.
static func get_toutes() -> Array[FicheQuete]:
	if _par_id.is_empty():
		_construire()
	var toutes: Array[FicheQuete] = []
	for id in _par_id:
		var quete: FicheQuete = _par_id[id]
		if quete != null:
			toutes.append(quete)
	toutes.sort_custom(func(a: FicheQuete, b: FicheQuete) -> bool:
		return a.get_nom_affiche() < b.get_nom_affiche()
	)
	return toutes


## La quête d'un identifiant : celle du dossier, ou celle qu'on vient d'accepter. Rend null si personne
## ne répond.
static func get_par_id(id_quete: String) -> FicheQuete:
	if id_quete.is_empty():
		return null
	var vivante: FicheQuete = _de_la_session.get(id_quete, null)
	if vivante != null:
		return vivante
	if _par_id.is_empty():
		_construire()
	return _par_id.get(id_quete, null)


static func existe(id_quete: String) -> bool:
	return get_par_id(id_quete) != null


## À appeler après avoir écrit une quête (l'éditeur) : le prochain accès relira le disque.
static func vider_le_cache() -> void:
	_par_id = {}
	_de_la_session = {}


## Une partie neuve ne connaît plus les quêtes montées à la volée (appelé par
## GameState.reinitialiser_partie) : le catalogue redevient le dossier, et lui seul. Sans cela, une quête
## de la session sans donneur reste proposée à tous les lieux de la partie suivante.
## Le dossier (`_par_id`) n'est pas touché : le relire à chaque partie neuve serait du disque pour rien.
static func reinitialiser_la_session() -> void:
	_de_la_session.clear()


## Le dossier fait le catalogue, comme partout dans ce projet : une quête déposée dans
## `Resources/Quetes` existe, il n'y a aucune liste à tenir, et les quêtes ne dépendent pas du système
## de règles (pas de tri par dossier ici, contrairement aux objets et aux créatures).
static func _construire() -> void:
	_par_id = {}
	var chemins := GameConstants.fichiers_de(DOSSIER)
	# On TRIE avant de construire : l'ordre du disque n'est pas déterministe d'une machine à l'autre,
	# et deux fichiers du même identifiant doivent donner le même gagnant partout (le DERNIER chemin
	# l'emporte, comme au catalogue des objets).
	chemins.sort()
	for chemin in chemins:
		var quete: FicheQuete = load(chemin)
		if quete == null:
			continue
		if quete.id.is_empty():
			push_error("Quête sans identifiant : %s" % chemin)
			continue
		_par_id[quete.id] = quete


## ==============================================================================
## L'ÉTAT D'UNE QUÊTE
## ==============================================================================

## Où en est la quête : une valeur de `GameConstants.EtatQuete`, ou `JAMAIS_VUE` si la partie ne l'a
## jamais touchée (elle est alors disponible au tableau).
static func get_etat(id_quete: String) -> int:
	var etat := _etat_de(id_quete)
	if etat.is_empty():
		return JAMAIS_VUE
	return int(etat.get("statut", JAMAIS_VUE))


static func est_acceptee(id_quete: String) -> bool:
	return get_etat(id_quete) == int(GameConstants.EtatQuete.ACCEPTEE)


static func est_terminee(id_quete: String) -> bool:
	return get_etat(id_quete) == int(GameConstants.EtatQuete.TERMINEE)


static func a_echoue(id_quete: String) -> bool:
	return get_etat(id_quete) == int(GameConstants.EtatQuete.ECHOUEE)


## Ce qui est fait, objectif par objectif. Rend une copie : l'appelant n'écrit pas dans la partie en
## promenant ce tableau.
static func get_progres(id_quete: String) -> Array:
	return (_etat_de(id_quete).get("progres", []) as Array).duplicate()


## Les quêtes en cours. On part de L'ÉTAT DE LA PARTIE, pas du catalogue : une quête acceptée est en
## cours même si son fichier n'est pas encore dans le dossier. Le catalogue ne sert qu'à les retrouver
## par leur identifiant (voir get_par_id). Une quête dont le fichier a disparu du dossier est ignorée.
static func get_en_cours() -> Array[FicheQuete]:
	var liste: Array[FicheQuete] = []
	for id in _les_ids_connus():
		if not est_acceptee(str(id)):
			continue
		var quete := get_par_id(str(id))
		if quete != null:
			liste.append(quete)
	return liste


## Les quêtes qui ne sont plus en cours — accomplies ou échouées, avec leur état que `nom_de_l_etat` dit
## en clair. Complément exact de `get_en_cours` : une quête absente de l'état de la partie veut dire
## « jamais prise » et n'est donc dans aucune des deux listes.
static func get_hors_cours() -> Array[FicheQuete]:
	var liste: Array[FicheQuete] = []
	for id in _les_ids_connus():
		if est_acceptee(str(id)):
			continue
		var quete := get_par_id(str(id))
		if quete != null:
			liste.append(quete)
	return liste


## Les identifiants que la partie connaît, triés : la liste part de l'ÉTAT, jamais du catalogue.
## Le tri rend l'ordre stable d'une partie à l'autre.
static func _les_ids_connus() -> Array:
	var ids := GameState.quetes.keys()
	ids.sort()
	return ids


## Ce que le tableau d'un lieu propose : les quêtes jamais touchées, dont le donneur est ce lieu (ou qui
## n'en ont pas), et non obligatoires (celles-là sont acceptées d'office).
## On lit aussi les quêtes vivantes de la session (voir `_de_la_session`), pas seulement le dossier.
## Le niveau et la quête préalable ne trient pas ici : `raison_de_ne_pas_accepter` les dit, pour que
## l'écran montre la quête avec sa raison au lieu de la cacher.
static func get_propositions(lieu_id: String) -> Array[FicheQuete]:
	var liste: Array[FicheQuete] = []
	for quete in _toutes_les_quetes():
		if quete.obligatoire:
			continue
		if not quete.donneur.is_empty() and quete.donneur != lieu_id:
			continue
		if get_etat(quete.id) != JAMAIS_VUE:
			continue
		liste.append(quete)
	return liste


## Toutes les quêtes connues : celles du DOSSIER, puis celles que la session a montées. Un identifiant du
## dossier l'emporte (donnée de référence). Triées par identifiant.
static func _toutes_les_quetes() -> Array[FicheQuete]:
	var par_id := {}
	for quete in get_toutes():
		if quete != null and not quete.id.is_empty():
			par_id[quete.id] = quete
	for id in _de_la_session:
		if not par_id.has(id):
			par_id[str(id)] = _de_la_session[id]
	var ids := par_id.keys()
	ids.sort()
	var liste: Array[FicheQuete] = []
	for id in ids:
		var quete = par_id[id]
		if quete is FicheQuete:
			liste.append(quete)
	return liste


## Les quêtes qui s'acceptent toutes seules (voir FicheQuete.obligatoire).
static func get_obligatoires() -> Array[FicheQuete]:
	var liste: Array[FicheQuete] = []
	for quete in get_toutes():
		if quete.obligatoire:
			liste.append(quete)
	return liste


## Le niveau de la guilde : celui de son MEILLEUR personnage, que `niveau_requis` compare (une quête
## n'appartient pas à une équipe).
static func niveau_de_la_guilde() -> int:
	var meilleur := 0
	for perso in GameState.guilde_personnages:
		if perso != null:
			meilleur = maxi(meilleur, perso.level)
	return meilleur


## ==============================================================================
## LES GESTES
## ==============================================================================

## Pourquoi on ne peut pas prendre cette quête — la chaîne vide voulant dire « rien ne s'y oppose ».
## Convention du projet pour un bouton grisé (voir GameState.raison_de_ne_pas_rejoindre) : le bouton se
## désactive, la raison se lit au survol.
static func raison_de_ne_pas_accepter(quete: FicheQuete) -> String:
	if quete == null:
		return Traduction.texte("QUETE_RAISON_DE_NE_PAS_ACCEPTER_TEXT_QUETE_EXISTE")
	if quete.id.is_empty():
		return Traduction.texte("QUETE_RAISON_DE_NE_PAS_ACCEPTER_TEXT_QUETE_IDENTIFIANT")
	if quete.get_nombre_d_objectifs() == 0:
		return Traduction.texte("QUETE_RAISON_DE_NE_PAS_ACCEPTER_TEXT_NOMBRE_D_OBJECTIFS")
	if get_etat(quete.id) != JAMAIS_VUE:
		return Traduction.texte("QUETE_RAISON_DE_NE_PAS_ACCEPTER_TEXT_JAMAIS_VUE") % nom_de_l_etat(get_etat(quete.id))
	# LES CONDITIONS NE S'APPLIQUENT PAS À UNE QUÊTE OBLIGATOIRE : elles servent à proposer un contrat,
	# jamais à empêcher l'histoire de commencer. Une quête obligatoire est acceptée d'office par une partie
	# neuve (voir GameState.reinitialiser_partie).
	if quete.obligatoire:
		return ""
	if quete.niveau_requis > niveau_de_la_guilde():
		return Traduction.texte("QUETE_RAISON_DE_NE_PAS_ACCEPTER_TEXT_FAUT_NIVEAU") % [
			quete.niveau_requis, niveau_de_la_guilde()
		]
	if not quete.prerequis_quete.is_empty() and not est_terminee(quete.prerequis_quete):
		var avant := get_par_id(quete.prerequis_quete)
		return Traduction.texte("QUETE_RAISON_DE_NE_PAS_ACCEPTER_TEXT_FAUT_ABORD") % (
			avant.get_nom_affiche() if avant != null else quete.prerequis_quete
		)
	return ""


## Qu'une quête soit connue sans être prise : le tableau la proposera comme celles du dossier (voir
## `get_propositions`). Geste d'un écran qui monte une quête à la volée (donneur qui porte la sienne,
## événement scénarisé) ou d'un test.
static func enregistrer(quete: FicheQuete) -> void:
	if quete == null or quete.id.strip_edges().is_empty():
		return
	_de_la_session[quete.id] = quete


## PRENDRE LA QUÊTE. Rend les phrases du journal (vide s'il n'y a rien à dire, un refus sinon).
## `membres` sert au seul cas scénarisé : l'événement d'acceptation, qui s'applique à ceux-là.
static func accepter(quete: FicheQuete, membres: Array = []) -> Array[String]:
	var phrases: Array[String] = []
	if quete == null:
		return phrases
	var refus := raison_de_ne_pas_accepter(quete)
	if not refus.is_empty():
		phrases.append(refus)
		return phrases
	enregistrer(quete)
	GameState.quetes[quete.id] = _creer_etat(quete)
	phrases.append(Traduction.texte("QUETE_ACCEPTER_TEXT") % quete.get_nom_affiche())
	var texte := quete.get_texte_affiche().strip_edges()
	if not texte.is_empty():
		phrases.append(texte)
	_appliquer_evenement(quete.evenement_acceptation, membres, phrases)
	_noter(phrases)
	return phrases


## POURQUOI ON NE PEUT PAS L'ABANDONNER (chaîne vide = on peut).
static func raison_de_ne_pas_abandonner(quete: FicheQuete) -> String:
	if quete == null:
		return Traduction.texte("QUETE_RAISON_DE_NE_PAS_ACCEPTER_TEXT_QUETE_EXISTE")
	if quete.obligatoire:
		return Traduction.texte("QUETE_RAISON_DE_NE_PAS_ABANDONNER_TEXT_2")
	if not quete.abandonnable:
		return Traduction.texte("QUETE_RAISON_DE_NE_PAS_ABANDONNER_TEXT_3")
	if not est_acceptee(quete.id):
		return Traduction.texte("QUETE_RAISON_DE_NE_PAS_ABANDONNER_TEXT_ACCEPTEE")
	return ""


## Abandonner, c'est annuler : l'état de la quête est EFFACÉ, progression comprise, et le tableau la
## repropose comme si on ne l'avait jamais prise. Ce n'est pas un échec.
static func abandonner(quete: FicheQuete) -> Array[String]:
	var phrases: Array[String] = []
	if quete == null:
		return phrases
	var refus := raison_de_ne_pas_abandonner(quete)
	if not refus.is_empty():
		phrases.append(refus)
		return phrases
	GameState.quetes.erase(quete.id)
	phrases.append(Traduction.texte("QUETE_ABANDONNER_TEXT") % quete.get_nom_affiche())
	_noter(phrases)
	return phrases


## ==============================================================================
## LE GUICHET — TOUT CE QUI ARRIVE PASSE PAR ICI
## ==============================================================================

## Un fait vient de se produire : `type` dit lequel (voir GameConstants.TypeObjectif), `cle` ce sur quoi il
## portait, `valeur` combien (1 par défaut) et `lieu` où. Rend les phrases du journal : objectifs
## accomplis, quête prête à être rendue. Vide si le fait ne concernait aucune quête en cours.
static func signaler(type: int, cle: String = "", valeur: float = 1.0, lieu: String = "") -> Array[String]:
	var phrases: Array[String] = []
	if valeur <= 0.0:
		return phrases
	for quete in get_en_cours():
		_avancer_la_quete(quete, type, cle, valeur, lieu, phrases)
	_noter(phrases)
	return phrases


## Ce que le guichet vient de raconter, à la suite : le journal des quêtes, où passe tout ce que le guichet
## et les gestes ont à dire. Un guichet n'a donc jamais à s'occuper des phrases qu'il déclenche : il
## appelle `signaler` et la quête se raconte. L'écran du journal lira ceci (voir
## `GameState.journal_des_quetes`), qui appartient à la PARTIE comme le progrès.
static func _noter(phrases: Array[String]) -> void:
	if phrases.is_empty():
		return
	GameState.journal_des_quetes.append_array(phrases)


## Tout ce qui suit l'horloge, en un seul appel : les jours qu'un objectif « tenir N jours » compte, puis
## les échéances. L'appelant passe le nombre d'AUBES que l'horloge vient de franchir (`TempsJeu.avancer`
## le rend) : ce fichier ne relit jamais l'horloge lui-même.
static func le_temps_passe(aubes: int) -> Array[String]:
	var phrases: Array[String] = []
	if aubes > 0:
		phrases.append_array(signaler(int(GameConstants.TypeObjectif.TENIR), "", float(aubes)))
	phrases.append_array(verifier_les_echeances())
	return phrases


## Les quêtes à échéance dépassée échouent. Le délai part de l'acceptation et se compte sur l'horloge du
## jeu, comme le délai d'identification et les réassauts de boutique. Une quête échouée ne se reprend
## pas : elle reste au journal comme une occasion manquée.
static func verifier_les_echeances() -> Array[String]:
	var phrases: Array[String] = []
	var maintenant := GameState.get_minutes_de_jeu()
	for quete in get_en_cours():
		var etat := _etat_de(quete.id)
		var limite := float(etat.get("heure_limite", 0.0))
		if limite <= 0.0 or maintenant < limite:
			continue
		etat["statut"] = int(GameConstants.EtatQuete.ECHOUEE)
		phrases.append(Traduction.texte("QUETE_ECHEANCES_TEXT") % quete.get_nom_affiche())
	_noter(phrases)
	return phrases


## Peut-on rendre cette quête ? (chaîne vide = oui.) C'est LA règle, et `remettre` la relit : un écran
## grise son bouton avec elle, et un appelant qui passerait à côté se la verrait redire.
static func raison_de_ne_pas_rendre(quete: FicheQuete) -> String:
	if quete == null:
		return Traduction.texte("QUETE_RAISON_DE_NE_PAS_ACCEPTER_TEXT_QUETE_EXISTE")
	if not est_acceptee(quete.id):
		return Traduction.texte("QUETE_RAISON_DE_NE_PAS_ABANDONNER_TEXT_ACCEPTEE")
	if not _tous_les_objectifs_sont_finis(quete, _etat_de(quete.id)):
		return Traduction.texte("QUETE_RAISON_DE_NE_PAS_RENDRE_TEXT_RESTE_OBJECTIFS")
	return ""


## Rend la quête : elle doit être acceptée et tous ses objectifs remplis. Le résultat est un dictionnaire,
## et RIEN N'EST DONNÉ ICI :
##   reussi      : bool            — la quête est-elle passée à TERMINEE ?
##   raison      : String          — pourquoi non, quand reussi est faux
##   logs        : Array[String]   — ce qu'on raconte au joueur
##   or, xp, objets, ressources    — ce qu'il y a à donner, à l'appelant de le poser
static func remettre(quete: FicheQuete, membres: Array = []) -> Dictionary:
	var logs: Array[String] = []
	var resultat := {
		"reussi": false,
		"raison": "",
		"logs": logs,
		"or": 0,
		"xp": 0,
		"objets": [] as Array[FicheItem],
		"ressources": {},
	}
	var refus := raison_de_ne_pas_rendre(quete)
	if not refus.is_empty():
		resultat["raison"] = refus
		return resultat
	var etat := _etat_de(quete.id)

	etat["statut"] = int(GameConstants.EtatQuete.TERMINEE)
	resultat["reussi"] = true
	logs.append(Traduction.texte("QUETE_REMETTRE_TEXT_QUETE_ACCOMPLIE") % quete.get_nom_affiche())
	if not quete.or_gain.is_empty():
		resultat["or"] = DiceUtils.get_value(quete.or_gain)
	resultat["xp"] = quete.xp
	resultat["objets"] = quete.objets.duplicate()
	resultat["ressources"] = quete.ressources.duplicate()
	var recompense := quete.get_recompense_texte()
	if not recompense.is_empty():
		logs.append(Traduction.texte("QUETE_REMETTRE_TEXT_EMPTY") % recompense)
	_appliquer_evenement(quete.evenement_achevement, membres, logs)
	_noter(logs)
	return resultat


## ==============================================================================
## CE QUE LES ÉCRANS LISENT
## ==============================================================================

## Les objectifs d'une quête, en clair et AVEC leur compte : « Tuer cinq rats géants — 2/5 », ou
## « … — fait ». La phrase vient d'ObjectifQuete.get_phrase ; ici on n'ajoute que le compte.
static func get_objectifs_en_clair(quete: FicheQuete) -> Array[String]:
	var lignes: Array[String] = []
	if quete == null:
		return lignes
	for i in range(quete.objectifs.size()):
		if quete.objectifs[i] != null:
			lignes.append(get_objectif_en_clair(quete, i))
	return lignes


## L'objectif est-il rempli ? La règle est ici et nulle part ailleurs : un écran qui teinte une ligne
## d'objectif n'a pas à la deviner.
static func est_objectif_fini(quete: FicheQuete, index: int) -> bool:
	if quete == null or index < 0 or index >= quete.objectifs.size():
		return false
	var objectif: ObjectifQuete = quete.objectifs[index]
	if objectif == null:
		return false
	return objectif.est_fini(_progres_de(get_progres(quete.id), index))


static func get_objectif_en_clair(quete: FicheQuete, index: int) -> String:
	if quete == null or index < 0 or index >= quete.objectifs.size():
		return ""
	var objectif: ObjectifQuete = quete.objectifs[index]
	if objectif == null:
		return ""
	var progres := _progres_de(get_progres(quete.id), index)
	if est_objectif_fini(quete, index):
		return Traduction.texte("QUETE_OBJECTIF_EN_CLAIR_TEXT") % objectif.get_phrase()
	return "%s — %d/%d" % [objectif.get_phrase(), progres, objectif.get_quantite_voulue()]


## Le NOM d'un état, pour les phrases et les écrans.
static func nom_de_l_etat(statut: int) -> String:
	match statut:
		GameConstants.EtatQuete.ACCEPTEE:
			return Traduction.texte("QUETE_NOM_DE_L_ETAT_TEXT_ACCEPTEE")
		GameConstants.EtatQuete.TERMINEE:
			return Traduction.texte("QUETE_NOM_DE_L_ETAT_TEXT_TERMINEE")
		GameConstants.EtatQuete.ECHOUEE:
			return Traduction.texte("QUETE_NOM_DE_L_ETAT_TEXT_ECHOUEE")
		_:
			return Traduction.texte("QUETE_NOM_DE_L_ETAT_TEXT_DEFAUT")


## ==============================================================================
## L'INTÉRIEUR
## ==============================================================================

## C'EST LE DICTIONNAIRE DE LA PARTIE QUI EST RENDU, pas une copie : les gestes ci-dessus écrivent
## dedans. Vide quand la quête n'a jamais été touchée.
static func _etat_de(id_quete: String) -> Dictionary:
	return GameState.quetes.get(id_quete, {})


## L'état d'une quête qu'on accepte : ses compteurs à zéro, et son échéance posée sur l'horloge du jeu.
static func _creer_etat(quete: FicheQuete) -> Dictionary:
	var progres: Array = []
	for objectif in quete.objectifs:
		progres.append(0)
	return {
		"statut": int(GameConstants.EtatQuete.ACCEPTEE),
		"progres": progres,
		"heure_limite": _heure_limite_de(quete),
	}


## Quand la quête doit être rendue, en MINUTES de jeu (0.0 = aucune limite). Le délai part de maintenant.
static func _heure_limite_de(quete: FicheQuete) -> float:
	if quete.duree_heures <= 0.0:
		return 0.0
	return GameState.get_minutes_de_jeu() + quete.duree_heures * 60.0


## Fait avancer UNE quête, et raconte ce qui vient d'être accompli.
static func _avancer_la_quete(
	quete: FicheQuete, type: int, cle: String, valeur: float, lieu: String, phrases: Array[String]
) -> void:
	var etat := _etat_de(quete.id)
	if etat.is_empty():
		return
	var tout_fini_avant := _tous_les_objectifs_sont_finis(quete, etat)
	var progres: Array = etat.get("progres", [])
	for i in range(quete.objectifs.size()):
		var objectif: ObjectifQuete = quete.objectifs[i]
		if objectif == null or int(objectif.type) != type:
			continue
		if not _meme_cle(objectif.cle, cle) or not _meme_lieu(objectif.lieu, lieu):
			continue
		var avant := _progres_de(progres, i)
		var apres := _valeur_apres(objectif, avant, int(valeur))
		_poser_progres(progres, i, apres)
		if objectif.est_fini(apres) and not objectif.est_fini(avant):
			phrases.append(Traduction.texte("QUETE_AVANCER_LA_QUETE_TEXT_FINI") % objectif.get_phrase())
	etat["progres"] = progres
	if not tout_fini_avant and _tous_les_objectifs_sont_finis(quete, etat):
		phrases.append(Traduction.texte("QUETE_AVANCER_LA_QUETE_TEXT_QUETE_PRETE") % quete.get_nom_affiche())


## Ce que devient le compte : la plupart des objectifs COMPTENT (on ajoute ce qui vient d'arriver), mais
## « atteindre le niveau N » lit un PALIER — on le retient tel quel.
static func _valeur_apres(objectif: ObjectifQuete, avant: int, donnee: int) -> int:
	if int(objectif.type) == int(GameConstants.TypeObjectif.NIVEAU):
		return maxi(avant, donnee)
	return avant + donnee


static func _tous_les_objectifs_sont_finis(quete: FicheQuete, etat: Dictionary) -> bool:
	var total := quete.get_nombre_d_objectifs()
	if total == 0:
		return false
	var progres: Array = etat.get("progres", [])
	var faits := 0
	for i in range(quete.objectifs.size()):
		var objectif: ObjectifQuete = quete.objectifs[i]
		if objectif != null and objectif.est_fini(_progres_de(progres, i)):
			faits += 1
	return faits >= total


## Le compte d'un objectif. Un état relu d'une sauvegarde peut avoir un tableau plus court que la fiche
## (objectif ajouté depuis) : un compte absent vaut zéro.
static func _progres_de(progres: Array, index: int) -> int:
	if index < 0 or index >= progres.size():
		return 0
	return int(progres[index])


static func _poser_progres(progres: Array, index: int, valeur: int) -> void:
	while progres.size() <= index:
		progres.append(0)
	progres[index] = valeur


## Deux clés désignent-elles la même chose ? La quête écrit « goblin », le jeu nomme une créature par le
## chemin de son MODÈLE (`res://Resources/Monsters/d20_edited/goblin.tres`) : les deux formes sont
## acceptées, le nom de fichier sans son dossier fait le pont. Une clé VIDE dans l'objectif veut dire
## « n'importe laquelle ».
static func _meme_cle(voulue: String, donnee: String) -> bool:
	if voulue.is_empty():
		return true
	if donnee.is_empty():
		return false
	if voulue == donnee:
		return true
	return donnee.get_file().get_basename() == voulue.get_file().get_basename()


## Un objectif qui nomme un lieu n'est accompli QUE là. Sans lieu, n'importe où.
static func _meme_lieu(voulu: String, donne: String) -> bool:
	if voulu.is_empty():
		return true
	return voulu == donne


## Le scénarisé passe par un événement de route (voir FicheQuete) : texte, effets, or, objets, rencontre —
## tout ce que la route sait déjà faire. Ses lignes rejoignent le journal de l'appelant.
static func _appliquer_evenement(evenement: EvenementVoyage, membres: Array, phrases: Array[String]) -> void:
	if evenement == null:
		return
	var cibles: Array[FicheEntite] = []
	for membre in membres:
		if membre is FicheEntite:
			cibles.append(membre)
	if cibles.is_empty():
		return
	var resultat := Voyage.appliquer_evenement(evenement, cibles)
	for ligne in (resultat.get("logs", []) as Array):
		phrases.append(str(ligne))
