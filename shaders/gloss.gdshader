// Varnish on the cars' card: the sky, the skyline and the clouds sliding over it, and the sun flashing off a fold as it turns.
// Laid over a car as a second coat, so paper.gdshader stays as small as it is. See scripts/world/shine.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform sampler2D around : filter_linear_mipmap, repeat_disable;     // looking up, zenith in the middle: r sky, g what stands round it, b lamps
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec3 sky : source_color = vec3(0.6, 0.8, 0.9);
uniform vec3 rim : source_color = vec3(0.4, 0.3, 0.2);
uniform vec3 sun_way = vec3(0.4, 0.77, 0.5);
uniform vec3 sun_ink : source_color = vec3(1.0, 0.9, 0.75);
uniform float sun_k = 1.0;
uniform float lamps = 0.0;
uniform float wet = 0.0;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float square_on = clamp(dot(n, VIEW), 0.0, 1.0);
	vec3 r = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz);
	vec3 map = texture(around, r.xz / (1.0 + max(r.y, 0.0)) * 0.5 + 0.5).rgb;
	float cloud = smoothstep(0.42, 0.62, texture(clouds, r.xz * 0.16 + wp.xz * 0.021).a);
	vec3 seen = (sky * map.r * (0.55 + 0.75 * cloud) + rim * map.g * 0.28) * smoothstep(-0.30, 0.10, r.y);
	seen += vec3(1.0, 0.80, 0.50) * texture(around, r.xz / (1.0 + max(r.y, 0.0)) * 0.5 + 0.5 + wp.xz * 0.003).b * lamps;
	float edge = 0.20 + 0.08 * wet + (0.55 + 0.15 * wet) * pow(1.0 - square_on, 2.6);
	float toward = max(dot(r, sun_way), 0.0);
	float flash = (pow(toward, 70.0) * 1.2 + pow(toward, 12.0) * 0.26) * sun_k;
	float paint = smoothstep(0.010, 0.07, max(COLOR.r, max(COLOR.g, COLOR.b))) * step(0.5, COLOR.a);
	paint *= UV2.y > 0.45 ? 0.0 : UV2.y > 0.25 ? 1.0 : UV2.y > 0.15 ? 0.35 : 1.0;      // the detailed car: rubber and black trim shine less
	ALBEDO = (seen * edge + sun_ink * flash) * paint;
	ALPHA = edge * paint * 0.38;          // most of it is added, or white paint would go grey
}
