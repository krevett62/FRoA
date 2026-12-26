class_name FormulaireDeRessource
extends VBoxContainer

## ⭐⭐⭐⭐⭐ LE FORMULAIRE D'UNE RESSOURCE, FABRIQUÉ À PARTIR DE SA CLASSE (24 déc. 2026).
##
## Demande de l'auteur : « un écran piloté par la classe sélectionnée ça me paraît super ». Ce fichier EST cette idée :
## on lui donne n'importe quelle ressource (`poser(ressource)`), et il construit les champs tout seul en lisant
## `get_property_list()` — les groupes, les types, les plages, les listes de choix et les références.
##
## ⚠️⚠️ CE QUI REND CECI UTILE MÊME EN AJOUTANT DES CHAMPS : il n'y a ICI aucune liste de champs, aucun nom de propriété
## — SAUF DEUX CHOSES, ET LES DEUX SONT DITES PLUS BAS : celles qu'on ÉCARTE (`PROPRIETES_ECARTEES`, les propriétés de
## `Resource` lui-même) et les LEXIQUES que le CATALOGUE complète (`LEXIQUES_DU_CATALOGUE`, les champs dont la moitié du
## vocabulaire vit en DONNÉES). L'essai de l'auteur peut ajouter dix champs à `FicheEntite` demain : ils apparaîtront
## dans l'écran sans qu'une ligne de ce fichier change. C'est exactement l'inverse d'un écran par famille.
##
## ⭐⭐⭐⭐⭐ UN DICTIONNAIRE SIMPLE SE SAISIT ICI DEPUIS LE 25 DÉC. 2026 : des lignes « clé : valeur », la clé pris dans le
## menu que la fiche calcule quand elle en a un (`bonus_sauvegarde_contre` d'une classe, d'une race ou d'un objet), et la
## valeur dans un champ numérique où le SIGNE est permis. C'est ce qui a sorti le bonus de sauvegarde de l'inspecteur.
##
## ⚠️ ET SI UN TYPE EST TROP RICHE POUR UN CHAMP, ON LE DIT AU LIEU DE LE CASSER : un dictionnaire dont les types ne sont
## pas simples — une carte de donjon, une table de butin, un `Dictionary` NU dont personne ne connaît les types — ou dont
## les valeurs sont des ressources ou des tableaux, s'affiche en lecture seule avec son nombre d'entrées. On ne propose
## jamais de le saisir à moitié — l'inspecteur de Godot, lui, sait le faire, et l'infobulle le dit.
##
## ⚠️⚠️ ON N'ÉCRIT JAMAIS TOUT SEUL : `ecrire()` (et ses amies pour les tableaux) sont les SEULES portes, elles signalent
## `champ_modifie`, et c'est l'écran qui décide d'enregistrer. Le formulaire ne touche à aucun fichier.
##
## ⚠️ LA PHRASE FRANÇAISE D'UN CHAMP EST LUE DANS LE SCRIPT (`##` juste au-dessus de la déclaration) : les fiches du
## projet documentent chaque champ en français, et c'est ce texte-là qui s'affiche en infobulle. Il est lu UNE fois par
## classe, à la première demande, et l'absence de commentaire n'est pas une erreur (on n'affiche simplement rien).

## Émis à chaque écriture, avec le nom du champ — l'écran s'en sert pour marquer « modifié ».
signal champ_modifie(propriete: String)

## ⚠️⚠️ CES PROPRIÉTÉS NE SONT PAS DES DONNÉES DU JEU : ce sont celles de `Resource` lui-même (`resource_name`,
## `resource_local_to_scene`…) et le script. Les montrer inviterait à les modifier, et un `resource_name` changé ne
## change RIEN au jeu tout en donnant l'illusion d'avoir renommé la fiche. On les écarte, et on les écarte par leur NOM
## (il n'existe pas de drapeau `usage` qui les distingue).
const PROPRIETES_ECARTEES: Array[String] = [
	"script",
	"resource_path",
	"resource_name",
	"resource_local_to_scene",
	"resource_scene_unique_id",
]

## ⭐⭐⭐⭐⭐ LES MENUS QUI RÉUNISSENT DEUX MOITIÉS (25 déc. 2026) : leur vocabulaire vient à la fois du CODE (les types de
## dégâts de `GameConstants.TYPES_D_EFFET`, recopiés dans l'annotation de la fiche) et des DONNÉES (les identifiants
## d'états de `Resources/Statuts`).
##
## ⚠️⚠️ LES MOTS NE SONT PAS RECOPIÉS ICI, ET LES CHAMPS NON PLUS : chaque fiche CALCULE son menu dans son
## `_validate_property` depuis son catalogue (`FicheCapacite.types`, `EffetCapacite.types` et `.types_vises`,
## `DefinitionClasse.bonus_sauvegarde_contre`…), et cet écran lit le `hint_string` que la fiche lui rend — la même chose
## que l'inspecteur de Godot, sur les mêmes mots et dans le même ordre (voir `MenusDeLInspecteur`). ⭐ Depuis le 25 déc.
## 2026, plus rien n'est recopié nulle part : c'était le prix des annotations, que le `@tool` a fait disparaître. C'est
## `_separer_les_deux_moities` qui reconnaît un menu à deux moitiés SUR CE QU'IL PROPOSE — aucune liste de noms de champs
## n'est tenue ici.

## LE TITRE QUI SÉPARE LES DEUX MOITIÉS DU MENU : soixante cases d'affilée ne se lisent pas, et l'auteur doit voir d'un
## coup d'œil où finissent les mots du moteur et où commencent ceux du catalogue.
const TITRE_DES_MOTS_DU_CATALOGUE: String = "— identifiants d'états du catalogue —"

## La largeur de la colonne des noms de champ : étroite à dessein, la valeur doit avoir la place.
const LARGEUR_DU_NOM: int = 260

## LES DEUX FLÈCHES D'UN GROUPE REPLIABLE, écrites en clair : le titre d'un groupe doit dire tout de suite s'il est ouvert
## ou fermé, et c'est ce caractère-là qui le dit (le thème du projet ne dessine pas d'icône de développement).
const FLECHE_OUVERTE: String = "▾"
const FLECHE_REPLIEE: String = "▸"
## Le décalage des champs sous leur titre : c'est lui qui fait lire une arborescence plutôt qu'une suite de sections.
const INDENTATION: int = 18

## À PARTIR DE COMBIEN DE MOTS UNE LISTE DE CASES REÇOIT SON CHAMP DE FILTRE (25 déc. 2026). Douze : en dessous, on voit
## les cases d'un coup d'œil et le champ serait du bruit ; au-dessus (les familles d'armes, les types d'effet, les
## soixante-deux mots du vocabulaire), il fait gagner le temps qu'on perd à chercher.
const MENU_LONG: int = 12

## LES LARGEURS D'UNE LIGNE DE DICTIONNAIRE : la clé (un menu ou un mot), le montant, un texte. ⚠️ Un champ de montant
## ÉTIRÉ sur toute la largeur de l'écran ne se lit pas — on ne retrouve pas le nombre qu'on vient de taper — et un ✕ collé
## au bord droit se détache de sa ligne. Un ressort prend donc le reste de la place, et le bloc reste à gauche.
const LARGEUR_D_UNE_CLE: int = 160
const LARGEUR_D_UN_MONTANT: int = 120
const LARGEUR_D_UN_TEXTE: int = 240

var _ressource: Resource = null
## nom de propriété → le contrôle de sa ligne (l'essai s'en sert pour vérifier la couverture).
var _controles: Dictionary = {}
## nom de propriété → le conteneur à rebâtir quand un tableau change (références, listes de choix).
var _listes: Dictionary = {}
## nom de propriété → la phrase française lue dans le script.
var _docs: Dictionary = {}
## nom de classe → les chemins candidats (un choix de référence), mis en cache : on ne balaie pas 1 400 fichiers à
## chaque clic sur un champ.
var _candidats: Dictionary = {}
## nom de groupe → {"bouton": le titre cliquable, "contenu": les champs, "champs": combien}. Voir `_ajouter_un_titre`.
var _sections: Dictionary = {}
## OÙ LES LIGNES SE POSENT : le conteneur du groupe courant (ou celui des champs sans groupe, en tête).
var _conteneur_courant: VBoxContainer = null
## LE GROUPE EN COURS DE REMPLISSAGE, vide tant qu'aucun titre n'a été posé : c'est par lui qu'une ligne ajoutée sait à
## quel groupe elle appartient (et donc quel compteur faire monter).
var _groupe_courant: String = ""
## nom de groupe → ouvert ou replié. ⚠️ Il SURVIT au changement de fiche : replier « Bonus passifs » sur une arme le laisse
## replié sur la suivante, ce qui est exactement ce qu'on veut en corrigeant une série.
var _ouverts: Dictionary = {}
## La dernière demande de « tout déplier » : elle s'applique aussi aux fiches ouvertes ENSUITE.
var _tout_ouvert: bool = false
## Les phrases d'une classe, lues une fois : nom de classe → {propriété: phrase}.
static var _docs_par_classe: Dictionary = {}


## LE FORMULAIRE D'UNE RESSOURCE. ⚠️ Rappeler `poser` avec la même ressource rebâtit tout (c'est ainsi que l'écran
## repart d'une fiche rechargée du disque après un « annuler les modifications »).
func poser(la_ressource: Resource) -> void:
	_ressource = la_ressource
	for enfant in get_children():
		remove_child(enfant)
		enfant.queue_free()
	_controles.clear()
	_listes.clear()
	_sections.clear()
	if _ressource == null:
		return
	_lire_les_phrases()
	# ⚠️ LES CHAMPS QUI N'APPARTIENNENT À AUCUN GROUPE SE POSENT EN TÊTE, sans titre : c'est le cas de `Statut`, dont les
	# vingt-cinq champs suivent celui de `Resource` — il ne faut donc pas exiger un groupe pour commencer à remplir.
	_conteneur_courant = VBoxContainer.new()
	add_child(_conteneur_courant)
	_groupe_courant = ""
	for propriete in _proprietes_editables():
		var usage: int = propriete["usage"]
		if usage & PROPERTY_USAGE_GROUP or usage & PROPERTY_USAGE_SUBGROUP:
			# ⚠️ `_ajouter_un_titre` POSE AUSSI `_groupe_courant` : c'est lui qui décide où tombent les lignes suivantes,
			# et le titre est le seul endroit qui connaît le nom du groupe.
			_ajouter_un_titre(str(propriete["name"]))
			continue
		_ajouter_une_ligne(propriete)
	# ⚠️⚠️ UN GROUPE SANS AUCUN CHAMP DE DONNÉES N'A RIEN À MONTRER : le groupe « Resource » de Godot en est toujours un
	# (il ne porte que `resource_name`, `script`…, que ce formulaire écarte). On le retire donc À LA FIN plutôt que
	# d'afficher un titre qui s'ouvrirait sur du vide.
	for groupe in _sections.keys():
		if int(_sections[groupe]["champs"]) > 0:
			continue
		var section: Dictionary = _sections[groupe]
		section["bouton"].get_parent().queue_free()
		_sections.erase(groupe)
	_conteneur_courant = null


## LA RESSOURCE MONTÉE (l'écran la lit pour connaître sa classe et son chemin).
func ressource() -> Resource:
	return _ressource


## LES CONTRÔLES PAR NOM DE PROPRIÉTÉ — la porte que l'essai interroge pour vérifier qu'aucun champ n'est oublié.
func controles() -> Dictionary:
	return _controles


## LA PHRASE FRANÇAISE D'UN CHAMP, telle qu'elle est écrite dans le script (vide s'il n'y en a pas).
func phrase_de(propriete: String) -> String:
	return str(_docs.get(propriete, ""))


