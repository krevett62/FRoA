extends Control
## ==============================================================================
## MISE AU POINT DES COMBATS
## ==============================================================================
##
## Écran de DÉVELOPPEMENT : hors du parcours de jeu. Il n'écrit rien dans la partie en cours
## (voir _mettre_de_cote / _restituer) et sert à deux choses :
##   - ESSAYER une ressource à peine écrite (un monstre, une capacité, une arme) sans monter un
##     donjon ni une sauvegarde ;
##   - ÉQUILIBRER : « ce groupe-là, contre mon équipe, ça donne quoi ? ».
##
## LES DEUX SYSTÈMES. Le choix des règles bascule GameConstants.SYSTEME_DE_REGLES le temps de
## l'essai (c'est une `static var` : rien d'autre ne l'écrit, et un redémarrage remet la valeur du
## projet). Comme les deux systèmes ne se mélangent jamais, la liste des monstres se limite au
## SYSTÈME QUE LE CHEMIN DE LA FICHE NOMME (« d20 », « d100 ») : tout `Resources/Monsters` est
## parcouru, sous-dossiers compris, et un dossier de travail comme `d20_wizardry` compte comme un
## autre. Charger une rencontre du classeur bascule toute seule sur le sien.
##
## ⭐ TOUS LES SOUS-DOSSIERS COMPTENT, des deux côtés : les monstres, les personnages ET les
## rencontres sont cherchés récursivement (voir _fichiers). L'indication entre parenthèses d'une
## entrée est son dossier IMMÉDIAT — c'est ce qui distingue deux fiches homonymes.
##
## UNE RENCONTRE GARNIT LES EMPLACEMENTS D'UN COUP. Une rencontre porte déjà ses créatures, leurs quantités
## et leur distance : c'est l'unité naturelle d'équilibrage, et le chemin le plus court.
##
## ⭐⭐⭐ LE MODE VIENT DE LA CONFIGURATION, ET IL N'Y A PLUS DE CASE À COCHER (21 déc. 2026, décision de l'auteur :
## « on élimine la case à cocher ; dans le fichier de configuration on lit à la place d'un bool un enum »). L'arène
## ANNONCE donc le mode de la configuration qu'elle teste (voir `_appliquer_le_mode`), et c'est ce mode qui dit
## combien d'emplacements elle offre : les plafonds du jeu en classique — `GameConstants.PLAFOND_DE_MONSTRES` et
## `PLAFOND_DE_LA_TROUPE`, sans réglage possible —, et des quantités LIBRES dans les deux modes à plateau (tactique et
## stratégique), qui partent de six par camp ou de ce que la carte peint.
##
## ⚠️ AUCUNE CONFIGURATION N'EST ÉCRITE : le mode posé le temps d'un essai l'est EN MÉMOIRE, sur la configuration
## active, et rendu en quittant l'arène (voir `_mettre_de_cote` / `_restituer`). C'est le même contrat que la case à
## cocher d'hier, sans la case.
##
## ⭐⭐ ET UNE MISSION SE CHOISIT ICI (21 déc. 2026) : les `.tres` de `DOSSIER_MISSIONS` sont listés, et l'essai se
## joue alors sur LEUR carte, avec LEURS deux camps — sans qu'il faille garnir des monstres, puisque la mission les
## apporte. Une mission impose le mode stratégique, parce qu'une mission EST stratégique.
##
## Le combat se joue SANS attaque surprise (un essai doit être reproductible) et la fuite reste
## possible. À la fin, on revient ici : les essais s'enchaînent.
##
## ⚠️ Un essai ne doit JAMAIS s'enregistrer dans la partie : le combat de victoire sauvegarde tout
## seul (voir combat.gd), on neutralise donc la cible le temps de l'essai (voir _mettre_de_cote).

const DOSSIER_JOUEURS := "res://Resources/Characters"
const DOSSIER_MONSTRES := "res://Resources/Monsters"
const DOSSIER_RENCONTRES := "res://Resources/Encounters"
## ⭐⭐⭐ LES MISSIONS DE L'AUTEUR (21 déc. 2026) : le dossier où il dépose ses `FicheMission`. Absent ou vide, le
## sélecteur n'offre que « — aucune — », et l'arène reste exactement ce qu'elle était.
const DOSSIER_MISSIONS := "res://Resources/Missions"
## JUSQU'OÙ LES DEUX COMPTEURS PEUVENT MONTER — c'est-à-dire **sans limite réelle** (règle de l'auteur, 21 déc. 2026 :
## « pas de maxi, mini à 6/6 ou valeurs de la carte »).
##
## ⚠️⚠️ CETTE VALEUR N'EST PAS UN PLAFOND DE JEU, C'EST UNE BORNE DE WIDGET : un `SpinBox` REFUSE de fonctionner sans
## `max_value`, il en faut donc une. Neuf cent quatre-vingt-dix-neuf est « assez grand pour tout ce qu'une carte peut
## porter » — et rien dans le moteur ne connaît ce nombre (vérifié : aucune trace dans `Engine/`).
##
## ⚠️ L'ancien `MAX_EMPLACEMENTS_ARENE = 12` était un VRAI plafond, et il rognait les cartes : l'arène ne passe au combat
## que les rangées de son COMPTE, donc une carte de vingt unités se serait fait couper à douze. Il est supprimé.
const EMPLACEMENTS_SANS_MAXI: int = 999
## ⭐⭐⭐ COMBIEN D'EMPLACEMENTS QUAND LA CARTE NE DIT RIEN (21 déc. 2026, règle de l'auteur : « si aucune carte
## sélectionnée, on met un défaut de 6/6 emplacements »). C'est le point de départ d'un essai stratégique SANS carte :
## six d'un côté, six de l'autre — de quoi essayer le mode sans avoir encore rien peint.
const EMPLACEMENTS_SANS_CARTE: int = 6
const AUCUN := "— aucun —"

## Ce que l'essai met de côté (et rend au retour) : la partie en cours ne doit pas bouger.
static var _slot_mis_de_cote: Variant = null
static var _equipe_mise_de_cote: PartyData = null
static var _equipe_d_essai: PartyData = null
## Le système de règles de la PARTIE, lui aussi mis de côté : le sélecteur de l'arène l'écrit pour
## ses essais (voir _sur_systeme_change), et la partie ne doit pas en sortir changée.
static var _systeme_mis_de_cote: GameConstants.SystemeRegles = GameConstants.SYSTEME_DE_REGLES
## ⭐ UN ESSAI EST EN COURS : la partie est mise de côté, et c'est _restituer — au RETOUR du combat
## — qui la lui rendra. C'est le SEUL témoin qui distingue « on quitte l'arène pour le hub » (il
## faut rendre son système à la partie) de « on part lancer l'essai » (il faut le lui laisser).
##
## ⚠️ Ne JAMAIS prendre « l'équipe mise de côté n'est pas nulle » pour ce témoin : une partie SANS
## équipe active — on ouvre l'arène depuis le menu, sans avoir chargé de partie — met justement
## `null` de côté, et _exit_tree croirait alors qu'aucun essai n'est lancé : il rendrait son système
## à la partie au moment même du changement de scène, et le combat s'ouvrirait en d20 quel que soit
## le mode choisi.
static var _essai_en_cours: bool = false
## ⭐ CE QUE L'ARÈNE SE RAPPELLE d'un passage à l'autre (voir la section 7) : le système, la
## rencontre, et pour chaque emplacement sa fiche, sa quantité, sa distance et son niveau. Un essai se
## juge souvent en le rejouant avec UNE chose changée ; tout resélectionner à la main coûtait plus
## cher que l'essai lui-même. Comme le reste de ce bloc, ce n'est PAS de la partie.
static var _memoire: Dictionary = {}

var _choix_systeme: OptionButton
## ⭐⭐⭐ LE MODE QUE CETTE CONFIGURATION JOUE (21 déc. 2026) : il n'y a PLUS de case à cocher — le mode se dit dans
## Resources/Configuration, et cette étiquette ne fait que L'ANNONCER, avec ses deux plafonds d'unités.
## ⚠️ C'est la première chose qu'on regarde en ouvrant l'arène : « qu'est-ce que je m'apprête à tester ? ».
var _etiquette_mode: Label
## Le mode de la configuration tel qu'il était AVANT l'essai : c'est lui qu'on rend.
var _mode_mis_de_cote: int = -1
## ⭐⭐⭐ LA MISSION QUE L'ESSAI JOUE (21 déc. 2026), ou « — aucune — » : la liste des missions trouvées dans
## `DOSSIER_MISSIONS`, et le sélecteur qui les propose.
## ⚠️ `PackedStringArray`, parce que c'est ce que `GameConstants.fichiers_de` rend : un `Array[String]` refuserait
## l'affectation, et l'écran ne s'ouvrirait plus du tout (vu à l'essai, pas deviné).
var _choix_mission: OptionButton
var _missions: PackedStringArray = PackedStringArray()
## ⭐⭐⭐ LA CARTE DE NIVEAU DE L'ESSAI (21 déc. 2026, demande de l'auteur : « le nombre de slots joueur et monstre se
## calcule en fonction de la carte sélectionnée dans la liste »). C'est une carte PEINTE, lue par `CarteStrategique` :
## elle donne ses places au joueur, ses ennemis, et la taille de son plateau. Une carte choisie impose donc le mode
## stratégique, exactement comme une mission.
##
## ⭐⭐ ET SES DEUX CAMPS SE PRÉ-REMPLISSENT DANS LES RANGÉES plutôt que d'être joués d'office : l'auteur garde la main
## sur une carte déjà construite — retirer un ennemi de trop, monter un niveau, remplacer quelqu'un, puis essayer.
var _choix_carte: OptionButton
var _cartes: PackedStringArray = PackedStringArray()
## LE CHEMIN DE LA CARTE CHOISIE, gardé POUR SURVIVRE À UNE RECONSTRUCTION D'ÉCRAN : `_tout_rebatir` démonte la liste
## des cartes comme le reste, et une sélection qui ne vivrait que dans un `OptionButton` serait perdue au premier
## changement d'emplacement. La mission voyage dans la mémoire de l'arène ; une carte n'a qu'un chemin, on le tient ici.
var _carte_choisie: String = ""
## ⭐⭐⭐ LA CARTE VIENT D'ÊTRE CHOISIE, DONC ELLE A LA PAROLE UNE FOIS (21 déc. 2026, mesuré : sans ce drapeau, le
## pré-remplissage était EFFACÉ à la seconde où il avait lieu).
##
## ⚠️⚠️ LA REPRISE DU DERNIER ESSAI EST NORMALE ET DOIT GAGNER — au retour d'un combat, l'auteur retrouve ce qu'il
## avait réglé, c'est la raison d'être de la mémoire de l'arène. Mais quand il vient de choisir une carte, ce qu'il
## veut voir, c'est LA CARTE : la reprise est alors celle d'un autre essai, et elle n'a rien à dire. Le drapeau ne
## vaut donc que pour la reconstruction qui suit immédiatement le choix.
var _carte_a_preter: bool = false
## LA CARTE DÉJÀ LUE, gardée avec son chemin : `_la_mission_de_la_carte` est appelée plusieurs fois par reconstruction
## d'écran (les plafonds, les listes, le pré-remplissage), et relire la scène à chaque fois coûterait une
## instanciation par appel. ⚠️ Changer de carte change le chemin, donc relit — mais une carte réenregistrée dans
## l'éditeur demande de rouvrir l'arène (F6), et c'est la seule chose à savoir de ce cache.
var _carte_lue: String = ""
var _mission_de_la_carte: FicheMission = null
## LE NOMBRE D'EMPLACEMENTS DE CET ESSAI, POUR LES DEUX CAMPS : il part de ce que le mode propose (voir
## `_remplir_l_ecran`) et se règle ensuite avec les deux compteurs posés sous chaque titre — ⚠️ qui ne se montrent PAS
## en classique, le mode des plafonds du jeu (voir `_appliquer_le_mode`).
var _spin_joueurs: SpinBox
var _spin_monstres: SpinBox
var _nb_joueurs: int = 0
var _nb_monstres: int = 0
## LES DEUX SÉLECTEURS DE L'ESSAI QUE LE MODE PEUT FAIRE DISPARAÎTRE (21 déc. 2026) : leurs TITRES et leurs LISTES.
## ⚠️ Un titre et sa liste vont ensemble : en cacher un seul laisserait « MISSION » suivi du vide.
var _titre_mission: Label
var _titre_carte: Label
## LE LIBELLÉ D'UNE FICHE, APPRIS UNE FOIS PAR CHEMIN (21 déc. 2026, demande de l'auteur : « chaque clic recharge toute la
## liste de monstres ce qui prend plusieurs secondes il faudra voir pour optimiser son chargement »).
##
## ⚠️⚠️ LE GESTE COÛTEUX, C'EST DE CHARGER LA FICHE POUR LIRE SON NOM : le dossier des monstres en compte un millier,
## et chaque reconstruction d'écran les relisait TOUS. Or rien ne change sur le disque pendant qu'un écran est ouvert —
## une fiche ajoutée demande de rouvrir l'arène, comme pour la carte lue (voir `_carte_lue`).
var _libelles: Dictionary = {}
var _choix_table: OptionButton
var _choix_entree: OptionButton
var _choix_joueur: Array[OptionButton] = []
var _choix_monstre: Array[OptionButton] = []
var _quantites: Array[SpinBox] = []
var _distances: Array[OptionButton] = []
## Le NIVEAU auquel l'arène fait monter chaque combattant (voir _selecteur_de_niveau) : un héros
## comme un monstre, ce qui permet de regarder la variante « niveau 12 » du même profil.
var _niveaux_joueur: Array[SpinBox] = []
var _niveaux_monstre: Array[SpinBox] = []
var _message: Label
## ⭐⭐⭐⭐⭐ LA COULEUR QUE LA CARTE DONNE À CHAQUE RANGÉE (22 déc. 2026, l'auteur : « quand je charge la mission dans
## l'arène les ennemis sont de couleur origine »). ⚠️⚠️ L'arène remplit ses emplacements PAR CHEMIN DE MODÈLE
## (`_preter_la_carte`), donc la palette portée par l'unité de la carte se perdait en route — c'était le seul endroit où
## ça arrivait. On la retient donc ici, AVEC le chemin qui l'a portée, et `_fiche_preparee` l'écrit sur la copie que
## l'essai engagera. ⚠️ Le chemin est gardé pour que la couleur ne suive pas quelqu'un d'autre le jour où l'auteur
## remplace le combattant de cette rangée.
var _palette_des_rangees: Dictionary = {}
var _tables: Array[TableDonjon] = []
## ⭐ LES MODÈLES PRÉPARÉS, par emplacement (« j0 »…« j5 » pour l'équipe, « m0 »…« m4 » pour les
## monstres) : la COPIE d'une fiche que l'ATELIER règle — équipement, sac, capacités, dissimulation —
## et que l'essai engage ensuite. Voir _fiche_preparee : un modèle se rebâtit tout seul quand sa
## ligne change de fiche ou de niveau, et il vit dans la MÉMOIRE de l'arène (comme les autres choix).
var _prepares: Dictionary = {}


## La fiche de personnage, la même que celle du donjon et du combat (lecture seule ici).
var popup_fiche_perso: PopupFichePerso = null

## L'ATELIER : il règle la fiche d'un emplacement — objets par emplacement, sac, capacités avec leur
## coût et leurs usages, dissimulation — sans jamais écrire un fichier (voir EditeurCombattant).
## Un seul écran pour les dix emplacements : il suit la fiche qu'on lui donne.
var atelier: EditeurCombattant = null


func _ready() -> void:
	# ⭐ ON REVIENT D'UN ESSAI (le combat nous renvoie ici) : la partie retrouve ce que l'essai lui
	# avait emprunté, puis l'écran se rebâtit tout seul — le sélecteur suit alors le système rendu à
	# la partie (voir _remplir_systemes). C'est _essai_en_cours qui le dit, jamais l'équipe mise de
	# côté, qui peut être nulle sans qu'aucun essai n'ait été lancé.
	if _essai_en_cours:
		# ⭐⭐⭐⭐⭐ ET ON DIT QU'UNE REPRISE EST EN COURS (22 déc. 2026, LA cause du bug des rangées vides) :
		# la reprise REBÂTIT l'écran, et chaque rebâtiment touche les sélecteurs, ce qui appelle leurs
		# gestionnaires — lesquels ÉCRIVENT la mémoire. La reprise effaçait donc, avant de les lire, les
		# choix qu'elle était venue reprendre : d'où « carte vide, rangées vides, qté 1, Niv 1, sauf la
		# configuration ». Le drapeau ferme cette fenêtre (voir memoriser_les_choix).
		_reprise_a_faire = true
		_restituer()
	else:
		# On ENTRE dans l'arène : on met le système de la partie de côté avant que le sélecteur
		# (ou le lancement) ne l'écrive. C'est le seul moment où il est encore intact.
		_systeme_mis_de_cote = GameState.systeme_de_regles
		_configuration_mise_de_cote = ConfigurationPartie.active
	# ⭐⭐⭐ LE NOMBRE D'EMPLACEMENTS SE LIT AVANT DE BÂTIR (21 déc. 2026) : ce sont les RANGÉES de l'écran, elles ne
	# peuvent donc pas se poser après coup. Zéro = « le mode décide » — c'est le cas d'une arène fraîche ; sinon c'est
	# le nombre du dernier essai, que le compteur affiche et que l'auteur peut changer.
	_nb_joueurs = int(_memoire.get("nb_joueurs", 0))
	_nb_monstres = int(_memoire.get("nb_monstres", 0))
	_remplir_l_ecran()
	# ⭐⭐⭐⭐⭐ LA REPRISE EST FINIE : les choix sont reposés, la mémoire peut de nouveau s'écrire (voir
	# _reprise_a_faire). C'est le SEUL instant où elle doit se taire, et il ne dure qu'un _ready.
	_reprise_a_faire = false


## ==============================================================================
## 1. L'INTERFACE
## ==============================================================================

