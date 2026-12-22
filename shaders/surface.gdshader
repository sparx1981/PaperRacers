// Road, run-off and ground with real-looking surfaces. The recipe and textures are Paper Rally's: a fine
// printed grain at two scales, a relief map for lit bumps and, on tarmac, a sheet of cracks, patches and
// oil stains. Lit like the card models, so the colours sit together.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;

uniform vec3 leak : source_color = vec3(0.627, 0.376, 0.172);
uniform float wrap = 0.3;
uniform sampler2D relief_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;   // RG normal, B cavity
uniform sampler2D grain_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;    // surf_road / surf_ground
uniform sampler2D decal_tex : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;    // R cracks, G patches, B oil, A scuffs
uniform vec4 grain_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform float grain = 0.6;
uniform float relief_k = 0.7;
uniform float relief_scale = 0.3;
uniform float wear = 0.0;       // 1 on tarmac
uniform float patchy = 0.0;     // grass: drifts of drier and greener colour

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = COLOR.rgb;
	vec2 p = wpos.xz;
	vec4 t1 = texture(grain_tex, p * relief_scale);
	vec4 t2 = texture(grain_tex, p * 0.083 + vec2(0.37, 0.61));
	vec4 broad = texture(grain_tex, p * 0.019 + vec2(0.11, 0.53));
	float d = (dot(t1, grain_channel) - 0.5) * 0.8 + (dot(t2, grain_channel) - 0.5) * 0.45 + (broad.a - 0.5) * 0.35;
	c *= 1.0 + d * grain;
	if (patchy > 0.0) {
		float dry = smoothstep(0.45, 0.72, texture(grain_tex, p * 0.012).r * 0.5 + broad.a * 0.5);
		c = mix(c, c * vec3(1.3, 1.08, 0.7), dry * patchy);
		c *= 1.0 - smoothstep(0.55, 0.8, texture(grain_tex, p * 0.047 + vec2(0.7, 0.2)).r) * 0.14 * patchy;
	}
	if (wear > 0.0) {
		vec4 dd = texture(decal_tex, p * 0.036);
		vec4 d2 = texture(decal_tex, p * 0.0113 + vec2(0.5, 0.25));
		c *= 1.0 - max(dd.r, d2.r * 0.8) * 0.5 * wear;
		float fill = smoothstep(0.75, 0.95, dd.g);
		float seal = smoothstep(0.2, 0.45, dd.g) * (1.0 - fill);
		c = mix(c, c * 0.86, fill * 0.85 * wear);
		c *= 1.0 - seal * 0.2 * wear;
		c = mix(c, c * vec3(0.5, 0.52, 0.58), max(dd.b, d2.b * 0.7) * 0.5 * wear);
	}
	vec4 rl = texture(relief_tex, p * relief_scale);
	float near = 1.0 - smoothstep(40.0, 110.0, length(wpos - (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz));
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wn = normalize(wn + vec3((rl.r - 0.5) * 2.0, 0.0, (rl.g - 0.5) * 2.0) * relief_k * near);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	c *= 1.0 + (rl.b - 0.5) * 0.9 * relief_k * near;
	ALBEDO = pow(max(c, vec3(0.0)), vec3(0.58));   // as paper.gdshader: this renderer shows colour darker than printed
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float front = clamp((nl + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += front * LIGHT_COLOR * mix(leak, vec3(1.0), ATTENUATION) / PI;
}
