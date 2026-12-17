class_name Discretion

## ⭐⭐⭐ SE CACHER (demande de l'auteur, 8 déc. 2026) : « ajouter une action "se cacher" et un état
## CACHÉ en combat — jet de discrétion contre la perception du meilleur adversaire ; en cas de succès
## le personnage est caché jusqu'à une action offensive (soigner ne compte pas), il ne peut pas être
## ciblé individuellement (un sort de MASSE le touche), et une action offensive depuis la cachette
## donne AVANTAGE et DÉGÂTS DOUBLÉS (plus l'attaque sournoise de la classe) ».
##
## COMMENT ÇA TIENT SANS UNE LIGNE DE COMBAT :
##
##  • LA CACHETTE EST UN STATUT DU CATALOGUE, comme la Défense de la posture défensive : « Caché »,
##    identifiant `hidden`, famille `GameConstants.States.HIDDEN` — un `.tres` dans
##    `res://Resources/Statuts/`. Il ne porte AUCUN EFFET : c'est une RÈGLE, le cas que le catalogue
##    prévoit pour « Charmé, Confus, Aveugle, un état de script ». Le moteur le connaît donc partout
##    du même coup : `a_le_statut`, l'affichage de la fiche et des pastilles, la sauvegarde, la levée
##    de fin de combat (« temporaire »), et la levée par `reveler`.
##
##  • L'INCIBLABILITÉ EST UN FILTRE DE CHOIX, PAS UNE DISSIMULATION (règle de l'auteur, 8 déc. 2026,
##    qui corrige la première version) : le caché est ÉCARTÉ de la liste où l'IA va choisir —
##    `filtrer_les_ciblables`, appelé par le choix de cible d'une attaque et d'une capacité à CIBLE
##    UNIQUE. Il n'est donc jamais « raté » par un jet : il n'est pas choisi. ⚠️ Une capacité de
##    MASSE ne choisit personne : elle ne filtre rien, et le touche.
##
##  • LE JET EST CELUI DU SYSTÈME (`ReglesCombat.resoudre_competence`), pour les deux : le score
##    PASSIF de l'adversaire le plus vigilant EST la difficulté du jet de discrétion. Le d20 lance
##    donc 1d20 + son modificateur contre ce score, le d100 son propre seuil — sans que cette règle
##    ait à connaître ni l'un ni l'autre.
##
##  • CE QUI RESTE À L'APPELANT : l'action elle-même (le bouton de l'écran de combat), l'AVANTAGE du
##    coup (un paramètre de dé, voir DiceUtils), et le fait de RÉVÉLER le personnage quand il attaque
##    — une attaque, oui, mais pas un soin : `reveler` est à appeler par ceux qui frappent, et par eux
##    seuls. Les dégâts doublés, eux, sont déjà branchés dans FicheEntite.attaquer_avec_arme.

## La compétence du fuyard, et celle qui le guette — deux entrées du catalogue COMPETENCES.
const COMPETENCE: String = "discretion"
const COMPETENCE_ADVERSE: String = "perception"

## ⭐⭐⭐ L'IDENTIFIANT DE LA CACHETTE dans le catalogue des états
## (`res://Resources/Statuts/hidden.tres`), et le SEUL endroit où ce nom est écrit : le statut déclare
## sa famille (`GameConstants.States.HIDDEN`), son nom affiché (« Caché »), son sigle et ses drapeaux —
## ici, on ne fait que le désigner.
## ⚠️ C'est un statut SANS EFFET : une RÈGLE, comme la Dissimulation est un modificateur. Le moteur le
## connaît donc partout, `a_le_statut` et la sauvegarde comprises.
const STATUT: String = "hidden"


## ==============================================================================
## SE CACHER (la règle)
## ==============================================================================

## Le SCORE PASSIF d'une compétence : « 10 + sa valeur » en d20, le seuil de pourcentage en d100.
## C'est le système qui calcule (voir ReglesCombat.resoudre_competence, `passif = true`), et la
## difficulté passée ici n'a aucune importance : on ne lit que le TOTAL, qui sert de DD au fuyard.
static func get_score_passif(perso: FicheEntite, regles: ReglesCombat, competence: String = COMPETENCE_ADVERSE) -> int:
	if perso == null or regles == null:
		return 0
	var resultat := regles.resoudre_competence(perso, competence, 0, true)
	if resultat == null or not resultat.valide:
		return 0
	return resultat.total


