shader_type canvas_item;

// ⭐⭐⭐⭐⭐ RECOLORER LE TISSU D'UN SPRITE, SANS TOUCHER À SA PEAU NI À SON TRAIT (22 déc. 2026).
//
// Demande de l'auteur : « godot est-il capable de changer les colorations d'un sprite si on lui donne je ne sais pas un
// paramètre sur l'unité/personnage afin d'avoir de la variété dans les couleurs (un peu comme le réglage "hue" dans
// photoshop) ? », puis « je t'avoue qu'en graphisme je n'y connais pas grand chose ».
//
// ⚠️⚠️ POURQUOI CE N'EST PAS UN « RÉGLAGE DE TEINTE » ORDINAIRE : une rotation de teinte appliquée à TOUTE l'image
// tourne AUSSI la peau et l'acier — un chevalier à la peau verte, et une lance violette. Or ses planches de Fire Emblem
// ne sont pas des photos : elles sont dessinées avec UNE PALETTE COURTE (mesuré : 12 à 16 couleurs, pas une de plus), et
// le tissu y a une FAMILLE DE TEINTE bien à lui (le bleu de l'armure) qui ne se confond ni avec la peau (orangée) ni
// avec l'acier (gris, donc sans teinte).
//
// ⭐⭐⭐⭐ CE QUE FAIT CE SHADER, ET C'EST TOUT : il ne touche QUE les pixels dont la teinte appartient à la famille
// demandée, et il leur DONNE une autre teinte **en gardant leur saturation et leur luminosité**. C'est là tout le
// secret : les cinq nuances du tissu (clair, moyen, sombre, reflet…) gardent donc leur écart entre elles — les ombres
// restent des ombres, les reflets restent des reflets —, et seule la couleur change. C'est exactement ce que fait Fire
// Emblem pour distinguer ses personnages, à ceci près que lui remplace la palette entière d'un coup.
//
// ⚠️⚠️ ET C'EST AUSSI POURQUOI IL N'Y A PAS DE COULEUR D'ORIGINE FIXE : mesuré le 22 déc. 2026, les palettes DIFFÈRENT
// d'une classe à l'autre (l'armure du Warrior est `#3030C0`, celle du chevalier `#4058A0`) — un shader qui chercherait
// une couleur précise ne servirait donc qu'UNE classe. Ici on vise une TEINTE (le bleu, par défaut), et une teinte
// traverse toutes ces palettes.
//
// ⚠️ POSER CE MATÉRIAU NE SE FAIT PAS À LA MAIN SUR CHAQUE SPRITE : `AnimationsDeCreature.appliquer_la_palette` le
// construit à partir de la fiche de l'unité, et les écrans l'appellent au montage de leurs images.
//
// ⚠️ `melange` à 0 rend exactement l'image d'origine : c'est ainsi qu'une unité sans palette choisie ne change pas.
//
// ⚠️⚠️ ET PAS UN SEUL `return` DANS `fragment()` : le compilateur de Godot le REFUSE (« Utiliser 'return' dans la
// fonction du processeur 'fragment' est incorrect »), tout le corps doit donc tenir dans des conditions imbriquées.

// LA TEINTE DU TISSU D'ORIGINE, en RVB. ⚠️ Seule sa TEINTE compte (le bleu, vers 0,60 sur le cercle) : la valeur exacte
// n'a pas besoin d'être juste, et c'est ce qui permet à toutes les classes de la partager.
uniform vec3 teinte_du_tissu : source_color = vec3(0.28, 0.4, 0.72);
// LA TEINTE VOULUE. ⭐ C'est LE paramètre d'une unité : `AnimationsDeCreature` la pose depuis la palette de sa fiche.
uniform vec3 teinte_voulue : source_color = vec3(0.78, 0.16, 0.16);
// LA LARGEUR DE LA FAMILLE, sur le cercle des teintes (0,12 ≈ 43°). ⚠️ Élargir attraperait la peau (orangée) ;
// rétrécir ne prendrait plus les nuances les plus pâles du tissu (son gris-bleu).
uniform float tolerance : hint_range(0.0, 0.5) = 0.12;
// COMBIEN DU CHANGEMENT APPLIQUER : 0 = image d'origine, 1 = la teinte voulue. ⚠️ Un entre-deux existe parce qu'un
// dégradé doux se voit parfois mieux qu'un aplat.
uniform float melange : hint_range(0.0, 1.0) = 1.0;

