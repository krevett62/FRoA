extends Node

## ⭐⭐⭐⭐⭐ L'ÉDITEUR DE PLACEABLE (`EditeurDePlaceable`) — l'écran qui règle une `FichePlaceable` depuis
## l'éditeur de cartes (« Modifier… » sur une ligne de la TABLE DE PLACEABLES).
##
## ⚠️⚠️ CE QUE CES ESSAIS VERROUILLENT N'EST PAS UN CONTENU, C'EST LA MÉCANIQUE : que chaque geste écrive la
## bonne clé de la fiche (et pas une clé morte), que les bornes restent dans le bon sens, que les clés inconnues
## survivent, que le BUTIN et le BUTIN CACHÉ soient deux blocs distincts sur les mêmes gestes (`BlocDeTresor`),
## que le GARDIEN (`rencontre_fixe`) se règle en créature / quantité / distance, et que « Enregistrer » écrive
## vraiment le fichier — relu ensuite avec les règles du jeu (`a_un_tresor`, `a_un_butin_cache`, `a_une_rencontre`).
##
## ⚠️⚠️⚠️ RIEN D'ICI N'ÉCRIT DANS `res://Resources/` : le niveau et le placeable d'essai naissent dans
## `user://test_tmp/editeur_de_placeable/`, et l'essai de l'enregistrement compare la liste ET le texte des
## vrais placeables du projet avant et après, pour le prouver.
##
## ⚠️ AUCUNE VALEUR DU CATALOGUE N'EST RECOPIÉE : les fiches d'essai sont montées sur place (objets, créatures,
## états), seuls les identifiants que l'essai invente sont écrits ici.

const CHEMIN_ECRAN: String = "res://Scenes/Editor/map_creator.tscn"
const DOSSIER_DES_ESSAIS: String = "user://test_tmp/editeur_de_placeable"

var echecs: Array[String] = []


func _init() -> void:
	# Cet essai n'appelle jamais `GameState.sauvegarder_partie`, ne touche ni aux options ni aux régions.
	pass


# ==============================================================================
# 1. L'IDENTITÉ ET L'APPARENCE
# ==============================================================================

func test_l_identite_et_l_apparence_se_reglent() -> void:
	var titre := "L'identité et l'apparence d'un placeable se règlent"
	_debut(titre)
	var fiche := _un_placeable()
	var editeur := _un_editeur(fiche)
	_egal(editeur.placeable(), fiche, "⭐⭐ L'éditeur s'attache à la fiche posée")
	_verifier(not editeur.est_modifie(), "L'ouvrir ne la marque pas modifiée")

	_verifier(editeur.regler_nom("  Autel d'essai  "), "Le nom se règle (et se nettoie)")
	_egal(fiche.nom, "Autel d'essai", "…écrit dans la fiche")
	_verifier(not editeur.regler_nom("Autel d'essai"), "Régler le même nom ne change plus rien")
	_verifier(editeur.regler_code("AUTEL"), "Le code de grille se règle")
	_egal(fiche.code, "AUTEL", "…dans la fiche")
	_verifier(editeur.regler_description("Un autel d'essai."), "La description se règle")
	_egal(fiche.description, "Un autel d'essai.", "…dans la fiche")
	_verifier(editeur.regler_message("Vous priez l'autel."), "Le message lu à l'ouverture se règle")
	_egal(fiche.text_message, "Vous priez l'autel.", "…dans la fiche")
	_verifier(editeur.est_modifie(), "…et l'éditeur se dit modifié")

	_verifier(editeur.regler_est_face(true), "« Tient la vue » se coche")
	_egal(fiche.est_face, true, "…dans la fiche")
	_verifier(editeur.regler_bloque_le_passage(true), "« Bloque le passage » se coche")
	_egal(fiche.bloque_le_passage, true, "…dans la fiche")
	var teinte := Color(0.2, 0.4, 0.6, 1.0)
	_verifier(editeur.regler_couleur_carte(teinte), "La couleur de mini-carte se règle")
	_egal(fiche.couleur_carte, teinte, "…dans la fiche")
	var image := PlaceholderTexture2D.new()
	_verifier(editeur.regler_texture(image), "L'image se pose")
	_egal(fiche.texture, image, "…dans la fiche")
	_verifier(editeur.regler_texture(image, true), "L'image de FACE se pose à part")
	_egal(fiche.texture_face, image, "…dans son champ à elle")
	_verifier(editeur.effacer_texture(), "L'image s'efface")
	_verifier(fiche.texture == null and fiche.texture_face == image, "…sans toucher à l'image de face")
	_verifier(editeur.effacer_texture(true), "…et l'image de face s'efface aussi")
	_verifier(fiche.texture_face == null, "…elle est bien partie")
	var modele := PackedScene.new()
	_verifier(editeur.regler_modele(modele), "Le modèle 3D se pose")
	_egal(fiche.modele, modele, "…dans son champ à lui")
	_verifier(editeur.regler_modele(modele, true), "Le modèle OUVERT se pose à part")
	_egal(fiche.modele_ouvert, modele, "…dans son champ ouvert")
	_verifier(editeur.effacer_modele(), "Le modèle s'efface")
	_verifier(fiche.modele == null and fiche.modele_ouvert == modele, "…sans toucher au modèle ouvert")
	_verifier(editeur.effacer_modele(true), "…et le modèle ouvert s'efface aussi")
	_verifier(fiche.modele_ouvert == null, "…il est bien parti")
	editeur.free()
	_fin(titre)


