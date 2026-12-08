shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 ink_color : source_color = vec4(0.022, 0.016, 0.012, 1.0);
uniform float ripple_scale : hint_range(2.0, 24.0, 0.5) = 11.0;
uniform float ripple_speed : hint_range(0.1, 4.0, 0.1) = 1.15;

void vertex() {
	float broad_wave = sin(UV.x * ripple_scale + TIME * ripple_speed);
	float cross_wave = cos(UV.y * ripple_scale * 0.83 - TIME * ripple_speed * 0.72);
	VERTEX.y += (broad_wave * cross_wave) * 0.004;
}

void fragment() {
	float wave_a = sin(UV.x * ripple_scale + TIME * ripple_speed);
	float wave_b = cos(UV.y * ripple_scale * 0.83 - TIME * ripple_speed * 0.72);
	float sheen = clamp(0.5 + wave_a * wave_b * 0.5, 0.0, 1.0);
	float ring = smoothstep(0.78, 0.96, sin((UV.x * 1.2 + UV.y) * 18.0 - TIME * 1.9));
	ALBEDO = ink_color.rgb * (0.68 + sheen * 0.32) + vec3(0.018, 0.012, 0.007) * ring;
	METALLIC = 0.34;
	ROUGHNESS = 0.18 + sheen * 0.16;
	SPECULAR = 0.82;
	EMISSION = ink_color.rgb * (0.12 + ring * 0.08);
	NORMAL = normalize(vec3(cos(UV.x * ripple_scale + TIME * ripple_speed) * 0.13, 1.0, sin(UV.y * ripple_scale - TIME * ripple_speed) * 0.13));
}
