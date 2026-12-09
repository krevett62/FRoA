# Rapport d'audit — `Engine/` et `Scenes/` — **ce qui reste à faire**

**Périmètre** : les 107 scripts de `Engine/` (79 fichiers, ~29 700 lignes) et de `Scenes/` (28 fichiers, ~18 200 lignes). `Tests/` est exclu.
**Numéros de ligne** : ceux du dépôt au 10 décembre 2026 (commit `81827a7`) — tu édites tes fichiers en direct, donc quand un numéro ne tombe pas juste, cherche par le NOM cité (il ne bouge pas, lui).

⚠️ **Ce fichier ne contient plus que ce qui est ENCORE ouvert** : les points corrigés et la section « ce qui est propre » en ont été retirés le 10 décembre 2026. Le détail de ce qui a été corrigé, et le test qui garde chaque correction, sont dans l'historique git.

**Comment il a été fait** : un balayage statique des 107 scripts, puis quatre relectures croisées par zone. Les trouvailles des **§ 1 et 5** (incohérences, « à trancher ») ont été **revérifiées par moi, fichier ouvert** — tu peux les traiter les yeux fermés. Celles des **§ 3 et 4** viennent des relectures et portent leur numéro de ligne ; le **§ 6** dit lesquelles je n'ai PAS rouvertes. Il n'y a pas eu de profilage à l'exécution : les « performances » sont des lectures de code, pas des mesures au chronomètre.

---

## 1. Incohérences (règle en double, ou commentaire qui ment)

