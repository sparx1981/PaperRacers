// The people in the stands and by the road: one hinged paper figure, drawn many times (see crowd.gd). They sit, turn to follow
// your car, get to their feet, clap, punch the air, wave flags, hold up cards and scarves, film it, and throw paper about.
// UV.x: which part it is. UV.y: left or right, -1 or 1. UV2: where on the part. COLOR: the shirt.
// INSTANCE_CUSTOM: a number for each person, print on the shirt, what they hold, 1 if they have a seat.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/weather.gdshaderinc"

uniform sampler2D cards : hint_default_white, filter_linear_mipmap;      // tools/crowd_cards.py: 4 by 2 things to hold up
global uniform vec4 car_push;        // xy: where the player is
global uniform vec4 crowd_mood;      // x: 0 watching to 1 on their feet, y: seconds since paper was thrown
varying vec3 wp;
varying vec3 base;
varying vec3 trim;
varying vec2 at;
varying flat vec4 what;              // part, print, tone, flash

vec2 turn(vec2 v, float a) {
	float s = sin(a);
	float c = cos(a);
	return vec2(c * v.x - s * v.y, s * v.x + c * v.y);
}

void vertex() {
	float who = INSTANCE_CUSTOM.x;
	float held = INSTANCE_CUSTOM.z;
	float part = floor(UV.x + 0.5);
	float side = UV.y;
	vec3 root = MODEL_MATRIX[3].xyz;
	float t = TIME + who * 40.0;
	vec2 to = car_push.xy - root.xz;
	float dist = length(to);
	float near = 1.0 - smoothstep(12.0, 44.0, dist);
	float wave = pow(max(0.0, sin(TIME * 1.5 - (root.x + root.z) * 0.06)), 9.0);
	float up = smoothstep(0.15, 0.85, max(max(crowd_mood.x, near * 0.9) * 1.7 - who * 0.8, wave * 1.3));      // the keenest first
	float sit = INSTANCE_CUSTOM.w * (1.0 - up);
	float beat = abs(sin(t * (2.6 + who * 1.8)));

	// Which way the car is, as the person sees it
	mat3 m = mat3(MODEL_MATRIX);
	vec3 seen = vec3(dot(m[0], vec3(to.x, 0.0, to.y)), 0.0, dot(m[2], vec3(to.x, 0.0, to.y)));
	float look = clamp(atan(seen.x, max(seen.z, 0.01)), -1.1, 1.1) * (1.0 - smoothstep(50.0, 80.0, dist));

	float sway = sin(TIME * 2.4 + root.x * 0.12) * 0.09 * up + 0.03 * sin(t * 1.1);
	float bow = 0.16 * sit - 0.05 * up * beat;
	vec3 hip = vec3(0.0, mix(0.80, 0.40, sit) + beat * beat * up * 0.17 * step(0.35, fract(who * 5.0)), mix(0.0, -0.08, sit));

	// Arms: how far forward and up, and how far out
	float way = floor(fract(who * 7.0) * 3.0);
	float fore = mix(0.12 + 0.05 * sin(t), 0.85, sit);
	float out_a = 0.10;
	float hold = held > 2.5 ? 2.15 : held > 1.5 ? mix(1.15, 2.95, max(up, 0.25)) : held > 0.5 ? 2.5 : 0.0;
	if (held > 1.5) {
		fore = held > 2.5 ? mix(1.5, hold, max(up, 0.5)) : hold;
		out_a = held > 2.5 ? -0.32 : 0.18 + 0.06 * sin(t * 3.0) * up;
	} else if (held > 0.5 && side > -0.5) {      // the raised arm, and with it (side 0) what is in the hand
		fore = 2.7;
		out_a = held > 1.1 ? 0.08 + 0.05 * sin(t) : 0.25 + (0.2 + 0.35 * up) * sin(t * (1.6 + 1.6 * up));
	} else if (way < 0.5) {      // clapping
		fore = mix(fore, 1.75, up);
		out_a = mix(out_a, -0.12 - 0.42 * abs(sin(t * 6.5)), up);
	} else if (way < 1.5) {      // both arms up
		fore = mix(fore, 2.95, up);
		out_a = mix(out_a, 0.30 + 0.28 * sin(t * 5.0), up);
	} else {                     // a fist in the air
		fore = mix(fore, side > 0.0 ? 2.6 + 0.5 * beat : 0.6, up);
		out_a = mix(out_a, 0.12, up);
	}

	vec3 v = VERTEX;
	vec3 n = NORMAL;
	base = COLOR.rgb;
	trim = vec3(0.90, 0.84, 0.72);
	at = UV2;
	float print = 0.0;
	float hand = 0.56;
	vec3 reach = vec3(0.0, -cos(fore), sin(fore));
	reach.xy = turn(reach.xy, out_a);
	vec3 skin = mix(vec3(0.24, 0.11, 0.06), vec3(0.95, 0.60, 0.38), pow(fract(who * 17.0), 0.55));
	bool cap = fract(who * 23.0) < 0.42;
	if (part < 0.5) {            // legs, folded at the hip when they sit
		v.y *= mix(1.0, 0.58, sit);
		v.yz = turn(v.yz, -1.45 * sit);
		n.yz = turn(n.yz, -1.45 * sit);
		v.x += side * 0.11;
		v += hip;
		float cloth = fract(who * 31.0);
		base = cloth < 0.40 ? vec3(0.10, 0.17, 0.33) : cloth < 0.62 ? vec3(0.42, 0.32, 0.20) : cloth < 0.82 ? vec3(0.16, 0.17, 0.21) : vec3(0.30, 0.31, 0.34);
		trim = vec3(0.10, 0.08, 0.07);
		print = 10.0;
	} else {
		if (part < 1.5) {        // the shirt
			print = INSTANCE_CUSTOM.y;
			trim = print > 4.5 ? vec3(0.03, 0.03, 0.05) : trim;
		} else if (part < 2.5 || part > 5.5) {      // head, and the peak of a cap
			v = part > 5.5 && !cap ? vec3(0.0) : v;
			v.xz = turn(v.xz, -look * 0.75);
			n.xz = turn(n.xz, -look * 0.75);
			v.y += 0.60;
			trim = cap ? mix(COLOR.rgb, vec3(0.90, 0.84, 0.72), step(0.75, fract(who * 41.0))) * 1.1
				: mix(mix(vec3(0.045, 0.030, 0.025), vec3(0.24, 0.09, 0.035), fract(who * 53.0)), vec3(0.62, 0.36, 0.12), step(0.78, fract(who * 53.0)));
			base = part > 5.5 ? trim : skin;
			print = part > 5.5 ? 0.0 : 11.0;
			if (UV.y > 1.5) {      // the eyes
				base = vec3(0.035, 0.025, 0.025);
				print = 0.0;
			}
		} else if (part < 3.5) { // arms, swung from the shoulder
			v.yz = turn(v.yz, -fore);
			n.yz = turn(n.yz, -fore);
			v.xy = turn(v.xy, out_a * side);
			n.xy = turn(n.xy, out_a * side);
			v += vec3(side * 0.29, 0.54, 0.0);
			trim = skin;
			print = fract(who * 11.0) < 0.5 ? 12.0 : 13.0;
		} else if (part < 4.5) { // whatever is in their hands
			vec3 mid = vec3(0.0, 0.54 + reach.y * hand, reach.z * hand);
			float u = UV2.x - 0.5;
			if (held > 2.5) {        // a phone
				v = mid + vec3(u * 0.13, 0.10 + 0.20 * (UV2.y - 0.5), 0.06);
				print = 20.0;
			} else if (held > 1.5) { // a card, or a scarf at full stretch
				float scarf = step(0.55, fract(who * 13.0));
				v = mid + vec3(u * mix(0.98, 1.0, scarf), mix(0.34, 0.05 - 0.10 * (1.0 - 4.0 * u * u), scarf) + (UV2.y - 0.5) * mix(0.62, 0.20, scarf), 0.05);
				v.z += 0.04 * sin(u * 9.0 + t * 5.0) * scarf;
				print = scarf > 0.5 ? 14.0 : 21.0 + floor(fract(who * 29.0) * 8.0);
			} else if (held > 0.5 && held < 1.1) { // a flag on a stick, rippling
				vec3 fist = vec3(0.29 + reach.x * hand, 0.54 + reach.y * hand, reach.z * hand);
				vec2 lean = vec2(sin(out_a), cos(out_a));
				float u2 = UV2.x;
				v = fist + vec3(lean * (0.62 + 0.52 * UV2.y), 0.0) + vec3(lean.y, -lean.x, 0.0) * u2 * 0.86;
				v.y -= 0.12 * u2 * u2;
				v.z += u2 * 0.16 * sin(u2 * 6.0 - TIME * 9.0 + who * 9.0);
				n = normalize(vec3(-0.9 * cos(u2 * 6.0 - TIME * 9.0 + who * 9.0), 0.3, 1.0));
				print = 15.0 + floor(fract(who * 29.0) * 3.0);
				trim = print > 16.5 ? vec3(0.02) : trim;
				base = print > 16.5 ? vec3(0.92) : base;
			} else {
				v = vec3(0.0);
			}
		} else if (part < 5.5 && UV.y < 0.5) {      // the stick
			vec3 fist = vec3(0.29 + reach.x * hand, 0.54 + reach.y * hand, reach.z * hand);
			v = held > 0.5 && held < 1.5 ? fist + vec3(turn(vec2(v.x, v.y), -out_a), 0.0) : vec3(0.0);
			base = vec3(0.52, 0.32, 0.16);
			if (held > 1.1 && held < 1.5) {      // a smoke canister: short and fat
				v = fist + vec3(VERTEX.x * 3.2, VERTEX.y * 0.26, 0.05);
				base = COLOR.rgb;
			}
		}
		v.xy = turn(v.xy, sway);
		v.yz = turn(v.yz, -bow);
		v += hip;
	}
	float yaw = -look * (0.15 + 0.35 * up);
	v.xz = turn(v.xz, yaw);
	n.xz = turn(n.xz, yaw);
	if (part > 4.5 && part < 5.5 && UV.y > 0.5) {      // a handful of paper
		float age = crowd_mood.y - who * 0.7;
		float go = step(0.0, age) * (1.0 - smoothstep(3.4, 4.4, age)) * (1.0 - smoothstep(34.0, 52.0, dist));
		vec2 dir = vec2(cos(who * 90.0 + UV.y * 2.1), sin(who * 71.0 + UV.y * 3.7));
		float rise = 3.6 * (1.0 - exp(-age * 2.6)) - 1.0 * max(age - 0.5, 0.0);
		vec2 spin = turn(VERTEX.xy, t * 6.0 + UV.y);
		v = (vec3(spin.x, spin.y * sin(t * 9.0), spin.y * cos(t * 9.0)) + vec3(dir.x * (0.5 + age * 0.5) + age * 0.35, 1.6 + rise, dir.y * (0.5 + age * 0.4) + 0.5)) * go;
		float ink = fract(who * 61.0 + UV.y * 0.37);
		base = ink < 0.3 ? vec3(0.92, 0.88, 0.78) : ink < 0.55 ? vec3(0.80, 0.09, 0.05) : ink < 0.78 ? vec3(0.95, 0.55, 0.04) : vec3(0.05, 0.28, 0.60);
		print = 0.0;
	}
	VERTEX = v;
	wp = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	vec3 wn = normalize(m * n);
	float tone = 0.80 + 0.52 * clamp(dot(wn, vec3(-0.34, 0.80, 0.49)), 0.0, 1.0);
	float tick = floor(TIME * 9.0 + who * 7.0);
	what = vec4(part, print, tone, step(0.9965 - crowd_mood.x * 0.003, fract(sin(tick * 12.9898 + who * 311.7) * 43758.5453)));
}

