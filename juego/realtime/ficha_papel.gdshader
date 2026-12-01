shader_type spatial;
render_mode unshaded, cull_disabled;
// Piezas pequeñas de papel recortado que miran a la cámara (D35): gotas de los escupitajos y
// fichas del botín. Contorno de tinta, margen de cartulina y un brillo de papel.
// Formas: 0 gota, 1 rombo.
uniform int forma = 0;
uniform vec4 color : source_color = vec4(0.47, 0.77, 0.58, 1.0);
uniform vec4 papel : source_color = vec4(0.851, 0.796, 0.690, 1.0);
uniform vec4 tinta : source_color = vec4(0.165, 0.110, 0.133, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float d = forma == 0 ? length(c) : abs(c.x) + abs(c.y);  // 1 en el borde de la figura
	if (d > 1.0) {
		discard;
	}
	vec3 col;
	if (d > 0.84) {
		col = papel.rgb;  // margen de cartulina
	} else if (d > 0.68) {
		col = tinta.rgb;  // contorno
	} else {
		col = color.rgb;
		if (length(c - vec2(-0.22, -0.25)) < 0.16) {
			col = mix(col, papel.rgb, 0.8);  // brillo
		}
	}
	ALBEDO = pow(col, vec3(2.2));
}
