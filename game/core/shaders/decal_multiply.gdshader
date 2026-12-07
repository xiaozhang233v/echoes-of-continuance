shader_type canvas_item;
render_mode blend_mul, unshaded;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	COLOR = vec4(mix(vec3(1.0), tex.rgb, tex.a), 1.0);
}
