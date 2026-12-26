class_name IncantationDesMonstresD20
extends RefCounted

## ⭐⭐⭐⭐⭐ LA MAGIE DES MONSTRES DU d20 : LEUR CARACTÉRISTIQUE D'INCANTATION ET LEUR CROISSANCE (5 janv. 2027).
##
## Demande de l'auteur, mot pour mot : « assigner à ceux qui ont de véritables sorts dans leurs capacités la
## caractéristique incantation qui te semble pertinente (intelligence/sagesse/chance) et le scaling_DD
## proficiency bonus -> ex la liche: intelligence ; pour les capacités ayant un DD fixé et créées directement
## sur la ficheEntite, assigner une caractéristique + le scaling proficiencyBonus pour arriver à la même
## valeur (le plus dur est de trouver la caractéristique correspondante ça va te demander un peu de calcul)
## -> je sais que pour les dragons en général, leur souffle utilise la constitution par exemple. Pour tes
## calculs il te faudra ici utiliser la formule de la 5ème soit 8 + proficiencybonus + carac ».
##
## ⚠️⚠️ IL FAIT DEUX TRAVAUX, ET RIEN D'AUTRE, SUR `d20_edited/` ET `d20_custom/` SEULEMENT :
##
##   1. LES LANCEURS (une fiche qui porte au moins un VRAI SORT — une capacité rangée dans
##      `Resources/Spells/`, donc partagée par des centaines de fiches) reçoivent sur leur FICHE la
##      caractéristique d'incantation que le COMPENDIUM leur donne (« the abjurer's spell casting ability is
##      Intelligence », « the fanatic … uses Wisdom as his spellcasting ability ») et
##      `scaling_dd = <la formule du bonus de maîtrise>`. ⚠️ On n'écrit JAMAIS dans le sort partagé : c'est justement ce que
##      les deux champs de `FicheEntite` permettent (voir `FicheEntite.caracteristique_incantation`).
##
##   2. LES CAPACITÉS ÉCRITES DANS LA FICHE (les `[sub_resource]`, jamais un sort du catalogue) qui portent
##      un `dd_fixe` : le DD ÉCRIT s'efface et se recalcule. On cherche la caractéristique dont le
##      modificateur reproduit le DD d'origine avec LA FORMULE DE L'AUTEUR — `8 + bonus de maîtrise + mod` —
##      on la pose sur l'EFFET (`EffetCapacite.stat_dd`, le champ que le moteur lit en premier), et
##      `scaling_dd = <la formule du bonus de maîtrise>` avec.
##
##      ⚠️⚠️ ELLE REMPLACE LA CARACTÉRISTIQUE QUE L'IMPORT Y AVAIT MISE quand elle diffère : les 295 effets
##      à DD fixé en portent déjà un `stat_dd` pour 279 d'entre eux, mais c'est celle de la SAUVEGARDE du
##      compendium (« DC 18 Dexterity saving throw »), qui n'est pas celle du CALCUL. Avec elle, le DD
##      recalculé s'écarte du DD d'origine de +3 en médian et BAISSE de 4 sur les souffles du dragon bleu
##      (mesuré le 5 janv. 2027) — or la demande est « la même valeur ». Sur d20, `stat_dd` ne sert QU'AU
##      calcul du DD : la sauvegarde que la cible joue vient de `effet.sauvegarde`.
##
## ⚠️⚠️ CE QU'IL NE TOUCHE PAS : les fiches sans sort et sans capacité à DD fixé, les capacités du
## CATALOGUE (partagées), les effets qui vivent dans un autre fichier, et une fiche déjà réglée (l'outil est
## donc RELANÇABLE : il ne retraite pas ce qu'il a fait).
##
## ⚠️ L'ÉCART DE DD, À SAVOIR : le moteur calcule `DD_BASE (10) + mod + maîtrise + niveau d'emplacement`,
## alors que la formule du compendium part de 8 et ignore le niveau d'emplacement. Un DD recalculé vaut donc
## l'ancien + 2 (+ le niveau d'emplacement de la capacité, qui vaut 1 sur ces traits). C'est le choix assumé
## de l'auteur (`DD_BASE` = 10), et le rapport le dit.
##
## ⚠️ RÉÉCRITURE TEXTUELLE, jamais `ResourceSaver` (règle du projet : une réécriture par l'outil
## réordonnerait les fichiers et changerait les UID). Sauvegarde de chaque fichier touché sous
## `user://test_tmp/avant_incantation_des_monstres/`.
##
## ⚠️ LA RECONNAISSANCE DES BLOCS EST CELLE DE `ChampsDEtatVersLesEffets` (elle lit le script que chaque
## bloc déclare, `metadata/_custom_type_script` compris) : un seul endroit sait lire un `.tres` du projet.

