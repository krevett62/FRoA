extends Node

## ⭐⭐⭐ APPLIQUER UN EFFET À QUELQU'UN, SANS AUCUN ÉCRAN (14 déc. 2026).
##
## C'est LA règle d'application d'un effet : elle sert déjà les pièges et les placeables, et l'auteur a choisi
## qu'elle devienne la SEULE — l'écran de combat s'en servira. Ce que ces essais éprouvent, c'est justement ce
## que l'écran savait faire et qu'elle ne savait pas encore : un drainage de mana, un coup porté à un pourcentage
## des dégâts d'arme.
##
## ⚠️ AUCUN FICHIER DU CATALOGUE N'EST OUVERT : les fiches et les effets sont montés ici. Et rien n'est sauvé.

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


func _une_fiche(nom: String, pv: int) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	return fiche


func _un_effet(
	type: GameConstants.Effect, cible_stat: GameConstants.EffectTarget, formule: String
) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = type
	effet.cible_stat = cible_stat
	effet.formule = formule
	return effet


## La COULEUR d'une phrase du journal : ce qu'il y a entre « [color=# » et « ] ».
## ⚠️⚠️ C'EST ELLE QU'IL FAUT COMPARER, et non les phrases entières : deux phrases qui nomment des créatures
## différentes diffèrent de toute façon, par leur NOM. La première version de ce test comparait les phrases, et
## une mutation qui colorait tout le monde en héros ne la faisait pas broncher — elle ne prouvait donc rien du
## camp. C'est la leçon, écrite ici pour qu'elle serve.
func _la_couleur(phrase: String) -> String:
	var debut := phrase.find("[color=#")
	if debut < 0:
		return ""
	var fin := phrase.find("]", debut)
	if fin < 0:
		return ""
	return phrase.substr(debut + 7, fin - debut - 7)


## Applique un effet à une seule cible, comme le ferait un écran : c'est le point d'entrée public du module.
## `les_heros` est ce que l'appelant SAIT et que le module ignore (voir ApplicationEffets._le_nom).
func _appliquer(
	effet: EffetCapacite, cible: FicheEntite, lanceur: FicheEntite = null, les_heros: Array = [],
	capacite: FicheCapacite = null
) -> Array[String]:
	var seule: Array[FicheEntite] = [cible]
	var un_seul: Array[EffetCapacite] = [effet]
	return ApplicationEffets.appliquer(
		un_seul, seule, GameState.get_regles(),
		false, 0, "", "", GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0,
		lanceur, 0, les_heros, capacite
	)


## ==============================================================================
## ⭐⭐⭐ UN SOIN RELÈVE UN MORT QUAND LE POUVOIR A LE DROIT DE LE VISER (17 déc. 2026 — retour de l'auteur :
## « regen j'ai pu cibler un mort mais le sort ne l'a pas soigné il était toujours mort »).
##
## ⚠️⚠️ LES DEUX MOITIÉS DE LA RÈGLE ÉTAIENT DÉJÀ ÉCRITES, ET ELLES NE SE PARLAIENT PAS :
##   • le CIBLAGE laisse cliquer un cadavre quand la fiche porte `cible_les_morts` — le bit `P_DEAD` du classeur,
##     que SIX de ses pouvoirs portent (regen, rever, moondew, soldew, medicpower, repairkit) ;
##   • la RELÈVE sait revenir : `FicheEntite.rendre_pv` appelle `revenir_si_releve`.
## Manquait la GARDE de l'application, qui écartait TOUT effet sur un non-vivant sans demander à personne : le
## pouvoir partait, la cible était bonne, et il ne se passait rien.
## ⚠️ ET SEUL UN SOIN PASSE : on n'empoisonne pas un cadavre, on ne le renforce pas, on ne lui retire rien.
func test_un_soin_releve_un_mort_que_le_pouvoir_pouvait_viser() -> void:
	_debut("Un soin relève un mort que le pouvoir pouvait viser")
	var tombe := _une_fiche("Le tombé", 30)
	tombe.subir_degats(30)
	_verifier(not tombe.est_vivant(), "Il est bien tombé (0 PV)")
	var soin := _un_effet(GameConstants.Effect.HEAL, GameConstants.EffectTarget.HP, "12")

	# ① UN POUVOIR ORDINAIRE, sans le drapeau : le soin ne fait rien. C'est la garde de toujours, et elle reste.
	var ordinaire := FicheCapacite.new()
	ordinaire.nom = "Un soin ordinaire"
	ordinaire.effets = ([soin] as Array[EffetCapacite])
	_appliquer(soin, tombe, null, [], ordinaire)
	_egal(tombe.pv_actuels, 0, "Sans le droit de viser un mort, le soin ne le relève pas")

	# ② LE MÊME SOIN dans un pouvoir QUI PORTE le drapeau : il relève, et le journal le dit.
	var releveur := FicheCapacite.new()
	releveur.nom = "Le soin qui relève"
	releveur.cible_les_morts = true
	releveur.effets = ([soin] as Array[EffetCapacite])
	var phrases := _appliquer(soin, tombe, null, [], releveur)
	_verifier(
		tombe.est_vivant(), "Avec le drapeau, il revient (%d PV)" % tombe.pv_actuels
	)
	_verifier(
		"\n".join(phrases).contains("récupère"), "…et le journal annonce ce qu'il récupère"
	)

	# ③ ET RIEN D'AUTRE NE PASSE : un effet qui NUIT ne touche pas un cadavre, même dans un pouvoir qui peut le viser.
	var autre := _une_fiche("Un autre tombé", 20)
	autre.subir_degats(20)
	var coup := _un_effet(GameConstants.Effect.CURSE, GameConstants.EffectTarget.HP, "-4")
	_appliquer(coup, autre, null, [], releveur)
	_egal(autre.pv_actuels, 0, "Un effet qui n'est pas un soin laisse le mort tranquille")
	_verifier(not autre.est_vivant(), "…et il ne revient pas par un affaiblissement")
	_fin("Un soin relève un mort que le pouvoir pouvait viser")


## ==============================================================================
## 1. UN DRAINAGE DE MANA NE BLESSE PAS
## ==============================================================================

## ⭐⭐⭐ C'EST LE DÉFAUT QUE CETTE BRANCHE CORRIGE : un effet qui visait une RÉSERVE (MP, SP) était traité comme
## un coup, et vidait donc les POINTS DE VIE. On vérifie les trois réserves — celle qui doit baisser, et les deux
## qui ne doivent pas bouger.
func test_un_drainage_de_mana_ne_touche_pas_les_points_de_vie() -> void:
	_debut("Un drainage de mana vide la réserve de mana, et laisse les points de vie tranquilles")

	var victime := _une_fiche("La victime", 30)
	victime.mp_actuels = 12
	victime.sp_actuels = 7

	var phrases := _appliquer(
		_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.MP, "3"), victime
	)

	_egal(victime.mp_actuels, 9, "Trois points de mana sont partis")
	_egal(victime.pv_actuels, 30, "…et les points de vie n'ont PAS bougé : ce n'est pas un coup")
	_egal(victime.sp_actuels, 7, "…ni la réserve d'endurance")
	_verifier(not phrases.is_empty(), "L'écran saura quoi écrire : la règle a rendu sa phrase")

	_fin("Un drainage de mana vide la réserve de mana, et laisse les points de vie tranquilles")


## ⭐⭐ ET L'ENDURANCE SE DRAINE DE LA MÊME FAÇON, par le même chemin : c'est ce qui prouve que la règle lit bien
## la CIBLE déclarée par l'effet, et non un cas particulier du mana.
func test_un_drainage_d_endurance_touche_l_endurance() -> void:
	_debut("Un drainage d'endurance vide l'endurance, et rien d'autre")

	var victime := _une_fiche("La victime", 30)
	victime.mp_actuels = 12
	victime.sp_actuels = 7

	_appliquer(_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.SP, "4"), victime)

	_egal(victime.sp_actuels, 3, "Quatre points d'endurance sont partis")
	_egal(victime.mp_actuels, 12, "…et le mana n'a pas bougé")
	_egal(victime.pv_actuels, 30, "…ni les points de vie")

	_fin("Un drainage d'endurance vide l'endurance, et rien d'autre")


## ==============================================================================
## 2. LE COUP À POURCENTAGE DES DÉGÂTS D'ARME
## ==============================================================================

