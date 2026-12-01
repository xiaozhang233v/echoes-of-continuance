// Shared silhouette for paving, the retained slab rim and concrete below.
// Disabled sentinels leave intact floors and all other scenery unchanged.
uniform float edge_left_x = -1000000.0;
uniform float edge_right_x = 1000000.0;
uniform float surface_y = 0.0;
uniform vec4 edge_left_profile0 = vec4(18.0, 26.0, 14.0, 31.0);
uniform vec4 edge_left_profile1 = vec4(20.0, 12.0, 29.0, 17.0);
uniform vec4 edge_right_profile0 = vec4(18.0, 26.0, 14.0, 31.0);
uniform vec4 edge_right_profile1 = vec4(20.0, 12.0, 29.0, 17.0);
uniform float edge_left_setback = 72.0;
uniform float edge_right_setback = 72.0;

float fractured_floor_body_inset(float depth, bool left) {
	vec4 a = left ? edge_left_profile0 : edge_right_profile0;
	vec4 b = left ? edge_left_profile1 : edge_right_profile1;
	if (depth < 18.0) { return a.x; }
	if (depth < 34.0) { return mix(a.x, a.y, (depth - 18.0) / 16.0); }
	if (depth < 57.0) { return mix(a.y, a.z, (depth - 34.0) / 23.0); }
	if (depth < 82.0) { return mix(a.z, a.w, (depth - 57.0) / 25.0); }
	if (depth < 112.0) { return mix(a.w, b.x, (depth - 82.0) / 30.0); }
	if (depth < 150.0) { return mix(b.x, b.y, (depth - 112.0) / 38.0); }
	if (depth < 200.0) { return mix(b.y, b.z, (depth - 150.0) / 50.0); }
	return mix(b.z, b.w, clamp((depth - 200.0) / 60.0, 0.0, 1.0));
}

float fractured_floor_inset(vec2 pixel, bool left) {
	float notch = fractured_floor_body_inset(pixel.y - surface_y, left);
	if (pixel.y < surface_y + 4.0) {
		float back = surface_y + 4.0 - pixel.y;
		float seed = left ? edge_left_x : edge_right_x;
		float chip = fract(sin(floor(back / 5.0) * 13.73 + seed * 0.017) * 317.19);
		// One larger angular bite plus small chips, instead of equally sized
		// saw teeth. Each bank tears at a different place through the slab.
		float centre = 8.0 + fract(sin(seed * 0.047) * 289.13) * 12.0;
		float bite = max(0.0, 1.0 - abs(back - centre) / 7.0) * 13.0;
		notch += (chip * 3.0 + bite) * smoothstep(0.0, 5.0, back);
	}
	return notch;
}

// The original straight slab rim ends before the torn edge. This mask must
// not be used to recolour a broad shoulder into an unrelated material.
bool fractured_floor_paving_removed(vec2 pixel) {
	if (edge_left_x < -999999.0 && edge_right_x > 999999.0) {
		return false;
	}
	float row = floor((pixel.y - surface_y + 22.0) / 4.0);
	float left_tear = fract(sin(row * 9.37 + edge_left_x * 0.023) * 217.13) * 12.0;
	float right_tear = fract(sin(row * 11.91 + edge_right_x * 0.031) * 157.43) * 12.0;
	return pixel.x < edge_left_x + edge_left_profile0.x + edge_left_setback + left_tear
		|| pixel.x > edge_right_x - edge_right_profile0.x - edge_right_setback - right_tear;
}

bool fractured_floor_cut(vec2 pixel) {
	if (edge_left_x < -999999.0 && edge_right_x > 999999.0) {
		return false;
	}
	return pixel.x < edge_left_x + fractured_floor_inset(pixel, true)
		|| pixel.x > edge_right_x - fractured_floor_inset(pixel, false);
}
