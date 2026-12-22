// Ice on the road and the frozen river: pale blue, cracked, with a cold shine that slides with the view.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;

uniform sampler2D decal_tex : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float cloud = texture(grain_tex, p * 0.045).a;
	float crack = max(texture(decal_tex, p * 0.05).r, texture(decal_tex, p * 0.021 + vec2(0.4)).r * 0.7);
	vec3 c = mix(vec3(0.27, 0.50, 0.66), vec3(0.50, 0.71, 0.82), smoothstep(0.35, 0.7, cloud));
	c = mix(c, vec3(0.92, 0.98, 1.0), crack * 0.8);
	c = mix(vec3(0.90, 0.96, 1.0), c, COLOR.r);     // white where it thins out at the rim
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float band = sin((p.x + p.y * 0.6) * 0.55 + (eye.x - eye.z) * 0.09);
	c += vec3(0.20, 0.22, 0.24) * smoothstep(0.80, 0.98, band) * COLOR.r;
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
