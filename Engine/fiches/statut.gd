@tool
class_name Statut
extends Resource


## ⭐⭐⭐⭐⭐ LE MENU DE SA CATÉGORIE DE LEVÉE, CALCULÉ DEPUIS LE CATALOGUE (25 déc. 2026) : cette fiche est `@tool` pour
## que l'inspecteur construise son instance et appelle cette fonction — sans quoi `categorie` resterait une case de texte,
## alors que c'est un mot que les levées COMPARENT (`EffetCapacite.categories_dispel`). ⚠️ Le vocabulaire proposé est
## celui des catégories de levée (`Statuts.get_categories_de_levee`), et il contient donc déjà ce que les autres états
## portent : c'est ainsi qu'un mot neuf se choisit au lieu de se retaper (voir `MenusDeLInspecteur`).
##
## ⭐⭐⭐⭐⭐ ET LE MENU DU JET QUI LIBÈRE, POUR LA MÊME RAISON (26 déc. 2026 — question de l'auteur : « le "jet stat" d'un
## statut est une string, y a-t-il une raison pour que ce ne soit pas une liste ? »). Il n'y en avait aucune : ce champ
## demande une CARACTÉRISTIQUE, et le catalogue sait lesquelles (`GameConstants.CARACTERISTIQUES_DE_JET`, les huit
## nommées des deux systèmes). ⚠️ Les deux menus sont OUVERTS (`PROPERTY_HINT_ENUM_SUGGESTION`) : le catalogue propose,
## et un mot hors liste s'écrit quand même — c'est la réponse à « comment je rajoute des éléments ? ».
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"categorie":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_categories_de_levee())
		"jet_stat":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.CARACTERISTIQUES_DE_JET)

## Un ÉTAT nommé : Poison, Paralysie, Bénédiction, Rage... C'est une DÉFINITION, pas une
## instance — ce qu'un personnage a *en ce moment* vit dans `FicheEntite.etats_actifs`.
##
## Les effets d'un état sont des `EffetCapacite`, comme partout ailleurs dans le moteur :
## tout ce que sait faire une capacité (malus de caractéristique, dégâts ou soins par tour,
## résistance, absorption) marche sans une ligne de code de plus. C'est ce qui rend un état
## purement déclaratif, exactement comme un palier de fatigue.

