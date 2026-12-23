extends Node
## LA MESURE DES GESTES, QUAND ON EXTRAIT UNE CLASSE DE FIRE EMBLEM.
##
## `Outils/animations_fe_vers_series.gd` découpe les planches FE et écrit les séries d'images du jeu. Ce test surveille
## la seule chose que cette extraction apporte sans qu'on la voie : **la part du geste où le coup tombe** — les images,
## elles, se regardent.
##
## ⚠️⚠️ AUCUN FICHIER DU DÉPÔT FE N'EST LU ICI. Le dépôt vit HORS du projet (un dossier `E:/…`), et un test ne peut donc
## pas en dépendre : les blocs de `.txt` sont écrits sur place, avec leurs nombres. C'est la MÉCANIQUE qu'on éprouve
## (quelle ligne marque le coup, et à quelle part du geste), jamais une planche en particulier.
##
## ⚠️ ET RIEN DU CATALOGUE N'EST RECOPIÉ : les gestes rejoués ci-dessous sont bâtis ici, à des nombres choisis ici. Un
## geste qui ressemble au vrai (21 ticks sur 57) ne sert qu'à relire une division déjà connue.

var echecs: Array[String] = []

const OUTIL := preload("res://Outils/animations_fe_vers_series.gd")
## Le dossier d'essai du projet : la série témoin s'y écrit, s'y relit, puis s'efface — on ne laisse rien derrière.
const DOSSIER_ESSAI := "user://test_tmp"
## Là où l'extraction écrit ses images. ⚠️ Une texture qui EXISTE est indispensable pour qu'une série témoin se CHARGE :
## un `.tres` qui cite un chemin introuvable ne se relit pas, et l'essai ne prouverait alors plus rien.
const IMAGES_EXTRAITES := "res://Assets/Sprites/Units"


func test_le_coup_se_lit_dans_le_commentaire() -> void:
	_debut("L'instant du coup se lit dans le commentaire du .txt")
	# ⚠️⚠️ LE PIÈGE DE CE FICHIER, ET LA RAISON D'ÊTRE DE CE TEST : « C04 #Prepare HP depletion routine; needed to
	# animate return to standing frame after hit » CONTIENT le mot « hit » et n'est PAS le coup. Une recherche naïve
	# (« cette ligne parle-t-elle du coup ? ») prendrait cette préparation, et le coup porterait trop tôt.
	# ⭐ Ici la ligne piège est AVANT le vrai marqueur : si elle était prise, la mesure serait celle de son tick.
	var avec_piege := _geste([
		1, 2, 1, 1, 2, 2, 8, 2, 2,
		"C04 #Prepare HP depletion routine; needed to animate return to standing frame after hit",
		"C15 #Slight vibration of screen",
		"C1A #Normal hit",
		3, 1, 2, 2, 2, 2, 2, 2, 2, 3, 4, 5, 6,
	])
	_egal(OUTIL._part_du_coup(avec_piege), 21.0 / 57.0, "Le coup est lu au vrai marqueur (21 ticks sur 57)")
	# ⭐⭐ Et une critique se lit de la même façon, sur son propre mot.
	var critique := _geste([1, 2, 1, 1, 2, 2, 8, 2, 2, "C0A #Critical hit", 1, 2, 3, 4])
	_egal(OUTIL._part_du_coup(critique), 21.0 / 31.0, "Une critique se lit sur « Critical hit »")
	# ⚠️ Un geste qui n'a pas de coup (une garde, une esquive, un repos) ne dit RIEN : -1, et surtout pas zéro.
	_egal(OUTIL._part_du_coup(_geste([1, 1, 2, "C02 #Start of dodge", 1, 1])), -1.0, "Sans marqueur, aucune mesure")
	_egal(OUTIL._part_du_coup([]), -1.0, "Un geste vide non plus")
	_fin("L'instant du coup se lit dans le commentaire du .txt")


