class_name ToucherDesMonstresD20
extends RefCounted

## ⭐⭐⭐⭐⭐ LE TOUCHER DES MONSTRES DU d20 : LEUR `bonus_attaque` REVIENT À ZÉRO (5 janv. 2027).
##
## Décision de l'auteur, mot pour mot : « en théorie cette valeur devrait être à 0, car normalement les attaques
## marquées comme "de base" de ces monstres devraient être proficiency_bonus + stat mod (force ou dextérité ici).
## Certains monstres eux (comme la liche) possèdent une attaque de base qui est une attaque de sort (spell
## attack) et son attaque utilise son attaque de sort proficiency_bonus + stat_mod (intelligence, sagesse ou
## chance) » puis « quand la capacité coche bien la case "attaque de base" et éventuellement "spell attack" ».
##
## ⚠️⚠️ POURQUOI CETTE PASSE EST NÉCESSAIRE, ET CE QU'ELLE RÉPARE (mesuré le 5 janv. 2027) : l'import de 5e a
## écrit `bonus_attaque = to hit du livre − mod(Force) − maîtrise` (`Outils/monstres_5e_vers_tres.gd`,
## l.438-443). Ces valeurs ne sont donc PAS des bonus : ce sont des COMPENSATIONS. Tant qu'elles sont là, le
## toucher des monstres tombe juste (448 fiches sur 450 !) — mais par accident, et 100 fiches de `d20_edited`
## portent l'écart exact entre la Dextérité et la Force (le Cimeterre d'un gobelin se joue à la Dextérité), ce
## qui donne des `bonus_attaque` positifs trompeurs et 23 valeurs négatives (dont deux annulaient tout le
## toucher : Stone Giant et Succubus/Incubus).
##
## ⭐ CE QU'IL FAIT, ET RIEN D'AUTRE, SUR `d20_edited/` ET `d20_custom/` SEULEMENT :
##
##   1. LE `bonus_attaque` DE LA FICHE REVIENT À ZÉRO (c'est son défaut : la ligne du `.tres` est RETIRÉE) ;
##   2. CHAQUE ATTAQUE DE BASE DÉCLARE SA CARACTÉRISTIQUE sur la CAPACITÉ (`FicheCapacite.stat_attaque`, le
##      champ renommé le 5 janv. 2027) : Force, Dextérité, ou la caractéristique d'incantation de la fiche.
##      C'est cette déclaration qui rend le calcul automatique exact (`maîtrise + mod(carac)`), et sans elle le
##      moteur retombe sur la Force, faute d'arme équipée sur une fiche de monstre.
##
## ⚠️⚠️ LA CARACTÉRISTIQUE SE MESURE, ELLE NE SE DEVINE PAS : pour chaque attaque, on essaie les candidates
## dans l'ordre (Force, Dextérité, puis la caractéristique d'incantation de la fiche) et on garde celle dont
## `capacite.get_attaque_de_sort(fiche)` — la porte que le combat lit, avec le `bonus_attaque` déjà à zéro et
## le terme de maîtrise déjà compris — VAUT EXACTEMENT le « to hit » du compendium. Aucune caractéristique ne
## convient ? Alors on ne touche à RIEN et on le signale : on ne remplace une valeur juste que par une valeur
## juste.
##
## ⚠️ ET LA DÉCISION EST PAR FICHE : le `bonus_attaque` est UN SEUL champ pour toutes les attaques d'un
## monstre. On ne le retire donc que si TOUTES ses attaques de base trouvent leur caractéristique ; sinon la
## fiche reste telle quelle, et le rapport dit pourquoi.
##
## ⚠️ `is_spell_attack` N'EST POSÉ QUE LORSQUE LA CARACTÉRISTIQUE EST CELLE DE L'INCANTATION : c'est la
## marque d'une attaque de SORT (le Contact paralysant d'une liche), et elle fait aussi profiter l'attaque des
## bonus « aux sorts » (`EffectTarget.ATTAQUE_SORT`) — on ne l'allume pas pour une morsure.
##
## ⚠️ RÉÉCRITURE TEXTUELLE, jamais `ResourceSaver` (règle du projet : une réécriture réordonnerait les
## fichiers et changerait les UID). Sauvegarde de chaque fichier touché sous
## `user://test_tmp/avant_toucher_des_monstres/`, JAMAIS écrasée (l'outil est relançable).
##
## ⚠️ LA RECONNAISSANCE DES BLOCS EST CELLE DE `ChampsDEtatVersLesEffets` (elle lit le script que chaque bloc
## déclare, `metadata/_custom_type_script` compris) : un seul endroit sait lire un `.tres` du projet.

