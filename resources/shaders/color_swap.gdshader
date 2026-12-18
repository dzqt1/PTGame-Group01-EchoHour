shader_type canvas_item;

uniform vec4 target_color : source_color = vec4(0.2, 0.55, 1.0, 1.0);
uniform bool enabled = false;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (enabled && tex.a > 0.01) {
		// Phát hiện vùng ruột màu xanh dương / xanh lơ (kênh B nổi trội hơn R)
		if (tex.b > tex.r + 0.08 && tex.b >= tex.g * 0.95) {
			float brightness = max(tex.b, 0.001);
			COLOR = vec4(target_color.rgb * brightness, tex.a);
		} else {
			COLOR = tex;
		}
	} else {
		COLOR = tex;
	}
}
