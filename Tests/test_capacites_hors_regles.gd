extends Node

## LES CAPACITÉS HORS RÈGLES (`FicheCapacite.unused_placeholder`) : ce que le moteur ne sait pas
## encore jouer est ÉCRIT sur la fiche — pour mémoire, et pour que le rapport d'import le nomme —
## mais il ne se lance jamais.
##
## Un SEUL verrou, `FicheEntite.peut_lancer()`, les écarte du menu de magie, de la liste des
## capacités utilisables, des attaques de base et de l'IA. C'est ce que ce fichier mesure : sur le
## moteur, puis sur les catalogues importés (les traits des monstres de 5e, les sorts muets).

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
	# ⚠️⚠️ CHAQUE ESSAI REPART DU SYSTÈME DU PROJET (24 déc. 2026) : un fichier qui pose un autre système
	# et se fait interrompre par une assertion ne le rend JAMAIS, et tous les fichiers suivants héritent du sien
	# (mesuré : test_fatigue passe 8/8 seul et tombait 7 fois dans la suite).
	GameState.systeme_de_regles = GameConstants.SYSTEME_DE_REGLES
	print("--- %s ---" % nom_test)


func _fin(nom_test: String) -> void:
	if echecs.is_empty():
		print("OK : ", nom_test)
		return
	for message in echecs:
		push_error("%s -> %s" % [nom_test, message])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec" % [nom_test, echecs.size()])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(valeur: Variant, attendu: Variant, message: String) -> void:
	if valeur != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(valeur)])


## Une capacité ACTIF à volonté : le cas le plus simple, celui qui se lancerait sans le drapeau.
func _capacite(nom: String, hors_regles: bool, attaque_de_base: bool = false) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = nom
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.unused_placeholder = hors_regles
	cap.basic_attack = attaque_de_base
	return cap


## ⚠️⚠️ LES FICHES DE 5e VIVENT DANS DEUX DOSSIERS, ET C'EST L'AUTEUR QUI LES RÉPARTIT : l'import
## écrit dans `d20_custom`, et toute fiche qu'il RETOUCHE À LA MAIN — câbler le sprite d'un monstre,
## c'est la retoucher — part dans `d20_edited` pour survivre à un ré-import. Un test qui ne lit qu'un
## dossier ne voit plus que la moitié du catalogue et croit à un import raté.
const DOSSIERS_DES_MONSTRES_5E: Array[String] = [
	"res://Resources/Monsters/d20_custom",
	"res://Resources/Monsters/d20_edited",
]


func _fichiers(dossier: String) -> PackedStringArray:
	var trouve := PackedStringArray()
	var d := DirAccess.open(dossier)
	if d == null:
		return trouve
	for f in d.get_files():
		if f.ends_with(".tres"):
			trouve.append("%s/%s" % [dossier, f])
	return trouve


## Les fiches de 5e des deux dossiers (voir DOSSIERS_DES_MONSTRES_5E).
func _fichiers_des_monstres_5e() -> PackedStringArray:
	var trouve := PackedStringArray()
	for dossier in DOSSIERS_DES_MONSTRES_5E:
		trouve.append_array(_fichiers(dossier))
	return trouve


## ⚠️⚠️ LES SORTS DE 5e VIVENT EUX AUSSI DANS DEUX DOSSIERS, et c'est le même partage que pour les
## monstres : l'import écrit dans `d20_custom`, et tout sort RETOUCHÉ À LA MAIN — rendu jouable,
## corrigé — part dans `d20_edited` pour survivre à un ré-import. Un test qui ne lirait qu'un dossier
## ne verrait plus que la moitié du catalogue des sorts et croirait à un import raté.
const DOSSIERS_DES_SORTS_5E: Array[String] = [
	"res://Resources/Spells/d20_custom",
	"res://Resources/Spells/d20_edited",
]


## Les sorts de 5e des deux dossiers (voir DOSSIERS_DES_SORTS_5E).
func _fichiers_des_sorts_5e() -> PackedStringArray:
	var trouve := PackedStringArray()
	for dossier in DOSSIERS_DES_SORTS_5E:
		trouve.append_array(_fichiers(dossier))
	return trouve


## ==============================================================================
## 1. LE VERROU
## ==============================================================================

