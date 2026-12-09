extends Node

## LES BOUTIQUES — un marchand qui a un RAYON et une MÉMOIRE.
##
##   • le RAYON : des quantités qui s'épuisent (-1 = illimité), donc une boutique peut être vidée ;
##   • la MÉMOIRE : ce qu'on lui a vendu, qu'elle remet en rayon — c'est ainsi qu'on lui prend son or.
##
## On vérifie ici les RÈGLES et la PERSISTANCE, jamais à travers un écran : `Boutique.acheter` et
## `vendre` ne touchent pas à l'or, ils rendent ce qu'il faut débiter ou créditer (comme partout
## dans Engine/). Les rayons d'une partie vivent dans `GameState.boutiques` et voyagent dans la
## sauvegarde.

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


## Un objet de laboratoire, avec un IDENTIFIANT (c'est lui qui identifie une ligne de rayon).
func _objet(nom: String, valeur: int = 100, vendable: bool = true) -> FicheItem:
	var item := FicheItem.new()
	item.id = nom.to_lower().replace(" ", "_")
	item.nom = nom
	item.valeur_or = valeur
	item.sellable = vendable
	return item


## Une boutique de laboratoire : un rayon d'UNE marchandise, à la quantité voulue.
func _fiche(id: String, quantite: int, majoration: float = 1.0) -> FicheBoutique:
	var fiche := FicheBoutique.new()
	fiche.id = id
	fiche.nom = "Échoppe de %s" % id
	fiche.majoration_prix = majoration
	fiche.stock_initial = [{ "item": _objet("Épée courte"), "quantite": quantite }]
	return fiche


func _isoler_sauvegardes() -> void:
	GameState.reinitialiser_partie()
	GameState.dossier_sauvegardes = "user://sauvegardes_test"
	Options.chemin = "user://sauvegardes_test" + "/options_test.cfg"  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = 8
	GameState.nom_sauvegarde_actuelle = "Test boutiques"


func _rendre_les_sauvegardes() -> void:
	GameState.dossier_sauvegardes = GameState.DOSSIER_SAUVEGARDES_DEFAUT
	Options.chemin = Options.CHEMIN_DEFAUT  # ⚠️ le fichier des options aussi : sinon le test lit le réglage du JOUEUR
	GameState.slot_actuel = GameState.SLOT_AUCUN
	GameState.nom_sauvegarde_actuelle = ""
	GameState.reinitialiser_partie()


## ==============================================================================
## 1. LE RAYON S'ÉPUISE (OU PAS, S'IL EST ILLIMITÉ)
## ==============================================================================

func test_le_rayon_s_epuise() -> void:
	_debut("Un rayon a une quantité : elle baisse, et la marchandise finit par manquer")

	var fiche := _fiche("forgeron", 2)
	var etat := Boutique.depuis(fiche)
	var epee: FicheItem = fiche.stock_initial[0]["item"]

	_egal(etat.quantite_restante(epee), 2, "Le rayon part de deux exemplaires")
	_verifier(etat.a_en_rayon(epee), "Il y en a")

	var premier: Dictionary = etat.acheter(fiche, epee, 1000)
	_verifier(premier["succes"], "Le premier achat passe")
	_egal(premier["cout"], 100, "…au prix de l'objet (100 po)")
	_egal(etat.quantite_restante(epee), 1, "…et le rayon en accuse un de moins")

	var second: Dictionary = etat.acheter(fiche, epee, 1000)
	_verifier(second["succes"], "Le second passe aussi")
	_egal(etat.quantite_restante(epee), 0, "Le rayon est vide")

	# ⚠️ Un rayon vide REFUSE : c'est ce qui distingue une boutique d'un catalogue.
	var trop: Dictionary = etat.acheter(fiche, epee, 1000)
	_verifier(not trop["succes"], "On n'achète pas ce qu'il n'y a plus")
	_verifier(str(trop["message"]).contains("rayon"), "…et le refus le dit : %s" % trop["message"])
	_verifier(not etat.a_en_rayon(epee), "…et la fiche sait qu'il n'y en a plus")

	# L'or manquant, lui, ne touche PAS le rayon : rien n'est retiré avant d'être payé.
	var cher := _fiche("joaillier", 3)
	cher.majoration_prix = 1.0
	var etat_cher := Boutique.depuis(cher)
	var anneau: FicheItem = cher.stock_initial[0]["item"]
	var pauvre: Dictionary = etat_cher.acheter(cher, anneau, 10)
	_verifier(not pauvre["succes"], "Sans or, l'achat est refusé")
	_egal(pauvre["cout"], 100, "…mais on sait ce qu'il coûterait")
	_egal(etat_cher.quantite_restante(anneau), 3, "…et le rayon n'a pas bougé")

	# -1 = ILLIMITÉ : c'est le cas d'une boutique ordinaire, dont le rayon ne s'épuise pas.
	var ordinaire := _fiche("epicier", -1)
	var etat_ordinaire := Boutique.depuis(ordinaire)
	var pain: FicheItem = ordinaire.stock_initial[0]["item"]
	for _i in range(20):
		etat_ordinaire.acheter(ordinaire, pain, 100000)
	_egal(etat_ordinaire.quantite_restante(pain), -1, "Un rayon illimité reste illimité")
	_verifier(etat_ordinaire.a_en_rayon(pain), "…et il y a toujours de quoi vendre")

	_fin("Un rayon a une quantité : elle baisse, et la marchandise finit par manquer")


