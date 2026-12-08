class_name DefinitionsSites

## Les LIEUX de la région, listés depuis **res://Resources/Sites**, exactement comme les
## personnages de départ le sont depuis Resources/Characters ou les marchandises depuis
## Resources/Items.
##
## Déposer un .tres de FicheSite dans ce dossier suffit donc à faire exister une ville :
## il n'y a rien à enregistrer ailleurs.

const DOSSIER_SITES: String = "res://Resources/Sites"


## Tous les sites du projet, du premier au dernier par ordre de nom
static func get_tous() -> Array[FicheSite]:
	var sites: Array[FicheSite] = []
	for chemin in FileUtils.get_files_in_dir(DOSSIER_SITES, ["tres"]):
		var site: FicheSite = load(chemin)
		if site != null:
			sites.append(site)
	sites.sort_custom(func(a, b): return a.nom < b.nom)
	return sites


## Un site par son identifiant, ou null s'il n'existe pas (une sauvegarde peut citer un
## site supprimé depuis : à l'appelant de prévoir un repli)
static func get_site(id: String) -> FicheSite:
	if id.is_empty():
		return null
	for site in get_tous():
		if site.id == id:
			return site
	return null


## Le site où commence une nouvelle partie : le premier marqué comme tel, sinon le premier
## site de type ville, sinon le premier site tout court (et null s'il n'y en a aucun)
static func get_site_de_depart() -> FicheSite:
	var sites := get_tous()
	for site in sites:
		if site.site_de_depart:
			return site
	for site in sites:
		if site.est_une_ville():
			return site
	return sites[0] if not sites.is_empty() else null


static func get_villes() -> Array[FicheSite]:
	var villes: Array[FicheSite] = []
	for site in get_tous():
		if site.est_une_ville():
			villes.append(site)
	return villes


static func get_donjons() -> Array[FicheSite]:
	var donjons: Array[FicheSite] = []
	for site in get_tous():
		if site.est_un_donjon():
			donjons.append(site)
	return donjons


## Lieux que l'on peut rejoindre depuis ce site, dans l'ordre déclaré. Les identifiants
## inconnus sont ignorés : un lien vers un site supprimé ne doit pas bloquer un voyage.
static func get_voisins(site: FicheSite) -> Array[FicheSite]:
	var voisins: Array[FicheSite] = []
	if site == null:
		return voisins
	for id in site.voisins:
		var voisin := get_site(id)
		if voisin != null:
			voisins.append(voisin)
	return voisins


## Peut-on aller d'un site à l'autre ? (les voyages sont orientés : pour revenir, le site
## d'en face doit aussi vous lister)
static func peut_aller(origine: FicheSite, destination: FicheSite) -> bool:
	if origine == null or destination == null:
		return false
	return get_voisins(origine).has(destination)
