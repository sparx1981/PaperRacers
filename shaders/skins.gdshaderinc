// The sheet of pressed materials (tools/reliefs.py) and how COLOR.a says which of them a face is made of: PaperKit's skins. In steps of a
// twentieth: the even ones are the first two rows, the odd ones the rows added later. What is left over is how worn a machine is.
const vec2 ROOM = vec2(0.203125, 0.1625);      // the part of a cell inside its margin

float skin_step(float a) {
	return clamp(floor((1.0 - a) * 20.0 + 0.3), 0.0, 20.0);
}

float skin_cell(float s) {
	return s > 17.5 ? 0.0 : s * 0.5 + mod(s, 2.0) * 7.5;
}

vec2 skin_at(float cell) {
	return (vec2(mod(cell, 4.0), floor(cell * 0.25)) + 0.09375) * vec2(0.25, 0.2);
}
