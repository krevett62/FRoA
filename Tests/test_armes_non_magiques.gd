extends Node

## LES ARMES NON MAGIQUES DU BESTIAIRE d20 (8 janv. 2027) — la garde de la passe
## `Outils/armes_non_magiques_des_monstres.gd`.
##
## ⚠️⚠️ CE QUE CES FACES PROTÈGENT : le compendium de 5e protège certains monstres « from NONMAGICAL weapons » — une
## épée ordinaire ne les entame pas, une épée MAGIQUE si. L'import ne gardait que les trois types, à leur
## pourcentage : la créature résistait donc à TOUT, sans distinction. La passe a déplacé ces protections du
## dictionnaire `resistances` (qui n'a pas de catégorie, donc tient devant tout le monde) vers un EFFET de catégorie
## COMMUN, que `rarete_perce` laisse traverser par MAGIQUE et au-dessus.
##
## ⭐⭐⭐ AUCUNE VALEUR N'EST RECOPIÉE ICI : les types, les pourcentages et les catégories se lisent dans la DONNÉE et
## dans l'énuméré (`GameConstants.Rarete`). L'essai éprouve le MÉCANISME — l'ordinaire s'arrête, le magique passe —
## et il continuera de le dire vrai le jour où l'auteur changera une valeur, ajoutera une créature ou touchera à
## l'échelle. Il ne dit RIEN du nombre de fiches concernées : c'est une donnée, elle bouge.
##
## ⚠️ IL NE CHARGE QUE LES FICHES DU SUJET : un premier tri sur le TEXTE (l'effet partagé y est nommé) évite
## d'ouvrir les 737 fiches du bestiaire à chaque exécution.

var echecs: Array[String] = []

## Les deux bestiaires venus du compendium de 5e (celui de Wizardry vient d'un autre jeu : aucune de ses fiches ne
## porte la condition).
const RACINES: PackedStringArray = [
	"res://Resources/Monsters/d20_custom",
	"res://Resources/Monsters/d20_edited",
]

## Le nom de l'effet partagé, tel qu'il s'écrit dans les fiches : c'est LUI qui désigne les fiches du sujet.
const MARQUE: String = "Resource_armes_non_magiques"


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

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


## Les chemins des fiches du sujet : celles qui CITENT la capacité d'armes non magiques (lecture du texte seul).
func _fiches_du_sujet() -> Array[String]:
	var chemins: Array[String] = []
	for racine in RACINES:
		for fichier in DirAccess.get_files_at(racine):
			if not fichier.ends_with(".tres"):
				continue
			var chemin := "%s/%s" % [racine, fichier]
			if FileAccess.get_file_as_string(chemin).contains(MARQUE):
				chemins.append(chemin)
	return chemins


## La fiche porte-t-elle la capacité de ce nom (les DEUX moitiés de la règle : « Armes non magiques » arrête
## l'ordinaire, « Armes magiques » divise ce qui la traverse) ?
func _porte(fiche: FicheEntite, nom: String) -> bool:
	for cap in fiche.get_capacites_passives():
		if cap.nom == nom:
			return true
	return false


## La protection physique que porte cette fiche, ou `null` : c'est la CAPACITÉ nommée qui la porte.
func _protection_de(fiche: FicheEntite) -> EffetCapacite:
	for cap in fiche.get_capacites_passives():
		if cap.nom != "Armes non magiques":
			continue
		for eff in cap.effets:
			if eff == null:
				continue
			if eff.type == GameConstants.Effect.IMMUNITE_TYPE_DEGATS \
					or eff.cible_stat == GameConstants.EffectTarget.RESISTANCE:
				return eff
	return null


## ==============================================================================
## LA PROTECTION : L'ORDINAIRE S'ARRÊTE, LE MAGIQUE PASSE
## ==============================================================================

