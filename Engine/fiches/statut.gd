@tool
class_name Statut
extends Resource


## Menus calculés depuis le catalogue : la fiche est `@tool` pour que l'inspecteur construise son instance et
## appelle cette fonction.
##
## `categorie` : les catégories de levée (`Statuts.get_categories_de_levee`), mot que les levées COMPARENT
## (`EffetCapacite.categories_dispel`). `jet_stat` : une CARACTÉRISTIQUE
## (`GameConstants.CARACTERISTIQUES_DE_JET`). Les deux menus sont OUVERTS
## (`PROPERTY_HINT_ENUM_SUGGESTION`) : le catalogue propose, et un mot hors liste s'écrit quand même.
## Voir `MenusDeLInspecteur`.
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"categorie":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_categories_de_levee())
		"jet_stat":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CARACTERISTIQUES_DE_JET)

## Un ÉTAT nommé : Poison, Paralysie, Bénédiction, Rage... C'est une DÉFINITION, pas une instance — ce
## qu'un personnage a en ce moment vit dans `FicheEntite.etats_actifs`.
##
## Les effets d'un état sont des `EffetCapacite`, comme partout dans le moteur : tout ce que sait faire
## une capacité (malus de caractéristique, dégâts ou soins par tour, résistance, absorption) marche
## sans une ligne de code de plus. Un état est donc purement déclaratif.

