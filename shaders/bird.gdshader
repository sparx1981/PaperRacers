// Birds of folded paper, many to a batch. Wings hinge at the shoulder and again at the wrist, and close along the body.
// UV2.y marks a wing. INSTANCE_CUSTOM: x its own number, y how hard it beats (0 glides), z how far the wings are closed.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://shaders/weather.gdshaderinc"

uniform float rate = 11.0;
uniform float hinge = 0.12;
uniform float wrist = 0.5;
uniform vec3 leak : source_color = vec3(0.627, 0.376, 0.172);
varying vec3 wp;

void vertex() {
	if (UV2.y > 0.5) {
		float s = sign(VERTEX.x);
		float x = max(abs(VERTEX.x) - hinge, 0.0);
		float t = TIME * rate + INSTANCE_CUSTOM.x * 50.0;
		float beat = INSTANCE_CUSTOM.y;
		float shut = INSTANCE_CUSTOM.z;
		float a = mix(0.10 + 0.03 * sin(t * 0.13), sin(t) * 0.72 + 0.14, beat);
		float b = mix(-0.06, sin(t - 1.0) * 0.62 - 0.10, beat);
		float inner = min(x, wrist);
		float outer = x - inner;
		vec2 open = vec2(cos(a), sin(a)) * inner + vec2(cos(a + b), sin(a + b)) * outer;
		float back = VERTEX.z - x * (0.10 + 0.10 * sin(t) * beat);
		vec2 folded = vec2(0.035 - x * 0.06, 0.03 - x * 0.05 + (VERTEX.y - 0.04) * 0.3);      // laid along the flank, tips meeting over the tail
		vec2 p = mix(open, folded, shut);
		VERTEX = vec3(s * (hinge + p.x), VERTEX.y + p.y, mix(back, VERTEX.z * 0.75 - x * 0.62, shut));
		float turn = mix(a + step(wrist, x) * b, 1.1, shut);
		NORMAL = normalize(vec3(-s * sin(turn) * NORMAL.y + NORMAL.x, cos(turn) * NORMAL.y, NORMAL.z));
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 ink = pow(max(COLOR.rgb, vec3(0.0)), vec3(0.58));
	ALBEDO = ink * (1.0 - 0.17 * ink * ink);   // as paper.gdshader
	ROUGHNESS = 1.0;
	if (w_night > 0.001) {
		EMISSION = ALBEDO * night_light(wp) * w_night;
	}
}

void light() {
	float front = clamp((dot(NORMAL, LIGHT) + 0.45) / 1.45, 0.0, 1.0);
	DIFFUSE_LIGHT += front * LIGHT_COLOR * mix(leak, vec3(1.0), ATTENUATION) / PI;
}
