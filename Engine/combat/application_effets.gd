class_name ApplicationEffets

## Applique un effet à quelqu'un : la règle écrite UNE FOIS, pour tout ce qui n'est pas un pouvoir.
##
## Un `EffetCapacite` décrit ce qu'une chose FAIT (dégâts, soins, exécution) ; quatre sources s'en
## servent :
##   • un pouvoir lancé en combat (`ActionsDeCombat.lancer_une_capacite`) ;
##   • le PIÈGE d'une case — sa `FichePiege` (`Piege.appliquer_les_effets`) ;
##   • l'USAGE d'un placeable — un autel qui bénit, une statue qui maudit (`Usage.utiliser`) ;
##   • l'effet d'une CASE DE TERRAIN — ce que le sol fait à qui s'y tient (`EffetsDuTerrain`).
## Tous appliquent donc leurs effets ICI, sans recopier sauvegarde, mitigation ni pose d'état.
##
## La SAUVEGARDE appartient au système : `ReglesCombat.jet_de_sauvegarde_d_effet` juge, et chaque
## système a la sienne (le d20 lit `effet.sauvegarde`, le d100 `effet.stat_dd`). Ce module ne connaît
## aucune formule, comme partout dans `Engine/`.


## Qui l'effet prend, dans la troupe : `ALL` = tout le monde (valeur des pièges de case), sinon UN
## membre vivant au hasard. Même logique que `Voyage.get_cibles()`, sans dépendre du module des voyages.
static func get_cibles(cible: GameConstants.Target, membres: Array[FicheEntite]) -> Array[FicheEntite]:
	var vivants: Array[FicheEntite] = []
	for membre in membres:
		if membre != null and membre.est_vivant():
			vivants.append(membre)
	if vivants.is_empty():
		return vivants
	if cible == GameConstants.Target.ALL:
		return vivants
	# Un CACHÉ n'est pas choisi (voir Discretion) : ni par une attaque, ni par une capacité à cible
	# UNIQUE — il est IGNORÉ dans le choix, et non « raté ». La capacité de MASSE, sortie juste
	# au-dessus, ne filtre rien : elle ne choisit personne, donc elle le touche.
	var candidats := Discretion.filtrer_les_ciblables(vivants)
	if candidats.is_empty():
		return [] as Array[FicheEntite]
	var choisis: Array[FicheEntite] = []
	choisis.append(candidats[DiceUtils.get_value("1d%d" % candidats.size()) - 1])
	return choisis


## Applique une liste d'effets à des cibles DÉJÀ désignées, puis l'état éventuel de la source.
## Renvoie les phrases du journal, dans l'ordre où les choses se sont produites.
##
## `autorise_sauvegarde` et `dd_sauvegarde` sont donnés par l'APPELANT : un PIÈGE et l'USAGE d'un placeable
## passent `true`, et la difficulté de sauvegarde est celle de CHAQUE EFFET (`dd_fixe` s'il est écrit, sinon
## le DD par défaut sans lanceur : voir `EffetCapacite.get_dd`), jamais un seuil de DÉTECTION
## (`FichePiege.seuil_detection` sert à REPÉRER le piège, pas à résister à ses effets). `statut` est l'état
## que la source inflige (un piège et un placeable n'en portent plus au niveau de la source : ses effets le
## portent), `nom_source` le nom lu dans le journal. `type_d20` / `ability_d100` n'imposent un type de
## sauvegarde que s'ils sont renseignés : `AUCUNE` / `NONE` veut dire « je ne dis rien » et l'effet décide.
## Un `lanceur` change la valeur des effets : la formule monte avec SON niveau et l'emplacement dépensé,
## et la caractéristique qu'elle nomme (« 1d6 + Force ») est la sienne (voir
## `FicheEntite.valeur_d_un_effet`).
## Rend le RÉSULTAT COMPLET (phrases ET chiffres, une ligne par (effet, cible)) ; `appliquer` n'en est
## qu'un emballage qui rend les phrases.
##
## Nombre de renvois en cours : garde-fou du renvoi. Une protection qui renvoie un sort le fait
## repasser par cette même porte, et le lanceur pourrait le renvoyer à son tour — sans fin. Un sort ne
## se renvoie donc qu'UNE FOIS : au-delà, la protection protège sans renvoyer. COMPTEUR et non booléen,
## pour que deux renvois légitimes d'un même tour ne se bloquent pas l'un l'autre.
static var _renvois_en_cours: int = 0


