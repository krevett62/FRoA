class_name ApplicationEffets

## ⭐ APPLIQUER UN EFFET À QUELQU'UN : la règle écrite UNE FOIS, pour tout ce qui n'est pas un pouvoir.
##
## Un `EffetCapacite` décrit ce qu'une chose FAIT (des dégâts, des soins, une exécution) ; c'est le
## vocabulaire des POUVOIRS, et quatre sources s'en servent déjà :
##   • un pouvoir lancé en combat (voir `ActionsDeCombat.lancer_une_capacite`) ;
##   • le PIÈGE d'une case — sa `FichePiege` (`Piege.appliquer_les_effets`) ;
##   • l'USAGE d'un placeable — un autel qui bénit, une statue qui maudit (`Usage.utiliser`) ;
##   • l'effet d'une CASE DE TERRAIN — ce que le sol fait à qui s'y tient (`EffetsDuTerrain`).
## Les autres appliquent donc leurs effets ICI, et non chacun dans son coin : la sauvegarde,
## la mitigation et la façon de poser un état ne se recopient pas.
##
## ⚠️ LA SAUVEGARDE APPARTIENT AU SYSTÈME : c'est `ReglesCombat.jet_de_sauvegarde_d_effet` qui juge,
## et chacun des deux systèmes a la sienne (le d20 lit `effet.sauvegarde`, le d100 `effet.stat_dd`).
## Ce module ne connaît donc aucune formule — comme partout ailleurs dans `Engine/`.


## QUI l'effet prend, dans la troupe : `ALL` = tout le monde (c'est la valeur des pièges de case),
## sinon UN membre vivant au hasard. Même logique que `Voyage.get_cibles()`, sans dépendre du module
## des voyages.
static func get_cibles(cible: GameConstants.Target, membres: Array[FicheEntite]) -> Array[FicheEntite]:
	var vivants: Array[FicheEntite] = []
	for membre in membres:
		if membre != null and membre.est_vivant():
			vivants.append(membre)
	if vivants.is_empty():
		return vivants
	if cible == GameConstants.Target.ALL:
		return vivants
	# ⭐⭐⭐ UN CACHÉ N'EST PAS CHOISI (voir Discretion) : ni par une attaque, ni par une capacité à
	# cible UNIQUE — il est IGNORÉ dans le choix, et non « raté ». ⚠️ La capacité de MASSE, sortie
	# juste au-dessus, ne filtre rien : elle ne choisit personne, donc elle le touche.
	var candidats := Discretion.filtrer_les_ciblables(vivants)
	if candidats.is_empty():
		return [] as Array[FicheEntite]
	var choisis: Array[FicheEntite] = []
	choisis.append(candidats[DiceUtils.get_value("1d%d" % candidats.size()) - 1])
	return choisis


## Applique une liste d'effets à des cibles DÉJÀ désignées, puis l'état éventuel de la source.
## Renvoie les phrases du journal, dans l'ordre où les choses se sont produites.
##
## `autorise_sauvegarde` et `dd_sauvegarde` viennent de la SOURCE (le piège, le placeable) — une
## source qui n'autorise pas de jet en fait jouer aucun. `statut` est l'état qu'elle inflige, et
## `nom_source` le nom qu'on lit dans le journal (« Dards empoisonnés »). `type_d20` / `ability_d100`
## ne servent qu'à IMPOSER un type de sauvegarde : `AUCUNE` / `NONE` veut dire « je ne dis rien »,
## et c'est alors l'effet qui décide — c'est la convention de tout le projet.
##
## ⭐⭐⭐ UN `lanceur` CHANGE LA VALEUR DES EFFETS (14 déc. 2026) : c'est ce qui manquait pour qu'un SORT de
## combat passe par ici. Avec un lanceur, la formule monte avec SON niveau et avec l'emplacement dépensé, et la
## caractéristique qu'elle nomme (« 1d6 + Force ») est la sienne — c'est `FicheEntite.valeur_d_un_effet`,
## exactement ce que fait combat.gd. ⚠️ SANS LANCEUR, RIEN NE CHANGE : un piège, un autel, une statue lisent
## leur formule telle quelle, comme ils l'ont toujours fait.
## ⭐⭐⭐ `appliquer_et_rendre` REND LE RÉSULTAT COMPLET — les phrases ET les chiffres, une ligne par (effet,
## cible) (décision de l'auteur, 14 déc. 2026 : le module gère tout, chaque écran lit ce qu'il lui faut). C'est
## ici que vit le travail ; `appliquer`, juste au-dessus, n'en est plus qu'un emballage qui rend les phrases, et
## c'est lui que les pièges, les autels, les statues et l'écran de combat appellent depuis toujours.
##
## ⭐⭐⭐⭐⭐ COMBIEN DE RENVOIS SONT EN COURS, ET C'EST LE GARDE-FOU DU RENVOI (26 déc. 2026) : une protection qui
## renvoie un sort le fait repasser par cette même porte, et si le lanceur en porte une aussi, elle pourrait le
## renvoyer à son tour — sans fin. Un sort ne se renvoie donc qu'UNE FOIS : au-delà, la protection protège, mais ne
## renvoie plus. C'est un COMPTEUR (et non un booléen) pour que deux renvois légitimes d'un même tour — deux sorts,
## deux cibles — ne se bloquent pas l'un l'autre.
static var _renvois_en_cours: int = 0


