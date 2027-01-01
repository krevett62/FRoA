extends Node

## ⭐ LES OBJETS QU'ON SERT EN COMBAT (le bouton « Objets » de l'écran de combat) : c'est la colonne
## « OnUse » du classeur, lue par FicheItem.capacite_utilisation — la potion, la dynamite, l'antidote.
##
## Ce que ces tests protègent :
##   • ce qui entre dans la liste : une capacité ACTIVE, utilisable EN COMBAT, payable PAR L'OBJET ;
##   • ce qui n'y entre pas : un rituel, une capacité passive, un pouvoir qui coûterait un emplacement
##     de sort au buveur (une potion ne fait pas dépenser un sort) ;
##   • l'objet qui a servi : un consommable s'épuise, et UN SEUL exemplaire à la fois.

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


func _porteur() -> FicheEntite:
	var perso := FicheEntite.new()
	perso.nom = "Porteur"
	perso.pv_max = 20
	perso.pv_actuels = 20
	return perso


## Un consommable écrit à la main, avec le pouvoir qu'on veut dessus : le même objet que celui du
## catalogue, sans dépendre d'un fichier. L'identifiant compte : c'est lui qui dit que deux
## exemplaires sont « le même objet » (voir FicheEntite.get_exemplaires_de).
func _consommable(nom: String, cap: FicheCapacite) -> FicheItem:
	var item := FicheItem.new()
	item.id = nom.to_lower().replace(" ", "_")
	item.nom = nom
	item.type = GameConstants.TypeItem.CONSOMMABLE
	# Un consommable s'EMPILE : c'est ce que les essais ci-dessous éprouvent (deux exemplaires font une pile).
	item.empilable = true
	item.max_pile = 5
	var capacites: Array[FicheCapacite] = []
	if cap != null:
		capacites.append(cap)
	item.capacite_utilisation = capacites
	return item


func _pouvoir(nom: String, cout: GameConstants.AbilityCost = GameConstants.AbilityCost.ATWILL) -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.id = nom.to_lower().replace(" ", "_")
	cap.nom = nom
	cap.cost = cout
	cap.type = GameConstants.TypeCapacite.ACTIF
	cap.cible = GameConstants.Target.SELF
	return cap


## ==============================================================================
## 1. LE VRAI MONOMATE DU CLASSEUR
## ==============================================================================

## ⚠️ Ce test tient AUSSI la donnée : l'import a rangé le « OnUse » du classeur dans
## capacite_utilisation, et le pouvoir de la potion est À VOLONTÉ — sans quoi un objet ne pourrait
## pas le payer (voir FicheEntite._capacite_payable_par_un_objet).
func test_le_monomate_du_catalogue() -> void:
	_debut("Le Monomate du classeur est servable")

	var monomate: FicheItem = load("res://Resources/Items/d100_ps4/monomate.tres")
	_verifier(monomate != null, "Le Monomate existe dans le catalogue")
	if monomate == null:
		_fin("Le Monomate du classeur est servable")
		return

	_egal(monomate.type, GameConstants.TypeItem.CONSOMMABLE, "Le Monomate est un consommable")
	_egal(monomate.capacite_utilisation.size(), 1, "Il porte un pouvoir d'usage")
	_verifier(monomate.est_consommable(), "…et il s'épuise en servant")

	var perso := _porteur()
	perso.inventaire.append(monomate.creer_copie())

	var utilisations := perso.get_utilisations_disponibles()
	_egal(utilisations.size(), 1, "Le sac propose son pouvoir")
	if utilisations.size() == 1:
		_egal(utilisations[0]["capacite"].nom, "Monomate", "…et c'est bien le pouvoir du Monomate")

	# ⭐ La raison d'être de cette liste : un objet du SAC n'est pas une capacité connue, parce que
	# les capacités connues ne regardent que les objets PORTÉS (voir get_toutes_capacites).
	_verifier(
		not perso.get_capacites_connues().has(perso.inventaire[0].capacite_utilisation[0]),
		"Un objet du sac n'est pas une capacité connue"
	)

	# Le pouvoir du classeur ne coûte rien au personnage : c'est l'objet qui paie.
	_egal(
		perso.get_cout_effectif(perso.inventaire[0].capacite_utilisation[0]),
		GameConstants.AbilityCost.ATWILL,
		"Le pouvoir d'usage du classeur est à volonté"
	)

	_fin("Le Monomate du classeur est servable")


