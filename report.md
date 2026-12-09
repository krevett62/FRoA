# Rapport d'audit — `Engine/` et `Scenes/` — **ce qui reste à faire**

**Périmètre** : les 107 scripts de `Engine/` (79 fichiers, ~29 700 lignes) et de `Scenes/` (28 fichiers, ~18 200 lignes). `Tests/` est exclu.
**Numéros de ligne** : ceux du dépôt à ce commit (`81827a7`).

⚠️ **Ce fichier ne contient plus que ce qui est ENCORE ouvert** : les points corrigés, celui décrété « pas un bug » et la section « ce qui est propre » en ont été retirés le 10 décembre 2026. Le détail de ce qui a été corrigé, et le test qui garde chaque correction, sont dans l'historique git (commit `81827a7`).

**Comment il a été fait** : un balayage statique des 107 scripts, puis quatre relectures croisées par zone. Les trouvailles des **§ 1, 2 et 6** ont été **revérifiées par moi, fichier ouvert** — tu peux les traiter les yeux fermés. Celles des **§ 4 et 5** viennent des relectures et portent leur numéro de ligne ; le **§ 7** dit lesquelles je n'ai PAS rouvertes. Il n'y a pas eu de profilage à l'exécution : les « performances » sont des lectures de code, pas des mesures au chronomètre.

---

## 1. Bugs encore ouverts

- **`Scenes/Battle/combat.gd:193-195` — un clic, deux chemins.**
  `if portrait is BaseButton: portrait.pressed.connect(…)` puis, **hors du `if`**, `portrait.gui_input.connect(…)` — parce que le `#else:` de la ligne 194 est commenté. Les deux signaux vont au même geste (`_on_hero_portrait_input` rappelle `_on_hero_portrait_pressed`). Seule une garde de mode évite aujourd'hui le double ordre.

- **`Scenes/Hub/tavern_screen.gd:531-532` — connexions qui s'accumulent.**
  Un `lambda` est branché sur `confirmed` et un autre sur `canceled`, tous deux en `CONNECT_ONE_SHOT`. Seul celui qui se déclenche est déconnecté : **annuler laisse le lambda `confirmed` branché**. À la deuxième ouverture, il y en a deux, et valider émet `_choix_reset_effectue` deux fois.

- **`Engine/fiches/fiche_entite.gd:4339` — arrondi du modificateur de la main secondaire.** *(à trancher, voir § 6)*

---

## 2. Incohérences (règle en double, ou commentaire qui ment)

- **`Engine/fiches/definition_classe.gd:631` contre `:635`** : la doc dit « `D2 = 0` (le défaut) veut dire pas de courbe », le champ vaut `52` par défaut ⇒ `a_une_courbe_xp()` est **vrai par défaut**, et la courbe prend le relais au-delà de la table. Une classe neuve sans courbe voulue doit donc penser à mettre 0.

- **`Engine/regles/regles_d20.gd:392-404` — `caracteristique_de_competence`.**
  Le commentaire annonce « un nom inconnu retombe sur la Sagesse » ; le code rend **NONE** pour tout ce qui n'est pas dans le `match`. Et **« chance » n'a aucun cas**, alors que `Abilities.CHANCE` existe (`constants.gd:1256`, `FicheEntite.nom_stat_pour_ability` ligne 4279) : une compétence portée par la Chance rendrait NONE.

- **`Engine/utils/constants.gd:2394` / `:2423`** : `EffectTarget.AC` **et** `EffectTarget.DEFENSE` rendent tous deux `get_nom_defense()` — en d20, un effet visant « Defense » s'affiche donc « CA ». Défendable (les deux se ressemblent en d20), mais c'est à trancher (§ 6).

- **Commentaires périmés dans `Engine/fiches/fiche_entite.gd`** :
  - ligne 96 : dit que la dissimulation n'est pas alimentée par les objets/états « le jour où un sort de Flou devra la donner » — or c'est déjà fait (ligne 1847 pour l'équipement, la cible `DISSIMULATION` pour les états, ligne 2224-2228).
  - ligne 2178 : dit que « le d100 ne lit pas du tout » `classe_armure` — le code a une branche d100 explicite juste en dessous (ligne 2194-2195).
  - ligne 2703 : annonce le DD « à venir » dans `CIBLES_DE_JET` alors que `EffectTarget.DD` y est déjà (ligne 2690).

- **`Scenes/Commun/gestion_equipe.gd:200` contre `Engine/jeu/game_state.gd:1159`** : `_deplacer` réécrit l'échange de deux membres à la main, alors que `GameState.deplacer_membre` existe (et `Scenes/Dungeon/menu_camp.gd:902` l'utilise). `Scenes/Hub/tavern_screen.gd:474-475` le réécrit une **troisième** fois.

