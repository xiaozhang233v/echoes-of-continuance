shader_type canvas_item;
#include "res://core/shaders/city_lights.gdshaderinc"
#include "res://core/shaders/fractured_floor.gdshaderinc"

uniform float contrast = 1.16;
uniform bool hide_surface = false;
uniform float keep_top = 0.0;
uniform float recess_depth = 0.0;
uniform float recess_top = 0.0;
uniform int opening_count = 0;
uniform vec4 openings[8];
uniform bool memory = false;
uniform bool fill_holes = false;
uniform sampler2D distant_city : filter_nearest, repeat_disable;
uniform sampler2D near_city : filter_nearest, repeat_disable;
uniform vec2 camera_centre = vec2(640.0, 360.0);
varying vec4 item_color;
varying vec2 world_pixel;

void vertex() {
	item_color = COLOR;
	world_pixel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec4 city_sample(sampler2D image, vec2 pixel) {
	vec2 uv = pixel / vec2(1942.0, 809.0);
	uv = vec2(1.0 - abs(mod(uv.x, 2.0) - 1.0), clamp(uv.y, 0.001, 0.999));
	vec2 size = vec2(textureSize(image, 0));
	uv = (floor(uv * size / 2.0) * 2.0 + 0.5) / size;
	vec4 city = texture(image, uv);
	vec2 px=1.0/size;
	vec3 surround=city_surround(texture(image,uv+vec2(8.0,0.0)*px),texture(image,uv-vec2(8.0,0.0)*px),texture(image,uv+vec2(0.0,8.0)*px),texture(image,uv-vec2(0.0,8.0)*px),city);
	city=unlit_city(city,surround,uv,memory);
	float luma = dot(city.rgb, vec3(0.2126, 0.7152, 0.0722));
	city.rgb = mix(vec3(luma), city.rgb, memory ? 0.72 : 0.58);
	city.rgb *= memory ? vec3(0.83, 0.88, 0.90) : vec3(0.63, 0.71, 0.78);
	return city;
}

vec3 exterior(vec2 screen) {
	vec4 far = city_sample(distant_city, screen + vec2(camera_centre.x * 0.12, 208.0 + (camera_centre.y - 360.0) * 0.05));
	vec4 near = city_sample(near_city, screen + vec2(camera_centre.x * 0.28, -220.0 + (camera_centre.y - 360.0) * 0.12));
	near.rgb *= memory ? vec3(0.88, 0.92, 0.95) : vec3(0.72, 0.77, 0.81);
	vec3 color = mix(far.rgb, near.rgb, near.a);
	// Compensate the room's ambient only inside the aperture. This also
	// makes stacked-room windows independent of opaque backing panels.
	return color / (memory ? vec3(1.0) : vec3(0.50, 0.55, 0.61));
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	vec2 pixel = fract(UV) / TEXTURE_PIXEL_SIZE;
	vec2 screen = SCREEN_UV / SCREEN_PIXEL_SIZE;
	if (contrast != 1.0) {
		art.rgb = clamp((art.rgb - vec3(0.32)) * contrast + vec3(0.34), vec3(0.0), vec3(1.0));
	}
	if (recess_depth > 0.0) {
		// The same masonry sits behind the broken foreground slab. The
		// overhang shades its top; retain texture instead of a flat dark fill.
		float contact = mix(0.76, 1.0, smoothstep(0.0, 52.0, world_pixel.y - recess_top));
		float luma = dot(art.rgb, vec3(0.2126, 0.7152, 0.0722));
		vec3 recessed = mix(art.rgb, vec3(luma), 0.10) * 0.68 * contact;
		art.rgb = mix(art.rgb, recessed, recess_depth);
	}
	if (hide_surface && pixel.y >= keep_top) {
		art.a = 0.0;
	}
	if (hide_surface && keep_top > 0.0 && fractured_floor_paving_removed(world_pixel)) {
		// Remove the straight original pavement rim over the bare shoulder.
		art.a = 0.0;
	}
	if (fill_holes && art.a < 0.02 && pixel.x > 16.0 && pixel.y > 12.0 && pixel.x < 1.0 / TEXTURE_PIXEL_SIZE.x - 16.0 && pixel.y < 1.0 / TEXTURE_PIXEL_SIZE.y - 12.0) {
		art = vec4(exterior(screen), 1.0);
	}
	for (int i = 0; i < 8; i++) {
		if (i >= opening_count) { break; }
		vec4 pane = openings[i];
		vec2 p = pixel - pane.xy;
		if (p.x >= 0.0 && p.y >= 0.0 && p.x < pane.z && p.y < pane.w) {
			// The old painted interior is replaced by a real aperture. Recessed
			// jambs and restrained glass reflections remain in front of the city.
			float edge = min(min(p.x, pane.z - p.x), min(p.y, pane.w - p.y));
			float stripe = step(0.93, fract((p.x + p.y * 0.65) / 94.0));
			vec3 view = exterior(screen);
			art = vec4(mix(view, vec3(0.36, 0.48, 0.53), memory ? 0.055 : 0.08), 1.0);
			art.rgb = mix(art.rgb, vec3(0.56, 0.66, 0.70), stripe * (memory ? 0.09 : 0.035));
			if (edge < 2.0) {
				art = vec4(vec3(0.055, 0.073, 0.085), 0.94);
			} else if (p.y > pane.w - 4.0) {
				art = vec4(vec3(0.40, 0.45, 0.47), 0.7);
			}
		}
	}
	COLOR = art * item_color;
	if (fractured_floor_cut(world_pixel)) {
		COLOR.a = 0.0;
	}
}
