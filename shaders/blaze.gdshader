// Fires that burn all the time, cut from sheets of red, orange and yellow paper, all in one mesh. Every flame is a
// card turned to the camera. VERTEX is its foot, UV its corner, UV2 its width and height, COLOR.r its own seed.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float power = 1.0;
varying float own;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	own = COLOR.r;
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(vec3(0.0, 0.8, 0.0) + INV_VIEW_MATRIX[1].xyz * 0.75);
	float tall = UV2.y * power * (0.86 + 0.14 * sin(TIME * (5.0 + own * 4.0) + own * 40.0));
	VERTEX += right * (UV.x - 0.5) * UV2.x + up * UV.y * tall;
}

void fragment() {
	float up = UV.y;
	float t = TIME * (1.0 + own * 0.35) + own * 31.0;
	float x = (UV.x - 0.5) * 2.0;
	x += (soft(vec2(own * 17.0, up * 2.2 - t * 2.4)) - 0.5) * up * 1.3;
	float wide = 0.86 * pow(max(1.0 - up, 0.0), 0.75) * smoothstep(-0.12, 0.22, up) + 0.001;
	float torn = soft(vec2(x * 3.2 + own * 9.0, up * 4.0 - t * 3.6));
	float v = 1.0 - abs(x) / wide - torn * (0.18 + up * 0.75);
	float s = fwidth(v) + 0.01;
	vec3 c = vec3(0.80, 0.085, 0.012);
	c = mix(c, vec3(1.0, 0.25, 0.02), smoothstep(0.13 - s, 0.13 + s, v));
	c = mix(c, vec3(1.0, 0.56, 0.07), smoothstep(0.33 - s, 0.33 + s, v));
	c = mix(c, vec3(1.0, 0.88, 0.40), smoothstep(0.56 - s, 0.56 + s, v));
	ALBEDO = c;
	ALPHA = smoothstep(0.0, s, v) * step(0.02, power);
}
