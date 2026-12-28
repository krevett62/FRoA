extends RefCounted

## IMPORT DES MONSTRES DE D&D 5e (dossier d20).
##
## Lit `Docs/XML/DD5_Monster.xml` (le compendium posé par l'auteur) et écrit un `FicheEntite` par
## monstre dans `res://Resources/Monsters/d20_custom/`. Relançable, comme l'import du classeur.
##
## ⚠️ PROTECTION DES MONSTRES ÉCRITS À LA MAIN : l'outil note les fichiers qu'il a écrits dans
## `Docs/XML/monstres_5e_importes.txt` et n'écrase QUE ceux-là. Un monstre du projet qui porterait
## le même identifiant est signalé et laissé intact.
##
## CE QUI EST PRIS, ET COMMENT
##   <str>…<cha>       → les six caractéristiques du d20. Le CHARISME de 5e tombe dans `chance`,
##                       qui est déjà l'une des six (voir STATS_SYSTEME_D20) : même valeur, même
##                       place, rien à convertir.
##   <hp>84 (13d8+26)  → pv_max = 84 MOINS la part de Constitution (niveau × modificateur), et hd = les dés
##                       sans elle. Le compendium écrit ses PV **finaux**, Constitution comprise : le moteur
##                       l'ajoute à la lecture, comme à tout le monde (5 janv. 2027).
##   <ac>17 (natural)  → classe_armure = 17 (l'entier de tête). C'est bien `classe_armure` que la
##                       création du personnage remplit, pas `bonus_classe_armure`.
##   <save>Dex +7, …   → vigueur / reflexe / volonte. ⚠️ 5e n'écrit QUE les caractéristiques
##                       MAÎTRISÉES : les autres valent le modificateur, donc on les calcule.
##                       Vigueur = le meilleur de Force/Constitution, Réflexe de Dex/Intelligence,
##                       Volonté de Sagesse/Charisme (la conversion demandée par l'auteur).
##   <attack>Nom|bonus|dégâts → une FicheCapacite par attaque, la mécanique dans `effets_hit` (elle
##                       ne s'applique que si le coup porte) ; le dé de la PREMIÈRE attaque garnit
##                       aussi l'attaque de base de la fiche, pour qu'un monstre sans capacité
##                       puisse toujours frapper. ⚠️ Un bonus VIDE (« Cold Breath||10d8 ») avec un
##                       jet de sauvegarde dans le texte n'est pas une attaque mais un POUVOIR.
##   <action> à sauvegarde → une FicheCapacite `no_attack` : la créature la lance, c'est la CIBLE
##                       qui se défend. La difficulté ÉCRITE du compendium (« DC 18 ») va dans
##                       `dd_fixe`, les dés dans `effets`, et l'ÉTAT infligé quand le texte nomme
##                       une condition que le catalogue connaît (« or be magically charmed »).
##                       Le discriminant est la difficulté ÉCRITE : sans elle, ce n'est pas un
##                       pouvoir mais un trait qui PARLE de sauvegardes (Résistance légendaire) —
##                       il reste une description.
##   <conditionImmune> → le champ `statuts_immunises` DE LA CRÉATURE : c'est lui que lit
##                       `FicheEntite.get_immunites()`, et `appliquer_statut` teste l'immunité
##                       AVANT de poser l'état (comme le ApplyStatus du classeur). ⚠️ Ce n'est plus
##                       la capacité « Immunités » : depuis le 5 janv. 2027 la fiche d'une capacité
##                       n'a plus de liste à elle, et un trait du corps n'est pas un talent. Les
##                       conditions que le moteur ne nomme pas — restrained, grappled, prone,
##                       deafened, unconscious, incapacitated, invisible — sont RELEVÉES au rapport
##                       et laissées de côté, et « exhaustion » est déjà le système de Fatigue du
##                       moteur : on n'invente aucune entrée.
##   <cr>              → level (l'entier du CR, au moins 1) et xp_donnee (la table d'XP par CR de 5e).
##   resist/immune/vulnerable → `resistances` en POURCENTAGE (+50 / +100 / −25), la convention du
##                       classeur d'origine.
##                       ⚠️⚠️ LA CONDITION « from NONMAGICAL weapons » N'EST PAS ÉCRITE ICI, ET C'EST VOULU (8 janv.
##                       2027) : elle est RETIRÉE du texte et part au rapport, donc la créature importée se met à
##                       résister à TOUT, une arme magique comprise. Ce n'est PAS une fatalité à rejouer : la passe
##                       `Outils/armes_non_magiques_des_monstres.gd` la repose sur les fiches existantes, en
##                       déplaçant la protection vers un effet de catégorie COMMUN (voir `GameConstants.Rarete`).
##                       ⭐ ET DEPUIS LE 10 JANV. 2027 ELLE ÉCRIT AUSSI LA MATIÈRE : « that aren't silvered / adamantine »
##                       et « nonmagical/nonsilver weapons » deviennent `matiere_qui_perce` sur la même brique (voir
##                       `GameConstants.Matiere`), et les attaques que le compendium déclare argentées ou « treated as
##                       magical and adamantine » reçoivent leur marque. ⚠️ L'import, lui, n'écrit toujours NI l'une
##                       NI l'autre : la matière reste à reposer par la même passe.
##                       ⭐ Si l'import est relancé un jour, c'est CETTE passe qu'il faut rejouer derrière — ou
##                       demander que la condition soit écrite ici du premier coup.
##   <trait> / <reaction> / <legendary> / action sans attaque → des capacités HORS RÈGLES
##                       (`FicheCapacite.unused_placeholder`) : leur description est gardée POUR
##                       MÉMOIRE sur la fiche du monstre, et le moteur ne les touche jamais.
##   <spells>          → de VRAIES capacités : chaque sort de la liste est résolu au catalogue de 5e
##                       (Resources/Spells/d20_custom) et attaché à la fiche du monstre. Ce qui
##                       paie un sort de monstre, ce sont les EMPLACEMENTS de son <slots>, lus dans
##                       `spell_slots_max` : un lanceur garde donc ses niveaux. Quand la créature n'a
##                       AUCUN <slots> — un lanceur inné —, c'est la FRÉQUENCE écrite dans le texte
##                       de son trait (« At will: … », « 3/day each: … ») qui est posée sur la fiche,
##                       par la surcharge par PORTEUR de `cout_capacites` / `usages_max_capacites` :
##                       sans elle, ces sorts seraient attachés mais jamais payables. Et si c'est une
##                       TABLE d'emplacements que le trait écrit en prose (« • 1st Level (4 slots):
##                       … »), elle est lue elle aussi. Ce qui n'a pas pu être résolu reste en
##                       description, hors règles.
##   <size>            → `gabarit` : les six tailles de D&D (voir GABARITS), un point c'est tout.
##   <type>, <skill>, <senses>, <languages>, <speed> → au rapport, aucun champ pour eux.
##
## ⚠️ LE PIÈGE PRINCIPAL : le bonus de maîtrise de 5e est DÉJÀ dans les nombres du fichier (le bonus
## d'attaque, les sauvegardes, la CA). Le moteur, lui, l'AJOUTE de son côté (le « terme de l'édition »,
## voir FicheEntite.get_terme_edition : il touche l'attaque, et les sauvegardes déclarées dans
## `sauvegardes_maitrisees`). On DÉCOMPOSE donc chaque nombre du compendium :
##   • la caractéristique reste dans la caractéristique (le moteur la lit tout seul) ;
##   • la maîtrise est RETRANCHÉE du nombre écrit, et remise par le drapeau ;
##   • le reste va dans `bonus_attaque`, qui est un ÉCART — d'où 0 pour un monstre de 5e ordinaire.
## Même raison pour `EffetCapacite.stat_effet`, laissé à NONE : la caractéristique est déjà comprise
## dans les dés, la compter en plus la doublerait.
##
## ⭐ LA RECHARGE : 5e écrit « (Recharge 5-6) » dans le nom de ses souffles. C'est traduit en
## `AbilityCost.RECHARGE` avec le taux en pourcentage (2 faces sur 6 = 33 %), pour que le monstre ne
## puisse plus sortir son pouvoir à chaque tour.

const CHEMIN_XML := "res://Docs/XML/DD5_Monster.xml"
const DOSSIER_SORTIE := "res://Resources/Monsters/d20_custom"
const FICHIER_MANIFESTE := "res://Docs/XML/monstres_5e_importes.txt"
## Le catalogue des sorts de 5e, d'où viennent les sorts que les monstres connaissent (`<spells>`).
## C'est le même dossier que celui de l'import des sorts (voir Outils/sorts_5e_vers_tres.gd).
const DOSSIER_SORTS := "res://Resources/Spells/d20_custom"

## L'icône de base du projet. Le compendium n'a AUCUNE image et une fiche sans visuel se voit mal
## dans l'arène : l'auteur a choisi celle-ci comme visuel de remplacement.
const ICONE := "res://Assets/Icons/icon.svg"

## ⭐⭐⭐ LE DOSSIER DES SPRITES 5e (patch du 18 déc. 2026). L'auteur fabrique ses sprites du Monster
## Manual un par un (voir `Assets/Sprites/Monsters/DnD`) et les câble À LA MAIN dans ses `.tres`,
## parce qu'il ne veut PAS relancer cet import. Ce patch ne change donc rien pour lui aujourd'hui :
## il rend l'outil SÛR si un jour il le relance — sans lui, un ré-import réécrirait les 738 fiches à
## `icon.svg` et effacerait son travail (les fiches sont dans le manifeste, elles ne sont donc PAS
## « protégées »).
##
## ⚠️ La règle de nom est celle de son dossier : le NOM D'AFFICHAGE, espaces en underscores
## (« Giant Rat » → `Giant_Rat.png`). La casse écrite compte sur Linux et Android, donc on cherche
## sans égard à la casse et on garde le nom RÉEL du fichier — exactement comme `_fichier_exact` de
## l'import du classeur (Docs/VBA/monstres_vers_tres.gd).
const DOSSIER_SPRITES := "res://Assets/Sprites/Monsters/DnD"

## L'XP que rapporte un monstre selon son facteur de puissance : la table de D&D 5e, reprise telle
## quelle. Le classeur d'origine portait une colonne XP ; 5e la déduit du CR, c'est donc elle qui
## donne `xp_donnee` (l'auteur a validé ce choix).
const XP_PAR_CR: Dictionary = {
	"0": 10, "1/8": 25, "1/4": 50, "1/2": 100,
	"1": 200, "2": 450, "3": 700, "4": 1100, "5": 1800,
	"6": 2300, "7": 2900, "8": 3900, "9": 5000, "10": 5900,
	"11": 7200, "12": 8400, "13": 10000, "14": 11500, "15": 13000,
	"16": 15000, "17": 18000, "18": 20000, "19": 22000, "20": 25000,
	"21": 33000, "22": 41000, "23": 50000, "24": 62000, "25": 75000,
	"26": 90000, "27": 105000, "28": 120000, "29": 135000, "30": 155000
}

## Les types de dégâts de 5e → ceux du moteur. Les deux listes ne se recouvrent pas exactement :
## 5e n'a ni « magique », ni « soin », ni « destruction », et le moteur n'avait ni « psychique »,
## ni « sonique » dans sa liste d20 — le sonique a été AJOUTÉ pour « thunder », et le psychique,
## qui existait déjà dans l'énuméré (c'est un type du d100), est entré dans la liste en même temps.
const TYPES_DEGATS: Dictionary = {
	"acid": GameConstants.TypeDegats.ACIDE,
	"bludgeoning": GameConstants.TypeDegats.CONTONDANT,
	"cold": GameConstants.TypeDegats.FROID,
	"fire": GameConstants.TypeDegats.FEU,
	"force": GameConstants.TypeDegats.FORCE,
	"lightning": GameConstants.TypeDegats.ELECTRICITE,
	"necrotic": GameConstants.TypeDegats.NECROTIQUE,
	"piercing": GameConstants.TypeDegats.PERFORANT,
	"poison": GameConstants.TypeDegats.POISON,
	"psychic": GameConstants.TypeDegats.PSYCHIQUE,
	"radiant": GameConstants.TypeDegats.SACRE,
	"slashing": GameConstants.TypeDegats.TRANCHANT,
	"thunder": GameConstants.TypeDegats.SONIQUE
}

## Les tailles de 5e → le gabarit du moteur (GameConstants.Gabarit). Le compendium n'emploie QUE ces
## six mots — mesuré sur ses 737 monstres : Medium, Large, Huge, Small, Tiny, Gargantuan. La
## correspondance est celle de D&D, sans arithmétique.
const GABARITS: Dictionary = {
	"tiny": GameConstants.Gabarit.TRES_PETITE,
	"small": GameConstants.Gabarit.PETITE,
	"medium": GameConstants.Gabarit.MOYENNE,
	"large": GameConstants.Gabarit.GRANDE,
	"huge": GameConstants.Gabarit.ENORME,
	"gargantuan": GameConstants.Gabarit.GIGANTESQUE
}

