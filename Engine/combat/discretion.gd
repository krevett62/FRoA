class_name Discretion

## SE CACHER : jet de discrétion contre la perception du meilleur adversaire. En cas de succès, le personnage
## est caché jusqu'à son action offensive (soigner ne compte pas) : il ne peut pas être ciblé
## individuellement (une capacité de MASSE le touche), et frapper depuis la cachette donne AVANTAGE et
## DÉGÂTS DOUBLÉS (plus l'attaque sournoise de la classe).
##
##  • LA CACHETTE EST UN STATUT DU CATALOGUE (« Caché », identifiant `hidden`, famille
##    `GameConstants.States.HIDDEN`, un `.tres` dans `res://Resources/Statuts/`), comme la Défense de la
##    posture défensive. Il ne porte AUCUN EFFET : c'est une RÈGLE. Le moteur le connaît donc partout :
##    `a_le_statut`, l'affichage, la sauvegarde, la levée de fin de combat (« temporaire ») et `reveler`.
##  • L'INCIBLABILITÉ EST UN FILTRE DE CHOIX, PAS UNE DISSIMULATION : le caché est ÉCARTÉ de la liste où
##    l'IA choisit — `filtrer_les_ciblables`, appelé par le choix de cible d'une attaque et d'une capacité
##    à CIBLE UNIQUE. Il n'est jamais « raté » par un jet : il n'est pas choisi. Une capacité de MASSE ne
##    choisit personne : elle ne filtre rien, et le touche.
##  • LE JET EST CELUI DU SYSTÈME (`ReglesCombat.resoudre_competence`) : le score PASSIF de l'adversaire le
##    plus vigilant EST la difficulté du jet de discrétion — le d20 lance 1d20 + son modificateur contre ce
##    score ; le d100 joue un JET OPPOSÉ : 1d100 ≤ clamp(50 + compétence utilisée − compétence opposée, 5, 95).
##  • CE QUI RESTE À L'APPELANT : l'action elle-même, l'AVANTAGE du coup (un paramètre de dé, voir
##    DiceUtils) et le fait de RÉVÉLER le personnage quand il attaque — `reveler` n'est à appeler que par
##    ceux qui frappent (pas un soin). Les dégâts doublés sont branchés dans FicheEntite.attaquer_avec_arme.

## La compétence du fuyard, et celle qui le guette — deux entrées du catalogue COMPETENCES.
const COMPETENCE: String = "discretion"
const COMPETENCE_ADVERSE: String = "perception"

## L'IDENTIFIANT DE LA CACHETTE dans le catalogue des états (`res://Resources/Statuts/hidden.tres`), et le
## SEUL endroit où ce nom est écrit : le statut déclare sa famille (`GameConstants.States.HIDDEN`), son nom
## affiché (« Caché »), son sigle et ses drapeaux. C'est un statut SANS EFFET : une RÈGLE.
const STATUT: String = "hidden"


## ==============================================================================
## SE CACHER (la règle)
## ==============================================================================

## Le SCORE PASSIF STABLE d'une compétence (aucun dé) : « 10 + sa valeur » en d20, la compétence totale en
## d100. C'est le système qui le calcule (voir ReglesCombat.get_score_passif) ; c'est lui qui sert de
## difficulté au fuyard.
static func get_score_passif(perso: FicheEntite, regles: ReglesCombat, competence: String = COMPETENCE_ADVERSE) -> int:
	if perso == null or regles == null:
		return 0
	return regles.get_score_passif(perso, competence)


## LE MEILLEUR GUETTEUR du camp adverse : celui dont le score passif de perception est le plus haut. Rend
## `{"entite": … , "score": …}` — un score de 0 quand personne ne guette : on se cache sans mal de qui ne
## regarde pas.
static func get_meilleur_guetteur(adversaires: Array, regles: ReglesCombat) -> Dictionary:
	var meilleur: FicheEntite = null
	var meilleur_score := -1
	for adversaire in adversaires:
		if adversaire == null or not adversaire.est_vivant():
			continue
		var score := (
			regles.get_difficulte_opposee(adversaire, COMPETENCE_ADVERSE) if regles != null else 0
		)
		if score > meilleur_score:
			meilleur = adversaire
			meilleur_score = score
	return {"entite": meilleur, "score": maxi(meilleur_score, 0)}


