class_name SignesDeChance

## Les signes de chance : ce qu'un personnage de d20 tire au sort en arrivant.
##
## Le catalogue est le dossier `GameConstants.DOSSIER_SIGNES_DE_CHANCE` : chaque `.tres` de `FicheCapacite`
## déposé là est un signe possible, et le dossier est relu à chaque arrivée — rien n'est énuméré ailleurs.
##
## C'est le d20 seul : en d100, un personnage ne tire rien. Le système se lit donc à chaque fois
## (`GameState.get_systeme_de_regles`). Un signe est un DON : `FicheCapacite`, catégorie « Don », rangé dans
## `FicheEntite.dons`, là où le lisent les effets (`FicheEntite.get_dons_et_talents`) comme la fiche.
##
## Un dossier vide ne casse rien : un signe nul est rendu, et la création continue.


## Tous les signes du dossier, triés par NOM DE FICHIER (ordre stable). Vide si le dossier n'existe pas.
static func get_les_signes() -> Array[FicheCapacite]:
	var signes: Array[FicheCapacite] = []
	# Lister de `FileUtils` : dans un build, Godot range `signe.tres` sous `signe.tres.remap`, un filtre
	# « .tres » ne trouverait rien. L'ordre du dossier ne suffit pas : on trie par nom de fichier.
	var fichiers: Array[String] = FileUtils.get_files_in_dir(GameConstants.DOSSIER_SIGNES_DE_CHANCE, ["tres"])
	fichiers.sort()
	for chemin in fichiers:
		var signe: FicheCapacite = load(chemin) as FicheCapacite
		if signe != null:
			signes.append(signe)
	return signes


## Un signe au hasard parmi ceux du dossier. Null s'il n'y en a aucun : un catalogue vide ne doit pas faire
## échouer une création.
static func tirer() -> FicheCapacite:
	var signes := get_les_signes()
	if signes.is_empty():
		return null
	return signes[DiceUtils.random_int(0, signes.size() - 1)]


## Donne son signe à un personnage qui arrive. Seule porte, empruntée par la CRÉATION
## (`CreationPersonnage.creer`) et par l'ARRIVÉE D'UN ROSTER (`FicheEntite.arriver_du_roster`), pour que les
## deux ne divergent pas.
##
## Rien en d100, rien pour un personnage qui a DÉJÀ le sien (un rappel ne double jamais un don), et rien si
## le joueur a coupé les signes porte-bonheur (`Options.get_signes_de_chance_actifs`, défaut VRAI). Le
## réglage se lit ici, à l'instant du tirage : les deux appelants n'ont pas à le relire.
##
## Rend le signe donné, ou null quand il n'y avait rien à donner.
static func donner_a(perso: FicheEntite) -> FicheCapacite:
	if perso == null:
		return null
	if not Options.get_signes_de_chance_actifs():
		return null
	if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D20:
		return null
	var signes := get_les_signes()
	if signes.is_empty():
		return null
	for deja in perso.dons:
		if deja != null and signes.has(deja):
			return null
	var signe := signes[DiceUtils.random_int(0, signes.size() - 1)]
	perso.dons.append(signe)
	# Le personnage arrive plein, signe compris : un don peut élargir les MAXIMA (« Né sous une bonne
	# étoile » donne +2 PV) alors que la fiche a rempli ses réserves AVANT ce tirage
	# (`appliquer_definition_classe`) — sans ce rappel, le héros naissait blessé.
	#
	# C'est ici et pas chez les deux appelants : la garde du dessus rend la main dès qu'un personnage a
	# déjà son signe, donc jamais pour une fiche rechargée ni pour un blessé qu'on rappelle.
	perso.pv_actuels = perso.get_pv_max_totale()
	perso.mp_actuels = perso.get_mp_max_totale()
	perso.sp_actuels = perso.get_sp_max_totale()
	return signe


## Le signe tel qu'on le raconte : « Signe de chance : <nom> ». Vide quand il n'y a rien à dire (d100, ou
## catalogue vide).
static func get_texte(signe: FicheCapacite) -> String:
	if signe == null:
		return ""
	return Traduction.texte("Signe de chance : %s") % signe.nom
