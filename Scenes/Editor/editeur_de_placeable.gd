class_name EditeurDePlaceable
extends VBoxContainer

## ⭐⭐⭐ L'ÉDITEUR D'UNE FICHE DE PLACEABLE (`FichePlaceable`) — le coffre, la porte, l'autel, la statue, la
## dalle, le gardien d'une salle que l'éditeur de cartes pose sur les cases d'un donjon.
##
## Il s'ouvre depuis la TABLE DE PLACEABLES de l'éditeur de cartes (« Modifier… » sur une ligne de la palette),
## par-dessus l'écran, comme l'éditeur des rencontres & trésors (`EditeurDeTable`). C'est le MÊME esprit :
## là où l'éditeur de données (F10) montre un dictionnaire brut et l'inspecteur des champs sans contexte, ici
## chaque partie de la fiche est une section lisible, et les `Array[Dictionary]` (le butin, le butin caché, la
## rencontre du gardien) sont des LIGNES :
##   • IDENTITÉ : nom, code de grille, description, message lu à l'ouverture ;
##   • APPARENCE : image, image de face, couleur de mini-carte, tient-elle la vue (`est_face`), bloque-t-elle
##     le passage (`bloque_le_passage`) ;
##   • CHOSE CACHÉE : invisible jusqu'à l'inspection, avec son seuil, son indice et ce qu'on apprend ;
##   • SERRURE : difficulté de crochetage, compétence, clé nommée (`cle_requise`), et la solidité pour enfoncer ;
##   • PIÈGE PORTÉ : la `FichePiege`, et les dépassements du placeable (ils l'emportent champ par champ) ;
##   • USAGE : ce que fait le placeable quand on l'active — statut infligé, cible, sauvegarde, niveau d'effet,
##     répétition (`usage_unique` / `usage_delai_minutes`), et les `EffetCapacite` qu'il porte ;
##   • BUTIN : le bloc de `Butin` (or, chance des objets, tirages, objets) — le même widget `BlocDeTresor` que le
##     trésor des rencontres et celui de l'étage ;
##   • BUTIN CACHÉ : le second bloc du même genre, celui qu'une fouille (`dd_fouille`) peut encore trouver ;
##   • GARDIEN : la rencontre fixe du placeable (`rencontre_fixe`) — les créatures qu'on affronte en arrivant sur
##     sa case de boss : créature, quantité, distance.
##
## ⚠️ Les détails d'un effet (`EffetCapacite`) ou d'une fiche de piège (`FichePiege`) ne se règlent pas ici :
## ils vivent dans leur fichier, que F10 édite (familles « Effets (briques d'un pouvoir) » et « Placeables »).
## L'écran choisit la fiche, il ne recopie pas ses champs.
##
## L'écran n'écrit jamais tout seul : il modifie la fiche en mémoire et annonce `placeable_modifie` ; c'est
## « Enregistrer la fiche » (`enregistrer()`) qui écrit son fichier, et le « Enregistrer » du map creator
## l'écrit aussi (comme la fiche de rencontre de l'étage). Les clés inconnues d'une entrée (une note ajoutée à
## la main) sont conservées : on relit la copie de l'entrée et on ne touche que la clé réglée.

## La fiche a changé en mémoire (l'écran appelant suit sa marque « modifié »).
signal placeable_modifie
## Le bouton « Fermer » a été pressé — c'est l'écran qui porte le panneau qui referme.
signal demande_de_fermer

## Là où l'on cherche les images d'un placeable (les noms de fichiers sont leurs slugs).
const DOSSIER_DES_TEXTURES := "res://Assets/Textures"
## Là où l'on cherche les MODÈLES 3D d'un placeable (un sous-dossier par pack, ex. Emberdeep_dungeon).
const DOSSIER_DES_MODELES := "res://Assets/Models"
## Les dossiers où peut vivre une `FichePiege` (aucune n'existe encore dans le projet : l'écran le dit et
## laisse le piège tel qu'il est).
const DOSSIERS_DES_PIEGES: Array[String] = ["res://Resources/Placeables", "res://Resources/Pieges"]
## Les clés reconnues par `regler_gardien` — toute autre est refusée, pour qu'une faute de frappe ne crée pas
## une clé morte dans la donnée.
const CLES_DU_GARDIEN: Array[String] = ["fiche", "quantite", "distance"]
## Les extensions d'image que le choix de texture propose.
const EXTENSIONS_D_IMAGE: Array[String] = ["png", "jpg", "jpeg", "webp", "svg"]
## Les extensions de modèle 3D que le choix de modèle propose (les .gltf importés sont des PackedScene).
const EXTENSIONS_DE_MODELE: Array[String] = ["gltf", "glb"]
## La difficulté maximale qu'un curseur accepte (un seuil de d20/d100 : au-delà, c'est une faute de frappe).
const DIFFICULTE_MAX := 60

var _fiche: FichePlaceable = null
var _modifie: bool = false
var _en_rafraichissement: bool = false
## Les chemins candidats par classe, balayés une fois.
var _candidats: Dictionary = {}
## Les images du dossier des textures, ramassées une fois.
var _textures: Array[String] = []
## Les modèles 3D du dossier des modèles, ramassés une fois.
var _modeles: Array[String] = []
## Les statuts proposés par le menu de `statut_utilisation` : l'index du menu est l'index + 1 (0 = aucun).
var _statuts_ids: PackedStringArray = PackedStringArray()

# --- L'entête ---
var _titre: Label = null
var _etat: Label = null
var _btn_enregistrer: Button = null
var _problemes_label: Label = null

# --- Identité ---
var _champ_nom: LineEdit = null
var _champ_code: LineEdit = null
var _champ_description: TextEdit = null
var _champ_message: TextEdit = null

# --- Apparence ---
var _btn_texture: Button = null
var _btn_texture_face: Button = null
var _btn_modele: Button = null
var _btn_modele_ouvert: Button = null
var _couleur_carte: ColorPickerButton = null
var _case_est_face: CheckBox = null
var _case_bloque: CheckBox = null

# --- Chose cachée ---
var _case_cache: CheckBox = null
var _spin_seuil: SpinBox = null
var _champ_indice: TextEdit = null
var _champ_description_cachee: TextEdit = null

# --- Serrure ---
var _spin_serrure: SpinBox = null
var _champ_competence: LineEdit = null
var _champ_cle: LineEdit = null
var _spin_solidite: SpinBox = null

# --- Piège porté ---
var _btn_piege: Button = null
var _spin_trap_detection: SpinBox = null
var _spin_trap_desamorcage: SpinBox = null
var _case_trap_sauvegarde: CheckBox = null
var _spin_trap_dd: SpinBox = null
var _menu_trap_d20: OptionButton = null
var _menu_trap_d100: OptionButton = null

# --- Usage ---
var _menu_statut: OptionButton = null
var _menu_cible: OptionButton = null
var _case_autorise_sauvegarde: CheckBox = null
var _spin_dd_usage: SpinBox = null
var _menu_d20_usage: OptionButton = null
var _menu_d100_usage: OptionButton = null
var _spin_niveau_effet_usage: SpinBox = null
var _case_usage_unique: CheckBox = null
var _spin_delai_usage: SpinBox = null
var _section_effets: VBoxContainer = null

# --- Butin & butin caché ---
var _bloc_butin: BlocDeTresor = null
var _bloc_butin_cache: BlocDeTresor = null
var _spin_dd_fouille: SpinBox = null

# --- Gardien ---
var _section_gardien: VBoxContainer = null


func _ready() -> void:
	_construire_l_interface()
	_rafraichir_tout()


# ==============================================================================
# LA PORTE PUBLIQUE — ce que le map creator appelle
# ==============================================================================

## Montre une fiche de placeable : l'écran s'y attache et la relit. Reposer la MÊME fiche garde sa marque
## « modifié » (fermer puis rouvrir le panneau ne l'efface pas) ; une AUTRE fiche repart propre.
func poser(fiche: FichePlaceable) -> void:
	if fiche != _fiche:
		_modifie = false
	_fiche = fiche
	_rafraichir_tout()


func placeable() -> FichePlaceable:
	return _fiche


func est_modifie() -> bool:
	return _modifie


## Enregistre la fiche dans son fichier (celui que le map creator a créé, ou celui du catalogue). Rend l'erreur
## de Godot ; `OK` quand tout va bien. Une fiche sans fichier ne s'enregistre pas (et ne planterait pas).
func enregistrer() -> int:
	if _fiche == null:
		return ERR_UNCONFIGURED
	if _fiche.resource_path.is_empty():
		if _etat != null:
			_etat.text = Traduction.texte(
				"Cette fiche n'a pas de fichier : créez-en une avec « ＋ Créer… » ou enregistrez le niveau."
			)
		return ERR_UNCONFIGURED
	var erreur := ResourceSaver.save(_fiche, _fiche.resource_path)
	if erreur == OK:
		_modifie = false
		_rafraichir_l_etat()
	elif _etat != null:
		_etat.text = Traduction.texte("ÉCHEC de l'enregistrement (erreur %d) : rien n'a été écrit.") % erreur
	return erreur


