@tool
class_name DefinitionBackground
extends Resource


## ⭐⭐⭐⭐⭐ LE BACKGROUND D'UN PERSONNAGE (6 janv. 2027) — ce qu'il était AVANT d'embrasser sa voie.
##
## Demande de l'auteur, le jour même : « un background ça me semble pas compliqué, il apporte quelques "extras" à la
## création du personnage ». C'est exactement ce que cette fiche porte, et RIEN de plus :
##
##   • des COMPÉTENCES (`competences`) — elles s'AJOUTENT à celles de la classe et de la race, par le même lecteur
##     (`FicheEntite.appliquer_competences_de_naissance`, qui lit les TROIS sources ensemble) ;
##   • des CAPACITÉS (`capacites`) — les identifiants du catalogue, donnés à la création comme ceux d'une classe :
##     un don, une aptitude, un tour de magie, tout ce qui vit au catalogue ;
##   • des OBJETS DE DÉPART (`objets_de_depart`) — la même forme que `DefinitionClasse.equipement_de_depart` (un
##     dictionnaire `{ item, quantite }`), donnés par le même geste et marqués « de recrue » comme lui ;
##   • une DESCRIPTION, ce qu'un joueur lit pour choisir.
##
## ⚠️⚠️ CE QU'ELLE NE PORTE PAS, ET C'EST DÉLIBÉRÉ : aucune table, aucun dé de vie, aucune attaque, aucun
## emplacement de sorts. Un background ne touche pas à la PROGRESSION — c'est la classe qui la porte —, et tout ce
## qu'il voudrait ajouter de plus (des PV, une attaque, un emplacement) s'écrit dans une CAPACITÉ PASSIVE déposée au
## catalogue et nommée dans `capacites` : c'est la réponse de l'auteur (« le reste … pourrait être géré par des
## capacités passives je pense »).
##
## ⭐⭐⭐ LE MEILLEUR EXEMPLE : un background A PLUSIEURS NIVEAUX en 5e (un acolyte d'ermite, de temple…) ? Ce n'est
## PAS géré ici, et il n'y a rien à inventer : ce sont deux fiches, et le joueur choisit l'une ou l'autre. Les
## SOUS-CLASSES, elles, sont une autre histoire (voir la discussion du 6 janv. 2027) : elles se greffent sur la
## classe et la font parler, donc elles viendront avec leur propre ressource.
##
## ⚠️ AUCUNE N'EST OBLIGATOIRE : un jeu qui n'en déclare aucune (le d100, qui ne connaît pas cette notion) joue
## exactement comme avant. C'est la DIFFÉRENCE avec les classes et les races, dont le dossier vide est une erreur
## d'auteur : ici, un dossier vide est simplement un jeu sans backgrounds.


## ⭐⭐⭐⭐⭐ LES MENUS QUE CETTE DÉFINITION PROPOSE À L'ÉDITEUR, CALCULÉS DEPUIS LEUR CATALOGUE (même mécanique que
## `DefinitionClasse` et `DefinitionRace`, qui ont montré la voie : elle est `@tool` POUR CELA, et rien d'autre).
##
## ⭐ DEUX CHAMPS, DEUX CATALOGUES : les COMPÉTENCES qu'il enseigne (le vocabulaire du projet) et les CAPACITÉS
## qu'il donne (les dons du catalogue, comme la liste d'une classe).
func _validate_property(propriete: Dictionary) -> void:
	match str(propriete.get("name", "")):
		"competences", "competences_maitrisees":
			MenusDeLInspecteur.completer_le_menu(propriete, GameConstants.get_ids_des_competences())
		"capacites":
			MenusDeLInspecteur.completer_le_menu(propriete, _les_identifiants_des_dons())


## LES IDENTIFIANTS DES DONS DU SYSTÈME DE CE BACKGROUND — le pool exact dans lequel ce champ puise le plus
## souvent. ⚠️ Le champ reste OUVERT : n'importe quel identifiant du catalogue y entre (une aptitude, un tour de
## magie), le menu ne fait que PROPOSER les dons (même choix que `DefinitionClasse.dons_disponibles`).
func _les_identifiants_des_dons() -> Array[String]:
	var ids: Array[String] = []
	for capacite in CatalogueCapacites.get_par_categorie("Don", int(systeme)):
		ids.append(capacite.id)
	return ids


## L'IDENTIFIANT du background, celui qu'une FICHE écrit (`FicheEntite.background`) et que le catalogue relit.
##
## ⚠️⚠️ C'EST UNE CHAÎNE LIBRE, ET PAS UN ÉNUMÉRÉ — la différence est voulue : une CLASSE et une RACE sont des
## valeurs du moteur (leurs index sont sauvegardés), un background est de la DONNÉE PURE, comme un sort ou un
## objet. On peut donc en ajouter et en retirer sans toucher au code, et un dossier absent se contente de ne rien
## proposer (voir DefinitionsPersonnage.get_background).
@export var id: String = ""
## Le nom du background, tel que le joueur le lit à la création.
@export var nom: String = "Sans passé"
## Ce qu'un joueur lit pour choisir : deux ou trois phrases, et pourquoi pas ce que le background raconte de lui.
@export_multiline var description: String = ""
## Le système de règles avec lequel ce background se joue. Comme pour une classe ou une race, c'est ce champ qui
## trie : une création en d100 ne propose donc jamais un background de 5e (voir
## DefinitionsPersonnage.get_backgrounds_du_systeme).
@export var systeme: GameConstants.SystemeRegles = GameConstants.SystemeRegles.D20
## ⭐⭐⭐ LE DRAPEAU QU'ON BAISSE POUR NE PLUS LE PROPOSER (même règle que `DefinitionRace.proposable` et
## `DefinitionClasse.proposable`) : un background écrit mais retiré du choix se garde au catalogue, et les
## personnages qui le portent déjà le gardent — c'est le drapeau qui parle, jamais une liste d'identifiants dans
## un écran.
@export var proposable: bool = true

