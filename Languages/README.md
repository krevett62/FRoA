# Languages/ — les catalogues de traduction

Les textes à traduire du jeu, **éclatés par thème** pour s'y retrouver. Le jeu est écrit en français, qui est
la **langue source** : le texte d'origine est dans le `.tres`, la scène ou le script. Ces fichiers servent à
**relire, réécrire le français et traduire** le jeu (une colonne par langue).

Chaque CSV porte :

| Colonne | Rôle |
|---|---|
| `keys` | la clé que le jeu cherche — **ne jamais la modifier** |
| `fr` | le texte français **affiché en jeu** : celui de la source au départ, que tu peux réécrire |
| `en`, `es`… | une colonne par langue traduite (à ajouter) |

## Comment ça marche

- Godot importe chaque CSV en `<nom>.<langue>.translation` juste à côté (`interface-ville.en.translation`…).
  `Traduction` charge **tous** les `.translation` de ce dossier au premier appel : aucune liste à tenir dans
  `project.godot`.
- **La colonne `fr` est lue en jeu comme les autres langues** : réécrire une cellule `fr`, laisser Godot
  réimporter le CSV, et le texte affiché en français change. Une cellule vide (ou une clé absente) laisse
  revenir le texte d'origine du `.tres`, de la scène ou du script. Le repli d'une clé non traduite est le
  français (`internationalization/locale/fallback = fr` dans `project.godot`).
- Le jeu cherche par **clé** : l'ordre des lignes n'a aucune importance (elles sont triées), et le fichier
  où vit une clé non plus.
- **Une clé ne vit que dans UN seul fichier** : deux fichiers qui porteraient la même clé se disputeraient sa
  traduction. Un essai (`Tests/test_traduction.gd`) le vérifie, ainsi que l'existence de chaque thème.
- Pour l'interface, **la clé EST le texte français d'origine** : changer un texte dans un `.tscn` ou un
  script change sa clé. L'outil ajoute alors la nouvelle ligne ; l'ancienne reste dans le fichier, sans
  emploi. Pour éviter ça, réécris plutôt la ligne `fr` existante dans le CSV.
- Pour les données, la clé est `famille/identifiant/champ` (`objet/epee_longue/nom`) : elle ne bouge pas quand
  le texte change. C'est donc la ligne `fr` du CSV qui tranche : si le texte d'un `.tres` (ou d'un import)
  diffère du `fr` du catalogue, le catalogue reste affiché et l'outil compte la clé dans ses « textes
  réécrits » (pour reprendre le texte du `.tres`, vider la cellule `fr` et relancer l'outil).

## Ajouter une langue — trois gestes

1. Dans les CSV à traduire, ajouter une colonne dont l'en-tête est le code de la langue (`en`, `es`, `de`…,
   codes de Godot : `pt_BR`, `zh_CN`…). On peut commencer par un seul fichier : l'outil recopie la colonne
   (vide) dans les autres au passage suivant.
2. Remplir les cellules. **Une cellule vide laisse le texte français** : on peut traduire par morceaux.
3. Laisser l'éditeur réimporter les CSV : Godot écrit `<nom>.<langue>.translation` à côté de chacun, et la
   langue apparaît dans l'écran d'options.

⚠️ **Le `.translation` est ce que le jeu lit ; le CSV n'est qu'une source.** Modifier un CSV sans le
réimporter ne change rien en jeu.

⚠️ **Ne touche jamais la colonne `keys`** : c'est la clé cherchée par le jeu. Pour changer un texte affiché
en français, c'est la colonne `fr` qu'on réécrit (puis Godot réimporte le CSV).

## Les fichiers d'interface (la clé est le texte français)

| Fichier | Lignes | Ce qu'on y trouve |
|---|---:|---|
| `interface-options.csv` | 119 | Menu principal, options, sauvegardes, configuration, création de personnage |
| `interface-ville.csv` | 401 | Hub, auberge, marché, taverne, temple, entraînement, contrats, fiches, panneaux d'équipe partagés, artisanat, services de la région |
| `interface-exploration.csv` | 570 | Donjon, carte du monde, combats (écrans + moteur), voyage et événements, patrons de monstres, carte stratégique |
| `interface-journal.csv` | 49 | Journal des quêtes et catalogue des quêtes (`Engine/quetes/`) |
| `interface-divers.csv` | 1 197 | Le reste : libellés des fiches de l'inspecteur (`Engine/fiches/`), constantes affichées (`constants.gd`), éditeurs (`Scenes/Editor/`), debug (`Scenes/Debug/`), messages de règles / `game_state`, et 45 clés mortes qui ne sont plus dans le code |

## Les fichiers de données (la clé commence par la famille de la fiche)

| Fichier | Lignes | Ce qu'on y trouve |
|---|---:|---|
| `data-items.csv` | 4 235 | Objets, affixes, trésors |
| `data-monsters.csv` | 1 411 | Bestiaire (`Resources/Monsters/`) |
| `data-spells.csv` | 1 193 | Sorts **et** pouvoirs (`Spells` + `Powers`) |
| `data-quests.csv` | 7 | Quêtes + événements de voyage |
| `data-characters.csv` | 82 | Classes, sous-classes, races, backgrounds, dons (`Resources/Feats/`) et personnages du roster (`Resources/Characters/`) |
| `data-sites.csv` | 42 | Sites, boutiques, régions, liaisons, étages de donjon |
| `data-misc.csv` | 76 | États (statuts) et placeables |

*(Chiffres du 30 déc. 2026, après la dernière extraction.)*

## L'outil qui tient les fichiers à jour

`Outils/extraire_les_textes.gd` (`ExtraireLesTextes.ecrire()`) relit les `.tres`, les `.tscn` et les scripts :

- il **ajoute les clés absentes** (avec la source dans `fr`), remplit une cellule `fr` vide, **ne réécrit
  jamais** un `fr` modifié ni une colonne traduite, et ne retire jamais de ligne ; quand une source diffère
  du `fr` du catalogue, le catalogue reste maître et la clé est comptée dans les « textes réécrits » ;
- le fichier d'une clé de données est choisi par sa **famille** — et par le dossier de la fiche pour les deux
  familles qui vont d'un côté ou de l'autre : une capacité de `Resources/Feats/` est un **don**, une
  créature de `Resources/Characters/` est un **personnage**, les deux vont dans `data-characters.csv` ;
- pour l'interface, c'est **la scène ou le script d'origine** qui choisit le thème (`THEMES_D_INTERFACE`,
  ordre = priorité, `interface-divers.csv` en dernier) ; un texte partagé par deux thèmes va au premier de la
  liste, une source hors de toute liste tombe dans `interface-divers.csv` ;
- relançable : deux passages de suite donnent les mêmes fichiers.

Pour déplacer un thème, modifier `THEMES_D_INTERFACE` ou `FICHIER_PAR_FAMILLE_DE_DONNEES` dans
`Outils/extraire_les_textes.gd` et relancer l'outil.

Voir aussi le §17 du `README.md` à la racine du projet.
