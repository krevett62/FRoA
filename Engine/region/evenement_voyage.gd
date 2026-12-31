@tool
class_name EvenementVoyage
extends Resource

## Ce qui peut arriver sur la route : une rencontre heureuse, une mauvaise surprise, un combat, un objet
## trouvé — ou, sur une route calme, une épreuve de compétence qui rapporte une ressource (voir le groupe
## « Route calme »). Donnée pure : le moteur des voyages (`Voyage`) sait seul l'appliquer.
##
## DEUX SORTES, RANGÉES PAR DOSSIER (voir `EvenementsVoyage`) :
##   • `Major/` — les événements AUTOMATIQUES que les régions déclarent : leurs `effets`, leur or, leurs
##     objets, leur rencontre s'appliquent dès qu'ils surviennent ;
##   • `Minor/` — les événements de « route calme » : `competences` + `dd` disent l'épreuve à tenter, et
##     `gain` ce que la réussite rapporte. Ils sont tirés par `Voyage.tirer_evenement_de_route_calme`.
## Une même fiche porte les deux vocabulaires ; une fiche d'un dossier n'utilise que le sien.
##
## Les EFFETS réutilisent `EffetCapacite` et sont appliqués PAR `ApplicationEffets`, comme ceux d'un piège
## ou d'un placeable : sauvegarde de CHAQUE effet (`si_reussite`), dégâts mitigés par la résistance de la
## cible, et l'état que l'effet porte (`statuts_infliges`, avec son niveau `niveau_effet`). Un nouvel effet
## utilisable en combat l'est donc aussi en voyage, sans rien coder. Le reste (l'or, les objets, le combat)
## est déclaré ici, en quelques champs.
##
## EN d100, une fiche qui porte une `capacite_d100` (voir le groupe « Effets sur la troupe ») résout cette
## CAPACITÉ DU CLASSEUR comme un pouvoir, à la manière de `FichePiege.capacite_d100` : ses `effets` sont alors
## laissés de côté. En d20, la capacité est ignorée et ce sont les `effets` qui parlent.
##
## La fréquence se règle par `poids`, comme les tables de rencontres du donjon.

## Menus calculés depuis les catalogues : cette fiche est `@tool` pour que l'inspecteur construise son
## instance et appelle cette fonction — sans quoi les champs resteraient des cases de texte où une faute de
## frappe ne se verrait qu'en jeu (voir `MenusDeLInspecteur`).
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"competences", "test_competence":
			MenusDeLInspecteur.completer_le_menu(propriete, Competences.get_ids())

@export_group("Identité")
## L'identifiant de l'événement (le slug).
@export var id: String = ""
## Le nom de l'événement, tel qu'un journal ou une infobulle peut le montrer — le récit que le joueur lit, lui, est `texte`.
@export var nom: String = ""
## Ce que le joueur lit quand l'événement survient
@export_multiline var texte: String = ""
## Fréquence relative dans la table de la région : 10 est deux fois plus fréquent que 5, et un poids de 0
## met l'événement en réserve (jamais tiré, sans le supprimer de la fiche).
## ⚠️ Ce n'est PAS un pourcentage : rien ne le plafonne à 100. Le tirage SOMME les poids (`Voyage.tirer_evenement`) :
## un poids de 500 pèse simplement cinq fois plus qu'un poids de 100, et un très grand poids fait sortir
## l'événement presque à tous les coups. Un poids négatif compte pour 0.
@export var poids: int = 10

