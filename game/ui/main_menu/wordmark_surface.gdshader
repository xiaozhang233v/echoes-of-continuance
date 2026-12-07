shader_type canvas_item;
render_mode unshaded;

float segment_distance(vec2 p, vec2 a, vec2 b) {
	vec2 line = b - a;
	float along = clamp(dot(p - a, line) / dot(line, line), 0.0, 1.0);
	return length(p - a - line * along);
}

float fracture(vec2 p, vec2 a, vec2 b, vec2 c, vec2 d) {
	return min(segment_distance(p, a, b),
		min(segment_distance(p, b, c), segment_distance(p, c, d)));
}

float chip(vec2 p, vec2 center, vec2 size, float lean) {
	vec2 q = (p - center) / size;
	return abs(q.x + q.y * lean) + abs(q.y);
}

float grain(vec2 p) {
	vec3 seed = fract(vec3(p.xyx) * 0.1031);
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.x + seed.y) * seed.z);
}

void fragment() {
	// Only the physical letter face is mapped into this UV strip.
	if (UV.x >= 2.0) {
		vec2 p = vec2((UV.x - 2.0) * 512.0, UV.y * 64.0);
		vec2 texel = floor(p);
		float small_grain = grain(texel);
		float scuff = grain(floor(p / vec2(7.0, 3.0)) + vec2(21.0, 9.0));
		float corrosion = smoothstep(0.43, 0.86, scuff) * smoothstep(27.0, 56.0, p.y);
		float split = fracture(p, vec2(96.0, -4.0), vec2(112.0, 13.0), vec2(108.0, 25.0), vec2(139.0, 60.0));
		split = min(split, fracture(p, vec2(312.0, -5.0), vec2(297.0, 18.0), vec2(301.0, 25.0), vec2(279.0, 58.0)));
		split = min(split, fracture(p, vec2(449.0, 56.0), vec2(465.0, 34.0), vec2(461.0, 24.0), vec2(483.0, -2.0)));
		float splinter = min(segment_distance(p, vec2(108.0, 25.0), vec2(124.0, 21.0)),
			segment_distance(p, vec2(297.0, 31.0), vec2(287.0, 20.0)));
		split = min(split, splinter + 0.48);
		float broken = chip(p, vec2(25.0, 0.2), vec2(9.0, 4.5), 0.62);
		broken = min(broken, chip(p, vec2(83.0, 49.5), vec2(6.8, 3.7), -0.40));
		broken = min(broken, chip(p, vec2(170.0, 54.0), vec2(6.0, 6.0), 0.48));
		broken = min(broken, chip(p, vec2(213.0, 37.0), vec2(5.0, 11.0), -0.53));
		broken = min(broken, chip(p, vec2(325.0, 0.0), vec2(10.0, 5.6), 0.62));
		broken = min(broken, chip(p, vec2(447.0, 50.0), vec2(7.5, 4.5), 0.41));
		broken = min(broken, chip(p, vec2(491.0, 54.0), vec2(10.0, 6.5), -0.60));
		float surface = min(split / mix(1.16, 2.05, scuff), broken);
		float abrasion = smoothstep(0.68, 0.94, small_grain) * (0.24 + 0.55 * corrosion);
		vec3 enamel = COLOR.rgb * mix(1.01, 0.83, smoothstep(4.0, 54.0, p.y));
		enamel = mix(enamel, vec3(0.38, 0.34, 0.28), abrasion);
		enamel = mix(enamel, vec3(0.27, 0.23, 0.21),
			(1.0 - smoothstep(1.0, 2.25, surface)) * 0.72);
		float exposed_trace = (1.0 - smoothstep(0.21, 0.72, abs(surface - 1.25)));
		exposed_trace *= step(0.46, scuff) * (1.0 - smoothstep(2.2, 4.8, split));
		enamel = mix(enamel, vec3(0.36, 0.81, 0.83), exposed_trace * 0.67);
		COLOR = vec4(enamel, COLOR.a * smoothstep(0.70, 1.02, surface));
	}
}
