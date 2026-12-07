shader_type canvas_item;
render_mode unshaded;

uniform bool animate_lights = true;
uniform sampler2D puddle_mask : filter_linear, repeat_disable;
uniform float ripple_clock = 0.0;
const int MAX_DROPS = 5;
uniform vec4 drop_shapes[MAX_DROPS];
uniform vec4 drop_times[MAX_DROPS];

// Coordinates follow the corridor illustration on the 1280 by 720 canvas.
const vec2 CANVAS = vec2(1280.0, 720.0);

float pool(vec2 uv, vec2 center, vec2 radius) {
	return 1.0 - smoothstep(0.16, 1.0, length((uv - center) / radius));
}

float noise_cell(float key) {
	return fract(sin(key * 73.321 + 19.117) * 43758.5453);
}

float power_dip(float elapsed, float hold, float recovery) {
	return smoothstep(0.0, 0.065, elapsed)
		* (1.0 - smoothstep(hold, hold + recovery, elapsed));
}

float lamp_dropout(float seconds) {
	float cycle = floor(seconds / 4.9);
	float onset = mix(0.65, 1.55, noise_cell(cycle + 14.0));
	float elapsed = mod(seconds, 4.9) - onset;
	float cut = power_dip(elapsed, 0.20, 0.24);
	float restrike = power_dip(elapsed - 0.52, 0.12, 0.19);
	return max(cut * 0.78, restrike * 0.43);
}

float rain(vec2 pixel, float spacing, float speed, float lean, float seed) {
	float slanted_x = pixel.x + pixel.y * lean;
	float column = floor(slanted_x / spacing) + seed;
	float speed_offset = mix(0.79, 1.18, noise_cell(column + 8.0));
	float fall = pixel.y - TIME * speed * speed_offset + noise_cell(column) * 389.0;
	float cell = floor(fall / 162.0);
	float center = mix(1.7, spacing - 1.7, noise_cell(column + cell * 17.0));
	float width = 1.0 - smoothstep(0.28, 1.12, abs(mod(slanted_x, spacing) - center));
	float length_px = mix(7.0, 22.0, noise_cell(column + cell * 13.0 + 15.0));
	float tail = mod(fall, 162.0);
	float shape = smoothstep(0.0, 2.6, tail) * (1.0 - smoothstep(2.9, length_px, tail));
	return width * shape * mix(0.35, 1.0, noise_cell(column + cell * 31.0));
}

float painted_ring_mask(vec2 uv, vec2 center, vec2 radius) {
	return 1.0 - smoothstep(0.65, 1.0, length((uv - center) / radius));
}

float painted_ripples(vec2 uv) {
	float ring = painted_ring_mask(uv, vec2(0.624, 0.845), vec2(0.027, 0.009));
	ring = max(ring, painted_ring_mask(uv, vec2(0.605, 0.876), vec2(0.017, 0.008)));
	ring = max(ring, painted_ring_mask(uv, vec2(0.588, 0.914), vec2(0.015, 0.008)));
	return max(ring, painted_ring_mask(uv, vec2(0.656, 0.856), vec2(0.010, 0.005)));
}

float drop_ring(vec2 uv, vec4 shape, float age) {
	vec2 local = (uv - shape.xy) / shape.zw;
	if (max(abs(local.x), abs(local.y)) > 1.26) {
		return 0.0;
	}
	float distance_from_drop = length(local);
	float radius = mix(0.04, 1.0, 1.0 - pow(1.0 - age, 1.4));
	vec2 gradient = abs(local) / (max(distance_from_drop, 0.001) * shape.zw * CANVAS);
	float pixel_width = max(gradient.x + gradient.y, 0.012);
	float edge = (distance_from_drop - radius) / pixel_width;
	float crest = 1.0 - smoothstep(0.32, 1.22, abs(edge));
	float trough = 1.0 - smoothstep(0.38, 1.27, abs(edge - 1.36));
	float fade = smoothstep(0.0, 0.085, age) * (1.0 - smoothstep(0.26, 1.0, age));
	float upper_edge = mix(0.73, 1.0, clamp(0.5 - local.y * 0.48, 0.0, 1.0));
	return (crest * upper_edge - trough * 0.53) * fade;
}