## Les neuf alignements de 5e → les quatre du moteur. « any » et « unaligned » n'en sont pas un.
const ALIGNEMENTS: Dictionary = {
	"lawful good": GameConstants.Alignements.GOOD,
	"neutral good": GameConstants.Alignements.GOOD,
	"chaotic good": GameConstants.Alignements.GOOD,
	"lawful neutral": GameConstants.Alignements.NEUTRAL,
	"neutral": GameConstants.Alignements.NEUTRAL,
	"chaotic neutral": GameConstants.Alignements.NEUTRAL,
	"lawful evil": GameConstants.Alignements.EVIL,
	"neutral evil": GameConstants.Alignements.EVIL,
	"chaotic evil": GameConstants.Alignements.EVIL
}

## Les nombres écrits en toutes lettres dans les actions (« makes TWO attacks »). Au-delà de dix,
## le compendium écrit des chiffres.
const NOMBRES_ANGLAIS: Dictionary = {
	"one": 1, "two": 2, "three": 3, "four": 4, "five": 5,
	"six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10
}

## ⭐ LES CONDITIONS DE 5e → les ÉTATS du moteur (les identifiants du catalogue `Statuts`, qui sont
## les noms de `GameConstants.States` en minuscules).
##
## Les deux vocabulaires ne se recouvrent PAS, et on n'invente rien : sur les treize conditions que
## le compendium emploie, **sept** ont un état chez nous. Les autres sont RELEVÉES au rapport et
## laissées de côté —
##   • « restrained », « grappled », « prone », « deafened », « unconscious », « incapacitated »,
##     « invisible » n'ont pas d'état (c'est le choix de l'auteur : les ignorer) ;
##   • « exhaustion » est déjà portée par le SYSTÈME DE FATIGUE du moteur (`Fatigue`, ses paliers
##     50/75/100) : en faire un état en plus compterait deux fois la même chose.
## Une immunité à ce que le moteur ne nomme pas ne se range nulle part : elle est seulement notée.
const CONDITIONS: Dictionary = {
	"blinded": "blind",
	"charmed": "charmed",
	"diseased": "disease",
	"frightened": "fear",
	"paralyzed": "paralysis",
	"petrified": "petrified",
	"poisoned": "poison",
	"stunned": "stun"
}

## Les conditions de 5e telles que le compendium les écrit, pour que le rapport puisse dire
## lesquelles restent sans état — « restrained », l'exemple donné par l'auteur.
const CONDITIONS_DE_5E: Array = [
	"blinded", "charmed", "deafened", "diseased", "exhaustion", "exhausted", "frightened",
	"grappled", "incapacitated", "invisible", "paralyzed", "petrified", "poisoned", "prone",
	"restrained", "stunned", "unconscious"
]

## ⭐ LES SAUVEGARDES DE 5e → celles du moteur. La correspondance suit celle des valeurs de sauvegarde
## (la conversion de l'auteur) : Force et Constitution vont à la Vigueur, Dextérité et Intelligence
## aux Réflexes, Sagesse et Charisme à la Volonté.
##
## `stat` est la caractéristique que le d100 lirait pour ce jet (le d20, lui, passe par le nom de la
## sauvegarde) : ⚠️ le Charisme n'a PAS d'entrée dans `Abilities` — c'est le Mental du d100 qui
## l'accueille, comme la Chance accueille le Charisme.
const SAUVEGARDES_DE_5E: Dictionary = {
	"strength": {
		"sauvegarde": GameConstants.TypeSauvegarde.VIGUEUR,
		"stat": GameConstants.Abilities.STRENGTH, "nom": "Force",
	},
	"constitution": {
		"sauvegarde": GameConstants.TypeSauvegarde.VIGUEUR,
		"stat": GameConstants.Abilities.CONSTITUTION, "nom": "Constitution",
	},
	"dexterity": {
		"sauvegarde": GameConstants.TypeSauvegarde.REFLEXE,
		"stat": GameConstants.Abilities.DEXTERITY, "nom": "Dextérité",
	},
	"intelligence": {
		"sauvegarde": GameConstants.TypeSauvegarde.REFLEXE,
		"stat": GameConstants.Abilities.INTELLIGENCE, "nom": "Intelligence",
	},
	"wisdom": {
		"sauvegarde": GameConstants.TypeSauvegarde.VOLONTE,
		"stat": GameConstants.Abilities.WISDOM, "nom": "Sagesse",
	},
	"charisma": {
		"sauvegarde": GameConstants.TypeSauvegarde.VOLONTE,
		"stat": GameConstants.Abilities.MENTAL, "nom": "Charisme",
	},
}


## Importe les monstres du compendium. Renvoie un compte rendu :
## { "ecrits": PackedStringArray, "proteges": PackedStringArray, "notes": PackedStringArray,
##   "erreurs": PackedStringArray, "recenses": Dictionary }
##
## `cr_voulus` : les facteurs de puissance à retenir (vide = TOUS).
## `par_cr`    : combien de monstres garder par CR (0 = tous) — sert à faire un ÉCHANTILLON réparti,
##               par exemple deux monstres par CR sur treize CR étagés pour une première fournée.
static func importer(cr_voulus: PackedStringArray = PackedStringArray(), par_cr: int = 0) -> Dictionary:
	var ecrits := PackedStringArray()
	var proteges := PackedStringArray()
	var notes := PackedStringArray()
	var erreurs := PackedStringArray()
	var recenses := {}

	var texte := FileAccess.get_file_as_string(CHEMIN_XML)
	if texte.is_empty():
		erreurs.append("Compendium introuvable : %s" % CHEMIN_XML)
		return _rapport(ecrits, proteges, notes, erreurs, recenses)

	DirAccess.make_dir_recursive_absolute(DOSSIER_SORTIE)
	var connus := _lire_manifeste()
	var icone: Texture2D = load(ICONE)
	if icone == null:
		notes.append("icône de remplacement illisible : %s" % ICONE)

	var blocs := _blocs_de(texte, "monster")
	notes.append("%d monstre(s) dans le compendium" % blocs.size())

	var pris_par_cr := {}
	var identifiants := PackedStringArray()
	var tous := {}

	for bloc in blocs:
		var cr := _champ(bloc, "cr")
		if not cr_voulus.is_empty() and not cr_voulus.has(cr):
			continue
		if par_cr > 0:
			var deja: int = int(pris_par_cr.get(cr, 0))
			if deja >= par_cr:
				continue
			pris_par_cr[cr] = deja + 1

		var nom := _champ(bloc, "name")
		if nom.is_empty():
			erreurs.append("Bloc sans nom (CR « %s ») : ignoré" % cr)
			continue

		var identifiant := _slug(nom)
		if identifiant.is_empty():
			erreurs.append("Nom sans identifiant utilisable : « %s »" % nom)
			continue
		# Deux créatures du même nom dans le compendium : la seconde est numérotée plutôt
		# qu'écrasée, et c'est signalé, parce que seul l'auteur sait laquelle garder.
		if tous.has(identifiant):
			var numero: int = int(tous[identifiant]) + 1
			tous[identifiant] = numero
			var numerote := "%s_%d" % [identifiant, numero]
			notes.append("« %s » : deuxième occurrence, écrite en %s" % [nom, numerote])
			identifiant = numerote
		else:
			tous[identifiant] = 1

		var chemin := "%s/%s.tres" % [DOSSIER_SORTIE, identifiant]
		if FileAccess.file_exists(chemin) and not connus.has(identifiant):
			proteges.append(identifiant)
			continue

		var monstre := _fabriquer(bloc, nom, cr, icone, notes, erreurs, recenses)
		var resultat := ResourceSaver.save(monstre, chemin)
		if resultat != OK:
			erreurs.append("Échec d'écriture pour %s (%d)" % [nom, resultat])
			continue
		ecrits.append(identifiant)
		identifiants.append(identifiant)

	# Un fichier que l'outil ne produit plus et qui n'existe plus a été SUPPRIMÉ À LA MAIN : on
	# l'oublie, sinon il reviendrait au prochain import.
	var oublies := PackedStringArray()
	for identifiant in connus:
		if identifiants.has(identifiant):
			continue
		if FileAccess.file_exists("%s/%s.tres" % [DOSSIER_SORTIE, identifiant]):
			identifiants.append(identifiant)
		else:
			oublies.append(identifiant)
	if not oublies.is_empty():
		notes.append("%d monstre(s) supprimé(s) à la main, oubliés du manifeste : %s" % [
			oublies.size(), ", ".join(oublies)
		])

	# ⚠️ Le manifeste est réécrit APRÈS un import partiel : il ne garde alors que ce qui vient d'être
	# écrit, plus ce qui existe encore sur le disque. Un import par lot doit donc COMPLÉTER le
	# manifeste, jamais le remplacer — sinon le lot suivant écraserait les fiches du précédent.
	_ecrire_manifeste(_manifeste_complet(identifiants, connus))
	return _rapport(ecrits, proteges, notes, erreurs, recenses)


## ==============================================================================
## FABRICATION D'UN MONSTRE
## ==============================================================================

## LE SPRITE DE LA CRÉATURE, s'il a été fabriqué (voir DOSSIER_SPRITES), sinon l'icône de
## remplacement. Rend `defaut` aussi quand le dossier n'existe pas : ne rien trouver est le cas
## NORMAL aujourd'hui, ce n'est pas une erreur et ça ne remplit pas le rapport.
## Le nom de fichier attendu dans DOSSIER_SPRITES pour un monstre : son NOM D'AFFICHAGE, espaces en
## underscores. ⚠️ Un nom de fiche peut contenir une BARRE OBLIQUE que le système de fichiers refuse
## (« Lizard King/Queen », « Succubus/Incubus ») : elle devient une parenthèse, la convention du
## dossier de l'auteur (`Lizard_King_(Queen).png`, `Succubus_(Incubus).png`).
static func _fichier_du_nom(nom: String) -> String:
	var fichier := nom.strip_edges().replace(" ", "_")
	var barre := fichier.find("/")
	if barre >= 0:
		fichier = "%s_(%s)" % [fichier.substr(0, barre), fichier.substr(barre + 1)]
	return fichier


static func _sprite_du_monstre(nom: String, defaut: Texture2D) -> Texture2D:
	var attendu := "%s.png" % _fichier_du_nom(nom)
	if not DirAccess.dir_exists_absolute(DOSSIER_SPRITES):
		return defaut
	var fichiers := DirAccess.get_files_at(DOSSIER_SPRITES)
	var chemin := ""
	if fichiers.has(attendu):
		chemin = "%s/%s" % [DOSSIER_SPRITES, attendu]
	else:
		for entree in fichiers:
			if entree.to_lower() == attendu.to_lower():
				chemin = "%s/%s" % [DOSSIER_SPRITES, entree]
				break
	if chemin.is_empty():
		return defaut
	var trouve: Texture2D = load(chemin)
	# ⚠️ Une image illisible ne doit pas laisser la fiche SANS visuel : l'icône de remplacement vaut
	# mieux qu'un sprite vide, qui ferait une créature invisible dans l'arène.
	return trouve if trouve != null else defaut