## ==============================================================================
## 2. LES PRIX DE LA BOUTIQUE
## ==============================================================================

func test_les_prix_de_la_boutique() -> void:
	_debut("Chaque boutique a ses prix : elle majore, et elle rachète à son taux")

	var epee := _objet("Épée courte", 100)
	var caravane := _fiche("caravane", 1)
	caravane.majoration_prix = 1.5
	caravane.taux_rachat = 1.5

	_egal(Marche.prix_achat(epee), 100, "Le prix des règles est la valeur de l'objet")
	_egal(Marche.prix_achat_chez(caravane, epee), 150, "La caravane majore de 50 %")
	_egal(Marche.prix_achat_chez(null, epee), 100, "Sans boutique, le prix des règles")

	var normal := _fiche("normal", 1)
	_egal(Marche.prix_vente(epee), 40, "La revente ordinaire vaut 40 % (TAUX_VENTE)")
	_egal(Marche.prix_vente_chez(normal, epee), 40, "Une boutique sans réglage paie le tarif")
	_egal(Marche.prix_vente_chez(caravane, epee), 60, "…et une caravane gourmande paie plus")

	_fin("Chaque boutique a ses prix : elle majore, et elle rachète à son taux")


## ==============================================================================
## 3. LA MÉMOIRE DU RACHAT
## ==============================================================================

func test_la_memoire_du_rachat() -> void:
	_debut("Ce qu'on lui vend, elle s'en souvient — et le remet en rayon")

	var fiche := _fiche("brocante", 0)
	var etat := Boutique.depuis(fiche)
	var butin := _objet("Dague rouillée", 50)

	_verifier(not etat.a_en_rayon(butin), "Elle ne propose pas ce qu'elle n'a pas")
	var vente: Dictionary = etat.vendre(fiche, butin)
	_verifier(vente["succes"], "Elle accepte le rachat")
	_egal(vente["gain"], 20, "…et paie le tarif des règles (50 × 40 %)")
	_egal(etat.rachetes.size(), 1, "Elle garde l'objet en mémoire")
	_verifier(etat.a_en_rayon(butin), "…et il est maintenant dans son rayon")
	_egal(etat.quantite_restante(butin), 1, "…pour un exemplaire")

	# ⭐⭐⭐ LE RAYON ET SON DÉCOMPTE DISENT LA MÊME CHOSE (demande de l'auteur, 10 déc. 2026) : il n'y a
	# QU'UN exemplaire de ce qu'on lui a vendu. ⚠️ Il était compté DEUX FOIS — une fois par sa mémoire
	# (`rachetes`), une fois par son rayon (`stock`, où `vendre` l'a déjà mis) — si bien que la ligne du
	# rayon annonçait 2 quand `quantite_restante` en disait 1.
	var lignes_du_rayon := 0
	var quantite_annoncee := -1
	for ligne in etat.lignes(fiche):
		if ligne.get("item") == butin:
			lignes_du_rayon += 1
			quantite_annoncee = int(ligne.get("quantite", -1))
	_egal(lignes_du_rayon, 1, "L'objet vendu n'occupe qu'UNE ligne du rayon")
	_egal(quantite_annoncee, 1, "…et la ligne annonce un exemplaire, comme le décompte du rayon")

	# Ce qu'elle a racheté se rachète : c'est le va-et-vient d'une boutique d'occasion.
	var reprise: Dictionary = etat.acheter(fiche, butin, 1000)
	_verifier(reprise["succes"], "On peut le lui racheter")
	_egal(etat.quantite_restante(butin), 0, "…et son rayon d'occasion se vide")

	# Un objet non vendable n'entre nulle part — c'est l'objet qui décide, pas la boutique.
	var bijou := _objet("Relique sacrée", 500, false)
	var refus: Dictionary = etat.vendre(fiche, bijou)
	_verifier(not refus["succes"], "Un objet non vendable est refusé")
	_egal(etat.rachetes.size(), 1, "…et sa mémoire ne bouge pas")

	# Une boutique qui garde tout pour elle : elle se souvient, mais ne remet rien en rayon.
	var avare := _fiche("avare", 0)
	avare.remet_en_rayon = false
	var etat_avare := Boutique.depuis(avare)
	var objet := _objet("Vieille lame", 40)
	etat_avare.vendre(avare, objet)
	_egal(etat_avare.rachetes.size(), 1, "Elle s'en souvient quand même")
	_verifier(not etat_avare.a_en_rayon(objet), "…mais ne le propose pas")

	# Et une boutique qui ne rachète RIEN refuse tout net.
	var fiere := _fiche("fiere", 0)
	fiere.rachete = false
	var etat_fiere := Boutique.depuis(fiere)
	_verifier(not etat_fiere.vendre(fiere, butin)["succes"], "Une boutique fière ne rachète rien")
	_egal(etat_fiere.rachetes.size(), 0, "…et sa mémoire reste vide")

	_fin("Ce qu'on lui vend, elle s'en souvient — et le remet en rayon")


