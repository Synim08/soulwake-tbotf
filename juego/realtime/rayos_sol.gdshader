shader_type canvas_item;
// Rayos de sol en pantalla (prueba/postpro-diorama): un abanico que nace encima del cuadro, algo
// a la izquierda (lejos del panel de vida) y se apaga antes del centro, para no tapar nunca la zona de combate.
render_mode blend_add, unshaded;

uniform vec4 color : source_color = vec4(1.0, 0.85, 0.55, 1.0);
uniform float fuerza = 0.4;
uniform vec2 origen = vec2(0.3, -0.45);  // en UV de pantalla, fuera del cuadro
uniform float alcance = 1.15;  // distancia (en altos de pantalla) a la que ya no queda luz

void fragment() {
	float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 d = (SCREEN_UV - origen) * vec2(aspecto, 1.0);
	float ang = atan(d.y, d.x);
	// haces de anchos distintos que se abren y cierran despacio, sin sincronizarse
	float h = pow(sin(ang * 11.0 + TIME * 0.12) * 0.5 + 0.5, 4.0);
	h += 0.7 * pow(sin(ang * 17.0 - TIME * 0.09 + 1.7) * 0.5 + 0.5, 6.0);
	float lejos = length(d);
	float caida = 1.0 - smoothstep(0.5, alcance, lejos);
	COLOR = vec4(color.rgb, h * caida * caida * fuerza);
}
