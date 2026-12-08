extends RefCounted

## IMPORT DES POUVOIRS DU CLASSEUR (d100).
##
## Lit `Docs/VBA/power_data.tsv` (feuille « Power data ») et écrit un `FicheCapacite` par
## pouvoir dans `res://Resources/Powers/`. À relancer après avoir retouché la feuille : les
## fichiers sont réécrits, l'import est idempotent.
##
## Le classeur décrit ses pouvoirs colonne par colonne ; voici où va chacune :
##
##   Power       → nom + id (slug)
##   Niv         → niveau_requis
##   TP Cost     → cout_mana, et le coût passe à MP (0 ⇒ ATWILL, c'est-à-dire gratuit)
##   HitAtt      → parametres_d100.stat_attaque      (Nul ⇒ "" : aucun apport)
##   HitBon      → modificateur_touche               (un nombre fixe)
##   HitDef      → stat_defense
##   HitFactor   → facteur_touche
##   Hit TV      → seuil_touche        Hit CV → seuil_critique
##   DamAtt      → stat_degats         DamVal → modificateur_degats
##   DamDef      → stat_defense_degats DamFactor → facteur_degats
##   Variance    → variance_degats     (la virgule décimale du classeur est acceptée)
##   Type        → type_effet (ce qu'on FAIT de la valeur)   Target → cible_effet (sur quoi)
##                 ⚠️ CES SIX COLONNES-LÀ DONNENT LA VALEUR DE TOUT, par la MÊME formule : un coup,
##                 un soin, un renfort et un affaiblissement se calculent pareil, et c'est le couple
##                 Type/Target qui dit ce qu'on en fait (voir ParametresD100.effet_du_classeur).
##   DamElem     → element (« Weapon » met element_de_l_arme : c'est l'arme qui donne l'ÉLÉMENT
##                 des dégâts ; ses dés, elle, n'entrent jamais dans la formule — voir
##                 ReglesD100.valeurs_degats)
##   HitElem     → element_touche      (None ⇒ AUCUN, donc aucune résistance)
##   EffAtt      → stat_attaque_effet   EffBon    → modificateur_effet
##   EffDef      → stat_defense_effet   EffFactor → facteur_effet
##   Eff TV      → seuil_effet          SecElem   → element_effet
##   EffType     → l'effet SECONDAIRE du pouvoir : `statut_inflige` / `statuts_soignes`, ou l'effet
##                 marqué `EffetCapacite.secondaire` (la mort subite y devient Effect.EXECUTION).
##                 ⚠️ C'est le SECOND jet du classeur — `DoEffect`, gaté par le bit P_SECONDARY — qui
##                 décide s'il tombe, indépendamment de la touche : voir
##                 ReglesD100.resoudre_effet_secondaire. Une attaque peut donc porter sans empoisonner.
##   Tooltip     → description
##
##   OptBit      → les options DÉCODÉES (voir plus bas) + le masque brut gardé tel quel
##   RandomVal   → poids_ia (le poids de tirage de l'IA qui connaît ce pouvoir)
##   Script      → teleportation (SC_Hinas, SC_Ryuka : les deux sorts de téléportation)
##
## ✅ LES TRENTE COLONNES DU CLASSEUR SONT MAPPÉES : il ne reste rien à trancher. Un pouvoir à DEUX
## états (« Bad smell » : Poison d'abord, puis Sleep) n'en garde qu'un — le moteur ne porte qu'un
## `statut_inflige` par capacité — et l'import le recense plutôt que de le perdre en silence.
##
## LE MASQUE OptBit : l'auteur du moteur d'origine a nommé ses 18 bits. Ils disaient au VBA
## QUELLE cible viser et QUAND le pouvoir était proposé — c'est le « qui » que la feuille ne
## disait nulle part, et c'est de là que vient maintenant `cible` :
##
##   CIBLAGE   1 P_SINGLE   2 P_SELF   4 P_PARTY (le groupe)   8 P_ENEMY   16 P_FRIENDLY
##   ORIGINE  32 P_KNOWN (appris)   32768 P_INNATE (inné)
##   USAGE    64 P_ENCOUNTER   128 P_DAILY   256 P_LIMITED   4096 P_ALWAYS
##          65536 P_BATTLE   131072 P_CAMP
##   EFFET   512 P_CRITICAL   1024 P_HALVED   2048 P_DEAD   8192 P_SECONDARY   16384 P_ONHIT

