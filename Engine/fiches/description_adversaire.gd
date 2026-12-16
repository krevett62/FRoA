class_name DescriptionAdversaire
extends RefCounted

## ⭐⭐⭐ CE QU'ON SAIT D'UN ADVERSAIRE — LE TEXTE, ET RIEN QUE LE TEXTE.
##
## Demande de l'auteur (8 déc. 2026) : « on a déjà une feuille pour les statistiques de personnage,
## j'aimerais quelque chose de similaire mais un peu moins grand pour afficher des informations sur les
## adversaires, mais ces informations pourront être variables selon des conditions ou même être juste des
## ??? (lié à l'utilisation de la compétence connaissance) ».
##
## ⇒ CE FICHIER EST LA RÈGLE : à partir d'un adversaire — une `FicheEntite`, comme tout le monde dans ce
## jeu — et d'un RANG de connaissance (voir `Identification`), il rend le texte que l'écran affichera. Ce
## qui n'est pas connu s'écrit « ??? ». Un écran qui voudra la fiche d'un adversaire n'aura qu'à poser ce
## texte dans un label : il n'a aucune règle à connaître.
##
## ⭐⭐⭐ LES SECTIONS SONT CELLES DE L'AUTEUR, dans l'ordre de SES quatre seuils (voir
## `GameConstants.IDENTIFICATION_SEUILS`, qui porte les DD) — et dans l'ordre qu'il a redonné le 8 déc. :
##   1. les CARACTÉRISTIQUES (le nom, lui, est le TITRE de la fiche) ;
##   2. les POINTS DE VIE — « hp: X/Y ou ??? / Y (si une seule partie découverte) » ;
##   3. les ATTAQUES & CAPACITÉS ;
##   4. les RÉSISTANCES (et ce qu'elles comprennent : réductions, RM, DIS).
##
## ⚠️⚠️ IL NE LANCE AUCUN DÉ : le jet vit dans `Identification`, et le rang en vient. Cette fonction ne
## connaît que le RÉSULTAT — c'est ce qui permet de le tirer d'un bestiaire, d'un objet identifié ou du
## simple fait d'avoir déjà touché la créature : autant de conditions, un seul lecteur.
##
## ⚠️ LA RÈGLE DU ZÉRO, COMME PARTOUT : rien de nul ne s'écrit. Une caractéristique à 0, une résistance à
## 0 % ne font pas une ligne — une section ouverte mais vide dit « aucune », jamais douze zéros.

## Ce qui s'écrit à la place de ce qu'on ignore.
const INCONNU := "???"

## Ce qu'écrit une section OUVERTE qui n'a rien à dire (même mot que la fiche de personnage).
const RIEN := "aucune"

## LES SECTIONS, DANS L'ORDRE OÙ ELLES S'OUVRENT. `rang` est le niveau de connaissance qu'il faut
## ATTEINDRE pour que la section cesse de dire « ??? ». ⚠️ L'ORDRE EST CELUI DES SEUILS de l'auteur : la
## première section s'ouvre au premier seuil, la deuxième au deuxième, et ainsi de suite — et `Identification`
## s'appuie là-dessus pour compter les rangs.
const SECTIONS: Array = [
	{"id": "caracteristiques", "titre": "CARACTÉRISTIQUES", "rang": 1},
	{"id": "hp", "titre": "hp", "rang": 2},
	{"id": "attaques", "titre": "ATTAQUES & CAPACITÉS", "rang": 3},
	{"id": "resistances", "titre": "RÉSISTANCES", "rang": 4},
]


## Le rang le plus haut que le catalogue connaît : un appelant qui veut « tout savoir » n'a pas à
## écrire un chiffre (et n'aura pas à le corriger si une section s'ajoute).
static func get_rang_maximal() -> int:
	var haut := 0
	for section in SECTIONS:
		haut = maxi(haut, int(section["rang"]))
	return haut


## La section est-elle ouverte à ce rang-là ? Publique, pour qu'un écran puisse composer sa propre mise
## en page (en-têtes, couleurs) sans réécrire la règle des rangs.
static func est_ouverte(section: Dictionary, rang: int) -> bool:
	return rang >= int(section.get("rang", 0))


