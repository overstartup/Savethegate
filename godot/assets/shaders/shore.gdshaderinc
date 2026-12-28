// The shape of Stage 1's beach. Shore.out_at and Shore.floor_at in scripts/shore.gd say the same: change both.
uniform bool march = false;
const float SEA = -0.05;
// How far out at sea a place lies: 0 at the waterline, below 0 on land.
float out_at(vec2 p) {
	if (march) return p.x - 3.0 * sin(p.y * 0.06) - 1.5 + 0.7 * sin(p.y * 0.31) + 0.3 * sin(p.y * 0.83);
	return -6.5 - p.y + 0.7 * sin(p.x * 0.4) + 0.3 * sin(p.x * 0.9 + 1.0);
}
float floor_at(vec2 p) {
	float s = out_at(p);
	float h = max(s < 0.0 ? -0.05 * s : -0.1 * s, -0.95);
	float deep = march ? s - 4.5 : max(abs(p.x) - 7.0, -p.y - 26.0);
	h -= 3.2 * smoothstep(0.0, 14.0, deep) * smoothstep(0.0, 3.0, s);
	float dune = march ? -s - 8.0 : max(abs(p.x) - 9.0, p.y - 4.0);
	h += 2.2 * smoothstep(0.0, 14.0, dune) * smoothstep(0.0, 4.0, -s);
	return h;
}
// How far the sea has come up the beach, and the swell that rolls in.
float tide(float time) { return 0.045 * sin(time * 0.7); }
float swell(vec2 p, float time) {
	float s = out_at(p);
	float big = 0.03 + 0.16 * smoothstep(3.0, 40.0, s);
	return big * (sin(s * 0.55 + time * 1.3) + 0.5 * sin(p.x * 0.5 + s * 0.3 + time * 0.9)) * smoothstep(-1.0, 3.0, s);
}