## ⭐⭐⭐⭐⭐ (22 déc. 2026) LA LANGUE DES COMMENTAIRES NE DOIT RIEN CHANGER — ET C'EST LE CODE QUI LE GARANTIT.
##
## ⚠️⚠️ LE DÉPÔT FE COMMENTE EN ANGLAIS **OU EN JAPONAIS, SELON LE DOSSIER**, et c'est MESURÉ : la planche de lance du
## chevalier écrit `#Normal hit`, alors que sa planche de hache, juste à côté, écrit `#ノーマルヒットのエフェクト` (effet
## de coup normal) et `#クリティカルヒット` (coup critique). ⚠️ Et certaines lignes de commande ne portent aucun
## commentaire du tout. Une règle qui ne lit que l'anglais fait donc tomber ces planches EN SILENCE : aucune part ne
## s'écrit dans la série, et le jeu retombe sur les constantes d'une AUTRE classe — il frappe à contretemps sans que rien
## ne le dise. C'est le genre de défaut qu'on ne découvre qu'en le voyant à l'écran.
##
## ⭐⭐⭐ D'OÙ LA RÈGLE, ET SA PLUS SOLIDE LECTURE : l'anglais, le japonais, puis **LE CODE DE LA COMMANDE** (`C1A` pour
## le coup normal, `C0A` et `C08` pour le coup critique, `C05` pour le lancement du sort) — c'est le langage du MOTEUR
## de Fire Emblem, il ne dépend d'aucune langue et ne change pas d'un auteur à l'autre.
func test_la_langue_des_commentaires_ne_change_rien() -> void:
	_debut("Le coup se lit en anglais, en japonais, ou sans commentaire du tout (le code parle)")
	# Le même geste, écrit de quatre façons : 7 ticks d'images, la ligne du coup, 4 ticks de suite (11 en tout).
	var anglais := _geste([1, 2, 1, 1, 2, "C1A #Normal hit", 2, 2])
	_egal(OUTIL._part_du_coup(anglais), 7.0 / 11.0, "En anglais, le commentaire donne la mesure")
	var japonais := _geste([1, 2, 1, 1, 2, "C1A                               #ノーマルヒットのエフェクト", 2, 2])
	_egal(OUTIL._part_du_coup(japonais), 7.0 / 11.0, "En japonais aussi (« ノーマルヒット » = coup normal)")
	var nu := _geste([1, 2, 1, 1, 2, "C1A", 2, 2])
	_egal(OUTIL._part_du_coup(nu), 7.0 / 11.0, "⭐ Et SANS aucun commentaire : c'est le code `C1A` qui parle")
	var critique_japonais := _geste([1, 2, 1, 1, 2, "C0A #クリティカルヒット", 2, 2])
	_egal(OUTIL._part_du_coup(critique_japonais), 7.0 / 11.0, "Un coup critique japonais également (`C0A`)")
	# ⚠️⚠️ ET LE PIÈGE RESTE LE PIÈGE DANS TOUTES LES LANGUES : la PRÉPARATION de la déplétion (`C04`) n'est pas le coup,
	# même quand elle passe avant lui — et c'est le code, là encore, qui fait la différence.
	var piege := _geste([1, 2, 1, 1, 2, "C04 #攻撃が命中した時に、HPを減らす準備をする。", 2, "C1A #Normal hit", 2])
	_egal(OUTIL._part_du_coup(piege), 9.0 / 11.0, "⭐ Le `C04` japonais n'est pas le coup : seul le `C1A` marque")
	_fin("Le coup se lit quelle que soit la langue")


func test_le_lancement_du_sort_est_la_mesure_de_repli() -> void:
	_debut("Le lancement du sort est la mesure de repli d'un geste magique")
	# ⚠️⚠️ LE MODE 5 D'UNE PLANCHE MAGIQUE NE MARQUE AUCUN COUP : c'est une INCANTATION (« C05 #Call spell associated
	# with equipped weapon »), et c'est le SORT qui frappe, dans sa propre planche. ⭐ Le repli n'est pas une devinette :
	# dans la critique du même fichier, la « Critical hit » (C08) et le « Call spell » (C05) tombent AU MÊME TICK —
	# l'instant où la planche appelle le sort EST donc celui où le coup part.
	var sort := _geste([1, 2, 3, "C05 #Call spell associated with equipped weapon", 2, 1, 1])
	_egal(OUTIL._part_du_coup(sort), 6.0 / 10.0, "Sans marqueur, le lancement du sort donne la mesure")
	# ⭐⭐ ET LE VRAI MARQUEUR PASSE TOUJOURS AVANT, même placé plus loin dans le geste : sa place est celle du fichier.
	var les_deux := _geste([1, 1, "C05 #Call spell associated with equipped weapon", 2, "C1A #Normal hit", 6])
	_egal(OUTIL._part_du_coup(les_deux), 4.0 / 10.0, "Un coup marqué l'emporte sur le lancement du sort (4 sur 10)")
	_fin("Le lancement du sort est la mesure de repli d'un geste magique")


