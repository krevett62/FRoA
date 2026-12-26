extends Node

## Tests de la formule d'attaque à l'arme : le jet d'attaque ET les dégâts doivent
## suivre la caractéristique déclarée par l'objet (FicheItem.effet_ability), et les
## dés de dégâts doivent venir de FicheItem.effet_value.
##
## Astuce : les dés de test utilisent "1d1" (un dé à une face) pour être déterministes.

var echecs: Array[String] = []


## ==============================================================================
## OUTILS DE TEST
## ==============================================================================

func _debut(nom_test: String) -> void:
	echecs.clear()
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


## Personnage de test : bonus d'attaque 3, dégâts naturels déterministes (1d1+2 = 3)
func _creer_entite(force: int, dexterite: int) -> FicheEntite:
	var entite := FicheEntite.new()
	entite.nom = "Testeur"
	# ⚠️ Ces tests vérifient les RÈGLES du d20, pas les ÉDITIONS : la 3e édition est celle qui
	# n'ajoute AUCUN terme de niveau, donc les totaux attendus restent ceux du livre. Les trois
	# éditions ont leur propre fichier (Tests/test_editions_d20.gd).
	# ⭐⭐⭐⭐⭐ ET LA FICHE LE DIT ELLE-MÊME DEPUIS LE 5 JANV. 2027 (`terme_attaque = "0"`) : le terme d'attaque
	# n'est plus un calcul rangé dans `GameConstants`, c'est une DONNÉE portée par la classe et la fiche — et
	# une fiche muette suit sa CLASSE. Or celle-ci n'en déclare aucune, donc elle est lue comme un MONSTRE, et
	# la classe `Monstre` porte la maîtrise (« 2 + (niveau - 1) / 4 »). Sans le « 0 » ci-dessous, ces fiches
	# gagneraient +2 à l'attaque et tous les totaux du livre seraient faux de 2.
	entite.edition = GameConstants.EditionD20.EDITION_3
	entite.terme_attaque = "0"
	entite.force = force
	entite.dexterite = dexterite
	entite.bonus_attaque = 3
	entite.degats = "1d1+2"
	entite.portee = 1
	return entite