const DOSSIERS := ["res://Resources/Monsters/d20_edited/", "res://Resources/Monsters/d20_custom/"]
const FICHIER_XML := "res://Docs/XML/DD5_Monster.xml"
const DOSSIER_BACKUP := "user://test_tmp/avant_incantation_des_monstres/"
const DOSSIER_SPELLS := "res://Resources/Spells/"
## La croissance voulue par l'auteur pour ces deux volets — LA FORMULE elle-même, celle que le `.tres` écrit
## désormais entre guillemets (elle s'écrivait par son INDEX d'énuméré jusqu'au 5 janv. 2027).
const MAITRISE: String = GameConstants.DD_BONUS_DE_MAITRISE
## Les six caractéristiques d'un monstre, dans l'ordre où on les essaie quand plusieurs conviennent.
const NOMS_DE_STAT := ["force", "dexterite", "constitution", "intelligence", "sagesse", "chance"]
## Le vocabulaire du compendium → le nôtre. ⚠️ Son « Charisma » est notre `CHANCE` (le nom de la fiche).
const STAT_DE_L_ABILITY := {
	"strength": "force", "dexterity": "dexterite", "constitution": "constitution",
	"intelligence": "intelligence", "wisdom": "sagesse", "charisma": "chance",
}
## ⭐ Les mots d'un nom de capacité qui DÉSIGNENT sa caractéristique, quand plusieurs modificateurs
## conviennent : c'est la règle de l'auteur (« pour les dragons en général, leur souffle utilise la
## constitution »), et c'est elle qui départage un souffle d'une présence effrayante.
const MOTS_DE_CONSTITUTION := ["breath", "poison", "sting", "venom", "spit", "spore", "petrif", "gaze"]
const MOTS_DE_CHARISME := ["presence", "frightful", "roar", "howl", "enslave", "charm", "dominate", "fear"]


## La passe entière sur les deux dossiers. Rend le rapport — les mêmes clés à blanc et pour de vrai.
static func executer(a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"a_blanc": a_blanc,
		"fichiers_lus": 0,
		"fichiers_modifies": [],
		"lanceurs_regles": 0,
		"capacites_reglees": 0,
		"dd_liberes": 0,
		"stat_dd_remplaces": 0,
		"dd_exacts": 0,
		"dd_approches": 0,
		"dd_non_reproductibles": [],
		"ecarts": {},
		"sans_caracteristique": [],
		"deja_reglees": 0,
		"obstacles": [],
	}
	var compendium := _caracteristiques_du_compendium()
	if compendium.is_empty():
		(rapport["obstacles"] as Array).append("Compendium illisible : %s" % FICHIER_XML)
		return rapport
	var a_faire: Array[Dictionary] = []
	for chemin in _les_tres():
		var texte := FileAccess.get_file_as_string(chemin)
		if texte.is_empty():
			(rapport["obstacles"] as Array).append("LECTURE IMPOSSIBLE : %s" % chemin)
			continue
		rapport["fichiers_lus"] = int(rapport["fichiers_lus"]) + 1
		var nouveau := _transformer(chemin, texte, compendium, rapport)
		if nouveau != texte:
			a_faire.append({"chemin": chemin, "avant": texte, "apres": nouveau})
	_appliquer(a_faire, a_blanc, rapport)
	return rapport


