// canvas_char_floor_reflection: faint reflection on a polished floor.
// Engine session, 2026-10-27. Memory layer only (environment kit readme:
// "a very faint reflection of Elias on the polished floor"). The sprite is
// flipped about the feet by its node; this fades it out within fade_px.
// Pipeline: Compatibility (GL 3.3), canvas_item; one texture read.
shader_type canvas_item;

group_uniforms reflection;
uniform float strength : hint_range(0.0, 1.0) = 0.18;
// Distance below the feet over which the reflection fades out, art px.
uniform float fade_px = 40.0;
group_uniforms frame;
// Strip frame height and pivot row (single-row strips: UV.y spans the frame).
uniform float frame_height = 135.0;
uniform float pivot_y = 133.0;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float from_feet = pivot_y - UV.y * frame_height;
	float fade = clamp(1.0 - from_feet / fade_px, 0.0, 1.0);
	COLOR = vec4(base.rgb, base.a * strength * fade) * COLOR;
}
