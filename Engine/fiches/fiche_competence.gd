@tool
class_name FicheCompetence
extends Resource

## UNE COMPÉTENCE — une donnée pure, lue par `Competences`.
##
## Une fiche = un `.tres` du dossier déclaré par `ConfigurationPartie.dossier_competences`. Elle dit son
## identifiant, son système, son nom, son usage, ses alias et la caractéristique qui la porte dans CE
## système. La façon de juger un test reste dans les règles (`ReglesD20`, `ReglesD100`, `ReglesStrategiques`).

func _validate_property(propriete: Dictionary) -> void:
	if str(propriete.get("name", "")) == "caracteristique":
		MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_stats_du_systeme(systeme))

@export_group("Identité")
## L'identifiant principal de la compétence (le slug) : c'est lui qui porte la progression et les menus.
@export var id: String = ""
## Le système de règles auquel cette fiche appartient : une fiche d'un autre système n'est pas proposée.
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## Le nom que le joueur lit (clé de donnée `competence/<id>/nom`).
@export var nom: String = ""
## À quoi sert la compétence, pour les info-bulles (clé de donnée `competence/<id>/usages`).
@export_multiline var usages: String = ""
## Les autres noms qui désignent le même savoir (« desamorcage » pour « crochetage »).
@export var ids: Array[String] = []
## Ordre d'affichage dans les fiches et les sélecteurs (les plus petits d'abord, puis l'identifiant).
@export var ordre: int = 0

@export_group("Règle")
## Le NOM DE STATISTIQUE qui porte cette compétence dans son système (menu des caractéristiques du système).
@export var caracteristique: String = "sagesse"


func get_nom_affiche() -> String:
	var traduit := Traduction.texte_de(self, "nom", nom)
	return traduit if not traduit.is_empty() else id


func get_usages_affiches() -> String:
	return Traduction.texte_de(self, "usages", usages)


## Tous les identifiants que la fiche accepte pour ce savoir : le principal puis ses alias.
func get_tous_les_ids() -> Array[String]:
	var tous: Array[String] = []
	if not id.is_empty():
		tous.append(id)
	for alias in ids:
		if not alias.is_empty() and not tous.has(alias):
			tous.append(alias)
	return tous
