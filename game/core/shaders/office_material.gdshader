shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 paint : source_color = vec4(0.4,0.5,0.55,1.0);
uniform float metalness = 0.4;
uniform bool ruined = false;
uniform bool powered = false;
uniform int finish = 0; // brushed metal / upholstery / wall / floor / matte trim
varying vec3 local_point;
varying vec3 local_normal;
varying vec3 world_point;
float hash21(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise2(vec2 p) {
	vec2 cell=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(cell),hash21(cell+vec2(1,0)),f.x),mix(hash21(cell+vec2(0,1)),hash21(cell+vec2(1,1)),f.x),f.y);
}
void vertex() { local_point=VERTEX; local_normal=NORMAL; world_point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec3 n=abs(local_normal);
	vec2 p=n.z>0.6 ? local_point.xy : (n.y>0.6 ? local_point.xz : local_point.zy);
	if (finish==3) { p=world_point.xz; }
	float grain=hash21(floor(p*440.0));
	float cloud=noise2(p*5.0);
	float stain=noise2(p*2.5+vec2(17.1,42.8));
	float brush=sin(p.y*770.0+noise2(p*19.0)*3.0);
	float scratch=step(0.84,hash21(floor(p*16.0)))*step(0.92,fract(p.y*85.0+p.x*0.9));
	float detail=(grain-0.5)*0.11+(cloud-0.5)*0.22+brush*0.024;
	if (finish==1) {
		float weave=sin(p.x*580.0)*sin(p.y*580.0);
		detail=weave*0.065+(cloud-0.5)*0.20+(grain-0.5)*0.06;
	} else if (finish==2) {
		detail=(cloud-0.5)*0.18+(grain-0.5)*0.055;
	} else if (finish==3) {
		detail=(grain-0.5)*0.065+(cloud-0.5)*0.075;
	} else if (finish==4) {
		// Restrained grain and broad highlights for the room's structural trim.
		detail=(grain-0.5)*0.035+(cloud-0.5)*0.08;
	}
	vec3 color=paint.rgb*(1.0+detail);
	color=mix(color,vec3(0.31,0.27,0.21),scratch*(ruined?0.38:0.10));
	if(ruined) {
		float dirt=smoothstep(0.43,0.86,stain)*0.32;
		color*=0.80-dirt;
		color=mix(color,vec3(0.25,0.22,0.17),dirt*0.24);
	}
	ALBEDO=color;
	METALLIC=finish==1 || finish==3 ? 0.0 : metalness;
	ROUGHNESS=finish==1 || finish==3 || finish==4 ? 0.95 : clamp((ruined?0.84:0.56)+(cloud-0.5)*0.25,0.25,1.0);
	SPECULAR=finish==4 ? 0.16 : 0.5;
	if(powered) { EMISSION=paint.rgb*0.45; }
}
