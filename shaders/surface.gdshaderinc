#include "res://shaders/weather.gdshaderinc"

uniform vec3 leak : source_color = vec3(0.627, 0.376, 0.172);
uniform float wrap = 0.3;
uniform sampler2D relief_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;   // RG normal, B cavity
uniform sampler2D grain_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;    // surf_road / surf_ground
uniform sampler2D decal_tex : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;    // R cracks, G patches, B oil, A scuffs
uniform vec4 grain_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform float grain = 0.6;
uniform float crisp = 1.3;
uniform float strata = 0.0;     // bands of different stone in a cliff face
uniform sampler2D cliff_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;    // relief where the land is steep, laid upright
uniform float cliff_k = 0.0;
uniform sampler2D sheets_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;   // torn paper: R which sheet, G light and shade
uniform float sheets = 0.0;
uniform float relief_k = 0.7;
uniform float relief_scale = 0.3;
uniform sampler2D other_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;    // a second relief that takes over in patches
uniform float other_k = 0.0;
uniform float other_scale = 0.2;
uniform float wander = 0.0;     // how far, in metres, a relief is pulled about so that its rows do not run dead straight
uniform float wear = 0.0;       // 1 on tarmac
uniform float patchy = 0.0;     // grass: drifts of drier and greener colour
uniform vec3 rut : source_color = vec3(0.25, 0.16, 0.10);   // the earth a wheel turns up
uniform vec3 snow_tint = vec3(0.84, 0.88, 0.96);
uniform vec3 sky_tint : source_color = vec3(0.55, 0.65, 0.8);

uniform float land = 0.0;       // 1 on hills: COLOR is the turf and UV and UV2 the bare rock's, cut apart where it is steep (terrain.gd)

#ifdef PAINT
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float firm = 1.0;       // 0 where the ground is loose
#endif

varying vec3 wpos;
varying vec4 rock;

