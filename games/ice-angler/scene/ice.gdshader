// Northern Frontier Chapter 1 frozen lake, adapted for five local openings.
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec2 holes[5];
uniform sampler2D ice_detail : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 pos;
float hash(vec2 p) {
	uvec2 cell = uvec2(ivec2(floor(p)));
	uint h = cell.x * 1597334677u ^ cell.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + 1.0), f.x), f.y);
}

void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment() {
	vec2 wind = vec2(pos.x + 0.25 * pos.z, pos.z - 0.25 * pos.x);
	float broad = noise2(wind * 0.066);
	vec2 grain_uv = wind * 9.0;
	float grain = (noise2(grain_uv) - 0.5) * (1.0 - smoothstep(0.15, 0.85, length(fwidth(grain_uv))));
	vec2 eddy = vec2(broad, noise2(wind * 0.09 + 7.0)) * 3.3;
	float packed = noise2(wind * vec2(0.34, 0.92) + eddy);
	float relief;
	SPECULAR = 0.12;
	vec2 local = pos.xz - holes[0];
	for(int i=1;i<5;i++){
		vec2 candidate = pos.xz-holes[i];
		if(dot(candidate,candidate)<dot(local,local)) local=candidate;
	}
	float range_to_cut = length(local)-.24;
	if(range_to_cut<0.) discard;
	vec2 ice_uv = pos.xz / 29.0 + vec2(broad, noise2(wind * 0.04 + 17.0)) * 0.035;
		vec3 marks = texture(ice_detail, ice_uv).rgb;
		float rim = smoothstep(6.,18.,length(pos.xz));
	float frost = clamp(marks.g * (0.55 + 0.5*broad) + 0.60*rim, 0.0, 1.0);
		// A second, recessed fracture shifts with viewing angle underneath the clear ice.
		vec2 parallax = normalize(CAMERA_POSITION_WORLD - pos).xz * 0.0009;
		float trapped = texture(ice_detail, ice_uv + parallax).r;
		vec3 ice = mix(vec3(0.095,0.18,0.205), vec3(0.37,0.49,0.52), broad * 0.72 + 0.28*packed);
		ice = mix(ice, vec3(0.54,0.66,0.69), trapped * 0.4 + marks.b * 0.48);
		ice = mix(ice, vec3(0.72,0.80,0.80), marks.r * 0.75);
		ALBEDO = mix(ice, vec3(0.76,0.83,0.85), frost * 0.83);
		ROUGHNESS = mix(0.29,0.90,frost);
		SPECULAR = mix(0.34,0.12,frost);
		relief = 0.020 * frost + 0.001 * marks.r;
		// Keep the lake dry and frost-covered in the low dawn light.
	ALBEDO=mix(ALBEDO,vec3(.72,.79,.85),.46+.32*packed);
	ROUGHNESS=max(.84,ROUGHNESS);
	SPECULAR=.08;
	float nearby = 1.0 - smoothstep(.35,1.5,range_to_cut);
			if (nearby>0.) {
				// Frost blooms at the chipped edge. Only the drilled circle
				// opens onto water. The surrounding lake stays opaque.
				float crystal = noise2(local*123.)*.55 + noise2(local*376.)*.45;
				float veil = noise2(local*15.+crystal*.26);
				float powder = 1.0-smoothstep(.01,.11+veil*.16,range_to_cut);
				float fracture = texture(ice_detail,local*.69+vec2(.35,.67)).r;
				float white = clamp(.23*veil+.27*crystal+.39*powder+.4*fracture,0.,1.);
				vec3 close_ice = mix(vec3(.35,.46,.57),vec3(.79,.86,.92),white);
				ALBEDO = mix(ALBEDO,close_ice,nearby);
				EMISSION = close_ice*.19*nearby;
				ROUGHNESS = mix(ROUGHNESS,.68+.23*white,nearby);
				relief = mix(relief,crystal*.00042+veil*.0017+fracture*.0008,nearby);
			}
// Perturb the lit normal in camera space, also on unwrapped vertical rock.
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 tangent_x = cross(dpdy, NORMAL);
	vec3 tangent_y = cross(NORMAL, dpdx);
	float area = dot(dpdx, tangent_x);
	vec3 gradient = dFdx(relief) * tangent_x + dFdy(relief) * tangent_y;
	NORMAL = normalize(NORMAL - sign(area) * gradient / max(abs(area), 0.000001));
}