## Le résumé d'un placeable, en une ligne pour la palette et les info-bulles : son code, son butin, son gardien.
static func resume(fiche: FichePlaceable) -> String:
	if fiche == null:
		return ""
	var morceaux: Array[String] = []
	var code := fiche.code.strip_edges()
	if not code.is_empty():
		morceaux.append(Traduction.texte("code %s") % code)
	if fiche.a_un_tresor():
		var or_lu := fiche.get_or_effectif().strip_edges()
		if not or_lu.is_empty():
			morceaux.append(Traduction.texte("or %s") % or_lu)
		if not fiche.table_de_tresor.is_empty():
			morceaux.append(Traduction.texte("%d objet(s)") % fiche.table_de_tresor.size())
	else:
		morceaux.append(Traduction.texte("aucun trésor propre"))
	if fiche.a_une_rencontre():
		morceaux.append(Traduction.texte("gardien : %d groupe(s)") % fiche.rencontre_fixe.size())
	if fiche.a_un_butin_cache():
		morceaux.append(Traduction.texte("butin caché (fouille %d)") % fiche.dd_fouille)
	if fiche.a_un_piege():
		morceaux.append(Traduction.texte("piège"))
	if fiche.a_un_usage():
		morceaux.append(Traduction.texte("usage"))
	return ", ".join(PackedStringArray(morceaux))


# ==============================================================================
## L'IDENTITÉ — ce que le placeable est, et ce que le joueur lit
## ==============================================================================

func regler_nom(valeur: String) -> bool:
	if _fiche == null:
		return false
	var propre := valeur.strip_edges()
	if propre == _fiche.nom:
		return false
	_fiche.nom = propre
	_signaler_modification()
	return true


func regler_code(valeur: String) -> bool:
	if _fiche == null:
		return false
	var propre := valeur.strip_edges()
	if propre == _fiche.code:
		return false
	_fiche.code = propre
	_signaler_modification()
	return true


func regler_description(valeur: String) -> bool:
	if _fiche == null:
		return false
	var propre := valeur.strip_edges()
	if propre == _fiche.description:
		return false
	_fiche.description = propre
	_signaler_modification()
	return true


func regler_message(valeur: String) -> bool:
	if _fiche == null:
		return false
	var propre := valeur.strip_edges()
	if propre == _fiche.text_message:
		return false
	_fiche.text_message = propre
	_signaler_modification()
	return true


# ==============================================================================
## L'APPARENCE
## ==============================================================================

func regler_est_face(valeur: bool) -> bool:
	if _fiche == null or _fiche.est_face == valeur:
		return false
	_fiche.est_face = valeur
	_signaler_modification()
	return true


func regler_bloque_le_passage(valeur: bool) -> bool:
	if _fiche == null or _fiche.bloque_le_passage == valeur:
		return false
	_fiche.bloque_le_passage = valeur
	_signaler_modification()
	return true


func regler_couleur_carte(couleur: Color) -> bool:
	if _fiche == null or _fiche.couleur_carte == couleur:
		return false
	_fiche.couleur_carte = couleur
	_signaler_modification()
	return true


## L'image du placeable (`de_face` = false) ou celle qui remplit sa face (`de_face` = true). `null` l'efface.
func regler_texture(texture: Texture2D, de_face: bool = false) -> bool:
	if _fiche == null:
		return false
	if de_face:
		if _fiche.texture_face == texture:
			return false
		_fiche.texture_face = texture
	else:
		if _fiche.texture == texture:
			return false
		_fiche.texture = texture
	_rafraichir_l_apparence()
	_signaler_modification()
	return true


func effacer_texture(de_face: bool = false) -> bool:
	return regler_texture(null, de_face)


## Le MODÈLE 3D du placeable (`ouvert` = false) ou celui de son état ouvert (`ouvert` = true). `null` l'efface.
func regler_modele(modele: PackedScene, ouvert: bool = false) -> bool:
	if _fiche == null:
		return false
	if ouvert:
		if _fiche.modele_ouvert == modele:
			return false
		_fiche.modele_ouvert = modele
	else:
		if _fiche.modele == modele:
			return false
		_fiche.modele = modele
	_rafraichir_l_apparence()
	_signaler_modification()
	return true


func effacer_modele(ouvert: bool = false) -> bool:
	return regler_modele(null, ouvert)


# ==============================================================================
## LA CHOSE CACHÉE
## ==============================================================================

func regler_is_hidden(valeur: bool) -> bool:
	if _fiche == null or _fiche.is_hidden == valeur:
		return false
	_fiche.is_hidden = valeur
	_signaler_modification()
	return true


func regler_seuil_detection(valeur: int) -> bool:
	if _fiche == null:
		return false
	var seuil := clampi(valeur, 0, DIFFICULTE_MAX)
	if seuil == _fiche.seuil_detection:
		return false
	_fiche.seuil_detection = seuil
	_signaler_modification()
	return true


func regler_indice(valeur: String) -> bool:
	if _fiche == null:
		return false
	var propre := valeur.strip_edges()
	if propre == _fiche.indice:
		return false
	_fiche.indice = propre
	_signaler_modification()
	return true


func regler_description_cachee(valeur: String) -> bool:
	if _fiche == null:
		return false
	var propre := valeur.strip_edges()
	if propre == _fiche.description_cachee:
		return false
	_fiche.description_cachee = propre
	_signaler_modification()
	return true


# ==============================================================================
## LA SERRURE — ce qu'il faut pour l'ouvrir
# ==============================================================================

func regler_serrure_difficulte(valeur: int) -> bool:
	if _fiche == null:
		return false
	var difficulte := clampi(valeur, 0, DIFFICULTE_MAX)
	if difficulte == _fiche.serrure_difficulte:
		return false
	_fiche.serrure_difficulte = difficulte
	_signaler_modification()
	return true


func regler_serrure_competence(valeur: String) -> bool:
	if _fiche == null:
		return false
	var propre := valeur.strip_edges()
	if propre == _fiche.serrure_competence:
		return false
	_fiche.serrure_competence = propre
	_signaler_modification()
	return true


func regler_cle_requise(valeur: String) -> bool:
	if _fiche == null:
		return false
	var propre := valeur.strip_edges()
	if propre == _fiche.cle_requise:
		return false
	_fiche.cle_requise = propre
	_signaler_modification()
	return true


func regler_dd_solidite(valeur: int) -> bool:
	if _fiche == null:
		return false
	var solidite := clampi(valeur, 0, DIFFICULTE_MAX)
	if solidite == _fiche.dd_solidite_d20:
		return false
	_fiche.dd_solidite_d20 = solidite
	_signaler_modification()
	return true


# ==============================================================================
## LE PIÈGE PORTÉ
## ==============================================================================

func regler_piege(fiche_piege: FichePiege) -> bool:
	if _fiche == null or _fiche.trap == fiche_piege:
		return false
	_fiche.trap = fiche_piege
	_rafraichir_le_piege()
	_signaler_modification()
	return true


func regler_trap_detection(valeur: int) -> bool:
	if _fiche == null:
		return false
	var seuil := clampi(valeur, 0, DIFFICULTE_MAX)
	if seuil == _fiche.trap_detection:
		return false
	_fiche.trap_detection = seuil
	_signaler_modification()
	return true


func regler_trap_desamorcage(valeur: int) -> bool:
	if _fiche == null:
		return false
	var seuil := clampi(valeur, 0, DIFFICULTE_MAX)
	if seuil == _fiche.trap_desamorcage:
		return false
	_fiche.trap_desamorcage = seuil
	_signaler_modification()
	return true


func regler_trap_sauvegarde(valeur: bool) -> bool:
	if _fiche == null or _fiche.trap_sauvegarde == valeur:
		return false
	_fiche.trap_sauvegarde = valeur
	_signaler_modification()
	return true


func regler_trap_dd_sauvegarde(valeur: int) -> bool:
	if _fiche == null:
		return false
	var dd := clampi(valeur, 0, DIFFICULTE_MAX)
	if dd == _fiche.trap_dd_sauvegarde:
		return false
	_fiche.trap_dd_sauvegarde = dd
	_signaler_modification()
	return true


func regler_trap_save_type_d20(valeur: int) -> bool:
	if _fiche == null:
		return false
	var type_sauvegarde := _type_de_sauvegarde_d20(valeur)
	if type_sauvegarde == _fiche.trap_save_type_d20:
		return false
	_fiche.trap_save_type_d20 = type_sauvegarde
	_signaler_modification()
	return true


func regler_trap_save_ability_d100(valeur: int) -> bool:
	if _fiche == null:
		return false
	var capacite := _capacite_de_sauvegarde(valeur)
	if capacite == _fiche.trap_save_ability_d100:
		return false
	_fiche.trap_save_ability_d100 = capacite
	_signaler_modification()
	return true


# ==============================================================================
## L'USAGE — ce que le placeable FAIT quand on l'active
## ==============================================================================

## L'état que l'usage inflige (un identifiant du catalogue `Statuts`), vide = aucun. Refusé s'il n'existe pas.
func regler_statut_utilisation(identifiant: String) -> bool:
	if _fiche == null:
		return false
	var propre := identifiant.strip_edges()
	if not propre.is_empty() and not Statuts.get_ids_des_fichiers().has(propre):
		return false
	if propre == _fiche.statut_utilisation:
		return false
	_fiche.statut_utilisation = propre
	_rafraichir_l_usage()
	_signaler_modification()
	return true