## ⭐⭐⭐ ELLE EXIGE UN LANCEUR, ET C'EST TOUT L'INTÉRÊT : une dalle, un autel, un piège n'ont pas d'épée. Ce qu'ils
## faisaient avant que cette branche existe — rien du tout — ils doivent continuer de le faire.
func test_un_coup_d_arme_sans_lanceur_ne_fait_rien() -> void:
	_debut("Un coup à pourcentage d'arme ne fait rien sans lanceur : une dalle n'a pas d'épée")

	var victime := _une_fiche("Le piéton", 30)
	var phrases := _appliquer(
		_un_effet(GameConstants.Effect.WEAPON_DAMAGE, GameConstants.EffectTarget.HP, "100"), victime
	)

	_egal(victime.pv_actuels, 30, "Sans lanceur, aucune arme ne frappe : les PV sont intacts")
	_egal(phrases.size(), 0, "…et la règle n'a rien raconté du tout")

	_fin("Un coup à pourcentage d'arme ne fait rien sans lanceur : une dalle n'a pas d'épée")


## ⭐⭐⭐ ET AVEC UN LANCEUR ARMÉ, IL FRAPPE : c'est la règle de l'écran de combat, mot pour mot — les dégâts de
## l'arme multipliés par le pourcentage de l'effet, puis amortis par les défenses de la victime.
func test_un_coup_d_arme_frappe_avec_un_lanceur() -> void:
	_debut("Un coup à pourcentage d'arme frappe quand un lanceur armé le porte")

	var frappeur := _une_fiche("Le frappeur", 30)
	var arme := FicheItem.new()
	# ⚠️ Une arme ne porte pas de dégâts en propre : ils viennent de qui la tient, et le bonus de l'arme s'y
	# ajoute (voir FicheItem.bonus_degats). C'est par lui que cet essai obtient une frappe.
	arme.bonus_degats = 6
	frappeur.equipement[GameConstants.SlotType.MAIN_D] = arme
	var victime := _une_fiche("La victime", 30)

	var phrases := _appliquer(
		_un_effet(GameConstants.Effect.WEAPON_DAMAGE, GameConstants.EffectTarget.HP, "100"),
		victime, frappeur
	)

	# ⚠️ SI L'ARME DE L'ESSAI NE FAIT AUCUN DÉGÂT, LE TEST LE DIT : sans cela, il passerait au vert pour une
	# mauvaise raison (rien à frapper) et ne prouverait rien de la règle.
	_verifier(
		victime.pv_actuels < 30,
		"L'arme de l'essai doit frapper : PV attendus en baisse, obtenus %d" % victime.pv_actuels
	)
	_verifier(not phrases.is_empty(), "…et la règle a rendu sa phrase")

	_fin("Un coup à pourcentage d'arme frappe quand un lanceur armé le porte")


## ==============================================================================
## 3. LE NOM DANS LE JOURNAL, COLORÉ QUAND ON DIT QUI SONT LES HÉROS
## ==============================================================================

## ⭐⭐⭐ LE MODULE ÉCRIT EN COULEUR QUAND ON LE LUI DIT (décision de l'auteur : « le module écrit déjà en couleur
## […] rendra les mêmes couleurs quel que soit l'utilisateur final »). ⚠️ Il ne devine RIEN : c'est la liste
## fournie qui fait foi, et deux créatures de camps opposés ne s'écrivent donc PAS de la même façon.
func test_le_nom_se_colore_quand_on_dit_qui_sont_les_heros() -> void:
	_debut("Un nom se colore quand l'appelant dit qui sont les héros, et selon le camp")

	var heros := _une_fiche("Alpha", 30)
	var monstre := _une_fiche("Griffu", 30)
	var les_heros: Array = [heros]
	var effet := _un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "2")

	var phrase_du_heros := _appliquer(effet, heros, null, les_heros)
	var phrase_du_monstre := _appliquer(effet, monstre, null, les_heros)

	_verifier(not phrase_du_heros.is_empty(), "Le héros a reçu son effet")
	_verifier(
		str(phrase_du_heros[0]).contains("[color=#"),
		"Son nom est COLORÉ : « %s »" % str(phrase_du_heros[0])
	)
	_verifier(str(phrase_du_heros[0]).contains("Alpha"), "…et il est bien nommé")
	_verifier(
		_la_couleur(str(phrase_du_monstre[0])) != _la_couleur(str(phrase_du_heros[0])),
		"…et les COULEURS diffèrent vraiment (héros : « %s », monstre : « %s »)" % [
			_la_couleur(str(phrase_du_heros[0])), _la_couleur(str(phrase_du_monstre[0]))
		]
	)

	_fin("Un nom se colore quand l'appelant dit qui sont les héros, et selon le camp")


## ⭐⭐⭐ ET C'EST CE TEST QUI PROTÈGE LES PIÈGES, LES AUTELS ET LES STATUES : quand l'appelant NE DIT RIEN,
## le texte reste N U — exactement celui qu'ils écrivaient avant. Sans cette vérification, la coloration
## s'imposerait partout et changerait leur journal sans que personne ne l'ait demandé.
func test_sans_liste_le_texte_reste_nu() -> void:
	_debut("Sans liste des héros, le texte du journal reste nu, comme avant")

	var victime := _une_fiche("Le passant", 30)
	var phrases := _appliquer(
		_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "2"), victime
	)

	_verifier(not phrases.is_empty(), "L'effet a bien eu lieu")
	_verifier(
		not str(phrases[0]).contains("[color="),
		"Sans liste, AUCUNE balise de couleur : « %s »" % str(phrases[0])
	)
	_verifier(str(phrases[0]).contains("Le passant"), "…et le nom y est, nu, comme avant")

	_fin("Sans liste des héros, le texte du journal reste nu, comme avant")


## ⭐⭐ LES PV TEMPORAIRES SONT UN EMPRUNT, PAS UN SOIN (14 déc. 2026) : ils ne remplissent pas la réserve, ils
## la DÉPASSENT, et l'échéance reprendra le montant. ⚠️⚠️ CE TEST DÉFEND UN VRAI DÉFAUT : sans cette branche, le
## module tombait dans les PV ordinaires et l'emprunt SOIGNAIT la réserve — et puisque les pièges et les autels
## passent par le même chemin, le défaut ne touchait pas que l'écran de combat.
func test_un_emprunt_de_pv_temporaires_ne_soigne_pas_la_reserve() -> void:
	_debut("Un emprunt de PV temporaires ne soigne pas la réserve, il la dépasse")

	var blessee := _une_fiche("La blessée", 30)
	blessee.subir_degats(10)
	# ⚠️ `pv_temporaires` est la LISTE DES EMPRUNTS de la fiche (un tableau de dictionnaires) : le nombre, lui,
	# se demande à `get_pv_temporaires()`.
	var temporaires_avant := blessee.get_pv_temporaires()

	var phrases := _appliquer(
		_un_effet(GameConstants.Effect.HEAL, GameConstants.EffectTarget.PV_TEMPORAIRES, "6"), blessee
	)
	var texte := "\n".join(phrases)

	_verifier(
		blessee.get_pv_temporaires() > temporaires_avant,
		"L'emprunt a été pris (avant : %d, après : %d)" % [
			temporaires_avant, blessee.get_pv_temporaires()
		]
	)
	# ⚠️⚠️ ET VOICI L'ASSERTION QUI ÉPROUVE LE CORRECTIF : chez le module d'avant, ce soin tombait dans la branche
	# des PV ordinaires, appelait `rendre_pv` et écrivait « récupère N PV » — un emprunt se serait donc fondu dans
	# la réserve. C'est la phrase de l'EMPRUNT qu'on attend, et l'autre qui ne doit pas être là.
	_verifier(
		texte.contains("PV temporaires"),
		"Le journal annonce l'emprunt, avec la phrase de la fiche : « %s »" % texte
	)
	_verifier(
		not texte.contains("récupère"),
		"…et surtout PAS un soin ordinaire : un emprunt n'est pas un soin"
	)

	_fin("Un emprunt de PV temporaires ne soigne pas la réserve, il la dépasse")