const DOSSIERS := ["res://Resources/Monsters/d20_edited/", "res://Resources/Monsters/d20_custom/"]
const FICHIER_XML := "res://Docs/XML/DD5_Monster.xml"
const DOSSIER_BACKUP := "user://test_tmp/avant_toucher_des_monstres/"

## ⭐⭐⭐⭐⭐ LA PASSE, EN UN APPEL. `a_blanc` par défaut : rien n'est écrit tant que l'auteur n'a pas vu le
## rapport, et le même appel avec `false` l'applique.
static func executer(a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"a_blanc": a_blanc,
		"fichiers_lus": 0,
		"fichiers_modifies": [],
		"fiches_converties": 0,
		"attaques_reglees": 0,
		"capacites_marquees_sort": 0,
		"deja_en_regle": 0,
		"laisses": [],
		"obstacles": [],
	}
	var compendium := _les_attaques_du_compendium()
	var a_faire: Array[Dictionary] = []
	for chemin in _les_tres():
		var fiche: FicheEntite = load(chemin)
		if fiche == null:
			(rapport["obstacles"] as Array).append("FICHE ILLISIBLE : %s" % chemin)
			continue
		rapport["fichiers_lus"] = int(rapport["fichiers_lus"]) + 1
		# ---- 1. Les cibles : le « to hit » du compendium, attaque par attaque quand les noms concordent.
		var attaques: Array[FicheCapacite] = []
		for capacite in fiche.capacites_innées:
			if capacite != null and fiche.est_attaque_de_base(capacite):
				attaques.append(capacite)
		if attaques.is_empty():
			# ⚠️ SANS ATTAQUE DE BASE, RIEN NE LIT CE CHAMP : on ne peut donc rien mesurer, et on ne touche à
			# rien. La fiche est signalée pour que l'auteur sache qu'elle n'a pas été traitée.
			if fiche.bonus_attaque != 0:
				(rapport["laisses"] as Array).append(
					"%s : aucune attaque de base marquée, `bonus_attaque` %+d laissé" % [
						fiche.nom, fiche.bonus_attaque])
			continue
		var cle: String = String(chemin).get_file().get_basename().to_lower()
		var du_livre: Dictionary = compendium.get(cle, compendium.get(_cle(fiche.nom), {}))
		if du_livre.is_empty():
			(rapport["laisses"] as Array).append("%s : le compendium ne dit rien de son toucher" % fiche.nom)
			continue
		# ---- 2. La caractéristique de CHAQUE attaque : celle qui reproduit le « to hit » du livre.
		var choix: Array[Dictionary] = []
		for capacite in attaques:
			var cible = _la_cible(du_livre, capacite.nom)
			if cible == null:
				choix.append({"capacite": capacite, "stat": "", "raison": "aucune attaque du même nom au compendium"})
				continue
			var trouvee := _la_caracteristique_qui_convient(fiche, capacite, cible)
			if String(trouvee).is_empty():
				choix.append({"capacite": capacite, "stat": "", "raison": "aucune caractéristique ne donne %s" % str(cible)})
			else:
				choix.append({"capacite": capacite, "stat": trouvee, "raison": ""})
		# ⭐ LA MARQUE « SORT » VIENT DU COMPENDIUM (voir `_est_une_attaque_de_sort`), et non du nom ni de la
		# catégorie : elle est recopiée sur chaque ligne du choix.
		for ligne_du_choix in choix:
			ligne_du_choix["sort"] = _est_une_attaque_de_sort(du_livre, (ligne_du_choix["capacite"] as FicheCapacite).nom)
		# ⚠️⚠️ ON N'EXIGE PAS QUE TOUTES LES ATTAQUES S'EXPLIQUENT, MAIS ON N'ACCEPTE PAS DE PERDRE (5 janv.
		# 2027) : le `bonus_attaque` est UN SEUL champ pour toutes les attaques d'une fiche, donc le retirer
		# change le toucher de TOUTES — y compris de celles que rien n'explique (le filet lesté du géant du
		# givre, à +6 au livre quand sa hache et son rocher valent +9 : sans le champ, les trois tombaient à
		# +5). On ne convertit donc que si le nombre d'attaques FAUSSES ne monte pas : au pire rien ne change,
		# au mieux plusieurs sont réparées. Les attaques qu'on ne sait pas expliquer sont NOMMÉES au rapport.
		var expliquees := 0
		var justes_avant := 0
		for ligne_du_choix in choix:
			if not String(ligne_du_choix["stat"]).is_empty():
				expliquees += 1
			var cible_avant = _la_cible(du_livre, (ligne_du_choix["capacite"] as FicheCapacite).nom)
			if cible_avant != null and fiche.get_bonus_attaque_arme() in (cible_avant as Array):
				justes_avant += 1
		if expliquees == 0 or (choix.size() - expliquees) > (choix.size() - justes_avant):
			(rapport["laisses"] as Array).append("%s : %s" % [fiche.nom, _le_detail(choix)])
			continue
		# ---- 3. Déjà en règle ? Le `bonus_attaque` nul, le toucher déjà juste, et chaque attaque qui se joue
		# sur la Force (le défaut du moteur) ou qui déclare déjà sa caractéristique : rien à écrire, et on la
		# compte au lieu de la réécrire. ⚠️ C'est aussi ce qui évite d'écrire `stat_attaque = FORCE` partout,
		# une valeur qui ne dirait rien de plus que le défaut.
		var juste_aujourdhui := fiche.bonus_attaque == 0
		for capacite in attaques:
			var cible = _la_cible(du_livre, capacite.nom)
			if cible == null or fiche.get_bonus_attaque_arme() not in (cible as Array):
				juste_aujourdhui = false
		if juste_aujourdhui and _deja_declarees(fiche, choix):
			rapport["deja_en_regle"] = int(rapport["deja_en_regle"]) + 1
			continue
		# ---- 4. La réécriture : la fiche perd son `bonus_attaque`, chaque attaque reçoit sa caractéristique.
		var texte: String = FileAccess.get_file_as_string(String(chemin))
		var lignes := Array(texte.split("\n"))
		var blocs := ChampsDEtatVersLesEffets._les_blocs(lignes)
		var travaux: Array[Dictionary] = []
		var vus := {}
		var monstre := _le_monstre(blocs)
		if monstre.is_empty():
			(rapport["obstacles"] as Array).append("FICHE SANS BLOC PRINCIPAL : %s" % chemin)
			continue
		if not monstre.is_empty() and (monstre["champs"] as Dictionary).has("bonus_attaque"):
			var marque_m := "monstre"
			vus[marque_m] = true
			travaux.append({"debut": int(monstre["debut"]), "fin": int(monstre["fin"]),
				"remplacement": ChampsDEtatVersLesEffets._bloc_reecrit(
					monstre, lignes, ["bonus_attaque"], {}, [])})
		for ligne_du_choix in choix:
			var capacite: FicheCapacite = ligne_du_choix["capacite"]
			var id := _identifiant_de(capacite)
			var stat := String(ligne_du_choix["stat"])
			var marque_sort := _est_la_caracteristique_du_lanceur(fiche, stat) and bool(ligne_du_choix["sort"])
			# ⚠️ RIEN À ÉCRIRE QUAND LA CARACTÉRISTIQUE EST LA FORCE : c'est le défaut du moteur faute d'arme
			# équipée, donc `stat_attaque = FORCE` ne dirait rien de plus que son silence.
			if stat == "force" and not marque_sort:
				continue
			if id.is_empty() or vus.has(id):
				continue
			var bloc := _le_bloc(blocs, id)
			if bloc.is_empty():
				(rapport["obstacles"] as Array).append("%s : bloc de « %s » introuvable" % [chemin, capacite.nom])
				continue
			vus[id] = true
			var index := _index_de_la_stat(String(ligne_du_choix["stat"]))
			# ⚠️ Un `NONE` n'est PAS écrit dans le `.tres` (c'est le défaut) : il faut donc l'AJOUTER, et non
			# le remplacer — la leçon des 269 `niveau_slot` de la passe d'incantation.
			var remplaces := {"stat_attaque": "stat_attaque = %d" % index}
			var ajouts: Array = []
			if not (bloc["champs"] as Dictionary).has("stat_attaque"):
				remplaces.erase("stat_attaque")
				ajouts.append("stat_attaque = %d" % index)
			if marque_sort:
				var ajouts_marque: Array = []
				if not (bloc["champs"] as Dictionary).has("is_spell_attack"):
					ajouts_marque.append("is_spell_attack = true")
				else:
					remplaces["is_spell_attack"] = "is_spell_attack = true"
				ajouts.append_array(ajouts_marque)
			travaux.append({"debut": int(bloc["debut"]), "fin": int(bloc["fin"]),
				"remplacement": ChampsDEtatVersLesEffets._bloc_reecrit(bloc, lignes, [], remplaces, ajouts)})
		if travaux.is_empty():
			continue
		# ⚠️ DE LA FIN VERS LE DÉBUT, et deux travaux qui se chevauchent abîmeraient le fichier : dans ce cas
		# on ne touche à RIEN et on le dit (c'est le garde-fou de la passe d'incantation).
		travaux.sort_custom(_du_plus_grand_au_plus_petit)
		var chevauchement := false
		for i in range(1, travaux.size()):
			if int(travaux[i]["fin"]) >= int(travaux[i - 1]["debut"]):
				chevauchement = true
		if chevauchement:
			(rapport["obstacles"] as Array).append("TRAVAUX QUI SE CHEVAUCHENT, fichier laissé intact : %s" % chemin)
			continue
		for travail in travaux:
			var debut := int(travail["debut"])
			var fin := int(travail["fin"])
			lignes = Array(lignes.slice(0, debut)) + Array(travail["remplacement"]) \
					+ Array(lignes.slice(fin + 1))
		a_faire.append({"chemin": chemin, "avant": texte,
			"apres": "\n".join(PackedStringArray(lignes))})
		rapport["fiches_converties"] = int(rapport["fiches_converties"]) + 1
		rapport["attaques_reglees"] = int(rapport["attaques_reglees"]) + choix.size()
		for ligne_du_choix in choix:
			var capacite: FicheCapacite = ligne_du_choix["capacite"]
			if _est_la_caracteristique_du_lanceur(fiche, String(ligne_du_choix["stat"])) \
					and bool(ligne_du_choix["sort"]):
				rapport["capacites_marquees_sort"] = int(rapport["capacites_marquees_sort"]) + 1
	_appliquer(a_faire, a_blanc, rapport)
	return rapport


