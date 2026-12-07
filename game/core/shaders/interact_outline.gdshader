shader_type canvas_item;
render_mode unshaded;

bool in_bounds(vec2 uv) {
	return all(greaterThanEqual(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0)));
}

void fragment() {
	// The overlay quad has an extra texel on each edge.
	vec2 uv = UV * (vec2(1.0) + 2.0 * TEXTURE_PIXEL_SIZE) - TEXTURE_PIXEL_SIZE;
	float around = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 neighbor = uv + vec2(float(x), float(y)) * TEXTURE_PIXEL_SIZE;
			if (in_bounds(neighbor)) {
				around = max(around, texture(TEXTURE, neighbor).a);
			}
		}
	}
	float center = in_bounds(uv) ? texture(TEXTURE, uv).a : 0.0;
	float outline = around - center;
	float pulse = 0.775 + 0.225 * sin(TIME * TAU * 1.2);
	COLOR = vec4(vec3(63.0, 224.0, 245.0) / 255.0, outline * pulse);
}
