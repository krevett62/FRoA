# Moteur — ForgottenRealmsOfAshes

**Engine-readme v0.1** — relevé écrit le 6 décembre 2026 en lisant `res://Engine/` (66 scripts, ~22 000 lignes).
Une ligne par chose gérée, classée par objet. Aucun détail de formule : pour ça, ouvrir le fichier nommé.

---

## Ce qu'est `Engine/`

- `Engine/` = **les règles et la logique des données**. Aucun écran, aucune couleur, aucune mise en page : la présentation vit dans `Scenes/`.
- **Deux systèmes de règles coexistent** : `d20` (D&D / Wizardry) et `d100` (le moteur VBA d'origine). Une partie n'en joue **qu'un**, jamais les deux.
- Découpage : `regles/` dit qui décide · `fiches/` porte les données · `jeu/` tient l'état de la partie · `monde/` gère villes, voyages et commerce · `combat/` ce qui se passe en jeu · `utils/` les constantes et les outils.

## Les trois règles d'or du dossier

- **Une règle = un seul endroit** qui la décide ; l'écran ne fait qu'afficher et appeler.
- **`GameConstants` porte le vocabulaire ET les réglages** : c'est le fichier qu'on édite pour régler le jeu.
- **Les valeurs sauvegardées sont des INDEX d'énuméré** : on n'insère jamais un membre au milieu d'un énuméré.

---

## 1. Les systèmes de règles (`regles/`)

- `ReglesCombat` — l'**interface** : la boucle de tours et l'IA demandent « que se passe-t-il ? » et appliquent la réponse.
- `ReglesD20` — jet vs classe d'armure, 1 naturel = échec, 20 naturel = touche et majore (×1,5), DD, sauvegardes.
- `ReglesD100` — le système « J-RPG » du classeur : attaque contre défense, sans classe d'armure.
- `ParametresD100` — les paramètres d'un pouvoir dans le d100, **ignorés** par le d20 (une capacité peut porter les deux jeux).
- `ProgressionD100` — courbe de montée A·n² + B·n + C × un tirage, et la croissance des PV.
- `ResultatAttaque`, `ResultatCompetence`, `ResultatDefenses` — les **résultats neutres** : les règles calculent, l'affichage s'en sert sans connaître une seule formule.
- Trois **éditions du d20** gérées (uniquement les bases, les règles sont groso-modo adaptées de la 5e): 3e (tables et points de compétence), 4e (+niveau/2 partout), 5e (+bonus de maîtrise).
- Deux styles de combat "Classique" tour par tour vue à la première personne ou "Tactique" tour par tour avec déplacements sur une grille

## 2. Le personnage (`FicheEntite`)

- Identité — nom, icône, sprite, **gabarit** (6 tailles, déduit de la dimension du sprite), classe, race, alignement.
- Caractéristiques — 6 par système (FOR/DEX/CON/INT/SAG/CHA en d20 ; FOR/CON/AGI/DEX/INT/MEN en d100) ; les 4 autres existent aussi et attendent leur nom.
- Défenses — classe d'armure, **trois sauvegardes** (Vigueur, Réflexes, Volonté), résistance à la magie, résistance aux sorts, réduction et résistance par type de dégâts, **dissimulation** (%).
- Combat — niveau, initiative, dé de vie, PV / MP / SP (actuels et maxima), bonus d'attaque, bonus de dégâts, pénétration des sorts, **nombre d'attaques**, attaques de la **main secondaire**.
- Attaque naturelle (monstres) — dégâts, type, portée, statut infligé, arme tenue à deux mains.
- Magie — grimoire, **emplacements par niveau** (10 niveaux), mana (MP/TP), vigueur (SP), capacités innées, **mémorisation**, sorts mémorisés, talents de classe, talents de race, dons, usages et coûts par capacité.
- Compétences — onze valeurs pour dix compétences (crochetage et désamorçage partagent la même entrée) : athlétisme, acrobaties, crochetage, désamorçage, discrétion, investigation, connaissances, médecine, perception, survie, personnalité.
- Progression des compétences — rangs et points (3e édition), degrés et choix (4e et 5e), expertises, maîtrises et kits de classe.
- Équipement — **14 emplacements** nommés (deux mains, torse, tête, épaules, bras, mains, taille, jambes, pieds, anneaux gauche et droit, amulette) + **30 cases de sac**.
- Un objet se porte **aux deux doigts** pour les anneaux ; le reste a un emplacement unique.
- Monstres — distance de combat, XP donnée, or, **table de trésor** (fiche pondérée ou table en propre), chance de trésor, tirages, **IA** (`ai_bit`, poids des pouvoirs), scripts d'IA.
- XP et montée — XP courante, autorisation de monter, choix en attente (dons, sorts, caractéristique).
- Tout total se lit **modificateurs compris** : base + objets + états + dons + édition, avec la règle de cumul qui tranche.
- Les objets d'une fiche sont **rendus uniques** : le `.tres` d'un objet sert de modèle partagé, jamais d'instance.
- Animations: idle, walk, attack, hurt, cast, die, dead (possibilité de variantes: attack2, attack3, etc...)

## 3. Les classes et les races

- `DefinitionClasse` — dé de vie, progressions (attaque, nombre d'attaques, sauvegardes, mana, SP, emplacements de sorts), capacités apprises, choix de dons et de sorts, équipement de départ, prérequis, compétences de classe, plafond de niveau, style de magie, édition, caractéristique d'incantation, courbe d'XP, coût d'entraînement.
- Une classe **décide de ce qu'elle fait** : elle qui sait si elle lance par mana, par emplacements, ou les deux.
- `DefinitionRace` — modificateurs de caractéristiques, résistances, dons raciaux, immunités, classes acceptées et plafond de niveau.
- `DefinitionsPersonnage` — le chargement : classes, races et archétypes, **un dossier à la fois** (celui de la configuration), plus les monstres par édition.
- Classes du d20 : les **14 classes de personnage** plus « monstre », puis psion, alchimiste et ingénieur, et **un monstre par édition** (pour qu'une créature monte de niveau selon ses règles).
- Classes du d100 : les **dix héros du classeur** et ses cinq archétypes de monstres.
- Races : humain, nain, elfe, halfelin, monstre (d20) et les cinq du d100 (Numan, Parmanien, Motavien, Dezolisien, Cyborg).

## 4. Création et montée de niveau

- `CreationPersonnage` — créer un aventurier et l'**entraîner** (le centre d'entraînement n'est qu'un appelant).
- Trois **méthodes de caractéristiques** : base fixe + modificateurs, répartition de points, ou tirage (jet par caractéristique).
- Trois **modes de montée** : immédiate, au repos, ou au centre d'entraînement (le mode est un réglage de partie).
- Quatre **façons de grandir** : pourcentages du d100, gains fixes, **points à répartir** (le joueur choisit), et le socle commun qui rend les gains nommés.
- À la montée : capacités apprises, dons et sorts proposés, augmentation de caractéristique, emplacements et usages qui suivent.
- Ouvrir un **roster** recalcule ce qui découle de la classe (sauvegardes, CA) : un `.tres` écrit avant une règle reste un modèle.

## 5. Les objets (`FicheItem`)

- Identité — identifiant, icône, nom, **nom non identifié** et état identifié ou non, description, **valeur en or**, jetable, revendable, poids, rareté (couleur d'affichage).
- Type : arme, armure, bouclier, accessoire, consommable, objet de quête, divers, trésor (+ deux réponses de boutique : aucun / tous).
- Inventaire — **empilable** avec pile maximale, emplacement, **maudit** (impossible à retirer sans sort).
- Restrictions — minimums de caractéristiques et de niveau, classes, races et alignements autorisés.
- Combat — type de dégâts et dé, **caractéristique qui s'ajoute** aux dégâts, durée, portée, statut infligé, statut porté, **propriétés d'arme** (versatile, finesse, légère), attaque qui touche tout le groupe.
- Bonus passifs une fois équipé — CA, plafond de Dextérité (armures), attaque, attaque des sorts, dégâts, les dix caractéristiques, les trois sauvegardes, RM, pénétration des sorts, dissimulation, magie, défense magique, résistances et réductions par type.
- Capacités liées — utilisation, **charges** (et destruction quand vidé), capacités octroyées, capacités sur touche, recharge journalière, chance de rupture (d100).
- `est_maudit`, `droppable` et `sellable` décident ensemble de ce qu'on peut faire d'un objet ; un objet de quête ne tombe pas et ne se revend pas.
- Types de dégâts : **28** dans l'énuméré commun — **15** pour le d20, **24** pour le d100 — plus « aucun » et « arme », qui ne sont pas des types réels.

## 6. Capacités, sorts et dons

- `FicheCapacite` — le pouvoir : catégorie (sort, compétence, don), actif ou passif, classe et race, système, niveau requis, coût et son montant, niveau d'emplacement, usages et taux de recharge.
- Son ciblage (8 cibles), sa portée (3 distances : mêlée, intermédiaire, longue), sa zone (donjon ou extérieur), sa durée.
- Ses effets : ceux du lancement, plus ceux **en cas de touche** et **en cas d'échec**.
- Ce qu'il impose et ce qu'il retire : statut infligé, statuts soignés (ou tous d'un coup), immunités accordées, cible les morts, ne touche pas (`no_attack`).
- Sa touche : défense ciblée (CA, Vigueur, Réflexes ou Volonté), attaque de sort, résistance à la magie et aux sorts activables, modification de RM.
- Hors combat : sort de camp, **rituel** (camp seulement), téléportation (entrée du donjon ou lieu connu).
- Le d100 garde ses propres paramètres à côté des communs ; un poids d'IA et un effet visuel servent au combat.
- Huit **mécaniques de coût** : aucune, mana (MP), vigueur (SP), emplacement de sort, à volonté, par rencontre, par jour, **recharge** (usages qui reviennent au fil des tours).
- `EffetCapacite` — le verbe : 7 types (dégâts, soins, renfort, malus, dissipation, dégâts d'arme en pourcentage, **exécution**), **54 cibles**, 4 durées (instantané, tours, heures, permanent).
- Une cible peut être une valeur, une caractéristique, une sauvegarde, une compétence, une quantité globale (« toutes les caractéristiques », « tous les jets », « toutes les sauvegardes ») ou une défense.
- Le **DD** se calcule (base + caractéristique + croissance), la cible `DD` n'est que le bonus ; l'attaque des sorts est un total à part.
- Croissance du DD : aucune, +moitié du niveau, +niveau.
- Trois **modes de cumul** : selon la source (défaut), toujours cumulable, ou jamais (un objet prend la place d'un état).
- `CatalogueCapacites` — identifiant → ressource : une classe ne retient que des identifiants.
- Les **dons** sont des capacités passives : valeur fixe exigée, ou tirée d'une caractéristique (le moine et sa Sagesse).

## 7. Les états (`Statut`, `Statuts`)

- **33 états nommés** : sommeil, poison, paralysie, défense, hâte, lenteur, étourdissement, confusion, charme, mort, cendres, aveuglement, sceau, pétrification, fatigué, épuisé, rompu, dégâts continus, maladie, deux états libres à scripter, bénédiction, bouclier, peau de pierre, peau de flammes, régénération, rage, affaiblissement, peur, malédiction, flou, dissimulation.
- Un état est une **définition** ; ce qu'un personnage a en ce moment vit dans sa fiche.
- Un état porte des **effets**, une durée, et dit s'il est favorable ou subi, s'il bloque l'action, s'il bloque la magie, s'il se dissipe en fin de combat, s'il est réservé aux morts.
- **Immunités** par fiche, et franchise par **famille** (soigner un état soigne ses variantes).
- La **fatigue** du personnage s'exprime par les mêmes états (fatigué, épuisé, rompu) — le palier se calcule, il ne se pose pas à la main.

## 8. Appliquer un effet

- `ApplicationEffets` — la règle écrite **une fois** pour tout ce qui n'est pas un pouvoir : pièges, placeables, événements.
- Les dégâts passent par les résistances, la réduction et l'**absorption** ; une absorption au-delà de 100 % transforme les dégâts en soins.
- Les PV temporaires sont un **emprunt** : crédités au-dessus du maximum, retirés à l'échéance.
- Les **paliers** d'encombrement et de fatigue sont des malus qui empruntent le chemin des états : tout total les voit.
- Les résistances du d100 sont **multiplicatives** : 1 normal, 0,5 résiste, 1,5 vulnérable, 0 ne fait rien.
- Chez lui, Bio, Mécanique et Mort-vivant ne sont pas des éléments mais des **natures** : un pouvoir « Mech » ne touche que les machines, un « Bio » que le vivant.

## 9. Le butin

- `Butin` — le bloc de butin écrit une fois, pour **les monstres ET les placeables** (un coffre, une tombe, un autel).
- `FicheTresor` — une table nommée, à entrées **pondérées**, réutilisable (butin par défaut d'une créature, ou coffre de l'étage).
- Une créature peut porter une fiche de trésor, une table en propre, ou les deux, avec chance de trésor et nombre de tirages.

## 10. Le donjon

- `FicheNiveau` — un étage : sa **carte** (une grille de codes), son **temps par pas**, son taux de rencontre par pas, ses **rencontres fixes**, ses **événements de case**, sa table de rencontres, sa **palette de placeables**, ses **fonds de combat** et ses **connexions** aux étages voisins (avec la case et l'orientation d'arrivée).
- Ses **textures 2.5D** : mur, torche, porte, porte verrouillée, escalier qui descend, escalier qui remonte, sol, plafond.
- `CodesDonjon` — le **seul** endroit qui dit ce que veut dire un code de case, et qui les lit **par famille** et non par préfixe.
- Les codes : `#` mur, `#T` torche, `.` sol, `P` porte, `PV` porte verrouillée, `S` escalier qui descend, `M` escalier qui remonte, `C` coffre, `E` sortie, `B` boss, `T` téléporteur.
- Une case = un mot : un code peut faire une, deux ou trois lettres, ce qui laisse de la place pour multiplier objets et variantes.
- `CaseDonjon` — lire une case **quelle que soit son écriture** (deux formes coexistent et c'est voulu).
- `Fouille` — les choses cachées (pièges, passages secrets) et **deux façons** de les trouver : le check passif, qui donne un indice à chaque pas, et l'inspection active.
- `Piege` et `FichePiege` — un piège déclaré dans la carte ou porté par une ressource ; **un piège révélé ne se déclenche plus**.
- `Serrure` — portes et coffres fermés à clé, ouverts par crochetage.
- `FichePlaceable` — tout ce qui se trouve sur une case : coffre, autel, statue, levier, dalle, porte.
- `Usage` — ce qu'un placeable **fait** quand on l'active, dans le vocabulaire des effets.
- `TableDonjon` — les tables de rencontres d'un étage : des entrées pondérées, chacune avec ses groupes (fiche, minimum, maximum, distance).

## 11. Le combat

- `GroupeEnnemis` — accueillir un monstre : toujours dupliqué du catalogue, équipement synchronisé, objets rendus uniques.
- `DispositionCombat` — où poser les monstres sur le fond du combat.
- `ZoneDePoseCombat` — où un monstre peut **se tenir** pendant un combat.
- `IASpecifiques` — les patrons de monstre du classeur VBA (les « SC_… »), plus l'IA lue dans la fiche du monstre.
- L'initiative, l'ordre des tours, les attaques multiples, les sauvegardes, les critiques et la mort sont résolus par le système de règles actif.
- `LancementsDeCamp` — les pouvoirs qu'on lance **hors combat** (au camp du donjon et depuis la fiche) : une seule règle, deux écrans.

## 12. Encombrement et fatigue

- `Charge` — **chaque système compte à sa façon** : le d20 pèse en kilos (sac + équipement), le d100 compte les objets.
- `PalierCharge` — des seuils en **ratio** de la charge libre (et non en kilos), chacun avec ses malus d'attaque et de défense.
- Seuils du d20 : encombré à 2,5 fois, surchargé à 5 fois ; du d100 : 8 et 15 objets.
- `Fatigue` — **le d20 seulement** : le d100 l'ignore complètement.
- La fatigue monte en marchant (3/h sous terre, 1/h sur la route), contre une référence de Constitution, et se plafonne.
- Trois seuils : 50 (fatigué), 75 (épuisé), 100 (rompu, dégâts doublés).

## 13. Le monde et les voyages

- `FicheMonde` — la carte du monde, son échelle et sa table d'événements de route : une donnée pure.
- `DefinitionMonde` — les mondes listés depuis `Resources/Worlds`, plus celui par défaut.
- `FicheSite` — un lieu (ville, donjon, point d'intérêt) : ce qu'on y trouve, ses services, ses entrées.
- `DefinitionSites` — les lieux listés depuis `Resources/Sites`.
- `Voyage` — distance, heures de marche (une échelle transforme les pixels en heures), étapes, et le risque de la nuit.
- `EvenementVoyage` — ce qui peut arriver en route : rencontre, mauvaise surprise, combat, objet trouvé.
- `TempsJeu` — l'horloge : jour et heure, avance en minutes (pas, fouille, geste, étape), nuit et aube.
- `EntreesDonjon` — les points `E` **débloqués**, retenus par la partie (donjon + coordonnées) et non par l'équipe.

## 14. Les équipes et les lieux

- `PartyData` — une équipe : son nom, son **statut**, son **lieu**, son étage de donjon.
- `GameState` — jusqu'à **4 équipes** et **20 personnages** ; l'équipe active, le lieu de chacune, l'équipe par membre.
- Passages : envoyer en exploration, rappeler à l'auberge, parquer, reprendre, sortir sur la carte, placer dans un donjon.
- **Un seul chemin** déplace une équipe (la téléportation) ; un trajet n'est pas un lieu.
- Transfert et séparation d'un membre entre équipes, avec les raisons de refuser (c'est le **lieu** qui juge, pas le statut).
- Les **morts vont en dernière ligne** ; retirer un membre et dissoudre une équipe ne se font qu'au bon endroit.
- Personnages disponibles à l'auberge, équipes au même endroit, texte de l'endroit (« en route », « au donjon »…).

## 15. L'économie

- `FicheBoutique` — la **définition** d'une boutique : ce qu'elle vend, ses prix, ce qu'elle rachète.
- `Boutique` — son **état** : ce qu'il lui reste en rayon et ce qu'on lui a vendu, d'une visite à l'autre.
- `Marche` — les prix d'achat et de revente, en un seul endroit ; l'écran du marchand ne fait que présenter.
- Rien n'écrit l'or directement : les transactions passent par les règles, qui rendent un compte rendu.

## 16. Le repos et l'hébergement

- `Repos` — quelles qualités existent, ce qu'elles coûtent et ce qu'elles rendent ; les seuils ici, les prix dans `GameConstants`.
- `QualiteRepos` — une qualité d'hébergement : sa part de PV et de magie, ses emplacements, ses usages, son ratio de fatigue.
- Cinq qualités : camp et écurie (gratuits), dortoir, chambre et suite (5, 20 et 50 pièces).
- **Deux modes de repos** réglables par partie : **au jet** (dés + modificateur de Constitution) ou **au pourcentage** (part du maximum).
- Ce que le repos ne fait pas : **il ne soigne ni les états ni la mort** — pour les blessures il y a l'auberge, pour le reste un temple.

## 17. Le temple

- `ServicesDuTemple` — les **sacrements** : ce qu'un prêtre rend contre de l'or, sans une ligne de présentation.
- Huit sacrements : bénédiction, protection, soin, poison, maladie, malédiction, résurrection, miracle (de 50 à 1500 pièces).
- Une maladie se soigne **par famille** ; une majoration de prix est possible selon le lieu.

## 18. La partie et les sauvegardes

- `ConfigurationPartie` — **un jeu, c'est une configuration** : système de règles, dossiers lus (classes, races, roster), mode de montée, méthode de caractéristiques, mode de repos ; une seule est active et elle s'annonce au chargement.
- `SaveData` — le format et sa **version**, pour migrer les vieilles sauvegardes.
- `GameState` — sauvegarder, charger, lister, renommer, copier, supprimer ; résumé d'un emplacement ; slot le plus récent ; dossier de sauvegardes paramétrable.
- La sauvegarde et la relecture **synchronisent les états** des personnages (les états ne sont pas exportés tels quels).
- Une nouvelle partie part de la guilde du roster, applique l'or et le niveau de départ, et remet tout à zéro proprement.

## 19. Les réglages de l'auteur (`GameConstants`)

- Ce qui se règle **en haut du fichier**, sans toucher à la logique : or et niveau de départ, plafonds (4 équipes, 20 personnages, 500 niveaux), cases de sac, critique, bonus à deux mains et de main secondaire.
- Les **prix** (auberge, temple) et les **ratios de repos**, la courbe de fatigue, la durée des gestes et la distance du monde.
- Les méthodes de caractéristiques et leurs jets, la DD de base, les statistiques de chaque système, les résistances par système.
- Les **30 énumérés** et leurs tables de noms : classes, races, alignements, types d'objet, types de dégâts, emplacements, cibles d'effet, états, coûts.
- Deux mondes de vocabulaire suivent le système : la réserve de magie s'appelle **MP** ou **TP**, la défense **CA** ou **Déf**, l'attaque **Attaque** ou **Att** — le champ, lui, ne change pas.

## 20. Les utilitaires

- `DiceUtils` — la notation de dés (« 2d6+3 »), la valeur **ou la moyenne** d'une expression, l'arrondi du banquier, le tirage **pondéré** ; l'avantage et le désavantage s'écrivent dans la formule.
- `FileUtils` — lister les fichiers d'un dossier, par extension.
- `GameConstants` — les aides de lecture : nom d'une classe, d'une race, d'un emplacement, d'une cible d'effet, d'une caractéristique, d'une compétence, d'un système.

## 21. Ce que le moteur ne fait pas (mesuré)

- **Aucune présentation** : pas de libellé, pas de couleur, pas de mise en page, aucun écran.
- Pas de brouillard de guerre ni de ligne de vue ; les torches sont des **textures d'étage**, pas un système d'éclairage.
- Pas d'enchantement d'objet, pas de concentration, pas d'invocation, pas de réputation, pas de journal de quêtes.
- Ce qui doit rester scripté passe par les deux états libres (`STATE_SCRIPT_1` et `STATE_SCRIPT_2`).

## 22. Ce qui le garde

- **109 fichiers de test** dans `Tests/` : les règles (combat, charge, fatigue, repos, sorts, DD, dissimulation, immunités), les données (catalogues d'objets, monstres, pouvoirs, rencontres), les parcours (hub, donjon, auberge, temple, voyage) et les sauvegardes.
- Les tests lisent les **constantes** au lieu de recopier des chiffres : régler une valeur dans `GameConstants` ne casse pas un test, la contredire en casse un.
- Des **harnais d'écran** (`Tests/vue_*`) montent une vraie scene pour mesurer ce qu'un joueur voit, clics compris.

---

## 23. Quelle règle vit dans quel fichier

Les fonctions citées sont les **points d'entrée** (les autres sont internes, préfixées `_`).
Le signe `→` introduit les **réglages** qu'on trouve dans `GameConstants`.

### Systèmes de règles — `Engine/regles/`

- `regles_combat.gd` — L'INTERFACE : `for_systeme()`, `resoudre_attaque()`, `resoudre_capacite()`, `resoudre_competence()`, `resoudre_defenses()`, `jet_initiative()`, `jet_de_surprise()`, `fuite_reussie()`, `dissimule()`, `resister_par_rm()`, `resister_par_sr()`, `appliquer_defenses()` → `SYSTEME_DE_REGLES`.
- `regles_d20.gd` — `resoudre_touche_de_capacite()`, `jet_de_sauvegarde_contre()`, `difficulte_d_attaque()`, `valeur_defense_de_sauvegarde()`, `caracteristique_de_competence()` → `BASE_CRIT_MULTIPLIER`, `DD_BASE`.
- `regles_d100.gd` — `valeurs_degats()`, `calculer_degats()`, `facteur_touche()`, `facteur_des_degats()`, `bornes_degats()`, `element_effectif()`, `marge_initiative()`, `seuil_competence()` → `TYPES_DEGATS_SYSTEME_D100`.
- `parametres_d100.gd` — `effet_du_classeur()`, `agit_autrement_que_des_degats()` (les paramètres d'un pouvoir d100).
- `progression_d100.gd` — `courbe()`, `gain_caracteristique()`, `gain_pv()`.
- `resultat_attaque.gd`, `resultat_competence.gd`, `resultat_defenses.gd` — `a_touche()`, `est_critique()`, `get_verdict()`, `get_texte()`, `get_marge()`, `a_absorbe()`, `get_texte_absorption()`.

### Le personnage — `Engine/fiches/fiche_entite.gd`

- Totaux : `get_stat_totale()`, `get_stat_base()`, `get_bonus_de_stat()`, `get_modificateur()`, `get_pv_max_totale()`, `get_mp_max_totale()`, `get_sp_max_totale()`, `get_resistance_totale()`, `get_reduction_totale()`, `get_stat_totale("attaque")`.
- Classe, édition, sauvegardes : `appliquer_definition_classe()`, `appliquer_race()`, `appliquer_talents_de_race()`, `get_terme_edition()`, `get_bonus_edition()`, `recalculer_les_sauvegardes_d20()`, `recalculer_la_ca_d20()`, `get_modificateur_de_sauvegarde()`, `get_plafond_de_dexterite()`.
- Combat : `get_base_d_attaque()`, `get_modificateur_attaque()`, `get_modificateur_degats_arme()`, `get_attaques_de_base()`, `get_attaques_de_la_main_secondaire()`, `attaquer_avec_arme()`, `get_nb_attaques()`, `subir_degats()`, `rendre_pv()`, `tomber_si_mort()`.
- PV temporaires : `ajouter_pv_temporaires()`, `get_pv_temporaires()`, `rembourser_les_pv_temporaires()`.
- Magie : `peut_lancer()`, `payer_cout()`, `get_slots_max()`, `get_slots_libres()`, `memoriser()`, `oublier()`, `get_capacites_utilisables()`, `get_capacites_de_camp()`, `tenter_recharges()`, `initialiser_usages_journaliers()`.
- États : `appliquer_statut()`, `appliquer_statut_pour_heures()`, `retirer_statut()`, `traiter_debut_tour()`, `tenter_sauvegardes_d_etats()`, `appliquer_effet_hors_combat()`, `est_immunise_contre()`, `synchroniser_etats()`.
- Équipement et poids : `equiper_item()`, `desequiper_slot()`, `donner_item()`, `rendre_objets_uniques()`, `synchroniser_equipement()`, `get_poids_total()`, `rafraichir_charge()`, `ajouter_fatigue()`.
- Repos : `se_reposer_selon()`, `se_reposer()`.
- Niveau : `gagner_xp()`, `passer_au_niveau()`, `peut_monter_niveau()`, `a_l_autorisation_de_monter()`, `apprendre_capacite()`, `choisir_capacite()`, `choisir_caracteristique()`, `appliquer_le_niveau_de_depart()` → `NIVEAU_DEPART`, `MAX_LEVEL`.
- Compétences : `get_total_competence()`, `depenser_points_competence()`, `definir_expertise_competence()`, `definir_degre_competence()`.

### Classes, races, création

- `definition_classe.gd` — `get_attaque()`, `get_attaques()`, `get_sauvegarde()`, `get_mana()`, `get_sp()`, `get_emplacements()`, `get_points_de_caracteristiques()`, `get_nb_choix_dons()`, `xp_de_la_courbe()`, `est_lanceur()` → ses champs : `de_vie`, `niveau_max`, `style_magie`, `edition`, `xp_par_niveau`, `cout_entrainement`, `croissance`.
- `definition_race.gd` — `autorise()`, `get_modificateur()`, `get_competence()`, `degree_restriction()`.
- `definitions_personnage.gd` — `get_classe()`, `get_race()`, `get_classes_du_systeme()`, `definir_dossiers_du_jeu()`, `recharger()`, `peut_embrasser()`.
- `creation_personnage.gd` — `creer()`, `entrainer()`, `rouler_caracteristiques()`, `get_points_de_repartition()`, `get_formule_de_tirage()`, `est_eligible()`, `donner_l_equipement_de_depart()` → `METHODE_CARACTERISTIQUES_PAR_SYSTEME`, `BASES_DE_REPARTITION`, `JETS_CARACTERISTIQUES_PAR_METHODE`.
- `croissance.gd`, `croissance_d100.gd`, `croissance_fixe.gd`, `croissance_par_points.gd` — `tirer_gains()`, `points_du_niveau()`, `get_resume()`.

### Objets, butin, capacités

- `fiche_item.gd` — `peut_aller_dans()`, `peut_etre_utilise_par()`, `peut_etre_jete()`, `get_degats_texte()`, `get_bonus_texte()`, `get_restrictions_texte()`, `creer_copie()`, `est_versatile()`, `lancer_effet()` → `NOMS_SLOTS`, `BONUS_DEGATS_DEUX_MAINS`, `BONUS_DEGATS_MAIN_SECONDAIRE`.
- `fiche_tresor.gd`, `butin.gd` — `tirer_butin()`, `get_chance_effective()`, `get_tirages_effectifs()`, `get_or_effectif()`, `get_entrees_tirables()`.
- `fiche_placeable.gd` — `a_un_usage()`, `a_un_piege()`, `a_une_cle_requise()`, `tirer_butin()`, `tirer_butin_cache()`, `a_un_butin_cache()`.
- `fiche_capacite.gd` — `get_attaque_de_sort()`, `est_utilisable_au_camp()`, `est_utilisable_en_combat()`, `get_effets_pour()`, `get_statuts_soignes()`, `atteint()`, `get_effet_de_l_etat()`.
- `effet_capacite.gd` — `get_dd()`, `pourcentage_de_degats_d_arme()`, `formule_effective()` → `DD_BASE`, `ScalingDD`.
- `catalogue_capacites.gd` — `get_capacite()`, `get_toutes()`, `get_par_categorie()`.

### États — `Engine/fiches/`

- `statut.gd` — `get_resume()`, `get_polarite_texte()`, `get_ligne_codex()`.
- `statuts.gd` — `get_statut()`, `get_par_etat()`, `get_ids()`, `get_positifs()`, `get_negatifs()`, `get_bloquants()`, `get_bloquants_de_magie()`, `get_temporaires()`, `get_reserves_aux_morts()`, `est_permanent()` → `States` (33).

### Combat — `Engine/combat/`

- `application_effets.gd` — `appliquer()`, `get_cibles()` : LE point unique des pièges, placeables et événements.
- `groupe_ennemis.gd` — `accueillir()`, `remplacer()`, `get_vivants()`, `est_elimine()`, `get_texte_affichage()`.
- `disposition_combat.gd` — `calculer()` ; `zone_de_pose_combat.gd` — `creer_couloir()`, `creer_exterieur()`, `pour_profondeur()`.
- `ia_specifiques.gd` — `a_joue()`, `lancer_pouvoir()`, `faire_naitre()`, `lire_une_stat()`, `poser_le_drapeau()`, `lever_le_drapeau()`.
- `lancements_de_camp.gd` — `lancer()`, `cibles_possibles()`, `peut_viser_un_mort()`.
- `charge.gd` — `get_charge()`, `get_palier()`, `peut_se_deplacer()`, `get_message_blocage()`, `rafraichir_equipe()` → `CHARGE_D20_ENCOMBRE` (2,5), `CHARGE_D20_SURCHARGE` (5,0), `CHARGE_D100_ENCOMBRE` (8), `CHARGE_D100_SURCHARGE` (15), `FATIGUE_ENCOMBRE`.
- `fatigue.gd` — `get_ratio_constitution()`, `get_palier()`, `rafraichir()`, `est_geree()` → `FATIGUE_MAX` (100), `FATIGUE_PAR_HEURE_DONJON` (3), `FATIGUE_PAR_HEURE_ROUTE` (1), `FATIGUE_CONSTITUTION_REFERENCE` (15), `FATIGUE_SEUIL_FATIGUE` (50), `FATIGUE_SEUIL_EPUISE` (75), `FATIGUE_SEUIL_ROMPU` (100).
- `palier_charge.gd`, `palier_fatigue.gd` — `get_resume()` (ce que chaque palier coûte, en effets CURSE).

### Donjon — `Engine/fiches/` et `Engine/combat/`

- `fiche_niveau.gd` — `get_code_case()`, `get_largeur()`, `get_hauteur()`, `est_mur()`, `bouche_la_vue()`, `get_placeable_de_la_palette()`, `charger_les_textures()` → `MINUTES_PAR_PAS`.
- `codes_donjon.gd` — `famille()`, `est_de_famille()`, `est_mur()`, `bouche_la_vue()` (le seul dictionnaire des codes).
- `case_donjon.gd` — `get_type()`, `get_piege()`, `get_placeable()`, `get_effets_utilisation()`, `get_seuil_detection()`, `get_seuil_desamorcage()`, `get_serrure_difficulte()`, `get_cle_requise()`, `get_champ()`.
- `fouille.gd` — `inspecter()`, `indice()`, `get_indice_texte()`, `get_meilleur_pour()`, `chercher_butin_cache()` → `MINUTES_FOUILLE`.
- `piege.gd` — `declencher()`, `desamorcer()`, `appliquer_les_effets()` ; `fiche_piege.gd` — `get_difficulte_detection()`, `get_difficulte_desamorcage()`, `get_dd_sauvegarde()`.
- `serrure.gd` — `crocheter()`, `forcer()`, `est_forcable()` → `MINUTES_GESTE`.
- `usage.gd` — `utiliser()`, `est_disponible()`, `minutes_restantes()`, `nom_de_la_source()`.
- `table_donjon.gd` — `tirer_rencontre()`, `tirer_butin()`, `get_entrees_pour_niveau()`, `get_entrees_fixes()`.
- `entrees_donjon.gd` — `debloquer()`, `du_donjon()`, `get_etage()`, `case_valable()`.

### Monde et voyages — `Engine/monde/` et `Engine/fiches/`

- `fiche_monde.gd` — `get_heures()`, `get_distance()`, `get_table_de_rencontre()`, `get_evenements_actifs()` → `MONDE_PIXELS_PAR_HEURE`.
- `definitions_monde.gd`, `definitions_sites.gd` — `get_monde_par_defaut()`, `get_site()`, `get_site_de_depart()`, `get_villes()`, `get_donjons()`, `peut_aller()`.
- `fiche_site.gd` — `get_qualites_auberge()`, `get_prix_auberge()`, `get_services_temple()`, `get_prix_temple()`, `get_palette_placeables()`, `get_placeable_par_code()`.
- `voyage.gd` — `distance()`, `duree_heures()`, `commencer()`, `avancer()`, `terminer()`, `tirer_evenements()`, `get_heures_de_nuit()`, `appliquer_evenement()` → `HEURES_PAR_ETAPE`.
- `evenement_voyage.gd` — `get_resume()`, `est_actif()`.
- `temps_jeu.gd` — `avancer()`, `avancer_jusqu_a()`, `nb_aubes_entre()`, `est_nuit()`, `get_heure_texte()`, `get_texte()` (l'avance depuis la partie passe par `GameState.avancer_de_minutes()`).

### Équipes, partie, sauvegardes — `Engine/jeu/`

- `game_state.gd` — `charger_guilde_initiale()`, `teleporter_equipe()`, `ajouter_membre()`, `retirer_membre()`, `transferer_membre()`, `raison_de_ne_pas_retirer()`, `raison_de_ne_pas_supprimer()`, `debloquer_entree()`, `avancer_le_temps()`, `dormir_une_nuit()`, `lancer_combat()`, `sauvegarder_partie()`, `charger_partie()`, `lister_sauvegardes()`, `renommer_sauvegarde()`, `migrer_ancienne_sauvegarde()` → `MAX_EQUIPES` (4), `MAX_CHARACTERS` (20), `OR_DEPART`, `NIVEAU_DEPART`, `LIEU_DE_DEPART`.
- `party_data.gd` — `est_en_chemin()` (+ ses champs : nom, statut, lieu, étage).
- `configuration_partie.gd` — `get_active()`, `appliquer()`, `defaut()`, `charger_du_dossier()`, `lister_rosters()`, `get_roster()`, `est_le_defaut()`.
- `save_data.gd` — le format et sa **version** (migration des vieilles sauvegardes).

### Économie, repos, temple — `Engine/monde/`

- `boutique.gd` — `acheter()`, `vendre()`, `refaire_le_rayon()`, `quantite_restante()`, `a_en_rayon()`, `payer()`, `encaisser()`.
- `fiche_boutique.gd` — `get_stock_initial()`, `get_stock_du_reassort()`, `achete_le_type()`.
- `marche.gd` — `prix_achat()`, `prix_vente()`, `peut_vendre()`, `peut_acheter()`, `get_catalogue()`, `get_boutiques()`, `acheter()`, `vendre()`.
- `repos.gd` — `get_type_de_repos()`, `get_qualites()`, `get_qualite()`, `prix_par_personnage()`, `cout_total()`, `reposer()`, `camper()`, `get_texte_services()` → `REPOS_BASE_TYPE`, `REPOS_*_PV_ROLL`, `REPOS_*_PV_PERCENT`, `REPOS_*_SLOTS_MAX`, `REPOS_RATIO_*`, `PRIX_AUBERGE_*`.
- `qualite_repos.gd` — `camp()`, `complete()` (+ ses champs : `pv_roll`, `pv_percent`, `slots_max`, `rend_tout`, `rend_usages`, `ratio_fatigue`).
- `services_du_temple.gd` — `get_services()`, `get_service()`, `cout_pour()`, `peut_rendre()`, `porte_une_malediction()`, `rendre()` → `PRIX_TEMPLE_*` ; la majoration d'un lieu est un **champ du site** (`FicheSite.majoration_prix_temple`), pas une constante.

### Outils — `Engine/utils/`

- `constants.gd` (1715 lignes, 30 énumérés) — le vocabulaire **et** les réglages ; les aides de lecture : `get_nom_cible_effet()`, `get_nom_slot()`, `get_nom_competence()`, `get_nom_classe()`, `get_nom_race()`, `get_nom_type_degats()`, `get_nom_stat_derivee()`, `get_types_du_systeme()`, `get_stats_du_systeme()`, `get_nom_mode_montee()`, `get_nom_repos_type()`, `get_nom_reserve_magie()`, `get_caracteristiques_de_sauvegarde()`, `systeme_du_chemin()`.
- `utils_dices.gd` — `get_value()`, `evaluate_expression()`, `get_mean_value()`, `evaluate_mean_expression()`, `random_roll()`, `random_int()`, `pick_weighted()`, `arrondi_banquier()`.
- `utils_files.gd` — `get_files_in_dir()`.

### Où écrire quoi (la règle du dossier)

- Une **règle** nouvelle → un script de `Engine/`, jamais dans un écran : c'est lui que les tests visent.
- Un **réglage** (prix, seuil, durée, plafond) → en haut de `GameConstants`, dans le bloc des constantes, jamais dispersé.
- Une **donnée** → un `.tres` sous `Resources/` ; un **libellé** → `Scenes/`, jamais dans `Engine/`.

---

## Où arrivent les imports

Les catalogues se rangent **par système**, dans un sous-dossier qui dit à quel jeu la ressource appartient
(`GameConstants.systeme_du_chemin` le lit). **Un import n'écrit jamais dans le dossier de l'autre jeu.**

- **d20** → `d20_custom` : le compendium D&D 5e (`Docs/XML/DD5_*.xml`), écrit par les outils de `Outils/`.
- **d100** → `d100_ps4` : le classeur `CampaignPS4.xlsm`, écrit par les outils de `Docs/VBA/`.
- **retouché à la main** → `d20_edited` (voir la section suivante).

### d20 — outils de `Outils/`, sources dans `Docs/XML/`

- `monstres_5e_vers_tres.gd` — `DD5_Monster.xml` → `res://Resources/Monsters/d20_custom/` (manifeste `Docs/XML/monstres_5e_importes.txt`).
- `sorts_5e_vers_tres.gd` — `DD5_Spell.xml` → `res://Resources/Spells/d20_custom/` (manifeste `sorts_5e_importes.txt`).
- `items_5e_vers_tres.gd` — `DD5_Item.xml` → `res://Resources/Items/d20_custom/`, **et le pouvoir d'usage de chaque objet** dans `res://Resources/Powers/d20_custom/` (manifestes `items_5e_importes.txt` et `pouvoirs_items_5e_importes.txt`).
- `classes_vers_tres.gd` — les classes et les races du d20 → `res://Resources/Classes/d20_custom/` et `res://Resources/Races/d20_custom/` (le même outil écrit aussi celles du d100, voir plus bas).

### d100 — outils de `Docs/VBA/`, source le classeur

- `xlsm_vers_tsv.gd` — lit le classeur (`CampaignPS4.xlsm`) feuille par feuille et écrit les `*.tsv` du même dossier (`item_data`, `monster_data`, `power_data`, `encounter_data`, `party_data`, `xp_table`).
- `items_vers_tres.gd` — `item_data.tsv` → `res://Resources/Items/d100_ps4/`. ⚠️ Il passe par `ResourceSaver.save` : un objet **réécrit prend un nouvel UID**.
- `monstres_vers_tres.gd` — `monster_data.tsv` → `res://Resources/Monsters/d100_ps4/` (manifeste `monstres_importes.txt`, sprites `Assets/Sprites/Monsters/PSIV`).
- `pouvoirs_vers_tres.gd` — `power_data.tsv` → `res://Resources/Powers/d100_ps4/`.
- `rencontres_vers_tres.gd` — `encounter_data.tsv` → `res://Resources/Encounters/d100_ps4/rencontres_classeur.tres`.
- `classes_vers_tres.gd` (dans `Outils/`) — les classes et les races du classeur → `res://Resources/Classes/d100_ps4/` et `res://Resources/Races/d100_ps4/`.
- `party_data_vers_roster.gd` (dans `Outils/`) — `party_data.tsv` → `res://Resources/Characters/Roster_d100/`, la fiche d'un personnage du classeur (les objets y sont retrouvés **par nom**).

### Trois règles communes à tous ces outils

- **Ils protègent ce qui n'est pas au manifeste** : un fichier présent mais absent du manifeste a été écrit **à la main** (ou tient lieu de brouillon) et n'est **pas** écrasé — le supprimer suffit à laisser l'import le réécrire. Une fiche supprimée à la main est oubliée : l'import ne la ressuscite pas.
- **Ils retrouvent une ressource où qu'elle soit rangée** (`trouver()`, `DOSSIER_OBJETS`) : ranger un objet dans un autre sous-dossier de système ne casse ni un import ni un test.
- ⚠️ **Aucun import ne se lance tout seul** : ce sont des outils, appelés à la demande. Rejouer un import réécrit les `.tres` de son dossier.

---

## Identifiants, références et dossiers : le cas exact

Le décor : un objet importé dans `d20_custom`, retouché à la main, **déplacé** dans `d20_edited`. Puis un
**réimport**, qui recrée le même objet dans `d20_custom`. Deux fichiers pour un même objet — et **deux
questions différentes**, à ne pas confondre.

### 1. Quel fichier sert EN JEU : la référence, jamais le nom

Les liens entre ressources (`[ext_resource]` d'un `.tres` ou d'un `.tscn`) passent par l'**UID** du fichier,
pas par son chemin ni par son nom. Donc :

- **Déplacer** un objet (dans l'éditeur, ou avec `mv`) garde son UID : tout ce qui pointait dessus pointe toujours sur **la même fiche**, au nouvel endroit. Mesuré sur ce projet : 26 liens vers des objets de `d20_edited`, 9 vers `d20_custom`, **aucun lien mort** après un déplacement.
- **Réimporter** écrit un **fichier neuf**, donc un **UID neuf**, que **personne ne référence** : il est inerte. Il apparaît dans les listes (l'atelier charge tout ce qui est du bon système), mais rien en jeu ne le prend.

⇒ Un personnage, un monstre, un coffre, un rayon de marchand utilisent **l'objet qu'ils référencent**, et c'est tout.

### 2. Qui répond quand on cherche PAR IDENTIFIANT : la règle des dossiers

Certaines données nomment un objet par son **identifiant** au lieu de porter la ressource — la table des
événements de route calme, par exemple. Là il faut choisir, et le choix est **écrit**
(`CatalogueObjets._construire`) au lieu d'être laissé à l'ordre du disque :

1. **Le système de la partie gagne** : un `dagger` du d100 ne répond jamais à la place de celui du d20.
2. **À égalité, le dernier chemin dans l'ordre alphabétique gagne** — la convention du projet (`party_data_vers_roster` : « le dossier du d100 passe en dernier »). Concrètement : **`d20_edited` bat `d20_custom`**, donc **une version retouchée à la main l'emporte sur le même objet recréé par un import**.

Les chemins sont **triés** avant la lecture : la réponse ne dépend pas de la machine.

⚠️ **Cela ne vaut que pour l'identifiant.** Deux `.tres` du **même nom** mais d'**identifiants différents**
sont deux objets distincts : tous deux chargés, tous deux listés, et **aucune règle** ne choisit entre eux.
Pour les voir : `CatalogueObjets.get_doublons()`, `get_doublons_ambigus()` (le seul cas ingérable — deux
fichiers du même dossier qui se disputent un identifiant : c'est un défaut de données, que
`Tests/test_catalogue_objets.gd` refuse), `get_chemin(id)` (le fichier qui répond).

### 3. Et dans une partie déjà commencée ?

Une sauvegarde écrit ses objets **en entier** (`Array[FicheItem]`), pas par identifiant : les copies rangées
dans les sacs et les bourses gardent ce qu'elles avaient. **Retoucher un objet ne change donc rien à une
partie en cours** — seulement à la prochaine **partie neuve**, qui relit les fiches du disque.

---

## Les compétences, et où vit chaque DD

Relevé du 8 décembre 2026, en lisant le code : une ligne par compétence, disant **ce qui la joue** et **où vit sa difficulté**. Aucune valeur n'est recopiée : chaque DD se règle là où il est écrit — sur la **fiche**, sur la **case**, ou dans `GameConstants` quand c'est un réglage du jeu.

- **Athlétisme** (Force) — **enfoncer** une porte ou un meuble : la cible porte sa solidité en `dd_solidite_d20` (`Serrure.COMPETENCE_FORCER`).
- **Acrobaties** (Dextérité) — **aucun usage en jeu à ce jour**.
- **Crochetage** (Dextérité) — une serrure : `FichePlaceable.serrure_difficulte` (défaut `Serrure.DIFFICULTE_DEFAUT`), ou le `"difficulte"` d'une case. Il faut **un matériel de bricolage** pour tenter, et un échec **de plus de cinq points** le casse (`Serrure.ECART_QUI_CASSE`).
- **Désamorçage** (Dextérité) — un piège : sa difficulté est **calculée**, celle du piège **+** `Piege.MALUS_DESAMORCAGE`. Le piège, lui, la porte dans `FichePiege.difficulte` ; une case la donne en `"difficulte"` ou `"seuil_detection"`.
- **Discrétion** (Dextérité) — **se cacher** en combat (voir plus bas) : la difficulté est le **score passif de Perception du meilleur adversaire vivant**. Rien à écrire nulle part : elle vient de l'adversaire.
- **Investigation** (Intelligence) — **fouiller** : `FichePlaceable.dd_fouille` pour ce qui est caché (`Fouille.COMPETENCE_BUTIN_CACHE`).
- **Connaissances** (Intelligence) — **à trancher** : identifier les objets et les monstres, et les parchemins.
- **Médecine** (Sagesse) — **à trancher** : petit usage sur la carte du monde ; potions.
- **Perception** (Sagesse) — repérer un piège ou ce qu'une case cache : la difficulté est celle de la **fiche** ou de la **case**. C'est aussi elle qui donne les **indices en marchant**, en **score passif** (`10 + sa valeur`) — un indice, jamais la révélation. **Tranché le 8 décembre 2026** : **chercher** (un passage secret, un placeable) est de l'**Investigation** (`Fouille.COMPETENCE_PAR_TYPE`) ; un **piège** reste du **Désamorçage**, dont le DD est calculé ; Perception garde les **indices en marchant** et les jets passifs.
- **Survie** (Sagesse) — les **événements de la route** : c'est l'événement qui donne son DD, jamais le moteur.
- **Personnalité** (Chance) — **à trancher**.

### Ce que « se cacher » fait, en quatre lignes

- **Le geste** — un jet de Discrétion contre le score passif de Perception du meilleur adversaire (`Discretion.se_cacher`). Réussi, le personnage porte l'état **Caché** ; manqué, il peut recommencer.
- **On ne le vise plus** — l'état ne change **aucun nombre** : il **écarte** le caché de la **liste des cibles** où l'intelligence artificielle va choisir (`Discretion.filtrer_les_ciblables`, appelé aussi bien pour une attaque que pour une capacité à **cible unique**). Le caché n'est donc pas « raté » : il n'est **pas choisi**. Une capacité de **masse** (une boule de feu, un souffle) ne choisit personne : elle le touche quand même. Et si **plus personne** n'est visible, la créature **attend**. (Il s'affiche pourtant comme les autres états : sa pastille est **neutre**, ni bonus ni malus, puisqu'il ne touche à aucun chiffre.)
- **Il frappe plus fort** — attaque **avantagée** (d20 : deux dés, on garde le meilleur) et **dégâts doublés** (`GameConstants.DISCRETION_MULTIPLICATEUR`), plus l'**attaque sournoise** (`FicheEntite.attaque_sournoise`).
- **Il est découvert** — par la première action **offensive** : frapper, ou un pouvoir que le **système** juge offensif (`ReglesCombat.est_offensive`). **Soigner ne compte pas.**

### Ce qu'une formule sait lire (relevé du 8 décembre 2026)

Les formules du jeu (dégâts d'une arme, d'un sort, d'un pouvoir, attaque sournoise) sont lues par `DiceUtils.get_value` : **l'addition, la soustraction, les dés** (`1d8+3`, `2d6`) et leurs suffixes — **`e`** (explosion), **`hN`** (garder les N meilleurs), **`lN`** (garder les N moins bons), **`@`** (intervalle) — plus, depuis le 8 décembre 2026, **les parenthèses, la multiplication et la division** (division ENTIÈRE, la même troncature que le `Fix()` du classeur) : `1d6+(niveau-1)/2` s'écrit donc tel quel, et `1+2*3` vaut 7. ⚠️ Un opérateur orphelin (« 2\*\*3 ») ou une parenthèse non fermée valent **0** : la formule est refusée, pas devinée.

Le mot **`niveau`** — et **`demi_niveau`**, sa moitié entière — est remplacé par le niveau du personnage. C'est `Formules.valeur(formule, niveau)` qui s'en charge : **un utilitaire partagé**, à appeler pour toute formule de progression neuve. ⚠️ Le mot n'est lu que si l'appelant **donne** son niveau : une formule qui cite `niveau` sans qu'on le lui passe ne vaut rien (elle se lit comme un jeton illisible, donc 0). Jusqu'au 8 décembre 2026, seul `attaque_sournoise` en bénéficiait.

> ⭐ **FAIT (8 décembre 2026, à la demande de l'auteur)** : les **progressions des classes** s'écrivent maintenant **en table OU en formule**, au choix, champ par champ. Le lecteur est unique — `Formules.valeur_de_progression(valeur, niveau)`, appelé par `DefinitionClasse._valeur` — et il accepte **trois écritures** : un **`Array`** (l'index 0 est le niveau 1, comme toujours ; le niveau est borné à la table), une **`String`** citant `niveau` (« 2+niveau/4 », « niveau*2 ») lue par `Formules.valeur`, ou un **nombre** (la même valeur à tous les niveaux). **Rien n'a bougé pour les classes existantes** : une classe garde ses tableaux et n'en convertit une seule que le jour où elle en a envie — c'est ce qui rend une courbe possible qu'on ne sait pas tabuler proprement, non linéaire au début puis linéaire ensuite.
>
> Les champs concernés : **`attaque`, `attaques`, `mana`, `sp`**, chaque **valeur de `sauvegardes`**, et chaque **niveau d'`emplacements_formule`** (où l'entier ou le motif `{debut, depart, tous_les, max}` accepte désormais aussi une formule). ⚠️ **Un dé dans une formule se relance à chaque lecture** : parfait pour ce qui se **gagne** (« +1d4 par niveau », voir `get_gain_mp`), faux pour un **total** qu'on relit dix fois dans le même écran.
>
> ⚠️ **Ces quatre champs sont désormais exportés en `Variant`** : l'inspecteur les montre donc comme une valeur libre (un `Array` s'y colle toujours au même format). C'est le prix de la souplesse — et la raison pour laquelle **le motif `{debut, depart, tous_les, max}` d'`emplacements_formule` reste en place** : « arrive au niveau 5, +1 tous les deux niveaux, sans dépasser 3 » a besoin d'un **plafond** et d'un **plancher**, que le moteur de formules n'a pas encore …et le moteur de formules sait désormais le faire tout seul, voir juste en dessous.

> ⭐⭐ **LE PLANCHER ET LE PLAFOND SONT ARRIVÉS (8 décembre 2026, même demande de l'auteur : « j'aime bien ta suggestion pour min/max, ça nous ajoute des possibilités sur les autres champs »)** : le moteur de formules connaît **`min(a, b)`** et **`max(a, b)`**. Le **motif** `{debut, depart, tous_les, max}` reste donc en place — l'auteur y tient, il se lit d'un coup d'œil — **et** la même chose s'écrit maintenant en formule : `min(3, max(0, (niveau-3)/2))` dit « 1 au niveau 5, puis +1 tous les deux niveaux, jamais plus de 3 ».
>
> ⚠️ **LA DIVISION TRONQUE VERS ZÉRO**, comme le `Fix()` du classeur : `(4-5)/2` vaut **0**, pas −1. C'est ce qui explique le `-3` de l'exemple (et non `-5`) : sans ce décalage, la progression démarrerait un niveau trop tôt. `max(0, …)` ramène au plancher ce que la troncature laisse passer en négatif aux tout premiers niveaux.
>
> ⚠️ Une fonction mal écrite (`min(1)`, `max(1, 2`, `min 1, 2`) rend la formule **mal formée, donc 0** : on refuse, on ne devine pas. C'est la règle de toute cette couche.

### Ce que d'autres champs savent lire (8 décembre 2026)

Outre les progressions, **trois autres familles** acceptent désormais une formule :

- **`modificateurs_stats` et `competences`** — un nombre, ou une **formule** citant `niveau` (« 2+niveau/3 »), lue par le même lecteur. ⚠️ **Ils sont lus À LA CRÉATION (niveau 1)** : une formule y vaut donc sa valeur de niveau 1. Un bonus qui doit **grandir** avec le personnage demanderait que la fiche les relise à chaque montée — ce n'est pas ce qu'elle fait aujourd'hui, c'est une écriture pour un bonus fixe.
- **`choix_dons` et `choix_sorts`** — les **clés peuvent être calculées** : à côté des paliers exacts (`{ 4: 1 }`), une clé `"tous_les"` porte un **rythme**, dans le même vocabulaire qu'`emplacements_formule` : `{ 4: 1, "tous_les": { "debut": 12, "tous_les": 4, "depart": 1 } }` = un don au niveau 4, puis un tous les 4 niveaux à partir du 12. La **valeur** d'un palier exact peut elle aussi être une formule (`{ 5: "niveau/4" }`). ⚠️ La forme est imposée par GDScript : un Dictionary n'est pas hachable, il ne peut donc pas être une **clé** — c'est le mot qui l'est, et le motif vient en valeur.
- **`croissance` — un QUATRIÈME mode : `CroissanceParFormule`** (`Engine/fiches/croissance_par_formule.gd`). Une **formule par caractéristique**, lue au **niveau atteint** : `{ "force": "1", "constitution": "min(3, max(0, (niveau-2)/3))" }`. La formule dit le **GAIN de ce niveau**, pas un total cumulé. ⚠️ Le moteur n'a **pas de modulo** : « un niveau sur deux » s'écrit `(niveau/2)-((niveau-1)/2)` — la différence de deux moitiés tronquées, la même arithmétique que le classeur.

### Deux principes, pour ne pas chercher au mauvais endroit

- **Un DD n'est jamais global** : il vit sur la **fiche** (un piège, un placeable), sur la **case**, ou dans `GameConstants` quand c'est un réglage du jeu.
- **Aucune valeur n'est recopiée** : l'écran, le donjon et les tests **lisent** la constante ou la fiche — « les constantes sont amenées à être modifiées ».