func test_la_mesure_voyage_dans_la_serie() -> void:
	_debut("La mesure voyage dans la série, et le jeu la relit")
	# 1. CE QUE LE JEU DEMANDE À UNE SÉRIE : la part d'un clip, ou rien du tout.
	_egal(AnimationsDeCreature.part_du_coup_mesuree(null, &"attack"), 0.0, "Une image fixe (aucune série) ne dit rien")
	var nue := SpriteFrames.new()
	_egal(AnimationsDeCreature.part_du_coup_mesuree(nue, &"attack"), 0.0, "Une série sans mesure non plus")
	var temoin := SpriteFrames.new()
	temoin.set_meta(AnimationsDeCreature.CLE_DE_LA_PART, {"attack": 0.529, "dodge": 0.0})
	_egal(AnimationsDeCreature.part_du_coup_mesuree(temoin, &"attack"), 0.529, "La mesure de la série est rendue")
	_egal(AnimationsDeCreature.part_du_coup_mesuree(temoin, &"attack_critical"), 0.0, "Un clip non mesuré ne dit rien")
	_egal(AnimationsDeCreature.part_du_coup_mesuree(temoin, &"dodge"), 0.0, "…et une part nulle est une ABSENCE")

	# 2. LA MÊME MESURE, ÉCRITE PAR L'OUTIL DANS UN `.tres`, SE RELIT APRÈS COUP : c'est le seul chemin qui relie
	#    l'extraction au jeu, et un changement de format le casserait sans que rien d'autre ne le montre.
	var image := _une_image_extraite()
	if image.is_empty():
		_verifier(false, "Aucune image extraite sous %s pour écrire la série témoin" % IMAGES_EXTRAITES)
		_fin("La mesure voyage dans la série, et le jeu la relit")
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOSSIER_ESSAI))
	var chemin := "%s/serie_temoignage.tres" % DOSSIER_ESSAI
	var clips: Array = [{"nom": "attack", "images": [image], "durees": [0.4], "boucle": false}]
	var erreurs := PackedStringArray()
	var ecrit: bool = OUTIL._ecrire_la_serie(chemin, clips, erreurs, {"attack": 0.529, "attack_critical_ranged": 0.758})
	_verifier(ecrit, "La série témoin s'écrit (%s)" % str(erreurs))
	var serie: SpriteFrames = load(chemin)
	_verifier(serie != null, "…et se relit")
	if serie != null:
		_egal(
			AnimationsDeCreature.part_du_coup_mesuree(serie, &"attack"), 0.529,
			"La part écrite se relit dans la ressource"
		)
		_egal(
			AnimationsDeCreature.part_du_coup_mesuree(serie, &"attack_critical_ranged"), 0.758,
			"…pour chaque geste mesuré"
		)
		_egal(
			AnimationsDeCreature.part_du_coup_mesuree(serie, &"dodge"), 0.0,
			"…et un geste que rien ne mesure ne dit rien"
		)
	# ⚠️ ON EFFACE DERRIÈRE SOI : le dossier d'essai ne garde pas la série témoin.
	if FileAccess.file_exists(ProjectSettings.globalize_path(chemin)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(chemin))
	_fin("La mesure voyage dans la série, et le jeu la relit")


## ==============================================================================

## UN GESTE ÉCRIT À LA MAIN : chaque nombre est une image (ses ticks), chaque texte est une ligne du `.txt`.
## ⚠️ C'est exactement la forme du fichier d'origine (`12 p- Axe_000.png`), et c'est elle qui est éprouvée ici.
func _geste(bouts: Array) -> Array:
	var lignes: Array = []
	for bout in bouts:
		if bout is int:
			lignes.append("%d p- image.png" % bout)
		else:
			lignes.append(str(bout))
	return lignes


## UNE IMAGE RÉELLE DU PROJET, écrite par l'extraction : une série témoin ne se CHARGE pas si sa texture n'existe pas.
##
## ⚠️⚠️ ELLE SE CHERCHE À TOUTES LES PROFONDEURS, ET C'EST UNE CORRECTION DU 24 DÉC. 2026. Les images d'une classe à
## PLUSIEURS ARMES sont rangées UN CRAN PLUS BAS — `Units/Knight/battle/lance/attack/…`, le rangement voulu par l'auteur —
## là où celles d'une classe à une seule planche sont à `Units/<Classe>/battle/<action>/`. Ce chercheur ne descendait qu'un
## cran et ne trouvait donc plus RIEN : l'essai tombait pour une raison qui n'a rien à voir avec ce qu'il éprouve (écrire la
## mesure dans une série, puis la relire). ⚠️ Le rangement des images ne le regarde pas — il lui faut UNE image.
##
## ⚠️ CE N'EST PAS UNE DONNÉE DU CATALOGUE RECOPIÉE : c'est la FORME du rangement de l'outil, et l'essai la traverse au
## lieu de la citer, si bien qu'une classe neuve ne le fait pas tomber.
const PROFONDEUR_DES_IMAGES := 4


func _une_image_extraite() -> String:
	return _une_image_sous(IMAGES_EXTRAITES, 0)


## Une image `.png` sous ce dossier, en descendant jusqu'à `PROFONDEUR_DES_IMAGES` crans — largement assez pour les deux
## rangements connus (`battle/<action>/` et `battle/<arme>/<action>/`).
func _une_image_sous(dossier: String, profondeur: int) -> String:
	var ici := DirAccess.open(dossier)
	if ici == null:
		return ""
	for fichier in ici.get_files():
		if str(fichier).ends_with(".png"):
			return "%s/%s" % [dossier, fichier]
	if profondeur >= PROFONDEUR_DES_IMAGES:
		return ""
	for classe in ici.get_directories():
		var trouve := _une_image_sous("%s/%s" % [dossier, classe], profondeur + 1)
		if not trouve.is_empty():
			return trouve
	return ""


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		var detail := "%s (obtenu %s, attendu %s)" % [message, str(obtenu), str(attendu)]
		push_error(detail)
		echecs.append(detail)


func _debut(titre: String) -> void:
	print("  ", titre)


func _fin(titre: String) -> void:
	if not echecs.is_empty():
		push_error("%s : %d vérification(s) en échec" % [titre, echecs.size()])
		echecs.clear()