## LE MEILLEUR GUETTEUR du camp adverse : celui dont le score passif de perception est le plus haut.
## Rend `{"entite": … , "score": …}` — le score vaut 0 quand personne ne guette, et il est alors la
## difficulté du jet : on se cache sans mal de qui ne regarde pas.
static func get_meilleur_guetteur(adversaires: Array, regles: ReglesCombat) -> Dictionary:
	var meilleur: FicheEntite = null
	var meilleur_score := -1
	for adversaire in adversaires:
		if adversaire == null or not adversaire.est_vivant():
			continue
		var score := get_score_passif(adversaire, regles)
		if score > meilleur_score:
			meilleur = adversaire
			meilleur_score = score
	return {"entite": meilleur, "score": maxi(meilleur_score, 0)}


## LE GESTE : le fuyard retient son souffle et cherche l'ombre. Un seul jet, contre le meilleur
## guetteur, et la cachette ne se pose QUE si le jet passe — un échec laisse le personnage en pleine
## vue, et il peut réessayer (chaque tentative coûte un tour, c'est au combat de le dire).
##
## Rend un dictionnaire pour le journal : « reussi », « resultat » (le jet du système, à montrer tel
## quel), « guetteur » (le FicheEntite qui l'a repéré, ou null), « difficulte » et « texte ».
static func se_cacher(fuyard: FicheEntite, adversaires: Array, regles: ReglesCombat) -> Dictionary:
	var vide := {"reussi": false, "resultat": null, "guetteur": null, "difficulte": 0, "texte": ""}
	if fuyard == null or not fuyard.est_vivant():
		return vide

	var guetteur := get_meilleur_guetteur(adversaires, regles)
	var difficulte := int(guetteur["score"])
	var resultat := regles.resoudre_competence(fuyard, COMPETENCE, difficulte, false) if regles != null else null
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
			return "%s se fond dans l'ombre — personne ne le regardait." % qui
		return "%s se fond dans l'ombre : %s ne le voit pas.\n%s" % [qui, guetteur.nom, jet]
	if guetteur == null:
		return "%s cherche l'ombre, mais rien ne s'y prête." % qui
	return "%s est repéré : %s le garde à l'œil (perception %d).\n%s" % [qui, guetteur.nom, difficulte, jet]


## ==============================================================================
## POSER ET LEVER LA CACHETTE
## ==============================================================================

## Pose la cachette sur un personnage : UNE entrée d'état, celle du statut du catalogue, sans effet —
## c'est la cachette, la règle entière, et rien d'autre (elle ne change aucun nombre : voir
## `filtrer_les_ciblables`). Idempotent — poser deux fois ne fait qu'une cachette.
## Rend ce que le catalogue a à dire (une phrase, ou rien : un état sans effet ne produit pas de
## message), pour que l'appelant puisse le journaliser.
static func poser_la_cachette(perso: FicheEntite) -> String:
	if perso == null:
		return ""
	reveler(perso)
	var phrases: Array[String] = perso.appliquer_statut(STATUT)
	return "\n".join(phrases)


## Le personnage est-il caché ? On interroge le STATUT, comme le moteur le fait pour la paralysie ou la
## défense : c'est la famille qui répond, pas un nom recopié — une variante du catalogue (« hidden »,
## demain « hidden_magique ») reste donc reconnue.
static func est_cache(perso: FicheEntite) -> bool:
	if perso == null:
		return false
	return perso.a_le_statut(STATUT)


## LE PERSONNAGE EST DÉCOUVERT : une action offensive le met en pleine vue, et une seule suffit. Rend
## true s'il était caché (l'appelant peut alors l'annoncer). ⚠️ À n'appeler QUE pour ce qui frappe :
## soigner un allié ne trahit pas une cachette, et c'est l'appelant qui sait ce qu'il joue.
static func reveler(perso: FicheEntite) -> bool:
	if perso == null:
		return false
	var etait := est_cache(perso)
	perso.retirer_statut(STATUT)
	return etait