## Un fichier de données devient sa nouvelle version. Rend le texte INCHANGÉ s'il n'y a rien à faire —
## c'est ce qui permet de comparer, et donc de n'écrire que ce qui bouge.
static func _transformer(chemin: String, texte: String, compendium: Dictionary,
		rapport: Dictionary) -> String:
	var fiche: FicheEntite = load(chemin)
	if fiche == null:
		(rapport["obstacles"] as Array).append("FICHE ILLISIBLE : %s" % chemin)
		return texte
	if fiche.caracteristique_incantation != GameConstants.Abilities.NONE:
		# ⚠️ DÉJÀ RÉGLÉE : l'outil ne retouche pas ce qu'il (ou l'auteur) a fait.
		rapport["deja_reglees"] = int(rapport["deja_reglees"]) + 1
		return texte
	var lignes := Array(texte.split("\n"))
	var blocs := ChampsDEtatVersLesEffets._les_blocs(lignes)
	var monstre := _le_monstre(blocs)
	if monstre.is_empty():
		(rapport["obstacles"] as Array).append("AUCUNE CRÉATURE dans le fichier : %s" % chemin)
		return texte
	var travaux: Array[Dictionary] = []

	# ---- 1. LE LANCEUR : sa caractéristique d'incantation et sa croissance, sur SA fiche ------------
	if _a_un_vrai_sort(fiche):
		var cle := _fichier_du_nom(fiche.nom)
		if compendium.has(cle):
			var stat := String(compendium[cle])
			var index := _index_de_la_stat(stat)
			var remplaces := {"caracteristique_incantation": "caracteristique_incantation = %d" % index}
			var ajouts: Array = []
			# ⚠️⚠️ `_bloc_reecrit` ne REMPLACE que ce qui est écrit dans le fichier : une valeur qui vaut
			# encore le défaut (`NONE`) n'y est pas, et un remplacement seul ne l'écrirait donc jamais.
			# Mesuré le 5 janv. 2027 : les 203 fiches sont ressorties avec leur `scaling_dd` et SANS leur
			# caractéristique. Ce qui manque s'AJOUTE.
			if not (monstre["champs"] as Dictionary).has("caracteristique_incantation"):
				remplaces.erase("caracteristique_incantation")
				ajouts.append("caracteristique_incantation = %d" % index)
			if not (monstre["champs"] as Dictionary).has("scaling_dd"):
				ajouts.append("scaling_dd = \"%s\"" % MAITRISE)
			travaux.append({"debut": int(monstre["debut"]), "fin": int(monstre["fin"]),
				"remplacement": ChampsDEtatVersLesEffets._bloc_reecrit(
					monstre, lignes, [], remplaces, ajouts)})
			rapport["lanceurs_regles"] = int(rapport["lanceurs_regles"]) + 1
		elif not (rapport["sans_caracteristique"] as Array).has(fiche.nom):
			(rapport["sans_caracteristique"] as Array).append(fiche.nom)

	# ---- 2. LES CAPACITÉS PROPRES À DD FIXÉ : le DD écrit s'efface, le calcul reprend --------------
	for capacite in fiche.capacites_innées:
		if capacite == null:
			continue
		var id_capacite := _identifiant_de(capacite)
		if id_capacite.is_empty():
			# ⚠️ Un SORT DU CATALOGUE : il appartient à des centaines de fiches, on n'y touche pas.
			continue
		for effet in capacite.effets + capacite.effets_hit + capacite.effets_miss:
			if effet == null or effet.dd_fixe <= 0:
				continue
			var id_effet := _identifiant_de(effet)
			if id_effet.is_empty():
				(rapport["obstacles"] as Array).append(
					"%s : le DD %d de « %s » vit dans un fichier PARTAGÉ (%s) — laissé intact"
					% [chemin, effet.dd_fixe, capacite.nom, effet.resource_path])
				continue
			var choix := _stat_pour_dd(effet.dd_fixe, fiche, capacite.nom,
					FicheEntite.nom_stat_pour_ability(effet.stat_dd))
			if String(choix["stat"]).is_empty():
				(rapport["obstacles"] as Array).append(
					"%s : aucune caractéristique pour « %s » (DD %d)" % [chemin, capacite.nom, effet.dd_fixe])
				continue
			if not bool(choix["exact"]):
				# ⚠️⚠️ AUCUNE CARACTÉRISTIQUE NE REPRODUIT CE DD : ON NE TOUCHE À RIEN. Ces capacités sont
				# des ATTAQUES qui imposent un jet de sauvegarde — « Maul », « Sting », « Bite », un venin —
				# dont le DD de 5e est un nombre CHOISI, qui ne suit pas « 8 + prof + mod » (mesuré : le
				# Maul de l'Empyrean vaut 15 quand ses caractéristiques en donneraient 23). Le DD écrit
				# reste donc en place, et la capacité est signalée : c'est le seul moyen d'honorer « la même
				# valeur », puisque le moteur ne saura pas la retrouver.
				(rapport["dd_non_reproductibles"] as Array).append(
					"%s « %s » (DD %d, niveau %d, écart au plus proche %d)"
					% [fiche.nom, capacite.nom, effet.dd_fixe, fiche.level, int(choix["ecart"])])
				continue
			var bloc_effet := _le_bloc(blocs, id_effet)
			if bloc_effet.is_empty():
				(rapport["obstacles"] as Array).append(
					"%s : bloc de l'effet %s introuvable" % [chemin, id_effet])
				continue
			# ⭐ L'EFFET REÇOIT TOUT, ET C'EST LE POINT DÉLICAT : la caractéristique qui reproduit son DD,
			# la disparition du DD écrit, et la croissance.
			#
			# ⚠️⚠️ ELLE REMPLACE CELLE QUE L'IMPORT Y AVAIT POSÉE. Les 295 effets à DD fixé en portent déjà
			# un `stat_dd` pour 279 d'entre eux — mais c'est la caractéristique de la SAUVEGARDE du
			# compendium (« DC 18 Dexterity saving throw »), qui n'est PAS celle du calcul : avec elle, le DD
			# recalculé s'écarte du DD d'origine de +3 en médian, et BAISSE de 4 sur les souffles du dragon
			# bleu (mesuré le 5 janv. 2027). La demande de l'auteur est « la même valeur » : c'est donc la
			# caractéristique du CALCUL qui l'emporte ici.
			#
			# ⚠️ Sur d20, `stat_dd` ne sert QU'AU calcul du DD : la sauvegarde que la cible joue vient de
			# `effet.sauvegarde` (mesuré dans ApplicationEffets). En d100 il dit la défense de la cible — ces
			# fiches sont des monstres de d20, et le rapport le signale.
			var index_carac := _index_de_la_stat(String(choix["stat"]))
			var ajouts_effet: Array = []
			var remplaces_effet := {"stat_dd": "stat_dd = %d" % index_carac}
			if not (bloc_effet["champs"] as Dictionary).has("stat_dd"):
				# ⚠️ Un `NONE` n'est PAS écrit dans le `.tres` (c'est la valeur par défaut) : sans cet
				# ajout, la caractéristique ne serait posée nulle part et le DD resterait nu.
				remplaces_effet.erase("stat_dd")
				ajouts_effet.append("stat_dd = %d" % index_carac)
			if not (bloc_effet["champs"] as Dictionary).has("scaling_dd"):
				ajouts_effet.append("scaling_dd = \"%s\"" % MAITRISE)
			travaux.append({"debut": int(bloc_effet["debut"]), "fin": int(bloc_effet["fin"]),
				"remplacement": ChampsDEtatVersLesEffets._bloc_reecrit(
					bloc_effet, lignes, ["dd_fixe"], remplaces_effet, ajouts_effet)})
			if effet.stat_dd != index_carac:
				rapport["stat_dd_remplaces"] = int(rapport["stat_dd_remplaces"]) + 1
			rapport["capacites_reglees"] = int(rapport["capacites_reglees"]) + 1
			rapport["dd_liberes"] = int(rapport["dd_liberes"]) + 1
			if bool(choix["exact"]):
				rapport["dd_exacts"] = int(rapport["dd_exacts"]) + 1
			else:
				rapport["dd_approches"] = int(rapport["dd_approches"]) + 1
				var table: Dictionary = rapport["ecarts"]
				var ecart := int(choix["ecart"])
				table[ecart] = int(table.get(ecart, 0)) + 1

	if travaux.is_empty():
		return texte
	# ⚠️⚠️ DE LA FIN VERS LE DÉBUT : les index sont ceux du texte d'origine, donc une modification ne
	# décale jamais celles qui restent à faire. Et deux travaux qui se chevauchent abîmeraient le fichier :
	# si cela arrive, on ne touche à RIEN et on le dit.
	travaux.sort_custom(_du_plus_grand_au_plus_petit)
	for i in range(1, travaux.size()):
		if int(travaux[i]["fin"]) >= int(travaux[i - 1]["debut"]):
			(rapport["obstacles"] as Array).append(
				"TRAVAUX QUI SE CHEVAUCHENT (l.%d et l.%d), fichier laissé intact : %s" % [
					int(travaux[i - 1]["debut"]) + 1, int(travaux[i]["debut"]) + 1, chemin])
			return texte
	for travail in travaux:
		var debut := int(travail["debut"])
		var fin := int(travail["fin"])
		lignes = Array(lignes.slice(0, debut)) + Array(travail["remplacement"]) \
				+ Array(lignes.slice(fin + 1))
	return "\n".join(PackedStringArray(lignes))