const CHEMIN_TSV := "res://Docs/VBA/power_data.tsv"
## Le catalogue se range par SYSTÈME (d100_ps4, d20_custom) : l'outil écrit toujours dans la
## même case, et retrouve ce qu'il cherche où qu'il soit rangé (voir `trouver()`).
const DOSSIER_SORTIE := "res://Resources/Powers/d100_ps4"

## Abréviations de caractéristiques du classeur → clés du moteur. « Nul » ne désigne rien :
## la chaîne vide est une valeur valide pour les champs de statistique (aucun apport).
const STATS: Dictionary = {
	"For": "force", "Con": "constitution", "Dex": "dexterite", "Agi": "agilite",
	"Int": "intelligence", "Men": "mental", "Att": "attaque", "Mag": "magie",
	"Def": "defense", "Mdf": "mdf", "Nul": ""
}

## Les 24 types de la feuille → l'énuméré unique du moteur (voir `types-de-degats`).
## « None » veut dire « sans élément » : le moteur a une entrée pour ça (AUCUN).
const ELEMENTS: Dictionary = {
	"None": GameConstants.TypeDegats.AUCUN,
	"Physical": GameConstants.TypeDegats.PHYSIQUE,
	"Slashing": GameConstants.TypeDegats.TRANCHANT,
	"Piercing": GameConstants.TypeDegats.PERFORANT,
	"Blunt": GameConstants.TypeDegats.CONTONDANT,
	"Energy": GameConstants.TypeDegats.ENERGIE,
	"Magic": GameConstants.TypeDegats.MAGIQUE,
	"Fire": GameConstants.TypeDegats.FEU,
	"Ice": GameConstants.TypeDegats.FROID,
	"Acid": GameConstants.TypeDegats.ACIDE,
	"Electricity": GameConstants.TypeDegats.ELECTRICITE,
	"Water": GameConstants.TypeDegats.EAU,
	"Earth": GameConstants.TypeDegats.TERRE,
	"Air": GameConstants.TypeDegats.AIR,
	"Gravity": GameConstants.TypeDegats.GRAVITE,
	"Light": GameConstants.TypeDegats.LUMIERE,
	"Poison": GameConstants.TypeDegats.POISON,
	"Healing": GameConstants.TypeDegats.SOIN,
	"Psychic": GameConstants.TypeDegats.PSYCHIQUE,
	"Bio": GameConstants.TypeDegats.BIO,
	"Mech": GameConstants.TypeDegats.MECHANIQUE,
	"Undead": GameConstants.TypeDegats.MORT_VIVANT,
	"Destroy": GameConstants.TypeDegats.DESTRUCTION,
	"Holy": GameConstants.TypeDegats.SACRE,
	"Dark": GameConstants.TypeDegats.NECROTIQUE,
	"Weapon": GameConstants.TypeDegats.ARME
}

## La colonne « Target » dit sur QUOI le pouvoir agit quand ce n'est pas des dégâts.
const CIBLES_EFFET: Dictionary = {
	"HP": GameConstants.EffectTarget.HP,
	"TP": GameConstants.EffectTarget.MP,
	"All stats": GameConstants.EffectTarget.ALL_STATS,
	"Att": GameConstants.EffectTarget.ATTAQUE,
	"Mag": GameConstants.EffectTarget.MAGIE,
	"Def": GameConstants.EffectTarget.DEFENSE,
	"Mdf": GameConstants.EffectTarget.MDF,
	"Agi": GameConstants.EffectTarget.AGI,
	"Dex": GameConstants.EffectTarget.DEX,
	"For": GameConstants.EffectTarget.FOR,
	"Con": GameConstants.EffectTarget.CON,
	"Int": GameConstants.EffectTarget.INT,
	"Men": GameConstants.EffectTarget.MEN
}

## LES TROIS TYPES DU CLASSEUR QUI PORTENT UNE VALEUR : ses colonnes « DamAtt » et « DamVal » la
## donnent, et la formule est celle des dégâts (voir ParametresD100). Les autres travaillent
## autrement — un état infligé, la mort subite, une délivrance, un simple jet — et n'en portent
## aucune : leurs colonnes de dégâts sont vides dans toute la feuille.
const TYPES_A_VALEUR: Dictionary = {
	"Damage": true,
	"Boost": true,
	"Drain": true
}

## Les états du classeur → le catalogue jouable (`Engine/statuts.gd`).
## ⚠️ Les identifiants du catalogue SONT les noms de `GameConstants.States`, en minuscules :
## les deux vocabulaires n'en font qu'un (voir le commentaire de l'énuméré).
const STATUTS: Dictionary = {
	"Poison": "poison",
	"Paralysis": "paralysis",
	"Sleep": "sleep",
	"Seals": "sealed"
}

