shader_type canvas_item;
// Disolución al morir: el cuerpo se deshace desde el ruido y el borde arde en color de alma.
uniform sampler2D ruido;
uniform float progreso : hint_range(0.0, 1.0) = 0.0;
uniform vec4 borde : source_color = vec4(0.33, 0.81, 0.75, 1.0);
uniform float intensidad = 4.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float n = texture(ruido, UV * 0.35).r;
	float corte = progreso * 1.15;
	if (n < corte) { discard; }
	float filo = 1.0 - smoothstep(0.0, 0.08, n - corte);
	COLOR = vec4(mix(c.rgb, borde.rgb * intensidad, filo * step(0.001, progreso)), c.a);
}