## L'identifiant de l'état (le slug) : celui que les données écrivent (« poison », « sleep »…).
@export var id: String = ""
## Le nom que le joueur lit.
@export var nom: String = Traduction.texte("STATUT_VALIDATE_PROPERTY_TEXT")
## Sigle de 2 à 3 lettres pour les pastilles des cartes de héros (« POI », « BEN ») :
## c'est tout ce qui tient sur une vignette de 200 px.
@export var sigle: String = "???"
## Une phrase pour l'auteur et pour la fiche du personnage : ce que l'état fait. Aucune règle ne la lit.
@export_multiline var description: String = ""
## Vrai pour un état favorable (pastille verte), faux pour un état subi (rouge).
@export var positif: bool = false
## Durée par défaut, en tours de combat (prolongée tant qu'il reste des tours).
## Ne compte que si `duree_heures` est à 0 : un état posé sur l'horloge de ville (une maladie de trois
## jours, une bénédiction de 24 h) vit en heures, et un combat n'en consomme alors aucune.
@export var duree_tours: int = 5
## La durée en heures de jeu (0 = la durée se lit en tours, `duree_tours`) : un état qui vit sur
## l'horloge de ville, comme les sacrements du temple (voir FicheEntite.appliquer_statut_pour_heures) ou
## une MALADIE, qui ne se soigne pas en quelques minutes. Pendant ces heures, un combat n'use PAS
## l'état : c'est l'échéance horaire qui décide.
@export var duree_heures: float = 0.0
## La période, en heures de jeu (0 = « à chaque tour de combat ») : c'est ce qui sépare une MALADIE
## d'un POISON — un poison mord à chaque round, une maladie ronge toutes les 6 heures.
##
## Le tic est joué par `FicheEntite.avancer_le_temps` (une route, une nuit, un pas de donjon), et son
## accumulateur vit sur l'ENTRÉE de l'état : un état reposé par un rechargement attend une période pleine.
@export var periode_heures: float = 0.0
## L'ÉTAT correspondant dans `GameConstants.States` — LA liste du jeu, la même pour les deux systèmes.
## Les identifiants du catalogue sont ces noms-là, en minuscules (« sleep », « sealed »,
## « ongoing »…) : une entrée ne peut exister sans son état, ni l'état sans son entrée.
@export var etat: GameConstants.States = GameConstants.States.NONE
## Vrai si l'état se dissipe à la FIN DU COMBAT (le RemoveTemporaryStatus du classeur) : Défense,
## Sommeil, Sceau et ses deux états de script. Un poison, une paralysie ou une maladie, eux, RESTENT
## après la bataille et demandent un soin.
@export var temporaire: bool = false
## Comment la durée se lit : ROUNDS s'accompagne de `duree_tours`, PERMANENT veut dire que rien ne le
## dissipe tout seul — seule une capacité le lève. `EffectDuration` est la même énumération que celle
## des effets : un seul vocabulaire de durée dans le moteur.
@export var duree: GameConstants.EffectDuration = GameConstants.EffectDuration.ROUNDS
## Le JET QUI LIBÈRE, pour le d100 : la statistique que la victime oppose et le seuil à atteindre
## (le classeur l'écrit en dur sur l'ÉTAT — « DoSavingThrow(Con, 80) » pour la paralysie,
## « DoSavingThrow(Men, 70) » pour le sommeil). Le jet a lieu au début de chaque tour du personnage et,
## s'il réussit, l'état se dissipe.
##
## Un seuil de 0 veut dire « pas de jet » : l'état ne se libère pas tout seul (la mort, les cendres,
## une pétrification). En d20, c'est la difficulté de l'effet qui sert, et seule la 5e édition honore
## ce jet — la 3e et la 4e ne connaissent que la durée.
@export var jet_stat: String = ""
## Le seuil à atteindre : un DEGRÉ DE DIFFICULTÉ en d20, un POURCENTAGE en d100 (voir le couple ci-dessus).
@export var jet_seuil: int = 0
## Le pendant du couple ci-dessus pour le d20 : le TYPE de sauvegarde que la victime rejoue (Vigueur,
## Réflexe, Volonté). Le moteur garde un vocabulaire par système — « Constitution » pour le d100,
## « Vigueur » pour le d20.
@export var jet_sauvegarde: GameConstants.TypeSauvegarde = GameConstants.TypeSauvegarde.AUCUNE
## Le jet qui résiste aux tics (une maladie qui ronge, une fièvre, un poison d'esprit) : à chaque fois
## que l'état SE JOUE, la victime tente d'y échapper, et une réussite ANNULE CE TIC-LÀ sans lever
## l'état — un jet réussi ne soigne pas la maladie, il laisse respirer cette période.
##
## Comment y résister, dans les deux systèmes — les MÊMES champs que la libération :
##   • d20 : `jet_sauvegarde` contre `jet_seuil`, un DEGRÉ DE DIFFICULTÉ (14, 18…) ;
##   • d100 : la caractéristique de `jet_stat` (« constitution ») contre `jet_seuil`, un POURCENTAGE
##     (60, 80…) — le jet du classeur, `1d100 + Fix(caractéristique / 4)`.
## Comme `bonus_classe_armure`, UN champ a deux échelles, chacune son système. Un `jet_seuil` à 0 veut
## dire « rien à jouer » : l'état se joue, un point c'est tout.
@export var resiste_au_tic: bool = false
## Vrai si l'état empêche d'agir (Paralysie, Sommeil, Étourdissement). Voir
## FicheEntite.est_incapable_d_agir(), le point d'accroche.
@export var bloque_action: bool = false
## Vrai si l'état FERME LA MAGIE (le « Sceau » du classeur) : les capacités qui coûtent du mana
## refusent de partir, les autres non. Un drapeau, pas un effet : voir FicheEntite.peut_lancer().
@export var bloque_magie: bool = false
## Un état réservé aux morts : il ne se déclare que sur un corps ou au-delà de la tombe — la Mort et
## les Cendres. Ce drapeau permet à une capacité de dire « tout SAUF ce qui appartient aux morts »
## (`FicheCapacite.TOUS_LES_STATUTS_DES_VIVANTS`) sans nommer ces états en dur : en ajouter un se ferait
## donc ici, dans le catalogue, et nulle part ailleurs.
@export var reserve_aux_morts: bool = false
## Un pouvoir peut-il encore atteindre qui porte cet état ?
##
## VRAI par défaut : « Mort » et « Détruit » se relèvent (un soin, un réveil, le « Regen » du classeur).
## FAUX pour « CENDRES » seul : au-delà de la tombe, un corps incinéré ou désintégré n'est plus une
## CIBLE. Un pouvoir qui DÉCLARE viser les morts (`FicheCapacite.cible_les_morts`, le P_DEAD du
## classeur) s'arrête donc devant lui — seul le MIRACLE du temple le ramène (voir ServicesDuTemple :
## la RÉSURRECTION rend un quart des PV, le miracle les rend tous).
##
## Elle se lit au CIBLAGE, pas à l'application : `LancementsDeCamp.peut_viser_un_mort` la porte, et tous
## les chemins de visée passent par lui (camp, plateau tactique, écrans, couche des règles) : ni le clic,
## ni la surbrillance, ni l'IA n'essaient.
@export var relevable_par_un_pouvoir: bool = true
## L'avantage et le désavantage des jets de touche : POSITIF = avantage, NÉGATIF = désavantage,
## 0 — le défaut — ne dit rien du tout.
##   • `avantage_attaque` suit le PERSONNAGE QUI FRAPPE (l'aveuglement : −1) ;
##   • `avantage_adversaire` suit la CIBLE : ce qu'elle offre à qui la vise (paralysie, étourdissement : 1).
##
## Les deux s'ADDITIONNENT sur les instances portées, et le total est RAMENÉ À ±1 au moment du jet
## (deux avantages ne font pas deux dés, un désavantage annule un avantage). Voir
## FicheEntite.get_avantage_attaque et Discretion.avantage_total, le point unique lu par les deux systèmes.
@export var avantage_attaque: int = 0
## Le même chiffre, mais du point de vue de LA CIBLE : c'est ce qu'elle OFFRE à qui la vise (la paralysie
## offre l'avantage, donc `1`). Positif = avantage aux attaquants, négatif = désavantage, 0 = muet.
@export var avantage_adversaire: int = 0
## Plusieurs exemplaires de cet état peuvent coexister.
##
## Faux — le défaut : un état déjà posé est REMPLACÉ, la dernière application relance la durée. Vrai :
## chacune des applications vit à côté des autres, avec SA force et SON propre compteur de tic.
##
## À ne pas confondre avec un SECOND ÉTAT du catalogue (deux `.tres`, donc deux identifiants, qui se
## cumulent déjà) ni avec `EffetCapacite.cumul`, qui dit si les EFFETS s'additionnent dans un total.
@export var cumulable: bool = false
## La catégorie de cet état, pour les LEVÉES : un mot libre — « maladie », « type_a »… — qu'une levée
## d'états sait viser (`EffetCapacite.categories_dispel`, vide = universelle). Certains états ne peuvent
## ainsi partir que par un moyen qui les nomme.
##
## VIDE (le défaut) = l'état n'appartient à aucune catégorie : une levée SCOPÉE ne le prendra jamais, une
## levée UNIVERSELLE le prendra — sauf s'il est réservé (voir `reserve_aux_morts`), car alors il échappe
## même à l'universelle. À ne pas confondre avec le GENRE de l'effet qui le pose : un état posé par un
## effet CURSE est déjà lisible comme `GameConstants.CATEGORIE_CURSE`.
##
## Le menu vient de `Statuts.get_categories_de_levee()`, le même que celui des levées : les mots que le
## code connaît (« boost », « curse »…) puis ceux que les autres états portent, donc un mot neuf posé
## ici apparaît tout seul dans le menu d'une levée.
@export var categorie: String = ""
## Cet état se lève-t-il ? Faux = il échappe à TOUTE levée, même une levée universelle : la marque des
## contraintes qui ne se soignent pas à la magie (le repos, un palier).
##
## La règle regarde AUSSI l'effet posé (`EffetCapacite.dispellable`) : si l'un des deux dit non, l'état
## reste. Un état du catalogue se marque donc ici ; un état fabriqué en code se marque sur son effet
## (voir `Fatigue`, dont les paliers ne se dissipent pas). `reserve_aux_morts` dit la même chose pour un
## cas particulier (« Mort », « Cendres ») et garde son sens propre pour la sentinelle `all-status_alive`.
@export var dispellable: bool = true
## Le cran du milieu : `dispellable` répond à « accepte-t-il d'être levé ? », celui-ci à « à quelle
## condition ? » :
##   • les deux à false ⇒ personne ne le lève (les paliers de fatigue, les STATE_SCRIPT) ;
##   • celui-ci à true  ⇒ SEULE une levée qui NOMME une de ses catégories (sa `categorie`, ou celle du
##                        genre de ses effets) l'emporte : un Dispel universel, une sentinelle « tout »
##                        ou un remède qui guérit l'ensemble passent leur chemin — il faut viser.
##
## SANS CATÉGORIE, CE CHAMP REND L'ÉTAT INLEVABLE POUR TOUJOURS : il demande qu'on le nomme et ne porte
## aucun nom.
@export var dispellable_seulement_si_nomme: bool = false
## Ce que l'état fait subir ou apporte. Au moins un effet : un état sans effet ne laisserait
## aucune trace dans les statistiques et ne pourrait pas être affiché.
@export var effets: Array[EffetCapacite] = []
## Ce que l'état rend à qui le frappe — sa RIPOSTE, jouée quand son porteur est TOUCHÉ, une seule fois,
## là où tombent les effets d'une attaque (voir ApplicationEffets.appliquer_et_rendre) : une riposte ne
## part donc que si quelqu'un a frappé.
##
## Un état est porté par la fiche, donc il peut porter la riposte ; une capacité ACTIVE ne le peut pas,
## ses `effets_hit` tombant sur SA CIBLE. Pour qu'un SORT de protection (« bouclier de feu ») riposte, il
## pose donc un ÉTAT, et c'est cet état qui rend les coups.
##
## Différences avec une passive : la passive écrit sa riposte dans les `effets_hit` de sa capacité, un état
## a sa propre liste ; les effets qui POSENT UN ÉTAT sont ignorés dans les `effets_hit` d'une passive mais
## ACCEPTÉS ICI (embraser qui frappe un porteur de « Peau de flammes ») ; la riposte d'un état se joue UNE
## FOIS PAR POSE (un état cumulable posé trois fois rend trois fois).
@export var effets_riposte: Array[EffetCapacite] = []