func _exit_tree() -> void:
	# ⭐⭐⭐⭐⭐ ON N'ÉCRIT PAS LA MÉMOIRE EN PARTANT LANCER UN ESSAI (22 déc. 2026). Les deux sorties de cet
	# écran ne se ressemblent pas : rentrer au hub laisse l'écran tel que l'auteur l'a réglé, mais PARTIR
	# LANCER le rebâtit, et la sortie tombait alors sur un écran vide — elle écrasait les choix fraîchement
	# retenus par `preparer_l_essai` avec `carte = ""` et des rangées vides. Le retour ne retrouvait plus rien.
	# C'est `_essai_en_cours` qui dit laquelle des deux sorties c'est, exactement comme il le fait deux lignes
	# plus bas pour le système — et c'est lui qui a déjà dit la vérité au lancement.
	if not _essai_en_cours:
		memoriser_les_choix()
	# On quitte l'arène pour de bon (retour au hub) : on rend son système à la partie. SAUF quand on
	# part LANCER un essai — _essai_en_cours dit lequel des deux, et c'est _restituer, au retour du
	# combat, qui rendra le sien à la partie.
	if not _essai_en_cours:
		GameState.systeme_de_regles = _systeme_mis_de_cote
		# ⭐⭐⭐ ET LA CONFIGURATION AVEC : l'arène applique celle qu'elle teste (`appliquer`), donc elle
		# doit rendre la sienne à la partie. Sans cette ligne, un essai d100 resterait collé à la partie.
		ConfigurationPartie.active = _configuration_mise_de_cote


func _construire_interface() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var fond := ColorRect.new()
	fond.color = Color(0.07, 0.07, 0.10)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fond)

	var marge := MarginContainer.new()
	marge.set_anchors_preset(Control.PRESET_FULL_RECT)
	for cote in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		marge.add_theme_constant_override(cote, 14)
	add_child(marge)

	var colonnes := HBoxContainer.new()
	colonnes.add_theme_constant_override("separation", 28)
	marge.add_child(colonnes)

	# ⭐⭐ LA COLONNE DE GAUCHE EST RESSERRÉE (16 déc. 2026, demande de l'auteur) : elle poussait celle des monstres
	# hors de la fenêtre. ⚠️⚠️ C'ÉTAIT VRAI MÊME AVANT que les listes ne changent de largeur : une colonne coûte la
	# SOMME de ses contrôles (numéro + liste + Fiche + Préparer + niveau), et 470 était donc un minimum théorique que
	# le contenu dépassait largement. Les largeurs sont maintenant des largeurs (voir _liste) et ce minimum les suit.
	var gauche := VBoxContainer.new()
	gauche.custom_minimum_size = Vector2(600, 0)
	gauche.add_theme_constant_override("separation", 4)
	colonnes.add_child(gauche)

	var droite := VBoxContainer.new()
	droite.add_theme_constant_override("separation", 4)
	colonnes.add_child(droite)

	_titre(gauche, "CONFIGURATION (système, classes, races, roster, monstres)")
	_choix_systeme = _liste(gauche, 250.0)

	# ⭐⭐⭐ LE MODE DE LA CONFIGURATION, ANNONCÉ (21 déc. 2026) : il n'y a plus de case à cocher — le mode se dit
	# dans Resources/Configuration, et l'arène ne fait que L'AFFICHER, avec ses deux plafonds d'unités.
	# ⚠️⚠️ CE QUI A REMPLACÉ LA CASE (16-17 déc. 2026) COÛTAIT VINGT-HUIT LIGNES DE STYLES ÉPINGLÉS pour qu'une
	# `CheckBox` ne fasse pas sauter son libellé d'un pixel au survol. Une étiquette ne bouge pas : la question ne se
	# pose plus, et c'est bien la meilleure façon de la régler.
	_etiquette_mode = Label.new()
	_etiquette_mode.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_etiquette_mode.custom_minimum_size = Vector2(430, 0)
	_etiquette_mode.add_theme_color_override("font_color", Color(0.62, 0.82, 1.0))
	gauche.add_child(_etiquette_mode)

	# ⭐⭐⭐ LA MISSION DE L'ESSAI (21 déc. 2026) : « — aucune — » pour un essai ordinaire, sinon l'essai joue la carte
	# et les deux camps de cette mission-là (voir `_la_mission_choisie`). C'est le chemin le plus court pour essayer
	# une mission sans monter un donjon ni une sauvegarde.
	_titre_mission = _titre(gauche, "MISSION (elle apporte sa carte, ses deux camps et son objectif)")
	_choix_mission = _liste(gauche, 430.0)

	# ⭐⭐⭐ LA CARTE DE NIVEAU DE L'ESSAI (21 déc. 2026, demande de l'auteur) : une carte PEINTE, avec ses places, ses
	# ennemis et son plateau. C'est la liste où l'on prend un niveau tel qu'il est, avant qu'un jeu ne s'en serve — et
	# c'est elle qui décide du NOMBRE d'emplacements des deux camps quand elle est choisie.
	_titre_carte = _titre(gauche, "CARTE (elle donne ses places, ses ennemis et son plateau)")
	_choix_carte = _liste(gauche, 430.0)

	_titre(gauche, "RENCONTRE (garnit les emplacements d'un coup)")
	var ligne_rencontre := HBoxContainer.new()
	ligne_rencontre.add_theme_constant_override("separation", 6)
	gauche.add_child(ligne_rencontre)
	_choix_table = _liste(ligne_rencontre, 345.0)
	_choix_entree = _liste(ligne_rencontre, 455.0)

	# ⭐⭐⭐ LES RANGÉES DE L'ÉQUIPE, ET LEUR COMPTEUR (21 déc. 2026 — REVENU à la demande de l'auteur : « en mode tactique
	# ou stratégique dans l'arène tu peux laisser le réglage des quantités de joueurs/monstres comme tu l'avais fait au
	# début (juste ne pas le mettre en classique où ça n'a pas lieu d'être) »).
	#
	# ⚠️⚠️ IL EST MASQUÉ EN CLASSIQUE (voir `_appliquer_le_mode`) : c'est le mode où les plafonds du JEU s'appliquent —
	# six héros, cinq monstres —, et il n'y a donc rien à y régler. Ailleurs le réglage est LIBRE, sans maximum (règle de
	# l'auteur) : le départ est de six par camp, ou ce que la carte peint.
	#
	# ⚠️ Une rangée laissée sur « — aucun — » ne compte pas, et le COMPTE fait foi quand on lit les choix — c'est la
	# règle d'hier, intacte : le plafond est un maximum, jamais une obligation.
	var titre_equipe := HBoxContainer.new()
	titre_equipe.add_theme_constant_override("separation", 8)
	gauche.add_child(titre_equipe)
	var mot_equipe := Label.new()
	mot_equipe.text = "ÉQUIPE"
	titre_equipe.add_child(mot_equipe)
	_spin_joueurs = SpinBox.new()
	_spin_joueurs.max_value = EMPLACEMENTS_SANS_MAXI
	_spin_joueurs.value = _nb_joueurs
	_spin_joueurs.custom_minimum_size = Vector2(90, 0)
	titre_equipe.add_child(_spin_joueurs)

	for i in range(_nb_joueurs):
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 6)
		gauche.add_child(ligne)
		var numero := Label.new()
		numero.text = "%d." % (i + 1)
		numero.custom_minimum_size = Vector2(18, 0)
		ligne.add_child(numero)
		var liste := _liste(ligne, 330.0)
		_choix_joueur.append(liste)
		_bouton_fiche(ligne, liste)
		_bouton_atelier(ligne, liste)
		_niveaux_joueur.append(_selecteur_de_niveau(ligne))

	# Même chose pour les monstres, l'autre camp (voir le commentaire de l'ÉQUIPE, plus haut).
	var titre_monstres := HBoxContainer.new()
	titre_monstres.add_theme_constant_override("separation", 8)
	droite.add_child(titre_monstres)
	var mot_monstres := Label.new()
	mot_monstres.text = "MONSTRES"
	titre_monstres.add_child(mot_monstres)
	_spin_monstres = SpinBox.new()
	_spin_monstres.max_value = EMPLACEMENTS_SANS_MAXI
	_spin_monstres.value = _nb_monstres
	_spin_monstres.custom_minimum_size = Vector2(90, 0)
	titre_monstres.add_child(_spin_monstres)

	for i in range(_nb_monstres):
		_ligne_monstre(droite, i)

	droite.add_child(HSeparator.new())
	var lancer := Button.new()
	lancer.text = "LANCER LE COMBAT"
	lancer.custom_minimum_size = Vector2(0, 40)
	lancer.pressed.connect(_lancer)
	droite.add_child(lancer)

	_message = Label.new()
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size = Vector2(540, 0)
	_message.add_theme_color_override("font_color", Color(0.75, 0.78, 0.85))
	droite.add_child(_message)

	_choix_systeme.item_selected.connect(_sur_systeme_change)
	_choix_table.item_selected.connect(_sur_table_choisie)
	_choix_entree.item_selected.connect(_sur_entree_choisie)
	# ⭐⭐ LES DEUX COMPTEURS ET LA MISSION (21 déc. 2026) : les compteurs rebâtissent les rangées, et la mission rebâtit
	# aussi — parce qu'elle impose le mode stratégique, donc d'autres plafonds. ⚠️ Le geste a longtemps coûté plusieurs
	# secondes (les libellés des fiches étaient relus à chaque fois) : ils sont maintenant appris une fois par chemin
	# (voir `_libelles`), et le rebâtiment ne coûte plus rien.
	_spin_joueurs.value_changed.connect(_sur_nombre_change)
	_spin_monstres.value_changed.connect(_sur_nombre_change)
	_choix_mission.item_selected.connect(_sur_mission_change)
	# ⭐⭐⭐ ET LA CARTE (21 déc. 2026) : elle rebâtit comme la mission, mais pour une autre raison — elle change le
	# NOMBRE d'emplacements, donc les rangées elles-mêmes. Le type est posé sur `_choix_carte` (voir `_liste`).
	_choix_carte.item_selected.connect(_sur_carte_change)

	# LA FICHE DE PERSONNAGE, en lecture seule : la même scène que le donjon et le combat, donc
	# elle suit le système choisi ci-dessus (CA et Attaque en d20 ; Att/Mag/Déf/Mdf et TP en
	# d100). Elle ne s'ouvre QUE par le bouton « Fiche » posé à côté de chaque emplacement :
	# choisir un héros ou un monstre dans une liste ne l'affiche plus, sinon on ne pourrait pas
	# garnir dix emplacements sans voir dix fiches se succéder.
	popup_fiche_perso = preload("res://Scenes/Hub/popup_fiche_perso.tscn").instantiate() as PopupFichePerso
	popup_fiche_perso.name = "PopupFichePerso"
	add_child(popup_fiche_perso)

	# ⭐ L'ATELIER, posé lui aussi une fois pour toutes : il s'ouvre depuis le bouton « Préparer » de
	# chaque emplacement, et le même écran sert aux dix (il suit la fiche qu'on lui donne).
	atelier = preload("res://Scenes/Debug/editeur_combattant.tscn").instantiate() as EditeurCombattant
	atelier.name = "Atelier"
	add_child(atelier)


## Un bouton « Fiche » à côté d'un sélecteur : on ouvre la fiche de ce qui est choisi À VOLONTÉ.
## C'est le seul moyen de comparer les deux systèmes côte à côte — changer le sélecteur de
## système rebâtit la fiche, il ne la rouvre pas, et on veut pouvoir basculer entre les deux
## pour regarder les nuances (les onglets, les défenses, les coûts).
func _bouton_fiche(parent: Node, liste: OptionButton) -> Button:
	var bouton := Button.new()
	bouton.text = "Fiche"
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.custom_minimum_size = Vector2(58, 0)
	bouton.tooltip_text = "Ouvrir la fiche de ce qui est choisi ici"
	bouton.pressed.connect(_sur_bouton_fiche.bind(liste))
	parent.add_child(bouton)
	return bouton


func _sur_bouton_fiche(liste: OptionButton) -> void:
	_sur_fiche_choisie(liste.selected, liste)


## Le bouton de l'ATELIER, à côté de « Fiche » : il règle la fiche de l'emplacement — les objets,
## le sac, les capacités et leur coût, la dissimulation — et c'est cette fiche préparée que l'essai
## engagera. Aucun fichier n'est écrit : un essai ne laisse rien derrière lui.
func _bouton_atelier(parent: Node, liste: OptionButton) -> Button:
	var bouton := Button.new()
	bouton.text = "Préparer"
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.custom_minimum_size = Vector2(76, 0)
	bouton.tooltip_text = "Régler l'équipement, le sac, les capacités et la dissimulation de cette fiche"
	bouton.pressed.connect(_sur_bouton_atelier.bind(liste))
	parent.add_child(bouton)
	return bouton


func _sur_bouton_atelier(liste: OptionButton) -> void:
	if atelier == null:
		return
	var fiche := _fiche_preparee(liste)
	if fiche == null:
		_message.text = "Choisissez d'abord une fiche sur cette ligne."
		return
	atelier.ouvrir(fiche, "Atelier — %s   (%s, emplacement %d)" % [
		fiche.nom, "équipe" if _cle_de_la_ligne(liste).begins_with("j") else "monstres",
		int(_cle_de_la_ligne(liste).substr(1)) + 1
	])


## ⭐ LA FICHE QUE L'ESSAI ENGAGERA, et que l'atelier règle. Elle est construite UNE fois par ligne
## (une copie du modèle, montée au niveau demandé — jamais la ressource elle-même), puis gardée dans
## la mémoire de l'arène : on prépare, on essaie, on ajuste, on réessaie, et rien n'est réécrit.
##
## ⚠️ Elle se REBÂTIT dès que la ligne change de FICHE — un modèle préparé ne doit pas survivre à un
## autre choix, sinon l'emplacement engagerait quelqu'un d'autre que ce qu'on y lit et l'atelier
## réglerait une fiche que personne ne verrait.
##
## ⚠️ Et quand la ligne change de NIVEAU, elle garde sa préparation : voir plus bas.
func _fiche_preparee(liste: OptionButton) -> FicheEntite:
	var cle := _cle_de_la_ligne(liste)
	if cle.is_empty() or liste == null or liste.selected < 0:
		return null
	var chemin: String = str(liste.get_item_metadata(liste.selected))
	if chemin.is_empty():
		return null
	var niveau := _niveau_de(liste)
	var memoire: Dictionary = _prepares.get(cle, {})
	var deja: FicheEntite = memoire.get("fiche")
	var meme_fiche := deja != null and str(memoire.get("chemin", "")) == chemin
	var niveau_precedent := int(memoire.get("niveau", 0))
	if meme_fiche and niveau_precedent == niveau:
		return deja

	# ⭐ LE NIVEAU CHANGE, LA PRÉPARATION RESTE. Deux cas, et ils ne se traitent pas de la même façon :
	#   • LE NIVEAU MONTE : c'est la copie DÉJÀ PRÉPARÉE qui monte d'autant — l'équipement, les
	#     capacités, les états et la dissimulation réglés dans l'atelier sont donc conservés. C'est le
	#     geste courant : on prépare un combattant, puis on regarde ce qu'il donne plus haut.
	#   • LE NIVEAU REDESCEND : le moteur ne sait pas défaire une montée (FicheEntite.passer_au_niveau
	#     ne descend jamais), il faut donc repartir du modèle au niveau neuf — et c'est
	#     _rejouer_la_preparation() qui reporte alors, un par un, ce que l'atelier avait réglé. Sans
	#     lui, tout revenait par défaut dès qu'on touchait au niveau.
	# ⚠️ Une fiche d'un AUTRE modèle (la ligne a changé de combattant) repart toujours du modèle : là,
	# c'est bien quelqu'un d'autre qui entre dans l'arène.
	if meme_fiche and niveau > niveau_precedent:
		deja.passer_au_niveau(niveau)
		# ⭐⭐⭐ ET IL ARRIVE PLEIN (17 déc. 2026 — retour de l'auteur : « les pv des personnages d20 dans l'arène ne
		# sont pas au maximum si on change leur niveau […] avant de commencer un combat »). Le maximum a bougé avec
		# le niveau, et la copie portait les PV de l'ancien : c'est la MÊME règle que la guilde de départ en jeu, lue
		# au même endroit (voir FicheEntite.arriver_plein, qui porte le pourquoi).
		deja.arriver_plein()
		_prepares[cle] = { "fiche": deja, "chemin": chemin, "niveau": niveau }
		return deja

	var modele: FicheEntite = load(chemin)
	if modele == null:
		return null
	# Un essai ne salit pas la ressource : c'est la COPIE qui monte de niveau, comme partout ailleurs
	# dans cet écran. Un monstre garde son profil et grandit dans sa CLASSE DE MONSTRE.
	var fiche: FicheEntite = modele.duplicate(true)
	fiche.passer_au_niveau(niveau)
	if meme_fiche:
		_rejouer_la_preparation(deja, fiche)
	# ⭐⭐⭐ UN COMBATTANT PRÉPARÉ ENTRE PLEIN (17 déc. 2026) : le modèle est un INSTANTANÉ, et le maximum se LIT au
	# niveau demandé (voir FicheEntite.arriver_plein, la même règle que la guilde de départ). Sans elle, tout
	# combattant préparé arrivait avec les PV écrits dans le .tres — mesuré : quatre points manquants, à tous les
	# niveaux, et davantage dès que la Constitution montait.
	fiche.arriver_plein()
	# ⭐⭐⭐⭐⭐ LA COULEUR QUE LA CARTE DONNE À CETTE RANGÉE (22 déc. 2026 — voir `_preter_la_carte` et
	# `_palette_des_rangees`) : on l'écrit sur la COPIE, et SEULEMENT si la rangée porte encore le modèle que la carte lui
	# a donné. Dès que l'auteur choisit quelqu'un d'autre, la couleur de la carte n'a plus rien à dire et c'est celle du
	# nouveau modèle qui compte — c'est la même prudence que `meme_fiche` pour le chemin.
	var donnee_par_la_carte: Dictionary = _palette_des_rangees.get(cle, {})
	if int(donnee_par_la_carte.get("palette", 0)) > 0 \
			and str(donnee_par_la_carte.get("chemin", "")) == chemin:
		fiche.palette = int(donnee_par_la_carte["palette"])
	_prepares[cle] = { "fiche": fiche, "chemin": chemin, "niveau": niveau }
	return fiche