float falling_drop_ripples(vec2 uv, vec3 puddles) {
	float ripple = 0.0;
	for (int index = 0; index < MAX_DROPS; index++) {
		vec4 drop = drop_times[index];
		float elapsed = ripple_clock - drop.x;
		float wet = puddles[int(drop.z)];
		if (drop.y > 0.0 && elapsed >= 0.0 && elapsed < drop.y && wet > 0.0) {
			ripple += drop_ring(uv, drop_shapes[index], elapsed / drop.y) * wet * drop.w;
		}
	}
	return clamp(ripple, -1.0, 1.0);
}

void fragment() {
	vec2 uv = UV;
	vec3 puddles = texture(puddle_mask, uv).rgb;
	float wet = max(puddles.r, max(puddles.g, puddles.b));
	float warm_water = pool(uv, vec2(0.476, 0.876), vec2(0.157, 0.136));
	float cool_water = pool(uv, vec2(0.751, 0.766), vec2(0.137, 0.115));
	float water = max(warm_water, cool_water) * wet;
	vec2 waves = vec2(
		sin(uv.y * 505.0 + uv.x * 61.0 - TIME * 4.2) +
			0.39 * sin(uv.y * 1080.0 - uv.x * 97.0 + TIME * 5.7),
		sin(uv.x * 224.0 + uv.y * 380.0 - TIME * 3.5)
	);
	vec2 sample_uv = uv + waves * vec2(0.0018, 0.0006) * water;
	vec3 color = texture(TEXTURE, sample_uv).rgb;
	// Replace the illustration's fixed highlights with adjacent puddle color.
	float painted = painted_ripples(sample_uv);
	if (painted > 0.0) {
		color = mix(color, texture(TEXTURE, sample_uv - vec2(0.0, 0.013)).rgb, painted);
	}

	if (animate_lights) {
		float bulb = pool(uv, vec2(0.481, 0.237), vec2(0.026, 0.048));
		float wall = pool(uv, vec2(0.483, 0.283), vec2(0.141, 0.230));
		float spill = max(wall * 0.70, warm_water * 0.86);
		spill *= smoothstep(0.02, 0.24, color.r - color.b);
		float dimming = lamp_dropout(TIME) - 0.033 * sin(TIME * 1.65);
		color *= 1.0 - max(bulb, spill) * dimming;

		float cyan = pool(uv, vec2(0.749, 0.486), vec2(0.113, 0.291));
		cyan += cool_water * 0.64;
		cyan *= smoothstep(0.015, 0.23, color.b - color.r);
		color *= 1.0 + cyan * (0.084 * sin(TIME * 1.28 + 0.5));
	}

	// The roof and the wall shelter the left side. Rain opens up toward the street.
	vec2 pixel = floor(uv * CANVAS) + 0.5;
	float shelter = mix(0.942, 0.822, smoothstep(0.31, 0.69, uv.y));
	float opening = smoothstep(shelter, shelter + 0.063, uv.x);
	float outdoors = opening * smoothstep(0.008, 0.105, uv.y) * (1.0 - smoothstep(0.687, 0.806, uv.y));
	float streak = rain(pixel, 11.0, 290.0, 0.103, 21.0) * 0.104;
	streak += rain(pixel, 23.0, 494.0, 0.158, 93.0) * 0.198;
	color += vec3(0.54, 0.74, 0.86) * streak * outdoors;

	float ripple = wet > 0.0 ? falling_drop_ripples(uv, puddles) : 0.0;
	color *= 1.0 - max(0.0, -ripple) * 0.37;
	color += vec3(0.51, 0.73, 0.84) * max(0.0, ripple) * 0.40;
	COLOR = vec4(color, 1.0);
}
