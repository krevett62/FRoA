extends Control

## ⭐⭐⭐ HARNAIS : PLUSIEURS EFFETS SUR LE MÊME COUP, CHACUN AVEC SES CHANCES — la demande de l'auteur du
## 18 déc. 2026 : « on ne peut pas gérer les on hit avec plusieurs effets… les dégâts à 100 % (défaut) et
## chacun des trois effets réglé à des chances (paralysie 30 %, mort 5 %, level drain 15 %) ».
##
## La capture donne à voir, en une image, les trois faits de la règle :
##   • les DÉGÂTS tombent à tous les coups (100 %, le défaut) ;
##   • TROIS états tombent sur le même coup, chacun à son rythme — le tableau compte les poses ;
##   • l'ORDRE DES DÉS N'A PAS BOUGÉ : à graine égale, le même coup donne les mêmes dégâts avec ou sans les
##     effets d'état (un effet à 100 % ne tire aucun dé, et un effet à 0 % non plus).
##
## ⚠️⚠️ AUCUN IDENTIFIANT NI POURCENTAGE DU CATALOGUE N'EST ÉCRIT ICI : les états sont CHERCHÉS par
## propriété (les premiers états SUBIS qui ne tuent pas leur cible), et les chances affichées sont celles
## que le harnais a posées. C'est le harnais qui les choisit, pas les données de l'auteur.
##
## ⚠️ Rien n'est écrit nulle part : ni fiche, ni sauvegarde, ni simulation — les cibles naissent et meurent
## dans cette scène.

## Le nombre de coups joués pour le tableau : assez pour que les pourcentages veulent dire quelque chose,
## assez peu pour que la capture soit instantanée.
const COUPS := 400

## Les chances que le harnais pose sur les trois états — ses valeurs à lui, illustratives.
const CHANCE_DU_PREMIER := 30
const CHANCE_DU_DEUXIEME := 15
const CHANCE_DU_TROISIEME := 5

## Une graine fixe : les deux passes de l'ordre des dés doivent être comparables au dé près.
const GRAINE := 20261218


func _ready() -> void:
	var etats := _etats_subis(3)
	if etats.size() < 3:
		_dire("Le catalogue n'a pas trois états subis qui ne tuent pas leur cible : rien à montrer.")
		return

	var premier: Statut = etats[0]
	var deuxieme: Statut = etats[1]
	var troisieme: Statut = etats[2]

	# L'ORDRE DES DÉS, MESURÉ : deux effets de DÉGÂTS séparés par un état à 100 % (le défaut) et un état à
	# 0 %, à graine égale. Si les deux états tiraient un dé, le second effet de dégâts ne tomberait pas sur
	# le même nombre — c'est ce que la capture vérifie à l'œil.
	seed(GRAINE)
	var sans_etats := _frapper([_degats("2d6"), _degats("1d6")] as Array[EffetCapacite])
	seed(GRAINE)
	var avec_etats := _frapper([
		_degats("2d6"),
		_effet_d_etat(premier, 100),
		_effet_d_etat(deuxieme, 0),
		_degats("1d6"),
	] as Array[EffetCapacite])

	# LE TABLEAU : chaque état, compté sur COUPS attaques indépendantes (une cible neuve à chaque fois —
	# un état ne se pose pas sur un mort, et une cible blessée fausserait la dernière ligne).
	var comptes := {}
	seed(GRAINE)
	for i in COUPS:
		var cible := _cible("La victime %d" % i)
		_frapper_application([
			_degats("2d6"),
			_effet_d_etat(premier, CHANCE_DU_PREMIER),
			_effet_d_etat(deuxieme, CHANCE_DU_DEUXIEME),
			_effet_d_etat(troisieme, CHANCE_DU_TROISIEME),
		] as Array[EffetCapacite], cible)
		for identifiant in cible.get_statuts_actifs():
			comptes[identifiant] = int(comptes.get(identifiant, 0)) + 1

	var lignes := PackedStringArray()
	lignes.append("ÉTATS SUR UN MÊME COUP — %d attaques, une cible neuve à chaque fois" % COUPS)
	lignes.append("")
	lignes.append("Le coup : 2d6 dégâts à 100 %% (le défaut), puis trois états à %d %%, %d %% et %d %%." % [
		CHANCE_DU_PREMIER, CHANCE_DU_DEUXIEME, CHANCE_DU_TROISIEME])
	lignes.append("")
	for etat in [premier, deuxieme, troisieme]:
		var tombes: int = int(comptes.get(etat.id, 0))
		lignes.append("  %-24s %4d fois sur %d  (%d %%)" % [
			Statuts.get_nom(etat.id), tombes, COUPS, int(round(float(tombes) * 100.0 / float(COUPS)))])
	lignes.append("")
	lignes.append("LES DÉS, À GRAINE ÉGALE — deux effets de dégâts, séparés par un état à 100 % et un état à 0 % :")
	lignes.append("  sans les états : %d dégâts au total" % int(sans_etats["degats"]))
	lignes.append("  avec les états : %d dégâts au total" % int(avec_etats["degats"]))
	lignes.append("  → %s" % (
		"identiques : les deux états n'ont tiré AUCUN dé, l'ordre des tirages est intact."
		if int(sans_etats["degats"]) == int(avec_etats["degats"])
		else "DIFFÉRENTS : un effet d'état a tiré des dés pour rien — à regarder de près."
	))
	lignes.append("")
	lignes.append("Les états montrés sont cherchés PAR LEUR PROPRIÉTÉ (les trois premiers états subis du")
	lignes.append("catalogue qui ne tuent pas leur cible) : aucune donnée de l'auteur n'est citée ici.")
	_dire("\n".join(lignes))


