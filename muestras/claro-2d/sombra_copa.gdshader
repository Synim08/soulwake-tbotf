shader_type canvas_item;
// Sombra de copa sobre el suelo con huecos de luz que se mueven despacio, como hojas al viento.
uniform sampler2D ruido : repeat_enable;
uniform float opacidad = 0.42;

void fragment() {
	float a = texture(TEXTURE, UV).a;
	float n = texture(ruido, UV * 0.7 + vec2(TIME * 0.012, TIME * 0.007)).r;
	float hueco = smoothstep(0.6, 0.68, n);
	COLOR = vec4(0.04, 0.09, 0.06, a * opacidad * (1.0 - hueco));
}
