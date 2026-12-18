shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D base_color : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D finish : filter_linear_mipmap_anisotropic;
uniform vec4 coat_color : source_color;
uniform vec4 hat_color : source_color;
uniform vec4 hair_color : source_color;
uniform vec4 eye_color : source_color;
uniform bool hat_piece = false;

float in_rect(vec2 point, vec4 bounds) {
	return step(bounds.x,point.x)*step(bounds.y,point.y)*step(point.x,bounds.z)*step(point.y,bounds.w);
}

vec3 recolor(vec3 source, vec3 target, float anchor) {
	float lightness = dot(source,vec3(.2126,.7152,.0722));
	return target*clamp(lightness/anchor,.36,1.55);
}

void fragment() {
	vec3 original = texture(base_color,UV).rgb;
	vec3 color = original;
	// The published atlas has teal fabric and a gold knit hat and bag trim.
	// Change their pigments while retaining the photographed weave and stitching.
	float coat_mask = smoothstep(.012,.045,original.g-original.r)*smoothstep(.012,.039,original.b-original.r);
	float gold_mask = smoothstep(.045,.16,original.g-original.b)*(1.-smoothstep(.09,.22,original.b))*smoothstep(.12,.27,original.r);
	color = mix(color,recolor(original,coat_color.rgb,.075),coat_mask);
	color = mix(color,recolor(original,hat_color.rgb,.34),gold_mask);
	// Restrict the hair change to the face islands so leather boots stay brown.
	float face_islands = max(in_rect(UV,vec4(.735,.180,.861,.318)), in_rect(UV,vec4(.595,.566,.751,.705)));
	float hair_mask = face_islands*smoothstep(.018,.095,original.r-original.b)*(1.-smoothstep(.12,.28,max(original.r,max(original.g,original.b))));
	color = mix(color,recolor(original,hair_color.rgb,.075),hair_mask);
	// The iris spaces are small islands in the central face map. Retain pupil and sclera.
	vec2 texel = UV*1024.;
	float eye_distance = min(length(texel-vec2(780.,255.)),length(texel-vec2(833.,254.)));
	float iris = (1.-smoothstep(3.,6.,eye_distance))*smoothstep(.012,.045,max(original.r,max(original.g,original.b)))*(1.-smoothstep(.19,.38,max(original.r,max(original.g,original.b))));
	color = mix(color,recolor(original,eye_color.rgb,.075),iris);
	if (hat_piece) {
		// The separately selectable hat may include a narrow fringe at the
		// hairline. Recolor the knitted fabric broadly while retaining that
		// fringe's dark hair and original knit shading.
		float brightness = max(original.r,max(original.g,original.b));
		float knit = smoothstep(.06,.15,(original.g-original.b)/(brightness+.015));
		knit *= smoothstep(.10,.20,brightness);
		color = mix(original,recolor(original,hat_color.rgb,.24),knit);
	}
	vec3 orm = texture(finish,UV).rgb;
	ALBEDO = color;
	NORMAL_MAP = texture(detail,UV).rgb;
	ROUGHNESS = clamp(orm.g,.5,1.);
	METALLIC = orm.b*.35;
}
