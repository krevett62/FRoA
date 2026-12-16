extends Node

## ⭐⭐⭐ PLUSIEURS EFFETS SUR LE MÊME COUP, CHACUN AVEC SES CHANCES — la demande de l'auteur du
## 18 déc. 2026 : « on ne peut pas gérer les on hit avec plusieurs effets… on pourrait avoir 3 effets sur
## le même coup + des dégâts, les dégâts à 100 % (défaut) et chacun des trois effets réglé à des chances
## (paralysie 30 %, mort 5 %, level drain 15 %) ».
##
## ⚠️⚠️ LE TEST N'ÉCRIT NI IDENTIFIANT D'ÉTAT NI POURCENTAGE DU CATALOGUE : il CHERCHE ses états dans
## `Statuts` (des états subis qui ne tuent pas leur cible — un état qui l'abat empêcherait le suivant de
## tomber), et il éprouve le MÉCANISME seul, comme le projet le demande :
##
##   1. à 100 (le défaut de tout ce qui existe), l'effet tombe toujours et AUCUN DÉ n'est consommé —
##      l'ordre des tirages d'un combat est intact, et deux tirages à graine égale le MESURENT ;
##   2. à 0, il ne tombe jamais, sans consommer de dé non plus (il n'y a rien à tenter) ;
##   3. entre les deux, il tombe DANS LES PROPORTIONS annoncées (mesuré sur des centaines de coups) ;
##   4. DEUX états tombent sur le même coup — c'était impossible avant cette date ;
##   5. chaque état a SES chances : le plus probable tombe plus souvent, l'autre existe quand même ;
##   6. l'état d'un effet passe les portes ordinaires : l'IMMUNITÉ d'abord, la RÉSISTANCE AUX ÉTATS ensuite ;
##   7. l'ancien champ `statut_inflige` ne DOUBLE PAS l'état qu'un effet porte déjà — et ne le perd pas ;
##   8. le CHEMIN RÉEL d'une capacité (ActionsDeCombat.lancer_une_capacite) fait tout cela.

## Une graine fixe : deux tirages à graine égale sont EXACTEMENT les mêmes, ce qui permet de mesurer qu'un
## effet d'état ne consomme aucun dé — sans quoi les dégâts du second tirage changeraient.
const GRAINE := 20261218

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


## ==============================================================================
## OUTILS
## ==============================================================================

## Un combattant minimal, vivant, avec assez de PV pour encaisser plusieurs coups sans mourir : une cible
## morte ne reçoit plus d'état, et le test mesure le mécanisme, pas la létalité.
func _combattant(nom: String, pv: int = 400) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = pv
	fiche.pv_actuels = pv
	fiche.constitution = 12
	return fiche


