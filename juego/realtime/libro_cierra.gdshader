shader_type canvas_item;
// El libro desplegable se cierra y se abre al cambiar de sala (vista_3d._avanzar_pagina). La vista
// de la sala es el pliego abierto sobre la mesa, con el lomo de arriba abajo por el medio. Las dos
// hojas, con su grosor, se alzan de la mesa sobre el lomo hasta quedar de pie una contra otra, vistas
// por una cámara inclinada como la del juego: lo que sube se ve más arriba en pantalla (`alzado`).
// Cada píxel mira a lo largo de su rayo y se queda con lo más cercano: la cara con la sala, la tapa,
// el canto de las hojas o el corte del libro por su extremo de abajo.
// Con `angulo` 0 se ve la sala tal cual, para que el relevo con la vista no se note.
uniform sampler2D sala : filter_linear;  // la sala vista por una cámara gemela, sin HUD
uniform vec2 tam = vec2(1152.0, 768.0);  // tamaño del lienzo (px)
uniform float angulo = 0.0;  // 0 abierto, PI / 2 cerrado
uniform float alzado = 0.87;  // px que sube en pantalla cada px de altura: 1 / tan(inclinación)
uniform float grosor = 26.0;  // de cada hoja con su tapa (px)
uniform float tapa = 5.0;  // grosor de la tapa (px)
uniform vec4 mesa : source_color = vec4(0.157, 0.094, 0.125, 1.0);
uniform vec4 papel : source_color = vec4(0.851, 0.796, 0.690, 1.0);
uniform vec4 cubierta : source_color = vec4(0.420, 0.161, 0.145, 1.0);

// Recorta el tramo de alturas U para que a·U + b quede dentro de [0, tope].
vec2 cortar(vec2 tramo, float a, float b, float tope) {
	if (abs(a) < 1e-4) {
		return (b >= 0.0 && b <= tope) ? tramo : vec2(1e9, -1e9);
	}
	float u0 = -b / a;
	float u1 = (tope - b) / a;
	return vec2(max(tramo.x, min(u0, u1)), min(tramo.y, max(u0, u1)));
}

void fragment() {
	vec2 p = UV * tam;
	float largo = tam.x * 0.5;
	float x = p.x - largo;  // desde el lomo
	float s = sin(angulo);
	float c = cos(angulo);
	float cerca = (tam.y - p.y) / alzado;  // más alto que esto queda delante del extremo de abajo
	float mejor = -1e9;  // la altura del punto visto: cuanto más alto, más cerca de la cámara
	vec4 color = mesa;
	for (int lado = -1; lado <= 1; lado += 2) {
		float l = float(lado);
		vec2 e = vec2(l * c, s);  // del lomo al filo de la hoja (x, altura)
		vec2 n = vec2(-l * s, c);  // hacia la cara con la sala
		// La recta vertical x de este corte atraviesa la hoja: 0 <= h <= largo, 0 <= t <= grosor,
		// con h a lo largo de la hoja y t hacia dentro desde la cara.
		vec2 tramo = cortar(vec2(-1e9, 1e9), e.y, x * e.x, largo);
		tramo = cortar(tramo, -n.y, -x * n.x, grosor);
		float u = min(tramo.y, cerca);
		float hondo_y = p.y + alzado * u;  // dónde cae, de arriba abajo en la hoja
		if (tramo.x > tramo.y || u < tramo.x || hondo_y < 0.0 || u <= mejor) {
			continue;
		}
		mejor = u;
		float h = x * e.x + u * e.y;
		float t = -(x * n.x + u * n.y);
		float rayas = step(0.5, fract(t * 0.5));  // las hojas apiladas
		if (u < tramo.y) {  // el corte del extremo de abajo
			color = vec4((t > grosor - tapa ? cubierta.rgb : papel.rgb * (0.78 + 0.1 * rayas)), 1.0);
		} else if (t < 0.5) {  // la cara, con la sala
			vec3 cara = texture(sala, vec2(largo + l * h, hondo_y) / tam).rgb;
			color = vec4(cara * (1.0 - 0.35 * s), 1.0);
		} else if (h > largo - 0.5) {  // el canto de las hojas, por arriba
			color = vec4(t > grosor - tapa ? cubierta.rgb : papel.rgb * (0.92 + 0.08 * rayas), 1.0);
		} else {  // la tapa por fuera
			color = vec4(cubierta.rgb * (0.7 + 0.3 * s), 1.0);
		}
	}
	COLOR = color;
}