## ⚠️⚠️ LES CHIFFRES SONT MESURÉS, PAS RECOPIÉS : on photographie l'état de la cible avant et après son effet, et
## la différence EST le montant (voir ResultatEffets.ajouter). C'est ce qui empêche un mot flottant de dire autre
## chose que ce que la fiche a subi.
static func appliquer_et_rendre(
		effets: Array[EffetCapacite],
		cibles: Array[FicheEntite],
		regles: ReglesCombat,
		autorise_sauvegarde: bool = false,
		dd_sauvegarde: int = 0,
		statut: String = "",
		nom_source: String = "",
		type_d20: GameConstants.TypeSauvegarde = GameConstants.TypeSauvegarde.AUCUNE,
		ability_d100: GameConstants.Abilities = GameConstants.Abilities.NONE,
		niveau_effet: int = 0,
		lanceur: FicheEntite = null,
		slots_en_plus: int = 0,
		les_heros: Array = [],
		capacite: FicheCapacite = null
	) -> ResultatEffets:
	var resultat := ResultatEffets.new()
	# ⚠️⚠️ RIEN À FAIRE SEULEMENT quand il n'y a NI effet NI ÉTAT. L'ancienne garde s'arrêtait sur les
	# seuls effets vides, et un piège dont le SEUL effet est l'état qu'il inflige (une dalle
	# endormeuse, des dards paralysants) ne posait donc rien — alors que `Usage.utiliser` laisse
	# passer ce cas depuis toujours (« rien à faire » y vaut `effets.is_empty() ET statut vide »).
	if (effets.is_empty() and statut.strip_edges().is_empty()) or cibles.is_empty():
		return resultat
	# ⭐⭐⭐⭐⭐ LE TYPE D'ENTITÉ DE LA CAPACITÉ (12 janv. 2027) : une capacité dont le `targettype` n'est pas `ALL` ne
	# touche QUE les créatures de ce type. Le ciblage des écrans, de l'IA et du camp l'a déjà filtré ; cette garde
	# est la seconde porte, celle qui protège aussi les appels directs, les zones et les pièges.
	var cibles_hors_type: Array[FicheEntite] = []
	if capacite != null and capacite.targettype != GameConstants.TypeEntite.ALL:
		for membre in cibles:
			if membre == null:
				continue
			if not capacite.accepte_l_entite(membre):
				cibles_hors_type.append(membre)
				resultat.phrases.append("  %s n'est pas du type visé (%s)" % [
					_le_nom(membre, les_heros),
					GameConstants.get_nom_type_entite(capacite.targettype),
				])
	# ⭐⭐⭐ UN EFFET « RIPOSTE » NE S'APPLIQUE PAS MAINTENANT : IL S'INSCRIT SUR LA CIBLE (17 déc. 2026, seconde
	# porte de la riposte, demande de l'auteur : « un bouclier de feu qui procure 50 % de résistance (fixe) et 1d6
	# dégâts de riposte PAR NIVEAU du lanceur — on crée une capacité active avec 2 effets (durée X rounds) »).
	#
	# C'est ce qui la distingue d'un effet ordinaire : ses `formule`, `type_degats` et `cible_stat` décrivent ce
	# qui TOMBERA SUR L'ATTAQUANT plus tard — jamais ce qui tombe sur la cible maintenant. On sépare donc les
	# deux familles AVANT la boucle, et chacune prend son chemin.
	var effets_a_appliquer: Array[EffetCapacite] = []
	var ripostes_a_inscrire: Array[EffetCapacite] = []
	for element in effets:
		var candidat: EffetCapacite = element
		if candidat == null:
			continue
		if candidat.type == GameConstants.Effect.RIPOSTE:
			ripostes_a_inscrire.append(candidat)
		else:
			effets_a_appliquer.append(candidat)

	# ⭐⭐⭐ UNE CIBLE QUI ÉCARTE CETTE CAPACITÉ N'EN REÇOIT RIEN (21 déc. 2026) : une immunité à la capacité
	# elle-même, ou aux sorts de ce niveau d'emplacement (voir GameConstants.Effect.IMMUNITE_CAPACITE et
	# IMMUNITE_SORT_NIVEAU, puis FicheEntite.ecarte_la_capacite).
	# ⚠️ LE NIVEAU DÉPENSÉ SE RELIT ICI : `maxi(0, niveau_slot) + slots_en_plus` redonne exactement ce que la
	# dépense a annoncé — un tour de magie vaut 0, un sort de niveau 3 dépensé dans un emplacement de 5 vaut 5.
	# ⚠️ ET LE JOURNAL LE DIT, sans quoi un sort qui ne fait rien ressemble à un défaut du moteur.
	var niveau_depense := -1
	if capacite != null and lanceur != null:
		niveau_depense = lanceur.niveau_d_emplacement_depense(capacite, slots_en_plus)
	var cibles_ecartees: Array[FicheEntite] = []
	# ⭐⭐⭐⭐⭐ LA PROTECTION ANTI-MAGIE, ELLE, NE SE DEMANDE PAS : ELLE SE DÉPENSE (26 déc. 2026 — « protect =
	# annule le sort sur le personnage, reflect = renvoie l'effet sur le lanceur, absorb = protect + nourrit les
	# slots du personnage du niveau de sort absorbé (sans dépasser son maximum évidemment) »).
	# Une immunité répond toujours oui sans rien perdre ; une protection a une VALEUR qui fond du niveau de chaque
	# sort qu'elle arrête, et qui la dissipe à zéro. D'où DEUX questions, dans cet ordre, et jamais l'inverse :
	# `ecarte_la_capacite` (gratuite) d'abord, `protection_magique_contre` (qui consomme) SEULEMENT si rien d'autre
	# n'a déjà écarté le sort — on ne vide pas une protection pour un sort qu'une immunité arrêtait de toute façon.
	var protections: Dictionary = {}
	if capacite != null:
		for membre in cibles:
			if membre == null or cibles_hors_type.has(membre):
				continue
			var ecarte := membre.ecarte_la_capacite(capacite, niveau_depense)
			var protection := GameConstants.ProtectionMagique.AUCUNE
			if not ecarte:
				protection = membre.protection_magique_contre(niveau_depense)
			if not ecarte and protection == GameConstants.ProtectionMagique.AUCUNE:
				continue
			cibles_ecartees.append(membre)
			protections[membre] = protection
			var nom_du_sort := nom_source if not nom_source.is_empty() else capacite.nom
			# ⚠️ LE JOURNAL DIT LEQUEL DES QUATRE CAS. Sans cela, un sort qui ne fait rien ressemble à un défaut
			# du moteur — et les quatre se ressemblent de l'extérieur : la cible n'encaisse rien.
			match protection:
				GameConstants.ProtectionMagique.RENVOIE:
					resultat.phrases.append("  %s renvoie %s à son lanceur" % [
						_le_nom(membre, les_heros), nom_du_sort])
				GameConstants.ProtectionMagique.ABSORBE:
					resultat.phrases.append("  %s absorbe %s" % [_le_nom(membre, les_heros), nom_du_sort])
				GameConstants.ProtectionMagique.PROTEGE:
					resultat.phrases.append("  %s est protégé de %s" % [_le_nom(membre, les_heros), nom_du_sort])
				_:
					resultat.phrases.append("  %s est insensible à %s" % [_le_nom(membre, les_heros), nom_du_sort])

	# ⭐⭐⭐⭐⭐ CE QUE LA PROTECTION FAIT DE PLUS QU'ÉCARTER LE SORT (26 déc. 2026) :
	#   • ABSORBE — elle NOURRIT un emplacement DU NIVEAU ABSORBÉ, et jamais au-delà de ce que la fiche peut avoir
	#     à ce niveau (`get_slots_max`, qui compte les dons) : elle remplit un emplacement DÉPENSÉ, elle n'en
	#     invente pas. ⚠️ Un niveau 0 (un tour de magie) n'en rend aucun : il n'y a pas d'emplacement à rendre.
	#   • RENVOIE — l'effet repart vers SON LANCEUR et repasse par la porte ordinaire : sa sauvegarde y est jouée
	#     pour lui, ses résistances s'appliquent, et ses phrases suivent celles du sort.
	#     ⚠️ UN SEUL RENVOI PAR SORT (voir `_renvois_en_cours`) : deux protections qui se renvoient l'une à l'autre
	#     se le renverraient sans fin.
	for membre in cibles_ecartees:
		var protection: GameConstants.ProtectionMagique = protections.get(
				membre, GameConstants.ProtectionMagique.AUCUNE)
		if protection == GameConstants.ProtectionMagique.ABSORBE:
			var niveau_absorbe := maxi(0, niveau_depense)
			if niveau_absorbe >= 1 and not membre.spell_slots_actuels.is_empty():
				var index := clampi(niveau_absorbe - 1, 0, membre.spell_slots_actuels.size() - 1)
				if membre.spell_slots_actuels[index] < membre.get_slots_max(niveau_absorbe):
					membre.spell_slots_actuels[index] += 1
					resultat.phrases.append("  %s récupère un emplacement de niveau %d" % [
						_le_nom(membre, les_heros), niveau_absorbe])
		elif protection == GameConstants.ProtectionMagique.RENVOIE:
			if lanceur == null or lanceur == membre or _renvois_en_cours > 0:
				continue
			_renvois_en_cours += 1
			var cible_du_renvoi: Array[FicheEntite] = [lanceur]
			var renvoye := appliquer_et_rendre(
					effets, cible_du_renvoi, regles, autorise_sauvegarde, dd_sauvegarde, statut, nom_source,
					type_d20, ability_d100, niveau_effet, lanceur, slots_en_plus, les_heros, capacite)
			_renvois_en_cours -= 1
			resultat.phrases.append_array(renvoye.phrases)

	for membre in cibles:
		if cibles_hors_type.has(membre) or cibles_ecartees.has(membre):
			continue
		for effet in effets_a_appliquer:
			# ⭐⭐⭐⭐⭐ LE TYPE D'ENTITÉ DE L'EFFET (12 janv. 2027) : un effet dont le `targettype` vise un type précis
			# ne s'applique qu'à ce type, même quand la capacité prend tout le monde. On le DIT au journal, sans quoi
			# un effet qui ne fait rien ressemble à un défaut du moteur.
			if not effet.s_applique_a_l_entite(membre):
				var phrase_hors_type: Array[String] = [
					"  %s n'est pas du type visé (%s)" % [
						_le_nom(membre, les_heros),
						GameConstants.get_nom_type_entite(effet.targettype),
					]
				]
				var etat_hors_type := resultat._instantane(membre)
				resultat.ajouter(membre, effet, phrase_hors_type, etat_hors_type, etat_hors_type, false)
				continue
			# ⭐⭐⭐⭐⭐ UNE CIBLE INSONSIBLE AUX TYPES DE CET EFFET N'EN REÇOIT RIEN (7 janv. 2027) : c'est la porte
			# de `IMMUNITE_TYPES` — « insensible aux sorts », « insensible aux effets psychiques » —, et elle se
			# demande EFFET PAR EFFET, là où `IMMUNITE_CAPACITE` écarte la capacité ENTIÈRE plus haut. Un sort qui
			# frappe l'esprit ET brûle le corps est donc refusé sur l'un et passe sur l'autre.
			# ⚠️ LE JOURNAL LE DIT, sans quoi un sort qui ne fait rien ressemble à un défaut du moteur.
			var mot_refuse := membre.mot_immunise_parmi(
					ReglesCombat.types_de_l_effet(effet, capacite))
			if not mot_refuse.is_empty():
				resultat.phrases.append("  %s est insensible à « %s »" % [
					_le_nom(membre, les_heros), mot_refuse])
				continue
			# ⭐ LA PHOTOGRAPHIE AVANT, puis l'effet, puis celle d'APRÈS : c'est là, et nulle part ailleurs, que
			# le module apprend ce qui vient de se passer. Une seule paire par couple (effet, cible).
			var avant := resultat._instantane(membre)
			var verdict := {}
			var ici: Array[String] = _appliquer_un_effet(
					effet, membre, regles, autorise_sauvegarde, dd_sauvegarde, type_d20, ability_d100,
					nom_source, niveau_effet, lanceur, slots_en_plus, les_heros, capacite, verdict)
			resultat.ajouter(membre, effet, ici, avant, resultat._instantane(membre),
					bool(verdict.get("resiste", false)))
	# L'ÉTAT vient APRÈS les effets, et seulement sur les survivants : on n'empoisonne pas un mort
	# — c'est déjà la règle de l'état d'une capacité (voir combat.gd).
	var identifiant := statut.strip_edges()
	var portes_par_les_effets := etats_portes_par_les_effets(effets)
	for membre in cibles:
		if cibles_hors_type.has(membre) or cibles_ecartees.has(membre):
			continue
		# ⚠️⚠️ PAS DE DOUBLE POSE : dès qu'un EFFET de la liste porte lui-même cet état (voir
		# EffetCapacite.les_etats_infliges), c'est LUI qui le pose — avec ses chances — et le `statut` de la
		# source se tait. C'est ce qui permet aux DEUX FORMES de cohabiter (le groupe d100 d'un pouvoir, qui
		# annonce l'état à côté de ses effets) sans que l'état tombe deux fois.
		if portes_par_les_effets.has(identifiant):
			continue
		for phrase in _appliquer_l_etat(statut, nom_source, effets, membre, niveau_effet, lanceur,
				lanceur.level if lanceur != null else 0, niveau_depense):
			resultat.phrases.append(phrase)

	# ⭐⭐⭐ LA RIPOSTE — CE QU'UNE PASSIVE REND QUAND SON PORTEUR EST TOUCHÉ (décision de l'auteur, 17 déc. 2026 :
	# « c'est uniquement sur une capacité passive qu'on a une riposte et sur une capacité active qu'on a un effet
	# en touchant »). Le contrat vaut donc pour toute capacité, et il tient en deux lignes :
	#   • une capacité ACTIVE qui touche : ses `effets_hit` tombent sur la CIBLE — c'est le cas depuis toujours,
	#     et c'est la boucle ci-dessus qui vient de le faire, avec ses chances et ses sauvegardes ;
	#   • une capacité PASSIVE : ses `effets_hit` sont une RIPOSTE — ils tombent sur L'ATTAQUANT quand son
	#     porteur encaisse. C'est ce bloc.
	#
	# ⚠️⚠️ LES EFFETS QUI POSENT UN ÉTAT SONT IGNORÉS ICI, ET CE N'EST PAS UN OUBLI : une passive qui déclare un
	# ÉTAT dans `effets_hit` l'applique DÉJÀ en permanence sur elle-même (voir FicheEntite.traiter_debut_tour —
	# le cas de la « Regeneration » du Dark Lord de l'auteur, que l'import du bestiaire a rangée là). Le rejouer
	# sur l'attaquant serait un contresens : ce n'est pas une riposte, c'est une Forme que la donnée a prise.
	# Un effet d'ÉTAT n'a donc rien à faire dans une riposte — la riposte, c'est ce qu'on REND, pas ce qu'on a.
	#
	# ⚠️ RIEN SANS LANCEUR : un piège, un autel ou une statue n'attaquent personne — il n'y a personne à qui
	# riposter. ⚠️ Et on ne riposte ni sur soi-même (un soin qui se vise), ni sur un mort.
	if lanceur != null and lanceur.est_vivant() and _est_une_attaque(regles, capacite, effets):
		for membre in cibles:
			if membre == null or membre == lanceur or not membre.est_vivant() \
					or cibles_hors_type.has(membre):
				continue
			for riposte in _les_ripostes_de(membre):
				var effets_de_riposte: Array = riposte["effets"]
				var nom_de_riposte := str(riposte["nom"])
				for i in int(riposte["fois"]):
					resultat.phrases.append("Riposte de %s !" % nom_de_riposte)
					for element in effets_de_riposte:
						var effet_de_riposte: EffetCapacite = element
						if effet_de_riposte == null or not effet_de_riposte.s_applique_a_l_entite(lanceur):
							continue
						var avant_riposte := resultat._instantane(lanceur)
						var ici_riposte: Array[String] = _appliquer_un_effet(
								effet_de_riposte, lanceur, regles, false, 0,
								GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE,
								nom_de_riposte, effet_de_riposte.niveau_effet, lanceur, 0, les_heros, null, {})
						resultat.ajouter(
								lanceur, effet_de_riposte, ici_riposte, avant_riposte,
								resultat._instantane(lanceur), false)
						# ⭐ LES ÉTATS QUE LA RIPOSTE INFLIGE, S'IL Y EN A : ils tombent sur L'ATTAQUANT, comme les
						# dégâts (un bouclier de feu qui embrase qui le frappe). `resistible` est vrai — c'est un
						# état SUBI, et la résistance magique aux états de l'attaquant doit pouvoir le refuser.
						# ⚠️ UN PAR ÉTAT (5 janv. 2027) : c'est la porte de l'effet qui les rend, comme partout
						# ailleurs — un effet qui en porte deux les pose tous les deux, chacun avec sa sauvegarde.
						for etat_de_riposte in effet_de_riposte.les_etats_infliges():
							resultat.phrases.append_array(lanceur.appliquer_statut(
									etat_de_riposte, 1, nom_de_riposte,
									effet_de_riposte, false, effet_de_riposte.niveau_effet, true,
									lanceur.level, niveau_depense))

	# ⭐⭐⭐ L'INSCRIPTION DES RIPOSTES VIENT EN DERNIER, ET C'EST VOULU (17 déc. 2026) : une protection posée par
	# CE coup ne protège que des coups SUIVANTS. Le bloc ci-dessus lit ce que la cible portait déjà ; s'il lisait
	# aussi ce qu'elle vient de recevoir, un bouclier riposterait sur le coup même qui l'a posé.
	for membre in cibles:
		for riposte in ripostes_a_inscrire:
			if membre == null or not membre.est_vivant() or cibles_hors_type.has(membre):
				continue
			# ⭐⭐⭐ LES DEUX PORTES DU LANCEUR (25 déc. 2026) : une riposte grandit avec le niveau de celui qui
			# l'a posée, et avec un « slot scaling bonus » — les mêmes règles que le sort dont elle vient.
			var niveau_de_la_riposte := lanceur.niveau_de_lanceur() if lanceur != null else 0
			var paliers_de_la_riposte := lanceur.slots_de_scaling(slots_en_plus) if lanceur != null else slots_en_plus
			var phrase: String = membre.ajouter_riposte(
					riposte,
					nom_source if not nom_source.strip_edges().is_empty() else "une protection",
					niveau_de_la_riposte, paliers_de_la_riposte, niveau_effet)
			if not phrase.is_empty():
				resultat.phrases.append(phrase)
	return resultat


