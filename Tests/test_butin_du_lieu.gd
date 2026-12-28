extends Node

## ⭐⭐⭐ LE BUTIN D'UN LIEU — LA RÈGLE UNIQUE DU JEU (voir `Butin` et `ButinDuCombat`).
##
## Depuis l'harmonisation des tirages (29 déc. 2026), tout ce qui peut donner un butin porte LE MÊME bloc
## de champs — `goldvalue · fiche_tresor · chance_de_tresor · tirages_de_tresor · table_de_tresor` — et
## une seule règle le lit (`Butin`) :
##   • L'OR TOMBE TOUJOURS quand il est déclaré ; la chance (en %) ne gate que les OBJETS ;
##   • une entrée « toujours » tombe sans tirage ni chance ; un poids de 0 écarte une entrée pour de bon.
##
## Et les TROIS CHAÎNES DE PRIORITÉ vivent seulement dans `ButinDuCombat` :
##   • COFFRE / ÉVÉNEMENT : le placeable s'il a un trésor, sinon le niveau ;
##   • RENCONTRE ALÉATOIRE : le trésor de la fiche de rencontre (les dépouilles des monstres s'y ajoutent
##     dans `FinDeCombat`, ce n'est pas la même chose) ;
##   • BOSS : le gardien enrichit les dépouilles, et le trésor du NIVEAU n'est qu'un REPLI — seulement s'il
##     n'y a RIEN avant (jamais parce qu'un tirage est revenu vide).
##
## ⚠️⚠️ AUCUNE DONNÉE DU CATALOGUE N'EST RECOPIÉE ICI : les fiches d'essai sont montées sur place, avec des
## formules que l'essai invente, et il n'éprouve que le MÉCANISME.
## ⚠️ Cet essai n'écrit rien : ni sauvegarde, ni fichier. Il rend à `GameState` ce qu'il lui a emprunté.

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


## ==============================================================================
## 1. LE BLOC DE TRÉSOR D'UNE FICHE DE RENCONTRE
## ==============================================================================

func test_la_fiche_de_rencontre_donne_son_tresor() -> void:
	_debut("Le trésor d'une fiche de rencontre : l'or tombe toujours, la chance ne gate que les objets")

	var objet := _un_objet("objet_tirable")
	var fiche := FicheRencontre.new()
	_verifier(not fiche.a_un_tresor(), "Une fiche neuve ne promet rien")
	_egal(fiche.chance_de_tresor, 100, "…sa chance part à 100 (table vide = rien à tirer)")
	fiche.goldvalue = "1d1"
	fiche.tirages_de_tresor = "1d1"
	fiche.table_de_tresor.append({"item": objet, "poids": 10, "qte": "1"})
	_verifier(fiche.a_un_tresor(), "⭐⭐ De l'or ou une table : la fiche a un trésor à donner")
	_verifier(fiche.a_une_table_propre(), "…et sa table est bien la sienne")

	# ⭐ CHANCE 0 : l'or tombe quand même, les objets jamais.
	fiche.chance_de_tresor = 0
	for _essai in range(30):
		var butin := fiche.tirer_butin()
		_egal(int(butin.get("gold", 0)), 1, "⭐⭐ L'or tombe même à 0 % de chance")
		_verifier(
			(butin.get("items", []) as Array).is_empty(),
			"⭐ À 0 % de chance, aucun objet n'est tiré"
		)

	# CHANCE 100 : l'objet tombe (au moins une fois sur vingt).
	fiche.chance_de_tresor = 100
	var avec_objet := 0
	for _essai in range(20):
		if not (fiche.tirer_butin().get("items", []) as Array).is_empty():
			avec_objet += 1
	_verifier(avec_objet > 0, "À 100 % de chance, la table donne son objet")

	# ⭐ « TOUJOURS » tombe sans tirage ni chance ; un POIDS DE 0 n'est jamais donné.
	var offert := _un_objet("objet_offert")
	var ecarte := _un_objet("objet_ecarte")
	fiche.table_de_tresor.append({"item": offert, "poids": 10, "qte": "1", "toujours": true})
	fiche.table_de_tresor.append({"item": ecarte, "poids": 0, "qte": "1"})
	fiche.chance_de_tresor = 0
	for _essai in range(10):
		var items_offerts: Array = fiche.tirer_butin().get("items", [])
		_verifier(items_offerts.has(offert), "⭐⭐ « toujours » est donné même à 0 % de chance")
		_verifier(not items_offerts.has(ecarte), "…et jamais un poids de 0")
	fiche.chance_de_tresor = 100
	for _essai in range(20):
		_verifier(
			not (fiche.tirer_butin().get("items", []) as Array).has(ecarte),
			"⭐ Un poids de 0 écarte l'entrée pour de bon, même à 100 % de chance"
		)

	# SANS OR NI TABLE : il n'y a rien à prendre.
	var vide := FicheRencontre.new()
	_verifier(not vide.a_un_tresor(), "Une fiche sans or ni table n'a pas de trésor")
	_verifier(vide.tirer_butin().is_empty() or int(vide.tirer_butin().get("gold", 0)) == 0, "…et ne donne rien")
	_fin("Le trésor d'une fiche de rencontre : l'or tombe toujours, la chance ne gate que les objets")


