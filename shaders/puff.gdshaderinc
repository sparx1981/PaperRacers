// One soft puff out of assets/textures/puffs.png (tools/puffs.py): 16 pictures of it churning, each melting into the next.
// Gives how much light reaches that part, and how thick it is there.
vec2 puff(sampler2D sheet, vec2 uv, float phase) {
	float f = fract(phase) * 16.0;
	float a = floor(f);
	float b = mod(a + 1.0, 16.0);
	return mix(texture(sheet, (uv + vec2(mod(a, 4.0), floor(a * 0.25))) * 0.25).ra, texture(sheet, (uv + vec2(mod(b, 4.0), floor(b * 0.25))) * 0.25).ra, fract(f));
}
