class_name PalierCharge
extends Resource

## Un PALIER D'ENCOMBREMENT : à partir d'un RATIO de la charge libre du personnage, ce que ça coûte.
##
## ⚠️ Le seuil est un RATIO — 1.0 = la charge libre, 1.25 = 125 % d'elle — et non un nombre : la charge
## libre dépend du personnage et du système (le poids porté contre la Force en d20, le nombre d'objets
## du sac en d100, voir Charge). C'est la différence avec `PalierFatigue`, qui se compte sur une échelle
## fixe de 0 à 100.
##
## Les malus sont des `EffetCapacite` de type CURSE. Ils empruntent donc le chemin des états actifs
## (`FicheEntite.etats_actifs`) et se retrouvent dans `get_stat_totale()` : **le jet d'attaque, les
## dégâts et la défense en souffrent sans une ligne dans le moteur de combat.**

## À partir de quel RATIO de sa charge libre ce palier s'applique (0 = le palier de repos).
@export var ratio: float = 0.0
## Comment on l'appelle devant le joueur (« Légère », « Encombré », « Surchargé »).
@export var nom: String = ""
## Ce qu'il en coûte, dit au joueur (la fiche et le journal s'en servent).
@export_multiline var description: String = ""
## ⭐ LES MALUS DU PALIER : des effets CURSE, dans l'échelle du système (voir
## GameConstants.get_malus_encombrement).
@export var effets: Array[EffetCapacite] = []
## ⭐ PEUT-ON ENCORE FAIRE UN PAS ? Faux = il faut jeter des objets pour avancer (voir Charge).
@export var bloque_le_pas: bool = false
## ⭐ CE QUE LA MARCHE COÛTE EN PLUS : le multiplicateur du rythme de fatigue (1.0 = rien de plus).
@export var multiplicateur_fatigue: float = 1.0


## Ce que le palier coûte, en une ligne (« Attaque -2, Défense -2 ») : les écrans et le journal s'en
## servent tels quels. C'est le même dessin que `PalierFatigue.get_resume()`.
##
## ⚠️ Un palier SANS malus dit « aucun malus » — mais c'est à l'APPELANT de décider s'il l'écrit ou
## non (voir a_un_malus, et la parenthèse que Charge.get_detail_des_paliers omet alors entièrement).
func get_resume() -> String:
    if effets.is_empty():
        return "aucun malus"
    var parties := PackedStringArray()
    for effet in effets:
        if effet == null:
            continue
        parties.append("%s -%d" % [
            GameConstants.get_nom_cible_effet(effet.cible_stat), _valeur(effet.formule)
        ])
    if parties.is_empty():
        return "aucun malus"
    return ", ".join(parties)


## ⭐⭐⭐ CE PALIER COÛTE-T-IL QUELQUE CHOSE ? Faux quand il n'a aucun malus — c'est le palier de repos,
## celui où l'on marche et se bat normalement.
##
## ⚠️ C'EST LUI QUI TRANCHE, ET JAMAIS LE TEXTE : « aucun malus » est une PHRASE, et un écran qui la
## chercherait pour décider de se taire tomberait le jour où elle est reformulée. L'appelant décide
## seulement COMMENT le dire — voir Charge.get_detail_des_paliers, qui n'écrit alors aucune parenthèse
## (« Légère : jusqu'à 40,0 kg », et non « … (aucun malus) »).
func a_un_malus() -> bool:
    for effet in effets:
        if effet != null:
            return true
    return false


func _valeur(formule: String) -> int:
    return maxi(0, DiceUtils.get_value(formule))