## ==============================================================================
## 2. CE QUI COMPTE COMME UN OR DÉCLARÉ
## ==============================================================================

func test_ce_qui_compte_comme_un_or_declare() -> void:
	_debut("« 0 », vide ou négatif ne sont pas un or déclaré — tout le reste en est un")

	for rien in ["", "   ", "0", "0d0", "-2d6"]:
		_verifier(not Butin.or_est_declare(rien), "« %s » ne promet aucun or" % rien)
	for quelque_chose in ["1d6", "1", "(6d6)*20", "1d4-1", "3d6*10"]:
		_verifier(Butin.or_est_declare(quelque_chose), "« %s » promet de l'or" % quelque_chose)
	_fin("« 0 », vide ou négatif ne sont pas un or déclaré — tout le reste en est un")


## ==============================================================================
## 3. UNE CRÉATURE OU UN ÉTAGE NEUF NE PROMET RIEN
## ==============================================================================

func test_une_fiche_neuve_ne_promet_rien() -> void:
	_debut("Une créature et un étage neufs partent de rien (la chance reste à 100)")

	var monstre := FicheEntite.new()
	_egal(monstre.goldvalue, "0", "⭐⭐ Une créature neuve ne promet aucun or (défaut « 0 »)")
	_verifier(not monstre.a_un_tresor(), "…donc aucun trésor déclaré")
	_egal(monstre.chance_de_tresor, 100, "…sa chance reste à 100 : une table vide ne donne rien")
	monstre.goldvalue = "1d1"
	_verifier(monstre.a_un_tresor(), "Dès qu'elle a de l'or, elle a un trésor")

	var etage := DonjonEtage.new()
	_verifier(not etage.a_un_tresor(), "Un étage neuf ne promet rien non plus")
	_egal(etage.chance_de_tresor, 100, "…sa chance est à 100")
	etage.goldvalue = "1d3"
	_verifier(etage.a_un_tresor(), "Avec de l'or, l'étage a un trésor de repli")
	_verifier(int(etage.tirer_butin().get("gold", 0)) >= 1, "…et son tirage en donne")
	_fin("Une créature et un étage neufs partent de rien (la chance reste à 100)")


## ==============================================================================
## 4. LES TROIS CHAÎNES DE PRIORITÉ (`ButinDuCombat`)
## ==============================================================================

func test_une_rencontre_aleatoire_ajoute_le_tresor_de_sa_fiche() -> void:
	_debut("Rencontre aléatoire : le trésor de la fiche, et jamais le trésor de l'étage")

	var fiche := FicheRencontre.new()
	fiche.goldvalue = "1d1"
	var contexte := ButinDuCombat.d_une_rencontre(fiche)
	_verifier(contexte.fiche_rencontre == fiche, "Le contexte porte la fiche tirée")
	_verifier(contexte.niveau == null, "⭐⭐ La fabrique d'une rencontre ne pose AUCUN niveau")
	_verifier(not contexte.est_un_combat_de_gardien(), "Une rencontre aléatoire n'est pas un combat de gardien")
	var butin := contexte.tirer_du_lieu(_des_ennemis_sans_tresor())
	_egal(int(butin.get("gold", 0)), 1, "⭐⭐ La rencontre aléatoire donne le trésor de sa fiche")

	# ⛔ MÊME AVEC UN NIVEAU SOUS LA MAIN, une rencontre aléatoire ne le touche pas : le trésor de l'étage
	#    n'est que le repli des coffres, des événements et des boss.
	var niveau := DonjonEtage.new()
	niveau.goldvalue = "9d1"
	var fiche_vide := FicheRencontre.new()
	var contexte_sec := ButinDuCombat.d_une_rencontre(fiche_vide)
	contexte_sec.niveau = niveau
	_verifier(
		contexte_sec.tirer_du_lieu(_des_ennemis_sans_tresor()).is_empty(),
		"⛔ Une fiche sans trésor ne prend rien — surtout pas le trésor de l'étage"
	)
	_fin("Rencontre aléatoire : le trésor de la fiche, et jamais le trésor de l'étage")


