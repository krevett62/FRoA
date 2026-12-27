class_name SignesDeChance

## ⭐⭐⭐ LES SIGNES DE CHANCE — ce qu'un personnage de d20 TIRE AU SORT EN ARRIVANT.
##
## Demande de l'auteur, 10 déc. 2026 : « j'aimerai en d20 introduire une influence du score de chance sur les
## personnages. A la création au centre d'entraînement ou à l'initialisation du roster de base, chaque
## personnage tire une capacité parmis celles listées dans le dossier "res://Resources/Feats/Lucky signs/" ».
##
## ⭐ LE CATALOGUE EST LE DOSSIER (`GameConstants.DOSSIER_SIGNES_DE_CHANCE`) : chaque `.tres` de `FicheCapacite`
## déposé là est un signe possible. L'auteur en ajoute et en retire autant qu'il veut, sans rien énumérer nulle
## part — le dossier est relu À CHAQUE ARRIVÉE, donc un signe écrit à chaud est pris tout de suite.
##
## ⚠️⚠️ C'EST LE d20 SEUL (l'auteur : « j'aimerai en d20… ») : en d100, un personnage ne tire RIEN — le score de
## Chance n'y joue pas le même rôle. Le système est donc lu à chaque fois (`GameState.get_systeme_de_regles`),
## rarement plutôt que figé quelque part.
##
## ⚠️ UN SIGNE EST UN DON, et il n'y a rien de nouveau à inventer pour le porter : `FicheCapacite`, catégorie
## « Don », rangé dans `FicheEntite.dons` — exactement là où le schéma de l'auteur le place, et ce que lisent
## les effets (`FicheEntite.get_dons_et_talents`) comme la fiche de personnage.
##
## ⚠️ UN DOSSIER VIDE NE CASSE RIEN : un signe nul est rendu, et la création continue — un catalogue qu'on vide
## ne doit pas empêcher de créer un personnage.


## ⭐ TOUS LES SIGNES DU DOSSIER, triés par NOM DE FICHIER : l'ordre est stable, et c'est ce qui permet de
## savoir ce qui est offert sans lire le dossier deux fois de la même façon. Vide si le dossier n'existe pas.
static func get_les_signes() -> Array[FicheCapacite]:
	var signes: Array[FicheCapacite] = []
	# ⚠️⚠️ LE LISTER DE `FileUtils`, POUR LA MÊME RAISON QUE PARTOUT AILLEURS (18 déc. 2026) : dans un build,
	# Godot range `signe.tres` sous `signe.tres.remap` (mesuré sur un paquet réel) — un filtre « .tres » ne
	# trouvait donc RIEN, et plus un seul personnage ne recevait son signe, sans un mot. L'ordre du dossier
	# ne suffit pas : on trie par nom de fichier.
	var fichiers: Array[String] = FileUtils.get_files_in_dir(GameConstants.DOSSIER_SIGNES_DE_CHANCE, ["tres"])
	fichiers.sort()
	for chemin in fichiers:
		var signe: FicheCapacite = load(chemin) as FicheCapacite
		if signe != null:
			signes.append(signe)
	return signes


## ⭐ UN SIGNE AU HASARD, parmi ceux du dossier. Null quand il n'y en a aucun : voir l'en-tête, un catalogue
## vide ne doit pas faire échouer une création.
static func tirer() -> FicheCapacite:
	var signes := get_les_signes()
	if signes.is_empty():
		return null
	return signes[DiceUtils.random_int(0, signes.size() - 1)]


## ⭐⭐ DONNER SON SIGNE À UN PERSONNAGE QUI ARRIVE — LA SEULE PORTE, et c'est voulu : la CRÉATION
## (`CreationPersonnage.creer`) et l'ARRIVÉE D'UN ROSTER (`FicheEntite.arriver_du_roster`) passent par ici, si
## bien que les deux ne peuvent pas diverger. Demande de l'auteur : « A la création au centre d'entraînement ou
## à l'initialisation du roster de base » — les deux, la même règle.
##
## ⚠️ RIEN EN d100, et RIEN pour un personnage qui a DÉJÀ le sien : un rappel ne double jamais un don (un
## roster rechargé, ou une fiche relue, ne doit pas accumuler les signes).
##
## ⭐⭐ ET RIEN SI LE JOUEUR A COUPÉ LES SIGNES PORTE-BONHEUR (voir `Options.get_signes_de_chance_actifs`, dont
## le défaut est VRAI : « ajouter une option dans le menu (activer les signes porte-bonheur) défaut sur vrai »).
## Le réglage se lit ICI, à l'instant du tirage : c'est le seul endroit qui le fait, et il n'a donc pas à être
## relu par les deux appelants.
##
## Rend le signe donné — l'appelant peut le raconter — ou null quand il n'y avait rien à donner.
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
	# ⭐⭐⭐⭐⭐ ET LE PERSONNAGE ARRIVE PLEIN, SIGNE COMPRIS (mesuré le 7 janv. 2027). Un signe est un DON, et un
	# don peut élargir les MAXIMA : « Né sous une bonne étoile » donne +2 PV. Or ce tirage est le DERNIER geste de
	# la naissance (`CreationPersonnage.creer` l'appelle après la classe et le passé) alors que la fiche a rempli
	# ses réserves AVANT lui (`pv_actuels = get_pv_max_totale()`, voir appliquer_definition_classe) : le héros
	# naissait donc BLESSÉ, et de combien dépendait du signe tiré — donc d'un jet. Mesuré : 6 créations sur 20
	# commençaient à 3/5, 2/4, 6/8…
	#
	# ⚠️⚠️ C'EST ICI, ET PAS CHEZ LES DEUX APPELANTS : cette fonction est LA PORTE des deux naissances (la création
	# au centre d'entraînement et l'arrivée d'un roster), et la même promesse vaut pour les deux — la recopier
	# deux fois la ferait diverger. ⚠️ Et elle ne peut pas SOIGNER quelqu'un par accident : la garde du dessus
	# rend la main sans rien faire dès qu'un personnage a déjà son signe, donc jamais pour une fiche rechargée ni
	# pour un blessé qu'on rappelle.
	perso.pv_actuels = perso.get_pv_max_totale()
	perso.mp_actuels = perso.get_mp_max_totale()
	perso.sp_actuels = perso.get_sp_max_totale()
	return signe


## Le signe tel qu'on le raconte, à la création comme dans un journal : « Signe de chance : Né sur le champ de
## bataille. » Vide quand il n'y a rien à dire (d100, ou catalogue vide).
static func get_texte(signe: FicheCapacite) -> String:
	if signe == null:
		return ""
	return "Signe de chance : %s" % signe.nom
