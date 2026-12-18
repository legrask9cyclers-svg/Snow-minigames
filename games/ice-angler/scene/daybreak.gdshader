shader_type sky;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.1031, .1099, .0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void sky() {
	vec3 ray = normalize(EYEDIR);
	vec3 sun = normalize(vec3(-.60,.103,-1.0));
	float r = length(ray-sun);
	float h = max(ray.y,0.0);
	vec3 blue = mix(vec3(.91,.76,.72),vec3(.21,.36,.74),smoothstep(.02,.34,h));
	vec3 peach = mix(vec3(1.0,.75,.40),vec3(.99,.44,.27),smoothstep(.01,.27,h));
	vec3 sky_tint = mix(blue,peach,.96*exp(-2.85*r));
	vec2 uv = ray.xy/(.08+abs(ray.z));
	uv.y += .10*uv.x;
	uv *= vec2(7.0,31.0);
	float f = noise2(uv)*.55+noise2(uv*2.08)*.26+noise2(uv*4.3)*.13+noise2(uv*8.1)*.06;
	float cl = smoothstep(.45,.68,f);
	vec3 cloud = mix(vec3(1.0,.65,.46),vec3(.59,.51,.69),smoothstep(.53,.76,f)*smoothstep(.08,.26,r));
	sky_tint = mix(sky_tint,cloud,cl*.72);
	sky_tint += vec3(1.0,.52,.19)*(.39*exp(-9.0*r)+.65*exp(-36.0*r));
	COLOR = mix(sky_tint,vec3(1.8,1.45,1.1),1.0-smoothstep(.012,.014,r));
}
