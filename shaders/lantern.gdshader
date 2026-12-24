// The light round a lantern somewhere dark, by day as by night. Every corner of a card carries the lantern's place, UV which corner
// it is, and UV2.x how far the light reaches; the card always faces the camera.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

void vertex() {
	vec3 c = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	c -= normalize(c) * 0.6;      // just in front of the wall it hangs on
	VERTEX = c + vec3(UV * UV2.x, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float k = max(1.0 - length(UV), 0.0);
	ALBEDO = COLOR.rgb;
	ALPHA = k * k * 0.42 + smoothstep(0.78, 0.95, k) * 0.55;
}