# ==============================================================================
# 2. CHOSE CACHÉE, SERRURE, PIÈGE, USAGE
# ==============================================================================

func test_la_chose_cachee_la_serrure_le_piege_et_l_usage() -> void:
	var titre := "Caché, serrure, piège et usage : chaque geste écrit son champ, les bornes tiennent"
	_debut(titre)
	var fiche := _un_placeable()
	var editeur := _un_editeur(fiche)

	# --- Chose cachée ---
	_verifier(editeur.regler_is_hidden(true), "« Caché » se coche")
	_egal(fiche.is_hidden, true, "…dans la fiche")
	_verifier(editeur.regler_seuil_detection(9999), "⚠️ Un seuil hors bornes s'écrit RAMENÉ dans les bornes")
	_egal(fiche.seuil_detection, EditeurDePlaceable.DIFFICULTE_MAX, "…au maximum de l'éditeur")
	_verifier(editeur.regler_seuil_detection(12), "Le seuil de détection se règle")
	_egal(fiche.seuil_detection, 12, "…dans la fiche")
	_verifier(editeur.regler_seuil_passif(9999), "⚠️ Un seuil passif hors bornes est RAMENÉ dans les bornes")
	_egal(fiche.seuil_passif, EditeurDePlaceable.DIFFICULTE_MAX, "…au maximum de l'éditeur")
	_verifier(editeur.regler_seuil_passif(13), "Le seuil du check passif se règle")
	_egal(fiche.seuil_passif, 13, "…dans la fiche")
	_verifier(editeur.regler_indice("Une dalle qui sonne creux."), "L'indice se règle")
	_egal(fiche.indice, "Une dalle qui sonne creux.", "…dans la fiche")
	_verifier(editeur.regler_description_cachee("Une trappe sous la poussière."), "Ce qu'on apprend en le révélant s'écrit")
	_egal(fiche.description_cachee, "Une trappe sous la poussière.", "…dans la fiche")
	_verifier(editeur.regler_decouvre_le_butin_cache_aussi(true), "« Découvre aussi le butin caché » se coche")
	_egal(fiche.decouvre_le_butin_cache_aussi, true, "…dans la fiche")
	_verifier(not editeur.regler_decouvre_le_butin_cache_aussi(true), "…et le même état ne change plus rien")
	_verifier(editeur.regler_decouvre_le_butin_cache_aussi(false), "…et se décoche")

	# --- Serrure ---
	_verifier(editeur.regler_serrure_difficulte(15), "La difficulté de serrure se règle")
	_egal(fiche.serrure_difficulte, 15, "…dans la fiche")
	_verifier(editeur.regler_serrure_competence("crochetage"), "La compétence se règle")
	_egal(fiche.serrure_competence, "crochetage", "…dans la fiche")
	_verifier(editeur.regler_cle_requise("cle_d_essai"), "La clé requise se règle")
	_egal(fiche.cle_requise, "cle_d_essai", "…dans la fiche")
	_verifier(fiche.a_une_cle_requise(), "…et la fiche le dit")
	_verifier(editeur.regler_dd_solidite(18), "La solidité (pour enfoncer) se règle")
	_egal(fiche.dd_solidite_d20, 18, "…dans la fiche")
	_verifier(fiche.est_forcable(), "…et la fiche le dit")

	# --- Piège porté ---
	_verifier(not fiche.a_un_piege(), "Un placeable neuf ne porte pas de piège")
	var piege := FichePiege.new()
	piege.nom = "Dalle d'essai"
	_verifier(editeur.regler_piege(piege), "Le piège se pose")
	_egal(fiche.trap, piege, "…dans la fiche")
	_verifier(fiche.a_un_piege(), "…et la fiche le dit")
	# ⚠️ Le piège ne se règle PAS deux fois : ses champs vivent dans la FichePiege, rien n'est recopié ici.
	for geste in [
		"regler_trap_detection", "regler_trap_desamorcage", "regler_trap_sauvegarde",
		"regler_trap_dd_sauvegarde", "regler_trap_save_type_d20", "regler_trap_save_ability_d100",
	]:
		_verifier(not editeur.has_method(geste), "L'éditeur n'a plus de geste « %s »" % geste)
	_verifier(editeur.regler_piege(null), "Le piège se retire (null)")
	_verifier(not fiche.a_un_piege(), "…la fiche n'en porte plus")

	# --- Usage ---
	_verifier(not fiche.a_un_usage(), "Un placeable neuf n'a pas d'usage")
	# ⚠️ Les six gestes de l'ancienne source (statut, sauvegarde, DD, type d20, caractéristique d100, niveau)
	# ont disparu : tout cela vit sur CHAQUE EffetCapacite, que l'éditeur choisit sans recopier ses champs.
	for geste in [
		"regler_statut_utilisation", "regler_autorise_sauvegarde_utilisation",
		"regler_dd_sauvegarde_utilisation", "regler_save_type_d20_utilisation",
		"regler_save_ability_d100_utilisation", "regler_niveau_effet_utilisation",
	]:
		_verifier(not editeur.has_method(geste), "L'éditeur n'a plus de geste « %s »" % geste)
	_verifier(fiche.capacite_d100 == null, "Un placeable neuf ne porte aucune capacité d100 d'usage")
	var capacite := FicheCapacite.new()
	capacite.nom = "Pouvoir d'essai"
	_verifier(editeur.regler_capacite_d100(capacite), "La capacité d100 de l'usage se choisit")
	_egal(fiche.capacite_d100, capacite, "…dans la fiche")
	_verifier(fiche.a_un_usage(), "…et la fiche a maintenant un usage")
	_verifier(not editeur.regler_capacite_d100(capacite), "Régler la même capacité ne change plus rien")
	_verifier(editeur.regler_capacite_d100(null), "La capacité d100 de l'usage se retire (null)")
	_verifier(fiche.capacite_d100 == null, "…la fiche n'en porte plus")
	_verifier(editeur.regler_cible_utilisation(int(GameConstants.Target.ALLY)), "La cible de l'usage se choisit")
	_egal(int(fiche.cible_utilisation), int(GameConstants.Target.ALLY), "…dans la fiche")
	_verifier(editeur.regler_usage_unique(true), "« Utilisable une seule fois » se coche")
	_egal(fiche.usage_unique, true, "…dans la fiche")
	_verifier(editeur.regler_usage_delai(60.0), "Le délai entre deux usages se règle (en minutes de jeu)")
	_egal(fiche.usage_delai_minutes, 60.0, "…dans la fiche")
	var effet := EffetCapacite.new()
	_egal(editeur.ajouter_effet_utilisation(effet), 0, "⭐⭐ Un effet s'ajoute à l'usage et rend son rang")
	_egal(fiche.effets_utilisation.size(), 1, "…la fiche en porte un")
	_verifier(fiche.a_un_usage(), "…et la fiche a un usage")
	_verifier(editeur.retirer_effet_utilisation(0), "Un effet se retire")
	_egal(fiche.effets_utilisation.size(), 0, "…il n'en reste aucun")
	editeur.free()
	_fin(titre)