func test_le_verrou_du_moteur() -> void:
	_debut("Une capacité hors règles est connue, mais ne se lance jamais")

	var perso := FicheEntite.new()
	perso.nom = "Témoin"
	var muette := _capacite("Prestidigitation", true)
	var vivante := _capacite("Boule de feu", false)
	perso.capacites_innées.append(muette)
	perso.capacites_innées.append(vivante)

	# …elle est CONNUE : la fiche doit pouvoir la montrer, c'est tout l'intérêt de la garder.
	_verifier(perso.get_capacites_connues().has(muette), "La capacité hors règles est connue de la fiche")
	# …mais elle ne se lance pas, et le témoin dit que c'est bien le drapeau qui décide.
	_verifier(not perso.peut_lancer(muette), "Elle ne se lance pas")
	_verifier(perso.peut_lancer(vivante), "Une capacité ordinaire, elle, se lance")
	_verifier(not perso.get_capacites_utilisables().has(muette), "Elle n'est pas dans les capacités utilisables")
	_verifier(perso.get_capacites_utilisables().has(vivante), "…où la capacité ordinaire est, elle")
	_egal(perso.get_cout_texte(muette), "hors règles", "Son coût se dit « hors règles », il ne se paie pas")
	_egal(
		perso.get_cout_texte(vivante), "à volonté",
		"…tandis qu'une capacité ordinaire garde son coût"
	)

	# ⭐ LE PIÈGE À NE PAS TOMBER DEDANS : une capacité hors règles marquée « attaque de base » ne
	# doit PAS être choisie pour une salve — le drapeau des attaques de base passe par `peut_lancer`.
	var monstre := FicheEntite.new()
	monstre.nom = "Traître"
	monstre.capacites_innées.append(_capacite("Trait gardé", true, true))
	_egal(monstre.get_attaques_de_base().size(), 0, "Une attaque de base hors règles n'est jamais choisie")
	_egal(monstre.get_attaque_de_base(0), null, "…et il ne reste rien à frapper avec")

	_fin("Une capacité hors règles est connue, mais ne se lance jamais")


## ==============================================================================
## 2. LES CATALOGUES IMPORTÉS
## ==============================================================================

func test_les_traits_des_monstres_de_5e() -> void:
	_debut("Les traits des monstres de 5e sont hors règles, leurs sorts ne le sont pas")

	var fichiers := _fichiers_des_monstres_5e()
	_verifier(fichiers.size() > 100, "Le catalogue des monstres de 5e est là (%d)" % fichiers.size())

	var avec_trait := 0
	var traits_hors_regles := 0
	var sorts_vivants := 0
	var hors_regles_utilisables := 0
	for chemin in fichiers:
		var monstre: FicheEntite = load(chemin)
		if monstre == null:
			continue
		var a_un_trait := false
		for cap in monstre.get_capacites_connues():
			if cap == null:
				continue
			if cap.unused_placeholder:
				a_un_trait = true
				traits_hors_regles += 1
				# Le verrou : aucune capacité hors règles ne doit être utilisable, sur AUCUNE fiche.
				if monstre.get_capacites_utilisables().has(cap):
					hors_regles_utilisables += 1
			elif cap.categorie == "Sort" and monstre.peut_lancer(cap):
				sorts_vivants += 1
		if a_un_trait:
			avec_trait += 1

	print("  %d monstre(s), %d trait(s) hors règles, %d sort(s) réellement lançable(s)" % [
		fichiers.size(), traits_hors_regles, sorts_vivants
	])
	_verifier(traits_hors_regles > 0, "Les traits de 5e sont écrits en hors règles")
	_verifier(avec_trait > 50, "La plupart des monstres en portent (%d fiches)" % avec_trait)
	_egal(hors_regles_utilisables, 0, "Aucune capacité hors règles n'est utilisable")
	_verifier(sorts_vivants > 0, "Des sorts de monstre sont de vraies capacités lançables")

	_fin("Les traits des monstres de 5e sont hors règles, leurs sorts ne le sont pas")


## ⭐ 5e ne donne AUCUN emplacement à un lanceur inné : ce qu'il sait de sa fréquence est écrit dans
## le TEXTE de son trait (« At will: … », « 3/day each: … »), parfois même en PUCE. Sans cette
## lecture, ses sorts resteraient attachés à sa fiche et jamais payables — attachés pour rien.
func test_les_sorts_innes_se_paient() -> void:
	_debut("Un sort de monstre se paie : par un emplacement, ou par la fréquence de son trait")

	# Le lanceur inné : sa fréquence est sa seule paie.
	var barghest := _monstre("barghest")
	var porte := _capacite_de(barghest, "Dimension Door")
	_verifier(porte != null, "Le barghest porte « Dimension Door »")
	if porte != null:
		_egal(barghest.get_cout_effectif(porte), GameConstants.AbilityCost.DAILY,
			"Sa fréquence (« • 1/day each ») prend le pas sur le coût du catalogue")
		_verifier(barghest.peut_lancer(porte), "…et il peut donc la lancer")

	# Le lanceur à emplacements : rien ne change pour lui.
	var acolyte := _monstre("acolyte")
	_egal(acolyte.spell_slots_max[0], 3, "L'acolyte garde ses emplacements de son <slots>")
	var flamme := _capacite_de(acolyte, "Sacred Flame")
	_verifier(flamme != null and acolyte.peut_lancer(flamme),
		"Son tour de magie se lance, sans emplacement")

	# La table écrite EN PROSE (« • 1st Level (4 slots): … ») vaut un <slots> absent.
	var shaman := _monstre("lizardfolk_shaman")
	_egal(shaman.spell_slots_max.slice(0, 3), [4, 3, 2] as Array[int],
		"Le chaman lit ses emplacements dans le texte de son trait")
	var chaleur := _capacite_de(shaman, "Heat Metal")
	_verifier(chaleur != null and shaman.peut_lancer(chaleur),
		"…et un sort de niveau 2 se paie d'un de ses emplacements")

	# ⚠️ LE VERROU GLOBAL : un sort jouable attaché à un monstre qui ne peut PAS le payer est une
	# perte silencieuse. Il n'en reste que les listes de COVEN — trois guenaudes réunies, un état de
	# groupe que le moteur n'a pas —, et ce nombre ne doit pas remonter.
	var bloques: Array[String] = []
	var muets := 0
	for chemin in _fichiers_des_monstres_5e():
		var monstre: FicheEntite = load(chemin)
		if monstre == null:
			continue
		var payables := 0
		var impayables := 0
		for cap in monstre.get_capacites_connues():
			if cap == null or cap.categorie != "Sort" or cap.unused_placeholder:
				continue
			if monstre.peut_lancer(cap):
				payables += 1
			else:
				impayables += 1
		muets += payables
		if payables == 0 and impayables > 0:
			bloques.append(monstre.nom)

	print("  %d sort(s) de monstre payable(s), %d monstre(s) dont aucun ne l'est" % [
		muets, bloques.size()
	])
	_verifier(muets > 400, "La plupart des sorts attachés se paient vraiment (%d)" % muets)
	_verifier(bloques.size() <= 6, "Presque aucun monstre n'a de sort impayable (%s)" % str(bloques))

	_fin("Un sort de monstre se paie : par un emplacement, ou par la fréquence de son trait")