static func _fabriquer(bloc: String, nom: String, cr: String, icone: Texture2D,
	notes: PackedStringArray, erreurs: PackedStringArray, recenses: Dictionary) -> FicheEntite:
	var monstre := FicheEntite.new()
	monstre.nom = nom
	monstre.classe = GameConstants.Classes.MONSTRE
	monstre.race = GameConstants.Races.MONSTRE
	monstre.systeme = GameConstants.SystemeRegles.D20
	# ⚠️ ÉCRIT, et pas laissé au défaut de FicheEntite : tout le calcul de cet outil est celui de la
	# 5e (la maîtrise qu'on retranche, le terme que le moteur ajoutera). Le jour où le défaut
	# changerait, une fiche qui ne le déclare pas changerait de règle toute seule.
	# ⚠️⚠️ L'ÉDITION N'EST PLUS ÉCRITE SUR LA FICHE (5 janv. 2027) : une fiche MUETTE suit l'édition de sa CLASSE
	# (voir FicheEntite.get_edition et EDITION_SELON_LA_CLASSE). L'écrire ici la figeait en 5e, et régler la classe
	# en 3e ou en 4e n'aurait plus rien changé pour elle.
	# ⭐ Le sprite de l'auteur s'il existe (voir DOSSIER_SPRITES), l'icône de remplacement sinon : une
	# créature qui n'a pas encore son image reste servie comme avant, et celle qui l'a ne la perd plus
	# au prochain import.
	monstre.sprite = _sprite_du_monstre(nom, icone)
	monstre.icon = icone
	monstre.alignement = _alignement(_champ(bloc, "alignment"))

	# Les six caractéristiques. Le Charisme de 5e est la Chance du moteur.
	monstre.force = _entier(_champ(bloc, "str"))
	monstre.dexterite = _entier(_champ(bloc, "dex"))
	monstre.constitution = _entier(_champ(bloc, "con"))
	monstre.intelligence = _entier(_champ(bloc, "int"))
	monstre.sagesse = _entier(_champ(bloc, "wis"))
	monstre.chance = _entier(_champ(bloc, "cha"))

	# La défense et les réserves.
	#
	# ⚠️⚠️ LA CA S'ÉCRIT **NETTE** DEPUIS LE 5 JANV. 2027 (décision de l'auteur : « l'erreur au départ c'est d'être
	# parti lors de l'import sur valeur = CA totale alors qu'elle aurait dû déduire le modificateur de dextérité »).
	# Le moteur ajoute la Dextérité à la lecture, pour TOUT LE MONDE : écrire l'AC brut du compendium la compterait
	# deux fois (mesuré : jusqu'à +9 par fiche). On retire donc la part que le jeu rajoutera — la Dextérité, dont le
	# modificateur suit le plafond d'armure — et la créature joue exactement l'AC de son fichier.
	# ⚠️ Les caractéristiques sont écrites JUSTE AU-DESSUS : c'est ce qui rend ce calcul possible ici.
	monstre.classe_armure = _entier(_champ(bloc, "ac")) - monstre.get_modificateur_dexterite_pour_la_ca()
	var pv := _champ(bloc, "hp")
	monstre.pv_max = maxi(1, _entier(pv))
	monstre.pv_actuels = monstre.pv_max
	monstre.hd = _entre_parentheses(pv)
	monstre.level = _niveau_du_cr(cr)
	# ⚠️⚠️ ET LA CONSTITUTION SORT DES PV (5 janv. 2027), EXACTEMENT COMME ELLE SORT DE LA CA JUSTE AU-DESSUS : le
	# compendium écrit ses PV **finaux** — « 84 (13d8+26) », le +26 étant la Constitution de la créature par dé de
	# vie — et la classe MONSTRE la compte désormais À LA LECTURE, comme toutes les classes du d20 (voir
	# `FicheEntite.get_pv_de_constitution`). L'écrire ici la compterait DEUX fois (mesuré : jusqu'à +51 par fiche).
	# ⭐ La part du `hd` est retirée par la MÊME PORTE que la passe du bestiaire (`PvNetteDesMonstres.
	# hd_sans_la_part`) : la règle ne vit qu'une fois. ⚠️ Le niveau vient d'être posé à la ligne du dessus : c'est
	# lui qui décide la part, et rien d'autre.
	var part := monstre.get_pv_de_constitution()
	if part != 0:
		monstre.pv_max = maxi(1, monstre.pv_max - part)
		monstre.pv_actuels = monstre.pv_max
		var des_sans_la_part := PvNetteDesMonstres.hd_sans_la_part(monstre.hd, part)
		if not des_sans_la_part.is_empty():
			monstre.hd = des_sans_la_part

	# Les trois sauvegardes, par la conversion demandée par l'auteur.
	_sauvegardes(monstre, bloc)

	# Les résistances, dans la convention du classeur (+50 / +100 / −25).
	for type_degat in _types_de(bloc, "resist"):
		monstre.resistances[type_degat] = 50
	for type_degat in _types_de(bloc, "immune"):
		monstre.resistances[type_degat] = 100
	for type_degat in _types_de(bloc, "vulnerable"):
		monstre.resistances[type_degat] = -25
	_recenser(recenses, "resist", _champ(bloc, "resist"))
	_recenser(recenses, "immune", _champ(bloc, "immune"))
	_recenser(recenses, "vulnerable", _champ(bloc, "vulnerable"))

	# Les capacités : les traits et les actions sans attaque en description seule, une capacité par
	# attaque pour les autres — et, depuis que les états et leurs immunités existent, les vrais
	# POUVOIRS à sauvegarde et les immunités d'état.
	var attaques := _attaques(bloc, monstre, notes, erreurs, recenses)
	# ⚠️ L'ordre compte : les pouvoirs à sauvegarde sont convertis AVANT les descriptions, et leurs
	# noms passent aux descriptions pour qu'une même action ne soit pas écrite deux fois.
	var vus: Dictionary = {}
	var pouvoirs := _actions_a_sauvegarde(bloc, monstre, notes, recenses)
	for pouvoir in pouvoirs:
		vus[pouvoir.nom.to_lower()] = true
		monstre.capacites_innées.append(pouvoir)
	monstre.capacites_innées.append_array(_descriptions(bloc, monstre, notes, vus, recenses))
	_immunites(bloc, monstre, recenses)

	# L'attaque de BASE de la fiche : la première attaque du monstre. Elle sert quand l'IA n'a pas de
	# capacité à jouer, et l'arène s'en sert aussi. ⚠️ ÉCART : le bonus du fichier comprend déjà la
	# maîtrise ET la caractéristique, on retranche donc le modificateur de Force que le moteur
	# ajoutera de son côté (une attaque naturelle se fait à la Force, voir FicheEntite).
	if not attaques.is_empty():
		var principale: Dictionary = attaques[0]
		var bonus: int = int(principale["bonus"])
		# ⚠️ ÉCART : le bonus du fichier comprend la caractéristique ET la maîtrise, et le moteur
		# rajoute LES DEUX de son côté — la Force par l'attaque naturelle, la maîtrise par le terme
		# de l'édition (voir FicheEntite.get_terme_edition, qui touche « attaque » en 5e). On les
		# retranche donc toutes les deux : pour un monstre de 5e ordinaire, il reste 0, et le total
		# rendu par le moteur est exactement celui du compendium.
		monstre.bonus_attaque = bonus - monstre.get_modificateur("force") - monstre.get_bonus_edition()
		monstre.degats = str(principale["degats"])
		var type_degat: GameConstants.TypeDegats = principale["type_degats"]
		monstre.type_effet = type_degat
		monstre.portee = int(principale["portee"])

	# ⚠️ Le nombre d'attaques : la ligne « Multiattack » le dit, sinon UNE. Le nombre de balises
	# <attack> ne le dit pas — ce sont les options d'une même action, pas des coups par tour.
	monstre.nb_attaques = maxi(1, _multiattaque(bloc))

	# ⭐ LES EMPLACEMENTS DE SORTS : ce sont eux qui paient les sorts que la créature connaît (voir
	# _sorts). ⚠️ La grande majorité des monstres n'en a aucun — et c'est la vérité du compendium —
	# mais deux poignées de créatures écrivent leur table AILLEURS que dans un <slots> : celle qui
	# n'a que des fréquences (« 3/day each: … », voir `_frequences`) ne paie rien en emplacement, et
	# celle qui écrit ses niveaux en PROSE les reçoit ici (voir `_emplacements_du_texte`).
	var brut_slots := _champ(bloc, "slots")
	if brut_slots.strip_edges().is_empty():
		monstre.spell_slots_max = _emplacements_du_texte(bloc)
		if monstre.spell_slots_max != [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]:
			_recenser(recenses, "table d'emplacements écrite en prose dans le trait", monstre.nom)
	else:
		monstre.spell_slots_max = _emplacements(brut_slots)
	monstre.spell_slots_actuels = monstre.spell_slots_max.duplicate()

	# Ce que le monstre rapporte, et ce qu'il ne porte pas.
	monstre.xp_donnee = _xp_du_cr(cr)
	monstre.goldvalue = "0"
	_recenser(recenses, "type", _champ(bloc, "type"))
	# La TAILLE de 5e devient le gabarit du moteur : elle était relevée au rapport, faute de champ.
	var taille_5e := _champ(bloc, "size").to_lower()
	if GABARITS.has(taille_5e):
		monstre.gabarit = GABARITS[taille_5e] as GameConstants.Gabarit
	else:
		notes.append("%s : taille de 5e inconnue « %s »" % [monstre.nom, taille_5e])
	_recenser(recenses, "speed", _champ(bloc, "speed"))
	_recenser(recenses, "skill", _champ(bloc, "skill"))
	_recenser(recenses, "senses", _champ(bloc, "senses"))
	_recenser(recenses, "languages", _champ(bloc, "languages"))
	_recenser(recenses, "passive", _champ(bloc, "passive"))
	_recenser(recenses, "conditionImmune", _champ(bloc, "conditionImmune"))
	_recenser(recenses, "cr", cr)
	return monstre


## ⭐ LE TAUX DE RECHARGE, lu dans le NOM d'une action : « Cold Breath (Recharge 6) »,
## « (Recharge 5-6) ». Rend 0 quand il n'y a aucun marqueur.
##
## 5e : au début de chacun de ses tours, la créature lance 1d6 et la capacité revient si le dé tombe
## dans la fourchette. « 5-6 » = deux faces sur six = 33 %, « 6 » = une face = 17 %, « 4-6 » = 50 %.
## La fourchette est TOUJOURS un dé à six faces : ce qui n'en est pas une — le « Recharges after a
## Short or Long Rest » des objets et des créatures — rend 0, ce n'est pas cette mécanique-là.
static func _taux_de_recharge(nom: String) -> int:
	var bornes := _fourchette_de_recharge(nom)
	if bornes.is_empty():
		return 0
	var minimum := bornes[0]
	var maximum := bornes[1]
	if minimum < 1 or maximum > 6 or maximum < minimum:
		return 0
	return roundi(100.0 * float(maximum - minimum + 1) / 6.0)


## Le couple (minimum, maximum) du marqueur, ou un tableau VIDE s'il n'y en a pas.
static func _fourchette_de_recharge(nom: String) -> Array[int]:
	var vide: Array[int] = []
	var ouvre := nom.find("(Recharge")
	if ouvre < 0:
		ouvre = nom.find("(recharge")
	if ouvre < 0:
		return vide
	var ferme := nom.find(")", ouvre)
	if ferme < 0:
		return vide
	# « (Recharge » fait neuf caractères : ce qui suit est la fourchette.
	var dedans := nom.substr(ouvre + 9, ferme - ouvre - 9).strip_edges()
	if dedans.contains("-"):
		var morceaux := dedans.split("-")
		if morceaux.size() != 2:
			return vide
		var lues: Array[int] = [_entier(morceaux[0]), _entier(morceaux[1])]
		return lues
	var seule: Array[int] = [_entier(dedans), _entier(dedans)]
	return seule


## Le nom NETTOYÉ du marqueur — « Cold Breath (Recharge 6) » devient « Cold Breath » — pour que la
## fiche n'affiche pas deux fois la même information (le coût dit déjà « recharge 17 % »). Sans
## marqueur, le nom est rendu tel quel.
static func _sans_recharge(nom: String) -> String:
	var ouvre := nom.find("(Recharge")
	if ouvre < 0:
		ouvre = nom.find("(recharge")
	if ouvre < 0:
		return nom.strip_edges()
	var ferme := nom.find(")", ouvre)
	if ferme < 0:
		return nom.strip_edges()
	return (nom.substr(0, ouvre) + nom.substr(ferme + 1)).strip_edges()


## LE TEXTE PROPRE À UNE ATTAQUE. Une action peut porter PLUSIEURS textes : « Breath Weapons » décrit
## son souffle de feu dans une balise, son souffle soporifique dans une autre, sous un premier texte
## qui n'est qu'un chapeau (« The dragon uses one of the following breath weapons. »). On prend donc
## celui qui COMMENCE par le nom de l'attaque (« Fire Breath. … »), sinon le premier — c'est ce qui
## donne à chaque souffle sa propre difficulté et son propre type de dégâts.
static func _texte_de_l_attaque(action: String, nom_attaque: String) -> String:
	var textes: Array = _tous_les_champs(action, "text")
	if textes.is_empty():
		return ""
	var cherche := nom_attaque.strip_edges().to_lower() + "."
	for texte in textes:
		if str(texte).strip_edges().to_lower().begins_with(cherche):
			return str(texte)
	return str(textes[0])


## ⚠️ La difficulté ÉCRITE se lit avec la coquille du compendium : il écrit quelquefois « DC l3 » (un
## « l » minuscule pour un « 1 »), exactement comme les dés (« ld6+l »). Et une difficulté de 5e
## tient entre 8 et 30 : en dehors, on préfère n'en écrire AUCUNE (0 = le moteur la calculera) plutôt
## qu'une absurdité.
static func _dd_ecrit(depart: String) -> int:
	var chiffres := ""
	for caractere in depart:
		var c := caractere
		if c == "l" or c == "I":
			c = "1"
		if not (c in "0123456789"):
			break
		chiffres += c
	var valeur := int(chiffres) if not chiffres.is_empty() else 0
	return valeur if valeur >= 8 and valeur <= 30 else 0