## ⭐⭐⭐ UN SORT À JET D'ATTAQUE LANCÉ DEPUIS L'OMBRE FRAPPE DOUBLE (décision de l'auteur : « seulement un sort à
## jet d'attaque »). La règle vit dans Discretion depuis longtemps ; ce que cet essai éprouve, c'est qu'elle est
## BRANCHÉE au bon endroit du module — et que le module ne la contourne pas.
##
## ⚠️⚠️ LES TROIS CAS SONT MESURÉS DANS LE MÊME ESSAI, et l'attendu se DÉDUIT du premier : on ne recopie ni la
## valeur des dégâts, ni le multiplicateur de discrétion, ni l'attaque sournoise — ils viennent tous du jeu.
func test_un_sort_a_jet_d_attaque_lance_de_l_ombre_double() -> void:
	_debut("Un sort à jet d'attaque lancé de l'ombre double ; les autres chemins ne changent pas")

	var lanceur := _une_fiche("Le caché", 30)
	Discretion.poser_la_cachette(lanceur)
	_verifier(Discretion.est_cache(lanceur), "Le lanceur est bien caché")

	var malefice := _un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "10")
	var sort_a_jet := FicheCapacite.new()
	sort_a_jet.nom = "Trait de feu"
	sort_a_jet.is_spell_attack = true
	var sort_de_zone := FicheCapacite.new()
	sort_de_zone.nom = "Boule de feu"
	sort_de_zone.is_spell_attack = false

	# 1. SANS CAPACITÉ (un piège, un autel) : les dégâts sont ceux du jeu, et rien d'autre.
	var temoin := _une_fiche("Témoin", 60)
	_appliquer(malefice, temoin)
	var degats_temoins := 60 - temoin.pv_actuels
	_verifier(degats_temoins > 0, "Le témoin a bien encaissé quelque chose (%d)" % degats_temoins)

	# 2. AVEC un sort à jet d'attaque : doublé, plus l'attaque sournoise de la fiche.
	var visee := _une_fiche("Visée", 60)
	_appliquer(malefice, visee, lanceur, [], sort_a_jet)
	var degats_du_sort := 60 - visee.pv_actuels
	var attendu := (
		degats_temoins * GameConstants.DISCRETION_MULTIPLICATEUR + Discretion.get_attaque_sournoise(lanceur)
	)
	_egal(
		degats_du_sort, attendu,
		"Depuis l'ombre, un sort à jet d'attaque frappe double (plus la sournoise)"
	)

	# 3. ⭐⭐⭐ ET L'AUTRE MOITIÉ DE LA RÈGLE DE L'AUTEUR : une boule de feu ne prend PAS ce chemin — elle n'a pas
	#    de jet de touche, et elle garde donc ses dégâts, même lancée depuis la même cachette.
	var zone := _une_fiche("Zone", 60)
	_appliquer(malefice, zone, lanceur, [], sort_de_zone)
	_egal(
		60 - zone.pv_actuels, degats_temoins,
		"Une boule de feu ne double pas : c'est un sort SANS jet de touche"
	)

	_fin("Un sort à jet d'attaque lancé de l'ombre double ; les autres chemins ne changent pas")


## ⭐⭐⭐ LE RÉSULTAT RICHE (décision de l'auteur, 14 déc. 2026 : « le module gère tout, chaque écran lit les
## informations dont il a besoin ») : le module rend désormais les PHRASES **et les CHIFFRES**, une ligne par
## couple (effet, cible) — c'est ce dont un texte flottant a besoin, un par effet et par cible.
##
## ⚠️⚠️ ET LES CHIFFRES SONT MESURÉS, PAS DÉCLARÉS : ce que la fiche a réellement subi — résistance, absorption,
## plafond et emprunt compris — et non ce que l'effet croit faire. C'est une photographie avant/après, et c'est
## ce qui empêche un mot flottant de mentir.
##
## ⚠️ LA FIDÉLITÉ DE L'ANCIEN APPEL (appliquer, qui ne rend que les phrases) n'est pas affirmée ici : elle est
## PROUVÉE par toutes les suites qui l'appellent — celles du module, des pièges et des placeables — puisqu'elles
## passent sans qu'UNE SEULE de leurs assertions ait eu à bouger.
func test_le_resultat_rend_les_chiffres_autant_que_les_phrases() -> void:
	_debut("Le résultat rend les chiffres autant que les phrases, un par couple effet/cible")

	var regles := GameState.get_regles()

	# 1. UN COUP : la ligne dit ce que la fiche a perdu, pas ce que la formule annonçait.
	var victime := _une_fiche("La victime", 40)
	var cibles_coup: Array[FicheEntite] = [victime]
	var effets_coup: Array[EffetCapacite] = [
		_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "7")
	]
	var coup := ApplicationEffets.appliquer_et_rendre(
		effets_coup, cibles_coup, regles, false, 0, "", "",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0
	)

	_egal(coup.lignes.size(), 1, "Une ligne pour un effet sur une cible")
	_egal(
		coup.lignes[0]["degats"], 40 - victime.pv_actuels,
		"Les dégâts annoncés SONT ceux que la fiche a perdus"
	)
	_verifier(int(coup.lignes[0]["degats"]) > 0, "…et il y en a bien")
	_egal(coup.lignes[0]["soins"], 0, "…aucun soin dans la foulée")
	_verifier(not coup.lignes[0]["mort"], "…et la victime est encore vivante")
	_egal(
		coup.phrases.size(), (coup.lignes[0]["phrases"] as Array).size(),
		"Les phrases à plat sont exactement celles de la ligne"
	)

	# 2. UN SOIN : le même chiffre, de l'autre côté — et le SIGNE se déduit, il ne se déclare pas.
	var blessee := _une_fiche("La blessée", 40)
	blessee.subir_degats(20)
	var cibles_soin: Array[FicheEntite] = [blessee]
	var effets_soin: Array[EffetCapacite] = [
		_un_effet(GameConstants.Effect.HEAL, GameConstants.EffectTarget.HP, "6")
	]
	var soin := ApplicationEffets.appliquer_et_rendre(
		effets_soin, cibles_soin, regles, false, 0, "", "",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0
	)
	_egal(soin.lignes[0]["degats"], 0, "Un soin ne compte aucun dégât")
	_egal(
		soin.lignes[0]["soins"], blessee.pv_actuels - 20,
		"…et compte ce qui est réellement revenu"
	)

	# 3. UN DRAINAGE : ce qui a disparu d'une RÉSERVE, et LAQUELLE — c'est la distinction dont l'écran a besoin
	#    pour écrire « -3 MP » et non « -3 ».
	var vide := _une_fiche("Le vidé", 40)
	vide.mp_actuels = 5
	var cibles_drain: Array[FicheEntite] = [vide]
	var effets_drain: Array[EffetCapacite] = [
		_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.MP, "3")
	]
	var drain := ApplicationEffets.appliquer_et_rendre(
		effets_drain, cibles_drain, regles, false, 0, "", "",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0
	)
	_egal(drain.lignes[0]["perdu"], 3, "Trois points de mana retirés")
	_egal(drain.lignes[0]["reserve"], "MP", "…et c'est bien le MANA qui a bougé")
	_egal(drain.lignes[0]["degats"], 0, "Vider une réserve ne blesse pas")

	_fin("Le résultat rend les chiffres autant que les phrases, un par couple effet/cible")


## ⭐⭐⭐ LA DIFFICULTÉ D'UNE SAUVEGARDE VIENT DE L'EFFET, quand c'est un SORT DE COMBAT (14 déc. 2026). C'est la
## règle de l'écran : « la base du catalogue + le niveau d'emplacement + la caractéristique du lanceur + ses
## bonus + sa croissance » — une seule formule, EffetCapacite.get_dd. Sans elle, le module ne pourrait pas
## remplacer l'écran, puisqu'il jouerait une difficulté fixe pour tous les effets.
##
## ⚠️⚠️ CES ESSAIS N'ONT AUCUN HASARD, et ils n'ont pas besoin d'en avoir : ils ne regardent pas si la cible
## RÉSISTE, mais QUELLE DIFFICULTÉ a été proposée au jet. Pour cela les règles sont DOUBLÉES — un espion qui note
## la difficulté reçue et répond « non, elle n'a pas résisté » — et l'attendu se DÉDUIT de la formule du jeu.
class ReglesQuiNotentLaDifficulte extends ReglesCombat:
	var difficulte_vue: int = -1
	## ⭐⭐⭐ LA SOURCE-ENTITÉ EST TRANSMISE AUSSI (13 janv. 2027) : c'est ce qui permet aux bonus d'objet « contre un
	## type d'entité » de lire le type du LANCEUR au jet de sauvegarde. L'espion la retient pour que l'essai le prouve.
	var source_entite_vue: FicheEntite = null

	## ⭐⭐ LA PORTE A CHANGÉ DE NOM (16 déc. 2026) : la couche lit désormais
	## `details_jet_de_sauvegarde`, qui mesure ET juge d'un seul dé (voir ReglesD20). Un espion qui ne
	## doublerait que l'ancienne fonction ne serait plus appelé du tout — et l'essai ne prouverait plus
	## rien, tout en restant vert. C'est le piège des doubles : ils doivent suivre la porte.
	func details_jet_de_sauvegarde(
		_cible: FicheEntite, _effet: EffetCapacite, difficulte: int, _source: FicheCapacite = null,
		_source_entite: FicheEntite = null
	) -> Dictionary:
		difficulte_vue = difficulte
		source_entite_vue = _source_entite
		return {
			"a_sauvegarde": true, "tire": true, "jet": 1, "valeur": 0,
			"dd": difficulte, "stat": "reflexe", "reussi": false,
		}