void vertex() {
	rock = vec4(UV, UV2);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = COLOR.rgb;
	vec2 p = wpos.xz;
#ifdef PAINT
	vec4 art = texture(sheet, UV);
	vec2 cut = vec2(0.0);       // how far wheels have been over it, and how much they have thrown on it
	c = pow(art.rgb, vec3(1.35));
#endif
	vec4 t1 = texture(grain_tex, p * relief_scale);
	vec4 t2 = texture(grain_tex, p * 0.083 + vec2(0.37, 0.61));
	vec4 broad = texture(grain_tex, p * 0.019 + vec2(0.11, 0.53));
	float d = (dot(t1, grain_channel) - 0.5) * 0.8 + (dot(t2, grain_channel) - 0.5) * 0.45 + (broad.a - 0.5) * 0.35;
	// The same print sharpened: what is finer than a hand's breadth is picked out, so it stays crisp on a dense screen.
	d += dot(t2 - texture(grain_tex, p * 0.083 + vec2(0.37, 0.61), 2.6), grain_channel) * crisp;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float steep = 1.0 - smoothstep(0.60, 0.80, wn.y);
	float lip_light = 0.0;
	if (land > 0.5 && rock.a > 0.5 && wn.y < 0.93) {
		// The turf is a sheet of paper torn off along the edge: a pale lip, and its shadow on the rock below.
		float lean = wn.y + (t2.a - 0.5) * 0.11 + (t1.a - 0.5) * 0.05;
		steep = 1.0 - smoothstep(0.770, 0.785, lean);
		lip_light = smoothstep(0.775, 0.79, lean) * (1.0 - smoothstep(0.79, 0.825, lean));
		c = mix(c * (1.0 + 0.55 * lip_light), rock.rgb * (1.0 - 0.42 * smoothstep(0.60, 0.77, lean)), steep);
		// Folded facets where it is bare, as cut by the triangles themselves.
		vec3 facet = normalize(cross(dFdy(wpos), dFdx(wpos)));
		wn = normalize(mix(wn, facet * sign(facet.y), steep * 0.75));
	}
	c *= 1.0 + d * grain;
	if (patchy > 0.0) {
		float dry = smoothstep(0.45, 0.72, texture(grain_tex, p * 0.012).r * 0.5 + broad.a * 0.5);
		c = mix(c, c * vec3(1.3, 1.08, 0.7), dry * patchy * (1.0 - steep));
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
	if (sheets > 0.0) {
		// The land is laid in torn sheets, one over another, each a little drier or greener than the one below.
		vec3 st = texture(sheets_tex, p * 0.031).rgb;
		float lie = sheets * (1.0 - steep);
		c *= mix(vec3(1.0), mix(vec3(0.86, 0.95, 0.92), vec3(1.16, 1.06, 0.90), st.r), lie);
		c *= 1.0 + (st.g - 0.62) * 1.55 * lie;
	}
	vec2 pulled = p + (vec2(broad.a, broad.r) - 0.5) * wander;
	vec4 rl = texture(relief_tex, pulled * relief_scale);
	float depth = relief_k;
	if (other_k > 0.0) {      // the higher of the two wins along the join: pebbles poke out of sand, sand fills the cracks
		vec4 ot = texture(other_tex, pulled.yx * other_scale);
		float own = smoothstep(-0.10, 0.10, (broad.a - 0.5) * 1.3 + (t2.a - 0.5) * 0.5 + (ot.a - rl.a) * 0.35);
		rl = mix(rl, vec4(ot.g, ot.r, ot.ba), own);
		depth = mix(relief_k, other_k, own);
	}
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - wpos;
	float near = 1.0 - smoothstep(40.0, 110.0, length(eye));
	float bumps = depth * near;
	vec3 crag = vec3(0.0);
	if (cliff_k > 0.0 && steep > 0.01) {
		float side = smoothstep(0.42, 0.58, abs(wn.x) / (abs(wn.x) + abs(wn.z) + 0.001));
		vec4 across = texture(cliff_tex, wpos.xy * vec2(0.13, -0.17));
		vec4 along = texture(cliff_tex, wpos.zy * vec2(0.13, -0.17));
		vec4 cl = mix(across, along, side);
		vec2 g = (cl.rg - 0.5) * 2.0 * cliff_k * steep * near;
		crag = mix(vec3(g.x, -g.y, 0.0), vec3(0.0, -g.y, g.x), side);
		c *= 1.0 + (cl.b - 0.5) * 1.5 * cliff_k * steep;
		bumps *= 1.0 - steep;
	}
	vec3 lift = vec3(0.0);
	if (strata > 0.0) {
		float bed = wpos.y * 0.62 + (broad.a - 0.5) * 1.1 + (t2.r - 0.5) * 0.25;
		float row = floor(bed);
		float tone = fract(sin(row * 12.9898) * 43758.5453);
		float joint = 1.0 - smoothstep(0.0, 0.10, fract(bed));   // the shadow under each ledge
		vec3 stone = mix(vec3(0.72, 0.62, 0.60), vec3(1.42, 1.34, 1.2), tone);
		c *= mix(vec3(1.0), stone * (1.0 - joint * 0.5), steep * strata);
	}
	vec3 glow = vec3(0.0);
	if (w_snow > 0.5) {
		// Snow lies over everything; the road keeps a little of its grey showing through.
#ifndef PAINT
		float bare = land > 0.5 ? steep : 1.0 - smoothstep(0.66, 0.80, wn.y);   // too steep for it to lie: rock
		c = mix(snow_tint * (1.0 + d * 0.18) * COLOR.a, c, max(0.04 + wear * 0.12, bare * 0.9));
#endif
		bumps *= 0.35;
	}
	if (w_groove.x > 0.5 && (w_snow > 0.5 || wear < 0.5)) {
		// Wheel tracks: cut into the snow everywhere, and into the earth, gravel and grass beside the road.
		vec2 uv = w_uv(wpos);
		vec2 g = min(texture(w_grooves, uv).rg, vec2(1.0));
#ifdef PAINT
		cut = w_snow > 0.5 ? g : min(g * vec2(2.3, 1.5), vec2(1.0));
#else
		if (w_snow > 0.5) {
			c *= mix(vec3(1.0), mix(vec3(0.62, 0.7, 0.86), vec3(0.42, 0.45, 0.54), wear), g.r);
			c = mix(c, vec3(0.97, 0.98, 1.0), g.g * (1.0 - g.r) * 0.75);
		} else {
			g = min(g * vec2(2.3, 1.5), vec2(1.0));   // earth gives way at the first pass; snow packs down
			c = mix(c, rut * (1.0 + d), g.r * 0.85);
			c = mix(c, rut * 1.9 * (1.0 + d), g.g * (1.0 - g.r) * 0.6);
			glow += sky_tint * g.r * g.r * w_wet * 0.10 * (1.0 - w_night * 0.8);   // water lies in them
		}
#endif
		if (w_groove.x > 1.5) {
			float hx = w_snow_height(uv + vec2(w_groove.y, 0.0)) - w_snow_height(uv - vec2(w_groove.y, 0.0));
			float hz = w_snow_height(uv + vec2(0.0, w_groove.y)) - w_snow_height(uv - vec2(0.0, w_groove.y));
			lift -= vec3(hx, 0.0, hz) * 1.1;
		}
	}
	float puddle = 0.0;
	if (w_wet > 0.5) {
		c *= 0.76 - wear * 0.12;
		if (wear > 0.0) {   // puddles stand on the tarmac only
			puddle = smoothstep(0.3, 0.62, texture(w_lamps, w_uv(wpos)).a + (t1.g - 0.5) * 0.3 + (t2.a - 0.5) * 0.35);
			c *= 1.0 - puddle * 0.45;
			bumps *= 1.0 - puddle;
		}
		// The wet catches the sky in slow broad sweeps, and puddles more than the rest.
		float sheen = smoothstep(0.52, 0.78, texture(grain_tex, p * 0.012 + vec2(TIME * 0.004, TIME * 0.002)).a);
		// A puddle is a pool of sky with a pale lip where the water thins out.
		float lip = smoothstep(0.05, 0.45, puddle) * (1.0 - smoothstep(0.45, 0.95, puddle));
		glow += sky_tint * (0.02 + 0.06 * sheen + puddle * (0.24 + 0.1 * sheen) + lip * 0.2) * (1.0 - w_night * 0.8);
		if (w_night > 0.001) {
			// Lamps mirrored in the wet road, drawn out towards the viewer.
			vec2 away = -normalize(eye.xz + vec2(0.0001));
			vec3 mirrored = vec3(0.0);
			for (int i = 1; i < 4; i++) {
				mirrored += texture(w_lamps, w_uv(wpos + vec3(away.x, 0.0, away.y) * float(i) * 2.4)).rgb;
			}
			glow += mirrored * (0.14 + 0.08 * puddle * min(dot(mirrored, vec3(0.4)), 0.7)) * (0.7 + 0.6 * t1.g) * w_night;
		}
		if (puddle > 0.3) {   // raindrops draw widening rings, after Paper Rally
			float rings = 0.0;
			for (int L = 0; L < 2; L++) {
				vec2 gp = p * (1.1 + 0.7 * float(L)) + vec2(float(L) * 17.3, float(L) * 5.1);
				vec2 cell = floor(gp);
				float h1 = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
				float h2 = fract(sin(dot(cell, vec2(269.5, 183.3))) * 43758.5453);
				float phase = fract(TIME * (0.6 + 0.5 * h1) + h2);
				float away = length(fract(gp) - vec2(0.25 + 0.5 * h1, 0.25 + 0.5 * h2));
				rings += smoothstep(0.06, 0.0, abs(away - phase * 0.42)) * (1.0 - phase) * (1.0 - phase);
			}
			glow += vec3(0.6, 0.72, 0.85) * rings * puddle * (0.9 - w_night * 0.5);
		}
	}
	wn = normalize(wn + vec3((rl.r - 0.5) * 2.0, 0.0, (rl.g - 0.5) * 2.0) * bumps + lift + crag);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	c *= 1.0 + (rl.b - 0.5) * 0.9 * bumps;
#ifdef PAINT
	// Paint sits on whatever stands proud and misses the hollows. Traffic rubs it off a hard road slowly and in patches;
	// off loose ground it goes with the stones a wheel turns over, and what the wheel throws aside buries the rest.
	float blot = texture(grain_tex, p * 0.115 + vec2(0.23, 0.71)).a * 0.6 + t2.a * 0.25 + t1.g * 0.15;
	float proud = (rl.b - 0.5) * 1.2 * near;
	float left = mix(0.40 + proud * 1.1 - blot * 0.62 - cut.r * 0.75 - cut.g * 0.42, 0.42 + proud * 0.75 - blot * 0.52, firm);
	float body = smoothstep(0.22, 0.62, art.a) * mix(0.90, 0.88, firm);
	if (wear > 0.0) {
		body *= 1.0 - 0.8 * smoothstep(0.25, 0.7, texture(decal_tex, p * 0.036).r);      // it cracks with the tarmac
	}
	body *= mix(0.10, 1.0, smoothstep(-0.03, 0.13, left));
	if (w_snow > 0.5) {
		// It was there before the snow: a dusting lies on it, thickest in the hollows, and wheels sweep it clear.
		float dust = smoothstep(0.36, 0.60, blot - proud * 0.5 - cut.r * 0.5 + cut.g * 0.25);
		c = mix(c, snow_tint * (1.05 + d * 0.18), 0.22 + dust * 0.62);
	}
#endif
	vec3 ink = pow(max(c, vec3(0.0)), vec3(0.58));   // as paper.gdshader: this renderer shows colour darker than printed
	ALBEDO = ink * (1.0 - 0.17 * ink * ink);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (w_night > 0.001) {
		glow += ALBEDO * night_light(wpos) * w_night;
	}
	EMISSION = glow;
#ifdef PAINT
	ALPHA = body;
#endif
#ifdef SPILL
	// What wheels drag from one surface on to the next, as in Paper Rally: solid at the join and thinning out a long way on, with a
	// front that wanders. The noise only bends the middle of the fade, so there is never a line where it starts or ends. It fills
	// hollows first.
	float fray = (texture(grain_tex, p * 0.045 + vec2(0.17)).r - 0.5) * 1.1 + (t2.r - 0.5) * 0.7 + (t1.a - 0.5) * 0.35 + (0.5 - rl.b) * 0.7;
	ALPHA = smoothstep(0.03, 0.97, UV.x + fray * sin(UV.x * 3.14159) * 0.55);
#endif
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float front = clamp((nl + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += front * LIGHT_COLOR * mix(leak, vec3(1.0), ATTENUATION) / PI;
}
