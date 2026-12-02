shader_type canvas_item;
// Niebla baja en bandas que se desplaza despacio; da profundidad entre capas.
uniform sampler2D ruido : repeat_enable;
uniform vec4 tinte : source_color = vec4(0.55, 0.62, 0.72, 1.0);
uniform float densidad = 0.35;
uniform float velocidad = 0.012;

void fragment() {
	vec2 uv = UV * vec2(3.0, 1.0) + vec2(TIME * velocidad, 0.0);
	float n = texture(ruido, uv).r * texture(ruido, uv * 1.7 - vec2(TIME * velocidad * 0.6, 0.0)).r;
	float alto = smoothstep(0.0, 0.55, UV.y) * (1.0 - smoothstep(0.75, 1.0, UV.y));
	COLOR = vec4(tinte.rgb, n * 2.2 * densidad * alto);
}