func test_la_difficulte_d_une_sauvegarde_vient_de_l_effet_quand_il_y_a_une_capacite() -> void:
	_debut("La difficulté de sauvegarde vient de l'effet quand une capacité la porte")

	var lanceur := _une_fiche("Le lanceur", 30)
	var victime := _une_fiche("La victime", 40)
	var regles := ReglesQuiNotentLaDifficulte.new()

	var effet := _un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "7")
	effet.sauvegarde = GameConstants.TypeSauvegarde.REFLEXE
	effet.si_reussite = GameConstants.EffetSauvegarde.DEMI_DEGATS
	var cap := FicheCapacite.new()
	cap.nom = "Sort à sauvegarde d'essai"
	cap.niveau_slot = 2

	var cibles: Array[FicheEntite] = [victime]
	var effets: Array[EffetCapacite] = [effet]
	ApplicationEffets.appliquer_et_rendre(
		effets, cibles, regles, true, 0, "", "", GameConstants.TypeSauvegarde.REFLEXE,
		GameConstants.Abilities.NONE, 0, lanceur, 0, [], cap
	)
	_egal(
		regles.difficulte_vue, effet.get_dd(lanceur, cap.niveau_slot, cap),
		"La difficulté jouée EST celle de l'effet (la formule du jeu, déduite ici)"
	)
	_egal(
		regles.source_entite_vue, lanceur,
		"⭐⭐ Le lanceur est transmis comme source-entité au jet de sauvegarde"
	)

	# ⚠️⚠️ ET SANS CAPACITÉ — un piège, un autel, une statue — c'est la difficulté de la SOURCE qui est jouée,
	# comme avant : c'est la garde qui rend ce pas inerte pour tout ce qui existait.
	var regles_du_piege := ReglesQuiNotentLaDifficulte.new()
	ApplicationEffets.appliquer_et_rendre(
		effets, cibles, regles_du_piege, true, 18, "", "", GameConstants.TypeSauvegarde.REFLEXE,
		GameConstants.Abilities.NONE, 0
	)
	_egal(
		regles_du_piege.difficulte_vue, 18,
		"Sans capacité, la difficulté annoncée par la source (18) est celle qui est jouée"
	)
	_egal(
		regles_du_piege.source_entite_vue, null,
		"…et sans lanceur, aucune source-entité n'est inventée"
	)

	_fin("La difficulté de sauvegarde vient de l'effet quand une capacité la porte")


## ⭐⭐⭐ LE VERDICT DE LA SAUVEGARDE DOIT SORTIR DU MODULE (14 déc. 2026) : c'est lui qui dira à l'écran si
## l'ÉTAT porté par un effet doit se poser (voir combat.gd, son `etat_refuse`). Sans ce champ, un écran qui
## délègue ne saurait plus qui a résisté — et il poserait l'état sur une cible qui l'a repoussé.
class ReglesOuLaCibleResiste extends ReglesCombat:
	## ⭐⭐ La même porte que l'espion ci-dessus : elle répond « oui, elle a résisté » — avec des nombres,
	## pour que la phrase du journal ait de quoi s'écrire (voir JournalDeCombat.detail_de_la_sauvegarde).
	func details_jet_de_sauvegarde(
		_cible: FicheEntite, _effet: EffetCapacite, difficulte: int, _source: FicheCapacite = null,
		_source_entite: FicheEntite = null
	) -> Dictionary:
		return {
			"a_sauvegarde": true, "tire": true, "jet": 20, "valeur": 0,
			"dd": difficulte, "stat": "vigueur", "reussi": true,
		}


func test_le_resultat_dit_qui_a_resiste() -> void:
	_debut("Le résultat dit qui a résisté à la sauvegarde de son effet")

	var effet := _un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "7")
	effet.sauvegarde = GameConstants.TypeSauvegarde.REFLEXE
	effet.si_reussite = GameConstants.EffetSauvegarde.ANNULE
	var cap := FicheCapacite.new()
	cap.nom = "Sort résistible d'essai"
	var effets: Array[EffetCapacite] = [effet]

	# 1. LA CIBLE RÉSISTE : la ligne le dit, et l'effet n'a donc rien produit.
	var cibles_durs: Array[FicheEntite] = [_une_fiche("La victime", 40)]
	var durs := ApplicationEffets.appliquer_et_rendre(
		effets, cibles_durs, ReglesOuLaCibleResiste.new(), true, 0, "", "",
		GameConstants.TypeSauvegarde.REFLEXE, GameConstants.Abilities.NONE, 0, _une_fiche("Le lanceur", 30), 0, [], cap
	)
	_verifier(durs.lignes[0]["resiste"], "La ligne dit que la cible a résisté")
	_egal(durs.lignes[0]["degats"], 0, "…et elle n'a donc rien encaissé")

	# 2. LA CIBLE SUBIT : le même sort, un autre verdict — et ce qui est encaissé vient du jeu, jamais d'un
	#    chiffre écrit ici (les règles doublées répondent « non, elle n'a pas résisté »).
	var cibles_molles: Array[FicheEntite] = [_une_fiche("Une autre", 40)]
	var molles := ApplicationEffets.appliquer_et_rendre(
		effets, cibles_molles, ReglesQuiNotentLaDifficulte.new(), true, 0, "", "",
		GameConstants.TypeSauvegarde.REFLEXE, GameConstants.Abilities.NONE, 0, _une_fiche("Le lanceur", 30), 0, [], cap
	)
	_verifier(not molles.lignes[0]["resiste"], "Sans résistance, la ligne dit le contraire")
	_verifier(int(molles.lignes[0]["degats"]) > 0, "…et l'effet a bien frappé")

	_fin("Le résultat dit qui a résisté à la sauvegarde de son effet")


