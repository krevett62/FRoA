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


func _trouver_attaque_magique(fiche: FicheEntite) -> FicheCapacite:
	for cap in fiche.capacites_innées:
		if cap != null and cap.basic_attack and int(cap.rarete) == int(GameConstants.Rarete.MAGIQUE):
			return cap
	return null