## Une fiche de 5e PAR SON IDENTIFIANT, où que l'auteur l'ait rangée. ⚠️ Un identifiant absent est
## SIGNALÉ : sans cela, un déplacement de fichier rendrait `null` et le test tomberait plus loin sur
## un « cannot index null », qui ne dit rien de la vraie cause.
func _monstre(identifiant: String) -> FicheEntite:
	for dossier in DOSSIERS_DES_MONSTRES_5E:
		var chemin := "%s/%s.tres" % [dossier, identifiant]
		if FileAccess.file_exists(chemin):
			return load(chemin)
	_verifier(false, "Fiche absente : %s dans %s" % [identifiant, str(DOSSIERS_DES_MONSTRES_5E)])
	return null


func _capacite_de(monstre: FicheEntite, nom: String) -> FicheCapacite:
	for capacite in monstre.get_capacites_connues():
		if capacite != null and capacite.nom == nom:
			return capacite
	return null


func test_les_sorts_muets_du_catalogue() -> void:
	_debut("Un sort que le moteur ne sait pas jouer est marqué hors règles")

	var fichiers := _fichiers_des_sorts_5e()
	_verifier(fichiers.size() > 300, "Le catalogue des sorts de 5e est là (%d)" % fichiers.size())

	var muets := 0
	var vivants := 0
	var fautifs := 0
	for chemin in fichiers:
		var sort: FicheCapacite = load(chemin)
		if sort == null:
			continue
		# ⭐ LA RÈGLE EST UNE ÉQUIVALENCE : hors règles ⟺ aucune mécanique lisible (ni effet, ni
		# état, ni délivrance, ni voyage). Un sort marqué hors règles qui porterait un effet serait
		# une perte — on le mesure plutôt que de le supposer.
		#
		# ⭐⭐⚠️ RÉPARÉ LE 24 DÉC. 2026 — L'ESSAI REGARDAIT AU MAUVAIS ENDROIT. Il ne lisait que `effets`, les
		# effets de BASE. Or une capacité déclare aussi ce qui s'ensuit quand elle TOUCHE et quand elle RATE
		# (`effets_hit` / `effets_miss`), et c'est `FicheCapacite.get_effets_pour(a_touche)` — le point de
		# lecture unique du moteur — qui les réunit. « Flèche acide de Melf » n'a aucun effet de base : l'essai
		# la déclarait donc muette alors qu'elle porte DEUX effets en cas de touche et UN en cas de raté, et que
		# le moteur la joue très bien. L'auteur avait raison de dire « elle a bien des effets » : ce n'était pas
		# la donnée qui était fausse, c'était l'essai qui ne lisait pas la bonne source.
		# ⚠️ LA LIGNE QUI LISAIT LE CHAMP D'ÉTAT DE LA FICHE A ÉTÉ RETIRÉE LE 5 janv. 2027 : ce champ n'existe plus,
		# et un état vit désormais DANS L'EFFET qui le porte — les deux lectures ci-dessus le voient donc.
		var sans_mecanique: bool = sort.get_effets_pour(true).is_empty() \
			and sort.get_effets_pour(false).is_empty() \
			and sort.get_statuts_soignes().is_empty() \
			and sort.teleportation == GameConstants.Teleportation.AUCUNE
		if sort.unused_placeholder:
			muets += 1
		else:
			vivants += 1
		if sort.unused_placeholder != sans_mecanique:
			fautifs += 1

	print("  %d sort(s) : %d hors règles, %d jouables" % [fichiers.size(), muets, vivants])
	_verifier(muets > 0, "Des sorts sans mécanique traduisible sont marqués")
	_verifier(vivants > 0, "…et la grande majorité reste jouable")
	_egal(fautifs, 0, "Le drapeau colle exactement à ce que le moteur sait jouer")

	_fin("Un sort que le moteur ne sait pas jouer est marqué hors règles")