## LES GROUPES REPLIABLES, par nom → {"bouton", "contenu", "champs"} : l'essai s'en sert pour vérifier qu'un groupe se
## replie vraiment, et que son contenu est toujours là quand il est fermé.
func sections() -> Dictionary:
	return _sections


## OUVRIR OU REFERMER TOUS LES GROUPES D'UN COUP. ⚠️ La demande est RETENUE (`_tout_ouvert`) : elle s'appliquera aussi aux
## fiches qu'on ouvrira ensuite, sinon il faudrait recliquer le bouton à chaque fiche — ce qui est exactement ce que ce
## bouton doit éviter.
func deplier_tout(ouvert: bool) -> void:
	_tout_ouvert = ouvert
	for groupe in _sections:
		var bouton: Button = _sections[groupe]["bouton"]
		if bouton.button_pressed != ouvert:
			# ⚠️ POSER `button_pressed` ÉMET `toggled` : c'est donc `_basculer_le_groupe` qui ouvre la section et remet le
			# titre à jour. Une seule porte pour l'état, jamais deux façons de le poser qui finiraient par diverger.
			bouton.button_pressed = ouvert
		else:
			_ouverts[groupe] = ouvert


## ==============================================================================
## LES PORTES D'ÉCRITURE — les seules, et elles signalent ce qu'elles changent.
## ==============================================================================

func ecrire(propriete: String, valeur: Variant) -> void:
	if _ressource == null:
		return
	_ressource.set(propriete, valeur)
	champ_modifie.emit(propriete)


## ⚠️⚠️ UN TABLEAU TYPÉ SE MODIFIE PUIS SE REPOSE : `get` rend une référence, et un tableau partagé se COPIE au premier
## `append` (comportement « copie à l'écriture » de Godot) — sans le `set` qui suit, la ressource garderait l'ancien
## tableau et le clic n'aurait servi à rien. C'est la seule raison d'être de ces fonctions.
##
## ⭐⭐⭐⭐⭐ ET DEPUIS LE 25 DÉC. 2026 ELLES SERVENT AUSSI LES TABLEAUX COMPACTÉS (25 déc. 2026). Les listes d'états d'une
## fiche — `statuts_immunises`, `statuts_soignes`, `categories_dispel` — sont des `PackedStringArray`, et le formulaire ne
## les voyait pas : il ne connaissait qu'`Array`, affichait « — » et refusait d'y cocher quoi que ce soit. Les portes
## passent maintenant par `_reposer_la_liste`, qui REND LE TYPE DE LA RESSOURCE (voir là-bas).
func ajouter_dans(propriete: String, element: Variant) -> void:
	var tableau: Array = _tableau_de(propriete)
	if tableau.is_empty() and not _est_une_liste(_valeur_de(propriete)):
		return
	tableau.append(element)
	_reposer_la_liste(propriete, tableau)
	_rebatir_la_liste(propriete)


func retirer_de(propriete: String, index: int) -> void:
	var tableau: Array = _tableau_de(propriete)
	if index < 0 or index >= tableau.size():
		return
	tableau.remove_at(index)
	_reposer_la_liste(propriete, tableau)
	_rebatir_la_liste(propriete)


func remplacer_dans(propriete: String, index: int, element: Variant) -> void:
	var tableau: Array = _tableau_de(propriete)
	if index < 0 or index >= tableau.size():
		return
	tableau[index] = element
	_reposer_la_liste(propriete, tableau)
	_rebatir_la_liste(propriete)


## ⚠️ POUR LES LISTES DE CHOIX (des tableaux de valeurs d'énumération) : cocher range la valeur, décocher la retire.
## ⚠️ On ne rebâtit PAS la liste après une coche : la case qu'on vient de cliquer doit garder le curseur, et l'ordre du
## menu n'a pas changé.
func cocher_dans(propriete: String, valeur: Variant, actif: bool) -> void:
	var tableau: Array = _tableau_de(propriete)
	if tableau.is_empty() and not _est_une_liste(_valeur_de(propriete)):
		return
	var rang: int = tableau.find(valeur)
	if actif and rang < 0:
		tableau.append(valeur)
	elif not actif and rang >= 0:
		tableau.remove_at(rang)
	_reposer_la_liste(propriete, tableau)


## ⭐⭐⭐⭐⭐ LES PORTES D'ÉCRITURE D'UN DICTIONNAIRE (25 déc. 2026) : les trois gestes d'une entrée — la POSER, la RENOMMER,
## la RETIRER. C'est par elles que le bonus de sauvegarde (« +2 contre le feu, -1 contre le froid ») se règle ici.

## ⚠️ UN DICTIONNAIRE SE COPIE PUIS SE REPOSE, et c'est plus grave que pour un tableau : `get` rend une RÉFÉRENCE, la
## modifier en place changerait donc la ressource SANS passer par `ecrire()` — et l'écran n'aurait jamais su qu'il y avait
## quelque chose à enregistrer. D'où `_dictionnaire_de`, qui rend toujours une copie.
func poser_dans(propriete: String, cle: Variant, valeur: Variant) -> void:
	var dico := _dictionnaire_de(propriete)
	if dico.is_empty() and not (_valeur_de(propriete) is Dictionary):
		return
	dico[cle] = valeur
	ecrire(propriete, dico)


## ⭐⭐⭐⭐ RENOMMER UNE CLÉ GARDE L'ORDRE : on rebâtit le dictionnaire entrée par entrée, en remplaçant celle qu'on renomme.
## ⚠️ Un nom DÉJÀ PRIS ne remplace rien — on rend la main sans rien écrire, sinon deux entrées se seraient écrasées sans
## que l'auteur l'ait demandé, et l'une des deux aurait disparu de sa fiche.
##
## ⚠️ ET C'EST LE SEUL DES TROIS GESTES QUI REBÂTIT LES LIGNES : changer un montant ne touche pas au curseur du champ
## qu'on est en train de tourner (le `SpinBox` se suffit à lui-même), mais renommer change les libellés et parfois l'ordre.
##
## ⚠️⚠️ ON REPART D'UNE COPIE TYPÉE DE LA FICHE, VIDÉE PUIS REMPLIE, ET NON D'UN `{}` NEUF : mesuré le 25 déc. 2026, un
## dictionnaire TYPÉ (`Dictionary[String, int]`, ce qu'écrit une fiche) REFUSE une `Dictionary` nue — `set()` n'écrit rien,
## sans un mot d'erreur. `_dictionnaire_de` rend un `duplicate()`, qui garde le type de la fiche, et `clear()` le garde
## aussi : le dictionnaire rebâti est donc du même type que celui qu'il remplace.
func renommer_dans(propriete: String, ancienne: Variant, nouvelle: Variant) -> void:
	var dico := _dictionnaire_de(propriete)
	if not dico.has(ancienne) or _memes(ancienne, nouvelle) or dico.has(nouvelle):
		return
	var refait := _dictionnaire_de(propriete)
	refait.clear()
	for cle in dico.keys():
		if _memes(cle, ancienne):
			refait[nouvelle] = dico[cle]
		else:
			refait[cle] = dico[cle]
	ecrire(propriete, refait)
	_rebatir_la_liste(propriete)


func retirer_du_dictionnaire(propriete: String, cle: Variant) -> void:
	var dico := _dictionnaire_de(propriete)
	if not dico.has(cle):
		return
	dico.erase(cle)
	ecrire(propriete, dico)
	_rebatir_la_liste(propriete)


## ==============================================================================
## LA FABRICATION DU FORMULAIRE
## ==============================================================================

## LES PROPRIÉTÉS QU'ON MONTRE, dans l'ordre de la classe : celles que l'inspecteur montre ET qui se sauvegardent, et que
## ce formulaire sait tenir. Les groupes sont gardés (ils deviennent des titres).
func _proprietes_editables() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	if _ressource == null:
		return liste
	for propriete in _ressource.get_property_list():
		var nom: String = str(propriete["name"])
		var usage: int = propriete["usage"]
		if usage & PROPERTY_USAGE_GROUP or usage & PROPERTY_USAGE_SUBGROUP:
			liste.append(propriete)
			continue
		if usage & PROPERTY_USAGE_CATEGORY:
			continue
		if not (usage & PROPERTY_USAGE_EDITOR) or not (usage & PROPERTY_USAGE_STORAGE):
			continue
		if PROPRIETES_ECARTEES.has(nom) or nom.begins_with("metadata/"):
			continue
		liste.append(propriete)
	return liste


## ⭐⭐⭐⭐⭐ UN GROUPE SE REPLIE COMME UNE BRANCHE D'ARBORESCENCE (24 déc. 2026, demande de l'auteur : « tu peux faire en
## sorte que les "groupes" des différentes valeurs à l'export soit dans un groupement masqué au début (comme une
## arborescence) »).
##
## ⚠️⚠️ TOUS LES GROUPES SONT REPLIÉS À L'OUVERTURE, ET C'EST TOUT L'INTÉRÊT : une `FicheItem` porte plus de cent champs
## répartis en dix-sept groupes — tout déployé, on ne voit ni la structure ni la fin, et il faut faire défiler longtemps
## pour trouver un champ dont on connaît pourtant le groupe. Replié, l'écran montre d'abord la CARTE de la fiche : ses
## groupes, et combien de champs chacun porte.
##
## ⚠️⚠️ ET REPLIER NE RETIRE RIEN : les champs restent construits, modifiables et listés par `controles()` — ils sont
## seulement invisibles. Un formulaire qui ne construirait que le groupe ouvert aurait l'air plus simple, mais il perdrait
## en silence tout ce qu'on ne regarde pas, et enregistrer une fiche sur laquelle on a ouvert un seul groupe écraserait
## le reste. C'est la raison pour laquelle les vingt essais de l'éditeur continuent de voir tous les champs.
func _ajouter_un_titre(groupe: String) -> void:
	var section := VBoxContainer.new()
	add_child(section)

	var bouton := Button.new()
	bouton.toggle_mode = true
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.tooltip_text = "Replier ou déplier ce groupe"
	bouton.toggled.connect(_basculer_le_groupe.bind(groupe))
	section.add_child(bouton)

	var marge := MarginContainer.new()
	marge.add_theme_constant_override("margin_left", INDENTATION)
	section.add_child(marge)
	var contenu := VBoxContainer.new()
	contenu.add_theme_constant_override("separation", 2)
	marge.add_child(contenu)

	# ⚠️ L'ÉTAT EST RELU DANS `_ouverts`, PAS REMIS À ZÉRO : un groupe qu'on a déplié sur une arme reste déplié sur la
	# suivante — c'est ce qu'on veut quand on corrige une série d'objets, et ça évite de recliquer vingt fois.
	var ouvert: bool = bool(_ouverts.get(groupe, _tout_ouvert))
	_ouverts[groupe] = ouvert
	bouton.button_pressed = ouvert
	contenu.visible = ouvert

	_sections[groupe] = {"bouton": bouton, "contenu": contenu, "champs": 0}
	_conteneur_courant = contenu
	_groupe_courant = groupe
	_rafraichir_le_titre(groupe)


## LE TITRE D'UN GROUPE : sa flèche (ouverte ou fermée) et son nombre de champs. ⚠️ Le nombre est remis à jour à chaque
## ligne ajoutée, donc le compte final est juste — et un groupe vide se voit tout de suite.
func _rafraichir_le_titre(groupe: String) -> void:
	var section: Variant = _sections.get(groupe, null)
	if section == null:
		return
	var bouton: Button = section["bouton"]
	var fleche: String = FLECHE_OUVERTE if bouton.button_pressed else FLECHE_REPLIEE
	bouton.text = "%s  %s  (%d)" % [fleche, groupe.to_upper(), int(section["champs"])]


