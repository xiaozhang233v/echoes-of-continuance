// Remove luminous window marks from the ruined city's existing painting.
vec4 unlit_city(vec4 art, vec3 dark, vec2 uv, bool past) {
	if (past) { return art; }
	float lum=dot(art.rgb,vec3(0.2126,0.7152,0.0722));
	float local=dot(dark,vec3(0.2126,0.7152,0.0722));
	// Emitted window color is warm/neutral; blue daylight and masonry stay
	// untouched. A continuous mask avoids punching noise into facade detail.
	float warm=smoothstep(-0.005,0.045,art.r-art.b)*smoothstep(0.23,0.38,lum);
	float neutral=smoothstep(0.51,0.68,lum)*smoothstep(-0.025,0.01,art.r-art.b)*smoothstep(0.17,0.22,uv.y);
	float mask=max(warm,neutral);
	float value=min(local*0.75,0.13);
	art.rgb=mix(art.rgb,vec3(value*0.88,value*0.96,value),mask);
	return art;
}
