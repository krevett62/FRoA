# ForgottenRealmsOfAshes

> **Un framework de règles avant tout.** Un moteur de jeu de rôle — dés, classes, monstres, objets,
> combats, donjons, régions — qui *pourrait* un jour porter un jeu jouable, mais qui reste aujourd'hui
> **un essai et un passe-temps**. Rien n'est promis : ni support, ni dates, ni contenu fini.

> Construit et résumé par IA un peu partout ne soyez pas surpris par les tournures de certaines phrases ;)
> Scripts et images par l'IA également ça reste un framework pour le moment et un simple test pour moi.

**Ce fichier est le document unique du projet** : la vitrine, puis la carte complète du moteur (pièce
par pièce), puis les annexes — où vit chaque règle, comment arrivent les imports, comment se résolvent
les identifiants, ce que les formules savent lire.

---

## Sommaire

1. [Ce que c'est](#1-ce-que-cest) — 2. [Les deux systèmes de règles](#2-les-deux-systèmes-de-règles) —
3. [Ce qui tourne déjà](#3-ce-qui-tourne-déjà) — 4. [Ce qui n'y est pas](#4-ce-qui-ny-est-pas) —
5. [Comment c'est organisé](#5-comment-cest-organisé) — 6. [Essayer](#6-essayer)
7. [**Le moteur, pièce par pièce**](#7-le-moteur-pièce-par-pièce) — 8. [Ce que le moteur ne fait pas](#8-ce-que-le-moteur-ne-fait-pas) —
9. [Ce qui le garde : les tests](#9-ce-qui-le-garde--les-tests) — 10. [L'état du dépôt, mesuré](#10-létat-du-dépôt-mesuré)
11. [Quelle règle vit dans quel fichier](#11-quelle-règle-vit-dans-quel-fichier) — 12. [Où arrivent les imports](#12-où-arrivent-les-imports) —
13. [Identifiants, références et dossiers](#13-identifiants-références-et-dossiers--le-cas-exact) — 14. [Les compétences et leurs DD](#14-les-compétences-et-où-vit-chaque-dd) —
15. [Ce qu'une formule sait lire](#15-ce-quune-formule-sait-lire) — 16. [Où écrire quoi](#16-où-écrire-quoi) —
17. [Traduire le jeu](#17-traduire-le-jeu)

---

## 1. Ce que c'est

Le portage, en **Godot 4 (GDScript)**, d'un moteur de jeu de rôle que j'avais écrit à l'origine dans
**Excel, en VBA** (les sources sont dans `Docs/VBA/`). La feuille de calcul savait déjà tout faire :
lancer les dés, tenir une fiche de personnage, résoudre un combat. Ce projet reprend ces règles une par une,
en les sortant du tableur pour leur donner de vraies données et une vraie architecture.

C'est pour cette raison que le mot **framework** est le bon : l'essentiel du travail est dans les
règles, pas dans le contenu.

## 2. Les deux systèmes de règles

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

## 3. Ce qui tourne déjà

- **Le moteur de règles** (`Engine/`) : dés et formules, caractéristiques dérivées, états et statuts,
  résistances, capacités et pouvoirs, malédictions, fatigue et charge, connaissance et identification.
- **Le monde** : régions, carte, voyage avec rencontres, donjons case par case, pièges, placeables,
  fouille, événements, boutiques, auberge, temple, centre d'entraînement, artisanat.
- **Les deux combats** : le **classique** (tour par tour, vue à la première personne) et le
  **tactique** (tour par tour avec déplacements sur une grille) — initiative, tours, IA par profil et
  poids de décision, journal détaillé, fin de combat, butin.
- **Les quêtes** : un catalogue de contrats, une seule porte d'entrée pour les faits du jeu, un journal.
- **Les objets enrichis** : affixes (préfixes et suffixes) qui fabriquent des objets aux propriétés
  aléatoires, et les parchemins, qu'on peut lancer ou recopier.
- **Les données** : plus d'un millier d'objets et plusieurs centaines de monstres, sorts et pouvoirs,
  écrits en `.tres` — donc modifiables depuis l'éditeur, sans toucher au code.
- **L'éditeur** (`Scenes/Editor/`) : un atelier de cartes (`map_creator.tscn`), un éditeur de carte
  régionale (`editeur_de_region.tscn`, les biomes et **portes vers d'autres régions** peints à la souris sur
  l'image `fond_carte`, avec zoom molette, déplacement au bouton du milieu, variables principales, lieux et
  terrain de combat de la fiche) et des données (`editeur_de_donnees.tscn`,
  `editeur_de_table.tscn`) pour peindre donjons, terrains de combat (grille hexagonale ou carrée, zoom molette
  et déplacement), zones de terrain et de déploiement, et retoucher les `.tres` sans quitter Godot. L'arène de
  debug filtre ses missions et ses fiches terrain selon le mode choisi et change de mode sans reconstruire son
  écran.
- **Les tests** : **228 suites** dans `Tests/` (**1 655 essais**) qui vérifient les règles, y compris en
  retournant les réglages pour éprouver les deux cas.

Un projet de cette taille se règle par un fichier unique : `Engine/utils/constants.gd` — les prix, les
seuils, les délais, les formules de progression y vivent, et c'est là qu'on tourne un bouton pour voir
ce que ça donne.

## 4. Ce qui n'y est pas

- **Pas un jeu fini** : pas de menu de départ propre, pas d'installateur, pas de contenu pensé pour être
  joué de bout en bout. Les écrans existent, l'assemblage complet n'est pas fait.
- **Pas de promesse de compatibilité** : les données et les règles bougent encore beaucoup. **Une partie
  neuve est la règle** : rien n'est écrit pour rattraper une sauvegarde d'avant un changement.
- **Pas de traduction faite** : tout est écrit en français, y compris les noms des objets et des monstres.
  Le mécanisme est en place (`Traduction`, `Languages/`, la ligne de langue des options — voir §17),
  mais aucune langue n'est encore remplie.

## 5. Comment c'est organisé

```
Engine/        les RÈGLES — aucune mise en page, aucun écran. Un seul endroit par règle.
Scenes/        la PRÉSENTATION — hub, carte, donjon, combat, menu, service, et éditeurs (Editor/).
Resources/     les DONNÉES — objets, monstres, sorts, pouvoirs, classes, races, régions, quêtes, terrains.
Tests/         les suites de vérification et les harnais d'écran (lancer depuis l'éditeur).
Outils/        les outils d'import (compendium D&D, classeur d100, FE), les passes de données et
               l'extraction des textes à traduire (voir §17).
Languages/     les catalogues de traduction : un CSV par thème (interface-… et data-…), une colonne par langue (§17).
Docs/          les sources d'origine (VBA, XML) et les documents de conception.
Assets/        polices, fonds, portraits, icônes, sprites.
```

Dans `Engine/`, chaque dossier dit une chose :

| Dossier | Ce qu'il porte |
|---|---|
| `regles/` | les systèmes de règles et leurs résultats neutres |
| `fiches/` | ce qu'une entité, un objet, une capacité ou une case **est** |
| `combat/` | ce qui se passe pendant un combat, et ce qu'on en raconte |
| `tactique/` | le plateau : terrains, postures, déploiement, IA tactique |
| `quetes/` | le catalogue des quêtes et l'état de chacune |
| `objets/` | les affixes et les parchemins |
| `patrons/` | les capacités et événements de mission écrits en dur (patrons) |
| `artisanat/` | les recettes, et la règle qui les joue |
| `region/` | la carte, les voyages, les lieux, le commerce, le repos, le temple |
| `jeu/` | l'état d'une partie : équipes, temps, sauvegardes, options — et l'autoload `Son` (le portier du son) |
| `utils/` | les constantes (**le** fichier de réglages), la traduction des textes et les outils (dés, formules, fichiers) |

La règle de séparation est stricte : **une règle vit dans `Engine/` et ne sait rien de l'écran qui
l'affiche**. C'est ce qui a permis d'écrire les tests, et c'est ce qui permet d'en changer un morceau
sans casser le reste.

## 6. Essayer

Il faut **Godot 4** (version standard ou .NET, GDScript uniquement). Ouvrir le dossier comme projet,
puis lancer la scène principale ou une suite de tests depuis l'éditeur.

---

## 7. Le moteur, pièce par pièce

`Engine/` = **les règles et la logique des données**. Aucun écran, aucune couleur, aucune mise en page :
la présentation vit dans `Scenes/`. Une ligne par chose gérée, classée par objet. Aucun détail de
formule : pour ça, ouvrir le fichier nommé.

### Les trois règles d'or du dossier

- **Une règle = un seul endroit** qui la décide ; l'écran ne fait qu'afficher et appeler.
- **`GameConstants` porte le vocabulaire ET les réglages** : c'est le fichier qu'on édite pour régler le jeu.
- **Les valeurs sauvegardées sont des INDEX d'énuméré** : on n'insère jamais un membre au milieu d'un
  énuméré, on l'ajoute à la fin.

### 7.1 Les systèmes de règles (`regles/`)

- `ReglesCombat` — l'**interface** : la boucle de tours et l'IA demandent « que se passe-t-il ? » et
  appliquent la réponse.
- `ReglesD20` — jet vs classe d'armure, 1 naturel = échec, 20 naturel = touche et majore (×1,5), DD,
  sauvegardes, compétences, RM et résistance aux sorts.
- `ReglesD100` — le système « J-RPG » du classeur : attaque contre défense, sans classe d'armure.
- `ParametresD100` — les paramètres d'un pouvoir dans le d100, **ignorés** par le d20 (une capacité
  peut porter les deux jeux).
- `ProgressionD100` — courbe de montée A·n² + B·n + C × un tirage, et la croissance des PV.
- `ResultatAttaque`, `ResultatCompetence`, `ResultatDefenses` — les **résultats neutres** : les règles
  calculent, l'affichage s'en sert sans connaître une seule formule.
- Trois **éditions du d20** (les bases ; les règles sont grossièrement adaptées de la 5e) : 3e (tables et
  points de compétence), 4e (+niveau/2 partout), 5e (+bonus de maîtrise).
- **Deux écrans de combat** pour le même moteur : « classique » (tour par tour, première personne) et
  « tactique » (tour par tour, déplacements sur une grille). Le choix est un réglage de partie.

### 7.2 Le personnage (`FicheEntite`)

- Identité — nom, icône, sprite, **gabarit** (6 tailles, déduit de la dimension du sprite), classe,
  race, alignement, édition.
- Caractéristiques — 6 par système (FOR/DEX/CON/INT/SAG/CHA en d20 ; FOR/CON/AGI/DEX/INT/MEN en d100) ;
  les 4 autres existent aussi et attendent leur nom.
- Défenses — classe d'armure, **trois sauvegardes** (Vigueur, Réflexes, Volonté), résistance à la magie,
  résistance aux sorts, réduction et résistance par type de dégâts, **dissimulation** (%).
- Combat — niveau, initiative, dé de vie, PV / MP / SP (actuels et maxima), bonus d'attaque, bonus de
  dégâts, pénétration des sorts, **nombre d'attaques**, attaques de la **main secondaire**.
- Attaque naturelle (monstres) — dégâts, type, portée, statut infligé, arme tenue à deux mains.
- Économie du tour — `actions` (actions STANDARD, 1 par défaut) et `minor_actions` (actions MINEURES,
  1 par défaut) ; le déplacement garde sa propre réserve sur le plateau. Une capacité dit ce qu'elle
  dépense dans `FicheCapacite.type_action` (AUCUNE, MOUVEMENT, MINEURE, STANDARD).
- Magie — grimoire, **emplacements par niveau**, mana (MP/TP), vigueur (SP), capacités innées,
  **mémorisation**, sorts mémorisés, talents de classe, talents de race, dons, usages et coûts par capacité.
- Compétences — onze valeurs pour dix compétences (crochetage et désamorçage partagent la même entrée) :
  athlétisme, acrobaties, crochetage, désamorçage, discrétion, investigation, connaissances, médecine,
  perception, survie, personnalité.
- Progression des compétences — rangs et points (3e édition), degrés et choix (4e et 5e), expertises,
  maîtrises et kits de classe.
- Équipement — **14 emplacements** nommés (deux mains, torse, tête, épaules, bras, mains, taille, jambes,
  pieds, anneaux gauche et droit, amulette) + **30 cases de sac**. Un anneau se porte aux deux doigts ;
  le reste a un emplacement unique.
- Monstres — distance de combat, XP donnée, or, **table de trésor** (fiche pondérée ou table en propre),
  chance de trésor, tirages, **IA** (`ai_bit`, poids des pouvoirs), scripts d'IA.
- XP et montée — XP courante, autorisation de monter, choix en attente (dons, sorts, caractéristique).
- Tout total se lit **modificateurs compris** : base + objets + états + dons + édition, avec la règle de
  cumul qui tranche. Les objets d'une fiche sont **rendus uniques** : le `.tres` d'un objet sert de
  modèle partagé, jamais d'instance.
- Animations : idle, walk, attack, hurt, cast, die, dead (variantes possibles : attack2, attack3…).

### 7.3 Les classes et les races

- `DefinitionClasse` — dé de vie, progressions (attaque, nombre d'attaques, sauvegardes, mana, SP,
  emplacements de sorts), capacités apprises, choix de dons et de sorts, équipement de départ,
  prérequis, compétences de classe, plafond de niveau, style de magie, édition, caractéristique
  d'incantation, courbe d'XP, coût d'entraînement. Une classe **décide de ce qu'elle fait** : c'est elle
  qui sait si elle lance par mana, par emplacements, ou les deux.
- `DefinitionRace` — modificateurs de caractéristiques, résistances, dons raciaux, immunités, classes
  acceptées et plafond de niveau.
- `DefinitionsPersonnage` — le chargement : classes, races, backgrounds et sous-classes, **un dossier à
  la fois** (celui de la configuration), plus les monstres par édition. Chaque dossier est redirigeable
  (`dossier_backgrounds`, `dossier_sous_classes`, `dossier_regions`…). **Aucun repli en code** : les
  ressources des dossiers configurés sont la seule source ; un dossier vide est une erreur signalée et une
  classe absente n'a pas de définition. `DefinitionClasse.est_un_monstre` marque les classes de monstres
  (d20 et d100).
- `DefinitionBackground` — le passé d'un personnage : ce qu'il était avant d'embrasser sa voie, ses
  extras et ses compétences à la création.
- `DefinitionSousClasse` — un choix ouvert à un niveau donné, lu **en plus** de la classe : capacités,
  emplacements, sorts dus, choix de dons (`est_ouverte_a()`, `get_ids_capacites()`).
- Une progression s'écrit **en table OU en formule**, champ par champ (voir §15).
- Le catalogue : `Resources/Classes/d20_custom` (**5** proposées dans la configuration), `d20_DD5`
  (**11**, le compendium), `d100_ps4` (**15** : les dix héros et les cinq archétypes de monstres du
  classeur), `SRPG_FE` (**5**) ;
  `Resources/Races/d20_custom` (**5**), `d100_ps4` (**6**), `SRPG_FE` (**1**). L'énuméré `Classes` en
  compte **96** (classes, monstres et éditions).

### 7.4 Création et montée de niveau

- `CreationPersonnage` — créer un aventurier et l'**entraîner** (le centre d'entraînement n'est qu'un
  appelant).
- Trois **méthodes de caractéristiques** : base fixe + modificateurs, répartition de points, ou tirage.
- Trois **modes de montée** : immédiate, au repos, ou au centre d'entraînement (le mode est un réglage
  de partie).
- Quatre **façons de grandir** : pourcentages du d100, gains fixes, **points à répartir** (le joueur
  choisit), et le socle commun qui rend les gains nommés — plus `CroissanceParFormule`, une formule par
  caractéristique.
- À la montée : capacités apprises, dons et sorts proposés, augmentation de caractéristique, emplacements
  et usages qui suivent.
- Ouvrir un **roster** recalcule ce qui découle de la classe (sauvegardes, CA) : un `.tres` écrit avant
  une règle reste un modèle.

### 7.5 Les objets (`FicheItem`)

- Identité — identifiant, icône, nom, **nom non identifié** et état identifié ou non, description,
  **valeur en or**, jetable, revendable, poids, rareté (couleur d'affichage).
- Type : arme, armure, bouclier, accessoire, consommable, objet de quête, divers, trésor (+ deux
  réponses de boutique : aucun / tous).
- Inventaire — **empilable** avec pile maximale, emplacement, **maudit** (impossible à retirer sans sort).
- Restrictions — minimums de caractéristiques et de niveau, classes, races et alignements autorisés.
- Combat — type de dégâts et dé, **caractéristique qui s'ajoute** aux dégâts, durée, portée, statut
  infligé, statut porté, **propriétés d'arme** (versatile, finesse, légère), attaque qui touche tout le groupe.
- Bonus passifs une fois équipé — CA, plafond de Dextérité (armures), attaque, attaque des sorts, dégâts,
  les dix caractéristiques, les trois sauvegardes, RM, pénétration des sorts, dissimulation, magie,
  défense magique, résistances et réductions par type.
- Capacités liées — utilisation, **charges** (et destruction quand vidé), capacités octroyées, capacités
  sur touche, recharge journalière, chance de rupture (d100).
- `est_maudit`, `droppable` et `sellable` décident ensemble de ce qu'on peut faire d'un objet ; un objet
  de quête ne tombe pas et ne se revend pas.
- Types de dégâts : **28** dans l'énuméré commun — **15** pour le d20, **24** pour le d100 — plus
  « aucun » et « arme », qui ne sont pas des types réels.

### 7.6 Capacités, sorts et dons

- `FicheCapacite` — le pouvoir : catégorie (sort, compétence, don), actif ou passif, classe et race,
  système, niveau requis, coût et son montant, niveau d'emplacement, usages et taux de recharge.
- Son ciblage (8 cibles), sa portée (3 distances : mêlée, intermédiaire, longue), sa zone (donjon ou
  extérieur), sa durée, sa **forme de zone** (cône, ligne, cercle, anneau, carré…).
- Ses effets : ceux du lancement, plus ceux **en cas de touche** et **en cas d'échec**.
- Ce qu'il impose et ce qu'il retire : statut infligé, statuts soignés (ou tous d'un coup), immunités
  accordées, cible les morts, ne touche pas (`no_attack`).
- Sa touche : défense ciblée (CA, Vigueur, Réflexes ou Volonté), attaque de sort, résistance à la magie
  et aux sorts activables, modification de RM.
- Hors combat : sort de camp, **rituel** (camp seulement), téléportation (entrée du donjon ou lieu connu).
- Le d100 garde ses propres paramètres à côté des communs ; un poids d'IA et un effet visuel servent au combat.
- Huit **mécaniques de coût** : aucune, mana (MP), vigueur (SP), emplacement de sort, à volonté, par
  rencontre, par jour, **recharge** (usages qui reviennent au fil des tours).
- ⭐ **Trois mots à ne pas confondre** sur une attaque : `basic_attack` = une **attaque de monstre**
  (elle roule son jet de touche — c'est ce que l'importeur écrit sur le bestiaire), `is_spell_attack` =
  un **sort** à jet d'attaque, `no_attack` = la seule façon légitime de dire « touche sans dé ».
- `EffetCapacite` — le verbe : **20 types d'effet** (dégâts, soins, renfort, malus, dissipation, dégâts
  d'arme en pourcentage, exécution, état, riposte, immunités, invocation, objet, drain, protection
  magique, soin d'état), **71 cibles**, 4 durées (instantané, tours, heures, permanent).
- Une cible peut être une valeur, une caractéristique, une sauvegarde, une compétence, une quantité
  globale (« toutes les caractéristiques », « tous les jets », « toutes les sauvegardes ») ou une défense.
- Le **DD** se calcule (base + caractéristique + croissance), la cible `DD` n'est que le bonus ;
  l'attaque des sorts est un total à part. Trois **modes de cumul** : selon la source (défaut), toujours
  cumulable, ou jamais (un objet prend la place d'un état).
- `CatalogueCapacites` — identifiant → ressource : une classe ne retient que des identifiants.
- Les **dons** sont des capacités passives : valeur fixe exigée, ou tirée d'une caractéristique (le
  moine et sa Sagesse).
- `EffetConditionnel` + `BonusConditionnels` — les **effets conditionnels** (un bonus contre un type de
  créature, une catégorie d'arme, une école) : la donnée vit sur la fiche
  (`FicheItem` / `FicheCapacite.effets_conditionnels`), la lecture au coup est dans `BonusConditionnels`.
- `PatronsDeCapacite` (`Engine/patrons/`) — les capacités codées en dur : le carrefour unique, une seule
  porte pour les deux écrans.

### 7.7 Les états (`Statut`, `Statuts`)

- **35 états au catalogue** (`Resources/Statuts/*.tres` ; l'énuméré `States` en déclare 41, les autres
  valeurs restant libres) : sommeil, poison, paralysie, défense, hâte, lenteur, étourdissement,
  confusion, charme, mort, cendres, aveuglement, sceau, pétrification, fatigué, épuisé, rompu, dégâts
  continus, maladie, deux états libres à scripter, bénédiction, bouclier, peau de pierre, peau de
  flammes, régénération, rage, affaiblissement, peur, malédiction, flou, dissimulation, caché…
- Un état est une **définition** ; ce qu'un personnage a en ce moment vit dans sa fiche.
- Un état porte des **effets**, une durée, et dit s'il est favorable ou subi, s'il bloque l'action, s'il
  bloque la magie, s'il se dissipe en fin de combat, s'il est réservé aux morts. Il peut aussi demander un
  **jet pour résister à son tic** (d100 : une caractéristique contre un seuil ; d20 : un type de sauvegarde
  contre un DD) — ce jet **ne guérit pas**, il écarte l'effet pour la période.
- **Immunités** par fiche, et franchise par **famille** (soigner un état soigne ses variantes).
- La **fatigue** du personnage s'exprime par les mêmes états (fatigué, épuisé, rompu) — le palier se
  calcule, il ne se pose pas à la main.

### 7.8 Appliquer un effet

- `ApplicationEffets` — la règle écrite **une fois** pour tout ce qui n'est pas un pouvoir : pièges,
  placeables, événements. Les **deux écrans de combat** passent par elle, elle-même appelée par
  `ActionsDeCombat`.
- Les dégâts passent par les résistances, la réduction et l'**absorption** ; une absorption au-delà de
  100 % transforme les dégâts en soins.
- Les PV temporaires sont un **emprunt** : crédités au-dessus du maximum, retirés à l'échéance.
- Les **paliers** d'encombrement et de fatigue sont des malus qui empruntent le chemin des états :
  tout total les voit.
- Les résistances du d100 sont **multiplicatives** : 1 normal, 0,5 résiste, 1,5 vulnérable, 0 ne fait rien.
- Chez lui, Bio, Mécanique et Mort-vivant ne sont pas des éléments mais des **natures** : un pouvoir
  « Mech » ne touche que les machines, un « Bio » que le vivant.
- `ResultatEffets` — ce qu'une application a produit, **en phrases et en chiffres** : l'écran lit ce dont
  il a besoin, il ne recompte rien.

### 7.9 Le butin

- `Butin` — le bloc de butin écrit une fois, pour **les monstres ET les placeables** (un coffre, une
  tombe, un autel).
- `FicheTresor` — une table nommée, à entrées **pondérées**, réutilisable (butin par défaut d'une
  créature, ou coffre de l'étage).
- Une créature peut porter une fiche de trésor, une table en propre, ou les deux, avec chance de trésor
  et nombre de tirages.

### 7.10 Le donjon

- `FicheNiveau` — un étage : sa **carte** (une grille de codes), son **temps par pas**, son taux de
  rencontre par pas, ses **rencontres fixes**, ses **événements de case**, sa table de rencontres, sa
  **palette de placeables**, ses **fonds de combat** et ses **connexions** aux étages voisins (avec la
  case et l'orientation d'arrivée).
- Ses **textures 2.5D** : mur, torche, porte, porte verrouillée, escalier qui descend, escalier qui
  remonte, sol, plafond.
- `CodesDonjon` — le **seul** endroit qui dit ce que veut dire un code de case, et qui les lit **par
  famille** et non par préfixe. Les codes : `#` mur, `#T` torche, `.` sol, `P` porte, `PV` porte
  verrouillée, `S` escalier qui descend, `M` escalier qui remonte, `C` coffre, `E` sortie, `B` boss,
  `T` téléporteur.
- Une case = un mot : un code peut faire une, deux ou trois lettres, ce qui laisse de la place pour
  multiplier objets et variantes. `CaseDonjon` lit une case **quelle que soit son écriture**.
- `Fouille` — les choses cachées (pièges, passages secrets) et **deux façons** de les trouver : le check
  passif, qui donne un indice à chaque pas, et l'inspection active.
- `Piege` et `FichePiege` — un piège déclaré dans la carte ou porté par une ressource ; **un piège révélé
  ne se déclenche plus**.
- `Serrure` — portes et coffres fermés à clé, ouverts par crochetage.
- `FichePlaceable` — tout ce qui se trouve sur une case : coffre, autel, statue, levier, dalle, porte.
  Ses sons (groupe Audio) : `son_usage` (coffre, levier, autel — et la porte qu'on franchit),
  `son_verrouille` (essayer d'ouvrir alors que le verrou tient) et `son_piege` (le piège qu'il porte se
  déclenche).
- `Usage` — ce qu'un placeable **fait** quand on l'active, dans le vocabulaire des effets.
- **Les portes** se franchissent par le **geste E** (`Activer / Ouvrir`), même déverrouillées : la **marche ne
  traverse plus** une porte (elle refuse le pas et rappelle la touche ; le bouton E s'allume devant une porte).
  Le geste fait **avancer sur la case de la porte** si elle est déverrouillée (serrure cédée dans
  `serrures_ouvertes`, ou clé requise possédée), sinon il dit qu'elle tient et joue son **son de verrou**.
  Franchir joue le **son de la porte** (voir §7.25).
- **Le verrou passe avant le piège** : un placeable verrouillé ET piégé **refuse** le geste sans déclencher
  son piège ; une fois déverrouillé, l'usage suivant joue le piège (une seule fois, mémoire dans
  `GameState.pieges_declenches`) **puis** applique l'usage. Un coffre piégé déclenche son piège au moment où on
  l'ouvre (crocheté, enfoncé ou par E). Un piège de placeable déjà repéré se désamorce par `Autres actions`
  avant d'utiliser.
- `FicheRencontre` — **la fiche de rencontre unique du jeu** (donjons, événements de voyage, sites,
  `Resources/Encounters`) : des rencontres pondérées, chacune avec ses groupes (fiche, minimum, maximum,
  distance), **et son bloc de trésor** (or, chance des objets, tirages, objets pondérés) qui s'ajoute aux
  dépouilles des rencontres aléatoires.
- `Butin` — **la règle unique du butin** : l'or tombe toujours, la chance ne gate que les objets, une
  entrée « toujours » tombe sans tirage, un poids de 0 écarte une entrée. Le même bloc de champs sur
  `FicheEntite`, `FichePlaceable`, `FicheRencontre` et `DonjonEtage`.
- `ButinDuCombat` — les trois chaînes de priorité, écrites là une seule fois : coffre/événement
  (`FichePlaceable` → niveau), rencontre aléatoire (`FicheRencontre` en plus des dépouilles), boss
  (`FichePlaceable` → `FicheEntite` → trésor du niveau en repli seulement s'il n'y a rien avant).

### 7.11 Le combat

- `ActionsDeCombat` — **le vocabulaire et la règle d'un tour, sans une ligne d'écran** : choisir une
  cible, lancer un pouvoir, frapper, se cacher, se défendre, utiliser un objet, attendre. Les deux écrans
  l'appellent au lieu de décider à sa place.
- **Un jet de touche commande tous les effets de base** (`lancer_une_capacite`) : quand la capacité demande un
  jet de touche — `is_spell_attack`, attaque de base (`basic_attack`), ou pouvoir du classeur dont les
  `parametres_d100` déclarent une touche — et qu'il **rate**, seuls les `effets_miss` partent : `effets` et
  `effets_hit` sont écartés, comme l'état et l'effet secondaire. Une capacité sans jet de touche (`no_attack`,
  soin, zone) garde ses effets de base. Sans cette porte, un sort d'attaque comme Fire Bolt infligeait ses
  dégâts même raté (30 déc. 2026).
- `IaDeMonstre` — le choix d'un monstre, écrit **une seule fois** pour les deux écrans : les pouvoirs
  autorisés par ses `ai_bit`, le poids de chacun, le repli sur ses attaques de base.
- `IaSpecifiques` — les patrons de monstre du classeur VBA (les « SC_… »).
- `JournalDeCombat` — **le journal écrit une seule fois** : la ligne d'attaque, le détail d'un coup, le
  détail d'un effet secondaire (d100) et d'un jet de sauvegarde (d20), les bilans d'un rapport.
- `FinDeCombat` et `RapportDeFin` — ce qu'une fin de combat **donne** (expérience, montées, butin,
  dépouilles, or) et **en dit**, en chiffres et en phrases.
- `EffetsVisuels` et `FondsDeCombat` — jouer et orienter un effet visuel, choisir le fond : deux règles
  sorties de l'écran parce qu'elles ont maintenant **deux clients** (le classique et le plateau).
- `GroupeEnnemis` — accueillir un monstre : toujours dupliqué du catalogue, équipement synchronisé,
  objets rendus uniques. `DispositionCombat` et `ZoneDePoseCombat` disent où poser et où se tenir.
- `Discretion` — se cacher : le jet, l'état, et le fait qu'un caché n'est **pas choisi** comme cible (voir §14).
- `Charge` et `Fatigue` — voir §7.13.
- `LancementsDeCamp` — les pouvoirs qu'on lance **hors combat** (au camp du donjon et depuis la fiche) :
  une seule règle, deux écrans.
- `ResultatEffets` — ce qu'une application d'effets a produit, **en phrases et en chiffres**.
- `AnimationsDeCreature` — quelle animation jouer pour une créature, et de combien décaler son dessin.
- `IconesDesActionsDeCombat` — les icônes des actions de combat et leur seul vrai chemin.
- `ApercuDuCoup` + `ChancesDeToucher` — ce qu'un coup va donner, sans lancer les dés, et la chance de
  toucher en pour cent pour tous les systèmes. `BonusConditionnels` y ajoute les effets conditionnels.

### 7.12 Le combat tactique et le stratégique (`tactique/`)

Le plateau est un **second écran**, pas un second moteur : il lit les mêmes fiches, les mêmes règles et
le même journal. Ce qui lui est propre :

- `PlateauTactique` — les cases, les distances, les chemins, les zones.
- `FicheTerrainCombat`, `TerrainsDeCombat` — un terrain de combat : son **mode** (`mode`, `Mode.STRATEGIQUE`
  = grille carrée / `Mode.TACTIQUE` = grille hexagonale du combat d'armée ; `get_geometrie()` et
  `creer_plateau()` le suivent), sa grille (`largeur`, `hauteur`), ses murs (`murs`), ses terrains
  difficiles (`couts`), ses **types de terrain peints** (`cases`, `Vector2i` → `FicheTypeDeTerrain`), et son
  **dessin** facultatif : soit l'image `fond`, soit une **scène peinte** `scene_peinte` (de simples
  `TileMapLayer`, qui remplace l'image en jeu — le même modèle que `FicheRegion.carte_peinte` / `fond_carte`).
  Pour un terrain stratégique, cette scène peinte porte aussi les camps (nœuds `EquipeDeNiveau`, ennemis,
  zones), que `CarteStrategique.mission_de` lit sans jamais leur prendre le terrain. Le catalogue lit **les
  sous-dossiers récursivement** (`TerrainsDeCombat.chemins`, `get_tous()`) : on y range les terrains par mode
  (`Strategiques/`, `Tactiques/` dans `Resources/TerrainsCombat`), et l'éditeur de terrain de combat lit le
  même lister.
- `FicheTypeDeTerrain`, `TypesDeTerrain`, `EffetsDuTerrain` — les **types de terrain** :
  ce qu'une case fait à qui marche dessus (prix de déplacement, effets au tour, événements), lus par
  `EffetsDuTerrain`. Les types d'une carte de combat vivent dans sa fiche (`FicheTerrainCombat.cases`) :
  aucun nœud de terrain n'est posé dans une scène.
- `DeploiementTactique`, `ZoneDeDeploiement`, `EquipeDeNiveau` — où chacun commence, dans quel ordre on
  joue, et ce que le niveau accorde au joueur (sa zone de déploiement, ses unités).
- `PosturesDeCombat` — la posture d'une créature (à distance, mêlée, corps à corps) : elle pèse dans le
  choix des pouvoirs (leur portée et leur zone).
- `IaTactique`, `ChoixDesPouvoirs` — le choix du tour sur le plateau.
- `ReglesTactiques` — ce qu'une créature apporte au plateau, et dans quel ordre on joue.
- `ReglesStrategiques` (`regles/`) — la variante « SRPG » : toucher et critique en pour cent, plancher
  des dégâts à zéro.
- `CarteStrategique`, `UniteStrategique`, `FicheMission` — **la fiche terrain contient tout**, la mission s'y
  lie (`FicheMission.terrain`) : `CarteStrategique.mission_de(fiche)` en fait une mission SANS script (la copie
  du terrain + les camps de sa scène peinte), et `CarteStrategique.mission_complete(mission)` recouvre cette
  base de ce que la mission a écrit — identité, objectif, camps, et `script_de_mission` pour ses événements.
  La scène de `Scenes/Maps/Strategiques/` ne porte aucun script et ne référence aucune fiche : c'est
  `FicheTerrainCombat.scene_peinte` qui la désigne. Les dimensions, murs, coûts et types viennent TOUJOURS de la
  fiche ; la scène ne donne que ses camps, ses places, ses zones et le décalage de son rectangle de tuiles.
  `UniteStrategique` recueille les unités posées sur la scène. Les missions se rangent par sous-dossiers
  (`Resources/Missions/Strategiques/`, `Tactiques/`…), lus récursivement par `GameConstants.fichiers_de`.
  L'arène de debug (`Scenes/Debug/combat_debug.gd`) liste les **missions** et les **fiches terrain** du mode
  courant : en tactique seulement les tactiques, en stratégique seulement les stratégiques (les listes sont
  masquées en classique). Changer de mode ne reconstruit plus l'écran : il rafraîchit les deux listes depuis
  des catalogues déjà lus et gardés en références, ce qui ramène la bascule à quelques millisecondes. La case
  **« Nb »** de la troupe suit le même partage : en tactique elle range plusieurs créatures sous un même pion
  (`FicheEntite.nombre_dans_l_unite`), en stratégique elle engage autant d'**unités individuelles** (une copie
  chacune, comme la quantité d'un groupe ennemi) ; elle se cache en classique.
  Choisir une fiche terrain charge ses données et sa scène/image sans aucun script (combat de test), choisir
  une mission pose sa fiche terrain.
- `PatronsDeMission` (`patrons/`) — les événements de mission écrits en dur, le carrefour unique.

### 7.13 Encombrement et fatigue

- `Charge` — **chaque système compte à sa façon** : le d20 pèse en kilos (sac + équipement), le d100
  compte les objets.
- `PalierCharge` — des seuils en **ratio** de la charge libre (et non en kilos), chacun avec ses malus
  d'attaque et de défense. Seuils mesurés : d20 encombré à **2,5** fois, surchargé à **5** fois ; d100 à
  **8** et **15** objets.
- `Fatigue` — **le d20 seulement** : le d100 l'ignore complètement. Elle monte en marchant, contre une
  référence de Constitution, et se plafonne. Trois seuils (à lire dans `GameConstants`, pas ici) :
  fatigué, épuisé, rompu — le dernier double les dégâts subis.

### 7.14 Les régions et les voyages (`region/`)

- `FicheRegion` — la carte d'une région, son échelle, sa table d'événements de route, ses lieux et ses portes ;
  son champ `terrain_combat` est une **référence** vers une `FicheTerrainCombat` (ou `null`).
- `EditeurDeTerrainCombat` (`Scenes/Editor/editeur_de_terrain_combat.gd`, avec `canevas_de_terrain_combat.gd`,
  aussi par F10 dans le menu de debug) — peindre une `FicheTerrainCombat` à la souris sur son **plan de
  travail** : la scène peinte `scene_peinte` rendue dans un `SubViewport` si elle existe, sinon l'image `fond`,
  sinon un aplat. La grille suit le **mode** de la fiche : **carrée** en stratégique, **hexagonale**
  (`GrilleHexagonale`) en tactique ; le sélecteur `MenuMode` change ce mode et le canevas suit. On y peint les
  **types de terrain** (`cases`, palette de `TypesDeTerrain`), les **murs** (`murs`) et les **coûts**
  (`couts`) ; le panneau règle `id`, `nom`, `mode`, `largeur`, `hauteur` (`modifier_le_champ()`,
  `redimensionner()` — abandonne ce qui dépasse), et « Enregistrer » (Ctrl+S) réécrit le `.tres`. Le canevas
  est dans un conteneur à défilement et se règle à la **molette** ou aux boutons `Zoom −` / `Zoom +`
  (`regler_le_zoom()`, mêmes bornes que le `map_creator`) ; le **bouton du milieu maintenu** (ou Espace +
  clic gauche) déplace le plateau dans sa fenêtre (`defiler_la_carte`), comme dans le `map_creator`. En jeu,
  `scene_peinte` remplace `fond`, et le combat lit la **référence** `FicheRegion.terrain_combat` (une
  `FicheTerrainCombat`) quand il n'y a pas d'étage de donjon — un étage référence lui aussi la sienne
  dans `DonjonEtage.terrain_combat`.
- `EditeurDeRegion` (`Scenes/Editor/editeur_de_region.gd`, avec `canevas_de_region.gd`) — peindre les
  **biomes** d'une `FicheRegion` à la souris sur son image `fond_carte` : la donnée écrite est `biomes_cases`
  (la même que lit `FicheRegion.get_biome`). Le canevas convertit le clic en case hexagonale ; il est dans un
  conteneur à défilement et se règle à la **molette** ou aux boutons `Zoom −` / `Zoom +` (`regler_le_zoom()`).
  Le **bouton du milieu maintenu** (ou Espace + clic gauche) déplace la carte dans sa fenêtre
  (`defiler_la_carte`), ce qui rend accessibles les cases hors de la vue une fois zoomé.
  Le panneau « La fiche de la région » règle aussi les **variables principales** de la fiche — identité (`id`,
  `nom`, `description`), grille hexagonale (`largeur_grille`, `hauteur_grille`, `taille_hex`,
  `cout_heures_par_case`), événements de voyage (créneaux, chances d'événement majeur et chances
  d'événement mineur — la « route calme » — jour/nuit) et `terrain_combat` (la liste
  directe des `FicheTerrainCombat` du catalogue) — par `modifier_le_champ()` / `redimensionner()`. Les
  **lieux** (`FicheRegion.sites`) se placent à la souris : on choisit un lieu dans la liste, le clic gauche
  écrit sa `FicheSite.case_carte` (clic droit ou Échap pour annuler), le canevas dessine chaque lieu à sa case,
  et « Enregistrer » réécrit aussi le `.tres` propre du lieu déplacé (`Resources/Sites/<id>.tres`) — un lieu
  resté à sa place n'est jamais réécrit. Les **portes vers d'autres régions** (`FicheRegion.liaisons`, des
  `FicheSite` de type `LIAISON`) s'ajoutent, se sélectionnent et se posent d'un clic sur leur case de départ ;
  leurs menus choisissent la région cible et le **point d'arrivée** (`site_arrivee` : un lieu ou une route de
  la région visée, les deux sont des `FicheSite`) parmi les régions du dossier (`dossier_des_regions`).
  `avertissements()` signale une porte sans identifiant, sans cible connue, hors grille, vers une arrivée
  inconnue. Le canevas dessine chaque porte (losange et nom) à sa case. À l'arrivée en jeu, le point désigné
  par `site_arrivee` l'emporte (on s'arrête sur un lieu, on se tient sur une route) ; s'il est vide, la porte
  de retour automatique, sinon le lieu de départ de la région.
- `CarteRegionale` — le pont d'une **carte régionale peinte** (`Scenes/Maps/Regions/*.tscn`) : la scène n'est
  QUE le dessin (`TileMapLayer` hexagones, affichés à la place de l'image `fond_carte` quand la région la
  déclare dans `FicheRegion.carte_peinte`) ; les terrains, eux, restent toujours `biomes` + `biomes_cases`.
- `DefinitionsRegions` et `DefinitionsSites` — les régions et les lieux, listés depuis leurs dossiers.
- `PointInteret` — un lieu remarquable de la carte, avec ce qu'on y trouve.
- `FicheSite` — un point de carte (ville, donjon, point d'intérêt) ou une route vers une autre région
  (`type == LIAISON`) : ce qu'on y trouve, ses services, ses entrées, ou sa `region_cible`, son `site_arrivee`
  et ses `heures`.
- `Voyage` — distance, heures de marche (une échelle transforme les pixels en heures), étapes, et le
  risque de la nuit.
- `EvenementVoyage` — ce qui peut arriver en route : rencontre, mauvaise surprise, combat, objet trouvé —
  ou, dans le dossier `Minor/`, une épreuve de compétence avec son gain (`competences`, `dd`, `gain`).
- `EvenementsVoyage` — le catalogue des événements, lu dans le dossier déclaré par la partie
  (`ConfigurationPartie.dossier_evenements_voyage`, `Major/` et `Minor/`) ; un autre jeu peut donc avoir
  ses propres événements.
- `TempsJeu` — l'horloge : jour et heure, avance en minutes (pas, fouille, geste, étape), nuit et aube.
- `EntreesDonjon` — les points `E` **débloqués**, retenus par la partie (donjon + coordonnées) et non par
  l'équipe.
- `CatalogueObjets` — retrouver un objet par son identifiant (voir §13).

### 7.15 Les équipes et les lieux

- `PartyData` — une équipe : son nom, son **statut**, son **lieu**, son étage de donjon.
- `GameState` — jusqu'à **4 équipes** et **20 personnages** ; l'équipe active, le lieu de chacune,
  l'équipe par membre.
- Passages : envoyer en exploration, rappeler à l'auberge, parquer, reprendre, sortir sur la carte,
  placer dans un donjon. **Un seul chemin** déplace une équipe (la téléportation) ; un trajet n'est pas
  un lieu.
- Transfert et séparation d'un membre entre équipes, avec les raisons de refuser (c'est le **lieu** qui
  juge, pas le statut).
- Les **morts vont en dernière ligne** ; retirer un membre et dissoudre une équipe ne se font qu'au bon
  endroit. Personnages disponibles à l'auberge, équipes au même endroit, texte de l'endroit.

### 7.16 L'économie

- `FicheBoutique` — la **définition** d'une boutique : ce qu'elle vend, ses prix, ce qu'elle rachète.
- `Boutique` — son **état** : ce qu'il lui reste en rayon et ce qu'on lui a vendu, d'une visite à l'autre.
- `Marche` — les prix d'achat et de revente, en un seul endroit ; l'écran du marchand ne fait que présenter.
- Rien n'écrit l'or directement : les transactions passent par les règles, qui rendent un compte rendu.

### 7.17 Le repos et l'hébergement

- `Repos` — quelles qualités existent, ce qu'elles coûtent et ce qu'elles rendent ; les seuils ici, les
  prix dans `GameConstants`.
- `QualiteRepos` — une qualité d'hébergement : sa part de PV et de magie, ses emplacements, ses usages,
  son ratio de fatigue. **Quatre qualités** : écurie, dortoir commun, chambre privée, suite seigneuriale.
- **Deux modes de repos** réglables par partie : **au jet** (dés + modificateur de Constitution) ou **au
  pourcentage** (part du maximum).
- Ce que le repos ne fait pas : **il ne soigne ni les états ni la mort** — pour les blessures il y a
  l'auberge, pour le reste un temple.

### 7.18 Le temple

- `ServicesDuTemple` — les **sacrements** : ce qu'un prêtre rend contre de l'or, sans une ligne de
  présentation. Les sacrements sont des `FicheSacrement` rangées dans le dossier déclaré par la partie
  (`ConfigurationPartie.dossier_sacrements`, ex. `Resources/Sacrements`). **Dix** aujourd'hui : bénédiction,
  protection, soin, poison, maladie, malédiction, identification, résurrection, miracle, réparation du drain
  de niveau. Leurs textes sont des données (`sacrement/<id>/nom`, `/description`, `/refus` dans
  `data-sites.csv`).
- Une maladie se soigne **par famille** ; une majoration de prix est possible selon le lieu (un champ du
  site, pas une constante).

### 7.19 L'artisanat, les affixes et les parchemins

- `Artisanat` — **les règles de l'atelier** (jet, paiement, matériel consommé même en cas d'échec) ;
  les recettes sont des `FicheArtisanat` rangées dans le dossier déclaré par la partie
  (`ConfigurationPartie.dossier_artisanat`, ex. `Resources/Artisanat/d20`). Un dossier VIDE désactive
  l'artisanat : aucune recette, aucun fabricant au camp. Le texte d'une recette est une donnée
  (`artisanat/<id>/nom`, dans `data-items.csv`).
- `Affixes` et `FicheAffixe` — le catalogue des **préfixes et suffixes** et le générateur d'objets
  enrichis : un objet de base plus des propriétés aléatoires, tirées d'un catalogue de raretés.
- `Parchemins` — **deux gestes, un seul jet** (celui de la caractéristique d'incantation) : **lancer** le
  sort écrit sur l'objet, ou **recopier** le parchemin dans son grimoire.

### 7.20 Les quêtes (`quetes/`)

- `FicheQuete` — une quête : ce que le tableau des contrats propose, ce qu'il faut faire, ce que ça
  rapporte. C'est une **donnée pure** : ajouter une quête ne demande aucune ligne de code.
- `ObjectifQuete` — la partie paramétrable d'une quête : **le type** (une valeur de
  `GameConstants.TypeObjectif`), la cible, et la quantité.
- `Quetes` — le catalogue, l'état, et **une seule porte d'entrée** : `signaler`. Tous les faits qu'une
  quête peut demander (créature tuée, case explorée, coffre ouvert, piège désamorcé, objet fabriqué, lieu
  utilisé…) entrent par là, et le journal des quêtes (`Scenes/Commun/journal_des_quetes.gd`) n'affiche que
  ce que la règle a décidé. Le titre, le résumé et le texte affichés passent par `Traduction.texte_de`
  (`quete/<id>/nom`, `/resume`, `/texte` dans `data-quests.csv`).

### 7.21 La partie, les réglages et les sauvegardes

- `ConfigurationPartie` — **un jeu, c'est une configuration** : système de règles, dossiers lus (classes,
  races, roster, artisanat, événements de voyage), mode de montée, méthode de caractéristiques, mode de repos,
  écran de combat ; une seule est active et elle s'annonce au chargement. Un `dossier_artisanat` vide
  désactive l'artisanat ; un `dossier_evenements_voyage` vide retombe sur le dossier d20 du projet.
- `Options` — les réglages du **joueur**, ceux qui valent pour les parties à venir ; ils vivent dans
  `user://options.cfg` et **jamais** dans une sauvegarde.
  La langue du jeu en fait partie (`CLE_LANGUE`) : c'est la seule qui s'applique tout de suite, et
  elle est relue au démarrage (voir §17).
- `SaveData` — le format d'une sauvegarde.
- `GameState` — sauvegarder, charger, lister, renommer, copier, supprimer ; résumé d'un emplacement ;
  slot le plus récent ; dossier de sauvegardes paramétrable.
- Une sauvegarde écrit ses objets **en entier** et **synchronise les états** des personnages (les états ne
  sont pas exportés tels quels).
- Une nouvelle partie part de la guilde du roster, applique l'or et le niveau de départ, et remet tout à
  zéro proprement. ⚠️ **Il n'y a aucune migration** : les règles s'écrivent pour une partie neuve.

### 7.22 Les réglages (`GameConstants`)

- Ce qui se règle **en haut du fichier**, sans toucher à la logique : or et niveau de départ, plafonds
  (4 équipes, 20 personnages, 500 niveaux), cases de sac, critique, bonus à deux mains et de main secondaire.
- Les **prix** (auberge, temple) et les **ratios de repos**, la courbe de fatigue, la durée des gestes et
  l'échelle de la carte.
- Les méthodes de caractéristiques et leurs jets, le DD de base, les statistiques de chaque système, les
  résistances par système.
- **48 énumérés** et leurs tables de noms : classes, races, alignements, types d'objet, types de dégâts,
  emplacements, cibles d'effet, états, coûts, formes de zone, raretés d'affixe, objectifs de quête…
- Deux mondes de vocabulaire suivent le système : la réserve de magie s'appelle **MP** ou **TP**, la
  défense **CA** ou **Déf**, l'attaque **Attaque** ou **Att** — le champ, lui, ne change pas.

### 7.23 Les utilitaires (`utils/`)

- `DiceUtils` — la notation de dés (« 2d6+3 »), la valeur **ou la moyenne** d'une expression, l'arrondi du
  banquier, le tirage **pondéré** ; l'avantage et le désavantage s'écrivent dans la formule.
- `Formules` — **les formules du jeu et le niveau dedans** : un utilitaire partagé, à appeler pour toute
  formule de progression neuve (voir §15).
- `FileUtils` — lister les fichiers d'un dossier, par extension.
- `GameConstants` — les aides de lecture : nom d'une classe, d'une race, d'un emplacement, d'une cible
  d'effet, d'une caractéristique, d'une compétence, d'un système.
- `MenusDeLInspecteur` — les menus déroulants de l'inspecteur, calculés depuis leur catalogue.
- `Portraits` — les portraits des personnages.
- `CatalogueDeDonnees` — les familles de données du jeu, et le dossier et le script de chacune.
- `Traduction` — le point de passage des textes à traduire (`texte`, `texte_formate`, `texte_de`), les clés
  des fiches (`cle_de_donnee`, suffixées selon le dossier : `_wiz`, `_ps4`), la liste des langues et la langue
  courante (voir §17).


### 7.24 Les écrans et les éditeurs (`Scenes/`)

La présentation ne décide rien : chaque écran lit `Engine/` et appelle ses règles.

| Dossier | Ce qu'il porte |
|---|---|
| `Battle/` | `combat.gd` (écran classique), `combat_tactical.gd` (plateau), `popup_du_coup.gd` (l'aperçu d'un coup) |
| `Dungeon/` | `dungeon.gd` (le donjon case par case), `vue_couloir.gd`, `menu_camp.gd` |
| `Hub/` | `town_hub.gd`, auberge, taverne, marché, temple, entraînement, fiches et tableaux |
| `World/` | `worldmap.gd` — la carte, le voyage, les événements de route |
| `Commun/` | `panneau_de_la_partie.gd`, `gestion_equipe.gd`, journal des quêtes, listes de préparation |
| `Menu/` | menu principal, options, emplacements de sauvegarde |
| `Debug/` | l'arène de préparation (`combat_debug.gd`), l'éditeur de combattant, le menu de débogage |
| `Editor/` | l'atelier de cartes (`map_creator.gd`, `grille_de_carte.gd`), l'éditeur de carte régionale (`editeur_de_region.gd`, `canevas_de_region.gd`), l'éditeur de terrain de combat (`editeur_de_terrain_combat.gd`, `canevas_de_terrain_combat.gd`) et l'éditeur de données |
| `Maps/`, `Units/` | les scènes de carte et d'unité, sans script à elles |

- **Le journal de la carte défile jusqu'à sa dernière ligne** : `worldmap.gd::_afficher_journal` appelle
  `_mettre_le_journal_en_bas.call_deferred()` (le `ScrollContainer` `Defilement`, barre lue après la mise en
  page) — même geste que le journal du donjon ; les journaux de combat ont `scroll_following = true` dans leur
  scène. Un journal court reste en haut.

### 7.25 Le son et la musique (`Son`)

- **Le principe** : comme les effets visuels (`FicheCapacite.effet_visuel`), une fiche porte un `AudioStream`
  (`@export`), et **sans donnée rien n'est joué**. Aucune liste de noms de fichiers, aucun chemin dans un
  écran ; les `.tres` du projet restent silencieux tant qu'un flux n'y est pas déposé à la main.
- `Son` — le **portier**, un autoload comme `GameState` (`Engine/jeu/son.gd`) : c'est le seul à posséder les
  `AudioStreamPlayer`, et il survit donc aux `change_scene_to_file` (sans lui, chaque changement d'écran
  couperait la musique net). Trois lectures :
  - la **musique de contexte** — `jouer_musique(flux)` : un seul lecteur, le MÊME flux redemandé ne redémarre
    pas (la musique d'une ville continue entre le hub, l'auberge, le marché, le temple et l'entraînement), et
    `null` fait silence ; elle **boucle** (ville, carte, donjon, combat, menu) ;
  - la **musique d'événement** (courte) — `musique_d_evenement(flux)` : fondu sortant de la musique de fond,
    l'événement joue **une fois** (non bouclé), la musique remonte en fondu (fondu-remplacement-reprise) ; une
    musique de contexte demandée pendant l'événement l'annule ;
  - les **effets** — `jouer_son(flux)` : un pool de `SON_LECTEURS_EFFETS` lecteurs, en parallèle ; et
    `jouer_son_sur_la_musique(flux)` pour un son long posé par-dessus la musique (les deux repos) : la musique
    de fond descend à `GameConstants.SON_VOLUME_SOUS_UN_SON_DB` en fondu le temps que le son joue, puis remonte
    à son niveau d'avant quand il a fini.
  **Le focus** : seule la perte du focus de l'**APPLICATION** (alt-tab, un clic dans une autre application —
  `NOTIFICATION_APPLICATION_FOCUS_OUT/IN`) gèle la musique, qui reprend au retour à la même position. Les
  sous-fenêtres du jeu (un dialogue de choix, un `PopupMenu`, un `ConfirmationDialog`) envoient
  `NOTIFICATION_WM_WINDOW_FOCUS_OUT/IN` alors que l'application garde le focus : elles ne touchent PAS la
  musique (les écouter la mettait en pause à chaque menu, sans jamais la reprendre — 30 déc. 2026). La reprise
  ne teste jamais `lecteur.playing` : un lecteur gelé par `stream_paused` ne répond plus `playing`.
- **La boucle** : les musiques du projet sont importées avec `loop=false` dans leur `.import`. `Son` pose donc
  la boucle **à la lecture** (`_mettre_la_musique_en_boucle`) pour toute musique de contexte —
  `AudioStreamMP3`/`AudioStreamOggVorbis.loop = true`, `AudioStreamWAV.loop_mode = LOOP_FORWARD` avec
  `loop_end` à la fin du flux (sans quoi `AudioStreamWAV` ne boucle pas) — et la retire pour une musique
  d'événement (`_mettre_la_musique_hors_boucle`), qui doit finir pour rendre la main à la musique de fond.
- **Où chaque chose s'accroche** : `FicheRegion.musique` (carte), `FicheSite.musique` (ville et ses services ; sur
  la carte, la musique d'ARRIVÉE du site — voir ci-dessous), `FicheSite.musique_reussite` et
  `FicheSite.musique_echec` (les sons de la RÉSOLUTION d'un point d'intérêt : réussite, au moment où la
  récompense est versée — `worldmap.gd::_resoudre_le_point_d_interet` —, et échec d'épreuve —
  `_resoudre_l_epreuve`), `DonjonEtage.musique` (étage) et
  `DonjonEtage.son_porte` (portes),
  `FicheRencontre.musique` (combat tiré de la fiche), `EvenementVoyage.musique` (musique courte),
  `FicheCapacite.son` (lancement / « cast ») et
  `FicheCapacite.son_effet` (l'effet, calé sur l'impact et seulement si le sort a porté), `FicheItem.son_impact` (arme),
  `FicheEntite.son_impact` / `son_blessure` / `son_mort` (attaque naturelle, blessé, mort),
  `FichePlaceable.son_usage` (coffre, levier, autel — et la porte qu'on franchit), `FichePlaceable.son_verrouille`
  (verrou qui tient), `FichePlaceable.son_piege` (piège du placeable qui se déclenche), `FichePiege.son` (piège
  déclenché). Le choix du repli est fait par `Son` : `jouer_le_son_de_porte` (fiche de la porte → `DonjonEtage.son_porte`
  → `son_porte_generique`), `jouer_le_son_de_verrouille` (fiche → `son_verrouille_generique`),
  `jouer_le_son_de_piege` (`son_piege` du placeable → `FichePiege.son` → `son_piege_generique`). Les sons d'ACTION
  (cast, impact, blessé) sont posés dans la couche partagée (`ActionsDeCombat`, `LancementsDeCamp`) : le
  combat classique et le plateau tactique sonnent donc pareil. La MORT se joue dans `FicheEntite.tomber_si_mort`,
  le seul endroit où elle s'inscrit (coups, mort subite, piège, échéance d'un emprunt) : le `son_mort` de la fiche
  s'il existe, sinon le son générique de la configuration (`son_mort_monstre` ou `son_mort_personnage`).
- **Les sons génériques** vivent dans la configuration du jeu (`ConfigurationPartie`) : `musique_menu`,
  `son_clic` (clic de TOUS les boutons, branché une seule fois par l'autoload sur chaque `BaseButton`),
  `son_rupture_combat` (joué par `GameState.lancer_combat` avant la scène de combat, l'autoload passe la
  porte), `son_achat` et `son_vente` (marché : objets et ressources), `son_sacrement` (temple),
  `son_fabrication` (camp, sur une recette réussie), `son_repos_campement` et `son_repos_auberge`,
  `son_mort_personnage` et `son_mort_monstre`, `son_montee_niveau`, les trois sons de FIN DE COMBAT
  `son_victoire`, `son_defaite` et `son_fuite`, et les huit **sons de repli du combat**, qui prennent le relais
  quand la fiche ne porte pas son propre son : `son_impact_generique` (coup qui touche sans `son_impact` d'arme
  ni de créature), `son_esquive_generique` (coup RATÉ — aucun impact ne joue pour un coup raté, seulement
  celui-ci), `son_critique_generique` (coup critique, joué EN PLUS de l'impact), `son_cast_generique` (capacité
  sans `son`), et les quatre sons d'effet par nature `son_effet_degats`, `son_effet_soin`, `son_effet_boost`,
  `son_effet_malediction` (capacité sans `son_effet`, la nature étant lue par `FicheCapacite.get_nature_sonore` —
  dégâts, puis soin, renfort, affaiblissement ; un pouvoir du classeur d100 lit sa colonne `type_effet`). Le
  choix du repli est fait par `Son` (`jouer_le_son_d_impact`, `jouer_le_son_de_coup_rate`,
  `jouer_le_son_de_coup_critique`, `jouer_le_son_de_cast`, `jouer_le_son_d_effet`).
- **Les replis génériques de la carte** (`ConfigurationPartie`) prennent le relais quand la fiche ne porte pas
  son propre flux, en musique d'événement (fondu-remplacement-reprise, une fois) ; chacun cède devant la fiche :
  `son_site_generique` (un SITE EN EXPLORATION, point d'intérêt sur la carte — jamais une ville ni un donjon),
  `son_evenement_majeur_generique` (un événement de voyage majeur, `Major/`), `son_evenement_mineur_generique`
  (un événement mineur, la route calme `Minor/`).
- **Les replis génériques du donjon** (`ConfigurationPartie`) prennent le relais des sons de `FichePlaceable` et de
  `FichePiege` (effets courts, pool `Son.jouer_son`) : `son_porte_generique` (franchir une porte sans son de
  placeable ni `DonjonEtage.son_porte`), `son_verrouille_generique` (verrou qui tient), `son_piege_generique`
  (piège qui se déclenche, placeable ou case piégée sans fiche sonore). VIDE = rien. Les portes de musique sont
  dans `Son` : `musique_d_evenement_de_site`,
  `musique_d_evenement_d_echec_de_site` (la musique de `evenement_echec.musique` d'abord, sinon celle du site,
  sinon le générique), `musique_d_evenement_majeur`, `musique_d_evenement_mineur` ; `worldmap.gd` les appelle.
  `EvenementVoyage.musique` (groupe Audio) se règle sur la fiche de l'événement — ou, pour un site, sur la
  ressource `evenement_reussite` ou `evenement_echec` dépliée dans l'inspecteur du `.tres` du site.
  ⚠️ `musique_d_evenement_mineur` n'est appelée que si l'événement mineur a **réussi** (`calme["reussi"]`) :
  un tirage raté laisse la route calme sans événement vécu, et le son ne doit pas jouer pour autant (30 déc.
  2026).
- **La musique d'un site à l'arrivée** : `Son.musique_de_site_a_l_arrivee(site)` joue, dès que l'équipe arrive
  sur un site **autre qu'une ville** (`FicheSite.est_une_ville()`), `FicheSite.musique`, sinon le générique de
  repli `son_site_generique`, en musique d'événement (fondu-remplacement-reprise, une fois) —
  `worldmap.gd::_arriver_a_destination`. Jamais pour une ville (sa musique est celle de son écran). Sans aucune
  donnée ni générique, rien ne joue. ⚠️ **L'événement de réussite est à part de l'arrivée** (auteur, 30 déc.
  2026) : ni `musique_reussite` ni `evenement_reussite.musique` ne jouent ici.
- **Les sons de la résolution d'un point d'intérêt** (à part, donc) — **sans repli générique** (auteur, 30 déc.
  2026 : `son_site_generique` est le son de l'ARRIVÉE sur un lieu, pas celui de sa résolution ; il n'y a que le
  repli « événement → site » : `evenement.musique`, sinon le son de la fiche du lieu) :
  - **Réussite** (événement de réussite ou simple visite, quand la récompense est versée —
    `_resoudre_le_point_d_interet` — ET quand le butin d'un lieu à combat est livré après une VICTOIRE —
    `_livrer_le_butin_attendu`) : `Son.musique_d_evenement_de_site(site)` joue `evenement_reussite.musique`
    d'abord, sinon `FicheSite.musique_reussite`, sinon rien. Un lieu dont la résolution est un COMBAT ne joue
    rien au moment où le combat est proposé : le combat a sa musique, et la réussite du site joue au retour, à la
    récompense. Une fuite ou une défaite ne consomme rien et ne joue rien.
  - **Échec d'une épreuve** (`_resoudre_l_epreuve`) : `Son.musique_d_evenement_d_echec_de_site(site)` joue
    `evenement_echec.musique` d'abord, sinon `FicheSite.musique_echec`, sinon rien. Un COMBAT perdu n'entre pas
    ici : il joue sa propre défaite (`son_defaite`) et ramène au hub.
  Jamais pour une ville ni un donjon (`est_un_point_d_interet`). La musique du site (`FicheSite.musique`) n'est
  pas rejouée à la résolution : elle a déjà joué à l'arrivée.
- **Un point d'intérêt se résout par son événement de réussite** : `FicheSite.evenement_reussite`
  (`EvenementVoyage`) est le pendant de `evenement_echec` — il s'applique au succès de l'épreuve, ou à la simple
  visite quand le lieu n'en a pas : `nom` et `texte` au journal, `effets` sur la troupe, `statut_inflige`,
  `or_gain`/`or_perte`, `objet_gagne`/`perte_objet`, `gain` de ressources, `rencontre` (+ `surprise_possible`),
  `musique`. Renseigné, il REMPLACE `geste`, `gain` (fixe et aléatoire) et `rencontre` du site
  (`PointInteret.agir`, `get_la_rencontre`, `est_consomme_au_geste`, `donner_le_gain`) ; vide, le lieu se résout
  comme avant. Un lieu à combat reste consommé après la victoire (`GameState.butin_en_attente`).
- **Le son d'effet d'une capacité** est calé sur l'**impact** et **conditionné au succès du sort** : il ne part
  que si `ActionsDeCombat.le_sort_a_porte(rapport)` est vrai — au moins une cible a réellement reçu des dégâts,
  des soins, une réserve entamée/empruntée, la mort, un état, ou une ligne d'effet non résistée qui a parlé
  (renfort, dissipe) ; un sort raté ou résisté par tout le monde ne sonne pas son effet. Sur le plateau tactique,
  `EffetsVisuels.lancer(..., a_l_impact)` porte un rappel optionnel appelé **quand l'impact se pose** (tout de
  suite sans projectile, à l'arrivée du vol sinon, même sans scène d'impact) : `combat_tactical.gd` y accroche le
  son (`_lancer_sur`, `_lancer_en_groupe`, ce dernier résolvant désormais avant de poser ses animations — le
  premier impact seulement sonne). En combat classique, `combat.gd::executer_capacite` le joue après la
  résolution, l'animation d'effet étant déjà posée.
- **La fin d'un combat** passe par `Son.terminer_le_combat(victoire, fuite)` (appelé par `combat.gd` et
  `combat_tactical.gd` dès que le bilan paraît, une seule fois par combat) : la musique de combat s'éteint en
  fondu et le son de l'issue joue. La scène de retour (ville, carte, donjon) redemande ensuite sa musique ;
  l'arène de mise au point, qui n'en demande aucune, reste donc dans le silence au lieu de laisser la musique
  de combat tourner.
- **La montée de niveau** : `son_montee_niveau` joue quand un personnage a assez d'XP pour monter — montée
  accordée (`RapportDeFin.montees`) OU simplement possible en mode repos / entraînement (`montees_possibles` :
  le bilan de fin de combat et les contrats l'annoncent alors par `FinDeCombat.phrase_de_montee_possible`, au
  moment où le seuil est franchi, une seule fois) — et quand le centre d'entraînement le fait monter.
- `MusiquesDeCombat` (`Engine/combat/musiques_de_combat.gd`) — la musique d'un combat : `FicheRencontre.musique`
  d'abord (via `GameState.butin_du_combat`), sinon un tirage au hasard dans
  `GameConstants.DOSSIER_MUSIQUES_DE_COMBAT` — le dossier fait la liste, comme `FondsDeCombat`. Dossier absent
  ou vide : rien.
- **Les volumes** (musique et effets, en pour cent) sont des réglages du joueur dans `Options`
  (`user://options.cfg`), réglés par deux curseurs de l'écran d'options et appliqués tout de suite aux bus
  `Musique` et `Effets` (`Son.appliquer_volumes()`).
- Les essais : `Tests/test_son.gd` (sans donnée rien, même flux ne redémarre pas, événement puis reprise,
  volumes, musique de combat, clic de bouton, impact d'un coup, mort, fin de combat, montée possible, replis
  génériques et son d'effet, coup raté / critique et sort qui ne sonne pas son effet, boucle des musiques de
  contexte contre événements, baisse de la musique sous un son puis remontée, musique du site événement sur la
  carte puis reprise de la musique de zone, pause réservée à la perte du focus de l'application, musique d'un
  site dès l'arrivée, réussite sans repli générique, musique de réussite après un combat gagné, son d'un
  événement mineur seulement s'il a réussi).

---

## 8. Ce que le moteur ne fait pas (mesuré)

- **Aucune présentation dans `Engine/`** : pas de libellé, pas de couleur, pas de mise en page, aucun écran.
- Pas de brouillard de guerre ni de ligne de vue ; les torches sont des **textures d'étage**, pas un
  système d'éclairage.
- Pas de concentration, pas de réputation.
- Ce qui doit rester scripté passe par les deux états libres (`STATE_SCRIPT_1` et `STATE_SCRIPT_2`).

## 9. Ce qui le garde : les tests

- **228 suites** dans `Tests/` (1 655 essais) : les règles (combat, charge, fatigue, repos, sorts, DD,
  dissimulation, immunités, sauvegardes, économie des actions, terrains), les données (catalogues
  d'objets, monstres, pouvoirs, rencontres, quêtes, affixes), les parcours (hub, donjon, auberge,
  temple, voyage) et les sauvegardes.
- Les tests lisent les **constantes** au lieu de recopier des chiffres : régler une valeur dans
  `GameConstants` ne casse pas un test, la contredire en casse un. De même, ils cherchent une entrée du
  **catalogue par sa propriété**, jamais par son identifiant.
- **Le dossier entier passe d'un coup** : `Tests/socle_du_projet.gd` (`SocleDuProjet.rendre()`) remet,
  entre deux suites, le jeu dans son état de départ — configuration, dossiers de définitions, équipes,
  fenêtres d'essai, langue du jeu. Une suite qui veut un réglage à elle le pose APRÈS ce socle.
- À côté des `test_*.gd`, des **harnais d'écran** (`Tests/vue_*`, `sonde_*`, `essai_*`) montent une vraie
  scène pour regarder ce qu'un joueur voit ; ils ne font pas partie de la boucle de tests.

## 10. L'état du dépôt, mesuré

Relevé fait **le 28 décembre 2026**, en comptant sur le disque (et non en recopiant un ancien relevé).
Si un chiffre d'ici vous paraît faux, c'est celui-là qu'il faut revérifier — les autres sections du
document sont écrites pour ne pas dater.

| | |
|---|---|
| `Engine/` | **123 scripts**, **48 127 lignes** — `fiches` 34, `combat` 23, `tactique` 17, `regles` 13, `region` 12, `jeu` 8, `utils` 7, `quetes` 3, `patrons` 3, `objets` 2, `artisanat` 1 |
| `Scenes/` | **37 scripts**, **27 scènes**, 31 865 lignes |
| `Tests/` | **228 suites** (+ 55 harnais et sondes), **1 655 essais**, 56 scènes d'essai |
| `Outils/` · `Docs/VBA/` | 20 outils · 8 scripts d'import |
| `Resources/` | objets **1 421**, monstres **1 058**, sorts **409**, pouvoirs **219**, classes **36**, races **12**, personnages **19**, boutiques **9**, statuts **35**, rencontres **5**, sites **6**, régions **2**, quêtes **1** |
| `GameConstants` | **3 850 lignes**, **48 énumérés** |
| Godot | **4.7** (les deux éditions, GDScript uniquement) |
| `Languages/` | **12 catalogues thématiques** (7 `data-…`, 5 `interface-…`) — **7 143** textes de fiches, **2 378** textes d'écran ; la source française seule, aucune langue remplie |

---

## 11. Quelle règle vit dans quel fichier

Les fonctions citées sont les **points d'entrée** (les autres sont internes, préfixées `_`).
Le signe `→` introduit les **réglages** qu'on trouve dans `GameConstants`.

### Systèmes de règles — `Engine/regles/`

- `regles_combat.gd` — L'INTERFACE : `pour_systeme()`, `resoudre_attaque()`, `resoudre_capacite()`,
  `resoudre_competence()`, `resoudre_defenses()`, `jet_initiative()`, `jet_de_surprise()`,
  `fuite_reussie()`, `dissimule()`, `resister_par_rm()`, `resister_par_sr()`, `appliquer_defenses()`
  → `SYSTEME_DE_REGLES`.
- `regles_d20.gd` — `resoudre_touche_de_capacite()`, `jet_de_sauvegarde_contre()`,
  `details_jet_de_sauvegarde()`, `difficulte_d_attaque()`, `valeur_defense_de_sauvegarde()`,
  `caracteristique_de_competence()` → `BASE_CRIT_MULTIPLIER`, `DD_BASE`.
- `regles_d100.gd` — `valeurs_degats()`, `calculer_degats()`, `facteur_touche()`, `facteur_des_degats()`,
  `bornes_degats()`, `element_effectif()`, `marge_initiative()`, `seuil_competence()`,
  `details_effet_secondaire()` → `TYPES_DEGATS_SYSTEME_D100`.
- `parametres_d100.gd` — `effet_du_classeur()`, `agit_autrement_que_des_degats()`.
- `progression_d100.gd` — `courbe()`, `gain_caracteristique()`, `gain_pv()`.
- `resultat_attaque.gd`, `resultat_competence.gd`, `resultat_defenses.gd` — `a_touche()`,
  `est_critique()`, `get_verdict()`, `get_texte()`, `get_marge()`, `a_absorbe()`,
  `get_texte_absorption()`.
- `identification.gd` — connaître : ce qu'un personnage reconnaît d'un objet, d'une créature ou d'un
  parchemin, et le jet de compétence qui le décide. L'identification des CRÉATURES à l'entrée du combat
  (`identifier_pour_le_combat`) n'est roulée qu'en combat CLASSIQUE — c'est aussi le seul mode où le journal
  tait le vrai nom d'un adversaire non reconnu (`combat.gd::_sans_noms_inconnus`) et où sa fiche reste voilée.
  Les plateaux tactique et stratégique (`combat_tactical.gd`) ne l'appellent pas : le bestiaire ne s'y garnit
  pas, et en échange la fiche d'une créature y est toujours entière (rang maximal passé à `PopupFicheAdversaire`)
  et le journal nomme tout le monde. Le SRPG ouvre toujours les fiches d'office.
- `apercu_du_coup.gd` — `ApercuDuCoup` : ce qu'un coup va donner (`des_deux_cotes()`, `d_un_attaquant()`),
  sans lancer les dés.
- `chances_de_toucher.gd` — `ChancesDeToucher.pour()` : la chance de toucher en pour cent, pour tous les
  systèmes.
- `bonus_conditionnels.gd` — `BonusConditionnels.du_coup()` : les effets conditionnels, lus au moment du
  coup (race, classe, catégorie d'arme, catégorie SRPG).
- `regles_strategiques.gd` — `ReglesStrategiques` : la variante « SRPG » du d100 (toucher et critique en
  pour cent, plancher des dégâts à zéro).

### Le personnage — `Engine/fiches/fiche_entite.gd`

- Totaux : `get_stat_totale()`, `get_stat_base()`, `get_bonus_de_stat()`, `get_modificateur()`,
  `get_pv_max_totale()`, `get_mp_max_totale()`, `get_sp_max_totale()`, `get_resistance_totale()`,
  `get_reduction_totale()`.
- Classe, édition, sauvegardes : `appliquer_definition_classe()`, `appliquer_race()`,
  `appliquer_talents_de_race()`, `get_terme_edition()`, `get_bonus_edition()`,
  `get_modificateur_de_sauvegarde()`, `get_plafond_de_dexterite()`.
- ⭐ Une **sauvegarde du d20** se lit en trois niveaux : `get_modificateur_de_sauvegarde()` (la
  caractéristique seule), le **champ** `vigueur` / `reflexe` / `volonte` (écrit à la création : table de
  la classe + cette caractéristique), et `get_stat_totale()` (le champ + la maîtrise) — **c'est le total
  que le jet additionne**.
- Combat : `get_base_d_attaque()`, `get_modificateur_attaque()`, `get_modificateur_degats_arme()`,
  `get_attaques_de_base()`, `est_attaque_de_base()`, `attaquer_avec_arme()`, `get_nb_attaques()`,
  `subir_degats()`, `rendre_pv()`, `tomber_si_mort()`.
- PV temporaires : `ajouter_pv_temporaires()`, `get_pv_temporaires()`, `rembourser_les_pv_temporaires()`.
- Magie : `peut_lancer()`, `payer_cout()`, `get_cout_effectif()`, `get_slots_max()`, `get_slots_libres()`,
  `memoriser()`, `oublier()`, `get_capacites_utilisables()`, `get_capacites_de_camp()`,
  `tenter_recharges()`, `initialiser_usages_journaliers()`.
- États : `appliquer_statut()`, `appliquer_statut_pour_heures()`, `retirer_statut()`,
  `traiter_debut_tour()`, `tenter_sauvegardes_d_etats()`, `appliquer_effet_hors_combat()`,
  `est_immunise_contre()`, `synchroniser_etats()`.
- Équipement et poids : `equiper_item()`, `desequiper_slot()`, `donner_item()`, `rendre_objets_uniques()`,
  `get_poids_total()`, `rafraichir_charge()`, `ajouter_fatigue()`. L'équipement porté vit dans le
  dictionnaire `equipement` (`GameConstants.SlotType` → `FicheItem`), seul écrit par `_definir_slot()`.
- Repos : `se_reposer_selon()`, `se_reposer()`.
- Niveau : `gagner_xp()`, `passer_au_niveau()`, `peut_monter_niveau()`, `a_l_autorisation_de_monter()`,
  `apprendre_capacite()`, `choisir_capacite()`, `choisir_caracteristique()`,
  `appliquer_le_niveau_de_depart()` → `NIVEAU_DEPART`, `MAX_LEVEL`.
- Compétences : `get_total_competence()`, `get_bonus_competence()`, `depenser_points_competence()`,
  `definir_expertise_competence()`, `definir_degre_competence()`.

### Classes, races, création — `Engine/fiches/`

- `definition_classe.gd` — `get_attaque()`, `get_attaques()`, `get_sauvegarde()`, `get_mana()`,
  `get_sp()`, `get_emplacements()`, `get_points_de_caracteristiques()`, `get_nb_choix_dons()`,
  `get_table_xp()`, `xp_de_la_courbe()`, `est_lanceur()` → ses champs : `de_vie`, `niveau_max`, `style_magie`, `edition`,
  `xp_table_prereglee`, `xp_par_niveau`, `xp_courbe_style` (et D2/D3/D4), `cout_entrainement`, `croissance`.
- `definition_race.gd` — `autorise()`, `get_modificateur()`, `get_competence()`, `degree_restriction()`.
- `definitions_personnage.gd` — `get_classe()`, `get_race()`, `get_classes_du_systeme()`,
  `definir_dossiers_du_jeu()`, `recharger()`, `peut_embrasser()`.
- `creation_personnage.gd` — `creer()`, `entrainer()`, `rouler_caracteristiques()`,
  `get_points_de_repartition()`, `get_formule_de_tirage()`, `est_eligible()`,
  `donner_l_equipement_de_depart()` → `METHODE_CARACTERISTIQUES_PAR_SYSTEME`, `BASES_DE_REPARTITION`,
  `JETS_CARACTERISTIQUES_PAR_METHODE`.
- `croissance.gd`, `croissance_d100.gd`, `croissance_fixe.gd`, `croissance_par_points.gd`,
  `croissance_par_formule.gd` — `tirer_gains()`, `points_du_niveau()`, `get_resume()`.
- `description_adversaire.gd` — ce qu'un joueur apprend d'une créature qu'il observe.
- `definition_background.gd` — `DefinitionBackground` : le passé d'un personnage, ses extras à la
  création (`get_competence()`).
- `definition_sous_classe.gd` — `DefinitionSousClasse` : un choix ouvert à un niveau donné, lu en plus
  de la classe (`est_ouverte_a()`, `get_ids_capacites()`, `get_emplacements()`).

### Objets, butin, capacités, affixes — `Engine/fiches/` et `Engine/objets/`

- `fiche_item.gd` — `peut_aller_dans()`, `raison_de_ne_pas_porter()`, `peut_etre_jete()`,
  `raison_de_ne_pas_etre_jete()`, `get_degats_texte()`, `get_bonus_texte()`, `get_restrictions_texte()`,
  `creer_copie()`, `est_versatile()`, `lancer_effet()` → `NOMS_SLOTS`, `BONUS_DEGATS_DEUX_MAINS`,
  `BONUS_DEGATS_MAIN_SECONDAIRE`.
- `fiche_tresor.gd`, `butin.gd` — `tirer_butin()`, `get_chance_effective()`, `get_tirages_effectifs()`,
  `get_or_effectif()`, `get_entrees_tirables()`.
- `fiche_placeable.gd` — `a_un_usage()`, `a_un_piege()`, `a_une_cle_requise()`, `tirer_butin()`,
  `tirer_butin_cache()`, `a_un_butin_cache()`.
- `fiche_capacite.gd` — `get_attaque_de_sort()`, `est_utilisable_au_camp()`, `est_utilisable_en_combat()`,
  `get_effets_pour()`, `get_statuts_soignes()`, `atteint()`, `get_effet_de_l_etat()`.
- `effet_capacite.gd` — `get_dd()`, `pourcentage_de_degats_d_arme()`, `formule_effective()` →
  `DD_BASE`, `CROISSANCES_DE_DD`.
- `catalogue_capacites.gd` — `get_capacite()`, `get_toutes()`, `get_par_categorie()`.
- `affixes.gd`, `fiche_affixe.gd` — `Affixes` : le tirage d'un préfixe ou d'un suffixe, et la
  fabrication de l'objet enrichi.
- `parchemins.gd` — `Parchemins` : lancer un parchemin, ou le recopier.
- `effet_conditionnel.gd` — `EffetConditionnel` : une entrée (condition + effets) lue au coup par
  `BonusConditionnels` (`correspond()`, `parle_de_cette_categorie()`).
- `catalogue_de_donnees.gd` — `CatalogueDeDonnees` : les familles de données du jeu, et le dossier et le
  script de chacune (`familles()`, `dossiers_pour()`, `script_pour()`).

### États — `Engine/fiches/`

- `statut.gd` — `get_resume()`, `get_polarite_texte()`, `get_ligne_codex()`.
- `statuts.gd` — `get_statut()`, `get_par_etat()`, `get_ids()`, `get_positifs()`, `get_negatifs()`,
  `get_bloquants()`, `get_bloquants_de_magie()`, `get_temporaires()`, `get_reserves_aux_morts()`,
  `est_permanent()` → `States` (38).

### Combat — `Engine/combat/`

- `application_effets.gd` — `appliquer()`, `appliquer_et_rendre()`, `get_cibles()` : LE point unique des
  pièges, placeables et événements — et, désormais, le passage obligé des deux écrans de combat.
- `actions_de_combat.gd` — `actions_possibles()`, `ordre_attaque()`, `ordre_capacite()`, `ordre_defense()`,
  `ordre_cachette()`, `ordre_attendre()`, `lancer_une_capacite()`, `resoudre_un_coup()` : le vocabulaire
  d'un tour, sans écran.
- `ia_de_monstre.gd` — `IaDeMonstre` : `pouvoir_du_tour()`, le choix d'un monstre, partagé par les deux écrans.
- `ia_specifiques.gd` — `IaSpecifiques` : `a_joue()`, `dire()`, `lancer_pouvoir()`, `faire_naitre()`,
  `remplacer_par()`, `retirer_du_plateau()`.
- `journal_de_combat.gd` — `JournalDeCombat` : `ligne_attaque()`, `detail_du_coup_de_pouvoir()`,
  `detail_de_l_effet_secondaire()`, `detail_de_la_sauvegarde()`, `bilans_du_rapport()`, `colore()`.
- `fin_de_combat.gd`, `rapport_de_fin.gd` — ce qu'une fin de combat donne, et ce qu'elle en dit.
- `effets_visuels.gd`, `fonds_de_combat.gd` — jouer et orienter un effet visuel ; choisir le fond.
- `animations_de_creature.gd` — `AnimationsDeCreature` : quelle animation jouer, de combien décaler le
  dessin (`serie_de()`, `decalage_du_corps()`, `jouer_sur()`).
- `icones_des_actions_de_combat.gd` — `IconesDesActionsDeCombat` : les icônes des actions et leur seul
  vrai chemin (`charger()`, `poser_sur()`).
- `resultat_effets.gd` — `ResultatEffets` : ce qu'une application d'effets a produit, en phrases et en
  chiffres.
- `groupe_ennemis.gd` — `accueillir()`, `remplacer()`, `get_vivants()`, `est_elimine()`,
  `get_texte_affichage()`.
- `disposition_combat.gd` — `calculer()` ; `zone_de_pose_combat.gd` — `creer_couloir()`,
  `creer_exterieur()`, `pour_profondeur()`.
- `discretion.gd` — `se_cacher()`, `filtrer_les_ciblables()`, `est_cache()`, `reveler()`,
  `avantage_de_l_attaquant()`, `multiplier_les_degats()`.
- `lancements_de_camp.gd` — `lancer()`, `cibles_possibles()`, `peut_viser_un_mort()`.
- `charge.gd` — `get_charge()`, `get_palier()`, `peut_se_deplacer()`, `get_message_blocage()`,
  `rafraichir_equipe()` → `CHARGE_D20_ENCOMBRE` (2,5), `CHARGE_D20_SURCHARGE` (5,0),
  `CHARGE_D100_ENCOMBRE` (8), `CHARGE_D100_SURCHARGE` (15), `FATIGUE_ENCOMBRE`.
- `fatigue.gd` — `get_ratio_constitution()`, `get_palier()`, `rafraichir()`, `est_geree()` →
  `FATIGUE_MAX`, `FATIGUE_PAR_HEURE_DONJON`, `FATIGUE_PAR_HEURE_ROUTE`, `FATIGUE_CONSTITUTION_REFERENCE`,
  `FATIGUE_SEUIL_FATIGUE`, `FATIGUE_SEUIL_EPUISE`, `FATIGUE_SEUIL_ROMPU`.
- `palier_charge.gd`, `palier_fatigue.gd` — `get_resume()` (ce que chaque palier coûte, en effets CURSE).

### Combat tactique et stratégique — `Engine/tactique/`

- `plateau_tactique.gd` — `PlateauTactique` : les cases, les distances, les chemins, les zones.
- `fiche_terrain_combat.gd`, `terrains_de_combat.gd` — un terrain de combat, et où le trouver.
- `fiche_type_de_terrain.gd`, `types_de_terrain.gd` — `FicheTypeDeTerrain` (ce qu'une case fait à qui
  marche dessus : `prix()`, `laisse_passer()` ; et sa section Hexcrawl pour la carte de région :
  `est_franchissable_en_hexcrawl()`, `cout_heures`, `get_fonds_combat_hexcrawl(nuit)`)
  et son catalogue (`TypesDeTerrain.get_par_id()`). Il ne porte plus de tuiles : le dessin de la carte de
  région se peint dans sa scène peinte.
- `effets_du_terrain.gd` — les effets d'un type de terrain pendant le combat :
  `effets_du_tour()`, `appliquer_l_evenement()`, `marquer_declenchee()`. Sur une carte stratégique, les
  terrains vivent dans la fiche (`FicheTerrainCombat.cases`) ; sur une carte de région, dans
  `FicheRegion.biomes_cases` (peints par `EditeurDeRegion`).
- `deploiement_tactique.gd`, `zone_de_deploiement.gd`, `equipe_de_niveau.gd` — qui commence où, la zone
  de déploiement d'un niveau, et l'équipe que le niveau accorde au joueur.
- `postures_de_combat.gd` — `PosturesDeCombat` : la posture d'une créature, et son poids dans le choix.
- `ia_tactique.gd`, `choix_des_pouvoirs.gd` — le choix du tour sur le plateau.
- `regles_tactiques.gd` — `ReglesTactiques` : ce qu'une créature apporte au plateau, et l'ordre de jeu.
- `carte_strategique.gd` — `CarteStrategique` : une fiche terrain devient une mission (`mission_de()`, sans
  script) et la mission se recouvre par-dessus (`mission_complete()`).
- `unite_strategique.gd` — `UniteStrategique` : les unités posées sur la carte (`recueillir()`, `fabriquer()`).
- `fiche_mission.gd` — `FicheMission` : le champ de bataille, les deux camps, les événements de la mission.

### Patrons — `Engine/patrons/`

- `patrons_de_capacite.gd` — `PatronsDeCapacite` : les capacités codées en dur, le carrefour unique des
  deux écrans (`executer()`, `type_d_ordre()`, `est_reconnue()`).
- `patrons_de_mission.gd` — `PatronsDeMission` : les événements de mission écrits en dur (`jouer()`).
- `ia_specifiques.gd` — `IaSpecifiques` : les patrons de monstre du classeur VBA (les « SC_… »).

### Donjon — `Engine/fiches/` et `Engine/combat/`

- `fiche_niveau.gd` — `get_code_case()`, `get_largeur()`, `get_hauteur()`, `est_mur()`, `bouche_la_vue()`,
  `get_placeable_de_la_palette()`, `charger_les_textures()` → `MINUTES_PAR_PAS`.
- `codes_donjon.gd` — `famille()`, `est_de_famille()`, `est_mur()`, `bouche_la_vue()` (le seul
  dictionnaire des codes).
- `case_donjon.gd` — `get_type()`, `get_piege()`, `get_placeable()`, `get_effets_utilisation()`,
  `get_capacite_d100_utilisation()`, `get_seuil_detection()`, `get_seuil_desamorcage()`,
  `get_serrure_difficulte()`, `get_cle_requise()`, `get_champ()`.
- `fouille.gd` — `inspecter()`, `indice()`, `get_indice_texte()`, `get_meilleur_pour()`,
  `chercher_butin_cache()` → `MINUTES_FOUILLE`.
- `piege.gd` — `declencher()`, `desamorcer()`, `appliquer_les_effets()` ; `fiche_piege.gd` —
  `get_difficulte_detection()`, `get_difficulte_desamorcage()`, `get_dd_sauvegarde()`.
- `serrure.gd` — `crocheter()`, `forcer()`, `est_forcable()` → `MINUTES_GESTE`.
- `usage.gd` — `utiliser()`, `est_disponible()`, `minutes_restantes()`, `nom_de_la_source()`.
- `table_donjon.gd` — `tirer_rencontre()`, `tirer_butin()`, `get_entrees_pour_niveau()`,
  `get_entrees_fixes()`.
- `entrees_donjon.gd` — `debloquer()`, `du_donjon()`, `get_etage()`, `case_valable()`.

### Régions et voyages — `Engine/region/` et `Engine/fiches/`

- `fiche_region.gd` — `get_heures()`, `get_distance()`, `get_table_de_rencontre()`,
  `get_evenements_actifs()` → `REGION_PIXELS_PAR_HEURE`.
- `definitions_regions.gd`, `definitions_sites.gd` — `get_region_par_defaut()`, `get_site()`,
  `get_site_de_depart()`, `get_villes()`, `get_donjons()`, `peut_aller()`.
- `carte_regionale.gd` — `CarteRegionale` : `extraire_les_couches()` (les `TileMapLayer` du dessin
  peint), `echelle_des_tuiles()` (l'alignement sur `GrilleHexagonale`). Une région déclare sa scène peinte
  dans `FicheRegion.carte_peinte` (DESSIN seul : les terrains restent `biomes` + `biomes_cases`) ; les
  scènes du projet vivent dans `Scenes/Maps/Regions/`.
- `Scenes/Editor/editeur_de_region.gd`, `canevas_de_region.gd` — `EditeurDeRegion` et `CanevasDeRegion` :
  `charger()`, `peindre()`, `effacer_case()`, `remplir_tout()`, `effacer_tout()`, `ajouter_un_terrain()`,
  `modifier_le_champ()`, `redimensionner()`, `avertissements()`, `choisir_lieu()`, `placer_le_lieu()`,
  `ajouter_un_lieu()`, `deselectionner_lieu()`, `enregistrer()`, `zoom()`, `regler_le_zoom()`,
  `defiler_la_carte()`, `ajouter_une_liaison()`, `choisir_liaison()`, `deselectionner_liaison()`,
  `placer_la_liaison()`, `retirer_la_liaison()`, `modifier_la_liaison()` ; le canevas convertit le clic en
  case hexagonale (`position_vers_coord`), émet `molette` et `deplacement`, et dessine les lieux
  (`lieu_choisi`) et les portes.
- `Scenes/Editor/editeur_de_terrain_combat.gd`, `canevas_de_terrain_combat.gd` — `EditeurDeTerrainCombat` et
  `CanevasDeTerrainCombat` : `charger()`, `choisir_type()`, `choisir_outil()`, `choisir_cout()`,
  `peindre()`, `effacer_case()`, `peindre_type()`, `poser_un_mur()`, `poser_un_cout()`,
  `redimensionner()`, `modifier_le_champ()`, `enregistrer()`, `zoom()`, `regler_le_zoom()`,
  `defiler_la_carte()` ; le canevas convertit le clic en case carrée (`position_vers_case`), émet `molette` et
  `deplacement`, et dessine types, murs et coûts.
- `liaison_region.gd`, `point_interet.gd` — ce qui relie deux régions ; un lieu remarquable de la carte.
- `fiche_site.gd` — `get_qualites_auberge()`, `get_prix_auberge()`, `get_services_temple()`,
  `get_prix_temple()`, `get_palette_placeables()`, `get_placeable_par_code()`.
- `voyage.gd` — `distance()`, `duree_heures()`, `commencer()`, `avancer()`, `terminer()`,
  `tirer_evenements()`, `get_heures_de_nuit()`, `appliquer_evenement()` : les événements tombent par créneau
  dont la CADENCE est une donnée de la région (`FicheRegion.heures_entre_evenements` le jour,
  `heures_entre_evenements_nuit` la nuit, lues par `get_heures_par_creneau()` ; `HEURES_PAR_CRENEAU` n'en est
  que le défaut) ; un créneau sans événement majeur ne tente un événement mineur (`tirer_evenement_de_route_calme`)
  que selon le pourcentage de la région (`FicheRegion.chance_evenement_mineur` le jour,
  `chance_evenement_mineur_nuit` la nuit — -1 = comme le jour ; `get_chance_evenement_mineur()`), testé par
  `tenter_evenement_de_route_calme()` : 100 = toujours tenté, 0 = jamais ; le déplacement lui-même est fluide, à
  `SECONDES_PAR_HEURE_DE_MARCHE` secondes réelles par heure de jeu.
- `evenement_voyage.gd` — `get_resume()`, `est_actif()`.
- `temps_jeu.gd` — `avancer()`, `avancer_jusqu_a()`, `nb_aubes_entre()`, `est_nuit()`,
  `get_heure_texte()`, `get_texte()` (l'avance depuis la partie passe par `GameState.avancer_de_minutes()`).
- `catalogue_objets.gd` — `CatalogueObjets` : `get_doublons()`, `get_doublons_ambigus()`, `get_chemin()`.

### Quêtes et artisanat — `Engine/quetes/` et `Engine/artisanat/`

- `quetes.gd` — `signaler()`, `get_toutes()`, `get_par_id()`, `get_propositions()`, `est_acceptee()`,
  `est_terminee()`, `get_progres()`, `get_en_cours()`.
- `fiche_quete.gd`, `objectif_quete.gd` — `ObjectifQuete` : ce qu'une quête demande (`est_fini()`,
  `get_phrase()`), et ce qu'elle rapporte (`get_recompense_texte()`).
- `artisanat.gd` — `Artisanat` : le catalogue lu depuis `ConfigurationPartie.dossier_artisanat`
  (`get_toutes()`, `get_recettes_possibles()`, `est_debloquee()`), et ce que fabriquer coûte et demande
  (`determiner_la_depense()`, `get_competence()`) ; `fiche_artisanat.gd` — `FicheArtisanat` : une recette.

### Équipes, partie, sauvegardes — `Engine/jeu/`

- `game_state.gd` — `charger_guilde_initiale()`, `teleporter_equipe()`, `ajouter_membre()`,
  `retirer_membre()`, `transferer_membre()`, `raison_de_ne_pas_retirer()`, `raison_de_ne_pas_supprimer()`,
  `debloquer_entree()`, `avancer_le_temps()`, `dormir_une_nuit()`, `lancer_combat()`,
  `sauvegarder_partie()`, `charger_partie()`, `lister_sauvegardes()`, `renommer_sauvegarde()` →
  `MAX_EQUIPES` (4), `MAX_CHARACTERS` (20), `OR_DEPART`, `NIVEAU_DEPART`, `LIEU_DE_DEPART`.
- `party_data.gd` — `est_en_chemin()` (+ ses champs : nom, statut, lieu, étage).
- `configuration_partie.gd` — `get_active()`, `appliquer()`, `defaut()`, `charger_du_dossier()`,
  `lister_rosters()`, `get_roster()`, `est_le_defaut()`, `ecran_de_combat()`.
- `options.gd` — `Options` : les réglages du joueur (`user://options.cfg`), lus avant la configuration.
- `save_data.gd` — le format d'une sauvegarde.
- `signes_de_chance.gd` — `SignesDeChance` : ce que la Chance donne à qui la joue (`tirer()`,
  `donner_a()`, `get_texte()`).

### Économie, repos, temple — `Engine/region/`

- `boutique.gd` — `acheter()`, `vendre()`, `refaire_le_rayon()`, `quantite_restante()`, `a_en_rayon()`,
  `payer()`, `encaisser()`.
- `fiche_boutique.gd` — `get_stock_initial()`, `get_stock_du_reassort()`, `achete_le_type()`.
- `marche.gd` — `prix_achat()`, `prix_vente()`, `peut_vendre()`, `peut_acheter()`, `get_catalogue()`,
  `get_boutiques()`, `acheter()`, `vendre()`.
- `repos.gd` — `get_type_de_repos()`, `get_qualites()`, `get_qualite()`, `prix_par_personnage()`,
  `cout_total()`, `reposer()`, `camper()`, `get_texte_services()` → `REPOS_BASE_TYPE`, `REPOS_*_PV_ROLL`,
  `REPOS_*_PV_PERCENT`, `REPOS_*_SLOTS_MAX`, `REPOS_RATIO_*`, `PRIX_AUBERGE_*`.
- `qualite_repos.gd` — `camp()`, `complete()` (+ ses champs : `pv_roll`, `pv_percent`, `slots_max`,
  `rend_tout`, `rend_usages`, `ratio_fatigue`).
- `services_du_temple.gd` — `get_services()`, `get_service()`, `cout_pour()`, `peut_rendre()`,
  `porte_une_malediction()`, `rendre()` → `PRIX_TEMPLE_*` ; la majoration d'un lieu est un **champ du
  site** (`FicheSite.majoration_prix_temple`), pas une constante.

### Outils — `Engine/utils/`

- `constants.gd` — le vocabulaire **et** les réglages ; les aides de lecture : `get_nom_cible_effet()`,
  `get_nom_slot()`, `get_nom_competence()`, `get_nom_classe()`, `get_nom_race()`, `get_nom_type_degats()`,
  `get_nom_stat_derivee()`, `get_types_du_systeme()`, `get_stats_du_systeme()`, `get_nom_mode_montee()`,
  `get_nom_repos_type()`, `get_nom_reserve_magie()`, `get_caracteristiques_de_sauvegarde()`,
  `formater_modificateur()`, `systeme_du_chemin()`.
- `utils_dices.gd` — `get_value()`, `evaluate_expression()`, `get_mean_value()`,
  `evaluate_mean_expression()`, `random_roll()`, `random_int()`, `pick_weighted()`, `arrondi_banquier()`.
- `formules.gd` — `Formules` : `valeur()`, `valeur_de_progression()` — le niveau dans une formule.
- `utils_files.gd` — `get_files_in_dir()`.
- `menus_de_l_inspecteur.gd` — `MenusDeLInspecteur` : les menus déroulants de l'inspecteur, calculés
  depuis leur catalogue (`completer_le_menu()`, `identifiants_des_capacites()`).
- `portraits.gd` — `Portraits` : les portraits des personnages (`get_les_portraits()`, `charger()`).

---

## 12. Où arrivent les imports

Les catalogues se rangent **par système**, dans un sous-dossier qui dit à quel jeu la ressource appartient
(`GameConstants.systeme_du_chemin` le lit). **Un import n'écrit jamais dans le dossier de l'autre jeu.**

- **d20** → `d20_custom` : le compendium D&D 5e (`Docs/XML/DD5_*.xml`), écrit par les outils de `Outils/`.
- **d100** → `d100_ps4` : le classeur `CampaignPS4.xlsm`, écrit par les outils de `Docs/VBA/`.
- **retouché à la main** → `d20_edited` (voir §13).

### d20 — outils de `Outils/`, sources dans `Docs/XML/`

- `monstres_5e_vers_tres.gd` — `DD5_Monster.xml` → `res://Resources/Monsters/d20_custom/` (manifeste
  `Docs/XML/monstres_5e_importes.txt`).
- `sorts_5e_vers_tres.gd` — `DD5_Spell.xml` → `res://Resources/Spells/d20_custom/` (manifeste
  `sorts_5e_importes.txt`).
- `items_5e_vers_tres.gd` — `DD5_Item.xml` → `res://Resources/Items/d20_custom/`, **et le pouvoir
  d'usage de chaque objet** dans `res://Resources/Powers/d20_custom/` (manifestes `items_5e_importes.txt`
  et `pouvoirs_items_5e_importes.txt`).
- `classes_vers_tres.gd` — **vérifie la couverture** des classes et des races écrites en `.tres` sous
  `Resources/Classes/` et `Resources/Races/` (il ne fabrique plus rien depuis le code : les ressources sont
  la seule source).

### d100 — outils de `Docs/VBA/`, source le classeur

- `xlsm_vers_tsv.gd` — lit le classeur (`CampaignPS4.xlsm`) feuille par feuille et écrit les `*.tsv` du
  même dossier (`item_data`, `monster_data`, `power_data`, `encounter_data`, `party_data`, `xp_table`).
- `items_vers_tres.gd` — `item_data.tsv` → `res://Resources/Items/d100_ps4/`. ⚠️ Il passe par
  `ResourceSaver.save` : un objet **réécrit prend un nouvel UID**.
- `monstres_vers_tres.gd` — `monster_data.tsv` → `res://Resources/Monsters/d100_ps4/` (manifeste
  `monstres_importes.txt`, sprites `Assets/Sprites/Monsters/PSIV`).
- `pouvoirs_vers_tres.gd` — `power_data.tsv` → `res://Resources/Powers/d100_ps4/`.
- `rencontres_vers_tres.gd` — `encounter_data.tsv` → `res://Resources/Encounters/d100_ps4/rencontres_classeur.tres`.
- `classes_vers_tres.gd` (dans `Outils/`) — vérifie la couverture des classes et des races du classeur
  dans `res://Resources/Classes/d100_ps4/` et `res://Resources/Races/d100_ps4/` (lecture seule désormais).
- `party_data_vers_roster.gd` (dans `Outils/`) — `party_data.tsv` → `res://Resources/Characters/Roster_d100/`,
  la fiche d'un personnage du classeur (les objets y sont retrouvés **par nom**).

### Les passes de données (outils à blanc, déjà appliqués)

Ce sont des outils ponctuels qui ont écrit une correction dans les `.tres` du bestiaire et des
capacités ; ils se relancent à blanc par défaut et ne font partie d'aucune boucle.

- `armes_non_magiques_des_monstres.gd`, `ca_nette_des_monstres.gd`, `pv_nette_des_monstres.gd`,
  `caracteristiques_maitrisees_des_monstres.gd`, `toucher_des_monstres_d20.gd`,
  `incantation_des_monstres_d20.gd`, `scaling_dd_des_monstres.gd`, `scaling_dd_en_formule.gd`,
  `terme_attaque_des_classes.gd`, `classes_des_monstres_wizardry.gd` — le bestiaire du d20.
- `etats_dans_les_effets.gd`, `champs_d_etat_vers_les_effets.gd` — les états et les champs d'état
  descendus dans `EffetCapacite`.
- `animations_fe_vers_series.gd` — les planches du dépôt Fire Emblem vers des `SpriteFrames`.

### Les textes (aucun .tres touché)

- `extraire_les_textes.gd` — les catalogues thématiques de `Languages/` : pour les données, il relit les
  `.tres` et AJOUTE les clés absentes (avec la source dans `fr`), en **ne réécrivant jamais un `fr` modifié**
  ni une colonne traduite ; pour l'interface, il VÉRIFIE que chaque clé sémantique demandée par une scène ou
  un `Traduction.texte` a sa ligne et son texte français, sans fabriquer de clé. Relançable, il ne retire
  aucune ligne. Il écrit les CSV, jamais une fiche — voir §17.

### Trois règles communes à tous ces outils

- **Ils protègent ce qui n'est pas au manifeste** : un fichier présent mais absent du manifeste a été
  écrit **à la main** (ou tient lieu de brouillon) et n'est **pas** écrasé — le supprimer suffit à
  laisser l'import le réécrire. Une fiche supprimée à la main est oubliée : l'import ne la ressuscite pas.
- **Ils retrouvent une ressource où qu'elle soit rangée** (`trouver()`, `DOSSIER_OBJETS`) : ranger un objet
  dans un autre sous-dossier de système ne casse ni un import ni un test.
- ⚠️ **Aucun import ne se lance tout seul** : ce sont des outils, appelés à la demande. Rejouer un import
  réécrit les `.tres` de son dossier — et **aucun import ne doit être lancé sans le demander**.

---

## 13. Identifiants, références et dossiers : le cas exact

Le décor : un objet importé dans `d20_custom`, retouché à la main, **déplacé** dans `d20_edited`. Puis un
**réimport**, qui recrée le même objet dans `d20_custom`. Deux fichiers pour un même objet — et **deux
questions différentes**, à ne pas confondre.

### 1. Quel fichier sert EN JEU : la référence, jamais le nom

Les liens entre ressources (`[ext_resource]` d'un `.tres` ou d'un `.tscn`) passent par l'**UID** du
fichier, pas par son chemin ni par son nom. Donc :

- **Déplacer** un objet (dans l'éditeur, ou avec `mv`) garde son UID : tout ce qui pointait dessus pointe
  toujours sur **la même fiche**, au nouvel endroit. Mesuré sur ce projet : des dizaines de liens vers des
  objets de `d20_edited` et de `d20_custom`, **aucun lien mort** après un déplacement.
- **Réimporter** écrit un **fichier neuf**, donc un **UID neuf**, que **personne ne référence** : il est
  inerte. Il apparaît dans les listes (l'atelier charge tout ce qui est du bon système), mais rien en jeu
  ne le prend.

⇒ Un personnage, un monstre, un coffre, un rayon de marchand utilisent **l'objet qu'ils référencent**, et
c'est tout.

### 2. Qui répond quand on cherche PAR IDENTIFIANT : la règle des dossiers

Certaines données nomment un objet par son **identifiant** au lieu de porter la ressource — la table des
événements de route, par exemple. Là il faut choisir, et le choix est **écrit**
(`CatalogueObjets._construire`) au lieu d'être laissé à l'ordre du disque :

1. **Le système de la partie gagne** : un `dagger` du d100 ne répond jamais à la place de celui du d20.
2. **À égalité, le dernier chemin dans l'ordre alphabétique gagne** — la convention du projet
   (`party_data_vers_roster` : « le dossier du d100 passe en dernier »). Concrètement : **`d20_edited`
   bat `d20_custom`**, donc **une version retouchée à la main l'emporte sur le même objet recréé par un
   import**.

Les chemins sont **triés** avant la lecture : la réponse ne dépend pas de la machine.

⚠️ **Cela ne vaut que pour l'identifiant.** Deux `.tres` du **même nom** mais d'**identifiants
différents** sont deux objets distincts : tous deux chargés, tous deux listés, et **aucune règle** ne
choisit entre eux. Pour les voir : `CatalogueObjets.get_doublons()`, `get_doublons_ambigus()` (le seul cas
ingérable — deux fichiers du même dossier qui se disputent un identifiant : c'est un défaut de données,
que `Tests/test_catalogue_objets.gd` refuse), `get_chemin(id)` (le fichier qui répond).

### 3. Et dans une partie déjà commencée ?

Une sauvegarde écrit ses objets **en entier** (`Array[FicheItem]`), pas par identifiant : les copies
rangées dans les sacs et les bourses gardent ce qu'elles avaient. **Retoucher un objet ne change donc
rien à une partie en cours** — seulement à la prochaine **partie neuve**, qui relit les fiches du disque.

---

## 14. Les compétences, et où vit chaque DD

Une ligne par compétence, disant **ce qui la joue** et **où vit sa difficulté**. Aucune valeur n'est
recopiée : chaque DD se règle là où il est écrit — sur la **fiche**, sur la **case**, ou dans
`GameConstants` quand c'est un réglage du jeu.

- **Athlétisme** (Force) — **enfoncer** une porte ou un meuble : la cible porte sa solidité en
  `dd_solidite_d20` (`Serrure.COMPETENCE_FORCER`).
- **Acrobaties** (Dextérité) — **aucun usage en jeu à ce jour**.
- **Crochetage** (Dextérité) — une serrure : `FichePlaceable.serrure_difficulte` (défaut
  `Serrure.DIFFICULTE_DEFAUT`), ou le `"difficulte"` d'une case. Il faut **un matériel de bricolage** pour
  tenter, et un échec **de plus de cinq points** le casse (`Serrure.ECART_QUI_CASSE`).
- **Désamorçage** (Dextérité) — un piège : sa difficulté est **calculée**, celle du piège **+**
  `Piege.MALUS_DESAMORCAGE`. Le piège, lui, la porte dans `FichePiege.difficulte` ; une case la donne en
  `"difficulte"` ou `"seuil_detection"`.
- **Discrétion** (Dextérité) — **se cacher** en combat (voir plus bas) : la difficulté est le **score
  passif de Perception du meilleur adversaire vivant**. Rien à écrire nulle part : elle vient de
  l'adversaire.
- **Investigation** (Intelligence) — **fouiller** : `FichePlaceable.dd_fouille` pour ce qui est caché
  (`Fouille.COMPETENCE_BUTIN_CACHE`).
- **Connaissances** (Intelligence) — **à trancher** : identifier les objets et les monstres, et les
  parchemins.
- **Médecine** (Sagesse) — **à trancher** : petit usage sur la carte ; potions, et artisanat.
- **Perception** (Sagesse) — repérer un piège ou ce qu'une case cache : la difficulté est celle de la
  **fiche** ou de la **case**. C'est aussi elle qui donne les **indices en marchant**, en **score passif**
  (`10 + sa valeur`) — un indice, jamais la révélation. **Tranché** : **chercher** (un passage secret, un
  placeable) est de l'**Investigation** (`Fouille.COMPETENCE_PAR_TYPE`) ; un **piège** reste du
  **Désamorçage**, dont le DD est calculé ; Perception garde les **indices en marchant** et les jets
  passifs.
- **Survie** (Sagesse) — les **événements de la route** : c'est l'événement qui donne son DD, jamais le
  moteur.
- **Personnalité** (Chance) — **à trancher**.

### Ce que « se cacher » fait, en quatre lignes

- **Le geste** — un jet de Discrétion contre le score passif de Perception du meilleur adversaire
  (`Discretion.se_cacher`). Réussi, le personnage porte l'état **Caché** ; manqué, il peut recommencer.
- **On ne le vise plus** — l'état ne change **aucun nombre** : il **écarte** le caché de la **liste des
  cibles** où l'intelligence artificielle va choisir (`Discretion.filtrer_les_ciblables`, appelé aussi
  bien pour une attaque que pour une capacité à **cible unique**). Le caché n'est donc pas « raté » : il
  n'est **pas choisi**. Une capacité de **masse** (une boule de feu, un souffle) ne choisit personne :
  elle le touche quand même. Et si **plus personne** n'est visible, la créature **attend**. (Il s'affiche
  pourtant comme les autres états : sa pastille est **neutre**, ni bonus ni malus, puisqu'il ne touche à
  aucun chiffre.)
- **Il frappe plus fort** — attaque **avantagée** (d20 : deux dés, on garde le meilleur) et **dégâts
  doublés** (`GameConstants.DISCRETION_MULTIPLICATEUR`), plus l'**attaque sournoise**
  (`FicheEntite.attaque_sournoise`).
- **Il est découvert** — par la première action **offensive** : frapper, ou un pouvoir que le **système**
  juge offensif (`ReglesCombat.est_offensive`). **Soigner ne compte pas.**

---

## 15. Ce qu'une formule sait lire

Les formules du jeu (dégâts d'une arme, d'un sort, d'un pouvoir, attaque sournoise) sont lues par
`DiceUtils.get_value` : **l'addition, la soustraction, les dés** (`1d8+3`, `2d6`) et leurs suffixes —
**`e`** (explosion), **`hN`** (garder les N meilleurs), **`lN`** (garder les N moins bons), **`@`**
(intervalle) — plus **les parenthèses, la multiplication et la division** (division ENTIÈRE, la même
troncature que le `Fix()` du classeur) : `1d6+(niveau-1)/2` s'écrit donc tel quel, et `1+2*3` vaut 7. Le
moteur connaît aussi **`min(a, b)`** et **`max(a, b)`**.

⚠️ Un opérateur orphelin (« 2\*\*3 »), une parenthèse non fermée ou une fonction mal écrite (`min(1)`,
`max(1, 2`, `min 1, 2`) rendent la formule **mal formée, donc 0** : on refuse, on ne devine pas.

⚠️ **La division tronque vers zéro**, comme le `Fix()` du classeur : `(4-5)/2` vaut **0**, pas −1. C'est
ce qui explique le `-3` du motif `min(3, max(0, (niveau-3)/2))` (et non `-5`) : sans ce décalage, la
progression démarrerait un niveau trop tôt.

Le mot **`niveau`** — et **`demi_niveau`**, sa moitié entière — est remplacé par le niveau du personnage.
C'est `Formules.valeur(formule, niveau)` qui s'en charge : **un utilitaire partagé**, à appeler pour toute
formule de progression neuve. ⚠️ Le mot n'est lu que si l'appelant **donne** son niveau : une formule qui
cite `niveau` sans qu'on le lui passe ne vaut rien.

### Les progressions s'écrivent en table OU en formule

Les **progressions des classes** — `attaque`, `attaques`, `mana`, `sp`, chaque valeur de `sauvegardes`
— acceptent **trois écritures**, lues par un lecteur unique (`Formules.valeur_de_progression`, appelé
par `DefinitionClasse._valeur`) :

- un **`Array`** (l'index 0 est le niveau 1 ; le niveau est borné à la table),
- une **`String`** citant `niveau` (« 2+niveau/4 », « niveau\*2 »),
- un **nombre** (la même valeur à tous les niveaux).

⚠️ **Les emplacements de sorts** ont leur propre champ (`emplacements`) et leur propre lecteur
(`DefinitionClasse.get_emplacements`), mais la même idée : sa **forme par niveau de sort** — une entrée
par niveau de sort, du niveau 1 au niveau 9 — prend un **entier** (autant à tous les niveaux), le
**motif** `{debut, depart, tous_les, max}`, ou une **formule** citant `niveau` (« min(3, max(0, (niveau-3)/2)) »).
⭐ La table par niveau de personnage reste possible, et elle gagne toujours quand elle est écrite. Il n'y a
**plus de champ à part** pour la formule (5 janv. 2027) : elle s'écrit dans `emplacements`, comme le mage
et le clerc le font déjà.

**Rien n'est converti de force** : une classe garde ses tableaux et n'en convertit une que le jour où elle
en a envie. ⚠️ **Un dé dans une formule se relance à chaque lecture** : parfait pour ce qui se **gagne**
(« +1d4 par niveau »), faux pour un **total** qu'on relit dix fois dans le même écran.

⚠️ Ces champs sont exportés en `Variant` : l'inspecteur les montre comme une valeur libre. C'est le prix
de la souplesse — et la raison pour laquelle le motif `{debut, depart, tous_les, max}` d'emplacements
reste en place : il se lit d'un coup d'œil, et la même chose s'écrit maintenant en formule.

### Trois autres familles acceptent une formule

- **`modificateurs_stats` et `competences`** — un nombre, ou une **formule** citant `niveau`. ⚠️ **Ils
  sont lus À LA CRÉATION (niveau 1)** : une formule y vaut donc sa valeur de niveau 1. Un bonus qui doit
  **grandir** avec le personnage demanderait que la fiche les relise à chaque montée — ce n'est pas ce
  qu'elle fait aujourd'hui.
- **`choix_dons` et `choix_sorts`** — les **clés peuvent être calculées** : à côté des paliers exacts
  (`{ 4: 1 }`), une clé `"tous_les"` porte un **rythme** :
  `{ 4: 1, "tous_les": { "debut": 12, "tous_les": 4, "depart": 1 } }` = un don au niveau 4, puis un tous
  les 4 niveaux à partir du 12. La **valeur** d'un palier exact peut elle aussi être une formule
  (`{ 5: "niveau/4" }`). ⚠️ La forme est imposée par GDScript : un Dictionary n'est pas hachable, il ne
  peut donc pas être une **clé** — c'est le mot qui l'est, et le motif vient en valeur.
- **`croissance` — un QUATRIÈME mode : `CroissanceParFormule`**. Une **formule par caractéristique**, lue
  au **niveau atteint** : `{ "force": "1", "constitution": "min(3, max(0, (niveau-2)/3))" }`. La formule
  dit le **GAIN de ce niveau**, pas un total cumulé. ⚠️ Le moteur n'a **pas de modulo** : « un niveau sur
  deux » s'écrit `(niveau/2)-((niveau-1)/2)` — la différence de deux moitiés tronquées, la même
  arithmétique que le classeur.

### Deux principes, pour ne pas chercher au mauvais endroit

- **Un DD n'est jamais global** : il vit sur la **fiche** (un piège, un placeable), sur la **case**, ou
  dans `GameConstants` quand c'est un réglage du jeu.
- **Aucune valeur n'est recopiée** : l'écran, le donjon et les tests **lisent** la constante ou la fiche.

---

## 16. Où écrire quoi

- Une **règle** nouvelle → un script de `Engine/`, jamais dans un écran : c'est lui que les tests visent.
- Un **réglage** (prix, seuil, durée, plafond) → en haut de `GameConstants`, dans le bloc des constantes,
  jamais dispersé ni dans le script qui s'en sert.
- Une **donnée** → un `.tres` sous `Resources/` ; un **libellé** → `Scenes/`, jamais dans `Engine/`.
- Un **son ou une musique** → un `AudioStream` sur la fiche concernée (`FicheRegion.musique`, `FicheItem.son_impact`,
  `FicheCapacite.son`…) ; les sons génériques du jeu (clic, rupture de combat, montée de niveau, musique du menu)
  sur la `ConfigurationPartie`. Aucun chemin de fichier dans un écran, et `null` = rien n'est joué.
- Une **sauvegarde** ne se migre pas : la règle s'écrit pour une **partie neuve**.
- Un **essai** → un `test_*.gd` sous `Tests/`, qui LIT les constantes et cherche une entrée du catalogue
  par sa propriété — jamais une valeur recopiée ni un identifiant en dur.
- Un **texte affiché** passe par `Traduction` (`texte`, `texte_formate`, `texte_de`) : la clé est une clé
  SÉMANTIQUE d'interface (`OPTION_…_TEXT`, `TEMPLE_…_TIP`, `COMMON_FERMER_TEXT`…), ou `famille/id/champ`
  pour une fiche. Le texte français de la clé vit dans la colonne `fr` de `Languages/interface-….csv` ; une
  scène porte la clé directement dans `text`/`tooltip_text` (voir §17).
- Un **commentaire** dit comment le code fonctionne, ce que fait un paramètre, comment s'écrit une
  donnée. Il ne raconte ni historique, ni date, ni citation : court, exact et à jour.

## 17. Traduire le jeu

Le jeu est écrit **en français, et le français est la langue source**. Pour l'interface, chaque texte
affiché a une **clé sémantique** (`OPTION_MAXPV_TEXT`, `TEMPLE_PRIX_TIP`, `COMMON_FERMER_TEXT`…) écrite dans
la scène ou le code ; son texte français vit dans la colonne `fr` de `Languages/interface-….csv`. Pour les
données, le texte d'origine est dans le `.tres` et la colonne `fr` du catalogue peut le réécrire. Réécrire une
cellule `fr` dans un CSV (et laisser Godot réimporter) change le texte affiché en jeu, en français. Les autres
langues sont facultatives, rangées dans les mêmes catalogues (une colonne par langue).

### Ce qui existe

- `Engine/utils/traduction.gd` (`Traduction`) — le seul point de passage :
  - `texte(source)` et `texte_formate(source, valeurs)` pour les textes du code et des écrans. Quand le
    serveur de traductions ne répond pas (dans l'éditeur Godot sa langue n'est pas `fr`, `.translation`
    non importé, clé ajoutée au CSV sans réimport), `texte` relit la colonne `fr` des CSV au lieu de
    rendre la clé — sans ce secours, une clé rendue telle quelle n'a plus ses `%s` et le `%` de
    l'appelant (`texte(cle) % valeurs`) lève « String formatting error: not all arguments converted »,
    ce qui remplissait le journal de l'éditeur. `texte_formate` ne pose ses valeurs que si le modèle
    porte son compte de spécificateurs (sinon il rend le modèle tel quel) ;
  - `texte_de(ressource, champ, defaut)` pour les textes des fiches — la clé est calculée par
    `cle_de_donnee` : `objet/epee_longue/nom`, `creature/gobelin/description`, `etat/…` (l'`id` de la fiche
    quand elle en a un, sinon le nom de son fichier ; voir `Traduction.FAMILLES`) ;
  - `langues()`, `nom_de_langue(code)`, `langue()`, `choisir(code)`,
    `appliquer_la_langue_des_options()`.
- `Languages/` — les catalogues **éclatés par thème** : chacun porte la colonne `keys` (la clé), la colonne
  `fr` (la source, régénérée par l'outil) puis **une colonne par langue**. Une clé ne vit que dans UN
  fichier ; `Traduction` charge tous les `.translation` du dossier et Godot importe chaque CSV à part, donc
  la répartition est invisible pour le jeu. L'ordre des lignes n'a aucune importance (les clés sont triées).
  - `interface-…csv` (clés sémantiques, texte français dans `fr`) — `interface-options.csv` : menu principal, options,
    sauvegardes, configuration, création de personnage ; `interface-ville.csv` : hub, auberge, marché,
    taverne, temple, entraînement, contrats, fiches, panneaux d'équipe partagés, règles d'artisanat et services
    de la région ; `interface-exploration.csv` : donjon, carte du monde, combats, événements et voyage, patrons de
    monstres, carte stratégique ; `interface-journal.csv` : journal des quêtes et catalogue des quêtes ;
    `interface-divers.csv` : le reste — libellés des fiches de l'inspecteur (`Engine/fiches/`), constantes
    affichées (`Engine/utils/constants.gd`), éditeurs (`Scenes/Editor/`), debug (`Scenes/Debug/`), messages
    des règles et de l'état de la partie, et les textes morts (qu'aucune source ne porte plus).
  - `data-…csv` (la clé commence par la FAMILLE de la fiche) — `data-items.csv` : objets, affixes, recettes
    d'artisanat, trésors ;
    `data-monsters.csv` : bestiaire ; `data-spells.csv` : sorts et pouvoirs ; `data-quests.csv` : quêtes
    (nom, résumé, texte) et événements de voyage ; `data-characters.csv` : classes, sous-classes, races,
    backgrounds, dons, compétences et personnages du roster ; `data-sites.csv` : sites, boutiques, régions,
    liaisons, étages de donjon et sacrements du temple ; `data-misc.csv` : états, pièges, placeables,
    ressources de camp, charge, fatigue, repos et tout le reste.
- `Outils/extraire_les_textes.gd` — tient les catalogues à jour. Pour les **données**, il relit les `.tres`,
  ajoute les clés absentes (avec la source dans `fr`), remplit une cellule `fr` vide, **ne réécrit jamais** un
  `fr` modifié ni une colonne traduite, et ne retire aucune ligne ; le fichier d'une clé vient de la famille
  de la fiche (et de son dossier pour une capacité ou une créature : les dons et le roster vont dans
  `data-characters.csv`). Pour l'**interface**, il ne fabrique plus de clé depuis une phrase : il vérifie que
  chaque clé sémantique demandée par une scène ou un `Traduction.texte` a sa ligne avec un texte français,
  et signale les libellés de scène restés en français. Les thèmes d'interface restent ceux de
  `ExtraireLesTextes.THEMES_D_INTERFACE` ; une nouvelle clé d'interface s'ajoute au CSV du thème choisi (à
  défaut `interface-divers.csv`).
- `Languages/README.md` — le mini aide-mémoire du dossier : les tableaux des thèmes, comment ça marche, les
  trois gestes pour ajouter une langue.
- `Options.CLE_LANGUE` — la langue choisie, relue au démarrage par `GameState._ready()`.
- L'écran d'options porte la ligne « Langue du jeu » : la liste vient de `Traduction.langues()`, le choix
  s'applique tout de suite et se range dans les options.

### Ajouter une langue — trois gestes

1. Dans les fichiers `Languages/interface-….csv` et `Languages/data-….csv`, ajouter une colonne dont
   l'en-tête est le code de la langue (`en`, `es`, `de`…, les codes de Godot : `pt_BR`, `zh_CN`…). On peut
   commencer par un seul fichier : l'outil recopie la colonne (vide) dans les autres au passage suivant.
2. Remplir les cellules. **Une cellule vide laisse le texte français** : on peut traduire par morceaux.
3. Laisser l'éditeur réimporter les CSV : Godot écrit `<nom>.<langue>.translation` juste à côté de chacun
   (`interface-ville.en.translation`, `data-items.en.translation`…). `Traduction` charge tous les
   `.translation` de `Languages/` au premier appel — **aucune liste à tenir dans `project.godot`** — et la
   langue apparaît dans l'écran d'options.

⚠️ **Le `.translation` est ce que le jeu lit d'abord ; le CSV n'est qu'une source.** Modifier le CSV sans
le réimporter ne change rien pour une autre langue que le français ; pour le français, le secours de
`Traduction` relit la colonne `fr` du CSV quand le `.translation` n'a pas la clé (le réimport reste la
règle).

⚠️ **Ne modifiez jamais la colonne `keys`** : c'est elle que le jeu cherche (clé sémantique pour
l'interface, `famille/identifiant/champ` pour les données). **La colonne `fr` est le texte français affiché** :
on peut la réécrire ; le texte d'origine reste dans le `.tres`, la scène ou le script comme valeur de repli.
Pour l'interface, la clé est stable quand le français change : réécris simplement sa cellule `fr` ; une nouvelle
clé s'ajoute au CSV de son thème (à défaut `interface-divers.csv`). Pour un texte de fiche, la clé
(`objet/epee_longue/nom`) est stable : si on modifie le texte dans le `.tres` (ou par un import), il faut
aussi mettre à jour la ligne `fr` du CSV — sinon le catalogue garde son texte et l'outil signale la clé dans
les « textes réécrits ». Pour revenir au texte de la source, vider la cellule `fr` et relancer l'outil.

⚠️ L'outil signale les **doublons** (deux fiches qui se disputent la même clé avec des textes différents —
les objets d20 importés deux fois, par exemple) : la première rencontrée reste, l'autre est nommée dans le
rapport.

### Ce qui suit la langue tout seul, et ce qui demande une ligne de code

- **Le `text`, le `placeholder_text` et le `tooltip_text` d'une scène sont traduits par Godot lui-même**
  (auto-traduction) dès que la clé est dans un catalogue : un libellé de `.tscn` n'a rien à changer.
- **Un texte écrit dans un script passe par `Traduction.texte`**, le `%` DEHORS :
  `Traduction.texte("Aucune table.")`, `Traduction.texte("%s attaque %s") % [a, b]`. La chaîne traduite garde
  sa formule et les valeurs se posent après : le traducteur peut retourner sa phrase (`%2$s … %1$s`).
- **Un texte de fiche passe par `Traduction.texte_de`** : c'est déjà le cas de `FicheItem.get_nom_affiche()`
  et de `get_description_affichee()`, donc de tout écran qui affiche un objet — et de sa **copie possédée**,
  qui a perdu son chemin de fichier mais garde son `id`.
- **Une table `const` de textes affichés** (`DescriptionAdversaire.SECTIONS`, les titres de sections d'un
  écran…) garde sa source en français et c'est l'ACCESSEUR qui traduit. Le reste d'une telle table (`id`,
  `statut`, compétence, ressource, formule) est une DONNÉE et ne se traduit jamais.
- **Les fiches de données** — recettes (`FicheArtisanat.nom`), événements de voyage (`EvenementVoyage.nom` et
  `texte`), quêtes (`FicheQuete.get_nom_affiche()`, `get_resume_affiche()`, `get_texte_affiche()`),
  sacrements (`FicheSacrement.get_nom_affiche()`, `get_description_affiche()`, `get_refus_affiche()`),
  ressources (`FicheRessource.get_nom_affiche()`, `get_nom_court_affiche()`) et compétences
  (`FicheCompetence.get_nom_affiche()`, `get_usages_affiches()`) — passent par `Traduction.texte_de` ; leurs
  textes vivent dans les `.tres` et le catalogue de données.
- **Les noms du catalogue** (`GameConstants.get_nom_…`) passent tous par `Traduction.texte`. Deux exceptions
  volontaires : `get_noms_des_types_de_degats()` et `get_noms_des_slots()`, qui alimentent les menus de
  l'inspecteur — ce sont des valeurs de données, pas des libellés.

### Les clés en double — le suffixe du dossier

Deux systèmes rangent des fiches du MÊME `id` dans deux dossiers (le d20 et le classeur d100, le d20 et le
bestiaire Wizardry) : sans suffixe, elles se disputeraient la même clé et une clé n'a qu'un texte par langue.
`Traduction.cle_de_donnee` ajoute donc le suffixe du DOSSIER où vit la fiche (`Traduction.SUFFIXES_DE_DOSSIER`) :

| dossier | suffixe | exemple de clé |
|---|---|---|
| `d20_custom/`, `d20_edited/`, `d20_…` | aucun | `objet/dagger/nom`, `creature/gobelin/nom` |
| `d20_wizardry/` | `_wiz` | `creature/skeleton_wiz/nom` |
| `d100_ps4/` | `_ps4` | `objet/dagger_ps4/nom` |

⚠️ **Le chemin décide, jamais l'`id`** : c'est ce qui permet de départager deux fiches qui portent le même
`id`. Une copie possédée, elle, a perdu son chemin de fichier : `FicheItem.creer_copie()` lui recopie donc le
suffixe que ce chemin imposait (champ `suffixe_de_cle`), et l'exemplaire dans le sac garde la clé de son modèle.

Avec ces deux suffixes, `Outils/extraire_les_textes.gd` ne signale plus **aucun** doublon.

### Ce qui reste en français, et pourquoi

- **Les messages de journal** (`print`, `push_error`, `push_warning`, `assert`), les annotations
  d'inspecteur (`@export_group`, `@export_enum`), les noms de nœuds, les identifiants et les données
  techniques (catégories d'armes, palettes, noms d'autrui des langues) : ils ne s'affichent jamais au
  joueur ou ne se traduisent pas ici.
- **Les constantes des outils d'éditeur et de débogage** qui ne sont pas passées par `Traduction` restent
  en français, comme avant.
- **`Traduction.NOMS_DE_LANGUE`** : chaque langue s'écrit dans sa langue (« Français », « Español »…).

### Trois limites, à connaître avant d'écrire une autre langue

- **L'élision française** : `JournalDeCombat.avec_de()` écrit « de feu » ou « d'acide » selon la première
  lettre, et « dégât »/« dégâts » se choisit sur un nombre. Ce sont des règles de français, à reprendre
  langue par langue.
- **Un texte est une clé, pas une phrase** : on n'écrit jamais le français comme clé dans le code ; on
  ajoute une clé `DOMAINE_CONCEPT_ROLE` au CSV d'interface et on la passe à `Traduction.texte`.
- **Les pluriels** (`?plural` de Godot) ne sont pas utilisés : une phrase à deux formes s'écrit aujourd'hui
  en deux textes.

### Les essais

`Tests/test_traduction.gd` — dix essais : un texte qui suit la langue et retombe sur sa source, une ligne `fr`
réécrite qui remplace le texte d'origine en français (écran et fiche), l'ordre des valeurs, une ligne du
journal de combat traduite, le nom et la description d'un objet et de sa copie, le suffixe d'une fiche d'un
autre système sur son modèle et sur sa copie, les catalogues thématiques, chaque thème a son fichier et aucune
clé n'est en double, le rangement dans les options, et le socle du projet qui rend la langue. Les traductions
d'essai sont **posées en mémoire** : aucun fichier n'est écrit, aucune donnée du jeu n'est recopiée.

⚠️ `internationalization/locale/fallback` vaut `fr` dans `project.godot` : une clé sans traduction dans la
langue choisie retombe sur le français, jamais sur l'anglais si un catalogue anglais est chargé.

---

*Un passe-temps. Le dépôt est là au cas où il servirait un jour — à moi, ou à quelqu'un qui chercherait
une idée.*
