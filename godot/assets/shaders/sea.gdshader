shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Clear water: see-through over the sand, deep blue further out. Foam at the waterline and on the waves that roll in.
#include "shore.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world.y = SEA + tide(TIME) + swell(world.xz, TIME);
	VERTEX.y = world.y;
}
void fragment() {
	vec2 p = world.xz;
	float s = out_at(p);
	float deep = world.y - floor_at(p);
	if (deep < 0.0) discard;
	float far = length(p - CAMERA_POSITION_WORLD.xz);
	float a = texture(noise, p * 0.05 + TIME * vec2(0.012, 0.03)).r;
	float b = texture(noise, p * 0.13 - TIME * vec2(0.02, -0.03)).r;
	float c = texture(noise, p * 0.4 + TIME * vec2(0.03, 0.04)).r;
	// ripples, calmer far away so the horizon does not flicker
	float e = 0.35;
	float slope_x = texture(noise, (p + vec2(e, 0.0)) * 0.13 - TIME * vec2(0.02, -0.03)).r - b;
	float slope_z = texture(noise, (p + vec2(0.0, e)) * 0.13 - TIME * vec2(0.02, -0.03)).r - b;
	vec3 n = normalize(vec3(-slope_x * 2.6, 1.0, -slope_z * 2.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 col = mix(vec3(0.03, 0.62, 0.62), vec3(0.0, 0.27, 0.52), smoothstep(0.3, 2.8, deep));
	col = mix(col, vec3(0.0, 0.13, 0.38), smoothstep(30.0, 150.0, far));
	col += vec3(0.05, 0.12, 0.12) * (a - 0.5) * 2.0;
	float clear = mix(0.06 + 0.36 * smoothstep(0.0, 0.7, deep), 0.96, smoothstep(0.3, 2.6, deep + 0.012 * max(far - 25.0, 0.0)));
	// foam
	float lace = smoothstep(0.50, 0.62, c * 0.55 + b * 0.55);
	float edge = smoothstep(0.13, 0.02, deep + (b - 0.5) * 0.10);
	float roll = fract((s + TIME * 1.15 + (a - 0.5) * 2.4) / 5.2); // crests run toward the beach
	float crest = smoothstep(0.80, 0.97, roll) * smoothstep(1.0, 0.985, roll) * smoothstep(13.0, 5.0, s) * smoothstep(-0.5, 0.8, s);
	float caps = smoothstep(0.66, 0.74, a * 0.6 + b * 0.45) * smoothstep(16.0, 40.0, s) * smoothstep(170.0, 60.0, far) * 0.5;
	float foam = clamp(edge + crest * (0.30 + 0.7 * lace) + caps * lace, 0.0, 1.0);
	float glance = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	glance *= smoothstep(25.0, 120.0, far);
	col = mix(col, vec3(0.42, 0.74, 0.95), glance * 0.5);
	float glitter = smoothstep(0.735, 0.80, c * 0.6 + b * 0.5) * smoothstep(2.0, 10.0, s) * smoothstep(90.0, 20.0, far);
	ALBEDO = mix(col, vec3(1.0), foam);
	EMISSION = vec3(1.0, 0.97, 0.85) * glitter * 0.8 + foam * vec3(0.12);
	ALPHA = clamp(max(max(clear, foam * 0.92), glance * 0.8), 0.0, 1.0);
	ROUGHNESS = mix(0.12, 0.9, foam);
	SPECULAR = 0.5;
}