// Le passage RVB -> teinte/saturation/valeur, écrit ici plutôt que deviné : le langage de shader de Godot suit GLSL ES
// 3.0, et ces deux conversions sont courtes et sans surprise.
vec3 vers_tsv(vec3 rvb) {
	float maximum = max(rvb.r, max(rvb.g, rvb.b));
	float minimum = min(rvb.r, min(rvb.g, rvb.b));
	float ecart = maximum - minimum;
	float teinte = 0.0;
	if (ecart > 0.0001) {
		if (maximum == rvb.r) {
			teinte = mod((rvb.g - rvb.b) / ecart, 6.0);
		} else if (maximum == rvb.g) {
			teinte = (rvb.b - rvb.r) / ecart + 2.0;
		} else {
			teinte = (rvb.r - rvb.g) / ecart + 4.0;
		}
		teinte = teinte / 6.0;
		if (teinte < 0.0) {
			teinte += 1.0;
		}
	}
	float saturation = maximum > 0.0 ? ecart / maximum : 0.0;
	return vec3(teinte, saturation, maximum);
}

vec3 vers_rvb(vec3 tsv) {
	// ⚠️ Une couleur grise n'a PAS de teinte : on rend alors le gris tel quel, sinon l'acier se teinterait.
	if (tsv.y <= 0.0001) {
		return vec3(tsv.z);
	}
	float h = tsv.x * 6.0;
	float i = floor(h);
	float f = h - i;
	float p = tsv.z * (1.0 - tsv.y);
	float q = tsv.z * (1.0 - tsv.y * f);
	float t = tsv.z * (1.0 - tsv.y * (1.0 - f));
	if (i == 0.0) {
		return vec3(tsv.z, t, p);
	}
	if (i == 1.0) {
		return vec3(q, tsv.z, p);
	}
	if (i == 2.0) {
		return vec3(p, tsv.z, t);
	}
	if (i == 3.0) {
		return vec3(p, q, tsv.z);
	}
	if (i == 4.0) {
		return vec3(t, p, tsv.z);
	}
	return vec3(tsv.z, p, q);
}

void fragment() {
	// ⚠️⚠️⚠️ ON PART DU `COLOR` D'ENTRÉE, JAMAIS DE LA TEXTURE SEULE (corrigé le 22 déc. 2026, défaut signalé par
	// l'auteur : « depuis qu'on a décalé le défenseur pour qu'il soit synchro, j'ai l'impression que l'effet mort ne
	// s'applique plus — le personnage n'est pas grisé à 0 pv »).
	//
	// ⭐⭐⭐ LA DOCUMENTATION DE GODOT LE DIT EN TOUTES LETTRES : « in the `fragment()` function, the input value `COLOR`
	// is that same value multiplied by the color from the default `TEXTURE` » — autrement dit, `COLOR` ARRIVE ICI EN
	// PORTANT DÉJÀ **la texture multipliée par le `modulate` du nœud**. La première version faisait
	// `COLOR = texture(TEXTURE, UV);`, c'est-à-dire exactement ce que la doc donne comme recette pour « lire la texture
	// EN IGNORANT le `COLOR` du sommet » : elle JETAIT donc le modulate.
	//
	// ⚠️⚠️ ET C'EST TOUT LE DÉFAUT : le deuil d'un mort (`HeroBattleCard.rappeler_la_teinte`, le pion du plateau) et
	// l'éclat du héros actif passent tous par `modulate` — une créature COLORÉE (une palette, donc un `ShaderMaterial`)
	// restait donc VIVE à 0 pv, alors que sa vignette, elle, était bien grise. Le défaut ne pouvait pas se voir sur une
	// créature sans palette : elle n'a aucun matériau, et le modulate y marche comme avant.
	//
	// ⭐ LA TEINTE ET LA LUMINOSITÉ DU PIXEL SONT PRÉSERVÉES PAR UN MODULATE GRIS (il multiplie les trois canaux à la
	// fois), donc la règle de recoloration ci-dessous continue de reconnaître la famille du tissu — et le pixel sort
	// RECOLORÉ **ET** ASSOMBRI, ce qui est exactement ce qu'un mort doit montrer.
	vec4 couleur = COLOR;
	if (couleur.a > 0.0 && melange > 0.0) {
		vec3 tsv = vers_tsv(couleur.rgb);
		vec3 origine = vers_tsv(teinte_du_tissu);
		// ⚠️⚠️ L'ÉCART SE MESURE EN FAISANT LE TOUR DU CERCLE : entre 0,95 et 0,05 il n'y a que 0,10, pas 0,90.
		float ecart = abs(tsv.x - origine.x);
		ecart = min(ecart, 1.0 - ecart);
		// ⚠️ ET UN PIXEL SANS TEINTE (l'acier, le blanc, le trait) N'EST JAMAIS « DANS » LA FAMILLE : sans ce test, un gris
		// aurait une teinte nulle et se ferait prendre pour du rouge. ⭐⭐⭐ On garde la saturation et la valeur du pixel :
		// c'est ce qui fait que les ombres et les reflets du tissu survivent au changement de couleur.
		if (tsv.y > 0.0001 && ecart < tolerance) {
			vec3 vise = vers_tsv(teinte_voulue);
			vec3 neuf = vec3(vise.x, tsv.y, tsv.z);
			COLOR.rgb = mix(couleur.rgb, vers_rvb(neuf), melange);
		}
	}
}
