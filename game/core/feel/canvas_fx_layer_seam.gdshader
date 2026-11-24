// canvas_fx_layer_seam: layer-switch reveal. Engine session, 2026-10-27.
// Purpose: the previous layer (a snapshot) dissolves in pixel cells spreading
// from Elias; cells on the dissolving front glow near-white with a cyan rim
// (art bible seam colours). Lead 2026-10-27: "particles, gradually revealed",
// and no clean rings: a low-frequency noise field (made per switch by
// layer_seam.gd, which also places the motes on the same front) bends the
// front into irregular lobes, like frost spreading over the surfaces.
// Pipeline: Compatibility (GL 3.3), 2D overlay ColorRect, two texture reads.
// Budget: full-screen 1280x720 for ~0.65 s per switch; branch-free.
shader_type canvas_item;
render_mode unshaded;

group_uniforms snapshot;
uniform sampler2D previous : filter_nearest;
uniform vec2 canvas_size = vec2(1280.0, 720.0);

group_uniforms sweep;
// Screen point the reveal starts from (Elias), canvas px.
uniform vec2 centre = vec2(640.0, 360.0);
// Distance from the centre to the farthest corner, canvas px.
uniform float max_radius = 1500.0;
// 0 = nothing revealed, 1 = fully revealed.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
// Canvas px per dissolve cell: the pixel-art grain of the front.
uniform float cell_px = 3.0;
// Low-frequency noise field (0..1, linear filtered) bending the front.
uniform sampler2D field : filter_linear;
// Share of each cell's turn taken by the field, and by per-cell grain.
// Both 0 = a clean circle.
uniform float field_weight : hint_range(0.0, 1.0) = 0.3;
uniform float noise_weight : hint_range(0.0, 1.0) = 0.08;

group_uniforms glow;
// Width of the glowing front, in units of normalised turn.
uniform float glow_band = 0.03;
uniform vec4 core_color : source_color = vec4(0.847, 0.984, 1.0, 1.0);
uniform vec4 rim_color : source_color = vec4(0.247, 0.878, 0.961, 1.0);
uniform float glow_strength : hint_range(0.0, 1.0) = 1.0;
// 1 = reduced flash: a plain crossfade, no glowing front.
uniform float reduced : hint_range(0.0, 1.0) = 0.0;

// Hash constants of the classic sin-fract cell noise.
const vec2 HASH_DOT = vec2(127.1, 311.7);
const float HASH_SCALE = 43758.5453;

float hash(vec2 p) {
	return fract(sin(dot(p, HASH_DOT)) * HASH_SCALE);
}

void fragment() {
	vec4 old = texture(previous, UV);
	vec2 cell_id = floor(UV * canvas_size / cell_px);
	float d = clamp(distance(cell_id * cell_px, centre) / max_radius, 0.0, 1.0);
	// Each cell's turn: its distance, bent by the field, roughened by grain.
	float bend = texture(field, UV).r;
	float turn = d * (1.0 - field_weight - noise_weight) + bend * field_weight + hash(cell_id) * noise_weight;
	// The sweep runs slightly past 1 so the last cells (and their glow) finish.
	float t = progress * (1.0 + glow_band * 2.0);
	float left = turn - t;
	float kept = step(0.0, left);
	float on_front = kept * (1.0 - step(glow_band, left));
	float k = clamp(left / glow_band, 0.0, 1.0);
	vec3 glow = mix(core_color.rgb, rim_color.rgb, k);
	vec3 swept = mix(old.rgb, glow, on_front * glow_strength * (1.0 - k * 0.5));
	vec4 dissolve = vec4(swept, kept);
	vec4 crossfade = vec4(old.rgb, 1.0 - smoothstep(0.0, 1.0, progress));
	COLOR = mix(dissolve, crossfade, reduced);
}