func test_un_boss_suit_la_chaine_du_gardien_au_monstre_puis_au_niveau() -> void:
	_debut("Boss : le gardien d'abord, le trésor de l'étage SEULEMENT s'il n'y a rien avant")

	var niveau := DonjonEtage.new()
	niveau.goldvalue = "9d1"

	# 1. Le gardien porte un trésor : c'est le sien, et le repli du niveau ne vient pas.
	var gardien := FichePlaceable.new()
	gardien.goldvalue = "1d1"
	var contexte := ButinDuCombat.d_un_gardien(gardien, niveau)
	_verifier(contexte.est_un_combat_de_gardien(), "Un gardien EST un combat de gardien")
	_egal(
		int(contexte.tirer_du_lieu(_des_ennemis_sans_tresor()).get("gold", 0)), 1,
		"⭐⭐ Le trésor du gardien s'ajoute aux dépouilles"
	)

	# 2. Ni le gardien ni les monstres n'ont de trésor déclaré : le trésor de l'ÉTAGE prend le relais.
	var gardien_sec := FichePlaceable.new()
	_verifier(not gardien_sec.a_un_tresor(), "Un gardien neuf ne porte aucun trésor")
	var repli := ButinDuCombat.d_un_gardien(gardien_sec, niveau).tirer_du_lieu(_des_ennemis_sans_tresor())
	_egal(int(repli.get("gold", 0)), 9, "⭐⭐ Sans rien avant, le trésor de l'étage sert de repli")

	# 3. ⛔ UN MONSTRE A UN TRÉSOR DÉCLARÉ : le niveau ne vient PAS — ça ne se décide pas sur un tirage.
	var riche := FicheEntite.new()
	riche.nom = "Monstre qui a un trésor"
	riche.goldvalue = "0"
	riche.chance_de_tresor = 0
	riche.table_de_tresor.append({"item": _un_objet("objet_du_monstre"), "poids": 10, "qte": "1"})
	_verifier(riche.a_un_tresor(), "Le monstre a un trésor déclaré (sa table), même à 0 % de chance")
	_verifier(
		(riche.tirer_butin().get("items", []) as Array).is_empty(),
		"…et son propre tirage ne donne rien : c'est justement le piège"
	)
	var ennemis: Array[FicheEntite] = [riche]
	_verifier(
		ButinDuCombat.d_un_gardien(gardien_sec, niveau).tirer_du_lieu(ennemis).is_empty(),
		"⛔⛔ Pas de repli sur le niveau dès qu'un monstre a un trésor déclaré, même si son tirage revient vide"
	)

	# 4. Un poids de 0 n'est PAS une table : un gardien qui n'a qu'une entrée écartée ne bloque pas le repli.
	var gardien_ecarte := FichePlaceable.new()
	gardien_ecarte.table_de_tresor.append({"item": _un_objet("objet_ecarte"), "poids": 0, "qte": "1"})
	_verifier(not gardien_ecarte.a_une_table_propre(), "Une entrée à poids 0 n'est pas une table")
	_verifier(not gardien_ecarte.a_un_tresor(), "…donc ce gardien ne porte aucun trésor")
	_egal(
		int(ButinDuCombat.d_un_gardien(gardien_ecarte, niveau).tirer_du_lieu(_des_ennemis_sans_tresor()).get("gold", 0)), 9,
		"…et le trésor de l'étage reprend la main"
	)

	# 5. Sans niveau, un gardien sans trésor ne donne rien du tout.
	_verifier(
		ButinDuCombat.d_un_gardien(gardien_sec, null).tirer_du_lieu(_des_ennemis_sans_tresor()).is_empty(),
		"Sans trésor ni niveau, un combat de gardien ne donne rien"
	)
	_fin("Boss : le gardien d'abord, le trésor de l'étage SEULEMENT s'il n'y a rien avant")


