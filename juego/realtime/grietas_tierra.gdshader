shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Pulso de tierra (D35): el suelo de la maqueta se agrieta en abanico desde Caelan. Las grietas
// son trazos de tinta en zigzag que avanzan con el frente, rodeados de tierra removida; justo
// detrás del frente queda una franja de polvo. Con la mejora de agua o de fuego, el fondo de las
// grietas se tiñe (barro azulado o brasa). En píxeles de la arena, origen en el centro del plano.
uniform float alcance = 120.0;
uniform float frente = 60.0;
uniform vec2 rumbo = vec2(1.0, 0.0);
uniform float mitad = 1.047;
uniform float alfa = 1.0;
uniform float semilla = 0.0;
uniform vec4 fondo : source_color = vec4(0.17, 0.11, 0.13, 1.0);  // el interior de la grieta
uniform vec4 tierra : source_color = vec4(0.45, 0.33, 0.22, 1.0);
uniform int grietas = 5;  // el mazo abre el círculo entero con más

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
	float ang = atan(p.x * rumbo.y - p.y * rumbo.x, dot(p, rumbo));
	if (abs(ang) > mitad * 1.05 || r > frente || r < 16.0) {
		discard;
	}
	vec4 color = vec4(0.0);
	// polvo y tierra removida justo detrás del frente
	float tras = frente - r;
	if (tras < 16.0) {
		color = vec4(tierra.rgb * mix(0.8, 1.1, ruido(p * 0.35)), 0.35 * (1.0 - tras / 16.0));
	}
	for (int k = 0; k < grietas; k++) {
		float base = mix(-mitad, mitad, (float(k) + 0.5) / float(grietas)) + (azar(vec2(float(k), semilla)) - 0.5) * 0.18;
		float largo = alcance * (0.75 + 0.25 * azar(vec2(float(k), semilla + 3.0)));
		// el zigzag: un desvío lateral (px) que cambia de lado a tramos y se interpola entre ellos
		float tramo = r / 9.0;
		float a0 = azar(vec2(floor(tramo) + float(k) * 13.0, semilla)) - 0.5;
		float a1 = azar(vec2(floor(tramo) + 1.0 + float(k) * 13.0, semilla)) - 0.5;
		float lateral = mix(a0, a1, fract(tramo)) * 9.0;
		float desvio = abs(sin(ang - base) * r - lateral);  // distancia a la grieta (px)
		// una rama que se abre a media grieta
		float rama = abs(sin(ang - base - 0.35) * r - lateral * 0.6);
		if (r > largo * 0.45 && r < largo * 0.8 && rama < 1.2) {
			desvio = 0.0;
		}
		if (r > largo) {
			continue;
		}
		float grosor = mix(2.4, 0.8, r / largo);
		if (desvio < grosor) {
			color = vec4(fondo.rgb, 0.95);
			break;
		}
		if (desvio < grosor + 2.0 && color.a < 0.5) {
			color = vec4(tierra.rgb * 0.8, 0.4);  // los bordes de la grieta, levantados
		}
	}
	if (color.a < 0.01) {
		discard;
	}
	ALBEDO = pow(color.rgb, vec3(2.2));
	ALPHA = color.a * alfa;
}