## ⭐ LE JET DE SAUVEGARDE d'une action, lu dans son texte : « must make a DC 18 Constitution saving
## throw, taking 45 (10d8) cold damage on a failed save, or half as much damage on a successful one ».
##
## Rend un dictionnaire VIDE quand il n'y en a pas — c'est ce vide qui dit « ce n'est pas un pouvoir,
## c'est une attaque ». Sinon : `sauvegarde` (le type du moteur), `stat` (la caractéristique que le
## d100 lirait), `nom` (lisible, pour la description), `dd` (la difficulté ÉCRITE) et `demi` (vrai si
## une sauvegarde réussie divise les dégâts).
##
## ⚠️ Le type se lit dans les mots qui PRÉCÈDENT « saving throw » : on prend le plus proche, sinon
## « Charisma saving throw » se ferait voler la vedette par un « Strength » cité plus haut.
static func _sauvegarde_du_texte(texte: String) -> Dictionary:
	var bas := texte.to_lower()
	var fin := bas.find("saving throw")
	if fin < 0:
		return {}

	var dd := 0
	var marque := bas.substr(0, fin).find("dc ")
	if marque >= 0:
		dd = _dd_ecrit(bas.substr(marque + 3, 6))

	var type: Dictionary = {}
	var place := -1
	var avant := bas.substr(maxi(0, fin - 40), mini(40, fin))
	for mot in SAUVEGARDES_DE_5E:
		var ou := avant.rfind(mot)
		if ou >= 0 and ou > place:
			place = ou
			type = SAUVEGARDES_DE_5E[mot]
	if type.is_empty():
		return {}

	return {
		"sauvegarde": type["sauvegarde"],
		"stat": type["stat"],
		"nom": type["nom"],
		"dd": dd,
		"demi": bas.contains("half as much"),
	}


## ⭐ UN TEXTE QUI **IMPOSE** UNE SAUVEGARDE : « DC 18 Constitution saving throw ». Le couple est
## exigé — une difficulté ÉCRITE et une caractéristique nommée juste avant.
##
## C'est le discriminant entre les deux familles d'actions sans `<attack>` : celles qui font se
## défendre la cible (un pouvoir) et celles qui PARLENT de sauvegardes sans en imposer
## (« Legendary Resistance », « Magic Resistance », la Multiattack) — celles-là restent des textes.
static func _impose_une_sauvegarde(texte: String) -> bool:
	var sauvegarde := _sauvegarde_du_texte(texte)
	return not sauvegarde.is_empty() and int(sauvegarde["dd"]) > 0


## ⭐ L'ÉTAT QU'UN POUVOIR INFLIGE, lu dans son texte : « or be magically charmed », « or become
## poisoned », « the target is frightened ». On retient la PREMIÈRE condition ainsi nommée, et
## seulement celles que le catalogue connaît (voir CONDITIONS).
##
## Les mots de condition que le moteur ne nomme pas sont relevés au rapport : c'est ainsi qu'on
## verra ce qu'il faudra ajouter un jour, sans rien inventer aujourd'hui.
static func _etat_inflige(texte: String, recenses: Dictionary) -> String:
	var bas := texte.to_lower()
	var trouve := ""
	var place := 1 << 29
	for mot in CONDITIONS:
		var re := RegEx.new()
		re.compile("(?:be|become|becomes|is|are|falls?)\\s+(?:magically\\s+)?(?:knocked\\s+)?(?:" + mot + ")\\b")
		var m := re.search(bas)
		if m != null and m.get_start() < place:
			place = m.get_start()
			trouve = CONDITIONS[mot]
	for mot in CONDITIONS_DE_5E:
		var nom_mot: String = str(mot)
		if CONDITIONS.has(nom_mot):
			continue
		var re2 := RegEx.new()
		re2.compile("(?:be|become|becomes|is|are|falls?)\\s+(?:magically\\s+)?(?:knocked\\s+)?(?:" + nom_mot + ")\\b")
		for m2 in re2.search_all(bas):
			_recenser(recenses, "conditions infligées sans état au catalogue", "%s (%s)" % [nom_mot, m2.get_string(0)])
	return trouve


## LA DURÉE qu'un texte annonce, en TOURS de combat — un tour vaut six secondes, donc dix par
## minute : « for 1 minute » → 10, « for 1 hour » → 600, « for 24 hours » → 14400, « until the end
## of its next turn » → 1. **0 veut dire « rien d'écrit »** : l'état garde alors la durée de son
## catalogue, ce qui est le cas de la plupart des états du classeur.
##
## ⚠️ On ne cherche pas « for » n'importe où : « for 1 minute and can be removed by any magic » du
## compendium décrit bien une durée, mais c'est la seule lecture raisonnable du texte.
static func _duree_du_texte(texte: String) -> int:
	var bas := texte.to_lower()
	if (bas.contains("until the end of") or bas.contains("until the start of")) and bas.contains("next turn"):
		return 1
	var re := RegEx.new()
	re.compile("for (\\d+) (round|minute|hour|day)s?")
	var m := re.search(bas)
	if m == null:
		return 0
	var nombre := int(m.get_string(1))
	match m.get_string(2):
		"round":
			return nombre
		"minute":
			return nombre * 10
		"hour":
			return nombre * 600
		"day":
			return nombre * 14400
	return 0


## LE JET QUI SE RÉPÈTE : 5e le dit en toutes lettres — « the target can repeat the saving throw at
## the end of each of its turns, ending the effect on itself on a success ». Sans cette phrase, la
## sauvegarde n'a lieu qu'UNE fois, au moment où le pouvoir touche, et l'état tient ensuite sa
## durée : c'est la différence entre un charme qu'on peut secouer et un charme subi.
static func _sauvegarde_par_tour(texte: String) -> bool:
	var bas := texte.to_lower()
	if bas.contains("repeat the saving") or bas.contains("repeat this saving"):
		return true
	return (
		bas.contains("saving throw")
		and (bas.contains("at the end of each of its turns") or bas.contains("at the start of each of its turns"))
	)


## ⭐ LE RIDER D'UNE ATTAQUE — « Hit: 8 (2d4+3) slashing damage. The target must make a DC 14
## Constitution saving throw, taking 10 (3d6) poison damage on a failed save, or half as much
## damage on a successful one. »
##
## Le coup se porte normalement (son dé d'attaque, ses dégâts dans `effets_hit`), et son texte
## ajoute une sauvegarde qui décide d'AUTRE CHOSE : des dégâts en plus, ou un état. C'est ce que ce
## dictionnaire décrit, et il est VIDE quand il n'y a rien à en tirer — un « or be knocked prone »
## sans état au catalogue, un demi-pas de déplacement, une phrase qui parle de sauvegarde sans en
## imposer.
##
## ⚠️ Les dés du rider sont ceux qui SUIVENT la sauvegarde, et eux seuls : « plus 10 (3d6) fire
## damage, and the target must… » place les siens AVANT, et ils sont DÉJÀ dans le dé de l'attaque
## (« 2d6+8+3d6 ») — les compter ici les doublerait.
static func _rider_du_texte(texte: String, recenses: Dictionary) -> Dictionary:
	var bas := texte.to_lower()
	var fin := bas.find("saving throw")
	if fin < 0:
		return {}
	var sauvegarde := _sauvegarde_du_texte(texte)
	if sauvegarde.is_empty() or int(sauvegarde["dd"]) <= 0:
		return {}

	var etat := _etat_inflige(texte, recenses)
	# ⚠️ Les dégâts du rider sont ceux d'une formulation ÉCRITE, « taking 10 (3d6) poison damage on
	# a failed save » : des dés qui suivent la sauvegarde, oui, mais DANS CETTE PHRASE-LÀ — un
	# « (1d10) » qui traîne plus loin dans le paragraphe (« if it fails the save by 5 or more »)
	# ne veut rien dire ici, et les dés placés AVANT (« plus 10 (3d6) fire damage, and the target
	# must… ») sont DÉJÀ dans le dé de l'attaque — les compter doublerait les dégâts du coup.
	var degats := ""
	var type_degat := GameConstants.TypeDegats.CONTONDANT
	var re := RegEx.new()
	re.compile("taking \\d* \\((\\d*d\\d+[^)]*)\\)(?: ([a-z]+))? damage")
	var m := re.search(bas.substr(fin))
	if m != null:
		var candidat: String = m.get_string(1).strip_edges()
		if _est_une_formule(candidat):
			degats = candidat
			var mot: String = m.get_string(2)
			if TYPES_DEGATS.has(mot):
				type_degat = TYPES_DEGATS[mot]
			elif not mot.is_empty():
				_recenser(recenses, "types de dégâts de rider inconnus", mot)
	if degats.is_empty() and etat.is_empty():
		return {}
	return {
		"sauvegarde": sauvegarde["sauvegarde"],
		"stat": sauvegarde["stat"],
		"nom": sauvegarde["nom"],
		"dd": sauvegarde["dd"],
		# ⚠️ « half as much » ne concerne QUE des dégâts : sans eux, la sauvegarde ANNULE, sinon un
		# état ne serait pas refusé par un jet réussi (voir combat.gd, `etat_refuse`).
		"demi": bool(sauvegarde["demi"]) and not degats.is_empty(),
		"degats": degats,
		"type_degats": type_degat,
		"etat": etat,
		"duree": _duree_du_texte(texte),
		"par_tour": _sauvegarde_par_tour(texte),
	}


## Ce qu'un rider ajoute, dit en une ligne pour la description de la capacité.
static func _resume_du_rider(rider: Dictionary) -> String:
	if rider.is_empty():
		return ""
	var morceaux := PackedStringArray()
	if not str(rider["degats"]).is_empty():
		morceaux.append("%s %s en plus" % [
			rider["degats"], GameConstants.get_nom_type_degats(rider["type_degats"])
		])
	if not str(rider["etat"]).is_empty():
		morceaux.append("inflige %s" % Statuts.get_nom(str(rider["etat"])))
	if morceaux.is_empty():
		return ""
	var suite := " ; sauvegarde de %s DD %d : %s" % [
		str(rider["nom"]), int(rider["dd"]), " et ".join(morceaux)
	]
	if int(rider["duree"]) > 0:
		suite += " pendant %d tour(s)" % int(rider["duree"])
	if bool(rider["par_tour"]):
		suite += ", à rejouer à chaque tour"
	return suite