## LE GESTE : un seul jet, contre le meilleur guetteur, et la cachette ne se pose QUE si le jet passe — un
## échec laisse le personnage en pleine vue, et il peut réessayer (chaque tentative coûte un tour, c'est au
## combat de le dire).
##
## Rend un dictionnaire pour le journal : « reussi », « resultat » (le jet du système, à montrer tel quel),
## « guetteur » (le FicheEntite qui l'a repéré, ou null), « difficulte » et « texte ».
static func se_cacher(fuyard: FicheEntite, adversaires: Array, regles: ReglesCombat) -> Dictionary:
	var vide := {"reussi": false, "resultat": null, "guetteur": null, "difficulte": 0, "texte": ""}
	if fuyard == null or not fuyard.est_vivant():
		return vide

	var guetteur := get_meilleur_guetteur(adversaires, regles)
	var difficulte := int(guetteur["score"])
	# En d100, jet OPPOSÉ : 1d100 ≤ clamp(50 + compétence du fuyard − compétence du guetteur, 5, 95) — la
	# cible est l'égalité (`CIBLE_D100_OPPOSEE`) et la difficulté d100 EST le score du guetteur ; le d20
	# ignore ces deux arguments et lit `difficulte` comme DD.
	var resultat := (
		regles.resoudre_competence(
			fuyard, COMPETENCE, difficulte, false, ReglesCombat.CIBLE_D100_OPPOSEE, difficulte
		)
		if regles != null else null
	)
	var reussi := resultat != null and resultat.valide and resultat.reussi
	if reussi:
		poser_la_cachette(fuyard)
	return {
		"reussi": reussi,
		"resultat": resultat,
		"guetteur": guetteur["entite"],
		"difficulte": difficulte,
		"texte": get_texte(fuyard, guetteur["entite"], difficulte, reussi, resultat),
	}


## Ce que le journal raconte — la règle écrit la phrase, l'écran la pose telle quelle.
static func get_texte(fuyard: FicheEntite, guetteur: FicheEntite, difficulte: int, reussi: bool,
		resultat: ResultatCompetence) -> String:
	var qui := fuyard.nom if fuyard != null else "?"
	var jet := resultat.get_texte(GameConstants.get_nom_competence(COMPETENCE)) if resultat != null else ""
	if reussi:
		if guetteur == null or difficulte <= 0:
			return Traduction.texte("DISCRETION_GET_TEXTE_TEXT_FOND_OMBRE") % qui
		return Traduction.texte("DISCRETION_GET_TEXTE_TEXT_REUSSI") % [qui, guetteur.nom, jet]
	if guetteur == null:
		return Traduction.texte("DISCRETION_GET_TEXTE_TEXT_CHERCHE_OMBRE") % qui
	return Traduction.texte("DISCRETION_GET_TEXTE_TEXT_REPERE_GARDE") % [qui, guetteur.nom, difficulte, jet]


## ==============================================================================
## POSER ET LEVER LA CACHETTE
## ==============================================================================

## Pose la cachette : UNE entrée d'état, celle du statut du catalogue, sans effet — c'est la cachette, la
## règle entière (elle ne change aucun nombre : voir `filtrer_les_ciblables`). Idempotent.
## Rend ce que le catalogue a à dire (une phrase, ou rien : un état sans effet ne produit pas de message).
static func poser_la_cachette(perso: FicheEntite) -> String:
	if perso == null:
		return ""
	reveler(perso)
	var phrases: Array[String] = perso.appliquer_statut(STATUT)
	return "\n".join(phrases)


