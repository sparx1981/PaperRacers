// Paper card material: diffuse only, wrap-lit soft terminator, shadows that leak the world's colour
// instead of going grey. Vertex alpha 0 marks a lit (glowing) pane.
//
// KEEP THIS SHADER SMALL. It once carried Paper Rally's mud, house bricks, roof tiles, car gloss and more,
// and adding the weather to all that crashed Qualcomm's shader compiler (libllvm-qgl) on an Adreno 840
// phone. Give a new effect its own shader rather than another branch here.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;

uniform vec3 leak : source_color = vec3(0.627, 0.376, 0.172);
uniform float wrap = 0.3;
uniform float winter = 0.0;        // 0 = the stage's own season, 1 = settled snow on every upward-facing surface
uniform float relief = 0.0;        // barriers: the Armco's corrugation
uniform float stone_relief = 0.0;  // barriers: dry-stone walls get rounded blocks
uniform float sway = 0.0;          // wind sway for plants (0 = rigid)
uniform vec3 glow_color : source_color = vec3(1.0, 0.77, 0.35);
// Printed glass mirrors the sky.
uniform vec3 glass_horizon : source_color = vec3(0.86, 0.75, 0.6);
uniform vec3 glass_zenith : source_color = vec3(0.35, 0.55, 0.78);
const vec3 GLASS_KEY = vec3(0.102, 0.159, 0.216);
// Timber finish: cards printed in these browns get plank seams, grain and pores (bridges, cabins, signs).
const vec3 WOOD_A = vec3(0.4342, 0.1329, 0.0497);
const vec3 WOOD_B = vec3(0.2423, 0.0802, 0.0395);
const vec3 WOOD_C = vec3(0.2623, 0.1384, 0.0666);

#include "res://shaders/weather.gdshaderinc"
global uniform vec4 car_push;   // x, z of the player's car, z = how hard it pushes the plants (0 = not at all), w = reach in metres, set from Race

varying vec3 obj_pos;
varying vec3 obj_n;
varying vec3 wp3;

void vertex() {
	obj_pos = VERTEX;
	obj_n = NORMAL;
	wp3 = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sway > 0.0) {
		// Bend grows with the square of height, phase comes from where the plant stands.
		vec3 origin = MODEL_MATRIX[3].xyz;
		float h = max(VERTEX.y, 0.0);
		float ph = origin.x * 0.7 + origin.z * 0.9;
		float gust = sin(TIME * 1.5 + ph) + 0.5 * sin(TIME * 3.1 + ph * 1.7);
		// Gusts roll across the land: a slow wave travelling downwind sweeps every plant in turn, on top of each one's own wobble.
		float roll = smoothstep(0.2, 1.0, sin(dot(origin.xz, vec2(0.8, 0.6)) * 0.07 - TIME * 1.3));
		gust += roll * 1.6;
		// The car shoulders plants aside as it passes: they lean away from it, more the higher up the plant, and spring back.
		vec2 pd = origin.xz - car_push.xy;   // (x, z); strength is in .z, reach in .w
		float pl = length(pd);
		float pk = car_push.z * (1.0 - smoothstep(0.6, max(car_push.w, 1.0), pl)) * smoothstep(0.0, 0.5, pl);
		if (pk > 0.0) {
			vec3 wd = vec3(pd.x, 0.0, pd.y) / max(pl, 0.01) * pk * smoothstep(0.05, 1.0, h) * min(h, 1.0) * 0.6;
			VERTEX += inverse(mat3(MODEL_MATRIX)) * wd;
		}
		VERTEX.x += gust * 0.011 * h * h * sway;
		VERTEX.z += sin(TIME * 1.2 + ph * 1.3) * 0.006 * h * h * sway;
	}
}