## Les chiffres sont MESURÉS, pas recopiés : on photographie l'état de la cible avant et après son
## effet, et la différence EST le montant (voir `ResultatEffets.ajouter`).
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
		capacite: FicheCapacite = null,
		# Contexte du COMBAT D'ARMÉE (mode TACTIQUE), vide partout ailleurs :
		#   • `ignorer_sauvegardes` — la sauvegarde a déjà été jouée au niveau du paquet ;
		#   • `sauvegarde_imposee` — 0 = rate, 1 = réussit, -1 = jouer normalement ;
		#   • `repartiteur_degats` — Callable(membre, degats) -> int : répartit les dégâts sur
		#     toute l'unité groupée au lieu de les retirer à la seule fiche visée.
		contexte_armee: Dictionary = {},
		# LE JET D'ATTAQUE DE LA SOURCE, EN d20 SEULEMENT (un piège qui attaque au lieu de faire
		# sauvegarder — voir `FichePiege.jet_attaque`) : la source attaque chaque cible à ce bonus,
		# contre la défense visée, et une cible MANQUÉE ne reçoit ni les effets ni l'état. Faux = aucun
		# jet, le comportement d'avant. En d100, un piège qui attaque passe par sa `capacite_d100`.
		jet_attaque: bool = false,
		bonus_attaque: int = 0,
		defense_ciblee: String = "classe_armure"
	) -> ResultatEffets:
	var resultat := ResultatEffets.new()
	# Rien à faire seulement quand il n'y a NI effet NI ÉTAT : un piège dont le seul effet est l'état
	# qu'il inflige (une dalle endormeuse, des dards paralysants) doit poser cet état.
	if (effets.is_empty() and statut.strip_edges().is_empty()) or cibles.is_empty():
		return resultat
	# Type d'entité de la capacité : une capacité dont le `targettype` n'est pas `ALL` ne touche QUE les
	# créatures de ce type. Le ciblage des écrans, de l'IA et du camp l'a déjà filtré ; cette garde
	# protège aussi les appels directs, les zones et les pièges.
	var cibles_hors_type: Array[FicheEntite] = []
	if capacite != null and capacite.targettype != GameConstants.TypeEntite.ALL:
		for membre in cibles:
			if membre == null:
				continue
			if not capacite.accepte_l_entite(membre):
				cibles_hors_type.append(membre)
				resultat.phrases.append(Traduction.texte("COMBAT_EFFET_ET_RENDRE_TEXT") % [
					_le_nom(membre, les_heros),
					GameConstants.get_nom_type_entite(capacite.targettype),
				])
	# Un effet « RIPOSTE » ne s'applique pas maintenant : il s'INSCRIT sur la cible. Ses `formule`,
	# `type_degats` et `cible_stat` décrivent ce qui TOMBERA SUR L'ATTAQUANT plus tard — jamais ce qui
	# tombe sur la cible maintenant. Les deux familles sont donc séparées AVANT la boucle.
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

	# Une cible qui ÉCARTE cette capacité n'en reçoit rien : immunité à la capacité elle-même, ou aux
	# sorts de ce niveau d'emplacement (voir `GameConstants.Effect.IMMUNITE_CAPACITE`,
	# `IMMUNITE_SORT_NIVEAU` et `FicheEntite.ecarte_la_capacite`). Le niveau dépensé se relit ici —
	# `maxi(0, niveau_slot) + slots_en_plus` redonne ce que la dépense a annoncé (un tour de magie vaut
	# 0, un sort de niveau 3 dépensé dans un emplacement de 5 vaut 5).
	var niveau_depense := -1
	if capacite != null and lanceur != null:
		niveau_depense = lanceur.niveau_d_emplacement_depense(capacite, slots_en_plus)
	var cibles_ecartees: Array[FicheEntite] = []
	# La protection anti-magie ne se demande pas, elle se DÉPENSE : une immunité répond toujours oui
	# sans rien perdre, une protection a une VALEUR qui fond du niveau de chaque sort arrêté et que
	# zéro dissipe. D'où DEUX questions, dans cet ordre : `ecarte_la_capacite` (gratuite) d'abord,
	# `protection_magique_contre` (qui consomme) seulement si rien n'a déjà écarté le sort — on ne vide
	# pas une protection pour un sort qu'une immunité arrêtait de toute façon.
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
			# Le journal dit LEQUEL des quatre cas : de l'extérieur, les quatre se ressemblent, la cible
			# n'encaissant rien.
			match protection:
				GameConstants.ProtectionMagique.RENVOIE:
					resultat.phrases.append(Traduction.texte("COMBAT_EFFET_ET_RENDRE_TEXT_RENVOIE") % [
						_le_nom(membre, les_heros), nom_du_sort])
				GameConstants.ProtectionMagique.ABSORBE:
					resultat.phrases.append(Traduction.texte("COMBAT_EFFET_ET_RENDRE_TEXT_ABSORBE") % [_le_nom(membre, les_heros), nom_du_sort])
				GameConstants.ProtectionMagique.PROTEGE:
					resultat.phrases.append(Traduction.texte("COMBAT_EFFET_ET_RENDRE_TEXT_PROTEGE") % [_le_nom(membre, les_heros), nom_du_sort])
				_:
					resultat.phrases.append(Traduction.texte("COMBAT_EFFET_ET_RENDRE_TEXT_DEFAUT") % [_le_nom(membre, les_heros), nom_du_sort])

	# Ce que la protection fait de plus qu'écarter le sort :
	#   • ABSORBE — elle NOURRIT un emplacement DU NIVEAU ABSORBÉ, sans dépasser `get_slots_max` : elle
	#     remplit un emplacement DÉPENSÉ, elle n'en invente pas. Un niveau 0 n'en rend aucun.
	#   • RENVOIE — l'effet repart vers SON LANCEUR et repasse par la porte ordinaire (sauvegarde,
	#     résistances, phrases). UN SEUL RENVOI PAR SORT (voir `_renvois_en_cours`) : deux protections
	#     qui se renvoient l'une à l'autre se le renverraient sans fin.
	for membre in cibles_ecartees:
		var protection: GameConstants.ProtectionMagique = protections.get(
				membre, GameConstants.ProtectionMagique.AUCUNE)
		if protection == GameConstants.ProtectionMagique.ABSORBE:
			var niveau_absorbe := maxi(0, niveau_depense)
			if niveau_absorbe >= 1 and not membre.spell_slots_actuels.is_empty():
				var index := clampi(niveau_absorbe - 1, 0, membre.spell_slots_actuels.size() - 1)
				if membre.spell_slots_actuels[index] < membre.get_slots_max(niveau_absorbe):
					membre.spell_slots_actuels[index] += 1
					resultat.phrases.append(Traduction.texte("COMBAT_EFFET_ET_RENDRE_TEXT_SLOTS_MAX") % [
						_le_nom(membre, les_heros), niveau_absorbe])
		elif protection == GameConstants.ProtectionMagique.RENVOIE:
			if lanceur == null or lanceur == membre or _renvois_en_cours > 0:
				continue
			_renvois_en_cours += 1
			var cible_du_renvoi: Array[FicheEntite] = [lanceur]
			var renvoye := appliquer_et_rendre(
					effets, cible_du_renvoi, regles, autorise_sauvegarde, dd_sauvegarde, statut, nom_source,
					type_d20, ability_d100, niveau_effet, lanceur, slots_en_plus, les_heros, capacite,
					contexte_armee)
			_renvois_en_cours -= 1
			resultat.phrases.append_array(renvoye.phrases)

	# 1bis. LE JET D'ATTAQUE DE LA SOURCE (d20 seulement) : un piège qui attaque au lieu de faire sauvegarder
	#       lance UN jet PAR cible, à son bonus et contre la défense qu'il vise. Une cible MANQUÉE est
	#       écartée de tout ce qui suit : ni effets, ni état, ni riposte. La sauvegarde reste l'affaire
	#       de chaque EFFET (plus bas) : un piège peut donc TOUCHER puis être résisté.
	var cibles_ratees: Array[FicheEntite] = []
	if jet_attaque and regles != null:
		var nom_de_l_attaque := nom_source
		if nom_de_l_attaque.strip_edges().is_empty():
			nom_de_l_attaque = Traduction.texte("PIEGE_EFFETS_TEXT")
		for membre in cibles:
			if membre == null or cibles_hors_type.has(membre) or cibles_ecartees.has(membre):
				continue
			var coup: ResultatAttaque = regles.resoudre_attaque_du_piege(
				membre, bonus_attaque, defense_ciblee)
			# Un système qui ne sait pas juger cette attaque rend un résultat non valide : on ne bloque
			# pas le piège pour autant (voir `ReglesCombat.resoudre_attaque_du_piege`).
			if not coup.valide:
				continue
			if coup.a_touche():
				resultat.phrases.append(Traduction.texte_formate("PIEGE_ATTAQUE_TEXT_TOUCHE", [
					nom_de_l_attaque,
					_le_nom(membre, les_heros),
					JournalDeCombat.chiffres_du_coup(coup),
				]))
				continue
			cibles_ratees.append(membre)
			resultat.phrases.append(Traduction.texte_formate("PIEGE_ATTAQUE_TEXT_RATE", [
				nom_de_l_attaque,
				_le_nom(membre, les_heros),
				JournalDeCombat.chiffres_du_coup(coup),
				JournalDeCombat.phrase_de_l_issue(coup),
			]))

	for membre in cibles:
		if cibles_hors_type.has(membre) or cibles_ecartees.has(membre) or cibles_ratees.has(membre):
			continue
		for effet in effets_a_appliquer:
			# Type d'entité de l'effet : un effet dont le `targettype` vise un type précis ne s'applique
			# qu'à ce type, même quand la capacité prend tout le monde. Le journal le dit.
			if not effet.s_applique_a_l_entite(membre):
				var phrase_hors_type: Array[String] = [
					Traduction.texte("COMBAT_EFFET_ET_RENDRE_TEXT") % [
						_le_nom(membre, les_heros),
						GameConstants.get_nom_type_entite(effet.targettype),
					]
				]
				var etat_hors_type := resultat._instantane(membre)
				resultat.ajouter(membre, effet, phrase_hors_type, etat_hors_type, etat_hors_type, false)
				continue
			# Une cible insensible aux types de cet effet n'en reçoit rien : c'est la porte de
			# `IMMUNITE_TYPES` (« insensible aux sorts », « insensible aux effets psychiques »), demandée
			# EFFET PAR EFFET là où `IMMUNITE_CAPACITE` écarte la capacité ENTIÈRE plus haut : un sort
			# qui frappe l'esprit ET brûle le corps est refusé sur l'un et passe sur l'autre. Le journal le dit.
			var mot_refuse := membre.mot_immunise_parmi(
					ReglesCombat.types_de_l_effet(effet, capacite))
			if not mot_refuse.is_empty():
				resultat.phrases.append(Traduction.texte("COMBAT_EFFET_ET_RENDRE_TEXT_EMPTY") % [
					_le_nom(membre, les_heros), mot_refuse])
				continue
			# Photographie AVANT, puis l'effet, puis celle d'APRÈS : une seule paire par couple
			# (effet, cible).
			var avant := resultat._instantane(membre)
			var verdict := {}
			var ici: Array[String] = _appliquer_un_effet(
					effet, membre, regles, autorise_sauvegarde, dd_sauvegarde, type_d20, ability_d100,
					nom_source, niveau_effet, lanceur, slots_en_plus, les_heros, capacite, verdict,
					contexte_armee)
			resultat.ajouter(membre, effet, ici, avant, resultat._instantane(membre),
					bool(verdict.get("resiste", false)), int(verdict.get("degats_appliques", -1)))
	# L'ÉTAT vient APRÈS les effets, et seulement sur les survivants : on n'empoisonne pas un mort
	# — c'est déjà la règle de l'état d'une capacité (voir combat.gd).
	var identifiant := statut.strip_edges()
	var portes_par_les_effets := etats_portes_par_les_effets(effets)
	for membre in cibles:
		if cibles_hors_type.has(membre) or cibles_ecartees.has(membre) or cibles_ratees.has(membre):
			continue
		# Pas de double pose : dès qu'un EFFET de la liste porte lui-même cet état (voir
		# `EffetCapacite.les_etats_infliges`), c'est LUI qui le pose — avec ses chances — et le `statut`
		# de la source se tait. Les deux formes cohabitent ainsi sans que l'état tombe deux fois.
		if portes_par_les_effets.has(identifiant):
			continue
		for phrase in _appliquer_l_etat(statut, nom_source, effets, membre, niveau_effet, lanceur,
				lanceur.level if lanceur != null else 0, niveau_depense):
			resultat.phrases.append(phrase)

	# La RIPOSTE — ce qu'une passive rend quand son porteur est touché. Le contrat vaut pour toute
	# capacité :
	#   • une capacité ACTIVE qui touche : ses `effets_hit` tombent sur la CIBLE (boucle ci-dessus) ;
	#   • une capacité PASSIVE : ses `effets_hit` sont une RIPOSTE, ils tombent sur L'ATTAQUANT quand
	#     son porteur encaisse. C'est ce bloc.
	# Les effets qui POSENT UN ÉTAT sont ignorés ici : une passive qui déclare un ÉTAT dans `effets_hit`
	# l'applique déjà en permanence sur elle-même (voir `FicheEntite.traiter_debut_tour`, cas de la
	# « Regeneration » du Dark Lord) — la riposte, c'est ce qu'on REND, pas ce qu'on a.
	# Rien sans lanceur : un piège, un autel ou une statue n'attaquent personne. On ne riposte ni sur
	# soi-même, ni sur un mort.
	if lanceur != null and lanceur.est_vivant() and _est_une_attaque(regles, capacite, effets):
		for membre in cibles:
			if membre == null or membre == lanceur or not membre.est_vivant() \
					or cibles_hors_type.has(membre) or cibles_ratees.has(membre):
				continue
			for riposte in _les_ripostes_de(membre):
				var effets_de_riposte: Array = riposte["effets"]
				var nom_de_riposte := str(riposte["nom"])
				for i in int(riposte["fois"]):
					resultat.phrases.append(Traduction.texte("COMBAT_EFFET_ET_RENDRE_TEXT_RIPOSTE") % nom_de_riposte)
					for element in effets_de_riposte:
						var effet_de_riposte: EffetCapacite = element
						if effet_de_riposte == null or not effet_de_riposte.s_applique_a_l_entite(lanceur):
							continue
						var avant_riposte := resultat._instantane(lanceur)
						var ici_riposte: Array[String] = _appliquer_un_effet(
								effet_de_riposte, lanceur, regles, false, 0,
								GameConstants.TypeSauvegarde.AUCUNE, GameConstants.Abilities.NONE,
								nom_de_riposte, effet_de_riposte.niveau_effet, lanceur, 0, les_heros, null, {},
								{})
						resultat.ajouter(
								lanceur, effet_de_riposte, ici_riposte, avant_riposte,
								resultat._instantane(lanceur), false)
						# Les états que la riposte inflige tombent sur L'ATTAQUANT, comme les dégâts
						# (un bouclier de feu qui embrase qui le frappe). `resistible` est vrai : état
						# SUBI, la résistance magique aux états de l'attaquant peut le refuser.
						# UN PAR ÉTAT : c'est la porte de l'effet qui les rend, chacun avec sa sauvegarde.
						for etat_de_riposte in effet_de_riposte.les_etats_infliges():
							resultat.phrases.append_array(lanceur.appliquer_statut(
									etat_de_riposte, 1, nom_de_riposte,
									effet_de_riposte, false, effet_de_riposte.niveau_effet, true,
									lanceur.level, niveau_depense))

	# L'inscription des ripostes vient en DERNIER, et c'est voulu : une protection posée par CE coup ne
	# protège que des coups SUIVANTS. Le bloc ci-dessus lit ce que la cible portait déjà ; s'il lisait
	# aussi ce qu'elle vient de recevoir, un bouclier riposterait sur le coup même qui l'a posé.
	for membre in cibles:
		for riposte in ripostes_a_inscrire:
			if membre == null or not membre.est_vivant() \
					or cibles_hors_type.has(membre) or cibles_ratees.has(membre):
				continue
			# Les deux portes du lanceur : une riposte grandit avec le niveau de celui qui l'a posée, et
			# avec un « slot scaling bonus » — les mêmes règles que le sort dont elle vient.
			var niveau_de_la_riposte := lanceur.niveau_de_lanceur() if lanceur != null else 0
			var paliers_de_la_riposte := lanceur.slots_de_scaling(slots_en_plus) if lanceur != null else slots_en_plus
			var phrase: String = membre.ajouter_riposte(
					riposte,
					nom_source if not nom_source.strip_edges().is_empty() else Traduction.texte("COMBAT_EFFET_ET_RENDRE_TEXT_PROTECTION"),
					niveau_de_la_riposte, paliers_de_la_riposte, niveau_effet)
			if not phrase.is_empty():
				resultat.phrases.append(phrase)
	return resultat