# ==============================================================================
# 3. LE BUTIN ET LE BUTIN CACHÉ — DEUX BLOCS, LES MÊMES GESTES
# ==============================================================================

func test_le_butin_et_le_butin_cache_sont_deux_blocs_distincts() -> void:
	var titre := "Le butin et le butin caché : deux blocs du même widget, qui ne se marchent pas dessus"
	_debut(titre)
	var fiche := _un_placeable()
	var editeur := _un_editeur(fiche)
	var objet := _un_objet("objet_essai")
	var objet_cache := _un_objet("objet_cache_essai")

	# --- BUTIN ORDINAIRE (cache = false par défaut) ---
	_verifier(not fiche.a_un_tresor(), "Un placeable neuf ne promet aucun trésor propre")
	_egal(editeur.ajouter_objet(objet, 30), 0, "⭐⭐ « ＋ Objet » ajoute un objet au butin et rend son rang")
	_egal(fiche.table_de_tresor.size(), 1, "…la fiche en porte un")
	_verifier(fiche.a_une_table_propre(), "…et sa table a une entrée tirable")
	_verifier(editeur.regler_goldvalue("2d6"), "⭐ L'or du butin se règle")
	_egal(fiche.goldvalue, "2d6", "…dans la fiche")
	_verifier(not editeur.regler_goldvalue("2d6"), "…et la même formule ne change plus rien")
	_verifier(editeur.regler_chance_de_tresor(40), "La chance des objets se règle")
	_egal(fiche.chance_de_tresor, 40, "…dans la fiche")
	_verifier(editeur.regler_chance_de_tresor(999), "⚠️ Au-delà de 100, la chance est ramenée à 100")
	_egal(fiche.chance_de_tresor, 100, "…la valeur borne")
	var tirages_avant := fiche.tirages_de_tresor
	var tirages_neufs := "2d1" if tirages_avant != "2d1" else "3d1"
	_verifier(editeur.regler_tirages_de_tresor(tirages_neufs), "Le nombre d'objets tirés se règle")
	_egal(fiche.tirages_de_tresor, tirages_neufs, "…dans la fiche")
	_verifier(editeur.regler_objet(0, "poids", 0), "⭐ Un poids de 0 s'accepte (0 = jamais)")
	_egal(int(fiche.table_de_tresor[0].get("poids", -1)), 0, "…et s'écrit tel quel")
	_verifier(not fiche.a_une_table_propre(), "⚠️ Un objet à poids 0 n'est pas tirable : la table n'a plus rien")
	_verifier(editeur.regler_objet(0, "qte", "2d4"), "La quantité se règle (dés)")
	_egal(str(fiche.table_de_tresor[0].get("qte", "")), "2d4", "…dans la fiche")
	_verifier(editeur.regler_objet(0, "qte", ""), "⚠️ Une quantité vide se remplace")
	_egal(str(fiche.table_de_tresor[0].get("qte", "")), "1", "…par un exemplaire")
	_verifier(editeur.regler_objet(0, "toujours", true), "« Toujours » marque la récompense fixe")
	_egal(bool(fiche.table_de_tresor[0].get("toujours", false)), true, "…dans la fiche")
	_verifier(not fiche.a_une_table_propre(),
		"⚠️ …mais un poids de 0 l'écarte encore : « jamais » vaut aussi pour « Toujours »")
	_verifier(editeur.regler_objet(0, "poids", 10), "Avec un poids, l'objet redevient possible")
	_verifier(fiche.a_une_table_propre(), "⭐ …et « Toujours » est alors une table comme une autre")
	_verifier(editeur.regler_objet(0, "toujours", false), "…et se décoche (la clé est retirée)")
	_verifier(not fiche.table_de_tresor[0].has("toujours"), "…la clé n'est plus là")
	_verifier(not editeur.regler_objet(0, "item", null), "⚠️ Un objet vide est refusé")
	_verifier(not editeur.regler_objet(0, "cle_inconnue", 1), "⚠️ Une clé inconnue ne s'écrit pas")
	_verifier(fiche.a_un_tresor(), "⭐ La fiche porte maintenant un trésor à elle")

	# --- BUTIN CACHÉ (cache = true) ---
	_verifier(not fiche.a_un_butin_cache(), "Sans seuil de fouille, la fiche ne cache rien")
	_verifier(editeur.regler_dd_fouille(15), "Le seuil de fouille se règle")
	_egal(fiche.dd_fouille, 15, "…dans la fiche")
	_egal(fiche.seuil_passif_cache, 10, "Le seuil passif du butin caché est 10 par défaut")
	_verifier(editeur.regler_seuil_passif_cache(9999), "⚠️ Un seuil passif du butin caché hors bornes est RAMENÉ")
	_egal(fiche.seuil_passif_cache, EditeurDePlaceable.DIFFICULTE_MAX, "…au maximum de l'éditeur")
	_verifier(editeur.regler_seuil_passif_cache(13), "Le seuil passif du butin caché se règle")
	_egal(fiche.seuil_passif_cache, 13, "…dans la fiche")
	_verifier(editeur.regler_texte_indice_cache("  Le fond sonne creux.  "), "L'indice passif du butin caché s'écrit")
	_egal(fiche.texte_indice, "Le fond sonne creux.", "…dans son champ à lui")
	_verifier(editeur.regler_texte_decouvert_cache("  Un double fond caché.  "), "Le texte de découverte du butin caché s'écrit")
	_egal(fiche.texte_decouvert, "Un double fond caché.", "…dans son champ à lui")
	_egal(editeur.ajouter_objet(objet_cache, 20, true), 0, "⭐⭐ Le même geste, avec cache = true, écrit le butin CACHÉ")
	_egal(fiche.table_de_tresor_cache.size(), 1, "…dans sa propre table")
	_egal(fiche.table_de_tresor.size(), 1, "⭐⭐ …et la table ordinaire n'a pas bougé")
	_verifier(editeur.regler_goldvalue("1d4", true), "L'or du butin caché se règle")
	_egal(fiche.goldvalue_cache, "1d4", "…dans son champ à lui")
	_egal(fiche.goldvalue, "2d6", "…le butin ordinaire garde le sien")
	_verifier(editeur.regler_chance_de_tresor(50, true), "…sa chance à lui")
	_egal(fiche.chance_de_tresor_cache, 50, "…dans la fiche")
	var tirages_cache := "1d1" if fiche.tirages_de_tresor_cache != "1d1" else "2d1"
	_verifier(editeur.regler_tirages_de_tresor(tirages_cache, true), "…et ses tirages")
	_egal(fiche.tirages_de_tresor_cache, tirages_cache, "…dans son champ à lui")
	var poids_ordinaire := int(fiche.table_de_tresor[0].get("poids", -1))
	_verifier(editeur.regler_objet(0, "poids", 5, true), "…et les clés de SES objets")
	_egal(int(fiche.table_de_tresor_cache[0].get("poids", -1)), 5, "…dans son entrée")
	_egal(int(fiche.table_de_tresor[0].get("poids", -1)), poids_ordinaire,
		"…celle du butin ordinaire n'a pas changé")
	_verifier(fiche.a_un_butin_cache(), "Avec un seuil ET une table, la fiche cache bien quelque chose")
	_verifier(editeur.retirer_objet(0, true), "Le ✕ retire l'objet du butin caché")
	_egal(fiche.table_de_tresor_cache.size(), 0, "…il n'en reste aucun")
	_egal(fiche.table_de_tresor.size(), 1, "…le butin ordinaire est intact")
	editeur.free()
	_fin(titre)


