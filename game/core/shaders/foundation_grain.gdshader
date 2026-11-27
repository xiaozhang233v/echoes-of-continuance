shader_type canvas_item;
varying vec2 world_pixel;
varying vec4 item_color;

void vertex() {
	world_pixel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	item_color = COLOR;
}

void fragment() {
	// Preserve the original painted cracks, chips, stains and aggregate.
	vec4 art = texture(TEXTURE, UV);
	vec2 p = floor(world_pixel / 32.0);
	float weather = sin(p.x * 0.31 + p.y * 0.47) * 0.012;
	COLOR = vec4(art.rgb * (1.0 + weather), art.a) * item_color;
}
