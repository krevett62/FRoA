extends RefCounted

## IMPORT DES SORTS DU COMPENDIUM D&D 5e (d20).
##
## Lit `Docs/XML/DD5_Spell.xml` (408 sorts) et écrit une `FicheCapacite` par sort dans
## `res://Resources/Spells/d20_custom/`. Même architecture que les imports des monstres et des
## objets : manifeste, protection de ce qui n'est pas au manifeste, rapport `{ecrits, proteges,
## notes, erreurs, recenses}`, relançable.
##
## ⚠️ CE QUE CET IMPORT NE DÉCIDE PAS — il le RECENSE, il ne le devine pas :
##
##  • les CLASSES du sort : 5e en donne une LISTE avec des sous-classes (« Cleric (Light), Sorcerer,
##    Warlock (Fiend), Wizard… »), `FicheCapacite.classe` n'en a qu'UNE → `ALL` + la liste au rapport ;
##  • les CONDITIONS (« be paralyzed », « frightened ») : le vocabulaire des statuts n'est pas figé ;
##  • le « +SPELL » de `1d8+SPELL` (Soins : « + your spellcasting ability modifier ») : le sort ne
##    sait pas QUI le lance (le Clerc lance au Mental, le Magicien à l'Intelligence) → `stat_effet`
##    reste NONE et la note le dit ;
##  • la sauvegarde elle-même : le sort DIT qu'il y en a une (on pose `no_attack`), mais
##    `EffetCapacite.sauvegarde` et `si_reussite` restent à leurs défauts, qui veulent dire « aucune
##    règle » — jamais un demi-dégât inventé ;
##  • l'école, l'incantation, les composantes et la portée n'ont AUCUN champ : ils vont dans
##    l'en-tête de la description, où le joueur les lira ;
##  • la cible d'un sort de dégâts (une créature ou une zone) : seule la CIBLE DE SOIN se lit
##    (« regains… hit points » → un allié), le reste garde le défaut du moteur et part au rapport.
##
## CE QU'IL ÉCRIT : l'identité, le coût (l'emplacement du niveau du sort — ou à volonté pour un tour
## de magie, qui n'en dépense aucun), le système, la description, les DÉS du `<roll>` dans un effet
## de dégâts ou de soins dont le TYPE se lit dans le texte, le surclassement (« At Higher Levels: …
## the damage increases by 1d6 for each slot level above 3rd » → `slot_scaling = 1`,
## `slot_strength = "1d6"`, la forme écrite dans `EffetCapacite`), la durée et la cible du soin
## (un sort qui rend des points de vie se lance au camp : `sort_de_camp`).

const CHEMIN_XML := "res://Docs/XML/DD5_Spell.xml"
const DOSSIER_SORTIE := "res://Resources/Spells/d20_custom"
const FICHIER_MANIFESTE := "res://Docs/XML/sorts_5e_importes.txt"

## ⭐ La table des mots de dégâts (« fire » → FEU, « piercing » → PERFORANT…) vit dans l'import des
## monstres, qui l'a mesurée sur les 1 492 attaques du compendium : une seule source, la même
## réponse pour un monstre et pour un sort.
const OUTIL_MONSTRES := preload("res://Outils/monstres_5e_vers_tres.gd")

## Les mots qui disent qu'un sort SOIGNE (et donc qu'il vise un allié et non un ennemi).
const MOTS_SOIN := ["regains", "regain", "hit points", "temporary hit points", "restores"]

## La phrase de surclassement du compendium, et ce qu'elle donne : « the damage increases by 1d6 for
## each slot level above 3rd » → un palier par niveau d'emplacement AU-DESSUS du niveau du sort.
const MOTIF_SURCLASSEMENT := "increases by ([0-9]+d[0-9]+(?:\\s*\\+\\s*[0-9]+)?) for each slot level"