## ⭐⭐⭐ CE QUI VIENT DE TOMBER EST-IL UNE ATTAQUE ? — le seul critère qui décide si l'on riposte, et il a été
## mesuré en écrivant cette riposte : SANS LUI, un soin lancé par un allié sur le porteur d'une « Peau de
## flammes » faisait brûler le soignant. On ne rend donc pas un soin en brûlure.
##
## La CAPACITÉ fait foi quand l'appelant la nomme — `ReglesCombat.est_offensive`, la lecture de tout le jeu : des
## dégâts ou une malédiction. Sinon (un piège, un effet appliqué à la main), ce sont les effets appliqués qui
## parlent, et il faut au moins des DÉGÂTS.
static func _est_une_attaque(regles: ReglesCombat, capacite: FicheCapacite, effets: Array[EffetCapacite]) -> bool:
	if capacite != null and regles != null:
		return regles.est_offensive(capacite)
	for effet in effets:
		if effet != null and effet.type == GameConstants.Effect.DAMAGE:
			return true
	return false


## ⭐⭐⭐ CE QUE CETTE CRÉATURE REND QUAND ELLE ENCAISSE — une entrée par SOURCE, avec son nom et son nombre de
## poses. C'est le seul endroit qui sait qu'il y a deux sources, et il les traite pareil ensuite :
##   • ses capacités PASSIVES, par leurs `effets_hit` (voir FicheCapacite). ⚠️ SAUF ceux qui POSENT UN ÉTAT : une
##     passive les applique déjà en permanence sur elle-même (FicheEntite.traiter_debut_tour), et les 25 seules
##     passives du catalogue qui portent des `effets_hit` — les régénérations importées du bestiaire — sont
##     toutes dans cette forme : aucune ne doit se mettre à soigner l'attaquant ;
##   • ses ÉTATS, par `Statut.effets_riposte` (voir Statut, qui explique pourquoi un état peut riposter et pas
##     une capacité active). Là, AUCUN filtre : un état qui pose un état sur l'attaquant est une riposte
##     légitime — c'est un bouclier de feu qui embrase qui le frappe.
##
## ⚠️ LE NOMBRE DE POSES EST CELUI DES POSES, PAS DES ENTRÉES : `get_effets_actifs` écrit une entrée PAR EFFET de
## l'état, et c'est son champ `instances` qui dit combien de fois l'état a été posé — le même piège que pour
## l'avantage (voir FicheEntite._avantage_du_aux_etats).
static func _les_ripostes_de(porteur: FicheEntite) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	if porteur == null:
		return liste
	for passive in porteur.get_capacites_passives():
		if passive == null:
			continue
		var effets: Array[EffetCapacite] = []
		for element in passive.effets_hit:
			var effet: EffetCapacite = element
			if effet != null and effet.les_etats_infliges().is_empty():
				effets.append(effet)
		if not effets.is_empty():
			liste.append({ "nom": passive.nom, "effets": effets, "fois": 1 })
	for entree in porteur.get_effets_actifs():
		var statut := Statuts.get_statut(str(entree.get("statut", "")))
		if statut == null or statut.effets_riposte.is_empty():
			continue
		liste.append({
			"nom": statut.nom,
			"effets": statut.effets_riposte,
			"fois": maxi(1, int(entree.get("instances", 1))),
		})
	# ⭐⭐⭐ ET CELLES QU'UN EFFET A INSCRITES (voir FicheEntite.ajouter_riposte) : la SECONDE porte, celle qui
	# GRANDIT avec le lanceur — sa formule a été résolue à l'inscription, et son dé se tire à chaque riposte.
	# ⚠️ Elles portent déjà leur effet en DAMAGE : il n'y a rien à décider ici, juste à rendre.
	for inscrite in porteur.get_ripostes_actives():
		var effet_inscrit: EffetCapacite = inscrite.get("effet", null)
		if effet_inscrit != null:
			liste.append({ "nom": str(inscrite.get("nom", "")), "effets": [effet_inscrit], "fois": 1 })
	return liste


## Ce que tout le monde appelait (et continue d'appeler) : LES PHRASES du journal, à plat. C'est un simple
## emballage sur `appliquer_et_rendre` — aucun appelant ne change le jour où le résultat riche est né.
static func appliquer(
		effets: Array[EffetCapacite],
		cibles: Array[FicheEntite],
		regles: ReglesCombat,
		autorise_sauvegarde: bool = false,
		dd_sauvegarde: int = 0,
		statut: String = "",
		nom_source: String = "",
		type_d20: GameConstants.TypeSauvegarde = GameConstants.TypeSauvegarde.AUCUNE,
		ability_d100: GameConstants.Abilities = GameConstants.Abilities.NONE,
		niveau_effet: int = 0,
		lanceur: FicheEntite = null,
		slots_en_plus: int = 0,
		les_heros: Array = [],
		capacite: FicheCapacite = null
	) -> Array[String]:
	return appliquer_et_rendre(
		effets, cibles, regles, autorise_sauvegarde, dd_sauvegarde, statut, nom_source, type_d20,
		ability_d100, niveau_effet, lanceur, slots_en_plus, les_heros, capacite
	).phrases


## ⭐⭐⭐⭐⭐ LE DRAIN N'EST PAS APPLIQUÉ : IL EST DÉCOMPOSÉ (26 déc. 2026, voir `GameConstants.Effect.DRAIN`).
## On en fait DEUX effets ordinaires — ce qu'il prend, ce qu'il rend — et chacun repasse par la porte commune des
## effets, avec les règles qui existent déjà pour lui : la mitigation et la sauvegarde des dégâts, la cible d'effet
## des réserves, l'état qu'un renfort pose, ses phrases de journal.
##
##   • la moitié qui PREND vise LA CIBLE, et c'est elle qui porte le verdict de sauvegarde de l'appelant ;
##   • la moitié qui REND vise LE LANCEUR, et lui ne jette pas de sauvegarde contre son propre soin
##     (`autorise_sauvegarde = false`) : la difficulté d'un sort se mesure à qui le reçoit, pas à qui le jette ;
##   • ⚠️ elle a un verdict À ELLE : ce qui arrive au porteur du sort ne doit pas dépendre de ce qui arrive au
##     lanceur, sans quoi le soin du vampire déciderait de l'état laissé sur sa victime.
##
## ⚠️⚠️ SANS LANCEUR (un piège, une dalle, un autel), il n'y a personne à qui rendre : seule la perte a lieu, et
## elle a lieu normalement — la donnée n'a rien à dire de plus.
##
## ⚠️⚠️ LE DÉ DE CHANCE EST TIRÉ UNE SEULE FOIS, ICI : c'est UN effet, qui a lieu ou pas, et les deux moitiés vont
## ensemble — d'où les copies à `chance = 100`, qui ne retirent plus rien. L'ordre des dés reste donc celui de tout
## le jeu (voir Tests/test_ordre_des_des.gd) : un tirage pour le drain, puis celui de sa perte, puis celui de son gain.
##
## ⚠️ ET AUCUNE COPIE NE POSE D'ÉTAT : elles sont vidées de leurs champs d'état, sans quoi l'état du drain tomberait
## deux fois — une fois sur la cible, une fois sur son lanceur. C'est l'effet DRAIN lui-même qui le pose, une fois.
static func _appliquer_un_drain(
		effet: EffetCapacite, membre: FicheEntite, regles: ReglesCombat, autorise_sauvegarde: bool,
		dd_sauvegarde: int, type_d20: GameConstants.TypeSauvegarde, ability_d100: GameConstants.Abilities,
		nom_source: String, niveau_de_l_effet: int, lanceur: FicheEntite, slots_en_plus: int,
		les_heros: Array, capacite: FicheCapacite, verdict: Dictionary) -> Array[String]:
	var logs: Array[String] = []
	if effet.chance <= 0:
		return logs
	if effet.chance < 100 and DiceUtils.random_int(1, 100) > effet.chance:
		return logs
	var perte := _la_moitie_du_drain(effet, _le_type_de_la_moitie_qui_prend(effet.cible_stat))
	logs.append_array(_appliquer_un_effet(perte, membre, regles, autorise_sauvegarde, dd_sauvegarde,
			type_d20, ability_d100, nom_source, niveau_de_l_effet, lanceur, slots_en_plus, les_heros,
			capacite, verdict))
	if lanceur == null or lanceur == membre:
		return logs
	var gain := _la_moitie_du_drain(effet, _le_type_de_la_moitie_qui_rend(effet.cible_stat))
	logs.append_array(_appliquer_un_effet(gain, lanceur, regles, false, dd_sauvegarde, type_d20,
			ability_d100, nom_source, niveau_de_l_effet, lanceur, slots_en_plus, les_heros,
			capacite, {}))
	return logs


