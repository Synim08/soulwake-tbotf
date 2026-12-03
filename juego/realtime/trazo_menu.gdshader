shader_type canvas_item;
// Pincelada de los menús (D35): un trazo de pincel seco sobre el rectángulo. UV.x lo recorre;
// se ve entre `desde` y `hasta` (0-1), con la punta y la cola deshilachadas y cerdas sueltas.
// Para pintarlo, `hasta` de 0 a 1; para borrarlo por detrás, `desde` de 0 a 1.
uniform float desde = 0.0;
uniform float hasta = 1.0;
uniform vec4 tinta : source_color = vec4(0.851, 0.796, 0.690, 1.0);
uniform float semilla = 0.0;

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
	vec2 uv = UV;
	float hebra = ruido(vec2(uv.y * 9.0, semilla));  // cada cerda llega a un sitio distinto
	if (uv.x > hasta * 1.2 - 0.2 * hebra || uv.x < desde * 1.2 - 0.2 * hebra) {
		discard;
	}
	float orilla = 0.06 + 0.14 * ruido(vec2(uv.x * 7.0, semilla + 3.0));
	float otra = 0.06 + 0.14 * ruido(vec2(uv.x * 7.0, semilla + 9.0));
	if (uv.y < orilla || uv.y > 1.0 - otra) {
		discard;
	}
	float cerda = ruido(vec2(uv.x * 3.0, uv.y * 28.0 + semilla));
	if (cerda < 0.16 + 0.25 * smoothstep(0.75, 1.0, uv.x)) {  // el final del trazo se queda sin pintura
		discard;
	}
	COLOR *= vec4(tinta.rgb * mix(0.88, 1.04, cerda), tinta.a);  // por COLOR: así respeta el modulate del menú al irse
}