# ==============================================================================
# 4. LE GARDIEN — LA RENCONTRE FIXE DU PLACEABLE
# ==============================================================================

func test_le_gardien_se_regle_en_creature_quantite_et_distance() -> void:
	var titre := "Le gardien d'un placeable : créature, quantité, distance — et l'ancienne clé survit"
	_debut(titre)
	var fiche := _un_placeable()
	var editeur := _un_editeur(fiche)
	_verifier(not fiche.a_une_rencontre(), "Un placeable neuf n'est pas un gardien")
	var creature := _une_creature("Créature d'essai")
	_egal(editeur.ajouter_gardien(creature), 0, "⭐⭐ « ＋ Créature du gardien » ajoute un groupe et rend son rang")
	_egal(fiche.rencontre_fixe.size(), 1, "…la fiche porte un groupe")
	_verifier(fiche.a_une_rencontre(), "…et la fiche est un gardien")
	_egal(fiche.rencontre_fixe[0].get("fiche"), creature, "…la créature choisie est dans le groupe")
	_egal(int(fiche.rencontre_fixe[0].get("quantite", 0)), 1, "…une fois au départ")
	_egal(int(fiche.rencontre_fixe[0].get("distance", 0)), GameConstants.Distance.CLOSE, "…au corps à corps par défaut")
	# ⚠️ 0 est remonté à 1 — la valeur ne change pas (elle vaut déjà 1), donc le geste dit « rien de neuf ».
	_verifier(not editeur.regler_gardien(0, "quantite", 0), "⚠️ Une quantité sous 1 est remontée à 1 (rien ne change)")
	_egal(int(fiche.rencontre_fixe[0].get("quantite", 0)), 1, "…jamais zéro")
	_verifier(editeur.regler_gardien(0, "quantite", 3), "La quantité se règle")
	_egal(int(fiche.rencontre_fixe[0].get("quantite", 0)), 3, "…dans la fiche")
	_verifier(editeur.regler_gardien(0, "distance", 999999), "⚠️ Une distance hors énuméré est ramenée dans l'énuméré")
	var bornes := UiDEdition.bornes_des_distances()
	_egal(int(fiche.rencontre_fixe[0].get("distance", 0)), bornes.y, "…à la dernière distance connue")
	_verifier(not editeur.regler_gardien(0, "inconnue", 1), "⚠️ Une clé inconnue ne s'écrit pas")
	var autre := _une_creature("Autre créature d'essai")
	_verifier(editeur.regler_gardien(0, "fiche", autre), "La créature d'un groupe se remplace")
	_egal(fiche.rencontre_fixe[0].get("fiche"), autre, "…dans la fiche")
	_verifier(not editeur.regler_gardien(0, "fiche", null), "⚠️ Une créature vide est refusée")
	_verifier(editeur.retirer_gardien(0), "Le ✕ retire un groupe")
	_verifier(not fiche.a_une_rencontre(), "…la fiche n'est plus un gardien")
	editeur.free()
	_fin(titre)