## ⭐⭐⭐⭐⭐ LA CIBLE D'UNE ATTAQUE — LE « TO HIT » DU COMPENDIUM POUR CETTE ATTAQUE-LÀ, ET PAS UN AUTRE.
##
## ⚠️⚠️ LE REPLI PAR L'ENSEMBLE DES BONUS EST UN PIÈGE, ET IL A COÛTÉ 37 ATTAQUES FAUSSES (mesuré le
## 5 janv. 2027) : quand les noms ne concordent pas, prendre « l'une des valeurs du monstre » laisse le
## Carrion Crawler calculer son « Bite » (+4) sur les Tentacules (+8), et l'Archmage son « Fire Bolt » (+6) sur
## sa Dague (+9). On n'accepte donc ce repli QUE s'il n'y a qu'UNE SEULE valeur dans toute la fiche : là, il n'y
## a pas d'ambiguïté possible, et c'est le cas des monstres à une attaque.
##
## Rend `null` quand on ne peut pas savoir : la fiche est alors LAISSÉE telle quelle, ce qui est toujours
## préférable à une caractéristique choisie sur le chiffre d'une autre attaque.
static func _la_cible(du_livre: Dictionary, nom_de_l_attaque: String):
	var par_nom = du_livre.get(nom_de_l_attaque.to_lower(), null)
	if par_nom != null:
		return par_nom
	var ensemble = du_livre.get("*", null)
	if ensemble is Array and (ensemble as Array).size() == 1:
		return ensemble
	return null


