class_name DiceUtils
extends RefCounted

# Retourne un entier aléatoire entre a et b inclus
static func random_int(a: int, b: int) -> int:
	return randi_range(mini(a, b), maxi(a, b))


# Arrondi « bancaire » de VBA (sa fonction Round) : à mi-chemin, on va vers le PAIR, donc
# 2,5 donne 2 et 3,5 donne 4 — alors que roundi() s'éloigne toujours de zéro (3 et 4).
# Les formules du second système de règles (DoEffect, montées de niveau, moyennes de
# caractéristiques) s'appuient dessus : ne pas mettre roundi() à leur place.
static func arrondi_banquier(valeur: float) -> int:
	var entier := floori(valeur)
	var reste := valeur - float(entier)
	if is_equal_approx(reste, 0.5):
		return entier if entier % 2 == 0 else entier + 1
	return roundi(valeur)


# Retourne le résultat d'un lancer de (a) dés à (b) faces + (c)
static func random_roll(a: int, b: int, c: int, advantage: int = 0, explode: bool = false, keep: bool = false) -> int:
	var total: int = 0
	
	if a > 0 and b > 0:
		if keep:
			if advantage == 0:
				return c
			elif abs(advantage) >= a:
				return random_roll(a, b, c, 0, explode, false)
			else:
				var table: Array[int] = []
				for x in range(a):
					table.append(random_roll(1, b, 0, 0, explode))
				
				table.sort()
				if advantage > 0:
					table.reverse()
				
				for x in range(abs(advantage)):
					total += table[x]
				
				return total + c
				
		elif advantage != 0:
			var results: Array[int] = []
			for x in range(abs(advantage) + 1):
				results.append(random_roll(a, b, c, 0, explode, false))
				
			if advantage > 0:
				return results.max()
			else:
				return results.min()
				
		else:
			var num: int = a
			while num > 0:
				var x: int = random_int(1, b)
				if b < 2 or not (explode and x == b):
					num -= 1
				total += x
			return total + c
	else:
		return c


# Évalue une expression de dé ("XdY"), une plage ("X@Y") ou un nombre fixe
static func evaluate_expression(expression: String, maximize: bool = false, explode: bool = false, advantage: int = 0, keep: bool = false) -> int:
	expression = expression.strip_edges()
	
	if expression.is_empty():
		return 0
		
	if "d" in expression:
		var parts: PackedStringArray = expression.split("d")
		var a: int = int(parts[0]) if not parts[0].is_empty() else 1
		var b: int = int(parts[1])
		if maximize:
			return a * b
		else:
			# ⚠️ L'ORDRE des paramètres de random_roll est (a, b, c, advantage, explode, keep) :
			# la version d'origine passait `explode` dans `advantage` et `advantage` dans
			# `explode`, ce qui rendait « 4d6h3 » toujours nul et « 1d10e » un simple
			# « meilleur de deux ».
			return random_roll(a, b, 0, advantage, explode, keep)
			
	if "@" in expression:
		var parts: PackedStringArray = expression.split("@")
		var a: int = int(parts[0])
		var b: int = int(parts[1])
		if maximize:
			return b
		else:
			return random_int(a, b)
			
	return int(expression)


# LE NOMBRE DE DÉS D'UNE NOTATION, sans en lancer un seul : « 4d8 » en compte 4, « 2d6+3d8 » cinq,
# un nombre ou une notation sans dé zéro. C'est ce qui permet à une race de dire qu'elle apporte
# « quatre niveaux de dés de vie » sans avoir à les lancer (voir FicheEntite.get_niveaux_de_race).
#
# ⚠️ Il lit la MÊME écriture que get_value (les termes séparés par « + » et « - », le multiplicateur
# devant le « d », le 1 sous-entendu de « d8 ») mais ne s'occupe ni des faces, ni des bonus, ni des
# suffixes (e, h, l) : seul le NOMBRE de dés compte ici.
static func get_nombre_de_des(expression: String) -> int:
	if expression == null or expression.strip_edges().is_empty():
		return 0
	var total := 0
	for terme in expression.to_lower().replace(" ", "").replace("-", "+").split("+"):
		if not "d" in terme:
			continue
		var avant := terme.split("d")[0]
		# « d8 » vaut 1d8 : le 1 est sous-entendu, exactement comme à la lecture des dés.
		total += int(avant) if avant.is_valid_int() else 1
	return total