## Ce qui vient de tomber est-il une ATTAQUE ? — seul critère qui décide si l'on riposte. Sans lui, un
## soin lancé par un allié sur le porteur d'une « Peau de flammes » faisait brûler le soignant.
##
## La CAPACITÉ fait foi quand l'appelant la nomme — `ReglesCombat.est_offensive`, la lecture de tout le
## jeu : des dégâts ou une malédiction. Sinon (un piège, un effet appliqué à la main), ce sont les
## effets appliqués qui parlent, et il faut au moins des DÉGÂTS.
static func _est_une_attaque(regles: ReglesCombat, capacite: FicheCapacite, effets: Array[EffetCapacite]) -> bool:
	if capacite != null and regles != null:
		return regles.est_offensive(capacite)
	for effet in effets:
		if effet != null and effet.type == GameConstants.Effect.DAMAGE:
			return true
	return false


## Ce que cette créature rend quand elle encaisse — une entrée par SOURCE, avec son nom et son nombre de
## poses :
##   • ses capacités PASSIVES, par leurs `effets_hit` (voir FicheCapacite), SAUF ceux qui POSENT UN ÉTAT :
##     une passive les applique déjà en permanence sur elle-même (`FicheEntite.traiter_debut_tour`), et
##     aucune ne doit se mettre à soigner l'attaquant ;
##   • ses ÉTATS, par `Statut.effets_riposte` (voir Statut). Là, aucun filtre : un état qui pose un état
##     sur l'attaquant est une riposte légitime — un bouclier de feu qui embrase qui le frappe.
##
## Le nombre de poses est celui des POSES, pas des entrées : `get_effets_actifs` écrit une entrée PAR
## EFFET de l'état, et c'est son champ `instances` qui dit combien de fois l'état a été posé (même piège
## que pour l'avantage, voir `FicheEntite._avantage_du_aux_etats`).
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
	# Et celles qu'un EFFET a inscrites (voir `FicheEntite.ajouter_riposte`) : la SECONDE porte, celle qui
	# GRANDIT avec le lanceur — sa formule a été résolue à l'inscription, son dé se tire à chaque riposte.
	# Elles portent déjà leur effet en DAMAGE : il n'y a rien à décider ici.
	for inscrite in porteur.get_ripostes_actives():
		var effet_inscrit: EffetCapacite = inscrite.get("effet", null)
		if effet_inscrit != null:
			liste.append({ "nom": str(inscrite.get("nom", "")), "effets": [effet_inscrit], "fois": 1 })
	return liste


## Un simple emballage sur `appliquer_et_rendre` : les PHRASES du journal, à plat.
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
		capacite: FicheCapacite = null,
		contexte_armee: Dictionary = {},
		jet_attaque: bool = false,
		bonus_attaque: int = 0,
		defense_ciblee: String = "classe_armure"
	) -> Array[String]:
	return appliquer_et_rendre(
		effets, cibles, regles, autorise_sauvegarde, dd_sauvegarde, statut, nom_source, type_d20,
		ability_d100, niveau_effet, lanceur, slots_en_plus, les_heros, capacite, contexte_armee,
		jet_attaque, bonus_attaque, defense_ciblee
	).phrases