@export_group("Route calme (épreuve)")
## Les compétences que l'épreuve accepte (« survie », « medecine », « connaissances »… : voir
## `GameConstants.COMPETENCES`). VIDE = événement automatique (dossier `Major/`) : c'est l'autre vocabulaire
## qui parle (`effets`, `or_gain`, `objet_gagne`, `rencontre`). Pour un événement de `Minor/`, le groupe
## envoie son MEILLEUR sur chacune, et c'est le meilleur qui tente, une seule fois.
@export var competences: Array[String] = []
## La difficulté à ÉGALER OU DÉPASSER (voir `ReglesCombat.resoudre_competence`). 0 = aucune difficulté
## imposée, mais il faut toujours une compétence non vide pour tenter.
@export_range(0, 999) var dd: int = 0
## EN d100 : la chance de base (%) du test et la difficulté qui la réduit.
## Formule : seuil = clamp(cible_d100 + compétence totale − difficulté_d100, 5, 95) (voir ReglesD100).
@export var cible_d100: int = 60
## La difficulté d100 retirée au seuil (0 = aucune). Voir `cible_d100`.
@export var difficulte_d100: int = 0
## Ce que la RÉUSSITE rapporte, au vocabulaire des gains de la route (voir `Voyage.appliquer_un_gain`) :
##   {"ressource": "camp", "formule": "1d3"}       → la réserve de la partie
##   {"objet": "potion_of_healing", "formule": "1"} → un objet du catalogue, PAR IDENTIFIANT
##   {"or": "2d6"}                                  → la bourse
## La formule suit DiceUtils (« 1 », « 1d3 », « 1d3+2 ») ; sans gain, l'événement est une saynète sans gain.
@export var gain: Dictionary = {}

@export_group("Épreuve (test)")
## L'ÉPREUVE QUE L'ÉVÉNEMENT FAIT PASSER — comme un lieu (voir FicheSite.a_un_test), mais ici l'événement
## lui-même se résout par son test : `resultat_reussite` ou `resultat_echec` s'applique selon le jet. Les
## champs de résultats de l'événement (`effets`, `or_gain`, `or_perte`, `objet_gagne`, `fiche_tresor`,
## `perte_objet`, `rencontre`) sont alors REMPLACÉS par ceux de l'issue choisie ; `nom`, `texte` et `musique`
## restent ceux de l'événement.
##
## ⚠️ La difficulté à 0 (ou la chance d100 à 0) veut dire AUCUNE ÉPREUVE : l'événement s'applique
## directement, comme avant. Ce groupe vaut pour les événements appliqués par `Voyage.appliquer_evenement`
## (majeurs, portes de région, événements d'un lieu, d'une quête) ; la « Route calme » garde son vocabulaire
## (`competences`, `dd`, `gain`).
## La compétence testée (voir `Competences`). Vide : c'est `test_caracteristique` qui décide.
@export var test_competence: String = ""
## La caractéristique testée quand `test_competence` est vide. NONE = aucune épreuve.
@export var test_caracteristique: GameConstants.Abilities = GameConstants.Abilities.NONE
## EN d20 : la difficulté (DD) à ÉGALER OU DÉPASSER. 0 = aucune épreuve.
@export_range(0, 999) var test_difficulte: int = 0
## EN d100 : la chance de base (%) du test et la difficulté qui la réduit.
## Formule : seuil = clamp(cible_d100 + compétence totale − difficulté_d100, 5, 95) (voir ReglesD100).
## 0 = aucune épreuve en d100 (le DD d20 est alors ignoré).
@export var test_cible_d100: int = 60
## EN d100 : la difficulté retirée au seuil (0 = aucune). Voir `test_cible_d100`.
@export var test_difficulte_d100: int = 0
## QUI est éprouvé (voir `GameConstants.CiblageEvenement`) : l'ÉQUIPE (toute la troupe vivante ; le test est
## tenté par son meilleur et l'issue s'applique à toute la troupe), ou UN membre vivant AU HASARD à poids
## égal (non pondéré : c'est lui qui tente et lui seul qui reçoit l'issue).
@export var test_cible: GameConstants.CiblageEvenement = GameConstants.CiblageEvenement.EQUIPE
## Ce qui arrive si le test RÉUSSIT : un événement ordinaire (mêmes groupes : effets, or, objets, trésor,
## combat…). Vide : la réussite ne fait rien de plus que le jet raconté.
@export var resultat_reussite: EvenementVoyage = null
## Ce qui arrive si le test ÉCHOUE : un événement ordinaire, appliqué à la cible de l'épreuve (la troupe, ou
## le seul membre tiré au sort). Vide : l'échec ne fait rien de plus que le jet raconté.
@export var resultat_echec: EvenementVoyage = null

