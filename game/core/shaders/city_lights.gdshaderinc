// Remove luminous window marks from the ruined city's existing painting.
vec3 city_surround(vec4 a, vec4 b, vec4 c, vec4 d, vec4 centre) {
	float weight = a.a + b.a + c.a + d.a;
	// Transparent foreground pixels contain black RGB, not dark masonry.
	return weight > 0.001 ? (a.rgb * a.a + b.rgb * b.a + c.rgb * c.a + d.rgb * d.a) / weight : centre.rgb;
}

vec4 unlit_city(vec4 art, vec3 surround, vec2 uv, bool past) {
	if (past) { return art; }
	float lum=dot(art.rgb,vec3(0.2126,0.7152,0.0722));
	float local=dot(surround,vec3(0.2126,0.7152,0.0722));
	// Window light is warm or a small bright mark against darker glass.
	// A neutral concrete facade must not turn into a solid black silhouette.
	float contrast=smoothstep(0.025,0.10,lum-local);
	float warm=smoothstep(0.015,0.055,art.r-art.b)*smoothstep(0.23,0.38,lum)*contrast;
	float neutral=smoothstep(0.12,0.28,lum-local)*smoothstep(0.51,0.68,lum)*smoothstep(0.0,0.025,art.r-art.b);
	float mask=max(warm,neutral);
	float value=clamp(local*0.60,0.12,0.24);
	vec3 unlit=mix(vec3(value*0.88,value*0.96,value),art.rgb*0.28,0.25);
	art.rgb=mix(art.rgb,unlit,mask);
	return art;
}
