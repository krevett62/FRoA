# D'OÙ VIENNENT LES ANIMATIONS DE `Assets/Sprites/Units`

Ce fichier dit, pour chaque dossier de classe, **la planche d'origine** dans le dépôt Fire Emblem (FE-Repo) et **la bande
de carte** qui a servi au pion. Il est écrit à la main, à chaque extraction, pour qu'on n'ait plus à fouiller le dépôt
(qui vit hors du projet, sous `E:/Download/Godot/Assets/FE-Repo-main`).

Deux racines, et deux seulement :

- **combat** → `Battle Animations/<chemin ci-dessous>` ;
- **carte (pion)** → `Map Sprites/<chemin ci-dessous>`.

⚠️ Les images vivent sous `Assets/Sprites/Units/<Classe>/battle/<arme>/<action>/` et `…/map/<arme>/<action>/`, et les
séries que les fiches portent sous `Assets/Animations/<Classe>/`. Tout cela est écrit par
`Outils/animations_fe_vers_series.gd`, dont la table `CLASSES` est la source : ce fichier-ci la recopie pour l'œil humain.

## Ce qu'il faut savoir avant d'en extraire une autre

- ⚠️⚠️ **Les planches de BASE d'abord** (décision de l'auteur, 24 déc. 2026 : « Pour commencer les bases c'est déjà pas mal ;
  si on veut vraiment des variantes ce sera au coup par coup »). Quand un pack propose `3. Axe` ET `3. Axe (Armads)` ou
  `1. Sword (Durandal)`, c'est la planche numérotée simple qui est extraite ; les variantes restent dans le dépôt.