func _basculer_le_groupe(ouvert: bool, groupe: String) -> void:
	_ouverts[groupe] = ouvert
	var section: Variant = _sections.get(groupe, null)
	if section != null:
		(section["contenu"] as Control).visible = ouvert
	_rafraichir_le_titre(groupe)


func _ajouter_une_ligne(propriete: Dictionary) -> void:
	var nom: String = str(propriete["name"])
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 10)
	var etiquette := Label.new()
	etiquette.text = nom
	etiquette.custom_minimum_size = Vector2(LARGEUR_DU_NOM, 0)
	etiquette.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiquette.tooltip_text = _infobulle(nom, propriete)
	ligne.add_child(etiquette)
	var valeur: Variant = _ressource.get(nom)
	var champ := _champ_pour(nom, propriete, valeur)
	champ.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(champ)
	if _conteneur_courant != null:
		_conteneur_courant.add_child(ligne)
	else:
		add_child(ligne)
	_controles[nom] = champ
	if not _groupe_courant.is_empty() and _sections.has(_groupe_courant):
		var section: Dictionary = _sections[_groupe_courant]
		section["champs"] = int(section["champs"]) + 1
		_rafraichir_le_titre(_groupe_courant)


## L'INFOBULLE D'UN CHAMP : la phrase française du script d'abord (c'est elle qui explique), puis la contrainte technique
## (plage, liste de choix, classe attendue) — parce qu'on ne peut pas tout dire dans la phrase.
func _infobulle(nom: String, propriete: Dictionary) -> String:
	var morceaux: Array[String] = []
	var phrase: String = phrase_de(nom)
	if not phrase.is_empty():
		morceaux.append(phrase)
	var technique: String = _contrainte(propriete)
	if not technique.is_empty():
		morceaux.append(technique)
	return "\n\n".join(morceaux)


func _contrainte(propriete: Dictionary) -> String:
	var hint: int = propriete["hint"]
	var indices: String = str(propriete["hint_string"])
	var classe: String = str(propriete["class_name"])
	match hint:
		PROPERTY_HINT_RANGE:
			return "Valeurs permises : %s" % indices
		PROPERTY_HINT_ENUM:
			return "Un choix parmi : %s" % indices
		PROPERTY_HINT_ENUM_SUGGESTION:
			# ⭐⭐⭐⭐⭐ LE MENU OUVERT (26 déc. 2026) : la liste PROPOSE, et le champ accepte le mot qu'on écrit à côté
			# d'elle — voir `_menu_ouvert`. Le dire ici évite que l'auteur croie à une liste fermée.
			return "Un mot de cette liste, ou le vôtre : %s" % indices
		PROPERTY_HINT_RESOURCE_TYPE:
			return "Une ressource de type %s" % classe
		PROPERTY_HINT_FILE:
			return "Un fichier du projet (filtre : %s)" % indices
		PROPERTY_HINT_DICTIONARY_TYPE:
			return _contrainte_du_dictionnaire(indices)
		PROPERTY_HINT_ARRAY_TYPE, PROPERTY_HINT_TYPE_STRING:
			var sous_type: int = _sous_type(indices)
			if sous_type == TYPE_OBJECT:
				return "Une liste de ressources de type %s" % _classe_du_tableau(indices)
			return "Une liste de valeurs (%s)" % type_string(sous_type)
		_:
			pass
	if propriete["type"] == TYPE_DICTIONARY:
		return _contrainte_du_dictionnaire(indices)
	return ""


## CE QU'UN DICTIONNAIRE ACCEPTE, DIT À L'AUTEUR (25 déc. 2026) : d'où viennent ses clés (un menu, ou sa propre écriture)
## et de quel genre sont ses montants. ⚠️ Quand on ne sait pas l'éditer, on le DIT — sinon l'auteur chercherait pourquoi
## ce champ ne répond pas, alors que c'est le formulaire qui refuse d'inventer les types.
func _contrainte_du_dictionnaire(indices: String) -> String:
	if not _type_du_dictionnaire_est_simple(indices):
		return "Un dictionnaire : à régler dans l'inspecteur de Godot"
	var ou := "une clé libre"
	if not _cles_du_dictionnaire(indices).is_empty():
		ou = "un mot du menu"
	elif _type_des_cles_du_dictionnaire(indices) != TYPE_STRING:
		ou = "une clé qui ne se change pas ici"
	var type_des_valeurs := _type_des_valeurs_du_dictionnaire(indices)
	var genre := "libre (un nombre, une formule, une table…)"
	if not _valeur_est_libre(type_des_valeurs):
		genre = "de type %s (un nombre négatif est un malus)" % type_string(type_des_valeurs)
	return "Un dictionnaire — %s, et une valeur %s" % [ou, genre]


## ==============================================================================
## UNE VALEUR SIMPLE
## ==============================================================================

func _champ_pour(nom: String, propriete: Dictionary, valeur: Variant) -> Control:
	var type: int = propriete["type"]
	var hint: int = propriete["hint"]
	if type == TYPE_BOOL:
		return _case_a_cocher(nom, bool(valeur))
	match hint:
		PROPERTY_HINT_ENUM:
			return _liste_de_choix(nom, propriete, valeur)
		PROPERTY_HINT_ENUM_SUGGESTION:
			return _menu_ouvert(nom, propriete, valeur)
		PROPERTY_HINT_RANGE:
			return _nombre(nom, type, valeur, str(propriete["hint_string"]))
		PROPERTY_HINT_MULTILINE_TEXT:
			return _texte_long(nom, str(valeur))
		PROPERTY_HINT_FILE:
			return _chemin_de_fichier(nom, str(valeur), str(propriete["hint_string"]))
		PROPERTY_HINT_RESOURCE_TYPE:
			return _bouton_reference(nom, valeur, str(propriete["class_name"]))
		PROPERTY_HINT_DICTIONARY_TYPE:
			return _dictionnaire(nom, valeur, str(propriete["hint_string"]))
		PROPERTY_HINT_ARRAY_TYPE, PROPERTY_HINT_TYPE_STRING:
			return _tableau(nom, valeur, str(propriete["hint_string"]))
		_:
			pass
	match type:
		TYPE_STRING, TYPE_STRING_NAME:
			return _texte(nom, str(valeur))
		TYPE_INT:
			return _nombre(nom, type, valeur, "")
		TYPE_FLOAT:
			return _nombre(nom, type, valeur, "")
		TYPE_COLOR:
			return _couleur(nom, valeur)
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return _vecteur(nom, 2, type, valeur)
		TYPE_VECTOR3, TYPE_VECTOR3I:
			return _vecteur(nom, 3, type, valeur)
		TYPE_OBJECT:
			if not str(propriete["class_name"]).is_empty():
				return _bouton_reference(nom, valeur, str(propriete["class_name"]))
			return _lecture_seule("objet non modifiable ici")
		TYPE_ARRAY:
			return _tableau(nom, valeur, "")
		TYPE_DICTIONARY:
			return _dictionnaire(nom, valeur, "")
		_:
			return _lecture_seule(type_string(type))


func _case_a_cocher(nom: String, valeur: bool) -> CheckBox:
	var case := CheckBox.new()
	case.button_pressed = valeur
	case.toggled.connect(func(actif: bool) -> void: ecrire(nom, actif))
	return case


func _texte(nom: String, valeur: String) -> LineEdit:
	var champ := LineEdit.new()
	champ.text = valeur
	champ.text_changed.connect(func(texte: String) -> void: ecrire(nom, texte))
	return champ


func _texte_long(nom: String, valeur: String) -> TextEdit:
	var champ := TextEdit.new()
	champ.text = valeur
	champ.custom_minimum_size = Vector2(0, 76)
	champ.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	champ.text_changed.connect(func() -> void: ecrire(nom, champ.text))
	return champ


## UN CHEMIN DE FICHIER DU PROJET (le champ `ecran` d'un site, par exemple) : le texte à la main, ou le choix dans le
## projet. ⚠️ Le filtre vient du `hint_string` de la fiche (« *.tscn ») et n'est pas inventé ici.
func _chemin_de_fichier(nom: String, valeur: String, filtre: String) -> Control:
	var boite := HBoxContainer.new()
	boite.add_theme_constant_override("separation", 6)
	var champ := LineEdit.new()
	champ.text = valeur
	champ.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	champ.text_changed.connect(func(texte: String) -> void: ecrire(nom, texte))
	boite.add_child(champ)
	var parcourir := Button.new()
	parcourir.text = "…"
	parcourir.tooltip_text = "Choisir un fichier du projet"
	parcourir.pressed.connect(_ouvrir_le_fichier.bind(nom, filtre, champ))
	boite.add_child(parcourir)
	return boite


func _ouvrir_le_fichier(nom: String, filtre: String, champ: LineEdit) -> void:
	var dialogue := FileDialog.new()
	dialogue.access = FileDialog.ACCESS_RESOURCES
	dialogue.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	if not filtre.is_empty():
		dialogue.filters = PackedStringArray([filtre])
	dialogue.file_selected.connect(
		func(chemin: String) -> void:
			champ.text = chemin
			ecrire(nom, chemin)
	)
	add_child(dialogue)
	dialogue.popup_centered_ratio(0.7)


func _nombre(nom: String, type: int, valeur: Variant, plage: String) -> SpinBox:
	var champ := SpinBox.new()
	var est_entier: bool = type == TYPE_INT
	champ.step = 1.0 if est_entier else 0.05
	champ.min_value = -1000000.0
	champ.max_value = 1000000.0
	if not plage.is_empty():
		var bornes := plage.split(",")
		if bornes.size() >= 1 and bornes[0].is_valid_float():
			champ.min_value = bornes[0].to_float()
		if bornes.size() >= 2 and bornes[1].is_valid_float():
			champ.max_value = bornes[1].to_float()
		if bornes.size() >= 3 and bornes[2].is_valid_float() and bornes[2].to_float() > 0.0:
			champ.step = bornes[2].to_float()
	# ⚠️ ON DIT LE TYPE À CHAQUE FOIS (plutôt qu'un `? :` qui mélange un entier et un décimal, ce que Godot signale) : une
	# valeur entière posée dans un `SpinBox` doit en ressortir entière, sinon un `2` devient `2.0` dans la fiche.
	if valeur == null:
		champ.value = 0.0
	elif est_entier:
		champ.value = float(int(valeur))
	else:
		champ.value = float(valeur)
	champ.value_changed.connect(
		func(nouvelle: float) -> void:
			if est_entier:
				ecrire(nom, int(nouvelle))
			else:
				ecrire(nom, nouvelle)
	)
	return champ


func _couleur(nom: String, valeur: Variant) -> ColorPickerButton:
	var champ := ColorPickerButton.new()
	champ.color = valeur as Color if valeur is Color else Color.WHITE
	champ.custom_minimum_size = Vector2(64, 28)
	champ.color_changed.connect(func(nouvelle: Color) -> void: ecrire(nom, nouvelle))
	return champ


func _vecteur(nom: String, dimensions: int, type: int, valeur: Variant) -> Control:
	var boite := HBoxContainer.new()
	boite.add_theme_constant_override("separation", 6)
	var composantes: Array[float] = []
	for i in range(dimensions):
		composantes.append(float(valeur[i]) if valeur != null else 0.0)
	for i in range(dimensions):
		var champ := SpinBox.new()
		champ.min_value = -100000.0
		champ.max_value = 100000.0
		champ.step = 1.0
		champ.value = composantes[i]
		champ.custom_minimum_size = Vector2(110, 0)
		champ.value_changed.connect(_changer_une_composante.bind(nom, type, i))
		boite.add_child(champ)
	return boite