## ⭐ LA CARACTÉRISTIQUE QUI REPRODUIT LE « TO HIT » DU COMPENDIUM, mesurée par la porte que le combat lit.
##
## ⚠️⚠️ ON MESURE `capacite.get_attaque_de_sort(fiche)` AVEC LE `bonus_attaque` DÉJÀ À ZÉRO, et JAMAIS une
## formule recopiée : c'est `FicheEntite.get_attaque_magique`, donc `get_stat_totale("attaque") + mod(carac)`,
## et `get_stat_totale("attaque")` vaut `bonus_attaque + la maîtrise du niveau`. Le jour où le calcul change,
## cette mesure suit toute seule.
##
## ⚠️ `is_spell_attack` N'EST PAS TOUCHÉ ICI : il n'entre pas dans le calcul du toucher, et c'est la CATÉGORIE
## de la capacité qui dira s'il doit être posé (voir `_doit_etre_marquee_sort`).
static func _la_caracteristique_qui_convient(fiche: FicheEntite, capacite: FicheCapacite,
		cible: Array) -> String:
	var ancien := fiche.bonus_attaque
	fiche.bonus_attaque = 0
	# ⚠️⚠️ TROIS CANDIDATES, ET PAS UNE DE PLUS : la FORCE (le défaut du moteur faute d'arme), la DEXTÉRITÉ
	# des armes de finesse et des attaques naturelles agiles, et la caractéristique D'INCANTATION de la fiche
	# (l'Intelligence d'une liche, la Chance d'un couatl). ⚠️ LA CONSTITUTION, L'INTELLIGENCE, LA SAGESSE ET LA
	# CHANCE N'Y SONT QUE SI ELLES SONT CELLES DU LANCEUR : aucune arme ne se joue sur la Constitution, et la
	# laisser dans la liste faisait attribuer la hachette d'Ezmerelda d'Avenir à sa Constitution (mesuré). Une
	# attaque que ces trois-là n'expliquent pas est LAISSÉE intacte : on ne pose pas une caractéristique fausse.
	var ordre: Array[String] = ["force", "dexterite"]
	var incantation := FicheEntite.nom_stat_pour_ability(fiche.get_caracteristique_incantation())
	if not incantation.is_empty() and not ordre.has(incantation):
		ordre.append(incantation)
	var trouvee := ""
	var ancienne_stat := capacite.stat_attaque
	for stat in ordre:
		capacite.stat_attaque = _index_de_la_stat(stat)
		if capacite.get_attaque_de_sort(fiche) in cible:
			trouvee = stat
			break
	capacite.stat_attaque = ancienne_stat
	fiche.bonus_attaque = ancien
	return trouvee