# Évalue une formule complète avec additions/soustractions et modificateurs (ex: "4d6eh3 + 1d8 - 2")
static func get_value(text: String, maximize: bool = false) -> int:
	# ⭐⭐⭐ LES OPÉRATEURS : parenthèses, multiplication et division (ajout du 8 déc. 2026, à la demande
	# de l'auteur, qui écrit « 1d6+(niveau-1)/2 » sur ses progressions). Jusque-là cette fonction ne
	# connaissait QUE « + » et « - » : tout le reste était avalé comme un nombre (mesuré : « 1d6+niveau/2 »
	# rendait 103, et « 1d6+(niveau-1)/2 » rendait −4).
	# ⚠️ RIEN NE CHANGE POUR LES FORMULES SANS OPÉRATEUR : elles suivent le chemin d'origine, au caractère
	# près — c'est le cas de tout ce qui existe dans le projet (dés, « e », « hN », « lN », « @ »).
	if _contient_des_operateurs(text):
		return _valeur_arithmetique(text, maximize)

	# Nettoie les espaces et met en minuscules pour éviter les soucis de casse ("2D6" -> "2d6")
	text = text.replace(" ", "").to_lower()
	if text.is_empty():
		return 0
		
	var result: int = 0
	var split1: PackedStringArray = text.split("+")
	
	for a in range(split1.size()):
		var split2: PackedStringArray = split1[a].split("-")
		
		for b in range(split2.size()):
			var token: String = split2[b]
			if token.is_empty():
				continue
				
			var advantage: int = 0
			var keep: bool = false
			var explode: bool = false
			
			# Dés explosifs ("e")
			if "e" in token:
				token = token.replace("e", "")
				explode = true
				
			# Garder les X meilleurs résultats ("h")
			if "h" in token:
				var parts_h: PackedStringArray = token.split("h")
				if parts_h.size() >= 2:
					advantage = int(parts_h[1])
					token = parts_h[0]
					keep = true
			# Garder les X moins bons résultats ("l")
			elif "l" in token:
				var parts_l: PackedStringArray = token.split("l")
				if parts_l.size() >= 2:
					advantage = -int(parts_l[1])
					token = parts_l[0]
					keep = true
					
			# Évaluation du bloc
			var val: int = evaluate_expression(token, maximize, explode, advantage, keep)
			if b == 0:
				result += val
			else:
				result -= val
				
	return result


## ==============================================================================
## L'ARITHMÉTIQUE D'UNE FORMULE (parenthèses, ×, ÷)
## ==============================================================================
## ⚠️ C'EST UNE COUCHE À PART, ET ELLE EST FACULTATIVE : une formule sans opérateur ne passe jamais par
## ici (voir `get_value`). Ce qui suit ne fait donc qu'AJOUTER des écritures possibles, sans rien changer
## à celles qui existaient.
##
## Un « TERME » est un dé de la notation d'origine (« 2d6 », « 4d6h3 », « 1d10e », « 2@5 ») ou un
## nombre : c'est le chemin d'origine qui les lit, et cette couche ne fait que les COMBINER.
## La division est ENTIÈRE et tronquée vers zéro : « (3−1)/2 » vaut 1, jamais 1,0.

