shader_type canvas_item;
varying vec4 item_color;
void vertex() { item_color = COLOR; }
void fragment() {
	vec4 art = texture(TEXTURE,UV);
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 extent = vec2(textureSize(TEXTURE,0));
	art.rgb = clamp((art.rgb-vec3(0.32))*1.16+vec3(0.34),vec3(0.0),vec3(1.0));
	float wear=fract(sin(dot(floor(p),vec2(12.98,78.23)))*43758.54);
	float runoff=smoothstep(0.1,0.9,UV.y)*(sin(p.x*0.48)*0.5+0.5);
	art.rgb*=0.68-runoff*0.16-step(0.83,wear)*0.13;
	art.rgb=mix(art.rgb,vec3(0.23,0.19,0.15),runoff*0.13);
	if (p.x>7.0 && p.x<extent.x-7.0 && p.y>9.0 && p.y<extent.y-9.0) {
		float edge = min(p.x-7.0,extent.x-7.0-p.x);
		vec2 q=(p-vec2(7.0,9.0))/(extent-vec2(14.0,18.0));
		float inset=min(min(q.x,1.0-q.x),min(q.y,1.0-q.y));
		float grain=fract(sin(dot(floor(p),vec2(12.98,78.23)))*43758.54);
		vec3 metal=mix(vec3(0.20,0.24,0.25),vec3(0.10,0.14,0.16),smoothstep(0.0,0.3,inset));
		metal += (grain-0.5)*0.04;
		metal *= 0.88+0.12*step(0.18,fract((p.y+p.x*0.22)/7.0));
		art = vec4(metal,1.0);
	}
	COLOR = art * item_color;
}