## Une capacité par attaque : les dés dans `effets_hit` (le coup doit porter pour qu'ils s'appliquent),
## et le texte de l'action en description pour ne rien perdre.
##
## ⭐ MAIS quand l'action n'a AUCUN bonus d'attaque et annonce un jet de sauvegarde, ce n'est pas une
## attaque : c'est un POUVOIR (souffle, regard, aura). La créature le lance, et c'est la CIBLE qui se
## défend — `no_attack` + la sauvegarde portée par l'effet, exactement la règle de 5e. Les dés partent
## alors dans `effets` (il n'y a pas de coup à porter), et la difficulté écrite du compendium
## (« DC 18 ») va dans `dd_fixe` : elle ne se déduit pas des caractéristiques.
static func _attaques(bloc: String, monstre: FicheEntite, notes: PackedStringArray,
	erreurs: PackedStringArray, recenses: Dictionary) -> Array:
	var liste := []
	for action in _blocs_de(bloc, "action"):
		var nom_action := _champ(action, "name")
		for brute in _tous_les_champs(action, "attack"):
			var morceaux := brute.split("|")
			if morceaux.size() < 3:
				erreurs.append("%s : attaque illisible « %s »" % [monstre.nom, brute])
				continue
			var nom_attaque := morceaux[0].strip_edges()
			if nom_attaque.is_empty():
				nom_attaque = nom_action
			# ⚠️ Le texte de CETTE attaque : une action peut en porter plusieurs.
			var texte := _texte_de_l_attaque(action, nom_attaque)
			var bonus := _entier(morceaux[1])
			var degats := _degats_propres(morceaux[2], texte, notes, recenses)
			var type_degat := _type_degats_du_texte(texte, recenses)

			# ⭐ UN POUVOIR, PAS UNE ATTAQUE : le champ de bonus est VIDE (5e écrit « Cold Breath||10d8 »
			# pour un souffle) et le texte annonce un jet de sauvegarde. Un bonus « 0 » écrit noir sur
			# blanc serait, lui, une vraie attaque à +0.
			var pouvoir := morceaux[1].strip_edges().is_empty()
			var sauvegarde: Dictionary = _sauvegarde_du_texte(texte) if pouvoir else {}
			# ⭐ LE RIDER : une attaque ordinaire (un VRAI bonus) dont le texte ajoute « and the
			# target must succeed on a DC 15 Constitution saving throw or be poisoned ». Le coup
			# se porte normalement, et la sauvegarde décide de ce qu'il ajoute — jamais de ses
			# propres dégâts, que le dé d'attaque a déjà donnés.
			var rider: Dictionary = _rider_du_texte(texte, recenses) if not pouvoir else {}

			# ⭐ LA RECHARGE de 5e (« Cold Breath (Recharge 5-6) ») : c'est elle qui empêche un
			# dragon de sortir son souffle à chaque tour. Le marqueur vit dans le nom de l'ACTION,
			# parfois dans celui de l'attaque ; le moteur relance le dé au début de chacun des tours
			# de la créature (voir FicheCapacite.recharge_rate et FicheEntite.tenter_recharges).
			var taux := _taux_de_recharge(nom_action)
			if taux <= 0:
				taux = _taux_de_recharge(nom_attaque)
			# ⚠️ On ne retire la parenthèse QUE si c'est bien cette mécanique-là. Un « (Recharges
			# after a Short or Long Rest) » n'est pas une recharge au dé : le gommer perdrait
			# l'information. La fiche garde alors le nom complet, et son coût reste à volonté.
			if taux > 0:
				nom_attaque = _sans_recharge(nom_attaque)

			var capacite := FicheCapacite.new()
			capacite.nom = nom_attaque
			capacite.categorie = "Compétence"
			capacite.type = GameConstants.TypeCapacite.ACTIF
			capacite.cost = GameConstants.AbilityCost.ATWILL
			if taux > 0:
				capacite.cost = GameConstants.AbilityCost.RECHARGE
				capacite.recharge_rate = taux
			capacite.systeme = GameConstants.SystemeRegles.D20
			capacite.cible = GameConstants.Target.ENEMY
			capacite.defense_ciblee = "classe_armure"
			capacite.no_attack = not sauvegarde.is_empty()
			# ⭐ C'EST UNE ATTAQUE DE BASE : ce que le compendium écrit comme une attaque (une
			# morsure, une griffe, une masse) est ce dont la créature frappe, coup par coup, dans sa
			# multiattaque — voir FicheCapacite.basic_attack. Un POUVOIR (souffle, regard, toute
			# action sans bonus d'attaque mais à sauvegarde) n'en est pas une : il se lance.
			capacite.basic_attack = not pouvoir
			if sauvegarde.is_empty():
				capacite.description = "%s\n(bonus d'attaque %+d, %s, %s%s)" % [
					texte, bonus, degats, GameConstants.get_nom_type_degats(type_degat),
					_resume_du_rider(rider)
				]
			else:
				capacite.description = "%s\n(jet de sauvegarde de %s DD %d, %s, %s)" % [
					texte, str(sauvegarde["nom"]), int(sauvegarde["dd"]), degats,
					GameConstants.get_nom_type_degats(type_degat)
				]

			var effet := EffetCapacite.new()
			effet.type = GameConstants.Effect.DAMAGE
			effet.cible_stat = GameConstants.EffectTarget.HP
			effet.type_degats = type_degat
			effet.formule = degats
			# ⚠️ NONE : la caractéristique est DÉJÀ dans les dés du fichier. L'ajouter ici la
			# compterait deux fois.
			effet.stat_effet = GameConstants.Abilities.NONE
			if sauvegarde.is_empty():
				capacite.effets_hit.append(effet)
			else:
				# Les dés partent TOUJOURS (il n'y a pas de coup à porter) : c'est la sauvegarde de
				# la cible qui décide de leur sort — la moitié sur une réussite quand 5e le dit
				# (« or half as much damage on a successful one »), rien du tout sinon.
				effet.sauvegarde = sauvegarde["sauvegarde"] as GameConstants.TypeSauvegarde
				effet.stat_dd = sauvegarde["stat"] as GameConstants.Abilities
				effet.dd_fixe = int(sauvegarde["dd"])
				effet.si_reussite = (
					GameConstants.EffetSauvegarde.DEMI_DEGATS if bool(sauvegarde["demi"])
					else GameConstants.EffetSauvegarde.ANNULE
				)
				capacite.effets.append(effet)

			# ⭐ LE RIDER, posé après les dégâts du coup : il ne s'applique que si le coup a porté
			# (`effets_hit`), et il porte la sauvegarde — avec sa difficulté écrite, sa durée et
			# l'intention de la rejouer. C'est LUI que la fiche prendra pour source de l'état
			# (voir FicheCapacite.get_effet_de_l_etat), et c'est sa sauvegarde qui le refuse.
			if not rider.is_empty():
				var effet_rider := EffetCapacite.new()
				effet_rider.type = GameConstants.Effect.DAMAGE
				effet_rider.cible_stat = GameConstants.EffectTarget.HP
				# ⚠️ « 0 » est la GARDE des riders qui n'infligent QU'un état : elle ne fait aucun
				# dégât, mais c'est elle qui lance les dés — et donc elle qui refuse l'état.
				var degats_rider := str(rider["degats"])
				effet_rider.formule = degats_rider if not degats_rider.is_empty() else "0"
				effet_rider.type_degats = rider["type_degats"] as GameConstants.TypeDegats
				effet_rider.stat_effet = GameConstants.Abilities.NONE
				# ⭐⭐⭐⭐⭐ L'ÉTAT VIT DANS L'EFFET QUI LE PORTE (5 janv. 2027) : la fiche d'une capacité n'a plus de
				# champ d'état. C'est cet effet — celui du rider, qui porte sa sauvegarde — que la fiche prendra pour
				# source de l'état (voir FicheCapacite.get_effet_de_l_etat), et c'est sa sauvegarde qui le refuse.
				effet_rider.statuts_infliges = PackedStringArray([str(rider["etat"])])
				effet_rider.sauvegarde = rider["sauvegarde"] as GameConstants.TypeSauvegarde
				effet_rider.stat_dd = rider["stat"] as GameConstants.Abilities
				effet_rider.dd_fixe = int(rider["dd"])
				effet_rider.si_reussite = (
					GameConstants.EffetSauvegarde.DEMI_DEGATS if bool(rider["demi"])
					else GameConstants.EffetSauvegarde.ANNULE
				)
				effet_rider.duree_tours = int(rider["duree"])
				effet_rider.sauvegarde_par_tour = bool(rider["par_tour"])
				capacite.effets_hit.append(effet_rider)
			monstre.capacites_innées.append(capacite)

			liste.append({
				"nom": nom_attaque, "bonus": bonus, "degats": degats,
				"type_degats": type_degat, "portee": _portee_du_texte(texte)
			})
	return liste


## ⭐ LES POUVOIRS QUI N'ONT **AUCUNE** BALISE D'ATTAQUE. 5e en écrit deux familles, et le même
## discriminant les sépare — la difficulté ÉCRITE :
##
##   • un VRAI pouvoir fait se défendre la cible (« The target must succeed on a DC 14 Wisdom saving
##     throw or be magically charmed by the aboleth… ») → une capacité ACTIVE `no_attack`, la
##     sauvegarde portée par l'effet, la difficulté dans `dd_fixe` ;
##   • tout le reste parle de sauvegardes sans en imposer (« If the dragon fails a saving throw, it
##     can choose to succeed instead », « Magic Resistance ») ou n'a rien à défendre (la
##     Multiattack, une régénération) → la description passive, comme avant.
##
## Seules les ACTIONS et les actions LÉGENDAIRES deviennent des capacités actives : un trait ou une
## réaction ne se « lance » pas (il se déclenche), il reste une description — mais son texte est
## conservé, donc rien n'est perdu.
##
## ⚠️ Un pouvoir dont on ne sait tirer NI dégâts NI état n'est PAS converti : une capacité sans
## aucun effet ne ferait rien, en silence. Elle reste une description, texte compris.
static func _actions_a_sauvegarde(bloc: String, monstre: FicheEntite, notes: PackedStringArray,
	recenses: Dictionary) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	for balise in ["action", "legendary"]:
		for element in _blocs_de(bloc, balise):
			# Une action qui PORTE une balise d'attaque est déjà traitée par _attaques.
			if element.find("<attack>") >= 0:
				continue
			# Les actions légendaires portent plusieurs couples nom/texte : on lit par PAIRES,
			# comme pour les descriptions.
			var noms := _tous_les_champs(element, "name")
			var textes := _tous_les_champs(element, "text")
			for i in noms.size():
				var nom := str(noms[i]).strip_edges()
				var texte := str(textes[i]) if i < textes.size() else ""
				var capacite := _pouvoir_a_sauvegarde(nom, texte, recenses)
				if capacite == null:
					continue
				liste.append(capacite)
				notes.append("%s : pouvoir à sauvegarde « %s » (%s, %s)" % [
					monstre.nom, capacite.nom,
					capacite.get_etat_pose() if not capacite.get_etat_pose().is_empty() else "sans état",
					capacite.effets[0].formule if not capacite.effets.is_empty() else "sans dégâts"
				])
	return liste


## Le pouvoir lui-même : null quand le texte n'impose pas de sauvegarde, ou quand il n'en reste rien
## à faire (ni dégâts, ni état).
static func _pouvoir_a_sauvegarde(nom: String, texte: String, recenses: Dictionary) -> FicheCapacite:
	if nom.is_empty() or not _impose_une_sauvegarde(texte):
		return null
	var sauvegarde := _sauvegarde_du_texte(texte)
	var degats := _degats_du_texte(texte)
	var etat := _etat_inflige(texte, recenses)
	if degats.is_empty() and etat.is_empty():
		return null

	var capacite := FicheCapacite.new()
	capacite.nom = nom
	capacite.categorie = "Compétence"
	capacite.type = GameConstants.TypeCapacite.ACTIF
	capacite.cost = GameConstants.AbilityCost.ATWILL
	var taux := _taux_de_recharge(nom)
	if taux > 0:
		capacite.cost = GameConstants.AbilityCost.RECHARGE
		capacite.recharge_rate = taux
		capacite.nom = _sans_recharge(nom)
	capacite.systeme = GameConstants.SystemeRegles.D20
	capacite.cible = GameConstants.Target.ENEMY
	capacite.defense_ciblee = "classe_armure"
	# AUCUN jet d'attaque : c'est la CIBLE qui se défend, et chaque effet porte sa sauvegarde.
	capacite.no_attack = true
	# ⭐⭐⭐ L'ÉTAT N'EST PLUS ÉCRIT ICI (5 janv. 2027) : le champ de la fiche a été retiré, et l'état se pose par
	# l'effet qui porte la sauvegarde — voir la fin de cette fonction.

	# Ce que la fiche annonce, en clair : la sauvegarde, la difficulté écrite, et ce que le pouvoir
	# fait de plus qu'un état (des dégâts).
	var annonce := "jet de sauvegarde de %s DD %d" % [str(sauvegarde["nom"]), int(sauvegarde["dd"])]
	var type_degat := GameConstants.TypeDegats.CONTONDANT
	if not degats.is_empty():
		type_degat = _type_degats_du_texte(texte, recenses)
		annonce += ", %s, %s" % [degats, GameConstants.get_nom_type_degats(type_degat)]
	if not etat.is_empty():
		annonce += ", inflige %s" % Statuts.get_nom(etat)
	capacite.description = "%s\n(%s)" % [texte, annonce]

	# ⚠️ Un effet de DÉGÂTS seulement s'il y a des dés : une sauvegarde réussie qui ne change rien
	# n'est pas une règle, et un effet à « 0 » ferait tourner un jet pour rien.
	if not degats.is_empty():
		var effet := EffetCapacite.new()
		effet.type = GameConstants.Effect.DAMAGE
		effet.cible_stat = GameConstants.EffectTarget.HP
		effet.type_degats = type_degat
		effet.formule = degats
		effet.stat_effet = GameConstants.Abilities.NONE
		effet.sauvegarde = sauvegarde["sauvegarde"] as GameConstants.TypeSauvegarde
		effet.stat_dd = sauvegarde["stat"] as GameConstants.Abilities
		effet.dd_fixe = int(sauvegarde["dd"])
		effet.si_reussite = (
			GameConstants.EffetSauvegarde.DEMI_DEGATS if bool(sauvegarde["demi"])
			else GameConstants.EffetSauvegarde.ANNULE
		)
		capacite.effets.append(effet)
	elif not etat.is_empty():
		# ⭐ LA « GARDE » DES POUVOIRS SANS DÉGÂTS. « The target must succeed on a DC 14 Wisdom
		# saving throw or be magically charmed » : il n'y a rien à encaisser, mais la sauvegarde
		# EXISTE, et c'est elle qui refuse l'état. Le moteur la lit sur l'effet — la seule place
		# où une sauvegarde se trouve — donc on lui en donne un, à zéro dégât : il lance les dés,
		# affiche « Résisté ! » quand la cible réussit, et le combat sait alors que l'état est
		# joué (voir `etat_refuse`, combat.gd). La formule « 0 » ne fait AUCUN dégât, et le moteur
		# n'affiche rien pour une valeur nulle.
		var garde := EffetCapacite.new()
		garde.type = GameConstants.Effect.DAMAGE
		garde.cible_stat = GameConstants.EffectTarget.HP
		garde.formule = "0"
		garde.stat_effet = GameConstants.Abilities.NONE
		garde.sauvegarde = sauvegarde["sauvegarde"] as GameConstants.TypeSauvegarde
		garde.stat_dd = sauvegarde["stat"] as GameConstants.Abilities
		garde.dd_fixe = int(sauvegarde["dd"])
		garde.si_reussite = GameConstants.EffetSauvegarde.ANNULE
		capacite.effets.append(garde)

	# ⭐⭐⭐⭐⭐ L'ÉTAT SE POSE PAR L'EFFET QUI PORTE LA SAUVEGARDE (5 janv. 2027) : la fiche d'une capacité n'a plus de
	# champ d'état, et c'est cet effet — les dégâts du coup, ou la « garde » à zéro dégât — qui juge l'état et que la
	# fiche prendra pour source (voir FicheCapacite.get_effet_de_l_etat), tout comme la durée juste en dessous. C'est
	# donc LUI qui le porte, un état par effet, comme partout ailleurs dans le moteur.
	if not etat.is_empty() and not capacite.effets.is_empty():
		var porteur_de_l_etat: EffetCapacite = capacite.effets[0]
		porteur_de_l_etat.statuts_infliges = PackedStringArray([etat])

	# ⭐ LA DURÉE ET LA RÉPÉTITION DU JET se posent sur l'effet qui PORTE la sauvegarde : quand
	# l'état tombe, c'est lui que le combat transmet à la fiche (FicheCapacite.get_effet_de_l_etat),
	# et l'état emporte alors « for 1 minute » et « à rejouer à chaque tour » — le catalogue, lui,
	# n'a rien à en savoir.
	var duree := _duree_du_texte(texte)
	var par_tour := _sauvegarde_par_tour(texte)
	for effet in capacite.effets:
		effet.duree_tours = duree
		effet.sauvegarde_par_tour = par_tour
	return capacite


