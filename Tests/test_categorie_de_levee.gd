extends Node

## ⭐⭐⭐⭐⭐ LA FAMILLE DE LEVÉE QU'UN EFFET NOMME LUI-MÊME (26 déc. 2026) — la réponse à la question de l'auteur :
## « un effet qui n'applique pas un statut mais applique juste un effet comme "protection_magique", "immunité", etc…
## Comment lui attribuer une catégorie de dispel ? »
##
## CE QU'ON ÉPROUVE — LE MÉCANISME, JAMAIS UNE VALEUR DU CATALOGUE : un effet qui n'a AUCUN état du catalogue se fait
## prendre par une levée qui nomme SA famille, et par elle seule. Le vocabulaire vient du catalogue (`Statuts.
## get_categories_de_levee`), et l'essai saute proprement s'il n'offre pas deux familles à comparer.
##
## ⚠️ RIEN N'EST SAUVEGARDÉ, et aucune donnée du catalogue n'est modifiée par ce fichier.

var echecs: Array[String] = []


func _debut(nom_test: String) -> void:
	echecs.clear()
	SocleDuProjet.purger_les_etats_d_essai()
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


## Une fiche de banc d'essai : rien d'autre que des points de vie.
func _fiche() -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = "Le protégé"
	fiche.pv_max = 40
	fiche.pv_actuels = 40
	return fiche


## UN EFFET QUI NE VIENT D'AUCUN ÉTAT DU CATALOGUE — exactement le cas d'une protection ou d'une immunité posée par
## un sort : son entrée n'a donc aucune `Statut.categorie` à lire, et son genre (`PROTECTION_MAGIQUE`) ne dit aucune
## famille. Tout ce qu'une levée peut savoir de lui vient de `categorie_de_levee`.
func _poser(fiche: FicheEntite, famille: String) -> void:
	var garde := EffetCapacite.new()
	garde.type = GameConstants.Effect.PROTECTION_MAGIQUE
	garde.protection_magique = GameConstants.ProtectionMagique.PROTEGE
	garde.niveau_max_du_sort = 3
	garde.categorie_de_levee = famille
	garde.duree_type = GameConstants.EffectDuration.ROUNDS
	garde.duree_tours = 5
	fiche.poser_un_effet_durable("Protection d'essai", garde, 10)


## Une levée qui ne nomme QUE cette famille — le cas d'un « lever les malédictions » ou d'un « lever les protections » :
## elle prend ce qu'elle annonce, et rien d'autre. Rend le nombre d'entrées retirées.
func _lever(fiche: FicheEntite, famille: String) -> int:
	var journal: Array[String] = []
	return fiche.dissiper_les_etats(
		PackedStringArray([famille]), GameConstants.MethodeDispel.AUCUNE, 0, -1, 0,
		PackedStringArray(), journal
	)


func test_un_effet_nomme_sa_propre_famille_de_levee() -> void:
	_debut("Un effet sans état du catalogue nomme sa famille de levée, et cette famille le prend")

	var familles := Statuts.get_categories_de_levee()
	_verifier(familles.size() >= 2, "le catalogue propose au moins deux familles de levée")
	if familles.size() < 2:
		_fin("Un effet sans état du catalogue nomme sa famille de levée, et cette famille le prend")
		return
	var sienne := familles[0]
	var autre := familles[1]

	# 1. UNE LEVÉE D'UNE AUTRE FAMILLE NE LE PREND PAS — et le laisse en place, intact.
	var fiche := _fiche()
	_poser(fiche, sienne)
	_egal(fiche.etats_actifs.size(), 1, "La protection est posée")
	_egal(_lever(fiche, autre), 0, "Une levée d'une autre famille ne la prend pas")
	_egal(fiche.etats_actifs.size(), 1, "…et elle est toujours là")

	# 2. CELLE QUI NOMME SA FAMILLE LE PREND : c'est toute la règle.
	_egal(_lever(fiche, sienne), 1, "Une levée de sa famille la prend")
	_egal(fiche.etats_actifs.size(), 0, "…et elle s'en va")

	# 3. ⚠️⚠️ ET SANS FAMILLE, ELLE RESTE UNIVERSALEMENT LEVABLE : le champ vide (le défaut) ne rend donc RIEN
	#    indicible — c'est ce qui garantit que ce champ ne change rien pour tout ce qui existe déjà.
	var nue := _fiche()
	_poser(nue, "")
	var journal: Array[String] = []
	_egal(
		nue.dissiper_les_etats(PackedStringArray(), GameConstants.MethodeDispel.AUCUNE, 0, -1, 0,
			PackedStringArray(), journal),
		1, "Un effet sans famille est pris par une levée universelle"
	)

	_fin("Un effet sans état du catalogue nomme sa famille de levée, et cette famille le prend")