func regler_cible_utilisation(valeur: int) -> bool:
	if _fiche == null:
		return false
	var cible := _cible(valeur)
	if cible == _fiche.cible_utilisation:
		return false
	_fiche.cible_utilisation = cible
	_signaler_modification()
	return true


func regler_autorise_sauvegarde_utilisation(valeur: bool) -> bool:
	if _fiche == null or _fiche.autorise_sauvegarde_utilisation == valeur:
		return false
	_fiche.autorise_sauvegarde_utilisation = valeur
	_signaler_modification()
	return true


func regler_dd_sauvegarde_utilisation(valeur: int) -> bool:
	if _fiche == null:
		return false
	var dd := clampi(valeur, 0, DIFFICULTE_MAX)
	if dd == _fiche.dd_sauvegarde_utilisation:
		return false
	_fiche.dd_sauvegarde_utilisation = dd
	_signaler_modification()
	return true


func regler_save_type_d20_utilisation(valeur: int) -> bool:
	if _fiche == null:
		return false
	var type_sauvegarde := _type_de_sauvegarde_d20(valeur)
	if type_sauvegarde == _fiche.save_type_d20_utilisation:
		return false
	_fiche.save_type_d20_utilisation = type_sauvegarde
	_signaler_modification()
	return true


func regler_save_ability_d100_utilisation(valeur: int) -> bool:
	if _fiche == null:
		return false
	var capacite := _capacite_de_sauvegarde(valeur)
	if capacite == _fiche.save_ability_d100_utilisation:
		return false
	_fiche.save_ability_d100_utilisation = capacite
	_signaler_modification()
	return true


func regler_niveau_effet_utilisation(valeur: int) -> bool:
	if _fiche == null:
		return false
	var niveau := clampi(valeur, 0, 99)
	if niveau == _fiche.niveau_effet_utilisation:
		return false
	_fiche.niveau_effet_utilisation = niveau
	_signaler_modification()
	return true


func regler_usage_unique(valeur: bool) -> bool:
	if _fiche == null or _fiche.usage_unique == valeur:
		return false
	_fiche.usage_unique = valeur
	_signaler_modification()
	return true


## Le délai entre deux usages, en minutes de JEU (0 = à volonté).
func regler_usage_delai(minutes: float) -> bool:
	if _fiche == null:
		return false
	var delai := maxf(0.0, minutes)
	if delai == _fiche.usage_delai_minutes:
		return false
	_fiche.usage_delai_minutes = delai
	_signaler_modification()
	return true


## Ajoute un effet à l'usage du placeable (une ligne de plus). Rend son rang, ou -1.
func ajouter_effet_utilisation(effet: EffetCapacite) -> int:
	if _fiche == null or effet == null:
		return -1
	_fiche.effets_utilisation.append(effet)
	_rafraichir_les_effets()
	_signaler_modification()
	return _fiche.effets_utilisation.size() - 1


func retirer_effet_utilisation(index: int) -> bool:
	if _fiche == null or index < 0 or index >= _fiche.effets_utilisation.size():
		return false
	_fiche.effets_utilisation.remove_at(index)
	_rafraichir_les_effets()
	_signaler_modification()
	return true


# ==============================================================================
## LE BUTIN ET LE BUTIN CACHÉ — deux `BlocDeTresor` branchés sur la fiche
## ==============================================================================
##
## `cache` = false : le butin ordinaire (`goldvalue`, `table_de_tresor`…). `cache` = true : le butin de fouille
## (`goldvalue_cache`, `table_de_tresor_cache`…). Mêmes gestes, deux blocs — comme la fiche de rencontre et
## l'étage de `EditeurDeTable`.

## Le bloc de butin visé : celui des coffres (cache = false) ou celui de la fouille (cache = true).
func _bloc_de_butin(cache: bool = false) -> BlocDeTresor:
	return _bloc_butin_cache if cache else _bloc_butin


func regler_goldvalue(formule: String, cache: bool = false) -> bool:
	return _bloc_de_butin(cache).regler_goldvalue(formule)


func regler_chance_de_tresor(valeur: int, cache: bool = false) -> bool:
	return _bloc_de_butin(cache).regler_chance_de_tresor(valeur)


func regler_tirages_de_tresor(formule: String, cache: bool = false) -> bool:
	return _bloc_de_butin(cache).regler_tirages_de_tresor(formule)


func ajouter_objet(fiche: FicheItem, poids: int = 10, cache: bool = false) -> int:
	return _bloc_de_butin(cache).ajouter_objet(fiche, poids)


func retirer_objet(index: int, cache: bool = false) -> bool:
	return _bloc_de_butin(cache).retirer_objet(index)


func regler_objet(index: int, cle: String, valeur: Variant, cache: bool = false) -> bool:
	return _bloc_de_butin(cache).regler_objet(index, cle, valeur)


## Le seuil de FOUILLE du butin caché : 0 = rien de caché (le défaut), au-delà c'est une difficulté.
func regler_dd_fouille(valeur: int) -> bool:
	if _fiche == null:
		return false
	var dd := clampi(valeur, 0, DIFFICULTE_MAX)
	if dd == _fiche.dd_fouille:
		return false
	_fiche.dd_fouille = dd
	_signaler_modification()
	return true


# ==============================================================================
## LE GARDIEN — la rencontre fixe du placeable (`rencontre_fixe`)
## ==============================================================================

## Ajoute une créature à la rencontre du gardien : une fois, au corps à corps par défaut. Rend son rang, ou -1.
func ajouter_gardien(fiche_entite: FicheEntite) -> int:
	if _fiche == null or fiche_entite == null:
		return -1
	_fiche.rencontre_fixe.append({
		"fiche": fiche_entite, "quantite": 1, "distance": GameConstants.Distance.CLOSE
	})
	_rafraichir_le_gardien()
	_signaler_modification()
	return _fiche.rencontre_fixe.size() - 1


func retirer_gardien(index: int) -> bool:
	if _fiche == null or index < 0 or index >= _fiche.rencontre_fixe.size():
		return false
	_fiche.rencontre_fixe.remove_at(index)
	_rafraichir_le_gardien()
	_signaler_modification()
	return true


## Règle un champ d'un groupe du gardien : « fiche » (une `FicheEntite`), « quantite » (au moins 1),
## « distance » (un membre de `GameConstants.Distance`, ramené dans l'énuméré). Les clés inconnues survivent.
func regler_gardien(index: int, cle: String, valeur: Variant) -> bool:
	if _fiche == null or not CLES_DU_GARDIEN.has(cle):
		return false
	if index < 0 or index >= _fiche.rencontre_fixe.size():
		return false
	var entree: Dictionary = _fiche.rencontre_fixe[index].duplicate()
	match cle:
		"fiche":
			if not (valeur is FicheEntite):
				return false
			entree["fiche"] = valeur
		"quantite":
			entree["quantite"] = maxi(1, int(valeur))
		"distance":
			var bornes := UiDEdition.bornes_des_distances()
			entree["distance"] = clampi(int(valeur), bornes.x, bornes.y)
	if UiDEdition.memes_valeurs(entree, _fiche.rencontre_fixe[index]):
		return false
	_fiche.rencontre_fixe[index] = entree
	_signaler_modification()
	return true


# ==============================================================================
## LES REPROCHES — ce qui produirait un placeable qui ne fait rien
## ==============================================================================

func problemes() -> Array[String]:
	var liste: Array[String] = []
	if _fiche == null:
		return liste
	var nom := _fiche.nom if not _fiche.nom.strip_edges().is_empty() else Traduction.texte("cette fiche")
	if _fiche.code.strip_edges().is_empty():
		liste.append(
			Traduction.texte("⚠ « %s » n'a pas de code : impossible de la peindre sur la grille.") % nom
		)
	if _fiche.is_hidden and _fiche.seuil_detection <= 0:
		liste.append(Traduction.texte(
			"⚠ « %s » est caché sans seuil de détection : le check passif ne le repérera jamais.") % nom)
	for i in range(_fiche.rencontre_fixe.size()):
		var entree: Variant = _fiche.rencontre_fixe[i]
		if not (entree is Dictionary):
			continue
		var creature: Variant = (entree as Dictionary).get("fiche", null)
		if creature == null or not (creature is FicheEntite):
			liste.append(Traduction.texte("⚠ Gardien, groupe %d : aucune créature choisie.") % (i + 1))
	liste.append_array(_bloc_butin.problemes())
	liste.append_array(_bloc_butin_cache.problemes())
	if _fiche.dd_fouille > 0 and not _fiche.a_un_butin_cache():
		liste.append(Traduction.texte(
			"· Fouille possible (seuil %d) mais le butin caché est vide : la fouille ne trouvera rien.") % _fiche.dd_fouille)
	if not _fiche.serrure_competence.strip_edges().is_empty() and _fiche.serrure_difficulte <= 0:
		liste.append(Traduction.texte(
			"· Une compétence de crochetage est écrite (« %s ») mais la difficulté est à 0 : le placeable n'a pas de serrure.") % _fiche.serrure_competence)
	return liste


