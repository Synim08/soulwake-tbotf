shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Estela de la espada como pincelada de pincel seco (D35). UV.x recorre el trazo (0 la cola,
// 1 donde está el filo); UV.y lo cruza (0 hacia la mano, 1 hacia fuera). La cola se deshilacha
// en cerdas sueltas, el filo exterior lleva tinta y el golpe pesado salpica gotas por fuera.
uniform float pesado = 0.0;
uniform vec4 papel : source_color = vec4(0.851, 0.796, 0.690, 1.0);
uniform vec4 tinta : source_color = vec4(0.165, 0.110, 0.133, 1.0);
const float CUERPO = 0.8;  // más allá, solo gotas

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float x = UV.x;
	float y = UV.y / CUERPO;
	vec3 color;
	float alfa;
	if (y <= 1.0) {
		float cerda = ruido(vec2(x * 5.0, y * 34.0)) * 0.7 + ruido(vec2(x * 13.0, y * 70.0)) * 0.3;
		float seco = mix(0.78, 0.12, smoothstep(0.0, 0.7, x));  // la cola se queda sin pintura
		float orilla = 0.06 + 0.08 * ruido(vec2(x * 9.0, 3.0));
		if (cerda < seco || y < orilla) {
			discard;
		}
		bool filo = y > 0.76 - 0.08 * ruido(vec2(x * 11.0, 7.0));  // el borde exterior, cargado de tinta
		color = filo ? tinta.rgb : papel.rgb * mix(0.85, 1.05, cerda);
		alfa = 0.95;
	} else {
		float gota = ruido(vec2(x * 26.0, UV.y * 14.0));
		if (pesado < 0.5 || gota < 0.83 || x < 0.35) {
			discard;
		}
		color = tinta.rgb;
		alfa = 0.9;
	}
	ALBEDO = pow(color, vec3(2.2));
	ALPHA = alfa * COLOR.a;
}
