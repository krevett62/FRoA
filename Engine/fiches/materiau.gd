class_name Materiau
extends Resource

## UN MATÉRIAU DE FACE — ce qu'un code de la grille MONTRE quand on le regarde.
##
## Un étage porte sa table de matériaux (`DonjonEtage.materiaux`) : chaque matériau habille un CODE de la
## grille (« # », « #MOSSY », « P », « P2 », « #T »…) et dit comment se dessine une face qui porte ce code.
## C'est la SEULE façon d'avoir plusieurs murs, plusieurs portes ou des niches dans un même niveau (voir
## `DonjonEtage.texture_de_case`, la porte de lecture unique).
##
## LA RÈGLE DE DESSIN (voir `VueCouloir3D`), qui se lit sur le FORMAT de l'image, sans champ à régler :
##   • `texture` CARRÉE ou PAYSAGE (64×64, 512×512…) → un MUR : l'image est TUILÉE sur toute la face à
##     l'échelle du pack (32 pixels par mètre : une tuile de 64 px = 2 m) — les briques gardent leur forme ;
##   • `texture` PORTRAIT (64×96…) → un PANNEAU : l'image est posée à sa TAILLE RÉELLE (64×96 = 2 m × 3 m),
##     centrée et posée au sol devant le mur de l'étage (`DonjonEtage.texture_du_mur`) — une porte, une niche,
##     une grille ; rapetissée sans déformation si elle dépasse la face ;
##   • `surcouche` → une image à fond TRANSPARENT posée de la même façon, par-dessus le fond (une herse,
##     des barreaux, un battant) : elle se combine avec n'importe quel fond ;
##   • `emissive` / `emissive_surcouche` → la carte de LUEUR (`*_e.png`, fond noir + pixels vifs) posée par-
##     dessus l'image en mélange ADDITIF (`Lueurs.pret` la débarrasse de son noir) : une rune, une grille ou
##     une niche luisent dans le noir.
##
##   • `normale` / `normale_surcouche` → la carte de NORMALES (`*_n.png`), portée par le matériau 3D de la
##     face (éclairée par la lanterne du joueur, voir `VueCouloir3D`) : les briques prennent du relief là où
##     la lumière les touche.

## Là où vivent les matériaux du projet (l'Éditeur de cartes les y écrit, l'Éditeur de données les y lit).
const DOSSIER_MATERIAUX := "res://Resources/Materiaux"

@export_group("Identité")
## Le CODE de la grille que ce matériau habille (« # », « #MOSSY », « P », « P2 »…). Un code NUMÉROTÉ
## (« P2 », « PV3 ») hérite du matériau de sa FAMILLE (« P », « PV ») quand aucun matériau exact n'existe
## (voir `DonjonEtage.materiau_de_case`). Un code de mur est libre après le « # » (`CodesDonjon` lit les murs
## par préfixe) ; pour les autres familles, seuls les CHIFFRES de fin sont libres (« P2 » est une porte).
@export var code: String = ""
## Le nom que l'éditeur de cartes lit sur la pastille du matériau.
@export var nom: String = ""

@export_group("Images")
## LE FOND de la face : un mur tuilable (carré) ou un panneau (portrait). Vide : le code n'a pas d'image
## (la face retombe sur le mur de l'étage, ou sur la forme dessinée de repli).
@export var texture: Texture2D
## LA SURCOUCHE, à fond transparent, posée par-dessus le fond (herse, barreaux, battant). Vide = aucune.
@export var surcouche: Texture2D
## LA LUEUR du fond (`*_e.png` de `texture`). Vide = le fond ne luit pas.
@export var emissive: Texture2D
## LA LUEUR de la surcouche (`*_e.png` de `surcouche`). Vide = la surcouche ne luit pas.
@export var emissive_surcouche: Texture2D
## LA CARTE DE NORMALES du fond (`*_n.png` de `texture`) — portée par le matériau 3D de la face sous la
## lanterne de la vue du donjon (`VueCouloir3D` : `normal_enabled` + `normal_texture`). Vide = la face reste
## plate (elle reçoit la lumière sans relief).
@export var normale: Texture2D
## LA CARTE DE NORMALES de la surcouche (`*_n.png` de `surcouche`). Vide = surcouche plate.
@export var normale_surcouche: Texture2D

@export_group("Modèle 3D")
## LE MODÈLE 3D du code (un glTF importé : glissez ici le `.gltf` du pack). Il remplace l'image ou le dessin
## sur les codes qui ont un objet ou une structure 3D : un ESCALIER (« S » / « M »), une PORTE (« P » / « PV »),
## une TORCHE (« #T »), la SORTIE / ENTRÉE (« E » : remplace l'arche de pierre par défaut), le TÉLÉPORTEUR (« T »).
## Vide = le modèle par défaut du pack Emberdeep (ou le dessin de repli). Un modèle d'escalier suit la
## convention du pack : son plateau (haut de la volée) est du côté du mur, ses marches descendent vers +Z.
@export var modele: PackedScene


## Le nom à lire dans l'éditeur : le sien, ou son code s'il n'en a pas.
func nom_lisible() -> String:
	var propre := nom.strip_edges()
	return propre if not propre.is_empty() else code