void fragment() {
	float print = what.y;
	float k = 0.0;
	if (print > 0.5) {
		if (print < 1.5) { k = step(0.5, fract(at.y * 2.5)); }                                   // hoops
		else if (print < 2.5) { k = step(0.5, fract(at.x * 2.0 + 0.25)); }                       // stripes
		else if (print < 3.5) { k = step(abs(at.x - at.y), 0.16); }                              // a sash
		else if (print < 4.5) { k = step(abs(at.y - 0.62), 0.13); }                              // a band
		else if (print < 5.5) { k = step(abs(at.x - 0.5), 0.07) + step(0.88, at.y); }            // an open jacket
		else if (print < 10.5) { k = step(0.86, at.y); }                                         // shoes
		else if (print < 11.5) { k = step(0.56 + 0.4 * at.x, at.y); }                            // hair or a cap
		else if (print < 12.5) { k = step(0.82, at.y); }                                         // a long sleeve
		else if (print < 13.5) { k = step(0.42, at.y); }                                         // a short one
		else if (print < 14.5) { k = step(0.5, fract(at.x * 4.0 + 0.25)); }                      // a scarf
		else if (print < 15.5) { k = step(abs(at.y - 0.5), 0.17); }                              // flags
		else if (print < 16.5) { k = step(min(abs(at.x - 0.36), abs(at.y - 0.5) * 0.7), 0.08); }
		else if (print < 17.5) { k = abs(step(0.5, fract(at.x * 2.5)) - step(0.5, fract(at.y * 1.5 + 0.25))); }
	}
	vec3 c = mix(base, trim, clamp(k, 0.0, 1.0));
	vec2 cell = (vec2(mod(print - 21.0, 4.0), floor((print - 21.0) * 0.25)) + vec2(at.x, 1.0 - at.y) * 0.96 + 0.02) * vec2(0.25, 0.5);
	vec3 card = texture(cards, cell).rgb;
	if (FRONT_FACING) { card = vec3(0.80, 0.66, 0.48) - 0.12 * step(abs(at.x - 0.5), 0.035); }      // plain board and its stick from behind
	c = print > 20.5 ? card * card : c;
	if (what.x > 0.5 && what.x < 1.5) {      // the cut edge of the card
		c = mix(c, vec3(0.90, 0.80, 0.62), 0.45 * smoothstep(0.40, 0.46, abs(at.x - 0.5)));
	}
	c = pow(c, vec3(0.86)) * what.z;
	c = mix(c, c * vec3(0.92, 0.97, 1.06) + vec3(0.04), w_snow * 0.5);
	if (w_night > 0.001) {
		vec3 lamp = texture(w_lamps, w_uv(wp)).rgb;
		c = mix(c, c * (vec3(0.20, 0.24, 0.42) + lamp * 1.25), w_night);
	}
	float phone = step(19.5, print) * step(print, 20.5);
	c = mix(c, mix(vec3(0.03), vec3(0.75, 0.88, 1.0), w_night), phone);
	float eyes = step(abs(what.x - 2.0), 0.5);
	ALBEDO = mix(c, vec3(1.0), what.w * (0.25 + 0.75 * w_night) * max(eyes, phone));
}