## ⭐⭐ LES IMMUNITÉS D'ÉTAT : `<conditionImmune>` nomme les conditions auxquelles la créature est
## insensible (« charmed, exhaustion, frightened, paralyzed, poisoned »). C'est exactement ce que
## porte `FicheEntite.statuts_immunises` — LE CHAMP DE LA CRÉATURE, et non plus une capacité à elle :
## depuis le 5 janv. 2027 la fiche d'une capacité n'a plus de liste d'immunités (ce qu'une capacité
## protège est ce que ses EFFETS protègent), et une créature n'a pas à se donner un talent
## « Immunités » pour un trait de son corps. `FicheEntite.get_immunites()` le lit pour
## `est_immunise_contre`, et `appliquer_statut` teste l'immunité **AVANT** de poser l'état, comme le
## `ApplyStatus` du classeur d'origine.
##
## ⚠️ ELLE N'EST PLUS UNE CAPACITÉ : elle ne rend donc RIEN (`void`) et n'existe que pour la ligne de
## son appelant. C'est le champ de la créature qui porte les états, et il ne montre rien quand il est
## vide — là où l'ancienne capacité vide s'affichait pour ne rien dire.
static func _immunites(bloc: String, monstre: FicheEntite, recenses: Dictionary) -> void:
	var brutes := _champ(bloc, "conditionImmune")
	if brutes.strip_edges().is_empty():
		return

	var ids := PackedStringArray()
	for brute in brutes.split(","):
		var nom := brute.strip_edges().to_lower().replace("\n", " ").replace("\t", " ")
		while nom.contains("  "):
			nom = nom.replace("  ", " ")
		if nom.is_empty():
			continue
		if CONDITIONS.has(nom):
			var id: String = CONDITIONS[nom]
			if not ids.has(id):
				ids.append(id)
		else:
			# Ce que le moteur ne nomme pas (« restrained », « exhaustion »…) est relevé : c'est
			# la liste de ce qu'il faudrait un jour, sans rien inventer aujourd'hui.
			_recenser(recenses, "conditions immunisées sans état au catalogue", nom)
	if ids.is_empty():
		return

	# ⭐⭐⭐⭐⭐ ELLE VA SUR LA CRÉATURE (5 janv. 2027) : le bestiaire se fabriquait une pseudo-capacité
	# « Immunités » que la fiche montrait comme un talent, alors que c'est un trait de la créature. Le champ
	# le dit tout seul, et il n'y a plus rien à créer.
	# ⚠️ ON AJOUTE, ON N'ÉCRASE PAS : le champ de la créature peut déjà porter quelque chose, et l'import ne
	# doit jamais lui retirer une immunité.
	for id in ids:
		if not monstre.statuts_immunises.has(id):
			monstre.statuts_immunises.append(id)


## Les traits, réactions, actions légendaires et sorts, en capacités PASSIVES qui ne portent que
## leur description : gardés sous le coude, non attachés à une mécanique.
##
## ⚠️ Un même nom n'entre qu'UNE fois : le compendium écrit la résistance légendaire dans les traits
## ET en tête de la section légendaire, et rien ne justifie de la montrer deux fois sur la fiche. Le
## PREMIER gagne.
##
## ⚠️ La section légendaire porte PLUSIEURS entrées (résistance légendaire, Détection, attaque de
## queue…) : ses couples nom/texte se lisent donc par PAIRE, et pas seulement le premier.
static func _descriptions(bloc: String, monstre: FicheEntite, notes: PackedStringArray,
	vus_ailleurs: Dictionary = {}, recenses: Dictionary = {}) -> Array[FicheCapacite]:
	var liste: Array[FicheCapacite] = []
	var vus := {}
	for balise in ["trait", "reaction"]:
		for element in _blocs_de(bloc, balise):
			_ajouter_description(liste, vus, _description(
				_champ(element, "name"), _champ(element, "text"), balise
			))
	for section in _blocs_de(bloc, "legendary"):
		var noms := _tous_les_champs(section, "name")
		var textes := _tous_les_champs(section, "text")
		for i in noms.size():
			var texte := str(textes[i]) if i < textes.size() else ""
			if vus_ailleurs.has(str(noms[i]).strip_edges().to_lower()):
				continue
			_ajouter_description(liste, vus, _description(str(noms[i]), texte, "legendary"))
	# Une action qui ne porte AUCUNE balise <attack> est une mécanique que cette passe ne traduit
	# pas (Multiattack, régénération…) : elle part en description. ⚠️ Celles qui ont été converties
	# en POUVOIR à sauvegarde (`vus_ailleurs`) ne repassent pas ici, sinon la fiche les montrerait
	# deux fois — une fois active, une fois en texte.
	for action in _blocs_de(bloc, "action"):
		if action.find("<attack>") >= 0:
			continue
		var nom_action := _champ(action, "name")
		if vus_ailleurs.has(nom_action.strip_edges().to_lower()):
			continue
		_ajouter_description(liste, vus, _description(nom_action, _champ(action, "text"), "action"))
		if nom_action.to_lower() != "multiattack" and not nom_action.is_empty():
			notes.append("%s : action sans attaque, gardée en description (« %s »)" % [
				monstre.nom, nom_action
			])
	# ⭐ LES SORTS DE LA CRÉATURE : ils sont résolus au catalogue et attachés à sa fiche, donc ils se
	# lancent vraiment. Ceux que le catalogue ne connaît pas — ou que le catalogue porte en hors
	# règles — restent ici, en description, pour ne rien perdre.
	for restant in _sorts(bloc, monstre, recenses):
		_ajouter_description(liste, vus, restant)
	return liste


## ⭐ LES SORTS DE LA CRÉATURE. Le compendium les écrit en UNE liste de noms (« blade ward, dancing
## lights, mending, fireball, cone of cold… »), et ils deviennent de VRAIES capacités du monstre,
## chargées depuis le catalogue des sorts de 5e (`Resources/Spells/d20_custom`).
##
## ⚠️ Ils ne sont PAS marqués hors règles : le moteur sait les jouer — leurs effets, leurs dés,
## leur durée et leur niveau sont dans leur fiche. Ce qui les paie, c'est ce que la CRÉATURE en dit :
## les emplacements de son `<slots>` quand elle en a un (voir `_emplacements`), sinon la FRÉQUENCE de
## son trait inné (« At will: … », « 3/day each: … », voir `_frequences`) — car un lanceur inné n'a
## aucun emplacement, et un sort que rien ne paie ne se lance jamais.
##
## Rend ce qui n'a PAS pu être résolu — un nom absent du catalogue — pour que la fiche le garde en
## description hors règles au lieu de le perdre en silence.
static func _sorts(bloc: String, monstre: FicheEntite,
	recenses: Dictionary = {}) -> Array[FicheCapacite]:
	var restants: Array[FicheCapacite] = []
	var inconnus := PackedStringArray()
	var frequences := _frequences(bloc)
	var vus := {}
	var muets := PackedStringArray()
	# ⚠️ La liste est séparée par des VIRGULES, et le compendium y laisse un POINT de temps en temps
	# (« blade ward. dancing lights ») : on coupe donc sur les deux, sans quoi deux sorts seraient
	# collés en un seul nom, et les deux seraient perdus.
	for morceau in _champ(bloc, "spells").replace(".", ",").split(","):
		var nom_sort := morceau.strip_edges()
		if nom_sort.is_empty():
			continue
		var sort := _attacher_sort(monstre, nom_sort)
		if sort == null:
			inconnus.append(nom_sort)
			continue
		vus[_slug(nom_sort)] = true
		var frequence: Variant = frequences.get(_slug(nom_sort), null)
		if frequence == null:
			muets.append(nom_sort)
			continue
		_appliquer_la_frequence(monstre, sort, frequence)
		_recenser(recenses,
			"sort de monstre payé par la fréquence de son trait (« At will », « 3/jour »)",
			nom_sort)
	# ⭐ LE TRAIT EST AUSSI UNE LISTE DE SORTS : une ligne de fréquence nomme parfois un sort que le
	# <spells> ne répète pas (le Pudding King en oublie quatre, le titan de feu sa boule de feu). Ce
	# que la créature dit qu'elle lance, la fiche le porte — sinon le sort serait perdu en silence.
	for cle in frequences:
		if vus.has(cle):
			continue
		var entree: Dictionary = frequences[cle]
		var nom_du_trait := str(entree["nom"])
		var sort := _attacher_sort(monstre, nom_du_trait)
		if sort == null:
			inconnus.append(nom_du_trait)
			continue
		_appliquer_la_frequence(monstre, sort, entree)
		_recenser(recenses,
			"sort nommé par la fréquence de son trait et absent de son <spells>", nom_du_trait)
	# ⚠️ Un sort qu'aucune ligne de fréquence ne nomme ET qu'aucun emplacement ne paie reste attaché à
	# la fiche sans pouvoir se lancer : c'est une perte pour le combat, donc elle se DIT, elle ne se
	# suppose pas. Le compendium en compte une poignée (un trait de coven, une table sans nombre).
	if not muets.is_empty() and _champ(bloc, "slots").strip_edges().is_empty():
		_recenser(recenses,
			"sort de monstre sans fréquence écrite (et aucun emplacement pour le payer)",
			", ".join(muets))
	if not inconnus.is_empty():
		restants.append(_description("Sorts hors catalogue", "\n".join(inconnus), "spells"))
	return restants


## ⭐ RÉSOUDRE UN NOM DE SORT, C'EST UN SEUL CHEMIN : le catalogue de 5e
## (`Resources/Spells/d20_custom`), dont le fichier porte le nom en identifiant. Le sort n'est ajouté
## qu'une fois à la fiche, et la fonction rend null quand le catalogue ne le connaît pas — c'est à
## l'appelant de le recenser, parce que lui seul sait d'où venait le nom (`<spells>` ou un trait).
static func _attacher_sort(monstre: FicheEntite, nom_sort: String) -> FicheCapacite:
	var chemin := "%s/%s.tres" % [DOSSIER_SORTS, _slug(nom_sort)]
	if not ResourceLoader.exists(chemin):
		return null
	var sort: FicheCapacite = load(chemin)
	if sort == null:
		return null
	if not monstre.capacites_innées.has(sort):
		monstre.capacites_innées.append(sort)
	return sort


