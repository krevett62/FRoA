class_name FicheQuete
extends Resource

## Une quête : ce que le tableau des contrats propose, ce qu'il faut faire, et ce que ça rapporte.
##
## Donnée pure : le moteur des quêtes (`Quetes`) sait tout faire d'une fiche, aucun code à écrire pour
## ajouter une quête.
##
## Ce qu'elle dit :
##   • `id` (unique) et `nom` — ce que le journal et le tableau montrent ;
##   • `donneur` — le lieu dont le tableau la propose (vide : tous les tableaux, un contrat qui circule) ;
##   • ses `prerequis` — le niveau de la guilde, et une quête qu'il faut avoir TERMINÉE ;
##   • ses `objectifs` — les `ObjectifQuete`, dans l'ordre où le journal les lit ;
##   • ses `recompenses` — or (formule de dés), XP, objets, ressources, et les deux événements ;
##   • `duree_heures` — le temps qu'on a, à partir de l'acceptation (0 : aucune limite) ;
##   • `obligatoire` / `abandonnable` — une quête obligatoire est acceptée d'office par une partie neuve.
##
## Le standard se DÉCRIT, et le SCÉNARISÉ passe par un `EvenementVoyage` — le même objet que la route utilise
## déjà. L'événement d'acceptation se joue quand on prend la quête (un commanditaire qui tend une embuscade
## avec son acompte), celui d'achèvement quand on la rend. Aucun des deux n'est obligatoire : vides par défaut.
##
## `Quetes.remettre` ne DONNE RIEN elle-même : elle rend ce qu'il y a à donner — or, objets, ressources, XP —
## et c'est l'APPELANT qui l'applique, où il sait et à qui il sait, comme pour les événements de route (voir
## `Voyage.appliquer_evenement`).

@export_group("Identité")
## L'identifiant unique de la quête (le slug) : c'est lui que le journal, le tableau et les sauvegardes citent.
@export var id: String = ""
## Le titre que le joueur lit sur le tableau des contrats.
@export var nom: String = ""
## La phrase du tableau des contrats : ce qu'on lit avant de s'engager.
@export_multiline var resume: String = ""
## Ce que le donneur raconte quand on accepte (une ou deux phrases — c'est le journal qui les porte).
@export_multiline var texte: String = ""

@export_group("Où, quand, à quelles conditions")
## L'identifiant du LIEU dont le tableau la propose (voir FicheSite.id). Vide : proposée partout.
@export var donneur: String = ""
## Le niveau que la guilde doit avoir atteint (son meilleur personnage). 0 : aucune condition.
@export var niveau_requis: int = 0
## Une autre quête, dont il faut être venu à bout. Vide : aucune.
@export var prerequis_quete: String = ""
## Le temps dont on dispose À PARTIR DE L'ACCEPTATION, en heures de jeu. 0 : aucune limite.
## Passé ce délai la quête ÉCHOUE (voir Quetes.verifier_les_echeances), et elle ne se reprend pas.
@export var duree_heures: float = 0.0
## Une quête OBLIGATOIRE est acceptée d'office par une partie neuve, et ne s'abandonne jamais.
@export var obligatoire: bool = false
## Peut-on l'abandonner ? Un abandon ANNULE la quête : sa progression est effacée et le tableau la
## repropose, comme si on ne l'avait jamais prise (voir Quetes.abandonner).
@export var abandonnable: bool = true

@export_group("Objectifs")
## Les objectifs de la quête, DANS L'ORDRE où le journal les lit (voir `ObjectifQuete`).
@export var objectifs: Array[ObjectifQuete] = []

@export_group("Récompenses")
## Une FORMULE de dés, comme « 3d6 » (voir DiceUtils). Vide : rien.
@export var or_gain: String = ""
## Les points d'expérience donnés à la remise (0 : rien).
@export var xp: int = 0
## Les objets donnés à la remise, tirés du catalogue (`FicheItem`). Vide : rien.
@export var objets: Array[FicheItem] = []
## Des ressources du camp (voir `Ressources`) : `{ "alchimie": 2 }`.
@export var ressources: Dictionary[String, int] = {}

@export_group("Scénarisé (facultatif)")
## Joué au moment où l'on ACCEPTE la quête. Vide : rien de particulier.
@export var evenement_acceptation: EvenementVoyage = null
## Joué au moment où on la REND. Vide : rien de particulier.
@export var evenement_achevement: EvenementVoyage = null


## Le titre traduit de la quête (clé de donnée `quete/<id>/nom`). Le nom source du `.tres` sert de repli
## quand la fiche n'a pas encore sa ligne au catalogue ; sans nom, l'identifiant reste lisible.
func get_nom_affiche() -> String:
	var traduit := Traduction.texte_de(self, "nom", nom)
	return traduit if not traduit.is_empty() else id


## La phrase du tableau des contrats, traduite (clé de donnée `quete/<id>/resume`).
func get_resume_affiche() -> String:
	return Traduction.texte_de(self, "resume", resume)


## Le récit d'acceptation, traduit (clé de donnée `quete/<id>/texte`).
func get_texte_affiche() -> String:
	return Traduction.texte_de(self, "texte", texte)


## Les récompenses en une ligne, pour le tableau et le journal : « 3d6 po, 50 XP, Potion de soins,
## 2 alchimie ». Vide : cette quête ne rend rien.
func get_recompense_texte() -> String:
	var morceaux := PackedStringArray()
	if not or_gain.is_empty():
		morceaux.append(Traduction.texte("QUETE_RECOMPENSE_TEXTE_TEXT_EMPTY") % or_gain)
	if xp > 0:
		morceaux.append(Traduction.texte("QUETE_RECOMPENSE_TEXTE_TEXT_XP") % xp)
	for objet in objets:
		if objet != null:
			morceaux.append(objet.get_nom_affiche())
	for cle in ressources.keys():
		morceaux.append("%d %s" % [int(ressources[cle]), str(cle)])
	if morceaux.is_empty():
		return ""
	return ", ".join(morceaux)


## Le nombre d'objectifs RÉELS (une case laissée vide dans l'inspecteur ne compte pas : une fiche mal
## remplie ne doit pas bloquer la quête).
func get_nombre_d_objectifs() -> int:
	var compte := 0
	for objectif in objectifs:
		if objectif != null:
			compte += 1
	return compte