## ⭐⭐⭐⭐⭐ LA FACE PORTEUSE — sur CHAQUE fiche corrigée, et pour CHAQUE type qu'elle protège : un coup d'arme
## ORDINAIRE (aucune catégorie) ne passe pas, une arme MAGIQUE passe entièrement. C'est la distinction que l'auteur a
## demandée, et elle se vérifie par `ReglesCombat.mitiger` — la voie réelle des dégâts, pas un total qu'on lit.
func test_une_arme_non_magique_s_arrete_et_une_magique_passe() -> void:
	_debut("Sur chaque monstre corrigé, l'arme ordinaire s'arrête et l'arme magique passe")
	var magique := GameConstants.Rarete.MAGIQUE
	var corrigees := 0
	var types_eprouves := 0
	for chemin in _fiches_du_sujet():
		var fiche: FicheEntite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
		if fiche == null:
			echecs.append("%s : fiche illisible" % chemin)
			continue
		var protection := _protection_de(fiche)
		if protection == null:
			echecs.append("%s : cite la capacité mais ne porte AUCUN effet de protection" % chemin)
			continue
		corrigees += 1
		_verifier(
			int(protection.rarete) != int(GameConstants.Rarete.AUCUN),
			"%s : la protection ne se prononce pas (AUCUN) — elle tiendrait devant les armes magiques" % chemin
		)
		for type_degat in protection.types_degats_proteges:
			types_eprouves += 1
			var ordinaire := ReglesCombat.mitiger(20, type_degat, fiche).degats
			var enchante := ReglesCombat.mitiger(20, type_degat, fiche, magique).degats
			_verifier(
				ordinaire < 20,
				"%s : 20 dégâts de type %d passent ENTIERS à l'arme ordinaire, qui devait s'arrêter" % [
					chemin, int(type_degat)]
			)
			# ⭐⭐⭐ L'ARME MAGIQUE TRAVERSE LA PROTECTION, ET C'EST LA SEULE CHOSE QUE LA PREMIÈRE MOITIÉ PROMET.
			# ⚠️ ELLE N'EST PLUS TOUJOURS 20 ENTIERS : une créature peut avoir EN PLUS sa propre résistance aux armes
			# magiques (la Demiliche — « resist: bludgeoning, piercing, and slashing from MAGIC weapons » de 5e), et
			# c'est alors elle qui divise ce qui passe (voir `test_la_demiliche_encaisse_moins_des_armes_magiques`).
			# ⭐⭐⭐⭐⭐ ET DEPUIS LE 10 JANV. 2027, LA PROTECTION PEUT EXIGER UNE MATIÈRE EN PLUS DE SA CATÉGORIE (le
			# « that aren't SILVERED / ADAMANTINE » du compendium, voir `FicheEntite.matiere_qui_perce` et
			# `GameConstants.protection_percee`) : c'est le ET de l'auteur, donc l'arme doit être MAGIQUE **et** de
			# cette matière-là. Sans matière nommée, la catégorie seule suffit — comme avant.
			var matiere_exigee: GameConstants.Matiere = protection.matiere_qui_perce
			if matiere_exigee != GameConstants.Matiere.AUCUNE:
				_verifier(
					enchante < 20,
					"%s : la protection nomme la matière %s EN PLUS de sa catégorie — une arme magique SANS elle ne devait pas percer (type %d)" % [
						chemin, GameConstants.get_nom_matiere(matiere_exigee), int(type_degat)]
				)
				var autre_matiere: GameConstants.Matiere = GameConstants.Matiere.ADAMANTINE \
					if matiere_exigee == GameConstants.Matiere.ARGENT else GameConstants.Matiere.ARGENT
				var avec_la_matiere := ReglesCombat.mitiger(20, type_degat, fiche, magique, matiere_exigee).degats
				var avec_une_autre := ReglesCombat.mitiger(20, type_degat, fiche, magique, autre_matiere).degats
				_verifier(
					avec_la_matiere > enchante and avec_la_matiere > 0,
					"%s : une arme MAGIQUE et %s devait traverser la protection de type %d — obtenu %d" % [
						chemin, GameConstants.get_nom_matiere(matiere_exigee), int(type_degat), avec_la_matiere]
				)
				_egal(
					avec_une_autre, enchante,
					"%s : une AUTRE matière ne perce pas davantage (type %d)" % [chemin, int(type_degat)]
				)
			elif _porte(fiche, "Armes magiques"):
				_verifier(
					enchante > ordinaire and enchante > 0,
					"%s : une arme MAGIQUE devait TRAVERSER la protection de type %d — obtenu %d contre %d à l'ordinaire" % [
						chemin, int(type_degat), enchante, ordinaire]
				)
			else:
				# ⚠️ UNE VULNÉRABILITÉ SUR LE MÊME TYPE EST AUTRE CHOSE : la Momie seigneuriale et le Rakshasa sont
				# immunisés aux armes ordinaires ET vulnérables à un des trois types (contondant −25, perforant −25).
				# L'immunité de niveau COMMUN est franchie par l'arme magique, et c'est alors la FAIBLESSE qui parle
				# (20 → 25). Ce qui est promis ici, c'est que le magique TRAVERSE la protection : voir aussi
				# `test_la_vulnerabilite_reprend_son_effet_sous_l_arme_magique`.
				if int(fiche.resistances.get(int(type_degat), 0)) < 0:
					_verifier(
						enchante > ordinaire and enchante > 0,
						"%s : une arme MAGIQUE devait traverser la protection de type %d — obtenu %d contre %d à l'ordinaire" % [
							chemin, int(type_degat), enchante, ordinaire]
					)
				else:
					_egal(
						enchante, 20,
						"%s : une arme MAGIQUE devait passer entièrement (type %d)" % [chemin, int(type_degat)]
					)
	_verifier(corrigees > 0, "Aucune fiche corrigée trouvée — la passe a-t-elle été effacée ?")
	print("    (%d fiches, %d types éprouvés)" % [corrigees, types_eprouves])
	_fin("Sur chaque monstre corrigé, l'arme ordinaire s'arrête et l'arme magique passe")


