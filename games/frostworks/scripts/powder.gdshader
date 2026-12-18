shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec4 tint: source_color = vec4(0.84,0.90,0.94,1.0);
uniform float sphere = 0.0;
varying vec3 local_point;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1) * 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),f.x),f.y),f.z);
}

void vertex() {
	local_point = VERTEX;
	if (sphere > 0.5) {
		// Broad irregularities mimic packed snow. Smaller grains preserve the
		// hand-rolled contour instead of turning every sculpture into a perfect sphere.
		float packed = (noise3(VERTEX*2.9)-.5)*.12;
		float lumps = (noise3(VERTEX*7.3)-.5)*.075;
		float grains = (noise3(VERTEX*19.0)-.5)*.018;
		float contact = 1.-smoothstep(.87,1.,abs(NORMAL.y));
		VERTEX += NORMAL*(packed+lumps+grains)*mix(.20,1.,contact);
	}
}

void fragment() {
	float powder = noise3(local_point*33.0);
	float drift = noise3(local_point*2.2);
	float granular = noise3(local_point*120.0);
	if (sphere>.5) {
		float crust = noise3(local_point*8.0);
		ALBEDO = tint.rgb*(.74+.09*drift+.11*crust+.10*powder);
		// A faint granular normal perturbation keeps bright rounded surfaces readable.
		vec3 pebble = vec3(noise3(local_point*70.+vec3(7,0,0))-.5,noise3(local_point*70.+vec3(0,9,0))-.5,0.);
		NORMAL = normalize(NORMAL+pebble*.14);
	} else {
		ALBEDO = tint.rgb*(.88+.10*drift+.12*powder);
	}
	ROUGHNESS = 0.83 + 0.14 * granular;
	METALLIC = 0.0;
	SPECULAR = 0.25 + 0.12 * granular;
}