## ⚠️ UN VECTEUR SE RECONSTRUIT ENTIER : on relit la valeur courante et on remplace la seule composante touchée, puis on
## réécrit le vecteur complet (poser un `float` à la place d'un `Vector2i` ferait échouer l'écriture).
func _changer_une_composante(nouvelle: float, nom: String, type: int, index: int) -> void:
	var actuel: Variant = _ressource.get(nom)
	var valeurs: Array[float] = []
	for i in range(2 if type == TYPE_VECTOR2 or type == TYPE_VECTOR2I else 3):
		valeurs.append(float(actuel[i]) if actuel != null else 0.0)
	valeurs[index] = nouvelle
	if type == TYPE_VECTOR2I:
		ecrire(nom, Vector2i(int(valeurs[0]), int(valeurs[1])))
	elif type == TYPE_VECTOR3I:
		ecrire(nom, Vector3i(int(valeurs[0]), int(valeurs[1]), int(valeurs[2])))
	elif type == TYPE_VECTOR2:
		ecrire(nom, Vector2(valeurs[0], valeurs[1]))
	else:
		ecrire(nom, Vector3(valeurs[0], valeurs[1], valeurs[2]))


func _lecture_seule(texte: String) -> Label:
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.add_theme_color_override("font_color", Color(0.62, 0.64, 0.72))
	return etiquette


## ==============================================================================
## LES LISTES DE CHOIX (les énumérations)
## ==============================================================================

## ⭐⭐⭐⭐⭐ LE MENU OUVERT (26 déc. 2026) : une LISTE qui propose, et un CHAMP LIBRE qui accepte tout le reste, côte à côte.
## C'est ce que demande `PROPERTY_HINT_ENUM_SUGGESTION` — la forme que prennent désormais les champs de TEXTE à menu (les
## catégories de levée, la caractéristique d'un jet de sauvegarde, un identifiant d'état…). ⚠️⚠️ SANS LUI, L'ÉDITEUR DU JEU
## SERAIT PLUS STRICT QUE L'INSPECTEUR DE GODOT : la liste se choisit ici, mais le mot qu'on invente ne s'écrirait plus nulle
## part — exactement ce que l'auteur a signalé le 26 déc. 2026 (« avant c'était des string libres »).
##
## ⚠️ Les deux contrôles ÉCRIVENT la même propriété : la liste à la sélection, le champ à la frappe — le dernier geste
## gagne, comme dans l'inspecteur de Godot.
func _menu_ouvert(nom: String, propriete: Dictionary, valeur: Variant) -> HBoxContainer:
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 6)
	var proposition := _liste_de_choix(nom, propriete, valeur)
	proposition.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rangee.add_child(proposition)
	var libre := _texte(nom, str(valeur))
	libre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	libre.tooltip_text = "Un mot de la liste, ou le vôtre"
	rangee.add_child(libre)
	return rangee

## UNE ÉNUMÉRATION SE LIT DANS SON `hint_string`, ET ELLE A DEUX FORMES :
##   • « Aucune,Rouge,Brun » — des noms seuls ; la valeur rangée est alors soit l'INDEX (un entier), soit le NOM (une
##     chaîne, quand le champ est un String — c'est le cas des catégories d'arme du SRPG) ;
##   • « Town:0,Donjon:1 » ou « Arme:0,Armure:1 » — un nom ET sa valeur, ce que Godot écrit pour les énumérations.
## ⚠️⚠️ ET SI LA VALEUR ACTUELLE N'EST PAS DANS LA LISTE, ON L'AJOUTE AU MENU plutôt que de la remplacer : ouvrir une fiche
## ne doit JAMAIS réécrire une donnée (une catégorie vidée à la main, une valeur ajoutée au catalogue après coup).
func _liste_de_choix(nom: String, propriete: Dictionary, valeur: Variant) -> OptionButton:
	var menu := OptionButton.new()
	var choix := _choix(str(propriete["hint_string"]))
	# ⭐⭐⭐⭐⭐ CE QU'UN CHOIX RANGE DÉPEND DU TYPE DU CHAMP (26 déc. 2026). Le `hint_string` d'un menu de MOTS n'annonce
	# que des libellés (« boost,curse,drain »), et `_choix` leur donne donc des RANGS — ce qui est juste pour un `int`,
	# et FAUX pour une CHAÎNE, qui doit recevoir le mot lui-même. C'est la promesse que ce fichier fait plus haut (« soit
	# l'INDEX, soit le NOM, quand le champ est un String »), et elle n'était PAS tenue : choisir « boost » dans la liste
	# d'une catégorie écrivait 0, et le champ restait vide. ⚠️ Ça vaut pour tous les menus de texte du jeu — les
	# catégories de levée, la caractéristique d'un jet, les statistiques du classeur d100, les palettes.
	var en_chaine: bool = int(propriete["type"]) in [TYPE_STRING, TYPE_STRING_NAME]
	var rang_actuel: int = -1
	for i in range(choix.size()):
		var range: Variant = str(choix[i]["libelle"]) if en_chaine else choix[i]["valeur"]
		menu.add_item(str(choix[i]["libelle"]))
		menu.set_item_metadata(i, range)
		menu.set_item_tooltip(i, str(choix[i]["libelle"]))
		if _memes(range, valeur):
			rang_actuel = i
	if rang_actuel < 0:
		menu.add_item("(valeur actuelle : %s)" % str(valeur))
		menu.set_item_metadata(menu.item_count - 1, valeur)
		rang_actuel = menu.item_count - 1
	menu.selected = rang_actuel
	menu.item_selected.connect(
		func(index: int) -> void: ecrire(nom, menu.get_item_metadata(index))
	)
	return menu


## Les choix d'une énumération, dans l'ordre, avec leur libellé et la valeur qu'ils rangent.
##
## ⚠️ `en_texte` DÉCIDE DE CE QUI SE RANGE, et c'est toute la différence entre les deux familles de listes : un
## énuméré d'ENTIERS range le RANG de chaque mot (sa valeur), tandis qu'une liste de MOTS (`Array[String]` avec un
## `@export_enum`) range le mot lui-même — c'est elle que le jeu relit (`DefinitionClasse.armes_maitrisees`).
func _choix(indices: String, en_texte: bool = false) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	var parties := indices.split(",", false)
	for i in range(parties.size()):
		var partie := parties[i]
		# ⚠️ PAS DE VARIABLE NOMMÉE « position » ICI : c'est une propriété de `Control`, et la masquer fait taire Godot
		# d'un avertissement à chaque exécution de l'écran.
		var rang := partie.rfind(":")
		if rang > 0:
			var valeur_txt := partie.substr(rang + 1)
			if valeur_txt.is_valid_int():
				liste.append({"libelle": partie.substr(0, rang), "valeur": valeur_txt.to_int()})
				continue
		# ⚠️ ÉCRIT EN DEUX TEMPS, ET NON EN TERNAIRE : les deux branches n'ont pas le même type (le MOT d'une liste de
		# chaînes, le RANG d'une énumération d'entiers), et ce projet traite en avertissement un ternaire dont les deux
		# branches ne s'accordent pas — l'avertissement apparaissait à chaque chargement de l'écran.
		var rangee: Variant = i
		if en_texte:
			rangee = partie
		liste.append({"libelle": partie, "valeur": rangee})
	return liste


func _memes(a: Variant, b: Variant) -> bool:
	if a == null or b == null:
		return a == b
	if typeof(a) == typeof(b):
		return a == b
	# ⚠️ Un entier rangé et une valeur écrite en texte sont la même chose aux yeux du jeu (voir `Statut.categorie`).
	return str(a) == str(b)


## ==============================================================================
## LES RÉFÉRENCES (le gain le plus visible : choisir par son NOM, sans glisser un fichier)
## ==============================================================================

func _bouton_reference(nom: String, valeur: Variant, classe: String) -> Button:
	var bouton := Button.new()
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.text = _libelle_de(valeur)
	bouton.tooltip_text = "Choisir une ressource de type %s" % classe
	bouton.pressed.connect(_ouvrir_le_choix.bind(nom, classe, bouton))
	return bouton


## ⚠️⚠️ ON MONTRE LE CHEMIN COURT, COMME L'ÉCRAN LE FAIT DANS SA LISTE (« Shops/cendregarde_marchand », et non
## « res://Resources/Shops/cendregarde_marchand.tres ») : une liste de dix boutiques doit se lire d'un coup d'œil.
## LE LIBELLÉ D'UNE RESSOURCE : son chemin dans le catalogue quand elle vient d'un FICHIER…
##
## ⭐⭐⭐⭐⭐ …ET SON NOM QUAND ELLE EST INTÉGRÉE À LA FICHE (25 déc. 2026, demande de l'auteur : « ce sont soit une ressource
## que l'on crée directement à l'intérieur de la ressource mère (comme les capacités des monstres par exemple) ou un lien
## direct vers fiche capacité/sort »). Une `sub_resource` écrite DANS la fiche mère n'a aucun chemin : le formulaire
## annonçait donc « FicheCapacite (sans fichier) » — vingt fois de suite pour un monstre, sans qu'on sache laquelle on
## regarde ni laquelle on remplace. ⚠️ Or c'est le cas ORDINAIRE du bestiaire : 911 monstres sur 1058 en portent (mesuré
## le 25 déc. 2026). On nomme donc la ressource par ce qu'elle DIT d'elle-même : son NOM, et son IDENTIFIANT quand il
## diffère (« Aura de protection (abjurer_aura) ») — c'est lui qui distingue deux homonymes.
func _libelle_de(valeur: Variant) -> String:
	if valeur == null:
		return "— aucun —"
	if valeur is Resource:
		# ⚠️ LA VARIABLE NE S'APPELLE PAS `ressource` : c'est le nom de la fonction du formulaire (`ressource()`), et le
		# masquer fait un avertissement — ce projet les traite en erreurs.
		var fiche := valeur as Resource
		var chemin: String = fiche.resource_path
		if not chemin.is_empty():
			return chemin.trim_prefix("res://Resources/").trim_prefix("res://").trim_suffix(".tres")
		return _libelle_d_une_ressource_integree(fiche)
	return str(valeur)


## ⚠️ ON NE DEVINE RIEN : `nom` et `id` se lisent S'ILS EXISTENT (toutes les fiches du projet les portent, mais l'`id`
## d'une `DefinitionClasse` est un ÉNUMÉRÉ : on ne le garde donc que s'il est du texte). Et l'on dit « intégrée », parce que
## c'est l'information qui compte au moment d'éditer : celle-ci n'a pas de fichier à elle, et la remplacer par une du
## catalogue la détacherait de la fiche. Quand la ressource ne dit rien d'elle-même, on retombe sur sa classe, comme avant.
func _libelle_d_une_ressource_integree(fiche: Resource) -> String:
	var nom := ""
	var valeur_nom: Variant = fiche.get("nom")
	if valeur_nom != null:
		nom = str(valeur_nom)
	var identifiant := ""
	var valeur_id: Variant = fiche.get("id")
	if typeof(valeur_id) == TYPE_STRING:
		identifiant = str(valeur_id)
	var libelle := nom
	if not identifiant.is_empty() and identifiant != nom:
		libelle = identifiant if libelle.is_empty() else "%s (%s)" % [libelle, identifiant]
	if libelle.is_empty():
		libelle = fiche.get_class()
	return "%s — intégrée" % libelle


## L'INFOBULLE D'UNE LIGNE DE RÉFÉRENCE : le geste du bouton, et — pour une ressource INTÉGRÉE — ce que ce geste change.
## ⚠️ Une ressource intégrée remplacée par une du catalogue QUITTE la fiche : c'est exactement ce qu'il faut dire AVANT le
## clic, et c'est pourquoi les deux infobulles diffèrent.
func _infobulle_d_une_reference(valeur: Variant) -> String:
	if valeur is Resource and (valeur as Resource).resource_path.is_empty():
		return (
			"Cette ressource est INTÉGRÉE à cette fiche (elle n'a pas de fichier à elle). En choisir une autre du "
			+ "catalogue la remplace, et celle-ci quitte la fiche."
		)
	return "Choisir une autre ressource de ce type"