## ⭐⭐⭐ LE DÉTAIL D'UN JET DE SAUVEGARDE EN d20 (16 déc. 2026, demande de l'auteur : « j'aimerais avoir le
## détail des jets de sauvegarde également en d20 (un peu comme les effets secondaires du d100) »).
##
## ⚠️ CE QU'ON ÉPROUVE EST LE MÉCANISME, PAS UNE DONNÉE : la règle lance son dé, lit la sauvegarde de la
## fiche, compare au DD et rend le tout. Aucun chiffre n'est écrit ici — le verdict se DÉDUIT de ce qu'elle a
## rendu. Les valeurs du catalogue (et l'équilibrage) peuvent bouger sans casser cet essai.
func test_le_detail_d_un_jet_de_sauvegarde_d20_dit_les_nombres() -> void:
	_debut("Le détail du jet de sauvegarde du d20 dit le dé, la valeur de la fiche et le DD")

	var cible := _une_fiche("La victime", 40)
	# ⭐⭐⭐ LA FICHE EST CONSTRUITE COMME LE JEU LA CONSTRUIT (16 déc. 2026). Sans `appliquer_race()` puis
	# `appliquer_definition_classe()`, les champs de sauvegarde d'une fiche montée à la main restent à ZÉRO :
	# elle affiche alors « Vigueur +0 » alors que RIEN n'est cassé. ⚠️ C'est ce demi-personnage qui m'a fait
	# accuser à tort le jet de sauvegarde d'un bug devant l'auteur — il m'a montré la capture du match de
	# `get_stat_totale`, où vigueur, reflexe et volonte sont bien listés. Cet essai ne doit plus pouvoir
	# retomber dedans : il monte un personnage complet, et il éprouve la COMPOSITION du total.
	cible.classe = GameConstants.Classes.CLERC
	cible.race = GameConstants.Races.HUMAIN
	cible.level = 1
	cible.edition = GameConstants.EditionD20.EDITION_5
	cible.sagesse = 16
	cible.appliquer_race()
	cible.appliquer_definition_classe()
	var regles := ReglesD20.new()
	var effet := _un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "7")
	effet.sauvegarde = GameConstants.TypeSauvegarde.VIGUEUR
	var dd := 25

	var details: Dictionary = regles.details_jet_de_sauvegarde(cible, effet, dd)
	_verifier(details["a_sauvegarde"], "L'effet demandait bien une sauvegarde")
	_verifier(details["tire"], "… et un dé a donc été lancé")
	_egal(details["dd"], dd, "La difficulté rendue est celle qu'on a proposée")
	_egal(details["stat"], "vigueur", "La sauvegarde jouée est celle que l'effet déclare")
	_egal(
		details["valeur"], cible.get_stat_totale("vigueur"),
		"La valeur lue est celle de la fiche (déduite ici, jamais écrite en dur)"
	)
	# ⭐⭐ ET ELLE PART DU CHAMP DE LA FICHE, qui n'existe que sur un personnage complet : c'est le piège du
	# 16 déc. 2026, où une fiche à moitié montée donnait « Vigueur +0 » sans que le jet ait rien de faux.
	_verifier(
		int(details["valeur"]) >= cible.vigueur,
		"Le total de la sauvegarde part du CHAMP de la fiche (la maîtrise, elle, est déjà dedans)"
	)
	_egal(
		details["reussi"], int(details["jet"]) + int(details["valeur"]) >= dd,
		"Le verdict est le dé plus la valeur, contre le DD : le mécanisme du d20, pas une donnée"
	)

	# Et la phrase, qui est ce que l'auteur LIT dans le combat.
	var phrase := JournalDeCombat.detail_de_la_sauvegarde(details)
	_verifier(phrase.contains(Traduction.texte(JournalDeCombat.MOT_DU_JET)), "La phrase nomme le jet")
	_verifier(phrase.contains("Vigueur"), "… la sauvegarde qui a encaissé")
	_verifier(phrase.contains("DD"), "… et la difficulté qu'il fallait atteindre")
	_egal(
		phrase.contains("réussi"), bool(details["reussi"]),
		"Le verdict écrit est bien celui que la règle a rendu"
	)

	# ⚠️ ET UN EFFET QUI NE DEMANDE RIEN : pas de dé, donc rien à raconter — le journal n'ajoute pas de
	# parenthèse vide (c'est ce qui laisse le d100, sans cette mécanique, exactement comme avant).
	var sans := _un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "7")
	var rien: Dictionary = regles.details_jet_de_sauvegarde(cible, sans, dd)
	_verifier(not rien["a_sauvegarde"], "Un effet sans sauvegarde n'en demande aucune")
	_verifier(not rien["tire"], "… et ne fait donc tirer aucun dé")
	_egal(JournalDeCombat.detail_de_la_sauvegarde(rien), "", "… et la phrase reste muette")

	_fin("Le détail du jet de sauvegarde du d20 dit le dé, la valeur de la fiche et le DD")


## ⭐⭐ LA TOURNURE QUI A FAIT MAL (16 déc. 2026). L'auteur a lu « Guerrier1 SE JETTE DE CÔTÉ : l'effet ne le
## touche pas » sur une résistance à un POISON : « ça fait un peu maladroit comme tournure ». Une sauvegarde
## n'est pas une esquive — et la ligne dit désormais que la cible RÉSISTE, en donnant le jet. C'est ici qu'on
## empêche la vieille phrase de revenir.
func test_resister_a_un_effet_ne_se_raconte_pas_comme_une_esquive() -> void:
	_debut("Résister à un effet se dit « résiste », jamais « se jette de côté »")

	var effet := _un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "7")
	effet.sauvegarde = GameConstants.TypeSauvegarde.VIGUEUR
	effet.si_reussite = GameConstants.EffetSauvegarde.ANNULE

	var seule: Array[FicheEntite] = [_une_fiche("Guerrier1", 40)]
	var un_seul: Array[EffetCapacite] = [effet]
	var phrases := ApplicationEffets.appliquer(
		un_seul, seule, ReglesOuLaCibleResiste.new(),
		true, 0, "", "", GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0
	)

	_verifier(phrases.size() > 0, "La résistance s'annonce")
	var ligne := phrases[0]
	_verifier(ligne.contains("résiste à l'effet"), "La phrase dit que la cible RÉSISTE")
	_verifier(
		not ligne.contains("se jette de côté"),
		"… et jamais qu'elle esquive : un poison ne s'esquive pas, il se subit (l'auteur, 16 déc. 2026)"
	)
	_verifier(
		ligne.contains(Traduction.texte(JournalDeCombat.MOT_DU_JET)),
		"… et elle donne le jet avec ses nombres, au lieu de le taire"
	)

	_fin("Résister à un effet se dit « résiste », jamais « se jette de côté »")


## ⭐⭐⭐ LA PORTE DE SECOURS (16 déc. 2026). Un système qui ne DÉTAILLE pas ses sauvegardes doit continuer
## d'être jugé par la sienne : le d100 est dans ce cas, et sa sauvegarde est bien réelle —
## `1d100 + Fix(caractéristique / 4)` contre le seuil de l'effet.
##
## ⚠️⚠️ QUAND LA COUCHE S'EST MISE À LIRE LE DÉTAIL, ELLE A CESSÉ D'APPELER L'ANCIENNE PORTE : sans la
## reprise, TOUTES les résistances du d100 auraient disparu sans un bruit — personne ne l'aurait vu, sinon
## une cible qui n'échappe plus jamais à rien. L'espion ci-dessous EST ce système-là : il ne double que
## l'ancienne fonction, et ne détaille rien.
class ReglesQuiNeDetaillePas extends ReglesCombat:
	## ⚠️ LA SIGNATURE A SUIVI LE PARENT (13 janv. 2027) : la sauvegarde reçoit aussi la source-entité (l'attaquant),
	## pour les bonus d'objet « contre un type d'entité ». Un double qui garde l'ancienne signature ne compile plus.
	func jet_de_sauvegarde_d_effet(
		_cible: FicheEntite, _effet: EffetCapacite, _difficulte: int, _source: FicheCapacite = null,
		_source_entite: FicheEntite = null
	) -> bool:
		return true


func test_un_systeme_qui_ne_detaille_pas_ses_sauvegardes_est_encore_juge() -> void:
	_debut("Un système qui ne détaille pas sa sauvegarde garde la sienne (la porte de secours)")

	var effet := _un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "7")
	effet.sauvegarde = GameConstants.TypeSauvegarde.VIGUEUR
	effet.si_reussite = GameConstants.EffetSauvegarde.ANNULE

	var victime := _une_fiche("La victime", 40)
	var seule: Array[FicheEntite] = [victime]
	var un_seul: Array[EffetCapacite] = [effet]
	var phrases := ApplicationEffets.appliquer(
		un_seul, seule, ReglesQuiNeDetaillePas.new(),
		true, 0, "", "", GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0
	)

	_verifier(phrases.size() > 0, "La résistance est annoncée")
	_verifier(phrases[0].contains("résiste à l'effet"), "… par la phrase de toujours")
	_egal(
		victime.pv_actuels, victime.pv_max,
		"… et la cible n'a rien encaissé : c'est bien SA sauvegarde qui a été jouée"
	)

	_fin("Un système qui ne détaille pas sa sauvegarde garde la sienne (la porte de secours)")