- ⚠️ **Une seule bande de carte par classe** quand le dépôt n'en propose qu'une : le pion ne suit alors pas l'arme. C'est
  le cas des treize classes extraites le 24 déc. 2026 (aucune n'a de brin `{Agro}`) ; le Chevalier et le Cavalier, eux,
  changent de pion avec leur arme.
- ⚠️ **Un dossier `.txt` peut mentir** : `[Peg T1 Base] [F] Vanilla +Weapons/1. Sword` porte un `Sword.txt` de 61 octets
  (son en-tête et rien d'autre) et le vrai script est dans `Sword_without_comment.txt`. L'outil lit maintenant
  **le premier fichier qui porte vraiment des gestes**, jamais le premier venu (correction du 24 déc. 2026).
- ⚠️ Des bandes de carte font **32 × 488** au lieu de 32 × 480 (Wyvern Knight, General, certains Grand Paladin) : ce sont
  bien des cellules de 32 rangées, les 8 rangées de plus sont à la fin. Rien à faire, la découpe est la même.
- ⚠️ Un « lancer » déclaré par le `.txt` mais tenant en **une seule image** est un gabarit vide : ces clips ne sont pas
  écrits, l'outil reçoit pour cela une liste `clips` dans `CLASSES`.

## Les classes extraites

| Dossier | Arme (catégorie) | Planche de combat (`Battle Animations/…`) | Bande de carte (`Map Sprites/…`) |
|---|---|---|---|
| **Cavalier** | épée | `Mounted - Cavs, Paladins, Rangers/[Cavalier-Base] [M] Vanilla +Weapons/1. Sword` | `Mounted - Cavs, Paladins, Rangers/Cavalier (M) Sword {Agro}` |
| Cavalier | lance | `…/[Cavalier-Base] [M] Vanilla +Weapons/2. Lance` | `…/Cavalier (M) Lance {IS}` |
| Cavalier | hache | `…/[Cavalier-Base] [M] Vanilla +Weapons/3. Axe (Alt1)` | `…/Cavalier (M) Axe {Siuloir}` |
| Cavalier | hachette | `…/[Cavalier-Base] [M] Vanilla +Weapons/4. Handaxe (Alt1)` | *(la hache, même pion)* |
| **Chevalier** | lance | `Infantry - Knights, Generals, Armors/[General-Base] Vanilla +Weapons [U]/2. Lance (No Chain) (Alt Range)` | `Infantry - Knights, Generals, Armors/Knight (U) Lance {IS}` |
| Chevalier | lance à chaîne | `…/[General-Base] Vanilla +Weapons [U]/2. Lance` | *(la lance, même pion)* |
| Chevalier | épée | `…/[General-Base] Vanilla +Weapons [U]/1. Sword` | `…/Knight (U) Sword {Agro}` |
| Chevalier | hache | `…/[General-Base] Vanilla +Weapons [U]/3. Axe (V2)` | `…/Knight (U) Axe {Agro}` |
| **Warrior** | hache | `Infantry - (Axe) Fighters and Warriors/[Warrior-Base] Vanilla +Magic [M]/3. Axe` | `Infantry - (Axe) Fighters and Warriors/Warrior (M) Axe {IS}` |
| Warrior | hachette | `…/[Warrior-Base] Vanilla +Magic [M]/4. Handaxe` | *(la hache, même pion)* |
| **Berserker** | hache | `Infantry - (Axe) Brigs, Pirates, Zerkers/[Berserker-Base] Vanilla +Magic [M]/3. Axe` | `Infantry - (Axe) Brigs, Pirates, Zerkers/Berserker (M) Axe {IS}` |
| Berserker | hachette | `…/[Berserker-Base] Vanilla +Magic [M]/4. Handaxe` | *(la hache, même pion)* |
| **Brigand** | hache | `Infantry - (Axe) Brigs, Pirates, Zerkers/[Brigand-Base] Vanilla +Magic Anims [M]/3. Axe` | `…/Brigand (M) Axe {IS}` |
| Brigand | hachette | `…/[Brigand-Base] Vanilla +Magic Anims [M]/4. Handaxe` | *(la hache, même pion)* |
| **Pirate** | hache | `Infantry - (Axe) Brigs, Pirates, Zerkers/[Pirate-Base] Vanilla +Sword [M] by Pimpstick/3. Axe` | `…/Pirate (M) Axe {IS}` |
| Pirate | hachette | `…/[Pirate-Base] Vanilla +Sword [M] by Pimpstick/4. Handaxe` | *(la hache, même pion)* |
| **Archer** | arc | `Infantry - (Bow) Archers and Hunters/[Archer-Base] Vanilla FE7 + Magic [M] by Merpin/5. Bow` | `Infantry - (Bow) Archers and Hunters/Archer (M) {IS}` |
| **Sniper** | arc | `Infantry - (Bow) Snipers and Ballistae/[Sniper-Base] Vanilla FE7 + magic [M] by Merpin/5. Bow` | `Infantry - (Bow) Snipers and Ballistae/Sniper (M) {IS}` |
| **Soldier** | lance | `Infantry - (Lnc) Soldiers, Halberdiers/[Soldier-Base] Vanilla +Weapons [M]/2. Lance` | `Infantry - (Lnc) Soldiers, Halberdiers/Soldier (M) Lance {IS}` |
| **Thief** | épée | `Infantry - (Swd) Thieves, Rogues, Assassins/[Thief-Base] Vanilla FE7 Legault Repal +Knife [M]/1. Sword` | `Infantry - (Swd) Thieves, Rogues, Assassins/Thief (M) {IS}` |
| Thief | couteau | `…/[Thief-Base] Vanilla FE7 Legault Repal +Knife [M]/1. Knife` | *(l'épée, même pion)* |
| **Prêtre** | magie | `Magi - Holy-Type/[T1 Priest-Base] Vanilla Priest +Magic [M]/6. Magic` | *(le bâton, même pion)* |
| Prêtre | bâton | `…/[T1 Priest-Base] Vanilla Priest +Magic [M]/7. Staff` | `Magi - Holy-Type/Priest (M) Staff {IS}` |
| **Mage** | magie | `Magi - Nature-Type/[Mage-Base] Vanilla FE7-8 +Fix [M] by Shin19/6. Magic` | `Magi - Nature-Type/Mage (M) {IS}` |
| **Paladin** | épée | `Mounted - Cavs, Paladins, Rangers/[Paladin-Base] [M] Vanilla +Weapons/1. Sword` | `…/Paladin (M) v2 Sword {RobertFPY}` |
| Paladin | lance | `…/[Paladin-Base] [M] Vanilla +Weapons/2. Lance` | `Mounted - Cavs, Paladins, Rangers/Paladin (M) Lance {IS}` |
| Paladin | hache | `…/[Paladin-Base] [M] Vanilla +Weapons/3. Axe` | `…/Paladin (M) v2 Axe {RobertFPY}` |
| Paladin | hachette | `…/[Paladin-Base] [M] Vanilla +Weapons/4. Handaxe` | *(la hache, même pion)* |
| **PegasusKnight** | épée | `Mounted - Pegs, Wyverns, Griffons/[Peg T1 Base] [F] Vanilla +Weapons/1. Sword` | *(sa famille n'a pas d'épée : **le pion de la lance**, décision de l'auteur — voir `PegasusKnightB`)* |
| PegasusKnight | lance | `…/[Peg T1 Base] [F] Vanilla +Weapons/2. Lance` | `[AB] FE5 Map Sprites/Pegasus Knight (F) {Stephano, Zane}` |
| **PegasusKnightB** | lance | *(les MÊMES planches de combat que `PegasusKnight` — elle n'en a pas à elle)* | `Mounted - Pegs, Wyverns, Griffons/Pegasi (F) T1 Lance (Flasuban)` |
| PegasusKnightB | épée | *(idem)* | `…/Pegasi (F) T1 Sword (Flasuban)` |
| **WyvernKnight** | lance | `Mounted - Pegs, Wyverns, Griffons/[WK Base] [U] Repal +Weapons/2. Lance` | `Mounted - Pegs, Wyverns, Griffons/Wyvern Knight (U) Lance {IS}` |
| WyvernKnight | hache | `…/[WK Base] [U] Repal +Weapons/3. Axe` | `…/Wyvern Knight (U) Axe {ArcaneEli}` |
| WyvernKnight | hachette | `…/[WK Base] [U] Repal +Weapons/4. Handaxe` | *(la hache, même pion)* |
| **General** | épée | `Infantry - Knights, Generals, Armors/[General-Base] Vanilla +Weapons [U]/1. Sword` | `…/General (U) Shield Sword {Shinkuma, Nuramon}` |
| General | lance | `…/[General-Base] Vanilla +Weapons [U]/2. Lance` | `Infantry - Knights, Generals, Armors/General (U) Lance {IS}` |
| General | hache | `…/[General-Base] Vanilla +Weapons [U]/3. Axe` | `…/General (U) Axe {IS, Blademaster}` |
| General | hachette | `…/[General-Base] Vanilla +Weapons [U]/4. Handaxe` | *(la hache, même pion)* |

## Les armes alternatives : ce qu'on a trouvé, et ce qui n'existe pas

Demandé par l'auteur le 24 déc. 2026 : « pour les variantes map regarde dans celles qui ont des armes alternatives si tu
peux en trouver une assez proche ». Toutes les bandes du dépôt ont été passées en revue **et regardées** (une planche de
comparaison, pose d'arrêt ×4, bande par bande), parce que le nom ne dit pas si la silhouette suit.

**Ce qui a été trouvé** — le pion suit maintenant l'arme tenue, comme celui du Chevalier :

| Classe | Ce qui manquait | La bande retenue | Pourquoi celle-là |
|---|---|---|---|
| Paladin | épée | `Paladin (M) v2 Sword {RobertFPY}` | le mâle n'en a que **deux** dans tout le dépôt, dont une femme ; celle-ci est du même auteur ET du même jeu « v2 » que la hache |
| Paladin | hache | `Paladin (M) v2 Axe {RobertFPY}` | idem — les deux armes neuves du paladin ne font qu'une main |
| Général | épée | `General (U) Shield Sword {Shinkuma, Nuramon}` | le **même grand bouclier** et le même bleu que le vanille `(U) Lance {IS}` ; les autres changent de casque, de silhouette (cape) ou d'armure |
| Général | hache | `General (U) Axe {IS, Blademaster}` | la **seule** hache de général signée `{IS}` : même main que la lance, même armure, même pose |
| Wyvern | hache | `Wyvern Knight (U) Axe {ArcaneEli}` | la seule hache de wyvern non promu qui ne soit pas une femme ; même corps, même aile, même selle que la lance `{IS}` |

**Ce qui n'existe pas** (vérifié, pas supposé) :

- ⚠️ **Le couteau du Voleur** : aucune bande de voleur ne porte de couteau dans tout le dépôt. Son pion d'épée sert donc
  pour les deux armes — c'est correct, un couteau se tient comme une épée à 32 px.
- ⚠️ **La magie du Prêtre** : le dépôt n'a que des prêtres **au bâton**. La seule piste serait de lui donner le pion d'un
  **mage** (couleurs et capuche différentes) : écarté, c'est une autre classe. Le pion du bâton sert pour les deux.
- ⚠️ **L'épée du Pégase** : sa famille (les reprises FE4/FE5 `{Stephano, Zane}`, celle de son pion actuel) **n'a aucune
  bande à l'épée**. Il existe bien une famille à l'épée — `Pegasi (F) T1 Sword (Flasuban)` — mais son cheval est **blanc**
  là où le pion actuel est **bleu foncé** : les deux côte à côte ne font pas le même pégase. ⭐ DÉCISION DE L'AUTEUR
  (24 déc. 2026) : « Extrait Flasuban dans un dossier "PegasusKnightB" et garde le premier, maintenant qu'il est extrait ça
  fait toujours des variantes possibles pour des personnages particuliers, on utilisera le B pour les personnages
  génériques ;) » ⇒ le pégase **bleu ne change pas** (son épée garde le pion de sa lance) et la famille de Flasuban vit
  dans une **classe à part**, `PegasusKnightB`, où **les deux armes ont leur pion**.
- ⚠️ **La hachette** (Berserker, Brigand, Pirate, Paladin, Wyvern, Général) : rien nulle part, et c'est normal — le pion
  du plateau ne montre pas l'arme de jet, Fire Emblem n'a jamais dessiné de pion « hachette ». La **fiche** pointe
  « hachette » sur la série de la **hache** (voir la recette ci-dessous, cas du Cavalier), et l'outil n'écrit aucun
  dossier `map/hachette/`.

⚠️ Les cinq nouvelles bandes sont **DANS LE MÊME STYLE que la lance de leur classe** (même monture, même armure, mêmes
couleurs) : c'est le seul critère qui compte, parce qu'à l'écran le pion change quand l'arme change, et deux styles
mélangés se voient tout de suite.

## ⚠️⚠️ Le piège des images EN DOUBLE (24 déc. 2026) — trouvé par l'auteur, sur la sonde

Signalé ainsi : « archer, sniper et general (hachette) je n'ai rien d'affiché, tous les autres sont bien là et alignés ».
**Ce n'était pas la sonde : c'étaient les images extraites.**

**La mesure.** Dans certaines planches, une image de combat porte **deux fois le même dessin**, à **240 pixels pile**
l'un de l'autre, et un trait de repère de 8 px ferme chaque cellule (mesuré à `x 240..245` puis `480..487`, ligne 0, sur
chaque image). D'où les deux largeurs du dépôt : **248** (= 240 + 8, une cellule) et **488** (= 2 × 240 + 8, la cellule
recopiée). L'outil prenait l'image entière pour **une** image : la fenêtre commune s'élargissait jusqu'à la copie, et
surtout la ligne des pieds et le centre du corps se mesurant **sur le dessin**, la vignette posait le combattant **au
milieu des deux bonshommes** — à 240 px du vrai, donc hors de la fenêtre du duel : case vide.

**Où.** Quatre planches sur trente-sept, et 33 propres : `Archer/arc` (17 images sur 28), `Sniper/arc` (17 sur 26),
`General/hachette` (12 sur 20) et `Berserker/hachette` (**1** sur 10 — c'est ce qui faisait sa fenêtre de 310 px, et
pourquoi son pion, lui, s'affichait). ⚠️ **Le Warrior, le Chevalier et le Cavalier n'étaient pas touchés.**

**Ce que l'outil fait maintenant, tout seul.** `_sans_la_cellule_recopiee` : quand une image dépasse 240 px de large et
que sa seconde cellule est la **copie exacte** de la première (comparaison des octets), seule la première est gardée. La
transformation s'applique aux **deux** chemins — la mesure de la fenêtre commune *et* l'écriture de chaque image —, sinon
la fenêtre serait calculée sur l'image large et découpée dans l'image courte, et le combattant sauterait d'un clip à
l'autre. ⚠️ Une image dont la seconde cellule porte **autre chose** garde tout : on ne perd jamais un geste.

⚠️ **À vérifier en ajoutant une classe** : que la fenêtre d'une planche reste de l'ordre de la cellule (240-300 px). Une
fenêtre de 480 px ou plus veut dire qu'une copie est passée au travers.

## Les choix d'auteur, pour mémoire

- **Cavalier, hache** : le pack propose `3. Axe (Alt1)` (Primefusion) et `(Alt2)` (Skitty) — **Alt1** est retenu. Le pion
  de la hache est `{Siuloir}` : il n'existe **aucun `{Agro}` pour la hache** d'un cavalier, et {Siuloir} est le seul dont
  le cavalier ET le cheval sont ceux du vanille.
- **Cavalier, épée** : `Cavalier (M) Sword {Agro}` (l'autre, `(closer to vanilla) {Agro,ToGY}`, est écarté comme pour le
  Chevalier).
- **PegasusKnight, pion** : aucune bande `{IS}` ni `{Agro}` n'existe pour un Pégase. Trois reprises FE4/FE5 quasi
  identiques sont dans le dépôt ; `[AB] FE5 Map Sprites/Pegasus Knight (F) {Stephano, Zane}` est retenue.
- **Les mots de catégorie** viennent de `GameConstants.CATEGORIES_SRPG`. Trois y ont été ajoutés le 24 déc. 2026 :
  **`magie`** (l'incantation, pour le prêtre comme pour le mage), **`couteau`** (le voleur) et **`bâton`** (le soin).
  ⚠️ Les ÉLÉMENTS (`feu`, `eau`, `vent`, `terre`, `sacré`, `sombre`) ne sont PAS des catégories d'animation : ils
  appartiennent au triangle des capacités.

## `PegasusKnightB`, la seule VARIANTE de pion (24 déc. 2026)

C'est le premier cas d'une classe qui **n'a pas de planche de combat à elle** : elle joue celles de `PegasusKnight`
(épée, lance) et ne change que le **pion de la carte**. Ses images vivent sous `Assets/Sprites/Units/PegasusKnightB/map/
{lance,epee}/` et ses séries sous `Assets/Animations/PegasusKnightB/`.

⚠️⚠️ **ON NE L'EXTRAIT QU'AVEC `ecrire_la_map("PegasusKnightB")`** : son entrée de `CLASSES` n'a volontairement **aucune
clé `combat`**, et `ecrire_le_combat` partirait chercher un dossier de planche vide.

Dans la fiche d'un personnage générique à pégase (« on utilisera le B pour les personnages génériques »), on prend donc :

```gdscript
animations = load("res://Assets/Animations/PegasusKnight/PegasusKnight_lance.tres")   # le COMBAT vient de la classe normale
animations_par_categorie = { "épée": load("res://Assets/Animations/PegasusKnight/PegasusKnight_epee.tres") }
animations_tactiques = load("res://Assets/Animations/PegasusKnightB/PegasusKnightB_tactique.tres")          # le PION vient du B
animations_tactiques_par_categorie = { "épée": load("res://Assets/Animations/PegasusKnightB/PegasusKnightB_tactique_epee.tres") }
```

⚠️ Le B est même **plus pratique que le bleu** pour la carte : ses deux armes ont leur pion, là où le bleu n'en a qu'un
pour les deux. Et une variante ne coûte qu'une entrée dans `CLASSES` — c'est la porte à suivre si d'autres classes ont un
jour un « B ».

## Brancher une classe neuve dans une fiche

Sur la fiche de l'unité (monstre ou personnage) :

```gdscript
animations = <la série de l'arme principale>            # le repli, quand aucune catégorie ne répond
animations_tactiques = <la série de la carte>
animations_par_categorie = { "hache": …, "hachette": … }        # clés = srpg_categorie des OBJETS, accents compris
animations_tactiques_par_categorie = { … }                      # seulement s'il y a plusieurs pions
```

⚠️ Une catégorie absente de la table retombe sur `animations` (ou `animations_tactiques`) : c'est correct quand il n'y a
qu'un pion, et c'est faux dès qu'il y en a plusieurs — c'est là qu'une ligne manquante se voit en jeu.

⚠️⚠️ **LA HACHETTE POINTE SUR LA HACHE** : `animations_tactiques_par_categorie` doit lister `"hachette"` vers la série
de la **hache**, sans quoi elle retombe sur `animations_tactiques` — qui est la lance (ou l'arme principale), donc un
autre pion que celui qu'on vient de ranger. C'est ce que fait la fiche du Cavalier, et c'est pour ça que l'outil n'écrit
pas de dossier `map/hachette/` : la table de la fiche distingue les deux armes, pas les fichiers.

⚠️ Et pour une classe à plusieurs pions, `animations_tactiques` doit rester la série du pion de l'**arme principale** :
c'est elle que prend toute catégorie oubliée.

⚠️⚠️ Et **la ligne des pieds se juge dans la sonde, pas dans un fichier** : `res://Tests/sonde_alignement.tscn` montre
chaque planche dans la mise en scène du duel, avec le trait rouge de la classe de référence. Une planche dont la fenêtre
fait plus de 300 px de large mérite un coup d'œil (voir le piège des images en double ci-dessus) : l'auteur l'aurait vue
**vide**.
