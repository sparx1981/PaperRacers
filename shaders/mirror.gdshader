// A car mirrored in a wet road. Every point is turned over in the road's plane and then slid along the line of sight on to the road
// itself, so the picture lies where the mirror image would be seen, and the car and the barriers still hide it. See shine.gd.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_front, shadows_disabled, skip_vertex_transform;
#include "res://shaders/weather.gdshaderinc"

uniform vec4 plane = vec4(0.0, 1.0, 0.0, 0.0);     // the road: which way is up from it, and how high it lies
uniform vec3 sky : source_color = vec3(0.4, 0.5, 0.6);
uniform float strength = 0.0;
varying float high;
varying vec3 wp;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	high = max(dot(plane.xyz, w) - plane.w, 0.0);
	w.xz += vec2(sin(w.x * 3.0 + w.y * 9.0 + TIME * 3.1), sin(w.z * 3.0 + w.y * 8.0 + TIME * 2.6)) * 0.035 * high;
	vec3 under = w - 2.0 * high * plane.xyz;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 line = under - eye;
	float t = clamp((plane.w - dot(plane.xyz, eye)) / min(dot(plane.xyz, line), -0.001), 0.0, 1.0);
	wp = eye + line * t;
	vec3 lifted = mix(wp, eye, 0.0011 + 0.0012 * t);
	VERTEX = (VIEW_MATRIX * vec4(lifted, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(plane.xyz, 0.0)).xyz;
}

void fragment() {
	float low = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float pool = texture(w_lamps, w_uv(wp)).a;
	vec3 c = pow(COLOR.rgb, vec3(0.62)) * (0.62 - 0.30 * w_night) + sky * 0.10;
	ALBEDO = c;
	ALPHA = strength * exp(-high * 0.42) * (0.46 + 0.50 * low) * (0.70 + 0.75 * smoothstep(0.25, 0.6, pool));
}
