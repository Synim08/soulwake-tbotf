shader_type canvas_item;
render_mode blend_add, unshaded;
// Manchas de sol cálidas sobre el suelo, filtradas entre las copas; derivan despacio.
uniform sampler2D ruido : repeat_enable;
uniform float intensidad = 0.11;

void fragment() {
	vec2 uv = UV * vec2(2.4, 2.0);
	float n = texture(ruido, uv * 0.6 + vec2(TIME * 0.004, TIME * 0.0025)).r;
	float mancha = smoothstep(0.5, 0.72, n);
	COLOR = vec4(vec3(1.0, 0.88, 0.62) * mancha * intensidad, 1.0);
}