## ⭐⭐ LES PORTÉES ET LES ZONES : LA RÈGLE DE L'AUTEUR, et elle est MESURÉE, pas inventée (18 déc.
## 2026). Elle a été lue sur les douze sorts qu'il avait réglés à la main, où les deux échelles se
## lisent noir sur blanc :
##   • UNE ZONE : 5 pieds = 1 case. « Self (60-foot cone) » → cône de 12, « 30-foot radius » → 6,
##     « 5-foot cube » → 1. Douze exemples, jamais démentis.
##   • UNE PORTÉE : 10 pieds = 1 case. Fire Bolt et Magic Missile, tous deux à 120 pieds, portent
##     12 cases sur leurs fiches.
## ⚠️ AVANT, CES CHAMPS N'ÉTAIENT PAS ÉCRITS DU TOUT (« la portée n'a aucun champ », disait l'en-tête
## de ce fichier) : la portée partait dans la description et les 687 sorts attachés aux monstres
## retombaient sur le repli du moteur — 3 cases, la valeur par défaut de `portee`. Un sort de contact
## portait donc « distance » en combat classique et atteignait n'importe qui.
const PIEDS_PAR_CASE_DE_ZONE: int = 5
const PIEDS_PAR_CASE_DE_PORTEE: int = 10
## La TAILLE d'une zone se lit dans le texte du sort (« a 30-foot radius », « a 15-foot cone »), et sa
## FORME dit comment elle se pose sur le plateau (voir FormeDeZone, et les tests des formes de zone) :
## un RAYON ou une SPHÈRE s'étale autour d'une case visée, un CUBE ou un CARRÉ autour du lanceur.
const MOTIF_ZONE := "(\\d+)-foot(?:-radius)?\\s+(radius|cone|line|cube|cylinder|sphere|square)"
const FORME_DES_ZONES: Dictionary = {
	"cone": GameConstants.FormeDeZone.CONE,
	"line": GameConstants.FormeDeZone.LINE,
	"cube": GameConstants.FormeDeZone.BURST,
	"square": GameConstants.FormeDeZone.BURST,
	"radius": GameConstants.FormeDeZone.EXPLOSION,
	"sphere": GameConstants.FormeDeZone.EXPLOSION,
	"cylinder": GameConstants.FormeDeZone.EXPLOSION,
}
## Les huit sorts dont le texte annonce DEUX zones et où la première n'est pas la bonne (« 30-foot
## radius » cité pour la lumière dans Investiture of Flame, par exemple) : la zone retenue est écrite
## ici à la main, forme et taille déjà en cases.
const ZONES_A_LA_MAIN: Dictionary = {
	"Fabricate": [GameConstants.FormeDeZone.BURST, 2],
	"Faerie Fire": [GameConstants.FormeDeZone.BURST, 4],
	"Guards and Wards": [GameConstants.FormeDeZone.BURST, 2],
	"Holy Aura": [GameConstants.FormeDeZone.EXPLOSION, 6],
	"Pyrotechnics": [GameConstants.FormeDeZone.EXPLOSION, 1],
	"Investiture of Ice": [GameConstants.FormeDeZone.CONE, 3],
	"Sunbeam": [GameConstants.FormeDeZone.LINE, 12],
	"Web": [GameConstants.FormeDeZone.BURST, 4],
}
## « À vue », « illimité », « 1 mille » : toute la table. Ces sorts ne visent pas une case précise, et
## 99 cases valent mieux que le repli de 3 qui les rendrait inutilisables au plateau.
const CASES_DE_TOUTE_LA_TABLE: int = 99


## Importe tout le compendium. Renvoie un compte rendu :
## { "ecrits": PackedStringArray, "proteges": PackedStringArray, "notes": PackedStringArray,
##   "erreurs": PackedStringArray, "recenses": Dictionary }
static func importer() -> Dictionary:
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

	for corps in _tous(texte, "spell"):
		var nom := _champ(corps, "name")
		if nom.is_empty():
			erreurs.append("Un bloc <spell> sans nom est ignoré")
			continue
		var identifiant := _slug(nom)
		var chemin := "%s/%s.tres" % [DOSSIER_SORTIE, identifiant]
		# ⚠️ Un fichier présent mais absent du manifeste a été écrit À LA MAIN : on n'y touche pas.
		if FileAccess.file_exists(chemin) and not connus.has(identifiant):
			proteges.append(identifiant)
			continue

		var sort := _fabriquer(corps, nom, identifiant, notes, erreurs, recenses)
		var resultat := ResourceSaver.save(sort, chemin)
		if resultat != OK:
			erreurs.append("Échec d'écriture pour %s (%d)" % [nom, resultat])
			continue
		ecrits.append(identifiant)

	_ecrire_manifeste(_manifeste_complet(ecrits, connus))
	return _rapport(ecrits, proteges, notes, erreurs, recenses)


