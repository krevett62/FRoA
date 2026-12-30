extends Node
## ==============================================================================
## L'IMPORT DES MONSTRES DE WIZARDRY V (Outils/wizardry_vers_tres.gd)
## ==============================================================================
##
## ⭐⭐⭐ CE TEST LIT LE FICHIER D'ORIGINE, il ne recopie rien. Les 174 créatures, leur formule de
## PV, leur AC et leur ToHit sont relus depuis « Docs/XML/wizardry V monsters.txt » à chaque
## exécution, et comparés à ce qui est écrit dans Resources/Monsters/d20_wizardry. C'est la seule
## façon de savoir que la conversion tient : si l'auteur retouche le fichier, si une fiche est
## supprimée ou si quelqu'un écrit à la main une fiche avec une mauvaise CA, ce test le dit.
##
## ⚠️ IL N'ÉCRIT RIEN : il n'appelle jamais `importer()`, il charge les fiches qui existent déjà.
## Un test qui lancerait l'import éprouverait son propre travail.
##
## ⚠️ IL PASSE PAR L'INDEX, PAS PAR LE NOM : le fichier contient TROIS doublons (deux Golems, deux
## Air Elementals, deux Assassins) que l'outil numérote. C'est `identifiants_des_fiches` qui le dit
## — le test ne refait pas ce calcul, il le relit, sinon il comparerait les deux lignes du fichier
## à la seule fiche `golem.tres` et crierait à tort.
##
## ⭐ LES VALEURS DE L'OUTIL SONT LUES : `ECART_AC` vient de l'outil, les moyennes de dés passent
## par sa fonction, et les états infligés se vérifient contre le catalogue vivant (`Statuts`).

const OUTIL := preload("res://Outils/wizardry_vers_tres.gd")

var _creatures: Array[Dictionary] = []
var _fiches: PackedStringArray = PackedStringArray()

var _reussites: int = 0
var _echecs: PackedStringArray = PackedStringArray()


func _debut(quoi: String) -> void:
	_echecs.clear()
	print("--- %s" % quoi)
	_charger()


## Les créatures du fichier et les identifiants des fiches qu'elles ont produites, dans le même
## ordre — c'est l'outil qui les apparie.
func _charger() -> void:
	if not _creatures.is_empty():
		return
	var texte := FileAccess.get_file_as_string(OUTIL.CHEMIN_TXT)
	if texte.is_empty():
		return
	_creatures = OUTIL._parser(texte)
	_fiches = OUTIL.identifiants_des_fiches(_creatures)


func _chemin(index: int) -> String:
	if index < 0 or index >= _fiches.size():
		return ""
	return "%s/%s.tres" % [OUTIL.DOSSIER_SORTIE, _fiches[index]]


func _egal(obtenu: Variant, attendu: Variant, quoi: String) -> void:
	if obtenu == attendu:
		_reussites += 1
		return
	_echecs.append("%s (obtenu %s, attendu %s)" % [quoi, str(obtenu), str(attendu)])


func _verifier(condition: bool, quoi: String) -> void:
	if condition:
		_reussites += 1
		return
	_echecs.append(quoi)


func _fin(quoi: String) -> void:
	if _echecs.is_empty():
		print("    OK  %s" % quoi)
		return
	print("    ECHEC  %s" % quoi)
	for e in _echecs:
		print("        - %s" % e)
	push_warning("test_import_wizardry : %s" % quoi)


