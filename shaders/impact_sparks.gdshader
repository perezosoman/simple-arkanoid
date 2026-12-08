shader_type canvas_item;
render_mode blend_add, unshaded;

// Chispas procedurales: cada pixel calcula, para un punado de chispas, la
// distancia a su cabeza y a su estela. Sin particulas ni texturas.

uniform vec4 spark_color : source_color = vec4(1.0, 0.60, 0.15, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.97, 0.85, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;

uniform int spark_count : hint_range(1, 24) = 16;
// Apertura del abanico alrededor del eje +X (la normal de la colision).
uniform float spread : hint_range(0.0, 6.283) = 2.1;
uniform float travel : hint_range(0.0, 1.5) = 1.0;
uniform float gravity : hint_range(-1.0, 1.0) = 0.24;
uniform float tail : hint_range(0.0, 1.0) = 0.4;
uniform float thickness : hint_range(0.001, 0.1) = 0.02;
uniform float seed = 0.0;

float hash11(float n) {
	return fract(sin(n * 12.9898 + seed * 43.123) * 43758.5453);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float t = clamp(progress, 0.0, 1.0);
	float launch = 1.0 - pow(1.0 - t, 2.4);
	float fade = 1.0 - t;

	// Pequeno fogonazo central en el instante del impacto.
	float core = exp(-r * r * 45.0) * pow(fade, 4.0) * 2.4;

	float spark_energy = 0.0;
	vec3 spark_rgb = vec3(0.0);

	for (int i = 0; i < 24; i++) {
		if (i >= spark_count) {
			break;
		}
		float fi = float(i);
		float h1 = hash11(fi + 1.0);
		float h2 = hash11(fi * 3.17 + 11.0);
		float h3 = hash11(fi * 7.31 + 29.0);
		float h4 = hash11(fi * 1.93 + 53.0);

		// Cada chispa sale dentro del abanico y cae un poco por la gravedad.
		float angle = (h1 - 0.5) * spread;
		vec2 dir = vec2(cos(angle), sin(angle));
		vec2 normal_dir = vec2(-dir.y, dir.x);

		float speed = mix(0.55, 1.15, h2);
		float head_distance = launch * speed * travel;
		vec2 head = dir * head_distance;
		head.y += gravity * t * t * (0.4 + h3);

		// Distancia del pixel a la estela que queda detras de la cabeza.
		vec2 rel = p - head;
		float along = dot(rel, dir);
		float perpendicular = abs(dot(rel, normal_dir));
		float length_factor = tail * mix(0.6, 1.3, h3);
		float k = -along / max(length_factor, 0.001);
		// Solo detras de la cabeza y apagada al final de la estela.
		float behind = 1.0 - step(0.0, along);
		float width = thickness * mix(0.6, 1.1, h4) * (1.0 - 0.75 * clamp(k, 0.0, 1.0));

		float along_fade = exp(-max(k, 0.0) * 3.0) * behind;
		float line = exp(-pow(perpendicular / max(width, 0.001), 2.0));
		float glow = exp(-pow(perpendicular / max(width * 2.0, 0.001), 2.0)) * 0.22;
		float head_glow = exp(-dot(rel, rel) * 900.0);

		float brightness = mix(0.6, 1.3, h3) * pow(fade, 1.2);
		float spark = ((line + glow) * along_fade + head_glow * 1.5) * brightness;

		spark_energy += spark;
		spark_rgb += mix(spark_color.rgb, core_color.rgb, h4 * 0.7) * spark;
	}

	float energy = core + spark_energy;
	vec3 rgb = (core_color.rgb * core + spark_rgb) / max(energy, 0.0001);
	COLOR = vec4(rgb, clamp(energy, 0.0, 1.0));
}
