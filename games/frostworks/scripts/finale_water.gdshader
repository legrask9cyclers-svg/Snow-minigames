shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	float ripple=sin(p.x*.9+p.z*.63+sin(p.z*1.7+TIME*.7))+.6*cos(p.z*1.5-p.x*.81+TIME*.92)+.27*sin(p.x*3.3+p.z*2.2-TIME*1.5);
	ALBEDO=vec3(.045,.19,.27)+ripple*.017;
	EMISSION=vec3(.023,.08,.11)*(.8+.12*ripple);
	ROUGHNESS=.28;
}