- **`Scenes/Hub/tavern_screen.gd:543`** : `GameState.gold = 100` recopie `GameConstants.OR_DEPART`. **Ligne 138** : `"/6"` en clair au lieu de `GameState.MAX_MEMBRES_PAR_EQUIPE`.
  ⭐ Et la même fonction « Réinitialiser » **ne remet pas les ressources** (`camp`, `bricolage`…) alors que `GameState.reinitialiser_les_ressources()` existe et est appelée par `GameState.reinitialiser_partie()` (ligne 1696) — seuls l'or et les équipes sont remis.

- **`Scenes/Menu/options_screen.gd:96-99`** : `_libelle_mode()` réécrit les noms des modes alors que `GameConstants.get_nom_mode` est la source unique (utilisée par `save_slots.gd:264`).

- **`Scenes/Hub/temple_screen.gd:49`** : le bloc « reprendre la sauvegarde la plus récente, sinon la guilde initiale » est copié de `Scenes/Hub/town_hub.gd:37-43` — le commentaire l'avoue (« le même geste, aux mêmes lignes »).

- **`Scenes/Dungeon/menu_camp.gd:927-950` contre `Scenes/Hub/popup_fiche_perso.gd:2260-2283`** : la confirmation « cible ALL_ALLY » (choix des noms, texte, `exclusive = false`) est recopiée mot pour mot.

- **`Engine/utils/constants.gd:2159` contre `Engine/fiches/definitions_personnage.gd:1005`** : le lister récursif des `.tres` d'un dossier est écrit deux fois à l'identique.

- **`Engine/regles/regles_d100.gd:39`** : `const CRITICAL_VALUE: float = 1.5` recopie `GameConstants.BASE_CRIT_MULTIPLIER` (constants.gd:22), que le d20 utilise (`regles_d20.gd:379`). Deux systèmes, mais une seule valeur de règle écrite deux fois.

- **`Engine/utils/constants.gd:5-17`** : `Engine/` porte 13 chemins `res://Scenes/…` (MENU_PRINCIPAL, BATTLE_SCREEN…). Ce ne sont que des chaînes, mais c'est bien une dépendance Engine → Scenes (§ 6).

---

## 3. Typage

Le projet tient remarquablement bien sa convention : **sur 107 scripts, une seule variable locale non typée** et **aucune fonction sans `-> type`**.

- `Engine/fiches/fiche_item.gd:898` — `var total = DiceUtils.get_value(effet_value)` (ni `:` ni `:=`).
- `Scenes/Maps/map_creator.gd:26-27` — `var export_btn = _on_export_pressed` et `var clear_btn = func(): clear()` : des `Callable` implicites.
- Paramètres sans type (**56 au total**, tous de la même famille) : les fonctions qui reçoivent un objet de donjon non typé — `Engine/combat/fouille.gd:50`, `Engine/combat/case_donjon.gd:34`, `Engine/combat/piege.gd:19`, `Engine/combat/usage.gd:22`, `Engine/combat/serrure.gd:64` (`static func est_cache(objet) -> bool:`, etc.). Le typage demanderait de nommer la classe commune (`FichePlaceable`).
- `Scenes/Dungeon/dungeon.gd:24-25` — `@onready var zone_equipe = find_child(…)` et `panneau_lateral` : sans type **et jamais utilisées** (voir § 5).
- `Engine/utils/constants.gd:5-17` — les constantes de chemin n'ont pas `: String`, contrairement à `DOSSIER_PORTRAITS: String` (ligne 146).

---

## 4. Performances (lectures de code, non mesurées)

**Le point le plus lourd — et c'est en partie ma dette** : chaque `get_stat_totale` reconstruit tout.
`Engine/fiches/fiche_entite.gd:2311` → `_modificateurs()` → `get_capacites_passives()` → `get_capacites_connues()` → `get_toutes_capacites().duplicate()` + parcours de l'équipement. Les conséquences en cascade :
- `get_caracteristiques_pour_formule()` (ligne 1891) lit les **dix** caractéristiques ⇒ dix reconstructions complètes, à chaque lecture d'un don qui cite une caractéristique (et un don se relit à chaque total).
- `niveau_d_emplacement_pour` (ligne 3675) et `get_niveaux_de_slot_possibles` (ligne 3693) rappellent `get_slots_libres` → `_modificateurs()` **par niveau**.
- `Engine/fiches/fiche_entite.gd:6179` : `get_capacites_connues()` (rebâtie) est appelée **dans** la boucle du catalogue.