## ⭐ REPORTER UNE PRÉPARATION SUR UNE COPIE NEUVE. Elle ne sert qu'au cas où la copie préparée ne peut
## PAS être gardée : quand le niveau REDESCEND (voir _fiche_preparee) et qu'il faut repartir du modèle.
##
## Ce qui est reporté est EXACTEMENT ce que l'atelier sait régler (voir editeur_combattant.gd) :
##   • le sac, et l'équipement ;
##   • les capacités INNÉES et leurs surcharges de PORTEUR (le coût, les usages, la marque d'attaque de
##     base) — celles du catalogue, elles, n'ont jamais bougé ;
##   • les états en cours ;
##   • la dissimulation.
##   • la chance de l'IA (`ai_bit`) et les poids de ses pouvoirs (`ai_block`) : ils se règlent dans
##     l'atelier, donc ils voyagent avec le reste.
## Le reste — PV, caractéristiques, tables de classe, réserves, capacités apprises — est l'œuvre de la
## MONTÉE DE NIVEAU : il vient donc tout seul du niveau neuf, et le recopier serait une faute.
##
## ⚠️ Une pièce que le niveau neuf ne permet plus (un objet qui exige un niveau supérieur) est REFUSÉE
## par les règles, comme dans une partie : l'écran le dit plutôt que de forcer la main.
func _rejouer_la_preparation(source: FicheEntite, cible: FicheEntite) -> void:
	if source == null or cible == null:
		return
	var refuses := PackedStringArray()
	# 1. Le SAC d'abord, l'équipement ensuite : equiper_item() retire l'objet du sac.
	cible.inventaire.assign(source.inventaire)
	for slot in source.equipement.keys():
		var objet: FicheItem = source.equipement.get(slot)
		if objet == null:
			continue
		var pose := cible.equiper_item(objet)
		if not bool(pose.get("succes", false)):
			refuses.append(objet.get_nom_affiche())
	# 2. Les capacités, et les surcharges qui valent POUR CE PORTEUR.
	for capacite in source.capacites_innées:
		if capacite != null and not cible.capacites_innées.has(capacite):
			cible.capacites_innées.append(capacite)
	cible.cout_capacites = source.cout_capacites.duplicate()
	cible.usages_max_capacites = source.usages_max_capacites.duplicate()
	cible.attaque_de_base_capacites = source.attaque_de_base_capacites.duplicate()
	# 3. Les états, posés par le même chemin qu'une partie : l'immunité d'une race s'y applique aussi.
	for id: String in source.get_statuts_actifs():
		cible.appliquer_statut(id)
	# 4. La dissimulation et la chance de l'IA : deux champs NUS de la fiche, ils se recopient tels
	# quels (leur total, lui, se recalcule : objets et états compris). Les poids de l'IA sont une
	# TABLE : copie PROFONDE, sinon les deux fiches partageraient les mêmes lignes.
	cible.dissimulation = source.dissimulation
	cible.ai_bit = source.ai_bit
	cible.ai_block = source.ai_block.duplicate(true)
	if not refuses.is_empty():
		_message.text = "Niveau changé — pièce(s) refusée(s) à ce niveau : %s" % ", ".join(refuses)


## La clé d'un emplacement dans la mémoire de l'arène — « j0 »…« j5 » pour l'équipe, « m0 »…« m4 »
## pour les monstres. Le tableau de sélecteurs dit lequel : c'est le même repérage que _niveau_de.
func _cle_de_la_ligne(liste: OptionButton) -> String:
	var index := _choix_joueur.find(liste)
	if index >= 0:
		return "j%d" % index
	index = _choix_monstre.find(liste)
	if index >= 0:
		return "m%d" % index
	return ""


## Une fiche choisie dans un emplacement ouvre la fiche de personnage : c'est ainsi qu'on voit ce
## que le système choisi affiche, pour un héros comme pour un monstre. Une entrée « aucun » ne fait
## rien. La fiche est en LECTURE SEULE, exactement comme en combat.
##
## ⭐ On ouvre LA FICHE PRÉPARÉE (voir _fiche_preparee), c'est-à-dire celle que l'essai engagera :
## l'atelier et la fiche parlent donc enfin du MÊME combattant. Afficher la ressource du roster
## montrerait toujours une fiche vierge de tout ce qu'on vient d'y régler — un niveau, un objet, une
## dissimulation — et ferait croire que « Préparer » n'a rien fait.
##
## ⚠️ Une COPIE : l'écran est en lecture seule, mais rien de ce qu'on regarde ne doit pouvoir
## abîmer la préparation — c'est elle qui jouera l'essai suivant.
func _sur_fiche_choisie(_index: int, liste: OptionButton) -> void:
	if popup_fiche_perso == null:
		return
	var preparee := _fiche_preparee(liste)
	if preparee == null:
		return
	popup_fiche_perso.ouvrir(preparee.duplicate(true), true)


## Le niveau demandé pour la ligne qui porte cette liste. Les tableaux de sélecteurs sont
## PARALLÈLES à ceux des listes, remplis dans le même ordre (voir _construire_interface et
## _ligne_monstre) — c'est vrai de _choix_monstre / _quantites / _distances depuis toujours.
func _niveau_de(liste: OptionButton) -> int:
	var index := _choix_joueur.find(liste)
	if index >= 0:
		return int(_niveaux_joueur[index].value)
	index = _choix_monstre.find(liste)
	if index >= 0 and index < _niveaux_monstre.size():
		return int(_niveaux_monstre[index].value)
	return 1


## LE TITRE D'UNE SECTION DE L'ÉCRAN. ⚠️ IL REND SON ÉTIQUETTE (21 déc. 2026) : deux des sections — la MISSION et la
## CARTE — doivent pouvoir S'EFFACER selon le mode (voir `_appliquer_le_mode`), et cacher un titre demande de le tenir.
func _titre(parent: Node, texte: String) -> Label:
	var label := Label.new()
	label.text = texte
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	parent.add_child(label)
	return label


## ⭐⭐⭐ LA FABRIQUE DE TOUTES LES LISTES DE L'ARÈNE (16 déc. 2026). ⚠️⚠️ `custom_minimum_size` EST UN MINIMUM, PAS
## UNE TAILLE : un `OptionButton` de Godot calcule son minimum sur son PLUS LONG ÉLÉMENT (`fit_to_longest_item`,
## vrai par défaut), donc la liste s'élargissait toute seule dès qu'une fiche portait un nom long — MESURÉ sur la
## capture de l'auteur : 290 px demandés, 545 px obtenus — et elle poussait la colonne des monstres hors de l'écran.
## ⭐⭐ LES DEUX PROPRIÉTÉS VONT ENSEMBLE : `fit_to_longest_item = false` empêche le minimum de suivre le contenu, et
## `clip_text = true` (déjà là) rogne le texte trop long. La largeur demandée devient donc LA largeur, fixe — c'est
## ce que l'auteur demandait : « que les menus déroulants ne changent pas de largeur ».
## ⚠️ ET ON NE RÉDUIT PAS LA POLICE POUR AUTANT : on resserre les contrôles, jamais le texte.
func _liste(parent: Node, largeur: float) -> OptionButton:
	var liste := OptionButton.new()
	liste.custom_minimum_size = Vector2(largeur, 26)
	liste.clip_text = true
	liste.fit_to_longest_item = false
	parent.add_child(liste)
	return liste


func _ligne_monstre(parent: Node, index: int) -> void:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	parent.add_child(ligne)

	var numero := Label.new()
	numero.text = "%d." % (index + 1)
	numero.custom_minimum_size = Vector2(18, 0)
	ligne.add_child(numero)

	_choix_monstre.append(_liste(ligne, 300.0))
	_bouton_fiche(ligne, _choix_monstre.back())
	_bouton_atelier(ligne, _choix_monstre.back())
	# ⭐⭐⭐ LE NIVEAU VIENT AVANT LA QUANTITÉ ET LA DISTANCE (21 déc. 2026 — DÉFAUT CORRIGÉ, signalé par l'auteur :
	# « avant je pouvais changer le niveau des monstres […] maintenant ça ne fonctionne que pour les joueurs »).
	#
	# ⚠️⚠️ CE N'ÉTAIT PAS UNE RÈGLE, C'ÉTAIT UNE MESURE : la rangée d'un monstre est la plus large de l'écran (liste
	# + Fiche + Préparer + quantité + distance + niveau), et posée EN DERNIER, la boîte de niveau était la seule à
	# sortir du cadre — MESURÉ sur la capture de l'auteur : la rangée finissait à ~1922 px pour un écran de 1920, et
	# ses flèches tombaient dans le vide. En la mettant juste après « Préparer », comme dans la colonne des héros,
	# elle reste dans la zone sûre — et les deux colonnes se lisent enfin de la même façon.
	# ⚠️ Les deux largeurs baissent aussi (liste 340 → 300, distance 150 → 110) : la place manquait de quelques pixels,
	# et c'est la rangée entière qui doit tenir, pas seulement son début.
	_niveaux_monstre.append(_selecteur_de_niveau(ligne))

	var quantite := SpinBox.new()
	quantite.min_value = 1
	quantite.max_value = 12
	quantite.value = 1
	quantite.custom_minimum_size = Vector2(62, 0)
	_quantites.append(quantite)
	ligne.add_child(quantite)

	# ⚠️ La distance garde 160 et non 110 : à 110 le mot s'affichait « CL… », à 140 « CLOS » — MESURÉ sur les captures
	# du 21 déc. 2026. La rangée finit alors à ~1890 px pour 1920 : juste, mais dedans.
	var distance := _liste(ligne, 160.0)
	_distances.append(distance)
	_remplir_distances(distance)


## Le NIVEAU auquel l'arène amène le combattant de cet emplacement : c'est passer_au_niveau() qui
## travaille, donc les tables, la croissance, les réserves et le plafond de la classe (ou de la
## race) jouent exactement comme dans une partie. Un monstre garde son profil et gagne les niveaux
## de sa CLASSE DE MONSTRE (Minion, Élite, Champion, Boss) : de quoi fabriquer une variante forte
## du même monstre sans écrire une seconde fiche.
##
## ⚠️ Ça ne DESCEND jamais : demander un niveau plus bas ne déshabille pas une fiche déjà montée.
func _selecteur_de_niveau(parent: Node) -> SpinBox:
	var etiquette := Label.new()
	etiquette.text = "Niv"
	etiquette.custom_minimum_size = Vector2(26, 0)
	parent.add_child(etiquette)

	var niveau := SpinBox.new()
	niveau.min_value = 1
	# ⚠️⚠️ LE PLAFOND EST `MAX_LEVEL`, PAS 100 (18 déc. 2026 — l'auteur : « le niveau semble cappé à 100,
	# alors qu'on a une constante MAX_LEVEL »). Le 100 était écrit EN CLAIR ici, et c'était le seul endroit
	# du projet à le faire : la boîte de l'atelier lisait déjà la constante, et les deux écrans se
	# contredisaient donc sur ce qu'un combattant peut atteindre.
	niveau.max_value = GameConstants.MAX_LEVEL
	niveau.value = 1
	niveau.custom_minimum_size = Vector2(58, 0)
	niveau.tooltip_text = "Niveau visé : l'arène y amène le combattant (jamais vers le bas)"
	parent.add_child(niveau)
	return niveau


## ==============================================================================
## 2. LES LISTES (elles suivent le système choisi)
## ==============================================================================

## ⭐⭐⭐ LES CONFIGURATIONS PROPOSÉES PAR L'ARÈNE (demande de l'auteur, 15 déc. 2026 : « on ne peut pas
## faire sélectionner un des éléments du dossier "config" à l'arène ? »).
##
## ⚠️⚠️ POURQUOI C'EST LA BONNE FAÇON DE LIRE, ET PLUS SEULEMENT LE SYSTÈME : les définitions de
## classes et de races sont lues dans les dossiers que la CONFIGURATION nomme
## (`DefinitionsPersonnage.definir_dossiers_du_jeu`, appelé par `ConfigurationPartie.appliquer`).
## L'arène n'écrivait que `GameState.systeme_de_regles` : elle testait donc du d100 avec les dossiers
## d20 — et le moteur retombait sur les classes construites EN CODE (`_fabriquer_classe`), qui ne
## suivaient pas les corrections écrites dans `Resources/Classes`. C'est ce qui faisait qu'un héros
## paraissait « garder une vieille version » : la ressource corrigée n'était jamais lue.
##
## La liste est celle du disque, comme partout ailleurs : un dossier de configuration ajouté se voit
## sans toucher à ce fichier.
var _configurations: Array[String] = []

## ⚠️⚠️ LA CONFIGURATION ACTIVE DE LA PARTIE, MISE DE CÔTÉ À L'ENTRÉE ET RENDUE À LA SORTIE. Sans
## elle, un essai d100 laisserait la partie en d100 : `ConfigurationPartie.appliquer` fait de la
## configuration choisie l'ACTIVE (`active = self`), et c'est elle que lisent le mode de montée et les
## autres réglages de partie. Même contrat que `_systeme_mis_de_cote`, et pour la même raison.
var _configuration_mise_de_cote: ConfigurationPartie = null

## ⭐⭐⭐ LA CONFIGURATION QUE L'ARÈNE MONTRE, RETENUE POUR ELLE (21 déc. 2026) : la sélection du SÉLECTEUR, elle, ne
## survit pas à `_construire_interface` — le widget est RECRÉÉ à chaque rebâtiment, donc vide au moment où
## `_remplir_systemes` le relit. Sans ce membre, l'arène retombait sur le défaut du jeu à chaque rebâtiment (un
## compteur qu'on bouge, une mission, une carte), `_appliquer_la_configuration_choisie` appliquait ce défaut, et l'essai
## repassait en classique : compteurs effacés, quantités ramenées à six et cinq. Même rôle que `_carte_choisie`.
##
## ⚠️ Écrite par la SEULE porte du choix (`_sur_systeme_change` : le clic, et la reprise d'un essai qui passe par là) et
## par `_remplir_systemes` quand c'est lui qui a décidé (défaut du jeu compris).
var _configuration_choisie: String = ""


func _remplir_systemes() -> void:
	# ⭐⭐⭐ LE CHOIX EN COURS SE CAPTURE AVANT QUE LA LISTE NE SOIT REFaite (correctif du 21 déc. 2026) : `_configurations`
	# est vidée juste après, donc c'est MAINTENANT ou jamais qu'on sait quelle configuration l'arène montre. Un premier
	# passage n'a encore aucune entrée (le sélecteur vient d'être créé) : « aucun choix en cours », et c'est le défaut du
	# jeu qui décidera — voir plus bas.
	var choisi := _configuration_choisie
	# ⚠️ LA RECHERCHE SE FAIT PAR LE NOM, jamais par la position dans l'énuméré : le jour où les systèmes changent
	# d'ordre, l'arène ouvrira toujours sur le même.
	_configurations.clear()
	for configuration in ConfigurationPartie.charger_du_dossier("res://Resources/Configuration"):
		if configuration == null:
			continue
		_configurations.append(configuration.resource_path)

	_choix_systeme.clear()
	for chemin in _configurations:
		var configuration := ConfigurationPartie.charger(chemin)
		if configuration == null:
			continue
		# ⭐ Le système reste dans les MÉTADONNÉES : c'est lui que lisent les autres listes de l'écran
		# (les monstres, la fiche) pour se garnir. Le nom affiché, lui, est celui de la configuration.
		_choix_systeme.add_item(configuration.nom_du_jeu)
		_choix_systeme.set_item_metadata(
			_choix_systeme.item_count - 1, configuration.systeme_de_regles
		)

	# ⚠️ LA REPRISE GAGNE : un choix repris du dernier essai (restaurer_les_choix, appelé plus tard) reste le choix
	# de l'auteur — ce défaut ne s'applique donc qu'à une arène fraîche.
	# ⭐⭐⭐ L'ARÈNE OUVRE SUR LA CONFIGURATION PAR DÉFAUT DU JEU (demande de l'auteur, 21 déc. 2026 : « la configuration
	# par défaut quand on lance le jeu normal (pas en debug arène) est defaut.tres, et pas defaut_wizardry… l'arène doit
	# charger sur le même défaut, on choisit ensuite la configuration qu'on veut utiliser »).
	#
	# ⚠️⚠️ ON DEMANDE AU JEU, ON NE DEVINE PAS : `GameState.CONFIGURATION_DEFAUT` est le chemin que le jeu lit à son
	# démarrage, et c'est CE chemin-là que l'arène propose. Lire la configuration ACTIVE ne suffisait pas : un essai
	# précédent a pu en appliquer une autre, et l'arène s'ouvrait alors sur un fichier qui n'est pas le défaut du jeu —
	# exactement ce que l'auteur a vu. L'ancien défaut, lui, cherchait une configuration d100 PAR LE NOM du système.
	#
	# ⚠️ La reprise des choix garde la priorité : ce défaut ne vaut que pour une arène fraîche (voir `restaurer_les_choix`).
	#
	# ⭐⭐⭐⚠️⚠️ TROIS NIVEAUX, DANS CET ORDRE — ET C'EST UN CORRECTIF, PAS UNE PRÉFÉRENCE (21 déc. 2026, mesuré). Cette
	# fonction est rejouée à CHAQUE rebâtiment (`_tout_rebatir` : un compteur qu'on bouge, une mission, une carte), et
	# elle reposait le défaut du jeu à chaque fois. Or `_appliquer_la_configuration_choisie`, plus loin dans
	# `_remplir_l_ecran`, applique ce que le sélecteur MONTRE : l'essai repassait donc en classique au premier
	# rebâtiment — les compteurs disparaissaient, le compte retombait à six et cinq, et l'auteur ne pouvait plus régler
	# ses quantités. Le symptôme mesuré : « après 9 / 8 : compte=6/5 ».
	#
	# 1) le choix EN COURS (un rebâtiment ne doit rien changer), 2) la MÉMOIRE du dernier essai (une arène fraîche
	# retrouve ce qu'on jouait), 3) le DÉFAUT DU JEU — la demande de l'auteur, qui vaut pour une arène neuve.
	var chemin := choisi
	if chemin.is_empty():
		chemin = str(_memoire.get("configuration", ""))
	if chemin.is_empty() or not _configurations.has(chemin):
		chemin = GameState.CONFIGURATION_DEFAUT
	var sienne := _configurations.find(chemin)
	if sienne < 0:
		# Repli : le chemin voulu n'est pas dans la liste (fichier absent, ou renommé) — on propose alors l'ACTIVE, qui
		# est ce que la partie joue réellement. ⚠️ Si elle manque aussi, l'arène reste sur la première de la liste :
		# elle ne peut pas ne rien montrer.
		var active := ConfigurationPartie.get_active()
		if active != null and not active.resource_path.is_empty():
			sienne = _configurations.find(active.resource_path)
	if sienne >= 0:
		_choix_systeme.selected = sienne
		# ⭐ Et on la RETIENT pour les rebâtiments suivants : c'est ce chemin-là qui a décidé, défaut du jeu compris.
		_configuration_choisie = _configurations[sienne]
		# ⚠️⚠️ ET ON N'ANNONCE PAS LE MODE ICI (correctif du 21 déc. 2026, mesuré). `_appliquer_le_mode` lit la
		# configuration ACTIVE, et À CET INSTANT la configuration choisie n'est pas encore active : c'est
		# `_appliquer_la_configuration_choisie`, plus loin dans `_remplir_l_ecran`, qui la rend active PUIS relit le mode.
		# L'annoncer ici lisait donc la configuration de la PARTIE — mesuré, c'était la classique du jeu — et tout ce qui
		# dépend du mode en souffrait : l'essai se croyait en classique, il se recadrait aux plafonds du jeu, et les
		# quantités revenaient à six et cinq quoi que l'auteur règle. Le mode se lit LÀ OÙ IL EST VRAI, une étape plus
		# loin, et la phrase du mode suit dans la même image.
		return

	# ⭐⭐⭐ LE MODE SUIT LA CONFIGURATION ACTIVE (21 déc. 2026) : on voit donc d'un coup d'œil ce que la PARTIE joue
	# aujourd'hui — et c'est LUI qui recadre les compteurs d'emplacements et leurs plafonds, juste après.
	_appliquer_le_mode()