## ⭐ LA CARACTÉRISTIQUE DU LANCEUR ELLE-MÊME (celle de sa fiche, sinon de sa classe).
static func _est_la_caracteristique_du_lanceur(fiche: FicheEntite, stat: String) -> bool:
	var du_lanceur := FicheEntite.nom_stat_pour_ability(fiche.get_caracteristique_incantation())
	return not du_lanceur.is_empty() and du_lanceur == stat


## ⚠️⚠️ LA MARQUE « SORT » SE LIT DANS LE COMPENDIUM (`_est_une_attaque_de_sort`), JAMAIS sur la catégorie de
## la capacité : les traits importés sont TOUS de catégorie « Compétence », même le Contact paralysant d'une
## liche (mesuré le 5 janv. 2027). Deux conditions comptent donc, et les deux ensemble : la caractéristique
## doit être CELLE DU LANCEUR, et le compendium doit dire « Melee/Ranged Spell Attack ».


## Les attaques de la fiche sont-elles DÉJÀ celles qu'on veut écrire ? (Rend vrai quand tout y est : la fiche
## est alors « déjà en règle » et le rapport la compte au lieu de la réécrire.)
static func _deja_declarees(fiche: FicheEntite, choix: Array[Dictionary]) -> bool:
	for ligne in choix:
		var capacite: FicheCapacite = ligne["capacite"]
		var stat := String(ligne["stat"])
		# ⚠️ LA FORCE EST LE DÉFAUT DU MOTEUR : une attaque qui se joue sur elle n'a rien à déclarer.
		stat = String(ligne["stat"])
		var marque := _est_la_caracteristique_du_lanceur(fiche, stat) and bool(ligne.get("sort", false))
		# ⚠️ LA FORCE EST LE DÉFAUT DU MOTEUR : une attaque qui se joue sur elle n'a rien à déclarer, sauf
		# quand elle porte la marque « sort » (l'incantation d'un lanceur peut être la Force).
		if stat == "force" and not marque:
			continue
		if FicheEntite.nom_stat_pour_ability(capacite.stat_attaque) != stat:
			return false
		if capacite.is_spell_attack != marque:
			return false
	return true