## ==============================================================================
## 4. L'ÉTAT VIT DANS LA PARTIE
## ==============================================================================

func test_l_etat_de_la_boutique_est_unique() -> void:
	_debut("GameState tient UN état par boutique, créé au premier passage")

	GameState.reinitialiser_partie()
	var forgeron := _fiche("forgeron", 2)
	var epee: FicheItem = forgeron.stock_initial[0]["item"]

	var premier := GameState.get_boutique(forgeron)
	_verifier(premier != null, "La boutique naît de sa définition")
	premier.acheter(forgeron, epee, 1000)

	var second := GameState.get_boutique(forgeron)
	_egal(second, premier, "On retombe sur le MÊME état, pas sur un rayon neuf")
	_egal(second.quantite_restante(epee), 1, "…et il se souvient de l'achat")
	_egal(GameState.boutiques.size(), 1, "Une seule boutique gardée")

	# Deux boutiques différentes, deux états : c'est ce qui permet plusieurs marchands par ville.
	var apothicaire := _fiche("apothicaire", 5)
	var autre := GameState.get_boutique(apothicaire)
	_verifier(autre != premier, "Une autre boutique a son propre état")
	_egal(GameState.boutiques.size(), 2, "Deux boutiques gardées")

	# ⚠️ Sans identifiant, on ne saurait pas distinguer deux boutiques : on refuse plutôt que de
	# mélanger deux rayons.
	var anonyme := FicheBoutique.new()
	_egal(GameState.get_boutique(anonyme), null, "Une boutique sans identifiant n'a pas d'état")

	GameState.reinitialiser_partie()
	_egal(GameState.boutiques.size(), 0, "Une partie neuve repart avec des rayons neufs")

	_fin("GameState tient UN état par boutique, créé au premier passage")


## ==============================================================================
## 5. LES RAYONS SURVIVENT À LA SAUVEGARDE
## ==============================================================================

func test_les_rayons_survivent_a_la_sauvegarde() -> void:
	_debut("Un rayon entamé et une mémoire de rachat traversent la sauvegarde")

	_isoler_sauvegardes()
	var fiche := _fiche("forgeron", 3)
	var epee: FicheItem = fiche.stock_initial[0]["item"]
	var etat := GameState.get_boutique(fiche)
	etat.acheter(fiche, epee, 1000)
	etat.vendre(fiche, _objet("Dague rouillée", 50))

	_verifier(GameState.sauvegarder_partie(), "La partie se sauvegarde avec ses boutiques")
	GameState.boutiques.clear() # on repart comme une nouvelle session
	_verifier(GameState.charger_partie(), "La partie se recharge")

	# ⚠️ La fiche rechargée est un exemplaire NEUF : c'est l'identifiant qui doit faire le lien
	# (voir Boutique._meme_objet), sans quoi le rayon paraîtrait vide après chaque sauvegarde.
	var relu := GameState.get_boutique(fiche)
	_egal(relu.quantite_restante(epee), 2, "Le rayon entamé revient tel quel")
	_egal(relu.rachetes.size(), 1, "…et ce qu'on lui a vendu est toujours là")
	_verifier(relu.a_en_rayon(_objet("Dague rouillée", 50)), "…et reste proposé en rayon")

	_rendre_les_sauvegardes()
	_fin("Un rayon entamé et une mémoire de rachat traversent la sauvegarde")