## ==============================================================================
## FABRICATION D'UN SORT
## ==============================================================================

static func _fabriquer(corps: String, nom: String, identifiant: String,
		notes: PackedStringArray, erreurs: PackedStringArray, recenses: Dictionary) -> FicheCapacite:
	var sort := FicheCapacite.new()
	sort.id = identifiant
	sort.nom = nom
	sort.categorie = "Sort"
	sort.type = GameConstants.TypeCapacite.ACTIF
	# ⚠️ Le système S'ÉCRIT : c'est le catalogue de 5e. Un sort d100 ne se mélange jamais à lui.
	sort.systeme = GameConstants.SystemeRegles.D20

	var niveau := maxi(0, int(float(_champ(corps, "level"))))
	if niveau <= 0:
		# Un tour de magie ne dépense AUCUN emplacement : c'est sa définition en 5e.
		sort.cost = GameConstants.AbilityCost.ATWILL
		sort.niveau_slot = 0
	else:
		sort.cost = GameConstants.AbilityCost.SLOT
		sort.niveau_slot = niveau
	_recenser(recenses, "niveau du sort", str(niveau))

	# --- L'en-tête : ce qui n'a aucun champ, écrit pour le joueur -----------------
	var ecole := _champ(corps, "school")
	if not ecole.is_empty():
		_recenser(recenses, "école", ecole)
	var entete := PackedStringArray()
	if not ecole.is_empty():
		entete.append("École : %s" % ecole)
	var incantation := _champ(corps, "time")
	if not incantation.is_empty():
		entete.append("Incantation : %s" % incantation)
	var portee_xml := _champ(corps, "range")
	if not portee_xml.is_empty():
		entete.append("Portée : %s" % portee_xml)
	# ⭐ Les QUATRE champs de portée et de zone (voir PIEDS_PAR_CASE_DE_ZONE) : ils se lisent ici, une
	# fois pour toutes, et non dans la description seule.
	_portee_et_zone(sort, portee_xml, _texte(corps), nom, recenses)
	var duree_xml := _champ(corps, "duration")
	if not duree_xml.is_empty():
		entete.append("Durée : %s" % duree_xml)
	var composantes := _champ(corps, "components")
	if not composantes.is_empty():
		entete.append("Composantes : %s" % composantes)
	sort.description = "   —   ".join(entete)
	var texte_sort := _texte(corps)
	if not texte_sort.is_empty():
		sort.description += "\n\n" + texte_sort

	# --- Ce qui n'a pas de champ, recensé ----------------------------------------
	var classes := _champ(corps, "classes")
	if not classes.is_empty():
		_recenser(recenses, "classes (liste de 5e)", classes)
		notes.append("%s : classes « %s » — le moteur n'a qu'UNE classe par capacité"
			% [nom, classes])
	if not _champ(corps, "ritual").is_empty():
		_recenser(recenses, "rituel", nom)
		notes.append("%s : rituel (aucun champ)" % nom)
	# ⚠️ « Concentration » n'est pas une durée pour le moteur : la durée en dessous l'est.
	if duree_xml.to_lower().contains("concentration"):
		_recenser(recenses, "concentration", nom)

	# --- Les dés, et ce qu'ils font ----------------------------------------------
	_effets_du_sort(sort, corps, nom, notes, recenses)

	# --- La durée : elle appartient à l'EFFET, pas à la capacité ------------------
	_duree_du_texte(sort, duree_xml, nom, notes, recenses)

	# --- Le surclassement, écrit en PROSE dans le texte --------------------------
	_surclassement(sort, texte_sort, nom, notes, recenses)

	# --- La sauvegarde : le sort la DIT, le moteur ne la reçoit pas encore --------
	if texte_sort.to_lower().contains("saving throw"):
		sort.no_attack = true
		_recenser(recenses, "sort à sauvegarde (no_attack posé)", nom)
	else:
		_recenser(recenses, "sort sans sauvegarde", nom)
	# ⭐ UN SORT QUE LE MOTEUR NE SAIT PAS ENCORE JOUER EST MARQUÉ HORS RÈGLES (voir
	# FicheCapacite.unused_placeholder) : aucun effet n'a pu être lu, et il ne porte ni état, ni
	# délivrance, ni voyage. C'est le cas des dés écrits dans la PROSE (Brisure, Absorption des
	# éléments…), et de tous les sorts qui ne font rien de chiffrable — « Prestidigitation »,
	# « Light », « Mage Armor ». Ils restent au catalogue, la fiche d'un monstre peut les MONTRER,
	# mais ils ne se lancent pas et l'IA ne les voit pas : un moteur ne fait pas semblant.
	if sort.effets.is_empty() and sort.get_etat_pose().is_empty() \
			and sort.get_statuts_soignes().is_empty() \
			and sort.teleportation == GameConstants.Teleportation.AUCUNE:
		sort.unused_placeholder = true
		_recenser(recenses, "sort hors règles (aucune mécanique traduisible)", nom)
	return sort