## Vrai si la formule contient un opérateur que le chemin d'origine ne sait pas lire.
## ⚠️ `min`/`max` en font partie MÊME SANS PARENTHÈSE (« min 1, 2 ») : il faut que la formule passe par
## la couche arithmétique pour y être REFUSÉE, au lieu d'être avalée comme un nombre par le chemin
## d'origine (mesuré : « min 1, 2 » y rendait 12, un nombre qui n'existe nulle part).
static func _contient_des_operateurs(text: String) -> bool:
	if text.contains("*") or text.contains("/") or text.contains("(") or text.contains(")"):
		return true
	var minuscule := text.to_lower()
	return minuscule.contains("min") or minuscule.contains("max")


static func _valeur_arithmetique(text: String, maximize: bool) -> int:
	# ⚠️ ON RETIRE LES ESPACES AVANT DE DÉCOUPER, exactement comme le fait le chemin d'origine
	# (« 2D6 » → « 2d6 »). Sans ça, « min(3, max(0, 1 + (niveau-5)/2)) » — qu'on écrit avec des espaces
	# pour se relire — rendrait un jeton inconnu, donc 0 : la couche arithmétique refuserait la formule
	# la plus utile de toutes.
	_jetons = _decouper(text.replace(" ", "").replace("\t", ""))
	if _jetons.is_empty():
		return 0
	_position = 0
	_mal_formee = false
	var total := _somme(maximize)
	# ⚠️ UNE FORMULE MAL FORMÉE REND 0 plutôt que de deviner : un opérateur orphelin (« 2**3 ») laisse des
	# jetons derrière soi, et une parenthèse non fermée est signalée par `_facteur`. C'est ce que faisait
	# déjà le chemin d'origine avec un jeton illisible, et un test le vérifie.
	if _mal_formee or _position < _jetons.size():
		return 0
	return total


## Les jetons d'une formule arithmétique : nombres, dés (avec leurs suffixes), opérateurs, parenthèses.
## ⚠️ Un caractère inconnu rend une liste VIDE — et donc 0 : la formule n'est pas arithmétique.
static func _decouper(text: String) -> PackedStringArray:
	var jetons := PackedStringArray()
	var i := 0
	while i < text.length():
		var c := text[i]
		if c in ["(", ")", "+", "-", "*", "/", ","]:
			jetons.append(c)
			i += 1
		elif text.substr(i, 3) == "min" or text.substr(i, 3) == "max":
			# ⭐⭐⭐ min / max : LES FONCTIONS du moteur de formules (ajout du 8 déc. 2026, à la demande de
			# l'auteur : « j'aime bien ta suggestion pour min/max, ça nous ajoute des possibilités sur les
			# autres champs »). C'est le PLANCHER et le PLAFOND qui manquaient pour écrire en formule ce
			# que le motif des emplacements de sorts disait : « 1 au niveau 5, +1 tous les 2 niveaux, jamais
			# plus de 3 » s'écrit maintenant « min(3, max(0, 1 + (niveau-5)/2)) ».
			# ⚠️ Le nom est reconnu AUSSI quand il suit un chiffre (« 2min(…) ») : c'est une formule mal
			# formée, et elle sera refusée comme telle par _facteur, pas devinée.
			jetons.append(text.substr(i, 3))
			i += 3
		elif c.is_valid_int() or c == "d" or c == "@":
			var debut := i
			while i < text.length() and (text[i].is_valid_int() or text[i] in ["d", "e", "h", "l", "@"]):
				i += 1
			jetons.append(text.substr(debut, i - debut))
		else:
			return PackedStringArray()
	return jetons


## somme := produit (("+" | "-") produit)*
static func _somme(maximize: bool) -> int:
	var total := _produit(maximize)
	while _position < _jetons.size() and _jetons[_position] in ["+", "-"]:
		var signe := _jetons[_position]
		_position += 1
		var terme := _produit(maximize)
		total = total + terme if signe == "+" else total - terme
	return total


