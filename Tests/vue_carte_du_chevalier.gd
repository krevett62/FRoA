extends Node
## ⭐⭐⭐⭐⭐ MONTRER UNE AUTRE SÉRIE DANS L'APERÇU (22 déc. 2026).
##
## `Tests/apercu_animations.tscn` sait déjà jouer une série et dire ce qui cloche (une cellule vide = une image
## qui manque, avec la raison écrite à l'écran). Mais son chemin par défaut est celui du Warrior, et son champ
## d'inspecteur ne se remplit pas depuis un essai automatique : ce tout petit pont l'instancie, lui donne la série à
## voir, et le pose.
##
## ⚠️⚠️ LA SÉRIE EST POSÉE **AVANT** `add_child` : le `_ready` de l'aperçu lit le champ à ce moment-là, donc l'écrire
## après ne servirait à rien. C'est tout le secret de ce fichier.
##
## ⚠️ POUR VOIR UNE AUTRE SÉRIE : changer `SERIE` ci-dessous (n'importe quel `.tres` de `Assets/Animations/`).

## ⚠️⚠️ L'APERÇU A DÉMÉNAGÉ DE `Scenes/Debug/` VERS `Tests/` LE 24 DÉC. 2026 (remarque de l'auteur : « à quoi sert la
## vue apercu_animations.tscn ? C'est plutôt quelque chose qui devrait faire partie du dossier Test que du dossier
## Scenes du jeu. »). ⭐⭐ IL AVAIT RAISON, ET C'EST MESURABLE : cet écran ne s'ouvre depuis AUCUN écran du jeu (ni le
## menu F10, ni l'arène, ni une constante) — le seul fichier du projet qui le connaissait est CE harnais. Les trois
## autres habitants de `Scenes/Debug/` sont, eux, des outils DU JEU (`combat_debug.tscn` est dans
## `GameConstants.DEBUG_COMBAT`, `editeur_combattant.tscn` est ouvert par le menu F10 et par l'arène).
const SCENE: String = "res://Tests/apercu_animations.tscn"

## La carte du chevalier À L'ÉPÉE : c'est la bande neuve du 22 déc. 2026 (`Knight (U) Sword {Agro}`), donc celle qu'il
## faut regarder pour juger la découpe — la lance était déjà en place.
const SERIE: String = "res://Assets/Animations/Knight/Knight_tactique_epee.tres"


func _ready() -> void:
	var vue: Node = (load(SCENE) as PackedScene).instantiate()
	vue.set("serie_a_examiner", SERIE)
	add_child(vue)