func _remplir_distances(liste: OptionButton) -> void:
	liste.clear()
	var cles: Array = GameConstants.Distance.keys()
	for cle in cles:
		liste.add_item(str(cle))
		liste.set_item_metadata(liste.item_count - 1, GameConstants.Distance[cle])
	liste.selected = maxi(0, cles.find("CLOSE"))


func _remplir_joueurs() -> void:
	# ⭐⭐⭐⭐⭐ LE ROSTER NOMMÉ PAR LA CONFIGURATION, SINON TOUS LES PERSONNAGES DU SYSTÈME REGARDÉ.
	#
	# ⚠️⚠️ CE QUI SE PASSAIT, ET QUE L'AUTEUR A REMONTÉ LE 7 JANVIER 2027 (« pourquoi dans l'arène la configuration par
	# défaut ne me charge pas tous les personnages d20 disponibles dans Characters ? Je n'ai pas spécifié de dossier de
	# roster, mais il ne charge que le dossier d20_roster malgré tout ») : l'arène lisait `configuration.get_roster()`,
	# qui ne rend JAMAIS vide pour un système connu — il retombe sur `GameState.ROSTERS_PAR_SYSTEME` (« Roster_d20 » /
	# « Roster_d100 »). Le repli « tout le dossier » écrit ici ne pouvait donc PAS se produire, et ses personnages d20
	# rangés ailleurs que dans `Roster_d20` (le dossier d'essai `d20/`, ou tout dossier qu'il crée) restaient invisibles.
	# ⭐ Le repli de `get_roster` est la règle d'un NOUVEAU JEU — elle garde la main sur ce qu'une partie charge —, mais
	# elle n'a pas à décider de ce qu'un OUTIL de mise au point montre : l'arène lit donc le CHAMP écrit par l'auteur
	# (`roster_de_depart`), et rien d'autre.
	#
	# ⭐⭐ ET LE SYSTÈME TRIE, COMME POUR LES MONSTRES (deux règles, et la même logique) :
	#   • un roster NOMMÉ est lu TEL QUEL et sans filtre — la configuration EST le système, c'est sa demande du
	#     15 déc. 2026 (« le fichier de config ne charge pas le roster, j'ai aussi les personnages d20 en d100 ») ;
	#   • sans roster nommé, on liste `Resources/Characters` EN ENTIER, SOUS-DOSSIERS COMPRIS (c'est ce qui fait
	#     apparaître un dossier de travail dès qu'on le crée), et l'on garde les fiches du système regardé.
	# ⚠️ Le CHEMIN parle d'abord (« Roster_d100/… »), la FICHE ensuite (`FicheEntite.systeme`) : les personnages SRPG
	# déclarent le leur (2) et ceux de d100 aussi (1), tandis que ceux de d20 ne l'écrivent pas et prennent le défaut du
	# moteur — c'est ce qui évite de proposer les personnages d'un autre jeu tout en ne cachant pas les siens.
	var configuration := ConfigurationPartie.get_active()
	var nommé := "" if configuration == null else configuration.roster_de_depart.strip_edges()
	var chemins := PackedStringArray()
	if not nommé.is_empty():
		# ⚠️ `roster_de_depart` peut être un CHEMIN complet ou un simple NOM relatif aux personnages : c'est la
		# convention de `lister_rosters`, et on la respecte.
		var dossier := nommé if nommé.begins_with("res://") else "%s/%s" % [DOSSIER_JOUEURS, nommé]
		chemins = _fichiers(dossier)
	else:
		var systeme: int = int(_choix_systeme.get_item_metadata(_choix_systeme.selected))
		for chemin in _fichiers(DOSSIER_JOUEURS):
			if _systeme_de_la_fiche(chemin) == systeme:
				chemins.append(chemin)
	chemins.sort()
	for liste in _choix_joueur:
		var garde: int = maxi(0, liste.selected)
		liste.clear()
		liste.add_item(AUCUN)
		liste.set_item_metadata(0, "")
		for chemin in chemins:
			liste.add_item(_libelle_fiche(chemin))
			liste.set_item_metadata(liste.item_count - 1, chemin)
		liste.selected = clampi(garde, 0, liste.item_count - 1)


## ⭐⭐⭐ LE SYSTÈME D'UNE FICHE DE PERSONNAGE, POUR L'ARÈNE : le CHEMIN d'abord (« Roster_d100/… »), la FICHE ensuite
## (son champ `systeme`, absent des fiches de d20 — il vaut alors le défaut du moteur, D20). C'est le pendant exact de ce
## que `_remplir_monstres` fait avec le chemin, la fiche en plus.
##
## ⚠️ Rend -1 quand rien ne parle : l'appelant écarte alors la fiche du système regardé (contrairement aux monstres, dont
## une fiche non classée SUIT le système regardé). La différence est dans la donnée, pas dans l'intention : un monstre
## n'écrit pas son système, une fiche de personnage l'écrit déjà dès qu'elle vient d'un autre jeu.
func _systeme_de_la_fiche(chemin: String) -> int:
	var du_chemin := _systeme_du_chemin(chemin)
	if du_chemin >= 0:
		return du_chemin
	var fiche: FicheEntite = load(chemin)
	return int(fiche.systeme) if fiche != null else -1


func _remplir_monstres() -> void:
	var systeme: int = int(_choix_systeme.get_item_metadata(_choix_systeme.selected))
	# ⭐⭐⭐ LE DOSSIER DE MONSTRES DE LA CONFIGURATION PASSE EN PREMIER (demande de l'auteur, 15 déc.
	# 2026). Ce champ n'existe QUE pour l'arène : en jeu, une rencontre est une ressource qui nomme
	# elle-même ses créatures, donc aucun dossier n'est jamais lu (voir ConfigurationPartie).
	#
	# ⚠️ Quand il est rempli, on le lit TEL QUEL et sans filtre : la configuration EST le système, il
	# n'y a plus rien à trier. Sinon — le cas de toutes les configurations d'avant — on garde le
	# comportement d'origine, qui range les monstres par le mot porté par leur chemin.
	var du_systeme := PackedStringArray()
	var dossier := ""
	var configuration := ConfigurationPartie.get_active()
	if configuration != null:
		dossier = configuration.dossier_monstres
	if not dossier.is_empty():
		du_systeme = _fichiers(dossier)
	for chemin in (PackedStringArray() if not dossier.is_empty() else _fichiers(DOSSIER_MONSTRES)):
		# Tous les sous-dossiers sont déjà là (voir _fichiers) : ce qui range un monstre dans un
		# système, c'est le mot que porte son CHEMIN, pas son dossier immédiat. Une fiche qui ne
		# nomme aucun système est « non classée » et suit celui qu'on regarde — l'arène est un outil
		# de mise au point, elle ne cache jamais un fichier qu'on vient d'écrire.
		var sien := _systeme_du_chemin(chemin)
		if sien < 0 or sien == systeme:
			du_systeme.append(chemin)
	if du_systeme.is_empty():
		# ⚠️ Le repli ne vaut QUE pour l'ancien chemin : une configuration qui nomme un dossier vide
		# ne doit pas se rabattre sur tout le catalogue, sinon elle ne veut plus rien dire.
		if dossier.is_empty():
			du_systeme = _fichiers(DOSSIER_MONSTRES) # repli : un système sans dossier dédié montre tout
	du_systeme.sort()

	for liste in _choix_monstre:
		var garde: int = liste.selected
		liste.clear()
		liste.add_item(AUCUN)
		liste.set_item_metadata(0, "")
		for chemin in du_systeme:
			liste.add_item(_libelle_fiche(chemin))
			liste.set_item_metadata(liste.item_count - 1, chemin)
		liste.selected = clampi(garde, 0, liste.item_count - 1)


func _remplir_tables() -> void:
	_tables.clear()
	_choix_table.clear()
	# ⭐⭐⭐ LE DOSSIER DE RENCONTRES DE LA CONFIGURATION PASSE EN PREMIER (demande de l'auteur, 15 déc.
	# 2026). Il n'a aucun effet en jeu : c'est l'arène qui a besoin d'une liste, et elle ne doit pas
	# proposer les rencontres d'un autre jeu. Vide, on garde le dossier général — le comportement
	# d'avant.
	var dossier := DOSSIER_RENCONTRES
	var configuration := ConfigurationPartie.get_active()
	if configuration != null and not configuration.dossier_rencontres.is_empty():
		dossier = configuration.dossier_rencontres
	for chemin in _fichiers(dossier):
		var table: TableDonjon = load(chemin)
		if table != null and not table.rencontres_possibles.is_empty():
			_tables.append(table)
			# ⚠️ Le dossier affiché entre parenthèses est nettoyé de son slash final : un dossier
			# écrit « .../d100_ps4/ » donne un chemin avec un double slash, dont `get_file()` est vide.
			_choix_table.add_item("%s  (%s)" % [
				chemin.get_file().get_basename(), _dossier_de(chemin)
			])
	_choix_table.add_item(AUCUN)
	_choix_table.selected = 0
	_remplir_entrees()


## Le NOM du dossier qui porte un chemin, robuste au slash final (voir _libelle_fiche).
func _dossier_de(chemin: String) -> String:
	var dossier := chemin.get_base_dir()
	while dossier.ends_with("/"):
		dossier = dossier.trim_suffix("/")
	return dossier.get_file()


func _remplir_entrees() -> void:
	_choix_entree.clear()
	var index: int = _choix_table.selected
	if index < 0 or index >= _tables.size():
		_choix_entree.add_item(AUCUN)
		_choix_entree.selected = 0
		return
	_choix_entree.add_item("— au hasard —")
	for entree in _tables[index].rencontres_possibles:
		_choix_entree.add_item(_libelle_entree(entree))
	_choix_entree.selected = 0


## ==============================================================================
## 3. LES CHOIX
## ==============================================================================

## ⭐ LE SYSTÈME QUE L'ARÈNE LIT. Tant qu'elle est ouverte, c'est SON sélecteur qui décide : c'est
## lui qui dit comment une fiche se lit (les libellés « CA »/« Déf », les caractéristiques du d100),
## quels monstres sont proposés, et dans quel système se jouera l'essai suivant.
##
## La PARTIE, elle, n'en perd rien : son système est mis de côté en entrant l'arène
## (_systeme_mis_de_cote) et lui est rendu en sortant (_exit_tree). Sans cette reprise, on revenait
## d'un essai en d100 avec un sélecteur en d100… et des fiches affichées en d20 — parce que
## _restituer venait de rendre le sien à la partie. Deux choses distinctes, et c'est la seconde qui
## doit être vraie ici : la partie garde son système, l'OUTIL lit le sien.
func _ecrire_le_systeme_de_l_ecran() -> void:
	_appliquer_la_configuration_choisie()


## ⭐⭐⭐ APPLIQUER LA CONFIGURATION QUE LE SÉLECTEUR MONTRE (demande de l'auteur, 15 déc. 2026).
##
## C'est LE geste qui manquait : poser le SYSTÈME ne suffit pas. Les dossiers de définitions (classes,
## races) viennent de la configuration, et c'est `ConfigurationPartie.appliquer` qui les fait relire
## par `DefinitionsPersonnage` — sans lui, le moteur garde les dossiers du jeu et retombe sur les
## classes construites en code.
##
## ⚠️ `appliquer(false)` : la partie et sa guilde ne sont PAS touchées, aucun roster n'est chargé ici.
## C'est l'arène qui garnit sa propre liste de joueurs, depuis le roster de la configuration.
##
## ⚠️⚠️ `appliquer` fait aussi de cette configuration l'ACTIVE (`active = self`). C'est celle que
## lisent `get_mode_montee` et les autres réglages de partie : l'arène la met donc de côté à l'entrée et
## la rend à la sortie (voir _configuration_mise_de_cote), exactement comme le système de la partie.
func _appliquer_la_configuration_choisie() -> void:
	var index := _choix_systeme.selected
	if index < 0 or index >= _configurations.size():
		return
	var configuration := ConfigurationPartie.charger(_configurations[index])
	if configuration == null:
		return
	configuration.appliquer(false)
	# ⚠️ `appliquer` recopie le système de la configuration dans la partie : c'est ce que faisait
	# l'ancien sélecteur, et les autres listes de l'écran (monstres, fiches) continuent de le lire là.
	_remplir_monstres()
	# ⭐⭐⭐ ET LE MODE APRÈS, PAS AVANT (correctif du 21 déc. 2026) : `_remplir_systemes` l'applique pour l'afficher,
	# mais À CE MOMENT-LÀ la configuration choisie n'est pas encore active — c'est cette fonction-ci qui la rend
	# active. L'écran pouvait donc annoncer le mode d'une AUTRE configuration, et depuis que les sélecteurs MISSION et
	# CARTE s'effacent en classique, ça se voyait : ils restaient cachés sur une arène stratégique fraîche. Le mode se
	# relit donc là où il est vrai. ⚠️ `_appliquer_le_mode` ne rebâtit rien : aucun risque de boucle.
	_appliquer_le_mode()


func _sur_systeme_change(index: int) -> void:
	# Le sélecteur ÉCRIT le système de la partie ET applique la configuration : c'est un outil d'essai,
	# et c'est ainsi qu'on voit la fiche, les monstres et les règles basculer ENSEMBLE.
	# ⚠️ Une partie réelle n'en change jamais, et une configuration ne réécrit aucun fichier.
	if index < 0 or index >= _configurations.size():
		return
	# ⭐⭐⭐ LE CHOIX SE RETIENT ICI (21 déc. 2026) : c'est la seule porte du CHOIX de configuration — le clic, et la
	# reprise d'un essai qui passe par la même. Le widget, lui, ne survit pas aux rebâtiments : voir `_remplir_systemes`.
	_configuration_choisie = _configurations[index]
	# ⚠️⚠️ ON SE SERT DU PARAMÈTRE, ET CE N'EST PAS COSMÉTIQUE : `_appliquer_la_configuration_choisie` lit
	# `_choix_systeme.selected`, jamais l'index reçu. Le widget, lui, met `selected` à jour AVANT d'émettre —
	# mais un appel qui passe l'index sans y toucher ne changeait donc RIEN, et c'est exactement ce qu'a attrapé
	# `test_un_essai_ne_laisse_pas_son_systeme_a_la_partie` : le sélecteur semblait changer de système, et la
	# partie gardait le sien. On synchronise donc la liste sur ce qu'on nous dit d'appliquer.
	if _choix_systeme.selected != index:
		_choix_systeme.selected = index
	_appliquer_la_configuration_choisie()
	# ⭐⭐⭐ ET LE MODE AVEC (21 déc. 2026) : il appartient à la configuration qu'on vient d'appliquer, donc changer de
	# configuration peut changer de mode — et avec lui les plafonds d'emplacements, que les compteurs affichent.
	# ⚠️ ON NE REBÂTIT PAS ICI, VOLONTAIREMENT : cette porte est rejouée par la reprise des choix (voir
	# `restaurer_les_choix`), et rebâtir depuis là ferait tourner l'écran en boucle. La phrase du mode annonce les
	# plafonds, et les rangées en trop ne comptent pas (voir `_joueurs_choisis`).
	_appliquer_le_mode()
	# ⭐⭐ LES JOUEURS SUIVENT : le roster vient de la configuration, donc la liste change avec elle.
	_remplir_joueurs()
	# ⭐⭐ ET LES RENCONTRES AUSSI (correctif du 15 déc. 2026 : « je n'ai que celles du d100 quel que
	# soit le fichier de config choisi ») : leur dossier vient lui aussi de la configuration, et
	# `_remplir_tables` regarnit les entrées dans la foulée. Sans cet appel, changer de configuration
	# laissait la liste des rencontres de la précédente.
	_remplir_tables()


