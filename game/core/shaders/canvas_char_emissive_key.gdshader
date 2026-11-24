// canvas_char_emissive_key: emissive copy of a character sprite.
// Engine session, 2026-10-26. Keeps only pixels inside a hue / saturation /
// value key (Elias's cyan strips, enemy amber) and adds them on top of the
// lit body, unaffected by CanvasModulate and 2D lights (art bible section 4,
// cyan collision rule: engine-side emissive).
// Pipeline: Compatibility (GL 3.3), canvas_item; one texture read, no branches.
shader_type canvas_item;
render_mode unshaded, blend_add;

group_uniforms key;
// Hue window, 0..1 around the colour wheel.
uniform vec2 hue_range = vec2(0.47, 0.56);
uniform float min_saturation : hint_range(0.0, 1.0) = 0.45;
uniform float min_value : hint_range(0.0, 1.0) = 0.55;
group_uniforms output;
uniform float gain : hint_range(0.0, 2.0) = 1.0;

// Standard branch-free RGB -> HSV (Sam Hocevar).
const vec4 HSV_K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
const float HSV_EPSILON = 1.0e-10;

vec3 rgb2hsv(vec3 c) {
	vec4 p = mix(vec4(c.bg, HSV_K.wz), vec4(c.gb, HSV_K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + HSV_EPSILON)), d / (q.x + HSV_EPSILON), q.x);
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec3 hsv = rgb2hsv(base.rgb);
	float inside = step(hue_range.x, hsv.x) * step(hsv.x, hue_range.y)
		* step(min_saturation, hsv.y) * step(min_value, hsv.z) * step(0.5, base.a);
	COLOR = vec4(base.rgb * inside * gain, inside);
}