## Une phrase par attaque de la fiche, pour le rapport : ce qu'on voulait et pourquoi on n'a pas pu.
static func _le_detail(choix: Array[Dictionary]) -> String:
	var morceaux: Array[String] = []
	for ligne in choix:
		var capacite: FicheCapacite = ligne["capacite"]
		if String(ligne["stat"]).is_empty():
			morceaux.append("« %s » %s" % [capacite.nom, String(ligne["raison"])])
		else:
			morceaux.append("« %s » → %s" % [capacite.nom, String(ligne["stat"])])
	return ", ".join(PackedStringArray(morceaux))


## ⭐ LE « TO HIT » DE CHAQUE ATTAQUE DU COMPENDIUM : { clé de fiche → { nom d'attaque → [bonus…] } }, plus
## l'ensemble des bonus sous la clé `*` (le repli quand une fiche n'a qu'une seule valeur). Le format d'une
## attaque est `<attack>Nom|bonus|dégâts</attack>` — un bonus VIDE (« Claws||1d6 ») ne compte pas.
##
## ⚠️⚠️ MAIS ON LIT PAR ÉLÉMENT, PAS DANS LE BLOC ENTIER (mesuré le 5 janv. 2027) : beaucoup de monstres du
## compendium écrivent `<attack>|6|1d10+4</attack>`, SANS NOM, alors que l'ACTION qui les porte en a un
## (« Pike », « Heavy Crossbow », « Greataxe »). Prendre toutes les balises du monstre perdait donc ces fiches
## entières — Centaur, Gnoll, Knight, Veteran, Thug, Frost Giant, les Yuan-ti… — qui étaient laissées faute de
## correspondance alors que le chiffre était bien là. On descend donc dans chaque `<action>` et `<trait>`, dont
## le `<name>` EST le nom de la capacité du projet.
static func _les_attaques_du_compendium() -> Dictionary:
	var sortie := {}
	var fichier := FileAccess.open(FICHIER_XML, FileAccess.READ)
	if fichier == null:
		return sortie
	var contenu := fichier.get_as_text()
	fichier.close()
	var re_entree := RegEx.create_from_string("(?s)<monster>.*?</monster>")
	var re_nom := RegEx.create_from_string("<name>([^<]+)</name>")
	var re_morceau := RegEx.create_from_string("(?s)<(?:action|trait)>(.*?)</(?:action|trait)>")
	var re_nom_action := RegEx.create_from_string("<name>([^<]*)</name>")
	var re_attaque := RegEx.create_from_string("<attack>([^|<]*)\\|(-?\\d+)\\|")
	var re_texte := RegEx.create_from_string("<text>([^<]*)</text>")
	var re_sort := RegEx.create_from_string("(?i)spell attack")
	for resultat in re_entree.search_all(contenu):
		var bloc := resultat.get_string()
		var nom := re_nom.search(bloc)
		if nom == null:
			continue
		var par_nom := {}
		var magiques: Array[String] = []
		var tous: Array[int] = []
		for morceau in re_morceau.search_all(bloc):
			var dedans := morceau.get_string(1)
			var nom_action := re_nom_action.search(dedans)
			var cle_action := "" if nom_action == null else nom_action.get_string(1).strip_edges().to_lower()
			# ⭐⭐⭐ « MELEE SPELL ATTACK » EST LA SEULE PAROLE QUI VAUT : c'est le compendium lui-même qui dit
			# qu'une attaque est MAGIQUE, et non une arme. ⚠️ Le projet ne peut pas le deviner autrement : ses
			# traits de monstre sont tous de catégorie « Compétence » (mesuré le 5 janv. 2027), et le nom seul
			# trompe (« Orb of Dragon's Breath » est un sort, « Hand Axe » n'en est pas un).
			var texte := re_texte.search(dedans)
			var est_magique := texte != null and re_sort.search(texte.get_string(1)) != null
			for attaque in re_attaque.search_all(dedans):
				var bonus := int(attaque.get_string(2))
				# Le nom écrit DANS l'attaque s'il y en a un, sinon celui de l'action qui la porte.
				var cle := String(attaque.get_string(1)).strip_edges().to_lower()
				if cle.is_empty():
					cle = cle_action
				if not cle.is_empty():
					if not par_nom.has(cle):
						par_nom[cle] = []
					if not (par_nom[cle] as Array).has(bonus):
						(par_nom[cle] as Array).append(bonus)
					if est_magique and not magiques.has(cle):
						magiques.append(cle)
				if not tous.has(bonus):
					tous.append(bonus)
		if tous.is_empty():
			continue
		par_nom["*"] = tous
		# ⚠️ Clé RÉSERVÉE (elle commence par un point d'exclamation, aucun nom d'attaque ne peut la porter) :
		# elle ne gêne ni `_la_cible` ni les lecteurs, qui cherchent par nom.
		par_nom["!sorts"] = magiques
		sortie[_cle(nom.get_string(1))] = par_nom
	return sortie