## ==============================================================================
## 6. LES BOUTIQUES D'UN LIEU (ET LE REPLI DES ANCIENS)
## ==============================================================================

func test_les_boutiques_d_un_lieu() -> void:
	_debut("Un lieu porte ses boutiques — et un lieu d'avant les boutiques a la sienne")

	# Un lieu ÉCRIT À LA MAIN : aucune ressource du projet n'est lue ici.
	var ville := FicheSite.new()
	ville.id = "bourgade"
	ville.nom = "Bourgade"

	var forgeron := _fiche("bourgade_forgeron", 2)
	var epicier := _fiche("bourgade_epicier", -1)
	ville.boutiques = [forgeron, epicier]
	var declarees := Marche.get_boutiques(ville)
	_egal(declarees.size(), 2, "Le lieu a bien deux boutiques")
	_egal(declarees[0], forgeron, "…dans l'ordre déclaré : le forgeron d'abord")
	_egal(declarees[1], epicier, "…puis l'épicier")

	# Un lieu SANS marchand : il reçoit un POINT DE VENTE — un étal VIDE, à l'identifiant STABLE
	# (donc avec son propre état), où l'on ne peut que vendre.
	var bourgade := FicheSite.new()
	bourgade.id = "bourgade_seche"
	bourgade.nom = "Bourgade sèche"
	var etal := Marche.get_boutiques(bourgade)
	_egal(etal.size(), 1, "Un lieu sans boutiques déclarées en reçoit une")
	_egal(etal[0].id, "bourgade_seche_point_de_vente", "…à l'identifiant stable")
	_egal(etal[0].stock_initial.size(), 0, "…et son rayon est VIDE : ce n'est pas un marchand")
	_egal(etal[0].or_boutique, -1, "…mais il a une bourse : il peut racheter")
	_verifier(not etal[0].a_du_stock_a_l_ouverture(), "…c'est donc un point de vente")

	# Deux appels rendent bien la MÊME identité : donc un seul état gardé par lieu.
	_egal(Marche.get_boutiques(bourgade)[0].id, "bourgade_seche_point_de_vente", "L'identifiant ne change pas")

	_egal(Marche.get_boutiques(null).size(), 0, "Sans lieu, aucune boutique")

	_fin("Un lieu porte ses boutiques — et un lieu sans marchand a son étal")


## ==============================================================================
## 6. LE RÉASSORT
## ==============================================================================

## Une boutique de RÉASSORT : un stock initial ÉCRIT, ET un tirage — de quoi voir laquelle des deux
## listes prend chaque étape.
func _fiche_de_reassort(id: String) -> FicheBoutique:
	var fiche := _fiche(id, 3)
	fiche.stock_tirage = [
		{ "item": _objet("Dague rouillée", 10), "chance": 100 },
		{ "item": _objet("Anneau d'or", 200), "chance": 100, "quantite": 2 },
	]
	return fiche


func test_les_priorites_du_rayon() -> void:
	_debut("Le premier chargement prend le stock initial, le réassort le tirage")

	var fiche := _fiche_de_reassort("forgeron")
	var epee: FicheItem = fiche.stock_initial[0]["item"]
	var dague: FicheItem = fiche.stock_tirage[0]["item"]

	# ⭐ AU PREMIER CHARGEMENT, le stock initial GAGNE, même quand un tirage existe.
	var ouverture := Boutique.depuis(fiche)
	_egal(ouverture.stock.size(), 1, "À l'ouverture : le stock initial seul")
	_verifier(ouverture.a_en_rayon(epee), "…il propose ce que le .tres déclare")
	_verifier(not ouverture.a_en_rayon(dague), "…et pas ce que le tirage aurait pu donner")

	# ⭐ À UN RÉASSORT, c'est le TIRAGE qui gagne.
	ouverture.refaire_le_rayon(fiche, 0.0)
	_verifier(not ouverture.a_en_rayon(epee), "Après le réassort : le rayon a été refait")
	_egal(ouverture.quantite_restante(dague), 1, "…c'est le tirage qui le remplit")
	_egal(ouverture.quantite_restante(_objet("Anneau d'or")), 2, "…avec la quantité demandée")

	_fin("Le premier chargement prend le stock initial, le réassort le tirage")


