shader_type spatial;
// The rift: a sunken road on a ridge with cliffs on both sides, lit by moving light from the surface.
// Bends like Game.road_x, sinks like Game.height.
uniform float bend = 3.0;
uniform float sink = 1.0;
uniform float road = 4.2;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying float drop;
float height(float z) { return -2.0 * sink * (clamp((-24.0 - z) / 5.0, 0.0, 1.0) + clamp((-57.0 - z) / 5.0, 0.0, 1.0)); }
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float off = abs(world.x - sin(world.z * 0.06) * bend);
	float torn = textureLod(noise, world.xz * 0.045, 0.0).r * 3.0 + textureLod(noise, world.xz * 0.16, 0.0).r;
	drop = smoothstep(0.0, 3.4, off - 6.5 - torn * 0.45);
	VERTEX.y += height(world.z) - 13.0 * drop + smoothstep(5.2, 6.9, off) * (0.25 + 0.3 * sin(world.z * 0.7)) * (1.0 - drop);
	world.y = VERTEX.y;
}
float caustic(vec2 p) {
	float t = TIME * 0.35;
	float a = texture(noise, p * 0.09 + vec2(t * 0.05, t * 0.03)).r;
	float b = texture(noise, p * 0.11 - vec2(t * 0.04, -t * 0.05)).r;
	return pow(max(1.0 - abs(a - b) * 3.2, 0.0), 7.0);
}
void fragment() {
	float big = texture(noise, world.xz * 0.03).r;
	float small = texture(noise, world.xz * 0.2).r;
	float fine = texture(noise, world.xz * 0.7).r;
	float off = world.x - sin(world.z * 0.06) * bend;
	float side = abs(off);
	// sea floor: turquoise in the middle, violet and dark towards the edge, as in the stage picture
	vec3 sand = mix(vec3(0.010, 0.060, 0.072), vec3(0.028, 0.135, 0.130), big * 0.5 + small * 0.5);
	sand = mix(sand, vec3(0.018, 0.018, 0.062), smoothstep(2.8, 6.6, side + (small - 0.5) * 3.0));
	sand *= 0.8 + 0.4 * fine;
	// old flagstones, half buried
	vec2 tile = vec2(off / 1.25, world.z / 1.0);
	tile.x += 0.5 * mod(floor(tile.y), 2.0);
	vec2 cell = floor(tile);
	float luck = fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5);
	vec2 q = abs(fract(tile) - 0.5) + (small - 0.5) * 0.09;
	float stone_here = 1.0 - smoothstep(0.38, 0.45, max(q.x, q.y));
	stone_here *= step(0.22, luck) * (1.0 - smoothstep(road - 1.0, road + 0.6, side + (small - 0.5) * 3.0)) * smoothstep(0.2, 0.4, big + luck * 0.35);
	vec3 stone = mix(vec3(0.025, 0.085, 0.10), vec3(0.075, 0.19, 0.19), luck * 0.6 + fine * 0.5);
	vec3 col = mix(sand, stone, stone_here * 0.95);
	// cliffs
	vec3 flat_normal = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	float steep = smoothstep(0.04, 0.3, drop);
	float strata = texture(noise, vec2(world.z * 0.05 + world.x * 0.05, world.y * 0.16)).r;
	vec3 rock = mix(vec3(0.012, 0.022, 0.06), vec3(0.06, 0.16, 0.23), strata * strata * 1.6) * mix(1.0, 0.25, smoothstep(0.3, 1.0, drop));
	NORMAL = normalize(mix(NORMAL, flat_normal, steep));
	ALBEDO = mix(col, rock, steep);
	float light = caustic(world.xz) * (1.0 - steep);
	EMISSION = vec3(0.3, 0.9, 0.85) * light * 0.085 + vec3(0.004, 0.050, 0.048) * (1.0 - smoothstep(0.0, 5.4, side)) * (1.0 - steep);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