## Le fichier se parse-t-il en entier, sans créature perdue ?
func test_le_fichier_se_parse_en_entier() -> void:
	_debut("Le fichier de Wizardry se parse en entier")
	_verifier(_creatures.size() > 100, "le fichier donne plus de cent créatures (%d)" % _creatures.size())
	_egal(_fiches.size(), _creatures.size(), "chaque créature a reçu un identifiant")

	var sans_nom := 0
	var sans_pv := 0
	var sans_degats := 0
	var sans_magie := 0
	for c in _creatures:
		if str(c["nom"]).strip_edges().is_empty():
			sans_nom += 1
		if str(c["hp"]).find("d") < 0:
			sans_pv += 1
		if str(c["degats"]).is_empty():
			sans_degats += 1
		if str(c["magic_resist"]).find("/") < 0:
			sans_magie += 1
	_egal(sans_nom, 0, "aucune créature sans nom")
	_egal(sans_pv, 0, "aucune créature sans notation de PV")
	_egal(sans_degats, 0, "aucune créature sans attaque (« Atk Damage »)")
	_egal(sans_magie, 0, "aucune créature sans son couple « MagicResist% »")
	_fin("Le fichier de Wizardry se parse en entier")


## Chaque créature du fichier a-t-elle SA fiche ?
func test_chaque_creature_a_sa_fiche() -> void:
	_debut("Chaque créature du fichier a sa fiche")
	var manquantes := PackedStringArray()
	for index in _creatures.size():
		var chemin := _chemin(index)
		if chemin.is_empty() or not ResourceLoader.exists(chemin):
			manquantes.append("%s (%s)" % [_creatures[index]["nom"], chemin])
	_egal(manquantes.size(), 0, "toutes les fiches existent — manquantes : %s" % str(manquantes))
	_verifier(_creatures.size() > 0, "le fichier a livré au moins une créature")
	_fin("Chaque créature du fichier a sa fiche")


## ⭐⭐⭐ LA RÈGLE DE L'ARMURE : CA(d20) = ECART_AC - AC du fichier. C'est le seul point de conversion
## que l'auteur a validé, et il se vérifie ici sur les 174 fiches d'un coup.
func test_la_conversion_de_l_armure() -> void:
	_debut("La CA vaut l'écart de l'outil moins l'AC du fichier")
	var fautives := PackedStringArray()
	var lues := 0
	for index in _creatures.size():
		var chemin := _chemin(index)
		if chemin.is_empty() or not ResourceLoader.exists(chemin):
			continue
		var monstre: FicheEntite = load(chemin)
		if monstre == null:
			continue
		lues += 1
		var ac: int = int(_creatures[index]["ac"])
		var attendue: int = OUTIL.ECART_AC - ac
		if monstre.classe_armure != attendue:
			fautives.append("%s : %d au lieu de %d (AC %d du fichier)" % [
				_creatures[index]["nom"], monstre.classe_armure, attendue, ac])
	_egal(fautives.size(), 0, "toutes les CA sont justes — fautives : %s" % str(fautives))
	_verifier(lues > 0, "au moins une fiche a été lue (%d)" % lues)
	_fin("La CA vaut l'écart de l'outil moins l'AC du fichier")


## ⭐⭐ LES PV FIDÈLES : la formule du fichier dans `hd`, et sa MOYENNE dans `pv_max`.
func test_les_pv_sont_la_formule_et_sa_moyenne() -> void:
	_debut("Les PV sont la formule du fichier et sa moyenne")
	var fautives := PackedStringArray()
	for index in _creatures.size():
		var chemin := _chemin(index)
		if chemin.is_empty() or not ResourceLoader.exists(chemin):
			continue
		var monstre: FicheEntite = load(chemin)
		if monstre == null:
			continue
		var formule := str(_creatures[index]["hp"])
		if monstre.hd != formule:
			fautives.append("%s : hd « %s » au lieu de « %s »" % [_creatures[index]["nom"], monstre.hd, formule])
			continue
		var moyenne: int = OUTIL._moyenne_des_des(formule)
		if monstre.pv_max != moyenne:
			fautives.append("%s : %d PV au lieu de %d (moyenne de %s)" % [
				_creatures[index]["nom"], monstre.pv_max, moyenne, formule])
	_egal(fautives.size(), 0, "tous les PV sont fidèles — fautifs : %s" % str(fautives))
	_fin("Les PV sont la formule du fichier et sa moyenne")


