shader_type canvas_item;
uniform bool ruined = false;
uniform float service_wear = 0.0;
uniform float terminal_housing_brightness = 1.0;
varying vec4 item_color;
void vertex() { item_color = COLOR; }
void fragment() {
	vec4 art = texture(TEXTURE,UV);
	vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
	art.rgb = clamp((art.rgb - vec3(0.32)) * 1.16 + vec3(0.34),vec3(0.0),vec3(1.0));
	float nick=step(0.80,fract(sin(dot(pixel,vec2(27.13,41.7)))*4311.8));
	art.rgb*=1.0-service_wear*(0.35+nick*0.2);
	if (ruined) {
		float grain = fract(sin(dot(pixel,vec2(12.9898,78.233))) * 43758.5453);
		float stain = smoothstep(0.30,0.82,sin(pixel.x*0.19+sin(pixel.y*0.035))*0.5+0.5);
		float runoff = stain * smoothstep(0.08,0.92,UV.y);
		art.rgb *= 0.91 - runoff * 0.25 - step(0.87,grain) * 0.12;
		art.rgb = mix(art.rgb,vec3(0.24,0.22,0.19),runoff*0.13);
	}
	// The ward's wall monitor keeps the lit display legible on the rear wall.
	if (terminal_housing_brightness < 1.0) {
		bool display = all(greaterThanEqual(pixel, vec2(24.0, 5.0))) && all(lessThan(pixel, vec2(46.0, 31.0)));
		if (!display) { art.rgb *= terminal_housing_brightness; }
	}
	// Wear never changes the shared structural silhouette or anchoring.
	COLOR = art * item_color;
}