# ==============================================================================
# 5. LES CLÉS INCONNUES SURVIVENT
# ==============================================================================

func test_les_cles_qu_l_editeur_ne_regle_pas_survivent() -> void:
	var titre := "Les clés que l'éditeur ne règle pas survivent (notes, vieilles clés)"
	_debut(titre)
	var fiche := _un_placeable()
	var objet := _un_objet("objet_avec_notes")
	# Une entrée écrite à la main : la vieille clé « chance » pour le poids, « qté » pour la quantité, et une note.
	fiche.table_de_tresor.append({"item": objet, "chance": 12, "qté": "1d3", "note": "à garder"})
	var creature := _une_creature("Créature d'essai")
	fiche.rencontre_fixe.append({"fiche": creature, "quantite": 2, "distance": GameConstants.Distance.CLOSE, "note": "groupe à garder"})
	var editeur := _un_editeur(fiche)
	_verifier(editeur.regler_objet(0, "poids", 40), "Le poids de l'objet se règle")
	var entree: Dictionary = fiche.table_de_tresor[0]
	_egal(int(entree.get("poids", 0)), 40, "…la clé canonique est écrite")
	_verifier(not entree.has("chance"), "…et la vieille clé « chance » est retirée (poids l'emporte)")
	_egal(str(entree.get("note", "")), "à garder", "⭐⭐ La clé inconnue de l'objet survit")
	_verifier(editeur.regler_objet(0, "qte", "2"), "La quantité se règle")
	entree = fiche.table_de_tresor[0]
	_egal(str(entree.get("qte", "")), "2", "…dans la clé canonique")
	_verifier(not entree.has("qté"), "…et la vieille clé « qté » est retirée")
	_egal(str(entree.get("note", "")), "à garder", "…la clé inconnue est toujours là")
	_verifier(editeur.regler_gardien(0, "quantite", 4), "La quantité du gardien se règle")
	var groupe: Dictionary = fiche.rencontre_fixe[0]
	_egal(int(groupe.get("quantite", 0)), 4, "…dans la fiche")
	_egal(str(groupe.get("note", "")), "groupe à garder", "⭐⭐ La clé inconnue du groupe du gardien survit")
	editeur.free()
	_fin(titre)