## Les 18 bits du classeur, nommés comme son auteur les a nommés. Ils servaient au VBA à
## FILTRER la liste des pouvoirs et à choisir la cible : à eux deux, le « qui » et le « quand ».
const BITS: Dictionary = {
	"SINGLE": 1, "SELF": 2, "PARTY": 4, "ENEMY": 8, "FRIENDLY": 16,
	"KNOWN": 32, "ENCOUNTER": 64, "DAILY": 128, "LIMITED": 256,
	"CRITICAL": 512, "HALVED": 1024, "DEAD": 2048, "ALWAYS": 4096,
	"SECONDARY": 8192, "ONHIT": 16384, "INNATE": 32768, "BATTLE": 65536, "CAMP": 131072
}

## Pouvoirs que le classeur porte mais qui ne sont PAS des pouvoirs du jeu : leur auteur l'a dit
## lui-même. On les importe quand même (effacer une donnée est un tri, pas une conversion) mais
## le rapport les nomme pour ce qu'ils sont.
const PLOMBERIE: Dictionary = {
	"Defense": "l'option « Défense » du menu de combat du VBA, déjà une action du moteur"
}


## Importe toute la feuille. Renvoie un compte rendu :
## { "ecrits": PackedStringArray, "notes": PackedStringArray, "erreurs": PackedStringArray,
##   "recenses": Dictionary } — `recenses` liste, par colonne non mappée, les valeurs vues.
static func importer(apercu: int = 0) -> Dictionary:
	var ecrits := PackedStringArray()
	var notes := PackedStringArray()
	var erreurs := PackedStringArray()
	var recenses := {}

	var texte := FileAccess.get_file_as_string(CHEMIN_TSV)
	if texte.is_empty():
		erreurs.append("Feuille introuvable : %s" % CHEMIN_TSV)
		return { "ecrits": ecrits, "notes": notes, "erreurs": erreurs, "recenses": recenses }

	DirAccess.make_dir_recursive_absolute(DOSSIER_SORTIE)
	var lignes := texte.split("\n")
	var entete := lignes[0].split("\t")
	var prises := {}

	for i in range(1, lignes.size()):
		var colonnes := lignes[i].split("\t")
		if colonnes.size() < entete.size():
			continue
		var ligne := {}
		for j in range(entete.size()):
			ligne[entete[j]] = colonnes[j].strip_edges()
		if ligne["Power"].is_empty():
			continue

		var identifiant := _slug(ligne["Power"])
		if prises.has(identifiant):
			identifiant = "%s_%d" % [identifiant, i]
		prises[identifiant] = true

		var pouvoir := _fabriquer(ligne, identifiant, notes, recenses)
		var chemin := "%s/%s.tres" % [DOSSIER_SORTIE, identifiant]
		var resultat := ResourceSaver.save(pouvoir, chemin)
		if resultat != OK:
			erreurs.append("Échec d'écriture pour %s (%d)" % [ligne["Power"], resultat])
		else:
			ecrits.append(identifiant)
			if apercu > 0 and ecrits.size() <= apercu:
				notes.append("exemple : %s → %s" % [ligne["Power"], _resume(pouvoir)])

	return { "ecrits": ecrits, "notes": notes, "erreurs": erreurs, "recenses": recenses }


