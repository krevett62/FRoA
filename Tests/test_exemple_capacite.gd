extends Node

## LA CAPACITÉ D'EXEMPLE (`Resources/Powers/exemples/morsure_putride.tres`) ÉPROUVÉE DE BOUT EN BOUT.
##
## Ce fichier ne se contente pas de charger un .tres : c'est la CHAÎNE COMPLÈTE qu'il mesure — une
## capacité qui frappe (ses dés, puis la caractéristique de son lanceur), qui inflige un ÉTAT DU
## CATALOGUE, et cet état qui vit ensuite sa vie en heures. Trois pièces de trois endroits différents
## doivent s'emboîter, et rien d'autre ne le vérifierait.
##
## ⚠️ Les nombres attendus sont ceux de l'EXEMPLE, pas ceux du moteur : c'est un contrat de données,
## comme le ferait un test d'import. Si l'exemple change, ce fichier doit suivre.

const CHEMIN := "res://Resources/Powers/exemples/morsure_putride.tres"
const ETAT := "disease"

var echecs: Array[String] = []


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


func _exemple() -> FicheCapacite:
	return load(CHEMIN)


## ⭐⭐⭐ LES ÉTATS QU'UNE CAPACITÉ POSE, OÙ QU'ILS VIVENT, LUS PAR LEURS DEUX PORTES : d'abord la RÈGLE
## (`FicheCapacite.get_etat_pose` — le groupe du classeur, sinon le premier effet qui en porte un), puis les
## EFFETS eux-mêmes (`EffetCapacite.les_etats_infliges`, qui en portent autant qu'ils veulent). ⚠️ Le champ
## singulier `statut_inflige` a été RETIRÉ le 5 janv. 2027 : l'essai ne lit donc plus jamais un endroit, il
## interroge les deux portes qui existent encore.
func _etats_poses(capacite: FicheCapacite) -> PackedStringArray:
	var poses := PackedStringArray()
	if capacite == null:
		return poses
	var seul := capacite.get_etat_pose()
	if not seul.is_empty():
		poses.append(seul)
	for effet: EffetCapacite in capacite.get_effets_pour(true):
		if effet == null:
			continue
		for identifiant in effet.les_etats_infliges():
			if not poses.has(identifiant):
				poses.append(identifiant)
	return poses


## ==============================================================================
## 1. LE FICHIER LUI-MÊME
## ==============================================================================

func test_l_exemple_se_charge() -> void:
	_debut("La capacité d'exemple est un .tres valide, tel qu'un auteur l'écrirait")
	var cap := _exemple()
	_verifier(cap != null, "Le .tres se charge")
	if cap == null:
		_fin("La capacité d'exemple est un .tres valide, tel qu'un auteur l'écrirait")
		return
	_egal(cap.id, "morsure_putride", "Son identifiant")
	_egal(cap.nom, "Morsure putride", "…et son nom")
	_egal(cap.systeme, GameConstants.SystemeRegles.D20, "Elle appartient au système d20")
	_egal(cap.cible, GameConstants.Target.ENEMY, "Elle vise un ennemi")
	_egal(cap.portee, GameConstants.Distance.CLOSE, "…au contact")
	_verifier(
		_etats_poses(cap).has(ETAT),
		"…et elle NOMME l'état qu'elle inflige (porté par son effet de garde) : %s"
			% ", ".join(_etats_poses(cap))
	)
	_verifier(
		Statuts.existe(ETAT),
		"…qui existe au catalogue — sinon le journal dirait « État inconnu »"
	)
	_egal(cap.effets_hit.size(), 2, "Deux effets : les dégâts, puis la garde de la maladie")
	_egal(cap.effets.size(), 0, "…et rien qui parte sur un coup raté")
	_fin("La capacité d'exemple est un .tres valide, tel qu'un auteur l'écrirait")


## ==============================================================================
## 2. « 1d6 + FORCE » : LES DÉS, PUIS LA CARACTÉRISTIQUE DU LANCEUR
## ==============================================================================