func _ouvrir_le_choix(nom: String, classe: String, bouton: Button) -> void:
	var menu := PopupMenu.new()
	add_child(menu)
	var chemins := _candidats_pour(classe)
	menu.add_item("— aucun —", 0)
	menu.add_separator()
	for i in range(chemins.size()):
		menu.add_item(chemins[i].trim_prefix("res://"), i + 1)
	if chemins.is_empty():
		menu.add_item("(aucune ressource de ce type dans la table)", -1)
		menu.set_item_disabled(menu.item_count - 1, true)
	menu.id_pressed.connect(_choisir.bind(nom, chemins, menu))
	menu.position = bouton.global_position + Vector2(0, bouton.size.y)
	menu.popup()


func _choisir(identifiant: int, nom: String, chemins: Array[String], menu: PopupMenu) -> void:
	menu.queue_free()
	if identifiant == 0:
		ecrire(nom, null)
		return
	if identifiant > 0 and identifiant <= chemins.size():
		var charge: Resource = load(chemins[identifiant - 1]) as Resource
		if charge != null:
			ecrire(nom, charge)


## LES CANDIDATS D'UNE CLASSE : tous les `.tres` de tous les dossiers que la table lui connaît, balayés une fois puis
## gardés. ⚠️ Un type que la table ne connaît pas (une texture, une scène) n'a pas de dossier : la liste est vide, et on
## le DIT à l'écran plutôt que de faire semblant.
func _candidats_pour(classe: String) -> Array[String]:
	if _candidats.has(classe):
		return _candidats[classe]
	var trouves: Array[String] = CatalogueDeDonnees.fichiers(CatalogueDeDonnees.dossiers_pour(classe))
	_candidats[classe] = trouves
	return trouves


## ==============================================================================
## LES TABLEAUX
## ==============================================================================

## ⚠️⚠️ TROIS SORTS POUR UN TABLEAU, SELON CE QU'IL CONTIENT :
##   • des RÉFÉRENCES (des `.tres`) — le cas qu'on venait chercher : la liste des boutiques d'un lieu, le stock d'une
##     boutique. Chaque ligne se remplace par le choix d'une autre ressource, et se retire ;
##   • des VALEURS D'ÉNUMÉRATION (les classes autorisées d'un objet, les types rachetés d'une boutique) — une case à
##     cocher par valeur possible, ce qui évite d'écrire « 0, 2, 4 » à la main ;
##   • des valeurs SIMPLES (des textes, des nombres) — une ligne par valeur, dans un champ de texte.
## Le reste (tableaux de dictionnaires, tableaux d'objets sans classe) s'affiche en LECTURE SEULE avec son compte.
## ⚠️⚠️ LES TABLEAUX SONT ANNONCÉS PAR `PROPERTY_HINT_TYPE_STRING` (23), ET NON PAR `PROPERTY_HINT_ARRAY_TYPE` (31) —
## mesuré le 24 déc. 2026, parce que la liste des propriétés les donnait d'abord en TEXTE BRUT : « res://…/boutique.tres
## <Resource#-9223…> ». `ARRAY_TYPE` est le drapeau d'une ANNOTATION (`@export`), pas celui qu'une fiche rapportée porte ;
## les deux sont acceptés ici, mais c'est le 23 qui arrive vraiment.
## ⚠️⚠️ `hint_string` D'UN TABLEAU EST « type_élément/type_contrainte:classe » (« 24/17:FicheBoutique » = une liste
## d'objets, contraints à une ressource de classe FicheBoutique ; « 2/2:Arme:0,… » = une liste d'entiers, avec les
## libellés d'une énumération). Le type du PREMIER nombre décide de tout.
func _tableau(nom: String, valeur: Variant, indices: String) -> Control:
	if not _est_une_liste(valeur):
		return _lecture_seule("—")
	var tableau := _tableau_de(nom)
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 2)
	_listes[nom] = boite
	var sous_type: int = TYPE_NIL if indices.is_empty() else _sous_type(indices)
	# ⚠️⚠️ LE TYPE EST DÉCLARÉ À LA MAIN, ET C'EST NÉCESSAIRE : un `var choix := … if condition else []` fait inférer le
	# type de la PREMIÈRE branche (`Array[Dictionary]`) et la seconde (`[]`, une `Array` nue) le fait échouer à
	# l'exécution — la fabrication du formulaire s'arrêtait là, et tous les champs suivants manquaient à l'appel.
	var choix: Array[Dictionary] = []
	# ⭐⭐⭐⭐ UNE ÉNUMÉRATION SE PROPOSE AUSSI SUR UNE CHAÎNE (25 déc. 2026). `@export_enum` posé sur un `Array[String]`
	# annonce ses mots dans le `hint_string` du tableau — « 4/2:épée,hache,masse,… » —, et la valeur à ranger est alors LE
	# MOT, pas son rang. C'est le cas de `DefinitionClasse.armes_maitrisees` (les familles d'armes qu'une classe sait
	# manier), que l'auteur cochait jusqu'ici dans un champ de texte libre alors qu'un menu peut les proposer.
	# ⚠️⚠️ LE RISQUE DE SE TROMPER DE VALEUR EST RÉEL : `_choix` rend le RANG pour les énumérés d'entiers, et le ranger
	# dans une liste de chaînes ne planterait pas — la classe ne maîtriserait simplement plus jamais rien. D'où le second
	# paramètre, et l'essai qui coche pour de vrai.
	if sous_type == TYPE_STRING and not _noms_du_sous_type(indices).is_empty():
		choix = _choix(_noms_du_sous_type(indices), true)
		# ⭐⭐⭐⭐⭐ LES DEUX MOITIÉS DU MENU (25 déc. 2026) : les mots sont DÉJÀ tous là — c'est la FICHE qui complète son
		# `hint_string` avec les états du catalogue, et l'inspecteur de Godot lit le même. Il ne reste donc à l'écran
		# qu'à SÉPARER ce qui vient du code de ce qui vient des données.
		_separer_les_deux_moities(choix)
	elif sous_type == TYPE_INT and not _noms_du_sous_type(indices).is_empty():
		choix = _choix(_noms_du_sous_type(indices))
	if sous_type == TYPE_OBJECT:
		_remplir_les_references(boite, tableau, nom)
	elif not choix.is_empty():
		_remplir_les_choix(boite, tableau, nom, choix)
	elif sous_type == TYPE_DICTIONARY or sous_type == TYPE_ARRAY or sous_type == TYPE_OBJECT:
		boite.add_child(_lecture_seule("%d entrées — à régler dans l'inspecteur de Godot" % tableau.size()))
	else:
		_remplir_les_valeurs(boite, tableau, nom, sous_type)
	return boite


func _remplir_les_references(boite: VBoxContainer, tableau: Array, nom: String) -> void:
	if tableau.is_empty():
		boite.add_child(_lecture_seule("— aucune —"))
	for i in range(tableau.size()):
		var ligne := HBoxContainer.new()
		ligne.add_theme_constant_override("separation", 6)
		var bouton := Button.new()
		bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bouton.text = _libelle_de(tableau[i])
		bouton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bouton.tooltip_text = _infobulle_d_une_reference(tableau[i])
		bouton.pressed.connect(_remplacer_depuis_un_choix.bind(nom, i))
		ligne.add_child(bouton)
		var retirer := Button.new()
		retirer.text = "✕"
		retirer.tooltip_text = "Retirer cette entrée de la liste"
		retirer.pressed.connect(func() -> void: retirer_de(nom, i))
		ligne.add_child(retirer)
		boite.add_child(ligne)
	var ajouter := Button.new()
	ajouter.text = "＋ Ajouter une entrée"
	ajouter.pressed.connect(_ajouter_depuis_un_choix.bind(nom))
	boite.add_child(ajouter)


## ⭐⭐⭐⭐⭐ LE TITRE QUI SÉPARE LES DEUX MOITIÉS D'UN MENU (25 déc. 2026). Soixante cases d'affilée ne se lisent pas : le
## titre se pose donc devant le premier mot qui NE VIENT PAS DU CODE — c'est-à-dire juste après `GameConstants.
## TYPES_D_EFFET`, dont le compte est connu.
##
## ⚠️⚠️ CE QUI REND CECI POSSIBLE EST L'ORDRE DE `Statuts.get_vocabulaire_des_types_d_effet` : les mots du moteur
## d'abord (dans l'ordre de la constante), puis ceux du catalogue. `Tests/test_types_d_effet.gd` le vérifie — sans quoi
## le titre se poserait au mauvais endroit, au milieu des types de dégâts.
##
## ⭐⭐⭐⭐⭐ ET LE CHAMP SE RECONNAÎT TOUT SEUL, SUR CE QU'IL PROPOSE (25 déc. 2026 — remarque de l'auteur, devant le
## nombre de recopies à tenir : « ça ferait deux listes de plus à maintenir et éprouver dans le test »). Un menu a deux
## moitiés QUAND IL COMMENCE PAR LES MOTS DU MOTEUR, dans l'ordre de `GameConstants.TYPES_D_EFFET` : c'est le cas des
## TROIS champs `types` (ceux d'une capacité et d'un effet, et les `types_vises` de ce dernier) ET des clés des TROIS
## dictionnaires de `bonus_sauvegarde_contre` (classe, race, objet), et d'aucun autre — les familles d'armes, elles,
## commencent par « épée ». ⚠️ La clé `tout`, elle, atterrit à la fin de la seconde moitié (le catalogue la porte après
## les états) : le titre tombe donc juste après les mots du moteur, ce qui est bien là où l'auteur le veut.
##
## ⚠️⚠️ ON NE TIENT DONC AUCUNE LISTE DE NOMS DE CHAMPS : un champ de plus qui parlera cette langue aura son titre tout
## seul, et RENOMMER un champ ne le fera pas disparaître de l'écran.
##
## ⭐ Et un mot HORS MENU, ajouté après par `_remplir_les_choix` (une fiche qui cite un état disparu), n'est pas marqué :
## le titre ne bouge pas de place.
func _separer_les_deux_moities(choix: Array[Dictionary]) -> void:
	# ⚠️ LE COMPTE SE LIT SUR LA CONSTANTE, jamais écrit en clair : c'est elle qui décide où finit le code.
	var du_code := GameConstants.TYPES_D_EFFET.size()
	if choix.size() <= du_code:
		return
	for i in range(du_code):
		if not _memes(choix[i]["valeur"], GameConstants.TYPES_D_EFFET[i]):
			return
	choix[du_code]["bloc"] = TITRE_DES_MOTS_DU_CATALOGUE


