extends Node

## ⭐⭐⭐⭐⭐ CE QUE L'ARÈNE PROPOSE COMME PERSONNAGES (7 janv. 2027) — le harnais qui répond à la question de l'auteur :
## « pourquoi la configuration par défaut ne me charge-t-elle pas tous les personnages d20 disponibles dans Characters ? »
##
## IL OUVRE LE VRAI ÉCRAN (`res://Scenes/Debug/combat_debug.tscn`) et DIT, pour chaque configuration proposée, ce que son
## sélecteur de joueurs contient : les libellés (« nom   (dossier) ») et les chemins. On lit donc la MÊME liste que le
## joueur, sans deviner.
##
## ⚠️ Le harnais ne modifie AUCUNE donnée : il ne fait que choisir les configurations déjà présentes, comme le ferait un
## clic dans le sélecteur de l'arène (voir `_sur_systeme_change`, la porte du choix).

const CHEMIN_ARENE := "res://Scenes/Debug/combat_debug.tscn"


func _ready() -> void:
	var arène: Control = (load(CHEMIN_ARENE) as PackedScene).instantiate() as Control
	add_child(arène)
	await get_tree().process_frame
	await get_tree().process_frame

	var systemes: OptionButton = arène.get("_choix_systeme") as OptionButton
	if systemes == null:
		print("⚠️ Le sélecteur de configuration de l'arène n'a pas été trouvé : rien à dire.")
		get_tree().quit()
		return
	# ⚠️⚠️ ON PREND LE NOM ET LE SYSTÈME DES CONFIGURATIONS TOUT DE SUITE : changer de configuration peut imposer un
	# MODE qui REBÂTIT l'écran (le stratégique d'une mission, par exemple — voir `_tout_rebatir`), et les widgets
	# d'alors sont libérés. Les noms, eux, ne changent pas d'un rebâtiment à l'autre (même dossier, même tri).
	var noms: Array[String] = []
	var des_systemes: Array[int] = []
	for index in range(systemes.item_count):
		noms.append(systemes.get_item_text(index))
		des_systemes.append(int(systemes.get_item_metadata(index)))
	print("=== L'ARÈNE, CONFIGURATION PAR CONFIGURATION ===")
	print("  (%d configuration(s) proposée(s))" % noms.size())
	for index in range(noms.size()):
		print("\n--- « %s » (système %d) ---" % [noms[index], des_systemes[index]])
		# ⭐ ON PASSE PAR LA PORTE DU CLIC : `_sur_systeme_change` applique la configuration choisie, puis regarnit
		# les joueurs, les monstres et les rencontres. C'est exactement ce que fait le joueur dans cet écran.
		arène.call("_sur_systeme_change", index)
		await get_tree().process_frame
		await get_tree().process_frame
		# ⚠️ LES WIDGETS SONT RELUS DANS `_dire_les_joueurs` : un rebâtiment les a peut-être remplacés (voir plus haut).
		_dire_les_joueurs(arène, noms[index])
	get_tree().quit()


## Les joueurs du premier emplacement d'équipe — les six listes portent la MÊME chose (voir `_remplir_joueurs`), donc une
## seule suffit à dire ce que l'arène propose.
func _dire_les_joueurs(arène: Control, nom_de_la_configuration: String) -> void:
	var listes: Array = arène.get("_choix_joueur")
	if listes.is_empty():
		print("  ⚠️ aucun sélecteur de joueur")
		return
	var liste: OptionButton = listes[0] as OptionButton
	var par_dossier: Dictionary = {}
	# ⚠️ L'ITEM 0 EST TOUJOURS « — aucun — » : on le saute pour ne compter que de vrais personnages.
	for index in range(1, liste.item_count):
		var chemin := str(liste.get_item_metadata(index))
		var dossier := chemin.get_base_dir().get_file()
		if not par_dossier.has(dossier):
			par_dossier[dossier] = []
		par_dossier[dossier].append("%s (%s)" % [liste.get_item_text(index).split("   ")[0], chemin])
	var dossiers: Array = par_dossier.keys()
	dossiers.sort()
	print("  « %s » : %d personnage(s), dans %d dossier(s)" % [
		nom_de_la_configuration, maxi(0, liste.item_count - 1), dossiers.size()
	])
	for dossier in dossiers:
		print("     %s/ : %d" % [dossier, par_dossier[dossier].size()])
		for ligne in par_dossier[dossier]:
			print("        • ", ligne)
