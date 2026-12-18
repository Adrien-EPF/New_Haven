shader_type spatial;
// Tache de lumière posée au sol sous une lampe.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform float nuit = 0.0;
uniform float force_jour = 0.0;
uniform float force_nuit = 0.55;

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float f = max(0.0, 1.0 - d);
	f = floor(f * 6.0) / 6.0;
	ALBEDO = COLOR.rgb * f * mix(force_jour, force_nuit, nuit);
}
