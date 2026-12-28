shader_type spatial;
// Beach and sea floor in one: dry sand, wet sand at the waterline, ripples and dancing light under water.
#include "shore.gdshaderinc"
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world.y = floor_at(world.xz);
	VERTEX.y = world.y;
	float e = 0.4;
	NORMAL = normalize(vec3(floor_at(world.xz - vec2(e, 0.0)) - floor_at(world.xz + vec2(e, 0.0)), 2.0 * e, floor_at(world.xz - vec2(0.0, e)) - floor_at(world.xz + vec2(0.0, e))));
}
float caustic(vec2 p) {
	float a = texture(noise, p * 0.075 + TIME * vec2(0.018, 0.011)).r;
	float b = texture(noise, p * 0.092 - TIME * vec2(0.014, -0.017)).r;
	return pow(max(1.0 - abs(a - b) * 3.4, 0.0), 6.0);
}
void fragment() {
	float big = texture(noise, world.xz * 0.02).r;
	float small = texture(noise, world.xz * 0.16).r;
	float fine = texture(noise, world.xz * 0.5).r;
	float s = out_at(world.xz);
	vec3 col = mix(vec3(0.62, 0.38, 0.16), vec3(0.80, 0.56, 0.28), big * 0.45 + small * 0.55);
	col *= 0.94 + 0.12 * fine;
	col *= 1.0 + 0.10 * sin((s + small * 1.6) * 7.0) * smoothstep(0.3, 0.6, big); // wind and water draw ripples
	float grass = smoothstep(0.9, 1.6, world.y + (small - 0.5) * 1.2);
	col = mix(col, mix(vec3(0.10, 0.26, 0.05), vec3(0.24, 0.42, 0.08), fine), grass * 0.9);
	float reach = s + 0.8 * sin(TIME * 0.7 - 0.7) + (small - 0.5) * 1.0; // the last wave leaves the sand dark
	float wet = smoothstep(-1.5, -0.6, reach);
	col = mix(col, col * vec3(0.66, 0.58, 0.52), wet);
	float under = smoothstep(0.0, 1.6, s);
	ALBEDO = col;
	EMISSION = vec3(0.75, 1.0, 0.85) * caustic(world.xz) * under * 0.30;
	ROUGHNESS = mix(0.95, 0.35, wet * (1.0 - under));
	SPECULAR = 0.3 * wet;
}