## Fabrique un pouvoir à partir d'une ligne du classeur.
static func _fabriquer(ligne: Dictionary, identifiant: String, notes: PackedStringArray,
	recenses: Dictionary) -> FicheCapacite:
	var pouvoir := FicheCapacite.new()
	pouvoir.id = identifiant
	pouvoir.nom = ligne["Power"]
	pouvoir.systeme = GameConstants.SystemeRegles.D100
	pouvoir.niveau_requis = maxi(1, int(ligne["Niv"]))
	pouvoir.description = ligne["Tooltip"] if not ligne["Tooltip"].is_empty() else ligne["Notes"]

	var cout := int(ligne["TP Cost"])
	var options := int(ligne["OptBit"])
	var element := _element(ligne["DamElem"], notes, recenses)

	pouvoir.cout_mana = cout
	pouvoir.cost = _cout(cout, options)
	pouvoir.categorie = _categorie(cout, options)
	pouvoir.poids_ia = maxi(1, _nombre_entier(ligne["RandomVal"]))
	pouvoir.sort_de_camp = _a_bit(options, "CAMP")
	pouvoir.teleportation = _teleportation(ligne["Script"], notes)
	# Le « qui » vient des bits de ciblage — c'est la seule colonne du classeur qui le disait.
	pouvoir.cible = _cible(options, _est_bienveillant(ligne, element))

	# --- Les paramètres du second système ---
	var params := ParametresD100.new()
	params.stat_attaque = _stat(ligne["HitAtt"])
	params.stat_defense = _stat(ligne["HitDef"])
	params.stat_degats = _stat(ligne["DamAtt"])
	params.stat_defense_degats = _stat(ligne["DamDef"])
	params.modificateur_touche = _nombre(ligne["HitBon"])
	params.modificateur_degats = _nombre(ligne["DamVal"])
	params.seuil_touche = _nombre(ligne["Hit TV"])
	params.seuil_critique = _nombre(ligne["Hit CV"])
	params.facteur_touche = _reel(ligne["HitFactor"], 1.0)
	params.facteur_degats = _reel(ligne["DamFactor"], 1.0)
	params.variance_degats = _reel(ligne["Variance"], 0.0)
	params.element = element
	params.element_de_l_arme = element == GameConstants.TypeDegats.ARME
	params.element_touche = ELEMENTS.get(ligne["HitElem"], GameConstants.TypeDegats.AUCUN)
	# Les options DÉCODÉES du masque (les 18 bits P_* du classeur).
	params.autorise_critique = _a_bit(options, "CRITICAL")
	params.demi_degats_si_effleure = _a_bit(options, "HALVED")
	params.touche_toujours = _a_bit(options, "ALWAYS")
	params.affecte_les_morts = _a_bit(options, "DEAD")
	# ⭐ LE MÊME DRAPEAU SUR LA FICHE : c'est celui que lisent le d20 (ReglesD20) et le camp
	# (LancementsDeCamp.peut_viser_un_mort), là où les paramètres ne parlent qu'au d100. Un pouvoir
	# qui relève doit pouvoir viser un mort dans TOUS les systèmes.
	pouvoir.cible_les_morts = params.affecte_les_morts
	params.usages_limites = _a_bit(options, "LIMITED")
	params.secondaire = _a_bit(options, "SECONDARY")
	params.sur_touche = _a_bit(options, "ONHIT")
	# Et le masque entier, tel quel : rien n'est perdu si un bit change de sens un jour.
	params.bits_options = options
	# ⭐ CE QUE LE POUVOIR FAIT DE SA VALEUR : les colonnes « Type » et « Target ». Le classeur dit
	# par elles ce qu'on fait du chiffre que ses colonnes de dégâts produisent — le poser sur les PV
	# de la cible, la soigner, la renforcer ou l'affaiblir (voir ParametresD100.effet_du_classeur).
	params.porte_une_valeur = TYPES_A_VALEUR.has(ligne["Type"])
	params.cible_effet = CIBLES_EFFET.get(ligne["Target"], GameConstants.EffectTarget.HP)
	params.type_effet = _type_d_effet(ligne["Type"], params.cible_effet)
	# Le SECOND JET du classeur (les colonnes « Eff* ») : il décide si l'EFFET du pouvoir s'applique,
	# indépendamment de la touche — « EffAtt » et « EffDef » disent qui attaque et qui défend,
	# « Eff TV » le seuil à atteindre, « SecElem » l'élément dont la résistance le module. Il
	# n'existe que pour les dix pouvoirs qui portent le bit P_SECONDARY (voir `secondaire`).
	params.stat_attaque_effet = _stat(ligne["EffAtt"])
	params.modificateur_effet = _nombre(ligne["EffBon"])
	params.stat_defense_effet = _stat(ligne["EffDef"])
	params.facteur_effet = _reel(ligne["EffFactor"], 1.0)
	params.seuil_effet = _nombre(ligne["Eff TV"])
	params.element_effet = ELEMENTS.get(ligne["SecElem"], GameConstants.TypeDegats.AUCUN)
	pouvoir.parametres_d100 = params

	# Colonnes que le moteur n'a toujours PAS de champ pour recevoir : recensées pour le rapport.

	# --- Ce que le pouvoir FAIT, au-delà des dégâts ---
	_enrichir_effets(pouvoir, ligne, element, notes, recenses)

	return pouvoir


## ⭐ LES DEUX RÉVEILS DU CLASSEUR — une correction de DONNÉES, apprise de l'auteur.
##
## La feuille donne à MoonDew et SolDew la MÊME ligne (« Cure status » + « Healing », colonne Target
## comprise) : elle ne les distingue que par leur valeur (40 PV contre 9999). Or ce sont deux RÉVEILS
## qui soignent en plus — et pas les mêmes :
##   • « mon MoonDew et SolDew sont tous deux des réveils mais soignant également d'ailleurs ; SolDew
##      soigne tout statut, MoonDew ne soigne que « dead » » (l'auteur).
## Le réveil lui-même vient de leur usages `affecte_les_morts` (le P_DEAD du masque) ; ce tableau ne
## dit que l'ÉTAT LEVÉ : « dead » pour l'un, TOUS (« * ») pour l'autre.
const STATUTS_DES_REVEILS := {
	"moondew": "dead",
	"soldew": "*"
}


