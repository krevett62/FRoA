class_name FicheBiome
extends Resource

## Un BIOME de la carte de région : ce que coûte la traversée d'un des hexagones peints de ce biome, et
## comment il s'habille sur la carte.
##
## Donnée pure : un biome ne connaît ni chemin ni règle. `FicheRegion.cout_de_case` lit son
## `cout_heures`, `Voyage.chemin` s'en sert comme prix d'entrée d'une case, et l'écran/éditeur lit
## `couleur` et `tuile`.
##
## `cout_heures <= 0` = INFRANCHISSABLE (mer, montagne, gouffre) : le chemin le contourne, et un lieu qui
## n'aurait que du franchissable autour de lui reste joignable. Un coût plus élevé (marais, collines) fait
## préférer un détour : c'est tout l'intérêt du voyage hexagonal.

@export_group("Identité")
@export var id: String = ""
@export var nom: String = ""

@export_group("Voyage")
## Heures de marche pour ENTRER dans un hexagone de ce biome. 0 ou moins = infranchissable.
@export_range(0.0, 24.0, 0.25) var cout_heures: float = 0.5

@export_group("Habillage")
## La couleur de la case sur la carte de la région (et dans l'éditeur), quand aucune tuile n'est posée.
@export var couleur: Color = Color(0.45, 0.53, 0.32)
## Case de l'atlas `res://Assets/Textures/Tilesets/Hex/overworld_hex_atlas.png` (colonne, ligne) ;
## (-1, -1) = aucune tuile : le biome se dessine en `couleur`.
@export var tuile: Vector2i = Vector2i(-1, -1)


## Ce biome laisse-t-il passer ? (un coût nul ou négatif le ferme)
func est_franchissable() -> bool:
	return cout_heures > 0.0
