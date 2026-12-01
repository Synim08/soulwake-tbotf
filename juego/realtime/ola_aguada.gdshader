shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Pulso de maná (D35): un frente de aguada que avanza por el suelo en abanico, con el borde
// delantero cargado de pigmento y una estela que se desvanece detrás. En píxeles de la arena,
// con el origen en el centro del plano.
uniform float alcance = 120.0;
uniform float frente = 60.0;  // radio actual del frente (px)
uniform vec2 rumbo = vec2(1.0, 0.0);
uniform float mitad = 1.047;  // medio ángulo del abanico
uniform float alfa = 1.0;
uniform vec4 aguada : source_color = vec4(0.42, 0.94, 0.90, 1.0);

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
	vec2 p = (UV - 0.5) * alcance * 2.0;
	float r = length(p);
	float ang = abs(atan(p.x * rumbo.y - p.y * rumbo.x, dot(p, rumbo)));
	float borde_lateral = mitad * (1.0 - 0.08 * ruido(vec2(r * 0.08, 3.0)));
	float ondulado = frente * (1.0 + 0.05 * (ruido(vec2(ang * 9.0, 1.0)) - 0.5));
	if (ang > borde_lateral || r > ondulado || r < 18.0) {
		discard;
	}
	float detras = (ondulado - r) / max(ondulado, 1.0);  // 0 en el frente, 1 junto a Caelan
	float grano = mix(0.75, 1.05, ruido(p * 0.4));
	vec3 color = aguada.rgb * grano;
	float a = (1.0 - smoothstep(0.0, 0.7, detras)) * 0.55;
	if (ondulado - r < 4.0 + 2.0 * ruido(vec2(ang * 20.0, 5.0))) {
		color = aguada.rgb * 0.45;  // el pigmento se acumula en el frente
		a = 0.9;
	}
	ALBEDO = pow(color, vec3(2.2));
	ALPHA = a * alfa;
}
