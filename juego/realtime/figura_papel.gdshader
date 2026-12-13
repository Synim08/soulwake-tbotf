shader_type spatial;
render_mode cull_disabled;
// Figuras del teatro de papel (D35): el sprite con un contorno de tinta y el margen de cartulina
// que deja la tijera alrededor. Sprite3D no pasa su textura a un material propio, así que vista_3d.gd la
// asigna en «textura» cada vez que cambia (cuadro de animación o textura de un SubViewport).
uniform sampler2D textura : source_color, filter_nearest;
uniform vec4 papel : source_color = vec4(0.851, 0.796, 0.690, 1.0);  // hueso
uniform float margen = 2.6;  // en píxeles de la textura
uniform vec4 tinte = vec4(1.0);
uniform float negativo = 0.0;  // el destello al recibir un golpe: la figura en negativo, papel dentro y tinta fuera
uniform vec4 tinta : source_color = vec4(0.165, 0.110, 0.133, 1.0);  // sepia hacia ciruela

uniform float ira = 0.0;  // la ira del Berserker: el filo pasa de brasa a fuego y la figura se enciende
uniform vec4 brasa : source_color = vec4(0.62, 0.07, 0.06, 1.0);
uniform vec4 fuego : source_color = vec4(1.0, 0.36, 0.10, 1.0);

void fragment() {
	vec3 ardor = mix(brasa.rgb, fuego.rgb, ira);
	vec2 px = margen / vec2(textureSize(textura, 0));
	vec4 t = texture(textura, UV);
	if (t.a > 0.5) {
		// contorno de tinta: el último píxel del dibujo junto al papel
		vec2 uno = 2.0 / vec2(textureSize(textura, 0));  // dos píxeles: uno solo no se ve desde la cámara
		float borde = min(min(texture(textura, UV + vec2(uno.x, 0.0)).a, texture(textura, UV - vec2(uno.x, 0.0)).a),
			min(texture(textura, UV + vec2(0.0, uno.y)).a, texture(textura, UV - vec2(0.0, uno.y)).a));
		ALBEDO = borde < 0.5 ? tinta.rgb : mix(t.rgb * tinte.rgb, papel.rgb * 1.1, negativo);
		EMISSION = (t.rgb * 0.45 + 0.08) * ardor * ira * ira * (1.0 - negativo);
	} else {
		float cerca = 0.0;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			cerca = max(cerca, texture(textura, UV + vec2(cos(a), sin(a)) * px).a);
		}
		if (cerca < 0.5) {
			discard;
		}
		float prende = smoothstep(0.0, 0.25, ira) * (1.0 - negativo);
		ALBEDO = mix(mix(papel.rgb, tinta.rgb, negativo), ardor, prende);
		EMISSION = ardor * prende * mix(0.3, 1.8, ira);
	}
	ROUGHNESS = 1.0;
}
