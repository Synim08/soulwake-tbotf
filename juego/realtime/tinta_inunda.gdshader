shader_type canvas_item;
// Transición pueblo ↔ expedición (D35): una gota de tinta cae sobre Caelan y se extiende con
// púas, gotas y filo de papel hasta cubrir la pantalla; luego la tinta se seca a manchas que se
// abren, cada hueco con su filo de papel, y deja ver la escena nueva. En pixel art, como la HUD.
uniform vec2 tam = vec2(1152.0, 768.0);  // tamaño del lienzo (px)
uniform vec2 centro = vec2(576.0, 384.0);  // dónde cae la gota
uniform float radio = 0.0;  // cuánto se ha extendido (px)
uniform float seca = 0.0;  // 0 tinta entera, 1 seca del todo
uniform float semilla = 0.0;
uniform float pixel = 2.0;
uniform vec4 tinta : source_color = vec4(0.157, 0.094, 0.125, 1.0);
uniform vec4 aguada : source_color = vec4(0.243, 0.157, 0.204, 1.0);
uniform vec4 borde : source_color = vec4(0.086, 0.047, 0.071, 1.0);
uniform vec4 papel : source_color = vec4(0.851, 0.796, 0.690, 1.0);

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + semilla) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

// el borde de la gota a cada ángulo: ondulado, con púas finas que se adelantan
float alcance(float a) {
	float onda = 0.08 * sin(a * 3.0 + semilla) + 0.05 * sin(a * 7.0 + semilla * 2.0) + 0.03 * sin(a * 13.0);
	float puas = pow(abs(sin(a * 11.0 + semilla * 3.0)), 24.0) * 0.22 + pow(abs(sin(a * 23.0 + semilla)), 40.0) * 0.14;
	return radio * (1.0 + onda + puas);
}

// cuánto mide la tinta en p (negativo dentro): la gota y las salpicaduras sueltas delante
float distancia(vec2 p) {
	vec2 q = p - centro;
	float d = length(q) - alcance(atan(q.y, q.x));
	// gotas sueltas: una por celda, solo delante del frente
	vec2 celda = floor(p / 26.0);
	vec2 g = (celda + 0.2 + 0.6 * vec2(azar(celda), azar(celda + 7.0))) * 26.0;
	float r = 2.0 + 5.0 * azar(celda + 3.0);
	float delante = length(g - centro) - radio;
	if (delante > 0.0 && delante < radio * 0.35 + 30.0 && azar(celda + 11.0) < 0.35) {
		d = min(d, length(p - g) - r);
	}
	return d;
}

void fragment() {
	vec2 p = (floor(UV * tam / pixel) + 0.5) * pixel;
	float d = distancia(p);
	if (d > pixel * 1.5) {
		discard;
	}
	// secado: manchas que se abren a lo ancho de la pantalla, más pronto lejos del centro
	float n = ruido(p / 90.0) * 0.65 + ruido(p / 31.0) * 0.35;
	n += length(p - centro) / length(tam) * 0.25;
	float umbral = seca * 1.35 - 0.05;
	float hueco = umbral - (1.0 - n);  // > 0: ya seco
	if (hueco > 0.0) {
		discard;
	}
	vec3 color;
	if (d > 0.0 || hueco > -0.025) {
		color = papel.rgb;  // filo de papel: en el borde de la gota y alrededor de cada hueco
	} else if (d > -pixel * 2.0 || hueco > -0.05) {
		color = borde.rgb;  // la tinta se acumula en los bordes
	} else {
		color = azar(p) < 0.18 ? aguada.rgb : tinta.rgb;  // grano de la aguada
	}
	COLOR = vec4(color, 1.0);
}