## ⭐⭐⭐ AUCUNE PROTECTION N'EST COMPTÉE DEUX FOIS : le type déplacé est SORTI du dictionnaire `resistances`. S'il y
## restait, la créature arrêterait AUSSI l'arme magique — par le dictionnaire, qui ne se perce pas — et la correction
## ne servirait à rien.
func test_le_type_deplace_n_est_pas_reste_dans_le_dictionnaire() -> void:
	_debut("Le type déplacé a quitté le dictionnaire des résistances (aucun compte double)")
	var fautives := 0
	for chemin in _fiches_du_sujet():
		var fiche: FicheEntite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
		if fiche == null:
			continue
		var protection := _protection_de(fiche)
		if protection == null:
			continue
		for type_degat in protection.types_degats_proteges:
			# ⚠️ UNE VULNÉRABILITÉ N'EST PAS UNE PROTECTION : « contondant −25 » au milieu des immunités d'une momie
			# est une FAIBLESSE, et elle a le droit de rester écrite dans le dictionnaire.
			if int(fiche.resistances.get(int(type_degat), 0)) > 0:
				fautives += 1
				echecs.append("%s : le type %d est encore dans le dictionnaire (%d %%)" % [
					chemin, int(type_degat), int(fiche.resistances[int(type_degat)])])
	_egal(fautives, 0, "Aucune fiche ne doit garder une protection déplacée")
	_fin("Le type déplacé a quitté le dictionnaire des résistances (aucun compte double)")


## ==============================================================================
## LES ATTAQUES MAGIQUES — L'AUTRE MOITIÉ DE LA DEMANDE
## ==============================================================================

## ⭐⭐⭐⭐⭐ « de même pour les attaques de certains monstres qui sont "magiques" » : le compendium le dit par le trait
## « Magic Weapons », et la passe a posé la catégorie sur la CAPACITÉ d'attaque — celle que lit
## `FicheEntite.categorie_de_l_attaque`, donc celle qui traverse les protections d'une AUTRE créature.
func test_les_attaques_magiques_portent_leur_categorie() -> void:
	_debut("Les monstres à armes magiques frappent bien en MAGIQUE, et leur catégorie traverse une protection commune")
	var magique := GameConstants.Rarete.MAGIQUE
	var porteuses := 0
	for racine in RACINES:
		for fichier in DirAccess.get_files_at(racine):
			if not fichier.ends_with(".tres"):
				continue
			var chemin := "%s/%s" % [racine, fichier]
			if not FileAccess.get_file_as_string(chemin).contains("basic_attack = true\nrarete = 2"):
				continue
			var fiche: FicheEntite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
			if fiche == null:
				echecs.append("%s : fiche illisible" % chemin)
				continue
			porteuses += 1
			for cap in fiche.capacites_innées:
				if not cap.basic_attack or int(cap.rarete) != int(magique):
					continue
				_egal(
					fiche.categorie_de_l_attaque(cap), magique,
					"%s : « %s » est une attaque magique" % [chemin, cap.nom]
				)
	_verifier(porteuses > 0, "Aucune attaque magique trouvée — la seconde moitié de la passe a-t-elle été effacée ?")
	print("    (%d fiches à attaques magiques)" % porteuses)
	_fin("Les monstres à armes magiques frappent bien en MAGIQUE, et leur catégorie traverse une protection commune")