## ⭐⭐⭐⭐⭐ UN MENU LONG SE FILTRE (25 déc. 2026). Le vocabulaire des `types` fait une soixantaine de cases et les chercher
## à l'œil à chaque fois décourage : c'est même une des raisons pour lesquelles l'auteur éditait encore dans l'inspecteur.
## Le champ apparaît donc au-dessus des LONGUES listes (constante `MENU_LONG`), et il ne RETIRE rien : il CACHE les cases
## qui ne contiennent pas le texte (voir `_filtrer_les_cases`).
func _remplir_les_choix(boite: VBoxContainer, tableau: Array, nom: String, choix: Array[Dictionary]) -> void:
	if choix.size() >= MENU_LONG:
		var filtre := LineEdit.new()
		filtre.placeholder_text = "filtrer ces %d mots…" % choix.size()
		filtre.tooltip_text = "Tape quelques lettres : les cases qui ne les contiennent pas se cachent. Rien n'est retiré, "
		filtre.tooltip_text += "et les cases déjà cochées gardent leur coche."
		filtre.text_changed.connect(_filtrer_les_cases.bind(boite))
		boite.add_child(filtre)
	# ⚠️ LES CHOIX PEUENT VENIR DE DEUX MOITIÉS (le moteur, puis le catalogue) : un dictionnaire qui porte un `bloc`
	# annonce le titre à poser AVANT ses cases, et le titre n'apparaît qu'une fois, au premier d'entre eux.
	var bloc_courant := ""
	for i in range(choix.size()):
		var bloc := str(choix[i].get("bloc", ""))
		if bloc != bloc_courant:
			bloc_courant = bloc
			if not bloc.is_empty():
				boite.add_child(_titre_du_bloc(bloc))
		_ajouter_une_case(boite, nom, str(choix[i]["libelle"]), choix[i]["valeur"], tableau.has(choix[i]["valeur"]))
	# ⚠️⚠️ ET TOUT CE QUE LA LISTE NE CONNAÎT PAS SE MONTRE AUSSI, COCHÉ (25 déc. 2026). C'est la règle déjà écrite pour
	# les choix d'une valeur simple (« si la valeur actuelle n'est pas dans la liste, on l'AJOUTE au menu plutôt que de la
	# remplacer »), et ici elle est vitale : AUCUNE liste n'est fermée. Depuis que le catalogue complète le menu des
	# `types`, ce qui reste dehors est un mot qu'une fiche PORTE ENCORE alors qu'il a quitté le catalogue (un état
	# renommé ou retiré, une valeur d'une autre version) — et c'est justement celui que l'auteur doit voir : sans cette
	# ligne, ouvrir la fiche CACHERAIT ce mot, l'auteur croirait l'avoir perdu, et un formulaire qui ne montre pas ce
	# qu'il enregistre est pire qu'un champ libre.
	for valeur in tableau:
		var connue := false
		for i in range(choix.size()):
			if _memes(choix[i]["valeur"], valeur):
				connue = true
				break
		if not connue:
			_ajouter_une_case(boite, nom, str(valeur), valeur, true)


## UNE CASE À COCHER, avec ce qu'elle écrit : c'est le seul geste de ces listes, et il est ici pour les deux familles
## de cases (celles du menu, et celles des mots hors menu).
func _ajouter_une_case(boite: VBoxContainer, nom: String, libelle: String, valeur: Variant, cochee: bool) -> void:
	var case := CheckBox.new()
	case.text = libelle
	case.button_pressed = cochee
	case.toggled.connect(
		func(actif: bool) -> void: cocher_dans(nom, valeur, actif)
	)
	boite.add_child(case)


## LE TITRE D'UNE MOITIÉ DU MENU (les mots qui viennent des DONNÉES). ⚠️ Il est grisé pour se lire comme une SÉPARATION et
## non comme un mot à cocher, et son infobulle dit d'où il vient : sans cela, l'auteur verrait deux fois « poison » dans
## un menu déroulant de soixante cases sans comprendre pourquoi.
func _titre_du_bloc(texte: String) -> Label:
	var titre := Label.new()
	titre.text = texte
	titre.modulate = Color(1, 1, 1, 0.65)
	titre.tooltip_text = "Ces mots viennent des DONNÉES du catalogue (Resources/Statuts) : ils s'écrivent dans le même "
	titre.tooltip_text += "champ, et un état nouveau apparaît ici tout seul."
	return titre


func _remplir_les_valeurs(boite: VBoxContainer, tableau: Array, nom: String, sous_type: int) -> void:
	var champ := TextEdit.new()
	var lignes: Array[String] = []
	for element in tableau:
		lignes.append(str(element))
	champ.text = "\n".join(lignes)
	champ.custom_minimum_size = Vector2(0, 24 + 20 * clampi(tableau.size(), 2, 8))
	champ.wrap_mode = TextEdit.LINE_WRAPPING_NONE
	champ.tooltip_text = "Une valeur par ligne"
	champ.text_changed.connect(_ecrire_les_valeurs.bind(nom, sous_type, champ))
	boite.add_child(champ)


func _ecrire_les_valeurs(nom: String, sous_type: int, champ: TextEdit) -> void:
	var valeurs: Array = []
	for ligne in champ.text.split("\n"):
		var texte := ligne.strip_edges()
		if texte.is_empty():
			continue
		if sous_type == TYPE_INT and texte.is_valid_int():
			valeurs.append(texte.to_int())
		elif sous_type == TYPE_FLOAT and texte.is_valid_float():
			valeurs.append(texte.to_float())
		else:
			valeurs.append(texte)
	# ⚠️ PAR LA PORTE DES LISTES, et non par `ecrire` : un champ `PackedStringArray` réglé dans ce champ de texte doit
	# RESTER un `PackedStringArray` (voir `_reposer_la_liste`).
	_reposer_la_liste(nom, valeurs)


func _ajouter_depuis_un_choix(nom: String) -> void:
	var classe: String = _classe_du_champ(nom)
	var chemins := _candidats_pour(classe)
	_choisir_pour_une_liste(nom, chemins, -1, classe)


func _remplacer_depuis_un_choix(nom: String, index: int) -> void:
	var classe: String = _classe_du_champ(nom)
	var chemins := _candidats_pour(classe)
	_choisir_pour_une_liste(nom, chemins, index, classe)


func _choisir_pour_une_liste(nom: String, chemins: Array[String], index: int, classe: String) -> void:
	var menu := PopupMenu.new()
	add_child(menu)
	for i in range(chemins.size()):
		menu.add_item(chemins[i].trim_prefix("res://"), i)
	if chemins.is_empty():
		menu.add_item("(aucune ressource de type %s dans la table)" % classe, -1)
		menu.set_item_disabled(0, true)
	menu.id_pressed.connect(_prendre_pour_la_liste.bind(nom, chemins, index, menu))
	menu.popup()
	menu.position = get_global_mouse_position()


func _prendre_pour_la_liste(identifiant: int, nom: String, chemins: Array[String], index: int, menu: PopupMenu) -> void:
	menu.queue_free()
	if identifiant < 0 or identifiant >= chemins.size():
		return
	var charge: Resource = load(chemins[identifiant]) as Resource
	if charge == null:
		return
	if index < 0:
		ajouter_dans(nom, charge)
	else:
		remplacer_dans(nom, index, charge)


## LA CLASSE ATTENDUE PAR LE TABLEAU D'UN CHAMP, relue sur la propriété : c'est elle qui décide quels candidats proposer.
func _classe_du_champ(nom: String) -> String:
	for propriete in _ressource.get_property_list():
		if str(propriete["name"]) == nom:
			return _classe_du_tableau(str(propriete["hint_string"]))
	return ""


func _tableau_de(propriete: String) -> Array:
	var valeur: Variant = _valeur_de(propriete)
	if valeur is Array:
		return valeur as Array
	if _est_une_liste(valeur):
		return Array(valeur)
	return []


## LA VALEUR BRUTE D'UN CHAMP DANS LA RESSOURCE — `null` quand il n'y a pas de ressource, jamais une exception : toutes les
## portes d'écriture commencent par là, et aucune ne doit tomber sur une fiche fermée.
func _valeur_de(propriete: String) -> Variant:
	return null if _ressource == null else _ressource.get(propriete)


## ⭐⭐⭐⭐⭐ TOUT CE QUI SE CONDUIT COMME UNE LISTE, ET IL Y EN A DEUX FAMILLES (25 déc. 2026) : le `Array` ordinaire, et
## les tableaux COMPACTÉS de Godot (`PackedStringArray`, `PackedInt32Array`, `PackedVector2Array`…) que les fiches
## utilisent AUSSI — les listes d'états du bestiaire et des capacités en sont pleines. ⚠️ Sans ce test, une fiche qui
## portait `statuts_immunises` affichait « — » dans deux champs différents, et l'auteur n'y pouvait rien cocher.
##
## ⚠️⚠️ LES TYPES COMPACTÉS SE SUIVENT DANS L'ÉNUMÉRATION DE GODOT (`TYPE_PACKED_BYTE_ARRAY` … `TYPE_PACKED_COLOR_ARRAY`,
## sans trou entre eux) : c'est ce que dit ce test, et non une liste de neuf noms à tenir à jour.
func _est_une_liste(valeur: Variant) -> bool:
	var type := typeof(valeur)
	if type == TYPE_ARRAY:
		return true
	return type >= TYPE_PACKED_BYTE_ARRAY and type <= TYPE_PACKED_COLOR_ARRAY


## ⭐⭐⭐⭐⭐ REPOSER UNE LISTE **DANS LE TYPE OÙ ON L'A PRISE** (25 déc. 2026). C'est la règle qui protège le jeu : une fiche
## qui déclare `PackedStringArray` et recevrait un `Array` ne planterait pas, mais le champ changerait de type à
## l'enregistrement — et le prochain `@export` de la fiche, ou une comparaison avec une autre liste, se comporterait
## autrement. Le tableau se relit donc sur la valeur ACTUELLE de la ressource, et se rend sous la même forme.
##
## ⚠️⚠️ UN TABLEAU ORDINAIRE SE REPOSE TEL QUEL, sans passer par `type_convert` : celui-ci lui ferait perdre le type de
## ses ÉLÉMENTS (`Array[String]` deviendrait une `Array` nue), et c'est justement ce type que les fiches attendent.
func _reposer_la_liste(propriete: String, valeurs: Array) -> void:
	var actuel: Variant = _valeur_de(propriete)
	var type: int = typeof(actuel)
	if actuel == null or type == TYPE_ARRAY:
		ecrire(propriete, valeurs)
		return
	ecrire(propriete, type_convert(valeurs, type))


## LA LISTE D'UN TABLEAU SE REBÂTIT APRÈS CHAQUE CHANGEMENT : c'est le prix pour que la ligne ajoutée apparaisse tout de
## suite, et pour que le retrait ne laisse pas une ligne morte à l'écran. ⭐ Depuis le 25 déc. 2026 elle sert AUSSI les
## dictionnaires (ajouter une entrée, renommer sa clé, la retirer), par le même chemin : on refabrique le bloc par son
## constructeur (`_tableau` ou `_dictionnaire`) et l'on transplante ses enfants. Une seule règle décide donc, une fois,
## comment un champ se montre — celle qui vient de lire la ressource.
func _rebatir_la_liste(propriete: String) -> void:
	var boite: Variant = _listes.get(propriete, null)
	if boite == null or not (boite is VBoxContainer):
		return
	var conteneur := boite as VBoxContainer
	for enfant in conteneur.get_children():
		conteneur.remove_child(enfant)
		enfant.queue_free()
	var valeur: Variant = _valeur_de(propriete)
	var neuf: Control = null
	if _est_une_liste(valeur):
		neuf = _tableau(propriete, valeur, _indices_de(propriete))
	elif valeur is Dictionary:
		neuf = _dictionnaire(propriete, valeur, _indices_de(propriete))
	if neuf == null:
		return
	for enfant in neuf.get_children():
		neuf.remove_child(enfant)
		conteneur.add_child(enfant)
	# ⚠️⚠️ ON REMET LA CASE DU FORMULAIRE EN PLACE APRÈS AVOIR TRANSPLANTÉ : le constructeur (`_tableau`, `_dictionnaire`)
	# vient d'inscrire son bloc NEUF dans `_listes`, et ce bloc va être libéré dans la foulée. Sans cette ligne, le
	# prochain rebâtissage parlerait à un nœud déjà mort — et c'est le cas d'un AJOUT SUIVI D'UN RETRAIT, le geste le plus
	# naturel qui soit. (Les enfants, eux, ont été reparentés dans `conteneur`, qui vit, lui, aussi longtemps que l'écran.)
	_listes[propriete] = conteneur
	neuf.queue_free()