## produit := facteur (("*" | "/") facteur)*
static func _produit(maximize: bool) -> int:
	var total := _facteur(maximize)
	while _position < _jetons.size() and _jetons[_position] in ["*", "/"]:
		var signe := _jetons[_position]
		_position += 1
		var terme := _facteur(maximize)
		if signe == "*":
			total *= terme
		elif terme == 0:
			# Division par zéro : on rend 0 au lieu de planter le jeu.
			total = 0
		else:
			@warning_ignore("integer_division")
			total = total / terme
	return total


## facteur := nombre | "(" somme ")" | "-" facteur | min/max "(" somme "," somme ")"
static func _facteur(maximize: bool) -> int:
	if _position >= _jetons.size():
		return 0
	var jeton := _jetons[_position]
	if jeton == "(":
		_position += 1
		var valeur := _somme(maximize)
		if _position < _jetons.size() and _jetons[_position] == ")":
			_position += 1
		else:
			# ⚠️ UNE PARENTHÈSE NON FERMÉE EST UNE FORMULE MAL FORMÉE : elle vaudra 0 (voir
			# _valeur_arithmetique) au lieu de deviner où elle s'arrête.
			_mal_formee = true
		return valeur
	if jeton == "-":
		_position += 1
		return -_facteur(maximize)
	if jeton == "+":
		_position += 1
		return _facteur(maximize)
	if jeton == "min" or jeton == "max":
		return _fonction(jeton, maximize)
	_position += 1
	# ⚠️⚠️ CE QUI N'EST PAS UN TERME EST UNE FORMULE MAL FORMÉE, ET ELLE EST REFUSÉE ICI. « 2**3 » en est
	# le cas type : le deuxième « * » n'a rien à multiplier. Le passer au chemin d'origine le ferait
	# relire comme une formule, qui se rappellerait elle-même à l'infini — mesuré : débordement de pile
	# (trouvé par Tests/test_formules.gd, qui attend 0 sur cette formule).
	if not _est_un_terme(jeton):
		_mal_formee = true
		return 0
	# ⚠️ LE TERME PASSE PAR LE CHEMIN D'ORIGINE : c'est lui qui sait lire « 4d6h3 » et « 1d10e ».
	return get_value(jeton, maximize)


## min(a, b) et max(a, b) : le PLANCHER et le PLAFOND d'une formule (ajout du 8 déc. 2026, à la demande de
## l'auteur). C'est ce qui manquait pour écrire une progression en formule là où le motif des
## emplacements de sorts disait « arrive au niveau 5, +1 tous les deux niveaux, sans jamais dépasser 3 » :
## `min(3, max(0, 1 + (niveau-5)/2))` dit exactement la même chose.
## ⚠️ Les DEUX arguments sont des SOMMES complètes : un dé, une parenthèse, un autre appel — tout est
## permis (« max(1d6+2, niveau) »). Et une division tronquée peut donner un NÉGATIF (niveau 1 : 1+(1-5)/2
## = −1) : c'est `max(0, …)` qui le ramène au plancher, le moteur ne l'arrondit pas tout seul.
## ⚠️ Une fonction mal écrite (« max(1) », « max(1,2 », « max 1,2 ») rend la formule MAL FORMÉE, donc 0 —
## comme le reste de cette couche : on refuse, on ne devine pas.
static func _fonction(nom: String, maximize: bool) -> int:
	_position += 1
	if _position >= _jetons.size() or _jetons[_position] != "(":
		_mal_formee = true
		return 0
	_position += 1
	var premier := _somme(maximize)
	if _position >= _jetons.size() or _jetons[_position] != ",":
		_mal_formee = true
		return 0
	_position += 1
	var second := _somme(maximize)
	if _position >= _jetons.size() or _jetons[_position] != ")":
		_mal_formee = true
		return 0
	_position += 1
	return mini(premier, second) if nom == "min" else maxi(premier, second)


