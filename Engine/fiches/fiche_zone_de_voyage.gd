class_name FicheZoneDeVoyage
extends Resource

## Ancienne ZONE DE VOYAGE : retirée de `FicheRegion` (une région se décrit par ses biomes, ses lieux et ses
## portes, et sa table d'événements de route est celle de la région entière). Ce fichier reste présent pour que
## les `.tres` qui le référencent encore par chemin se chargent sans erreur ; il n'est plus lu par le jeu.

@export_group("Identité")
@export var id: String = ""
@export var nom: String = ""

@export_group("Ses événements")
## La table du JOUR des cases peintes de cette zone. VIDE = celle de la région.
@export var evenements: Array[EvenementVoyage] = []
## La table de la NUIT. VIDE = la région décide (sa table de nuit, sinon sa table de jour).
@export var evenements_nuit: Array[EvenementVoyage] = []

@export_group("Sa chance")
## Chances sur 100 par étape pour les cases peintes. -1 (le défaut) = la chance de la région s'applique.
@export_range(-1, 100) var chance_evenement_par_heure: int = -1


## Les événements ACTIFS de cette zone pour ce moment du jour (poids > 0), ou une liste VIDE quand la
## zone n'a rien à dire pour ce moment-là et que la région doit parler.
func get_ses_evenements(la_nuit: bool) -> Array[EvenementVoyage]:
	var source: Array[EvenementVoyage] = evenements_nuit if la_nuit else evenements
	if source.is_empty() and la_nuit:
		# Une zone qui n'a qu'une table de jour sert aussi la nuit (la région fait de même pour sa nuit).
		source = evenements
	var actifs: Array[EvenementVoyage] = []
	for evenement in source:
		if evenement != null and evenement.est_actif():
			actifs.append(evenement)
	return actifs