## ⭐ LE TITRE DE LA CRÉATURE : son nom dès que la première section est ouverte, « ??? » (ou son nom
## d'attente) avant — c'est la demande de l'auteur au premier seuil : avant lui, on ne sait même pas à quoi
## on a affaire.
##
## ⭐⭐ `nom_origine` EST LE NOM DE LA CRÉATURE, SI L'APPELANT LE CONNAÎT (demande de l'auteur, 8 déc. 2026 :
## « juste indique le nom d'origine de la créature "Acolyte", le A/B/C en fonction du premier du groupe on
## peut l'enlever dans la fiche »). Un groupe d'ennemis RENOMME ses instances (« Acolyte A », « Acolyte B »,
## voir GroupeEnnemis) pour qu'on puisse les distinguer en combat ; la fiche, elle, parle de l'ESPÈCE — et
## c'est `GroupeEnnemis.nom_groupe` qui garde le nom d'origine. Vide, on retombe sur le nom de l'instance.
static func get_titre(adversaire: FicheEntite, rang: int, nom_origine: String = "") -> String:
	if adversaire == null:
		return ""
	if est_ouverte(_section("caracteristiques"), rang):
		return nom_origine if not nom_origine.is_empty() else adversaire.nom
	# ⭐⭐ LE NOM QU'ON LUI DONNE FAUTE DE LE CONNAÎTRE : « nom_inconnu », le pendant de
	# `FicheItem.nom_non_identifie`. Ça vaut mieux qu'un « ??? » : une silhouette se décrit (« Forme
	# voûtée, à quatre pattes ») même quand on ignore son nom.
	# ⚠️ Vide, on retombe sur « ??? » — la règle du zéro, comme partout.
	return adversaire.nom_inconnu if not adversaire.nom_inconnu.is_empty() else INCONNU


## ⭐ LE TEXTE COMPLET : le titre, puis chaque section — ouverte, ou « ??? ». C'est ce qu'on écrit dans un
## journal ou une info-bulle, là où il n'y a pas de label pour porter le titre à part.
static func get_texte(adversaire: FicheEntite, rang: int, nom_origine: String = "") -> String:
	if adversaire == null:
		return ""
	return "[b]%s[/b]\n%s" % [get_titre(adversaire, rang, nom_origine), get_corps(adversaire, rang)]


## ⭐⭐ LES SECTIONS SEULES, SANS LE TITRE (demande de l'auteur, 8 déc. 2026 : la petite fiche a un label
## pour le titre). ⚠️ CONSTATÉ À L'ÉCRAN : en donnant `get_texte` à un écran qui affiche déjà le titre, on
## voyait le nom de la créature DEUX FOIS — une fois en grand, une fois en tête du corps.
static func get_corps(adversaire: FicheEntite, rang: int) -> String:
	if adversaire == null:
		return ""
	var lignes := PackedStringArray()
	# ⭐⭐⭐ CE QU'ELLE EST, EN QUELQUES MOTS (voir FicheEntite.description) : AVANT L'IDENTITÉ, ELLE SE TAIT.
	# Une description d'espèce en dit plus long que n'importe quel nom, et le joueur ne doit rien apprendre
	# qu'il n'a pas gagné — c'est la même règle que le titre (voir get_titre).
	if rang >= 1 and not adversaire.description.strip_edges().is_empty():
		lignes.append(adversaire.description.strip_edges())
	for section in SECTIONS:
		lignes.append("")
		lignes.append("[b]%s[/b]" % str(section["titre"]))
		# ⚠️⚠️ FERMÉE ET VIDE NE SONT PAS LA MÊME CHOSE, et le texte doit le dire : une section fermée
		# affiche « ??? » (on ignore), une section OUVERTE qui n'a rien à annoncer affiche « aucune » (on
		# sait, et il n'y a rien). MESURÉ : sans cette distinction, une créature sans résistance montrait
		# « ??? » devant ses résistances au rang maximal — on aurait cru qu'on les ignorait encore.
		if not est_ouverte(section, rang):
			lignes.append(INCONNU)
			continue
		var corps := _texte_de_section(adversaire, str(section["id"]), rang)
		lignes.append(corps if not corps.is_empty() else RIEN)
	return "\n".join(lignes)


## Une section de la table, par son identifiant — pour ne jamais dépendre de son ORDRE.
static func _section(id: String) -> Dictionary:
	for section in SECTIONS:
		if str(section["id"]) == id:
			return section
	return {}


## ⚠️ LE CŒUR : le corps d'UNE section. Vide quand elle est fermée — l'appelant écrit alors « ??? ».
static func _texte_de_section(adversaire: FicheEntite, id: String, rang: int) -> String:
	if not est_ouverte(_section(id), rang):
		return ""
	match id:
		"caracteristiques":
			return _caracteristiques(adversaire)
		"hp":
			return _hp(adversaire, rang)
		"attaques":
			return _attaques(adversaire)
		"resistances":
			return _resistances(adversaire)
	return ""