## ⭐⭐⭐ LA RIPOSTE : CE QU'UNE PASSIVE REND QUAND SON PORTEUR EST TOUCHÉ (décision de l'auteur, 17 déc. 2026 :
## « c'est uniquement sur une capacité passive qu'on a une riposte et sur une capacité active qu'on a un effet en
## touchant »).
##
## Le contrat, et c'est ce que ce test éprouve :
##   • une capacité ACTIVE qui touche applique ses effets à la CIBLE — c'est le cas depuis toujours, il n'a pas
##     bougé (voir les autres essais de ce fichier) ;
##   • une capacité PASSIVE porte une RIPOSTE : ses `effets_hit` tombent sur L'ATTAQUANT quand son porteur encaisse ;
##   • ⚠️ et un effet qui POSE UN ÉTAT n'est PAS une riposte : la passive l'applique déjà en permanence sur
##     elle-même (voir FicheEntite.traiter_debut_tour). Les 25 seules passives du catalogue qui portent des
##     `effets_hit` — les régénérations importées du bestiaire — sont exactement dans cette forme : aucune ne doit
##     se mettre à soigner celui qui frappe.
##
## ⚠️ Le test monte ses fiches, sa passive et ses effets : aucun fichier du catalogue n'est ouvert, et l'état
## qu'il pose dans le second cas n'existe même pas au catalogue — puisqu'il n'est jamais appliqué.
func test_la_riposte_d_une_passive_tombe_sur_l_attaquant() -> void:
	_debut("Une passive rend ce qu'elle porte quand son porteur encaisse — et un effet d'état n'en est pas une")

	var regles := GameState.get_regles()
	var coup: Array[EffetCapacite] = [
		_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "5")
	]

	# --- 1. LA RIPOSTE : un effet ordinaire dans les effets_hit d'une PASSIVE -----------------------------
	var epines := FicheCapacite.new()
	epines.nom = "Épines"
	epines.type = GameConstants.TypeCapacite.PASSIF
	epines.effets_hit.append(_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "6"))

	var herisson := _une_fiche("Le hérisson", 40)
	herisson.capacites_innées.append(epines)
	var frappeur := _une_fiche("Le frappeur", 40)
	var cibles: Array[FicheEntite] = [herisson]
	var riposte := ApplicationEffets.appliquer_et_rendre(
		coup, cibles, regles, false, 0, "", "une lame",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, frappeur
	)

	_egal(herisson.pv_actuels, 35, "Le coup a bien atteint le porteur de la passive")
	_egal(frappeur.pv_actuels, 34, "…et la passive lui a rendu SES dégâts : c'est la riposte")
	var dit_la_riposte := false
	for phrase in riposte.phrases:
		if str(phrase).contains("Riposte"):
			dit_la_riposte = true
	_verifier(dit_la_riposte, "Le journal le dit, et le nomme : la riposte a sa phrase")

	# --- 2. UN EFFET D'ÉTAT N'EST PAS UNE RIPOSTE --------------------------------------------------------
	var regeneration := _un_effet(GameConstants.Effect.HEAL, GameConstants.EffectTarget.HP, "10")
	regeneration.statuts_infliges = PackedStringArray(["un_etat_d_essai"])
	var passive := FicheCapacite.new()
	passive.nom = "Régénération d'essai"
	passive.type = GameConstants.TypeCapacite.PASSIF
	passive.effets_hit.append(regeneration)

	var bete := _une_fiche("La bête", 40)
	bete.capacites_innées.append(passive)
	bete.subir_degats(20)
	var autre_frappeur := _une_fiche("L'autre frappeur", 40)
	var blessee: Array[FicheEntite] = [bete]
	ApplicationEffets.appliquer_et_rendre(
		coup, blessee, regles, false, 0, "", "une lame",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, autre_frappeur
	)

	_egal(
		autre_frappeur.pv_actuels, 40,
		"Un effet qui POSE UN ÉTAT n'est pas une riposte : la passive l'applique déjà sur elle-même, "
		+ "et l'attaquant n'en reçoit rien"
	)
	_egal(bete.pv_actuels, 40 - 20 - 5, "…et seul le coup encaissé compte pour la bête")

	# --- 3. SANS LANCEUR, IL N'Y A PERSONNE À QUI RIPOSTER -----------------------------------------------
	var piege := ApplicationEffets.appliquer_et_rendre(
		coup, cibles, regles, false, 0, "", "des dards",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0
	)
	var dit_encore := false
	for phrase in piege.phrases:
		if str(phrase).contains("Riposte"):
			dit_encore = true
	_verifier(
		not dit_encore,
		"Un piège, un autel, une statue : personne n'attaque, donc personne ne riposte"
	)

	_fin("Une passive rend ce qu'elle porte quand son porteur encaisse")


## ⭐⭐⭐ LA RIPOSTE D'UN ÉTAT (demande de l'auteur, 17 déc. 2026 : « impossible de créer une capacité active qui
## serait un effet de protection et procurerait une riposte comme un bouclier de feu ou de froid — là on peut
## passer par un statut »).
##
## C'est la MÊME règle que pour une passive — ce que la créature rend à qui la touche —, mais la source est un
## ÉTAT, et c'est ce qui permet à un SORT d'en donner un : il pose l'état, l'état rend les coups. Une capacité
## ACTIVE ne le pourrait pas, ses effets tombant sur sa cible et jamais sur qui la frappe.
##
## ⚠️ Et c'est aussi ce qui distingue vraiment les deux sources : un effet qui POSE UN ÉTAT est ignoré dans les
## `effets_hit` d'une passive (elle l'applique déjà en permanence sur elle-même), mais il est une riposte
## parfaitement légitime ici — un bouclier de feu embrase qui le frappe.
func test_la_riposte_d_un_etat_tombe_sur_l_attaquant() -> void:
	_debut("Un état peut riposter, et un état qui en pose un autre en est une riposte légitime")

	var regles := GameState.get_regles()
	var coup: Array[EffetCapacite] = [
		_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "5")
	]

	# L'état de l'essai : une riposte de 4 points, et rien d'autre.
	var etat := Statut.new()
	etat.id = "essai_bouclier"
	etat.nom = "Bouclier d'essai"
	etat.effets_riposte.append(
		_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "4")
	)
	# ⚠️ LE CATALOGUE SE CONSTRUIT UNE SEULE FOIS, et sa construction commence par un clear() : on la déclenche
	# AVANT d'y ajouter l'état de l'essai, sinon il est effacé et get_statut rend null (voir Statuts._construire).
	Statuts.get_tous()
	Statuts._ajouter(etat)

	var porteuse := _une_fiche("La porteuse", 40)
	porteuse.appliquer_statut(etat.id, -1, "un sort", null, true, 0, false)
	var frappeur := _une_fiche("Le frappeur", 40)
	var cibles: Array[FicheEntite] = [porteuse]
	ApplicationEffets.appliquer_et_rendre(
		coup, cibles, regles, false, 0, "", "une lame",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, frappeur
	)
	_egal(porteuse.pv_actuels, 35, "Le coup a atteint la porteuse de l'état")
	_egal(frappeur.pv_actuels, 36, "…et l'état lui a rendu ses 4 points : c'est la riposte")

	# ⚠️⚠️ L'EFFET QUI POSE UN ÉTAT : ACCEPTÉ ICI, IGNORÉ DANS LES effets_hit D'UNE PASSIVE. C'est la différence
	# entre les deux sources, et elle est mesurable : le même effet, mis sur une passive, ne toucherait personne.
	var brulure := _un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "3")
	brulure.statuts_infliges = PackedStringArray(["un_etat_d_essai"])
	var embrase := Statut.new()
	embrase.id = "essai_embrasement"
	embrase.nom = "Embrasement d'essai"
	embrase.effets_riposte.append(brulure)
	Statuts._ajouter(embrase)

	var autre_porteuse := _une_fiche("L'autre porteuse", 40)
	autre_porteuse.appliquer_statut(embrase.id, -1, "un sort", null, true, 0, false)
	var autre_frappeur := _une_fiche("L'autre frappeur", 40)
	var deuxieme: Array[FicheEntite] = [autre_porteuse]
	ApplicationEffets.appliquer_et_rendre(
		coup, deuxieme, regles, false, 0, "", "une lame",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, autre_frappeur
	)
	_egal(
		autre_frappeur.pv_actuels, 37,
		"Un effet qui pose un état EST une riposte légitime ici : le feu du bouclier embrase qui le frappe"
	)

	# ⚠️⚠️ MAIS ON NE RIPOSTE QU'À UNE ATTAQUE : un allié qui SOIGNE la porteuse ne doit pas brûler. Sans cette
	# porte, mesurée en l'écrivant, la « Peau de flammes » transformait tout soin reçu en brûlure pour le soignant.
	var soin: Array[EffetCapacite] = [
		_un_effet(GameConstants.Effect.HEAL, GameConstants.EffectTarget.HP, "10")
	]
	var soigneur := _une_fiche("Le soigneur", 40)
	var avant_le_soin := porteuse.pv_actuels
	var a_soigner: Array[FicheEntite] = [porteuse]
	ApplicationEffets.appliquer_et_rendre(
		soin, a_soigner, regles, false, 0, "", "une prière",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, soigneur
	)
	_egal(
		soigneur.pv_actuels, 40,
		"Un soin n'est pas une attaque : le soignant ne reçoit RIEN de la riposte"
	)
	_egal(
		porteuse.pv_actuels, mini(avant_le_soin + 10, porteuse.pv_max),
		"…et le soin, lui, a bien été appliqué (plafonné par les PV maximum, comme partout)"
	)

	# ⚠️⚠️ ON REND LE CATALOGUE COMME ON L'A TROUVÉ (24 déc. 2026) : les DEUX états montés ci-dessus y
	# RESTAIENT, et la suite voisine (`test_statuts::test_catalogue`) les visitait ensuite — ils n'ont pas
	# de description (ce sont des états d'ESSAI), elle tombait donc à cause de nous. On les retire comme on
	# les a posés : `Statuts` n'a pas d'autre porte, ses deux tables sont `_statuts` et `_par_id`.
	for monte: Statut in [etat, embrase]:
		Statuts._statuts.erase(monte)
		Statuts._par_id.erase(monte.id)

	_fin("Un état peut riposter, et un état qui en pose un autre en est une riposte légitime")