## ==============================================================================
## LE HARNAIS
## ==============================================================================

func _dire(texte: String) -> void:
	var etiquette := Label.new()
	etiquette.text = texte
	etiquette.position = Vector2(24, 18)
	etiquette.add_theme_font_size_override("font_size", 18)
	add_child(etiquette)
	print(texte)


func _cible(nom: String) -> FicheEntite:
	var fiche := FicheEntite.new()
	fiche.nom = nom
	fiche.pv_max = 400
	fiche.pv_actuels = 400
	fiche.constitution = 12
	return fiche


## LES ÉTATS SUBIS QUI NE TUENT PAS, trouvés par leur propriété — jamais par leur nom ni leur fichier.
func _etats_subis(combien: int) -> Array[Statut]:
	var choisis: Array[Statut] = []
	for statut in Statuts.get_negatifs():
		if statut == null or choisis.size() >= combien or statut.reserve_aux_morts:
			continue
		var cobaye := _cible("Le cobaye")
		cobaye.appliquer_statut(statut.id, 1, "le harnais")
		if cobaye.est_vivant() and cobaye.get_statuts_actifs().has(statut.id):
			choisis.append(statut)
	return choisis


func _degats(formule: String) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.DAMAGE
	effet.cible_stat = GameConstants.EffectTarget.HP
	effet.formule = formule
	return effet


func _effet_d_etat(etat: Statut, chance: int) -> EffetCapacite:
	var effet := EffetCapacite.new()
	effet.type = GameConstants.Effect.STATUT
	# ⭐⭐⭐⭐⭐ L'ÉTAT SE RANGE DANS LA LISTE DE L'EFFET (5 janv. 2027) : le champ singulier
	# `EffetCapacite.statut_inflige` a été RETIRÉ — c'est `statuts_infliges` que `les_etats_infliges` relit.
	effet.statuts_infliges = PackedStringArray([etat.id])
	effet.chance = chance
	return effet


## Un coup joué par la COUCHE, sur une cible neuve : on rend ses dégâts et ses états.
func _frapper(effets: Array[EffetCapacite]) -> Dictionary:
	var cible := _cible("La victime")
	_frapper_application(effets, cible)
	return {
		"degats": cible.pv_max - cible.pv_actuels,
		"etats": cible.get_statuts_actifs(),
	}


func _frapper_application(effets: Array[EffetCapacite], cible: FicheEntite) -> void:
	var cibles: Array[FicheEntite] = [cible]
	ApplicationEffets.appliquer_et_rendre(effets, cibles, null, false, 0, "", "l'attaque de l'essai")