## LES CARACTÉRISTIQUES, CELLES DU SYSTÈME DE LA PARTIE : le d20 n'a ni Mental ni Agilité, le d100 n'a ni
## Sagesse ni Chance. C'est `GameConstants` qui tranche, comme pour la fiche de personnage. ⚠️ Le NOM de la
## créature n'est pas ici : c'est le titre de la fiche (voir `get_titre`).
static func _caracteristiques(adversaire: FicheEntite) -> String:
	var morceaux := PackedStringArray()
	for cle in GameConstants.get_stats_du_systeme(GameState.get_systeme_de_regles()):
		var total := adversaire.get_stat_totale(cle)
		if total == 0:
			continue
		morceaux.append("%s %d" % [GameConstants.get_abrege_stat(cle), total])
	return "  ·  ".join(morceaux)


## ⭐⭐⭐ « hp: X/Y ou ??? / Y (si une seule partie découverte) » — mot pour mot de l'auteur. Le maximum se
## découvre AVANT ce qu'il lui reste : tant qu'on n'a que lui, c'est « ??? » qui occupe la première place.
## On lit donc le rang de LA SECTION SUIVANTE (les attaques), qui est celui de la découverte des points de
## vie restants — même seuil, comme dans la mécanique de l'auteur (« Seuil 3: pv_actuels, pouvoirs »).
static func _hp(adversaire: FicheEntite, rang: int) -> String:
	# ⚠️ `get_pv_max_totale()` ET NON LE CHAMP : c'est le point de lecture des PV maximum, et le seul
	# juste (voir FicheEntite). Pour un ADVERSaire les deux se confondent — sa fiche porte ses PV finaux,
	# et la Constitution ne s'y ajoute jamais (voir get_pv_de_constitution) — mais un monstre doté d'un
	# objet ou d'un état qui touche PV_MAX passe par ici, et le montre alors comme il faut.
	if rang >= int(_section("attaques").get("rang", 0)):
		return "%d / %d" % [adversaire.pv_actuels, adversaire.get_pv_max_totale()]
	return "%s / %d" % [INCONNU, adversaire.get_pv_max_totale()]


## LES ATTAQUES & CAPACITÉS : combien de coups il porte, et ce dont il est capable. ⚠️ Les capacités sont
## celles qu'il PEUT réellement lancer (voir FicheEntite.get_capacites_utilisables) : une capacité hors
## règles ne se montre pas, puisqu'elle ne se joue pas. Un seul coup ne s'annonce pas (c'est le cas
## ordinaire : le dire n'apprendrait rien).
static func _attaques(adversaire: FicheEntite) -> String:
	var morceaux := PackedStringArray()
	if adversaire.nb_attaques > 1:
		morceaux.append("%d attaques" % adversaire.nb_attaques)
	for capacite in adversaire.get_capacites_utilisables():
		if capacite != null:
			morceaux.append(capacite.nom)
	return "  ·  ".join(morceaux)


## LES RÉSISTANCES : ce qu'il encaisse (en POURCENTAGES : 100 % = immunité, au-delà il absorbe), ce qu'il
## retranche (les réductions), puis ses deux protections de haut niveau — la RM et la DIS, que l'auteur
## nomme lui-même dans son quatrième seuil.
static func _resistances(adversaire: FicheEntite) -> String:
	var morceaux := PackedStringArray()
	for type_degat in adversaire.resistances:
		var valeur := int(adversaire.resistances[type_degat])
		if valeur != 0:
			morceaux.append("%s %d%%" % [GameConstants.get_nom_type_degats(type_degat), valeur])
	for type_degat in adversaire.reduction:
		var valeur := adversaire.get_reduction_totale(type_degat)
		if valeur != 0:
			morceaux.append("%s -%d" % [GameConstants.get_nom_type_degats(type_degat), valeur])
	var rm := adversaire.get_stat_totale("mr")
	if rm != 0:
		morceaux.append("RM %d%%" % rm)
	# ⭐⭐ LA RÉSISTANCE AUX ÉTATS : le second chiffre « MagicResist% » de Wizardry, et la seule des
	# défenses qui ne se voie pas à l'œuvre — un état qu'elle refuse ne s'affiche nulle part. Elle se
	# lit donc ICI, entre la RM (les sorts qui frappent) et la DIS (les coups qui se jettent).
	var rm_etats := adversaire.get_stat_totale("statuts_resistance")
	if rm_etats != 0:
		morceaux.append("RM états %d%%" % rm_etats)
	var dis := adversaire.get_stat_totale("dissimulation")
	if dis != 0:
		morceaux.append("DIS %d%%" % dis)
	return "  ·  ".join(morceaux)
