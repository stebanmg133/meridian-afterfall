shader_type spatial;
render_mode cull_front, unshaded, depth_draw_never;

uniform vec4 outline_color : source_color = vec4(0.045, 0.035, 0.028, 1.0);
uniform float outline_width : hint_range(0.005, 0.12, 0.001) = 0.027;

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
