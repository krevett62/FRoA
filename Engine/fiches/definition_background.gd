@tool
class_name DefinitionBackground
extends Resource


## Le background d'un personnage : ce qu'il était avant d'embrasser sa voie. Des extras à la création,
## rien de plus :
##
##   • des COMPÉTENCES (`competences`) — elles s'ajoutent à celles de la classe et de la race, par le
##     même lecteur (`FicheEntite.appliquer_competences_de_naissance`, qui lit les trois sources) ;
##   • des CAPACITÉS (`capacites`) — les identifiants du catalogue, donnés à la création comme celles
##     d'une classe (un don, une aptitude, un tour de magie) ;
##   • des OBJETS DE DÉPART (`objets_de_depart`) — même forme que
##     `DefinitionClasse.equipement_de_depart` (`{ item, quantite }`), marqués « de recrue » ;
##   • une DESCRIPTION, ce que le lecteur lit pour choisir.
##
## Aucune table, aucun dé de vie, aucune attaque, aucun emplacement de sorts : un background ne touche
## pas à la progression, que la classe porte. Ce qu'il voudrait ajouter de plus s'écrit dans une
## CAPACITÉ PASSIVE du catalogue, nommée dans `capacites`. Un background à plusieurs niveaux (acolyte
## d'ermite, de temple…) s'écrit comme deux fiches.
##
## Aucun n'est obligatoire : un jeu qui n'en déclare aucun (le d100) joue comme avant — un dossier vide
## est simplement un jeu sans backgrounds.


## Menus proposés à l'éditeur, calculés depuis leur catalogue (même mécanique que `DefinitionClasse`
## et `DefinitionRace` ; c'est `@tool` pour cela). Deux champs, deux catalogues : les COMPÉTENCES qu'il
## enseigne et les CAPACITÉS qu'il donne (les dons du catalogue, comme la liste d'une classe).
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"competences", "competences_maitrisees":
			MenusDeLInspecteur.completer_le_menu(propriete, Competences.get_ids_du_systeme(int(systeme)))
		"capacites":
			MenusDeLInspecteur.completer_le_menu(propriete, _les_identifiants_des_dons())


## Les identifiants des dons du système de ce background. Le champ reste OUVERT : n'importe quel
## identifiant du catalogue y entre, le menu ne fait que PROPOSER les dons (même choix que
## `DefinitionClasse.dons_disponibles`).
func _les_identifiants_des_dons() -> Array[String]:
	return CatalogueCapacites.get_identifiants_par_categorie("Don", int(systeme))


## L'identifiant du background, celui qu'une fiche écrit (`FicheEntite.background`) et que le catalogue
## relit.
##
## C'est une CHAÎNE LIBRE, pas un énuméré : une classe et une race sont des valeurs du moteur (leurs
## index sont sauvegardés), un background est de la donnée pure, comme un sort ou un objet. Un dossier
## absent ne propose rien (voir DefinitionsPersonnage.get_background).
@export var id: String = ""
## Le nom du background, tel que le joueur le lit à la création.
@export var nom: String = Traduction.texte("BACKGROUND_IDENTIFIANTS_DES_DONS_TEXT")
## Ce que le joueur lit pour choisir : deux ou trois phrases.
@export_multiline var description: String = ""
## Le système de règles avec lequel ce background se joue : ce champ trie les propositions, comme pour
## une classe ou une race (voir DefinitionsPersonnage.get_backgrounds_du_systeme).
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## Drapeau baissé pour ne plus le proposer (même règle que `DefinitionRace.proposable` et
## `DefinitionClasse.proposable`) : un background retiré reste au catalogue et les personnages qui le
## portent le gardent.
@export var proposable: bool = true

## Bonus de compétence que ce passé apporte : `{ "connaissances": 1, "medecine": 1 }`.
##
## FORME : `{ String: int }`
##    • CLÉ — l'identifiant de la compétence (`GameConstants.COMPETENCES`), comme pour la classe ;
##    • VALEUR — le bonus, un int (peut être négatif).
##
## Ils s'AJOUTENT, ils ne remplacent rien : `FicheEntite.appliquer_competences_de_naissance` fait la
## SOMME des trois sources (classe + race + background) et la repose par écart, donc elle est
## rejouable — un personnage déjà créé reçoit son background sans rien perdre.
@export var competences: Dictionary[String, int] = {}
## Les compétences que ce passé a apprises : une maîtrise, celle de la 5e.
##
## Les deux champs disent la même chose dans deux langues : la 3ᵉ paie les compétences en POINTS et lit
## `competences` ; la 4ᵉ et la 5ᵉ lisent un DEGRÉ, posé par `competences_maitrisees` (« entraîné » en
## 4ᵉ, maîtrise en 5ᵉ, le bonus de l'édition suivant le niveau).
##
## FORME : `Array[String]` — les identifiants de `GameConstants.COMPETENCES`.
##
## Elles ne mangent pas les choix de la classe : une classe de 5e qui laisse en choisir deux en laisse
## toujours deux. Voir `FicheEntite.maitrises_des_kits` et `get_degre_competence`.
@export var competences_maitrisees: Array[String] = []
## Les capacités que ce passé donne, par leur identifiant au catalogue (« lucky », une aptitude, un tour
## de magie…). Elles entrent par `FicheEntite.apprendre_capacite`, comme celles d'une classe : leur
## CATÉGORIE décide où elles se rangent (un don chez les dons, un sort au grimoire).
##
## Un identifiant inconnu est sans effet et sans erreur : `apprendre_capacite` rend null et la création
## continue.
@export var capacites: Array[String] = []
## Ce que ce passé met dans le sac, donné par la même porte que la dotation d'une classe (voir
## `CreationPersonnage.donner_l_equipement_de_depart`, qui lit les deux).
##
## FORME : `Array[Dictionary]`
##    • « item » — la ressource `FicheItem` elle-même (l'inspecteur la prend au catalogue d'objets) ;
##    • « quantite » — combien d'exemplaires (1 par défaut).
##    • Exemple : `[{ "item": <Torche>, "quantite": 8 }]`
##
## Chaque pièce est une copie « de recrue », INVENDABLE comme celle d'une classe : cela ferme la boucle
## de l'or infini (créer un personnage, revendre son sac, recommencer).
@export var objets_de_depart: Array[Dictionary] = []


## Le bonus de cette compétence, 0 quand il n'y touche pas — pendant de `DefinitionClasse.get_competence`
## et de `DefinitionRace.get_competence`.
func get_competence(nom_competence: String) -> int:
	return int(competences.get(nom_competence, 0))