## ⭐ LA FRÉQUENCE DES SORTS D'UN LANCEUR INNÉ. Beaucoup de créatures de 5e n'ont AUCUN emplacement :
## le compendium dit à la place, dans le TEXTE de leur trait, des lignes comme
## « At will: detect thoughts, levitate » ou « 3/day each: dispel magic, dominate beast ». Sans ces
## lignes, les sorts attachés resteraient impayables — un sort se paie d'un emplacement (voir
## FicheCapacite.cost), et ces créatures n'en ont aucun.
##
## ⚠️ C'est la CRÉATURE qui décide combien de fois elle lance le MÊME sort (le drider « à volonté »,
## le mage « 1 fois par jour ») : ça ne peut donc pas s'écrire sur le sort, qui est partagé. On pose
## la surcharge par PORTEUR du moteur — voir FicheEntite.cout_capacites et usages_max_capacites :
## « la capacité donne le DÉFAUT, la fiche a le dernier mot ».
##
## Seules les lignes de FRÉQUENCE sont lues : la première phrase du trait (l'aptitude d'incantation
## et la difficulté de sauvegarde) n'en est pas une, et un trait qui n'annonce aucune fréquence — le
## « Spellcasting » d'un lanceur à emplacements, par exemple — n'en produit aucune.
##
## ⚠️ Les fréquences s'écrivent parfois en PUCE (« • 1/day each: charm person, dimension door ») :
## le compendium n'est pas régulier d'une créature à l'autre, et un trait qui en perd une perdrait
## aussi ses sorts.
##
## Rend { identifiant du sort → { « cout », « usages », « nom » } } : le nom est celui que le trait
## écrit, pour que la fiche puisse attacher un sort que son `<spells>` ne répète pas.
static func _frequences(bloc: String) -> Dictionary:
	var sortie := {}
	var re_ligne := RegEx.create_from_string(
		"(?i)^\\s*(?:•\\s*)?(?:at will|(\\d+)\\s*/\\s*day)\\s*(?:each)?\\s*:\\s*(.+)$"
	)
	var re_parenthese := RegEx.create_from_string("\\([^)]*\\)")
	for bloc_trait in _blocs_de(bloc, "trait"):
		if not _champ(bloc_trait, "name").to_lower().contains("spellcasting"):
			continue
		for texte in _tous_les_champs(bloc_trait, "text"):
			var ligne := re_ligne.search(texte.strip_edges())
			if ligne == null:
				continue
			var cout := GameConstants.AbilityCost.ATWILL
			var usages := 0
			if not ligne.get_string(1).is_empty():
				cout = GameConstants.AbilityCost.DAILY
				usages = maxi(1, int(ligne.get_string(1)))
			# ⚠️ Les parenthèses sont des COMMENTAIRES du compendium (« invisibility (self only) »,
			# « disguise self (including the form of a Medium humanoid) ») : on les retire AVANT de
			# couper sur les virgules, sans quoi le nom traînerait sa note et ne serait jamais
			# retrouvé au catalogue. L'étoile (« hold person* ») est une autre de ses marques.
			var liste := re_parenthese.sub(ligne.get_string(2), "", true)
			for nom in liste.replace("*", "").split(","):
				var propre := nom.strip_edges()
				if propre.is_empty():
					continue
				sortie[_slug(propre)] = {"cout": cout, "usages": usages, "nom": propre}
	return sortie


## ⭐ LA FRÉQUENCE VA SUR LA FICHE, PAS SUR LE SORT : le catalogue ne sait pas QUI lance le sort, et
## il est partagé par des dizaines de créatures. C'est exactement ce que la surcharge par porteur
## attend : la capacité donne le défaut — un emplacement — et la fiche a le dernier mot.
static func _appliquer_la_frequence(monstre: FicheEntite, sort: FicheCapacite,
	frequence: Dictionary) -> void:
	var identifiant := sort.get_identifiant()
	var cout: GameConstants.AbilityCost = frequence["cout"]
	monstre.cout_capacites[identifiant] = cout
	# ⚠️ Le nombre d'usages ne se lit QUE pour une réserve limitée : « à volonté » n'en a aucun.
	if cout == GameConstants.AbilityCost.DAILY:
		monstre.usages_max_capacites[identifiant] = int(frequence["usages"])


## ⭐ LES EMPLACEMENTS DE SORTS DU MONSTRE : le compendium les donne à part, un par NIVEAU
## (« 4,3,3,3,2,1,1,0,0 » = quatre de niveau 1, trois de niveau 2…), et ce sont eux qui paient les
## sorts que la créature connaît. Sans eux un lanceur ne pourrait rien lancer, puisque le coût d'un
## sort est un emplacement (voir FicheCapacite.cost).
##
## ⚠️ Le moteur range ses emplacements à partir du niveau 1 : l'index 0 du tableau EST le niveau 1
## (voir FicheEntite.get_slots_libres). La liste du compendium commence donc au même endroit, et tout
## ce qu'elle contient au-delà du dixième niveau — il n'y en a pas — est ignoré.
static func _emplacements(brut: String) -> Array[int]:
	var sortie: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var propre := brut.strip_edges()
	if propre.is_empty():
		return sortie
	var morceaux := propre.split(",", false)
	for i in mini(morceaux.size(), sortie.size()):
		sortie[i] = maxi(0, int(morceaux[i].strip_edges()))
	return sortie


## ⭐ LA TABLE D'EMPLACEMENTS ÉCRITE EN PROSE. Une poignée de créatures n'ont pas de `<slots>` et
## écrivent à la place, dans leur propre trait d'incantation, leurs niveaux un par ligne :
## « • 1st Level (4 slots): entangle, fog cloud ». Le compendium ne leur donne aucun autre moyen de
## payer leurs sorts : on lit donc cette table-là quand le `<slots>` est absent.
##
## ⚠️ Les traits de COVEN et les VARIANTES sont écartés : leur table n'est pas celle de la créature
## SEULE (« Shared Spellcasting (Coven Only) » vaut pour trois guenaudes réunies, et un
## « Variant: Nature Coven » propose une autre liste au choix) — le moteur n'a aucun état de groupe,
## donc écrire ces emplacements sur la fiche d'une guenaude seule serait un mensonge.
##
## ⚠️ Une table écrite SANS nombre (« • 3rd level (): … », les quatre Yuan-ti et le Fathomer) ne donne
## rien à lire : on ne devine pas un emplacement que le compendium n'écrit pas. Leurs sorts restent
## attachés sans pouvoir se payer, et le rapport le dit.
static func _emplacements_du_texte(bloc: String) -> Array[int]:
	var sortie: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var re := RegEx.create_from_string(
		"(?i)^\\s*(?:•\\s*)?(\\d+)\\s*(?:st|nd|rd|th)?\\s*level\\s*\\(\\s*(\\d+)\\s*slots?\\s*\\)"
	)
	for bloc_trait in _blocs_de(bloc, "trait"):
		var nom := _champ(bloc_trait, "name").to_lower()
		if not nom.contains("spellcasting"):
			continue
		if nom.contains("coven") or nom.contains("variant") or nom.contains("shared"):
			continue
		for texte in _tous_les_champs(bloc_trait, "text"):
			var ligne := re.search(texte.strip_edges())
			if ligne == null:
				continue
			var niveau := int(ligne.get_string(1))
			if niveau >= 1 and niveau <= sortie.size():
				sortie[niveau - 1] = maxi(0, int(ligne.get_string(2)))
	return sortie


## ⭐ UNE DESCRIPTION N'EST PAS UNE MÉCANIQUE : tout ce que cette passe ne traduit pas — un trait, une
## réaction, une action légendaire, une action sans attaque, un sort hors catalogue — devient une
## capacité HORS RÈGLES (voir FicheCapacite.unused_placeholder). Elle est écrite sur la fiche pour
## MÉMOIRE, et le moteur ne la touche jamais : elle ne se lance pas, ne se paie pas, et l'IA ne la
## voit pas.
static func _description(nom: String, texte: String, origine: String) -> FicheCapacite:
	var capacite := FicheCapacite.new()
	capacite.nom = nom if not nom.is_empty() else "(sans nom)"
	capacite.categorie = "Compétence"
	capacite.type = GameConstants.TypeCapacite.PASSIF
	capacite.cost = GameConstants.AbilityCost.NONE
	capacite.unused_placeholder = true
	capacite.systeme = GameConstants.SystemeRegles.D20
	capacite.description = "%s\n(%s de D&D 5e, hors règles du moteur)" % [texte, origine]
	return capacite


static func _ajouter_description(liste: Array[FicheCapacite], vus: Dictionary,
	capacite: FicheCapacite) -> void:
	var cle := capacite.nom.to_lower()
	if vus.has(cle):
		return
	vus[cle] = true
	liste.append(capacite)


## ==============================================================================
## LES SAUVEGARDES
## ==============================================================================

## L'abréviation de chaque caractéristique du moteur dans un `<save>` de 5e — c'est la SEULE traduction entre les
## deux vocabulaires, et elle vit ici parce que c'est le seul endroit qui lit un compendium.
## ⚠️ « cha » (Charisme) tombe sur `chance`, la sixième caractéristique du moteur (voir STATS_SYSTEME_D20).
const NOM_DE_5E: Dictionary = {
	"force": "str",
	"dexterite": "dex",
	"constitution": "con",
	"intelligence": "int",
	"sagesse": "wis",
	"chance": "cha",
}

## La conversion demandée par l'auteur : Vigueur = Force ou Constitution, Réflexe = Dextérité ou
## Intelligence, Volonté = Sagesse ou Charisme.
##
## ⚠️ 5e n'écrit dans <save> que les caractéristiques MAÎTRISÉES, en total (« Str +19, Dex +9, Wis +17 »). Pour
## celles qui manquent, la valeur est le modificateur de la caractéristique — c'est la règle de cette édition,
## donc rien n'est inventé.
##
## ⭐⭐⭐⭐⭐ CE QUE L'IMPORT ÉCRIT DEPUIS LE 5 JANV. 2027 (décision de l'auteur : « champ 0 + la caractéristique
## maîtrisée ») : DU COMPENDIUM ON NE GARDE QUE **QUELLES CARACTÉRISTIQUES IL MAÎTRISE**, jamais ses nombres —
## `caracteristiques_maitrisees` les porte, et le jet se recalcule. C'est ce qui fait tenir les SIX jets d'une 5e
## dans nos TROIS sauvegardes sans écrire une seule valeur figée (mesuré : sans ce champ, la sauvegarde de Réflexes
## de Tiamat donnait +17 au lieu des +9 de son compendium, parce que son Intelligence est plus forte que sa
## Dextérité) :
##   • une sauvegarde MAÎTRISÉE prend LA caractéristique que le compendium maîtrise ;
##   • une sauvegarde NON maîtrisée prend la meilleure des deux, comme tout le monde ;
##   • les champs `vigueur` / `reflexe` / `volonte` ne portent que L'ÉCART — **0** quand le compendium suit sa
##     propre formule, et le petit reste quand il ne la suit pas (Imix écrit « Con +13 » là où sa Constitution et
##     sa maîtrise n'en donnent que 12 ⇒ `vigueur = 1`).
##
## ⚠️ LA MAÎTRISE EST RETIRÉE ICI ET REMISE PAR LE MOTEUR (le terme de l'édition, lu sur `sauvegardes_maitrisees`) :
## sans ça elle compterait deux fois, avec ça le total reste exactement celui du compendium.
static func _sauvegardes(monstre: FicheEntite, bloc: String) -> void:
	var ecrites := {}
	for morceau in _champ(bloc, "save").split(","):
		var propre := morceau.strip_edges()
		if propre.length() < 3:
			continue
		ecrites[propre.substr(0, 3).to_lower()] = _entier(propre.substr(3))

	var maitrise := monstre.get_bonus_edition()
	for sauvegarde in GameConstants.SAUVEGARDES:
		var noms: Array[String] = []
		var valeurs: Array[int] = []
		for nom in GameConstants.get_caracteristiques_de_sauvegarde(str(sauvegarde)):
			var abrege := str(NOM_DE_5E.get(str(nom), ""))
			if not ecrites.has(abrege):
				continue
			monstre.caracteristiques_maitrisees.append(str(nom))
			noms.append(str(nom))
			valeurs.append(int(ecrites[abrege]))
		if noms.is_empty():
			# AUCUNE DES DEUX N'EST ÉCRITE : la sauvegarde n'est pas maîtrisée, le moteur prendra la meilleure des
			# deux ⇒ l'écart est nul et le champ reste à son défaut.
			continue
		monstre.sauvegardes_maitrisees.append(str(sauvegarde))
		# ⭐ LE COMPENDIUM PEUT ÉCRIRE LES DEUX (Storm Giant : « Str +14 » ET « Con +10 ») : on retient la plus
		# FORTE, celle qui porte le jet. L'autre n'est pas perdue, elle reste dans `caracteristiques_maitrisees`.
		var rang := 0
		for index in valeurs.size():
			if valeurs[index] > valeurs[rang]:
				rang = index
		monstre.set(str(sauvegarde), valeurs[rang] - monstre.get_modificateur(noms[rang]) - maitrise)

	# ⭐ LA LISTE EST TENUE DANS L'ORDRE DU CATALOGUE, exactement comme l'écrit la passe des fiches : les deux
	# écritures doivent se ressembler, sinon une ré-importation ferait un diff dans tous les fichiers.
	var triees: Array[String] = []
	for nom in GameConstants.STATS_SYSTEME_D20:
		if (monstre.caracteristiques_maitrisees as Array).has(nom):
			triees.append(str(nom))
	monstre.caracteristiques_maitrisees.assign(triees)


static func _caracteristique(monstre: FicheEntite, abrege: String) -> int:
	match abrege:
		"str": return monstre.force
		"dex": return monstre.dexterite
		"con": return monstre.constitution
		"int": return monstre.intelligence
		"wis": return monstre.sagesse
		_: return monstre.chance


## Le modificateur d'une caractéristique en d20 : « (valeur − 10) / 2 », arrondi vers le bas, comme
## le fait le moteur pour la Dextérité de l'initiative et pour la CA de la création.
static func _modificateur(valeur: int) -> int:
	return floori((valeur - 10) / 2.0)


## ==============================================================================
## NIVEAU ET XP
## ==============================================================================