## Une moitié du drain : la COPIE de l'effet, avec le type qu'elle joue et RIEN À POSER. La copie est obligatoire —
## l'effet du catalogue est partagé par tout le jeu, on n'écrit pas dedans (aucune donnée n'est modifiée nulle part).
static func _la_moitie_du_drain(effet: EffetCapacite, type: GameConstants.Effect) -> EffetCapacite:
	var moitie := effet.duplicate() as EffetCapacite
	moitie.type = type
	moitie.chance = 100
	moitie.statuts_infliges = PackedStringArray()
	moitie.statuts_leves = PackedStringArray()
	return moitie


## La moitié qui PREND d'un drain : les DÉGÂTS quand il vise une RÉSERVE (des points de vie, de magie, d'endurance
## ou des PV temporaires), une MALÉDICTION quand il vise une statistique — et c'est alors un état qui se pose, avec
## la durée de l'effet, exactement comme la branche CURSE.
static func _le_type_de_la_moitie_qui_prend(cible: GameConstants.EffectTarget) -> GameConstants.Effect:
	return (
		GameConstants.Effect.DAMAGE if vise_une_reserve(cible) else GameConstants.Effect.CURSE
	)


## La moitié qui REND, et c'est la même question retournée : un SOIN sur une réserve, un RENFORT sur une
## statistique (un état, avec la durée de l'effet, comme la branche BOOST).
static func _le_type_de_la_moitie_qui_rend(cible: GameConstants.EffectTarget) -> GameConstants.Effect:
	return (
		GameConstants.Effect.HEAL if vise_une_reserve(cible) else GameConstants.Effect.BOOST
	)


## Les valeurs de `EffectTarget` qui sont des RÉSERVES — ce que l'on vide et que l'on remplit —, par opposition aux
## STATISTIQUES et aux totaux, qui ne se posent jamais qu'en état. ⚠️ Aujourd'hui, c'est le DRAIN et lui seul qui pose
## la question (voir `GameConstants.Effect.DRAIN`) : c'est ce qui décide si sa moitié est un soin ou un renfort.
static func vise_une_reserve(cible: GameConstants.EffectTarget) -> bool:
	return (
		cible == GameConstants.EffectTarget.HP
		or cible == GameConstants.EffectTarget.MP
		or cible == GameConstants.EffectTarget.SP
		or cible == GameConstants.EffectTarget.PV_TEMPORAIRES
	)


