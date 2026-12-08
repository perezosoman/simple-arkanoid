shader_type canvas_item;
render_mode blend_add, unshaded;

// Destello radial que se expande y se apaga. Se dibuja en un quad centrado
// y su tamano en pantalla lo controla la escala del nodo que lo usa.

uniform vec4 flash_color : source_color = vec4(0.85, 0.92, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;

// Nucleo caliente: el punto brillante del impacto.
uniform float core_size : hint_range(0.0, 0.8) = 0.34;
uniform float core_strength : hint_range(0.0, 4.0) = 2.4;

// Aura ancha que da volumen alrededor del nucleo.
uniform float aura_strength : hint_range(0.0, 2.0) = 0.7;

// Onda expansiva: nace pequena y se abre hasta el borde del quad.
uniform float ring_start : hint_range(0.0, 1.5) = 0.06;
uniform float ring_end : hint_range(0.0, 1.5) = 0.85;
uniform float ring_width : hint_range(0.01, 0.6) = 0.24;
uniform float ring_strength : hint_range(0.0, 4.0) = 0.9;

// Estrella suave de "spikes" para dar caracter al destello.
uniform float spikes : hint_range(0.0, 4.0) = 0.4;
uniform float spike_lobes : hint_range(1.0, 12.0) = 4.0;
uniform float spike_length : hint_range(0.05, 1.5) = 0.4;
uniform float spike_sharpness : hint_range(1.0, 64.0) = 28.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float t = clamp(progress, 0.0, 1.0);
	float fade = 1.0 - t;
	float expand = 1.0 - pow(1.0 - t, 3.0);

	// Aura: halo ancho y suave alrededor del impacto.
	float aura_radius = mix(0.22, 0.65, expand);
	float aura = exp(-pow(r / max(aura_radius, 0.001), 2.0)) * pow(fade, 1.6) * aura_strength;

	// Nucleo: se encoge mientras se apaga.
	float core_radius = max(core_size * (1.0 - 0.45 * expand), 0.001);
	float core = exp(-pow(r / core_radius, 2.0)) * pow(fade, 1.6) * core_strength;

	// Onda expansiva con un halo mas ancho detras.
	float ring_radius = mix(ring_start, ring_end, expand);
	float band = (r - ring_radius) / max(ring_width * (0.7 + 0.6 * fade), 0.001);
	float ring = exp(-band * band) * pow(fade, 1.2) * ring_strength;
	float ring_glow = exp(-band * band * 0.12) * fade * fade * ring_strength * 0.3;

	// Estrella: pocos rayos, cortos y suaves.
	float angle = atan(p.y, p.x);
	float star_shape = pow(abs(cos(angle * spike_lobes * 0.5)), spike_sharpness);
	float star = star_shape
			* exp(-r / max(spike_length * (0.4 + 0.6 * expand), 0.001))
			* fade * fade * spikes;

	float energy = aura + core + ring + ring_glow + star;
	// Fundido en el borde del quad para que nunca se vea el rectangulo.
	energy *= 1.0 - smoothstep(0.88, 1.0, r);
	energy = clamp(energy, 0.0, 1.0);

	// El nucleo y el aura tienden a blanco para que el impacto "queme" mas.
	vec3 rgb = mix(flash_color.rgb, vec3(1.0), clamp(core * 0.7 + aura * 0.4, 0.0, 1.0));
	COLOR = vec4(rgb, energy);
}