# ==============================================================================
# L'INTERFACE — bâtie en code, comme le reste des éditeurs du projet
# ==============================================================================

func _construire_l_interface() -> void:
	add_theme_constant_override("separation", 8)

	var entete := HBoxContainer.new()
	entete.add_theme_constant_override("separation", 8)
	add_child(entete)
	_titre = Label.new()
	_titre.add_theme_font_size_override("font_size", 16)
	_titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titre.clip_text = true
	_titre.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	entete.add_child(_titre)
	_etat = Label.new()
	entete.add_child(_etat)
	_btn_enregistrer = UiDEdition.bouton(Traduction.texte("Enregistrer la fiche"), func() -> void: enregistrer())
	_btn_enregistrer.tooltip_text = Traduction.texte(
		"Écrire la fiche de placeable dans son fichier .tres. Le « Enregistrer » du map creator l'écrit aussi."
	)
	entete.add_child(_btn_enregistrer)
	entete.add_child(UiDEdition.bouton("Fermer", func() -> void: demande_de_fermer.emit()))

	_problemes_label = Label.new()
	_problemes_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_problemes_label.add_theme_color_override("font_color", UiDEdition.COULEUR_D_AVERTISSEMENT)
	_problemes_label.visible = false
	add_child(_problemes_label)

	var defilement := ScrollContainer.new()
	defilement.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defilement.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(defilement)
	var contenu := VBoxContainer.new()
	contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contenu.add_theme_constant_override("separation", 6)
	defilement.add_child(contenu)

	# --- IDENTITÉ ---
	contenu.add_child(UiDEdition.titre_de_section(Traduction.texte("IDENTITÉ")))
	contenu.add_child(UiDEdition.texte_d_aide(Traduction.texte(
		"Le CODE est la lettre écrite dans la grille : c'est lui qui fait peindre ce placeable par la palette. "
		+ "Un code de base (« C », « PV », « B »…) est normal pour la variante d'un objet de base — le jeu lit la "
		+ "case par la famille du code."
	)))
	var ligne_nom := HBoxContainer.new()
	ligne_nom.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_nom)
	ligne_nom.add_child(UiDEdition.etiquette(Traduction.texte("Nom (lu par le joueur)")))
	_champ_nom = LineEdit.new()
	_champ_nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_champ_nom.text_changed.connect(func(texte: String) -> void:
		if _en_rafraichissement:
			return
		regler_nom(texte)
	)
	ligne_nom.add_child(_champ_nom)
	var ligne_code := HBoxContainer.new()
	ligne_code.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_code)
	ligne_code.add_child(UiDEdition.etiquette(Traduction.texte("Code dans la grille")))
	_champ_code = LineEdit.new()
	_champ_code.custom_minimum_size = Vector2(90, 0)
	_champ_code.tooltip_text = Traduction.texte("Le code de case que peint la brosse : un seul mot, sans espace.")
	_champ_code.text_changed.connect(func(texte: String) -> void:
		if _en_rafraichissement:
			return
		regler_code(texte)
	)
	ligne_code.add_child(_champ_code)
	contenu.add_child(UiDEdition.etiquette(Traduction.texte("Description (la fiche du placeable)")))
	_champ_description = _champ_multiligne(func(texte: String) -> void: regler_description(texte))
	contenu.add_child(_champ_description)
	contenu.add_child(UiDEdition.etiquette(Traduction.texte("Message lu à l'ouverture (vide = celui des règles)")))
	_champ_message = _champ_multiligne(func(texte: String) -> void: regler_message(texte))
	contenu.add_child(_champ_message)

	# --- APPARENCE ---
	contenu.add_child(HSeparator.new())
	contenu.add_child(UiDEdition.titre_de_section(Traduction.texte("APPARENCE")))
	var ligne_texture := HBoxContainer.new()
	ligne_texture.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_texture)
	ligne_texture.add_child(UiDEdition.etiquette(Traduction.texte("Image")))
	_btn_texture = UiDEdition.bouton("", func() -> void: _choisir_une_texture(false),
		Traduction.texte("Choisir l'image du placeable (elle remplace celle de son code)."))
	_btn_texture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_texture.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_texture.clip_text = true
	ligne_texture.add_child(_btn_texture)
	ligne_texture.add_child(UiDEdition.bouton("✕", func() -> void: effacer_texture(false),
		Traduction.texte("Retirer l'image : le placeable reprend celle de son code.")))
	var ligne_face := HBoxContainer.new()
	ligne_face.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_face)
	ligne_face.add_child(UiDEdition.etiquette(Traduction.texte("Image de face")))
	_btn_texture_face = UiDEdition.bouton("", func() -> void: _choisir_une_texture(true),
		Traduction.texte("L'image qui remplit la face : avec elle, le placeable EST la face (porte dérobée, herse)."))
	_btn_texture_face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_texture_face.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_texture_face.clip_text = true
	ligne_face.add_child(_btn_texture_face)
	ligne_face.add_child(UiDEdition.bouton("✕", func() -> void: effacer_texture(true),
		Traduction.texte("Retirer l'image de face.")))
	var ligne_modele := HBoxContainer.new()
	ligne_modele.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_modele)
	ligne_modele.add_child(UiDEdition.etiquette(Traduction.texte("Modèle 3D")))
	_btn_modele = UiDEdition.bouton("", func() -> void: _choisir_un_modele(false),
		Traduction.texte("Choisir un modèle 3D (.gltf) : il remplace les images du placeable."))
	_btn_modele.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_modele.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_modele.clip_text = true
	ligne_modele.add_child(_btn_modele)
	ligne_modele.add_child(UiDEdition.bouton("✕", func() -> void: effacer_modele(false),
		Traduction.texte("Retirer le modèle : le placeable reprend ses images (ou le code garde son objet).")))
	var ligne_modele_ouvert := HBoxContainer.new()
	ligne_modele_ouvert.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_modele_ouvert)
	ligne_modele_ouvert.add_child(UiDEdition.etiquette(Traduction.texte("Modèle ouvert")))
	_btn_modele_ouvert = UiDEdition.bouton("", func() -> void: _choisir_un_modele(true),
		Traduction.texte("Le modèle montré quand le placeable est OUVERT (un coffre ouvert). Vide = un seul modèle."))
	_btn_modele_ouvert.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_modele_ouvert.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_modele_ouvert.clip_text = true
	ligne_modele_ouvert.add_child(_btn_modele_ouvert)
	ligne_modele_ouvert.add_child(UiDEdition.bouton("✕", func() -> void: effacer_modele(true),
		Traduction.texte("Retirer le modèle ouvert.")))
	var ligne_couleur := HBoxContainer.new()
	ligne_couleur.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_couleur)
	ligne_couleur.add_child(UiDEdition.etiquette(Traduction.texte("Couleur de mini-carte")))
	_couleur_carte = ColorPickerButton.new()
	_couleur_carte.edit_alpha = true
	_couleur_carte.custom_minimum_size = Vector2(64, 24)
	_couleur_carte.focus_mode = Control.FOCUS_NONE
	_couleur_carte.tooltip_text = Traduction.texte("La couleur du placeable sur la mini-carte, une fois révélé. Transparent = aucune.")
	_couleur_carte.color_changed.connect(func(couleur: Color) -> void:
		if _en_rafraichissement:
			return
		regler_couleur_carte(couleur)
	)
	ligne_couleur.add_child(_couleur_carte)
	_case_est_face = _case(Traduction.texte("Tient la vue (occupe la face, comme un mur)"), func(actif: bool) -> void:
		regler_est_face(actif)
	)
	contenu.add_child(_case_est_face)
	_case_est_face.tooltip_text = Traduction.texte("Vrai : le placeable occupe la face que l'on regarde et bouche la vue (une porte, un autel massif). Faux : il est posé au sol.")
	_case_bloque = _case(Traduction.texte("Bloque le passage tant qu'il n'est pas ouvert"), func(actif: bool) -> void:
		regler_bloque_le_passage(actif)
	)
	contenu.add_child(_case_bloque)

	# --- CHOSE CACHÉE ---
	contenu.add_child(HSeparator.new())
	contenu.add_child(UiDEdition.titre_de_section(Traduction.texte("CHOSE CACHÉE")))
	contenu.add_child(UiDEdition.texte_d_aide(Traduction.texte(
		"Invisible tant qu'on ne l'a pas repéré : le check passif donne un INDICE, l'inspection (Fouiller) le RÉVÈLE."
	)))
	_case_cache = _case(Traduction.texte("Caché (invisible avant d'être trouvé)"), func(actif: bool) -> void:
		regler_is_hidden(actif)
	)
	contenu.add_child(_case_cache)
	var ligne_seuil := HBoxContainer.new()
	ligne_seuil.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_seuil)
	ligne_seuil.add_child(UiDEdition.etiquette(Traduction.texte("Seuil de détection (0 = en évidence)")))
	_spin_seuil = UiDEdition.spin(0, DIFFICULTE_MAX, Traduction.texte("La difficulté pour le repérer."))
	_spin_seuil.custom_minimum_size = Vector2(84, 0)
	_spin_seuil.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement:
			return
		regler_seuil_detection(int(valeur))
	)
	ligne_seuil.add_child(_spin_seuil)
	contenu.add_child(UiDEdition.etiquette(Traduction.texte("Indice (ce que le groupe remarque sans rien révéler)")))
	_champ_indice = _champ_multiligne(func(texte: String) -> void: regler_indice(texte))
	contenu.add_child(_champ_indice)
	contenu.add_child(UiDEdition.etiquette(Traduction.texte("Ce qu'on apprend en le révélant")))
	_champ_description_cachee = _champ_multiligne(func(texte: String) -> void: regler_description_cachee(texte))
	contenu.add_child(_champ_description_cachee)

	# --- SERRURE ---
	contenu.add_child(HSeparator.new())
	contenu.add_child(UiDEdition.titre_de_section(Traduction.texte("SERRURE")))
	var ligne_serrure := HBoxContainer.new()
	ligne_serrure.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_serrure)
	ligne_serrure.add_child(UiDEdition.etiquette(Traduction.texte("Difficulté de crochetage (0 = pas de serrure)")))
	_spin_serrure = UiDEdition.spin(0, DIFFICULTE_MAX, Traduction.texte("La difficulté pour crocheter ce placeable."))
	_spin_serrure.custom_minimum_size = Vector2(84, 0)
	_spin_serrure.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement:
			return
		regler_serrure_difficulte(int(valeur))
	)
	ligne_serrure.add_child(_spin_serrure)
	var ligne_competence := HBoxContainer.new()
	ligne_competence.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_competence)
	ligne_competence.add_child(UiDEdition.etiquette(Traduction.texte("Compétence (vide = crochetage)")))
	_champ_competence = LineEdit.new()
	_champ_competence.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_champ_competence.tooltip_text = Traduction.texte("La compétence qui l'ouvre. Vide = « crochetage ».")
	_champ_competence.text_changed.connect(func(texte: String) -> void:
		if _en_rafraichissement:
			return
		regler_serrure_competence(texte)
	)
	ligne_competence.add_child(_champ_competence)
	var ligne_cle := HBoxContainer.new()
	ligne_cle.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_cle)
	ligne_cle.add_child(UiDEdition.etiquette(Traduction.texte("Clé requise (identifiant d'objet, vide = aucune)")))
	_champ_cle = LineEdit.new()
	_champ_cle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_champ_cle.tooltip_text = Traduction.texte("L'identifiant d'un objet (FicheItem.id) qui l'ouvre. Vide = seul le crochetage ouvre.")
	_champ_cle.text_changed.connect(func(texte: String) -> void:
		if _en_rafraichissement:
			return
		regler_cle_requise(texte)
	)
	ligne_cle.add_child(_champ_cle)
	var ligne_solidite := HBoxContainer.new()
	ligne_solidite.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_solidite)
	ligne_solidite.add_child(UiDEdition.etiquette(Traduction.texte("Solidité — difficulté pour l'enfoncer (0 = rien à forcer)")))
	_spin_solidite = UiDEdition.spin(0, DIFFICULTE_MAX, Traduction.texte("La difficulté pour ÉPAULER ce placeable quand personne ne sait crocheter."))
	_spin_solidite.custom_minimum_size = Vector2(84, 0)
	_spin_solidite.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement:
			return
		regler_dd_solidite(int(valeur))
	)
	ligne_solidite.add_child(_spin_solidite)

	# --- PIÈGE PORTÉ ---
	contenu.add_child(HSeparator.new())
	contenu.add_child(UiDEdition.titre_de_section(Traduction.texte("PIÈGE PORTÉ")))
	contenu.add_child(UiDEdition.texte_d_aide(Traduction.texte(
		"Les dépassements priment CHAMP PAR CHAMP sur la fiche du piège ; 0 et AUCUNE veulent dire « je ne dis rien »."
	)))
	var ligne_piege := HBoxContainer.new()
	ligne_piege.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_piege)
	ligne_piege.add_child(UiDEdition.etiquette(Traduction.texte("Piège")))
	_btn_piege = UiDEdition.bouton("", _choisir_un_piege, Traduction.texte("Choisir la FichePiege portée par ce placeable."))
	_btn_piege.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_piege.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_btn_piege.clip_text = true
	ligne_piege.add_child(_btn_piege)
	ligne_piege.add_child(UiDEdition.bouton("✕", func() -> void: regler_piege(null), Traduction.texte("Retirer le piège.")))
	_spin_trap_detection = _ligne_de_spin(contenu, Traduction.texte("Détection ici (0 = celle de la fiche)"), 0, DIFFICULTE_MAX,
		func(valeur: int) -> void: regler_trap_detection(valeur))
	_spin_trap_desamorcage = _ligne_de_spin(contenu, Traduction.texte("Désamorçage ici (0 = celui de la fiche)"), 0, DIFFICULTE_MAX,
		func(valeur: int) -> void: regler_trap_desamorcage(valeur))
	_case_trap_sauvegarde = _case(Traduction.texte("Le piège accorde aussi une sauvegarde (si la fiche n'en donnait pas)"), func(actif: bool) -> void:
		regler_trap_sauvegarde(actif)
	)
	contenu.add_child(_case_trap_sauvegarde)
	_spin_trap_dd = _ligne_de_spin(contenu, Traduction.texte("Difficulté de la sauvegarde du piège ici (0 = celle de la fiche)"), 0, DIFFICULTE_MAX,
		func(valeur: int) -> void: regler_trap_dd_sauvegarde(valeur))
	_menu_trap_d20 = _ligne_de_menu(contenu, Traduction.texte("Type de sauvegarde d20 du piège"), GameConstants.TypeSauvegarde,
		func(valeur: int) -> void: regler_trap_save_type_d20(valeur))
	_menu_trap_d100 = _ligne_de_menu(contenu, Traduction.texte("Caractéristique de sauvegarde d100 du piège"), GameConstants.Abilities,
		func(valeur: int) -> void: regler_trap_save_ability_d100(valeur))

	# --- USAGE ---
	contenu.add_child(HSeparator.new())
	contenu.add_child(UiDEdition.titre_de_section(Traduction.texte("USAGE — QUAND ON L'ACTIVE")))
	contenu.add_child(UiDEdition.texte_d_aide(Traduction.texte(
		"Ce que le placeable FAIT quand on l'active : un autel qu'on prie, une statue qu'on touche. Sans état ni "
		+ "effet, il ne fait que ce que sa serrure, son piège et son butin disent."
	)))
	var ligne_statut := HBoxContainer.new()
	ligne_statut.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne_statut)
	ligne_statut.add_child(UiDEdition.etiquette(Traduction.texte("État infligé")))
	_menu_statut = OptionButton.new()
	_menu_statut.focus_mode = Control.FOCUS_NONE
	_menu_statut.tooltip_text = Traduction.texte("L'état du catalogue que l'usage inflige. « (aucun) » = pas d'état.")
	_menu_statut.item_selected.connect(func(rang: int) -> void:
		if _en_rafraichissement:
			return
		if rang <= 0:
			regler_statut_utilisation("")
		elif rang - 1 < _statuts_ids.size():
			regler_statut_utilisation(_statuts_ids[rang - 1])
	)
	ligne_statut.add_child(_menu_statut)
	_menu_cible = _ligne_de_menu(contenu, Traduction.texte("Cible de l'usage"), GameConstants.Target,
		func(valeur: int) -> void: regler_cible_utilisation(valeur))
	_case_autorise_sauvegarde = _case(Traduction.texte("L'usage accorde une sauvegarde"), func(actif: bool) -> void:
		regler_autorise_sauvegarde_utilisation(actif)
	)
	contenu.add_child(_case_autorise_sauvegarde)
	_spin_dd_usage = _ligne_de_spin(contenu, Traduction.texte("Difficulté de la sauvegarde de l'usage (0 = l'effet décide)"), 0, DIFFICULTE_MAX,
		func(valeur: int) -> void: regler_dd_sauvegarde_utilisation(valeur))
	_menu_d20_usage = _ligne_de_menu(contenu, Traduction.texte("Type de sauvegarde d20 de l'usage"), GameConstants.TypeSauvegarde,
		func(valeur: int) -> void: regler_save_type_d20_utilisation(valeur))
	_menu_d100_usage = _ligne_de_menu(contenu, Traduction.texte("Caractéristique de sauvegarde d100 de l'usage"), GameConstants.Abilities,
		func(valeur: int) -> void: regler_save_ability_d100_utilisation(valeur))
	_spin_niveau_effet_usage = _ligne_de_spin(contenu, Traduction.texte("Niveau d'effet de l'usage (0 = celui de l'état)"), 0, 99,
		func(valeur: int) -> void: regler_niveau_effet_utilisation(valeur))
	_case_usage_unique = _case(Traduction.texte("Utilisable UNE SEULE FOIS pour toute la partie"), func(actif: bool) -> void:
		regler_usage_unique(actif)
	)
	contenu.add_child(_case_usage_unique)
	_spin_delai_usage = _ligne_de_spin(contenu, Traduction.texte("Délai entre deux usages, en minutes de jeu (0 = à volonté)"), 0, 10080,
		func(valeur: int) -> void: regler_usage_delai(float(valeur)))
	contenu.add_child(UiDEdition.etiquette(Traduction.texte("Effets de l'usage")))
	contenu.add_child(UiDEdition.texte_d_aide(Traduction.texte(
		"Les effets s'ajoutent ici par leur fiche ; leur contenu (dégâts, soins, état…) s'édite dans son fichier, à F10."
	)))
	_section_effets = VBoxContainer.new()
	_section_effets.add_theme_constant_override("separation", 4)
	contenu.add_child(_section_effets)
	contenu.add_child(UiDEdition.bouton(
		Traduction.texte("＋ Effet"), _choisir_un_effet,
		Traduction.texte("Choisir dans res://Resources/Effects l'effet à ajouter à l'usage de ce placeable.")
	))

	# --- BUTIN ---
	contenu.add_child(HSeparator.new())
	_bloc_butin = BlocDeTresor.new(
		Traduction.texte("BUTIN (COFFRE, RÉCOMPENSE)"),
		Traduction.texte(
			"Ce que ce placeable donne quand on l'ouvre ou qu'on le fouille. Il PRIME sur le trésor de l'étage : "
			+ "tant que ce bloc ne dit rien, un coffre prend le trésor de repli du niveau. L'or tombe TOUJOURS ; "
			+ "la chance (en %) ne valide que les OBJETS ; un poids de 0 écarte un objet pour de bon."
		)
	)
	contenu.add_child(_bloc_butin)
	_bloc_butin.modifie.connect(_signaler_modification)

	# --- BUTIN CACHÉ ---
	contenu.add_child(HSeparator.new())
	contenu.add_child(UiDEdition.titre_de_section(Traduction.texte("BUTIN CACHÉ (UNIQUEMENT PAR UNE FOUILLE)")))
	contenu.add_child(UiDEdition.texte_d_aide(Traduction.texte(
		"Ce qu'une FOUILLE peut encore trouver, une fois le placeable ouvert ou examiné. Le seuil de fouille à 0 "
		+ "veut dire qu'il n'y a rien de caché, même si le bloc ci-dessous est rempli."
	)))
	_spin_dd_fouille = _ligne_de_spin(contenu, Traduction.texte("Seuil de fouille (0 = rien de caché)"), 0, DIFFICULTE_MAX,
		func(valeur: int) -> void: regler_dd_fouille(valeur))
	# ⚠️ Le titre de la section est déjà posé au-dessus (« BUTIN CACHÉ (UNIQUEMENT PAR UNE FOUILLE) ») : le bloc
	# n'en remet pas un, sinon l'écran l'afficherait deux fois.
	_bloc_butin_cache = BlocDeTresor.new(
		"",
		Traduction.texte(
			"Le butin de la fouille : mêmes règles, mêmes champs et même règle unique (Butin) que le butin ordinaire."
		)
	)
	contenu.add_child(_bloc_butin_cache)
	_bloc_butin_cache.modifie.connect(_signaler_modification)

	# --- GARDIEN ---
	contenu.add_child(HSeparator.new())
	contenu.add_child(UiDEdition.titre_de_section(Traduction.texte("GARDIEN — RENCONTRE FIXE")))
	contenu.add_child(UiDEdition.texte_d_aide(Traduction.texte(
		"Les créatures qu'on affronte en arrivant sur la case d'un boss (famille B) où ce placeable est posé. "
		+ "Une case de boss sans rencontre reste silencieuse. Vide = ce placeable n'est pas un gardien."
	)))
	_section_gardien = VBoxContainer.new()
	_section_gardien.add_theme_constant_override("separation", 4)
	contenu.add_child(_section_gardien)
	contenu.add_child(UiDEdition.bouton(
		Traduction.texte("＋ Créature du gardien"), _choisir_une_creature_du_gardien,
		Traduction.texte("Choisir dans le bestiaire une créature que ce gardien fera naître.")
	))


