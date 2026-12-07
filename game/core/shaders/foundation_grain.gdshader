shader_type canvas_item;
#include "res://core/shaders/fractured_floor.gdshaderinc"
varying vec2 world_pixel;
varying vec4 item_color;
uniform float road_y = -1000000.0;
uniform bool memory = false;
uniform bool painted_strip = false;

void vertex() {
	world_pixel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	item_color = COLOR;
}

void fragment() {
	// Preserve the original painted cracks, chips, stains and aggregate.
	vec4 art = texture(TEXTURE, UV);
	bool on_road = world_pixel.y >= road_y-22.0 && world_pixel.y < road_y+4.0;
	if (on_road) {
		// Restrained compressed grain reads as a horizontal worn surface;
		// suppress the source wall panel's bold mortar and bright rim.
		float depth_axis=(road_y+4.0-world_pixel.y)/26.0;
		vec2 grain_pixel=floor(vec2(world_pixel.x-depth_axis*18.0,(world_pixel.y-road_y)*3.0)/2.0);
		float grit=fract(sin(dot(grain_pixel,vec2(12.9898,78.233)))*43758.5453);
		float fleck=step(0.94,grit)*0.07-step(grit,0.08)*0.035;
		// Concrete in the intact facility / aggregate-rich dark paving in the
		// ruins. Wall-panel joints do not become miniature upright kerbs.
		art.rgb = vec3(memory ? 0.57 : 0.40)+(grit-0.5)*0.10+fleck+clamp(art.rgb-vec3(0.5),vec3(-0.2),vec3(0.2))*0.12;
		// Damage is expressed by missing geometry and fissures. Never paint a
		// brighter rectangular shoulder over the existing road material.
	}
	vec2 p = floor(world_pixel / 32.0);
	float weather = painted_strip && !on_road ? 0.0 : sin(p.x * 0.31 + p.y * 0.47) * 0.012;
	COLOR = vec4(art.rgb * (1.0 + weather), art.a) * item_color;
	if ((edge_left_x > -999999.0 || edge_right_x < 999999.0) && world_pixel.y >= surface_y + 4.0) {
		float edge_depth = min(world_pixel.x - edge_left_x - fractured_floor_inset(world_pixel, true),
			edge_right_x - fractured_floor_inset(world_pixel, false) - world_pixel.x);
		// Narrow occlusion at the torn face, retaining the original palette.
		COLOR.rgb *= 1.0 - 0.16 * (1.0 - smoothstep(0.0, 10.0, edge_depth));
	}
	if (fractured_floor_cut(world_pixel)) {
		COLOR.a = 0.0;
	}
}
