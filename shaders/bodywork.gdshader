// The detailed car: lacquer, black trim, bare metal, lamp glass and rubber each catch the light in their own way, and the
// paint has worn along the folds. scripts/car/car_finish.gd gives every triangle its material and its distance to the folds.
// Kept apart from paper.gdshader, and as small.
shader_type spatial;
render_mode diffuse_lambert, cull_back;
#include "res://shaders/weather.gdshaderinc"
#include "res://shaders/car_look.gdshaderinc"

uniform sampler2D worn : hint_default_white, filter_linear_mipmap, repeat_enable;      // tools/reliefs.py
uniform vec3 glow_color : source_color = vec3(1.0, 0.77, 0.35);
uniform float wear = 1.0;
const vec3 GLASS_KEY = vec3(0.102, 0.159, 0.216);

varying vec3 op;
varying vec3 on;
varying vec3 wp;

void vertex() {
	op = VERTEX;
	on = NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = COLOR.rgb * 1.09;
	float lit = 1.0 - COLOR.a;
	float kind = floor(UV2.y * 10.0 + 0.5);
	float paint = kind == 1.0 ? 1.0 : 0.0;
	float metal = kind == 3.0 ? 1.0 : 0.0;
	float glass = kind == 4.0 ? 1.0 : 0.0;
	float rubber = kind == 5.0 ? 1.0 : 0.0;
	float dark = 1.0 - smoothstep(0.02, 0.09, dot(COLOR.rgb, vec3(0.3, 0.55, 0.15)));
	c = mix(c, sqrt(max(c, vec3(0.0))), 0.83 - 0.55 * rubber);
	float made = kind > 0.5 ? 1.0 - lit : 0.0;      // a torn edge has no history

	vec3 side = abs(on);
	bool top = side.y > max(side.x, side.z);
	vec2 uv = top ? op.xz : side.x > side.z ? op.zy : op.xy;
	vec4 t = texture(worn, uv * vec2(0.9, -0.9) + side.xz * 0.31);
	vec3 e = vec3(UV, UV2.x);
	vec3 folds = mix(e, vec3(9.0), step(e, vec3(-0.00001)));
	vec3 creases = mix(-e, vec3(9.0), step(vec3(-0.00001), e));
	float fold = min(min(folds.x, folds.y), folds.z);
	float crease = min(min(creases.x, creases.y), creases.z);

	// Paint rubbed off the folds and chipped by stones low down, to the pale card inside.
	float low = (1.0 - smoothstep(0.32, 0.72, op.y)) * (1.0 - rubber);
	float loose = t.r * 0.52 + (1.0 - smoothstep(0.002, 0.034, fold)) * 0.42 + low * 0.10;
	float near = 1.0 - 0.75 * smoothstep(0.008, 0.035, length(fwidth(op)));      // thinner than a pixel it would only flicker
	float bare = smoothstep(0.80, 0.86, loose) * paint * made * wear * near * (1.0 - 0.65 * dark);
	float lip = smoothstep(0.72, 0.80, loose) * paint * made * wear * near - bare;
	c *= 1.0 + (t.g - 0.5) * 0.07 * made * (1.0 - glass);
	c = mix(c, c * 0.72, max(lip, 0.0));
	c = mix(c, vec3(0.88, 0.82, 0.70) * (0.86 + 0.28 * t.g), bare * 0.85);

	// Road dirt: thrown up low down and at the back, run down the sides by the rain, and left lying in the creases.
	float film = low * (0.30 + 0.55 * t.b) * (0.65 + 0.35 * smoothstep(0.6, -2.0, op.z)) + (1.0 - smoothstep(0.0, 0.05, crease)) * 0.30;
	film = max(film, rubber * 0.16 * t.r) * made * wear * (1.0 - glass);
	c = mix(c, vec3(0.50, 0.41, 0.30), clamp(film, 0.0, 1.0) * 0.55);

	c *= 1.0 - 0.52 * metal - 0.10 * rubber;
	ALBEDO = printed(c);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float clean = made * (1.0 - film) * (1.0 - bare);
	coat = clean * (0.16 * paint + 0.75 * metal + 0.60 * glass + (kind == 2.0 ? 0.10 : 0.0));
	tight = kind == 2.0 ? 14.0 : 46.0;

	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 seen = mirrored((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz) * mix(1.0, 0.30, w_night);
	float mirror = paint * (0.03 + 0.20 * edge) + metal * (0.42 + 0.50 * edge) * (0.75 + 0.5 * t.g) + glass * (0.10 + 0.45 * edge) + (kind == 2.0 ? 0.08 * edge : 0.0);
	EMISSION = c * glow_color * lit * 0.35 + seen * mix(vec3(1.0), clamp(c * 2.0, 0.0, 1.0), metal * 0.6) * mirror * clean;
	if (w_night > 0.001) {
		EMISSION += ALBEDO * night_light(wp) * w_night;
	}
}
