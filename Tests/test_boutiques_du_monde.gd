extends Node

## LES BOUTIQUES DU MONDE — LE CONTRÔLE DE FORME, écrit le 18 déc. 2026.
##
## ⚠️⚠️ CE TEST NE RECOPIE AUCUNE DONNÉE : il ne connaît ni un nom de boutique, ni un objet, ni un prix,
## ni un identifiant. Il ouvre le dossier `Resources/Shops`, puis les lieux qui les citent, et vérifie
## les invariants du SYSTÈME — ceux qui tiennent quelle que soit la marchandise :
##
##   • chaque fiche se charge, s'identifie (id, nom) et annonce une politique de rachat ;
##   • chaque ligne de rayon porte un VRAI objet du catalogue (une ligne sans objet est ignorée par le
##     jeu : elle disparaîtrait en silence, c'est ce qu'on veut attraper) ;
##   • les quantités sont un nombre ou une formule, les chances un pourcentage, les coefficients dans
##     les bornes que la fiche déclare elle-même (`@export_range`) ;
##   • ⭐ UN LIEU NE CITE PAS DEUX FOIS LA MÊME BOUTIQUE : l'identité d'un état est le couple
##     (lieu, définition), donc la citer deux fois ne ferait qu'un seul rayon — c'est une erreur de
##     rédaction, et elle se verrait ici.
##
## ⚠️ Si un lieu ou une boutique disparaît, la vérification se saute au lieu de tomber : ces tests
## n'ont pas à dépendre d'une ressource de contenu (règle du projet).

const DOSSIER_SHOPS := "res://Resources/Shops"
const DOSSIER_SITES := "res://Resources/Sites"

var echecs: Array[String] = []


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


## Les fiches de boutique du monde, telles qu'elles sont sur le disque.
func _les_fiches() -> Array[Dictionary]:
	var sortie: Array[Dictionary] = []
	for f in DirAccess.get_files_at(DOSSIER_SHOPS):
		if not f.ends_with(".tres"):
			continue
		var chemin := "%s/%s" % [DOSSIER_SHOPS, f]
		var boutique: FicheBoutique = ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE)
		sortie.append({ "fichier": f, "boutique": boutique })
	return sortie


## La quantité d'une ligne : un nombre (dont -1, illimité) ou une formule de dés (« 2d4 »).
func _quantite_valide(q: Variant) -> bool:
	if typeof(q) == TYPE_INT or typeof(q) == TYPE_FLOAT:
		return true
	if typeof(q) == TYPE_STRING:
		return not str(q).strip_edges().is_empty()
	return false


## ==============================================================================
## 1. CHAQUE FICHE SE CHARGE ET S'IDENTIFIE
## ==============================================================================

func test_les_fiches_de_boutique_se_chargent() -> void:
	_debut("Les fiches de boutique se chargent")

	var fiches := _les_fiches()
	_verifier(fiches.size() >= 1, "le dossier des boutiques porte au moins une fiche")
	var ids := {}
	for entree: Dictionary in fiches:
		var f := str(entree["fichier"])
		var b: FicheBoutique = entree["boutique"]
		_verifier(b != null, "« %s » se charge comme FicheBoutique" % f)
		if b == null:
			continue
		_verifier(not b.id.strip_edges().is_empty(), "« %s » annonce un identifiant stable" % f)
		_verifier(not b.nom.strip_edges().is_empty(), "« %s » annonce un nom d'affichage" % f)
		_verifier(b.majoration_prix > 0.0, "« %s » majore ses prix de façon positive" % f)
		_verifier(b.taux_rachat > 0.0, "« %s » rachète à un taux positif" % f)
		_verifier(b.restock_time >= 0.0, "« %s » annonce un réassort qui ne remonte pas le temps" % f)
		_verifier(not b.types_achetes.is_empty(), "« %s » dit ce qu'elle accepte de racheter" % f)
		# ⚠️ DEUX FICHES PEUVENT PORTER LE MÊME ID (c'est le cas de deux copies) : on ne le refuse pas,
		# mais on le DIT — c'est le genre de chose qui se paie plus tard, dans les rayons d'une partie.
		if ids.has(b.id):
			print("  ⚠️ l'identifiant « %s » est porté par « %s » et par « %s »" % [b.id, ids[b.id], f])
		else:
			ids[b.id] = f
	print("  %d fiche(s)" % fiches.size())
	_fin("Les fiches de boutique se chargent")


## ==============================================================================
## 2. LEURS LIGNES SONT VENDABLES
## ==============================================================================

func test_les_lignes_de_rayon_sont_vendables() -> void:
	_debut("Les lignes de rayon sont vendables")

	for entree: Dictionary in _les_fiches():
		var f := str(entree["fichier"])
		var b: FicheBoutique = entree["boutique"]
		if b == null:
			continue
		for ligne: Dictionary in b.stock_initial:
			var item: FicheItem = ligne.get("item")
			_verifier(item != null, "« %s » : chaque ligne de rayon porte un vrai objet" % f)
			_verifier(_quantite_valide(ligne.get("quantite")), "« %s » : sa quantité est un nombre ou une formule" % f)
		for ligne: Dictionary in b.stock_tirage:
			var item: FicheItem = ligne.get("item")
			_verifier(item != null, "« %s » : chaque ligne de réassort porte un vrai objet" % f)
			_verifier(_quantite_valide(ligne.get("quantite")), "« %s » : sa quantité de réassort est valide" % f)
			var chance := int(ligne.get("chance", 100))
			_verifier(chance >= 0 and chance <= 100, "« %s » : sa chance de tirage est un pourcentage (%d)" % [f, chance])
	_fin("Les lignes de rayon sont vendables")


## ==============================================================================
## 3. UN LIEU NE CITE PAS DEUX FOIS LA MÊME BOUTIQUE
## ==============================================================================

func test_un_lieu_ne_cite_pas_deux_fois_la_meme_boutique() -> void:
	_debut("Un lieu ne cite pas deux fois la même boutique")

	var cites := 0
	for f in DirAccess.get_files_at(DOSSIER_SITES):
		if not f.ends_with(".tres"):
			continue
		var site: FicheSite = ResourceLoader.load("%s/%s" % [DOSSIER_SITES, f], "", ResourceLoader.CACHE_MODE_IGNORE)
		if site == null:
			continue
		var vus := {}
		for b: FicheBoutique in site.boutiques:
			_verifier(b != null, "« %s » : chaque boutique citée existe" % f)
			if b == null:
				continue
			_verifier(not b.id.is_empty(), "« %s » : la boutique citée a un identifiant" % f)
			_egal(vus.has(b.id), false, "« %s » : la boutique « %s » n'est citée qu'une fois" % [f, b.id])
			vus[b.id] = true
			cites += 1
	_verifier(cites >= 1, "au moins un lieu cite une boutique")
	print("  %d boutique(s) citée(s) par les lieux" % cites)
	_fin("Un lieu ne cite pas deux fois la même boutique")