## Le personnage est-il caché ? On interroge le STATUT, comme le moteur le fait pour la paralysie ou la
## défense : c'est la famille qui répond, pas un nom recopié — une variante du catalogue reste reconnue.
static func est_cache(perso: FicheEntite) -> bool:
	if perso == null:
		return false
	return perso.a_le_statut(STATUT)


## LE PERSONNAGE EST DÉCOUVERT : une action offensive le met en pleine vue, et une seule suffit. Rend true
## s'il était caché (l'appelant peut alors l'annoncer). À n'appeler QUE pour ce qui frappe : soigner un
## allié ne trahit pas une cachette.
static func reveler(perso: FicheEntite) -> bool:
	if perso == null:
		return false
	var etait := est_cache(perso)
	perso.retirer_statut(STATUT)
	return etait


## L'AVANTAGE DU COUP : la réponse que le jet de touche doit lire — 1 quand l'attaquant sort de l'ombre, 0
## sinon. C'est le SYSTÈME qui décide ce qu'il en fait (le d20 lance deux dés et garde le meilleur, voir
## ReglesD20.resoudre_attaque_contre).
## À lire AVANT `reveler` : il n'y a plus d'avantage une fois le personnage découvert — l'écran de combat
## joue donc la salve PUIS lève la cachette.
static func avantage_de_l_attaquant(perso: FicheEntite) -> int:
	return 1 if est_cache(perso) else 0


## L'AVANTAGE DANS LE d100 : le d100 touche quand `val >= seuil`, donc on ABaisse le seuil du coup. Même
## rôle que l'avantage du d20, dont la mécanique (relancer un dé) n'a pas de sens ici.
##
## LE SIGNE EST CELUI DE LA MAISON, ET IL PORTE À CONFUSION : la valeur rendue est de combien le seuil est
## ABaissé (le d100 fait `seuil = seuil_touche - malus_seuil`). Un AVANTAGE rend un nombre POSITIF, un
## DÉSAVANTAGE un nombre NÉGATIF.
##
## IL PART DU MÊME TOTAL QUE LE d20 (voir `avantage_total`) : la cachette, ce que l'attaquant porte et ce
## que sa cible offre.
static func malus_de_seuil_d100(perso: FicheEntite, defenseur: FicheEntite = null) -> int:
	return avantage_total(perso, defenseur) * GameConstants.DISCRETION_MALUS_SEUIL_D100


## L'AVANTAGE TOTAL D'UN COUP, EN UN SEUL ENDROIT : la CACHETTE (voir `avantage_de_l_attaquant`), ce que
## L'ATTAQUANT porte (`Statut.avantage_attaque`) et ce que la CIBLE offre à qui la vise
## (`Statut.avantage_adversaire`).
##
## UN POINT UNIQUE, PARCE QUE LES DEUX SYSTÈMES DOIVENT DIRE LA MÊME CHOSE : le d20 s'en sert comme nombre
## de dés à garder (`DiceUtils.random_roll`), le d100 comme un décalage de seuil (`malus_de_seuil_d100`).
##
## RAMENÉ À ±1, ET C'EST LA RÈGLE DU d20 : deux avantages ne font pas deux dés de plus, et un désavantage
## ANNULE un avantage au lieu de composer avec lui. Un total de 0 laisse le jet simple.
static func avantage_total(attaquant: FicheEntite, defenseur: FicheEntite = null) -> int:
	if attaquant == null:
		return 0
	return clampi(
		avantage_de_l_attaquant(attaquant)
			+ attaquant.get_avantage_attaque()
			+ (defenseur.get_avantage_adversaire() if defenseur != null else 0),
		-1, 1
	)


## ==============================================================================
## LES DÉGÂTS D'UN COUP PORTÉ DEPUIS L'OMBRE
## ==============================================================================