# ==============================================================================
# LES PETITES CONSTRUCTIONS DE CONTRÔLES
# ==============================================================================

func _champ_multiligne(au_changement: Callable) -> TextEdit:
	var champ := TextEdit.new()
	champ.custom_minimum_size = Vector2(0, 56)
	champ.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	champ.scroll_fit_content_height = false
	champ.text_changed.connect(func() -> void:
		if _en_rafraichissement:
			return
		au_changement.call(champ.text)
	)
	return champ


func _case(texte: String, au_changement: Callable) -> CheckBox:
	var case := CheckBox.new()
	case.text = texte
	case.focus_mode = Control.FOCUS_NONE
	case.toggled.connect(func(actif: bool) -> void:
		if _en_rafraichissement:
			return
		au_changement.call(actif)
	)
	return case


func _ligne_de_spin(contenu: VBoxContainer, etiquette: String, minimum: int, maximum: int, au_changement: Callable) -> SpinBox:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne)
	var label := UiDEdition.etiquette(etiquette)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ligne.add_child(label)
	var spin := UiDEdition.spin(minimum, maximum, etiquette)
	spin.custom_minimum_size = Vector2(84, 0)
	spin.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement:
			return
		au_changement.call(int(valeur))
	)
	ligne.add_child(spin)
	return spin


