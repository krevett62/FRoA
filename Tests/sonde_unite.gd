extends Node2D

## ⚠️⚠️ SONDE — ELLE EST À MOI, PAS AU JEU (même contrat que `sonde_mission.gd` : elle ne sauvegarde rien, ne
## modifie aucun fichier, et ne dure que le temps d'un regard).
##
## ELLE REGARDE UNE CHOSE QUE L'ŒIL NE JUGE PAS À L'ÉCHELLE 1 : la place d'une unité peinte DANS sa case. Elle
## instancie la carte de l'auteur (sans y toucher), zoome sur ses unités, et dessine le rectangle de la case que
## chacune revendique (`TileMapLayer.local_to_map`) — un sprite qui déborde de son rectangle est un sprite mal placé,
## et ça se voit d'un coup d'œil.
##
## ⚠️ Les unités sont trouvées PAR LEUR GROUPE et non par la carte : une sonde n'a pas à connaître le nom des
## conteneurs de l'auteur, et l'ordre de l'arbre ne l'intéresse pas ici (c'est `recueillir` qui s'en sert, pas elle).

## Le grossissement du regard : 6 rend une case de 16 px large de ~96 px à l'écran.
const ZOOM: float = 6.0


func _ready() -> void:
	var camera: Camera2D = get_node_or_null("Camera2D")
	var unites := _les_unites()
	if camera != null and not unites.is_empty():
		# On se centre sur le GROUPE, pas sur une unité : c'est leur écart qu'on vient regarder.
		var centre := Vector2.ZERO
		for unite in unites:
			centre += unite.global_position
		camera.position = centre / float(unites.size())
		camera.zoom = Vector2(ZOOM, ZOOM)
	queue_redraw()


func _draw() -> void:
	var couche := _la_couche()
	if couche == null or couche.tile_set == null:
		return
	var cote := Vector2(couche.tile_set.tile_size)
	for unite in _les_unites():
		var case := couche.local_to_map(couche.to_local(unite.global_position))
		draw_rect(Rect2(Vector2(case) * cote, cote), Color(1.0, 0.2, 0.2, 0.9), false, 0.35)


## Les unités de la CARTE instanciée, par le même groupe que celui que le jeu utilise.
func _les_unites() -> Array[Node2D]:
	var trouvees: Array[Node2D] = []
	for noeud in get_tree().get_nodes_in_group(UniteStrategique.GROUPE):
		var unite := noeud as Node2D
		if unite != null:
			trouvees.append(unite)
	return trouvees


## La couche de tuiles de la carte — la première trouvée sous l'instance de la carte.
func _la_couche() -> TileMapLayer:
	var carte := get_node_or_null("Carte")
	if carte == null:
		return null
	for enfant in carte.get_children():
		if enfant is TileMapLayer:
			return enfant
	return null