## ==============================================================================
## 2. LES FILTRES DE LA LISTE
## ==============================================================================

func test_les_filtres_de_la_liste() -> void:
	_debut("Un objet ne propose que ce qui se lance en combat et se paie tout seul")

	var perso := _porteur()

	# Ce qui entre : un pouvoir de soin ordinaire, à volonté.
	perso.inventaire.append(_consommable("Potion", _pouvoir("Soin léger")))
	_egal(perso.get_utilisations_disponibles().size(), 1, "Le consommable ordinaire est proposé")

	# ⭐⭐⭐ CE QUI ENTRE DEPUIS LA REFONTE : un pouvoir qui coûte un EMPLACEMENT DE SORT, porté par un
	# parchemin. L'objet paie en disparaissant, donc la capacité GARDE son coût réel — c'est ce qui
	# supprime le doublon (demande de l'auteur, 10 déc. 2026 : « pour un parchemin ou une baguette
	# contenant un sort cela oblige à dupliquer la ressource de capacité »).
	var parchemin := _consommable("Parchemin", _pouvoir("Boule de feu", GameConstants.AbilityCost.SLOT))
	perso.inventaire.append(parchemin)
	_egal(perso.get_utilisations_disponibles().size(), 2, "Un consommable sert le vrai sort, quel que soit son coût")
	_verifier(
		perso.peut_utiliser_objet(parchemin, parchemin.capacite_utilisation[0]),
		"…et c'est l'OBJET qui paie, jamais le porteur"
	)

	# Un RITUEL ne se lance pas en combat (voir FicheCapacite.est_utilisable_en_combat).
	var rituel := _pouvoir("Bénédiction")
	rituel.rituel = true
	perso.inventaire.append(_consommable("Encens", rituel))
	_egal(perso.get_utilisations_disponibles().size(), 2, "Un rituel reste hors de la liste de combat")

	# Une capacité PASSIVE ne se lance pas : elle modifie le personnage.
	var passif := _pouvoir("Peau de pierre")
	passif.type = GameConstants.TypeCapacite.PASSIF
	perso.inventaire.append(_consommable("Talisman", passif))
	_egal(perso.get_utilisations_disponibles().size(), 2, "Une capacité passive ne se lance pas")

	# Et un objet qui n'est pas au sac n'est pas servable, même si son pouvoir est le bon.
	var ailleurs := _consommable("Potion d'un autre", _pouvoir("Soin léger"))
	_verifier(
		not perso.peut_utiliser_objet(ailleurs, ailleurs.capacite_utilisation[0]),
		"Un objet qui n'est pas au sac n'est pas servable"
	)
	_egal(perso.get_exemplaires_de(ailleurs), 0, "Le sac ne le compte pas non plus")

	_fin("Un objet ne propose que ce qui se lance en combat et se paie tout seul")


## ==============================================================================
## 3. L'OBJET QUI SERT DISPARAÎT
## ==============================================================================

