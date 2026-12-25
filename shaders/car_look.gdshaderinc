// What bodywork.gdshader and fittings.gdshader have in common: the sky a car mirrors, and light with a glint in it.
uniform vec3 leak : source_color = vec3(0.627, 0.376, 0.172);
uniform float wrap = 0.3;
uniform vec3 sky : source_color = vec3(0.70, 0.80, 0.90);
uniform vec3 ground : source_color = vec3(0.45, 0.36, 0.27);
varying float coat;      // how brightly it glints
varying float tight;     // and how small the glint is

// The sky above, the ground below, and a bright line where they meet.
vec3 mirrored(vec3 way) {
	return mix(ground * 0.22, mix(vec3(1.0), sky, clamp(way.y * 1.7 + 0.15, 0.0, 1.0)), smoothstep(-0.20, 0.10, way.y));
}

vec3 printed(vec3 c) {
	vec3 ink = pow(max(c, vec3(0.0)), vec3(0.58));      // as paper.gdshader
	return ink * (1.0 - 0.17 * ink * ink);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float front = clamp((nl + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += front * LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? mix(leak, vec3(1.0), ATTENUATION) : vec3(ATTENUATION)) / PI;
	if (coat > 0.0 && nl > 0.0) {
		float glint = pow(max(dot(NORMAL, normalize(VIEW + LIGHT)), 0.0), tight);
		SPECULAR_LIGHT += coat * glint * nl * LIGHT_COLOR * ATTENUATION / PI;
	}
}