func _sur_table_choisie(_index: int) -> void:
	_remplir_entrees()


## Choisir une rencontre garnit les cinq emplacements : c'est le chemin le plus court.
func _sur_entree_choisie(index: int) -> void:
	var index_table: int = _choix_table.selected
	if index_table < 0 or index_table >= _tables.size():
		return
	var table: TableDonjon = _tables[index_table]
	var groupes: Array = []
	var libelle: String = ""
	if index <= 0:
		# « au hasard » : le tirage de la table, qui compose une rencontre complète
		var tirage: Array[Dictionary] = table.tirer_rencontre(0)
		groupes = tirage
		libelle = "tirage de %s (%d groupe(s))" % [
			_choix_table.get_item_text(index_table), tirage.size()
		]
	else:
		var entree: Dictionary = table.rencontres_possibles[index - 1]
		groupes = entree.get("groupes", [])
		libelle = _libelle_entree(entree)

	_vider_monstres()
	_garnir_monstres(groupes)
	_message.text = "Rencontre chargée : %s" % libelle


func _garnir_monstres(groupes: Array) -> void:
	var slot: int = 0
	for groupe in groupes:
		# ⚠️⚠️ LE PLAFOND EST CELUI DE L'ESSAI (21 déc. 2026), donc celui du MODE : cinq en classique et en tactique,
		# jusqu'à douze en stratégique. Une rencontre qui apporte plus de groupes que d'emplacements en laisse à la
		# porte — et le mode stratégique existe précisément pour qu'elle n'en laisse plus.
		if slot >= _nb_monstres:
			break
		var fiche: FicheEntite = groupe.get("fiche")
		if fiche == null:
			continue
		# Une rencontre du classeur dit à quel système elle appartient par son dossier.
		_suivre_le_systeme_de(fiche.resource_path)
		_choisir_fiche(_choix_monstre[slot], fiche)
		# Une entrée de table donne des bornes (min/max) ; un tirage donne une quantité.
		_quantites[slot].value = int(groupe.get("quantite", groupe.get("min", 1)))
		_choisir_valeur(_distances[slot], int(groupe.get("distance", GameConstants.Distance.CLOSE)))
		slot += 1


func _vider_monstres() -> void:
	for i in range(_choix_monstre.size()):
		_choix_monstre[i].selected = 0
		_quantites[i].value = 1
		_niveaux_monstre[i].value = 1
		_remplir_distances(_distances[i])


## Bascule le sélecteur sur le système de la fiche qu'on vient de charger (une rencontre du
## classeur dit le sien par son chemin, où qu'elle soit rangée). Un chemin muet ne change rien :
## rien n'est plus déroutant qu'un sélecteur qui bouge tout seul.
func _suivre_le_systeme_de(chemin: String) -> void:
	var cible := _systeme_du_chemin(chemin)
	if cible < 0 or int(_choix_systeme.get_item_metadata(_choix_systeme.selected)) == cible:
		return
	_selectionner_valeur(_choix_systeme, cible)
	_remplir_monstres()


## ==============================================================================
## 3 bis. LE MODE, LE NOMBRE D'EMPLACEMENTS, ET LA MISSION (21 déc. 2026)
## ==============================================================================
##
## ⚠️⚠️ CE BLOC REMPLACE LA CASE À COCHER DU 16 DÉCEMBRE, ET IL FAIT PLUS QU'ELLE : la case ne savait dire que
## « tactique ou pas », donc elle ne pouvait rien dire du NOMBRE d'unités — or c'est justement ce que le mode
## stratégique débloque. Le mode vient maintenant de la CONFIGURATION (décision de l'auteur), et l'arène s'y adapte.

## ⚠️ IL Y AVAIT ICI `_plafond_de_l_arene()`, un plafond qui « suivait la carte » : il est SUPPRIMÉ (21 déc. 2026, règle
## de l'auteur : « pas de maxi »). Un plafond, même généreux, finissait toujours par rogner une carte — l'arène ne passe
## au combat que les rangées de son COMPTE. À sa place : `EMPLACEMENTS_SANS_MAXI` pour la borne du widget, et
## `_depart_des_joueurs` / `_depart_des_monstres` pour le point de départ et le minimum.


## ⭐⭐⭐ LE POINT DE DÉPART DE L'ÉQUIPE, QUI EST AUSSI SON MINIMUM (règle de l'auteur, 21 déc. 2026 : « défaut à 6/6 (ou
## selon la carte s'il y en a une), réglage possible, mini à 6/6 ou valeurs de la carte »).
##
## ⚠️⚠️ CE N'EST PLUS UN PLAFOND, ET C'EST TOUT LE CHANGEMENT : c'était lui qui rognait les cartes (l'arène ne passe au
## combat que les rangées de son COMPTE). Un essai à plateau peut désormais demander autant d'unités qu'il veut — voir
## `EMPLACEMENTS_SANS_MAXI` —, et cette valeur-ci n'est que son POINT DE DÉPART, celui que l'auteur verra en ouvrant.
##
## ⭐ LA CARTE COMMANDE, ELLE SEULE SAIT : elle seule connaît le nombre de places qu'elle a peintes, et c'est aussi ce
## qui permet de RETIRER des unités d'une carte (le curseur descend jusqu'à ce qu'elle propose). Sans carte : six.
func _depart_des_joueurs() -> int:
	var de_la_carte := _places_de_la_carte()
	if de_la_carte > 0:
		return de_la_carte
	# ⚠️⚠️ EN CLASSIQUE, LE DÉPART RESTE CELUI DU JEU (six héros, cinq monstres) : ce mode ne se règle pas, et c'est
	# aussi ce que ses rangées doivent porter — les essais de l'arène vérifient ces deux chiffres.
	if GameConstants.les_plafonds_tombent(_le_mode_de_l_essai()):
		return EMPLACEMENTS_SANS_CARTE
	return GameConstants.PLAFOND_DE_LA_TROUPE


## LE POINT DE DÉPART DE MONSTRES : même règle, l'autre camp (la carte d'abord, six en mode à plateau, cinq en
## classique).
func _depart_des_monstres() -> int:
	var de_la_carte := _ennemis_de_la_carte()
	if de_la_carte > 0:
		return de_la_carte
	if GameConstants.les_plafonds_tombent(_le_mode_de_l_essai()):
		return EMPLACEMENTS_SANS_CARTE
	return GameConstants.PLAFOND_DE_MONSTRES


## ⭐⭐⭐ LE MODE QUE CET ESSAI VA JOUER (21 déc. 2026) : celui de la configuration choisie, SAUF quand l'essai joue
## une mission — une mission EST stratégique (sa carte, ses deux camps sans plafond), donc elle impose son mode.
##
## ⚠️⚠️ C'EST LA SEULE CORRECTION QUE L'ARÈNE S'AUTORISE : partout ailleurs elle ne fait que MONTRER le mode de la
## configuration. Un essai de mission en classique n'aurait aucun sens — l'écran d'origine ne connaît pas les missions.
func _le_mode_de_l_essai() -> int:
	# ⭐⭐⭐ UNE MISSION OU UNE CARTE IMPOSE LE STRATÉGIQUE (21 déc. 2026) : une mission EST stratégique, et une carte
	# de niveau aussi — c'est le seul mode qui sait lire un plateau peint et deux camps posés dessus.
	if _une_mission_est_choisie() or _une_carte_est_choisie():
		return GameConstants.ModeDeCombat.STRATEGIQUE
	# ⭐⭐⭐⚠️⚠️ LA CONFIGURATION CHOISIE D'ABORD, L'ACTIVE ENSUITE (correctif du 21 déc. 2026, mesuré). Le mode de
	# l'essai est celui de la configuration que l'arène MONTRE (`_configuration_choisie`, ou celle que la mémoire
	# ramène). Lire l'ACTIVE ne tombait pas au bon moment : `_remplir_l_ecran` demande son mode AVANT d'appliquer la
	# configuration choisie, et l'active était encore celle de la PARTIE — d'où des rangées bâties pour l'autre mode,
	# que les essais de l'arène ont attrapées (« Cinq côté monstres (obtenu 6, attendu 5) »).
	var chemin := _configuration_choisie
	if chemin.is_empty():
		chemin = str(_memoire.get("configuration", ""))
	if not chemin.is_empty():
		var choisie := ConfigurationPartie.charger(chemin)
		if choisie != null:
			return choisie.mode_effectif()
	var configuration := ConfigurationPartie.get_active()
	if configuration == null:
		return GameConstants.mode_de_combat_par_defaut()
	return configuration.mode_effectif()


## Y A-T-IL UNE MISSION DE CHOISIE ? ⚠️ L'entrée 0 du sélecteur est « — aucune — » : c'est elle qui répond non.
func _une_mission_est_choisie() -> bool:
	return _choix_mission != null and _choix_mission.selected > 0


## LE MODE, MONTRÉ ET APPLIQUÉ AUX COMPTEURS : appelé quand la configuration change (voir `_remplir_systemes`) et
## après une reprise. ⭐ Il ne pose RIEN sur la configuration : il lit et il affiche.
##
## ⚠️⚠️ IL NE REBÂTIT PAS L'ÉCRAN, ET C'EST VOULU : c'est `_remplir_l_ecran` qui décide des rangées, et la reprise des
## choix repasse par ici — rebâtir depuis cette porte ferait tourner l'écran en boucle. Les rangées en trop ne gênent
## pas : ce sont `_nb_joueurs` et `_nb_monstres` qui font foi quand on lit les choix (voir `_joueurs_choisis` et
## `_rencontre_choisie`), et la phrase du mode les annonce.
func _appliquer_le_mode() -> void:
	var mode := _le_mode_de_l_essai()
	if _etiquette_mode != null:
		_etiquette_mode.text = _phrase_du_mode(mode)
	# ⭐⭐⭐ EN CLASSIQUE, LA MISSION ET LA CARTE S'EFFACENT (demande de l'auteur, 21 déc. 2026 : « dans l'arène quand on
	# charge une configuration en mode classique on peut masquer les sélecteurs mission et map qui ne servent pas »).
	# L'écran d'origine ne connaît ni plateau peint ni objectif : les proposer promettrait ce que l'essai ne joue pas.
	# ⚠️⚠️ EN TACTIQUE ILS RESTENT, ET C'EST VOULU (« la map peut toujours servir en tactique je suppose ») : une
	# mission s'y joue, et une carte y donne son plateau — et dès qu'on en choisit une, l'essai passe en stratégique,
	# donc les deux sélecteurs se remontrent puisqu'il n'est plus classique.
	var cache := mode == GameConstants.ModeDeCombat.CLASSIQUE
	if _titre_mission != null:
		_titre_mission.visible = not cache
	if _choix_mission != null:
		_choix_mission.visible = not cache
	if _titre_carte != null:
		_titre_carte.visible = not cache
	if _choix_carte != null:
		_choix_carte.visible = not cache
	# ⭐⭐⭐ LES DEUX COMPTEURS NE SE MONTRENT PAS EN CLASSIQUE (21 déc. 2026, demande de l'auteur) : c'est le mode des
	# plafonds du JEU — six héros, cinq monstres —, et il n'y a donc rien à y régler. Dans les deux modes à plateau ils se
	# montrent et montent AUSSI HAUT QU'ON VEUT (règle de l'auteur : « pas de maxi, mini à 6/6 ou valeurs de la carte »).
	#
	# ⚠️⚠️ ET EN CLASSIQUE, LE COMPTE REDESCEND AUX PLAFONDS DU JEU : les rangées en trop — celles d'un essai
	# stratégique qui en comptait douze — restent à l'écran (on ne les retire pas sous le curseur), mais elles ne
	# partent pas au combat. C'est la promesse d'hier, intacte : c'est `_nb_*` qui fait foi quand on lit les choix.
	if _spin_joueurs != null:
		_spin_joueurs.visible = not cache
		_spin_joueurs.min_value = _depart_des_joueurs()
		_spin_joueurs.max_value = EMPLACEMENTS_SANS_MAXI
		_spin_joueurs.set_value_no_signal(_nb_joueurs)
	if _spin_monstres != null:
		_spin_monstres.visible = not cache
		_spin_monstres.min_value = _depart_des_monstres()
		_spin_monstres.max_value = EMPLACEMENTS_SANS_MAXI
		_spin_monstres.set_value_no_signal(_nb_monstres)
	if cache:
		_nb_joueurs = GameConstants.PLAFOND_DE_LA_TROUPE
		_nb_monstres = GameConstants.PLAFOND_DE_MONSTRES
	else:
		# ⭐⭐⭐ LE MINIMUM EST CELUI DU MODE (règle de l'auteur) : six et six, ou ce que la carte peint. On ne descend pas
		# plus bas — c'est le sens du « mini à 6/6 » —, et il n'y a PAS de maximum.
		# ⚠️ On ne REBÂTIT pas ici (voir l'avertissement plus haut) : si ce relèvement ajoute des emplacements, leurs
		# rangées apparaîtront au prochain rebâtiment — le compte, lui, ne bouge plus.
		_nb_joueurs = clampi(_nb_joueurs, _depart_des_joueurs(), EMPLACEMENTS_SANS_MAXI)
		_nb_monstres = clampi(_nb_monstres, _depart_des_monstres(), EMPLACEMENTS_SANS_MAXI)


## LA PHRASE DU MODE, telle qu'on la lit en ouvrant l'arène : ce qu'on va jouer, et ce que ça autorise.
## ⚠️ LES CHIFFRES VIENNENT DES CONSTANTES DU JEU, jamais d'un « 5 » écrit ici : le jour où l'auteur les change, la
## phrase suit toute seule.
func _phrase_du_mode(mode: int) -> String:
	if _une_carte_est_choisie():
		return "Mode %s — la carte de niveau décide : %d place(s) pour l'équipe, %d ennemi(s) sur le plateau." % [
			GameConstants.nom_du_mode(mode), _places_de_la_carte(), _ennemis_de_la_carte()
		]
	if _une_mission_est_choisie():
		return "Mode %s — imposé par la mission, qui apporte sa carte, ses deux camps et son objectif." % (
			GameConstants.nom_du_mode(mode)
		)
	if GameConstants.les_plafonds_tombent(mode):
		return "Mode %s : les quantités se règlent librement (départ à %d par camp, sans maximum)." % [
			GameConstants.nom_du_mode(mode), _depart_des_joueurs()
		]
	return "Mode %s : %d monstres et %d héros au plus, sans réglage possible." % [
		GameConstants.nom_du_mode(mode),
		GameConstants.PLAFOND_DE_MONSTRES,
		GameConstants.PLAFOND_DE_LA_TROUPE,
	]


## ⭐⭐⭐ LE NOMBRE D'EMPLACEMENTS A CHANGÉ (21 déc. 2026) : les rangées se rebâtissent, parce que ce sont des NŒUDS —
## on ne les ajoute pas après coup. On retient d'abord l'état de l'arène (`memoriser_les_choix`), puis on rebâtit, et
## la reprise repose tout le reste : les fiches choisies, les niveaux, les modèles préparés.
func _sur_nombre_change(_valeur: float) -> void:
	if _spin_joueurs == null or _spin_monstres == null:
		return
	_nb_joueurs = int(_spin_joueurs.value)
	_nb_monstres = int(_spin_monstres.value)
	memoriser_les_choix()
	_tout_rebatir()


## LA MISSION CHOISIE CHANGE TOUT L'ESSAI (21 déc. 2026) : elle impose le mode stratégique, donc les plafonds — c'est
## pour ça qu'on rebâtit, comme pour le nombre d'emplacements.
##
## ⭐⭐⭐ ET ELLE AMÈNE SA CARTE, QUI DEVIENT LA CARTE CHOISIE (21 déc. 2026, défaut signalé par l'auteur : « quand je
## sélectionne une mission par rapport à la carte directement, elle ne charge rien — ni la carte, ni les slots
## d'unités »).
##
## ⚠️⚠️ CE N'ÉTAIT PAS UNE MISSION VIDE, C'ÉTAIT LA FORME MÊME D'UNE MISSION : `mission_01.tres` ne porte que son
## identité, sa description et `carte_de_niveau` — le chemin de la carte. TOUT LE RESTE VIT DANS LA CARTE : ses unités
## peintes, ses zones de déploiement, ses ennemis, son plateau. Une mission n'a donc rien à pré-remplir elle-même, et
## l'écran avait l'air vide parce qu'il ne lisait pas ce chemin.
##
## ⭐ ON POSE DONC CETTE CARTE COMME SI L'AUTEUR L'AVAIT CHOISIE LUI-MÊME dans la liste CARTE : c'est le même chemin de
## code (`_poser_la_carte`), donc exactement les mêmes conséquences — les compteurs suivent ses places et ses ennemis,
## ses deux camps se pré-remplissent, et son plateau est celui qu'il a peint. AUCUN code parallèle, et rien à
## comprendre deux fois le jour où la carte change.
##
## ⚠️⚠️ ET ON REMÉMORISE DERRIÈRE (mesuré : sans cela, LE CHOIX NE PREND PAS). `_tout_rebatir()` refait l'écran, et
## `_remplir_l_ecran` repose alors la carte DEPUIS LA MÉMOIRE (`restaurer_les_choix`, qui appelle `_poser_la_carte`).
## La mémoire ayant été écrite AVANT qu'on ne pose la carte de la mission, elle disait encore « aucune carte » : le
## rebâtiment remettait donc la carte choisie à VIDE, et l'auteur voyait toujours ses rangées vides — c'est le premier
## essai de ce correctif, et il a montré exactement cela. La seconde reprise de mémoire est ce qui rend le choix
## durable, et c'est aussi la bonne façon de le dire : l'arène RETIENT la carte qu'elle montre.
##
## ⚠️ UNE MISSION SANS CARTE NE TOUCHE À RIEN : la mission joue alors ses propres unités (voir `FicheMission.unites`)
## et l'arène reste telle qu'elle était réglée à la main.
func _sur_mission_change(_index: int) -> void:
	memoriser_les_choix()
	var sa_carte := _la_carte_de_la_mission_choisie()
	if not sa_carte.is_empty():
		_carte_a_preter = true
		_poser_la_carte(sa_carte)
		# ⭐ APRÈS la pose, et pas avant : `_poser_la_carte` applique le mode au passage, et les deux comptes doivent
		# être ceux de la carte au moment où l'écran se rebâtit.
		_nb_joueurs = _places_de_la_carte()
		_nb_monstres = _ennemis_de_la_carte()
		# ⭐⭐ ET LA MÉMOIRE SUIT, sinon le rebâtiment repose la carte d'avant (voir le long commentaire ci-dessus).
		memoriser_les_choix()
	_tout_rebatir()