## Remplit `effets` et `statut_inflige` / `statut_soigne` selon le Type du pouvoir et EffType.
static func _enrichir_effets(pouvoir: FicheCapacite, ligne: Dictionary,
	element: GameConstants.TypeDegats, notes: PackedStringArray, recenses: Dictionary) -> void:
	var type_classeur: String = ligne["Type"]
	var type_effet: String = ligne["EffType"]
	var cible_brute: String = ligne["Target"]

	# 1. Un pouvoir qui SOIGNE, RENFORCE ou AFFAIBLIT n'écrit AUCUN effet dans sa fiche : tout est
	#    dans ses paramètres d100 (les colonnes « Type », « Target » et « Dam* »), et c'est le combat
	#    qui en fait un effet le moment venu — sa valeur se calcule comme des dégâts, avec la
	#    statistique du lanceur et la défense de la cible (voir ParametresD100.effet_du_classeur).
	#
	#    ⚠️ « EffAtt », « EffDef », « EffBon » et « Eff TV » ne sont PAS perdus : ils décrivent le
	#    SECOND jet du pouvoir et vivent dans ses paramètres d100 (voir `_creer_pouvoir`).

	# 2. Un état INFLIGÉ (EffType = Poison, Paralysis, Sleep)
	if STATUTS.has(type_effet):
		pouvoir.statut_inflige = STATUTS[type_effet]
	# 3. Un état SOIGNÉ : « Cure status », ou un pouvoir de dispel dont la Target dit lequel.
	#    ⚠️ Ce cas passe AVANT le suivant : « Anti » a Target = Poison… et il le SOIGNE.
	#    ⚠️ La marque `secondaire` suit la COLONNE qui l'a donné : « Cure status » est un EffType, donc
	#    le SECOND effet du pouvoir (Regen, MoonDew, SolDew : un soin qui délivre en plus), alors qu'un
	#    pouvoir de Type « Dispel » agit par lui-même et n'attend aucun second jet.
	elif type_effet == "Cure status" or type_classeur == "Dispel":
		# ⭐ UNE LISTE, et non un seul état : c'est elle qui permet à un remède qui délivre de tout
		# (l'Elixir of Health de 5e : poison, maladie, paralysie, pétrification) d'exister sans qu'on
		# lui fabrique un effet à part.
		var leve := str(STATUTS.get(cible_brute, ""))
		if not leve.is_empty():
			var soignes := pouvoir.statuts_soignes
			soignes.append(leve)
			pouvoir.statuts_soignes = soignes
		# ⭐ LA CORRECTION DES DEUX RÉVEILS (voir STATUTS_DES_REVEILS) : la feuille ne peut pas dire
		# l'état que ceux-là lèvent, donc elle ne le donne pas.
		match STATUTS_DES_REVEILS.get(pouvoir.id, ""):
			"*":
				pouvoir.soigne_tous_les_statuts = true
			"dead":
				var reveils := pouvoir.statuts_soignes
				reveils.append("dead")
				pouvoir.statuts_soignes = reveils
		var soin := EffetCapacite.new()
		soin.type = GameConstants.Effect.DISPEL
		soin.cible_stat = GameConstants.EffectTarget.HP
		soin.secondaire = type_effet == "Cure status"
		pouvoir.effets.append(soin)
	# 4. LA MORT SUBITE (17 pouvoirs) : elle ne passe par aucune valeur de dégâts. Le VBA retire à la
	#    cible « tout ce qu'elle a » (ApplyDamage(defpos, HP, HP, 0)) — le moteur a donc un effet pour
	#    ça, et n'invente plus des « 9999 dégâts » que le classeur n'appliquait jamais.
	elif type_effet == "Death" or type_classeur == "Death":
		var mort := EffetCapacite.new()
		mort.type = GameConstants.Effect.EXECUTION
		mort.cible_stat = GameConstants.EffectTarget.HP
		mort.secondaire = type_effet == "Death"
		pouvoir.effets.append(mort)
	# 5. Un pouvoir d'EFFET dont la cible est un état du catalogue : il l'inflige.
	#    ⚠️ Ce cas ne se déclenche PAS quand l'EffType a déjà donné un état : la chaîne ci-dessus est
	#    un `elif`, et c'est voulu — c'est l'EffType, le second effet, qui l'emporte. Le second état
	#    perdu est recensé juste après, jamais en silence.
	elif type_classeur == "Effect" and STATUTS.has(cible_brute):
		pouvoir.statut_inflige = STATUTS[cible_brute]
	# 5. Un pouvoir que le classeur porte mais qui n'en est pas un (l'option « Défense »).
	elif PLOMBERIE.has(pouvoir.nom):
		notes.append("« %s » : %s — à effacer ou à laisser, c'est du tri."
			% [pouvoir.nom, PLOMBERIE[pouvoir.nom]])
	# 6. Un pouvoir purement « système » (les téléportations portent déjà leur destination, elles
	#    n'ont rien à faire ici).
	elif type_classeur == "Effect" \
		and pouvoir.teleportation == GameConstants.Teleportation.AUCUNE:
		notes.append("« %s » est un pouvoir de PLOMBERIE du classeur (Target = %s, EffType = %s) : à trancher."
			% [pouvoir.nom, cible_brute, type_effet])

	# ⚠️ UN POUVOIR À DEUX ÉTATS (« Bad smell » : Poison par sa Target, Sommeil par son EffType) : le
	# moteur ne porte qu'un `statut_inflige` par capacité, et c'est l'EffType — le second effet — qui
	# l'emporte. Recensé ici, HORS de la chaîne ci-dessus : un `elif` ne se déclenche jamais quand un
	# cas précédent a pris la main, et le second état serait perdu en silence.
	if not pouvoir.statut_inflige.is_empty() and STATUTS.has(cible_brute) \
			and STATUTS[cible_brute] != pouvoir.statut_inflige:
		_recenser(recenses, "pouvoir à DEUX états (le second l'emporte)",
			"%s : %s puis %s" % [pouvoir.nom, STATUTS[cible_brute], pouvoir.statut_inflige])

	# ⚠️ « SecElem » et « EffFactor » ne sont PAS des propriétés de l'effet : ils appartiennent au JET
	# qui décide s'il tombe (voir les paramètres d100, `element_effet` et `facteur_effet`). Rien n'est
	# donc appliqué ici : une formule ne porte que la valeur que le classeur lui donne.