## CACHER CE QUI NE CONTIENT PAS LE TEXTE — la seule action du filtre, et elle ne RETIRE rien : une case cachée garde sa
## coche et reste dans le formulaire, donc ce que l'écran montre est toujours ce qu'il enregistre.
## ⚠️ Le titre des deux moitiés se cache aussi pendant qu'on filtre : la liste n'est plus celle du catalogue, et un titre
## planté au milieu d'un filtré mentirait sur ce qui suit.
func _filtrer_les_cases(texte: String, boite: VBoxContainer) -> void:
	var cherche := texte.strip_edges().to_lower()
	for enfant in boite.get_children():
		if enfant is CheckBox:
			var case := enfant as CheckBox
			case.visible = cherche.is_empty() or case.text.to_lower().contains(cherche)
		elif enfant is Label:
			(enfant as Label).visible = cherche.is_empty()


## ==============================================================================
## LES DICTIONNAIRES
## ==============================================================================

## ⭐⭐⭐⭐⭐ UN DICTIONNAIRE SE SAISIT ICI EN LIGNES « clé : valeur » (25 déc. 2026 — demande de l'auteur : « Pour l'éditeur
## oui le but c'est de le rendre plus attractif et pratique pour l'édition (pour le moment j'utilise encore l'inspecteur
## plus rapide) »). C'est ce qui rend le bonus de sauvegarde réglable DANS l'éditeur : `bonus_sauvegarde_contre` est un
## `Dictionary[String, int]` — « +2 contre le feu, -1 contre le froid » — et ce couple ne se lisait que dans l'inspecteur.
##
## ⚠️⚠️ LA RÈGLE EST CELLE DES TYPES DE GODOT, PAS UNE LISTE DE NOMS DE CHAMPS : un dictionnaire s'édite quand son `hint`
## annonce ses types (`PROPERTY_HINT_DICTIONARY_TYPE`, ce qu'un `@export var d: Dictionary[String, int]` écrit TOUT SEUL)
## ET que ces types sont SIMPLES — une clé de texte, une valeur nombre, texte ou booléen. ⚠️ Tout le reste reste en
## LECTURE SEULE avec son compte d'entrées, et l'infobulle dit où aller : on ne propose jamais de saisir à moitié ce qu'on
## ne saurait pas relire.
func _dictionnaire(nom: String, valeur: Variant, indices: String) -> Control:
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 2)
	_listes[nom] = boite
	if _type_du_dictionnaire_est_simple(indices) and valeur is Dictionary:
		_remplir_le_dictionnaire(boite, nom)
	else:
		var compte: int = (valeur as Dictionary).size() if valeur is Dictionary else 0
		boite.add_child(_lecture_seule("%d entrées — à régler dans l'inspecteur de Godot" % compte))
	return boite


## LES LIGNES D'UN DICTIONNAIRE, RELUES SUR LA RESSOURCE : c'est ce qui fait apparaître une entrée ajoutée tout de suite,
## et disparaître celle qu'on vient de retirer (même mécanique que les tableaux, voir `_rebatir_la_liste`).
func _remplir_le_dictionnaire(boite: VBoxContainer, nom: String) -> void:
	var dico := _dictionnaire_de(nom)
	var indices := _indices_de(nom)
	var choix := _choix(_cles_du_dictionnaire(indices), _type_des_cles_du_dictionnaire(indices) != TYPE_INT)
	if dico.is_empty():
		boite.add_child(_lecture_seule("— aucune entrée —"))
	for cle in dico.keys():
		boite.add_child(_ligne_du_dictionnaire(nom, cle, dico[cle], choix))
	var ajouter := Button.new()
	ajouter.text = "＋ Ajouter une entrée"
	ajouter.tooltip_text = "Ajoute une entrée, à zéro (le montant peut être négatif)"
	var type_de_la_cle := _type_des_cles_du_dictionnaire(indices)
	# ⚠️ QUAND LE MENU DES CLÉS EST ÉPUISÉ, IL N'Y A PLUS RIEN À PROPOSER : le bouton se grise au lieu de créer une entrée
	# au hasard, qui écraserait une clé existante.
	# ⚠️⚠️ ET ON N'AJOUTE QUE CE DONT ON SAIT ÉCRIRE LA CLÉ (25 déc. 2026) : un mot du menu, ou un mot TAPÉ (une clé de
	# texte). Le NIVEAU d'une expertise (un entier) et la CASE d'un terrain de combat (`(3, 4)`) ne s'inventent pas, et une
	# entrée ajoutée sans clé serait refusée par la fiche, sans un mot : le bouton se grise et l'infobulle dit où aller.
	ajouter.disabled = (
		(not choix.is_empty() and _cle_libre(choix, dico) == null)
		or (choix.is_empty() and type_de_la_cle != TYPE_STRING)
	)
	if ajouter.disabled:
		ajouter.tooltip_text = "Sa clé ne s'écrit pas ici : ce dictionnaire se règle dans l'inspecteur de Godot."
	ajouter.pressed.connect(_ajouter_une_entree.bind(nom))
	boite.add_child(ajouter)


func _ligne_du_dictionnaire(nom: String, cle: Variant, valeur: Variant, choix: Array[Dictionary]) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	ligne.add_child(_cle_du_dictionnaire(nom, cle, choix))
	ligne.add_child(_valeur_d_une_entree(nom, cle, valeur))
	var retirer := Button.new()
	retirer.text = "✕"
	retirer.tooltip_text = "Retirer cette entrée du dictionnaire"
	retirer.pressed.connect(func() -> void: retirer_du_dictionnaire(nom, cle))
	ligne.add_child(retirer)
	# Le reste de la largeur : une ligne « clé : valeur » se lit à gauche, sous la colonne des noms de champs (voir les
	# largeurs du haut, et pourquoi).
	var ressort := Control.new()
	ressort.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ressort.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ligne.add_child(ressort)
	return ligne


## LA CLÉ : UN MENU QUAND LA FICHE EN CALCULE UN (le vocabulaire des types, pour un bonus de sauvegarde), UN CHAMP DE TEXTE
## SINON. ⚠️ Une clé qui n'est pas au menu RESTE VISIBLE ET SE GARDE, marquée « hors menu » : ouvrir une fiche ne réécrit
## jamais une donnée — la même règle que pour une case hors menu (voir `_remplir_les_choix`).
## ⚠️⚠️ ON NE RENOMME QUE DES CLÉS DE TEXTE (25 déc. 2026) : la case d'un terrain de combat s'écrit `(3, 4)` et les types
## de dégâts sont des ENTIERS — aucun des deux ne s'écrit dans un champ de texte, et l'y convertir écrirait une clé que la
## fiche refuserait. On montre donc la clé telle quelle, et seul son montant se règle.
func _cle_du_dictionnaire(nom: String, cle: Variant, choix: Array[Dictionary]) -> Control:
	if choix.is_empty():
		if typeof(cle) != TYPE_STRING:
			var fixe := Label.new()
			fixe.text = str(cle)
			fixe.custom_minimum_size = Vector2(LARGEUR_D_UNE_CLE, 0)
			fixe.tooltip_text = "Cette clé ne se change pas ici : ce n'est pas du texte. Seul son montant se règle."
			return fixe
		var champ := LineEdit.new()
		champ.text = str(cle)
		champ.custom_minimum_size = Vector2(LARGEUR_D_UNE_CLE, 0)
		champ.tooltip_text = "La clé de l'entrée. Entrée (ou cliquer ailleurs) la renomme."
		champ.text_submitted.connect(func(texte: String) -> void: renommer_dans(nom, cle, texte))
		# ⚠️ ET LE RENOMMAGE SE FAIT AUSSI EN QUITTANT LE CHAMP : un auteur qui tape puis clique ailleurs n'appuierait
		# jamais sur Entrée, et sa clé serait perdue sans un mot — c'est le geste le plus courant des deux.
		champ.focus_exited.connect(func() -> void:
			if champ.text != str(cle):
				renommer_dans(nom, cle, champ.text)
		)
		return champ
	var menu := OptionButton.new()
	menu.custom_minimum_size = Vector2(LARGEUR_D_UNE_CLE, 0)
	var rang := -1
	for i in range(choix.size()):
		menu.add_item(str(choix[i]["libelle"]))
		menu.set_item_metadata(i, choix[i]["valeur"])
		if _memes(choix[i]["valeur"], cle):
			rang = i
	if rang < 0:
		menu.add_item("(hors menu : %s)" % str(cle))
		menu.set_item_metadata(menu.item_count - 1, cle)
		rang = menu.item_count - 1
	menu.selected = rang
	menu.tooltip_text = "Le mot de cette entrée"
	menu.item_selected.connect(func(index: int) -> void: renommer_dans(nom, cle, menu.get_item_metadata(index)))
	return menu


## LA VALEUR : UN NOMBRE, UN TEXTE, UN BOOLÉEN — et c'est le TYPE DE LA VALEUR ACTUELLE qui décide, pas le `hint` : une
## entrée écrite depuis l'inspecteur avec un texte se règle en texte, sans que rien ne se convertisse en douce.
## ⚠️⚠️ UNE VALEUR QUI N'EST NI NOMBRE, NI TEXTE, NI BOOLÉEN RESTE EN LECTURE SEULE (25 déc. 2026) : une TABLE — les
## sauvegardes d'une classe rangent « un montant par niveau », `(3, 4)` — ne s'écrit pas dans un champ, et l'éditer
## REMPLACERAIT la table par du texte. On montre la valeur, on n'y touche pas : c'est le genre de dégât qu'on ne voit
## qu'à la relecture, quand la règle ne s'applique plus.
func _valeur_d_une_entree(nom: String, cle: Variant, valeur: Variant) -> Control:
	if not _valeur_est_simple(typeof(valeur)):
		var fixe := _lecture_seule(str(valeur))
		fixe.custom_minimum_size = Vector2(LARGEUR_D_UN_TEXTE, 0)
		fixe.tooltip_text = "Une valeur qui n'est pas un simple nombre se règle dans l'inspecteur de Godot."
		return fixe
	match typeof(valeur):
		TYPE_INT, TYPE_FLOAT:
			var nombre := SpinBox.new()
			# ⚠️ UNE PLAGE LARGE ET SYMÉTRIQUE : un bonus de sauvegarde peut être un MALUS, et c'est même son intérêt
			# (« +2 contre le feu, -1 contre le froid »). Une plage positive interdirait la moitié de la règle.
			nombre.min_value = -1000
			nombre.max_value = 1000
			# ⚠️ `1.0` ET NON `1` : un ternaire dont les deux branches ne sont pas du même type fait un avertissement dans
			# ce projet (les avertissements y sont traités en erreurs), et « entier ou flottant » n'a pas de sens ici.
			nombre.step = 1.0 if typeof(valeur) == TYPE_INT else 0.1
			nombre.custom_minimum_size = Vector2(LARGEUR_D_UN_MONTANT, 0)
			nombre.value = float(valeur)
			nombre.tooltip_text = "Le montant — un nombre négatif est un malus"
			nombre.value_changed.connect(
				func(nouvelle: float) -> void:
					# ⚠️ LE TYPE DE L'ENTRÉE EST RELU ICI, jamais deviné : ranger un flottant dans un entier de la fiche
					# ferait basculer le type du dictionnaire tout entier. On écrit donc par un `if`, et non par un
					# ternaire dont les deux branches seraient de types différents.
					if typeof(valeur) == TYPE_INT:
						poser_dans(nom, cle, int(nouvelle))
					else:
						poser_dans(nom, cle, nouvelle)
			)
			return nombre
		TYPE_BOOL:
			var case := CheckBox.new()
			case.button_pressed = bool(valeur)
			case.toggled.connect(func(actif: bool) -> void: poser_dans(nom, cle, actif))
			return case
		_:
			var champ := LineEdit.new()
			champ.text = str(valeur)
			champ.custom_minimum_size = Vector2(LARGEUR_D_UN_TEXTE, 0)
			champ.text_changed.connect(func(texte: String) -> void: poser_dans(nom, cle, texte))
			return champ