## La caractéristique qui reproduit un DD écrit, cherchée avec la formule de l'auteur :
## `8 + bonus de maîtrise + modificateur`. Rend { stat, exact, ecart, prof }.
##
## ⭐⭐ L'ORDRE DES PRÉFÉRENCES, du meilleur au pire :
##   1. CELLE QUE L'IMPORT A DÉJÀ POSÉE, quand elle reproduit le DD exactement — c'est celle du compendium,
##      donc le SENS de la sauvegarde, et elle ne coûte rien à la valeur (« Paralyzing Touch » du lich) ;
##   2. sinon une de celles qui reproduisent le DD, départagée par le NOM de la capacité — un « souffle »
##      ou un venin se calculent sur la Constitution, une présence effrayante sur le Charisme ;
##   3. sinon, faute d'exactitude possible, la plus proche (l'écart est compté et rendu au rapport).
static func _stat_pour_dd(dd: int, fiche: FicheEntite, nom_de_la_capacite: String,
		deja_posee: String = "") -> Dictionary:
	var prof := int(Formules.valeur(GameConstants.DD_BONUS_DE_MAITRISE, fiche.level, false))
	var candidats: Array[String] = []
	var meilleur := 999
	var approche := ""
	for nom in NOMS_DE_STAT:
		var ecart := absi(8 + prof + fiche.get_modificateur(nom) - dd)
		if ecart == 0:
			candidats.append(nom)
		if ecart < meilleur:
			meilleur = ecart
			approche = nom
	if not deja_posee.is_empty() and candidats.has(deja_posee):
		return {"stat": deja_posee, "exact": true, "ecart": 0, "prof": prof}
	if not candidats.is_empty():
		return {"stat": _par_le_nom(nom_de_la_capacite, candidats), "exact": true, "ecart": 0, "prof": prof}
	return {"stat": approche, "exact": false, "ecart": meilleur, "prof": prof}