## L'identifiant de l'état (le slug) : celui que les données écrivent (« poison », « sleep »…).
@export var id: String = ""
## Le nom que le joueur lit.
@export var nom: String = "État"
## Sigle de 2 à 3 lettres pour les pastilles des cartes de héros (« POI », « BEN ») :
## c'est tout ce qui tient sur une vignette de 200 px.
@export var sigle: String = "???"
## Une phrase pour l'auteur et pour la fiche du personnage : ce que l'état fait. Aucune règle ne la lit.
@export_multiline var description: String = ""
## Vrai pour un état favorable (pastille verte), faux pour un état subi (rouge).
@export var positif: bool = false
## Durée par défaut, en tours de combat (elle est prolongée tant qu'il reste des tours).
## ⚠️ Ne compte que si `duree_heures` est à 0 : un état posé sur l'horloge de ville (une maladie de
## trois jours, une bénédiction de 24 h) vit en heures, et un combat n'en consomme alors aucune.
@export var duree_tours: int = 5
## ⭐ LA DURÉE EN HEURES DE JEU (0 = la durée se lit en tours, `duree_tours`) : un état qui vit sur
## l'horloge de ville. C'est la mécanique des sacrements du temple (« une bénédiction tient 24 h »,
## voir FicheEntite.appliquer_statut_pour_heures), et c'est celle d'une MALADIE — elle ne se soigne
## pas en quelques minutes. Pendant ces heures, un combat n'use PAS l'état : c'est l'échéance horaire
## qui décide, et rien d'autre.
@export var duree_heures: float = 0.0
## ⭐ LA PÉRIODE, en heures de jeu (0 = « à chaque tour de combat ») : c'est ce qui sépare une MALADIE
## d'un POISON. Un poison mord à chaque round ; une maladie ronge toutes les 6 heures.
##
## Le tic est joué par `FicheEntite.avancer_le_temps` (une route, une nuit, un pas de donjon), et son
## accumulateur vit sur l'ENTRÉE de l'état — un état qui vient d'être reposé par un rechargement
## attend donc une période pleine avant de ronger de nouveau.
@export var periode_heures: float = 0.0
## L'ÉTAT correspondant dans `GameConstants.States` — LA liste du jeu, la même pour les deux
## systèmes. Les identifiants du catalogue sont ces noms-là, en minuscules (« sleep », « sealed »,
## « ongoing »…) : un test le vérifie, donc une entrée ne peut exister sans son état, et l'état
## ne peut pas exister sans son entrée.
@export var etat: GameConstants.States = GameConstants.States.NONE
## Vrai si l'état se dissipe à la FIN DU COMBAT (le VBA : RemoveTemporaryStatus). Le classeur retire
## ainsi Défense, Sommeil, Sceau et ses deux états de script ; un poison, une paralysie ou une
## maladie, eux, RESTENT après la bataille et demandent un soin.
@export var temporaire: bool = false
## Comment la durée se lit : ROUNDS s'accompagne de `duree_tours`, PERMANENT veut dire que rien ne
## le dissipe tout seul — une paralysie ne s'arrête pas, seule une capacité la lève (le classeur :
## un « Curepara »). `EffectDuration` est la même énumération que celle des effets, pour qu'il n'y
## ait qu'un seul vocabulaire de durée dans le moteur.
@export var duree: GameConstants.EffectDuration = GameConstants.EffectDuration.ROUNDS
## LE JET QUI LIBÈRE, pour le d100 : la statistique que la victime oppose et le seuil à atteindre.
## Ce couple est MESURÉ dans le classeur (`ArenaCombat.frm:467-483`) : il l'écrit en dur sur l'ÉTAT
## — « DoSavingThrow(Con, 80) » pour la paralysie, « DoSavingThrow(Men, 70) » pour le sommeil — et
## c'est aussi ce que dit la liste des états. Le jet a lieu au début de chaque tour du personnage et,
## s'il réussit, l'état se dissipe.
##
## Un seuil de 0 veut dire « pas de jet » : l'état ne se libère pas tout seul (la mort, les cendres,
## une pétrification). En d20, c'est la difficulté de l'effet qui sert, et seule la 5e édition
## honore ce jet — la 3e et la 4e ne connaissent que la durée.
@export var jet_stat: String = ""
## Le seuil à atteindre : un DEGRÉ DE DIFFICULTÉ en d20, un POURCENTAGE en d100 (voir le couple ci-dessus).
@export var jet_seuil: int = 0
## Le pendant du couple ci-dessus pour le d20 : le TYPE de sauvegarde que la victime rejoue
## (Vigueur, Réflexe, Volonté). Le moteur garde un vocabulaire par système — « Constitution » pour
## le d100, « Vigueur » pour le d20 — exactement comme ailleurs sur une fiche.
@export var jet_sauvegarde: GameConstants.TypeSauvegarde = GameConstants.TypeSauvegarde.AUCUNE
## ⭐ LE JET QUI RÉSISTE AUX TICS (une maladie qui ronge, une fièvre, un poison d'esprit) : à chaque
## fois que l'état SE JOUE, la victime tente d'y échapper — et une réussite ANNULE CE TIC-LÀ, sans
## lever l'état. « Un jet réussi ne soigne pas la maladie : il laisse seulement respirer cette
## période. » Une maladie ne s'arrête donc pas parce qu'on a bien dormi une nuit, il faut la soigner.
##
## Comment on y résiste, dans les deux systèmes — les MÊMES champs que la libération, et c'est
## `regles_d100`/`regles_d20` qui tranche :
##   • d20 : le TYPE de sauvegarde ci-dessus (`jet_sauvegarde`) contre `jet_seuil`, qui est alors un
##     DEGRÉ DE DIFFICULTÉ (14, 18…) ;
##   • d100 : la caractéristique de `jet_stat` (« constitution ») contre `jet_seuil`, qui est alors un
##     POURCENTAGE (60, 80…) — le jet du classeur, `1d100 + Fix(caractéristique / 4)`.
## ⚠️ C'est la convention du projet pour les grandeurs partagées : UN champ, deux échelles, chacune
## son système (comme `bonus_classe_armure`, qui est une CA en d20 et un E-Def en d100).
## ⚠️ Un `jet_seuil` à 0 veut dire « rien à jouer » : l'état se joue, un point c'est tout.
@export var resiste_au_tic: bool = false
## Vrai si l'état empêche d'agir (Paralysie, Sommeil, Étourdissement). Le tour de combat ne
## l'exploite pas encore : voir FicheEntite.est_incapable_d_agir(), le point d'accroche.
@export var bloque_action: bool = false
## Vrai si l'état FERME LA MAGIE (le « Sceau » du classeur d'origine) : les capacités qui
## coûtent du mana refusent alors de partir, les autres non. Même mécanique que bloque_action
## (un drapeau, pas un effet) : voir FicheEntite.peut_lancer().
@export var bloque_magie: bool = false
## ⭐ UN ÉTAT RÉSERVÉ AUX MORTS : il ne se déclare que sur un corps ou au-delà de la tombe — la Mort
## et les Cendres. C'est ce drapeau qui permet à une capacité de dire « tout SAUF ce qui appartient
## aux morts » (`FicheCapacite.TOUS_LES_STATUTS_DES_VIVANTS`) sans nommer ces états en dur : en
## ajouter un se ferait donc ICI, dans le catalogue, et nulle part ailleurs.
@export var reserve_aux_morts: bool = false
## ⭐⭐⭐⭐⭐ UN POUVOIR PEUT-IL ENCORE ATTEINDRE QUI PORTE CET ÉTAT ? (7 janv. 2027 — demande de l'auteur :
## « attention target dead ok pour destroyed et dead mais pas ashes »).
##
## VRAI par défaut, et c'est la règle ordinaire : « Mort » et « Détruit » se relèvent — un soin, un réveil, le
## « Regen » du classeur les ramènent.
## ⚠️⚠️ FAUX POUR « CENDRES » SEUL : au-delà de la tombe, un corps incinéré ou désintégré n'est plus une CIBLE. Un
## pouvoir qui DÉCLARE viser les morts (`FicheCapacite.cible_les_morts`, le P_DEAD du classeur) s'arrête donc devant
## lui — et seul le MIRACLE du temple le ramène (voir ServicesDuTemple, où les deux sacrements se distinguent déjà :
## la RÉSURRECTION rend un quart des PV, le miracle les rend tous, à 1 500 po par niveau).
##
## ⚠️ ELLE SE LIT AU CIBLAGE, PAS À L'APPLICATION : c'est `LancementsDeCamp.peut_viser_un_mort` qui la porte, et
## TOUS les chemins de visée passent par lui (le camp, le plateau tactique, les deux écrans, la couche des règles).
## Résultat : ni le clic, ni la surbrillance, ni l'IA n'essaient — et l'état réservé aux morts échappe de toute façon
## à une levée universelle, ce qui ferme la seconde porte.
@export var relevable_par_un_pouvoir: bool = true
## ⭐⭐⭐ L'AVANTAGE ET LE DÉSAVANTAGE DES JETS DE TOUCHE (demande de l'auteur, 17 déc. 2026, ses mots :
## « 2 variables donc int (positif: avantage, négatif: désavantage) :
##   • avantage_attaque: avantage/désavantage à l'attaque pour le personnage
##   • avantage_adversaire: avantage/désavantage pour une attaque visant le personnage »).
##
## ⚠️⚠️ C'EST LA MÉCANIQUE QUE LES COMMENTAIRES DE `GameConstants.States` DEMANDENT DEPUIS LE DÉBUT, ET QUI
## N'EXISTAIT PAS : « la paralysie offre l'avantage à ses attaquants », « l'aveuglement fait lancer le dé
## avec DÉSAVANTAGE ». Faute de pouvoir l'écrire, ces états s'étaient rabattus sur des pénalités chiffrées
## (la paralysie −3 partout, le sommeil −4 en CA, l'étourdissement −2) — que l'auteur peut donc maintenant
## retirer de sa donnée, et l'aveuglement, qui n'avait AUCUN effet, en a enfin un.
##
##   • POSITIF = avantage, NÉGATIF = désavantage. 0 — le défaut — ne dit rien du tout.
##   • `avantage_attaque` suit le PERSONNAGE QUI FRAPPE (l'aveuglement : −1).
##   • `avantage_adversaire` suit la CIBLE : c'est ce qu'elle offre à qui la vise (paralysie, étourdissement : 1).
##
## ⚠️ LES DEUX S'ADDITIONNENT sur les instances portées (un drain cumulé trois fois pèse trois fois), et le
## total est RAMENÉ À ±1 au moment du jet : c'est la règle du d20 — deux avantages ne font pas deux dés, et un
## désavantage annule un avantage au lieu de composer avec lui. Voir FicheEntite.get_avantage_attaque et
## Discretion.avantage_total, le point unique que lisent les deux systèmes.
@export var avantage_attaque: int = 0
## Le même chiffre, mais du point de vue de LA CIBLE : c'est ce qu'elle OFFRE à qui la vise (la paralysie
## offre l'avantage, donc `1`). Positif = avantage aux attaquants, négatif = désavantage, 0 = muet.
@export var avantage_adversaire: int = 0
## ⭐⭐ PLUSIEURS EXEMPLAIRES DE CET ÉTAT PEUVENT COEXISTER (demande de l'auteur, 7 déc. 2026).
##
## Faux — le défaut — un état déjà posé est REMPLACÉ : « trois morsures d'araignée ne font pas trois
## poisons, la dernière relance la durée ». Vrai, chacune des applications vit à côté des autres, avec
## SA force et SON propre compteur de tic.
##
## ⚠️ À ne pas confondre avec deux autres choses, qui disent chacune tout autre chose :
##   • un SECOND ÉTAT du catalogue n'a jamais besoin de ce drapeau : deux maladies sont deux `.tres`,
##     donc deux identifiants, et elles se cumulent déjà sans rien régler ;
##   • `EffetCapacite.cumul` dit si les EFFETS s'additionnent DANS UN TOTAL (deux bénédictions qui
##     s'ajoutent), pas si l'ÉTAT peut exister en plusieurs exemplaires.
@export var cumulable: bool = false
## ⭐⭐ LA CATÉGORIE DE CET ÉTAT, pour les LEVÉES (demande de l'auteur, 7 déc. 2026) : un mot de son
## choix — « maladie », « type_a », « malédiction_de_famille »… — qu'une levée d'états sait viser
## (`EffetCapacite.categories_dispel`, vide = universelle). Certains états ne peuvent ainsi partir que
## par un moyen qui les nomme, et c'est ce que l'auteur écrivait : « certains statuts ne peuvent être
## retirés qu'avec des moyens bien spécifiques ».
##
## ⚠️ VIDE (le défaut) = l'état n'appartient à aucune catégorie : une levée SCOPÉE ne le prendra jamais,
## et une levée UNIVERSELLE le prendra (sauf s'il est réservé — voir `reserve_aux_morts`). Un état
## réservé, lui, échappe même à l'universelle : c'est ce que veut « un mort ne se dissipe pas ».
## ⚠️ À ne pas confondre avec le GENRE de l'effet qui le pose : un état posé par un effet CURSE est
## déjà lisible comme `GameConstants.CATEGORIE_CURSE`, sans rien écrire ici.
##
## ⭐⭐⭐⭐⭐ ET LE MENU DE CETTE CATÉGORIE VIENT DU CATALOGUE (25 déc. 2026) : les mots que le code connaît déjà
## (« boost », « curse »…) PUIS ceux que les autres états portent — c'est `Statuts.get_categories_de_levee()`, celui-là
## même que proposent les levées (`EffetCapacite.categories_dispel`). ⚠️ Les DEUX champs lisent la même porte, donc un
## mot neuf posé ici apparaît tout seul dans le menu d'une levée.
@export var categorie: String = ""
## ⭐⭐ CET ÉTAT SE LÈVE-T-IL ? Faux = il échappe à TOUTE levée, même une levée universelle (demande de
## l'auteur, 8 déc. 2026). C'est la marque des contraintes qui ne se soignent pas à la magie : un sort
## peut lever une malédiction, il ne rend pas le repos, et il ne défait pas ce qui vient d'un palier.
##
## ⚠️ La règle regarde AUSSI l'effet posé (`EffetCapacite.dispellable`) : si l'un des deux dit non,
## l'état reste. Un état du catalogue se marque donc ici ; un état fabriqué en code se marque sur son
## effet (voir `Fatigue`, dont les paliers ne se dissipent pas).
## ⚠️ `reserve_aux_morts` dit la même chose pour un cas particulier (« Mort », « Cendres ») : il reste
## lu comme avant, et garde son sens propre pour la sentinelle `all-status_alive`.
@export var dispellable: bool = true
## ⭐⭐⭐ LE CRAN DU MILIEU (demande de l'auteur, 16 déc. 2026) : « si je veux créer par exemple une
## potion qui pourrait soigner le level_drain il faut que je coche la case « dispellable », mais dans
## ce cas il devient dispellable aussi par un dispel universel... Il nous faudrait presque une option
## en plus (comme il porte la catégorie « drain ») ce serait un bool « only removed on targeted
## dispel » qui obligerait le dispel à nommer la catégorie pour fonctionner ? »
##
## C'est exactement ça, et c'est ce champ. `dispellable` répond à « accepte-t-il d'être levé ? », et
## celui-ci à « à quelle condition ? » :
##   • les deux à false      ⇒ personne ne le lève (les paliers de fatigue, les STATE_SCRIPT) ;
##   • celui-ci à true       ⇒ SEULE une levée qui NOMME une de ses catégories (sa `categorie`, ou
##                              celle du genre de ses effets) l'emporte. Un Dispel universel, une
##                              sentinelle « tout » ou un remède qui guérit l'ensemble passent leur
##                              chemin — il faut viser.
##
## ⚠️ SANS CATÉGORIE, CE CHAMP REND L'ÉTAT INLEVABLE POUR TOUJOURS : il demande qu'on le nomme et ne
## porte aucun nom. C'est un piège, et il est signalé (voir Tests/test_levees_d_etats).
@export var dispellable_seulement_si_nomme: bool = false
## Ce que l'état fait subir ou apporte. Au moins un effet : un état sans effet ne laisserait
## aucune trace dans les statistiques et ne pourrait pas être affiché.
@export var effets: Array[EffetCapacite] = []
## ⭐⭐⭐ CE QUE L'ÉTAT REND À QUI LE FRAPPE — SA RIPOSTE (demande de l'auteur, 17 déc. 2026). Ses mots, dans
## l'ordre : « c'est uniquement sur une capacité passive qu'on a une riposte et sur une capacité active qu'on a
## un effet en touchant », puis « il faut faire ce que tu suggérais… sinon impossible de créer une capacité
## active qui serait un effet de protection et procurerait une riposte comme un bouclier de feu ou de froid —
## là on peut passer par un statut ».
##
## LE RAISONNEMENT, ET IL EST JUSTE : un état est porté par la fiche, donc il peut porter la riposte. Une
## capacité ACTIVE ne le peut pas — ses `effets_hit` tombent sur SA CIBLE, c'est-à-dire sur l'ennemi, jamais sur
## qui la frappe. Pour qu'un SORT de protection (« bouclier de feu », « bouclier de givre ») riposte, il pose
## donc un ÉTAT, et c'est cet état-ci qui rend les coups.
##
## ⚠️ TROIS DIFFÉRENCES AVEC UNE PASSIVE, ET ELLES SONT VOULUES :
##   • une passive écrit sa riposte dans les `effets_hit` de la CAPACITÉ — il n'y a pas d'autre endroit pour
##     elle ; un état a donc sa liste À LUI, et elle ne se confond avec rien ;
##   • ⚠️ les effets qui POSENT UN ÉTAT sont ignorés dans les `effets_hit` d'une passive (elle les applique déjà
##     en permanence sur elle-même, voir FicheEntite.traiter_debut_tour), mais ils sont ACCEPTÉS ICI : embraser
##     celui qui frappe un porteur de « Peau de flammes » est une riposte parfaitement légitime ;
##   • la riposte d'un état se joue UNE FOIS PAR POSE (un état cumulable posé trois fois rend trois fois), là où
##     une passive n'existe qu'une fois.
##
## ⚠️ Le moment est le MÊME que pour une passive : quand son porteur est TOUCHÉ, une seule fois, là où les
## effets d'une attaque tombent (voir ApplicationEffets.appliquer_et_rendre). C'est aussi ce qui fait qu'une
## riposte ne part que si quelqu'un a frappé : un piège n'a personne à qui rendre la monnaie.
@export var effets_riposte: Array[EffetCapacite] = []


