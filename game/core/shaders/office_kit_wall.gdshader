shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Sample the opaque wall-panel area of the very same corridor kit bitmap.
// Excluding the surrounding lamp, pilaster and plinth avoids baking fixtures
// onto the office walls. Texture coordinates stay continuous across meshes.
uniform sampler2D wall_kit : filter_nearest, repeat_disable;
uniform vec2 panel_origin = vec2(111.0, 167.0);
uniform vec2 panel_size = vec2(82.0, 49.0);
uniform float pixels_per_metre = 65.0;
uniform vec2 grid_phase = vec2(0.0);
varying vec3 building_point;
varying vec3 building_normal;

vec3 srgb_to_linear(vec3 color) {
	return mix(color / 12.92, pow((color + vec3(0.055)) / 1.055, vec3(2.4)), step(vec3(0.04045), color));
}

void vertex() {
	building_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	building_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = abs(building_normal);
	vec2 plane = vec2(building_point.x, -building_point.y);
	if (n.x > 0.6) { plane = vec2(building_point.z, -building_point.y); }
	if (n.y > 0.6) { plane = building_point.xz; }
	vec2 texel = mod(floor(plane * pixels_per_metre + grid_phase), panel_size);
	vec2 uv = (panel_origin + texel + vec2(0.5)) / vec2(textureSize(wall_kit, 0));
	vec3 art = texture(wall_kit, uv).rgb;
	// Match EnvironmentSurface's contrast before the 3D lighting response.
	art = clamp((art - vec3(0.32)) * 1.16 + vec3(0.34), vec3(0.0), vec3(1.0));
	// Compatibility shades in sRGB; converting twice blackened the worn kit.
	ALBEDO = OUTPUT_IS_SRGB ? art : srgb_to_linear(art);
	ROUGHNESS = 0.94;
	METALLIC = 0.04;
}
