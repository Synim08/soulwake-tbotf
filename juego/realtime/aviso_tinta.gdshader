shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Avisos de ataque en la maqueta (D35), dibujados como un boceto a tinta sobre el papel:
// - el área que va a recibir el golpe, sombreada a lápiz y rodeada por un trazo de carboncillo;
// - un charco de tinta que la llena mientras dura el aviso: cuando llega al borde, golpea;
// - al quedar fijado (ya no se puede esquivar), el contorno pasa a pincelada carmín y la tinta, a ciruela.
// Todo en píxeles de la arena, en torno al centro del plano. Formas: 0 círculo, 1 carril, 2 cono.
uniform vec2 tam = vec2(100.0);  // tamaño del plano (px)
uniform int forma = 0;
uniform vec2 a = vec2(0.0);  // círculo: centro · carril: inicio · cono: vértice
uniform vec2 b = vec2(0.0);  // carril: final · cono: dirección
uniform float radio = 40.0;  // círculo y carril: radio · cono: alcance
uniform float mitad = 0.8;  // cono: medio ángulo
uniform float progreso = 0.0;
uniform float fijado = 0.0;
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
	vec2 p = (UV - 0.5) * tam;
	p += (vec2(ruido(p * 0.08 + semilla), ruido(p * 0.08 - semilla)) - 0.5) * 3.0;  // pulso de la mano
	float d;  // distancia al borde, negativa dentro
	float t;  // por dónde avanza la tinta: 0 donde nace, 1 en el borde que golpea
	if (forma == 0) {
		float r = length(p - a);
		d = r - radio;
		t = r / radio;
	} else if (forma == 1) {
		vec2 ab = b - a;
		float h = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
		d = length(p - a - ab * h) - radio;
		t = h;
	} else {
		vec2 q = p - a;
		float ang = abs(atan(q.x * b.y - q.y * b.x, dot(q, b)));
		float r = length(q);
		d = max(r - radio, (ang - mitad) * r);
		t = r / radio;
	}
	float frente = progreso * (1.0 + 0.06 * (ruido(p * 0.12 + semilla) - 0.5));
	vec4 color = vec4(0.0);
	// sombreado a lápiz del área, en diagonal
	if (d < 0.0) {
		float trama = step(0.62, fract((p.x + p.y) * 0.11 + ruido(p * 0.3) * 0.3));
		color = vec4(0.17, 0.11, 0.13, 0.22 * trama);
	}
	// el charco de tinta
	if (d < 0.0 && t < frente) {
		vec3 tinta = mix(vec3(0.78, 0.50, 0.20), vec3(0.52, 0.12, 0.20), fijado);
		float grano = mix(0.75, 1.0, ruido(p * 0.5));
		float orilla = smoothstep(frente - 0.12, frente, t);  // la tinta se acumula en el frente
		color = vec4(mix(tinta * grano, vec3(0.17, 0.08, 0.10), orilla * 0.7), mix(0.42, 0.85, orilla));
	}
	// el contorno: carboncillo a trazos mientras se puede reaccionar; pincelada carmín al fijarse
	float grosor = mix(1.6, 4.2 + 1.2 * ruido(p * 0.2 + semilla), fijado);
	if (abs(d) < grosor) {
		float trazo = mix(step(0.38, ruido(p * 0.14 + semilla * 3.0)), 1.0, fijado);
		vec3 linea = mix(vec3(0.17, 0.11, 0.13), vec3(0.66, 0.11, 0.18), fijado);
		color = mix(color, vec4(linea, 0.95), trazo);
	}
	if (color.a < 0.01) {
		discard;
	}
	ALBEDO = pow(color.rgb, vec3(2.2));  // los colores de arriba están en sRGB; sin luz, ALBEDO va en lineal
	ALPHA = color.a;
}