## ⭐⭐⭐ LE FACE-À-FACE, ET C'EST TOUT L'INTÉRÊT DE LA DEMANDE : une créature à armes magiques traverse la protection
## d'une autre, et une créature ordinaire ne la traverse pas. On prend la PREMIÈRE fiche de chaque sorte — la donnée
## décide laquelle, jamais l'essai.
func test_une_creature_magique_traverse_la_protection_d_une_autre() -> void:
	_debut("Un monstre à armes magiques traverse la protection d'un autre ; un monstre ordinaire non")
	var magique := GameConstants.Rarete.MAGIQUE
	var defenseur: FicheEntite = null
	var attaquant: FicheEntite = null
	var ordinaire: FicheEntite = null
	for chemin in _fiches_du_sujet():
		if defenseur != null and attaquant != null and ordinaire != null:
			break
		var fiche: FicheEntite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
		if fiche == null:
			continue
		# LE DÉFENSEUR : la première fiche qui protège vraiment d'un type.
		if defenseur == null:
			var garde := _protection_de(fiche)
			if garde != null and not garde.types_degats_proteges.is_empty():
				defenseur = fiche
		# L'ATTAQUANT MAGIQUE et L'ATTAQUANT ORDINAIRE : chacun la première créature qui en a une.
		for cap in fiche.capacites_innées:
			if cap == null or not cap.basic_attack:
				continue
			if int(cap.rarete) == int(magique):
				if attaquant == null:
					attaquant = fiche
			elif ordinaire == null:
				ordinaire = fiche
	_verifier(defenseur != null, "Aucun défenseur protégé trouvé")
	if defenseur == null:
		_fin("Un monstre à armes magiques traverse la protection d'un autre ; un monstre ordinaire non")
		return
	var type_degat := _protection_de(defenseur).types_degats_proteges[0]
	_verifier(attaquant != null, "Aucune créature à armes magiques trouvée")
	if attaquant != null:
		var categorie := attaquant.categorie_de_l_attaque(
			_trouver_attaque_magique(attaquant))
		_verifier(
			ReglesCombat.mitiger(20, type_degat, defenseur, categorie).degats == 20,
			"%s (catégorie %d) devait traverser la protection de %s (type %d)" % [
				attaquant.nom, int(categorie), defenseur.nom, int(type_degat)]
		)
	if ordinaire != null:
		_verifier(
			ReglesCombat.mitiger(20, type_degat, defenseur).degats < 20,
			"Un monstre ordinaire devait s'arrêter sur la protection de %s" % defenseur.nom
		)
	_fin("Un monstre à armes magiques traverse la protection d'un autre ; un monstre ordinaire non")


## ⭐⭐⭐⭐⭐ LES DEUX COUCHES SUR LA MÊME CRÉATURE (8 janv. 2027, l'auteur sur la Demiliche : « elle est censée être
## immunisée aux armes non magiques (c'est le cas) et aussi résistante aux armes magiques »).
##
## L'arme ordinaire ne fait RIEN (immunité de niveau COMMUN : elle s'arrête là), l'arme magique TRAVERSE cette
## immunité et se fait ensuite diviser par deux par la résistance aux armes magiques — qui n'annonce aucune catégorie,
## donc que RIEN ne perce, pas même une source divine. Les deux mécaniques se composent, il n'y a rien de nouveau.
## ⚠️ LA CRÉATURE EST TROUVÉE PAR SA FORME, jamais par son nom : c'est le mécanisme qui est éprouvé, pas le bestiaire.
func test_une_creature_immunisee_aux_armes_ordinaires_et_resistante_aux_magiques() -> void:
	_debut("Immunisée aux armes ordinaires ET résistante aux magiques : les deux couches se composent")
	var magique := GameConstants.Rarete.MAGIQUE
	var trouvee: FicheEntite = null
	for chemin in _fiches_du_sujet():
		var fiche: FicheEntite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
		if fiche != null and _porte(fiche, "Armes non magiques") and _porte(fiche, "Armes magiques"):
			trouvee = fiche
			break
	_verifier(trouvee != null, "Aucune créature ne porte les deux couches")
	if trouvee == null:
		_fin("Immunisée aux armes ordinaires ET résistante aux magiques : les deux couches se composent")
		return
	var protection := _protection_de(trouvee)
	for type_degat in protection.types_degats_proteges:
		var ordinaire := ReglesCombat.mitiger(20, type_degat, trouvee).degats
		var enchante := ReglesCombat.mitiger(20, type_degat, trouvee, magique).degats
		_egal(
			ordinaire, 0,
			"%s : l'arme ordinaire ne devait rien faire (type %d)" % [trouvee.nom, int(type_degat)]
		)
		_verifier(
			enchante > 0 and enchante < 20,
			"%s : l'arme MAGIQUE devait traverser l'immunité ET être réduite (type %d) — obtenu %d" % [
				trouvee.nom, int(type_degat), enchante]
		)
		_egal(
			ReglesCombat.mitiger(20, type_degat, trouvee, GameConstants.Rarete.DIVIN).degats, enchante,
			"%s : même une source DIVINE ne perce pas la résistance aux armes magiques (type %d)" % [
				trouvee.nom, int(type_degat)]
		)
	_fin("Immunisée aux armes ordinaires ET résistante aux magiques : les deux couches se composent")


