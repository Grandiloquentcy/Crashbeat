shader_type canvas_item;

global uniform vec2 player_pos;
uniform float radius : hint_range(0.0, 1024.0) = 200.0;
uniform float softness : hint_range(0.0, 512.0) = 64.0;
uniform float min_alpha : hint_range(0.0, 1.0) = 0.25;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float d = distance(world_pos, player_pos);
	float t = smoothstep(radius - softness, radius, d);
	float a = mix(min_alpha, 1.0, t);
	COLOR = vec4(tex.rgb, tex.a * a);
}
