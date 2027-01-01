class_name CarteStrategiqueDonnees
extends Node2D

## LES DONNÉES D'UNE CARTE DE NIVEAU STRATÉGIQUE — à poser sur la RACINE d'une scène de
## `res://Scenes/Maps/Strategiques` (le pendant de la `FicheRegion` d'une carte régionale).
##
## ⭐ LA SCÈNE RESTE LE DESSIN : ses `TileMapLayer`, ses unités (`EquipeDeNiveau`), ses ennemis, ses zones de
## déploiement, et c'est elle qui donne les dimensions du plateau, ses murs (les tuiles qui portent un polygone de
## collision) et le décalage de la carte — `CarteStrategique._lire` ne change rien à ça.
##
## ⭐ CE QUE LA FICHE APPORTE : les TYPES DE TERRAIN peints sur le plateau (`FicheTerrainCombat.cases`), ses
## terrains difficiles (`couts`) et, en plus des tuiles, ses murs déclarés (`murs`). C'est la MÊME donnée que le
## terrain d'un combat tactique, peinte dans l'éditeur de terrain de combat
## (`res://Scenes/Editor/editeur_de_terrain_combat.tscn`) : les cases de la fiche sont celles du plateau, (0, 0) en
## haut à gauche. Une zone de terrain n'est plus un nœud de scène (`ZoneDeTerrain` n'est plus lu par le jeu).
##
## ⭐ SANS AUCUNE TUILE, la fiche est toute la carte : ses dimensions, ses murs, ses coûts, ses types, et son dessin
## (`FicheTerrainCombat.fond` ou `FicheTerrainCombat.scene_peinte`). Avec des tuiles, la scène garde la main sur les
## dimensions, les murs des tuiles et son dessin de tuiles — le `fond` et la scène peinte de la fiche ne servent
## alors pas à cette carte.
##
## NULLE (le défaut) = « je ne dis rien » : la carte se lit comme avant (dimensions et murs des tuiles, aucun type
## de terrain).
@export var terrain: FicheTerrainCombat = null