## ⭐ CE QU'UNE LIGNE DONNE SE TIRE COMME TOUT LE RESTE : la quantité passe par DiceUtils, si bien
## qu'on peut écrire « 2d4 » exemplaires — et l'illimité reste -1, un nombre, que le lecteur de
## formules ne saurait pas lire. La chance, elle, se lit comme l'auteur l'a écrite : `1d100 ≤ chance`.
func test_la_quantite_se_tire() -> void:
	_debut("La quantité d'une ligne se tire : un nombre, ou une formule")

	var formule := FicheBoutique.new()
	formule.id = "apothicaire"
	formule.nom = "Apothicaire"
	formule.restock_time = 24.0
	formule.stock_tirage = [{ "item": _objet("Potions", 30), "quantite": "2d4" }]

	var etat := Boutique.depuis(formule, 0.0)
	var nombre := etat.quantite_restante(_objet("Potions"))
	_verifier(nombre >= 2 and nombre <= 8, "« 2d4 » exemplaires à l'ouverture (%d)" % nombre)

	# C'est un TIRAGE, pas une valeur figée : chaque réassort en retire une poignée.
	var refaite := Boutique.depuis(formule, 0.0)
	refaite.mettre_a_jour(formule, 24.0 * 60.0)
	var autre := refaite.quantite_restante(_objet("Potions"))
	_verifier(autre >= 2 and autre <= 8, "…et un nouveau tirage à chaque réassort (%d)" % autre)

	# Un nombre reste un nombre, et -1 reste l'illimité : les deux passent SANS tirage.
	var quincaillerie := FicheBoutique.new()
	quincaillerie.id = "quincaillerie"
	quincaillerie.nom = "Quincaillerie"
	quincaillerie.stock_tirage = [
		{ "item": _objet("Cordes", 5), "quantite": 7 },
		{ "item": _objet("Torches", 1), "quantite": -1 },
	]
	var etat_fixe := Boutique.depuis(quincaillerie, 0.0)
	_egal(etat_fixe.quantite_restante(_objet("Cordes")), 7, "Un nombre est pris tel quel")
	_egal(etat_fixe.quantite_restante(_objet("Torches")), -1, "…et -1 reste l'illimité")

	# ⭐ LA CHANCE SE LIT COMME UN JET (`1d100` ≤ chance) : 100 tombe toujours, 0 jamais — et une
	# ligne SANS chance aussi, ce qui est le cas d'un stock écrit à la main.
	var seuils := FicheBoutique.new()
	seuils.id = "seuils"
	seuils.nom = "Seuils"
	seuils.stock_initial = [
		{ "item": _objet("Toujours"), "chance": 100 },
		{ "item": _objet("Jamais"), "chance": 0 },
	]
	var etat_seuils := Boutique.depuis(seuils, 0.0)
	_verifier(etat_seuils.a_en_rayon(_objet("Toujours")), "Une chance de 100 tombe toujours")
	_verifier(not etat_seuils.a_en_rayon(_objet("Jamais")), "…et une chance de 0 jamais")

	_fin("La quantité d'une ligne se tire : un nombre, ou une formule")


func test_le_temps_declenche_le_reassort() -> void:
	_debut("Un réassort se déclenche après restock_time heures, et pas avant")

	var fiche := _fiche_de_reassort("forgeron")
	fiche.restock_time = 24.0
	var epee: FicheItem = fiche.stock_initial[0]["item"]
	var dague: FicheItem = fiche.stock_tirage[0]["item"]

	var etat := Boutique.depuis(fiche, 0.0)
	_egal(etat.restock_a, 24.0 * 60.0, "Le premier réassort est à 24 h de jeu")

	# On lui vide son rayon : la marchandise ne doit revenir qu'au réassort.
	for _i in range(3):
		etat.acheter(fiche, epee, 100000)
	_egal(etat.quantite_restante(epee), 0, "Le rayon est vidé")
	_egal(etat.mettre_a_jour(fiche, 24.0 * 60.0 - 1.0).size(), 0, "Une minute avant : rien ne se passe")
	_egal(etat.quantite_restante(epee), 0, "…le rayon est toujours vide")

	var logs := etat.mettre_a_jour(fiche, 24.0 * 60.0)
	_egal(logs.size(), 1, "À l'heure dite, le réassort a lieu")
	_verifier(etat.a_en_rayon(dague), "…et le rayon est celui du tirage")
	_egal(etat.restock_a, 48.0 * 60.0, "Le suivant se compte depuis MAINTENANT")

	# ⚠️ Une partie restée fermée longtemps ne rattrape pas les livraisons : elle en reçoit UNE.
	var vieux := Boutique.depuis(fiche, 0.0)
	vieux.mettre_a_jour(fiche, 24.0 * 60.0 * 7.0)
	_egal(vieux.restock_a, 24.0 * 60.0 * 8.0, "Un seul rattrapage, pas sept")

	_fin("Un réassort se déclenche après restock_time heures, et pas avant")


