shader_type spatial;
// Matière commune au décor de la ville : pixels nets, éclairage de nuit, et un trou tramé
// dans ce qui cache Maewa à la caméra.
render_mode specular_disabled;

uniform sampler2D image : source_color, filter_nearest, repeat_enable;
uniform sampler2D image_nuit : source_color, filter_nearest, repeat_enable;
uniform float a_image_nuit = 0.0;
// 1 : la texture vient du tableau de VilleGrains ; l'alpha du sommet en donne le rang.
uniform sampler2DArray grains : source_color, filter_nearest, repeat_enable;
uniform float a_grains = 0.0;
uniform vec4 teinte : source_color = vec4(1.0);
// Lumière propre, le jour et la nuit.
uniform float lueur_jour = 0.0;
uniform float lueur_nuit = 0.0;
uniform float nuit = 0.0;
uniform vec2 defilement = vec2(0.0);
uniform vec3 joueur = vec3(0.0, -1000.0, 0.0);
uniform vec3 oeil = vec3(0.0, 1000.0, 0.0);
uniform float rayon_percee = 0.0;
// 1 : bâtiment effacé parce qu'il cache Maewa. Son ombre reste.
instance uniform float efface = 0.0;

varying vec3 monde;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 axe = joueur - oeil;
	float longueur = max(length(axe), 0.01);
	axe /= longueur;
	float avance = dot(monde - oeil, axe);
	float ecart = length(monde - oeil - axe * avance);
	float rayon = rayon_percee * avance / longueur;
	if (rayon_percee > 0.0 && avance < longueur - 0.35 && monde.y > joueur.y - 0.15 && ecart < rayon) {
		vec2 p = floor(FRAGCOORD.xy / 2.0);
		float trame = mod(p.x + p.y, 2.0);
		if (ecart < rayon * 0.82 || trame < 0.5) {
			discard;
		}
	}
	if (efface > 0.01) {
		vec2 q = mod(floor(FRAGCOORD.xy / 2.0), 4.0);
		float seuil = mod(q.x * 5.0 + q.y * 7.0 + q.x * q.y * 2.0, 16.0) / 16.0;
		if (efface > seuil) {
			discard;
		}
	}
	vec2 uv = UV + defilement * TIME;
	vec4 c = texture(image, uv);
	if (a_grains > 0.5) {
		c = texture(grains, vec3(uv, floor(COLOR.a * 15.0 + 0.5)));
	}
	float allume = smoothstep(0.25, 0.75, nuit) * a_image_nuit;
	if (allume > 0.0) {
		c = mix(c, texture(image_nuit, uv), allume);
	}
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = c.rgb * teinte.rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
	float force = mix(lueur_jour, lueur_nuit, nuit);
	EMISSION = ALBEDO * force;
}