## Le CR EST le niveau du monstre, au moins 1 : « 1/8 » et « 1/2 » sont des créatures de niveau 1,
## « 3 » un niveau 3, « 21 » un niveau 21. C'est la lecture qui sert aux rencontres et à l'arène.
static func _niveau_du_cr(cr: String) -> int:
	var valeur := _valeur_du_cr(cr)
	if valeur <= 0.0:
		return 1
	return maxi(1, ceili(valeur))


static func _valeur_du_cr(cr: String) -> float:
	var propre := cr.strip_edges()
	if propre.is_valid_float():
		return float(propre)
	if propre.contains("/"):
		var morceaux := propre.split("/")
		if morceaux.size() == 2 and morceaux[0].is_valid_int() and morceaux[1].is_valid_int():
			var bas := int(morceaux[1])
			if bas != 0:
				return float(int(morceaux[0])) / float(bas)
	return 0.0


static func _xp_du_cr(cr: String) -> int:
	return int(XP_PAR_CR.get(cr.strip_edges(), 0))


## ==============================================================================
## LES TEXTES DU COMPENDIUM
## ==============================================================================

## Les blocs `<balise>…</balise>` d'un texte, CONTENU compris. L'option `(?s)` fait traverser les
## retours à la ligne au point : un élément du compendium tient presque toujours sur une ligne, mais
## rien ne le garantit et un texte replié casserait une extraction ligne à ligne.
static func _blocs_de(texte: String, balise: String) -> PackedStringArray:
	var trouves := PackedStringArray()
	var re := RegEx.new()
	re.compile("(?s)<%s>(.*?)</%s>" % [balise, balise])
	for m in re.search_all(texte):
		trouves.append(m.get_string(1))
	return trouves


## La PREMIÈRE valeur d'une balise dans un texte, chaîne vide si absente. C'est ce qu'il faut pour
## le nom d'un monstre : les `<name>` des traits et des actions viennent après le sien.
static func _champ(texte: String, balise: String) -> String:
	var trouve := _tous_les_champs(texte, balise)
	return trouve[0] if trouve.size() > 0 else ""


## TOUTES les valeurs d'une balise, dans l'ordre.
static func _tous_les_champs(texte: String, balise: String) -> PackedStringArray:
	var trouves := PackedStringArray()
	var re := RegEx.new()
	re.compile("(?s)<%s>(.*?)</%s>" % [balise, balise])
	for m in re.search_all(texte):
		trouves.append(m.get_string(1).strip_edges())
	return trouves


## Le contenu entre parenthèses d'un texte (« 84 (13d8+26) » → « 13d8+26 »).
static func _entre_parentheses(texte: String) -> String:
	var debut := texte.find("(")
	var fin := texte.rfind(")")
	if debut < 0 or fin <= debut:
		return ""
	return texte.substr(debut + 1, fin - debut - 1).strip_edges()


## Le premier entier d'un texte (« 17 (natural armor) » → 17, « +5 » → 5).
static func _entier(texte: String) -> int:
	var re := RegEx.new()
	re.compile("-?\\d+")
	var m := re.search(texte)
	if m == null:
		return 0
	return m.get_string(0).to_int()


## Les dés d'une attaque, sans ce qui les suit : « 1d4+2 » reste entier, « 1d8+3 plus 1d6 fire »
## s'arrête à « 1d8+3 ». Une écriture qu'on ne sait pas lire est RECENSÉE, jamais devinée.
##
## ⚠️ Le compendium n'est pas parfait : huit attaques sur mille cinq cents ont un champ de dégâts
## VIDE (« Web|5| », « |5| ») ou une coquille (« Spear|3|ld6+l », un « l » pour un « 1 »). Quand la
## balise ne dit rien d'utilisable, on va donc chercher les dés là où ils sont vraiment : dans le
## TEXTE de l'action, qui suit le standard de 5e (« Hit: 21 (3d8+8) bludgeoning damage »).
##
## ⚠️ Un « 0 » est GARDÉ tel quel : un filet ou une toile ne fait aucun dégât, ce n'est pas une
## donnée manquante.
static func _degats_propres(brut: String, texte: String, notes: PackedStringArray,
	recenses: Dictionary) -> String:
	var propre := brut.strip_edges()
	var coupe := propre.find(" ")
	if coupe > 0:
		var suite := propre.substr(coupe).strip_edges()
		if not suite.is_empty():
			_recenser(recenses, "dégâts d'attaque non lus", suite)
		propre = propre.substr(0, coupe).strip_edges()
	if not _est_une_formule(propre):
		var du_texte := _degats_du_texte(texte)
		if not du_texte.is_empty():
			_recenser(recenses, "dégâts repris du texte", brut)
			return du_texte
		_recenser(recenses, "dégâts d'attaque illisibles", brut)
		notes.append("dégâts d'attaque illisibles : « %s » (un « 1 » est écrit à la place)" % brut)
		# ⚠️ On n'écrit JAMAIS un texte illisible dans une formule : le moteur ne le dirait pas, et
		# l'attaque ne ferait rien du tout, en silence. Un « 1 » se voit, et le rapport dit d'où il
		# vient. Un « 0 », lui, est une vraie valeur (un filet ne fait pas de dégâts) et reste tel quel.
		return "1"
	return propre


## Une formule de dés PLAUSIBLE : des chiffres, des « d », des signes, des espaces, et au moins un
## chiffre.
##
## ⚠️ On ne demande PAS à l'évaluateur de trancher, et c'est délibéré : il accepte en silence ce
## qu'il ne comprend pas et rend un nombre, si bien que « ld6+l » (un « l » mis pour un « 1 » dans
## le compendium) passerait pour une formule valable. C'est donc l'ÉCRITURE qu'on contrôle.
##
## ⚠️ Les PARENTHÈSES sont refusées : l'évaluateur du moteur ne les additionne pas, et une formule
## qu'il ne comprend pas ne fait rien du tout, en silence.
static func _est_une_formule(texte: String) -> bool:
	var propre := texte.strip_edges()
	if propre.is_empty():
		return false
	var re := RegEx.new()
	re.compile("^[-+0-9d ]+$")
	if re.search(propre) == null:
		return false
	re.compile("[0-9]")
	return re.search(propre) != null


## Les dés entre parenthèses du texte d'une action : « Hit: 21 (3d8+8) bludgeoning damage » rend
## « 3d8+8 ». C'est le seul recours quand la balise d'attaque est vide ou mal écrite — et la forme
## entre parenthèses ne laisse passer ni « (Recharge 5-6) » ni « (3/day) », qui n'ont pas de « dN ».
static func _degats_du_texte(texte: String) -> String:
	var re := RegEx.new()
	re.compile("\\((\\d*d\\d+[^)]*)\\)")
	var m := re.search(texte)
	if m == null:
		return ""
	return m.get_string(1).strip_edges()


## Le type de dégâts se lit dans le TEXTE de l'action (« …1d8 + 3 piercing damage »), pas dans la
## balise d'attaque, qui n'a que le nom, le bonus et les dés.
static func _type_degats_du_texte(texte: String, recenses: Dictionary) -> GameConstants.TypeDegats:
	var propre := texte.to_lower()
	var re := RegEx.new()
	re.compile("([a-z]+)\\s+damage")
	var m := re.search(propre)
	if m != null:
		var mot := m.get_string(1).strip_edges()
		if TYPES_DEGATS.has(mot):
			var type_degat: GameConstants.TypeDegats = TYPES_DEGATS[mot]
			return type_degat
		_recenser(recenses, "types de dégâts inconnus", mot)
	return GameConstants.TypeDegats.CONTONDANT


## La portée d'une attaque : « Ranged Weapon Attack » se joue à distance, tout le reste au contact.
static func _portee_du_texte(texte: String) -> int:
	return 2 if texte.to_lower().contains("ranged") else 1


## Le nombre d'attaques par tour : la ligne « Multiattack » le dit (« makes two attacks… »), et
## sinon c'est UNE. ⚠️ Le nombre de balises <attack> ne le dit PAS : ce sont les options d'une
## même action.
static func _multiattaque(bloc: String) -> int:
	for action in _blocs_de(bloc, "action"):
		if _champ(action, "name").to_lower() != "multiattack":
			continue
		var texte := _champ(action, "text").to_lower()
		# Le compendium écrit « makes three attacks » ou « makes 3 attacks » : on cherche le nombre
		# JUSTE APRÈS « makes », ce qui évite de prendre celui d'une précision qui suit
		# (« …one with its bite and two with its claws »).
		var mots := PackedStringArray([
			"one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"
		])
		var re := RegEx.new()
		re.compile("makes\\s+(\\d+|%s)" % "|".join(mots))
		var m := re.search(texte)
		if m == null:
			# Repli : le premier nombre du texte, mot ou chiffre.
			re.compile("\\b(\\d+|%s)\\b" % "|".join(mots))
			m = re.search(texte)
		if m == null:
			continue
		var mot := m.get_string(1)
		if mot.is_valid_int():
			return mot.to_int()
		return int(NOMBRES_ANGLAIS.get(mot, 1))
	return 1


## Les types de dégâts cités dans une balise de résistance (« fire, cold » / « fire; bludgeoning… »).
## ⚠️ 5e écrit le dernier type précédé de « and » (« bludgeoning, piercing, and slashing from
## nonmagical attacks ») : ce « and » est retiré, sinon le troisième type serait perdu. La CONDITION
## qui suit le type (« from nonmagical attacks ») est retirée elle aussi et part au rapport.
static func _types_de(bloc: String, balise: String) -> Array[GameConstants.TypeDegats]:
	var liste: Array[GameConstants.TypeDegats] = []
	for morceau in _champ(bloc, balise).split(","):
		var propre := morceau.strip_edges().to_lower()
		if propre.is_empty():
			continue
		propre = propre.trim_prefix("and ").trim_prefix("or ")
		var mot := propre.split(" ")[0] if propre.contains(" ") else propre
		if not TYPES_DEGATS.has(mot):
			continue
		var type_degat: GameConstants.TypeDegats = TYPES_DEGATS[mot]
		if not liste.has(type_degat):
			liste.append(type_degat)
	return liste


static func _alignement(valeur: String) -> GameConstants.Alignements:
	var propre := valeur.strip_edges().to_lower()
	if ALIGNEMENTS.has(propre):
		var alignement: GameConstants.Alignements = ALIGNEMENTS[propre]
		return alignement
	return GameConstants.Alignements.NONE


## ==============================================================================
## OUTILS
## ==============================================================================

## L'identifiant d'un monstre : son nom en minuscules, sans accent, les espaces et la ponctuation
## remplacés par un souligné.
static func _slug(nom: String) -> String:
	var propre := nom.strip_edges().to_lower()
	var sortie := ""
	for i in propre.length():
		var c := propre.substr(i, 1)
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			sortie += c
		elif c == " " or c == "-" or c == "'" or c == "," or c == "/" or c == "(" or c == ")":
			sortie += "_"
	while sortie.contains("__"):
		sortie = sortie.replace("__", "_")
	return sortie.trim_prefix("_").trim_suffix("_")


static func _recenser(recenses: Dictionary, colonne: String, valeur: String) -> void:
	if valeur.is_empty():
		return
	if not recenses.has(colonne):
		recenses[colonne] = {}
	var vus: Dictionary = recenses[colonne]
	vus[valeur] = true


## Le manifeste COMPLET : ce qui vient d'être écrit, plus ce qui reste sur le disque. Un import par
## lot complète donc le manifeste au lieu de l'écraser — sans quoi le premier lot serait réécrit.
static func _manifeste_complet(nouveaux: PackedStringArray, connus: PackedStringArray) -> PackedStringArray:
	var complet := PackedStringArray()
	for identifiant in nouveaux:
		complet.append(identifiant)
	for identifiant in connus:
		if identifiant in nouveaux:
			continue
		if FileAccess.file_exists("%s/%s.tres" % [DOSSIER_SORTIE, identifiant]):
			complet.append(identifiant)
	return complet


## ==============================================================================
## LE MANIFESTE (ce que l'outil a le droit de réécrire)
## ==============================================================================

static func _lire_manifeste() -> PackedStringArray:
	var connus := PackedStringArray()
	if not FileAccess.file_exists(FICHIER_MANIFESTE):
		return connus
	for ligne in FileAccess.get_file_as_string(FICHIER_MANIFESTE).split("\n"):
		var propre := ligne.strip_edges()
		if not propre.is_empty():
			connus.append(propre)
	return connus


static func _ecrire_manifeste(identifiants: PackedStringArray) -> void:
	var fichier := FileAccess.open(FICHIER_MANIFESTE, FileAccess.WRITE)
	if fichier == null:
		return
	fichier.store_string("\n".join(identifiants) + "\n")
	fichier.close()


static func _rapport(ecrits: PackedStringArray, proteges: PackedStringArray,
	notes: PackedStringArray, erreurs: PackedStringArray, recenses: Dictionary) -> Dictionary:
	return {
		"ecrits": ecrits, "proteges": proteges, "notes": notes,
		"erreurs": erreurs, "recenses": recenses
	}
