# Languages/ — les catalogues de traduction

Les textes à traduire du jeu, **éclatés par thème** pour s'y retrouver. Le jeu est écrit en français, qui est
la **langue source** : pour les données, le texte d'origine est dans le `.tres` ; pour l'interface, chaque
texte a une **clé sémantique** dans la scène ou le code et son français vit dans la colonne `fr`. Ces
fichiers servent à **relire, réécrire le français et traduire** le jeu (une colonne par langue).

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
- Pour l'interface, la clé est **sémantique** (`OPTION_MAXPV_TEXT`, `TEMPLE_SOIN_TIP`, `COMMON_FERMER_TEXT`…)
  et ne change pas quand le français change : réécris la cellule `fr` de la ligne. Une nouvelle clé s'écrit
  dans la scène ou le code avec `Traduction.texte`, puis s'ajoute au CSV de son thème (à défaut
  `interface-divers.csv`). L'extracteur vérifie que les clés demandées existent et sont françaises, il
  n'ajoute plus de clé d'interface.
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

## Les fichiers d'interface (clés sémantiques, texte français dans `fr`)

| Fichier | Clés | Ce qu'on y trouve |
|---|---:|---|
| `interface-options.csv` | 113 | Menu principal, options, sauvegardes, configuration, création de personnage |
| `interface-ville.csv` | 467 | Hub, auberge, marché, taverne, temple, entraînement, contrats, fiches, panneaux d'équipe partagés, règles d'artisanat, services de la région |
| `interface-exploration.csv` | 552 | Donjon, carte du monde, combats (écrans + moteur), voyage et événements, patrons de monstres, carte stratégique |
| `interface-journal.csv` | 45 | Journal des quêtes et catalogue des quêtes (`Engine/quetes/`) |
| `interface-divers.csv` | 1 201 | Le reste : libellés des fiches (`Engine/fiches/`), constantes affichées (`constants.gd`), éditeurs (`Scenes/Editor/`), debug (`Scenes/Debug/`), messages des règles et de l'état de la partie |

## Les fichiers de données (la clé commence par la famille de la fiche)

| Fichier | Lignes | Ce qu'on y trouve |
|---|---:|---|
| `data-items.csv` | 4 239 | Objets, affixes, **recettes d'artisanat** (`artisanat/<id>/nom`), trésors |
| `data-monsters.csv` | 1 411 | Bestiaire (`Resources/Monsters/`) |
| `data-spells.csv` | 1 193 | Sorts **et** pouvoirs (`Spells` + `Powers`) |
| `data-quests.csv` | 33 | Quêtes (nom, résumé, texte) + événements de voyage (`Major` et `Minor`, nom et texte) |
| `data-characters.csv` | 107 | Classes, sous-classes, races, backgrounds, dons (`Resources/Feats/`), compétences (`Resources/Competences/`) et personnages du roster (`Resources/Characters/`) |
| `data-sites.csv` | 72 | Sites, boutiques, régions, liaisons, étages de donjon et sacrements du temple (`Resources/Sacrements/`) |
| `data-misc.csv` | 88 | États (statuts), placeables et ressources de camp (`Resources/Ressources/`) |

*(Chiffres après la migration des quêtes, sacrements, ressources de camp et compétences en ressources, et l'ajout des cinq classes de monstres du d100.)*

## L'outil qui tient les fichiers à jour

`Outils/extraire_les_textes.gd` (`ExtraireLesTextes.ecrire()`) relit les `.tres`, les `.tscn` et les scripts :

- pour les **données**, il **ajoute les clés absentes** (avec la source dans `fr`), remplit une cellule `fr`
  vide, **ne réécrit jamais** un `fr` modifié ni une colonne traduite, et ne retire jamais de ligne ; quand
  une source diffère du `fr` du catalogue, le catalogue reste maître et la clé est comptée dans les « textes
  réécrits » ; le fichier d'une clé vient de sa **famille** — et du dossier de la fiche pour les deux
  familles qui vont d'un côté ou de l'autre : une capacité de `Resources/Feats/` est un **don**, une
  créature de `Resources/Characters/` est un **personnage**, les deux vont dans `data-characters.csv` ;
- pour l'**interface**, il **vérifie** les clés que les scènes (`text`, `tooltip_text`,
  `placeholder_text`) et les appels `Traduction.texte`/`texte_formate` demandent : chaque clé doit avoir sa
  ligne et un texte français ; un libellé de scène resté en français est signalé. Il n'ajoute aucune clé
  d'interface et ne retire aucune ligne ;
- relançable : deux passages de suite donnent les mêmes fichiers.

Pour déplacer un thème, modifier `THEMES_D_INTERFACE` ou `FICHIER_PAR_FAMILLE_DE_DONNEES` dans
`Outils/extraire_les_textes.gd` et relancer l'outil.

Voir aussi le §17 du `README.md` à la racine du projet.
