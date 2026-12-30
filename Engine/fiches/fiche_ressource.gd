@tool
class_name FicheRessource
extends Resource

## UNE RESSOURCE DU CAMP — une donnée pure, lue par `Ressources` et `GameState`.
##
## Une fiche = un `.tres` du dossier déclaré par `ConfigurationPartie.dossier_ressources`. Elle dit son
## identifiant, ses deux libellés (long pour les écrans de détail, court pour le bandeau), son prix d'achat
## chez les marchands, son montant de départ et son ordre d'affichage.
##
## Les clés connues du code (`GameConstants.RESSOURCE_CAMP`, etc.) restent des identifiants stables : une
## fiche ne fait que leur donner un nom, un prix et un départ.

@export_group("Identité")
## L'identifiant de la ressource (le slug), unique dans le dossier.
@export var id: String = ""
## Le libellé long, pour les écrans de détail et les phrases (clé de donnée `ressource/<id>/nom`).
@export var nom: String = ""
## Le libellé court, pour le bandeau et les étiquettes (clé de donnée `ressource/<id>/nom_court`).
@export var nom_court: String = ""
## Ordre d'affichage dans le bandeau et les rayons de marchand (les plus petits d'abord, puis l'identifiant).
@export var ordre: int = 0

@export_group("Économie")
## Prix d'achat en po chez les marchands.
@export_range(0, 999999, 1) var prix: int = 0
## Quantité possédée au début d'une partie.
@export_range(0, 9999, 1) var depart: int = 0


func get_nom_affiche() -> String:
	var traduit := Traduction.texte_de(self, "nom", nom)
	return traduit if not traduit.is_empty() else id


func get_nom_court_affiche() -> String:
	var source := nom_court if not nom_court.is_empty() else nom
	var traduit := Traduction.texte_de(self, "nom_court", source)
	return traduit if not traduit.is_empty() else id