func test_un_coffre_suit_le_placeable_puis_le_niveau() -> void:
	_debut("Coffre ou événement : le trésor du placeable d'abord, celui de l'étage en repli")

	var niveau := DonjonEtage.new()
	niveau.goldvalue = "9d1"
	var coffre := FichePlaceable.new()
	coffre.goldvalue = "1d1"
	_egal(
		int(ButinDuCombat.tresor_d_un_placeable(coffre, niveau).get("gold", 0)), 1,
		"⭐⭐ Un coffre qui a son trésor donne le sien"
	)
	var coffre_sec := FichePlaceable.new()
	_egal(
		int(ButinDuCombat.tresor_d_un_placeable(coffre_sec, niveau).get("gold", 0)), 9,
		"⭐⭐ Sans trésor à lui, le coffre prend celui de l'étage"
	)
	_verifier(
		ButinDuCombat.tresor_d_un_placeable(coffre_sec, null).is_empty(),
		"Sans niveau, un coffre sans trésor ne donne rien"
	)
	_verifier(
		ButinDuCombat.tresor_d_un_placeable(null, DonjonEtage.new()).is_empty(),
		"Un niveau neuf ne donne rien non plus"
	)
	_fin("Coffre ou événement : le trésor du placeable d'abord, celui de l'étage en repli")


## ==============================================================================
## 5. LA FIN DU COMBAT VERSE LES DEUX : LE TRÉSOR DU LIEU ET LES DÉPOUILLES
## ==============================================================================

func test_la_victoire_verse_le_tresor_du_lieu_en_plus_des_depouilles() -> void:
	_debut("FinDeCombat : le trésor du lieu (rencontre) S'AJOUTE aux dépouilles des monstres")

	var contexte_d_avant: ButinDuCombat = GameState.butin_du_combat
	var drapeau_d_avant: bool = GameState.dernier_combat_gagne
	var fiche := FicheRencontre.new()
	fiche.goldvalue = "1d1"
	GameState.butin_du_combat = ButinDuCombat.d_une_rencontre(fiche)
	GameState.dernier_combat_gagne = false

	var monstre := FicheEntite.new()
	monstre.nom = "Monstre d'essai"
	monstre.goldvalue = "1"
	monstre.xp_donnee = 0
	var heros := FicheEntite.new()
	heros.nom = "Héros d'essai"
	heros.pv_max = 20
	heros.pv_actuels = 20

	var bourse_avant: int = GameState.gold
	var ennemis: Array[FicheEntite] = [monstre]
	var survivants: Array[FicheEntite] = [heros]
	var rapport := FinDeCombat.terminer(ennemis, survivants, true)

	_egal(rapport.or_du_lieu, 1, "⭐⭐ Le trésor de la fiche de rencontre entre dans la bourse")
	_egal(rapport.or_des_depouilles, 1, "…et la dépouille du monstre AUSSI : les deux se cumulent")
	_egal(rapport.or_total, 2, "Le rapport annonce le total des deux")
	_egal(GameState.gold - bourse_avant, rapport.or_total, "La bourse a reçu exactement ce total")

	GameState.butin_du_combat = contexte_d_avant
	GameState.dernier_combat_gagne = drapeau_d_avant
	_fin("FinDeCombat : le trésor du lieu (rencontre) S'AJOUTE aux dépouilles des monstres")


## ==============================================================================
## LES OUTILS DE L'ESSAI — des fiches montées sur place, aucune donnée du catalogue
## ==============================================================================

func _un_objet(identifiant: String) -> FicheItem:
	var objet := FicheItem.new()
	objet.id = identifiant
	objet.nom = identifiant
	objet.droppable = true
	return objet


func _des_ennemis_sans_tresor() -> Array[FicheEntite]:
	var monstre := FicheEntite.new()
	monstre.nom = "Monstre sans rien"
	return [monstre]
