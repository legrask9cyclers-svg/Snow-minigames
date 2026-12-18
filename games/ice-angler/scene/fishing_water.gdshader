shader_type spatial;
render_mode unshaded;
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

void fragment() {
	float r = length(point);
	float wave = sin(point.x*57.0 + cos(point.y*45.0 + TIME*.48)*1.6 + TIME*.72);
	float ripple = sin(point.y*98.0 - TIME*.65 + wave*1.3);
	vec3 pool = mix(vec3(.045,.21,.25),vec3(.012,.075,.105),smoothstep(.04,.237,r));
	float light = pow(max(0.,wave*ripple),5.)*.025;
	float meniscus = smoothstep(.215,.231,r) * (.036 + .016*ripple);
	ALBEDO = pool + vec3(.47,.88,.95)*(light+meniscus);
}