@export_group("Effets sur la troupe")
## Qui est touché : ALL = toute la troupe, ALLY/ENEMY = un seul membre au hasard.
@export var cible: GameConstants.Target = GameConstants.Target.ALL
## Effets appliqués aux cibles (dégâts, soins, bénédictions...). Même ressource qu'en
## combat : un effet créé pour une capacité marche ici sans rien coder de plus. Un événement qui inflige
## un ou plusieurs états les PORTE ICI, dans `EffetCapacite.statuts_infliges` (type `STATUT` pour un effet
## qui ne fait que les poser) : chacun a ses chances, sa sauvegarde et son niveau (`EffetCapacite.niveau_effet`).
@export var effets: Array[EffetCapacite] = []
## EN d100 : la CAPACITÉ DU CLASSEUR qui résout l'événement, comme un pouvoir — même porte que
## `FichePiege.capacite_d100`. Elle gère à elle seule l'attaque, la valeur et ses effets (états compris) ;
## les `effets` ci-dessus sont alors laissés de côté. Vide : l'événement retombe sur ses `effets`. En d20,
## elle est ignorée.
@export var capacite_d100: FicheCapacite = null

@export_group("Or")
## Expression de dés gagnée, ex. "2d6". Vide : rien.
@export var or_gain: String = ""
## Expression de dés perdue, ex. "1d10". Vide : rien.
@export var or_perte: String = ""

@export_group("Objets")
## Objets trouvés en chemin (une COPIE est remise, comme chez le marchand)
@export var objet_gagne: Array[FicheItem] = []
## Une TABLE DE BUTIN partagée (une `FicheTresor`, voir `Resources/Treasures`), tirée EN PLUS des
## `objet_gagne` ci-dessus : la liste fixe reste la récompense écrite d'avance, et cette fiche apporte le
## hasard — une table nommée, réutilisable par plusieurs événements, qu'on ne corrige qu'à un seul endroit.
## On n'a donc pas à figer les objets d'un événement à l'avance si l'on ne veut pas.
##
## Le tirage est celui de tout le jeu (`FicheTresor.tirer_butin` → `Butin.tirer_butin`) : l'OR du trésor
## (`or_tresor`) tombe toujours et s'ajoute au résultat (l'`or_gain` de l'événement reste à part), ses
## entrées « toujours » aussi, sa CHANCE ne concerne que ses tirages, et ses quantités (`qte`) sont
## respectées. Ses objets sont remis en COPIE, comme ceux de `objet_gagne` (voir Voyage.appliquer_evenement).
## Vide (le défaut) = aucun tirage : seuls les `objet_gagne` fixes parlent.
@export var fiche_tresor: FicheTresor = null
## Un objet est perdu : il est tiré dans le SAC d'un personnage du groupe qui subit l'événement — jamais
## dans la bourse de la guilde, jamais un objet qu'un membre porte, jamais un objet de quête
## (`droppable = false`). Voir Voyage.tirer_objet_a_perdre.
@export var perte_objet: bool = false

@export_group("Combat")
## Table de rencontres du donjon : l'écran de carte tire dedans pour lancer le combat
@export var rencontre: FicheRencontre = null
## L'embuscade de ce combat : à `true` (le défaut), la rencontre surprend comme n'importe quelle autre ; à
## `false`, elle n'y a PAS droit — l'équipe entre par la manche de planification, sans le tour gratuit des
## ennemis. Un événement écrit à la main SAIT ce qu'il raconte : c'est la même porte que le `surprise` d'une
## salle de gardien, et le combat la reçoit telle quelle (voir GameState.lancer_combat).
@export var surprise_possible: bool = true
## La FUITE de ce combat : à `true` (le défaut), le joueur peut tenter de fuir au début d'une manche ; à
## `false`, la fuite est INTERDITE (le bouton Fuir reste affiché, son clic écrit « Impossible de fuir ce
## combat ! » et la manche se résout comme une fuite ratée — voir `Combat._on_btn_fuir_pressed`).
##
## Comme `surprise_possible`, elle appartient à l'ÉVÉNEMENT et non à la fiche de rencontre (`FicheRencontre`) :
## la même table peut servir à plusieurs événements avec des réglages différents.
@export var fuite_possible: bool = true