## Le coût : le masque du classeur en décide (des usages par rencontre ou par jour), sinon le
## prix en TP tranche entre le mana et la gratuité.
static func _cout(cout: int, options: int) -> GameConstants.AbilityCost:
	if _a_bit(options, "ENCOUNTER"):
		return GameConstants.AbilityCost.ENCOUNTER
	if _a_bit(options, "DAILY"):
		return GameConstants.AbilityCost.DAILY
	if cout > 0:
		return GameConstants.AbilityCost.MP
	return GameConstants.AbilityCost.ATWILL


## La catégorie : le classeur sépare les pouvoirs INNÉS (P_INNATE : les attaques de base, les
## jets de sauvegarde) des pouvoirs APPRIS (P_KNOWN : les sorts des héros). Le moteur a « Don »
## pour les premiers, « Sort » et « Compétence » pour les seconds.
static func _categorie(cout: int, options: int) -> String:
	if _a_bit(options, "INNATE"):
		return "Don"
	if cout > 0:
		return "Sort"
	return "Compétence"


## LA CIBLE : c'est la seule colonne du classeur qui disait « qui », et elle est cachée dans le
## masque d'options. Un bit de ciblage dit sur QUI le pouvoir tombe ; c'est la nature du pouvoir
## (soigne-t-il ou nuit-il ?) qui dit de quel côté — pour une cible unique comme pour un groupe.
static func _cible(options: int, bienveillant: bool) -> GameConstants.Target:
	if _a_bit(options, "SELF"):
		return GameConstants.Target.SELF
	if _a_bit(options, "PARTY"):
		return GameConstants.Target.ALL_ALLY if bienveillant else GameConstants.Target.ALL_ENEMY
	if _a_bit(options, "ENEMY"):
		return GameConstants.Target.ENEMY_GROUP
	if _a_bit(options, "FRIENDLY"):
		return GameConstants.Target.ALLY
	# P_SINGLE, ou aucun bit de ciblage du tout (les pouvoirs de plomberie).
	return GameConstants.Target.ALLY if bienveillant else GameConstants.Target.ENEMY


