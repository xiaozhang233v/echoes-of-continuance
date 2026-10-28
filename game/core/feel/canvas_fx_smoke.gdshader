// canvas_fx_smoke: a Scout's smoke canister. Engine session, 2026-10-27.
// Purpose: billowing smoke in pixel cells instead of round discs (lead:
// effects must read real, not AI). Value-noise fBm inside a growing,
// rising envelope, cut into three density bands; a cell whose upper
// neighbour is thinner gets the lit top colour. Lit by the scene (no
// unshaded), so the cold Present grade and lamps tint it.
// Pipeline: Compatibility (GL 3.3), one ColorRect per cloud, no textures.
// Budget: about 220x160 px per cloud, two fBm calls per fragment; branch-free.
shader_type canvas_item;

group_uniforms cloud;
// Rect size in canvas px (the ColorRect's size).
uniform vec2 size_px = vec2(216.0, 162.0);
// Canvas px per smoke cell: the pixel-art grain.
uniform float cell_px = 2.0;
// Seconds since the canister burst, and the cloud's total life.
uniform float age = 0.0;
uniform float life = 3.0;
// Per-cloud offset into the noise field.
uniform float seed = 0.0;
// Upward drift of the whole cloud, canvas px per second.
uniform float rise = 6.0;
// Seconds the cloud takes to burst to full size.
uniform float burst_seconds = 0.4;

group_uniforms look;
uniform vec4 shade_color : source_color = vec4(0.30, 0.32, 0.34, 1.0);
uniform vec4 mid_color : source_color = vec4(0.45, 0.47, 0.49, 1.0);
uniform vec4 top_color : source_color = vec4(0.62, 0.64, 0.65, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.9;

// Hash constants of the classic sin-fract value noise.
const vec2 HASH_DOT = vec2(127.1, 311.7);
const float HASH_SCALE = 43758.5453;
// Height of the envelope's centre in the rect, as a share of its height.
const float CENTRE_Y = 0.62;
// Distance above a cell (share of the rect height) used for the lit top.
const float TOP_PROBE = 0.035;
// Envelope: horizontal/vertical squash, radius at full size (share of the
// rect height) and the share of that radius at the burst's first frame.
const vec2 ENVELOPE_SQUASH = vec2(0.8, 1.15);
const float ENVELOPE_RADIUS = 0.42;
const float BURST_START = 0.55;
// fBm: noise cells per rect height, how hard it churns the envelope, and
// its drift (sideways, upward) per second.
const float CHURN_SCALE = 4.2;
const float CHURN_AMOUNT = 1.1;
const vec2 CHURN_DRIFT = vec2(0.12, 0.3);
// Seconds over which the cloud thins out at the end, and how much it thins.
const float THIN_SECONDS = 1.0;
const float THIN_AMOUNT = 0.8;
// Density thresholds of the three bands, their alpha steps, and how much
// thinner the cell above must be to count as a lit top.
const vec3 BANDS = vec3(0.05, 0.25, 0.45);
const vec3 BAND_ALPHA = vec3(0.45, 0.25, 0.15);
const float TOP_EDGE = 0.12;
// fBm octave step: frequency gain and offset between octaves.
const float OCTAVE_GAIN = 2.03;
const vec2 OCTAVE_SHIFT = vec2(1.7, 9.2);

float hash(vec2 p) {
	return fract(sin(dot(p, HASH_DOT)) * HASH_SCALE);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += value_noise(p) * amp;
		p = p * OCTAVE_GAIN + OCTAVE_SHIFT;
		amp *= 0.5;
	}
	return sum;
}

// Density of the cloud at p (units of the rect height).
float density(vec2 p) {
	float grow = clamp(age / burst_seconds, 0.0, 1.0);
	vec2 centre = vec2(0.5 * size_px.x / size_px.y, CENTRE_Y - age * rise / size_px.y);
	vec2 q = (p - centre) * ENVELOPE_SQUASH;
	float envelope = 1.0 - length(q) / (ENVELOPE_RADIUS * mix(BURST_START, 1.0, grow));
	float churn = fbm(p * CHURN_SCALE + vec2(seed, seed * 0.7) + CHURN_DRIFT * age);
	float thinning = 1.0 - clamp((life - age) / THIN_SECONDS, 0.0, 1.0);
	// Noise centred on 0 so it erodes and extends the edge equally.
	return envelope + (churn - 0.5) * CHURN_AMOUNT - thinning * THIN_AMOUNT;
}

void fragment() {
	vec2 cell = floor(UV * size_px / cell_px) * cell_px;
	vec2 p = cell / size_px.y;
	float here = density(p);
	float above = density(p - vec2(0.0, TOP_PROBE));
	vec3 bands = step(BANDS, vec3(here));
	float lit_top = bands.x * step(above + TOP_EDGE, here);
	vec3 color = mix(shade_color.rgb, mid_color.rgb, bands.y);
	// Dense cores lean halfway to the top colour; lit tops take it fully.
	color = mix(color, top_color.rgb, max(bands.z * 0.5, lit_top));
	float alpha = opacity * dot(BAND_ALPHA, bands);
	COLOR = vec4(color, alpha);
}
