shader_type spatial;
// Grass with a worn road down the middle. The road bends like Game.road_x.
uniform float bend = 3.0;
uniform float road = 3.4;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 grass_a : source_color = vec3(0.20, 0.42, 0.13);
uniform vec3 grass_b : source_color = vec3(0.33, 0.55, 0.18);
uniform vec3 dirt_a : source_color = vec3(0.47, 0.33, 0.21);
uniform vec3 dirt_b : source_color = vec3(0.62, 0.47, 0.31);
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float big = texture(noise, world.xz * 0.035).r;
	float small = texture(noise, world.xz * 0.21).r;
	float off = abs(world.x - sin(world.z * 0.06) * bend);
	float edge = smoothstep(road - 0.5, road + 0.5, off + (small - 0.5) * 2.2);
	vec3 dirt = mix(dirt_a, dirt_b, small);
	dirt *= mix(0.86, 1.0, smoothstep(0.0, 0.5, abs(off - 1.1)));
	vec3 grass = mix(grass_a, grass_b, smoothstep(0.3, 0.7, big * 0.7 + small * 0.3));
	ALBEDO = mix(dirt, grass, edge);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