## Vrai si le jeton est UN TERME : un nombre, ou un dé de la notation d'origine (« 2d6 », « 4d6h3 »,
## « 1d10e », « 2@5 »). ⚠️ Un opérateur ou une parenthèse n'en est pas un — voir `_facteur`.
static func _est_un_terme(jeton: String) -> bool:
	if jeton.is_empty():
		return false
	var a_un_chiffre := false
	for i in jeton.length():
		var c := jeton[i]
		if c.is_valid_int():
			a_un_chiffre = true
		elif not c in ["d", "e", "h", "l", "@"]:
			return false
	return a_un_chiffre


# Les jetons en cours de lecture. Ce sont des variables STATIQUES : la lecture d'une formule est
# séquentielle, et un terme ne contient jamais d'opérateur — il n'y a donc pas de récursion possible.
static var _jetons: PackedStringArray = []
static var _position: int = 0
## Vrai dès qu'une parenthèse s'ouvre sans se fermer : la formule est refusée (voir _valeur_arithmetique).
static var _mal_formee: bool = false


# Évalue la valeur moyenne (ou lancée) d'une expression "XdY", "X@Y" ou fixe
static func evaluate_mean_expression(expression: String, maximize_first: bool = false, roll_hd: bool = false) -> int:
	expression = expression.strip_edges()
	
	if expression.is_empty():
		return 0
		
	var total: int = 0
	
	if "d" in expression:
		var parts: PackedStringArray = expression.split("d")
		var a: int = int(parts[0])
		var b: int = int(parts[1])
		
		if maximize_first:
			total = b
			a -= 1
			
		if roll_hd:
			total += random_roll(a, b, 0)
		else:
			# En GDScript, la division entre deux entiers (int / 2) tronque vers zéro,
			# ce qui reproduit exactement le comportement de Fix() en VBA.
			@warning_ignore("integer_division")
			total += (a + a * b) / 2
			
		return total
		
	if "@" in expression:
		var parts: PackedStringArray = expression.split("@")
		var a: int = int(parts[0])
		var b: int = int(parts[1])
		
		if maximize_first:
			return b
		else:
			# Division entière voulue : c'est l'arrondi bas de la moyenne (comportement Fix() en VBA)
			@warning_ignore("integer_division")
			return random_int(a, b) if roll_hd else (a + b) / 2
			
	return int(expression)


# Retourne la valeur moyenne d'une formule complète (ex: "3d8+6")
static func get_mean_value(text: String, maximize_first: bool = false, roll_hd: bool = false) -> int:
	text = text.replace(" ", "").to_lower()
	if text.is_empty():
		return 0
		
	var result: int = 0
	var split1: PackedStringArray = text.split("+")
	
	for a in range(split1.size()):
		var split2: PackedStringArray = split1[a].split("-")
		
		for b in range(split2.size()):
			var token: String = split2[b]
			if token.is_empty():
				continue
				
			if b == 0:
				result += evaluate_mean_expression(token, maximize_first, roll_hd)
				maximize_first = false # On ne maximise que le tout premier groupe de dés
			else:
				result -= evaluate_mean_expression(token, false, roll_hd)
				
	return result


# Tire une clé au hasard dans un Dictionnaire { element: poids }
# Exemple : DiceUtils.pick_weighted({"Commun": 70, "Rare": 25, "Légendaire": 5})
static func pick_weighted(weighted_items: Dictionary) -> Variant:
	if weighted_items.is_empty():
		return null
		
	var total_weight: int = 0
	for weight in weighted_items.values():
		if weight > 0:
			total_weight += int(weight)
			
	if total_weight <= 0:
		return null
		
	# On utilise ta fonction random_int existante !
	var roll: int = random_int(1, total_weight)
	var current_sum: int = 0
	
	for item in weighted_items.keys():
		var weight: int = int(weighted_items[item])
		if weight <= 0:
			continue
		current_sum += weight
		if roll <= current_sum:
			return item
			
	return null
