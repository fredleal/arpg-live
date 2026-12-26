shader_type canvas_item;
// Shows what is drawn behind it in gray. Only test scenes use it (ADR 0042).

uniform sampler2D screen : hint_screen_texture, filter_nearest;

void fragment() {
	vec3 behind = texture(screen, SCREEN_UV).rgb;
	COLOR = vec4(vec3(dot(behind, vec3(0.299, 0.587, 0.114))), 1.0);
}