## AJOUTER UNE ENTRÉE — le quatrième geste, celui qui n'existe pas encore : on prend le premier mot LIBRE du menu, on pose
## la valeur neutre de son type, et les lignes se rebâtissent (l'entrée neuve apparaît en bas, prête à régler).
func _ajouter_une_entree(nom: String) -> void:
	var indices := _indices_de(nom)
	var choix := _choix(_cles_du_dictionnaire(indices), _type_des_cles_du_dictionnaire(indices) != TYPE_INT)
	var dico := _dictionnaire_de(nom)
	var cle: Variant = _cle_libre(choix, dico)
	if not choix.is_empty() and cle == null:
		return
	dico[cle] = _valeur_neutre(_type_des_valeurs_du_dictionnaire(indices))
	ecrire(nom, dico)
	_rebatir_la_liste(nom)


## LA PREMIÈRE CLÉ DU MENU QUI N'EST PAS DÉJÀ PRISE — `null` quand il n'y en a plus (ou quand il n'y a pas de menu : c'est
## alors l'auteur qui écrit la sienne dans le champ de texte).
## ⚠️⚠️ ELLE REND LA VALEUR DU MENU TELLE QUELLE, ET NON SON TEXTE (25 déc. 2026) : les clés d'un dictionnaire de types de
## dégâts sont des ENTIERS (« 3 » est Feu). Rendre « 3 » — la chaîne — ferait écrire une clé que la fiche refuse, sans un
## mot : le bouton d'ajout semblerait ne rien faire.
func _cle_libre(choix: Array[Dictionary], dico: Dictionary) -> Variant:
	for i in range(choix.size()):
		if not dico.has(choix[i]["valeur"]):
			return choix[i]["valeur"]
	return null


## CE QU'UNE ENTREE NEUVE PORTE, selon le type que la fiche annonce : zéro pour un nombre, vide pour un texte, faux pour un
## booléen. ⚠️ C'est la SEULE valeur qu'on écrit sans que l'auteur l'ait demandée — et c'est du « rien », pas un réglage.
## ⭐⭐ UNE VALEUR LIBRE REÇOIT LE TEXTE VIDE (25 déc. 2026) : dans un dictionnaire à valeurs libres, l'écriture vide est
## celle qui ne dit rien — une formule vide vaut 0 (`Formules.valeur`), et l'auteur la remplit aussitôt.
func _valeur_neutre(type: int) -> Variant:
	match type:
		TYPE_INT:
			return 0
		TYPE_FLOAT:
			return 0.0
		TYPE_BOOL:
			return false
		_:
			return ""


## LE DICTIONNAIRE DE LA RESSOURCE, TOUJOURS RENDU EN COPIE : `get` rend une référence, et la modifier en place changerait
## la fiche sans prévenir l'écran (voir `poser_dans`).
func _dictionnaire_de(propriete: String) -> Dictionary:
	var valeur: Variant = _valeur_de(propriete)
	if not (valeur is Dictionary):
		return {}
	return (valeur as Dictionary).duplicate()


## LA MOITIÉ « CLÉS » DU `hint_string` D'UN DICTIONNAIRE : « 4/2:feu,froid;2: » → « feu,froid ». ⚠️ C'est la PREMIÈRE des
## deux moitiés que `PROPERTY_HINT_DICTIONARY_TYPE` sépare d'un point-virgule (mesuré le 24 déc. 2026).
func _cles_du_dictionnaire(indices: String) -> String:
	var parties := indices.split(";", false)
	if parties.is_empty():
		return ""
	return _noms_du_sous_type(parties[0])


## LE TYPE DES CLÉS — la PREMIÈRE moitié : « 4/2:feu,froid;2: » → 4 (du texte), « 2/2:Tranchant:0,…;2: » → 2 (des entiers).
## ⭐ C'est lui qui décide si une entrée neuve reçoit un mot ou un rang, et sous quelle forme se lit le menu des clés.
func _type_des_cles_du_dictionnaire(indices: String) -> int:
	var parties := indices.split(";", false)
	if parties.is_empty():
		return TYPE_NIL
	return _sous_type(parties[0])


## LE TYPE DES VALEURS — la SECONDE moitié : « 4/2:feu,froid;2: » → 2 (un entier). C'est lui qui décide si l'on sait éditer
## le dictionnaire, et quelle valeur neutre une entrée neuve reçoit.
func _type_des_valeurs_du_dictionnaire(indices: String) -> int:
	var parties := indices.split(";", false)
	if parties.size() < 2:
		return TYPE_NIL
	return _sous_type(parties[1])


## SAIT-ON ÉDITER CE DICTIONNAIRE ? Il faut que la fiche ANNONCE ses types — les DEUX moitiés du `hint_string` — et que
## ses valeurs soient simples (un nombre, un texte, un booléen) OU LIBRES.
##
## ⭐⭐⭐⭐⭐ LES VALEURS LIBRES SONT ACCEPTÉES DEPUIS LE 25 déc. 2026, et c'est une demande de l'auteur (« peut-on avoir des
## dictionnaires avec uniquement un type sur la clé ou la valeur et l'autre en libre ? ») : `Dictionary[String, Variant]`
## annonce « String;Variant », donc ses CLÉS sont connues — elles ont leur menu — et ses VALEURS peuvent être un nombre, une
## formule, une table… ⚠️ Pour autant, rien ne se range au hasard : chaque entrée est éditée PAR SON TYPE RÉEL (voir
## `_valeur_d_une_entree`) et ce qui n'est ni nombre, ni texte, ni booléen reste en LECTURE SEULE — c'est ce qui empêche
## une formule rangée là de devenir du texte.
##
## ⚠️ Un `Dictionary` NU (aucune moitié annoncée, « ») rend FAUX : personne ne sait quels types il porte, et les deviner
## serait pire que de le laisser à l'inspecteur — qui, lui, sait le faire. ⚠️ ET UN DICTIONNAIRE DONT LES VALEURS SONT DES
## RESSOURCES REND FAUX AUSSI (25 déc. 2026) : c'est le cas de `FicheEntite.equipement` (`[int, FicheItem]`) et de ses
## deux tables de séries (`[String, SpriteFrames]`), désormais TYPÉS — leurs clés se nomment dans l'inspecteur, et
## l'infobulle dit ici où aller plutôt que d'inventer un moyen de choisir une ressource. Restent vraiment nus les
## dictionnaires imbriqués de `FicheNiveau`.
func _type_du_dictionnaire_est_simple(indices: String) -> bool:
	if indices.split(";", false).size() != 2:
		return false
	var type_des_valeurs := _type_des_valeurs_du_dictionnaire(indices)
	return _valeur_est_simple(type_des_valeurs) or _valeur_est_libre(type_des_valeurs)


## UNE VALEUR « LIBRE » : la fiche n'en annonce aucun type. Godot l'écrit « Variant » dans son `hint_string`, ce que
## `_type_des_valeurs_du_dictionnaire` rend 0 — le même 0 qu'un type inconnu, et c'est voulu : dans les deux cas, on ne
## sait rien de la valeur, donc on la montre sans y toucher dès qu'elle n'est pas un simple nombre.
func _valeur_est_libre(type: int) -> bool:
	return type == TYPE_NIL


func _valeur_est_simple(type: int) -> bool:
	return type == TYPE_INT or type == TYPE_FLOAT or type == TYPE_STRING or type == TYPE_BOOL


func _indices_de(propriete: String) -> String:
	for info in _ressource.get_property_list():
		if str(info["name"]) == propriete:
			return str(info["hint_string"])
	return ""


## ==============================================================================
## LA LECTURE DE LA TABLE D'INDICES (`hint_string` D'UN TABLEAU)
## ==============================================================================

## Le type des éléments d'un tableau : « 24/17:FicheBoutique » → 24 (un objet), « 2/2:Arme:0,… » → 2 (un entier),
## « 4: » → 4 (une chaîne). ⚠️ Le nombre qui suit la barre oblique n'est pas le type des éléments mais celui de la
## CONTRAINTE (une ressource) — ce qui compte ici, c'est celui d'AVANT.
## ⭐⭐ LA LECTURE VIT DANS `MenusDeLInspecteur` DEPUIS LE 25 déc. 2026, ET ELLE N'EST PLUS ÉCRITE DEUX FOIS : l'aide à la
## saisie a besoin de la même réponse pour savoir si les clés d'un dictionnaire sont des entiers — elle ne peut pas poser
## le même menu sur des mots et sur des rangs. Une seule lecture, donc, et une correction n'aura qu'un endroit où passer.
func _sous_type(indices: String) -> int:
	return MenusDeLInspecteur.type_annonce(indices)


## Ce qui suit les deux-points : le nom d'une classe pour un objet, les libellés d'une énumération pour un entier.
func _noms_du_sous_type(indices: String) -> String:
	var rang := indices.find(":")
	return "" if rang < 0 else indices.substr(rang + 1)


func _classe_du_tableau(indices: String) -> String:
	if _sous_type(indices) != TYPE_OBJECT:
		return ""
	return _noms_du_sous_type(indices)


## ==============================================================================
## LES PHRASES FRANÇAISES DES CHAMPS (`##` JUSTE AU-DESSUS DE LA DÉCLARATION, LUES DANS LE SCRIPT)
## ==============================================================================

## ⚠️⚠️ ON LIT LA SOURCE DU SCRIPT, ET SEULEMENT SES LIGNES DE PREMIÈRE COLONNE : c'est ce qui distingue un champ exporté
## (`@export var nom: String`) d'une variable locale du même nom, ou d'un commentaire écrit dans une fonction. Les
## déclarations des fiches sont toutes en colonne zéro — y compris quand l'annotation s'étale sur plusieurs lignes, car
## c'est la ligne du `var` qu'on cherche.
##
## ⚠️ ET LE MOTIF COUVRE LES DEUX FORMES DE DÉCLARATION, parce que les deux existent dans le projet : le `var nom` nu et
## le très courant `@export var nom`. Un motif qui n'aurait cherché que la première (c'était le cas) ne trouvait aucune
## phrase sur les fiches, et l'infobulle restait vide partout.
func _lire_les_phrases() -> void:
	_docs.clear()
	var classe: String = ""
	if _ressource != null and _ressource.get_script() != null:
		classe = (_ressource.get_script() as Script).get_global_name()
	if classe.is_empty():
		return
	if _docs_par_classe.has(classe):
		_docs = _docs_par_classe[classe]
		return
	_docs_par_classe[classe] = _lire_un_script(_ressource.get_script() as Script)
	_docs = _docs_par_classe[classe]


func _lire_un_script(script: Script) -> Dictionary:
	var phrases: Dictionary = {}
	if script == null or script.resource_path.is_empty():
		return phrases
	var acces := FileAccess.open(script.resource_path, FileAccess.READ)
	if acces == null:
		return phrases
	var expression := RegEx.create_from_string("^(?:var|@export[^\\n]*\\bvar)\\s+([A-Za-z_][A-Za-z0-9_]*)")
	var bloc: Array[String] = []
	while not acces.eof_reached():
		var ligne := acces.get_line()
		var nue := ligne.strip_edges()
		if ligne != nue:
			bloc.clear()
			continue
		if ligne.begins_with("##"):
			bloc.append(ligne.trim_prefix("##").strip_edges())
			continue
		var resultat := expression.search(ligne)
		if resultat != null:
			var nom: String = resultat.get_string(1)
			if not phrases.has(nom) and not bloc.is_empty():
				phrases[nom] = " ".join(bloc)
		bloc.clear()
	acces.close()
	return phrases
