shader_type canvas_item;
render_mode blend_add, unshaded;

// Shader de pruebas del laboratorio. Edita este fichero y guarda (Ctrl+S):
// el panel «En vivo» lo recarga solo, sin reiniciar el juego.
//
// p va de -1 a 1 con el origen en el centro del quad, así que r = 1 toca el
// borde. Todo lo demás son capas que se suman, como en impact_flash.
//
// Ideas para probar:
//  - Cambia `tint` y observa cómo el modo aditivo suma luz al fondo.
//  - Sube `lobes` a 12, baja `spin` a 0 o ponlo negativo.
//  - Añade una segunda onda:
//      float ring2 = exp(-pow((r - radius - 0.18) / 0.05, 2.0));
//    y súmala a `energy`.

uniform vec4 tint : source_color = vec4(0.35, 0.85, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float lobes : hint_range(1.0, 16.0) = 6.0;
uniform float spin : hint_range(-4.0, 4.0) = 1.2;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);

	// Pétalos que giran con TIME: cos crea los lóbulos, |·| los duplica y el
	// 0.5 lo compensa; elevarlo a 6 los afila hasta parecer rayos.
	float angle = atan(p.y, p.x) + TIME * spin;
	float petals = pow(abs(cos(angle * lobes * 0.5)), 6.0);

	// Anillo que se abre con el slider `progress` del panel.
	float radius = mix(0.2, 0.9, progress);
	float ring = exp(-pow((r - radius) / 0.09, 2.0));

	// Núcleo y halo: el centro nunca queda vacío.
	float core = exp(-r * r * 28.0);
	float halo = exp(-r * 2.0) * 0.25;

	float energy = ring * petals * 1.4 + core + halo;
	COLOR = vec4(tint.rgb, clamp(energy, 0.0, 1.0));
}