Ailleurs :
- `Scenes/Battle/combat.gd:838-848` : `_mettre_a_jour_affichage_monstres()` / `_equipe()` sont appelés **par cible**, à chaque coup — chaque appel recalcule les places (`_calculer_les_places`) et recrée des `Tween` (lignes 1770, 1783).
- `Scenes/Battle/combat.gd:1799,1802` : `get_node_or_null("SpriteMonstre")` / `"LabelInfo"` dans la boucle des slots, à chaque rafraîchissement.
- `Scenes/Battle/combat.gd:2436` : `print()` à **chaque ligne de journal** (chemin très chaud).
- `Scenes/World/worldmap.gd:181 + 563` : `set_process(true)` inconditionnel, et `_process` rafraîchit le lecteur de coordonnées **à chaque image**.
- `Scenes/Hub/selecteur_competences.gd:142` : `_infobulle_competence` rebalaie tout `GameConstants.COMPETENCES` pour chaque compétence — construction **O(n²)** de la liste.
- `Engine/fiches/statuts.gd:449` : `sort_custom` dont le comparateur appelle `_cle_de_tri`, qui formate une chaîne **et** alloue `GameConstants.States.keys()` à chaque comparaison.
- `Scenes/Hub/selecteur_de_portrait.gd:173` : `Portraits.get_les_portraits()` re-balaye récursivement les deux dossiers (≈344 fichiers) **à chaque sélection** de la liste.
- `Engine/jeu/signes_de_chance.gd:27` : `get_les_signes()` relit le dossier et `load()` chaque `.tres` à chaque appel — appelé une fois par personnage à la création de la guilde.
- `Engine/fiches/fiche_site.gd:291` : `load()` de l'icône de carte à chaque appel quand elle n'est pas posée sur la fiche.
- `Engine/regles/identification.gd:104-105` : `get_rang_depuis_jet(jet, total, dds)` appelé **deux fois** avec les mêmes arguments (une fois pour `rang`, une fois pour `reussi`).

---

## 5. Code mort, affichages, structure

