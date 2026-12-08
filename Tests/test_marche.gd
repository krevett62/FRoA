extends Node

## Le commerce : prix d'achat et de revente, catalogue de la boutique, transactions.
## Toutes les règles sont dans `Marche` ; les écrans ne font qu'afficher et débiter.
##
## Comme pour le repos et l'entraînement, `acheter()` et `vendre()` ne touchent PAS à
## l'or de GameState : ils annoncent ce qu'il faut débiter ou encaisser.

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


func _creer_item(nom: String, valeur: int, vendable: bool = true) -> FicheItem:
	var item := FicheItem.new()
	item.id = nom.to_lower().replace(" ", "_")
	item.nom = nom
	item.valeur_or = valeur
	item.sellable = vendable
	return item


## ==============================================================================
## 1. LES PRIX
## ==============================================================================

func test_prix() -> void:
	_debut("Prix d'achat et de revente")

	var epee := _creer_item("Épée courte", 100)
	_egal(Marche.prix_achat(epee), 100, "Le marchand vend à la valeur de l'objet")
	_egal(Marche.prix_vente(epee), 40, "Il reprend à 40 % de la valeur")
	_egal(Marche.TAUX_VENTE, 0.4, "Le taux de reprise est annoncé par les règles")

	# Acheter puis revendre coûte toujours de l'or : c'est ce qui empêche le commerce infini
	_verifier(Marche.prix_vente(epee) < Marche.prix_achat(epee), "La revente rapporte moins que l'achat")

	# Un objet de faible valeur rapporte au moins 1 po (jamais de transaction à zéro)
	var caillou := _creer_item("Caillou", 2)
	_egal(Marche.prix_vente(caillou), 1, "Un objet à 2 po se reprend 1 po (arrondi vers le bas, minimum 1)")

	# Les objets sans valeur ne s'achètent ni ne se revendent
	var bibelot := _creer_item("Bibelot", 0)
	_egal(Marche.prix_achat(bibelot), 0, "Un objet sans valeur ne s'achète pas")
	_egal(Marche.prix_vente(bibelot), 0, "…et ne se revend pas")

	# Une quête ou un objet maudit peut être marqué non vendable
	var quete := _creer_item("Amulette du roi", 500, false)
	_verifier(not Marche.peut_vendre(quete), "Un objet non vendable est refusé")
	_egal(Marche.prix_vente(quete), 0, "…et ne vaut rien à la revente")
	_egal(Marche.prix_achat(quete), 500, "…mais reste achetable")

	_verifier(not Marche.peut_vendre(null), "Aucun objet, aucune revente")
	_egal(Marche.prix_achat(null), 0, "…et aucun achat")

	_fin("Prix d'achat et de revente")


## ==============================================================================
## 2. ACHETER
## ==============================================================================

func test_acheter() -> void:
	_debut("Acheter")

	var modele := _creer_item("Cotte de mailles", 150)
	_verifier(Marche.peut_acheter(modele, 150), "150 po suffisent pour un objet à 150")
	_verifier(not Marche.peut_acheter(modele, 149), "149 po ne suffisent pas")

	var pauvre := Marche.acheter(modele, 100)
	_verifier(not pauvre.succes, "Sans assez d'or, l'achat échoue")
	_egal(pauvre.cout, 150, "Le prix réclamé est annoncé")
	_verifier(pauvre.message.contains("manque"), "Le message dit ce qui manque : %s" % pauvre.message)

	var achat := Marche.acheter(modele, 1000)
	_verifier(achat.succes, "Avec assez d'or, l'achat réussit")
	_egal(achat.cout, 150, "Le coût est celui du marchand")

	# On reçoit une COPIE : le modèle de la boutique ne doit jamais être remis tel quel
	var recu: FicheItem = achat.item
	_verifier(recu != null, "L'achat remet un objet")
	if recu != null:
		_verifier(recu != modele, "L'objet remis est une copie, pas le modèle de la boutique")
		_egal(recu.nom, modele.nom, "…avec le même nom")
		_egal(recu.valeur_or, modele.valeur_or, "…et la même valeur")
		# Modifier l'exemplaire possédé ne doit pas toucher la boutique
		recu.nom = "Renommé"
		_egal(modele.nom, "Cotte de mailles", "La boutique n'a pas été modifiée")

	# Les règles n'écrivent pas l'or : c'est l'écran qui débite
	GameState.gold = 500
	Marche.acheter(modele, GameState.gold)
	_egal(GameState.gold, 500, "acheter() n'a pas débité GameState : c'est à l'appelant de le faire")

	_fin("Acheter")


## ==============================================================================
## 3. VENDRE
## ==============================================================================

func test_vendre() -> void:
	_debut("Vendre")

	var butin := _creer_item("Dague rouillée", 12)
	var vente := Marche.vendre(butin)
	_verifier(vente.succes, "Un objet vendable se revend")
	_egal(vente.gain, 4, "Le gain est la part du marchand (12 × 0,4 = 4,8 → 4)")

	var refus := Marche.vendre(_creer_item("Relique de quête", 300, false))
	_verifier(not refus.succes, "Un objet non vendable est refusé")
	_egal(refus.gain, 0, "…et ne rapporte rien")
	_verifier(not refus.message.is_empty(), "Le refus est expliqué : %s" % refus.message)

	GameState.gold = 50
	Marche.vendre(butin)
	_egal(GameState.gold, 50, "vendre() n'a pas encaissé pour nous : c'est à l'appelant de le faire")

	_fin("Vendre")


## ==============================================================================
## 4. LE CATALOGUE DE LA BOUTIQUE
## ==============================================================================

func test_catalogue() -> void:
	_debut("Catalogue de la boutique")

	var catalogue := Marche.get_catalogue()
	_verifier(catalogue.size() >= 1, "Le catalogue reprend les objets de %s" % Marche.DOSSIER_CATALOGUE)

	var cher: int = -1
	var tous_achetables := true
	for item in catalogue:
		_verifier(item.nom.length() > 0, "Chaque objet du catalogue a un nom")
		if item.valeur_or <= 0:
			tous_achetables = false
		if item.valeur_or < cher:
			_verifier(false, "Le catalogue devrait être trié du moins cher au plus cher (%s après %d)" % [item.nom, cher])
		cher = item.valeur_or
	_verifier(tous_achetables, "Aucun objet sans valeur dans une boutique")

	# Tout ce qui est en boutique doit pouvoir être acheté avec assez d'or
	if not catalogue.is_empty():
		_verifier(Marche.peut_acheter(catalogue[0], catalogue[0].valeur_or), "Le premier objet est achetable")

	_fin("Catalogue de la boutique")


## ==============================================================================
## 5. CE QUE LA GUILDE PEUT REVENDRE
## ==============================================================================

func test_revendables() -> void:
	_debut("Inventaire revendable")

	var inventaire: Array[FicheItem] = [
		_creer_item("Épée courte", 100),
		_creer_item("Sellette", 0),
		_creer_item("Chevalière du roi", 400, false),
		_creer_item("Cotte de mailles", 150),
	]

	var revendables := Marche.get_revendables(inventaire)
	_egal(revendables.size(), 2, "Seuls les objets vendables et valorisés sont repris")
	_egal(revendables[0].nom, "Cotte de mailles", "Le plus cher en premier")
	_egal(revendables[1].nom, "Épée courte", "…puis le moins cher")

	var vide: Array[FicheItem] = []
	_egal(Marche.get_revendables(vide).size(), 0, "Sans rien à vendre, la liste est vide")

	_fin("Inventaire revendable")