## ⭐⭐⭐ UN EFFET DE TYPE RIPOSTE — LA SECONDE PORTE (demande de l'auteur, 17 déc. 2026 : « j'aimerais une autre
## porte possible (si on veut un scaling ne passant pas par un statut) : ce serait directement dans l'effet — un
## effet à l'enum qui serait "riposte". Elle lit les valeurs de l'effet (type_degats, formule, statut infligé,
## scaling, etc.)… ex un bouclier de feu qui procure 50 % de résistance (fixe) et 1d6 dégâts de riposte PAR NIVEAU
## du lanceur → on crée une capacité active avec 2 effets (durée X rounds) »).
##
## Quatre choses à éprouver, et les deux dernières sont ce que cette porte apporte :
##   • un effet RIPOSTE ne fait RIEN à sa cible sur le moment : il s'y INSCRIT, avec sa durée ;
##   • il tombe sur l'ATTAQUANT quand elle est frappée ;
##   • sa formule GRANDIT AVEC LE LANCEUR (paliers de niveau résolus à l'inscription) ;
##   • et il s'ÉTEINT quand ses tours sont écoulés — un bouclier n'est pas éternel.
##
## ⚠️ Le test monte son effet : aucun fichier du catalogue n'est ouvert, et les valeurs attendues sont celles que
## le moteur CALCULE (une formule montée par paliers), jamais une donnée recopiée.
func test_un_effet_riposte_s_inscrit_et_rend_les_coups() -> void:
	_debut("Un effet RIPOSTE s'inscrit, rend les coups plus tard, grandit avec le lanceur et s'éteint")

	var regles := GameState.get_regles()
	var coup: Array[EffetCapacite] = [
		_un_effet(GameConstants.Effect.DAMAGE, GameConstants.EffectTarget.HP, "5")
	]

	# La protection : « 1d6, un palier tous les 5 niveaux », comme un sort qui monte — et trois tours.
	var bouclier := EffetCapacite.new()
	bouclier.type = GameConstants.Effect.RIPOSTE
	bouclier.cible_stat = GameConstants.EffectTarget.HP
	bouclier.type_degats = GameConstants.TypeDegats.FEU
	bouclier.formule = "1d6"
	bouclier.level_scaling = 5
	bouclier.scaling_strength = "1d6"
	# ⚠️⚠️ LA DURÉE EST OBLIGATOIRE, ET PAS SEULEMENT LES TOURS (règle de l'auteur, 17 déc. 2026) : « INSTANT
	# prend effet immédiatement quels que soient ses réglages — du coup une riposte ou un effet de boost en
	# instant ne feraient rien, et c'est logique ». Le défaut étant INSTANT, une riposte s'écrit ROUNDS.
	bouclier.duree_type = GameConstants.EffectDuration.ROUNDS
	bouclier.duree_tours = 3
	var protection: Array[EffetCapacite] = [bouclier]

	var protege := _une_fiche("Le protégé", 60)
	var lanceur := _une_fiche("Le lanceur", 60)
	lanceur.level = 10
	var cibles: Array[FicheEntite] = [protege]
	ApplicationEffets.appliquer_et_rendre(
		protection, cibles, regles, false, 0, "", "Bouclier de feu",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, lanceur
	)

	_egal(protege.pv_actuels, 60, "Un effet RIPOSTE ne fait RIEN à sa cible sur le moment")
	_egal(protege.get_ripostes_actives().size(), 1, "…il s'INSCRIT sur elle")
	_egal(
		str(protege.get_ripostes_actives()[0]["effet"].formule), "1d6 + 1d6 + 1d6",
		"…et sa formule a été résolue avec le niveau du lanceur : niveau 10, un palier tous les 5, donc trois dés"
	)

	# Le frappeur encaisse la riposte — jamais le protégé, qui la portait.
	var frappeur := _une_fiche("Le frappeur", 60)
	ApplicationEffets.appliquer_et_rendre(
		coup, cibles, regles, false, 0, "", "une lame",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, frappeur
	)
	_egal(protege.pv_actuels, 60 - 5, "Le coup a atteint le protégé")
	_verifier(
		frappeur.pv_actuels < 60 and frappeur.pv_actuels >= 60 - 18,
		"…et la riposte inscrite lui est tombée dessus : 3d6 de feu, donc entre 3 et 18 points (%d perdus)"
		% [60 - frappeur.pv_actuels]
	)

	# ⚠️ LA DURÉE : trois tours déclarés, et la protection s'éteint AU TROISIÈME début de tour.
	protege.traiter_debut_tour()
	protege.traiter_debut_tour()
	_egal(protege.get_ripostes_actives().size(), 1, "Deux tours passés : la protection tient encore")
	protege.traiter_debut_tour()
	_egal(protege.get_ripostes_actives().size(), 0, "…et au troisième, ses tours sont écoulés")

	var dernier := _une_fiche("Le dernier frappeur", 60)
	ApplicationEffets.appliquer_et_rendre(
		coup, cibles, regles, false, 0, "", "une lame",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, dernier
	)
	_egal(dernier.pv_actuels, 60, "Qui frappe après l'échéance n'encaisse plus rien")

	_fin("Un effet RIPOSTE s'inscrit, rend les coups plus tard, grandit avec le lanceur et s'éteint")


## ⭐⭐⭐ LA DURÉE QUI GRANDIT AVEC LE LANCEUR (17 déc. 2026, demande de l'auteur : « pour la durée ok avec ces
## deux champs… un sort qui dure par exemple 1 round/niveau ? »).
##
## Deux règles à éprouver, et la seconde est celle qui protège tout le reste du jeu :
##   • les paliers s'ajoutent À LA DURÉE DE DÉPART — celle que l'effet annonce, sinon celle de l'état qu'il pose ;
##   • ⚠️ et RIEN ne bouge quand la durée est INSTANT ou PERMANENT, ni quand le lanceur n'a pas de niveau : c'est
##     la règle de l'auteur (« INSTANT prend effet immédiatement quels que soient ses réglages… et PERMANENT
##     existe tant qu'il n'est pas dissipé »).
##
## ⚠️ L'état de l'essai est MONTÉ ici (aucun identifiant du catalogue), et la durée attendue se DÉDUIT de la
## sienne : le test ne recopie aucune valeur.
func test_la_duree_d_un_effet_grandit_avec_le_lanceur() -> void:
	_debut("Un effet peut durer plus longtemps avec le niveau — sauf en instantané ou en permanent")

	Statuts.get_tous()
	var etat := Statut.new()
	etat.id = "essai_duree"
	etat.nom = "Bénédiction d'essai"
	etat.duree_tours = 4
	Statuts._ajouter(etat)

	var regles := GameState.get_regles()

	# --- 1. LES PALIERS S'AJOUTENT À LA DURÉE DE L'ÉTAT (l'effet n'en annonce aucune) ----------------------
	var posant := EffetCapacite.new()
	posant.type = GameConstants.Effect.STATUT
	posant.statuts_infliges = PackedStringArray([etat.id])
	posant.duree_type = GameConstants.EffectDuration.ROUNDS
	posant.duree_scaling = 5
	posant.duree_scaling_strength = 1
	var effets: Array[EffetCapacite] = [posant]

	var lanceur := _une_fiche("Le lanceur", 40)
	lanceur.level = 15
	var cible := _une_fiche("La cible", 40)
	var cibles: Array[FicheEntite] = [cible]
	ApplicationEffets.appliquer_et_rendre(
		effets, cibles, regles, false, 0, "", "une bénédiction",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, lanceur
	)

	_egal(
		int(cible.etats_actifs[0]["tours_restants"]), etat.duree_tours + 3,
		"Quinze niveaux, un palier tous les 5 : la durée de l'état PLUS ses trois paliers"
	)

	# --- 2. RIEN NE BOUGE EN INSTANTANÉ, EN PERMANENT, NI SANS NIVEAU DE LANCEUR ---------------------------
	var instantane := posant.duplicate()
	instantane.duree_type = GameConstants.EffectDuration.INSTANT
	_egal(
		instantane.duree_effective(15, etat.duree_tours), -1,
		"INSTANT prend effet immédiatement, quels que soient ses réglages : il n'y a rien à faire grandir"
	)
	var permanent := posant.duplicate()
	permanent.duree_type = GameConstants.EffectDuration.PERMANENT
	_egal(
		permanent.duree_effective(15, etat.duree_tours), -1,
		"PERMANENT existe tant qu'on ne le dissipe pas : il ne se compte pas en tours"
	)
	_egal(
		posant.duree_effective(0, etat.duree_tours), -1,
		"…et sans niveau de lanceur, il n'y a aucun palier à compter"
	)

	# ⚠️⚠️ ON REND LE CATALOGUE COMME ON L'A TROUVÉ (24 déc. 2026) : cet état monté RESTAIT dans le
	# catalogue, et la suite voisine (`test_statuts::test_catalogue`) le visitait ensuite — il n'a pas de
	# description (c'est un état d'ESSAI), elle tombait donc à cause de nous. On le retire, exactement comme
	# on l'a posé : `Statuts` n'a pas de porte pour le faire, ses deux tables sont `_statuts` et `_par_id`.
	Statuts._statuts.erase(etat)
	Statuts._par_id.erase(etat.id)

	_fin("Un effet peut durer plus longtemps avec le niveau — sauf en instantané ou en permanent")


