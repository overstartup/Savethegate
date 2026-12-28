shader_type sky;
// A bright summer sky: clouds pile up over the horizon.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec3 col = mix(vec3(0.62, 0.88, 1.0), vec3(0.07, 0.40, 0.88), pow(up, 0.55));
	float turn = atan(EYEDIR.x, -EYEDIR.z);
	float puff = texture(noise, vec2(turn * 0.32 + TIME * 0.0012, up * 1.5)).r * 0.65 + texture(noise, vec2(turn * 1.1 + TIME * 0.002, up * 4.5)).r * 0.35;
	float cloud = smoothstep(0.50, 0.60, puff - up * 0.25);
	col = mix(col, mix(vec3(0.78, 0.88, 0.98), vec3(1.0), smoothstep(0.52, 0.70, puff)), cloud * smoothstep(0.0, 0.04, up) * 0.95);
	COLOR = col;
}