## ⭐⭐⭐ LES DEUX CHIFFRES DE « MagicResist% » (correction de l'auteur, 17 déc. 2026). Le fichier en donne
## DEUX, et ce ne sont pas deux fois la même chose :
##
##   • le PREMIER est la RM des sorts qui FRAPPENT → `FicheEntite.mr` ;
##   • le SECOND celle des sorts qui INFLIGENT UN ÉTAT → `FicheEntite.statuts_resistance`.
##
## ⚠️⚠️ LE SECOND PARTAIT DANS `dissimulation` AVANT LA CORRECTION, et c'est la seule valeur fausse de tout
## l'import — l'auteur l'avait annoncée. Ce test la mesure donc des deux côtés : ce que la fiche porte
## DOIT être le chiffre du fichier, et la dissimulation ne doit PAS être touchée par cet import.
##
## ⚠️ Il ne recopie rien : le couple est relu dans le fichier d'origine, comme le reste de cette suite.
func test_les_deux_resistances_magiques() -> void:
	_debut("Le couple « MagicResist% » devient la RM et la résistance aux états")
	var fautives := PackedStringArray()
	var avec_second := 0
	var lues := 0
	for index in _creatures.size():
		var chemin := _chemin(index)
		if chemin.is_empty() or not ResourceLoader.exists(chemin):
			continue
		var monstre: FicheEntite = load(chemin)
		if monstre == null:
			continue
		lues += 1
		var morceaux: PackedStringArray = str(_creatures[index]["magic_resist"]).split("/")
		var attendu_mr: int = morceaux[0].to_int()
		var attendu_statuts: int = morceaux[1].to_int() if morceaux.size() > 1 else 0
		if monstre.mr != attendu_mr:
			fautives.append("%s : RM %d au lieu de %d" % [monstre.nom, monstre.mr, attendu_mr])
		if monstre.statuts_resistance != attendu_statuts:
			fautives.append("%s : résistance aux états %d au lieu de %d" % [
				monstre.nom, monstre.statuts_resistance, attendu_statuts])
		# ⚠️ ET LA DISSIMULATION RESTE À ZÉRO : c'est le cœur de la correction, et la seule chose que ce
		# test affirme sur elle — le fichier de Wizardry ne dit rien des coups qui se jettent.
		if monstre.dissimulation != 0:
			fautives.append("%s : dissimulation %d alors que le fichier n'en donne aucune" % [
				monstre.nom, monstre.dissimulation])
		if attendu_statuts > 0:
			avec_second += 1
	_egal(fautives.size(), 0, "les deux chiffres sont au bon endroit — fautives : %s" % str(fautives))
	_verifier(lues > 0, "au moins une fiche a été lue (%d)" % lues)
	# Un témoin : si le fichier n'en donnait qu'un seul à toutes ses créatures, le test ci-dessus
	# passerait sans rien éprouver. Le fichier en porte de deux sortes, et on le VÉRIFIE.
	_verifier(avec_second > 0, "des créatures portent un second chiffre non nul (%d)" % avec_second)
	_fin("Le couple « MagicResist% » devient la RM et la résistance aux états")