func test_les_degats_ajoutent_la_force() -> void:
	_debut("Un effet écrit « 1d6 » et la Force de son lanceur fait le reste")

	var cap := _exemple()
	if cap == null:
		_fin("Un effet écrit « 1d6 » et la Force de son lanceur fait le reste")
		return
	var degats: EffetCapacite = cap.effets_hit[0]
	_egal(degats.type, GameConstants.Effect.DAMAGE, "Le premier effet fait des dégâts")
	_egal(degats.cible_stat, GameConstants.EffectTarget.HP, "…sur les PV")
	_egal(degats.formule, "1d6", "Sa formule est un dé de six")
	_egal(degats.stat_effet, GameConstants.Abilities.STRENGTH, "…et la FORCE s'y ajoute")

	# ⚠️ LE DÉFAUT N'AJOUTE RIEN : un effet qu'on vient de créer ne doit pas lire l'Intelligence de
	# son lanceur. C'est le piège que ce champ a failli tendre : il était déclaré avec INTELLIGENCE
	# pour défaut, et personne ne le lisait — le jour où le moteur l'a lu, tous les pouvoirs du jeu
	# auraient gagné un modificateur que personne n'avait écrit.
	var neuf := EffetCapacite.new()
	_egal(neuf.stat_effet, GameConstants.Abilities.NONE, "Un effet neuf n'ajoute aucune caractéristique")

	var fort := FicheEntite.new()
	fort.nom = "Fort"
	fort.force = 18
	var faible := FicheEntite.new()
	faible.nom = "Faible"
	faible.force = 10
	_egal(
		fort.get_modificateur("force") - faible.get_modificateur("force"), 4,
		"Force 18 contre Force 10 : quatre points d'écart"
	)

	# ⭐ LA MESURE, ET SANS DÉ : on remplace le « 1d6 » par un « 4 » fixe, donc les deux lanceurs
	# frappent le MÊME nombre — tout l'écart vient de la caractéristique, et il doit valoir son
	# modificateur exactement.
	var fixe: EffetCapacite = degats.duplicate()
	fixe.formule = "4"
	_egal(
		fort.valeur_d_un_effet(fixe), 4 + fort.get_modificateur("force"),
		"Le total du fort : les dés, plus sa Force"
	)
	_egal(
		faible.valeur_d_un_effet(fixe), 4 + faible.get_modificateur("force"),
		"…et celui du faible, avec la sienne"
	)
	var sans: EffetCapacite = fixe.duplicate()
	sans.stat_effet = GameConstants.Abilities.NONE
	_egal(fort.valeur_d_un_effet(sans), 4, "Sans caractéristique déclarée, il ne reste que la formule")

	# ⭐ ET LES DÉS RESTENT DES DÉS : « 1d6 » se relance à chaque coup, dans ses bornes, Force comprise.
	var mini_attendu := 1 + fort.get_modificateur("force")
	var maxi_attendu := 6 + fort.get_modificateur("force")
	for i in range(30):
		var tirage := fort.valeur_d_un_effet(degats)
		if tirage < mini_attendu or tirage > maxi_attendu:
			echecs.append("1d6 + Force sort de ses bornes : %d" % tirage)
			break

	_fin("Un effet écrit « 1d6 » et la Force de son lanceur fait le reste")


## ==============================================================================
## 3. LA MALADIE QU'ELLE INFLIGE : ELLE VIT SES DOUZE HEURES
## ==============================================================================