## ⭐⭐⭐ L'ÉCRAN REBÂTI DE ZÉRO (21 déc. 2026) : on libère les enfants, on oublie les listes, et `_remplir_l_ecran`
## refait tout dans l'ordre.
##
## ⚠️⚠️ ELLE A PERDU SON DÉCLENCHEUR LE MÊME JOUR : c'étaient les deux compteurs, et ils sont partis. On la garde parce
## que la MISSION et la CARTE rebâtissent par le même chemin (`_sur_mission_change`, `_sur_carte_change`), et parce que
## c'est le seul endroit qui sache refaire l'écran de zéro.
func _tout_rebatir() -> void:
	for enfant in get_children():
		remove_child(enfant)
		enfant.queue_free()
	_choix_joueur.clear()
	_choix_monstre.clear()
	_quantites.clear()
	_distances.clear()
	_niveaux_joueur.clear()
	_niveaux_monstre.clear()
	_remplir_l_ecran()


## ⭐⭐⭐ TOUT CE QUE L'ÉCRAN FAIT EN S'OUVRANT, DANS L'ORDRE (21 déc. 2026) : c'est aussi ce qui se rejoue quand on
## rebâtit (voir `_tout_rebatir`) — une seule suite de gestes, donc un seul endroit à corriger.
##
## ⚠️⚠️ LES RANGÉES SE POSENT ICI, AVANT DE BÂTIR : ce sont des NŒUDS de l'écran, elles ne peuvent pas venir après coup.
## Elles valent le PLAFOND DU MODE, toujours — les deux compteurs qui les réglaient sont partis (demande de l'auteur :
## « on peut simplement mettre "aucun" comme avant »), et une rangée laissée sur « — aucun — » ne compte pas, donc le
## plafond est un maximum, jamais une obligation (voir `_joueurs_choisis` / `_rencontre_choisie`).
func _remplir_l_ecran() -> void:
	# ⭐⭐⭐ ZÉRO VEUT DIRE « LE DÉFAUT DU MODE » (21 déc. 2026, revenu avec les compteurs) : une arène fraîche part donc
	# des plafonds du mode — six et cinq en classique et en tactique, ce que la carte peint en stratégique —, et une
	# arène qui REVIENT D'UN ESSAI garde les nombres que l'auteur avait réglés (ils voyagent avec la mémoire, voir
	# `memoriser_les_choix`). ⚠️ Le clic sur un compteur, lui, repose les deux valeurs avant de rebâtir.
	if _nb_joueurs <= 0:
		_nb_joueurs = _depart_des_joueurs()
	if _nb_monstres <= 0:
		_nb_monstres = _depart_des_monstres()
	# ⚠️ Une mémoire d'une version antérieure peut porter n'importe quoi : le compte reste sous la borne du widget.
	# ⚠️⚠️ LE MINIMUM, LUI, SE VÉRIFIE PLUS LOIN (dans `_appliquer_le_mode`), QUAND LE MODE EST CONNU : ici, la
	# configuration n'est pas encore appliquée, et le classique a ses propres plafonds (six et cinq), plus bas que le
	# minimum des modes à plateau.
	_nb_joueurs = clampi(_nb_joueurs, 1, EMPLACEMENTS_SANS_MAXI)
	_nb_monstres = clampi(_nb_monstres, 1, EMPLACEMENTS_SANS_MAXI)
	_construire_interface()
	# ⭐⭐⭐ ON GARNIT LES LISTES EN SOURDINE (correctif du 21 déc. 2026, mesuré). GARNIR UNE LISTE D'OPTIONS ÉMET
	# `item_selected` : la première entrée ajoutée à une liste vide sélectionne l'entrée 0, et Godot l'annonce. Or ces
	# listes sont regarnies ICI, à chaque rebâtiment, DANS `_remplir_l_ecran` — chaque population rappelait donc son
	# gestionnaire (`_sur_carte_change`, `_sur_mission_change`), qui REBÂTIT l'écran et remet les comptes à zéro : c'est
	# ce qui ramenait les quantités à six et cinq à chaque réglage, quoi qu'on fasse par ailleurs.
	#
	# ⚠️⚠️ L'AUTEUR SEUL DÉCLENCHE UN CHANGEMENT : on garnit donc en sourdine, et on rend la parole APRÈS `_remplir_missions`
	# — donc AVANT `restaurer_les_choix`, qui a besoin des signaux pour passer par la même porte que le clic.
	_bloquer_les_signaux_des_listes(true)
	_remplir_systemes()
	# ⭐⭐⭐ LA LISTE DES CARTES AVANT TOUT CE QUI EN DÉPEND (21 déc. 2026) : c'est elle qui porte la carte choisie,
	# donc les plafonds, les listes et le pré-remplissage qui s'ensuivent.
	_remplir_cartes()
	# ⭐⭐⭐ LA CONFIGURATION S'APPLIQUE AVANT QUE LES LISTES NE SE GARNISSENT (15 déc. 2026). La liste des
	# joueurs lit le roster de la configuration ACTIVE : garnie avant, elle lit encore celle de la partie.
	_appliquer_la_configuration_choisie()
	_remplir_joueurs()
	_remplir_tables()
	_remplir_monstres()
	_remplir_missions()
	_bloquer_les_signaux_des_listes(false)
	# ⭐⭐⭐ LA REPRISE VIENT EN DERNIER, ET C'EST ELLE QUI COMMANDE : elle repose les choix de l'auteur sur
	# des listes DÉJÀ GARNIES. ⚠️⚠️ Ne rien regarnir après elle : `_remplir_*` VIDE sa liste avant de la
	# remplir, donc un appel tardif efface ce que la reprise vient de reposer — c'est exactement le bug du
	# 15 déc. 2026 (« mes choix précédents ne reviennent pas »), causé par un `_remplir_joueurs()` déplacé
	# après cette ligne.
	if restaurer_les_choix():
		_message.text = "Vos choix du dernier essai sont repris — changez ce que vous voulez, puis lancez."
	else:
		_message.text = "Choisissez les deux camps, puis lancez : le combat s'ouvre et vous reviendrez ici."
	# ⭐⭐⭐ …SAUF QUAND LA CARTE VIENT D'ÊTRE CHOISIE (21 déc. 2026) : elle passe alors par-dessus la reprise, une
	# seule fois, parce que c'est ELLE que l'auteur vient de désigner (voir `_carte_a_preter`). C'est le seul cas où
	# quelque chose suit la reprise, et il est nommé.
	if _carte_a_preter:
		_carte_a_preter = false
		_preter_la_carte()
	# ⭐ Et la configuration FINALE, celle que la reprise a pu changer : c'est elle qui décide dans quel
	# système l'arène lit ses fiches (voir _ecrire_le_systeme_de_l_ecran).
	_ecrire_le_systeme_de_l_ecran()


## ⭐⭐⭐ LA PAROLE EST COUPÉE AUX LISTES PENDANT QU'ON LES GARNIT (21 déc. 2026) : voir le long commentaire de
## `_remplir_l_ecran`. ⚠️ Les deux listes de CAMP sont des TABLEAUX (`_choix_joueur`, `_choix_monstre`) : on les suit
## une à une, et une liste absente est simplement ignorée — l'arène se construit parfois sans l'une d'elles.
func _bloquer_les_signaux_des_listes(bloquer: bool) -> void:
	var listes: Array = [_choix_systeme, _choix_carte, _choix_mission, _choix_table, _choix_entree]
	listes.append_array(_choix_joueur)
	listes.append_array(_choix_monstre)
	for liste in listes:
		var boite := liste as Object
		if boite != null:
			boite.set_block_signals(bloquer)


## ==============================================================================
## LES MISSIONS (21 déc. 2026)
## ==============================================================================

## ⭐⭐⭐ LES MISSIONS TROUVÉES DANS `DOSSIER_MISSIONS`, récursivement comme partout ailleurs dans cet écran : chacune
## est proposée par son NOM, et c'est son CHEMIN qui voyage (dans la mémoire, comme pour les configurations — deux
## missions homonymes ne se confondent donc jamais).
##
## ⚠️⚠️ UN DOSSIER ABSENT N'EST PAS UNE ERREUR : l'auteur n'a pas encore déposé de mission, et l'arène doit s'ouvrir
## normalement, avec « — aucune — » et rien d'autre. C'est tout l'objet de `GameConstants.fichiers_de`.
func _remplir_missions() -> void:
	if _choix_mission == null:
		return
	_choix_mission.clear()
	_choix_mission.add_item(AUCUN)
	_choix_mission.set_item_metadata(0, "")
	_missions = GameConstants.fichiers_de(DOSSIER_MISSIONS)
	for chemin in _missions:
		var mission := _charger_mission(chemin)
		if mission == null:
			continue
		var libelle := mission.nom
		if libelle.is_empty():
			libelle = mission.id
		if libelle.is_empty():
			libelle = chemin.get_file().get_basename()
		_choix_mission.add_item(libelle)
		_choix_mission.set_item_metadata(_choix_mission.item_count - 1, chemin)
	_choix_mission.selected = 0


## LA MISSION D'UN CHEMIN, ou null : c'est le SEUL endroit qui la charge, donc le seul qui sache qu'un chemin vide
## vaut « aucune mission ». ⚠️ Un fichier qui n'est pas une mission est IGNORÉ plutôt que de faire tomber l'écran :
## le dossier peut très bien contenir autre chose un jour.
func _charger_mission(chemin: String) -> FicheMission:
	if chemin.is_empty():
		return null
	var ressource := load(chemin)
	if ressource is FicheMission:
		return ressource as FicheMission
	return null


## LA MISSION QUE L'ESSAI VA JOUER, ou null.
func _la_mission_choisie() -> FicheMission:
	return _charger_mission(_chemin_de_la_mission_choisie())


## ⭐⭐⭐ LA CARTE QUE LA MISSION CHOISIE AMÈNE (21 déc. 2026), ou une chaîne vide quand elle n'en apporte aucune (ou
## qu'aucune mission n'est choisie). C'est le cœur du défaut signalé par l'auteur — « quand je sélectionne une mission
## par rapport à la carte directement, elle ne charge rien (ni la carte, ni les slots d'unités) » : sa mission ne porte
## QUE ce chemin, et tout le reste de son monde (unités peintes, zones, ennemis, plateau) vit dans la carte.
##
## ⚠️ ELLE PASSE PAR `_la_mission_choisie`, donc par le MÊME chargement que l'essai : une carte absente ou un fichier
## qui n'est pas une mission rend une chaîne vide, et l'écran ne bouge pas.
func _la_carte_de_la_mission_choisie() -> String:
	var mission := _la_mission_choisie()
	if mission == null:
		return ""
	return mission.carte_de_niveau


## LE CHEMIN DE LA MISSION CHOISIE, ou une chaîne vide : c'est ce que la mémoire de l'arène retient, et ce que
## `_poser_la_mission` repose au retour d'un essai.
func _chemin_de_la_mission_choisie() -> String:
	if _choix_mission == null or _choix_mission.selected < 0:
		return ""
	return str(_choix_mission.get_item_metadata(_choix_mission.selected))


## REPOSE UNE MISSION PAR SON CHEMIN, SANS émettre `item_selected` — Godot ne l'émet pas quand c'est le CODE qui
## écrit `selected`, et c'est très bien ici : une reprise ne doit pas déclencher un rebâtiment.
## ⚠️ Un chemin qui n'est plus dans la liste (mission supprimée depuis le dernier essai) retombe sur « aucune »,
## plutôt que de laisser l'arène muette sur ce qu'elle s'apprête à jouer.
func _poser_la_mission(chemin: String) -> void:
	if _choix_mission == null:
		return
	for i in range(_choix_mission.item_count):
		if str(_choix_mission.get_item_metadata(i)) == chemin:
			_choix_mission.selected = i
			_appliquer_le_mode()
			return
	_choix_mission.selected = 0
	_appliquer_le_mode()


## ==============================================================================
## LES CARTES DE NIVEAU (21 déc. 2026)
## ==============================================================================
##
## ⭐⭐⭐ UNE CARTE EST UNE SCÈNE PEINTE (`Scenes/Maps/Strategiques/*.tscn`), et `CarteStrategique` la lit pour en
## faire une `FicheMission` : son plateau, ses places, ses ennemis. L'arène s'en sert pour deux choses, et RIEN
## d'autre : ce que la carte apporte PRÉ-REMPLIT les rangées, et ce qu'elle peint DÉCIDE du nombre d'emplacements.

## Y A-T-IL UNE CARTE DE CHOISIE ?
## ⚠️⚠️ ELLE RÉPOND SUR LE CHEMIN RETENU, PAS SUR LA LISTE : c'est ce qui la rend vraie pendant une reconstruction
## d'écran, quand la liste vient d'être démontée et que la sélection n'est pas encore reposée (voir `_carte_choisie`).
func _une_carte_est_choisie() -> bool:
	return not _carte_choisie.is_empty()


## LE CHEMIN DE LA CARTE CHOISIE (vide quand il n'y en a pas) : c'est lui que la mémoire de l'arène retient.
func _chemin_de_la_carte_choisie() -> String:
	return _carte_choisie


## ⭐⭐⭐ LA MISSION QUE LA CARTE CHOISIE PORTE, ou nulle. ⚠️ On la relit quand la CARTE change (voir le cache plus
## haut) : les plafonds, les listes et le pré-remplissage l'appellent chacun, et une instanciation par appel serait
## payée à chaque reconstruction d'écran.
func _la_mission_de_la_carte() -> FicheMission:
	var chemin := _chemin_de_la_carte_choisie()
	if chemin.is_empty():
		_carte_lue = ""
		_mission_de_la_carte = null
		return null
	if chemin != _carte_lue or _mission_de_la_carte == null:
		_carte_lue = chemin
		_mission_de_la_carte = CarteStrategique.charger(chemin)
	return _mission_de_la_carte


## ⭐⭐⭐ COMBIEN DE PLACES LA CARTE DESSINE POUR LE JOUEUR, ou 0 quand il n'y a pas de carte — ou qu'elle n'en peint
## aucune : une carte qui ne dit rien laisse la main au mode plutôt que de ramener l'essai à zéro emplacement.
##
## ⚠️⚠️ C'EST LE NOMBRE DE SES SLOTS — « trois slots, trois places » (mots de l'auteur) —, ET NON LA TAILLE DE SA ZONE
## (corrigé le 21 déc. 2026) : une zone compte des CASES (trente-six chez lui), et l'arène aurait offert autant de
## rangées. Le nombre de rangées, c'est le nombre de gens qu'on peut aligner, exactement comme à droite c'est le nombre
## de groupes (`_ennemis_de_la_carte`).
func _places_de_la_carte() -> int:
	var mission := _la_mission_de_la_carte()
	if mission == null:
		return 0
	return mission.cases_de_la_troupe.size()


## COMBIEN D'ENNEMIS LA CARTE A POSÉS, ou 0 : même règle, et c'est ce compte que les rangées d'en face suivent.
func _ennemis_de_la_carte() -> int:
	var mission := _la_mission_de_la_carte()
	if mission == null:
		return 0
	return mission.ennemis.size()


## ⭐⭐⭐ LES CARTES TROUVÉES DANS LE DOSSIER DES CARTES DE NIVEAU : chacune est proposée par le NOM de sa scène, et
## c'est son CHEMIN qui voyage (dans la mémoire, comme les missions) — deux cartes homonymes rangées dans deux
## dossiers ne se confondent donc jamais.
##
## ⚠️⚠️ ON NE LIT PAS LA CARTE ICI : lister ne doit rien charger, sinon une carte lourde ou cassée ferait attendre
## l'ouverture de l'arène. Ce qu'elle contient est lu au moment de s'en servir.
func _remplir_cartes() -> void:
	if _choix_carte == null:
		return
	_choix_carte.clear()
	_choix_carte.add_item(AUCUN)
	_choix_carte.set_item_metadata(0, "")
	_cartes = CarteStrategique.cartes_disponibles()
	for chemin in _cartes:
		_choix_carte.add_item(chemin.get_file().get_basename())
		_choix_carte.set_item_metadata(_choix_carte.item_count - 1, chemin)
	# ⚠️ ET ON REPOSE LA CARTE RETENUE (voir `_carte_choisie`) : sans cette boucle, un changement d'emplacement
	# ramènerait l'arène sur « aucune carte », avec les plafonds du mode — alors que l'auteur n'a rien changé.
	for i in range(_choix_carte.item_count):
		if str(_choix_carte.get_item_metadata(i)) == _carte_choisie:
			_choix_carte.selected = i
			return
	_choix_carte.selected = 0


## LA CARTE CHOISIE CHANGE TOUT L'ESSAI : elle impose le mode, elle décide du NOMBRE d'emplacements, et elle
## pré-remplit les deux camps. On rebâtit donc l'écran, comme pour le nombre d'emplacements ou pour une mission.
##
## ⭐⭐ LES DEUX COMPTES SUIVENT LA CARTE (c'est la demande de l'auteur), et zéro veut dire « le défaut du mode » quand
## elle n'a rien à dire (voir `_remplir_l_ecran`) — c'est la même convention que partout ailleurs ici.
func _sur_carte_change(index: int) -> void:
	# ⚠️⚠️ LE CHEMIN SE LIT ICI, ET TOUT DE SUITE : c'est le seul moment où la sélection est fraîche, et c'est lui qui
	# survivra au rebâtiment (voir `_carte_choisie`).
	_carte_choisie = ""
	if _choix_carte != null and index >= 0:
		_carte_choisie = str(_choix_carte.get_item_metadata(index))
	_carte_a_preter = not _carte_choisie.is_empty()
	memoriser_les_choix()
	_nb_joueurs = _places_de_la_carte()
	_nb_monstres = _ennemis_de_la_carte()
	_tout_rebatir()


