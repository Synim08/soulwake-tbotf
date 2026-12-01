shader_type canvas_item;
// Niebla vista desde arriba: ruido en dos ejes que deriva en diagonal, sin franjas horizontales.
uniform sampler2D ruido : repeat_enable;
uniform vec4 tinte : source_color = vec4(0.55, 0.6, 0.72, 1.0);
uniform float densidad = 0.3;
uniform vec2 escala = vec2(1.6, 1.1);
uniform vec2 deriva = vec2(0.010, 0.006);

void fragment() {
	vec2 uv = UV * escala;
	float a = texture(ruido, uv + TIME * deriva).r;
	float b = texture(ruido, uv * 1.9 - TIME * deriva * 0.7).r;
	float n = smoothstep(0.25, 0.8, a * b * 1.8);
	COLOR = vec4(tinte.rgb, n * densidad);
}