## Le DRAIN n'est pas appliqué : il est DÉCOMPOSÉ (voir `GameConstants.Effect.DRAIN`). On en fait DEUX
## effets ordinaires — ce qu'il prend, ce qu'il rend — qui repassent par la porte commune des effets
## (mitigation, sauvegarde, cible d'effet, état posé, journal) :
##   • la moitié qui PREND vise LA CIBLE et porte le verdict de sauvegarde de l'appelant ;
##   • la moitié qui REND vise LE LANCEUR, sans sauvegarde contre son propre soin
##     (`autorise_sauvegarde = false`), et avec un verdict À ELLE : ce qui arrive au lanceur ne dépend
##     pas de ce qui arrive à sa victime.
##
## Sans lanceur (piège, dalle, autel), il n'y a personne à qui rendre : seule la perte a lieu. Le dé de
## chance est tiré UNE SEULE FOIS, ici (copies à `chance = 100`), donc l'ordre des dés est gardé : un
## tirage pour le drain, puis sa perte, puis son gain. Aucune copie ne pose d'ÉTAT (champs vidés) : c'est
## l'effet DRAIN qui le pose, une fois.
static func _appliquer_un_drain(
		effet: EffetCapacite, membre: FicheEntite, regles: ReglesCombat, autorise_sauvegarde: bool,
		dd_sauvegarde: int, type_d20: GameConstants.TypeSauvegarde, ability_d100: GameConstants.Abilities,
		nom_source: String, niveau_de_l_effet: int, lanceur: FicheEntite, slots_en_plus: int,
		les_heros: Array, capacite: FicheCapacite, verdict: Dictionary,
		contexte_armee: Dictionary = {}) -> Array[String]:
	var logs: Array[String] = []
	if effet.chance <= 0:
		return logs
	if effet.chance < 100 and DiceUtils.random_int(1, 100) > effet.chance:
		return logs
	var perte := _la_moitie_du_drain(effet, _le_type_de_la_moitie_qui_prend(effet.cible_stat))
	logs.append_array(_appliquer_un_effet(perte, membre, regles, autorise_sauvegarde, dd_sauvegarde,
			type_d20, ability_d100, nom_source, niveau_de_l_effet, lanceur, slots_en_plus, les_heros,
			capacite, verdict, contexte_armee))
	if lanceur == null or lanceur == membre:
		return logs
	var gain := _la_moitie_du_drain(effet, _le_type_de_la_moitie_qui_rend(effet.cible_stat))
	logs.append_array(_appliquer_un_effet(gain, lanceur, regles, false, dd_sauvegarde, type_d20,
			ability_d100, nom_source, niveau_de_l_effet, lanceur, slots_en_plus, les_heros,
			capacite, {}, {}))
	return logs


## Les dégâts finaux d'un effet DAMAGE sur les POINTS DE VIE, à partir d'une VALEUR DÉJÀ TIRÉE :
## sauvegarde (moitié), bonus de dégâts du lanceur, mitigation de la cible, discrétion. Les dégâts d'une
## zone du combat d'armée suivent la MÊME règle que le combat normal (aucun bonus de +20 %). C'est la
## règle UNIQUE, partagée par l'application ordinaire et la zone de paquet — celle-ci tire sa valeur UNE
## fois par lancer et l'applique à chaque créature avec SA sauvegarde. Rend `{ "degats": int, "soins":
## int }` (les soins sont l'absorption de l'élément par la cible, comme dans `ReglesCombat.mitiger`).
static func degats_finaux_sur_les_pv(
		effet: EffetCapacite, membre: FicheEntite, regles: ReglesCombat, lanceur: FicheEntite,
		capacite: FicheCapacite, valeur: int, demi: bool
) -> Dictionary:
	var brut := int(float(valeur) / 2.0) if demi else valeur
	if effet.cible_stat == GameConstants.EffectTarget.HP and lanceur != null:
		brut = lanceur.degats_augmentes(brut, membre)
	var matiere_source := GameConstants.Matiere.AUCUNE
	if capacite != null:
		matiere_source = capacite.matiere
	var defenses := ReglesCombat.mitiger(
		brut, effet.type_degats, membre, effet.categorie_de_la_source(capacite), matiere_source)
	defenses.degats = Discretion.degats_d_un_effet(lanceur, capacite, defenses.degats)
	var degats_finaux := maxi(0, int(defenses.degats))
	# LA POSTURE DÉFENSIVE en d100 réduit les DÉGÂTS DE PV, même quand l'effet ne passe pas par une
	# capacité du classeur (piège, autel, événement) : le système le dit (`ReglesCombat` : rien en d20,
	# × `DEFENSE_FACTOR` en d100), et seulement pour les dégâts qui visent les POINTS DE VIE.
	if regles != null and effet != null and effet.cible_stat == GameConstants.EffectTarget.HP:
		degats_finaux = maxi(0, regles.degats_apres_posture_defensive(degats_finaux, membre))
	return {
		"degats": degats_finaux,
		"soins": maxi(0, int(defenses.soins)),
	}


## Une moitié du drain : la COPIE de l'effet, avec le type qu'elle joue et RIEN À POSER. La copie est
## obligatoire — l'effet du catalogue est partagé par tout le jeu, on n'écrit pas dedans.
static func _la_moitie_du_drain(effet: EffetCapacite, type: GameConstants.Effect) -> EffetCapacite:
	var moitie := effet.duplicate() as EffetCapacite
	moitie.type = type
	moitie.chance = 100
	moitie.statuts_infliges = PackedStringArray()
	moitie.statuts_leves = PackedStringArray()
	return moitie


## La moitié qui PREND d'un drain : les DÉGÂTS quand il vise une RÉSERVE (points de vie, de magie,
## d'endurance ou PV temporaires), une MALÉDICTION quand il vise une statistique — un état qui se pose
## alors, avec la durée de l'effet, exactement comme la branche CURSE.
static func _le_type_de_la_moitie_qui_prend(cible: GameConstants.EffectTarget) -> GameConstants.Effect:
	return (
		GameConstants.Effect.DAMAGE if vise_une_reserve(cible) else GameConstants.Effect.CURSE
	)


## La moitié qui REND, même question retournée : un SOIN sur une réserve, un RENFORT sur une
## statistique (un état, avec la durée de l'effet, comme la branche BOOST).
static func _le_type_de_la_moitie_qui_rend(cible: GameConstants.EffectTarget) -> GameConstants.Effect:
	return (
		GameConstants.Effect.HEAL if vise_une_reserve(cible) else GameConstants.Effect.BOOST
	)


