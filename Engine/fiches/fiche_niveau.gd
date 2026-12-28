class_name DonjonEtage
extends Resource

@export_group("Identité de l'étage")
## L'identifiant de l'étage (le slug) : celui que les connexions entre étages et les sauvegardes citent.
@export var id_etage: String = "donjon_niv_1"
## Le nom que le joueur lit (« Niveau 1 »).
@export var nom_affiche: String = Traduction.texte("Niveau 1")
## Le type de ZONE de cet étage (`GameConstants.TYPE_ZONE` : donjon, extérieur…).
@export var type: int = GameConstants.TYPE_ZONE.DONJON
## Les fonds de combat possibles dans cet étage : un est tiré au hasard à chaque rencontre.
@export var battle_backgrounds: Array[Texture2D]
## L'identifiant d'une `FicheTerrainCombat` du catalogue (`res://Resources/TerrainsCombat`), qui porte le
## fond du combat et la grille sur laquelle il se joue : murs, terrains difficiles, taille.
##
## VIDE (le défaut) : l'étage joue sur l'arène par défaut. Voir `TerrainsDeCombat.pour_le_lieu`, la seule
## règle de choix.
@export var terrain_combat: String = ""
## Temps qui passe à chaque PAS dans cet étage, en minutes : c'est ce qui fait tomber la nuit sous terre.
## La valeur par défaut vit dans GameConstants (MINUTES_PAR_PAS), avec le rythme de fatigue.
@export var minutes_par_pas: float = GameConstants.MINUTES_PAR_PAS

@export_group("Architecture & Navigation (Codes séparés par des espaces)")
# Un code est UN MOT : une à trois lettres (voire plus), ce qui multiplie les objets, les murs et les
# variantes. La LISTE des codes et leur sens vivent dans `CodesDonjon`, lus par FAMILLE (voir cette classe).
# '#' mur | '#T' mur à torche | '.' sol | 'E' sortie vers le Hub
# 'P' porte | 'PV' porte verrouillée | 'C' coffre ('C1', 'C2'… variantes)
# 'S' escalier qui descend | 'M' escalier qui remonte | 'B' boss | 'T' téléporteur
## La GRILLE DE L'ÉTAGE : une ligne de texte par rangée, chaque case portant un CODE de `CodesDonjon`.
@export var carte_grille: Array[String] = [
	"#  #  #  #  #  #  #  #  #",
	"#  E  .  .  #T .  .  .  #",
	"#  #  .  #  #  .  #  .  #",
	"#  #  .  .  P  .  #  C  #",
	"#  .  #  #  #  #  #  .  #",
	"#  .  .  .  .  .  .  .  #",
	"#  .  #  #  #  .  #  #  #",
	"#  C  .  .  #  .  .  S  #",
	"#  #  #  #  #  #  #  #  #"
]
## La case où l'on arrive dans cet étage quand rien d'autre ne le dit (voir les connexions ci-dessous).
@export var position_arrivee_defaut: Vector2i = Vector2i(1, 1)
## Le sens dans lequel on regarde en arrivant (0 = Nord, 1 = Est, 2 = Sud, 3 = Ouest).
@export var direction_arrivee_defaut: int = 1 # 0=Nord, 1=Est, 2=Sud, 3=Ouest

@export_group("Connexions (Escaliers)")
## Le `.tres` de l'étage SUIVANT, celui que l'escalier montant mène. Vide = il n'existe pas.
@export_file("*.tres") var chemin_etage_superieur: String = ""
## La case où l'on arrive dans cet étage-là.
@export var pos_arrivee_superieur: Vector2i = Vector2i(1, 1)

## Le `.tres` de l'étage PRÉCÉDENT, celui que l'escalier descendant mène. Vide = il n'existe pas.
@export_file("*.tres") var chemin_etage_inferieur: String = ""
## La case où l'on arrive dans cet étage-là.
@export var pos_arrivee_inferieur: Vector2i = Vector2i(1, 1)