func test_une_boutique_sans_reassort_n_en_a_pas() -> void:
	_debut("Une boutique qui ne remet pas en rayon ne se réassortit jamais")

	var fiche := _fiche_de_reassort("avare")
	fiche.remet_en_rayon = false
	var etat := Boutique.depuis(fiche, 0.0)
	_egal(etat.restock_a, 0.0, "Aucun réassort n'est programmé")
	_egal(etat.mettre_a_jour(fiche, 100000.0).size(), 0, "…même longtemps après")
	_verifier(etat.a_en_rayon(fiche.stock_initial[0]["item"]), "…et son rayon n'a pas bougé")

	# Et un délai nul, sur une boutique qui remet en rayon, ne programme rien non plus.
	var sans_delai := _fiche_de_reassort("ephemere")
	sans_delai.restock_time = 0.0
	_egal(Boutique.depuis(sans_delai, 0.0).restock_a, 0.0, "restock_time à 0 : jamais de réassort")

	_fin("Une boutique qui ne remet pas en rayon ne se réassortit jamais")


func test_un_point_de_vente() -> void:
	_debut("Une boutique sans aucun stock est un point de vente")

	var fiche := FicheBoutique.new()
	fiche.id = "etal"
	fiche.nom = "Étal"
	var objet := _objet("Vieille lame", 40)

	var etat := Boutique.depuis(fiche, 0.0)
	_egal(etat.stock.size(), 0, "Aucun rayon au départ")
	_verifier(not fiche.a_du_stock_a_l_ouverture(), "…et sa définition le dit")

	# Elle ne VEND rien, mais elle RACHÈTE : c'est ainsi qu'elle se remplit.
	var vente := etat.vendre(fiche, objet)
	_verifier(vente["succes"], "On peut lui vendre")
	_egal(etat.quantite_restante(objet), 1, "…et l'objet entre en rayon")
	_verifier(etat.acheter(fiche, objet, 1000)["succes"], "…puis on peut le lui racheter")

	_fin("Une boutique sans aucun stock est un point de vente")


## ==============================================================================
## 7. L'OR DE LA BOUTIQUE
## ==============================================================================

func test_l_or_de_la_boutique() -> void:
	_debut("La boutique paie avec sa bourse, et l'encaisse quand elle vend")

	var fiche := _fiche("joaillier", -1)
	fiche.or_boutique = 50
	var objet := _objet("Cotte de mailles", 200)

	var etat := Boutique.depuis(fiche, 0.0)
	_egal(etat.or_restant, 50, "Sa bourse part de sa définition")

	# Un objet trop cher pour elle : elle refuse, et RIEN ne bouge.
	var refus := etat.vendre(fiche, objet)
	_verifier(not refus["succes"], "Elle refuse ce qu'elle ne peut pas payer : %s" % refus["message"])
	_egal(etat.or_restant, 50, "…et sa bourse est intacte")
	_egal(etat.rachetes.size(), 0, "…comme sa mémoire")

	# Un objet à sa portée : elle paie, sa bourse baisse.
	var modeste := _objet("Dague", 40)
	var vente := etat.vendre(fiche, modeste)
	_verifier(vente["succes"], "Elle rachète ce qu'elle peut payer")
	_egal(etat.or_restant, 50 - int(vente["gain"]), "…et sa bourse baisse d'autant")

	# ⭐ Et elle ENCAISSE quand c'est nous qui achetons : c'est ainsi qu'elle se refait.
	var avant := etat.or_restant
	var achat := etat.acheter(fiche, modeste, 1000)
	_verifier(achat["succes"], "Elle nous vend l'objet racheté")
	_egal(etat.or_restant, avant + int(achat["cout"]), "…et sa bourse remonte du prix payé")

	# ⚠️ -1 = bourse INFINIE : elle paie toujours, quoi qu'on lui apporte.
	var riche := FicheBoutique.new()
	riche.id = "riche"
	riche.nom = "Riche"
	var etat_riche := Boutique.depuis(riche, 0.0)
	_egal(etat_riche.or_restant, -1, "Le défaut est l'or infini")
	_verifier(etat_riche.vendre(riche, _objet("Relique", 100000))["succes"],
		"Une bourse infinie paie toujours")
	_egal(etat_riche.or_restant, -1, "…et elle le reste")

	_fin("La boutique paie avec sa bourse, et l'encaisse quand elle vend")