## Les dégâts d'une attaque, doublés quand elle part de la cachette, augmentés de l'attaque sournoise de la
## classe. À lire AVANT de révéler le personnage : une fois `reveler` appelé, le coup n'est qu'un coup.
##
## Rend les dégâts INCHANGÉS quand il n'est pas caché — c'est le même appel dans les deux cas.
static func multiplier_les_degats(perso: FicheEntite, degats: int) -> int:
	if perso == null or degats <= 0 or not est_cache(perso):
		return degats
	return degats * GameConstants.DISCRETION_MULTIPLICATEUR + get_attaque_sournoise(perso)


## L'ATTAQUE SOURNOISE D'UN PERSONNAGE : deux parts additionnées, toutes deux des FORMULES (« utiliser une
## String pour Get_value et non un int ») :
##   • celle de sa CLASSE, dans son `.tres` (voir `DefinitionClasse.attaque_sournoise`) ;
##   • celle de SA fiche (`FicheEntite.attaque_sournoise`), pour ce qui n'est pas la classe — un don, un
##     objet, un réglage d'atelier.
## Une formule EST la table de progression : le mot `niveau` y est remplacé par son niveau avant
## l'évaluation (« 1d6 », « 2+niveau », « niveau/2 »), et un dé se RELANCE à chaque coup.
static func get_attaque_sournoise(perso: FicheEntite) -> int:
	if perso == null:
		return 0
	var base := 0
	var definition: DefinitionClasse = DefinitionsPersonnage.get_classe(perso.classe)
	if definition != null:
		base = _valeur_de_formule(definition.attaque_sournoise, perso.level)
	return base + _valeur_de_formule(perso.attaque_sournoise, perso.level)


## Une formule de niveau : ce qu'elle vaut POUR CE LEVEL. Vide, elle ne vaut rien — c'est le cas de toutes
## les fiches qui n'en déclarent pas.
## C'EST `Formules` QUI LIT : le mot `niveau`, l'arithmétique (parenthèses, ×, ÷) et les dés sont l'affaire
## d'un utilitaire partagé.
static func _valeur_de_formule(formule: String, niveau: int) -> int:
	return Formules.valeur(formule, niveau)


## LES DÉGÂTS D'UN EFFET LANCÉ DEPUIS L'OMBRE : doublés quand la capacité frappe d'un JET DE TOUCHE de sort —
## une boule de feu, qui n'en fait pas, garde ses dégâts.
## Un effet de dégâts d'ARME n'est pas concerné : son chemin passe par `attaquer_avec_arme`, qui a déjà
## doublé — le faire ici le quadruplerait. D'où ce nom qui parle de SORT.
static func degats_d_un_effet(lanceur: FicheEntite, cap: FicheCapacite, degats: int) -> int:
	if cap == null or not cap.is_spell_attack:
		return degats
	return multiplier_les_degats(lanceur, degats)


## QUI PEUT ÊTRE CHOISI : se cacher ne donne PAS 100 % de dissimulation, mais empêche d'être pris pour cible
## par une attaque ou une capacité qui n'a qu'UNE SEULE cible — il est IGNORÉ dans le choix des cibles de
## l'IA tant qu'il n'est pas sorti de sa cachette.
##
## C'est donc le CHOIX qui l'oublie, et non le jet qui le rate : on filtre la liste des candidats AVANT de
## tirer au sort dedans (voir ApplicationEffets.get_cibles et Combat.choisir_cible_equipe_ponderee).
##
## UNE CAPACITÉ DE MASSE NE PASSE PAS PAR ICI : elle ne choisit personne (elle prend tout le camp), donc un
## caché la subit. Si PERSONNE n'est ciblable (toute l'équipe dans l'ombre), la liste rendue est VIDE :
## c'est à l'appelant de décider ce qu'il fait d'un monstre sans cible visible (voir combat.gd, qui le fait
## attendre).
static func filtrer_les_ciblables(membres: Array) -> Array:
	var gardes: Array[FicheEntite] = []
	for membre in membres:
		var perso: FicheEntite = membre
		if perso == null or not perso.est_vivant() or est_cache(perso):
			continue
		gardes.append(perso)
	return gardes
