shader_type canvas_item;

uniform vec4 bg_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float threshold : hint_range(0.0, 0.6) = 0.16;
uniform float smoothness : hint_range(0.0, 0.2) = 0.05;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float dist = distance(tex.rgb, bg_color.rgb);
	float alpha_mask = smoothstep(threshold, threshold + smoothness, dist);
	COLOR = vec4(tex.rgb, tex.a * alpha_mask);
}