func _ligne_de_menu(contenu: VBoxContainer, etiquette: String, enumere: Dictionary, au_changement: Callable) -> OptionButton:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 6)
	contenu.add_child(ligne)
	var label := UiDEdition.etiquette(etiquette)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ligne.add_child(label)
	var menu := OptionButton.new()
	menu.focus_mode = Control.FOCUS_NONE
	menu.tooltip_text = etiquette
	for nom in enumere.keys():
		menu.add_item(str(nom), int(enumere[nom]))
	menu.item_selected.connect(func(rang: int) -> void:
		if _en_rafraichissement:
			return
		au_changement.call(menu.get_item_id(rang))
	)
	ligne.add_child(menu)
	return menu


# ==============================================================================
# LE RAFRAÎCHISSEMENT — une seule porte, appelée après chaque geste
# ==============================================================================

func _rafraichir_tout() -> void:
	if _section_gardien == null:
		return
	_en_rafraichissement = true
	_rafraichir_l_etat()
	_brancher_les_butins()
	_remplir_les_champs()
	_rafraichir_l_apparence()
	_rafraichir_le_piege()
	_rafraichir_l_usage()
	_rafraichir_les_effets()
	_rafraichir_le_gardien()
	_en_rafraichissement = false
	_rafraichir_les_problemes()


func _brancher_les_butins() -> void:
	if _fiche == null:
		_bloc_butin.debrancher()
		_bloc_butin_cache.debrancher()
		return
	_bloc_butin.brancher(
		func() -> String: return _fiche.goldvalue,
		func(valeur: String) -> void: _fiche.goldvalue = valeur,
		func() -> int: return _fiche.chance_de_tresor,
		func(valeur: int) -> void: _fiche.chance_de_tresor = valeur,
		func() -> String: return _fiche.tirages_de_tresor,
		func(valeur: String) -> void: _fiche.tirages_de_tresor = valeur,
		func() -> Array[Dictionary]: return _fiche.table_de_tresor,
		func() -> FicheTresor: return _fiche.fiche_tresor
	)
	_bloc_butin_cache.brancher(
		func() -> String: return _fiche.goldvalue_cache,
		func(valeur: String) -> void: _fiche.goldvalue_cache = valeur,
		func() -> int: return _fiche.chance_de_tresor_cache,
		func(valeur: int) -> void: _fiche.chance_de_tresor_cache = valeur,
		func() -> String: return _fiche.tirages_de_tresor_cache,
		func(valeur: String) -> void: _fiche.tirages_de_tresor_cache = valeur,
		func() -> Array[Dictionary]: return _fiche.table_de_tresor_cache,
		func() -> FicheTresor: return _fiche.fiche_tresor_cache
	)


func _rafraichir_l_etat() -> void:
	if _etat == null:
		return
	var a_une_fiche := _fiche != null
	if _btn_enregistrer != null:
		_btn_enregistrer.disabled = not a_une_fiche
	if _titre != null:
		if not a_une_fiche:
			_titre.text = Traduction.texte("FICHE DE PLACEABLE")
		else:
			var nom_fichier := Traduction.texte("sans fichier")
			if not _fiche.resource_path.is_empty():
				nom_fichier = _fiche.resource_path.get_file().get_basename()
			_titre.text = Traduction.texte("PLACEABLE — %s") % nom_fichier
	if not a_une_fiche:
		_etat.text = Traduction.texte("Aucune fiche.")
		return
	_etat.text = Traduction.texte("●  MODIFIÉ — non enregistré") if _modifie else Traduction.texte("●  enregistrée")


func _rafraichir_les_problemes() -> void:
	if _problemes_label == null:
		return
	var liste := problemes()
	_problemes_label.text = "\n".join(PackedStringArray(liste))
	_problemes_label.visible = not liste.is_empty()


