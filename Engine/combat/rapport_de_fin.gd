class_name RapportDeFin
extends RefCounted

## CE QU'UNE FIN DE COMBAT A DONNÉ, EN CHIFFRES ET EN PHRASES.
##
## ⭐⭐⭐ Même dessin que ResultatEffets, et pour la même raison (décision de l'auteur, 14 déc. 2026 : « le
## module gère tout, chaque écran lit les informations dont il a besoin — à terme si on veut plusieurs
## présentations possibles c'est le plus logique ») : le CALCUL et l'APPLICATION sont dans FinDeCombat, et
## chaque écran pioche ici ce qu'il veut montrer. Un écran qui veut trois lignes prend `lignes` ; un écran
## qui veut sa propre mise en page lit les chiffres et compose ses phrases lui-même.
##
## ⚠️ NE RIEN AJOUTER ICI QUI DÉPENDE D'UN ÉCRAN : pas de Control, pas de scène, pas de couleur. Que des
## nombres, des listes et des phrases.

## Vrai si la fin est une victoire. Une défaite (ou une fuite) rend un rapport VIDE de gains, et c'est
## voulu : ni or, ni objets, ni XP, et le drapeau du butin reste baissé (voir FinDeCombat).
var victoire: bool = false

## L'expérience donnée à CHAQUE survivant — le total des monstres vaincus divisé entre eux, jamais moins
## d'un point. Zéro quand personne n'a survécu.
var xp_par_survivant: int = 0

## Ceux qui sont montés d'un niveau en encaissant cette expérience, dans l'ordre de la liste reçue.
var montees: Array[FicheEntite] = []

## L'or venu de la TABLE DU LIEU (le coffre d'une salle, le butin attendu d'un point d'intérêt), puis
## celui des DÉPOUILLES — les deux séparés parce que le journal n'en parle pas de la même façon.
var or_du_lieu: int = 0
var or_des_depouilles: int = 0

## Tout ce qui a été ramassé, dans l'ordre : d'abord le lieu, puis les dépouilles.
var objets: Array[FicheItem] = []

## La somme des deux ors. C'est ce qui a réellement été ajouté à la bourse.
var or_total: int = 0

## Les phrases prêtes à montrer, dans l'ordre où elles se sont produites : « Expérience gagnée : +12 XP
## chacun », « ★ Alys passe au niveau 4 ! », « Butin : +30 pièces d'or », « + Objet trouvé : Épée ».
## ⚠️ Elles ne nomment PAS la fin (« Victoire ! ») : c'est un titre d'écran, pas un gain.
var lignes: Array[String] = []


## Vrai si cette fin a donné quelque chose à annoncer. Un écran peut s'en servir pour ne pas ouvrir un
## panneau vide sur une défaite sans dépouille.
func a_quelque_chose_a_dire() -> bool:
	return not lignes.is_empty()
