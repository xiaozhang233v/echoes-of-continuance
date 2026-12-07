shader_type canvas_item;
#include "res://core/shaders/fractured_floor.gdshaderinc"

uniform bool ceiling = false;
uniform float top_y;
uniform float depth_offset_x;
uniform vec2 tex_origin;
uniform float source_rows;
uniform float front_light;
uniform float back_light;
uniform bool has_decal = false;
uniform sampler2D decal : source_color, filter_nearest, repeat_disable;
uniform float decal_x;

varying vec2 world_pixel;
varying vec4 item_color;

void vertex() {
	VERTEX.x += depth_offset_x * (ceiling ? UV.y : 1.0 - UV.y);
	world_pixel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	item_color = COLOR;
}

void fragment() {
	float row = clamp(floor(world_pixel.y - top_y), 0.0, source_rows - 1.0);
	float progress = row / (source_rows - 1.0);
	float depth = ceiling ? progress : 1.0 - progress;
	float world_x = world_pixel.x - depth_offset_x * depth;
	vec2 size = vec2(textureSize(TEXTURE, 0));
	float texture_row = ceiling ? floor(row * size.y / source_rows) : row;
	vec2 texel = vec2(floor(world_x - tex_origin.x), texture_row + tex_origin.y);
	vec4 art = texture(TEXTURE, (texel + 0.5) / size);
	if (has_decal) {
		vec2 decal_size = vec2(textureSize(decal, 0));
		vec2 uv = vec2((world_x - decal_x) / decal_size.x,
			0.5 + (0.5 - depth) * source_rows / decal_size.y);
		if (all(greaterThanEqual(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0)))) {
			vec4 stripe = texture(decal, uv);
			art.rgb = mix(art.rgb, stripe.rgb, stripe.a);
		}
	}
	float light = mix(front_light, back_light, depth);
	float rows_from_back = ceiling ? source_rows - 1.0 - row : row;
	light *= mix(0.59, 1.0, smoothstep(0.0, 3.0, rows_from_back));
	if (ceiling) {
		float seam = mod(world_x - tex_origin.x, 96.0);
		if (seam < 2.0) {
			light *= 0.35;
		} else if (seam < 3.0) {
			light *= 1.35;
		}
		if (row == 0.0) {
			light *= 1.5;
		}
	}
	COLOR = vec4(art.rgb * light, art.a) * item_color;
	if (!ceiling && fractured_floor_cut(world_pixel)) {
		COLOR.a = 0.0;
	}
}