## Les valeurs de `EffectTarget` qui sont des RÉSERVES — ce qu'on vide et ce qu'on remplit —, par opposition
## aux STATISTIQUES et aux totaux, qui ne se posent qu'en état. C'est ce qui décide si une moitié de DRAIN
## (voir `GameConstants.Effect.DRAIN`) est un soin ou un renfort.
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
		# Le VERDICT DE LA SAUVEGARDE remonte par ici : un écran qui délègue ne lance plus les dés, donc
		# il ne peut plus savoir qui a résisté — or c'est ce qui décide si l'ÉTAT porté par cet effet se
		# pose (voir combat.gd, `etat_refuse`). Un dictionnaire est passé PAR RÉFÉRENCE : l'appelant en
		# pose un, l'effet y écrit `resiste`.
		verdict: Dictionary = {},
		contexte_armee: Dictionary = {}
	) -> Array[String]:
	var logs: Array[String] = []
	# Un mort se soigne quand le pouvoir a le droit de le viser : le CIBLAGE respecte déjà la règle
	# (`LancementsDeCamp.peut_viser_un_mort` lit le bit `P_DEAD` du classeur,
	# `Docs/VBA/SpecificFunctions.bas:43`), et la RELÈVE aussi (`FicheEntite.rendre_pv` appelle
	# `revenir_si_releve`, voir la branche HEAL plus bas) : un mort qui remonte au-dessus de zéro revient.
	# Seul un effet qui rend des POINTS DE VIE rouvre les yeux — on n'empoisonne pas un cadavre et on ne
	# le renforce pas.
	if effet == null or membre == null:
		return logs
	# Le DRAIN se décompose avant tout le reste : il n'a pas de branche à lui dans le `match` qui suit, il
	# n'est que la COMBINAISON de deux effets ordinaires qui repassent par cette fonction (voir
	# `_appliquer_un_drain`, juste au-dessus).
	if effet.type == GameConstants.Effect.DRAIN:
		return _appliquer_un_drain(effet, membre, regles, autorise_sauvegarde, dd_sauvegarde, type_d20,
				ability_d100, nom_source, niveau_de_l_effet, lanceur, slots_en_plus, les_heros,
				capacite, verdict, contexte_armee)
	if not membre.est_vivant():
		var releve: bool = (
			effet.type == GameConstants.Effect.HEAL and LancementsDeCamp.peut_viser_un_mort(capacite, membre)
		)
		if not releve:
			return logs
	# 0. Ses CHANCES (voir `EffetCapacite.chance`) : le SEUL endroit où un effet de tout le moteur décide
	#    s'il a lieu — sort, pouvoir du classeur, piège, événement et coup d'arme passent tous par ici.
	#    Aucun dé n'est tiré à 100 (le défaut de tout ce qui existe) : l'ordre des tirages ne bouge pas
	#    tant qu'aucune donnée n'annonce de chance. Un effet qui rate n'entraîne NI sa sauvegarde NI
	#    l'état qu'il porte.
	if effet.chance <= 0:
		return logs
	if effet.chance < 100 and DiceUtils.random_int(1, 100) > effet.chance:
		return logs

	# 0bis. Le NIVEAU DE CET EFFET : le spécifique l'emporte sur le général. Un effet qui écrit le sien
	#    (`EffetCapacite.niveau_effet` > 0) s'en sert SEUL — pour SA formule comme pour le NIVEAU de l'état
	#    qu'il pose. À 0 (le défaut), il suit ce que la SOURCE annonce : le niveau d'état de la capacité ou de
	#    l'objet (`get_niveau_de_l_etat`), ou le `niveau_effet` que lui passe le placeable, l'événement ou
	#    l'arme. Un piège n'en annonce aucun (chaque effet porte le sien). Si personne ne dit rien, l'effet
	#    part à la BASE (le niveau 1), puisque 0 et 1 y valent la base une fois.
	var niveau_effectif := niveau_de_l_effet
	if effet.niveau_effet > 0:
		niveau_effectif = effet.niveau_effet

	# Les deux marques du lancement (voir `FicheEntite.ajouter_etat`) : le NIVEAU DU LANCEUR et
	# l'EMPLACEMENT QU'IL A DÉPENSÉ. Elles ne décident de rien ici, elles voyagent avec chaque entrée
	# d'état posée par cet effet, pour que la levée puisse comparer les deux niveaux.
	# Sans lanceur — piège, autel, dalle, potion — c'est 0 et -1 : « personne » et « aucun emplacement ».
	# Le niveau du lanceur passe par sa porte : c'est ce nombre que lisent les formules qui scalent, le DD
	# du sort et la marque que l'état emporte. Un « caster level bonus » (`EffectTarget.NIVEAU_DE_LANCEUR`)
	# compte donc partout d'un coup.
	var niveau_du_lanceur := lanceur.niveau_de_lanceur() if lanceur != null else 0
	var niveau_du_slot := -1
	if lanceur != null:
		niveau_du_slot = lanceur.niveau_d_emplacement_depense(capacite, slots_en_plus)
	# Et le NIVEAU DU SORT : c'est celui-ci que la levée de l'édition 5 compare à l'emplacement qu'elle
	# dépense, et non l'emplacement payé par le lanceur. 0 = « ceci n'est pas un sort » : c'est la DONNÉE
	# qui le dit (voir `FicheCapacite.niveau_slot`, dont le défaut est -1). Le nombre est ramené à 0 : le -1
	# de la sentinelle et le 0 disent la même chose, et c'est 0 que la règle de la levée connaît (voir
	# `FicheEntite._levee_par_l_emplacement`, qui écarte tout ce qui est ≤ 0).
	var niveau_du_sort := maxi(0, capacite.niveau_slot) if capacite != null else 0

	# 1. LA SAUVEGARDE. Elle est jouée à la difficulté de la source, avec le type que l'effet déclare — ou
	#    celui que la source lui impose. `si_reussite` dit ce qu'un succès change.
	# Le détail de la sauvegarde est mesuré ICI, et lu partout : la règle lance le dé UNE fois et rend tout
	# ce qu'elle a lu (voir `ReglesD20.details_jet_de_sauvegarde` — et la BASE, qui ne sauvegarde rien, pour
	# les systèmes qui jugent leurs effets autrement). Le verdict ET les phrases du journal viennent du même
	# dictionnaire : un second tirage serait un second dé, donc un autre combat.
	var demi := false
	var detail_sauvegarde := ""
	var ignorer_les_sauvegardes := bool(contexte_armee.get("ignorer_sauvegardes", false))
	# En mode armée, la sauvegarde du PAQUET a déjà été jouée (une par cible pour une zone, une par
	# lanceur pour un statut) : `sauvegarde_imposee` la rejoue sans dé (0 = rate, 1 = réussit).
	var sauvegarde_imposee := int(contexte_armee.get("sauvegarde_imposee", -1))
	if autorise_sauvegarde and regles != null and not ignorer_les_sauvegardes:
		var resiste := false
		if sauvegarde_imposee >= 0:
			resiste = sauvegarde_imposee == 1
		else:
			var pour_le_jet := _effet_pour_la_sauvegarde(effet, type_d20, ability_d100)
			# La difficulté, dans l'ordre du SPÉCIFIQUE au GÉNÉRAL : une difficulté ÉCRITE sur l'EFFET
			# (`dd_fixe`) l'emporte sur tout ; sinon une CAPACITÉ lancée par quelqu'un la calcule (« base du
			# catalogue + niveau d'emplacement + modificateur de la caractéristique du lanceur + bonus de son
			# DD + croissance de niveau » — `EffetCapacite.get_dd`, la SEULE formule du jeu) ; sinon la SOURCE
			# annonce la sienne (`dd_sauvegarde` — un placeable, un autel, un piège qui prend le DD par défaut
			# d'un effet sans lanceur).
			var dd := dd_sauvegarde
			if effet.dd_fixe > 0:
				dd = effet.dd_fixe
			elif capacite != null and lanceur != null:
				dd = effet.get_dd(lanceur, capacite.niveau_slot, capacite)
			var details_sauvegarde: Dictionary = regles.details_jet_de_sauvegarde(
				membre, pour_le_jet, dd, capacite, lanceur)
			detail_sauvegarde = JournalDeCombat.detail_de_la_sauvegarde(details_sauvegarde)
			# Le verdict, et la porte de secours : un système qui ne DÉTAILLE pas ses sauvegardes est jugé par SA
			# fonction (`jet_de_sauvegarde_d_effet`), exactement comme avant — le d100 a la sienne (1d100 +
			# Fix(caractéristique / 4) contre le seuil de l'effet), que la base de `details_jet_de_sauvegarde`
			# n'annonce pas. Le d20, lui, a déjà tout mesuré d'un seul dé : il n'est pas rejoué ici.
			resiste = bool(details_sauvegarde.get("reussi", false))
			if not bool(details_sauvegarde.get("a_sauvegarde", false)):
				resiste = regles.jet_de_sauvegarde_d_effet(membre, pour_le_jet, dd)
		if resiste:
			# Elle a RÉSISTÉ : c'est le fait que l'appelant attend (voir `verdict` dans la signature).
			verdict["resiste"] = true
			match effet.si_reussite:
				GameConstants.EffetSauvegarde.ANNULE:
					# Le jet se dit en clair — son nom, son dé, son total et son DD : une sauvegarde n'est
					# pas une esquive, c'est la Vigueur, le Réflexe ou la Volonté qui encaisse.
					logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_ANNULE") % [
						_le_nom(membre, les_heros),
						" (%s)" % detail_sauvegarde if not detail_sauvegarde.is_empty() else "",
					])
					return logs
				GameConstants.EffetSauvegarde.DEMI_DEGATS:
					demi = true
				_:
					pass

	# 2. CE QU'IL FAIT. BOOST, CURSE et DISPEL se posent COMME DES ÉTATS (voir plus bas) : c'est ce que font
	#    le combat, un autel ou une statue. SEUL WEAPON_DAMAGE reste dehors : il frappe à un pourcentage des
	#    dégâts d'une ARME, et une dalle n'en a pas.
	# La VALEUR DE L'EFFET est celle d'un LANCEUR quand il y en a un — sa croissance de niveau, son
	# emplacement dépensé et la caractéristique que l'effet nomme (voir `FicheEntite.valeur_d_un_effet`, le
	# même chemin que combat.gd). Sans lanceur, la formule du catalogue est lue telle quelle.
	var formule := effet.formule_effective(0, 0, niveau_effectif)
	var valeur := 0
	# Un effet qui ne fait que POSER UN ÉTAT (`Effect.STATUT`) ne calcule rien : sa formule n'est lue par
	# personne (l'état porte sa force, voir `FicheEntite._effet_par_tour`), et tirer ses dés pour rien
	# DÉCALERAIT la suite des tirages de tout le combat.
	if effet.type != GameConstants.Effect.STATUT:
		if lanceur != null:
			# Les deux portes : le niveau de lanceur (bonus compris) et les paliers d'emplacement gonflés
			# par le « slot scaling bonus ». Le `slots_en_plus` BRUT reste, juste en dessous, pour ce qui
			# parle de l'emplacement PAYÉ (la marque, le seuil automatique de la levée).
			var paliers := lanceur.slots_de_scaling(slots_en_plus)
			valeur = maxi(0, lanceur.valeur_d_un_effet(effet, niveau_du_lanceur, paliers, niveau_effectif))
			# La formule MONTRÉE dans le journal (les phrases ci-dessous) doit être celle qui a servi, sinon
			# un sort lancé dans un emplacement supérieur s'annoncerait avec sa formule de base.
			formule = effet.formule_effective(niveau_du_lanceur, paliers, niveau_effectif)
		else:
			valeur = maxi(0, DiceUtils.get_value(formule))
	# Le combat d'armée peut demander la VALEUR TIRÉE d'un effet (zone de paquet : un seul tirage
	# par lancer, partagé entre les créatures de la cible avec leur sauvegarde propre).
	var sur_valeur: Callable = contexte_armee.get("sur_valeur_effet", Callable())
	if sur_valeur.is_valid():
		sur_valeur.call(effet, valeur)
	# LA FATIGUE est un COMPTEUR, pas une réserve : elle se lit et s'écrit par sa seule porte
	# (`FicheEntite.ajouter_fatigue`, qui pose le palier atteint). Un DAMAGE l'AUGMENTE (moitié si la
	# cible a réussi sa sauvegarde), un HEAL la fait redescendre — voir `EffectTarget.FATIGUE`. Un
	# système qui l'ignore (le d100) ne bouge rien et ne dit rien.
	if effet.cible_stat == GameConstants.EffectTarget.FATIGUE and (
			effet.type == GameConstants.Effect.DAMAGE or effet.type == GameConstants.Effect.HEAL):
		if Fatigue.est_geree():
			var montant := 0
			if effet.type == GameConstants.Effect.DAMAGE:
				montant = int(float(valeur) / 2.0) if demi else valeur
			else:
				montant = -valeur
			var avant_fatigue := membre.fatigue
			membre.ajouter_fatigue(float(montant))
			var variation := membre.fatigue - avant_fatigue
			if montant >= 0:
				if variation > 0.0:
					logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_GAGNE_FATIGUE") % [
						_le_nom(membre, les_heros), roundi(variation), formule])
				else:
					logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_DEJA_BOUT") % _le_nom(membre, les_heros))
			elif variation < 0.0:
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_RECUPERE_FATIGUE") % [
					_le_nom(membre, les_heros), roundi(-variation)])
			else:
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_FATIGUE_RECUPERER") % _le_nom(membre, les_heros))
		# Les états portés par cet effet tombent quand même (voir étape 3 plus bas, qu'on court-circuite).
		logs.append_array(_poser_l_etat_de_l_effet(
			effet, membre, nom_source, niveau_effectif, les_heros, verdict, lanceur,
			niveau_du_lanceur, niveau_du_slot, niveau_du_sort))
		return logs
	match effet.type:
		GameConstants.Effect.WEAPON_DAMAGE:
			# Un coup à N % des dégâts d'arme (le « coup brutal » à 300 %) : la base est l'ARME DE CELUI QUI
			# FRAPPE, le pourcentage vient de l'effet, et la cible subie vise les PV — la règle de combat.gd.
			# Elle exige un LANCEUR : sans lui (un piège, un autel), il n'y a pas d'arme, donc rien à faire.
			if lanceur != null and regles != null:
				var arme: Dictionary = lanceur.attaquer_avec_arme()
				var pourcentage: int = effet.pourcentage_de_degats_d_arme()
				var part := 0.5 if demi else 1.0
				var degats_arme := floori(float(int(arme.degats)) * float(pourcentage) / 100.0 * part)
				# L'ÉLÉMENT SUIT LA SOURCE DES DÉGÂTS : des dégâts pris à l'arme portent l'élément de l'arme.
				var element_arme: GameConstants.TypeDegats = arme.type as GameConstants.TypeDegats
				# La CATÉGORIE de l'ARME descend avec les dégâts : un coup d'arme n'a pas de capacité, c'est
				# donc l'ARME qui se prononce — elle traverse une protection d'un type inférieur au sien
				# (voir `GameConstants.rarete_perce`). Sa MATIÈRE descend aussi, par la même porte : `arme.rarete`
				# et `arme.matiere` viennent d'`attaquer_avec_arme`.
				var defenses_arme := regles.resoudre_defenses(
					degats_arme, element_arme, membre, arme.rarete, arme.matiere)
				var repartiteur_arme: Callable = contexte_armee.get("repartiteur_degats", Callable())
				if defenses_arme.degats > 0:
					if repartiteur_arme.is_valid():
						verdict["degats_appliques"] = maxi(0, int(repartiteur_arme.call(membre, defenses_arme.degats)))
					else:
						membre.subir_degats(defenses_arme.degats)
					logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_SUBIT_DEGATS") % [_le_nom(membre, les_heros), defenses_arme.degats, formule])
				if defenses_arme.soins > 0:
					membre.rendre_pv(defenses_arme.soins)
					logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_ABSORBE_PV") % [_le_nom(membre, les_heros), defenses_arme.soins])

		GameConstants.Effect.DAMAGE:
			var brut := int(float(valeur) / 2.0) if demi else valeur
			# Bonus aux dégâts du lanceur (d20), quand il y en a un : le MÊME que celui de son arme (voir
			# combat.gd, « quelle que soit la méthode »). Il ne s'applique qu'aux POINTS DE VIE : vider une
			# réserve de mana n'est pas blesser.
			if effet.cible_stat == GameConstants.EffectTarget.HP and lanceur != null:
				# La cible est transmise : les bonus d'objet « contre un type d'entité »
				# (`FicheItem.bonus_degats_contre_type`) s'ajoutent comme le `bonus_degats`, sorts compris.
				brut = lanceur.degats_augmentes(brut, membre)
			# Les dégâts ne visent pas toujours les points de vie : c'est l'effet qui déclare sa cible. Une
			# réserve (MP, SP) se retire TELLE QUELLE — une résistance physique n'a pas à réduire un
			# drainage de mana.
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
					var nom_reserve := (
						GameConstants.get_nom_reserve_magie() if sur_mp else GameConstants.get_nom_reserve_sp()
					)
					logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_PRIS") % [
						_le_nom(membre, les_heros), pris, nom_reserve, formule])
				else:
					logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_AVAIT_RIEN") % [_le_nom(membre, les_heros), formule])
			else:
				# La CATÉGORIE de la source descend avec les dégâts : celle de l'effet et, à défaut, celle de
				# la capacité qui l'a lancé (voir `EffetCapacite.categorie_de_la_source`) — c'est elle qui
				# traverse une résistance ou une immunité de catégorie inférieure, « AUCUN » (le défaut) ne
				# traversant rien. La MATIÈRE de la capacité descend aussi (`FicheCapacite.matiere`, le trait
				# d'une créature qui frappe « comme une arme d'adamantine ») ; un sort sans matière, un piège
				# ou un autel n'en annoncent aucune. La règle vit dans `degats_finaux_sur_les_pv`, partagée
				# avec la zone de paquet du mode armée : un seul calcul, jamais deux.
				var defenses_pv := degats_finaux_sur_les_pv(
					effet, membre, regles, lanceur, capacite, valeur, demi)
				var degats_finaux := int(defenses_pv.get("degats", 0))
				var soins_finaux := int(defenses_pv.get("soins", 0))
				if degats_finaux > 0:
					var repartiteur: Callable = contexte_armee.get("repartiteur_degats", Callable())
					if repartiteur.is_valid():
						verdict["degats_appliques"] = maxi(0, int(repartiteur.call(membre, degats_finaux)))
					else:
						membre.subir_degats(degats_finaux)
					logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_DEGATS_FINAUX") % [
						_le_nom(membre, les_heros), degats_finaux, formule,
						Traduction.texte("COMBAT_EFFET_EFFET_TEXT_AMORTIS_SA") if demi else "",
						# Et le jet qui l'a amorti, avec ses nombres : le détail dit POURQUOI.
						" (%s)" % detail_sauvegarde if demi and not detail_sauvegarde.is_empty() else "",
					])
				else:
					logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_SUBIT_AUCUN") % [_le_nom(membre, les_heros), formule])
				if soins_finaux > 0:
					membre.rendre_pv(soins_finaux)
					logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_ABSORBE_PV") % [_le_nom(membre, les_heros), soins_finaux])

		GameConstants.Effect.HEAL:
			# Les PV temporaires sont un EMPRUNT : ils ne remplissent pas la réserve, ils la DÉPASSENT, et
			# l'échéance reprend le montant (voir `FicheEntite.ajouter_pv_temporaires`, qui écrit elle-même
			# sa phrase et refuse de reprendre plus que l'emprunt). Sans cette branche, un effet de PV
			# temporaires soignait les PV ordinaires — la règle de combat.gd est la même : même cible, même
			# appel, même phrase.
			if effet.cible_stat == GameConstants.EffectTarget.PV_TEMPORAIRES:
				var emprunt := membre.ajouter_pv_temporaires(valeur, nom_source, effet.duree_tours)
				if not emprunt.is_empty():
					logs.append("  %s" % emprunt)
			elif (
				effet.cible_stat == GameConstants.EffectTarget.MP
				or effet.cible_stat == GameConstants.EffectTarget.SP
			):
				# Un soin vise sa RÉSERVE, comme les dégâts : un effet qui nomme MP ou SP remplit CETTE
				# réserve — pendant exact de la branche DAMAGE. Sans elle, la moitié qui rend d'un drain de
				# mana soignait les POINTS DE VIE du lanceur. Le camp lit déjà les mêmes maximums
				# (`get_mp_max_totale`, `get_sp_max_totale`, voir
				# `FicheEntite.appliquer_effet_hors_combat`).
				var sur_mp := effet.cible_stat == GameConstants.EffectTarget.MP
				var reserve: int = membre.mp_actuels if sur_mp else membre.sp_actuels
				var plafond: int = membre.get_mp_max_totale() if sur_mp else membre.get_sp_max_totale()
				var rendu: int = mini(maxi(0, valeur), maxi(0, plafond - reserve))
				if sur_mp:
					membre.mp_actuels += rendu
				else:
					membre.sp_actuels += rendu
				if rendu > 0:
					logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_RENDU") % [
						_le_nom(membre, les_heros), rendu,
						GameConstants.get_nom_reserve_magie() if sur_mp else GameConstants.get_nom_reserve_sp(),
					])
			else:
				var rendus := membre.rendre_pv(valeur)
				if rendus > 0:
					logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_RENDUS") % [_le_nom(membre, les_heros), rendus])

		GameConstants.Effect.EXECUTION:
			# La mort subite du classeur : la cible tombe à 0 PV, sans résistance ni absorption.
			membre.subir_degats(membre.pv_actuels)
			logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_EXECUTION") % _le_nom(membre, les_heros))

		GameConstants.Effect.BOOST:
			# Un renfort se pose comme un état — un autel qui bénit, une statue : c'est ce que fait le combat
			# (voir combat.gd, Effect.BOOST). Sa durée suit la doctrine (voir
			# `FicheEntite.horloges_d_une_duree`), au même point de pose qu'au camp
			# (`poser_un_effet_durable`) : INSTANT ne tient rien, donc sans durée chiffrée il n'y a pas
			# d'état à poser ni rien à annoncer — un don passif, lui, compte déjà dans le total.
			var nom_pose := nom_source if not nom_source.is_empty() else "Renfort"
			var horloges := FicheEntite.horloges_d_une_duree(effet.duree_type, effet.duree_tours)
			if int(horloges.tours) != 0 or float(horloges.heures) > 0.0:
				membre.poser_un_effet_durable(nom_pose, effet, valeur, niveau_effectif, false,
						niveau_du_lanceur, niveau_du_slot, niveau_du_sort)
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_BENEFICIE") % [
					_le_nom(membre, les_heros), nom_pose, GameConstants.formater_modificateur(valeur)])

		GameConstants.Effect.CURSE:
			# Une malédiction aussi (une statue, un autel, une dalle maudite). La valeur s'écrit NÉGATIVE
			# dans le journal : le catalogue la donne en positif, et c'est bien ce qu'elle RETIRE — même
			# règle que le combat. Même doctrine que le renfort : c'est `poser_un_effet_durable` qui traduit
			# la durée, et INSTANT ne tient rien.
			var nom_pose := nom_source if not nom_source.is_empty() else Traduction.texte("COMBAT_EFFET_EFFET_TEXT_CURSE")
			var horloges := FicheEntite.horloges_d_une_duree(effet.duree_type, effet.duree_tours)
			if int(horloges.tours) != 0 or float(horloges.heures) > 0.0:
				var mort := membre.poser_un_effet_durable(nom_pose, effet, valeur, niveau_effectif, false,
						niveau_du_lanceur, niveau_du_slot, niveau_du_sort)
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_SUBIT") % [
					_le_nom(membre, les_heros), nom_pose, GameConstants.formater_modificateur(-absi(valeur))])
				if not mort.is_empty():
					logs.append("  " + mort)

		GameConstants.Effect.IMMUNITE_TYPE_DEGATS, GameConstants.Effect.IMMUNITE_STATUTS, \
		GameConstants.Effect.IMMUNITE_CAPACITE, GameConstants.Effect.IMMUNITE_SORT_NIVEAU, \
		GameConstants.Effect.IMMUNITE_TYPES, GameConstants.Effect.PROTECTION_MAGIQUE:
			# Une immunité se pose comme un renfort : c'est une protection qui DURE, et la doctrine des durées
			# lui donne la sienne (voir `FicheEntite.horloges_d_une_duree`) — un PERMANENT tient jusqu'à une
			# délivrance, un ROUNDS se compte en tours puis en minutes d'horloge.
			# Sa valeur ne sert qu'à IMMUNITE_SORT_NIVEAU, où elle dit le niveau : rien n'est tiré.
			# Comme tout renfort, elle a besoin d'une durée (en INSTANT elle ne tient rien). Une immunité qui
			# ne se lance pas — un don, une race — est une capacité PASSIVE, lue en permanence sans rien poser
			# (voir `FicheEntite._les_effets_qui_me_protegent`).
			var nom_pose := nom_source if not nom_source.is_empty() else "Protection"
			# La PROTECTION ANTI-MAGIE, elle, a une VALEUR, et c'est sa formule : le nombre de « niveaux de
			# sorts » qu'elle peut supporter (la « valeur totale »). Ce montant part dans l'entrée de l'état,
			# et c'est de là que la protection se dépense (`FicheEntite.protection_magique_contre` lit
			# `etat["valeur"]`). Les quatre IMMUNITÉS passent 0 : leur formule ne dit pas un montant mais le
			# NIVEAU visé (IMMUNITE_SORT_NIVEAU), et rien n'est tiré pour elles.
			var reserve: int = valeur if effet.type == GameConstants.Effect.PROTECTION_MAGIQUE else 0
			membre.poser_un_effet_durable(nom_pose, effet, reserve, niveau_effectif, false,
					niveau_du_lanceur, niveau_du_slot, niveau_du_sort)
			if effet.type == GameConstants.Effect.PROTECTION_MAGIQUE:
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_PROTECTION_MAGIQUE") % [
					_le_nom(membre, les_heros), nom_pose, reserve])
			else:
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_PROTEGE") % [_le_nom(membre, les_heros), nom_pose])

		GameConstants.Effect.DISPEL:
			# Une levée de placeable (un autel qui purifie) suit la même règle : c'est l'EFFET qui annonce ce
			# qu'il sait prendre (voir `FicheEntite.dissiper_les_etats`), et `methode_dispel` sépare les deux
			# éditions — son défaut (AUCUNE) ne jette aucun dé.
			# Une levée EST un lancement : elle passe les deux marques de ce lancement (niveau du lanceur en
			# édition 3, emplacement dépensé en édition 5, modificateur de caractéristique). Sans lanceur —
			# un autel qui purifie — c'est 0 et -1, comme pour les états qu'il pose. Elle passe aussi les
			# états qu'elle nomme (pendant d20 de `FicheCapacite.statut_leve`) ; VIDE, elle ne change rien.
			var refus: Array[String] = []
			var levees := membre.dissiper_les_etats(effet.categories_dispel, effet.methode_dispel,
					niveau_du_lanceur, niveau_du_slot,
					lanceur.bonus_de_levee(effet.methode_dispel) if lanceur != null else 0,
					effet.statuts_leves, refus)
			if levees > 0:
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_LEVEES") % [_le_nom(membre, les_heros), levees])
			# Ce qui a résisté se dit aussi : sans cela, un état qui reste n'aurait aucune explication.
			for ligne in refus:
				logs.append("  " + ligne)

		GameConstants.Effect.CURE_STATUT:
			# La levée qui ne prend que ce qu'elle nomme (voir `GameConstants.Effect`) : c'est la forme que la
			# FICHE d'une capacité portait depuis toujours. La RÈGLE n'est pas ici : `etats_a_lever` rend les
			# états de la cible que CET effet lève, dans leur ordre. Aucun dé n'est tiré et aucune méthode n'est
			# lue : une levée qui se joue appartient au Dispel (`methode_dispel`).
			var etats_gueris := effet.etats_a_lever(membre.get_statuts_actifs())
			for statut_gueri in etats_gueris:
				membre.retirer_statut(statut_gueri)
			if not etats_gueris.is_empty():
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_LEVEES") % [
					_le_nom(membre, les_heros), etats_gueris.size()])

		GameConstants.Effect.OBJET:
			# Un objet se donne : c'est ici que se tient la SEULE règle de ce que « gagner un objet » veut dire
			# (trésor de case, autel, événement de route, sort).
			# Il va DANS LE SAC, jamais équipé : ce qu'on en fait ensuite appartient au joueur.
			# Une COPIE, pas la ressource du catalogue (`creer_copie`) : deux parties qui trouvent le même
			# trésor doivent avoir deux objets.
			# Quand il n'y a pas la place, on le dit : l'objet reste où il est. L'écran, lui, a pu demander
			# AVANT (voir `CombatTactique._faire_de_la_place_pour`).
			var objet_donne: FicheItem = effet.objet
			if objet_donne == null:
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_TROUVE_RIEN") % [_le_nom(membre, les_heros), nom_source])
			elif not Charge.peut_recevoir(membre, objet_donne):
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_PEUT_EMPORTER") % [
					_le_nom(membre, les_heros), objet_donne.get_nom_affiche()])
			else:
				var copie: FicheItem = objet_donne.creer_copie()
				membre.recevoir_item(copie)
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_TROUVE") % [_le_nom(membre, les_heros), copie.get_nom_affiche()])

		GameConstants.Effect.OBJET_RETIRE:
			# Le pendant : un objet s'en va. C'est bien SON objet, pas une copie — celui du sac est retiré tel
			# quel (voir `FicheEntite.retirer_item`).
			# On le cherche par identité OU par IDENTIFIANT : la fiche du catalogue et la copie d'un sac sont
			# DEUX objets en mémoire (même convention que `EffetCapacite.types_capacites`).
			# Un objet ÉQUIPÉ n'est pas dans le sac : on ne le prend pas.
			var objet_vise: FicheItem = effet.objet
			if objet_vise == null:
				logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_RIEN_PERDRE") % [_le_nom(membre, les_heros), nom_source])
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
					logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_SAC") % [
						_le_nom(membre, les_heros), objet_vise.get_nom_affiche()])
				elif membre.retirer_item(dans_le_sac):
					logs.append(Traduction.texte("COMBAT_EFFET_EFFET_TEXT_PERD") % [_le_nom(membre, les_heros), dans_le_sac.get_nom_affiche()])

	# 3. LES ÉTATS QUE CET EFFET POSE LUI-MÊME (voir `EffetCapacite.les_etats_infliges`) : c'est LÀ que
	#    plusieurs états peuvent tomber sur le même coup, chacun avec ses chances et sa sauvegarde. Après la
	#    valeur de l'effet, jamais avant, et jamais sur un mort.
	logs.append_array(_poser_l_etat_de_l_effet(
		effet, membre, nom_source, niveau_effectif, les_heros, verdict, lanceur,
		niveau_du_lanceur, niveau_du_slot, niveau_du_sort))
	return logs


