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

	var utilisations := perso.get_utilisations_du_sac()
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
	_egal(perso.get_utilisations_du_sac().size(), 1, "Le consommable ordinaire est proposé")

	# ⭐⭐⭐ CE QUI ENTRE DEPUIS LA REFONTE : un pouvoir qui coûte un EMPLACEMENT DE SORT, porté par un
	# parchemin. L'objet paie en disparaissant, donc la capacité GARDE son coût réel — c'est ce qui
	# supprime le doublon (demande de l'auteur, 10 déc. 2026 : « pour un parchemin ou une baguette
	# contenant un sort cela oblige à dupliquer la ressource de capacité »).
	var parchemin := _consommable("Parchemin", _pouvoir("Boule de feu", GameConstants.AbilityCost.SLOT))
	perso.inventaire.append(parchemin)
	_egal(perso.get_utilisations_du_sac().size(), 2, "Un consommable sert le vrai sort, quel que soit son coût")
	_verifier(
		perso.peut_utiliser_objet(parchemin, parchemin.capacite_utilisation[0]),
		"…et c'est l'OBJET qui paie, jamais le porteur"
	)

	# Un RITUEL ne se lance pas en combat (voir FicheCapacite.est_utilisable_en_combat).
	var rituel := _pouvoir("Bénédiction")
	rituel.rituel = true
	perso.inventaire.append(_consommable("Encens", rituel))
	_egal(perso.get_utilisations_du_sac().size(), 2, "Un rituel reste hors de la liste de combat")

	# Une capacité PASSIVE ne se lance pas : elle modifie le personnage.
	var passif := _pouvoir("Peau de pierre")
	passif.type = GameConstants.TypeCapacite.PASSIF
	perso.inventaire.append(_consommable("Talisman", passif))
	_egal(perso.get_utilisations_du_sac().size(), 2, "Une capacité passive ne se lance pas")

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
	# deux choix différents (voir FicheEntite.get_utilisations_du_sac).
	_egal(perso.get_utilisations_du_sac().size(), 1, "Deux exemplaires identiques ne font qu'une ligne")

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