## Parmi plusieurs candidates, celle que le NOM de la capacité désigne — sinon la première.
static func _par_le_nom(nom: String, candidats: Array[String]) -> String:
	var bas := nom.to_lower()
	for mot in MOTS_DE_CONSTITUTION:
		if bas.contains(mot) and candidats.has("constitution"):
			return "constitution"
	for mot in MOTS_DE_CHARISME:
		if bas.contains(mot) and candidats.has("chance"):
			return "chance"
	return candidats[0]


## Le tri du projet : de la fin vers le début, pour que les index du texte d'origine restent valides.
static func _du_plus_grand_au_plus_petit(a: Dictionary, b: Dictionary) -> bool:
	return int(a["debut"]) > int(b["debut"])


## La fiche porte-t-elle un VRAI SORT — une capacité rangée dans le catalogue des sorts ? C'est ce qui
## distingue un lanceur d'une brute, et c'est la condition du premier travail.
static func _a_un_vrai_sort(fiche: FicheEntite) -> bool:
	for capacite in fiche.capacites_innées:
		if capacite != null and String(capacite.resource_path).begins_with(DOSSIER_SPELLS):
			return true
	return false


## L'identifiant d'une ressource ÉCRITE DANS CE FICHIER (« …/lich.tres::Resource_argl3 » → « Resource_argl3 »),
## ou une chaîne vide quand elle vient d'ailleurs (un sort du catalogue est partagé : on n'y touche pas).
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


## Le nom de fiche attendu pour un monstre : son nom d'affichage, espaces en underscores (la règle de
## l'import, qui fait aussi de la barre oblique une parenthèse : « Lizard King/Queen » → « Lizard_King_(Queen) »).
static func _fichier_du_nom(nom: String) -> String:
	var fichier := nom.strip_edges().replace(" ", "_")
	var barre := fichier.find("/")
	if barre >= 0:
		fichier = "%s_(%s)" % [fichier.substr(0, barre), fichier.substr(barre + 1)]
	return fichier.to_lower()