## ⭐⭐⭐⭐⭐ L'IMPORT AVAIT RÉTRÉCI LA PROTECTION POUR LAISSER PASSER UNE VULNÉRABILITÉ (la Momie seigneuriale et le
## Rakshasa sont immunisés aux TROIS physiques « from nonmagical weapons » ET vulnérables à l'un des trois : l'import
## avait ôté ce type de l'immunité, si bien qu'une arme ORDINAIRE leur faisait des dégâts). L'étendue est rendue au
## compendium, et la faiblesse reprend son rôle DEVANT LE MAGIQUE — c'est la catégorie COMMUN qui s'arrête à l'ordinaire.
## ⚠️ LA FICHE EST TROUVÉE PAR SES PROPRIÉTÉS (une immunité « armes non magiques » ET une résistance négative sur un de
## ses types), jamais par son nom.
func test_la_vulnerabilite_reprend_son_effet_sous_l_arme_magique() -> void:
	_debut("Immunité aux armes ordinaires + vulnérabilité sur le même type : le magique traverse et la faiblesse joue")
	var magique := GameConstants.Rarete.MAGIQUE
	var trouvees := 0
	for chemin in _fiches_du_sujet():
		var fiche: FicheEntite = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
		if fiche == null:
			continue
		var protection := _protection_de(fiche)
		if protection == null:
			continue
		for type_degat in protection.types_degats_proteges:
			if int(fiche.resistances.get(int(type_degat), 0)) >= 0:
				continue
			trouvees += 1
			_egal(
				ReglesCombat.mitiger(20, type_degat, fiche).degats, 0,
				"%s : une arme ORDINAIRE ne devait rien faire à ce type vulnérable (type %d)" % [
					fiche.nom, int(type_degat)]
			)
			_verifier(
				ReglesCombat.mitiger(20, type_degat, fiche, magique).degats > 20,
				"%s : l'arme MAGIQUE traverse l'immunité et la vulnérabilité doit alors AMPLIFIER (type %d)" % [
					fiche.nom, int(type_degat)]
			)
	_verifier(trouvees > 0, "Aucune fiche immunisée ET vulnérable trouvée — la quatrième phase a-t-elle été défaite ?")
	print("    (%d types vulnérables protégés de l'ordinaire)" % trouvees)
	_fin("Immunité aux armes ordinaires + vulnérabilité sur le même type : le magique traverse et la faiblesse joue")