## points de vie. Le TYPE se lit avec la table des monstres ; sans type reconnu, l'effet est recensé
## et le sort n'en reçoit pas — mieux vaut aucun effet qu'un effet du mauvais élément.
static func _effets_du_sort(sort: FicheCapacite, corps: String, nom: String,
		notes: PackedStringArray, recenses: Dictionary) -> void:
	var formules := _tous(corps, "roll")
	if formules.is_empty():
		# ⚠️ Certains sorts (Brisure, Absorption des éléments) écrivent leurs dés dans la PROSE et
		# laissent `<roll>` vide : ils n'auront pas d'effet, mais le rapport doit les nommer — un
		# sort muet sur lui-même est un sort qu'on croit traduit.
		if _texte(corps).to_lower().contains("damage"):
			_recenser(recenses, "dé écrit dans le texte, pas dans <roll>", nom)
			notes.append("%s : aucun <roll> dans le compendium ; les dés sont dans le texte" % nom)
		return
	var texte := _texte(corps).to_lower()
	var degats: bool = texte.contains("damage")
	var soigne: bool = false
	for mot in MOTS_SOIN:
		if texte.contains(mot):
			soigne = true
	for formule in formules:
		var propre := _sans_mot_de_caracteristique(formule)
		if propre.is_empty():
			_recenser(recenses, "dé hors d'une formule simple", formule)
			notes.append("%s : dé « %s » laissé au texte (mot dans la formule)" % [nom, formule])
			continue
		if propre.contains("d20"):
			# Un d20 est un dé de TOUCHE — « 1d20+SPELL+PROF », l'attaque du sort — jamais un dé
			# de dégâts : aucune attaque du compendium ne fait 1d20 de dégâts.
			_recenser(recenses, "dé de touche, pas de dégâts", nom)
			continue
		if not propre.contains("d"):
			# Un « +5 » n'est pas un dé : c'est un bonus, sans champ dans un effet de sort.
			_recenser(recenses, "dé qui n'est pas un dé", propre)
			continue
		var effet := EffetCapacite.new()
		# ⚠️ NONE : le sort ne sait pas quelle caractéristique l'alimente (voir l'en-tête).
		effet.stat_effet = GameConstants.Abilities.NONE
		effet.formule = propre
		if soigne and not degats:
			effet.type = GameConstants.Effect.HEAL
			effet.cible_stat = GameConstants.EffectTarget.HP
			effet.type_degats = GameConstants.TypeDegats.MAGIQUE
			sort.cible = GameConstants.Target.ALLY
			sort.effets.append(effet)
			# Un sort qui rend des points de vie se lance hors des combats : c'est ce qui alimente
			# la liste des sorts de camp de la fiche.
			sort.sort_de_camp = true
			_recenser(recenses, "sort de soin", nom)
			continue
		# ⭐ Le mot qui précède « damage » est comparé à la table MESURÉE de l'import des monstres
		# (1 492 attaques) : on ne devine pas un type, et on n'accepte pas non plus le défaut de
		# cette fonction, qui rendrait « contondant » pour un type simplement inconnu.
		var mot := _mot_avant_damage(texte)
		if not degats or mot.is_empty():
			_recenser(recenses, "dé sans type de dégâts lisible", nom)
			notes.append("%s : dé « %s » sans type de dégâts lisible (%s)"
				% [nom, propre, "aucun mot reconnu" if mot.is_empty() else mot])
			continue
		var type_degat: GameConstants.TypeDegats = OUTIL_MONSTRES.TYPES_DEGATS[mot]
		effet.type = GameConstants.Effect.DAMAGE
		effet.type_degats = type_degat
		sort.effets.append(effet)
		_recenser(recenses, "sort de dégâts", nom)