## Polarité, telle qu'elle s'écrit dans un journal ou une infobulle.
func get_polarite_texte() -> String:
	return "favorable" if positif else "subi"


## Résumé lisible des effets (« défense +1, toutes les caractéristiques +1 »), pour
## l'infobulle d'une pastille ou le codex de la fiche.
func get_resume() -> String:
	var morceaux := PackedStringArray()
	for effet in effets:
		if effet == null:
			continue
		if effet.declencher_chaque_tour:
			# Un effet qui dure : la formule est montrée telle quelle (les dés sont tirés à chaque
			# tic, un chiffre annoncé ici serait faux dès le suivant). Le RYTHME, lui, vient de
			# l'état : « par tour » pour un poison, « toutes les 6 h » pour une maladie — et la
			# cible est nommée, sans quoi une maladie rongeant la Force s'annoncerait « PV ».
			var rythme := (
				"toutes les %s" % FicheEntite.get_texte_heures(periode_heures)
				if periode_heures > 0.0 else "par tour"
			)
			var cible := (
				"dégâts" if effet.type == GameConstants.Effect.DAMAGE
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
		return "aucun effet"
	# ⭐ LE JET QUI RÉSISTE AU TIC S'ANNONCE ICI : c'est le seul endroit où l'auteur LIT ce qu'un état
	# fait, et une sauvegarde qui ne s'affiche nulle part est un paramètre qu'on oublie. Le type est
	# celui du d20, la caractéristique celui du d100 : deux écritures du même réglage.
	if resiste_au_tic and jet_seuil > 0:
		if jet_sauvegarde != GameConstants.TypeSauvegarde.AUCUNE:
			morceaux.append("sauvegarde de %s DD %d à chaque tic" % [
				str(ReglesD20.NOMS_DE_SAUVEGARDE.get(jet_sauvegarde, "vigueur")).capitalize(), jet_seuil,
			])
		else:
			var cle := jet_stat if not jet_stat.is_empty() else "constitution"
			morceaux.append("jet de %s à %d %% à chaque tic" % [cle.capitalize(), jet_seuil])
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