@export_group("Rencontres, Butin & Événements")
## La table des rencontres ET des trésors de l'étage (voir `TableDonjon`).
@export var table_donjon: TableDonjon
## La chance de rencontre gagnée à CHAQUE pas, en pour cent (2 = +2 % par pas, comme le dit le commentaire ci-dessus).
@export var taux_rencontre_par_pas: int = 2 # +2% de chance par pas
# Rencontres fixes : `{ Vector2i: Array[Dictionary] }` — la case de l'étage, puis une entrée par groupe :
#   `{ "fiche": FicheEntite, "quantite": int, "distance": GameConstants.Distance }`
#   • « fiche »    : la ressource de la créature (obligatoire) ;
#   • « quantite » : combien d'exemplaires, un int ;
#   • « distance » : où ils se placent — l'énuméré `GameConstants.Distance` (CLOSE, MOYENNE, LOINTAINE…),
#                    pas un nombre de cases.
## Les RENCONTRES FIXES de l'étage : par case (`Vector2i`), la liste des groupes qui s'y tiennent (forme
## ci-dessus).
@export var rencontres_fixes: Dictionary = {}
# Événements de case : `{ Vector2i: Dictionary }`, la clé étant la case. Le sens dépend de la clé
# « type » (« TEXTE », « TELEPORTEUR », « PORTE_VERROUILLEE », « PIEGE », « PASSAGE_SECRET »,
# « PLACEABLE », « COFFRE_VERROUILLE »…) ; tout se relit par `CaseDonjon`, passage unique.
#   • « message »           : ce qu'on lit en arrivant dessus ;
#   • « vers »              : Vector2i, la case d'arrivée (TELEPORTEUR, PASSAGE_SECRET) ;
#   • « difficulte »        : int, la difficulté CIBLE (DD d'un piège, d'un passage secret), et le seuil de
#                             détection par défaut ; une chose CACHÉE la porte et donne un INDICE au check
#                             passif, l'inspection (bouton Fouiller) la RÉVÈLE ;
#   • « seuil_detection » / « seuil_desamorcage » : int, pour REPÉRER / DÉSAMORCER (sinon : seuil de
#                             détection + un malus) ;
#   • « indice » / « description » : ce que dit le check passif / l'inspection réussie ;
#   • « degats » (expression de dés, « 1d4 »), « type_degats » (GameConstants.TypeDegats), « statut_inflige »
#     (identifiant d'un état du catalogue `Statuts`), « cible » (GameConstants.Target, ALL = toute la troupe) :
#     le piège de la case ;
#   • « competence »        : la compétence qui crochète (défaut : le crochetage) ;
#   • « cle_requise »       : l'identifiant de l'objet qui ouvre (ancien nom « item_requis », toujours lu).
#
# La FORME RESSOURCE prime sur tout ce qui précède (`CaseDonjon` l'interroge d'abord) :
#   « placeable » (ancien nom « objet ») : FichePlaceable ; « piege » (ancien nom « trap ») : FichePiege.
# Si une case porte les deux, c'est le PIÈGE qui répond en premier (`get_type`) : un coffre piégé se FOUILLE.
#
# Un piège ne se déclenche qu'une fois (voir Engine/piege.gd et GameState.pieges_declenches). Un passage
# secret se déclare sur une case de MUR et mène à « vers » une fois révélé (voir Engine/fouille.gd).
# Ex: { Vector2i(3, 1): { "type": "TEXTE", "message": "Une inscription sur le mur..." } }
# Ex: { Vector2i(5, 2): { "type": "PLACEABLE", "placeable": preload("res://Resources/Placeables/cryptes/coffre_de_pierre.tres") } }
## Les ÉVÉNEMENTS DE CASE de l'étage : la forme et les clés sont décrites ci-dessus ; tout se relit par
## `CaseDonjon`.
@export var evenements_cases: Dictionary = {}
## La palette de l'étage : les placeables que cet étage peut porter (voir `FichePlaceable`), utilisée par
## l'éditeur de cartes (on choisit un objet, on lit son `code`, on l'écrit dans la grille).
## Vide = l'étage prend la palette par défaut de son site (voir `FicheSite.get_palette_placeables`).
@export var placeables: Array[FichePlaceable] = []

@export_group("Textures 2.5D")
## Le mur ordinaire. Une face de mur est dessinée jusqu'à la taille de l'ÉCRAN (une case à distance 0 vaut
## 1920×1080) : d'où des images de 512×512 et un filtre LINÉAIRE sur l'écran de donjon.
@export var tex_mur_defaut: Texture2D
## Le mur À TORCHE : une image dédiée si l'étage en a une, sinon la torche se dessine par-dessus `tex_mur_defaut`.
@export var tex_mur_torche: Texture2D # Optionnel : texture dédiée ou torche dessinée par-dessus
## La PORTE fermée (ces images remplissent la face — voir la taille attendue sur `tex_mur_defaut`).
@export var tex_porte: Texture2D
## La porte VERROUILLÉE, celle qui demande une clé ou un crochetage.
@export var tex_porte_verrouillee: Texture2D
## L'escalier qui DESCEND (l'image du code « S »).
@export var tex_escalier_bas: Texture2D
## L'escalier qui REMONTE (l'image du code « M »).
@export var tex_escalier_haut: Texture2D
## Le sol et le plafond sont RÉPÉTÉS (deux grands rectangles) : leurs images doivent RACCORDER.
@export var tex_sol: Texture2D
## Le PLAFOND : une grande surface RÉPÉTÉE, dont l'image doit raccorder (même règle que `tex_sol`).
@export var tex_plafond: Texture2D

## Renvoie le code complet de la case (ex: "#", "#T", "P", "C1", ".")
func _decouper_ligne(ligne: String) -> PackedStringArray:
	var propre := ligne.replace("\t", " ").strip_edges()
	# Si la ligne contient des espaces, on découpe par mots/codes ("#T", "PV", "C1"...)
	if propre.contains(" "):
		return propre.split(" ", false)
	# Sinon (ancien format sans espaces "#E..#"), on découpe caractère par caractère !
	var chars := PackedStringArray()
	for i in range(propre.length()):
		chars.append(propre[i])
	return chars


