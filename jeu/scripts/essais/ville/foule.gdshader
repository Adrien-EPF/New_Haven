shader_type spatial;
// Public des tribunes : un seul dessin pour tout le monde, chacun son image et son rythme.
render_mode specular_disabled, cull_disabled, shadows_disabled;

uniform sampler2D planche : source_color, filter_nearest;
uniform float colonnes = 12.0;
uniform float ferveur = 1.0;
uniform vec3 joueur = vec3(0.0, -1000.0, 0.0);
uniform vec3 oeil = vec3(0.0, 1000.0, 0.0);

varying float numero;
varying vec3 monde;

void vertex() {
	numero = floor(INSTANCE_CUSTOM.x * colonnes);
	float saut = max(0.0, sin(TIME * (5.0 + 4.0 * INSTANCE_CUSTOM.y) + INSTANCE_CUSTOM.z * 6.28));
	float ola = pow(max(0.0, sin(TIME * 1.1 - INSTANCE_CUSTOM.w * 6.28)), 24.0);
	VERTEX.y += saut * 0.035 * ferveur * step(0.45, INSTANCE_CUSTOM.z) + ola * 0.22 * ferveur;
	// Toujours face à la caméra, en restant vertical.
	vec3 pied = MODEL_MATRIX[3].xyz;
	vec3 droite = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	monde = pied + droite * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(monde, 1.0);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 axe = joueur - oeil;
	float longueur = max(length(axe), 0.01);
	axe /= longueur;
	float avance = dot(monde - oeil, axe);
	if (avance < longueur - 0.5 && length(monde - oeil - axe * avance) < 1.3 * avance / longueur) {
		discard;
	}
	vec4 c = texture(planche, vec2((numero + UV.x) / colonnes, UV.y));
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = c.rgb;
	ROUGHNESS = 1.0;
}
