@tool
class_name FicheArtisanat
extends Resource

## UNE RECETTE D'ARTISANAT — une donnée pure, lue par `Artisanat`.
##
## Une recette = un fichier `.tres` déposé dans le dossier déclaré par la partie
## (`ConfigurationPartie.dossier_artisanat`) : un dossier VIDE désactive l'artisanat. La règle du geste
## (jet, paiement, consommation du matériel, sortie de l'objet) reste dans `Artisanat` ; cette fiche ne dit
## que CE QUI est fabriqué, avec quoi, par quelle compétence, à quelle difficulté et en combien de temps.
##
## Ce qu'elle déclare :
##   • `id` / `nom` / `competence` / `niveau_requis` / `dd` / `heures` ;
##   • `ressources` — ce que ça coûte : une LISTE dont chaque entrée est SOIT une ressource du camp
##     (`{"ressource": "alchimie", "quantite": 2}`), SOIT un objet du catalogue
##     (`{"objet": "potion_of_healing", "quantite": 1}`) — les deux formes se mélangent, comme les gains
##     de lieu (voir `Voyage.appliquer_un_gain`) ;
##   • `resultat` / `quantite_resultat` — l'objet du catalogue qui sort de l'atelier, et combien.
##
## Un craft raté consomme TOUT DE MÊME le matériel : c'est le GESTE qui coûte, pas la réussite.
## Aucun doublon de valeur : les ressources existent dans `Ressources`, les objets dans le
## catalogue — une recette ne fait que les NOMMER.

## Le menu de la compétence est calculé depuis `Competences` : la fiche est `@tool` pour que
## l'inspecteur (et l'éditeur de données du jeu) le construise (voir `MenusDeLInspecteur`).
func _validate_property(propriete: Dictionary) -> void:
	if str(propriete.get("name", "")) == "competence":
		MenusDeLInspecteur.completer_le_menu(propriete, Competences.get_ids())

@export_group("Identité")
## L'identifiant de la recette (le slug), unique dans le dossier : c'est lui que l'écran emploie pour lancer
## le geste (`Artisanat.get_recette`).
@export var id: String = ""
## Le nom que le joueur lit (traduit par `Traduction.texte_de` : clé `artisanat/<id>/nom`).
@export var nom: String = ""

@export_group("Épreuve")
## La compétence qui ouvre la recette et qui jette le dé (« medecine », « connaissances »… : voir
## `GameConstants.COMPETENCES`). Choisie dans le menu de l'inspecteur.
@export var competence: String = ""
## Le total de compétence qu'il faut ATTEINDRE pour que la recette apparaisse chez ce personnage.
@export var niveau_requis: int = 0
## La difficulté du jet (`ReglesCombat.resoudre_competence`).
@export var dd: int = 0
## EN d100 : la chance de base (%) du jet et la difficulté qui la réduit (le d20 lit `dd`).
## Formule : seuil = clamp(cible_d100 + compétence totale − difficulté_d100, 5, 95) (voir ReglesD100).
@export var cible_d100: int = 60
## La difficulté d100 retirée au seuil (0 = aucune). Voir `cible_d100`.
@export var difficulte_d100: int = 0
## Le temps que ça prend, en heures de jeu (l'horloge avance d'autant, réussite ou échec).
@export_range(0.0, 999.0, 0.25) var heures: float = 0.0

@export_group("Coût et résultat")
## Ce que la recette coûte, dans le vocabulaire des gains : une entrée par ressource du camp ou par objet.
## Exemple : `[{"ressource": "alchimie", "quantite": 2}, {"objet": "potion_of_healing", "quantite": 1}]`.
@export var ressources: Array[Dictionary] = []
## L'objet qui sort de l'atelier : une RÉFÉRENCE au `.tres` du catalogue (`Resources/Items/...`). Une copie
## neuve est remise au fabricant (voir `Artisanat.creer_le_resultat`) — jamais le modèle lui-même.
@export var resultat: FicheItem = null
## Combien d'exemplaires sortent quand le jet réussit.
@export_range(1, 99, 1) var quantite_resultat: int = 1