func test_l_objet_qui_sert_disparait() -> void:
	_debut("Servir un consommable en consomme UN exemplaire")

	var perso := _porteur()
	var modele := _consommable("Monomate", _pouvoir("Monomate"))
	var premiere := modele.creer_copie()
	var seconde := modele.creer_copie()
	perso.inventaire.append(premiere)
	perso.inventaire.append(seconde)

	_egal(perso.get_exemplaires_de(premiere), 2, "Deux exemplaires identiques se comptent ensemble")

	# ⭐ LA LISTE NE MONTRE PAS LA PILE : deux exemplaires identiques font UNE ligne — c'est le
	# nombre qui se lit à côté (« ×2 »), sinon on lirait deux fois le même nom et l'on croirait à
	# deux choix différents (voir FicheEntite.get_utilisations_disponibles).
	_egal(perso.get_utilisations_disponibles().size(), 1, "Deux exemplaires identiques ne font qu'une ligne")

	_verifier(perso.epuiser_objet(premiere), "Servir l'objet le consomme")
	_egal(perso.inventaire.size(), 1, "Un exemplaire a quitté le sac")
	_verifier(not perso.inventaire.has(premiere), "C'est bien celui qu'on a servi qui est parti")
	_egal(perso.get_exemplaires_de(seconde), 1, "Il en reste un seul")

	# Un objet que son TYPE ne dit pas consommable ne s'épuise pas en servant.
	var dague := FicheItem.new()
	dague.id = "dague"
	dague.nom = "Dague"
	dague.type = GameConstants.TypeItem.ARME
	perso.inventaire.append(dague)
	_verifier(not perso.epuiser_objet(dague), "Une arme ne s'épuise pas")
	_egal(perso.inventaire.size(), 2, "…et elle reste au sac")

	# Sans objet, rien ne casse.
	_verifier(not perso.epuiser_objet(null), "Sans objet, rien à consommer")

	_fin("Servir un consommable en consomme UN exemplaire")


## ==============================================================================
## L'OBJET QU'ON PORTE SERT SES POUVOIRS
## ==============================================================================

## ⭐⭐⭐ DÉFAUT SIGNALÉ PAR L'AUTEUR (10 déc. 2026) : « je n'ai pas les pouvoirs du bâton de débug (pourtant
## équipé en main droite) sur mon mage dans le menu objets (je n'ai que les parchemins) ». La liste ne
## regardait que le SAC : un objet à la main n'est pourtant pas ailleurs, et ses pouvoirs se lancent comme
## ceux d'une potion du sac.
func test_un_objet_porte_sert_ses_pouvoirs() -> void:
	_debut("Un objet porté sert ses pouvoirs comme un objet du sac")

	var perso := _porteur()
	var baton := FicheItem.new()
	baton.id = "baton_grave"
	baton.nom = "Bâton gravé"
	baton.emplacement = GameConstants.SlotType.MAIN_D
	var pouvoirs: Array[FicheCapacite] = [_pouvoir("Trait de feu")]
	baton.capacite_utilisation = pouvoirs
	perso.inventaire.append(baton)

	_egal(perso.get_utilisations_disponibles().size(), 1, "L'objet se propose avant d'être porté")
	var resultat := perso.equiper_item(baton)
	_verifier(bool(resultat.get("succes", false)), "Le bâton se met en main droite")
	_egal(perso.get_utilisations_disponibles().size(), 1, "…et il se propose ENCORE une fois porté")
	_verifier(perso.peut_utiliser_objet(baton, baton.capacite_utilisation[0]),
		"Son pouvoir est servable depuis la main")
	_verifier(perso.est_equipe(baton), "Et le bâton est bien porté, pas resté au sac")

	# ⭐⭐⭐ ET SES POUVOIRS OCTROYÉS AUSSI — c'est exactement le cas du bâton de l'auteur : ses trois sorts ne
	# sont pas des « capacités d'utilisation » (ce qu'on LANCE, comme le sort d'un parchemin), mais des
	# capacités qu'il DONNE à son porteur. ⚠️ Elles ne comptent que PORTÉES : un bâton au sac ne donne rien à
	# personne (même règle que get_toutes_capacites et get_objet_octroyant, qui ne regardent que l'équipement).
	var octroyant := FicheItem.new()
	octroyant.id = "baton_des_trois_sorts"
	octroyant.nom = "Bâton des trois sorts"
	octroyant.emplacement = GameConstants.SlotType.MAIN_G
	var octroyes: Array[FicheCapacite] = [_pouvoir("Projectile magique")]
	octroyant.capacites_octroyees = octroyes
	perso.inventaire.append(octroyant)
	_egal(perso.get_utilisations_disponibles().size(), 1,
		"Au sac, les pouvoirs octroyés ne comptent pas")
	_verifier(not perso.peut_utiliser_objet(octroyant, octroyes[0]), "…et ils ne sont pas servables")
	_verifier(bool(perso.equiper_item(octroyant).get("succes", false)), "Le bâton se met en main gauche")
	_egal(perso.get_utilisations_disponibles().size(), 2, "Porté, ses pouvoirs comptent (un par bâton)")
	_verifier(perso.peut_utiliser_objet(octroyant, octroyes[0]), "…et son pouvoir est servable")
	_verifier(perso.peut_lancer(octroyes[0]), "…comme depuis la liste des sorts (l'objet paie)")

	# ⚠️ CE QUI N'EST NI AU SAC NI PORTÉ RESTE DEHORS : la porte ne s'ouvre pas à tout le monde.
	var avant := perso.get_utilisations_disponibles().size()
	var ailleurs := _consommable("Anneau d'un autre", _pouvoir("Trait de feu"))
	_verifier(not perso.peut_utiliser_objet(ailleurs, ailleurs.capacite_utilisation[0]),
		"Un objet qui n'est ni au sac ni porté n'est pas servable")
	_egal(perso.get_utilisations_disponibles().size(), avant, "…et il ne s'ajoute pas à la liste")

	_fin("Un objet porté sert ses pouvoirs comme un objet du sac")


