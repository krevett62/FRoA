# ForgottenRealmsOfAshes

> **Un framework de règles avant tout.** Un moteur de jeu de rôle — dés, classes, monstres, objets,
> combats, donjons, régions — qui *pourrait* un jour porter un jeu jouable, mais qui reste aujourd'hui
> **un essai et un passe-temps**. Rien n'est promis : ni support, ni dates, ni contenu fini.
 
> Construit et résumé par IA un peu partout ne soyez pas surpris par les tournures de certaines phrases ;)
> Scripts et images par l'IA également ça reste un framework pour le moment et un simple test pour moi.
---

## Ce que c'est

Le portage, en **Godot 4 (GDScript)**, d'un moteur de jeu de rôle que j'avais écrit à l'origine dans
**Excel, en VBA** (les sources sont dans `Docs/VBA/`). La feuille de calcul savait déjà tout faire :
lancer les dés, tenir une fiche de personnage, résoudre un combat, décrire une région. Ce projet
reprend ces règles une par une, en les sortant du tableur pour leur donner de vraies données et une
vraie architecture.

C'est pour cette raison que le mot **framework** est le bon : l'essentiel du travail est dans les
règles, pas dans le contenu.

## Les deux systèmes de règles

Une particularité du projet, et la décision qui structure tout le reste : il porte **deux systèmes de
règles qui ne se mélangent jamais** dans la même partie.

| | **d20** | **d100** |
|---|---|---|
| Inspiration | D&D, Wizardry | le moteur d'origine (le classeur Excel) |
| On touche | 1d20 + bonus ≥ CA | Attaque ≥ Défense, en pourcentage |
| Caractéristiques | Force, Dextérité… | + Mental, Agilité, Chance |
| Les libellés eux-mêmes changent | « CA », « Attaque » | « Déf », « Att » |

C'est `GameConstants` qui tranche, partout : une même donnée porte les mêmes champs, et c'est le
**système de la partie** qui décide comment on la nomme et ce qu'on en montre. Un objet n'a donc pas
besoin d'exister en deux exemplaires.

## Ce qui tourne déjà

- **Le moteur de règles** (`Engine/`) : dés et formules, caractéristiques dérivées, états et statuts,
  résistances, capacités et pouvoirs, malédictions, fatigue et charge, connaissance et identification.
- **Le monde** : régions, carte, voyage avec rencontres, donjons case par case, pièges, placeables,
  fouille, événements, boutiques, auberge, temple, centre d'entraînement, artisanat.
- **Le combat** : initiative, tours, IA par profil et poids de décision, journal détaillé.
- **Les données** : des centaines d'objets, monstres, classes, races, événements et régions, écrits en
  `.tres` — donc modifiables depuis l'éditeur, sans toucher au code.
- **Les tests** : plus de 130 suites (`Tests/`) qui vérifient les règles, y compris en retournant les
  réglages pour éprouver les deux cas.

Un projet de cette taille se règle par un fichier unique : `Engine/utils/constants.gd` — les prix, les
seuils, les délais, les formules de progression y vivent, et c'est là qu'on tourne un bouton pour voir
ce que ça donne.

## Ce qui n'y est pas

- **Pas un jeu fini** : pas de menu de départ propre, pas d'installateur, pas de contenu pensé pour être
  joué de bout en bout. Les écrans existent, l'assemblage complet n'est pas fait.
- **Pas de promesse de compatibilité** : les données et les règles bougent encore beaucoup.
- **Pas de traduction** : tout est en français, y compris les noms des objets et des monstres.

## Comment c'est organisé

```
Engine/        les RÈGLES — aucune mise en page, aucun écran. Un seul endroit par règle.
Scenes/        la PRÉSENTATION — hub, carte, donjon, combat, menu, écrans de service.
Resources/     les DONNÉES — objets, monstres, classes, races, régions, événements, états.
Tests/         les suites de vérification (lancer depuis l'éditeur).
Docs/          les sources d'origine (VBA) et les documents de conception.
Assets/        polices, fonds, portraits, icônes.
```

La règle de séparation est stricte : **une règle vit dans `Engine/` et ne sait rien de l'écran qui
l'affiche**. C'est ce qui a permis d'écrire les tests, et c'est ce qui permet d'en changer un morceau
sans casser le reste.

## Essayer

Il faut **Godot 4** (version standard ou .NET, GDScript uniquement). Ouvrir le dossier comme projet,
puis lancer la scène principale ou une suite de tests depuis l'éditeur.

---

*Un passe-temps. Le dépôt est là au cas où il servirait un jour — à moi, ou à quelqu'un qui chercherait
une idée.*