## Les fiches sont-elles complètes, et l'AI-bit vient-il bien du pourcentage du fichier ?
func test_les_fiches_sont_completes() -> void:
	_debut("Les fiches sont complètes et l'AI-bit vient du fichier")
	var sans_sprite := 0
	var sans_description := 0
	var sans_capacite := 0
	var sans_nom_inconnu := 0
	var ai_bits_faux := PackedStringArray()
	for index in _creatures.size():
		var chemin := _chemin(index)
		if chemin.is_empty() or not ResourceLoader.exists(chemin):
			continue
		var monstre: FicheEntite = load(chemin)
		if monstre == null:
			continue
		if monstre.sprite == null:
			sans_sprite += 1
		if monstre.description.strip_edges().is_empty():
			sans_description += 1
		if monstre.capacites_innées.is_empty():
			sans_capacite += 1
		if monstre.nom_inconnu.strip_edges().is_empty():
			sans_nom_inconnu += 1
		# ⭐ L'AI-BIT EST LE POURCENTAGE DU FICHIER, mais SEULEMENT celui des aptitudes qui donnent
		# un POUVOIR : « Can steal » ne l'alimente pas, c'est un simple référencement sans mécanique,
		# et la créature qui ne sait que voler garde donc le défaut du moteur.
		var pourcentage := _pourcentage_de_pouvoir(_creatures[index])
		if pourcentage > 0 and monstre.ai_bit != clampi(pourcentage, 0, 100):
			ai_bits_faux.append("%s : %d au lieu de %d" % [monstre.nom, monstre.ai_bit, pourcentage])
	_egal(sans_sprite, 0, "toutes les fiches ont un sprite (générique à défaut)")
	_egal(sans_description, 0, "toutes les fiches gardent la trace du fichier d'origine")
	_egal(sans_capacite, 0, "toutes les fiches portent au moins une capacité")
	_egal(sans_nom_inconnu, 0, "toutes les fiches ont leur « nom non identifié »")
	_egal(ai_bits_faux.size(), 0, "tous les AI-bit suivent le pourcentage — fautifs : %s" % str(ai_bits_faux))
	_fin("Les fiches sont complètes et l'AI-bit vient du fichier")


## ⭐⭐⭐ LE DRAIN DE NIVEAU EST UNE PORTE FERMÉE, ET C'EST TOUT SON INTÉRÊT : l'auteur a demandé qu'il
## ne se retire QUE au temple ou par un sort rarissime. Ce test éprouve les deux moitiés de la
## promesse : un Dispel universel et un remède de catégorie ne le touchent pas, et le geste explicite
## du temple (`retirer_statut`, celui que ServicesDuTemple emploie vraiment) l'emporte.
func test_le_drain_de_niveau_ne_cède_qu_au_temple() -> void:
	_debut("Le Drain de niveau résiste aux Dispel et aux remèdes, et tombe au temple")

	var etat: Statut = load("res://Resources/Statuts/level_drained.tres")
	_verifier(etat != null, "l'état level_drained existe")
	if etat == null:
		_fin("Le Drain de niveau résiste aux Dispel et aux remèdes, et tombe au temple")
		return
	# ⭐ L'ÉTAT DU CATALOGUE EST LU, pas recopié : c'est lui qui décide de la porte.
	_egal(etat.etat, GameConstants.States.LEVEL_DRAINED, "il porte bien l'état LEVEL_DRAINED de l'énuméré")
	# ⭐⭐⭐ LE CRAN DU MILIEU, demandé par l'auteur : il ACCEPTE d'être levé (dispellable), mais
	# SEULEMENT par une levée qui nomme une de ses catégories. Les deux champs, lus ici.
	_egal(etat.dispellable, true, "il accepte d'être levé (« dispellable »)")
	_egal(etat.dispellable_seulement_si_nomme, true, "…mais seulement si on le NOMME")
	_verifier(not etat.categorie.is_empty(), "il a donc une catégorie nommable (« %s »)" % etat.categorie)
	_verifier(etat.effets.size() > 0, "il porte ses propres effets (%d)" % etat.effets.size())

	# ⭐ LE COMPORTEMENT, sur une fiche vivante : le moteur pose l'état ET ses effets.
	var marque := FicheEntite.new()
	marque.nom = "Cobaye"
	marque.pv_max = 50
	marque.pv_actuels = 50
	marque.appliquer_statut(etat.id)
	_verifier(marque.get_statuts_actifs().has(etat.id), "l'état est bien posé sur la fiche")
	_egal(marque.dissiper_les_etats(), 0, "un Dispel universel ne le lève pas")
	_verifier(marque.get_statuts_actifs().has(etat.id), "…l'état est toujours là")
	_egal(marque.dissiper_les_etats(PackedStringArray(["boost"])), 0,
		"un Dispel qui nomme une AUTRE catégorie ne le lève pas non plus")
	_verifier(marque.dissiper_les_etats(PackedStringArray([etat.categorie])) > 0,
		"un Dispel qui NOMME sa catégorie l'emporte — c'est la potion rare de l'auteur")
	_verifier(not marque.get_statuts_actifs().has(etat.id), "…et l'état a disparu")

	# ⭐ ET LE TEMPLE : son service existe, il lève cet état, et il se paie par niveau drainé.
	var service := ServicesDuTemple.get_service("drain")
	_verifier(service != null, "le temple propose un service de réparation")
	_egal(service.leve if service != null else "", etat.id, "…qui lève bien cet état")
	_egal(service.par_niveau if service != null else false, true, "…et qui se paie par niveau drainé")
	_fin("Le Drain de niveau résiste au Dispel universel, cède sur son nom, et le temple le répare")