## Un effet, sur une victime : sa sauvegarde d'abord, puis ce qu'il fait.
static func _appliquer_un_effet(
		effet: EffetCapacite,
		membre: FicheEntite,
		regles: ReglesCombat,
		autorise_sauvegarde: bool,
		dd_sauvegarde: int,
		type_d20: GameConstants.TypeSauvegarde,
		ability_d100: GameConstants.Abilities,
		nom_source: String,
		niveau_de_l_effet: int,
		lanceur: FicheEntite = null,
		slots_en_plus: int = 0,
		les_heros: Array = [],
		capacite: FicheCapacite = null,
		# ⭐ LE VERDICT DE LA SAUVEGARDE REMONTE PAR ICI, et il le faut : un écran qui délègue ne lance plus les
		# dés lui-même, donc il ne peut plus savoir qui a résisté — or c'est ce qui décide si l'ÉTAT que porte
		# cet effet doit se poser (voir combat.gd, `etat_refuse`). Un dictionnaire est passé PAR RÉFÉRENCE :
		# l'appelant en pose un, l'effet y écrit `resiste`, et rien de ce que l'effet REND n'a changé.
		verdict: Dictionary = {}
	) -> Array[String]:
	var logs: Array[String] = []
	# ⭐⭐⭐ UN MORT SE SOIGNE QUAND LE POUVOIR A LE DROIT DE LE VISER (17 déc. 2026 — retour de l'auteur : « regen
	# j'ai pu cibler un mort mais le sort ne l'a pas soigné il était toujours mort »).
	# ⚠️⚠️ LA RÈGLE EXISTAIT DÉJÀ DES DEUX CÔTÉS, ET LE MAILLON MANQUAIT ENTRE EUX :
	#   • le CIBLAGE la respecte — `LancementsDeCamp.peut_viser_un_mort` lit le bit `P_DEAD` du classeur
	#     (`Docs/VBA/SpecificFunctions.bas:43`), et SIX de ses pouvoirs le portent (regen, rever, moondew, soldew,
	#     medicpower, repairkit) : c'est ce qui permet de cliquer un cadavre du tout ;
	#   • la RELÈVE aussi — `FicheEntite.rendre_pv` appelle `revenir_si_releve` (voir la branche HEAL plus bas) :
	#     un mort qui remonte au-dessus de zéro revient. Le classeur ne connaît d'ailleurs que les PV (« HP <= 0 »
	#     est sa mort, `GameScripts.bas:507`), et soigner un cadavre, chez lui, c'est le relever.
	# ⇒ Il ne restait que CETTE garde, qui écartait tout effet sur un non-vivant sans demander à personne : le
	# pouvoir partait, la cible était bonne, et il ne se passait rien.
	# ⚠️ SEUL UN EFFET QUI REND DES POINTS DE VIE ROUVRE LES YEUX — on n'empoisonne pas un cadavre et on ne le
	# renforce pas : le classeur ne fait qu'une chose d'un mort, et ses six pouvoirs sont tous des soins.
	if effet == null or membre == null:
		return logs
	# ⭐⭐⭐⭐⭐ LE DRAIN SE DÉCOMPOSE AVANT TOUT LE RESTE (26 déc. 2026) : il n'a pas de branche à lui dans le `match`
	# qui suit, et c'est volontaire — il n'est que la COMBINAISON de deux effets ordinaires, qui repassent chacun par
	# cette fonction (voir `_appliquer_un_drain`, juste au-dessus). Les moitiés ne sont donc ni des dégâts ni un soin
	# « du drain » : ce sont des dégâts et un soin, avec tout ce que le moteur en sait déjà.
	if effet.type == GameConstants.Effect.DRAIN:
		return _appliquer_un_drain(effet, membre, regles, autorise_sauvegarde, dd_sauvegarde, type_d20,
				ability_d100, nom_source, niveau_de_l_effet, lanceur, slots_en_plus, les_heros,
				capacite, verdict)
	if not membre.est_vivant():
		var releve: bool = (
			effet.type == GameConstants.Effect.HEAL and LancementsDeCamp.peut_viser_un_mort(capacite, membre)
		)
		if not releve:
			return logs
	# 0. ⭐⭐⭐ SES CHANCES (voir EffetCapacite.chance) : le SEUL endroit où un effet de tout le moteur
	#    décide s'il a lieu — un sort, un pouvoir du classeur, un piège, un événement et un coup d'arme
	#    passent tous par ici. C'est ce qui permet à un coup de porter trois états à 30 %, 15 % et 5 %.
	#    ⚠️⚠️ AUCUN DÉ N'EST TIRÉ À 100 (le défaut de tout ce qui existe) : l'ordre des tirages d'un
	#    combat ne bouge donc pas d'un pouce tant qu'aucune donnée n'annonce de chance. Un effet qui
	#    rate n'entraîne NI sa sauvegarde NI l'état qu'il porte : rien de lui n'a eu lieu.
	if effet.chance <= 0:
		return logs
	if effet.chance < 100 and DiceUtils.random_int(1, 100) > effet.chance:
		return logs

	# 0bis. ⭐⭐⭐ LE NIVEAU DE CET EFFET — LE SPÉCIFIQUE L'EMPORTE SUR LE GÉNÉRAL (règle de l'auteur, 16 déc.
	#    2026 : « il faut l'ajouter par effet, c'est important […] s'il y a un niveau sur l'effet on ignore
	#    la valeur dans capacité pour cet effet là »). Un effet qui écrit le sien (`EffetCapacite.niveau_effet`
	#    > 0) s'en sert SEUL — pour SA formule comme pour le NIVEAU de l'état qu'il pose.
	#    À 0 (le défaut), il SUIT SON PORTEUR : le `niveau_effet` de la capacité, de l'objet, du piège, du
	#    placeable ou de l'événement, transmis ici par l'appelant. Et si personne n'annonce rien, l'effet
	#    part à la BASE — « le niveau 1 » — puisque 0 et 1 y valent la base une fois.
	var niveau_effectif := niveau_de_l_effet
	if effet.niveau_effet > 0:
		niveau_effectif = effet.niveau_effet

	# ⭐⭐⭐ LES DEUX MARQUES DU LANCEMENT (demande de l'auteur, 25 déc. 2026 — voir FicheEntite.ajouter_etat) :
	# le NIVEAU DU LANCEUR et l'EMPLACEMENT QU'IL A DÉPENSÉ. Elles ne décident de rien ici : elles voyagent
	# avec chaque entrée d'état posée par cet effet, pour que la levée puisse un jour comparer les deux
	# niveaux (« en 3e ... le niveau du lanceur de dispel vs 10 + le niveau du lanceur de l'effet »).
	# ⚠️ SANS LANCEUR — un piège, un autel, une dalle, une potion — c'est 0 et -1 : « personne » et « aucun
	# emplacement ». Le monde n'a donc aucun lanceur à opposer, et la règle le lira comme tel.
	# ⭐⭐⭐⭐⭐ LE NIVEAU DU LANCEUR PASSE PAR SA PORTE (25 déc. 2026) : c'est ce nombre que lisent les formules
	# qui scalent, le DD du sort, et la MARQUE que l'état emporte — donc la levée de l'édition 3, qui oppose
	# deux niveaux de lanceur. Un « caster level bonus » (`EffectTarget.NIVEAU_DE_LANCEUR`) compte donc partout
	# d'un coup, sans qu'aucune formule n'ait été recopiée.
	var niveau_du_lanceur := lanceur.niveau_de_lanceur() if lanceur != null else 0
	var niveau_du_slot := -1
	if lanceur != null:
		niveau_du_slot = lanceur.niveau_d_emplacement_depense(capacite, slots_en_plus)
	# ⭐⭐⭐⭐⭐ ET LE NIVEAU DU SORT (25 déc. 2026) : c'est CELUI-CI que la levée de l'édition 5 compare à
	# l'emplacement qu'elle dépense — et non l'emplacement que le lanceur a payé (correction de l'auteur :
	# « oui pour tous les sorts possédant un niveau… même si ce sort n'est pas lancé depuis un slot »).
	# ⚠️ 0 = « ceci n'est pas un sort » : un piège, une dalle, un autel, une morsure n'en ont pas, et c'est la
	# DONNÉE qui le dit (voir FicheCapacite.niveau_slot, dont le défaut est -1 depuis le 6 janv. 2027).
	# ⭐⭐ LE NOMBRE EST RAMENÉ À 0 : le -1 de la sentinelle « ce n'est pas un sort » et le 0 de la sentinelle
	# « pas de niveau de sort » disent la MÊME chose, et c'est 0 que la règle de la levée connaît
	# (voir FicheEntite._levee_par_l_emplacement, qui écarte tout ce qui est ≤ 0). Sans lui, un -1
	# voyagerait dans les états sous un nom qui ne veut rien dire pour eux.
	var niveau_du_sort := maxi(0, capacite.niveau_slot) if capacite != null else 0

	# 1. LA SAUVEGARDE. Elle est jouée à la difficulté de la source, avec le type que l'effet déclare
	#    — ou celui que la source lui impose. `si_reussite` dit ce qu'un succès change.
	# ⭐⭐⭐ LE DÉTAIL DE LA SAUVEGARDE EST MESURÉ ICI, ET LU PARTOUT (16 déc. 2026) : la règle lance le dé UNE
	# fois et rend tout ce qu'elle a lu (voir ReglesD20.details_jet_de_sauvegarde — et la BASE, qui ne
	# sauvegarde rien, pour les systèmes qui jugent leurs effets autrement). Le verdict ET les phrases du
	# journal viennent donc du MÊME dictionnaire : un second tirage serait un second dé, donc un autre combat.
	var demi := false
	var detail_sauvegarde := ""
	if autorise_sauvegarde and regles != null:
		var pour_le_jet := _effet_pour_la_sauvegarde(effet, type_d20, ability_d100)
		# ⭐⭐⭐ LA DIFFICULTÉ D'UN EFFET DE COMBAT VIENT DE L'EFFET LUI-MÊME (14 déc. 2026) : « la base du
		# catalogue + le niveau d'emplacement de la capacité + le modificateur de la caractéristique du lanceur
		# + les bonus de son DD + sa croissance de niveau » — c'est `EffetCapacite.get_dd`, la SEULE formule
		# du jeu, et c'est celle que l'écran de combat applique depuis toujours. Le module doit donc savoir la
		# calculer, sinon il ne pourrait pas le remplacer.
		# ⚠️⚠️ ET ELLE NE CHANGE RIEN POUR UN PIÈGE, UN AUTEL OU UNE STATUE : il n'y a là ni CAPACITÉ ni
		# LANCEUR pour la calculer, et c'est donc la difficulté que la source annonce (`dd_sauvegarde`) qui est
		# jouée, exactement comme avant.
		var dd := dd_sauvegarde
		if capacite != null and lanceur != null:
			dd = effet.get_dd(lanceur, capacite.niveau_slot, capacite)
		var details_sauvegarde: Dictionary = regles.details_jet_de_sauvegarde(
			membre, pour_le_jet, dd, capacite, lanceur)
		detail_sauvegarde = JournalDeCombat.detail_de_la_sauvegarde(details_sauvegarde)
		# ⭐⭐⭐ LE VERDICT, ET LA PORTE DE SECOURS (16 déc. 2026). Un système qui ne DÉTAILLE pas ses
		# sauvegardes est jugé par SA fonction, exactement comme avant : le d100 a la sienne, et elle roule
		# vraiment (1d100 + Fix(caractéristique / 4) contre le seuil de l'effet). Le d20, lui, a déjà tout
		# mesuré d'un seul dé — il n'est donc pas rejoué ici.
		# ⚠️⚠️ SANS CE SECOURS, LE d100 NE SAUVEGARDERAIT PLUS DU TOUT : la base de `details_jet_de_sauvegarde`
		# annonce « aucune sauvegarde », et un effet résistible du d100 aurait cessé de l'être sans un bruit.
		# Reçu du 16 déc. 2026, mesuré : sans ces deux lignes, la cible d'un effet résistible encaisse les
		# dégâts (40 PV attendus, 33 obtenus) — voir Tests/test_application_effets.gd, la porte de secours.
		var resiste := bool(details_sauvegarde.get("reussi", false))
		if not bool(details_sauvegarde.get("a_sauvegarde", false)):
			resiste = regles.jet_de_sauvegarde_d_effet(membre, pour_le_jet, dd)
		if resiste:
			# ⭐ ELLE A RÉSISTÉ : c'est le fait que l'appelant attend (voir `verdict` dans la signature).
			verdict["resiste"] = true
			match effet.si_reussite:
				GameConstants.EffetSauvegarde.ANNULE:
					# ⭐⭐ « SE JETTE DE CÔTÉ » A DISPARU (16 déc. 2026) : l'auteur a buté sur une résistance
					# au POISON racontée comme une esquive (« ça fait un peu maladroit comme tournure »). Une
					# sauvegarde n'est pas un geste de sport : c'est la Vigueur, le Réflexe ou la Volonté qui
					# encaisse, et le jet le dit maintenant en clair — son nom, son dé, son total et son DD.
					logs.append("  %s résiste à l'effet%s." % [
						_le_nom(membre, les_heros),
						" (%s)" % detail_sauvegarde if not detail_sauvegarde.is_empty() else "",
					])
					return logs
				GameConstants.EffetSauvegarde.DEMI_DEGATS:
					demi = true
				_:
					pass

	# 2. CE QU'IL FAIT. ⚠️ BOOST, CURSE et DISPEL se posent COMME DES ÉTATS (voir plus bas) : c'est ce
	#    que fait le combat, et c'est ce qu'un autel ou une statue doivent faire. SEUL WEAPON_DAMAGE
	#    reste dehors, et pour une bonne raison : il frappe à un pourcentage des dégâts d'une ARME, et
	#    une dalle n'en a pas.
	# ⭐⭐⭐ LA VALEUR DE L'EFFET : celle d'un LANCEUR quand il y en a un — sa croissance de niveau, son
	# emplacement dépensé et la caractéristique que l'effet nomme (voir FicheEntite.valeur_d_un_effet,
	# le même chemin que combat.gd). Sans lanceur, c'est la formule du catalogue lue telle quelle : le
	# cas d'un piège ou d'un autel, dont le comportement ne bouge donc pas d'un pouce.
	var formule := effet.formule_effective(0, 0, niveau_effectif)
	var valeur := 0
	# ⭐⭐⭐ UN EFFET QUI NE FAIT QUE POSER UN ÉTAT (Effect.STATUT) NE CALCULE RIEN : sa formule n'est
	# lue par personne (c'est l'état qui porte sa force, voir FicheEntite._effet_par_tour), et tirer
	# ses dés pour rien DÉCALERAIT la suite des tirages de tout le combat. Les autres branches, elles,
	# lisent `valeur` et `formule` exactement comme avant — cette garde ne déplace aucun dé.
	if effet.type != GameConstants.Effect.STATUT:
		if lanceur != null:
			# ⭐⭐⭐ LES DEUX PORTES (25 déc. 2026) : le niveau de lanceur (bonus compris) et les paliers
			# d'emplacement gonflés par le « slot scaling bonus ». ⚠️ Le `slots_en_plus` BRUT reste, juste en
			# dessous, pour ce qui parle de l'emplacement PAYÉ (la marque, le seuil automatique de la levée) :
			# un sort qui porte plus haut ne coûte pas plus cher.
			var paliers := lanceur.slots_de_scaling(slots_en_plus)
			valeur = maxi(0, lanceur.valeur_d_un_effet(effet, niveau_du_lanceur, paliers, niveau_effectif))
			# ⚠️ La formule MONTRÉE dans le journal (les phrases ci-dessous) doit être celle qui a servi : sans
			# cela, un sort lancé dans un emplacement supérieur s'annoncerait avec sa formule de base.
			formule = effet.formule_effective(niveau_du_lanceur, paliers, niveau_effectif)
		else:
			valeur = maxi(0, DiceUtils.get_value(formule))
	match effet.type:
		GameConstants.Effect.WEAPON_DAMAGE:
			# ⭐⭐⭐ UN COUP À N % DES DÉGÂTS D'ARME (le « coup brutal » à 300 %) : la base est l'ARME DE CELUI QUI
			# FRAPPE, le pourcentage vient de l'effet, et la cible subie vise les PV. C'est la règle de combat.gd,
			# mot pour mot — et elle exige un LANCEUR : sans lui (un piège, un autel), il n'y a pas d'arme, donc
			# rien à faire, exactement comme avant que cette branche existe.
			if lanceur != null and regles != null:
				var arme: Dictionary = lanceur.attaquer_avec_arme()
				var pourcentage: int = effet.pourcentage_de_degats_d_arme()
				var part := 0.5 if demi else 1.0
				var degats_arme := floori(float(int(arme.degats)) * float(pourcentage) / 100.0 * part)
				# L'ÉLÉMENT SUIT LA SOURCE DES DÉGÂTS : des dégâts pris à l'arme portent l'élément de l'arme.
				var element_arme: GameConstants.TypeDegats = arme.type as GameConstants.TypeDegats
				# ⭐⭐⭐⭐⭐ ET LA CATÉGORIE DE L'ARME AVEC LUI (7 janv. 2027) : un coup d'arme n'a pas de capacité, donc
				# c'est l'ARME qui se prononce — elle traverse une protection d'un type de dégâts inférieur au sien
				# (voir GameConstants.rarete_perce). `arme.rarete` vient d'`attaquer_avec_arme`, la même porte que son
				# type, juste au-dessus.
				# ⭐⭐⭐⭐⭐ ET SA MATIÈRE AVEC (10 janv. 2027) : le second axe descend avec la catégorie, par la même porte.
				var defenses_arme := regles.resoudre_defenses(
					degats_arme, element_arme, membre, arme.rarete, arme.matiere)
				if defenses_arme.degats > 0:
					membre.subir_degats(defenses_arme.degats)
					logs.append("  %s subit %d dégâts (%s)" % [_le_nom(membre, les_heros), defenses_arme.degats, formule])
				if defenses_arme.soins > 0:
					membre.rendre_pv(defenses_arme.soins)
					logs.append("  %s absorbe %d PV" % [_le_nom(membre, les_heros), defenses_arme.soins])

		GameConstants.Effect.DAMAGE:
			var brut := int(float(valeur) / 2.0) if demi else valeur
			# ⭐⭐ LE BONUS AUX DÉGÂTS DU LANCEUR (d20), quand il y en a un : c'est le MÊME que celui de son arme,
			# et c'est ce qui rend « quelle que soit la méthode » vrai (voir combat.gd). Il ne s'applique qu'aux
			# POINTS DE VIE : vider une réserve de mana n'est pas blesser.
			if effet.cible_stat == GameConstants.EffectTarget.HP and lanceur != null:
				# ⭐⭐⭐⭐⭐ LA CIBLE EST TRANSMISE (13 janv. 2027) : les bonus d'objet « contre un type d'entité »
				# (`FicheItem.bonus_degats_contre_type`) s'ajoutent comme le `bonus_degats`, et pour les sorts aussi.
				brut = lanceur.degats_augmentes(brut, membre)
			# ⭐⭐⭐ LES DÉGÂTS NE VISENT PAS TOUJOURS LES POINTS DE VIE : c'est l'effet qui déclare sa cible. Une
			# réserve (MP, SP) se retire TELLE QUELLE — une résistance physique n'a pas à réduire un drainage de
			# mana, et c'est la règle de l'écran d'origine. ⚠️ Sans cette branche, un drainage de mana blessait
			# les points de vie : c'était faux.
			if (
				effet.cible_stat == GameConstants.EffectTarget.MP
				or effet.cible_stat == GameConstants.EffectTarget.SP
			):
				var sur_mp := effet.cible_stat == GameConstants.EffectTarget.MP
				var reserve: int = membre.mp_actuels if sur_mp else membre.sp_actuels
				var pris := mini(brut, reserve)
				if sur_mp:
					membre.mp_actuels -= pris
				else:
					membre.sp_actuels -= pris
				if pris > 0:
					logs.append("  %s perd %d %s (%s)" % [
						_le_nom(membre, les_heros), pris, "MP" if sur_mp else "SP", formule])
				else:
					logs.append("  %s n'avait rien à perdre (%s)" % [_le_nom(membre, les_heros), formule])
			else:
				# ⭐⭐⭐⭐⭐ LA CATÉGORIE DE LA SOURCE DESCEND AVEC LES DÉGÂTS (7 janv. 2027) : celle de l'effet et,
				# à défaut, celle de la capacité qui l'a lancé (voir EffetCapacite.categorie_de_la_source). C'est
				# elle qui traverse une résistance ou une immunité de catégorie inférieure — et « AUCUN », le
				# défaut, ne traverse rien.
				# ⭐⭐⭐⭐⭐ LA MATIÈRE DE LA CAPACITÉ DESCEND AUSSI (10 janv. 2027) : le trait d'une créature qui frappe
				# « comme une arme d'adamantine » le dit sur sa fiche (`FicheCapacite.matiere`) ; un sort sans matière,
				# un piège ou un autel n'en annoncent aucune et ne percent donc rien de ce côté-là.
				var matiere_source := GameConstants.Matiere.AUCUNE
				if capacite != null:
					matiere_source = capacite.matiere
				var defenses := ReglesCombat.mitiger(
					brut, effet.type_degats, membre, effet.categorie_de_la_source(capacite), matiere_source)
				# ⭐⭐⭐ LES DÉGÂTS D'UN SORT À JET D'ATTAQUE LANCÉ DEPUIS L'OMBRE SONT DOUBLÉS (décision de
				# l'auteur : « seulement un sort à jet d'attaque ») : c'est la règle de combat.gd, mot pour mot.
				# ⚠️⚠️ ELLE SE GARDE ELLE-MÊME : sans CAPACITÉ, avec un lanceur absent, ou pour une capacité qui
				# n'est pas un sort à jet d'attaque, `Discretion.degats_d_un_effet` rend les dégâts INCHANGÉS —
				# un piège, un autel ou une statue ne changent donc rien, comme ils l'ont toujours fait.
				# ⚠️ ET C'EST APRÈS LA MITIGATION : on double ce que la cible encaisse vraiment (le même ordre
				# que l'écran de combat, à la ligne près).
				defenses.degats = Discretion.degats_d_un_effet(lanceur, capacite, defenses.degats)
				if defenses.degats > 0:
					membre.subir_degats(defenses.degats)
					logs.append("  %s subit %d dégâts (%s%s%s)" % [
						_le_nom(membre, les_heros), defenses.degats, formule,
						", amortis par sa sauvegarde" if demi else "",
						# ⭐ ET LE JET QUI L'A AMORTI, avec ses nombres (16 déc. 2026) : « amortis par sa
						# sauvegarde » disait le fait, le détail dit POURQUOI — et de quel jet.
						" (%s)" % detail_sauvegarde if demi and not detail_sauvegarde.is_empty() else "",
					])
				else:
					logs.append("  %s ne subit aucun dégât (%s)" % [_le_nom(membre, les_heros), formule])
				if defenses.soins > 0:
					membre.rendre_pv(defenses.soins)
					logs.append("  %s absorbe %d PV" % [_le_nom(membre, les_heros), defenses.soins])

		GameConstants.Effect.HEAL:
			# ⭐⭐ LES PV TEMPORAIRES SONT UN EMPRUNT : ils ne remplissent pas la réserve, ils la DÉPASSENT — et
			# l'échéance reprendra le montant (voir FicheEntite.ajouter_pv_temporaires, qui écrit elle-même sa
			# phrase et refuse de reprendre plus que l'emprunt).
			# ⚠️⚠️ SANS CETTE BRANCHE, UN EFFET DE PV TEMPORAIRES SOIGNAIT LES PV ORDINAIRES : c'était faux, et
			# ça l'était AUSSI pour un piège ou un autel — le défaut ne touchait pas que l'écran de combat. C'est
			# la règle de combat.gd, mot pour mot : la même cible d'effet, le même appel, la même phrase.
			if effet.cible_stat == GameConstants.EffectTarget.PV_TEMPORAIRES:
				var emprunt := membre.ajouter_pv_temporaires(valeur, nom_source, effet.duree_tours)
				if not emprunt.is_empty():
					logs.append("  %s" % emprunt)
			elif (
				effet.cible_stat == GameConstants.EffectTarget.MP
				or effet.cible_stat == GameConstants.EffectTarget.SP
			):
				# ⭐⭐⭐⭐⭐ UN SOIN VISE SA RÉSERVE, COMME LES DÉGÂTS (26 déc. 2026) : un effet qui nomme MP ou SP
				# remplit CETTE réserve — c'est le pendant exact de la branche DAMAGE, qui sait déjà retirer du mana
				# ou de l'endurance. Sans elle, la moitié qui rend d'un drain de mana soignait les POINTS DE VIE du
				# lanceur : deux réserves pour une seule règle, et c'était faux.
				# ⭐⭐ LE CAMP AVAIT DÉJÀ LA BONNE RÈGLE (`FicheEntite.appliquer_effet_hors_combat`, le même `match`
				# sur `cible_stat`) : les deux lisent les mêmes maximums (`get_mp_max_totale`, `get_sp_max_totale`)
				# et le même catalogue de noms, chacun avec les mots de son journal — c'est l'écart qui a été comblé.
				# ⚠️ AUCUNE DONNÉE EXISTANTE N'EMPRUNTE CE CHEMIN : mesuré le 26 déc. 2026, aucun `.tres` du projet
				# ne porte `cible_stat` sur MP ou SP. Cette branche ne change donc rien de ce qui existe — elle ouvre
				# une porte que le drain est le premier à franchir.
				var sur_mp := effet.cible_stat == GameConstants.EffectTarget.MP
				var reserve: int = membre.mp_actuels if sur_mp else membre.sp_actuels
				var plafond: int = membre.get_mp_max_totale() if sur_mp else membre.get_sp_max_totale()
				var rendu: int = mini(maxi(0, valeur), maxi(0, plafond - reserve))
				if sur_mp:
					membre.mp_actuels += rendu
				else:
					membre.sp_actuels += rendu
				if rendu > 0:
					logs.append("  %s récupère %d %s" % [
						_le_nom(membre, les_heros), rendu,
						GameConstants.get_nom_reserve_magie() if sur_mp else GameConstants.get_nom_reserve_sp(),
					])
			else:
				var rendus := membre.rendre_pv(valeur)
				if rendus > 0:
					logs.append("  %s récupère %d PV" % [_le_nom(membre, les_heros), rendus])

		GameConstants.Effect.EXECUTION:
			# La mort subite du classeur : la cible tombe à 0 PV, sans résistance ni absorption.
			membre.subir_degats(membre.pv_actuels)
			logs.append("  %s succombe d'un coup !" % _le_nom(membre, les_heros))

		GameConstants.Effect.BOOST:
			# ⭐⭐ UN RENFORT SE POSE COMME UN ÉTAT — demande de l'auteur : « on peut très bien être
			# béni par une statue » (c'est même écrit en tête de ce fichier : « un autel qui bénit »).
			# Exactement ce que fait le combat (voir combat.gd, Effect.BOOST) : sans durée il n'y a pas
			# d'état à poser, donc rien à annoncer — un don passif, lui, compte déjà dans le total.
			# ⭐⭐⭐ ET SA DURÉE SUIT LA DOCTRINE (21 déc. 2026, voir FicheEntite.horloges_d_une_duree), au MÊME
			# point de pose qu'au camp (`poser_un_effet_durable`) : INSTANT ne tient RIEN — l'auteur l'a dit,
			# « un effet de boost en instant ne feraient rien et c'est logique ». Sans durée chiffrée, il n'y a
			# donc pas d'état à poser, ni rien à annoncer : un don passif, lui, compte déjà dans le total.
			var nom_pose := nom_source if not nom_source.is_empty() else "Renfort"
			var horloges := FicheEntite.horloges_d_une_duree(effet.duree_type, effet.duree_tours)
			if int(horloges.tours) != 0 or float(horloges.heures) > 0.0:
				membre.poser_un_effet_durable(nom_pose, effet, valeur, niveau_effectif, false,
						niveau_du_lanceur, niveau_du_slot, niveau_du_sort)
				logs.append("  %s bénéficie de %s (%s)" % [
					_le_nom(membre, les_heros), nom_pose, GameConstants.formater_modificateur(valeur)])

		GameConstants.Effect.CURSE:
			# ⭐⭐ ET UNE MALÉDICTION AUSSI (une statue, un autel, une dalle maudite). La valeur s'écrit
			# NÉGATIVE dans le journal : le catalogue la donne en positif, et c'est bien ce qu'elle
			# RETIRE — l'écrire telle quelle ferait croire à un don (même règle que le combat).
			# ⭐⭐⭐ LA MÊME DOCTRINE QUE LE RENFORT, juste au-dessus : c'est `poser_un_effet_durable` qui
			# traduit la durée, et INSTANT ne tient rien (une malédiction instantanée n'aurait aucun sens).
			var nom_pose := nom_source if not nom_source.is_empty() else "Malédiction"
			var horloges := FicheEntite.horloges_d_une_duree(effet.duree_type, effet.duree_tours)
			if int(horloges.tours) != 0 or float(horloges.heures) > 0.0:
				var mort := membre.poser_un_effet_durable(nom_pose, effet, valeur, niveau_effectif, false,
						niveau_du_lanceur, niveau_du_slot, niveau_du_sort)
				logs.append("  %s subit %s (%s)" % [
					_le_nom(membre, les_heros), nom_pose, GameConstants.formater_modificateur(-absi(valeur))])
				if not mort.is_empty():
					logs.append("  " + mort)

		GameConstants.Effect.IMMUNITE_TYPE_DEGATS, GameConstants.Effect.IMMUNITE_STATUTS, \
		GameConstants.Effect.IMMUNITE_CAPACITE, GameConstants.Effect.IMMUNITE_SORT_NIVEAU, \
		GameConstants.Effect.IMMUNITE_TYPES, GameConstants.Effect.PROTECTION_MAGIQUE:
			# ⭐⭐⭐ UNE IMMUNITÉ SE POSE COMME UN RENFORT (21 déc. 2026) : c'est une protection qui DURE, et
			# c'est la doctrine des durées qui lui donne la sienne (voir FicheEntite.horloges_d_une_duree) — un
			# PERMANENT tient jusqu'à une délivrance, un ROUNDS se compte en tours puis en minutes d'horloge.
			# ⚠️ SA VALEUR N'A AUCUN SENS ICI : la formule ne sert qu'à IMMUNITE_SORT_NIVEAU, où elle dit le
			# niveau. Rien n'est donc tiré, et rien n'est chiffré au journal.
			# ⚠️ COMME TOUT RENFORT, ELLE A BESOIN D'UNE DURÉE : une immunité laissée en INSTANT ne tient rien
			# du tout (c'est la règle de l'auteur). Pour une immunité qui ne se lance pas — un don, une race —
			# c'est une capacité PASSIVE : elle est lue en permanence, sans rien poser (voir
			# FicheEntite._les_effets_qui_me_protegent).
			var nom_pose := nom_source if not nom_source.is_empty() else "Protection"
			# ⭐⭐⭐⭐⭐ LA PROTECTION ANTI-MAGIE, ELLE, A UNE VALEUR, ET C'EST SA FORMULE (26 déc. 2026) : le nombre
			# de « niveaux de sorts » qu'elle peut supporter, celui que l'auteur appelle « la valeur totale ».
			# C'est ce montant qui part dans l'entrée de l'état, et c'est de là que la protection se dépense
			# (`FicheEntite.protection_magique_contre` lit `etat["valeur"]`).
			# ⚠️ Les quatre IMMUNITÉS passent 0, et ce n'est pas un oubli : leur formule ne dit pas un montant
			# mais le NIVEAU visé (IMMUNITE_SORT_NIVEAU), et rien n'est tiré pour elles.
			var reserve: int = valeur if effet.type == GameConstants.Effect.PROTECTION_MAGIQUE else 0
			membre.poser_un_effet_durable(nom_pose, effet, reserve, niveau_effectif, false,
					niveau_du_lanceur, niveau_du_slot, niveau_du_sort)
			if effet.type == GameConstants.Effect.PROTECTION_MAGIQUE:
				logs.append("  %s est protégé par %s (%d niveaux de sorts)" % [
					_le_nom(membre, les_heros), nom_pose, reserve])
			else:
				logs.append("  %s est protégé par %s" % [_le_nom(membre, les_heros), nom_pose])

		GameConstants.Effect.DISPEL:
			# ⭐⭐ UNE LEVÉE DE PLACEABLE (un autel qui purifie) suit la MÊME règle que partout : c'est
			# l'EFFET qui annonce ce qu'il sait prendre (voir FicheEntite.dissiper_les_etats).
			# ⭐⭐⭐⭐⭐ ET C'EST L'EFFET QUI DIT COMMENT ELLE DÉCIDE (25 déc. 2026) : `methode_dispel` sépare
			# les deux éditions, et son défaut — AUCUNE — ne jette aucun dé, donc tout ce qui existe garde
			# son comportement d'hier.
			# ⭐⭐⭐ ELLE PASSE LES DEUX MARQUES QUE CE LANCEMENT VIENT DE CALCULER, pour la raison même
			# qu'elles existent : une levée EST un lancement. Son niveau (édition 3), l'emplacement qu'elle
			# dépense (édition 5) et le modificateur de la caractéristique de son lanceur (le jet de la 5e).
			# ⚠️ SANS LANCEUR — un autel qui purifie — c'est 0 et -1 : le monde n'a ni niveau ni emplacement,
			# exactement comme pour les états qu'il pose.
			# ⭐⭐⭐⭐⭐ ELLE PASSE AUSSI LES ÉTATS QU'ELLE NOMME (26 déc. 2026) : c'est la visée la plus précise, et
			# le pendant d20 de ce que la fiche d100 porte depuis toujours (`FicheCapacite.statut_leve`). VIDE, elle
			# ne change RIEN — les 83 effets DISPEL du catalogue n'ont pas ce champ.
			var refus: Array[String] = []
			var levees := membre.dissiper_les_etats(effet.categories_dispel, effet.methode_dispel,
					niveau_du_lanceur, niveau_du_slot,
					lanceur.bonus_de_levee(effet.methode_dispel) if lanceur != null else 0,
					effet.statuts_leves, refus)
			if levees > 0:
				logs.append("  %s est délivré (%d état(s) levé(s))" % [_le_nom(membre, les_heros), levees])
			# ⭐ CE QUI A RÉSISTÉ SE DIT AUSSI : sans cela, un état qui reste n'aurait aucune explication.
			for ligne in refus:
				logs.append("  " + ligne)

		GameConstants.Effect.CURE_STATUT:
			# ⭐⭐⭐⭐⭐ LA LEVÉE QUI NE PREND QUE CE QU'ELLE NOMME (5 janv. 2027, voir GameConstants.Effect) : c'est
			# la forme que la FICHE d'une capacité portait depuis toujours, et son application est la même partout.
			# ⚠️⚠️ LA RÈGLE N'EST PAS ICI : `etats_a_lever` rend les états de la cible que CET effet lève, dans
			# leur ordre — un seul exemplaire de cette règle, partagé avec la porte de la fiche.
			# ⚠️ AUCUN DÉ N'EST TIRÉ ET AUCUNE MÉTHODE N'EST LUE : une levée qui se joue appartient au Dispel et à
			# ses deux éditions (`methode_dispel`) ; un cure_statut guérit ce qu'il annonce, un point.
			var etats_gueris := effet.etats_a_lever(membre.get_statuts_actifs())
			for statut_gueri in etats_gueris:
				membre.retirer_statut(statut_gueri)
			if not etats_gueris.is_empty():
				logs.append("  %s est délivré (%d état(s) levé(s))" % [
					_le_nom(membre, les_heros), etats_gueris.size()])

		GameConstants.Effect.OBJET:
			# ⭐⭐⭐⭐⭐ UN OBJET SE DONNE (23 déc. 2026) — et c'est ici que se tient la SEULE règle de ce que
			# « gagner un objet » veut dire, pour un trésor de case, un autel, un événement de route ou un sort.
			# ⚠️ IL VA DANS LE SAC, JAMAIS ÉQUIPÉ (sa décision, mot pour mot : « l'objet va dans le sac (jamais
			# équipé automatiquement) ») : ce qu'on en fait ensuite appartient au joueur.
			# ⚠️⚠️ UNE COPIE, PAS LA RESSOURCE DU CATALOGUE : deux parties qui trouvent le même trésor doivent
			# avoir deux objets, et c'est `creer_copie` qui le garantit (celui de la guilde du camp).
			# ⚠️ ET QUAND IL N'Y A PAS LA PLACE, ON LE DIT : l'objet reste où il est, il ne s'évapore pas en
			# silence. ⭐ L'ÉCRAN, lui, a pu demander AVANT (voir `CombatTactique._faire_de_la_place_pour`) : la
			# règle répond, le choix appartient au joueur.
			var objet_donne: FicheItem = effet.objet
			if objet_donne == null:
				logs.append("  %s ne trouve rien (%s)" % [_le_nom(membre, les_heros), nom_source])
			elif not Charge.peut_recevoir(membre, objet_donne):
				logs.append("  %s ne peut pas emporter %s : il n'a plus de place" % [
					_le_nom(membre, les_heros), objet_donne.get_nom_affiche()])
			else:
				var copie: FicheItem = objet_donne.creer_copie()
				membre.recevoir_item(copie)
				logs.append("  %s trouve %s" % [_le_nom(membre, les_heros), copie.get_nom_affiche()])

		GameConstants.Effect.OBJET_RETIRE:
			# ⭐⭐⭐ LE PENDANT : UN OBJET S'EN VA (le « prendre » de la même demande). ⚠️ C'EST BIEN SON OBJET,
			# pas une copie : celui du sac est retiré tel quel (voir FicheEntite.retirer_item).
			# ⭐⭐ ET ON LE CHERCHE PAR IDENTITÉ **OU PAR IDENTIFIANT** : la fiche du catalogue et la copie qui dort
			# dans un sac sont DEUX objets en mémoire — c'est la convention du projet pour comparer des ressources
			# (voir EffetCapacite.types_capacites), et sans elle l'effet ne trouverait jamais rien.
			# ⚠️ Un objet ÉQUIPÉ n'est pas dans le sac : on ne le prend pas. C'est voulu — ce qu'on tient à la
			# main est plus dur à voler, et le journal le dit.
			var objet_vise: FicheItem = effet.objet
			if objet_vise == null:
				logs.append("  %s n'a rien à perdre (%s)" % [_le_nom(membre, les_heros), nom_source])
			else:
				var dans_le_sac: FicheItem = null
				for objet_du_sac in membre.inventaire:
					var candidat: FicheItem = objet_du_sac
					if candidat == null:
						continue
					if candidat == objet_vise or (
							not objet_vise.id.is_empty() and candidat.id == objet_vise.id):
						dans_le_sac = candidat
						break
				if dans_le_sac == null:
					logs.append("  %s n'a pas %s dans son sac" % [
						_le_nom(membre, les_heros), objet_vise.get_nom_affiche()])
				elif membre.retirer_item(dans_le_sac):
					logs.append("  %s perd %s" % [_le_nom(membre, les_heros), dans_le_sac.get_nom_affiche()])

	# 3. ⭐⭐⭐ LES ÉTATS QUE CET EFFET POSE LUI-MÊME (voir EffetCapacite.les_etats_infliges) : c'est LÀ que
	#    plusieurs états peuvent tomber sur le même coup, chacun avec ses chances et sa sauvegarde. Il
	#    vient APRÈS la valeur de l'effet, jamais avant, et jamais sur un mort.
	logs.append_array(_poser_l_etat_de_l_effet(
		effet, membre, nom_source, niveau_effectif, les_heros, verdict, lanceur,
		niveau_du_lanceur, niveau_du_slot, niveau_du_sort))
	return logs


