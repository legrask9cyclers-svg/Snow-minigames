shader_type spatial;
render_mode cull_disabled;

uniform float opening = 0.0;
uniform float stress = 0.0;
varying vec2 point;

// The irregular opening shape is adapted from Northern Frontier's
// region/river_opening.gdshaderinc. The stress-to-opening timing is drawn
// from derby_river.gd's first_break camera and ice shard progression.
float river_edge(vec2 p,float radius){
	vec2 anisotropic=p*vec2(.88,1.1);
	float angle=atan(anisotropic.y,anisotropic.x);
	return length(anisotropic)-radius*(1.+.08*cos(5.*angle)+.064*sin(9.*angle));
}

void vertex(){
	point=VERTEX.xz;
}

void fragment(){
	if(opening>.015 && river_edge(point,opening)<0.0){discard;}
	float a=atan(point.y,point.x);
	float r=length(point);
	float line=abs(sin(a*5.0+r*.36+sin(r*5.0)*.12));
	float ring=abs(sin(r*5.4+sin(a*5.0)*.8));
	float crack=(1.0-smoothstep(.012,.075,line))*stress*smoothstep(.02,.6,r);
	crack=max(crack,(1.0-smoothstep(.008,.035,ring))*stress*.70*smoothstep(0.5,2.8,r));
	float crystal=sin(point.x*9.0+sin(point.y*4.0))*sin(point.y*11.0);
	ALBEDO=mix(vec3(.57,.79,.86)+crystal*.035,vec3(.045,.15,.20),crack);
	ROUGHNESS=.37 + .23*stress;
	SPECULAR=.48;
}