## Un effet de renfort sur une statistique (« +1 attaque de la main secondaire ») : c'est la forme
## que prennent un don et un état (voir FicheEntite.get_stat_totale, étape 3).
func _creer_effet_de_stat(cible: GameConstants.EffectTarget, formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.BOOST
	effet.cible_stat = cible
	effet.formule = formule
	return effet


func _creer_arme(ability: GameConstants.Abilities, valeur: String, bonus_attaque: int = 0, type_degats: GameConstants.TypeDegats = GameConstants.TypeDegats.TRANCHANT, proprietes: Array[GameConstants.ProprieteArme] = []) -> FicheItem:
	var arme := FicheItem.new()
	arme.nom = "Arme de test"
	arme.type = GameConstants.TypeItem.ARME
	arme.emplacement = GameConstants.SlotType.MAIN_D
	arme.effet_ability = ability
	arme.effet_value = valeur
	arme.effet_type = type_degats
	arme.bonus_attaque = bonus_attaque
	arme.proprietes = proprietes
	arme.portee = 1
	return arme


func _equiper(entite: FicheEntite, arme: FicheItem) -> void:
	entite.equipement[GameConstants.SlotType.MAIN_D] = arme


## ==============================================================================
## TESTS
## ==============================================================================

func test_modificateurs_de_caracteristique() -> void:
	_debut("modificateurs de caractéristique")
	var fort := _creer_entite(18, 8)
	var faible := _creer_entite(1, 8)

	_egal(fort.get_modificateur("force"), 4, "Force 18 -> +4")
	_egal(fort.get_modificateur("dexterite"), -1, "Dextérité 8 -> -1")
	_egal(faible.get_modificateur("force"), -5, "Force 1 -> -5")
	_egal(fort.get_modificateur(""), 0, "statistique inconnue -> 0")

	_egal(FicheEntite.nom_stat_pour_ability(GameConstants.Abilities.STRENGTH), "force", "STRENGTH -> force")
	_egal(FicheEntite.nom_stat_pour_ability(GameConstants.Abilities.DEXTERITY), "dexterite", "DEXTERITY -> dexterite")
	_egal(FicheEntite.nom_stat_pour_ability(GameConstants.Abilities.NONE), "", "NONE -> aucune statistique")

	_fin("modificateurs de caractéristique")


func test_arme_de_force() -> void:
	_debut("arme de Force")
	var perso := _creer_entite(18, 8)
	_equiper(perso, _creer_arme(GameConstants.Abilities.STRENGTH, "1d1+3", 2))

	_egal(perso.get_caracteristique_arme(), GameConstants.Abilities.STRENGTH, "caractéristique de l'arme")
	_egal(perso.get_modificateur_attaque(), 4, "modificateur d'attaque : Force")
	# bonus d'attaque de la fiche (3) + bonus d'attaque de l'arme (2) + Force (4)
	_egal(perso.get_bonus_attaque_arme(), 9, "bonus pour toucher")
	# dés de l'arme (1d1+3 = 4) + Force (4)
	_egal(perso.attaquer_avec_arme().degats, 8, "dégâts")
	_egal(perso.attaquer_avec_arme().type, GameConstants.TypeDegats.TRANCHANT, "type de dégâts de l'arme")
	_egal(perso.attaquer_avec_arme().portee, 1, "portée de l'arme")

	_fin("arme de Force")


func test_arme_de_dexterite() -> void:
	_debut("arme de Dextérité (finesse)")
	var perso := _creer_entite(18, 8)
	var arme := _creer_arme(GameConstants.Abilities.DEXTERITY, "1d1+3")
	arme.portee = 3
	_equiper(perso, arme)

	_egal(perso.get_caracteristique_arme(), GameConstants.Abilities.DEXTERITY, "caractéristique de l'arme")
	_egal(perso.get_modificateur_attaque(), -1, "modificateur d'attaque : Dextérité (et non Force +4)")
	_egal(perso.get_bonus_attaque_arme(), 2, "bonus pour toucher")
	_egal(perso.attaquer_avec_arme().degats, 3, "dégâts (dés 4 + Dextérité -1)")
	_egal(perso.attaquer_avec_arme().portee, 3, "portée de l'arme")

	_fin("arme de Dextérité (finesse)")


func test_arme_sans_caracteristique() -> void:
	_debut("arme sans caractéristique (NONE)")
	var perso := _creer_entite(18, 8)
	_equiper(perso, _creer_arme(GameConstants.Abilities.NONE, "1d1+3"))

	_egal(perso.get_caracteristique_arme(), GameConstants.Abilities.NONE, "caractéristique de l'arme")
	_egal(perso.get_modificateur_attaque(), 0, "aucun modificateur de caractéristique")
	_egal(perso.get_bonus_attaque_arme(), 3, "bonus pour toucher (bonus d'attaque seul)")
	_egal(perso.attaquer_avec_arme().degats, 4, "dégâts (dés seuls)")

	_fin("arme sans caractéristique (NONE)")


func test_attaque_naturelle() -> void:
	_debut("attaque naturelle (sans arme)")
	var perso := _creer_entite(18, 8)
	_equiper(perso, null)

	_egal(perso.get_arme_equipee(), null, "aucune arme équipée")
	_egal(perso.get_caracteristique_arme(), GameConstants.Abilities.STRENGTH, "sans arme : Force")
	_egal(perso.get_modificateur_attaque(), 4, "modificateur d'attaque : Force")
	_egal(perso.get_bonus_attaque_arme(), 7, "bonus pour toucher")
	# Les dégâts naturels viennent uniquement de la formule "degats" de la fiche
	# (elle peut déjà contenir son bonus, ex. "1d8+2") : aucun modificateur n'est ajouté.
	_egal(perso.attaquer_avec_arme().degats, 3, "dégâts naturels (formule de la fiche)")

	_fin("attaque naturelle (sans arme)")


## ⭐ DEUX ARMES À UNE MAIN se portent ensemble (Chaz, Gryz et Rika du roster) : le classeur ne
## connaît qu'UN emplacement de main — « MAIN_D » — donc c'est `FicheItem.peut_aller_dans` qui
## autorise la gauche, et `equiper_item` qui range la deuxième arme dans la main LIBRE au lieu de
## remplacer la première.
##
## ⚠️ EN d20, la gauche n'accepte qu'une arme LÉGÈRE (elle frappe en plus, voir
## get_attaques_de_la_main_secondaire) ; en d100 toutes conviennent (une deuxième arme y ajoute à
## l'ATTAQUE, donc aux dégâts). Le test lit le système de la partie pour trancher.
func test_deux_armes_a_une_main() -> void:
	_debut("Une arme à une main va dans la main libre, et pas dans la mauvaise")

	var d20 := GameState.get_systeme_de_regles() == GameConstants.SystemeRegles.D20
	var perso := _creer_entite(12, 10)
	var droite := _creer_arme(GameConstants.Abilities.STRENGTH, "1d6", 0,
		GameConstants.TypeDegats.TRANCHANT, [GameConstants.ProprieteArme.LEGERE])
	droite.nom = "Courte épée"
	var gauche := _creer_arme(GameConstants.Abilities.STRENGTH, "1d4", 0,
		GameConstants.TypeDegats.PERFORANT, [GameConstants.ProprieteArme.LEGERE])
	gauche.nom = "Dague"
	var longue := _creer_arme(GameConstants.Abilities.STRENGTH, "1d8")
	longue.nom = "Épée longue"
	var deux_mains := _creer_arme(GameConstants.Abilities.STRENGTH, "1d10")
	deux_mains.nom = "Épée à deux mains"
	deux_mains.emplacement = GameConstants.SlotType.DEUX_MAINS
	var bouclier := FicheItem.new()
	bouclier.nom = "Bouclier"
	bouclier.type = GameConstants.TypeItem.BOUCLIER
	bouclier.emplacement = GameConstants.SlotType.MAIN_G

	# LA RÈGLE, une seule fois (c'est elle que lisent l'atelier de l'arène et la fiche) :
	_verifier(droite.peut_aller_dans(GameConstants.SlotType.MAIN_D), "Une arme ordinaire va dans la droite")
	_verifier(droite.peut_aller_dans(GameConstants.SlotType.MAIN_G), "…et dans la GAUCHE : deux armes se portent ensemble")
	_verifier(deux_mains.peut_aller_dans(GameConstants.SlotType.MAIN_D), "Une arme à deux mains va dans la droite")
	_verifier(not deux_mains.peut_aller_dans(GameConstants.SlotType.MAIN_G), "…mais pas dans la gauche")
	_verifier(bouclier.peut_aller_dans(GameConstants.SlotType.MAIN_G), "Un bouclier va dans la gauche")
	# ⭐⭐⭐ ET DANS LA DROITE, EN d100 (16 déc. 2026, demande de l'auteur : « en d100 on est capable normalement
	# d'équiper deux boucliers (un dans chaque main) pour augmenter d'autant plus sa défense, en contrepartie
	# l'attaque de base devient indisponible (bouton grisé) hors pour le moment on ne peut pas le faire »).
	# ⚠️ La ligne d'avant exigeait le contraire, et elle avait raison de le faire : c'est une règle du CLASSEUR,
	# donc c'est la même frontière de système que la deuxième arme juste en dessous — le d20 ne fait rien d'un
	# second bouclier.
	_egal(
		bouclier.peut_aller_dans(GameConstants.SlotType.MAIN_D), not d20,
		"Un bouclier va AUSSI dans la droite en d100 (deux boucliers, un par main) — et jamais en d20"
	)

	# ⭐ « ON NE PEUT PAS Y ÉQUIPER TOUTES LES ARMES À UNE MAIN » : au d20, il faut qu'elle soit
	# LÉGÈRE ; en d100, la propriété ne compte pas (une deuxième arme y renforce l'ATTAQUE).
	_egal(
		longue.peut_aller_dans(GameConstants.SlotType.MAIN_G), not d20,
		"Une arme à une main NON légère : refusée dans la gauche au d20, acceptée en d100"
	)

	# La première arme prend la droite — la main par défaut, comme avant.
	perso.inventaire.append(droite)
	_verifier(perso.equiper_item(droite).succes, "La première arme s'équipe")
	_egal(perso.equipement.get(GameConstants.SlotType.MAIN_D), droite, "Elle est dans la main droite")

	# ⭐ La deuxième prend la gauche AU LIEU de remplacer la première.
	perso.inventaire.append(gauche)
	_verifier(perso.equiper_item(gauche).succes, "La deuxième arme s'équipe aussi")
	_egal(perso.equipement.get(GameConstants.SlotType.MAIN_D), droite, "…sans toucher à la première")
	_egal(
		perso.equipement.get(GameConstants.SlotType.MAIN_G), gauche,
		"La deuxième arme est allée dans la main gauche"
	)

	# Un emplacement DEMANDÉ est respecté : c'est ce que fait l'atelier, une ligne par emplacement.
	perso.desequiper_slot(GameConstants.SlotType.MAIN_G)
	var pose := perso.equiper_item(gauche, GameConstants.SlotType.MAIN_G)
	_verifier(pose.succes, "On peut viser la gauche explicitement : %s" % pose.message)
	_egal(perso.equipement.get(GameConstants.SlotType.MAIN_G), gauche, "L'objet est là où on l'a demandé")

	# Un objet qui ne va pas là est refusé, et on le DIT — sans rien déplacer.
	var refus := perso.equiper_item(bouclier, GameConstants.SlotType.MAIN_D)
	_verifier(not refus.succes, "Un bouclier est refusé dans la main droite")
	_egal(perso.equipement.get(GameConstants.SlotType.MAIN_D), droite, "…et la droite n'a pas bougé")

	# Une arme à deux mains repose ce qui occupait les deux prises.
	perso.inventaire.append(deux_mains)
	_verifier(perso.equiper_item(deux_mains).succes, "L'arme à deux mains s'équipe")
	_egal(perso.equipement.get(GameConstants.SlotType.MAIN_D), deux_mains, "Elle prend la main droite")
	_egal(perso.equipement.get(GameConstants.SlotType.MAIN_G), null, "…et libère la gauche")

	_fin("Une arme à une main va dans la main libre, et pas dans la mauvaise")


## ⭐⭐ UN ANNEAU SE PORTE AUX DEUX DOIGTS — défaut signalé par l'auteur : « les objets anneau sont de
## type ANNEAU_D uniquement du coup on ne peut les équiper que dans un slot et pas dans le slot
## anneau_G ».
##
## C'est la MÊME règle que pour les mains, un cran plus haut, et pour la même raison : aucun des deux
## jeux n'a plus d'un emplacement d'anneau. Le classeur écrit « ITEM_RING » et le mappe sur ANNEAU_G,
## l'import du compendium fait pareil (le code « RG »), et le catalogue du d100 est écrit en ANNEAU_D —
## si bien qu'un personnage ne pouvait porter QU'UN anneau, et que les anneaux du catalogue refusaient
## même la gauche.
##
## ⚠️ Rien n'y décide comme pour les mains : un anneau ne frappe pas, il n'y a donc pas de main « forte »
## ni de propriété LÉGÈRE à exiger. Les deux doigts sont interchangeables.
## ⭐⭐ CE QUE LA FICHE ANNONCE EST CE QUE LE COUP INFLIGE — demande de l'auteur (10 déc. 2026) : « une ligne
## indiquant les dégâts de l'arme actuellement équipée sous forme dé + bonus/malus total (et une seconde ligne en
## dessous si on tient une arme en main gauche aussi) ».
##
## ⚠️⚠️ LE TÉMOIN, C'EST LE VRAI COUP : une fiche qui annoncerait « 1d8 +3 » quand le combat en joue 5 serait
## pire que pas de ligne du tout. Les armes de ce fichier se créent avec « 1d1 » (un dé à une face) : la formule
## annoncée et ce que le coup inflige se comparent donc EXACTEMENT, sans aucun hasard.
func test_les_degats_annonces_sont_ceux_du_coup() -> void:
	_debut("Les dégâts annoncés par la fiche sont ceux que le coup inflige")
	var regles := ReglesD20.new()

	# --- 1. UNE ARME À UNE MAIN, SUIVIE PAR SA CARACTÉRISTIQUE ---
	var perso := _creer_entite(18, 8)
	_equiper(perso, _creer_arme(GameConstants.Abilities.STRENGTH, "1d1"))
	_egal(perso.get_degats_arme()["formule"], "1d1", "La formule est celle des dés de l'arme")
	_egal(perso.get_degats_arme()["bonus"], 4, "…et le bonus, la caractéristique de l'arme (Force 18 -> +4)")
	_egal(regles.texte_degats_arme(perso), "1d1 +4", "Ce que la fiche écrit")
	_egal(perso.attaquer_avec_arme()["degats"], 5, "Et le coup inflige 1 + 4 : les deux s'accordent")

	# --- 2. LE BONUS AUX DÉGÂTS DE LA CRÉATURE S'AJOUTE (une arme magique, un état, un don) ---
	perso.bonus_degats = 2
	_egal(perso.get_degats_arme()["bonus"], 6, "Le bonus aux dégâts entre dans le total")
	_egal(regles.texte_degats_arme(perso), "1d1 +6", "…et la fiche le montre")
	_egal(perso.attaquer_avec_arme()["degats"], 7, "…comme le coup")

	# --- 3. À DEUX MAINS, LA CARACTÉRISTIQUE COMPTE UNE FOIS ET DEMIE ---
	var bretteur := _creer_entite(18, 8)
	_equiper(bretteur, _creer_arme(GameConstants.Abilities.STRENGTH, "1d1", 0,
		GameConstants.TypeDegats.TRANCHANT, [GameConstants.ProprieteArme.VERSATILE]))
	bretteur.definir_tenue_deux_mains(true)
	_verifier(bretteur.est_tenue_deux_mains(), "La prise à deux mains est bien choisie")
	_egal(bretteur.get_degats_arme()["bonus"], 6, "À deux mains : la Force compte une fois et demie (4 -> 6)")
	_egal(bretteur.attaquer_avec_arme()["degats"], 7, "…et le coup suit la même règle")

	# --- 4. LA MAIN SECONDAIRE : LA FORMULE DE SON ARME, ET LA MOITIÉ DE SON MODIFICATEUR ---
	var deux_armes := _creer_entite(18, 8)
	_equiper(deux_armes, _creer_arme(GameConstants.Abilities.STRENGTH, "1d1"))
	var gauche := _creer_arme(GameConstants.Abilities.STRENGTH, "1d1", 0,
		GameConstants.TypeDegats.PERFORANT, [GameConstants.ProprieteArme.LEGERE])
	gauche.emplacement = GameConstants.SlotType.MAIN_G
	deux_armes.equipement[GameConstants.SlotType.MAIN_G] = gauche
	_egal(deux_armes.get_degats_arme(true)["formule"], "1d1", "La formule vient de l'arme de GAUCHE")
	_egal(deux_armes.get_degats_arme(true)["bonus"], 2, "…et son bonus n'est que la MOITIÉ de la Force (4 -> 2)")
	_egal(regles.texte_degats_arme(deux_armes, true), "1d1 +2", "Ce que la seconde ligne écrira")
	_egal(deux_armes.attaquer_avec_arme(true)["degats"], 3, "…et le coup de la gauche inflige 1 + 2")

	# --- 5. SANS ARME : LES DÉGÂTS NATURELS DE LA FICHE, SANS CARACTÉRISTIQUE AJOUTÉE ---
	var bete := _creer_entite(18, 8)   # sa fiche porte « 1d1+2 »
	_equiper(bete, null)
	_egal(bete.get_degats_arme()["formule"], "1d1+2", "Sans arme, la formule est celle de la fiche")
	_egal(bete.get_degats_arme()["bonus"], 0, "…et AUCUN modificateur ne s'y ajoute (la règle du coup naturel)")
	_egal(bete.attaquer_avec_arme()["degats"], 3, "Le coup naturel vaut bien 1 + 2, sans la Force")
	# ⚠️ LA SECONDE LIGNE N'A RIEN À DIRE sans arme à gauche — et l'appelant n'écrit alors rien du tout.
	_egal(regles.texte_degats_arme(bete, true), "", "Sans arme à gauche, pas de seconde ligne")

	_fin("Les dégâts annoncés par la fiche sont ceux que le coup inflige")


## ⭐⭐ LA MAJORATION DE DEUX MAINS NE VAUT QUE POUR UNE ARME DE MÊLÉE — décision de l'auteur (10 déc. 2026),
## sur deux fiches qui montraient +4 au lieu de +3 : « Corps à corps seulement ».
##
## ⚠️ LE PIÈGE QUE ÇA RÉPARE : `emplacement = DEUX_MAINS` dit « occupe les deux mains » (l'ÉQUIPEMENT), il ne
## dit pas « prise à deux mains pour frapper ». Un ARC est exactement dans ce cas — il se tient à deux mains et
## se TIRE — et la majoration de mêlée n'a rien à y faire (43 armes du catalogue étaient attrapées : arcs,
## arbalètes, fusils du d100).
##
## ⚠️⚠️ CE QUE CE TEST GARDE AUSSI : le CRITÈRE. Une première version disait « une arme de mêlée a la portée 1 »
## — et c'était FAUX : une hallebarde, une pique et un bâton sont à 2 comme les arcs (mesuré). C'est la partie 3
## qui l'a attrapé, et c'est pour ça qu'elle existe.
func test_la_majoration_de_deux_mains_ne_prend_que_la_melee() -> void:
	_debut("Le x1,5 de deux mains ne prend que les armes de mêlée")

	# --- 1. LE CAS HISTORIQUE, QUI DOIT CONTINUER DE MAJORER : une arme à deux mains de MÊLÉE ---
	var hache := _creer_entite(18, 8)
	var grande_hache := _creer_arme(GameConstants.Abilities.STRENGTH, "1d1")
	grande_hache.emplacement = GameConstants.SlotType.DEUX_MAINS
	_equiper(hache, grande_hache)
	_verifier(hache.est_tenue_deux_mains(), "La grande hache occupe bien les deux mains")
	_verifier(grande_hache.est_de_melange(), "…et c'est une arme de mêlée")
	_egal(hache.get_modificateur_degats_arme(), 6, "Corps à corps à deux mains : Force 18 -> +6 (4 x 1,5)")
	_egal(hache.get_degats_arme()["bonus"], 6, "…et la fiche l'annonce")

	# --- 2. LE DÉFAUT RÉPARÉ : une arme à deux mains… qui SE TIRE ---
	var archer := _creer_entite(10, 18)
	var arc := _creer_arme(GameConstants.Abilities.DEXTERITY, "1d1")
	arc.emplacement = GameConstants.SlotType.DEUX_MAINS
	arc.portee = 3
	_equiper(archer, arc)
	_verifier(archer.est_tenue_deux_mains(), "L'arc occupe aussi les deux mains…")
	_verifier(not arc.est_de_melange(), "…mais ce n'est PAS une arme de mêlée")
	_egal(
		archer.get_modificateur_degats_arme(), 4,
		"Un arc n'a pas de prise à deux mains : la Dextérité compte UNE fois (18 -> +4)"
	)
	_egal(archer.get_degats_arme()["bonus"], 4, "…et la fiche annonce +4, pas +6")
	_egal(archer.attaquer_avec_arme()["degats"], 5, "Le coup inflige 1 + 4")

	# --- 3. ⚠️⚠️ LA PORTÉE NE SÉPARE RIEN : une arme de MÊLÉE À ALLONGE est à 2, comme les arcs ---
	# Sans cette partie, une règle « portée > 1 = à distance » aurait retiré sa majoration à une hallebarde,
	# à une pique et à un bâton sans que rien ne le dise.
	var piquier := _creer_entite(18, 8)
	var hallebarde := _creer_arme(GameConstants.Abilities.STRENGTH, "1d1")
	hallebarde.nom = "Hallebarde"
	hallebarde.emplacement = GameConstants.SlotType.DEUX_MAINS
	hallebarde.portee = 2
	_equiper(piquier, hallebarde)
	_verifier(hallebarde.portee > 1, "Une hallebarde A DE L'ALLONGE : portée 2, comme les arcs")
	_verifier(hallebarde.est_de_melange(), "…et c'est pourtant une arme de mêlée")
	_egal(piquier.get_modificateur_degats_arme(), 6, "…qui garde sa majoration de deux mains (+6)")

	# --- 4. ⭐⭐ LA PROPRIÉTÉ « À distance » TRANCHE, QUELLE QUE SOIT LA CARACTÉRISTIQUE ---
	# C'est elle, et elle seule, qui le dit : l'arc long et les deux arbalètes du catalogue frappent à la
	# FORCE (l'import 5e ne pose pas leur `effet_ability`), et ils se tirent quand même.
	var arbalete := _creer_arme(GameConstants.Abilities.STRENGTH, "1d1")
	arbalete.nom = "Arbalète lourde"
	arbalete.emplacement = GameConstants.SlotType.DEUX_MAINS
	arbalete.portee = 2
	arbalete.proprietes = [GameConstants.ProprieteArme.DISTANCE]
	_verifier(not arbalete.est_de_melange(), "Marquée « à distance », elle n'est plus de mêlée")
	var arbaletrier := _creer_entite(18, 8)
	_equiper(arbaletrier, arbalete)
	_egal(
		arbaletrier.get_modificateur_degats_arme(), 4,
		"…même en FORCE : la propriété l'emporte (18 -> +4, sans x1,5)"
	)
	_egal(arbaletrier.get_degats_arme()["bonus"], 4, "…et la fiche annonce +4")
	# Une arme à UNE main garde tout : c'est la prise à deux mains qui pose la question.
	var dague_de_jet := _creer_arme(GameConstants.Abilities.STRENGTH, "1d1")
	dague_de_jet.proprietes = [GameConstants.ProprieteArme.DISTANCE]
	_verifier(not dague_de_jet.est_de_melange(), "Une arme de jet à une main n'est pas de mêlée non plus")

	_fin("Le x1,5 de deux mains ne prend que les armes de mêlée")


func test_un_anneau_se_porte_aux_deux_doigts() -> void:
	_debut("Un anneau va sur les deux doigts, et le deuxième s'ajoute")

	var catalogue := FicheItem.new()
	catalogue.nom = "Anneau du catalogue"
	catalogue.type = GameConstants.TypeItem.ACCESSOIRE
	catalogue.emplacement = GameConstants.SlotType.ANNEAU_D # l'écriture du catalogue du d100
	var classeur := FicheItem.new()
	classeur.nom = "Anneau du classeur"
	classeur.type = GameConstants.TypeItem.ACCESSOIRE
	classeur.emplacement = GameConstants.SlotType.ANNEAU_G # l'écriture du classeur et du compendium

	# LA RÈGLE, une seule fois (c'est elle que lisent l'atelier de l'arène et la fiche) :
	_verifier(catalogue.peut_aller_dans(GameConstants.SlotType.ANNEAU_D), "Un anneau ANNEAU_D va au doigt droit")
	_verifier(catalogue.peut_aller_dans(GameConstants.SlotType.ANNEAU_G), "…et à GAUCHE : les deux doigts sont interchangeables")
	_verifier(classeur.peut_aller_dans(GameConstants.SlotType.ANNEAU_G), "Un anneau ANNEAU_G va au doigt gauche")
	_verifier(classeur.peut_aller_dans(GameConstants.SlotType.ANNEAU_D), "…et à droite")
	# ⚠️ Et un anneau ne déborde pas ailleurs : il reste un anneau.
	_verifier(not catalogue.peut_aller_dans(GameConstants.SlotType.MAIN_D), "…mais pas dans une main")
	_verifier(not catalogue.peut_aller_dans(GameConstants.SlotType.AMULETTE), "…ni à l'amulette")

	# LE GESTE : le premier anneau prend le doigt droit, le second s'AJOUTE au gauche.
	var perso := _creer_entite(12, 10)
	perso.inventaire.append(catalogue)
	_verifier(perso.equiper_item(catalogue).succes, "Le premier anneau s'équipe")
	_egal(
		perso.equipement.get(GameConstants.SlotType.ANNEAU_D), catalogue,
		"…au doigt droit : c'est le premier que la fiche propose"
	)

	perso.inventaire.append(classeur)
	_verifier(perso.equiper_item(classeur).succes, "Le deuxième anneau s'équipe aussi")
	_egal(perso.equipement.get(GameConstants.SlotType.ANNEAU_D), catalogue, "…sans déloger le premier")
	_egal(perso.equipement.get(GameConstants.SlotType.ANNEAU_G), classeur, "…il prend le doigt gauche")

	# ⚠️⚠️ ET LE CATALOGUE DU PROJET EST MESURÉ, pas seulement deux objets de laboratoire : c'est LUI que
	# l'auteur a essayé d'équiper. Quel que soit le doigt que l'import a écrit, ses anneaux doivent aller
	# aux deux — sinon le défaut signalé est toujours là pour lui.
	var anneaux := 0
	for chemin in GameConstants.fichiers_de("res://Resources/Items"):
		var item: FicheItem = load(chemin)
		if item == null:
			continue
		var est_anneau := item.emplacement == GameConstants.SlotType.ANNEAU_D \
			or item.emplacement == GameConstants.SlotType.ANNEAU_G
		if not est_anneau:
			continue
		anneaux += 1
		_verifier(
			item.peut_aller_dans(GameConstants.SlotType.ANNEAU_D)
				and item.peut_aller_dans(GameConstants.SlotType.ANNEAU_G),
			"%s (importé en %s) doit aller aux DEUX doigts" % [
				item.get_nom_affiche(), GameConstants.get_nom_slot(item.emplacement)
			]
		)
	_verifier(anneaux > 0, "Le catalogue du projet a bien des anneaux à éprouver (%d)" % anneaux)

	_fin("Un anneau va sur les deux doigts, et le deuxième s'ajoute")


func test_arme_a_deux_mains() -> void:
	_debut("arme à deux mains")
	var perso := _creer_entite(18, 8)
	var arme := _creer_arme(GameConstants.Abilities.DEXTERITY, "1d1+2")
	arme.emplacement = GameConstants.SlotType.DEUX_MAINS
	perso.inventaire.append(arme)

	_verifier(perso.equiper_item(arme).succes, "équiper une arme à deux mains")
	_egal(perso.get_arme_equipee(), arme, "l'arme à deux mains occupe la main droite")
	_verifier(perso.est_tenue_deux_mains(), "une arme à deux mains est tenue à deux mains")
	_egal(perso.get_modificateur_attaque(), -1, "elle impose sa propre caractéristique")
	# ⭐ TENUE À DEUX MAINS, elle ajoute 1,5 × son modificateur… mais la majoration ne DÉGRADE jamais
	# un modificateur négatif (voir get_modificateur_degats_arme) : -1 reste -1, un personnage faible
	# ne perd rien à prendre son arme à deux mains.
	_egal(perso.get_modificateur_degats_arme(), -1, "un modificateur négatif n'est pas dégradé")
	_egal(perso.attaquer_avec_arme().degats, 2, "dégâts de l'arme à deux mains (3 - 1)")

	# …et elle le MAJORE bel et bien quand il est positif : Force 18 (+4) donne 6 (4 × 1,5).
	var fort := _creer_entite(18, 10)
	var lourde := _creer_arme(GameConstants.Abilities.STRENGTH, "1d1+2")
	lourde.nom = "Grande hache"
	lourde.emplacement = GameConstants.SlotType.DEUX_MAINS
	_verifier(fort.equiper_item(lourde).succes, "un héros fort équipe l'arme à deux mains")
	_egal(fort.get_modificateur_attaque(), 4, "modificateur de Force")
	_egal(fort.get_modificateur_degats_arme(), 6, "à deux mains : 1,5 × 4 = 6")
	_egal(fort.attaquer_avec_arme().degats, 9, "dégâts (dés 3 + 6)")

	# À UNE MAIN, la même arme n'ajoute que son modificateur — c'est la comparaison qui dit la règle.
	fort.desequiper_slot(GameConstants.SlotType.MAIN_D)
	var une_main := _creer_arme(GameConstants.Abilities.STRENGTH, "1d1+2")
	fort.inventaire.append(une_main)
	_verifier(fort.equiper_item(une_main).succes, "une arme à une main s'équipe")
	_egal(fort.get_modificateur_degats_arme(), 4, "à une main : 4, tout court")

	_fin("arme à deux mains")


func test_degats_minimum_de_un() -> void:
	_debut("minimum de 1 dégât")
	var perso := _creer_entite(1, 8) # Dextérité 8 -> -1
	_equiper(perso, _creer_arme(GameConstants.Abilities.DEXTERITY, "1d1"))

	# 1 dé (1) - 1 = 0 : les dégâts ne doivent jamais tomber sous 1
	_egal(perso.attaquer_avec_arme().degats, 1, "les dégâts ne descendent pas sous 1")

	_fin("minimum de 1 dégât")


func test_arme_de_finesse() -> void:
	_debut("arme de finesse")
	# Force 18 (+4) / Dextérité 8 (-1) : la finesse garde la Force
	var fort := _creer_entite(18, 8)
	_equiper(fort, _creer_arme(GameConstants.Abilities.STRENGTH, "1d1+3", 0, GameConstants.TypeDegats.PERFORANT, [GameConstants.ProprieteArme.FINESSE]))
	_egal(fort.get_caracteristique_arme(), GameConstants.Abilities.STRENGTH, "Force meilleure : on garde la Force")
	_egal(fort.get_modificateur_attaque(), 4, "modificateur d'attaque")
	_egal(fort.get_bonus_attaque_arme(), 7, "le jet d'attaque suit aussi la Force")
	_egal(fort.attaquer_avec_arme().degats, 8, "dégâts (dés 4 + Force 4)")

	# Force 8 (-1) / Dextérité 18 (+4) : la finesse bascule sur la Dextérité
	var agile := _creer_entite(8, 18)
	_equiper(agile, _creer_arme(GameConstants.Abilities.STRENGTH, "1d1+3", 0, GameConstants.TypeDegats.PERFORANT, [GameConstants.ProprieteArme.FINESSE]))
	_egal(agile.get_caracteristique_arme(), GameConstants.Abilities.DEXTERITY, "Dextérité meilleure : on bascule dessus")
	_egal(agile.get_modificateur_attaque(), 4, "modificateur d'attaque")
	_egal(agile.attaquer_avec_arme().degats, 8, "dégâts (dés 4 + Dextérité 4)")

	# Égalité : la Force reste la caractéristique par défaut
	var equilibre := _creer_entite(14, 14)
	_equiper(equilibre, _creer_arme(GameConstants.Abilities.DEXTERITY, "1d1+3", 0, GameConstants.TypeDegats.PERFORANT, [GameConstants.ProprieteArme.FINESSE]))
	_egal(equilibre.get_caracteristique_arme(), GameConstants.Abilities.STRENGTH, "à égalité, la Force l'emporte")

	_fin("arme de finesse")


func test_finesse_limitee_a_force_et_dexterite() -> void:
	_debut("finesse hors Force/Dextérité")
	var perso := _creer_entite(18, 8)
	perso.intelligence = 20
	# Un objet magique qui dépend de l'Intelligence garde l'Intelligence, même marqué finesse
	_equiper(perso, _creer_arme(GameConstants.Abilities.INTELLIGENCE, "1d1", 0, GameConstants.TypeDegats.MAGIQUE, [GameConstants.ProprieteArme.FINESSE]))
	_egal(perso.get_caracteristique_arme(), GameConstants.Abilities.INTELLIGENCE, "la finesse ne touche pas l'Intelligence")
	_egal(perso.get_modificateur_attaque(), 5, "modificateur d'Intelligence 20")

	_fin("finesse hors Force/Dextérité")


func test_arme_versatile() -> void:
	_debut("arme versatile (une et deux mains)")
	var perso := _creer_entite(16, 10) # Force 16 -> +3
	_equiper(perso, _creer_arme(GameConstants.Abilities.STRENGTH, "1d1+2", 0, GameConstants.TypeDegats.TRANCHANT, [GameConstants.ProprieteArme.VERSATILE]))

	# À une main : comportement normal
	_verifier(not perso.est_tenue_deux_mains(), "par défaut : une main")
	_egal(perso.get_modificateur_attaque(), 3, "modificateur d'attaque")
	_egal(perso.get_modificateur_degats_arme(), 3, "modificateur de dégâts sans majoration")
	_egal(perso.get_bonus_attaque_arme(), 6, "bonus pour toucher")
	_egal(perso.attaquer_avec_arme().degats, 6, "dégâts à une main (3 + 3)")

	# À deux mains : +50 % sur le modificateur de DÉGÂTS uniquement
	perso.definir_tenue_deux_mains(true)
	_verifier(perso.est_tenue_deux_mains(), "tenue à deux mains")
	_egal(perso.get_modificateur_attaque(), 3, "le modificateur d'attaque ne change pas")
	_egal(perso.get_bonus_attaque_arme(), 6, "le bonus pour toucher ne change pas")
	_egal(perso.get_modificateur_degats_arme(), 4, "modificateur de dégâts majoré (3 -> 4)")
	_egal(perso.attaquer_avec_arme().degats, 7, "dégâts à deux mains (3 + 4)")

	# Retour à une main
	perso.definir_tenue_deux_mains(false)
	_verifier(not perso.est_tenue_deux_mains(), "retour possible à une main")
	_egal(perso.get_modificateur_degats_arme(), 3, "majoration retirée")

	_fin("arme versatile (une et deux mains)")


## ⭐ LA MAIN SECONDAIRE (d20 seulement) : une arme dans chaque main donne UNE attaque de plus, prise
## avec l'arme de la GAUCHE, à la MOITIÉ du modificateur de sa caractéristique. Les trois règles du
## d20 (une fois, une fois et demie, la moitié) vivent dans FicheEntite.get_modificateur_degats_arme.
##
## Et c'est un COMPTEUR lu comme une statistique : un DON peut donc en offrir d'autres
## (EffectTarget.ATTAQUES_MAIN_SECONDAIRE), comme il augmente le nombre d'attaques.
func test_attaques_de_la_main_secondaire() -> void:
	_debut("La main secondaire frappe en plus, à moitié modificateur")

	if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D20:
		# En d100, une deuxième arme renforce l'ATTAQUE (donc les dégâts) et ne donne aucun coup de
		# plus : la règle testée ici est celle du d20 (voir get_attaques_de_la_main_secondaire).
		_fin("La main secondaire frappe en plus, à moitié modificateur")
		return

	var perso := _creer_entite(18, 10) # Force 18 -> +4
	# ⚠️ Dés FIXES (1d1), comme partout dans ce fichier : « 1d4 » lancerait vraiment.
	var droite := _creer_arme(GameConstants.Abilities.STRENGTH, "1d1", 0,
		GameConstants.TypeDegats.TRANCHANT, [GameConstants.ProprieteArme.LEGERE])
	droite.nom = "Rapière"
	var gauche := _creer_arme(GameConstants.Abilities.STRENGTH, "1d1+5", 0,
		GameConstants.TypeDegats.PERFORANT, [GameConstants.ProprieteArme.LEGERE])
	gauche.nom = "Dague"
	perso.inventaire.append(droite)
	perso.inventaire.append(gauche)

	# Sans arme, il n'y a pas de main secondaire du tout.
	_egal(perso.get_attaques_de_la_main_secondaire(), 0, "Sans arme, aucune attaque secondaire")
	_egal(perso.get_arme_secondaire(), null, "…et pas d'arme secondaire")

	_verifier(perso.equiper_item(droite).succes, "L'arme de la main droite s'équipe")
	_egal(perso.get_attaques_de_la_main_secondaire(), 0, "Une seule arme : pas d'attaque secondaire")

	_verifier(perso.equiper_item(gauche).succes, "L'arme de la main gauche s'équipe")
	_egal(perso.get_arme_secondaire(), gauche, "La gauche porte bien la deuxième arme")
	_egal(perso.get_attaques_de_la_main_secondaire(), 1, "Deux armes : une attaque de la gauche")

	# Ses dés sont ceux de SON arme, et son modificateur est la moitié du sien.
	_egal(perso.get_modificateur_degats_arme(true), 2, "Le modificateur de la main secondaire est à moitié")
	_egal(perso.get_modificateur_degats_arme(), 4, "…et la main forte garde le sien, entier")
	_egal(perso.attaquer_avec_arme(true).degats, 8, "Les dés de la DAGUE (1d1+5 = 6) + la moitié du modificateur (2)")
	_egal(perso.attaquer_avec_arme().degats, 5, "Les dés de la RAPIÈRE (1d1 = 1) + le modificateur entier (4)")
	_egal(perso.attaquer_avec_arme(true).type, GameConstants.TypeDegats.PERFORANT, "…et le type de dégâts de la dague")
	_egal(
		perso.get_bonus_attaque_arme(true), perso.get_bonus_attaque_arme(),
		"Le jet de touche, lui, ne perd rien : la moitié ne touche que les dégâts"
	)

	# ⭐ LE COMPTEUR EST UNE STATISTIQUE : un don ou un état peut en offrir d'autres.
	var don := FicheCapacite.new()
	don.nom = "Combat à deux armes"
	don.type = GameConstants.TypeCapacite.PASSIF
	var effet := _creer_effet_de_stat(GameConstants.EffectTarget.ATTAQUES_MAIN_SECONDAIRE, "1")
	var effets: Array[EffetCapacite] = [effet]
	don.effets = effets
	var dons: Array[FicheCapacite] = [don]
	perso.dons = dons
	_egal(
		perso.get_attaques_de_la_main_secondaire(), 2,
		"Un don qui vise ATTAQUES_MAIN_SECONDAIRE en offre une de plus (le compte est une statistique)"
	)

	# Un bouclier à gauche ne frappe pas : il protège.
	perso.desequiper_slot(GameConstants.SlotType.MAIN_G)
	var bouclier := FicheItem.new()
	bouclier.nom = "Bouclier"
	bouclier.type = GameConstants.TypeItem.BOUCLIER
	bouclier.emplacement = GameConstants.SlotType.MAIN_G
	perso.inventaire.append(bouclier)
	_verifier(perso.equiper_item(bouclier, GameConstants.SlotType.MAIN_G).succes, "Le bouclier s'équipe à gauche")
	_egal(perso.get_attaques_de_la_main_secondaire(), 0, "Un bouclier ne donne aucune attaque secondaire")

	_fin("La main secondaire frappe en plus, à moitié modificateur")


## ⭐⭐⭐ LA PÉNALITÉ DE LA MAIN SECONDAIRE (18 déc. 2026 — demande de l'auteur : « j'aimerais qu'on définisse
## également un “Pénalité attaque main secondaire” — ça permet par la suite des dons améliorant ce style de
## combat »).
##
## Elle se lit comme n'importe quelle STATISTIQUE : la fiche porte la BASE (0 par défaut, donc RIEN ne bouge pour
## tout ce qui existe), et un don, un objet ou un état S'Y AJOUTE — une valeur NÉGATIVE est donc un bonus, et
## c'est exactement ainsi qu'un don améliore ce style, sans une ligne de code de plus.
##
## ⚠️ ELLE NE TOUCHE QUE LE JET DE LA GAUCHE : la droite et les DÉGÂTS servent de témoins dans cet essai, sans
## quoi on ne saurait pas ce qu'on a modifié.
func test_la_penalite_de_la_main_secondaire_ne_touche_que_la_gauche() -> void:
	_debut("La pénalité de la main secondaire ne touche que le jet de la gauche")

	if GameState.get_systeme_de_regles() != GameConstants.SystemeRegles.D20:
		_fin("La pénalité de la main secondaire ne touche que le jet de la gauche")
		return

	var perso := _creer_entite(12, 12)
	var droite := _creer_arme(GameConstants.Abilities.STRENGTH, "1d1")
	var gauche := _creer_arme(GameConstants.Abilities.DEXTERITY, "1d1")
	gauche.emplacement = GameConstants.SlotType.MAIN_G
	perso.inventaire.append(droite)
	perso.inventaire.append(gauche)
	_verifier(perso.equiper_item(droite).succes, "L'arme de droite s'équipe")
	_verifier(perso.equiper_item(gauche, GameConstants.SlotType.MAIN_G).succes, "L'arme de gauche s'équipe")

	# 1. RIEN N'EST ÉCRIT : les deux mains touchent pareil. C'est l'état de TOUT ce qui existe aujourd'hui.
	var droite_avant := perso.get_bonus_attaque_arme()
	var gauche_avant := perso.get_bonus_attaque_arme(true)
	_egal(gauche_avant, droite_avant, "Sans pénalité écrite, les deux mains touchent pareil")
	var degats_avant := perso.get_modificateur_degats_arme(true)

	# 2. UNE PÉNALITÉ DEVIENT UN MALUS DE LA SEULE GAUCHE.
	# ⚠️ Les nombres sont ceux de l'ESSAI, pas du jeu : la valeur écrite sur la fiche est justement ce que
	# l'auteur règlera (une classe de la 3e frappait à quatre, sa variante à deux).
	perso.penalite_main_secondaire = 4
	_egal(perso.get_bonus_attaque_arme(true), gauche_avant - 4, "La pénalité se retire du jet de la gauche")
	_egal(perso.get_bonus_attaque_arme(), droite_avant, "…et la droite ne bouge pas d'un point")
	_egal(
		perso.get_modificateur_degats_arme(true), degats_avant,
		"…ni les DÉGÂTS de la gauche : c'est la TOUCHE que la pénalité corrige"
	)

	# 3. UN DON LA RÉDUIT — c'est tout l'intérêt d'en avoir fait une statistique.
	var don := FicheCapacite.new()
	don.nom = "Combat à deux armes"
	don.type = GameConstants.TypeCapacite.PASSIF
	var effet := _creer_effet_de_stat(GameConstants.EffectTarget.PENALITE_MAIN_SECONDAIRE, "-2")
	var effets: Array[EffetCapacite] = [effet]
	don.effets = effets
	var dons: Array[FicheCapacite] = [don]
	perso.dons = dons
	_egal(
		perso.get_bonus_attaque_arme(true), gauche_avant - 2,
		"Un don qui vise PENALITE_MAIN_SECONDAIRE réduit la pénalité de ce qu'il annonce"
	)
	_egal(perso.get_bonus_attaque_arme(), droite_avant, "…et la droite reste témoin")

	_fin("La pénalité de la main secondaire ne touche que le jet de la gauche")


## ⭐⭐⭐ DEUX BOUCLIERS, UN DANS CHAQUE MAIN — tout est monté ici, aucune entrée du catalogue. La règle est celle
## du CLASSEUR, donc on met la partie en d100 le temps de l'essai et on la rend.
##
## ⚠️⚠️ LE DÉFAUT MESURÉ : `peut_aller_dans` n'ouvrait la GAUCHE qu'à une ARME, et un bouclier — déclaré MAIN_G —
## restait enfermé dans SA main. Le second ne s'ajoutait donc pas au premier : il le REMPLAÇAIT.
## ⚠️ Et la contrepartie se lit sur la fiche (`porte_deux_boucliers`), pas dans un écran : c'est elle que les
## deux boutons d'attaque interrogent pour s'éteindre.
func test_deux_boucliers_ajoutent_leur_defense_et_ferment_l_attaque() -> void:
	_debut("Deux boucliers (un par main) empilent leur défense et ferment l'attaque de base")

	var systeme_d_avant: GameConstants.SystemeRegles = GameState.systeme_de_regles
	GameState.systeme_de_regles = GameConstants.SystemeRegles.D100

	var perso := _creer_entite(12, 12)
	var gauche := FicheItem.new()
	gauche.nom = "Écu de bois"
	gauche.type = GameConstants.TypeItem.BOUCLIER
	gauche.emplacement = GameConstants.SlotType.MAIN_G
	gauche.bonus_classe_armure = 5
	var droite := FicheItem.new()
	droite.nom = "Écu de fer"
	droite.type = GameConstants.TypeItem.BOUCLIER
	droite.emplacement = GameConstants.SlotType.MAIN_G
	droite.bonus_classe_armure = 7

	var defense_nue := perso.get_stat_totale("defense")
	perso.inventaire.append(gauche)
	_verifier(perso.equiper_item(gauche).succes, "Le premier bouclier s'équipe")
	_egal(
		perso.equipement.get(GameConstants.SlotType.MAIN_G), gauche,
		"…dans la main GAUCHE, celle qu'il déclare"
	)
	_egal(perso.get_stat_totale("defense"), defense_nue + 5, "Il ajoute ses 5 points de défense")
	_verifier(not perso.porte_deux_boucliers(), "Un seul bouclier : rien n'est fermé")

	perso.inventaire.append(droite)
	_verifier(perso.equiper_item(droite).succes, "Le SECOND bouclier s'équipe AUSSI")
	_egal(
		perso.equipement.get(GameConstants.SlotType.MAIN_D), droite,
		"…et il a pris la main DROITE : c'est ce qui en fait deux"
	)
	_egal(perso.get_stat_totale("defense"), defense_nue + 12, "Les deux défenses s'ADDITIONNENT")
	_verifier(perso.porte_deux_boucliers(), "La fiche sait que ses deux mains sont prises par sa défense")
	_verifier(
		perso.get_arme_equipee() == null,
		"…et elle ne tient AUCUNE arme : un bouclier n'en est pas une"
	)

	# ⚠️ ET LE RETOUR EN ARRIÈRE COMPTE AUSSI : un seul bouclier rend l'attaque, sans quoi le bouton resterait
	# éteint pour de bon.
	perso.desequiper_slot(GameConstants.SlotType.MAIN_D)
	_verifier(not perso.porte_deux_boucliers(), "Un bouclier retiré, et l'attaque revient")

	GameState.systeme_de_regles = systeme_d_avant
	_fin("Deux boucliers (un par main) empilent leur défense et ferment l'attaque de base")


## ⭐⭐⭐ UN MODIFICATEUR NÉGATIF PASSE TEL QUEL À LA MAIN SECONDAIRE (décision de l'auteur, 10 déc. 2026 :
## « pour l'arrondi si valeur négative on applique juste la valeur (pas de division dans ce cas !) »).
## La moitié ne s'applique donc qu'à un BONUS : frapper de la main gauche n'aggrave pas le malus d'un
## personnage faible — c'est la même lecture que la prise à deux mains, qui ne dégrade jamais un malus
## (voir test_modificateur_negatif_non_degrade).
func test_la_main_secondaire_n_aggrave_pas_un_malus() -> void:
	_debut("Un malus de main secondaire passe tel quel (pas de division)")

	# ⚠️ Force 3 -> modificateur −4. Les deux armes sont LÉGÈRES : au d20, la gauche n'accepte qu'elles.
	var faible := _creer_entite(3, 3)
	var droite := _creer_arme(GameConstants.Abilities.STRENGTH, "1d1", 0,
		GameConstants.TypeDegats.TRANCHANT, [GameConstants.ProprieteArme.LEGERE])
	droite.nom = "Gourdin"
	var gauche := _creer_arme(GameConstants.Abilities.STRENGTH, "1d1", 0,
		GameConstants.TypeDegats.PERFORANT, [GameConstants.ProprieteArme.LEGERE])
	gauche.nom = "Gourdin"
	faible.inventaire.append(droite)
	faible.inventaire.append(gauche)
	_verifier(faible.equiper_item(droite).succes, "L'arme de la droite s'équipe")
	_verifier(faible.equiper_item(gauche).succes, "…et celle de la gauche aussi")

	var entier := faible.get_modificateur_degats_arme()
	_verifier(entier < 0, "Le personnage a bien un modificateur négatif (%d)" % entier)
	_egal(
		faible.get_modificateur_degats_arme(true), entier,
		"La main secondaire applique la VALEUR TELLE QUELLE : %d, sans division" % entier
	)

	# ⚠️ ET LE CHANGEMENT NE TOUCHE QUE LE NÉGATIF : un bonus garde bien sa moitié.
	# Force 18 -> +4 ; la moitié fait 2 (la constante de la règle se lit, jamais recopiée).
	var fort := _creer_entite(18, 10)
	var d_fort := _creer_arme(GameConstants.Abilities.STRENGTH, "1d1", 0,
		GameConstants.TypeDegats.TRANCHANT, [GameConstants.ProprieteArme.LEGERE])
	var g_fort := _creer_arme(GameConstants.Abilities.STRENGTH, "1d1", 0,
		GameConstants.TypeDegats.PERFORANT, [GameConstants.ProprieteArme.LEGERE])
	fort.inventaire.append(d_fort)
	fort.inventaire.append(g_fort)
	fort.equiper_item(d_fort)
	fort.equiper_item(g_fort)
	_egal(
		fort.get_modificateur_degats_arme(true),
		floori(fort.get_modificateur_degats_arme() * GameConstants.BONUS_DEGATS_MAIN_SECONDAIRE),
		"Un BONUS, lui, garde sa moitié"
	)

	_fin("Un malus de main secondaire passe tel quel (pas de division)")


func test_tenue_deux_mains_refusee_sans_versatile() -> void:
	_debut("prise à deux mains d'une arme non versatile")
	var perso := _creer_entite(16, 10)
	_equiper(perso, _creer_arme(GameConstants.Abilities.STRENGTH, "1d1+2"))

	perso.definir_tenue_deux_mains(true)
	_verifier(not perso.est_tenue_deux_mains(), "le drapeau est refusé sans la propriété versatile")
	_egal(perso.get_modificateur_degats_arme(), 3, "aucune majoration de dégâts")

	_fin("prise à deux mains d'une arme non versatile")


func test_modificateur_negatif_non_degrade() -> void:
	_debut("modificateur négatif tenu à deux mains")
	var faible := _creer_entite(1, 10) # Force 1 -> -5
	_equiper(faible, _creer_arme(GameConstants.Abilities.STRENGTH, "1d1", 0, GameConstants.TypeDegats.TRANCHANT, [GameConstants.ProprieteArme.VERSATILE]))

	_egal(faible.get_modificateur_degats_arme(), -5, "modificateur de dégâts de base")
	faible.definir_tenue_deux_mains(true)
	_egal(faible.get_modificateur_degats_arme(), -5, "un modificateur négatif n'empire pas à deux mains")
	_egal(faible.attaquer_avec_arme().degats, 1, "dégâts plancher à 1")

	_fin("modificateur négatif tenu à deux mains")


func test_libelles_du_journal() -> void:
	_debut("libellés du journal")
	_egal(GameConstants.get_abrege_caracteristique(GameConstants.Abilities.STRENGTH), "FOR", "abréviation Force")
	_egal(GameConstants.get_abrege_caracteristique(GameConstants.Abilities.DEXTERITY), "DEX", "abréviation Dextérité")
	_egal(GameConstants.get_abrege_caracteristique(GameConstants.Abilities.NONE), "", "NONE sans abréviation")
	_egal(GameConstants.formater_modificateur(3), "+3", "modificateur positif")
	_egal(GameConstants.formater_modificateur(0), "+0", "modificateur nul")
	_egal(GameConstants.formater_modificateur(-2), "-2", "modificateur négatif")

	var arme := _creer_arme(GameConstants.Abilities.STRENGTH, "1d6", 0, GameConstants.TypeDegats.TRANCHANT, [GameConstants.ProprieteArme.VERSATILE, GameConstants.ProprieteArme.FINESSE])
	_verifier(arme.est_versatile() and arme.est_finesse(), "détection des propriétés")
	_egal(arme.get_nom_proprietes(), "Versatile, Finesse", "noms des propriétés affichables")
	_egal(_creer_arme(GameConstants.Abilities.STRENGTH, "1d6").get_nom_proprietes(), "", "arme sans propriété")

	_fin("libellés du journal")