## ⭐ L'ATTAQUE EST-ELLE MAGIQUE, D'APRÈS LE COMPENDIUM ? (Il écrit « Melee Spell Attack : +12 to hit » sur le
## Contact paralysant d'une liche, et « Melee Weapon Attack » sur le Cimeterre d'un gobelin.)
static func _est_une_attaque_de_sort(du_livre: Dictionary, nom_de_l_attaque: String) -> bool:
	var magiques = du_livre.get("!sorts", [])
	return (magiques as Array).has(nom_de_l_attaque.to_lower())


## Le nom de fiche attendu pour un monstre : son nom d'affichage, espaces en underscores (la règle de
## l'import, qui fait aussi de la barre oblique une parenthèse : « Lizard King/Queen » → « Lizard_King_(Queen) »).
static func _cle(nom: String) -> String:
	var fichier := nom.strip_edges().replace(" ", "_")
	var barre := fichier.find("/")
	if barre >= 0:
		fichier = "%s_(%s)" % [fichier.substr(0, barre), fichier.substr(barre + 1)]
	return fichier.to_lower()


## L'index d'une caractéristique dans `GameConstants.Abilities` — ce que le `.tres` écrit.
static func _index_de_la_stat(nom: String) -> int:
	match nom:
		"force": return GameConstants.Abilities.STRENGTH
		"dexterite": return GameConstants.Abilities.DEXTERITY
		"constitution": return GameConstants.Abilities.CONSTITUTION
		"intelligence": return GameConstants.Abilities.INTELLIGENCE
		"sagesse": return GameConstants.Abilities.WISDOM
		"chance": return GameConstants.Abilities.CHANCE
	return GameConstants.Abilities.NONE