## L'état que la source inflige, si elle en déclare un. Sa SOURCE (ce qui le fait durer) est le PREMIER
## effet : c'est lui qui porte la durée, la sauvegarde et la force de ce que l'état fait à chaque tour.
##
## `niveau` est le NIVEAU D'EFFET demandé par la source (voir `EffetCapacite.formule_effective`) : il part
## avec l'état et multiplie ses effets de base — un piège à dards « niveau 3 » empoisonne trois fois plus.
##
## C'est l'état annoncé À CÔTÉ des effets — le `statut` d'un piège, d'un autel, d'un événement, ou le groupe
## d100 d'un pouvoir du classeur. Un effet porte les siens (`EffetCapacite.statuts_infliges`), posés par
## `_poser_l_etat_de_l_effet` ; cette fonction n'est appelée que si aucun effet de la liste ne le porte
## (voir `etats_portes_par_les_effets`).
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
		logs.append(Traduction.texte("COMBAT_EFFET_ETAT_TEXT") % [nom_source, identifiant])
		return logs
	var source: EffetCapacite = null
	for effet in effets:
		if effet != null:
			source = effet
			break
	# La durée que le pouvoir annonce, paliers de niveau compris : c'est ICI que « un round par niveau »
	# s'écrit. On passe -1 (« je ne dis rien ») dès que l'effet ne déclare aucun palier, ou que sa durée est
	# INSTANT ou PERMANENT — `appliquer_statut` garde alors sa règle d'avant (la durée de l'état ou celle de
	# l'effet). Le calcul part de la durée DÉCLARÉE : l'effet d'abord, sinon l'état qu'il pose.
	#
	# Le niveau qui compte est celui du LANCEUR, pas le niveau d'effet (`niveau`, plus bas, est la force de
	# l'état — un drain de niveau, par exemple) : « un round par niveau » parle du SORT.
	var tours := -1
	if source != null:
		var statut_pose := Statuts.get_statut(identifiant)
		var base := source.duree_tours
		if base <= 0 and statut_pose != null:
			base = statut_pose.duree_tours
		tours = source.duree_effective(lanceur.level if lanceur != null else 0, base)
	# Les deux marques du lancement descendent jusqu'à l'état (voir `FicheEntite.ajouter_etat`) : c'est
	# l'état POSÉ qui les porte, et la sauvegarde les emporte avec lui. Le niveau du sort descend avec
	# elles : c'est lui que la levée du 5e compare à l'emplacement qu'elle dépense.
	for phrase in membre.appliquer_statut(identifiant, tours, nom_source, source, false, niveau, true,
			niveau_du_lanceur, niveau_du_slot, niveau_du_sort):
		logs.append("  " + phrase)
	return logs