## Un effet de dégâts sur les PV, sans sauvegarde : ce qu'on mesure alors ne dépend que des dés.
func _degats(formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = formule
	return effet


## ⭐ L'EFFET D'ÉTAT que l'auteur a demandé : il ne fait AUCUNE valeur, il POSE l'état — avec ses chances.
func _effet_d_etat(etat: Statut, chance: int) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.STATUT
	effet.statut_inflige = etat.id
	effet.chance = chance
	return effet


## ⭐⭐⭐ DES ÉTATS SUBIS DU CATALOGUE QUI NE TUENT PAS, trouvés PAR LEUR PROPRIÉTÉ (jamais par leur nom, ni
## par leur fichier : les data de l'auteur bougent). On les essaie sur un cobaye et l'on ne garde que ceux
## qui laissent un vivant porteur de l'état — un état qui abat sa cible empêcherait le suivant de tomber.
##
## ⚠️ Ceux que le catalogue RÉSERVE AUX MORTS sont écartés pour la même raison : ce ne sont pas des états
## qu'un vivant attrape, et les éprouver ici ne dirait rien du mécanisme du coup.
func _etats_qui_ne_tuent_pas(combien: int) -> Array[Statut]:
	var choisis: Array[Statut] = []
	for statut in Statuts.get_negatifs():
		if statut == null or choisis.size() >= combien or statut.reserve_aux_morts:
			continue
		var cobaye := _combattant("Le cobaye", 60)
		cobaye.appliquer_statut(statut.id, 1, "l'essai")
		if cobaye.est_vivant() and cobaye.get_statuts_actifs().has(statut.id):
			choisis.append(statut)
	return choisis


## Un coup joué par la COUCHE — le passage que tous les écrans empruntent — sur une cible : on relève ce que
## la cible a subi (ses PV perdus, ses états) et les phrases du journal.
##
## `statut_ancien` est l'ancien champ unique (`FicheCapacite.statut_inflige`, le `statut` d'un piège, d'un
## autel, d'un événement) : c'est lui qui permet d'éprouver la garde anti-double-pose.
func _frapper(effets: Array[EffetCapacite], cible: FicheEntite,
		statut_ancien: String = "") -> Dictionary:
	var liste: Array[FicheEntite] = [cible]
	var rendu := ApplicationEffets.appliquer_et_rendre(
		effets, liste, null, false, 0, statut_ancien, "l'essai"
	)
	var phrases: Array[String] = []
	for phrase in rendu.phrases:
		phrases.append(str(phrase))
	return {
		"degats": cible.pv_max - cible.pv_actuels,
		"etats": cible.get_statuts_actifs(),
		"phrases": phrases,
	}


## Combien de fois le journal a annoncé CET état : c'est ce qui distingue UNE pose de DEUX (un état non
## cumulable ne laisse qu'une entrée, donc compter les entrées ne suffirait pas — et c'est exactement le cas
## d'un état tombé deux fois sur le même coup).
func _poses(phrases: Array[String], etat: Statut) -> int:
	var nom := Statuts.get_nom(etat.id)
	var compte := 0
	for phrase in phrases:
		if phrase.contains(nom):
			compte += 1
	return compte


## Une capacité d'essai : son état, ses effets de coup. `effets_hit` est la liste que l'auteur remplit —
## « le premier (les dégâts), les suivants (les états) » — donc celle qui nous intéresse ici.
func _une_capacite(effets: Array[EffetCapacite], statut_ancien: String = "") -> FicheCapacite:
	var cap := FicheCapacite.new()
	cap.nom = "L'attaque de l'essai"
	cap.cost = GameConstants.AbilityCost.ATWILL
	cap.effets_hit = effets
	cap.statut_inflige = statut_ancien
	return cap


## ==============================================================================
## 1. À 100 %, TOUJOURS — ET AUCUN DÉ
## ==============================================================================

func test_une_chance_de_cent_ne_consomme_aucun_de() -> void:
	_debut("Un effet à 100 % tombe toujours, et sans tirer un seul dé")

	var etats := _etats_qui_ne_tuent_pas(1)
	_egal(etats.size(), 1, "le catalogue a bien un état subi qui ne tue pas sa cible")
	if etats.is_empty():
		_fin("Un effet à 100 % tombe toujours, et sans tirer un seul dé")
		return
	var etat: Statut = etats[0]

	# LE MÊME COUP, DEUX FOIS À GRAINE ÉGALE : une fois sans l'effet d'état, une fois avec lui. Si l'effet
	# d'état tirait un dé (sa chance, sa formule), les dégâts de la seconde passe seraient différents.
	seed(GRAINE)
	var temoin := _frapper([_degats("3d6")] as Array[EffetCapacite], _combattant("Le témoin"))
	seed(GRAINE)
	var avec := _frapper(
		[_degats("3d6"), _effet_d_etat(etat, 100)] as Array[EffetCapacite], _combattant("La cible")
	)

	_egal(avec["degats"], temoin["degats"], "les dégâts sont exactement les mêmes : l'effet d'état n'a pas tiré un dé")
	_verifier((avec["etats"] as PackedStringArray).has(etat.id), "…et l'état est tombé du premier coup")
	_verifier(
		not (temoin["etats"] as PackedStringArray).has(etat.id),
		"…tandis que le même coup sans lui ne pose rien"
	)
	_fin("Un effet à 100 % tombe toujours, et sans tirer un seul dé")


## ==============================================================================
## 2. À 0 %, JAMAIS — ET AUCUN DÉ NON PLUS
## ==============================================================================

func test_une_chance_de_zero_ne_declenche_jamais() -> void:
	_debut("Un effet à 0 % ne tombe jamais, et ne tire pas non plus")

	var etats := _etats_qui_ne_tuent_pas(1)
	_egal(etats.size(), 1, "le catalogue a bien un état subi qui ne tue pas sa cible")
	if etats.is_empty():
		_fin("Un effet à 0 % ne tombe jamais, et ne tire pas non plus")
		return
	var etat: Statut = etats[0]

	seed(GRAINE)
	var temoin := _frapper([_degats("3d6")] as Array[EffetCapacite], _combattant("Le témoin"))
	seed(GRAINE)
	var avec := _frapper(
		[_degats("3d6"), _effet_d_etat(etat, 0)] as Array[EffetCapacite], _combattant("La cible")
	)

	_egal(avec["degats"], temoin["degats"], "les dégâts sont les mêmes : un effet à 0 % ne tire rien")
	_verifier(
		not (avec["etats"] as PackedStringArray).has(etat.id),
		"…et l'état n'est jamais tombé"
	)
	_fin("Un effet à 0 % ne tombe jamais, et ne tire pas non plus")


## ==============================================================================
## 3. LA CHANCE SE MESURE
## ==============================================================================

## ⚠️ Ce qui est éprouvé est bien le HASARD, pas un résultat exact : sur 600 coups à 30 %, une fourchette
## large (21 % à 39 %) suffit à distinguer « la chance compte » de « il tombe toujours » ou « jamais ».
func test_la_chance_se_mesure() -> void:
	_debut("Un effet à 30 % tombe dans les proportions annoncées")

	var etats := _etats_qui_ne_tuent_pas(1)
	_egal(etats.size(), 1, "le catalogue a bien un état subi qui ne tue pas sa cible")
	if etats.is_empty():
		_fin("Un effet à 30 % tombe dans les proportions annoncées")
		return
	var etat: Statut = etats[0]

	var chance := 30
	var coups := 600
	var tombes := 0
	seed(GRAINE)
	for i in coups:
		var cible := _combattant("La cible %d" % i)
		_frapper([_effet_d_etat(etat, chance)] as Array[EffetCapacite], cible)
		if cible.get_statuts_actifs().has(etat.id):
			tombes += 1

	var attendu := int(float(coups) * float(chance) / 100.0)
	var minimum := int(float(attendu) * 0.7)
	var maximum := int(float(attendu) * 1.3)
	_verifier(
		tombes >= minimum and tombes <= maximum,
		"l'état est tombé %d fois sur %d coups à %d %% (attendu : %d à %d)" % [
			tombes, coups, chance, minimum, maximum]
	)
	_verifier(tombes > 0 and tombes < coups, "ni toujours, ni jamais : c'est bien un tirage")
	_fin("Un effet à 30 % tombe dans les proportions annoncées")


## ==============================================================================
## 4. PLUSIEURS ÉTATS SUR LE MÊME COUP
## ==============================================================================

func test_deux_etats_tombent_sur_le_meme_coup() -> void:
	_debut("Deux états tombent sur le même coup, et sans consommer un seul dé")

	var etats := _etats_qui_ne_tuent_pas(2)
	_egal(etats.size(), 2, "le catalogue a deux états subis qui ne tuent pas leur cible")
	if etats.size() < 2:
		_fin("Deux états tombent sur le même coup, et sans consommer un seul dé")
		return
	var premier: Statut = etats[0]
	var second: Statut = etats[1]

	seed(GRAINE)
	var temoin := _frapper([_degats("3d6")] as Array[EffetCapacite], _combattant("Le témoin"))
	seed(GRAINE)
	var avec := _frapper(
		[_degats("3d6"), _effet_d_etat(premier, 100), _effet_d_etat(second, 100)] as Array[EffetCapacite],
		_combattant("La cible")
	)

	var actifs: PackedStringArray = avec["etats"]
	_verifier(actifs.has(premier.id), "le premier état est tombé")
	_verifier(actifs.has(second.id), "…et le SECOND aussi, sur le même coup : c'est la demande de l'auteur")
	_egal(avec["degats"], temoin["degats"], "aucun des deux n'a tiré un dé")
	_fin("Deux états tombent sur le même coup, et sans consommer un seul dé")


## ==============================================================================
## 5. CHACUN SES CHANCES
## ==============================================================================

func test_chaque_etat_a_ses_propres_chances() -> void:
	_debut("Chaque état d'un même coup garde ses propres chances")

	var etats := _etats_qui_ne_tuent_pas(2)
	_egal(etats.size(), 2, "le catalogue a deux états subis qui ne tuent pas leur cible")
	if etats.size() < 2:
		_fin("Chaque état d'un même coup garde ses propres chances")
		return
	var probable: Statut = etats[0]
	var rare: Statut = etats[1]

	# UN SEUL ET MÊME COUP, deux états aux chances très différentes : le plus probable doit tomber
	# nettement plus souvent, et les deux doivent exister.
	var coups := 600
	var compte_probable := 0
	var compte_rare := 0
	seed(GRAINE)
	for i in coups:
		var cible := _combattant("La cible %d" % i)
		_frapper(
			[_effet_d_etat(probable, 80), _effet_d_etat(rare, 20)] as Array[EffetCapacite], cible
		)
		var actifs := cible.get_statuts_actifs()
		if actifs.has(probable.id):
			compte_probable += 1
		if actifs.has(rare.id):
			compte_rare += 1

	_verifier(compte_rare > 0, "le rare est tombé quelquefois (%d coups sur %d)" % [compte_rare, coups])
	_verifier(
		compte_probable < coups, "le probable n'est pas tombé à TOUS les coups (%d sur %d)" % [
			compte_probable, coups]
	)
	_verifier(
		compte_probable > compte_rare,
		"le plus probable tombe plus souvent que l'autre (%d contre %d)" % [compte_probable, compte_rare]
	)
	_fin("Chaque état d'un même coup garde ses propres chances")


## ==============================================================================
## 6. LES PORTES : IMMUNITÉ, PUIS RÉSISTANCE AUX ÉTATS
## ==============================================================================

func test_l_etat_d_un_effet_passe_les_portes() -> void:
	_debut("L'état porté par un effet subit l'immunité, puis la résistance aux états")

	var etats := _etats_qui_ne_tuent_pas(1)
	_egal(etats.size(), 1, "le catalogue a bien un état subi qui ne tue pas sa cible")
	if etats.is_empty():
		_fin("L'état porté par un effet subit l'immunité, puis la résistance aux états")
		return
	var etat: Statut = etats[0]
	var effets := [_effet_d_etat(etat, 100)] as Array[EffetCapacite]

	# FACE 1 — sans rien, l'état tombe : c'est la référence des deux autres faces.
	var libre := _combattant("La cible libre")
	_frapper(effets, libre)
	_verifier(libre.get_statuts_actifs().has(etat.id), "sans défense, l'état de l'effet tombe")

	# FACE 2 — INSENSIBLE : l'immunité est une promesse absolue, et elle parle AVANT la résistance.
	var insensible := _combattant("L'insensible")
	insensible.statuts_immunises = PackedStringArray([etat.id])
	var rendu_immunite := _frapper(effets, insensible)
	_verifier(not insensible.get_statuts_actifs().has(etat.id), "un insensible ne prend pas l'état")
	_verifier(
		_poses(rendu_immunite["phrases"], etat) > 0 and _dit_l_immunite(rendu_immunite["phrases"]),
		"…et le journal le DIT (insensible, pas « résiste »)"
	)

	# FACE 3 — RÉSISTANT : la résistance aux états est un pourcentage qu'on tente, et à 100 % il passe toujours.
	var resistant := _combattant("Le résistant")
	resistant.statuts_resistance = 100
	var rendu_resistance := _frapper(effets, resistant)
	_verifier(not resistant.get_statuts_actifs().has(etat.id), "à 100 % de résistance, l'état ne tombe pas")
	_verifier(
		_dit_qu_il_resiste(rendu_resistance["phrases"]), "…et le journal dit qu'il a résisté"
	)
	_fin("L'état porté par un effet subit l'immunité, puis la résistance aux états")


## Les phrases disent-elles « insensible » (l'immunité) ?
func _dit_l_immunite(phrases: Array[String]) -> bool:
	for phrase in phrases:
		if phrase.contains("insensible"):
			return true
	return false


## Les phrases disent-elles « résiste » (la résistance aux états) ?
func _dit_qu_il_resiste(phrases: Array[String]) -> bool:
	for phrase in phrases:
		if phrase.contains("résiste"):
			return true
	return false


## ==============================================================================
## 7. L'ANCIEN CHAMP NE DOUBLE PAS L'ÉTAT D'UN EFFET
## ==============================================================================

## ⭐⭐⭐ LA GARDE QUI PERMET AUX DEUX FORMES DE COEXISTER : une capacité peut garder son ancien
## `statut_inflige` alors qu'un de ses effets porte déjà le même état. L'état ne doit tomber qu'UNE fois —
## et il ne doit surtout pas DISPARAÎTRE : les deux passes doivent écrire les mêmes phrases.
func test_l_ancien_champ_ne_double_pas_l_etat_d_un_effet() -> void:
	_debut("L'ancien champ se tait quand un effet porte déjà l'état — et ne le perd pas")

	var etats := _etats_qui_ne_tuent_pas(1)
	_egal(etats.size(), 1, "le catalogue a bien un état subi qui ne tue pas sa cible")
	if etats.is_empty():
		_fin("L'ancien champ se tait quand un effet porte déjà l'état — et ne le perd pas")
		return
	var etat: Statut = etats[0]

	# ⚠️ LES DEUX CIBLES PORTENT LE MÊME NOM, volontairement : les phrases du journal nomment leur cible,
	# et c'est la POSE de l'état qu'on compare — pas la cible.
	var vide: Array[EffetCapacite] = []
	seed(GRAINE)
	var par_le_champ := _frapper(vide, _combattant("La cible"), etat.id)
	seed(GRAINE)
	var par_les_deux := _frapper(
		[_effet_d_etat(etat, 100)] as Array[EffetCapacite], _combattant("La cible"), etat.id
	)

	_egal(_poses(par_le_champ["phrases"], etat), 1, "l'ancien champ seul pose l'état UNE fois")
	_egal(
		_poses(par_les_deux["phrases"], etat), 1,
		"l'ancien champ ET l'effet ne le posent qu'UNE fois (pas de double pose)"
	)
	_egal(
		str(par_les_deux["phrases"]), str(par_le_champ["phrases"]),
		"les deux passes écrivent exactement les mêmes phrases : rien n'a été perdu"
	)
	_fin("L'ancien champ se tait quand un effet porte déjà l'état — et ne le perd pas")


## ==============================================================================
## 8. LE CHEMIN RÉEL D'UNE CAPACITÉ
## ==============================================================================

func test_le_chemin_reel_d_une_capacite() -> void:
	_debut("Une capacité de combat pose l'état de ses effets — une seule fois, ancien champ compris")

	var etats := _etats_qui_ne_tuent_pas(1)
	_egal(etats.size(), 1, "le catalogue a bien un état subi qui ne tue pas sa cible")
	if etats.is_empty():
		_fin("Une capacité de combat pose l'état de ses effets — une seule fois, ancien champ compris")
		return
	var etat: Statut = etats[0]

	# FACE 1 — l'état porté par l'EFFET, par le chemin que l'écran de combat emprunte.
	seed(GRAINE)
	var cible := _combattant("La victime")
	var rapport := ActionsDeCombat.lancer_une_capacite(
		ReglesD20.new(), _combattant("Le frappeur"),
		_une_capacite([_degats("2d6"), _effet_d_etat(etat, 100)] as Array[EffetCapacite]),
		[cible] as Array[FicheEntite]
	)
	_egal(rapport["valide"], true, "la capacité part")
	_verifier(cible.pv_actuels < cible.pv_max, "…son effet de dégâts passe (les dés sont tombés)")
	_verifier(cible.get_statuts_actifs().has(etat.id), "…et l'état de son effet aussi, par le combat")

	# FACE 2 — l'ANCIEN champ seul, et FACE 3 — les deux à la fois : autant de poses dans les trois cas.
	seed(GRAINE)
	var cible_ancienne := _combattant("La victime de l'ancien champ")
	var rapport_ancien := ActionsDeCombat.lancer_une_capacite(
		ReglesD20.new(), _combattant("Le frappeur"),
		_une_capacite([_degats("2d6")] as Array[EffetCapacite], etat.id),
		[cible_ancienne] as Array[FicheEntite]
	)
	seed(GRAINE)
	var cible_double := _combattant("La victime des deux")
	var rapport_double := ActionsDeCombat.lancer_une_capacite(
		ReglesD20.new(), _combattant("Le frappeur"),
		_une_capacite([_degats("2d6"), _effet_d_etat(etat, 100)] as Array[EffetCapacite], etat.id),
		[cible_double] as Array[FicheEntite]
	)

	var textes: Array[String] = []
	for phrase in rapport_ancien["phrases"]:
		textes.append(str(phrase))
	_egal(_poses(textes, etat), 1, "l'ancien champ seul pose l'état UNE fois par le combat")

	var textes_doubles: Array[String] = []
	for phrase in rapport_double["phrases"]:
		textes_doubles.append(str(phrase))
	_egal(
		_poses(textes_doubles, etat), 1,
		"les deux formes ensemble ne le posent qu'UNE fois, elles aussi"
	)
	_verifier(cible_double.get_statuts_actifs().has(etat.id), "…et l'état est bien tombé")
	_fin("Une capacité de combat pose l'état de ses effets — une seule fois, ancien champ compris")