## ⭐⭐⭐⭐⭐ LA QUATRIÈME PHASE DE LA PASSE — elle rend à une protection l'ÉTENDUE que le compendium lui donne, et elle
## trouve la brique jumelle PAR SES PROPRIÉTÉS (genre d'effet, cible, catégorie, matière exigée, formule), pas par son
## nom. Ici on l'éprouve sur un texte FABRIQUÉ : aucune fiche du bestiaire n'est nommée, et la brique étroite est
## choisie dans le dossier parce qu'elle a une jumelle plus large — pas parce qu'elle s'appelle Xorn.
func test_la_passe_elargit_une_protection_retrecie_par_l_import() -> void:
	_debut("La 4ᵉ phase élargit une protection rétrécie, garde l'identifiant, et ne retouche rien au second passage")
	var etroite: EffetCapacite = null
	var large: EffetCapacite = null
	var voulus: Array[int] = []
	var fichiers := DirAccess.get_files_at(ArmesNonMagiquesDesMonstres.DOSSIER_DES_BRIQUES)
	fichiers.sort()
	for fichier in fichiers:
		if not fichier.contains("armes_non_magiques") or not fichier.ends_with(".tres"):
			continue
		var candidate: EffetCapacite = ResourceLoader.load(
			"%s/%s" % [ArmesNonMagiquesDesMonstres.DOSSIER_DES_BRIQUES, fichier], "", ResourceLoader.CACHE_MODE_IGNORE)
		if candidate == null or etroite != null:
			continue
		var ses_types: Array[int] = []
		for type_degat in candidate.types_degats_proteges:
			ses_types.append(int(type_degat))
		ses_types.sort()
		if ses_types.size() >= 3 or ses_types.is_empty():
			continue
		# Sa jumelle : mêmes réglages, les TROIS physiques couverts.
		for autre in fichiers:
			if not autre.contains("armes_non_magiques") or not autre.ends_with(".tres"):
				continue
			var jumelle: EffetCapacite = ResourceLoader.load(
				"%s/%s" % [ArmesNonMagiquesDesMonstres.DOSSIER_DES_BRIQUES, autre], "", ResourceLoader.CACHE_MODE_IGNORE)
			if jumelle == null or jumelle == candidate:
				continue
			if jumelle.type == candidate.type and jumelle.cible_stat == candidate.cible_stat \
					and jumelle.rarete == candidate.rarete and jumelle.matiere_qui_perce == candidate.matiere_qui_perce \
					and jumelle.formule == candidate.formule and jumelle.types_degats_proteges.size() == 3:
				etroite = candidate
				large = jumelle
				voulus = [0, 1, 2]
				break
	_verifier(etroite != null and large != null, "Aucune brique étroite avec sa jumelle large dans Resources/Effects")
	if etroite == null or large == null:
		_fin("La 4ᵉ phase élargit une protection rétrécie, garde l'identifiant, et ne retouche rien au second passage")
		return
	var chemin_etroit := etroite.resource_path
	var chemin_large := large.resource_path
	var texte := "[ext_resource type=\"Resource\" path=\"%s\" id=\"10_essai\"]\n" % chemin_etroit
	var resultat := ArmesNonMagiquesDesMonstres._elargir_l_etendue(texte, voulus)
	_verifier(bool(resultat["ok"]) and bool(resultat["change"]), "La brique étroite devait être élargie : %s" % str(resultat["raison"]))
	_egal(str(resultat["brique_apres"]), chemin_large, "La jumelle posée doit être celle qui couvre les trois physiques")
	_verifier(
		str(resultat["texte"]).contains("path=\"%s\" id=\"10_essai\"" % chemin_large),
		"L'identifiant d'origine doit être GARDÉ (la fiche peut avoir été réécrite à la main)"
	)
	var seconde := ArmesNonMagiquesDesMonstres._elargir_l_etendue(str(resultat["texte"]), voulus)
	_verifier(bool(seconde["ok"]) and not bool(seconde["change"]), "Une brique déjà assez large ne doit plus bouger")
	# ⚠️ AUCUN TYPE DEMANDÉ (le compendium ne dit rien) : la phase ne touche à rien.
	var muet := ArmesNonMagiquesDesMonstres._elargir_l_etendue(texte, [])
	_verifier(bool(muet["ok"]) and not bool(muet["change"]), "Sans types voulus, la phase ne change rien")
	# ⚠️ UNE FICHE SANS BRIQUE EST UN OBSTACLE DIT, jamais un silence.
	var absente := ArmesNonMagiquesDesMonstres._elargir_l_etendue("[gd_resource type=\"Resource\"]\n", voulus)
	_verifier(not bool(absente["ok"]), "Un texte sans brique doit être signalé comme obstacle")
	_fin("La 4ᵉ phase élargit une protection rétrécie, garde l'identifiant, et ne retouche rien au second passage")


func _trouver_attaque_magique(fiche: FicheEntite) -> FicheCapacite:
	for cap in fiche.capacites_innées:
		if cap != null and cap.basic_attack and int(cap.rarete) == int(GameConstants.Rarete.MAGIQUE):
			return cap
	return null