## Les états qu'un effet pose lui-même (voir `EffetCapacite.les_etats_infliges`), appelés à la fin de
## l'application de CET effet — jamais avant : ses chances ont été tirées, sa sauvegarde jouée, et un effet
## annulé n'a pas atteint ce point.
##
## Deux gardes, celles du moteur tout entier : un effet RÉSISTÉ ne pose pas son état (voir `etat_refuse` dans
## `ActionsDeCombat`), et l'état ne tombe que sur un VIVANT — on n'empoisonne pas un mort.
##
## L'état passe ensuite par la porte ordinaire (`FicheEntite.appliquer_statut`, `resistible = vrai`) :
## immunité d'abord, résistance aux états ensuite, phrases au journal.
static func _poser_l_etat_de_l_effet(effet: EffetCapacite, membre: FicheEntite, nom_source: String,
		niveau: int, les_heros: Array, verdict: Dictionary, lanceur: FicheEntite = null,
		niveau_du_lanceur: int = 0, niveau_du_slot: int = -1, niveau_du_sort: int = 0) -> Array[String]:
	var logs: Array[String] = []
	if effet == null or membre == null or not membre.est_vivant():
		return logs
	# Un effet en pose autant qu'il veut : `les_etats_infliges` les rend, chacun avec ses chances. Un effet
	# sans état ne pose rien.
	if bool(verdict.get("resiste", false)):
		return logs
	# La source de l'état EST cet effet : il lui donne sa durée et, s'il se déclenche chaque tour, sa force
	# et son élément (voir `FicheEntite._effet_par_tour`).
	var porteurs: Array[EffetCapacite] = [effet]
	for identifiant in effet.les_etats_infliges():
		logs.append_array(_appliquer_l_etat(identifiant, nom_source, porteurs, membre, niveau, lanceur,
				niveau_du_lanceur, niveau_du_slot, niveau_du_sort))
	return logs


