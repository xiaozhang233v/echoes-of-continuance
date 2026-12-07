// canvas_char_flash: hit flash for character and enemy sprites.
// Engine session, 2026-10-26. Pushes every opaque pixel toward near-white
// (the art bible's white-hot hit frame; never red). Lit like the rest of the
// sprite, so a flash in a dark room reads as a highlight, not a hole.
// Pipeline: Compatibility (GL 3.3), canvas_item; one texture read.
shader_type canvas_item;

group_uniforms flash;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0, 0.98, 0.94);

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	COLOR = vec4(mix(base.rgb, flash_color, flash), base.a) * COLOR;
}
