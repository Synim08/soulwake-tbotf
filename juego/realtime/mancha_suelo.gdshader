shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Manchas de tinta tumbadas en el suelo (D35), con contorno de ciruela; los cuerpos las tapan.
// forma 1: charco de agua que se seca encogiéndose. forma 3: corro de escarcha bajo un enemigo ralentizado.
uniform int forma = 1;
uniform float vida = 0.0;
uniform float semilla = 0.0;
uniform vec4 color : source_color = vec4(0.569, 0.847, 0.98, 1.0);
uniform vec4 ciruela : source_color = vec4(0.157, 0.094, 0.125, 1.0);

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	float a = atan(c.y, c.x);
	float dentro;  // > 0 dentro; el contorno es la franja junto al borde
	float grosor;
	if (forma == 3) {
		float aparece = smoothstep(0.0, 1.0, vida);
		float puntas = pow(abs(sin(a * 7.0 + semilla)), 5.0);
		float exterior = (0.6 + 0.3 * puntas) * aparece;
		dentro = min(exterior - r, r - 0.5 * aparece);
		grosor = 0.05;
	} else {
		float borde = (0.72 + 0.08 * sin(a * 5.0 + semilla) + 0.06 * sin(a * 3.0 + semilla * 2.0))
			* smoothstep(0.0, 0.1, vida) * (1.0 - smoothstep(0.35, 1.0, vida));
		dentro = borde - r;
		grosor = 0.07 * smoothstep(0.0, 0.1, vida);
	}
	if (dentro <= 0.0) {
		discard;
	}
	ALBEDO = dentro > grosor ? color.rgb : ciruela.rgb;
}
