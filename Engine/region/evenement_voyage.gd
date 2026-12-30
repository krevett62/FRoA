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
## Les EFFETS réutilisent `EffetCapacite`, déjà appliqué hors combat par
## `FicheEntite.appliquer_effet_hors_combat` (soins, dégâts, bénédictions, délivrance...) : un nouvel effet
## utilisable en combat l'est donc aussi en voyage, sans rien coder. Le reste (l'or, les objets, le combat)
## est déclaré ici, en quelques champs.
##
## La fréquence se règle par `poids`, comme les tables de rencontres du donjon.

## Menus calculés depuis les catalogues : cette fiche est `@tool` pour que l'inspecteur construise son
## instance et appelle cette fonction — sans quoi les champs resteraient des cases de texte où une faute de
## frappe ne se verrait qu'en jeu (voir `MenusDeLInspecteur`).
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"statut_inflige":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())
		"competences":
			MenusDeLInspecteur.completer_le_menu(propriete, Competences.get_ids())

@export_group("Identité")
## L'identifiant de l'événement (le slug).
@export var id: String = ""
## Le nom de l'événement, tel qu'un journal ou une infobulle peut le montrer — le récit que le joueur lit, lui, est `texte`.
@export var nom: String = ""
## Ce que le joueur lit quand l'événement survient
@export_multiline var texte: String = ""
## Fréquence relative dans la table de la région : 10 est deux fois plus fréquent que 5.
## Poids 0 = l'événement ne sort jamais (pratique pour le désactiver sans le supprimer).
@export_range(0, 100) var poids: int = 10

@export_group("Route calme (épreuve)")
## Les compétences que l'épreuve accepte (« survie », « medecine », « connaissances »… : voir
## `GameConstants.COMPETENCES`). VIDE = événement automatique (dossier `Major/`) : c'est l'autre vocabulaire
## qui parle (`effets`, `or_gain`, `objet_gagne`, `rencontre`). Pour un événement de `Minor/`, le groupe
## envoie son MEILLEUR sur chacune, et c'est le meilleur qui tente, une seule fois.
@export var competences: Array[String] = []
## La difficulté à ÉGALER OU DÉPASSER (voir `ReglesCombat.resoudre_competence`). 0 = aucune difficulté
## imposée, mais il faut toujours une compétence non vide pour tenter.
@export_range(0, 999) var dd: int = 0
## Ce que la RÉUSSITE rapporte, au vocabulaire des gains de la route (voir `Voyage.appliquer_un_gain`) :
##   {"ressource": "camp", "formule": "1d3"}       → la réserve de la partie
##   {"objet": "potion_of_healing", "formule": "1"} → un objet du catalogue, PAR IDENTIFIANT
##   {"or": "2d6"}                                  → la bourse
## La formule suit DiceUtils (« 1 », « 1d3 », « 1d3+2 ») ; sans gain, l'événement est une saynète sans gain.
@export var gain: Dictionary = {}

@export_group("Effets sur la troupe")
## Qui est touché : ALL = toute la troupe, ALLY/ENEMY = un seul membre au hasard.
@export var cible: GameConstants.Target = GameConstants.Target.ALL
## Effets appliqués aux cibles (dégâts, soins, bénédictions...). Même ressource qu'en
## combat : un effet créé pour une capacité marche ici sans rien coder de plus.
@export var effets: Array[EffetCapacite] = []
## État infligé aux cibles (identifiant du catalogue Statuts) : des guêpes empoisonnent, une chute fait
## saigner. Même vocabulaire que FicheItem.statut_inflige et que les états qu'un effet de capacité pose. Il
## se CHOISIT dans la liste du catalogue, que cette fiche demande à `Statuts.get_ids_des_fichiers()` dans
## son `_validate_property` (voir `MenusDeLInspecteur`).
@export var statut_inflige: String = ""
## Niveau d'effet de cet état (voir EffetCapacite.formule_effective) : une nuée de guêpes plus nombreuse
## empoisonne plus fort, avec le même état du catalogue. 0 = aucun niveau.
@export var niveau_effet: int = 0

@export_group("Or")
## Expression de dés gagnée, ex. "2d6". Vide : rien.
@export var or_gain: String = ""
## Expression de dés perdue, ex. "1d10". Vide : rien.
@export var or_perte: String = ""

@export_group("Objets")
## Objets trouvés en chemin (une COPIE est remise, comme chez le marchand)
@export var objet_gagne: Array[FicheItem] = []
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


## Résumé lisible pour l'écran de carte : « 2d6 po », « combat », « 1 objet »...
func get_resume() -> String:
	var morceaux := PackedStringArray()
	if not or_gain.is_empty():
		morceaux.append(Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT") % or_gain)
	if not or_perte.is_empty():
		morceaux.append(Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_2") % or_perte)
	if not objet_gagne.is_empty():
		morceaux.append(Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_OBJET_TROUVE"))
	if perte_objet:
		morceaux.append(Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_PERTE_OBJET"))
	if rencontre != null:
		morceaux.append(Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_COMBAT"))
	for effet in effets:
		if effet != null:
			morceaux.append(_nom_effet(effet.type))
	if not statut_inflige.is_empty():
		var nom_etat := Statuts.get_nom(statut_inflige) if Statuts.existe(statut_inflige) else statut_inflige
		morceaux.append(Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_ETAT") % nom_etat)
	if morceaux.is_empty():
		return Traduction.texte("VOYAGE_EVENEMENT_RESUME_TEXT_EFFET")
	return ", ".join(morceaux)


## Libellé français d'un effet, pour le résumé et l'inspecteur
static func _nom_effet(type: GameConstants.Effect) -> String:
	match type:
		GameConstants.Effect.DAMAGE: return Traduction.texte("VOYAGE_EVENEMENT_NOM_EFFET_TEXT_BLESSURE")
		GameConstants.Effect.HEAL: return Traduction.texte("VOYAGE_EVENEMENT_NOM_EFFET_TEXT_SOINS")
		GameConstants.Effect.BOOST: return Traduction.texte("VOYAGE_EVENEMENT_NOM_EFFET_TEXT_BENEDICTION")
		GameConstants.Effect.CURSE: return Traduction.texte("VOYAGE_EVENEMENT_NOM_EFFET_TEXT_MALEDICTION")
		_: return Traduction.texte("VOYAGE_EVENEMENT_NOM_EFFET_TEXT_DISSIPATION")


## Un événement qui ne fait rien est sans intérêt : on peut le repérer dans l'inspecteur
func est_actif() -> bool:
	return poids > 0