void fragment() {
	vec3 c = COLOR.rgb;
	c *= 1.09;   // the printed lift of the card
	float wood = max(max(1.0 - smoothstep(0.03, 0.09, distance(COLOR.rgb, WOOD_A)), 1.0 - smoothstep(0.03, 0.09, distance(COLOR.rgb, WOOD_B))), 1.0 - smoothstep(0.03, 0.09, distance(COLOR.rgb, WOOD_C))) * step(0.5, COLOR.a);
	if (wood > 0.0) {
		vec3 an2 = abs(obj_n);
		float across = (an2.y > 0.7) ? (obj_pos.x * 0.8 + obj_pos.z * 0.6) : obj_pos.y;
		float along = (an2.y > 0.7) ? (obj_pos.z * 0.8 - obj_pos.x * 0.6) : (obj_pos.x + obj_pos.z);
		float g1 = fract(sin(dot(floor(vec2(along * 0.35, across * 11.0)), vec2(12.9898, 78.233))) * 43758.5453);
		float g2 = fract(sin(dot(floor(vec2(along * 1.4, across * 34.0)), vec2(39.346, 11.135))) * 24634.6345);
		float fp = fract(across * 1.25);
		float seam = 1.0 - smoothstep(0.0, 0.035, min(fp, 1.0 - fp));
		float grain = (g1 - 0.5) * 0.30 + (g2 - 0.5) * 0.22;
		float plank = floor(across * 1.25);
		float tone = fract(sin(plank * 12.9898) * 43758.5453) - 0.5;
		float pores = step(0.9, g2) * 0.12;
		c *= 1.0 + wood * (grain + tone * 0.14 - pores - seam * 0.16);
	}
	if (stone_relief > 0.0 && COLOR.a > 0.5) {
		// Dry-stone wall stones (printed in these greys) and nothing else.
		vec3 p = COLOR.rgb;
		float dmin = min(min(min(distance(p, vec3(0.3663, 0.3278, 0.2623)), distance(p, vec3(0.4735, 0.4233, 0.3325))),
			min(distance(p, vec3(0.2747, 0.2462, 0.1981)), distance(p, vec3(0.5457, 0.4969, 0.3916)))),
			min(min(distance(p, vec3(0.3325, 0.2918, 0.2307)), distance(p, vec3(0.1878, 0.1590, 0.1274))),
			min(distance(p, vec3(0.6514, 0.5841, 0.4678)), distance(p, vec3(0.4179, 0.3515, 0.2542)))));
		float st = 1.0 - smoothstep(0.02, 0.06, dmin);
		if (st > 0.0 && stone_relief > 0.0) {
			// Rounded blocks in three dimensions, so it works on a wall running in any direction: a block is a dome in the
			// cell it fills and the joints between them are deep. Light rakes across the domes; rain collects in the joints.
			vec3 q = wp3 * vec3(2.4, 3.6, 2.4);
			vec3 cell = floor(q);
			vec3 f = fract(q) - 0.5;
			float jt = fract(sin(dot(cell, vec3(12.9, 78.2, 37.7))) * 43758.5);
			float ed = max(max(abs(f.x), abs(f.y) * 1.1), abs(f.z));
			float hgt = (1.0 - smoothstep(0.32, 0.5, ed)) * (0.8 + 0.2 * jt);
			float joint = 1.0 - smoothstep(0.05, 0.4, hgt);
			c *= (1.0 - 0.30 * joint * stone_relief) * (0.93 + 0.12 * jt);
			// finite differences of the dome height along the world axes
			float hx = (1.0 - smoothstep(0.32, 0.5, max(max(abs(fract(q.x + 0.05) - 0.5), abs(f.y) * 1.1), abs(f.z)))) - (1.0 - smoothstep(0.32, 0.5, max(max(abs(fract(q.x - 0.05) - 0.5), abs(f.y) * 1.1), abs(f.z))));
			float hz = (1.0 - smoothstep(0.32, 0.5, max(max(abs(f.x), abs(f.y) * 1.1), abs(fract(q.z + 0.05) - 0.5)))) - (1.0 - smoothstep(0.32, 0.5, max(max(abs(f.x), abs(f.y) * 1.1), abs(fract(q.z - 0.05) - 0.5))));
			vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
			wn = normalize(wn - vec3(hx, 0.0, hz) * 1.4 * stone_relief);
			NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		}
	}
	if (relief > 0.0 && COLOR.a > 0.5) {
		// Armco: the W-beam's corrugation. Three humps up each beam catch the light, with a darker valley between them and a
		// little rust streaking the lower edge. Matches only the two printed rail greys.
		float ad = min(distance(COLOR.rgb, vec3(0.4564, 0.4793, 0.4969)), distance(COLOR.rgb, vec3(0.2051, 0.2232, 0.2384)));
		float ak = 1.0 - smoothstep(0.02, 0.05, ad);
		if (ak > 0.0) {
			float nf = 1.0 - smoothstep(30.0, 80.0, length(wp3 - (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz));
			float ph = wp3.y * 52.0;
			float ridge = sin(ph);
			vec3 wna = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
			wna = normalize(wna + vec3(0.0, cos(ph) * 0.42, 0.0) * ak * nf * relief);
			NORMAL = normalize((VIEW_MATRIX * vec4(wna, 0.0)).xyz);
			c *= 1.0 + 0.10 * ridge * ak * nf;
			float rust = smoothstep(0.55, 0.9, fract(sin(floor(wp3.x * 1.7 + wp3.z * 1.3) * 12.9898) * 43758.5)) * (1.0 - smoothstep(0.0, 0.28, fract(wp3.y * 2.2)));
			c = mix(c, c * vec3(0.78, 0.55, 0.38), rust * ak * nf * 0.5);
		}
	}
	if (winter > 0.0 && COLOR.a > 0.5) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float lum = dot(c, vec3(0.3, 0.55, 0.15));
		c = mix(c, vec3(lum) * vec3(0.92, 0.97, 1.05), winter * 0.30);   // foliage loses its green
		c = mix(c, vec3(0.84, 0.88, 0.96), winter * smoothstep(0.35, 0.85, wn.y) * 0.92);
	}
	// The compatibility renderer lights in display space. Recover the printed paint
	// colour from linear mesh ink so dark body creases and tyre shoulders remain legible.
	if (OUTPUT_IS_SRGB && UV2.x > 0.5) {
		c = mix(c, sqrt(max(c, vec3(0.0))), 0.83);
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(0.58));   // Paper Racers: this renderer shows colour darker than printed
#ifndef NO_CARD_TRACKS
	if (w_snow > 0.5 && winter > 0.5 && w_groove.x > 0.5 && wp3.y < 0.3) {   // wheel tracks across the snowy card ground
		float cut = min(texture(w_grooves, w_uv(wp3)).r, 1.0);
		ALBEDO *= mix(vec3(1.0), vec3(0.66, 0.74, 0.9), cut);
	}
#endif
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float g = 1.0 - COLOR.a;
	EMISSION = c * glow_color * g * 0.35;
#ifndef NO_NIGHT
	if (w_night > 0.001) {
		EMISSION += ALBEDO * night_light(wp3) * w_night;
	}
#endif
	float pane = (1.0 - smoothstep(0.012, 0.035, distance(COLOR.rgb, GLASS_KEY))) * step(0.5, COLOR.a);
	if (pane > 0.0) {
		vec3 refl = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
		vec3 sky = mix(glass_horizon, glass_zenith, clamp(refl.y * 1.6, 0.0, 1.0));
		sky = mix(vec3(0.05, 0.05, 0.06), sky, smoothstep(-0.35, 0.1, refl.y));
		float glint = smoothstep(0.80, 0.97, sin((obj_pos.x + obj_pos.y * 1.4 + obj_pos.z * 0.6) * 7.0)) * 0.22;
		vec3 lamps = vec3(1.0, 0.82, 0.55) * glint * 0.35;
		EMISSION += pane * (sky * (0.10 + 0.55 * fres) + lamps);
	}
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float front = clamp((nl + wrap) / (1.0 + wrap), 0.0, 1.0);
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += front * LIGHT_COLOR * mix(leak, vec3(1.0), ATTENUATION) / PI;
	} else {
		DIFFUSE_LIGHT += front * LIGHT_COLOR * ATTENUATION / PI;
	}
}