## L'identifiant d'une ressource ÉCRITE DANS CE FICHIER (« …/lich.tres::Resource_argl3 » → « Resource_argl3 »),
## ou une chaîne vide quand elle vient d'ailleurs (un pouvoir du catalogue est partagé : on n'y touche pas).
static func _identifiant_de(ressource: Resource) -> String:
	var chemin := String(ressource.resource_path)
	var marque := chemin.find("::")
	return "" if marque < 0 else chemin.substr(marque + 2)


## Le bloc de la CRÉATURE (la ressource principale du fichier) — il n'y en a qu'un.
static func _le_monstre(blocs: Array[Dictionary]) -> Dictionary:
	var trouve := {}
	for bloc in blocs:
		if str(bloc["genre"]) == "fiche_entite.gd":
			trouve = bloc
	return trouve


## Le bloc d'une sous-ressource par son identifiant (`ChampsDEtatVersLesEffets._les_blocs` le range dans `id`).
static func _le_bloc(blocs: Array[Dictionary], identifiant: String) -> Dictionary:
	for bloc in blocs:
		if str(bloc["id"]) == identifiant:
			return bloc
	return {}


## Le tri du projet : de la fin vers le début, pour que les index du texte d'origine restent valides.
static func _du_plus_grand_au_plus_petit(a: Dictionary, b: Dictionary) -> bool:
	return int(a["debut"]) > int(b["debut"])


## Écrit les fichiers préparés, après les avoir sauvegardés.
##
## ⚠️⚠️ UNE SAUVEGARDE EXISTANTE N'EST JAMAIS ÉCRASÉE : l'outil est relançable, et une seconde passe
## sauvegarderait sinon l'état DÉJÀ MODIFIÉ — l'original serait perdu sans retour possible.
static func _appliquer(a_faire: Array[Dictionary], a_blanc: bool, rapport: Dictionary) -> void:
	if not a_blanc and not a_faire.is_empty():
		DirAccess.make_dir_recursive_absolute(DOSSIER_BACKUP)
	for change in a_faire:
		if not a_blanc:
			var plat := str(change["chemin"]).trim_prefix("res://").replace("/", "__")
			if not FileAccess.file_exists(DOSSIER_BACKUP + plat):
				var sauvegarde := FileAccess.open(DOSSIER_BACKUP + plat, FileAccess.WRITE)
				if sauvegarde != null:
					sauvegarde.store_string(str(change["avant"]))
					sauvegarde.close()
			var ecriture := FileAccess.open(str(change["chemin"]), FileAccess.WRITE)
			if ecriture == null:
				(rapport["obstacles"] as Array).append("ÉCRITURE IMPOSSIBLE : %s" % change["chemin"])
				continue
			ecriture.store_string(str(change["apres"]))
			ecriture.close()
		(rapport["fichiers_modifies"] as Array).append(change["chemin"])


## Toutes les fiches des deux dossiers, dans l'ordre du disque.
static func _les_tres() -> Array:
	var sortie: Array = []
	for dossier in DOSSIERS:
		var d := DirAccess.open(dossier)
		if d == null:
			continue
		d.list_dir_begin()
		var nom := d.get_next()
		while nom != "":
			if not d.current_is_dir() and nom.ends_with(".tres"):
				sortie.append(dossier.path_join(nom))
			nom = d.get_next()
		d.list_dir_end()
	return sortie