- **`Scenes/Hub/temple_screen.gd:49` et `Scenes/Hub/town_hub.gd:37` — le MÊME geste d'ouverture, écrit deux fois.**
  Quand on lance un de ces écrans à froid (depuis l'éditeur, par exemple), aucune partie n'est chargée : le code reprend alors **la sauvegarde la plus récente, et s'il n'y en a aucune il repart de la guilde initiale**. Ces cinq lignes sont écrites dans le temple ET dans le hub (le commentaire du temple l'avoue : « le même geste, aux mêmes lignes »). Aujourd'hui les deux sont justes — c'est le jour où cette reprise changera de règle qu'il faudra penser aux deux. Le correctif tient en une méthode de `GameState` que les deux appelleraient.

- **`Scenes/Dungeon/menu_camp.gd:927` et `Scenes/Hub/popup_fiche_perso.gd:2260` — le MÊME dialogue « sur qui ? », écrit deux fois.**
  Avant de boire une potion de groupe au camp, ou de lancer un sort de camp depuis la fiche, le jeu demande confirmation **en nommant les cibles** (« Utiliser Potion de soin sur toute l'équipe (Alys, Ragnar) ? »). Les deux écrans bâtissent ce dialogue mot pour mot : même assemblage des noms, même `ConfirmationDialog` jetable (`exclusive = false`, `queue_free` sur les deux issues) — seuls le titre, le verbe et le bouton changent. Là encore les deux sont justes ; c'est une copie de plus à corriger le jour où la question changera de forme (elle a déjà changé une fois, à ta demande).

- **`Engine/utils/constants.gd:2160`, `Engine/fiches/definitions_personnage.gd:1005` et `Engine/jeu/configuration_partie.gd:162` — le MÊME lister de `.tres`, écrit TROIS fois.**
  « Tous les `.tres` d'un dossier, sous-dossiers compris » est le geste qui fait qu'un catalogue n'a aucune liste à tenir à jour. Il existe à trois endroits, en trois fonctions identiques : la publique `GameConstants.fichiers_de` (4 appelants) et deux copies privées `_tres_du_dossier` (les définitions de personnage, les configurations de partie — celle-là sans le test « le dossier existe-t-il ? », que son appelant fait juste avant). Aucune n'est fausse : le jour où la règle change (ignorer un `.tres~`, par exemple), c'est trois fois. Correctif : supprimer les deux privées et appeler `GameConstants.fichiers_de`.

---

## 2. Typage

Le projet tient remarquablement bien sa convention : **sur 107 scripts, une seule variable locale non typée** et **aucune fonction sans `-> type`**.

- `Engine/fiches/fiche_item.gd:898` — `var total = DiceUtils.get_value(effet_value)` (ni `:` ni `:=`).
- `Scenes/Maps/map_creator.gd:26-27` — `var export_btn = _on_export_pressed` et `var clear_btn = func(): clear()` : des `Callable` implicites.
- Paramètres sans type (**56 au total**, tous de la même famille) : les fonctions qui reçoivent un objet de donjon non typé — `Engine/combat/fouille.gd:50`, `Engine/combat/case_donjon.gd:34`, `Engine/combat/piege.gd:19`, `Engine/combat/usage.gd:22`, `Engine/combat/serrure.gd:64` (`static func est_cache(objet) -> bool:`, etc.). Le typage demanderait de nommer la classe commune (`FichePlaceable`).
- `Scenes/Dungeon/dungeon.gd:24-25` — `@onready var zone_equipe = find_child(…)` et `panneau_lateral` : sans type **et jamais utilisées** (voir § 4).
- `Engine/utils/constants.gd:5-17` — les constantes de chemin n'ont pas `: String`, contrairement à `DOSSIER_PORTRAITS: String`.

---

## 3. Performances (lectures de code, non mesurées)

**Le point le plus lourd — et c'est en partie ma dette** : chaque lecture de statistique reconstruit tout.
`Engine/fiches/fiche_entite.gd` — `get_stat_totale` (ligne 2166) → `_modificateurs()` (1732) → `get_capacites_passives()` → `get_capacites_connues()` → `get_toutes_capacites().duplicate()` + parcours de l'équipement. Les conséquences en cascade :
- `get_caracteristiques_pour_formule()` (1892) lit les **dix** caractéristiques ⇒ dix reconstructions complètes, à chaque lecture d'un don qui cite une caractéristique (et un don se relit à chaque total).
- `niveau_d_emplacement_pour` (3667) et `get_niveaux_de_slot_possibles` (3690) rappellent `get_slots_libres` → `_modificateurs()` **par niveau**.
- `get_capacites_connues()` (rebâtie) est appelée **dans** la boucle du catalogue (ligne 6230).

Ailleurs :
- `Scenes/Battle/combat.gd:838-848` : `_mettre_a_jour_affichage_monstres()` / `_equipe()` sont appelés **par cible**, à chaque coup — chaque appel recalcule les places (`_calculer_les_places`) et recrée des `Tween`.
- `Scenes/Battle/combat.gd:1801` : `get_node_or_null("SpriteMonstre")` / `"LabelInfo"` dans la boucle des slots, à chaque rafraîchissement.
- `Scenes/Battle/combat.gd:2438` : `print()` à **chaque ligne de journal** (chemin très chaud).
- `Scenes/World/worldmap.gd:181 + 563` : `set_process(true)` inconditionnel, et `_process` rafraîchit le lecteur de coordonnées **à chaque image**.
- `Scenes/Hub/selecteur_competences.gd:142` : `_infobulle_competence` rebalaie tout `GameConstants.COMPETENCES` pour chaque compétence — construction **O(n²)** de la liste.
- `Engine/fiches/statuts.gd:449` : `sort_custom` dont le comparateur appelle `_cle_de_tri`, qui formate une chaîne **et** alloue `GameConstants.States.keys()` à chaque comparaison.
- `Scenes/Hub/selecteur_de_portrait.gd:173` : `Portraits.get_les_portraits()` re-balaye récursivement les deux dossiers (≈344 fichiers) **à chaque sélection** de la liste.
- `Engine/jeu/signes_de_chance.gd:27` : `get_les_signes()` relit le dossier et `load()` chaque `.tres` à chaque appel — appelé une fois par personnage à la création de la guilde.
- `Engine/fiches/fiche_site.gd:291` : `load()` de l'icône de carte à chaque appel quand elle n'est pas posée sur la fiche.
- `Engine/regles/identification.gd:104-105` : `get_rang_depuis_jet(jet, total, dds)` appelé **deux fois** avec les mêmes arguments (une fois pour `rang`, une fois pour `reussi`).

---

## 4. Code mort, affichages, structure

**Fonctions jamais appelées** (vérifié par recherche sur tout le projet) :
- `Scenes/Battle/combat.gd:1667` — `_get_modificateur_stat` (0 appelant).
- `Scenes/Hub/popup_fiche_perso.gd:1349` — `_dons` (les appels passent par `_ajouter_les_traits_et_dons`).
- `Scenes/Hub/popup_fiche_adversaire.gd:127` — `get_adversaire`.
- `Scenes/Debug/menu_debug.gd:306` — `_ouvrir_la_fiche` (appelée seulement par un test ; les boutons « Fiche » ont été retirés, commentaire lignes 133-136).
- `Engine/regles/regles_d100.gd:386` (`calculer_degats`) et `Engine/regles/regles_d20.gd:395` (`caracteristique_de_competence`) — aucune utilisation dans le jeu, seul `Tests/` les appelle.
- `Scenes/Battle/combat.gd:1682` (`verifier_avancement_lignes2`, entièrement commenté) et `:1154` (ancienne signature d'`executer_capacite` laissée en commentaire).

**Variables mortes** : `Scenes/Dungeon/dungeon.gd:24-25` (`zone_equipe`, `panneau_lateral`), `Scenes/Hub/tavern_screen.gd:23` (`perso_fiche_actuel`, avec un commentaire de gabarit resté là).

**Chemins de nœuds fragiles** :
- `Scenes/Dungeon/dungeon.gd:73` — `get_node_or_null("VuePrincipale/ZoneEquipeDonjon/Hero%d")` : la scène a `HBoxContainer/VuePrincipale/…` (vérifié dans `dungeon.tscn`), donc ce chemin est **toujours null** ; seul le repli `find_child` sauve l'affichage.
- `Scenes/Dungeon/menu_camp.gd:567` : `_rafraichir_fiches` remplit `ListeFiches`, qui vit dans `HBoxFiches` — `visible = false` dans la scène (`menu_camp.tscn:131-132`). Le commentaire du script assume que la rangée a été remplacée par les boutons de nom : c'est donc du travail invisible volontaire, mais qui se fait à chaque ouverture.

**Affichages de mise au point restés là** : `Scenes/Battle/combat.gd:2438`, `Scenes/Maps/map_creator.gd:59`, `Scenes/World/worldmap.gd:580`.

**Identifiants anglais dans un fichier français** : `Scenes/Battle/combat.gd:103-105` (`monster_surprised`, `player_surprised`, `fuite_enabled`).

---

## 5. À trancher (je ne sais pas si c'est un défaut)

- **`Engine/combat/application_effets.gd:117`** — `effet.formule_effective(0, 0, niveau_de_l_effet)` : le niveau du lanceur vaut **0**. Un effet porté par un piège ou un événement ne profite donc jamais d'une croissance de niveau. À confirmer (il n'y a pas de lanceur, dans un piège).
- **`Engine/objets/parchemins.gd:37`** — le jet de parchemin tire en dur `DiceUtils.random_int(1, 20)` sans lire `GameState.systeme_de_regles`, alors que `Identification` le fait. En partie d100, la règle joue donc l'échelle d20 (à confirmer : les parchemins existent-ils en d100 ?).
- **`Engine/fiches/fiche_item.gd:1848`** — `bonus_penetration_sorts` est bien **lu** par `FicheEntite._bonus_d_un_objet` et `get_stat_totale("penetration_sorts")`, mais il n'apparaît pas dans les résumés d'affichage des objets (`get_bonus_texte`) ni dans `EQUIPEMENT_STATS` — un objet qui ne donne que ça n'annonce rien.

---

## 6. Signalé par l'audit, NON revérifié par moi

À confirmer avant d'agir (je ne les ai pas ouverts ligne à ligne) :

- `Engine/regles/regles_combat.gd:379` — le commentaire décrirait une « absorption explicite de la fiche d'abord » que le code ne fait pas séparément.
- `Engine/combat/fouille.gd:39` — l'entrée `COMPETENCE_PAR_TYPE["PLACEABLE"] = "investigation"` serait morte (`get_competence` rend « perception » pour tout placeable caché).
- `Engine/region/repos.gd:103` — le commentaire promet « ou null (dernier recours : la moins chère) », le code rend `null` sans repli.
- `Engine/fiches/fiche_entite.gd` — `_string_vers_effect_target` rend `HP` pour tout nom inconnu : une statistique mal nommée recevrait les effets visant les PV.
- `Engine/fiches/definition_classe.gd:422` — `get_attaques_maximum()` ne lit que `Array` et `String` : un `int` fixe dans `attaques` rendrait 1.
- `Engine/fiches/definitions_personnage.gd:1282` — deux tables d'XP par défaut différentes entre `_progression_xp()` et le champ `DefinitionClasse.xp_par_niveau`.

---

## 7. Points en suspens connus (rappel, hors audit)

Ces quatre-là viennent de nos échanges précédents et ne sont pas des trouvailles de ce balayage :

- la borne « au moins 1 PV par niveau » n'est pas tranchée ;
- les **usages** de certaines capacités ne sont pas comptés ;
- recharger une sauvegarde **re-tire les réserves** (à vérifier) ;
- les avertissements affichés au rechargement d'une partie (`ia_specifiques.gd:58`, `disposition_combat.gd:312`, `combat.gd:660`, `point_interet.gd:93/94/99`, `worldmap.gd:804/805/834`) — constatés en session, à reproduire.
