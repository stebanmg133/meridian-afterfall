shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float sepia_amount : hint_range(0.0, 1.0, 0.01) = 0.48;
uniform float ink_contrast : hint_range(0.0, 1.0, 0.01) = 0.22;
uniform float grain_amount : hint_range(0.0, 0.12, 0.001) = 0.025;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec3 source = texture(screen_texture, SCREEN_UV).rgb;
	float luminance = dot(source, vec3(0.299, 0.587, 0.114));
	vec3 sepia = vec3(luminance * 1.08, luminance * 0.99, luminance * 0.82);
	vec3 ink_ramp = floor(sepia * 5.0 + 0.15) / 5.0;
	vec3 painted = mix(sepia, ink_ramp, ink_contrast);
	float vignette = 1.0 - smoothstep(0.30, 0.78, length(SCREEN_UV - vec2(0.5)));
	float grain = hash12(FRAGCOORD.xy + vec2(TIME * 19.0, TIME * 37.0)) - 0.5;
	float scratches = step(0.997, hash12(vec2(floor(SCREEN_UV.x * 120.0), floor(SCREEN_UV.y * 860.0 + TIME * 0.6)))) * 0.12;
	vec3 result = mix(source, painted, sepia_amount);
	result *= 0.72 + vignette * 0.28;
	result += vec3(grain * grain_amount + scratches);
	COLOR = vec4(result, 1.0);
}