## ⭐⭐⭐ L'AVANTAGE DU COUP (demande de l'auteur : « une action offensive depuis la cachette donne
## AVANTAGE + DÉGÂTS DOUBLÉS ») : la réponse que le jet de touche doit lire — 1 quand l'attaquant sort
## de l'ombre, 0 sinon. ⚠️ C'est le SYSTÈME qui décide ce qu'il en fait (le d20 lance deux dés et garde
## le meilleur, voir ReglesD20.resoudre_attaque_contre) : cette règle se contente de répondre.
##
## ⚠️ À lire AVANT `reveler` : c'est le coup qui part de l'ombre, et il n'y a plus d'avantage une fois
## le personnage découvert — l'écran de combat joue donc la salve PUIS lève la cachette.
static func avantage_de_l_attaquant(perso: FicheEntite) -> int:
	return 1 if est_cache(perso) else 0


## ⭐⭐⭐ L'AVANTAGE DANS LE d100 (décision de l'auteur, 8 déc. 2026 : « ce serait plutôt −X au seuil car
## plus le seuil est bas plus c'est facile en d100 (si c'est le cas fait −10) »). C'est le cas : le d100
## touche quand `val >= seuil`, donc on ABaisse le seuil du coup. Même rôle que l'avantage du d20, dont
## la mécanique (relancer un dé) n'a pas de sens ici — il n'y a pas de dé de touche à relancer.
##
## ⚠️ LE SIGNE EST CELUI DE LA MAISON, ET IL PORTE À CONFUSION : la valeur rendue est de combien le seuil est
## ABaissé (le d100 fait `seuil = seuil_touche - malus_seuil`). Un AVANTAGE rend donc un nombre POSITIF, un
## DÉSAVANTAGE un nombre NÉGATIF — mesuré après l'avoir écrit à l'envers une première fois, ce que le test
## historique de la cachette a attrapé (Tests/test_discretion.gd).
##
## ⚠️ IL PART DU MÊME TOTAL QUE LE d20 (voir `avantage_total`) : la cachette, ce que l'attaquant porte et ce
## que sa cible offre.
static func malus_de_seuil_d100(perso: FicheEntite, defenseur: FicheEntite = null) -> int:
	return avantage_total(perso, defenseur) * GameConstants.DISCRETION_MALUS_SEUIL_D100


## ⭐⭐⭐ L'AVANTAGE TOTAL D'UN COUP, EN UN SEUL ENDROIT (17 déc. 2026 — les deux variables de l'auteur portées
## par les états : `Statut.avantage_attaque` et `Statut.avantage_adversaire`) : la CACHETTE (voir
## `avantage_de_l_attaquant`), ce que L'ATTAQUANT porte, et ce que la CIBLE offre à qui la vise.
##
## ⚠️ UN POINT UNIQUE, PARCE QUE LES DEUX SYSTÈMES DOIVENT DIRE LA MÊME CHOSE : le d20 s'en sert comme nombre
## de dés à garder (`DiceUtils.random_roll`), le d100 comme un décalage de seuil (`malus_de_seuil_d100`). Une
## règle ajoutée d'un seul côté serait oubliée de l'autre — c'est exactement ainsi que « la paralysie offre
## l'avantage à ses attaquants » et « l'aveuglement désavantage son jet » sont restés sans effet pendant que
## leurs états se rabattaient sur des pénalités chiffrées.
##
## ⚠️ RAMENÉ À ±1, ET C'EST LA RÈGLE DU d20 : deux avantages ne font pas deux dés de plus, et un désavantage
## ANNULE un avantage au lieu de composer avec lui. Un total de 0 (« on ne dit rien ») laisse le jet simple —
## c'est le cas de tout ce qui existe, tant qu'aucune donnée ne remplit ces deux champs.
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

## Les dégâts d'une attaque, doublés quand elle part de la cachette, augmentés de l'attaque sournoise
## de la classe. ⚠️ À lire AVANT de révéler le personnage : une fois `reveler` appelé, il n'est plus
## caché et le coup n'est qu'un coup.
##
## Rend les dégâts INCHANGÉS quand il n'est pas caché — c'est le même appel dans les deux cas, il n'y
## a donc rien à vérifier avant d'appeler.
static func multiplier_les_degats(perso: FicheEntite, degats: int) -> int:
	if perso == null or degats <= 0 or not est_cache(perso):
		return degats
	return degats * GameConstants.DISCRETION_MULTIPLICATEUR + get_attaque_sournoise(perso)