## ⭐ CE QUE LE COMPENDIUM DIT DE LA MAGIE DE CHAQUE MONSTRE. Trois tournures, mesurées :
##   • « … spellcasting ability is Intelligence (spell save DC 20) » — la plus courante ;
##   • « … uses Wisdom as his spellcasting ability » — les PNJ de campagne ;
##   • « Wisdom is its spellcasting ability » — les Darkling Elder, les Orcs de Shargaas ;
## et UNE COQUILLE du compendium, sur le Guardian Portrait : « innate spellcasting ability **os**
## Intelligence » (un « os » pour un « is »). ⚠️ Il écrit « spell casting » en DEUX MOTS, et coupe parfois
## le mot entre deux lignes : on recolle les lignes et on accepte les deux graphies.
static func _caracteristiques_du_compendium() -> Dictionary:
	var sortie := {}
	var fichier := FileAccess.open(FICHIER_XML, FileAccess.READ)
	if fichier == null:
		return sortie
	var contenu := fichier.get_as_text()
	fichier.close()
	var re_entree := RegEx.create_from_string("(?s)<monster>.*?</monster>")
	var re_nom := RegEx.create_from_string("<name>([^<]+)</name>")
	var re_est := RegEx.create_from_string("spell ?casting ability (?:is|os) (\\w+)")
	var re_utilise := RegEx.create_from_string("(\\w+)\\s+(?:is|os|as)\\s+\\w+\\s+spell ?casting ability")
	for resultat in re_entree.search_all(contenu):
		var bloc := resultat.get_string().replace("\t", " ").replace("\n", " ")
		var nom := re_nom.search(bloc)
		if nom == null:
			continue
		var carac := re_est.search(bloc)
		if carac == null:
			carac = re_utilise.search(bloc)
		if carac != null:
			var stat := String(STAT_DE_L_ABILITY.get(carac.get_string(1).to_lower(), ""))
			if not stat.is_empty():
				sortie[_fichier_du_nom(nom.get_string(1))] = stat
	return sortie


## ⭐⭐⭐⭐⭐ LE NIVEAU D'EMPLACEMENT D'UN TRAIT DE MONSTRE REVIENT À ZÉRO (5 janv. 2027).
##
## L'import de 5e écrit `niveau_slot = 1` sur TOUS les traits qu'il fabrique — un « Bite », un « Cold
## Breath », une « Frightful Presence » ne sont pourtant pas des sorts de niveau 1. Or le moteur ajoute
## ce niveau au DD (`EffetCapacite.get_dd`), ce qui faisait valoir à ces capacités leur DD du compendium
## **+3** au lieu du seul écart de `DD_BASE` (+2, voir le rapport de la passe).
##
## ⚠️ IL NE TOUCHE QUE LES CAPACITÉS QUE LA PASSE A MARQUÉES : une capacité ÉCRITE DANS UNE FICHE (jamais
## un sort du catalogue, qui appartient à des centaines de fiches) dont un effet porte
## `scaling_dd = <la formule du bonus de maîtrise>`, et dont le niveau d'emplacement vaut exactement 1. Un niveau plus
## élevé est laissé tel quel : il a peut-être été voulu.
static func regler_le_niveau_d_emplacement(a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"a_blanc": a_blanc,
		"fichiers_lus": 0,
		"fichiers_modifies": [],
		"capacites_remises_a_zero": 0,
		"niveaux_inattendus": [],
		"obstacles": [],
	}
	var a_faire: Array[Dictionary] = []
	for chemin in _les_tres():
		var fiche: FicheEntite = load(chemin)
		if fiche == null:
			(rapport["obstacles"] as Array).append("FICHE ILLISIBLE : %s" % chemin)
			continue
		rapport["fichiers_lus"] = int(rapport["fichiers_lus"]) + 1
		var a_regler: Array[String] = []
		for capacite in fiche.capacites_innées:
			if capacite == null or _identifiant_de(capacite).is_empty():
				continue
			var marquee := false
			for effet in capacite.effets + capacite.effets_hit + capacite.effets_miss:
				if effet != null and effet.scaling_dd == MAITRISE:
					marquee = true
					break
			if not marquee or capacite.niveau_slot <= 0:
				continue
			if capacite.niveau_slot != 1:
				(rapport["niveaux_inattendus"] as Array).append(
					"%s « %s » : niveau d'emplacement %d" % [fiche.nom, capacite.nom, capacite.niveau_slot])
				continue
			a_regler.append(_identifiant_de(capacite))
		if a_regler.is_empty():
			continue
		var texte := FileAccess.get_file_as_string(chemin)
		var lignes := Array(texte.split("\n"))
		var blocs := ChampsDEtatVersLesEffets._les_blocs(lignes)
		var travaux: Array[Dictionary] = []
		for id in a_regler:
			var bloc := _le_bloc(blocs, id)
			if bloc.is_empty():
				continue
			# ⚠️⚠️ UN `niveau_slot` ÉGAL À SON DÉFAUT N'EST PAS ÉCRIT dans le `.tres` : il faut donc
			# l'AJOUTER, et non le remplacer — sinon la capacité garde son `+1` au DD sans que rien ne
			# le dise (mesuré le 5 janv. 2027 : « 0 capacités remises à zéro »).
			var remplaces := {"niveau_slot": "niveau_slot = 0"}
			var ajouts: Array = []
			if not (bloc["champs"] as Dictionary).has("niveau_slot"):
				remplaces.erase("niveau_slot")
				ajouts.append("niveau_slot = 0")
			travaux.append({"debut": int(bloc["debut"]), "fin": int(bloc["fin"]),
				"remplacement": ChampsDEtatVersLesEffets._bloc_reecrit(
					bloc, lignes, [], remplaces, ajouts)})
			rapport["capacites_remises_a_zero"] = int(rapport["capacites_remises_a_zero"]) + 1
		if travaux.is_empty():
			continue
		travaux.sort_custom(_du_plus_grand_au_plus_petit)
		for i in range(1, travaux.size()):
			if int(travaux[i]["fin"]) >= int(travaux[i - 1]["debut"]):
				(rapport["obstacles"] as Array).append(
					"TRAVAUX QUI SE CHEVAUCHENT, fichier laissé intact : %s" % chemin)
				travaux.clear()
				break
		for travail in travaux:
			var debut := int(travail["debut"])
			var fin := int(travail["fin"])
			lignes = Array(lignes.slice(0, debut)) + Array(travail["remplacement"]) \
					+ Array(lignes.slice(fin + 1))
		a_faire.append({"chemin": chemin, "avant": texte,
			"apres": "\n".join(PackedStringArray(lignes))})
	_appliquer(a_faire, a_blanc, rapport)
	return rapport