## ==============================================================================
## ⭐⭐⭐⭐⭐ UNE PHRASE N'EST PAS UNE POSE : LES ÉTATS POSÉS SE MESURENT (5 janv. 2027).
##
## Retour de l'auteur : « vérifie les affichages flottants en mode de combat classique … des états affichés qui
## n'ont pas été infligés, « MOR » entre autres ». ⚠️⚠️ LA MESURE A DONNÉ LA CAUSE, ET ELLE EST ICI : quand un état
## ne peut pas être posé — la cible y est INSENSIBLE, elle le porte déjà, ou elle est morte — `appliquer_statut`
## écrit quand même une PHRASE (« Ragnar : insensible à Mort », « … résiste à Poison ») et rend la main SANS RIEN
## POSER. L'écran, lui, ne jugeait que la phrase : il affichait donc le sigle d'un état que personne ne portait.
## Son autre critère — `resiste` — ne bouge pas non plus, puisque l'immunité n'est pas une sauvegarde.
##
## ⭐⭐ LA CORRECTION SE LIT DANS CE FICHIER : la ligne d'un couple (effet, cible) porte maintenant `etats_poses`,
## la DIFFÉRENCE des deux photographies de la cible (voir ResultatEffets.ajouter). C'est la même doctrine que les
## dégâts, qui ne sont pas recopiés de ce que l'effet croit faire mais mesurés : l'écran et le journal LISENT.
##
## ⚠️ Rien n'est ouvert du catalogue — l'état est monté ici, et il repart comme il est venu.
func test_les_etats_poses_se_mesurent_ils_ne_se_devinent_pas() -> void:
	_debut("Les états posés se mesurent, ils ne se devinent pas")

	# L'état d'essai : c'est sa PROPRIÉTÉ qui compte (poser un état, voir s'il tient), jamais un identifiant du
	# catalogue, qui vit et change sans nous.
	var etat := Statut.new()
	etat.id = "essai_etat_mesure"
	etat.nom = "État d'essai"
	etat.duree_tours = 5
	Statuts._ajouter(etat)

	var posant := EffetCapacite.new()
	posant.type = GameConstants.Effect.STATUT
	posant.statuts_infliges = PackedStringArray([etat.id])
	var effets: Array[EffetCapacite] = [posant]
	var regles := GameState.get_regles()

	# --- 1. UNE CIBLE ORDINAIRE REÇOIT L'ÉTAT, ET LA LIGNE LE DIT --------------------------------------------
	var cible := _une_fiche("La cible", 30)
	var cibles: Array[FicheEntite] = [cible]
	var resultat := ApplicationEffets.appliquer_et_rendre(
		effets, cibles, regles, false, 0, "", "un essai",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, null
	)
	_verifier(cible.a_le_statut(etat.id), "L'état est réellement sur la cible")
	_egal(resultat.lignes.size(), 1, "Une ligne par couple (effet, cible)")
	var posees: PackedStringArray = resultat.lignes[0].get("etats_poses", PackedStringArray())
	_verifier(
		posees.has(etat.id), "La ligne MESURE l'état posé : « %s »" % str(posees)
	)

	# --- 2. UNE CIBLE INSENSIBLE NE REÇOIT RIEN, ET LA LIGNE LE DIT AUSSI ------------------------------------
	# ⚠️ C'EST LE CAS DU DÉFAUT : c'est là que l'écran affichait un sigle pour rien.
	var insensible := _une_fiche("L'insensible", 30)
	insensible.statuts_immunises = PackedStringArray([etat.id])
	var cibles_insensibles: Array[FicheEntite] = [insensible]
	var resultat_refus := ApplicationEffets.appliquer_et_rendre(
		effets, cibles_insensibles, regles, false, 0, "", "un essai",
		GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE, 0, null
	)
	_verifier(not insensible.a_le_statut(etat.id), "Une cible insensible ne reçoit rien")
	_egal(
		(resultat_refus.lignes[0].get("etats_poses", PackedStringArray()) as PackedStringArray).size(), 0,
		"La ligne ne dit donc AUCUN état posé : c'est ce que l'écran lit désormais"
	)
	_verifier(
		not bool(resultat_refus.lignes[0].get("resiste", false)),
		"⚠️ …et son verdict de sauvegarde n'a PAS changé : `resiste` ne pouvait pas le dire"
	)
	# ⭐⭐⭐ LA CAUSE, NOIR SUR BLANC : le module a bien écrit une phrase — celle du refus. Un écran qui jugeait sur
	# « la phrase n'est pas vide » (c'était le cas de celui des armes, voir combat.gd::_annoncer_statut_d_attaque)
	# affichait donc un sigle alors que rien n'avait été posé.
	var a_dit_le_refus := false
	for phrase in (resultat_refus.lignes[0]["phrases"] as Array):
		if str(phrase).contains(etat.nom):
			a_dit_le_refus = true
	_verifier(a_dit_le_refus, "Le journal DIT le refus (« insensible à … ») : une phrase, pas une pose")

	# --- 3. LE CHEMIN D'UNE ARME, QUI EST CELUI DU DÉFAUT D'ORIGINE -----------------------------------------
	# `ActionsDeCombat.appliquer_un_etat` rend la phrase que l'écran des armes affichait en même temps que son
	# sigle : les deux cas se mesurent donc de la même façon — sur la cible, et nulle part ailleurs.
	var touchee := _une_fiche("La touchée", 30)
	var phrase_pose := ActionsDeCombat.appliquer_un_etat(touchee, etat.id, "une lame", null, 0)
	_verifier(not phrase_pose.is_empty(), "L'état d'une arme rend bien une phrase…")
	_verifier(touchee.a_le_statut(etat.id), "…et là, l'état est réellement posé")
	var protégée := _une_fiche("La protégée", 30)
	protégée.statuts_immunises = PackedStringArray([etat.id])
	var phrase_refus := ActionsDeCombat.appliquer_un_etat(protégée, etat.id, "une lame", null, 0)
	_verifier(not phrase_refus.is_empty(), "Sur une cible insensible, il rend AUSSI une phrase…")
	_verifier(
		not protégée.a_le_statut(etat.id),
		"…alors que rien n'est posé : c'est CETTE mesure que le sigle doit suivre"
	)

	# ⚠️ ON REND LE CATALOGUE COMME ON L'A TROUVÉ (même raison que le test du dessus) : l'état monté ici reste
	# dans le catalogue et la suite voisine le visiterait.
	Statuts._statuts.erase(etat)
	Statuts._par_id.erase(etat.id)

	_fin("Les états posés se mesurent, ils ne se devinent pas")