## ⭐⭐⭐ TOUTES LES ATTAQUES SPÉCIALES SONT GARDÉES, CHACUNE AVEC SA CHANCE — et c'est DÉDUIT du fichier et
## de l'OUTIL, jamais d'une valeur recopiée ici.
##
## ⚠️⚠️ AVANT LE 18 DÉC. 2026, LE MOTEUR NE POSAIT QU'UN ÉTAT PAR ATTAQUE : l'outil gardait donc le plus
## grave (sa table de gravité) et signalait les autres. L'état vit maintenant DANS l'effet qui le porte
## (`EffetCapacite.statuts_infliges`, dont le singulier `statut_inflige` a été RETIRÉ le 5 janv. 2027),
## donc la ligne du fichier est suivie à la lettre — le Laughing Kettle en annonce six, et la fiche les porte toutes.
func test_toutes_les_attaques_speciales_sont_gardees() -> void:
	_debut("Toutes les attaques spéciales d'une ligne sont importées, chacune avec ses chances")

	# ⭐ L'ÉTAT DU DRAIN DE NIVEAU EST TROUVÉ PAR SA PROPRIÉTÉ — c'est celui que le TEMPLE répare, payé par
	# niveau drainé (voir le test du Drain de niveau, plus haut) : son identifiant n'est pas écrit ici.
	var service := ServicesDuTemple.get_service("drain")
	var etat_du_drain := service.leve if service != null else ""
	_verifier(not etat_du_drain.is_empty(), "le catalogue a un état de Drain de niveau (celui du temple)")

	var fautives := PackedStringArray()
	var creatures_a_verifier := 0
	var chances_verifiees := 0
	for index in _creatures.size():
		var annonces := _etats_annonces(_creatures[index])
		if not etat_du_drain.is_empty() and str(_creatures[index]["sur_touche"]).find("level drain") >= 0:
			annonces.append(etat_du_drain)
		if annonces.is_empty():
			continue
		creatures_a_verifier += 1
		var chemin := _chemin(index)
		if chemin.is_empty() or not ResourceLoader.exists(chemin):
			continue
		var monstre: FicheEntite = load(chemin)
		if monstre == null:
			continue
		var portes := _etats_portes_par_les_effets(monstre)
		for identifiant in annonces:
			if not portes.has(identifiant):
				fautives.append("%s : « %s » annoncé par le fichier, absent de la fiche" % [
					monstre.nom, identifiant])
		# ⭐⭐⭐⭐⭐ UN EFFET PORTE AUTANT D'ÉTATS QU'IL VEUT (5 janv. 2027) : on relit sa liste par sa porte
		# unique (`les_etats_infliges`) et on confronte la chance de l'effet à la table de l'outil, pour
		# chacun. Le champ singulier qui les portait a été RETIRÉ.
		for effet in _effets_porteurs(monstre):
			for identifiant in effet.les_etats_infliges():
				if not OUTIL.CHANCES_DES_ETATS.has(identifiant):
					continue
				chances_verifiees += 1
				var attendue: int = int(OUTIL.CHANCES_DES_ETATS[identifiant])
				if effet.chance != attendue:
					fautives.append("%s : « %s » à %d %% au lieu de %d %% (la chance de l'outil)" % [
						monstre.nom, identifiant, effet.chance, attendue])

	_verifier(
		creatures_a_verifier > 0,
		"le fichier a des créatures à attaques spéciales (%d)" % creatures_a_verifier
	)
	_egal(
		fautives.size(), 0,
		"chaque spécialité annoncée est importée, avec la chance de l'outil (%d chances vérifiées) — fautives : %s" % [
			chances_verifiees, str(fautives)]
	)
	_fin("Toutes les attaques spéciales d'une ligne sont importées, chacune avec ses chances")