## L'état que la source inflige, si elle en déclare un. Sa SOURCE (au sens de « ce qui le fait
## durer ») est le PREMIER effet : c'est lui qui porte la durée, la sauvegarde et la force de ce que
## l'état fait à chaque tour.
##
## ⭐ `niveau` est le NIVEAU D'EFFET demandé par la source (voir EffetCapacite.formule_effective) : il
## part avec l'état et multiplie ses effets de base — un piège à dards « niveau 3 » empoisonne trois
## fois plus fort, avec le même « poison » du catalogue.
##
## ⚠️⚠️ C'EST L'ÉTAT ANNONCÉ À CÔTÉ DES EFFETS — le `statut` d'un piège, d'un autel, d'un événement, ou le
## groupe d100 d'un pouvoir du classeur : la fiche d'une CAPACITÉ n'en porte plus, depuis le 5 janv. 2027. Un
## effet, lui, porte les siens (`EffetCapacite.statuts_infliges`), et c'est `_poser_l_etat_de_l_effet` qui s'en
## charge, un état par effet, chacun avec ses chances. Les deux formes vivent ensemble : celle-ci n'est appelée
## que si l'état n'est porté par AUCUN effet de la liste (voir `etats_portes_par_les_effets`).
static func _appliquer_l_etat(statut: String, nom_source: String, effets: Array[EffetCapacite],
		membre: FicheEntite, niveau: int = 0, lanceur: FicheEntite = null,
		niveau_du_lanceur: int = 0, niveau_du_slot: int = -1, niveau_du_sort: int = 0) -> Array[String]:
	var logs: Array[String] = []
	if membre == null or not membre.est_vivant():
		return logs
	var identifiant := statut.strip_edges()
	if identifiant.is_empty():
		return logs
	if not Statuts.existe(identifiant):
		logs.append("  État inconnu sur %s : %s" % [nom_source, identifiant])
		return logs
	var source: EffetCapacite = null
	for effet in effets:
		if effet != null:
			source = effet
			break
	# ⭐⭐⭐ LA DURÉE QUE LE POUVOIR ANNONCE, PALIERS DE NIVEAU COMPRIS (17 déc. 2026) : c'est ICI que « un round
	# par niveau » s'écrit. On passe -1 (« je ne dis rien ») dès que l'effet ne déclare aucun palier, ou que sa
	# durée est INSTANT ou PERMANENT — et `appliquer_statut` garde alors sa règle d'avant, la durée de l'état ou
	# celle de l'effet. Le calcul part de la durée DÉCLARÉE (l'effet d'abord, sinon l'état qu'il pose).
	#
	# ⚠️⚠️ LE NIVEAU QUI COMPTE EST CELUI DU LANCEUR, PAS LE NIVEAU D'EFFET (`niveau`, plus bas, est la force de
	# l'état — un drain de niveau, par exemple) : « un round par niveau » parle du SORT, donc de qui le lance.
	var tours := -1
	if source != null:
		var statut_pose := Statuts.get_statut(identifiant)
		var base := source.duree_tours
		if base <= 0 and statut_pose != null:
			base = statut_pose.duree_tours
		tours = source.duree_effective(lanceur.level if lanceur != null else 0, base)
	# ⭐⭐⭐ LES DEUX MARQUES DU LANCEMENT DESCENDENT JUSQU'À L'ÉTAT (voir FicheEntite.ajouter_etat) : c'est
	# l'état POSÉ qui les porte ensuite, et la sauvegarde les emporte avec lui.
	# ⭐⭐⭐⭐⭐ ET LE NIVEAU DU SORT DESCEND AVEC ELLES (25 déc. 2026) : c'est lui que la levée du 5e compare à
	# l'emplacement qu'elle dépense.
	for phrase in membre.appliquer_statut(identifiant, tours, nom_source, source, false, niveau, true,
			niveau_du_lanceur, niveau_du_slot, niveau_du_sort):
		logs.append("  " + phrase)
	return logs


