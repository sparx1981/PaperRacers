// Rain, snow and night, shared by the card, surface and water shaders. Set by scripts/world/weather.gd.
global uniform float w_night;
global uniform float w_wet;
global uniform float w_snow;
// The two maps are given to each material by weather.gd. As project-wide (global) images they closed
// the app at start-up on an Adreno 840 phone, so they must stay ordinary uniforms.
uniform sampler2D w_lamps : hint_default_black, filter_linear, repeat_disable;     // rgb lamp light on the ground, a puddles
uniform sampler2D w_grooves : hint_default_black, filter_linear, repeat_disable;   // r groove, g piled snow
global uniform vec4 w_rect;     // the area both maps cover: corner x, z and 1 / size
global uniform vec4 w_groove;   // x: 0 flat snow, 1 grooves, 2 grooves with piles. y: one texel, in map coordinates
global uniform vec4 w_head0;    // headlights: where each starts (x, z) and where it points
global uniform vec4 w_head1;
global uniform vec4 w_head2;
global uniform vec4 w_head3;
global uniform vec4 w_head4;
global uniform vec4 w_head5;
global uniform vec4 w_head6;
global uniform vec4 w_head7;

vec2 w_uv(vec3 wp) {
	return (wp.xz - w_rect.xy) * w_rect.zw;
}

float w_beam(vec4 h, vec2 p) {
	vec2 d = p - h.xy;
	float along = dot(d, h.zw);
	if (along <= 0.0 || along >= 26.0) {
		return 0.0;
	}
	float across = abs(d.x * h.w - d.y * h.z);
	float spread = 0.9 + along * 0.3;
	return (1.0 - smoothstep(0.35, 1.0, across / spread)) * smoothstep(0.0, 2.0, along) * (1.0 - smoothstep(11.0, 26.0, along));
}

// Light added after dark: the lamps' pools and every car's headlights. Multiply by the surface colour.
vec3 night_light(vec3 wp) {
	vec2 p = wp.xz;
	float b = 0.0;
#ifndef NO_HEADLIGHTS
	b = w_beam(w_head0, p) + w_beam(w_head1, p) + w_beam(w_head2, p) + w_beam(w_head3, p)
		+ w_beam(w_head4, p) + w_beam(w_head5, p) + w_beam(w_head6, p) + w_beam(w_head7, p);
#endif
	// Snow throws back far more than tarmac or leaves, so it needs far less light.
	return (texture(w_lamps, w_uv(wp)).rgb * 2.2 + vec3(1.0, 0.9, 0.68) * min(b, 1.25) * 1.1) * (1.0 - w_snow * 0.62);
}

// Height of the snow: below nothing where a wheel has cut it, above where it has been pushed aside.
float w_snow_height(vec2 uv) {
	vec2 g = min(texture(w_grooves, uv).rg, vec2(1.0));
	return g.g * (1.0 - g.r) * 0.6 - g.r;
}
