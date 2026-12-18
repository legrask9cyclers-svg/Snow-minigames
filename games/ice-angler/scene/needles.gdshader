shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 world;
varying vec3 normal_w;
void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	normal_w = normalize(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment() {
	vec3 ray = normalize(world-vec3(0.,2.,5.6));
	float backlight = exp(-8.*length(ray-normalize(vec3(-.59,.11,-1.))));
	float haze = smoothstep(25.,54.,-world.z);
	float snow = smoothstep(.42,.74,COLOR.b);
	float direct = smoothstep(.18,.86,dot(normal_w,normalize(vec3(-.88,.54,-.4))));
	vec3 pine = mix(vec3(.085,.125,.155),vec3(.18,.23,.30),COLOR.g);
	vec3 blue = mix(vec3(.30,.37,.51),vec3(.63,.72,.85),clamp((COLOR.b-.36)*1.54,0.,1.));
	vec3 base = mix(pine,blue,snow);
	base = mix(base,vec3(.99,.81,.69),direct*(.08+.71*snow));
	base = mix(base,vec3(.37,.44,.61),haze*.61);
	ALBEDO = base+vec3(.98,.41,.11)*backlight*(.68+direct*.6);
}
