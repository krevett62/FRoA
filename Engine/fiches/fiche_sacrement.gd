@tool
class_name FicheSacrement
extends Resource

## UN SACREMENT DU TEMPLE — une donnée pure, lue par `ServicesDuTemple`.
##
## Une fiche = un `.tres` du dossier déclaré par `ConfigurationPartie.dossier_sacrements`. La règle du
## sacrement (prix par niveau, majoration du lieu, levée d'état, soin, identification) reste dans
## `ServicesDuTemple` ; cette fiche dit seulement CE QUE le prêtre propose et avec quels paramètres.
##
## Un sacrement remplit UN comportement parmi ceux-ci (les champs non utilisés restent vides) :
##   • `statut`      — pose un état du catalogue `Statuts` pendant `heures` heures de jeu ;
##   • `leve`        — retire un état nommé (ou les états « dead » / « ashes », avec leurs règles de PV) ;
##   • `famille`     — retire toute une famille d'états (maladies et variantes) ;
##   • `soin`        — rend des PV selon une formule de dés ;
##   • `malediction` — lève les malédictions (états maudits et objets maudits) ;
##   • `objet`       — identifie un objet présenté par le fidèle.

func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"statut", "leve":
			MenusDeLInspecteur.completer_le_menu(propriete, Statuts.get_ids_des_fichiers())

@export_group("Identité")
## L'identifiant du sacrement (le slug) : c'est lui que citent les lieux et l'écran du temple.
@export var id: String = ""
## Le nom que le joueur lit (clé de donnée `sacrement/<id>/nom`).
@export var nom: String = ""
## L'info-bulle du bouton (clé de donnée `sacrement/<id>/description`).
@export_multiline var description: String = ""
## Ce que le prêtre répond quand il n'a rien à faire (clé de donnée `sacrement/<id>/refus`) ; `%s` est le nom
## du fidèle.
@export_multiline var refus: String = ""
## Ordre d'affichage dans le temple (les plus petits d'abord, puis l'identifiant).
@export var ordre: int = 0

@export_group("Prix")
## Prix de base en po, avant multiplication par le niveau (`par_niveau`) et majoration du lieu.
@export_range(0, 999999, 1) var cout: int = 0
## Vrai : le prix est multiplié par le niveau du fidèle (résurrection, miracle, réparation du drain).
@export var par_niveau: bool = false

@export_group("Effet")
## État posé par le sacrement, pendant `heures` heures de jeu (identifiant du catalogue `Statuts`).
@export var statut: String = ""
## Durée, en heures de jeu, de l'état posé quand `statut` est renseigné.
@export_range(0.0, 999.0, 0.25) var heures: float = 24.0
## État levé par le sacrement (identifiant du catalogue `Statuts`).
@export var leve: String = ""
## Famille d'états levée d'un coup (par exemple `DISEASE` pour toutes les maladies).
@export var famille: GameConstants.States = GameConstants.States.NONE
## Formule de soin des PV (lue par `DiceUtils`), par exemple « 10d6+10 ».
@export var soin: String = ""
## Vrai : lève les états maudits et délie les objets maudits.
@export var malediction: bool = false
## Vrai : identifie un objet présenté par le fidèle.
@export var objet: bool = false


func get_nom_affiche() -> String:
	return Traduction.texte_de(self, "nom", nom)


func get_description_affiche() -> String:
	return Traduction.texte_de(self, "description", description)


func get_refus_affiche() -> String:
	return Traduction.texte_de(self, "refus", refus)