**Fonctions jamais appelées** (vérifié par recherche sur tout le projet) :
- `Scenes/Battle/combat.gd:1665` — `_get_modificateur_stat` (0 appelant).
- `Scenes/Hub/popup_fiche_perso.gd:1349` — `_dons` (les appels passent par `_ajouter_les_traits_et_dons`).
- `Scenes/Hub/popup_fiche_adversaire.gd:127` — `get_adversaire`.
- `Scenes/Debug/menu_debug.gd:306` — `_ouvrir_la_fiche` (appelée seulement par un test ; les boutons « Fiche » ont été retirés, commentaire lignes 133-136).
- `Engine/regles/regles_d100.gd:386` (`calculer_degats`) et `Engine/regles/regles_d20.gd:395` (`caracteristique_de_competence`, voir § 2) — aucune utilisation hors `Tests/`.
- `Scenes/Battle/combat.gd:1680-1691` (`verifier_avancement_lignes2`, entièrement commenté) et `:1152` (ancienne signature d'`executer_capacite` laissée en commentaire).

**Variables mortes** : `Scenes/Dungeon/dungeon.gd:24-25` (`zone_equipe`, `panneau_lateral`), `Scenes/Hub/tavern_screen.gd:25` (`perso_fiche_actuel`, avec un commentaire de gabarit resté là).

**Chemins de nœuds fragiles** :
- `Scenes/Dungeon/dungeon.gd:73` — `get_node_or_null("VuePrincipale/ZoneEquipeDonjon/Hero%d")` : la scène a `HBoxContainer/VuePrincipale/…` (vérifié dans `dungeon.tscn`), donc ce chemin est **toujours null** ; seul le repli `find_child` sauve l'affichage.
- `Scenes/Dungeon/menu_camp.gd:567` : `_rafraichir_fiches` remplit `ListeFiches`, qui vit dans `HBoxFiches` — `visible = false` dans la scène (`menu_camp.tscn:131-132`). Le commentaire du script (lignes 604-607) assume que la rangée a été remplacée par les boutons de nom : c'est donc du travail invisible volontaire, mais qui se fait à chaque ouverture.

**Affichages de mise au point restés là** : `Scenes/Battle/combat.gd:2436`, `Scenes/Maps/map_creator.gd:59`, `Scenes/World/worldmap.gd:580`.

**Identifiants anglais dans un fichier français** : `Scenes/Battle/combat.gd:103-105` (`monster_surprised`, `player_surprised`, `fuite_enabled`).

---

## 6. À trancher (je ne sais pas si c'est un défaut)

- **`Engine/fiches/fiche_entite.gd:4339`** — `floori(modificateur * BONUS_DEGATS_MAIN_SECONDAIRE)`. Pour un modificateur de −3, la main secondaire donne **−2** (et non −1,5 arrondi à −1) : le malus est donc plus fort que la moitié. C'est **cohérent** avec le plancher que le projet applique partout ailleurs (un modificateur de caractéristique de 9 vaut −1, pas 0) — à toi de dire laquelle des deux lectures est la bonne. Le chemin « deux mains », juste en dessous (ligne 4343), protège explicitement le négatif ; celui-ci, non.
- **`Engine/utils/constants.gd:5-17`** — les chemins de scènes dans `Engine/`. Aucun import de code, seulement des chaînes, et c'est la convention admise du projet (`LIEU_DE_DEPART`) : à garder si c'est un choix, à déplacer ailleurs sinon.
- **`Engine/utils/constants.gd:2394/2423`** — `AC` et `DEFENSE` rendent le même mot (`get_nom_defense()`), donc « CA » en d20 pour les deux. À confirmer comme voulu.
- **`Engine/regles/regles_d100.gd:39`** — `CRITICAL_VALUE` recopie `GameConstants.BASE_CRIT_MULTIPLIER` : les deux systèmes sont indépendants par décision, mais la valeur identique est écrite deux fois.
- **`Engine/combat/application_effets.gd:117`** — `effet.formule_effective(0, 0, niveau_de_l_effet)` : le niveau du lanceur vaut **0**. Un effet porté par un piège ou un événement ne profite donc jamais d'une croissance de niveau. À confirmer (il n'y a pas de lanceur, dans un piège).
- **`Engine/objets/parchemins.gd:37`** — le jet de parchemin tire en dur `DiceUtils.random_int(1, 20)` sans lire `GameState.systeme_de_regles`, alors que `Identification` le fait. En partie d100, la règle joue donc l'échelle d20 (à confirmer : les parchemins existent-ils en d100 ?).
- **`Engine/fiches/fiche_item.gd:1848`** — `bonus_penetration_sorts` est bien **lu** par `FicheEntite._bonus_d_un_objet` (ligne 1848) et `get_stat_totale("penetration_sorts")` (ligne 2229), mais il n'apparaît pas dans les résumés d'affichage des objets (`get_bonus_texte`, ligne 738) ni dans `EQUIPEMENT_STATS` — un objet qui ne donne que ça n'annonce rien.

---

## 7. Signalé par l'audit, NON revérifié par moi

À confirmer avant d'agir (je ne les ai pas ouverts ligne à ligne) :

- `Engine/regles/regles_combat.gd:379` — le commentaire décrirait une « absorption explicite de la fiche d'abord » que le code ne fait pas séparément.
- `Engine/combat/fouille.gd:39` — l'entrée `COMPETENCE_PAR_TYPE["PLACEABLE"] = "investigation"` serait morte (`get_competence` rend « perception » pour tout placeable caché).
- `Engine/region/repos.gd:103` — le commentaire promet « ou null (dernier recours : la moins chère) », le code rend `null` sans repli.
- `Engine/fiches/fiche_entite.gd:2640` — `_string_vers_effect_target` rend `HP` pour tout nom inconnu : une statistique mal nommée recevrait les effets visant les PV.
- `Engine/fiches/definition_classe.gd:422` — `get_attaques_maximum()` ne lit que `Array` et `String` : un `int` fixe dans `attaques` rendrait 1.
- `Scenes/Battle/combat.gd:2620-2627` — le clic gauche « cible alliée » serait inatteignable (la carte de héros est un `Button` qui consomme le clic).
- `Engine/fiches/definitions_personnage.gd:1282` — deux tables d'XP par défaut différentes entre `_progression_xp()` et le champ `DefinitionClasse.xp_par_niveau`.

---

## 8. Points en suspens connus (rappel, hors audit)

Ces quatre-là viennent de nos échanges précédents et ne sont pas des trouvailles de ce balayage :

- la borne « au moins 1 PV par niveau » n'est pas tranchée ;
- les **usages** de certaines capacités ne sont pas comptés ;
- recharger une sauvegarde **re-tire les réserves** (à vérifier) ;
- les avertissements affichés au rechargement d'une partie (`ia_specifiques.gd:58`, `disposition_combat.gd:312`, `combat.gd:660`, `point_interet.gd:93/94/99`, `worldmap.gd:804/805/834`) — constatés en session, à reproduire.