## ⭐⭐⭐ CHAQUE ÉTAT VIT DANS UN EFFET DE SA FICHE (5 janv. 2027) : l'état d'un souffle endormeur
## (« Breath (Sleep) » avec « sleep ») est porté par un effet de la fiche, et non plus par un champ de la
## capacité. ⚠️ Le champ singulier `FicheCapacite.statut_inflige` que le fichier employait après la refonte du
## 18 déc. 2026 a été RETIRÉ du moteur — la migration est donc structurelle, et ce qui reste à éprouver, c'est
## que l'état de souffle annoncé par les Notes soit bien dans un effet, et pas perdu.
##
## ⚠️ Le champ d'une ARME, d'un PIÈGE, d'un ÉVÉNEMENT ou d'un pouvoir du CLASSEUR n'est pas concerné : cet
## import ne produit que des fiches de d20_wizardry.
func test_aucun_etat_ne_reste_dans_l_ancien_champ() -> void:
	_debut("Aucun état de souffle de l'import n'est perdu : chacun vit dans un effet")
	var fautives := PackedStringArray()
	var souffles_verifies := 0
	for index in _creatures.size():
		var chemin := _chemin(index)
		if chemin.is_empty() or not ResourceLoader.exists(chemin):
			continue
		var monstre: FicheEntite = load(chemin)
		if monstre == null:
			continue
		# L'ÉTAT D'UN SOUFFLE annoncé par les Notes est porté par un effet de sa fiche.
		var portes := _etats_portes_par_les_effets(monstre)
		for identifiant in _etats_des_souffles(_creatures[index]):
			souffles_verifies += 1
			if not portes.has(identifiant):
				fautives.append("%s : l'état de souffle « %s » n'est porté par aucun effet" % [
					monstre.nom, identifiant])
	_verifier(souffles_verifies > 0, "le fichier a des souffles qui infligent un état (%d)" % souffles_verifies)
	_egal(
		fautives.size(), 0,
		"chaque état vit dans un effet, souffles compris — fautives : %s" % str(fautives)
	)
	_fin("Aucun état de souffle de l'import n'est perdu : chacun vit dans un effet")


## Les états DU CATALOGUE qu'un SOUFFLE annonce — « Breath attack(50%, Sleep) » : l'élément est un état du
## catalogue quand ce n'est pas un élément de dégâts (le feu, le poison, le froid... restent des éléments).
## ⚠️ « Poison » est un ÉLÉMENT pour un souffle, pas un état : c'est le CATALOGUE et la table d'éléments de
## l'OUTIL qui en décident, jamais une liste écrite ici.
func _etats_des_souffles(creature: Dictionary) -> PackedStringArray:
	var trouves := PackedStringArray()
	var re := RegEx.create_from_string("\\(\\s*\\d+%\\s*,\\s*(?<element>[^)]+)\\)")
	for note in creature["speciales"]:
		var texte := str(note)
		if not texte.begins_with("Breath attack"):
			continue
		var trouve := re.search(texte)
		if trouve == null:
			continue
		var mot := trouve.get_string("element").strip_edges()
		if OUTIL.ELEMENTS_DES_SOUFFLES.has(mot) or not Statuts.existe(mot.to_lower()):
			continue
		if not trouves.has(mot.to_lower()):
			trouves.append(mot.to_lower())
	return trouves