## REPOSE UNE CARTE PAR SON CHEMIN, sans émettre `item_selected` (même raison que la mission : une reprise ne rebâtit
## pas l'écran). ⚠️ Un chemin disparu retombe sur « aucune », et l'arène dit toujours ce qu'elle va jouer.
func _poser_la_carte(chemin: String) -> void:
	_carte_choisie = chemin
	if _choix_carte == null:
		return
	for i in range(_choix_carte.item_count):
		if str(_choix_carte.get_item_metadata(i)) == chemin:
			_choix_carte.selected = i
			_appliquer_le_mode()
			return
	_choix_carte.selected = 0
	_appliquer_le_mode()


## ⭐⭐⭐ PRÉ-REMPLIR LES RANGÉES AVEC CE QUE LA CARTE APPORTE : ses ennemis à droite, les unités qu'elle prête à
## gauche. Demandé par l'auteur : « ça offre quand même en débug la possibilité de retirer/modifier des unités sur une
## map déjà construite pour tester ».
##
## ⚠️⚠️ C'EST UN PRÉ-REMPLISSAGE, PAS UNE DÉCISION : ce sont les RANGÉES qui partent au combat (voir
## `preparer_l_essai`), donc tout ce qui est posé ici peut être retiré, remplacé, monté de niveau.
##
## ⚠️ ELLE PASSE AVANT `restaurer_les_choix` : la reprise du dernier essai commande, sinon les choix de l'auteur
## seraient écrasés par la carte à chaque retour de combat (voir `_remplir_l_ecran`).
##
## ⚠️ Un chemin absent de la liste y est AJOUTÉ par `_choisir_chemin` — c'est la règle de l'arène, qui ne cache jamais
## un fichier qu'on lui désigne, et c'est elle qui fait qu'une carte d100 se pré-remplit même en configuration d20.
func _preter_la_carte() -> void:
	var mission := _la_mission_de_la_carte()
	if mission == null:
		return
	for i in range(mini(_choix_monstre.size(), mission.ennemis.size())):
		_choisir_chemin(_choix_monstre[i], str(mission.ennemis[i].get("chemin", "")))
		if i < _quantites.size():
			_quantites[i].value = 1.0
		# ⭐⭐⭐ LE NIVEAU DE LA CARTE ARRIVE AUSSI DANS LA RANGÉE (21 déc. 2026, règle de l'auteur : « la valeur de
		# l'inspecteur doit être le DÉFAUT pour la map quand elle charge pour la première fois dans l'arène ou si on
		# l'utilise en jeu normal »).
		#
		# ⚠️⚠️ ON NE RECOPIAIT QUE LE CHEMIN, donc toute carte s'ouvrait sur « Niv 1 » — ce n'était pas faux tant que
		# les cartes portaient un niveau, mais ça rendait le défaut de la carte invisible, et c'est justement lui que
		# l'auteur doit voir arriver pour pouvoir le surcharger.
		# ⚠️ Le niveau se lit SUR LA FICHE de l'ennemi (`FicheEntite.level`), parce que c'est ce que le jeu monte ;
		# une entrée sans fiche chargée ne dit rien, et la rangée garde alors son 1 — jamais d'erreur pour autant.
		if i < _niveaux_monstre.size():
			var fiche_de_la_carte: FicheEntite = mission.ennemis[i].get("fiche")
			if fiche_de_la_carte != null:
				_niveaux_monstre[i].value = maxi(1, fiche_de_la_carte.level)
		# ⭐⭐⭐⭐⭐ ET LA COULEUR DE LA CARTE ARRIVE DANS LA RANGÉE (22 déc. 2026, même règle que le niveau juste
		# au-dessus) : elle vit sur l'unité de la carte (`UniteStrategique.palette`), et l'arène ne recopiait que le CHEMIN
		# de son modèle — la couleur se perdait donc là, et nulle part ailleurs. Voir `_fiche_preparee`, qui l'écrit sur
		# la COPIE que l'essai engagera.
		_palette_des_rangees[_cle_de_la_ligne(_choix_monstre[i])] = {
			"chemin": str(mission.ennemis[i].get("chemin", "")),
			"palette": FicheMission.palette_de_l_entree(mission.ennemis[i]),
		}
	for i in range(mini(_choix_joueur.size(), mission.unites.size())):
		_choisir_chemin(_choix_joueur[i], str(mission.unites[i].get("chemin", "")))
		# ⭐⭐⭐⭐⭐ LA COULEUR AUSSI, DU CÔTÉ DU JOUEUR (22 déc. 2026) : une carte peut prêter une troupe colorée, et la
		# règle est exactement la même que pour les monstres (voir plus haut et `_fiche_preparee`).
		_palette_des_rangees[_cle_de_la_ligne(_choix_joueur[i])] = {
			"chemin": str(mission.unites[i].get("chemin", "")),
			"palette": FicheMission.palette_de_l_entree(mission.unites[i]),
		}


## ==============================================================================
## 4. LE LANCEMENT
## ==============================================================================

## La moitié vérifiable du lancement : elle prépare l'équipe d'essai et le système de règles,
## sans changer de scène (c'est GameState.lancer_combat qui s'en charge, juste après).
func preparer_l_essai() -> bool:
	# ⭐⭐⭐⭐⭐ LA MÉMOIRE S'ÉCRIT ICI, ET AVANT TOUT LE RESTE (22 déc. 2026). L'écran se rebâtit pendant le
	# lancement — c'est même tout son travail — et la sortie qui suit (`_exit_tree`) le voyait alors VIDE :
	# elle retenait `carte = ""` et des rangées vides, donc le retour ne pouvait plus rien reposer.
	# ⚠️⚠️ MESURÉ, et c'est ce qui a mis sur la piste : quand la carte vient du WIDGET (le geste de l'auteur),
	# la mémoire portait `monstres = ["", "", "", "", "", ""]` alors que l'écran affichait un `Warrior.tres` —
	# et le retour rendait « carte vide, rangées vides, qté 1, Niv 1, sauf la configuration », mot pour mot le
	# symptôme signalé. Par la porte silencieuse (`_poser_la_carte`), la sortie tombait sur un écran plein et
	# tout allait bien : d'où un défaut qui ne se voyait QUE sur le chemin de l'auteur.
	# Ici, l'écran est encore exactement ce que l'auteur vient de régler : c'est le seul instant où la
	# mémoire peut dire la vérité.
	memoriser_les_choix()
	var mission := _la_mission_choisie()
	var joueurs := _joueurs_choisis()
	if joueurs.is_empty():
		_message.text = "Choisissez au moins un personnage (colonne de gauche)."
		return false
	# ⚠️⚠️ QUAND UNE MISSION EST CHOISIE, LES MONSTRES VIENNENT D'ELLE (21 déc. 2026) : elle apporte ses groupes d'en
	# face, donc exiger ici des emplacements garnis obligerait à remplir des cases qui ne serviraient à rien —
	# et empêcherait d'essayer une mission à moins de cinq groupes, ce qui est justement l'intérêt du mode.
	# ⚠️ LA TROUPE, ELLE, RESTE OBLIGATOIRE : `GameState.lancer_combat` refuse un combat sans équipe active, et c'est
	# une règle du jeu, pas une règle de l'arène.
	var rencontre := _rencontre_choisie()
	# ⭐⭐⭐ UNE CARTE CHOISIE APPORTE LE PLATEAU (21 déc. 2026) : sa mission donne le terrain et les PLACES de la
	# troupe (la pré-disposition peinte par l'auteur), mais SES DEUX CAMPS VIENNENT DES RANGÉES — l'auteur peut donc
	# retirer ou modifier ce que la carte prévoyait, et c'est ce qu'il voit dans l'arène qui se bat.
	#
	# ⚠️⚠️ ON PREND UNE COPIE (`duplicate`) ET NON LA CARTE EN CACHE : les camps remplacés ici ne doivent pas devenir
	# ceux que les plafonds reliront au retour du combat.
	# ⚠️ ET LES UNITÉS PRÊTÉES PAR LA CARTE S'EFFACENT : elles ont été pré-remplies dans les rangées du joueur (voir
	# `_preter_la_carte`), elles sont donc de la troupe pour cet essai — les garder aussi en unités de mission les
	# ferait naître deux fois.
	# ⭐⭐⭐ UNE CARTE CHOISIE COMMANDE, MÊME QUAND ELLE APPORTE SA MISSION (21 déc. 2026, bug de l'auteur : « changer
	# le niveau d'un ennemi ne change plus rien […] le combat ignore la rangée »).
	#
	# ⚠️⚠️ LA CONDITION DISAIT `mission == null`, ET C'ÉTAIT TOUT LE BUG : une carte choisie fournit justement sa
	# mission (voir `_la_mission_choisie`), donc cette branche ne s'exécutait JAMAIS — les ennemis de la CARTE
	# partaient au combat, avec leurs niveaux, pendant que les rangées n'avaient aucun chemin jusqu'au plateau. Le
	# commentaire juste au-dessus annonçait pourtant le contraire depuis le premier jour : c'est le code qui avait
	# tort, pas l'intention.
	#
	# ⚠️ Le niveau de la rangée voyage DANS LA FICHE : `_rencontre_choisie` engage la fiche PRÉPARÉE, déjà montée au
	# niveau demandé (voir `_fiche_preparee`). Remplacer `ennemis` par `rencontre` suffit donc à faire gagner la
	# rangée — la fiche, la quantité et la case peinte comprises.
	if _une_carte_est_choisie():
		var de_la_carte := _la_mission_de_la_carte()
		if de_la_carte != null:
			mission = de_la_carte.duplicate(true) as FicheMission
			mission.ennemis = rencontre
			mission.unites = [] as Array[Dictionary]
	if mission == null and rencontre.is_empty():
		_message.text = "Choisissez au moins un monstre (colonne de droite)."
		return false
	if GameState.equipes.size() >= GameConstants.MAX_EQUIPES:
		_message.text = "Trop d'équipes en jeu : terminez d'abord un essai en cours."
		return false

	GameState.systeme_de_regles = int(
		_choix_systeme.get_item_metadata(_choix_systeme.selected)
	) as GameConstants.SystemeRegles
	# ⭐⭐⭐ LA MISSION SE POSE AVANT LE LANCEMENT (21 déc. 2026) : c'est l'écran du plateau qui la lit (`mission`), et
	# c'est le seul chemin par lequel une mission entre en jeu — l'arène remplace donc bien l'écran de ville pour
	# l'essayer. ⚠️ Un essai ordinaire EFFACE celle d'un essai précédent : sans cette ligne, l'essai suivant
	# rejouerait la mission précédente sans le dire.
	GameState.mission_en_cours = mission
	_mettre_de_cote()
	var equipe := GameState.creer_equipe("Essai (mise au point)")
	_equipe_d_essai = equipe
	for fiche in joueurs:
		GameState.ajouter_membre(equipe, fiche)
	GameState.definir_equipe_active(equipe)
	GameState.rencontre_en_cours = rencontre
	return true


func _lancer() -> void:
	if not preparer_l_essai():
		return
	GameState.lancer_combat(_rencontre_choisie(), GameConstants.DEBUG_COMBAT, null, false, true)


func _joueurs_choisis() -> Array[FicheEntite]:
	var choisis: Array[FicheEntite] = []
	# ⚠️⚠️ SEULES LES RANGÉES DU COMPTE COMPTENT (21 déc. 2026) : quand le mode a réduit le nombre d'emplacements, les
	# rangées en trop restent à l'écran (on ne les retire pas sous le curseur), mais leurs choix ne partent pas au
	# combat. C'est `_nb_joueurs` qui fait foi, jamais la taille des listes.
	for i in range(mini(_choix_joueur.size(), _nb_joueurs)):
		var liste := _choix_joueur[i]
		var preparee := _fiche_preparee(liste)
		if preparee == null:
			continue
		# ⭐ LE COMBAT REÇOIT UNE COPIE : il blesse, il tue, il dépense les emplacements et les
		# usages. L'emplacement garde donc sa préparation intacte pour l'essai suivant — c'est tout
		# l'intérêt de pouvoir rejouer le même combat avec une seule chose changée.
		choisis.append(preparee.duplicate(true))
	return choisis


func _rencontre_choisie() -> Array[Dictionary]:
	var rencontre: Array[Dictionary] = []
	# ⚠️ MÊME RÈGLE QUE POUR L'ÉQUIPE (21 déc. 2026) : le COMPTE fait foi, pas la taille des listes — une rencontre
	# de donjon qui apporte plus de groupes qu'il n'y a d'emplacements en laisse à la porte.
	# ⭐⭐⭐ LES CASES PEINTES SUR LA CARTE SURVIVENT AUX RANGÉES (21 déc. 2026, retour de l'auteur : « les adversaires
	# n'apparaissent pas là où ils sont placés à l'origine sur la map mais à des positions aléatoires (les distances
	# close, medium, long n'ont aucun effet en mode stratégique normalement) »).
	#
	# ⚠️⚠️ C'EST ICI QUE ÇA SE PERDAIT : la carte apporte ses ennemis AVEC leurs cases (voir `CarteStrategique`), mais
	# l'arène remplace les deux camps par ses RANGÉES — c'est ce qui permet de les modifier —, et une rangée ne connaît
	# que sa fiche, sa quantité et sa distance. Les cases peintes tombaient donc à l'eau, et le déploiement retombait
	# sur les BANDES DE DISTANCE : des endroits qui n'ont rien à voir avec le dessin.
	#
	# ⚠️⭐ LA RANGÉE i GARDE LA CASE PEINTE POUR i : le pré-remplissage a posé les ennemis de la carte dans cet ordre
	# (voir `_preter_la_carte`). L'auteur garde donc la main sur QUI s'y tient — la fiche, le niveau, la quantité — mais
	# pas sur OÙ, qui est justement le travail de sa carte.
	var places: Array = []
	if _une_carte_est_choisie():
		var de_la_carte := _la_mission_de_la_carte()
		if de_la_carte != null:
			places = FicheMission.positions_des_groupes(de_la_carte.ennemis)
	for i in range(mini(_choix_monstre.size(), _nb_monstres)):
		var preparee := _fiche_preparee(_choix_monstre[i])
		if preparee == null:
			continue
		var rangee := {
			"fiche": preparee.duplicate(true),
			"quantite": int(_quantites[i].value),
			"distance": int(_distances[i].get_item_metadata(_distances[i].selected)),
		}
		if i < places.size() and not (places[i] as Array).is_empty():
			rangee["positions"] = places[i]
		rencontre.append(rangee)
	return rencontre


## ==============================================================================
## 5. LA PARTIE EN COURS EST PRÊTÉE, PAS VOLÉE
## ==============================================================================

## Le combat de victoire sauvegarde tout seul (voir combat.gd) : on neutralise la cible le temps
## de l'essai, et on met l'équipe active du joueur de côté.
func _mettre_de_cote() -> void:
	_slot_mis_de_cote = GameState.slot_actuel
	_equipe_mise_de_cote = GameState.equipe_active # peut être nulle : c'est _essai_en_cours qui compte
	_essai_en_cours = true
	GameState.slot_actuel = GameState.SLOT_AUCUN
	# ⭐⭐⭐ ET LE MODE DE COMBAT AVEC (21 déc. 2026, qui remplace la case de l'arène) : l'essai pose le mode qu'il joue
	# sur la configuration ACTIVE — c'est `ConfigurationPartie.ecran_de_combat()` que lit `GameState.lancer_combat`
	# pour ouvrir l'une ou l'autre scène — et la valeur d'origine est mise de côté pour être rendue.
	# ⚠️⚠️ EN MÉMOIRE SEULEMENT : aucun `.tres` de l'auteur n'est écrit, jamais.
	# ⭐⭐ ET UNE MISSION IMPOSE LE STRATÉGIQUE (voir `_le_mode_de_l_essai`) : une mission EST stratégique.
	var active := ConfigurationPartie.get_active()
	if active != null:
		_mode_mis_de_cote = active.mode_de_combat
		active.mode_de_combat = _le_mode_de_l_essai()


func _restituer() -> void:
	GameState.slot_actuel = int(_slot_mis_de_cote)
	# ⭐⭐⭐ ET LA CONFIGURATION AVEC, sur CE chemin aussi (le retour d'un essai combattu) : l'arène a
	# appliqué la sienne avant de lancer le combat, elle rend donc la sienne à la partie.
	ConfigurationPartie.active = _configuration_mise_de_cote
	# ⭐⭐⭐ ET LE MODE DE COMBAT AUSSI (21 déc. 2026) : un essai ne laisse pas la partie du joueur dans un autre mode —
	# c'est la promesse que la case de l'arène tenait hier, et elle vaut sur les DEUX chemins de retour.
	var active := ConfigurationPartie.get_active()
	if active != null:
		active.mode_de_combat = _mode_mis_de_cote
	# Le système de la partie, rendu tel qu'il était : un essai en d100 ne laisse pas la partie
	# en d100 (le sélecteur suit d'ailleurs tout seul, voir _remplir_systemes).
	GameState.systeme_de_regles = _systeme_mis_de_cote
	_essai_en_cours = false
	if _equipe_d_essai != null:
		GameState.equipes.erase(_equipe_d_essai)
		_equipe_d_essai = null
	if _equipe_mise_de_cote != null:
		var equipe: PartyData = _equipe_mise_de_cote
		_equipe_mise_de_cote = null
		if not GameState.definir_equipe_active(equipe):
			GameState.equipe_active = equipe # elle explorait : on la remet sans la déranger
	else:
		# La partie n'avait AUCUNE équipe active en entrant : elle n'en a toujours pas, et l'équipe
		# d'essai ne doit pas rester derrière (elle vient d'être retirée de la liste).
		GameState.equipe_active = null


