shader_type canvas_item;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.1) {
		discard;
	}
	COLOR = vec4(0.3, 0.5, 1.0, 0.55);
}