## ⭐⭐⭐ LES ÉTATS QU'UN EFFET POSE LUI-MÊME (voir EffetCapacite.les_etats_infliges), appelés à la fin de
## l'application de CET effet — jamais avant : ses chances ont été tirées, sa sauvegarde a été jouée, et
## un effet annulé n'a même pas atteint ce point.
##
## ⚠️⚠️ DEUX GARDES, ET CE SONT CELLES DU MOTEUR TOUT ENTIER :
##   • un effet RÉSISTÉ ne pose pas son état — exactement la règle de l'état d'une capacité (voir
##     `etat_refuse` dans ActionsDeCombat) : la sauvegarde qui a réussi protège aussi de ce qui suit ;
##   • l'état ne tombe que sur un VIVANT — on n'empoisonne pas un mort.
##
## ⭐ L'état passe ensuite par la porte ordinaire (`FicheEntite.appliquer_statut`, `resistible = vrai`) :
## l'immunité d'abord, la résistance aux états ensuite, et ses phrases au journal. Rien de particulier
## n'est fait pour un état porté par un effet — c'est un état comme les autres.
static func _poser_l_etat_de_l_effet(effet: EffetCapacite, membre: FicheEntite, nom_source: String,
		niveau: int, les_heros: Array, verdict: Dictionary, lanceur: FicheEntite = null,
		niveau_du_lanceur: int = 0, niveau_du_slot: int = -1, niveau_du_sort: int = 0) -> Array[String]:
	var logs: Array[String] = []
	if effet == null or membre == null or not membre.est_vivant():
		return logs
	# ⚠️⚠️ ET UN EFFET EN POSE AUTANT QU'IL VEUT (26 déc. 2026) : tous ses états sont posés, chacun avec ses
	# chances — c'est `les_etats_infliges` qui les rend, la même porte que partout ailleurs, et l'ancien champ
	# singulier qu'elle lisait en secours a été retiré le 5 janv. 2027. Un effet sans état ne pose rien.
	if bool(verdict.get("resiste", false)):
		return logs
	# ⚠️ La source de l'état EST cet effet : c'est lui qui donne à l'état sa durée et, s'il se déclenche
	# chaque tour, sa force et son élément (voir FicheEntite._effet_par_tour).
	var porteurs: Array[EffetCapacite] = [effet]
	for identifiant in effet.les_etats_infliges():
		logs.append_array(_appliquer_l_etat(identifiant, nom_source, porteurs, membre, niveau, lanceur,
				niveau_du_lanceur, niveau_du_slot, niveau_du_sort))
	return logs