func _remplir_les_champs() -> void:
	if _fiche == null:
		return
	UiDEdition.ecrire_texte(_champ_nom, _fiche.nom)
	UiDEdition.ecrire_texte(_champ_code, _fiche.code)
	_ecrire_multiligne(_champ_description, _fiche.description)
	_ecrire_multiligne(_champ_message, _fiche.text_message)
	_couleur_carte.color = _fiche.couleur_carte
	_case_est_face.set_pressed_no_signal(_fiche.est_face)
	_case_bloque.set_pressed_no_signal(_fiche.bloque_le_passage)
	_case_cache.set_pressed_no_signal(_fiche.is_hidden)
	_spin_seuil.value = float(clampi(_fiche.seuil_detection, 0, DIFFICULTE_MAX))
	_ecrire_multiligne(_champ_indice, _fiche.indice)
	_ecrire_multiligne(_champ_description_cachee, _fiche.description_cachee)
	_spin_serrure.value = float(clampi(_fiche.serrure_difficulte, 0, DIFFICULTE_MAX))
	UiDEdition.ecrire_texte(_champ_competence, _fiche.serrure_competence)
	UiDEdition.ecrire_texte(_champ_cle, _fiche.cle_requise)
	_spin_solidite.value = float(clampi(_fiche.dd_solidite_d20, 0, DIFFICULTE_MAX))
	_spin_dd_fouille.value = float(clampi(_fiche.dd_fouille, 0, DIFFICULTE_MAX))
	# Les menus d'énuméré : on sélectionne le membre qui porte la valeur écrite.
	_selectionner_dans_le_menu(_menu_trap_d20, int(_fiche.trap_save_type_d20))
	_selectionner_dans_le_menu(_menu_trap_d100, int(_fiche.trap_save_ability_d100))
	_selectionner_dans_le_menu(_menu_cible, int(_fiche.cible_utilisation))
	_selectionner_dans_le_menu(_menu_d20_usage, int(_fiche.save_type_d20_utilisation))
	_selectionner_dans_le_menu(_menu_d100_usage, int(_fiche.save_ability_d100_utilisation))
	_spin_niveau_effet_usage.value = float(clampi(_fiche.niveau_effet_utilisation, 0, 99))
	_case_usage_unique.set_pressed_no_signal(_fiche.usage_unique)
	_spin_delai_usage.value = minf(maxf(_fiche.usage_delai_minutes, 0.0), 10080.0)
	_case_autorise_sauvegarde.set_pressed_no_signal(_fiche.autorise_sauvegarde_utilisation)


func _rafraichir_l_apparence() -> void:
	if _fiche == null:
		return
	_btn_texture.text = _nom_de_la_texture(_fiche.texture)
	_btn_texture_face.text = _nom_de_la_texture(_fiche.texture_face)
	_btn_modele.text = _nom_du_modele(_fiche.modele)
	_btn_modele_ouvert.text = _nom_du_modele(_fiche.modele_ouvert)


func _rafraichir_le_piege() -> void:
	if _fiche == null:
		return
	_btn_piege.text = _nom_du_piege(_fiche.trap)
	_spin_trap_detection.value = float(clampi(_fiche.trap_detection, 0, DIFFICULTE_MAX))
	_spin_trap_desamorcage.value = float(clampi(_fiche.trap_desamorcage, 0, DIFFICULTE_MAX))
	_case_trap_sauvegarde.set_pressed_no_signal(_fiche.trap_sauvegarde)
	_spin_trap_dd.value = float(clampi(_fiche.trap_dd_sauvegarde, 0, DIFFICULTE_MAX))
	_selectionner_dans_le_menu(_menu_trap_d20, int(_fiche.trap_save_type_d20))
	_selectionner_dans_le_menu(_menu_trap_d100, int(_fiche.trap_save_ability_d100))


func _rafraichir_l_usage() -> void:
	if _fiche == null:
		return
	# Le menu des états : « (aucun) » puis les identifiants du catalogue (ceux qui ont un fichier).
	_statuts_ids = Statuts.get_ids_des_fichiers()
	_menu_statut.clear()
	_menu_statut.add_item(Traduction.texte("(aucun)"), 0)
	for identifiant in _statuts_ids:
		_menu_statut.add_item(identifiant, _menu_statut.item_count)
	var rang := 0
	if not _fiche.statut_utilisation.strip_edges().is_empty():
		var rang_dans_les_statuts := Array(_statuts_ids).find(_fiche.statut_utilisation)
		if rang_dans_les_statuts >= 0:
			rang = rang_dans_les_statuts + 1
		else:
			# Un identifiant absent des fichiers (état du code, ou nommé à la main) reste lisible et peut être
			# effacé en choisissant « (aucun) ».
			_menu_statut.add_item(_fiche.statut_utilisation, _menu_statut.item_count)
			rang = _menu_statut.item_count - 1
	_menu_statut.select(rang)


func _rafraichir_les_effets() -> void:
	for enfant in _section_effets.get_children():
		_section_effets.remove_child(enfant)
		enfant.queue_free()
	if _fiche == null:
		return
	if _fiche.effets_utilisation.is_empty():
		_section_effets.add_child(UiDEdition.texte_d_aide(
			Traduction.texte("Aucun effet : l'usage ne fait que poser son état (s'il y en a un).")
		))
		return
	for i in range(_fiche.effets_utilisation.size()):
		_section_effets.add_child(_ligne_d_effet(i, _fiche.effets_utilisation[i]))


func _ligne_d_effet(index: int, effet: EffetCapacite) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 4)
	var etiquette := UiDEdition.etiquette(_nom_de_l_effet(effet))
	etiquette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiquette.clip_text = true
	etiquette.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if effet != null:
		etiquette.tooltip_text = "%s\n%s" % [effet.resource_path, str(GameConstants.Effect.keys()[clampi(effet.type, 0, GameConstants.Effect.size() - 1)])]
	ligne.add_child(etiquette)
	ligne.add_child(UiDEdition.bouton(
		"✕", func() -> void: retirer_effet_utilisation(index), Traduction.texte("Retirer cet effet de l'usage")
	))
	return ligne


func _rafraichir_le_gardien() -> void:
	for enfant in _section_gardien.get_children():
		_section_gardien.remove_child(enfant)
		enfant.queue_free()
	if _fiche == null:
		return
	if _fiche.rencontre_fixe.is_empty():
		_section_gardien.add_child(UiDEdition.texte_d_aide(
			Traduction.texte("Aucune créature : ce placeable n'est pas un gardien. « ＋ Créature du gardien » en ajoute une.")
		))
		return
	for i in range(_fiche.rencontre_fixe.size()):
		_section_gardien.add_child(_ligne_du_gardien(i))


func _ligne_du_gardien(index: int) -> HBoxContainer:
	var donnees: Dictionary = {}
	if _fiche.rencontre_fixe[index] is Dictionary:
		donnees = _fiche.rencontre_fixe[index]
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 4)

	var creature: FicheEntite = null
	if donnees.get("fiche", null) is FicheEntite:
		creature = donnees["fiche"] as FicheEntite
	var bouton := Button.new()
	bouton.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bouton.clip_text = true
	bouton.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bouton.custom_minimum_size = Vector2(240, 0)
	bouton.text = _nom_de_la_creature(creature)
	bouton.tooltip_text = Traduction.texte("Choisir une autre créature du bestiaire")
	bouton.focus_mode = Control.FOCUS_NONE
	bouton.pressed.connect(_choisir_une_creature_pour_groupe.bind(index))
	ligne.add_child(bouton)

	ligne.add_child(UiDEdition.etiquette("×"))
	var quantite := UiDEdition.spin(1, 99, Traduction.texte("Combien de créatures de ce groupe."))
	quantite.custom_minimum_size = Vector2(64, 0)
	quantite.value = float(maxi(1, int(donnees.get("quantite", 1))))
	quantite.value_changed.connect(func(valeur: float) -> void:
		if _en_rafraichissement:
			return
		regler_gardien(index, "quantite", int(valeur))
	)
	ligne.add_child(quantite)

	var choix := OptionButton.new()
	choix.focus_mode = Control.FOCUS_NONE
	choix.tooltip_text = Traduction.texte("Distance de départ du groupe dans la zone de combat.")
	for distance in UiDEdition.distances_de_combat():
		choix.add_item(str(distance["nom"]), int(distance["valeur"]))
	var distance_lue := int(donnees.get("distance", GameConstants.Distance.CLOSE))
	var rang := choix.get_item_index(distance_lue)
	if rang >= 0:
		choix.select(rang)
	choix.item_selected.connect(func(rang_choisi: int) -> void:
		if _en_rafraichissement:
			return
		regler_gardien(index, "distance", choix.get_item_id(rang_choisi))
	)
	ligne.add_child(choix)

	ligne.add_child(UiDEdition.bouton(
		"✕", func() -> void: retirer_gardien(index), Traduction.texte("Retirer cette créature du gardien")
	))
	return ligne


func _ecrire_multiligne(champ: TextEdit, valeur: String) -> void:
	if champ != null and champ.text != valeur:
		champ.text = valeur


## Sélectionne dans un `OptionButton` l'item dont l'identifiant est `valeur` (les items portent les valeurs de
## l'énuméré en id). Une valeur absente de l'énuméré laisse le menu tel quel.
func _selectionner_dans_le_menu(menu: OptionButton, valeur: int) -> void:
	if menu == null:
		return
	for rang in range(menu.item_count):
		if menu.get_item_id(rang) == valeur:
			menu.select(rang)
			return