## Les états DU CATALOGUE qu'une ligne « On hit, chance for:… » annonce, lus avec la table de l'OUTIL —
## jamais écrits ici. Une parenthèse peut s'ouvrir sur une ligne et se fermer sur la suivante
## (« level drain(1) »), donc on coupe sur l'ouvrante, comme l'outil le fait lui-même.
func _etats_annonces(creature: Dictionary) -> PackedStringArray:
	var trouves := PackedStringArray()
	var texte := str(creature["sur_touche"])
	if texte.is_empty():
		return trouves
	var morceaux := texte.split(":", true, 1)
	if morceaux.size() < 2:
		return trouves
	for mot in morceaux[1].split(","):
		var cle := mot.strip_edges().to_lower()
		var ouvrante := cle.find("(")
		if ouvrante > 0:
			cle = cle.substr(0, ouvrante)
		cle = cle.replace("(", "").replace(")", "").strip_edges()
		if not OUTIL.ETATS_DU_FICHIER.has(cle):
			continue
		var identifiant: String = OUTIL.ETATS_DU_FICHIER[cle]
		if not trouves.has(identifiant):
			trouves.append(identifiant)
	return trouves


## Les effets d'attaque qui PORTENT un état — c'est là que les attaques spéciales vivent depuis le
## 18 déc. 2026. ⭐⭐⭐⭐⭐ L'ÉTAT SE LIT PAR SA PORTE UNIQUE (5 janv. 2027) : `les_etats_infliges` réunit la
## liste `statuts_infliges` (le champ singulier `statut_inflige` a été RETIRÉ) et la nettoie des vides.
func _effets_porteurs(monstre: FicheEntite) -> Array[EffetCapacite]:
	var porteurs: Array[EffetCapacite] = []
	for capacite in monstre.capacites_innées:
		if capacite == null:
			continue
		for effet in capacite.effets_hit:
			if effet != null and not effet.les_etats_infliges().is_empty():
				porteurs.append(effet)
	return porteurs


## Les états DISTINCTS que les effets d'une fiche portent, sans doublon.
func _etats_portes_par_les_effets(monstre: FicheEntite) -> PackedStringArray:
	var portes := PackedStringArray()
	for effet in _effets_porteurs(monstre):
		for identifiant in effet.les_etats_infliges():
			if not portes.has(identifiant):
				portes.append(identifiant)
	return portes


## ⭐⭐⭐ LE NIVEAU EST LE NOMBRE DE DÉS DE VIE — demande de l'auteur, 18 déc. 2026 : « j'aimerais que tu
## règles le niveau du monstre sur son nombre de dv (ex 3d8+2 -> niveau 3, 24d4+40 -> niveau 24) ».
##
## ⚠️ Le nombre attendu est DÉDUIT du fichier par ce test, pas lu dans l'outil : si sa règle changeait de
## sens, le test le dirait. Et jamais par `to_int()` : Godot y IGNORE les lettres, donc « 1d2+0 » vaudrait
## 120 (mesuré) — le nombre est celui ÉCRIT EN TÊTE de la formule.
func test_le_niveau_est_le_nombre_de_des_de_vie() -> void:
	_debut("Le niveau d'un monstre est son nombre de dés de vie")
	var fautives := PackedStringArray()
	var maximum := 0
	for index in _creatures.size():
		var attendu := _des_de_vie(str(_creatures[index]["hp"]))
		maximum = maxi(maximum, attendu)
		var chemin := _chemin(index)
		if chemin.is_empty() or not ResourceLoader.exists(chemin):
			continue
		var monstre: FicheEntite = load(chemin)
		if monstre == null:
			continue
		if monstre.level != attendu:
			fautives.append("%s : niveau %d au lieu de %d (dés de vie %s)" % [
				monstre.nom, monstre.level, attendu, monstre.hd])
	_verifier(maximum > 1, "le fichier a des créatures de plus d'un dé de vie (jusqu'à %d)" % maximum)
	_egal(
		fautives.size(), 0,
		"chaque fiche porte son nombre de dés de vie comme niveau — fautives : %s" % str(fautives)
	)
	_fin("Le niveau d'un monstre est son nombre de dés de vie")