## ⭐⭐⭐⭐⭐ LA CONVERSION DE QUELQUES FICHES CHOISIES PAR L'AUTEUR (5 janv. 2027).
##
## Les 26 DD écrits que la passe automatique n'a pas pu reproduire sont restés tels quels ; l'auteur a
## tranché pour DEUX d'entre eux : « on fait uniquement la demiliche (constitution) et le silver dragon
## (force comme les autres) ».
##
## `choix` : { identifiant de fichier → nom de la caractéristique }, par exemple
## `{"demilich": "constitution", "adult_silver_dragon": "force"}`. Toutes les capacités PROPRES de la
## fiche qui portent encore un DD écrit sont converties avec cette caractéristique.
##
## ⚠️⚠️ ELLE CHANGE LE DD, ET C'EST TOUT L'INTÉRÊT DU RAPPORT : la caractéristique imposée ne reproduit pas
## le DD écrit au point près (c'est justement pourquoi ces fiches étaient dans la liste), donc le DD rendu
## vaut l'ancien **+2 + l'écart de cette caractéristique**. Le rapport chiffre chaque capacité.
static func convertir_les_choisies(choix: Dictionary, a_blanc: bool = true) -> Dictionary:
	var rapport := {
		"a_blanc": a_blanc,
		"fichiers_lus": 0,
		"fichiers_modifies": [],
		"capacites_converties": 0,
		"effets_liberes": 0,
		"dd": [],
		"obstacles": [],
	}
	var a_faire: Array[Dictionary] = []
	for chemin in _les_tres():
		var fiche: FicheEntite = load(chemin)
		if fiche == null:
			(rapport["obstacles"] as Array).append("FICHE ILLISIBLE : %s" % chemin)
			continue
		rapport["fichiers_lus"] = int(rapport["fichiers_lus"]) + 1
		var cle := _fichier_du_nom(fiche.nom)
		if not choix.has(cle):
			continue
		var stat_imposee := String(choix[cle])
		var index := _index_de_la_stat(stat_imposee)
		if index == GameConstants.Abilities.NONE:
			(rapport["obstacles"] as Array).append(
				"%s : caractéristique inconnue « %s »" % [fiche.nom, stat_imposee])
			continue
		var prof := int(Formules.valeur(GameConstants.DD_BONUS_DE_MAITRISE, fiche.level, false))
		var texte := FileAccess.get_file_as_string(chemin)
		var lignes := Array(texte.split("\n"))
		var blocs := ChampsDEtatVersLesEffets._les_blocs(lignes)
		var travaux: Array[Dictionary] = []
		# ⚠️ Le MÊME bloc ne se prépare qu'une fois : une capacité peut porter plusieurs effets à DD écrit,
		# et deux effets peuvent partir d'un même bloc. Deux travaux sur les mêmes lignes se
		# chevaucheraient et le fichier serait laissé intact (mesuré : c'est le garde-fou de l'outil).
		var vus := {}
		var dd_du_fichier: Array = []
		for capacite in fiche.capacites_innées:
			if capacite == null:
				continue
			var id_capacite := _identifiant_de(capacite)
			if id_capacite.is_empty():
				# Un SORT DU CATALOGUE : il appartient à des centaines de fiches, on n'y touche pas.
				continue
			for effet in capacite.effets + capacite.effets_hit + capacite.effets_miss:
				if effet == null or effet.dd_fixe <= 0:
					continue
				var id_effet := _identifiant_de(effet)
				if id_effet.is_empty():
					(rapport["obstacles"] as Array).append(
						"%s : le DD %d de « %s » vit dans un fichier PARTAGÉ (%s) — laissé intact"
						% [chemin, effet.dd_fixe, capacite.nom, effet.resource_path])
					continue
				# ---- 1. La CAPACITÉ quitte le niveau 1 de l'import, comme les 269 : sans cela, le DD
				# rendu serait gonflé d'un point de plus que celui annoncé au rapport.
				if capacite.niveau_slot > 0 and not vus.has(id_capacite):
					var bloc_capacite := _le_bloc(blocs, id_capacite)
					if not bloc_capacite.is_empty():
						var marque_c := "%s:%s" % [id_capacite, id_capacite]
						vus[marque_c] = true
						var remplaces_c := {"niveau_slot": "niveau_slot = 0"}
						var ajouts_c: Array = []
						if not (bloc_capacite["champs"] as Dictionary).has("niveau_slot"):
							remplaces_c.erase("niveau_slot")
							ajouts_c.append("niveau_slot = 0")
						travaux.append({"debut": int(bloc_capacite["debut"]),
							"fin": int(bloc_capacite["fin"]),
							"remplacement": ChampsDEtatVersLesEffets._bloc_reecrit(
								bloc_capacite, lignes, [], remplaces_c, ajouts_c)})
				# ---- 2. L'EFFET perd son DD écrit et reçoit la caractéristique IMPOSÉE par l'auteur —
				# qu'on ne cherche pas à justifier : elle est son choix. Le rapport chiffre l'écart.
				var bloc_effet := _le_bloc(blocs, id_effet)
				if bloc_effet.is_empty():
					(rapport["obstacles"] as Array).append(
						"%s : bloc de l'effet %s introuvable" % [chemin, id_effet])
					continue
				if vus.has(id_effet):
					continue
				vus[id_effet] = true
				var remplaces_e := {"stat_dd": "stat_dd = %d" % index}
				var ajouts_e: Array = []
				if not (bloc_effet["champs"] as Dictionary).has("stat_dd"):
					remplaces_e.erase("stat_dd")
					ajouts_e.append("stat_dd = %d" % index)
				if not (bloc_effet["champs"] as Dictionary).has("scaling_dd"):
					ajouts_e.append("scaling_dd = \"%s\"" % MAITRISE)
				travaux.append({"debut": int(bloc_effet["debut"]), "fin": int(bloc_effet["fin"]),
					"remplacement": ChampsDEtatVersLesEffets._bloc_reecrit(
						bloc_effet, lignes, ["dd_fixe"], remplaces_e, ajouts_e)})
				var dd := GameConstants.DD_BASE + fiche.get_modificateur(stat_imposee) + prof
				dd_du_fichier.append("%s « %s » : DD écrit %d -> %d (%+d) [%s]"
					% [fiche.nom, capacite.nom, effet.dd_fixe, dd, dd - effet.dd_fixe, stat_imposee])
				rapport["capacites_converties"] = int(rapport["capacites_converties"]) + 1
				rapport["effets_liberes"] = int(rapport["effets_liberes"]) + 1
		if travaux.is_empty():
			continue
		travaux.sort_custom(_du_plus_grand_au_plus_petit)
		var chevauchement := false
		for i in range(1, travaux.size()):
			if int(travaux[i]["fin"]) >= int(travaux[i - 1]["debut"]):
				chevauchement = true
		if chevauchement:
			(rapport["obstacles"] as Array).append(
				"TRAVAUX QUI SE CHEVAUCHENT, fichier laissé intact : %s" % chemin)
			continue
		for travail in travaux:
			var debut := int(travail["debut"])
			var fin := int(travail["fin"])
			lignes = Array(lignes.slice(0, debut)) + Array(travail["remplacement"]) \
					+ Array(lignes.slice(fin + 1))
		a_faire.append({"chemin": chemin, "avant": texte,
			"apres": "\n".join(PackedStringArray(lignes))})
		(rapport["dd"] as Array).append_array(dd_du_fichier)
	_appliquer(a_faire, a_blanc, rapport)
	return rapport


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
	sortie.sort()
	return sortie