func get_code_case(coord: Vector2i) -> String:
	if coord.y < 0 or coord.y >= carte_grille.size():
		return "#"
	var colonnes := _decouper_ligne(carte_grille[coord.y])
	if coord.x < 0 or coord.x >= colonnes.size():
		return "#"
	return colonnes[coord.x]


## Écrit un code dans la grille : la ligne est relue avec la règle de la lecture (`_decouper_ligne`), la case
## remplacée, puis la ligne réécrite avec deux espaces entre les codes (« #  .  # »). Rend vrai si la case a
## réellement changé.
func set_code_case(coord: Vector2i, code: String) -> bool:
	var propre := code.strip_edges()
	if propre.is_empty() or coord.y < 0 or coord.y >= carte_grille.size():
		return false
	var colonnes := _decouper_ligne(carte_grille[coord.y])
	if coord.x < 0 or coord.x >= colonnes.size():
		return false
	if colonnes[coord.x] == propre:
		return false
	colonnes[coord.x] = propre
	carte_grille[coord.y] = "  ".join(colonnes)
	return true


## LES CODES D'UNE LIGNE, tels que la LECTURE les voit — pour l'éditeur qui redimensionne la grille.
func colonnes_de(y: int) -> PackedStringArray:
	if y < 0 or y >= carte_grille.size():
		return PackedStringArray()
	return _decouper_ligne(carte_grille[y])


func get_largeur() -> int:
	if carte_grille.is_empty():
		return 0
	return _decouper_ligne(carte_grille[0]).size()


## Renvoie la hauteur (nombre de lignes) de la carte
func get_hauteur() -> int:
	return carte_grille.size()


## Tout code de mur (« # », « #T », « #STATUE »…) est opaque : la règle vit dans `CodesDonjon`.
func est_mur(coord: Vector2i) -> bool:
	return CodesDonjon.est_mur(get_code_case(coord))


## Le placeable de la PALETTE de cet étage dont le code est celui-là, ou null.
## Un étage ne connaît pas son site : pour chercher aussi dans la palette par défaut du site, passer par
## `FicheSite.get_placeable_par_code(code, etage)`.
func get_placeable_de_la_palette(code: String) -> FichePlaceable:
	for placeable in placeables:
		if placeable != null and placeable.code == code:
			return placeable
	return null


## Cette case occupe-t-elle la FACE frontale du dessin (mur, porte, escalier) ? Question que pose la vue, et
## non celle du déplacement : une porte et un escalier se traversent. Voir `CodesDonjon.bouche_la_vue`.
##
## Un PLACEABLE peut aussi occuper la face : c'est son champ `est_face` (porte dérobée, autel, statue). Caché
## ou révélé, il bouche la vue ; avant sa révélation il montre la PIERRE.
func bouche_la_vue(coord: Vector2i) -> bool:
	if CodesDonjon.bouche_la_vue(get_code_case(coord)):
		return true
	var placeable := CaseDonjon.get_placeable(evenements_cases.get(coord, {}))
	return placeable != null and placeable.est_face


## ==============================================================================
## LE JEU DE TEXTURES D'UN ÉTAGE
## ==============================================================================

## Le jeu par défaut : « Catacombes ». Un AUTRE dossier fait un autre set (c'est le but) — il suffit
## que ses images suivent la même convention de nom.
const DOSSIER_TEXTURES_PAR_DEFAUT := "res://Assets/Textures/Environment/Catacombes"

## Remplit les huit emplacements de texture depuis un dossier, et rend la liste des images MANQUANTES (vide =
## tout est là).
##
## Convention de nommage : le dossier donne le nom du set, chaque image est `<set>_<rôle>.png`.
##     Assets/Textures/Environment/Catacombes/  →  catacombes_mur.png, catacombes_sol.png…
## Un set « Cavernes » n'est donc qu'un dossier de plus, sans une ligne de code à écrire.
##
## Elle rend ce qui manque au lieu de le signaler elle-même : l'appelant le dit (l'écran de donjon prévient
## dans la console).
func charger_les_textures(dossier: String = DOSSIER_TEXTURES_PAR_DEFAUT) -> Array[String]:
	var prefixe := dossier.get_file().to_lower() + "_"
	var manquantes: Array[String] = []
	tex_mur_defaut = _charger(dossier, prefixe + "mur", manquantes)
	tex_mur_torche = _charger(dossier, prefixe + "mur_torche", manquantes)
	tex_porte = _charger(dossier, prefixe + "mur_porte", manquantes)
	tex_porte_verrouillee = _charger(dossier, prefixe + "mur_porte_verrouillee", manquantes)
	tex_escalier_bas = _charger(dossier, prefixe + "mur_escalier_descendant", manquantes)
	tex_escalier_haut = _charger(dossier, prefixe + "mur_escalier_montant", manquantes)
	tex_sol = _charger(dossier, prefixe + "sol", manquantes)
	tex_plafond = _charger(dossier, prefixe + "plafond", manquantes)
	return manquantes


func _charger(dossier: String, nom: String, manquantes: Array[String]) -> Texture2D:
	var chemin := "%s/%s.png" % [dossier.trim_suffix("/"), nom]
	if not ResourceLoader.exists(chemin):
		manquantes.append(chemin)
		return null
	return load(chemin)