## Les états que les effets d'une liste portent eux-mêmes (voir `EffetCapacite.les_etats_infliges`).
##
## C'est ce qui empêche l'ancienne forme de poser deux fois le même état : dès qu'un effet du coup porte
## l'état, le champ `statut_inflige` de la capacité se tait. Le cas se produit pour une donnée mixte, qu'on
## ne veut ni refuser ni voir doubler.
##
## Rend les identifiants SANS DOUBLON, dans l'ordre des effets.
static func etats_portes_par_les_effets(effets: Array[EffetCapacite]) -> PackedStringArray:
	var portes := PackedStringArray()
	for effet in effets:
		if effet == null:
			continue
		# Une riposte n'est pas une pose : ses états tomberont sur L'ATTAQUANT plus tard, quand son porteur
		# sera frappé — elle ne compte donc pas parmi les états que la SOURCE pose sur sa cible (voir le
		# « pas de double pose »).
		if effet.type == GameConstants.Effect.RIPOSTE:
			continue
		# Et ils peuvent être plusieurs par effet : la porte de la fiche réunit l'ancien champ singulier et la
		# liste neuve (`EffetCapacite.statuts_infliges`), et l'ancienne forme se tait pour CHACUN des états.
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


## Le nom d'une créature dans le journal — coloré quand l'appelant a dit qui sont les héros, et NU sinon.
##
## Le module n'a pas besoin de savoir qui est un héros : il a besoin qu'on le lui DISE, et c'est `les_heros`, la
## liste que l'appelant fournit.
##
## « NU » est le défaut, et c'est voulu : un piège, un autel ou une statue qui ne dit rien garde exactement le
## texte qu'il écrivait avant — les couleurs ne s'ajoutent que sur demande.
static func _le_nom(entite: FicheEntite, les_heros: Array) -> String:
	if entite == null:
		return Traduction.texte("COMMON_QUELQU_UN_TEXT")
	if les_heros.is_empty():
		return entite.nom
	return GameConstants.colorer_un_nom(entite.nom, les_heros.has(entite))