func test_le_reassort_regarnit_la_caisse() -> void:
	_debut("Un réassort ajoute restock_gold_value à la bourse")

	var fiche := _fiche_de_reassort("epicier")
	fiche.restock_time = 24.0
	fiche.or_boutique = 100
	fiche.restock_gold_value = "3d100"

	var etat := Boutique.depuis(fiche, 0.0)
	_egal(etat.or_restant, 100, "La bourse part de or_boutique")
	etat.mettre_a_jour(fiche, 24.0 * 60.0)
	var ajoute := etat.or_restant - 100
	_verifier(ajoute >= 3 and ajoute <= 300,
		"Le tirage de « 3d100 » ajoute de quoi tenir un moment (%d)" % ajoute)

	# Sans formule, rien n'est ajouté — et un réassort a bien lieu, lui.
	fiche.restock_gold_value = ""
	etat.or_restant = 100
	etat.mettre_a_jour(fiche, 48.0 * 60.0)
	_egal(etat.or_restant, 100, "Sans formule, la bourse ne bouge pas")

	_fin("Un réassort ajoute restock_gold_value à la bourse")


## ==============================================================================
## 8. DEUX LIEUX, DEUX RAYONS (L'IDENTITÉ D'UNE BOUTIQUE)
## ==============================================================================

## ⭐⭐ LA MÊME DÉFINITION POSÉE DANS DEUX LIEUX DONNE DEUX BOUTIQUES. L'identité d'un état est le
## COUPLE (lieu, définition) : sans cela, vider le forgeron d'une bourgade viderait celui de l'autre.
func test_deux_lieux_deux_rayons() -> void:
	_debut("Une même définition posée dans deux lieux a deux rayons")

	var forgeron := _fiche("forgeron", 2)
	var epee: FicheItem = forgeron.stock_initial[0]["item"]
	var ville_a := FicheSite.new()
	ville_a.id = "ville_a"
	ville_a.nom = "Ville A"
	var ville_b := FicheSite.new()
	ville_b.id = "ville_b"
	ville_b.nom = "Ville B"

	var ici := GameState.get_boutique(forgeron, ville_a)
	var ailleurs := GameState.get_boutique(forgeron, ville_b)
	_verifier(ici != null and ailleurs != null, "Les deux lieux ont leur état")
	_verifier(ici != ailleurs, "…et ce sont DEUX états, pas un partagé")
	_egal(GameState.boutiques.size(), 2, "…donc deux entrées dans la partie (cle : %s)" % ici.cle())

	# On vide le premier : celui de l'autre ville ne doit pas bouger d'un exemplaire.
	ici.acheter(forgeron, epee, 1000)
	_egal(ici.quantite_restante(epee), 1, "Le rayon du premier lieu baisse")
	_egal(ailleurs.quantite_restante(epee), 2, "…et celui de l'autre est intact")

	# Un même lieu redonne bien le MÊME état : c'est ce qui fait qu'une boutique se souvient.
	_egal(GameState.get_boutique(forgeron, ville_a), ici, "On retombe sur le même dans un même lieu")
	_egal(GameState.boutiques.size(), 2, "…sans en fabriquer un troisième")

	# Un état sans lieu (un outil, un test) reste à part de ceux des lieux.
	var hors_lieu := GameState.get_boutique(forgeron)
	_verifier(hors_lieu != ici, "Hors de tout lieu, c'est un état à part")
	_egal(hors_lieu.lieu_id, "", "…sans lieu inscrit")

	GameState.reinitialiser_partie()
	_fin("Une même définition posée dans deux lieux a deux rayons")


## ==============================================================================
## 9. CE QU'ELLE RACHÈTE (PAR TYPE), ET CE QUE VAUT UN TRÉSOR
## ==============================================================================