## ⭐⭐⭐ L'ATTAQUE SOURNOISE D'UN PERSONNAGE (décision de l'auteur, 8 déc. 2026 : « les deux, la classe
## en base, et la classe doit pouvoir la faire progresser »). Deux parts, additionnées — et toutes deux
## sont des FORMULES (« utiliser une String pour Get_value et non un int ») :
##   • celle de sa CLASSE, dans son `.tres` (voir `DefinitionClasse.attaque_sournoise`) ;
##   • celle de SA fiche (`FicheEntite.attaque_sournoise`), pour ce qui n'est pas la classe — un don, un
##     objet, un réglage d'atelier.
## ⚠️ Une formule EST la table de progression : le mot `niveau` y est remplacé par son niveau avant
## l'évaluation (« 1d6 », « 2+niveau », « niveau/2 »), et un dé se RELANCE à chaque coup.
static func get_attaque_sournoise(perso: FicheEntite) -> int:
	if perso == null:
		return 0
	var base := 0
	var definition: DefinitionClasse = DefinitionsPersonnage.get_classe(perso.classe)
	if definition != null:
		base = _valeur_de_formule(definition.attaque_sournoise, perso.level)
	return base + _valeur_de_formule(perso.attaque_sournoise, perso.level)


## Une formule de niveau : ce qu'elle vaut POUR CE LEVEL. Vide, elle ne vaut rien — c'est le cas de
## toutes les fiches qui n'en déclarent pas.
## ⭐⭐⭐ C'EST `Formules` QUI LIT, PAS MOI (8 déc. 2026) : le mot `niveau`, l'arithmétique (parenthèses,
## ×, ÷) et les dés sont l'affaire d'un utilitaire partagé — n'importe quelle autre progression peut
## donc s'en servir, au lieu de recopier ce helper privé comme je l'avais fait.
static func _valeur_de_formule(formule: String, niveau: int) -> int:
	return Formules.valeur(formule, niveau)


## ⭐⭐⭐ LES DÉGÂTS D'UN EFFET LANCÉ DEPUIS L'OMBRE (décision de l'auteur : « seulement un sort à jet
## d'attaque ») : doublés quand la capacité frappe d'un JET DE TOUCHE de sort — une boule de feu, qui
## n'en fait pas, garde ses dégâts.
## ⚠️ Un effet de dégâts d'ARME n'est pas concerné : son chemin passe par `attaquer_avec_arme`, qui a
## déjà doublé — le faire ici le quadruplerait. C'est pourquoi ce nom parle de SORT.
static func degats_d_un_effet(lanceur: FicheEntite, cap: FicheCapacite, degats: int) -> int:
	if cap == null or not cap.is_spell_attack:
		return degats
	return multiplier_les_degats(lanceur, degats)


## ⭐⭐⭐ QUI PEUT ÊTRE CHOISI (règle de l'auteur, 8 déc. 2026, qui corrige la première version) : « Se
## cacher ne donne PAS 100 % de dissimulation, mais empêche simplement d'être pris pour cible par une
## attaque ou une capacité qui n'a qu'UNE SEULE cible (target = ENEMY) — en gros il est IGNORÉ dans le
## choix des cibles de l'IA tant qu'il n'est pas sorti de sa cachette ».
##
## C'est donc le CHOIX qui l'oublie, et non le jet qui le rate : on filtre la liste des candidats
## AVANT de tirer au sort dedans (voir ApplicationEffets.get_cibles et Combat.choisir_cible_equipe_ponderee).
##
## ⚠️ UNE CAPACITÉ DE MASSE NE PASSE PAS PAR ICI : elle ne choisit personne (elle prend tout le camp),
## donc un caché la subit — c'est exactement ce que l'auteur veut dire par « qui n'a qu'une seule cible ».
## ⚠️ Si PERSONNE n'est ciblable (toute l'équipe dans l'ombre), la liste rendue est VIDE : c'est à
## l'appelant de décider ce qu'il fait d'un monstre sans cible visible (voir combat.gd, qui le fait
## attendre).
static func filtrer_les_ciblables(membres: Array) -> Array:
	var gardes: Array[FicheEntite] = []
	for membre in membres:
		var perso: FicheEntite = membre
		if perso == null or not perso.est_vivant() or est_cache(perso):
			continue
		gardes.append(perso)
	return gardes