## « 1d8+SPELL » (Soins : « + your spellcasting ability modifier ») : le mot n'est pas un dé, et le
## sort ne sait pas quelle caractéristique l'alimente (le Clerc lance au Mental, le Magicien à
## l'Intelligence). On garde ce qui EST un dé — le soin aura lieu — et le rapport dit ce qui manque.
## Une formule dont il ne reste rien rend une chaîne vide : l'effet n'est pas écrit.
static func _sans_mot_de_caracteristique(formule: String) -> String:
	var propre := formule.strip_edges()
	if est_une_formule(propre):
		return propre
	var motif := RegEx.new()
	motif.compile("[+-]?\\s*[A-Z]+\\b")
	var sans_mot := motif.sub(propre, "", true).strip_edges()
	return sans_mot if est_une_formule(sans_mot) else ""


## Le type de dégâts d'un sort, lu dans son texte : le premier mot qui précède « damage » **et que
## la table des monstres connaît**. ⚠️ On ne prend PAS le premier « … damage » rencontré : un sort
## écrit parfois « it takes no damage » avant de dire ce qu'il inflige (« no » n'est pas un type).
static func _mot_avant_damage(texte: String) -> String:
	var motif := RegEx.new()
	motif.compile("([a-z]+)\\s+damage")
	for trouve in motif.search_all(texte.to_lower()):
		var mot := trouve.get_string(1)
		if OUTIL_MONSTRES.TYPES_DEGATS.has(mot):
			return mot
	return ""


## « At Higher Levels: the damage increases by 1d6 for each slot level above 3rd » → un palier par
## niveau d'emplacement AU-DESSUS de celui du sort. C'est la forme que `EffetCapacite.formule_effective`
## décrit mot pour mot (`slot_scaling = 1`, `slot_strength = "1d6"`).
## Les surclassements qui ne sont PAS une augmentation de dés (« one additional humanoid ») sont
## recensés : ils demandent une autre cible, pas une autre formule.
static func _surclassement(sort: FicheCapacite, texte: String, nom: String,
		notes: PackedStringArray, recenses: Dictionary) -> void:
	# ⚠️ On découpe à la main : `split("At Higher Levels", false, 1)` JETTE la partie vide quand le
	# texte COMMENCE par la phrase — et c'est ainsi que le compendium l'écrit souvent (la phrase est
	# un titre de paragraphe). La fonction sortait alors en silence, sans rien recenser.
	var debut := texte.find("At Higher Levels")
	if debut < 0:
		return
	var reste := texte.substr(debut + "At Higher Levels".length())
	var motif := RegEx.new()
	motif.compile(MOTIF_SURCLASSEMENT)
	var trouve := motif.search(reste)
	if trouve == null:
		_recenser(recenses, "surclassement sans dés", nom)
		notes.append("%s : « At Higher Levels » sans augmentation de dés" % nom)
		return
	if sort.effets.is_empty():
		_recenser(recenses, "surclassement sans effet", nom)
		notes.append("%s : « At Higher Levels » mais aucun effet à renforcer" % nom)
		return
	var force := trouve.get_string(1).replace(" ", "")
	for effet in sort.effets:
		effet.slot_scaling = 1
		effet.slot_strength = force
	_recenser(recenses, "surclassement en dés", force)