## ⭐⭐ UNE BOUTIQUE RACHÈTE PAR TYPE D'OBJET (son `types_achetes`) : un forgeron reprend les armes, pas
## les potions. C'est SA définition qui le dit — la même règle sert au moteur et à son écran.
func test_ce_qu_elle_rachete_par_type() -> void:
	_debut("Une boutique rachète les types d'objets qu'elle déclare")

	var forgeron := _fiche("forgeron", 1)
	forgeron.types_achetes = [GameConstants.TypeItem.ARME, GameConstants.TypeItem.ARMURE]
	var epee := _objet("Épée", 100)
	var potion := _objet("Potion", 50)
	potion.type = GameConstants.TypeItem.CONSOMMABLE

	var etat := Boutique.depuis(forgeron)
	_verifier(forgeron.achete_le_type(GameConstants.TypeItem.ARME), "Il reprend ce qu'il a déclaré")
	_verifier(not forgeron.achete_le_type(GameConstants.TypeItem.CONSOMMABLE), "…et pas le reste")

	var vente := etat.vendre(forgeron, epee)
	_verifier(vente["succes"], "L'épée entre chez lui")
	var refus := etat.vendre(forgeron, potion)
	_verifier(not refus["succes"], "…la potion, non : %s" % refus["message"])
	_verifier(str(refus["message"]).contains("Consommable"), "…et le refus NOMME le type")
	_egal(etat.rachetes.size(), 1, "…et rien d'autre n'entre dans sa mémoire")

	# ⭐ `TOUS` et `AUCUN` : tout, ou rien — et ils s'écrivent comme les autres types.
	var large := _fiche("large", 1)
	large.types_achetes = [GameConstants.TypeItem.TOUS]
	_verifier(large.achete_le_type(GameConstants.TypeItem.CONSOMMABLE), "TOUS reprend tout")
	var ferme := _fiche("ferme", 1)
	ferme.types_achetes = [GameConstants.TypeItem.AUCUN]
	_verifier(not ferme.achete_le_type(GameConstants.TypeItem.ARME), "AUCUN ne reprend rien")
	# ⚠️ Et une liste VIDE vaut TOUS : une boutique muette n'est pas une boutique qui refuse.
	var muette := _fiche("muette", 1)
	muette.types_achetes = [] as Array[GameConstants.TypeItem]
	_verifier(muette.achete_le_type(GameConstants.TypeItem.TRESOR), "Une liste vide reprend tout")

	# ⚠️ L'ordre des tests est la règle : AUCUN ferme la boutique, même s'il cite un type.
	var contradictoire := _fiche("contradictoire", 1)
	contradictoire.types_achetes = [GameConstants.TypeItem.AUCUN, GameConstants.TypeItem.ARME]
	_verifier(not contradictoire.achete_le_type(GameConstants.TypeItem.ARME), "AUCUN ferme boutique")

	_fin("Une boutique rachète les types d'objets qu'elle déclare")


## ⭐⭐ UN TRÉSOR SE REVEND À SA PLEINE VALEUR, quel que soit le taux — celui des règles (40 %) comme
## celui de la boutique. C'est ce qui donne leur sens aux « 250 po » de la table de butin.
func test_le_tresor_se_revends_au_prix() -> void:
	_debut("Un trésor se revend au prix, quels que soient les taux")

	var tresor := _objet("Statuette d'ivoire", 250)
	tresor.type = GameConstants.TypeItem.TRESOR
	var epee := _objet("Épée", 250)

	_egal(Marche.prix_vente(tresor), 250, "Le trésor vaut sa valeur, pas 40 % d'elle")
	_egal(Marche.prix_vente(epee), 100, "L'épée, elle, suit le tarif des règles (40 %)")

	# La plus pingre comme la plus généreuse : le trésor ne bouge pas.
	var pingre := _fiche("pingre", 1)
	pingre.taux_rachat = 0.5
	var genereuse := _fiche("genereuse", 1)
	genereuse.taux_rachat = 1.5
	_egal(Marche.prix_vente_chez(pingre, tresor), 250, "Un trésor ignore le taux de la boutique")
	_egal(Marche.prix_vente_chez(genereuse, tresor), 250, "…dans les deux sens")
	_egal(Marche.prix_vente_chez(pingre, epee), 50, "…alors que l'épée suit bien son taux")

	# Et la vente paie ce prix-là.
	var etat := Boutique.depuis(genereuse)
	var vente := etat.vendre(genereuse, tresor)
	_verifier(vente["succes"], "Elle rachète le trésor")
	_egal(vente["gain"], 250, "…à son prix plein")

	_fin("Un trésor se revend au prix, quels que soient les taux")