## Le nombre de dés de vie d'une formule du fichier : le nombre ÉCRIT EN TÊTE (« 3d8+2 » donne 3,
## « 24d4+40 » donne 24). ⚠️ Pas `to_int()` : Godot y ignore les caractères non numériques, et la même
## formule donnerait 120.
func _des_de_vie(formule: String) -> int:
	var re := RegEx.create_from_string("^\\s*(\\d+)")
	var trouve := re.search(formule)
	if trouve == null:
		return 0
	return trouve.get_string(1).to_int()


## Le plus haut pourcentage annoncé par les notes qui donnent un POUVOIR : les sorts, les souffles et
## l'appel à l'aide. Le pourcentage de « Can steal » ne compte pas (il n'y a rien à déclencher).
func _pourcentage_de_pouvoir(creature: Dictionary) -> int:
	var maximum := 0
	for note in creature["speciales"]:
		var texte := str(note)
		if texte.begins_with("Spells") or texte.begins_with("Breath attack") \
			or texte.begins_with("Can call"):
			maximum = maxi(maximum, OUTIL._pourcentage(texte))
	return maximum


## ⭐⭐⭐ AUCUN ÉTAT INFLIGÉ N'EST INVENTÉ : chacun est cherché dans le catalogue vivant.
func test_les_etats_infliges_sont_au_catalogue() -> void:
	_debut("Chaque état infligé existe au catalogue")
	var connus := {}
	for statut in Statuts.get_tous():
		connus[statut.id] = true

	var etats_vus := {}
	var inconnus := PackedStringArray()
	for index in _creatures.size():
		var chemin := _chemin(index)
		if chemin.is_empty() or not ResourceLoader.exists(chemin):
			continue
		var monstre: FicheEntite = load(chemin)
		if monstre == null:
			continue
		for capacite in monstre.capacites_innées:
			if capacite == null:
				continue
			# ⚠️ LES DEUX PORTES SONT RELUES (5 janv. 2027) : l'état que la CAPACITÉ pose, par sa règle
			# (`get_etat_pose` — le groupe du classeur, sinon le premier effet), et ceux que ses EFFETS
			# portent (`les_etats_infliges`). Le champ singulier `statut_inflige` des deux a été RETIRÉ ; un
			# état lu par l'une ou l'autre porte doit être au catalogue.
			var infliges := PackedStringArray()
			var pose := capacite.get_etat_pose()
			if not pose.is_empty():
				infliges.append(pose)
			for effet in capacite.get_effets_pour(true):
				if effet == null:
					continue
				for identifiant in effet.les_etats_infliges():
					infliges.append(identifiant)
			for identifiant in infliges:
				etats_vus[identifiant] = true
				if not connus.has(identifiant):
					inconnus.append("%s -> %s" % [monstre.nom, identifiant])
	_egal(inconnus.size(), 0, "tous les états infligés sont au catalogue — inconnus : %s" % str(inconnus))
	_verifier(etats_vus.size() > 0, "au moins un état est infligé par les fiches (%d)" % etats_vus.size())
	_fin("Chaque état infligé existe au catalogue")
