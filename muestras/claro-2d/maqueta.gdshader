shader_type canvas_item;
// Efecto maqueta en 2D: en la vista 3/4, arriba es «lejos» y abajo es «cerca».
// Se desenfocan las dos franjas y queda nítida la del personaje; arriba se acumula bruma cálida.
uniform sampler2D pantalla : hint_screen_texture, filter_linear_mipmap;
uniform float foco = 0.55;
uniform float ancho = 0.2;
uniform float fuerza = 1.8;
uniform vec4 bruma : source_color = vec4(1.0, 0.95, 0.84, 1.0);
uniform float bruma_arriba = 0.1;

void fragment() {
	float d = max(abs(SCREEN_UV.y - foco) - ancho, 0.0) / (1.0 - ancho);
	vec3 c = textureLod(pantalla, SCREEN_UV, smoothstep(0.0, 0.55, d) * fuerza).rgb;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), 0.14);  // baja un poco el verde chillón
	float h = (1.0 - smoothstep(0.0, 0.6, SCREEN_UV.y)) * bruma_arriba;
	COLOR = vec4(mix(c, bruma.rgb, h), 1.0);
}