## Bonus de compétence que ce passé apporte : `{ "connaissances": 1, "medecine": 1 }`.
##
## ⭐ FORME : `{ String: int }`
##    • CLÉ — l'identifiant de la compétence (`GameConstants.COMPETENCES` : « perception », « crochetage »,
##      « connaissances »…), la même liste que la classe et la race ;
##    • VALEUR — le bonus, un int (peut être négatif).
##
## ⚠️⚠️ ILS S'AJOUTENT, ILS NE REMPLACENT RIEN : `FicheEntite.appliquer_competences_de_naissance` fait la SOMME
## des trois sources (classe + race + background) et la repose PAR ÉCART, si bien qu'elle est rejouable — c'est ce
## qui permet à un personnage déjà créé de recevoir son background sans rien perdre, et à la montée de niveau de
## relire la classe sans écraser ce passé.
@export var competences: Dictionary[String, int] = {}
## ⭐⭐⭐⭐⭐ LES COMPÉTENCES QUE CE PASSÉ A APPRISES — une MAÎTRISE, celle de la 5e (6 janv. 2027, demande de
## l'auteur : « compétence donne des bonus (ce qui est bien pour la 3ᵉ), tu peux mettre aussi un champ compétences
## maîtrisées pour la 5ᵉ »).
##
## ⭐⭐ LES DEUX CHAMPS DISENT LA MÊME CHOSE DANS DEUX LANGUES, ET C'EST VOULU : les ÉDITIONS ne paient pas les
## compétences de la même façon. La 3ᵉ les paie en POINTS — elle lit donc `competences`, le bonus ; la 4ᵉ et la 5ᵉ
## lisent un DEGRÉ — c'est `competences_maitrisees` qui le pose (« entraîné » en 4ᵉ, maîtrise en 5ᵉ, et le bonus de
## l'édition suit le niveau). Un même passé écrit donc ses deux listes, qui n'ont aucune raison d'être différentes :
## ce qu'un acolyte a appris, il l'a appris pour de bon.
##
## ⭐ FORME : `Array[String]` — les identifiants de `GameConstants.COMPETENCES` (« connaissances », « medecine »…).
##
## ⚠️⚠️ ELLES NE MANGENT PAS LES CHOIX DE LA CLASSE, ET C'EST LA DIFFÉRENCE DE FOND AVEC UNE MAÎTRISE COCHÉE :
## une classe de 5e qui laisse en choisir deux en laisse toujours deux (le compte des choix reste celui de la
## classe), et le joueur garde donc ce que sa classe lui promettait. Voir `FicheEntite.maitrises_des_kits`, qui
## garde la trace, et `get_degre_competence`, qui la lit.
@export var competences_maitrisees: Array[String] = []
## Les CAPACITÉS que ce passé donne, par leur identifiant au catalogue : « lucky », une aptitude de lore, un tour
## de magie… Elles entrent par `FicheEntite.apprendre_capacite`, comme celles d'une classe — donc leur CATÉGORIE
## décide où elles se rangent (un don chez les dons, un sort au grimoire).
##
## ⚠️ UN IDENTIFIANT INCONNU EST SANS EFFET ET SANS ERREUR : `apprendre_capacite` rend null, et la création
## continue — un catalogue qu'on vide ne doit pas empêcher de créer un personnage.
@export var capacites: Array[String] = []
## Ce que ce passé met dans le sac, donné par la MÊME porte que la dotation d'une classe (voir
## `CreationPersonnage.donner_l_equipement_de_depart`, qui lit les deux).
##
## ⭐ FORME : `Array[Dictionary]`
##    • « item » — la ressource `FicheItem` elle-même (l'inspecteur la prend au catalogue d'objets) ;
##    • « quantite » — combien d'exemplaires (1 par défaut).
##    • Exemple : `[{ "item": <Torche>, "quantite": 8 }]`
##
## ⚠️ CHAQUE PIÈCE EST UNE COPIE « de recrue », INVENDABLE comme celle d'une classe : c'est ce qui ferme la boucle
## de l'or infini (créer un personnage, revendre son sac, recommencer) que la dotation a déjà fermée.
@export var objets_de_depart: Array[Dictionary] = []


## Le bonus de cette compétence, 0 quand il n'y touche pas — le pendant exact de `DefinitionClasse.get_competence`
## et de `DefinitionRace.get_competence`, pour que les trois se lisent de la même façon.
func get_competence(nom_competence: String) -> int:
	return int(competences.get(nom_competence, 0))