## La durée du compendium (« Instantaneous », « 1 minute », « Concentration, up to 1 hour »).
## ⚠️ Elle appartient à l'EFFET — `EffetCapacite.duree_type`, pas `FicheCapacite` — et se pose donc
## sur tous les effets du sort. Un sort qui n'en a AUCUN (Immobilisation de personne, dont l'effet
## serait un ÉTAT, et le vocabulaire des statuts n'est pas figé) ne peut pas la porter : elle est
## recensée au lieu d'être perdue en silence.
static func _duree_du_texte(sort: FicheCapacite, duree: String, nom: String,
		notes: PackedStringArray, recenses: Dictionary) -> void:
	var propre := duree.to_lower()
	var type := GameConstants.EffectDuration.INSTANT
	var tours := 0
	if propre.contains("instantaneous"):
		pass
	elif propre.contains("permanent") or propre.contains("until dispelled") \
			or propre.contains("special"):
		type = GameConstants.EffectDuration.PERMANENT
	elif propre.contains("hour"):
		type = GameConstants.EffectDuration.HOURS
		tours = maxi(1, _nombre_avant(propre, "hour"))
	elif propre.contains("minute"):
		# Le moteur n'a pas de durée en minutes : une minute vaut dix tours.
		type = GameConstants.EffectDuration.ROUNDS
		tours = maxi(1, _nombre_avant(propre, "minute") * 10)
	elif propre.contains("round"):
		type = GameConstants.EffectDuration.ROUNDS
		tours = maxi(1, _nombre_avant(propre, "round"))
	if sort.effets.is_empty():
		if type != GameConstants.EffectDuration.INSTANT:
			_recenser(recenses, "durée sans effet pour la porter", duree)
			notes.append("%s : durée « %s » sans effet pour la porter" % [nom, duree])
		return
	for effet in sort.effets:
		effet.duree_type = type
		effet.duree_tours = tours


## Le nombre qui précède un mot (« 10 minute » → 10), ou 1 si la durée s'écrit sans nombre.
static func _nombre_avant(texte: String, mot: String) -> int:
	var motif := RegEx.new()
	motif.compile("([0-9]+)\\s*" + mot)
	var trouve := motif.search(texte)
	return 1 if trouve == null else int(trouve.get_string(1))


## ==============================================================================
## LECTURE DU COMPENDIUM
## ==============================================================================

## ⚠️ Le motif REFUSE le « / » dans la balise ouvrante : le compendium sépare ses paragraphes par
## des `<text />` auto-fermées, qu'un motif plus large prendrait pour des ouvertures (chaque
## paragraphe commencerait alors par « <text> » et avalerait le suivant).
static func _champ(corps: String, balise: String) -> String:
	var motif := RegEx.new()
	motif.compile("(?s)<%s[^>/]*>(.*?)</%s>" % [balise, balise])
	var trouve := motif.search(corps)
	return "" if trouve == null else trouve.get_string(1).strip_edges()


static func _tous(corps: String, balise: String) -> PackedStringArray:
	var motif := RegEx.new()
	motif.compile("(?s)<%s[^>/]*>(.*?)</%s>" % [balise, balise])
	var trouves := PackedStringArray()
	for trouve in motif.search_all(corps):
		trouves.append(trouve.get_string(1).strip_edges())
	return trouves


## Les paragraphes du sort, sans les répétitions et sans la ligne de service du compendium.
static func _texte(corps: String) -> String:
	var paragraphes := PackedStringArray()
	for morceau in _tous(corps, "text"):
		var propre := morceau.strip_edges()
		if propre.is_empty() or propre.begins_with("Source:"):
			continue
		if not paragraphes.has(propre):
			paragraphes.append(propre)
	return "\n\n".join(paragraphes)


## Une formule que l'évaluateur du moteur saura lire : des chiffres, des « d », des signes, des
## espaces — et rien d'autre. ⚠️ Les PARENTHÈSES et les mots (« 1d8+SPELL ») sont refusés : une
## formule qu'il ne comprend pas ne ferait rien, en silence.
static func est_une_formule(texte: String) -> bool:
	var propre := texte.strip_edges()
	if propre.is_empty():
		return false
	var motif := RegEx.new()
	motif.compile("^[-+0-9d ]+$")
	if motif.search(propre) == null:
		return false
	motif.compile("[0-9]")
	return motif.search(propre) != null


## ==============================================================================
## LA PORTÉE ET LA ZONE D'UN SORT
## ==============================================================================

