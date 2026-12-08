shader_type spatial;
render_mode world_vertex_coords, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.72, 0.66, 0.53, 1.0);
uniform vec4 ink_color : source_color = vec4(0.12, 0.10, 0.085, 1.0);
uniform float stain_strength : hint_range(0.0, 0.8, 0.01) = 0.20;
uniform float grain_scale : hint_range(4.0, 96.0, 1.0) = 38.0;
uniform float paper_roughness : hint_range(0.3, 1.0, 0.01) = 0.96;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise21(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	local = local * local * (3.0 - 2.0 * local);
	float a = hash21(cell);
	float b = hash21(cell + vec2(1.0, 0.0));
	float c = hash21(cell + vec2(0.0, 1.0));
	float d = hash21(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, local.x), mix(c, d, local.x), local.y);
}

float paper_noise(vec3 position, vec3 surface_normal, float scale) {
	vec3 direction = abs(surface_normal);
	if (direction.x > direction.y && direction.x > direction.z) {
		return noise21(position.yz * scale);
	}
	if (direction.y > direction.z) {
		return noise21(position.xz * scale);
	}
	return noise21(position.xy * scale);
}

void fragment() {
	vec3 material_position = VERTEX;
	float cloudy = paper_noise(material_position, NORMAL, 0.48) * 0.62 + paper_noise(material_position, NORMAL, 1.36) * 0.25 + paper_noise(material_position, NORMAL, 4.36) * 0.13;
	float stain = smoothstep(0.57, 0.88, cloudy);
	float fleck = step(0.997, max(max(hash21(floor(material_position.yz * grain_scale)), hash21(floor(material_position.xz * grain_scale))), hash21(floor(material_position.xy * grain_scale))));
	float fiber = smoothstep(0.90, 0.99, paper_noise(material_position, NORMAL, grain_scale * 0.16)) * 0.06;
	float crosshatch = step(0.91, fract((material_position.x + material_position.z * 0.28) * grain_scale * 0.36)) * step(0.66, cloudy) * 0.10;
	vec3 pigment = mix(base_color.rgb, ink_color.rgb, stain * stain_strength + fleck * 0.34 + crosshatch);
	pigment += vec3(fiber * 0.34);
	ALBEDO = pigment;
	ROUGHNESS = clamp(paper_roughness + (paper_noise(material_position, NORMAL, 0.14) - 0.5) * 0.12, 0.52, 1.0);
	METALLIC = 0.0;
}