## ==============================================================================
## L'OBJET N'EST PAS UN SORT : IL VIT DANS LE MENU DES OBJETS
## ==============================================================================

## ⭐⭐⭐ RETOUR DE L'AUTEUR (16 déc. 2026, ses mots) : « Les objets apparaissent toujours dans les deux sous-menus
## (sorts & capacités et objets) avec des notations différentes... les objets doivent être au menu objet uniquement ».
##
## ⚠️⚠️ LE DÉFAUT QU'ON FERME : le menu « Sorts et capacités » du combat classique lit
## get_capacites_a_proposer_en_combat(), qui parcourt TOUTES les capacités connues — y compris celles qu'un objet
## OCTROIE ou sert (les trois sorts d'un bâton, le pouvoir d'une arme). Le même pouvoir apparaissait donc DEUX
## FOIS : là sous le nom du pouvoir et son coût, ici sous le nom de l'objet et son emplacement.
##
## ⭐ L'ESSAI MONTE SES PROPRES OBJETS ET SES PROPRES POUVOIRS (aucune donnée du catalogue n'est lue), et il éprouve
## les DEUX faces de la règle :
##   • le défaut ne change pas : les écrans qui n'ont qu'UNE liste (le plateau, l'IA) gardent tout ;
##   • `true` écarte ce que la liste d'objets propose déjà — mais SEULEMENT ce que la fiche ne porte pas elle-même.
func test_un_pouvoir_d_objet_ne_double_plus_la_liste_des_sorts() -> void:
	var nom := "Un pouvoir qu'un objet porte n'apparaît plus dans la liste des capacités"
	_debut(nom)

	var perso := _porteur()
	var sort_du_personnage := _pouvoir("Trait de feu")
	perso.capacites_innées.append(sort_du_personnage)

	# ⭐ LE POUVOIR PORTÉ, CELUI DONT IL PARLAIT : un bâton ÉQUIPÉ qui octroie son sort.
	# ⚠️ C'est ainsi qu'un objet entre dans les capacités connues (voir get_toutes_capacites) : le grimoire, les
	# sorts innés, et les capacités OCTROYÉES par ce qu'on PORTE. Un consommable resté au sac, lui, n'y entre jamais —
	# son pouvoir n'existe que par lui, et c'est la liste des objets qui le propose (vérifié plus bas).
	var baton := FicheItem.new()
	baton.id = "baton_de_l_essai"
	baton.nom = "Bâton de l'essai"
	var pouvoir_de_l_objet := _pouvoir("Éclair du bâton")
	var octroyees: Array[FicheCapacite] = [pouvoir_de_l_objet]
	baton.capacites_octroyees = octroyees
	perso.equipement[GameConstants.SlotType.DEUX_MAINS] = baton

	var toutes: Array[FicheCapacite] = perso.get_capacites_a_proposer_en_combat()
	var propres: Array[FicheCapacite] = perso.get_capacites_a_proposer_en_combat(true)

	_verifier(toutes.has(pouvoir_de_l_objet), "Sans le drapeau, la liste contient le pouvoir du bâton porté (le plateau n'a qu'une liste)")
	_verifier(toutes.has(sort_du_personnage), "…et celui que le personnage sait")
	_egal(propres.has(pouvoir_de_l_objet), false, "Avec le drapeau, le pouvoir du bâton n'y est plus : il vit dans la liste des objets")
	_verifier(propres.has(sort_du_personnage), "…et celui du personnage y reste : sa liste de sorts est bien la sienne")

	# ⭐⭐ ET L'OBJET RESTE SERVIBLE : on l'écarte de la liste des sorts parce que la liste des OBJETS le propose —
	# le retirer des deux le rendrait inutilisable, ce qui serait bien pire que le doublon.
	var utilisations := perso.get_utilisations_disponibles()
	_egal(utilisations.size(), 1, "Le bâton porté propose bien son pouvoir, lui")
	if utilisations.size() == 1:
		_egal(
			utilisations[0]["capacite"], pouvoir_de_l_objet,
			"…avec exactement le pouvoir dont on vient de le retirer"
		)

	# ⭐⭐ UN CONSOMMABLE DU SAC, LUI, N'EST DANS AUCUNE LISTE DE CAPACITÉS — seulement dans celle des objets.
	var potion := _consommable("Potion de l'essai", _pouvoir("Soin de l'essai"))
	perso.inventaire.append(potion)
	_egal(
		perso.get_capacites_a_proposer_en_combat().has(potion.capacite_utilisation[0]), false,
		"Le pouvoir d'un consommable du sac n'entre pas dans la liste des capacités"
	)
	_egal(perso.get_utilisations_disponibles().size(), 2, "…mais la liste des objets, elle, le propose")

	# ⭐⭐⭐ ET LA FICHE ELLE-MÊME : `get_capacites_propres` est ce qui distingue « à moi » de « par l'objet ».
	_verifier(
		perso.get_capacites_connues().has(pouvoir_de_l_objet),
		"Un objet porté ajoute bien son pouvoir aux capacités connues"
	)
	_egal(
		perso.get_capacites_propres().has(pouvoir_de_l_objet), false,
		"…mais la fiche ne le compte pas comme sien : il n'est pas au grimoire"
	)

	_fin(nom)