@export_group("Audio")
## La MUSIQUE COURTE de cet événement, jouée en remplacement de la musique de la carte le temps qu'elle se joue
## (fondu sortant, puis la musique de fond revient en fondu entrant — voir `Son.musique_d_evenement`). Le flux
## est joué UNE FOIS (non bouclé). VIDE (le défaut) = la musique de la carte continue sans interruption.
@export var musique: AudioStream = null


## Le nom traduit de l'événement (clé de donnée `evenement/<id>/nom`). Le texte source du `.tres` sert de
## repli quand la fiche n'a pas encore sa ligne au catalogue.
func get_nom_affiche() -> String:
	return Traduction.texte_de(self, "nom", nom)


## Le récit traduit de l'événement (clé de donnée `evenement/<id>/texte`).
func get_texte_affiche() -> String:
	return Traduction.texte_de(self, "texte", texte)


## Cette fiche comporte-t-elle une ÉPREUVE ? Une difficulté à 0 (ou une chance d100 à 0) veut dire AUCUNE
## épreuve ; `test_competence` ou `test_caracteristique` dit seulement QUOI tester. Même règle que
## `FicheSite.a_un_test`.
func a_un_test() -> bool:
	var a_quelque_chose := (
		not test_competence.strip_edges().is_empty()
		or test_caracteristique != GameConstants.Abilities.NONE
	)
	if not a_quelque_chose:
		return false
	if GameState.systeme_de_regles == GameConstants.SystemeRegles.D20:
		return test_difficulte > 0
	# En d100, la donnée porte sa cible en % (0 = aucune épreuve) et sa difficulté d100.
	return test_cible_d100 > 0


## Le NOM de ce que l'épreuve teste, tel qu'il se lit à l'écran : « Athlétisme », « Force ». Vide quand il
## n'y a rien à tester. Les mots viennent du catalogue (`GameConstants`), comme ceux d'un lieu.
func get_nom_du_test() -> String:
	if not test_competence.strip_edges().is_empty():
		return GameConstants.get_nom_competence(test_competence)
	var nom_stat := FicheEntite.nom_stat_pour_ability(test_caracteristique)
	if nom_stat.is_empty():
		return ""
	return GameConstants.get_nom_caracteristique(nom_stat)


