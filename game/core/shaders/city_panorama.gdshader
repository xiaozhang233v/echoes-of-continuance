shader_type canvas_item;
#include "res://core/shaders/city_lights.gdshaderinc"
render_mode unshaded;
uniform bool memory = false;
varying vec4 item_color;
void vertex() { item_color = COLOR; }
void fragment() {
	// Mirrored wrapping avoids a hard seam between the panorama's ends.
	vec2 uv = vec2(1.0 - abs(mod(UV.x, 2.0) - 1.0), clamp(UV.y, 0.001, 0.999));
	// Native two-pixel clusters match the room's intentional pixel density.
	vec2 size = vec2(textureSize(TEXTURE, 0));
	// Both generated conditions use one canonical world width (the edit is
	// two pixels wider), so switching layers cannot shift city landmarks.
	vec2 canonical_uv = UV * size / vec2(1942.0, 809.0);
	uv = vec2(1.0 - abs(mod(canonical_uv.x, 2.0) - 1.0), clamp(canonical_uv.y, 0.001, 0.999));
	uv = (floor(uv * size / 2.0) * 2.0 + 0.5) / size;
	vec4 city = texture(TEXTURE, uv);
	vec2 px=1.0/size;
	vec3 dark=min(min(texture(TEXTURE,uv+vec2(5.0,0.0)*px).rgb,texture(TEXTURE,uv-vec2(5.0,0.0)*px).rgb),min(texture(TEXTURE,uv+vec2(0.0,5.0)*px).rgb,texture(TEXTURE,uv-vec2(0.0,5.0)*px).rgb));
	city=unlit_city(city,dark,uv,memory);
	float luma = dot(city.rgb, vec3(0.2126, 0.7152, 0.0722));
	city.rgb = mix(vec3(luma), city.rgb, memory ? 0.72 : 0.58);
	city.rgb = city.rgb * (memory ? vec3(0.83, 0.88, 0.90) : vec3(0.63, 0.71, 0.78));
	COLOR = city * item_color;
}