## ⭐⭐⭐ ET LA LIGNE DU MENU DES OBJETS (demande de l'auteur, 16 déc. 2026, ses mots : « "Wood cane (2H) — À
## VOLONTÉ" oui tu peux mettre ce genre de notation c'est parfait »).
##
## ⚠️⚠️ ELLE REPREND LA NOTATION DE LA LISTE DES SORTS, ET DE LA MÊME SOURCE (`FicheEntite.get_cout_texte`) : un
## objet ne s'écrit donc pas autrement qu'un sort, et une correction du coût vaudra pour les deux listes.
## ⚠️ L'essai lit le coût attendu PAR LA MÊME PORTE QUE L'ÉCRAN : il n'écrit nulle part « à volonté » ni « 15 mana ».
## ⚠️ L'écran est monté NU (`(load(...) as GDScript).new()`) : nommer une ligne d'objet ne demande ni arbre de scène
## ni partie en cours — seulement la fiche et l'objet.
func test_la_ligne_d_un_objet_porte_son_cout() -> void:
	var nom := "La ligne d'un objet dit son nom, son compte et le coût du pouvoir qu'il sert"
	_debut(nom)

	var ecran: Variant = (load("res://Scenes/Battle/combat.gd") as GDScript).new()
	var perso := _porteur()
	var gratuit := _pouvoir("Éclair du bâton", GameConstants.AbilityCost.ATWILL)
	var objet := _consommable("Bâton de l'essai", gratuit)

	var attendu := perso.get_cout_texte(gratuit)
	_egal(
		ecran._libelle_objet(perso, objet, gratuit),
		"%s — %s" % [objet.get_nom_affiche(), attendu],
		"La ligne est le nom de l'objet, puis le coût du pouvoir — la notation de la liste des sorts"
	)

	# ⭐⭐ PLUSIEURS EXEMPLAIRES : le compte s'intercale AVANT le coût, sinon on ne saurait plus lequel des deux
	# nombres veut dire quoi. ⚠️ Le compte vient du SAC (voir FicheEntite.get_exemplaires_de) : on y met donc
	# l'objet, et un second exemplaire du même identifiant.
	perso.inventaire.append(objet)
	perso.inventaire.append(_consommable("Bâton de l'essai", gratuit))
	_egal(
		ecran._libelle_objet(perso, objet, gratuit),
		"%s ×2 — %s" % [objet.get_nom_affiche(), attendu],
		"Deux exemplaires : le compte s'écrit avant le coût"
	)

	# ⭐⭐⭐ ET UN POUVOIR QU'ON PAIE SE DIT AUSSI : la notation n'est pas réservée au « à volonté ».
	var cher := _pouvoir("Grosse boule", GameConstants.AbilityCost.MP)
	cher.cout_mana = 15
	var parchemin := _consommable("Parchemin de l'essai", cher)
	_egal(
		ecran._libelle_objet(perso, parchemin, cher),
		"%s — %s" % [parchemin.get_nom_affiche(), perso.get_cout_texte(cher)],
		"…et un objet qui coûte quelque chose le dit pareillement"
	)

	ecran.free()
	_fin(nom)


