shader_type canvas_item;
// Shade only the existing opaque texels; never draw a collision-box outline.
uniform int form = 0; // cabinet / cylindrical pipe / loose cable bundle
varying vec4 item_color;
void vertex() { item_color = COLOR; }
void fragment() {
	vec4 original = texture(TEXTURE, UV);
	float light = 1.20 + (1.0 - UV.y) * 0.16 - UV.x * 0.10;
	if (form == 0) {
		// Broad front/top light and a recessed right face, not a bright rim.
		light -= smoothstep(0.74, 0.93, UV.x) * 0.24;
	} else if (form == 1) {
		float cylinder = exp(-pow((UV.x - 0.38) / 0.22, 2.0));
		light = 0.86 + cylinder * 0.50 + (1.0 - UV.y) * 0.08;
	} else {
		light = 1.10 + (1.0 - UV.x) * 0.19 - UV.y * 0.08;
	}
	// Existing material relief contributes softly inside the silhouette.
	vec2 step_uv = TEXTURE_PIXEL_SIZE * 2.0;
	vec3 upper_left = texture(TEXTURE, clamp(UV - step_uv, vec2(0.001), vec2(0.999))).rgb;
	vec3 lower_right = texture(TEXTURE, clamp(UV + step_uv, vec2(0.001), vec2(0.999))).rgb;
	float relief = dot(upper_left - lower_right, vec3(0.2126, 0.7152, 0.0722));
	vec3 color = clamp((original.rgb - vec3(0.28)) * 1.10 + vec3(0.29), vec3(0.0), vec3(1.0));
	color *= light + clamp(relief, -0.15, 0.15) * 0.16;
	// Restrained worn paint on the physical cabinet/duct face, not a border.
	// Background furniture never uses this material or these contact cues.
	if (form == 0 && UV.x > 0.74 && UV.x < 0.86 && UV.y > 0.42 && UV.y < 0.67) {
		float stripe = step(0.55,fract((UV.y-UV.x*0.5)*22.0));
		color = mix(color,vec3(0.48,0.42,0.28),stripe*0.28);
	}
	COLOR = vec4(color, original.a) * item_color;
}
