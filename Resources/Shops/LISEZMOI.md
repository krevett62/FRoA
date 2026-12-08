# `Resources/Shops` — LES BOUTIQUES DU MONDE

Un fichier `.tres` **par boutique**, du type `FicheBoutique` (`Engine/fiches/fiche_boutique.gd`).
Un lieu les cite par `FicheSite.boutiques` — plusieurs marchands peuvent donc coexister dans une
même ville : un forgeron, un apothicaire, une caravane de passage. Un lieu qui n'en déclare **aucune**
reçoit un **étal** : un point de vente au rayon vide, où l'on ne fait que vendre son butin.

## Ce qui est ici, et ce qui n'y est pas

Ce dossier porte des **définitions** : ce qu'une boutique propose, à quel prix, si elle rachète, son
or et son réassort. Il n'y a **jamais** de quantité vendue ni de mémoire dedans.

⚠️ Ce qui *vit* — les rayons entamés, ce qu'on lui a vendu, sa bourse — appartient à la partie :
c'est `Boutique` (`Engine/monde/boutique.gd`), gardé par `GameState.boutiques` et sauvegardé avec
elle. C'est cette séparation qui permet de corriger un prix, ou d'ajouter une marchandise, **sans
toucher à une partie en cours** ni à ses rayons.

## ⭐ La même définition posée dans deux villes, c'est DEUX boutiques

L'identité d'un état est le couple **(lieu, définition)** — voir `GameState.get_boutique` et
`Boutique.cle()`. Deux villes qui citent le même `.tres` ont donc chacune son rayon, sa mémoire et sa
bourse : vider le forgeron d'une bourgade ne vide pas celui de l'autre.

⚠️ Le corollaire : deux fois la même définition dans un **même** lieu ne font qu'une boutique (même
identité). Pour en avoir deux, il faut deux `.tres` distincts — quitte à les copier.

## Une boutique, champ par champ

| champ | ce qu'il dit |
|---|---|
| `id` | son identifiant STABLE : il relie la définition à ses états (le renommer les perd) |
| `nom` / `description` | ce que l'écran affiche |
| `site_id` | la ville où on la trouve — descriptif : c'est le SITE qui porte la liste |
| `stock_initial` | son rayon de départ : `{ "item", "quantite" }` — **-1 = illimité** |
| `stock_tirage` | ce qu'un RÉASSORT peut donner : `{ "item", "chance" (%), "quantite" }` |
| `restock_time` | heures entre deux réassorts — **0 = jamais** |
| `or_boutique` | sa bourse : ce qu'elle peut payer en rachetant — **-1 = or infini** |
| `restock_gold_value` | ce qu'un réassort AJOUTE à sa bourse : une formule (« 3d100 ») |
| `rachete` / `remet_en_rayon` | rachète-t-elle ? et ce qu'elle rachète, le remet-elle en rayon ? |
| `majoration_prix` / `taux_rachat` | ses prix : 1.0 = ceux des règles, 1.5 = 50 % plus cher |
| `retire_les_lignes_vides` | une marchandise épuisée disparaît-elle du rayon, ou reste-t-elle affichée ? |

### La quantité d'une ligne

Un **nombre** — dont `-1`, qui veut dire **illimité** — ou une **formule de dés** (« 2d4 »), tirée
par `DiceUtils`. Laissée vide : `-1` (illimité) dans `stock_initial`, `1` dans `stock_tirage`.

### Le tirage d'un réassort

Pour **chaque** ligne de la liste, on lance `1d100` : elle entre si le résultat est **≤ à sa
`chance`**. Donc 100 = toujours, 0 = jamais — et une ligne **sans** `chance` entre toujours aussi
(c'est le cas d'un rayon écrit à la main).

### Les deux priorités, qui ne sont pas les mêmes (voulu)

- **Premier chargement** : `stock_initial` d'abord, `stock_tirage` ensuite, et **rien** si les deux
  sont vides ⇒ c'est un **point de vente** (on lui vend, il ne propose que ce qu'on lui a cédé) ;
- **Réassort** : `stock_tirage` **d'abord**, `stock_initial` ensuite. Il efface le rayon ET les
  occasions d'avant, et l'échéance suivante se compte depuis MAINTENANT : une partie restée fermée
  trois semaines reçoit UNE livraison, pas trois.

### Son or

Elle **encaisse** ce qu'on lui achète et **paie** quand elle rachète : une boutique vidée de sa
bourse refuse les objets qu'elle ne peut plus payer, jusqu'à ce qu'on lui en achète.

## Voir aussi

- `Engine/fiches/fiche_boutique.gd` — la définition, en détail.
- `Engine/monde/boutique.gd` — l'état gardé : rayon, mémoire des rachats, bourse, réassort.
- `Engine/monde/marche.gd` — les prix et les transactions (`prix_achat_chez`, `get_boutiques`).
- `Tests/test_boutique.gd` — ce qui est vérifié : rayon épuisé, prix, rachat, sauvegarde, or,
  réassort, tirage, deux lieux deux rayons.