## ⭐⭐⭐ LES ÉTATS QUE LES EFFETS D'UNE LISTE PORTENT EUX-MÊMES (voir EffetCapacite.les_etats_infliges).
##
## C'est ce qui permet à l'ANCIENNE forme de ne pas poser deux fois le même état : dès qu'un effet du
## coup porte l'état, le champ `statut_inflige` de la capacité se tait. Le cas se produit dès qu'une
## capacité garde son ancien champ alors qu'un de ses effets porte déjà le sien — une donnée mixte, qu'on
## ne veut ni refuser ni voir doubler.
##
## Rend les identifiants SANS DOUBLON, dans l'ordre des effets.
static func etats_portes_par_les_effets(effets: Array[EffetCapacite]) -> PackedStringArray:
	var portes := PackedStringArray()
	for effet in effets:
		if effet == null:
			continue
		# ⚠️ UNE RIPOSTE N'EST PAS UNE POSE (17 déc. 2026) : ses états tomberont sur L'ATTAQUANT plus
		# tard, quand son porteur sera frappé — il ne compte donc pas parmi les états que la SOURCE pose sur sa
		# cible, qui est la seule chose que cette fonction raconte (voir le « pas de double pose »).
		if effet.type == GameConstants.Effect.RIPOSTE:
			continue
		# ⭐⭐⭐ ET ILS PEUVENT ÊTRE PLUSIEURS PAR EFFET (26 déc. 2026) : la porte de la fiche réunit l'ancien champ
		# singulier et la liste neuve (`EffetCapacite.statuts_infliges`). L'ancienne forme de la capacité se tait
		# donc exactement comme avant — et elle se tait aussi pour CHACUN des états d'une liste, sans en oublier.
		for identifiant in effet.les_etats_infliges():
			if not portes.has(identifiant):
				portes.append(identifiant)
	return portes


## La sauvegarde d'un effet comme la SOURCE l'entend : l'effet déclare la sienne, et une source qui
## en impose une l'emporte. On travaille alors sur une COPIE — la fiche partagée n'est jamais
## modifiée, et rien ne descend sur le disque.
static func _effet_pour_la_sauvegarde(
		effet: EffetCapacite,
		type_d20: GameConstants.TypeSauvegarde,
		ability_d100: GameConstants.Abilities
	) -> EffetCapacite:
	if effet == null:
		return null
	var impose_type := type_d20 != GameConstants.TypeSauvegarde.AUCUNE
	var impose_abilite := ability_d100 != GameConstants.Abilities.NONE
	if not impose_type and not impose_abilite:
		return effet
	var copie: EffetCapacite = effet.duplicate()
	if impose_type:
		copie.sauvegarde = type_d20
	if impose_abilite:
		copie.stat_dd = ability_d100
	return copie


## ⭐⭐⭐ LE NOM D'UNE CRÉATURE DANS LE JOURNAL — coloré quand l'appelant a dit qui sont les héros, et NU sinon.
##
## C'est la pièce qui manquait pour que le module écrive en couleur (décision de l'auteur, 14 déc. 2026) sans
## qu'on ait encore tranché OÙ vit cette connaissance : le module n'a pas besoin de savoir qui est un héros, il a
## besoin qu'on le lui DISE — et c'est `les_heros`, la liste que l'appelant fournit.
##
## ⚠️⚠️ « NU » EST LE DÉFAUT, ET C'EST VOULU : un piège, un autel ou une statue qui ne dit rien garde EXACTEMENT
## le texte qu'il écrivait avant — les couleurs ne s'ajoutent que sur demande. Aucune de leurs phrases ne change
## tant que leur écran ne passe pas la liste. Et le jour où la fiche portera elle-même son camp, c'est ici, et à
## un seul endroit, que ça se lira.
static func _le_nom(entite: FicheEntite, les_heros: Array) -> String:
	if entite == null:
		return "quelqu'un"
	if les_heros.is_empty():
		return entite.nom
	return GameConstants.colorer_un_nom(entite.nom, les_heros.has(entite))