## ==============================================================================
## 6. OUTILS
## ==============================================================================

## ⭐ LE SYSTÈME D'UNE FICHE, lu dans son CHEMIN (« d20 », « d100 » quelque part dans son dossier) :
## c'est ce qui permet de ranger des monstres où l'on veut sous `Resources/Monsters` — un dossier de
## travail `d20_wizardry`, un sous-dossier `d20_custom/mes_essais` — sans que les deux systèmes ne se
## croisent jamais.
##
## ⚠️ La RÈGLE vit dans GameConstants.systeme_du_chemin : l'atelier de l'arène range ses objets et ses
## capacités avec la même, et deux lectures d'un même chemin finiraient par diverger. Ici, on ne fait
## que garder le nom que les appelants de cet écran connaissent.
##
## Rend -1 quand le chemin ne dit rien : c'est à l'appelant de décider.
func _systeme_du_chemin(chemin: String) -> int:
	return GameConstants.systeme_du_chemin(chemin)


## Tous les .tres d'un dossier, SOUS-DOSSIERS COMPRIS : c'est ce qui fait que l'arène voit un
## dossier de travail dès qu'on le crée. ⚠️ La RÈGLE vit dans GameConstants.fichiers_de, que
## l'atelier lit aussi : ici, on ne garde que le nom que les appelants de cet écran connaissent.
## L'ordre est celui du disque, les appelants trient.
func _fichiers(dossier: String) -> PackedStringArray:
	return GameConstants.fichiers_de(dossier)


func _libelle_fiche(chemin: String) -> String:
	if _libelles.has(chemin):
		return str(_libelles[chemin])
	var fiche: FicheEntite = load(chemin)
	var nom: String = fiche.nom if fiche != null else chemin.get_file().get_basename()
	# ⚠️⚠️ LE DOSSIER AFFICHÉ ENTRE PARENTHÈSES, ROBUSTE AU SLASH FINAL (correctif du 15 déc. 2026 :
	# « le dossier entre parenthèses n'affiche rien juste () »). `GameConstants.fichiers_de` colle
	# `dossier + "/"` : un dossier écrit avec un slash final donne donc un « ...//fichier.tres », dont
	# `get_base_dir()` garde le slash et dont `get_file()` rend une chaîne VIDE. On nettoie les DEUX
	# avant de prendre le nom — sans toucher au fichier lu, qui reste le chemin d'origine.
	var dossier := chemin.get_base_dir().trim_suffix("/")
	while dossier.ends_with("/"):
		dossier = dossier.trim_suffix("/")
	var dossier_nom := dossier.get_file()
	var libelle := "%s   (%s)" % [nom, dossier_nom]
	_libelles[chemin] = libelle
	return libelle


func _libelle_entree(entree: Dictionary) -> String:
	var creatures := PackedStringArray()
	for groupe in entree.get("groupes", []):
		var fiche: FicheEntite = groupe.get("fiche")
		if fiche == null:
			continue
		var minimum: int = int(groupe.get("min", 1))
		var maximum: int = int(groupe.get("max", minimum))
		var quantite: String = str(minimum) if minimum == maximum else "%d-%d" % [minimum, maximum]
		creatures.append("%s x%s" % [fiche.nom, quantite])
	var detail := " + ".join(creatures)
	var nom: String = str(entree.get("nom", "")).strip_edges()
	if nom.is_empty():
		return detail if not detail.is_empty() else "rencontre"
	return "%s — %s" % [nom, detail] if not detail.is_empty() else nom


func _selectionner_valeur(liste: OptionButton, valeur: int) -> void:
	for i in range(liste.item_count):
		if int(liste.get_item_metadata(i)) == valeur:
			liste.selected = i
			return
	liste.selected = 0


func _choisir_valeur(liste: OptionButton, valeur: int) -> void:
	_selectionner_valeur(liste, valeur)


func _choisir_fiche(liste: OptionButton, fiche: FicheEntite) -> void:
	if fiche.resource_path.is_empty():
		return
	_choisir_chemin(liste, fiche.resource_path)


## Bascule une liste sur l'entrée dont la MÉTADONNÉE est ce chemin — une fiche de personnage ou de
## monstre (voir _remplir_joueurs). Un chemin vide, c'est l'entrée « — aucun — » : c'est une valeur
## comme une autre, et la liste revient dessus (c'est ainsi qu'on retrouve un emplacement vidé).
## ⭐⭐⭐ UNE RENCONTRE FAIT ENTRER SES MONSTRES DANS LA LISTE (correctif du 15 déc. 2026 : « les
## rencontres préfabriquées ne préremplissent plus aucun monstre »).
##
## ⚠️ LA CAUSE : depuis que la configuration peut RESTREINDRE la liste des monstres à un dossier
## (`dossier_monstres`), une rencontre qui nomme une créature venue d'ailleurs ne trouvait plus sa
## case — la rencontre se chargeait, mais l'emplacement restait sur « — aucun — ».
##
## ⭐⭐ LA RÈGLE DE L'ARÈNE S'APPLIQUE ICI AUSSI : elle ne cache jamais un fichier qu'on lui désigne.
## Un monstre absent de la liste y est donc AJOUTÉ plutôt que perdu — c'est le seul moyen qu'une
## rencontre se garnisse toujours, quel que soit le dossier configuré.
func _choisir_chemin(liste: OptionButton, chemin: String) -> void:
	if chemin.is_empty():
		liste.selected = 0
		return
	for i in range(liste.item_count):
		if str(liste.get_item_metadata(i)) == chemin:
			liste.selected = i
			return
	liste.add_item("   %s   (%s)" % [_libelle_de(chemin), _dossier_de(chemin)])
	liste.set_item_metadata(liste.item_count - 1, chemin)
	liste.selected = liste.item_count - 1


## Le NOM d'une créature, sans son dossier : la moitié de `_libelle_fiche`, pour l'entrée ajoutée.
func _libelle_de(chemin: String) -> String:
	var fiche: FicheEntite = load(chemin)
	return fiche.nom if fiche != null else chemin.get_file().get_basename()


## ==============================================================================
## 7. LA MÉMOIRE DE L'ARÈNE
## ==============================================================================
##
## Un essai se juge souvent en le REJOUANT avec une seule chose changée. Sans mémoire, il fallait
## resélectionner le système, la table, la rencontre, les six héros, les cinq monstres, leurs
## quantités, leurs distances et leurs niveaux — à chaque retour du combat, c'est-à-dire à chaque
## essai. L'arène se rappelle donc ses choix d'un passage à l'autre.
##
## ⚠️ Ce n'est PAS de la partie : c'est rangé à côté du matériel mis de côté (voir plus haut), et
## jamais dans GameState. Un essai ne doit rien laisser derrière lui, et la mémoire d'un outil de mise
## au point n'a rien à faire dans une sauvegarde.
##
## ⚠️ On retient des VALEURS — le chemin d'une fiche, la valeur d'une distance — et jamais des index :
## une fiche ajoutée dans un dossier décale tous les index, et l'arène rejouerait alors un autre
## monstre que celui qu'on avait choisi. Seule exception, l'ENTRÉE d'une rencontre : elle n'a pas de
## nom stable, on la relit donc dans la table retenue, avec la même liste qu'au moment du choix.


## Le CHEMIN de la configuration que le sélecteur montre, ou vide s'il n'y en a pas : c'est ce que la
## mémoire de l'arène retient (voir memoriser_les_choix). ⚠️ Une seule définition, comme partout : un index
## se décalerait dès qu'un fichier de configuration s'ajoute, et c'est le bug qu'on vient de corriger.
func _chemin_de_la_configuration(index: int) -> String:
	if index < 0 or index >= _configurations.size():
		return ""
	return _configurations[index]


## ⭐⭐⭐⭐⭐ LA FENÊTRE DE LA REPRISE (22 déc. 2026). Pendant qu'un écran rejoue les choix d'un essai, les
## rebâtiments passent par les sélecteurs et leurs gestionnaires, qui ÉCRIVENT la mémoire : la reprise
## écrasait donc ses propres choix juste avant de les lire. Ce drapeau la fait taire le temps d'un `_ready`.
## ⚠️ Il n'existe QUE pour ça, et il est remis à faux dès que l'écran est rebâti.
static var _reprise_a_faire: bool = false


## Ce que l'arène retient en quittant l'écran (voir _exit_tree : on part lancer un essai, ou on rentre
## au hub — les deux passent par là).
##
## ⚠️⚠️ ELLE SE TAIT PENDANT UNE REPRISE : c'est la règle qui répare le bug du 22 déc. 2026 (voir
## `_reprise_a_faire`). Sans elle, le rebâtiment qui accompagne la reprise réécrivait une mémoire VIDE
## avant que la reprise n'y lise quoi que ce soit.
func memoriser_les_choix() -> void:
	if _reprise_a_faire:
		return
	var table := ""
	var index_table: int = _choix_table.selected
	if index_table >= 0 and index_table < _tables.size():
		table = _tables[index_table].resource_path
	_memoire = {
		"systeme": int(_choix_systeme.get_item_metadata(_choix_systeme.selected)),
		# ⭐⭐⭐ LA CONFIGURATION PAR SON CHEMIN (correctif du 15 déc. 2026 : « quand le combat se termine
		# en arène il me charge une configuration différente »). Le SYSTÈME ne suffit plus : depuis que
		# le sélecteur liste des FICHIERS, deux configurations peuvent porter le même système (« defaut »
		# et « defaut_d20 » sont toutes deux d20) — restaurer le système retombait donc sur l'autre.
		# Même règle que la rencontre, juste en dessous : on retient le chemin, pas un index ni un code.
		"configuration": _chemin_de_la_configuration(_choix_systeme.selected),
		"table": table,
		"entree": _choix_entree.selected,
		"joueurs": _chemins_des(_choix_joueur),
		"monstres": _chemins_des(_choix_monstre),
		"distances": _valeurs_des(_distances),
		"quantites": _nombres_des(_quantites),
		"niveaux_joueur": _nombres_des(_niveaux_joueur),
		"niveaux_monstre": _nombres_des(_niveaux_monstre),
		# ⭐ Les MODÈLES PRÉPARÉS partent avec les choix : sans eux, revenir d'un essai rendrait un
		# emplacement réglé au matin vide de tout ce qu'on y avait mis — et il faudrait tout refaire
		# entre deux essais, ce qui est exactement ce que cette mémoire existe pour éviter.
		"prepares": _prepares,
		# ⭐⭐⭐ LA MISSION DE L'ESSAI part avec les choix, comme le reste (21 déc. 2026) : revenir d'un essai doit
		# rendre l'arène DANS L'ÉTAT où on l'a laissée, sinon il faudrait la rechoisir à chaque retour.
		"mission": _chemin_de_la_mission_choisie(),
		# ⭐⭐⭐ ET LA CARTE DE NIVEAU AVEC (21 déc. 2026), pour la même raison : revenir d'un essai doit rendre
		# l'arène DANS L'ÉTAT où on l'a laissée, carte comprise.
		"carte": _chemin_de_la_carte_choisie(),
		# ⭐⭐ ET LE NOMBRE D'EMPLACEMENTS AVEC (21 déc. 2026, revenu avec les compteurs) : IL DÉCIDE DES RANGÉES, qui se
		# bâtissent AVANT la reprise des choix — c'est `_ready` qui le relit, donc il doit voyager avec la mémoire de
		# l'arène et pas seulement avec ses compteurs.
		# ⚠️ Clés distinctes de celles des LISTES (« joueurs », « monstres ») : le compte n'est pas la liste.
		"nb_joueurs": _nb_joueurs,
		"nb_monstres": _nb_monstres,
	}


## Repose les choix retenus dans les sélecteurs. Rend false s'il n'y avait rien à reprendre (premier
## passage de la session).
##
## ⚠️ À appeler APRÈS les _remplir_* (voir _ready) : le système retenu décide quels monstres la liste
## propose, et la rencontre se relit dans la table retenue.
func restaurer_les_choix() -> bool:
	if _memoire.is_empty():
		return false
	# ⭐⭐⭐ LA CONFIGURATION D'ABORD, PAR SON CHEMIN (correctif du 15 déc. 2026). Avant elle, on restaurait
	# le SYSTÈME : deux configurations du même système existant, la reprise retombait sur l'autre fichier.
	# ⚠️ Le repli sur le système reste, pour une mémoire écrite par une version antérieure.
	#
	# ⚠️⚠️ ET ON LA PASSE PAR LA PORTE DU CHANGEMENT DE SYSTÈME (correctif du 21 déc. 2026 — l'auteur a vu « la liste
	# des rencontres retournée sur celle du d100, et les monstres décalés ») : poser `.selected` n'ÉMET PAS
	# `item_selected` — c'est Godot — donc la configuration de la PARTIE restait celle qu'un écran frais venait
	# d'appliquer (le d100 du défaut). Les rencontres se garnissaient pour ELLE, et la liste des monstres, n'étant plus
	# celle du bon dossier, ne retrouvait plus les fiches retenues par leur chemin : `_poser_les_chemins` ne posait
	# rien, et les sélecteurs restaient sur les index que la nouvelle liste leur avait laissés — « décalés ».
	# ⚠️ `_sur_systeme_change` est la MÊME porte que le clic : elle applique la configuration, puis regarnit les
	# joueurs, les rencontres et leurs entrées, et la liste des monstres.
	var configuration := str(_memoire.get("configuration", ""))
	var retrouvee := false
	if not configuration.is_empty():
		for i in range(_configurations.size()):
			if _configurations[i] == configuration:
				retrouvee = true
				_sur_systeme_change(i)
				break
	if not retrouvee:
		var systeme: int = int(_memoire.get("systeme", -1))
		if systeme >= 0:
			_selectionner_valeur(_choix_systeme, systeme)
			_sur_systeme_change(_choix_systeme.selected)
	# ⭐⭐⭐ LE MODE DE COMBAT REPRIS, comme le reste (16 déc. 2026) : on revient d'un essai sur le plateau, la case
	# est donc encore cochée. ⚠️ Le défaut est l'état COURANT de la case (celui que `_remplir_systemes` vient de
	# poser d'après la configuration active), pas une valeur écrite ici.
	# ⭐⭐⭐ LA MISSION REPRISE (21 déc. 2026) : reposée par son CHEMIN, comme la configuration — deux missions du
	# même nom ne se confondent donc pas. ⚠️ Le NOMBRE d'emplacements, lui, a déjà été relu par `_ready` : il décide
	# des rangées, qui existent avant cette reprise.
	if _choix_mission != null:
		_poser_la_mission(str(_memoire.get("mission", "")))
	# ⭐⭐⭐ LA CARTE REPRISE AUSSI (21 déc. 2026), et AVANT les listes de camps : c'est elle qui décide du nombre
	# d'emplacements, donc des rangées que les deux lignes suivantes vont garnir.
	if _choix_carte != null:
		_poser_la_carte(str(_memoire.get("carte", "")))
	# La rencontre, par le CHEMIN de sa table : un index bougerait si un fichier s'ajoutait.
	var table := str(_memoire.get("table", ""))
	if not table.is_empty():
		for i in range(_tables.size()):
			if _tables[i].resource_path == table:
				_choix_table.selected = i
				_remplir_entrees()
				_choix_entree.selected = clampi(
					int(_memoire.get("entree", 0)), 0, maxi(0, _choix_entree.item_count - 1))
				break
	_poser_les_chemins(_choix_joueur, _memoire.get("joueurs", []))
	_poser_les_chemins(_choix_monstre, _memoire.get("monstres", []))
	_poser_les_valeurs(_distances, _memoire.get("distances", []))
	_poser_les_nombres(_quantites, _memoire.get("quantites", []))
	_poser_les_nombres(_niveaux_joueur, _memoire.get("niveaux_joueur", []))
	_poser_les_nombres(_niveaux_monstre, _memoire.get("niveaux_monstre", []))
	# Les modèles préparés (voir memoriser_les_choix) : ils reviennent tels quels, et _fiche_preparee
	# les rendra à la ligne qui les réclame — à condition qu'elle porte toujours la même fiche au même
	# niveau, sinon il en rebâtit un.
	_prepares = _memoire.get("prepares", {})
	return true


## Efface la mémoire (les tests s'en servent : elle est PARTAGÉE et survit aux scènes — c'est tout son
## intérêt — mais elle ne doit pas décider du sort d'un essai qui n'a rien à voir).
static func oublier_les_choix() -> void:
	_memoire = {}


## Les chemins retenus par une famille de listes ("" pour l'entrée « — aucun — »).
func _chemins_des(listes: Array) -> Array:
	var sortie: Array = []
	for liste in listes:
		var bouton := liste as OptionButton
		if bouton == null or bouton.selected < 0:
			sortie.append("")
			continue
		sortie.append(str(bouton.get_item_metadata(bouton.selected)))
	return sortie


## Les valeurs d'énuméré retenues par une famille de listes (les distances).
func _valeurs_des(listes: Array) -> Array:
	var sortie: Array = []
	for liste in listes:
		var bouton := liste as OptionButton
		if bouton == null or bouton.selected < 0:
			sortie.append(-1)
			continue
		sortie.append(int(bouton.get_item_metadata(bouton.selected)))
	return sortie


## Les nombres retenus par une famille de boîtes (quantités et niveaux).
func _nombres_des(boites: Array) -> Array:
	var sortie: Array = []
	for boite in boites:
		sortie.append(int((boite as SpinBox).value))
	return sortie


func _poser_les_chemins(listes: Array, chemins: Array) -> void:
	for i in range(mini(listes.size(), chemins.size())):
		_choisir_chemin(listes[i], str(chemins[i]))


func _poser_les_valeurs(listes: Array, valeurs: Array) -> void:
	for i in range(mini(listes.size(), valeurs.size())):
		var valeur: int = int(valeurs[i])
		if valeur >= 0:
			_selectionner_valeur(listes[i], valeur)


func _poser_les_nombres(boites: Array, nombres: Array) -> void:
	for i in range(mini(boites.size(), nombres.size())):
		(boites[i] as SpinBox).value = float(int(nombres[i]))