# ==============================================================================
# LE CHOIX D'UNE RESSOURCE — la fenêtre commune `ChoixDeRessource`
# ==============================================================================

func _choisir_une_texture(de_face: bool) -> void:
	var chemins := _chemins_de_textures()
	if chemins.is_empty():
		_etat.text = Traduction.texte("Aucune image dans %s.") % DOSSIER_DES_TEXTURES
		return
	ChoixDeRessource.ouvrir(
		self, Traduction.texte("Image du placeable") if not de_face else Traduction.texte("Image de face du placeable"),
		chemins,
		func(ressource: Resource) -> void:
			var texture := ressource as Texture2D
			if texture != null:
				regler_texture(texture, de_face)
	)


func _choisir_un_modele(ouvert: bool) -> void:
	var chemins := _chemins_de_modeles()
	if chemins.is_empty():
		_etat.text = Traduction.texte("Aucun modèle 3D dans %s.") % DOSSIER_DES_MODELES
		return
	ChoixDeRessource.ouvrir(
		self,
		Traduction.texte("Modèle ouvert du placeable") if ouvert else Traduction.texte("Modèle 3D du placeable"),
		chemins,
		func(ressource: Resource) -> void:
			var scene := ressource as PackedScene
			if scene != null:
				regler_modele(scene, ouvert)
	)


func _choisir_un_piege() -> void:
	var chemins := _chemins_de_pieges()
	if chemins.is_empty():
		_etat.text = Traduction.texte(
			"Aucune FichePiege dans le projet (%s) : le piège s'écrit à la main dans le fichier, ou à F10."
		) % ", ".join(PackedStringArray(DOSSIERS_DES_PIEGES))
		return
	ChoixDeRessource.ouvrir(
		self, Traduction.texte("Piège porté par le placeable"), chemins,
		func(ressource: Resource) -> void:
			var piege := ressource as FichePiege
			if piege != null:
				regler_piege(piege)
	)


func _choisir_un_effet() -> void:
	var chemins := _chemins_candidats("EffetCapacite", CatalogueDeDonnees.dossiers_pour("EffetCapacite"))
	if chemins.is_empty():
		_etat.text = Traduction.texte("Aucun effet dans res://Resources/Effects.")
		return
	ChoixDeRessource.ouvrir(
		self, Traduction.texte("Effet à ajouter à l'usage"), chemins,
		func(ressource: Resource) -> void:
			var effet := ressource as EffetCapacite
			if effet != null:
				ajouter_effet_utilisation(effet)
	)


func _choisir_une_creature_du_gardien() -> void:
	var chemins := _chemins_candidats("FicheEntite", [IaSpecifiques.DOSSIER_DES_MONSTRES])
	if chemins.is_empty():
		_etat.text = Traduction.texte("Aucune créature dans %s.") % IaSpecifiques.DOSSIER_DES_MONSTRES
		return
	ChoixDeRessource.ouvrir(
		self, Traduction.texte("Créature du gardien"), chemins,
		func(ressource: Resource) -> void:
			var entite := ressource as FicheEntite
			if entite != null:
				ajouter_gardien(entite)
	)


func _choisir_une_creature_pour_groupe(index: int) -> void:
	var chemins := _chemins_candidats("FicheEntite", [IaSpecifiques.DOSSIER_DES_MONSTRES])
	if chemins.is_empty():
		_etat.text = Traduction.texte("Aucune créature dans %s.") % IaSpecifiques.DOSSIER_DES_MONSTRES
		return
	ChoixDeRessource.ouvrir(
		self, Traduction.texte("Créature du gardien"), chemins,
		func(ressource: Resource) -> void:
			var entite := ressource as FicheEntite
			if entite != null:
				regler_gardien(index, "fiche", entite)
				_rafraichir_tout()
	)


func _chemins_candidats(classe: String, dossiers: Array[String]) -> Array[String]:
	if _candidats.has(classe):
		return _candidats[classe]
	var trouves := CatalogueDeDonnees.fichiers(dossiers)
	_candidats[classe] = trouves
	return trouves


## Les images proposées : les fichiers d'image du dossier des textures (leurs `.import` ne sont pas des images).
func _chemins_de_textures() -> Array[String]:
	if not _textures.is_empty():
		return _textures
	_ramasser_les_images(DOSSIER_DES_TEXTURES, _textures)
	_textures.sort()
	return _textures


func _ramasser_les_images(dossier: String, trouves: Array[String]) -> void:
	var acces := DirAccess.open(dossier)
	if acces == null:
		return
	for fichier in acces.get_files():
		if EXTENSIONS_D_IMAGE.has(fichier.get_extension().to_lower()):
			trouves.append(dossier.path_join(fichier))
	for sous_dossier in acces.get_directories():
		_ramasser_les_images(dossier.path_join(sous_dossier), trouves)


## Les MODÈLES 3D proposés : les fichiers .gltf / .glb du dossier des modèles (un sous-dossier par pack).
func _chemins_de_modeles() -> Array[String]:
	if not _modeles.is_empty():
		return _modeles
	_ramasser_les_modeles(DOSSIER_DES_MODELES, _modeles)
	_modeles.sort()
	return _modeles


func _ramasser_les_modeles(dossier: String, trouves: Array[String]) -> void:
	var acces := DirAccess.open(dossier)
	if acces == null:
		return
	for fichier in acces.get_files():
		if EXTENSIONS_DE_MODELE.has(fichier.get_extension().to_lower()):
			trouves.append(dossier.path_join(fichier))
	for sous_dossier in acces.get_directories():
		_ramasser_les_modeles(dossier.path_join(sous_dossier), trouves)


func _nom_du_modele(modele: PackedScene) -> String:
	if modele == null:
		return Traduction.texte("(aucun modèle)")
	if not modele.resource_path.is_empty():
		return modele.resource_path.get_file().get_basename()
	return Traduction.texte("(modèle sans fichier)")


## Les fiches de piège du projet : les `.tres` des dossiers de pièges qui se chargent en `FichePiege`.
func _chemins_de_pieges() -> Array[String]:
	if _candidats.has("FichePiege"):
		return _candidats["FichePiege"]
	var trouves: Array[String] = []
	for chemin in CatalogueDeDonnees.fichiers(DOSSIERS_DES_PIEGES):
		var charge := load(chemin) as Resource
		if charge is FichePiege:
			trouves.append(chemin)
	_candidats["FichePiege"] = trouves
	return trouves


func _nom_de_la_texture(texture: Texture2D) -> String:
	if texture == null:
		return Traduction.texte("(aucune image)")
	if not texture.resource_path.is_empty():
		return texture.resource_path.get_file().get_basename()
	return Traduction.texte("(image sans fichier)")


func _nom_du_piege(piege: FichePiege) -> String:
	if piege == null:
		return Traduction.texte("(aucun piège)")
	if not piege.nom.strip_edges().is_empty():
		return piege.nom
	if not piege.resource_path.is_empty():
		return piege.resource_path.get_file().get_basename()
	return Traduction.texte("(piège sans nom)")


func _nom_de_l_effet(effet: EffetCapacite) -> String:
	if effet == null:
		return Traduction.texte("(effet vide)")
	if not effet.resource_path.is_empty():
		return effet.resource_path.get_file().get_basename()
	return Traduction.texte("(effet sans fichier)")


func _nom_de_la_creature(fiche: FicheEntite) -> String:
	if fiche == null:
		return Traduction.texte("(choisir une créature)")
	if not fiche.nom.strip_edges().is_empty():
		return fiche.nom
	return fiche.resource_path.get_file().get_basename()


# ==============================================================================
# LES CONVERSIONS DES ÉNUMÉRÉS — une valeur hors énuméré est ramenée dedans, jamais écrite telle quelle
# ==============================================================================

func _type_de_sauvegarde_d20(valeur: int) -> GameConstants.TypeSauvegarde:
	var nom_trouve := ""
	var valeurs: Dictionary = {}
	for nom in GameConstants.TypeSauvegarde.keys():
		var indice := int(GameConstants.TypeSauvegarde[nom])
		valeurs[indice] = nom
		if indice == valeur:
			nom_trouve = nom
	if nom_trouve.is_empty():
		return GameConstants.TypeSauvegarde.AUCUNE
	return GameConstants.TypeSauvegarde[nom_trouve] as GameConstants.TypeSauvegarde


func _capacite_de_sauvegarde(valeur: int) -> GameConstants.Abilities:
	for nom in GameConstants.Abilities.keys():
		if int(GameConstants.Abilities[nom]) == valeur:
			return GameConstants.Abilities[nom] as GameConstants.Abilities
	return GameConstants.Abilities.NONE


func _cible(valeur: int) -> GameConstants.Target:
	for nom in GameConstants.Target.keys():
		if int(GameConstants.Target[nom]) == valeur:
			return GameConstants.Target[nom] as GameConstants.Target
	return GameConstants.Target.ALL


func _signaler_modification() -> void:
	_modifie = true
	_rafraichir_l_etat()
	_rafraichir_les_problemes()
	placeable_modifie.emit()
