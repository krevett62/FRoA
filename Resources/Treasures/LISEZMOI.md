# `Resources/Treasures` — LES TABLES DE BUTIN PARTAGÉES

Un `.tres` de ce dossier, c'est une **`FicheTresor`** : des entrées **pondérées**, une chance, des
tirages — **réutilisables telles quelles**.

## Les deux usages

| usage | où ça se branche |
|---|---|
| **le butin par défaut d'une créature** | `FicheEntite.fiche_tresor` — vingt gobelins partagent la même table, on n'en corrige le contenu qu'une fois |
| **le contenu d'un coffre** | celui qui l'ouvre appelle `tirer_butin()` et distribue ce qu'il reçoit : rien dans la fiche n'est propre à une créature |
| **le trésor d'une fiche de rencontre** | `FicheRencontre.fiche_tresor` (`Resources/Encounters`), tiré EN PLUS des dépouilles pour les rencontres aléatoires |
| **le trésor de repli d'un étage** | `DonjonEtage.fiche_tresor`, tiré quand un coffre, un événement ou un boss n'a rien de déclaré à lui |
| **les objets d'un événement de voyage** | `EvenementVoyage.fiche_tresor` (`Resources/EvenementsVoyage`), tiré **en plus** de ses `objet_gagne` fixes : les points d'intérêt, les portes, les quêtes et la route passent tous par le même `Voyage.appliquer_evenement` |

## ⚠️ Le spécifique prime sur le général

Une créature qui porte sa **propre** `table_de_tresor` (au moins une entrée tirable) **ignore** la
fiche. Et cela vaut pour tout le bloc : ses entrées, **sa** chance et **ses** tirages. Mêler la
chance d'une créature aux entrées d'une table partagée ne voudrait rien dire.

L'**or**, lui, se lit par champ : `goldvalue` s'il est renseigné, sinon l'`or_tresor` de la fiche.
Et il tombe **de toute façon** — la chance ne concerne que la table.

## Ce que le classeur donne, pour mémoire

| colonne | contenu | ce que le jeu en fait |
|---|---|---|
| **`Drop`** | `or//chance//tirages//table` | **l'or seul** (1ᵉʳ champ). Le reste servait aux tirages **sur table**, hors jeu |
| **`GameDrop`** | `chance//objet` | **le trésor du jeu** : une chance, UN objet → une table d'une entrée |

Les tables **nommées** du classeur (« ConsumableA », « BaseList ») ne sont **pas** importées : aucune
feuille exportée ne dit ce qu'elles contiennent, et le jeu n'en a jamais eu besoin. Ce dossier est
donc le vôtre — pour vos tables écrites à la main.

## La forme d'une entrée

```gdscript
{ "item": FicheItem, "poids": int, "qte": String }
```

Le **poids** décide la fréquence (30 sort trois fois plus souvent que 10) et **un poids de 0 écarte
l'entrée pour de bon** — la règle des pouvoirs de l'IA. `qte` est une expression de dés (« 1d3 ») ;
sans elle, un exemplaire. Le filtre et le tirage sont **ceux du projet**
(`FicheRencontre.get_entrees_tirables` / `tirer_entree_ponderee` — les mêmes pour `FicheEntite`, `FichePlaceable`, `FicheRencontre` et `DonjonEtage`), si bien qu'une table écrite ici et
une table écrite en ligne sur une créature se comportent exactement pareil.
