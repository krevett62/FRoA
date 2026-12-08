# VBA de référence (Excel) — dépôt de travail

Ce dossier est réservé aux **fichiers d'origine VBA** (Excel) dont le moteur Godot s'inspire
(pour l'instant : le futur système de règles d100 « J-RPG »).

Rien ici n'est chargé par le jeu : Godot ignore les extensions qu'il ne connaît pas
(`.bas`, `.cls`, `.csv`, `.txt`). Ces fichiers ne partent pas dans l'export.

---

## 1. Exporter les modules VBA

1. Ouvrir le classeur `.xlsm`, puis `Alt+F11` (éditeur VBA).
2. Dans l'explorateur de projet (à gauche), **clic droit sur un module → Exporter un fichier…**
   - modules standards → extension `.bas`
   - modules de classe, `ThisWorkbook`, `Feuil1`… → extension `.cls`
   - les UserForm ne sont pas utiles (le `.frx` est binaire)
3. Enregistrer le fichier **ici**, en gardant le nom du module (`MoteurAttaque.bas`, …).

Répéter pour chaque module (pas d'export global dans Excel : c'est module par module).

## 2. Et les valeurs des cellules ?

Le moteur VBA lit des valeurs de cellules : exporter les feuilles de tables en **CSV**
(`Fichier → Enregistrer sous → CSV UTF-8 (délimité par des virgules)`), un CSV par feuille,
dans ce même dossier. Cela vaut pour les tables d'équilibrage (seuils, multiplicateurs,
progression, compétences…).

À défaut, un `.xlsx`/`.xlsm` peut rester dans ce dossier : son contenu est lisible
(c'est un zip de XML), mais le CSV est beaucoup plus direct.

## 3. Ce qui aide le plus à la lecture

Un petit fichier `LISEZMOI.md` dans ce dossier, disant pour chaque fichier :

- ce qu'il fait en une ligne ;
- quel module porte la **résolution d'une attaque**, laquelle porte les **dégâts**,
  la **défense** (esquive/parade), les **sauvegardes/résistances**, la **progression** ;
- laquelle des feuilles CSV porte les tables de valeurs.

Ordre de lecture le plus utile : attaque → dégâts → défense → sauvegardes → progression.

---

## Ce qu'il advient de ces fichiers

Ils servent de **référence de règles**, traduites en Godot dans le moteur (classes
`ReglesD100` / tables de définitions, comme `DefinitionClasse` aujourd'hui). Aucun code VBA
n'est exécuté ni converti automatiquement. Les commentaires d'origine sont bienvenus :
ils valent souvent mieux que le code.