## Un pouvoir BIENVEILLANT soigne, renforce ou délivre. C'est ce qui décide de quel côté tombe
## une cible unique : « Res » sur un allié, « Fire attack » sur un ennemi.
static func _est_bienveillant(ligne: Dictionary, element: GameConstants.TypeDegats) -> bool:
	return element == GameConstants.TypeDegats.SOIN or ligne["Type"] == "Boost" \
		or ligne["Type"] == "Dispel" or ligne["EffType"] == "Cure status"


## La colonne « Type » traduite dans le vocabulaire du moteur, une fois qu'on sait sur QUOI elle
## tombe (`cible_effet`, venu de la colonne « Target »). C'est le couple des deux colonnes qui
## décide : le même « Boost » est un SOIN sur les PV et un RENFORT sur une statistique, et le même
## « Damage » est un coup sur les PV et un AFFAIBLISSEMENT sur une statistique.
static func _type_d_effet(type_classeur: String, cible: GameConstants.EffectTarget) -> GameConstants.Effect:
	match type_classeur:
		"Boost":
			return GameConstants.Effect.HEAL if _est_une_reserve(cible) else GameConstants.Effect.BOOST
		"Damage":
			return GameConstants.Effect.DAMAGE if _est_une_reserve(cible) else GameConstants.Effect.CURSE
		"Drain":
			# Le classeur ne draine que des réserves : « Target » dit laquelle, et le moteur retire
			# la réserve elle-même (voir combat.gd, Effect.DAMAGE sur MP et SP).
			return GameConstants.Effect.DAMAGE
		"Dispel":
			return GameConstants.Effect.DISPEL
		"Death":
			# La mort subite : la cible tombe à 0 PV, aucune valeur n'est calculée pour elle (voir
			# GameConstants.Effect.EXECUTION). C'est l'effet que le pouvoir porte, jamais une valeur.
			return GameConstants.Effect.EXECUTION
	# « Effect » (un état) et « Check » (un jet) : leur travail est ailleurs, et le classeur ne leur
	# donne aucune valeur (voir TYPES_A_VALEUR) — cette valeur par défaut ne sert donc jamais.
	return GameConstants.Effect.DAMAGE


## Vrai si la colonne « Target » nomme une RÉSERVE (« HP », « TP ») plutôt qu'une statistique : c'est
## ce qui distingue un soin d'un renfort, et des dégâts d'un affaiblissement.
static func _est_une_reserve(cible: GameConstants.EffectTarget) -> bool:
	return cible in [
		GameConstants.EffectTarget.HP,
		GameConstants.EffectTarget.MP,
		GameConstants.EffectTarget.SP,
	]


## Vrai si le masque du classeur porte ce bit.
static func _a_bit(masque: int, nom_du_bit: String) -> bool:
	return (masque & int(BITS.get(nom_du_bit, 0))) != 0


## La destination d'une téléportation : le classeur l'écrit dans sa colonne Script.
static func _teleportation(script: String, notes: PackedStringArray) -> GameConstants.Teleportation:
	match script:
		"SC_Hinas":
			return GameConstants.Teleportation.ENTREE_DONJON
		"SC_Ryuka":
			return GameConstants.Teleportation.SITE_CONNU
		"":
			return GameConstants.Teleportation.AUCUNE
		_:
			notes.append("script que le moteur ne connaît pas : « %s »" % script)
			return GameConstants.Teleportation.AUCUNE


## Un entier du classeur, tolérant sur la virgule décimale.
static func _nombre_entier(valeur: String) -> int:
	var propre := valeur.replace(",", ".").strip_edges()
	if propre.is_valid_int():
		return int(propre)
	if propre.is_valid_float():
		return int(float(propre))
	return 0


## Le nom lisible d'une cible, pour le rapport d'import.
static func _nom_cible(cible: GameConstants.Target) -> String:
	match cible:
		GameConstants.Target.SELF:
			return "soi"
		GameConstants.Target.ALLY:
			return "un allié"
		GameConstants.Target.ALL_ALLY:
			return "les alliés"
		GameConstants.Target.ENEMY:
			return "un ennemi"
		GameConstants.Target.ENEMY_GROUP:
			return "les ennemis"
		GameConstants.Target.ALL_ENEMY:
			return "tous les ennemis"
		_:
			return "tout le monde"