## Polarité, telle qu'elle s'écrit dans un journal ou une infobulle.
func get_polarite_texte() -> String:
	return Traduction.texte("COMMON_FAVORABLE_TEXT") if positif else Traduction.texte("COMMON_SUBI_TEXT")


## Résumé lisible des effets (« défense +1, toutes les caractéristiques +1 »), pour
## l'infobulle d'une pastille ou le codex de la fiche.
func get_resume() -> String:
	var morceaux := PackedStringArray()
	for effet in effets:
		if effet == null:
			continue
		if effet.declencher_chaque_tour:
			# Un effet qui dure : la formule est montrée telle quelle (les dés sont tirés à chaque tic).
			# Le RYTHME vient de l'état : « par tour » pour un poison, « toutes les 6 h » pour une
			# maladie — et la cible est nommée, sans quoi une maladie rongeant la Force s'annoncerait « PV ».
			var rythme := (
				Traduction.texte("STATUT_RESUME_TEXT_2") % FicheEntite.get_texte_heures(periode_heures)
				if periode_heures > 0.0 else Traduction.texte("STATUT_RESUME_TEXT_TOUR")
			)
			var cible := (
				Traduction.texte("COMMON_DEGATS_TEXT_2") if effet.type == GameConstants.Effect.DAMAGE
				else GameConstants.get_nom_cible_effet(effet.cible_stat)
			)
			morceaux.append("%s %s %s" % [
				effet.formule if not effet.formule.is_empty() else "0", cible, rythme
			])
			continue
		morceaux.append("%s %s" % [
			GameConstants.get_nom_cible_effet(effet.cible_stat), _valeur_texte(effet)
		])
	if morceaux.is_empty():
		return Traduction.texte("STATUT_RESUME_TEXT_EMPTY")
	# Le jet qui résiste au tic s'annonce ici : le type est celui du d20, la caractéristique celui du
	# d100 — deux écritures du même réglage.
	if resiste_au_tic and jet_seuil > 0:
		if jet_sauvegarde != GameConstants.TypeSauvegarde.AUCUNE:
			morceaux.append(Traduction.texte("STATUT_RESUME_TEXT_AUCUNE") % [
				str(ReglesD20.NOMS_DE_SAUVEGARDE.get(jet_sauvegarde, "vigueur")).capitalize(), jet_seuil,
			])
		else:
			var cle := jet_stat if not jet_stat.is_empty() else "constitution"
			morceaux.append(Traduction.texte("STATUT_RESUME_TEXT_SINON") % [cle.capitalize(), jet_seuil])
	return ", ".join(morceaux)


## « +2 » pour une formule fixe, « 1d6 » pour une formule variable : les dés ne sont tirés
## qu'à l'application, donc afficher la formule évite d'annoncer un chiffre qui ne sera pas
## celui du personnage.
func _valeur_texte(effet: EffetCapacite) -> String:
	if effet.formule.is_valid_int():
		var valeur := int(effet.formule)
		# Un effet qui n'est ni une bénédiction ni un boost se lit comme un malus
		var signe := valeur if effet.type == GameConstants.Effect.BOOST else -valeur
		return GameConstants.formater_modificateur(signe)
	return effet.formule


## Ligne complète pour un codex : « POI  Poison — subi — 3 dégâts par tour ».
func get_ligne_codex() -> String:
	return "%s  %s — %s — %s" % [sigle, nom, get_polarite_texte(), get_resume()]