## Les quatre champs que l'import écrit désormais (voir PIEDS_PAR_CASE_DE_ZONE pour la règle, mesurée
## sur les douze sorts que l'auteur avait réglés à la main).
##
## ⚠️ LA BANDE `portee` EST CELLE DU MOTEUR : 1 = mêlée, 2 = allonge, 3 = distance. Un sort de contact
## laissé au DÉFAUT (3) atteignait donc n'importe qui en combat classique — c'est ce qui est réparé ici,
## exactement comme pour les attaques des monstres.
static func _portee_et_zone(sort: FicheCapacite, portee_xml: String, texte: String,
		nom: String, recenses: Dictionary) -> void:
	var bande := 3
	var cases := 0
	if portee_xml.begins_with("Self"):
		bande = 1
		_recenser(recenses, "portée : sur soi", nom)
	elif portee_xml == "Touch":
		bande = 1
		cases = 1
		_recenser(recenses, "portée : contact", nom)
	elif portee_xml.ends_with("feet"):
		var pieds := portee_xml.replace(" feet", "").to_int()
		bande = 2 if pieds <= 10 else 3
		cases = maxi(1, int(pieds / PIEDS_PAR_CASE_DE_PORTEE))
		_recenser(recenses, "portée en pieds", portee_xml)
	elif portee_xml in ["Sight", "Unlimited"] or portee_xml.contains("mile"):
		cases = CASES_DE_TOUTE_LA_TABLE
		_recenser(recenses, "portée : toute la table", portee_xml)
	else:
		# « Special », ou rien : on ne devine pas. La fiche garde la bande « distance » et le repli du
		# moteur s'en occupe — c'est recensé, jamais inventé.
		_recenser(recenses, "portée illisible (repli du moteur)", portee_xml)
	sort.portee = bande
	sort.range_squares = cases

	if ZONES_A_LA_MAIN.has(nom):
		sort.forme_de_zone = int(ZONES_A_LA_MAIN[nom][0])
		sort.taille_de_zone = int(ZONES_A_LA_MAIN[nom][1])
		_recenser(recenses, "zone écrite à la main", nom)
		return
	var motif := RegEx.create_from_string(MOTIF_ZONE)
	var trouve := motif.search(texte.replace("\n", " "))
	if trouve == null:
		# Aucune zone : le sort vise une créature, et c'est très bien ainsi.
		_recenser(recenses, "zone : aucune, sort sur une seule cible", nom)
		return
	var genre := trouve.get_string(2)
	if not FORME_DES_ZONES.has(genre):
		_recenser(recenses, "zone : forme inconnue", "%s (%s)" % [genre, nom])
		return
	sort.forme_de_zone = int(FORME_DES_ZONES[genre])
	sort.taille_de_zone = maxi(1, int(trouve.get_string(1).to_int() / PIEDS_PAR_CASE_DE_ZONE))
	_recenser(recenses, "zone %s" % genre, "%s pieds" % trouve.get_string(1))


## ==============================================================================
## LE MANIFESTE ET LES OUTILS
## ==============================================================================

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


static func _lire_manifeste() -> PackedStringArray:
	var connus := PackedStringArray()
	if not FileAccess.file_exists(FICHIER_MANIFESTE):
		return connus
	for ligne in FileAccess.get_file_as_string(FICHIER_MANIFESTE).split("\n"):
		var propre := ligne.strip_edges()
		if not propre.is_empty():
			connus.append(propre)
	return connus


## Le manifeste après un import : ce qui vient d'être écrit, plus ce qui existe encore sur le
## disque. Une fiche supprimée à la main est donc OUBLIÉE, et l'import ne la ressuscite pas.
static func _manifeste_complet(ecrits: PackedStringArray, connus: PackedStringArray) -> PackedStringArray:
	var complet := PackedStringArray()
	for identifiant in connus:
		if identifiant in ecrits:
			continue
		if FileAccess.file_exists("%s/%s.tres" % [DOSSIER_SORTIE, identifiant]):
			complet.append(identifiant)
	for identifiant in ecrits:
		if not complet.has(identifiant):
			complet.append(identifiant)
	return complet


static func _ecrire_manifeste(identifiants: PackedStringArray) -> void:
	var fichier := FileAccess.open(FICHIER_MANIFESTE, FileAccess.WRITE)
	if fichier == null:
		return
	fichier.store_string("\n".join(identifiants) + "\n")
	fichier.close()


static func _recenser(recenses: Dictionary, colonne: String, valeur: String) -> void:
	if valeur.is_empty():
		return
	if not recenses.has(colonne):
		recenses[colonne] = {}
	var vus: Dictionary = recenses[colonne]
	vus[valeur] = true


static func _rapport(ecrits: PackedStringArray, proteges: PackedStringArray,
		notes: PackedStringArray, erreurs: PackedStringArray, recenses: Dictionary) -> Dictionary:
	return {
		"ecrits": ecrits, "proteges": proteges, "notes": notes,
		"erreurs": erreurs, "recenses": recenses
	}