## Ce qu'un pouvoir a l'air de faire, en une ligne (pour l'aperçu).
static func _resume(pouvoir: FicheCapacite) -> String:
	var morceaux := PackedStringArray()
	morceaux.append("nom=%s" % pouvoir.nom)
	morceaux.append("coût=%s" % _nom_cout(pouvoir.cost))
	morceaux.append("cible=%s" % _nom_cible(pouvoir.cible))
	if pouvoir.teleportation != GameConstants.Teleportation.AUCUNE:
		morceaux.append("téléporte vers %s" % GameConstants.get_nom_teleportation(pouvoir.teleportation))
	if pouvoir.cout_mana > 0:
		morceaux.append("TP=%d" % pouvoir.cout_mana)
	var params := pouvoir.parametres_d100
	morceaux.append("touche=%s vs %s (seuil %s)" % [params.stat_attaque, params.stat_defense, params.seuil_touche])
	morceaux.append("dégâts=%s+%s ×%s" % [params.stat_degats, params.modificateur_degats, params.facteur_degats])
	morceaux.append("élément=%s" % GameConstants.get_nom_type_degats(params.element))
	if not pouvoir.statut_inflige.is_empty():
		morceaux.append("état=%s" % pouvoir.statut_inflige)
	var leve := pouvoir.get_statuts_soignes()
	if not leve.is_empty():
		morceaux.append("soigne=%s" % ", ".join(leve))
	if not pouvoir.effets.is_empty():
		morceaux.append("effets=%d" % pouvoir.effets.size())
	return ", ".join(morceaux)


## Le nom lisible d'un coût, pour le rapport d'import.
static func _nom_cout(cout: GameConstants.AbilityCost) -> String:
	match cout:
		GameConstants.AbilityCost.MP: return "MP (TP)"
		GameConstants.AbilityCost.SP: return "SP"
		GameConstants.AbilityCost.SLOT: return "emplacement"
		GameConstants.AbilityCost.ATWILL: return "gratuit"
		GameConstants.AbilityCost.ENCOUNTER: return "par rencontre"
		GameConstants.AbilityCost.DAILY: return "par jour"
		_: return "aucun"


## ==============================================================================
## OUTILS
## ==============================================================================

## Une abréviation du classeur (« Att », « Mag », « Nul ») → la clé de statistique du moteur.
## « Nul » donne la chaîne vide, qui est la valeur attendue pour « aucun apport ».
static func _stat(valeur: String) -> String:
	return STATS.get(valeur, "")


static func _element(valeur: String, notes: PackedStringArray, recenses: Dictionary) -> GameConstants.TypeDegats:
	if not ELEMENTS.has(valeur):
		notes.append("élément inconnu du moteur : « %s » (dégâts laissés sans élément)" % valeur)
		return GameConstants.TypeDegats.AUCUN
	return ELEMENTS[valeur]


## Un nombre du classeur en expression de dés (DiceUtils lit « 64 » comme la constante 64).
static func _nombre(valeur: String) -> String:
	var propre := valeur.replace(",", ".").strip_edges()
	if propre.is_empty():
		return "0"
	return propre


static func _reel(valeur: String, defaut: float) -> float:
	var propre := valeur.replace(",", ".").strip_edges()
	if propre.is_empty():
		return defaut
	return float(propre)


static func _recenser(recenses: Dictionary, colonne: String, valeur: String) -> void:
	if valeur.is_empty():
		return
	if not recenses.has(colonne):
		recenses[colonne] = {}
	var vus: Dictionary = recenses[colonne]
	vus[valeur] = true


## Retrouve une ressource par son NOM DE FICHIER, où qu'elle soit rangée sous `racine` : le
## catalogue se range en sous-dossiers par système (« d100_ps4 », « d20_custom »), et ce
## rangement ne doit jamais casser un import ni un test.
static func trouver(nom_fichier: String, racine: String = "res://Resources/Powers") -> String:
	var direct := "%s/%s" % [racine, nom_fichier]
	if ResourceLoader.exists(direct):
		return direct
	for sous_dossier in DirAccess.get_directories_at(racine):
		var trouve := trouver(nom_fichier, "%s/%s" % [racine, sous_dossier])
		if not trouve.is_empty():
			return trouve
	return ""


## Identifiant de fichier : minuscules, sans accent, espaces en souligné.
static func _slug(nom: String) -> String:
	var propre := nom.strip_edges().to_lower()
	propre = propre.replace("é", "e").replace("è", "e").replace("ê", "e") \
		.replace("à", "a").replace("ô", "o").replace("î", "i").replace("û", "u") \
		.replace("ç", "c").replace("'", "").replace("’", "")
	var sortie := ""
	for caractere in propre:
		if caractere >= "a" and caractere <= "z" or caractere >= "0" and caractere <= "9":
			sortie += caractere
		elif caractere in [" ", "-", "_", "/", "(", ")"]:
			sortie += "_"
	while sortie.contains("__"):
		sortie = sortie.replace("__", "_")
	return sortie.strip_edges().lstrip("_").rstrip("_")
