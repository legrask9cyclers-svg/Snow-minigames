shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
varying float opacity;

void vertex() {
	float t = fract(TIME*.115 + INSTANCE_CUSTOM.x);
	vec3 local = VERTEX*(.32+t*1.61);
	local.y += t*2.75;
	local.x += t*t*1.55 + sin(8.0*t+TIME*.65)*t*.19;
	VERTEX = local;
	opacity = smoothstep(.0,.2,t)*(1.0-smoothstep(.28,1.,t))*.34;
}

void fragment() {
	vec2 p = UV*2.0-1.0;
	float a = length(p);
	ALBEDO = vec3(.91,.86,.88);
	ALPHA = (1.0-smoothstep(.08,1.0,a))*opacity;
}