# ==============================================================================
# 6. L'ENREGISTREMENT, ET LA PREUVE PAR LES RÈGLES DU JEU
# ==============================================================================

func test_l_enregistrement_ecrit_le_fichier_et_le_jeu_le_relit() -> void:
	var titre := "L'éditeur de placeable s'enregistre et la fiche relue se lit avec les règles du jeu"
	_debut(titre)
	var avant := _empreinte_des_placeables_du_projet()
	_vider_le_dossier_de_test()
	DirAccess.make_dir_recursive_absolute(DOSSIER_DES_ESSAIS)
	var chemin := DOSSIER_DES_ESSAIS.path_join("placeable_d_essai.tres")
	var fiche := FichePlaceable.new()
	fiche.id = "placeable_d_essai"
	_verifier(ResourceSaver.save(fiche, chemin) == OK, "La fiche d'essai s'écrit dans le dossier d'essai")
	fiche.take_over_path(chemin)
	var editeur := _un_editeur(fiche)
	_egal(editeur.enregistrer(), OK, "⭐⭐⭐ « Enregistrer la fiche » écrit le fichier")
	_verifier(not editeur.est_modifie(), "…et l'éditeur n'est plus en attente")

	editeur.regler_nom("Placeable relu")
	editeur.regler_code("ESSAI_CLE")
	editeur.regler_serrure_difficulte(13)
	editeur.regler_cle_requise("cle_d_essai")
	editeur.regler_goldvalue("3d4")
	editeur.ajouter_objet(_un_objet("objet_relu"), 25)
	editeur.regler_dd_fouille(20)
	editeur.regler_goldvalue("1d2", true)
	editeur.ajouter_gardien(_une_creature("Gardien relu"))
	editeur.regler_gardien(0, "quantite", 2)
	_verifier(editeur.est_modifie(), "Les gestes marquent la fiche modifiée")
	_egal(editeur.enregistrer(), OK, "⭐⭐⭐ Le second « Enregistrer » écrit tout ce qui a été réglé")
	_verifier(not editeur.est_modifie(), "…la fiche n'est plus en attente")
	editeur.free()

	var relue := ResourceLoader.load(chemin, "", ResourceLoader.CACHE_MODE_IGNORE) as FichePlaceable
	_verifier(relue != null, "La fiche relue sur le disque est une FichePlaceable")
	if relue != null:
		_egal(relue.nom, "Placeable relu", "…avec son nom")
		_egal(relue.code, "ESSAI_CLE", "…son code")
		_egal(relue.serrure_difficulte, 13, "…sa serrure")
		_verifier(relue.a_une_cle_requise(), "…et sa clé requise")
		# ⭐⭐⭐ LA FICHE RELUE SE LIT AVEC LES RÈGLES DU JEU : c'est ce qui compte vraiment.
		_verifier(relue.a_un_tresor(), "⭐⭐⭐ La fiche relue a un trésor (règle de Butin)")
		_egal(relue.get_or_effectif(), "3d4", "…avec son or")
		_egal(relue.table_de_tresor.size(), 1, "…et son objet")
		_verifier(relue.a_un_butin_cache(), "⭐⭐⭐ …et un butin caché qu'une fouille peut trouver")
		_egal(relue.get_or_effectif_cache(), "1d2", "…avec son or caché")
		_verifier(relue.a_une_rencontre(), "⭐⭐⭐ …et une rencontre de gardien")
		_egal(relue.rencontre_fixe.size(), 1, "…d'un groupe")
		_egal(int(relue.rencontre_fixe[0].get("quantite", 0)), 2, "…de deux créatures")
		_verifier(int(relue.tirer_butin().get("gold", 0)) > 0, "…et son butin se tire avec les règles du jeu")
	_egal(_empreinte_des_placeables_du_projet(), avant, "⚠️⚠️⚠️ LES PLACEABLES DU PROJET N'ONT PAS BOUGÉ")
	_vider_le_dossier_de_test()
	_fin(titre)