## Résumé lisible pour l'écran de carte : « 2d6 po », « combat », « 1 objet »...
func get_resume() -> String:
	var morceaux := PackedStringArray()
	# Une épreuve se résume par elle-même et par ses deux issues : ce sont elles qui parlent, pas les champs
	# de résultat directs (que l'épreuve remplace).
	if a_un_test():
		morceaux.append(Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_TEST") % get_nom_du_test())
		if resultat_reussite != null:
			morceaux.append(
				Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_REUSSITE") % resultat_reussite.get_resume()
			)
		if resultat_echec != null:
			morceaux.append(
				Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_ECHEC") % resultat_echec.get_resume()
			)
		return ", ".join(morceaux)
	if not or_gain.is_empty():
		morceaux.append(Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT") % or_gain)
	if not or_perte.is_empty():
		morceaux.append(Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_2") % or_perte)
	# La fiche de trésor se résume comme le reste : son or en clair, puis « objet trouvé » s'il y a des
	# entrées à donner (jamais un « objet » pour une table qui ne rend que de l'or).
	if fiche_tresor != null and Butin.or_est_declare(fiche_tresor.or_tresor):
		morceaux.append(Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT") % fiche_tresor.or_tresor)
	var le_tresor_donne_des_objets := fiche_tresor != null and (
		not fiche_tresor.get_entrees_tirables().is_empty() or not fiche_tresor.get_entrees_fixes().is_empty()
	)
	if not objet_gagne.is_empty() or le_tresor_donne_des_objets:
		morceaux.append(Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_OBJET_TROUVE"))
	if perte_objet:
		morceaux.append(Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_PERTE_OBJET"))
	if rencontre != null:
		morceaux.append(Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_COMBAT"))
	var a_un_libelle_d_effet := false
	for effet in effets:
		if effet != null:
			var libelle := _nom_effet(effet)
			if not libelle.is_empty():
				morceaux.append(libelle)
				a_un_libelle_d_effet = true
	if capacite_d100 != null and not a_un_libelle_d_effet:
		morceaux.append(capacite_d100.nom)
	if morceaux.is_empty():
		return Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_EFFET")
	return ", ".join(morceaux)


## Libellé français d'un effet, pour le résumé et l'inspecteur. La NATURE vient du TYPE
## (« blessure », « soins », « bénédiction », « malédiction ») et CE QU'ELLE TOUCHE vient de sa
## `cible_stat` : des dégâts aux PV restent une « blessure », mais des dégâts de fatigue s'annoncent
## « dégâts : fatigue », une bénédiction de CA « bénédiction : CA », une malédiction de Force
## « malédiction : Force »… Le nom de la stat est celui de tout le jeu
## (`GameConstants.get_nom_cible_effet`), jamais un mot recopié ici.
static func _nom_effet(effet: EffetCapacite) -> String:
	var blessure := Traduction.texte("VOYAGE_EVENEMENT_NOM_EFFET_TEXT_BLESSURE")
	var soins := Traduction.texte("VOYAGE_EVENEMENT_NOM_EFFET_TEXT_SOINS")
	match effet.type:
		GameConstants.Effect.DAMAGE:
			# La blessure est le cas ordinaire des PV : on ne l'alourdit pas d'un « : PV » inutile.
			# Dès que la cible est ailleurs (fatigue, mana, stamina…), le nom du type devient « dégâts »
			# — une fatigue n'est pas une blessure — et la stat est dite.
			if effet.cible_stat == GameConstants.EffectTarget.HP:
				return blessure
			var cible := _nom_de_la_cible(effet.cible_stat)
			if cible.is_empty():
				return blessure
			return "%s : %s" % [
				GameConstants.get_nom_cible_effet(GameConstants.EffectTarget.DEGATS), cible]
		GameConstants.Effect.HEAL:
			if effet.cible_stat == GameConstants.EffectTarget.HP:
				return soins
			return _avec_la_cible(soins, effet.cible_stat)
		GameConstants.Effect.BOOST:
			return _avec_la_cible(
				Traduction.texte("VOYAGE_EVENEMENT_NOM_EFFET_TEXT_BENEDICTION"), effet.cible_stat)
		GameConstants.Effect.CURSE:
			return _avec_la_cible(
				Traduction.texte("VOYAGE_EVENEMENT_NOM_EFFET_TEXT_MALEDICTION"), effet.cible_stat)
		GameConstants.Effect.STATUT:
			# Un effet qui ne fait que poser des états : ce sont EUX qu'on nomme, pas un type.
			var noms := PackedStringArray()
			for id_etat in effet.statuts_infliges:
				var nom_etat := Statuts.get_nom(id_etat) if Statuts.existe(id_etat) else str(id_etat)
				if not nom_etat.is_empty():
					noms.append(nom_etat)
			return ", ".join(noms)
		_: return Traduction.texte("VOYAGE_EVENEMENT_NOM_EFFET_TEXT_DISSIPATION")


## La stat visée par un effet, par son nom commun à tout le jeu ; vide quand l'effet ne vise aucune
## stat (AUCUN) ou que la table ne connaît pas la cible (« ? »).
static func _nom_de_la_cible(cible: GameConstants.EffectTarget) -> String:
	if cible == GameConstants.EffectTarget.AUCUN:
		return ""
	var nom := GameConstants.get_nom_cible_effet(cible)
	return "" if nom.is_empty() or nom == Traduction.texte("?") else nom


## Le nom d'un type suivi de la stat qu'il vise : « bénédiction : CA ». Sans stat, le nom du type seul.
static func _avec_la_cible(base: String, cible: GameConstants.EffectTarget) -> String:
	var nom := _nom_de_la_cible(cible)
	return base if nom.is_empty() else "%s : %s" % [base, nom]


## Un événement qui ne fait rien est sans intérêt : on peut le repérer dans l'inspecteur
func est_actif() -> bool:
	return poids > 0
