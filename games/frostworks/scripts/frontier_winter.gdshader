shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
varying float height;
void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	height = VERTEX.y;
}
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz);
	float grain = sin(world.x*7.0+world.z*4.0)*sin(world.y*13.0+world.z*5.0);
	float green = smoothstep(0.0,0.06,COLOR.g-COLOR.r);
	float authored_strength = smoothstep(0.025,0.16,max(COLOR.r,max(COLOR.g,COLOR.b)));
	vec3 fallback_foliage = vec3(0.16,0.27,0.19);
	vec3 authored = mix(fallback_foliage,COLOR.rgb,authored_strength);
	vec3 base = mix(authored,vec3(0.045,0.125,0.105)*(.45+COLOR.g*2.1),green);
	float cap = smoothstep(0.55,0.94,n.y+grain*0.15)*smoothstep(0.06,0.25,height);
	ALBEDO = mix(base*0.74,vec3(0.68,0.78,0.82),cap*0.9);
	ROUGHNESS = 0.94;
}