func test_une_fiche_sans_fichier_ne_s_enregistre_pas() -> void:
	var titre := "Une fiche sans fichier ne s'enregistre pas (et ne planterait pas)"
	_debut(titre)
	var editeur := _un_editeur(FichePlaceable.new())
	_egal(editeur.enregistrer(), ERR_UNCONFIGURED, "⚠️ Sans chemin de fichier, l'enregistrement refuse")
	_verifier(editeur.est_modifie() == false, "…et la fiche n'est pas marquée modifiée pour rien")
	editeur.free()
	_fin(titre)


# ==============================================================================
# 7. DANS L'ÉDITEUR DE CARTES — « Modifier… », la palette, l'enregistrement
# ==============================================================================

func test_le_map_creator_ouvre_et_enregistre_le_placeable_de_la_palette() -> void:
	var titre := "Le map creator ouvre l'éditeur sur un placeable de sa palette et l'enregistre avec le niveau"
	_debut(titre)
	var avant := _empreinte_des_placeables_du_projet()
	_vider_le_dossier_de_test()
	DirAccess.make_dir_recursive_absolute(DOSSIER_DES_ESSAIS)
	var ecran := _monter_l_ecran()
	_egal(ecran.nouveau("niveau placeable d_essai", DOSSIER_DES_ESSAIS), OK, "Le niveau d'essai se crée")
	if ecran.etage() == null:
		ecran.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	_verifier(ecran.ouvrir_l_editeur_de_placeable() == null,
		"⚠️ Sans aucun placeable dans la palette, l'éditeur de placeable ne s'ouvre pas")
	var fiche := ecran.creer_placeable("Coffre d'essai", "ESSAI_COFFRE", DOSSIER_DES_ESSAIS)
	_verifier(fiche != null, "« ＋ Créer… » écrit un placeable dans le dossier donné et l'ajoute à la palette")
	if fiche == null:
		ecran.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	ecran.choisir_brosse(fiche.code, fiche)
	var editeur := ecran.ouvrir_l_editeur_de_placeable()
	_verifier(editeur != null, "⭐⭐⭐ L'éditeur de placeable s'ouvre")
	if editeur == null:
		ecran.free()
		_vider_le_dossier_de_test()
		_fin(titre)
		return
	_egal(editeur.placeable(), fiche, "⭐⭐ Sans fiche donnée, il s'ouvre sur le placeable de la brosse choisie")
	_verifier(ecran.editeur_de_placeable() == editeur, "…et le map creator le garde pour la prochaine ouverture")
	_verifier(not editeur.est_modifie(), "L'ouvrir ne le marque pas modifié")

	editeur.regler_nom("Coffre relu")
	editeur.regler_goldvalue("2d8")
	_verifier(ecran.est_modifie(), "⭐⭐ Un geste dans l'éditeur de placeable marque AUSSI le niveau modifié")
	_egal(ecran.enregistrer(), OK, "⭐⭐⭐ « Enregistrer » du map creator écrit le niveau ET le placeable")
	_verifier(not ecran.est_modifie(), "…le niveau n'est plus en attente")
	_verifier(not editeur.est_modifie(), "…ni le placeable")
	var relue := ResourceLoader.load(fiche.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE) as FichePlaceable
	_verifier(relue != null and relue.nom == "Coffre relu", "⭐⭐⭐ Le placeable relu du disque porte son nouveau nom")
	if relue != null:
		_egal(relue.goldvalue, "2d8", "…et son or réglé à l'écran")
	var niveau_relu := ResourceLoader.load(ecran.chemin_courant(), "", ResourceLoader.CACHE_MODE_IGNORE) as DonjonEtage
	_verifier(niveau_relu != null and niveau_relu.placeables.has(fiche),
		"⭐⭐ Le niveau relu cite bien ce placeable dans sa palette")
	ecran.fermer_l_editeur_de_placeable()
	ecran.free()
	_egal(_empreinte_des_placeables_du_projet(), avant, "⚠️⚠️⚠️ LES PLACEABLES DU PROJET N'ONT PAS BOUGÉ")
	_vider_le_dossier_de_test()
	_fin(titre)