## ==============================================================================
## LA PILE A UN PLAFOND (`FicheItem.empilable` / `max_pile`)
## ==============================================================================

## Un objet empilable s'arrête à `max_pile` exemplaires dans le sac (`recevoir_item`, `Charge.peut_recevoir`) ;
## un objet NON empilable ne forme jamais de pile : chaque exemplaire se compte seul.
func test_la_pile_a_un_plafond() -> void:
	_debut("Un objet empilable s'arrête à max_pile exemplaires ; un non empilable ne fait jamais de pile")

	var perso := _porteur()
	var fiole := _consommable("Potion d'essai", _pouvoir("Soin d'essai"))
	_verifier(fiole.empilable, "Le consommable d'essai est empilable")
	_egal(fiole.get_taille_de_pile_max(), fiole.max_pile, "La taille de pile est celle que la fiche déclare")

	var plafond: int = fiole.get_taille_de_pile_max()
	for index in range(plafond):
		_verifier(perso.recevoir_item(fiole.creer_copie()),
			"L'exemplaire %d entre dans le sac" % (index + 1))
	_egal(perso.get_exemplaires_de(fiole), plafond, "Le sac tient exactement la pile pleine")
	_egal(perso.get_utilisations_disponibles().size(), 1, "La pile entière ne fait qu'une ligne servable")

	var en_trop := fiole.creer_copie()
	_verifier(not perso.recevoir_item(en_trop), "Un exemplaire de plus est refusé (la pile est pleine)")
	_egal(perso.get_exemplaires_de(fiole), plafond, "…et le sac n'a pas bougé")
	_verifier(not Charge.peut_recevoir(perso, en_trop), "…et Charge.peut_recevoir répond non aussi")

	# Non empilable : deux exemplaires identiques ne comptent pas ensemble, et rien ne les plafonne.
	var epee := FicheItem.new()
	epee.id = "epee_d_essai"
	epee.nom = "Épée d'essai"
	_verifier(not epee.empilable, "Une arme n'est pas empilable")
	_verifier(perso.recevoir_item(epee), "La première épée entre dans le sac")
	_verifier(perso.recevoir_item(epee.creer_copie()), "…et une seconde épée identique aussi")
	_egal(perso.get_exemplaires_de(epee), 1, "Deux épées identiques ne font pas une pile : chacune se compte seule")

	_fin("Un objet empilable s'arrête à max_pile exemplaires ; un non empilable ne fait jamais de pile")