func test_la_maladie_de_l_exemple() -> void:
	_debut("La maladie de l'exemple ronge la Constitution toutes les douze heures")

	var statut := Statuts.get_statut(ETAT)
	_verifier(statut != null, "L'état « %s » est au catalogue" % ETAT)
	if statut == null:
		_fin("La maladie de l'exemple ronge la Constitution toutes les douze heures")
		return
	_egal(statut.etat, GameConstants.States.DISEASE, "C'est la maladie générique du catalogue")

	# L'exemple ne duplique pas la maladie : il POSE l'état générique et lui donne ses réglages
	# propres (cible, formule, période, durée, sauvegarde) — la mécanique des réglages de l'état posé.
	var cap := _exemple()
	_verifier(cap != null, "La capacité d'exemple se charge")
	if cap == null or cap.effets_hit.size() < 2:
		_fin("La maladie de l'exemple ronge la Constitution toutes les douze heures")
		return
	var source: EffetCapacite = cap.effets_hit[1]
	_verifier(source.les_etats_infliges().has(ETAT), "Son effet de garde nomme l'état générique")
	_egal(source.duree_type, GameConstants.EffectDuration.HOURS, "Sa durée se compte en heures")
	_egal(source.duree_tours, 72, "…trois jours")
	_egal(source.periode_de_l_etat_heures, 12.0, "Sa période est de douze heures")
	_egal(source.formule_de_l_etat, "1d2", "Sa formule est de 1d2")
	_verifier(source.remplacer_la_cible_de_l_etat, "Elle remplace la caractéristique rongée")
	_egal(source.cible_de_l_etat, GameConstants.EffectTarget.CON, "…par la CONSTITUTION")
	_egal(source.dd_fixe, 16, "Sa difficulté est de 16")
	_egal(source.sauvegarde, GameConstants.TypeSauvegarde.VIGUEUR, "…sur une sauvegarde de Vigueur")

	# ⚠️ ON COUPE LA RÉSISTANCE LE TEMPS DE MESURER LE RONGE — un dé de plus rendrait ce test
	# instable — et on la rendra exactement comme on l'a trouvée.
	var resistance := statut.resiste_au_tic
	statut.resiste_au_tic = false
	var systeme_avant := GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D20

	var malade := FicheEntite.new()
	malade.nom = "Témoin"
	malade.pv_max = 40
	malade.pv_actuels = 40
	malade.constitution = 16
	_egal(malade.get_stat_totale("constitution"), 16, "Constitution de départ")

	malade.appliquer_statut(ETAT, -1, "Morsure putride", source, false, 0, true)
	var entree := malade.etats_actifs[0]
	_egal(float(entree.get("heures_restantes", 0.0)), 72.0, "La maladie posée tient trois jours")
	_egal(float(entree.get("periode_heures", 0.0)), 12.0, "…et ronge toutes les douze heures")
	var ronge: EffetCapacite = entree.get("effet")
	_verifier(ronge != null, "L'entrée porte l'effet retenu")
	if ronge != null:
		_egal(ronge.cible_stat, GameConstants.EffectTarget.CON, "…la CONSTITUTION")
		_egal(ronge.formule, "1d2", "…de 1d2")
		_verifier(ronge.declencher_chaque_tour, "…à chaque tic")
	_egal(int(entree.get("jet_seuil", 0)), 16, "La sauvegarde de l'effet (DD 16) est portée par l'entrée")
	_egal(entree.get("jet_sauvegarde"), GameConstants.TypeSauvegarde.VIGUEUR, "…sur une sauvegarde de Vigueur")
	_egal(malade.get_stat_totale("constitution"), 16, "Elle ne ronge PAS à la pose : elle attend sa période")
	_egal(malade.pv_actuels, 40, "…et elle ne touche pas les PV : ce n'est pas un poison")

	# Un combat ne l'use pas : c'est une maladie, elle se compte en heures de ville.
	for tour in range(3):
		malade.traiter_debut_tour()
	_egal(malade.get_stat_totale("constitution"), 16, "Trois tours de combat ne la font pas ronger")

	malade.avancer_le_temps(11.0)
	_egal(malade.get_stat_totale("constitution"), 16, "Onze heures : pas encore l'heure")
	malade.avancer_le_temps(1.0)
	var apres := malade.get_stat_totale("constitution")
	_verifier(apres <= 15 and apres >= 14, "Douze heures : elle ronge de 1d2 (16 → %d)" % apres)
	_verifier(malade.a_le_statut(ETAT), "…et la maladie est TOUJOURS là")

	# Le remède la lève ENTIÈREMENT, et rend ce qu'elle a pris.
	_egal(malade.retirer_statut(ETAT), 1, "Le soin lève la maladie")
	_egal(malade.get_stat_totale("constitution"), 16, "…et la Constitution revient entière")

	statut.resiste_au_tic = resistance
	GameState.systeme_de_regles = systeme_avant
	_fin("La maladie de l'exemple ronge la Constitution toutes les douze heures")