# ==============================================================================
# LES OUTILS DE L'ESSAI
# ==============================================================================

func _un_placeable() -> FichePlaceable:
	var fiche := FichePlaceable.new()
	fiche.id = "placeable_d_essai"
	fiche.nom = "Placeable d'essai"
	fiche.code = "ESSAI"
	return fiche


func _un_editeur(fiche: FichePlaceable) -> EditeurDePlaceable:
	var editeur := EditeurDePlaceable.new()
	add_child(editeur)
	editeur.poser(fiche)
	return editeur


func _un_objet(identifiant: String) -> FicheItem:
	var objet := FicheItem.new()
	objet.id = identifiant
	objet.nom = identifiant
	objet.droppable = true
	return objet


func _une_creature(nom: String) -> FicheEntite:
	var creature := FicheEntite.new()
	creature.nom = nom
	return creature


func _monter_l_ecran() -> EditeurDeCarte:
	var ecran := (load(CHEMIN_ECRAN) as PackedScene).instantiate() as EditeurDeCarte
	add_child(ecran)
	# ⚠️⚠️ Aucune fiche de rencontre n'est créée ici, mais on redirige quand même le dossier : la règle du projet
	# veut qu'un essai n'ait AUCUNE porte ouverte vers res://Resources/.
	ecran.dossier_des_rencontres = DOSSIER_DES_ESSAIS
	return ecran


## La liste ET le texte des placeables du projet — pour prouver qu'un essai n'y a pas touché.
func _empreinte_des_placeables_du_projet() -> String:
	var empreintes: Array[String] = []
	for chemin in CatalogueDeDonnees.fichiers([EditeurDeCarte.DOSSIER_DES_PLACEABLES]):
		var acces := FileAccess.open(chemin, FileAccess.READ)
		var texte := "" if acces == null else acces.get_as_text()
		empreintes.append(chemin + ":" + str(texte.hash()))
	return "\n".join(PackedStringArray(empreintes))


## ⚠️ On ne vide QUE le dossier de cet essai, jamais user://test_tmp/ en entier.
func _vider_le_dossier_de_test() -> void:
	var acces := DirAccess.open(DOSSIER_DES_ESSAIS)
	if acces == null:
		return
	for fichier in acces.get_files():
		DirAccess.remove_absolute(DOSSIER_DES_ESSAIS.path_join(fichier))
	for sous_dossier in acces.get_directories():
		DirAccess.remove_absolute(DOSSIER_DES_ESSAIS.path_join(sous_dossier))


func _debut(titre: String) -> void:
	echecs.clear()
	print("--- %s ---" % titre)


func _fin(titre: String) -> void:
	if echecs.is_empty():
		return
	var details := ""
	for echec in echecs:
		details += " | ✗ " + echec
	push_error("%s : %d vérification(s) en échec%s" % [titre, echecs.size(), details])
	assert(echecs.is_empty(), "%s : %d vérification(s) en échec%s" % [titre, echecs.size(), details])


func _verifier(condition: bool, message: String) -> void:
	if not condition:
		echecs.append(message)


func _egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	if obtenu != attendu:
		echecs.append("%s (attendu : %s, obtenu : %s)" % [message, str(attendu), str(obtenu)])
