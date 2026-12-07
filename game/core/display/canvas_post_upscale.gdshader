// canvas_post_upscale: final blit of the 1280x720 texel-1 canvas to the window.
// Engine session, 2026-10-26; lead picked sharp bilinear (mode 0).
// mode 0, sharp bilinear: nearest inside each texel, a one-screen-pixel blend
//   only where two texels meet, so every texel has the same width at x1.5.
//   Needs a LINEAR sampler (set on the container's texture_filter).
// mode 1, plain: the sampler's own filter (nearest or linear), for comparison.
// Pipeline: Compatibility (GL 3.3), SubViewportContainer material; one read.
shader_type canvas_item;

group_uniforms upscale;
// 0 = sharp bilinear, 1 = plain sampler filter.
uniform float mode : hint_range(0.0, 1.0) = 0.0;
// Screen pixels per canvas pixel.
uniform float scale = 1.0;

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 texel = UV * size;
	vec2 base = floor(texel);
	vec2 offset = fract(texel) - 0.5;
	// Interior half-width of a texel that stays flat (no blending).
	float inner = 0.5 - 0.5 / max(scale, 1.0);
	vec2 blend = (offset - clamp(offset, -inner, inner)) * max(scale, 1.0) + 0.5;
	vec2 sharp_uv = (base + blend) / size;
	COLOR = texture(TEXTURE, mix(sharp_uv, UV, mode));
}
