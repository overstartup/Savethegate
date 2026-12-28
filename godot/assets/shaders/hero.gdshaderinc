// The ready-made heroes. Their cloth takes the player's color, so a hero matches
// its land; skin, hair, leather, wood, gold and steel keep their own.
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform vec3 glow : source_color = vec3(1.0);
uniform bool detailed = false;  // has shading of its own in its picture: keep it, and glow less at the edges
uniform float magic = 0.0;     // 1 = a staff or wand, which shines
uniform float life = 1.0;      // 0 = fallen
uniform float frost = 0.0;     // 1 = frozen by an Ice trap
uniform float flash = 0.0;     // white hit flash
uniform float collar = -100.0; // height at which a cape hangs; nothing else waves
uniform bool flutter = false;  // wings
uniform float corrupt = 0.0;   // 1 = an enemy: dark crystal, glowing edges
uniform float wind = 0.0;      // 0 standing .. 1 running

vec3 hue_sat_value(vec3 c) {
	float high = max(c.r, max(c.g, c.b));
	float span = high - min(c.r, min(c.g, c.b));
	float hue = 0.0;
	if (span > 0.0001) {
		if (high == c.r) hue = mod((c.g - c.b) / span, 6.0);
		else if (high == c.g) hue = (c.b - c.r) / span + 2.0;
		else hue = (c.r - c.g) / span + 4.0;
	}
	return vec3(hue * 60.0, high > 0.0 ? span / high : 0.0, high);
}

#ifdef BODY // follows the bones, see EnemyFigure._bend
uniform sampler2D bones : filter_nearest, repeat_disable;

mat4 bone(uint which) {
	int row = int(which);
	return transpose(mat4(texelFetch(bones, ivec2(0, row), 0), texelFetch(bones, ivec2(1, row), 0), texelFetch(bones, ivec2(2, row), 0), vec4(0.0, 0.0, 0.0, 1.0)));
}
#endif

void vertex() {
#ifdef BODY
	mat4 pose = bone(BONE_INDICES.x) * BONE_WEIGHTS.x + bone(BONE_INDICES.y) * BONE_WEIGHTS.y + bone(BONE_INDICES.z) * BONE_WEIGHTS.z + bone(BONE_INDICES.w) * BONE_WEIGHTS.w;
	VERTEX = (pose * vec4(VERTEX, 1.0)).xyz;
	NORMAL = mat3(pose) * NORMAL;
	TANGENT = mat3(pose) * TANGENT;
	BINORMAL = mat3(pose) * BINORMAL;
#endif
	float hang = collar > -50.0 ? max(collar - VERTEX.y, 0.0) : 0.0;
	float wave = 0.5 + 0.5 * sin(TIME * mix(1.8, 9.0, wind) - hang * 3.5 + VERTEX.x * 1.5);
	VERTEX.z -= hang * (mix(0.1, 0.3, wind) * wave + mix(-0.16, 0.35, wind)) * life * (1.0 - frost); // only away from the legs
	if (flutter) VERTEX.z += abs(VERTEX.x) * (0.1 + 0.45 * sin(TIME * 16.0)) * life * (1.0 - frost);
}

void fragment() {
	vec3 col = texture(skin, UV).rgb;
	vec3 look = hue_sat_value(pow(col, vec3(1.0 / 2.2)));
	bool natural = look.x > 8.0 && look.x < 52.0; // skin to gold
	float cloth = natural ? 0.0 : smoothstep(0.22, 0.34, look.y);
	col = mix(col, glow * (detailed ? 0.03 + 2.8 * look.z * look.z : 0.25 + 0.95 * look.z * look.z), cloth);

	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col = mix(col * mix(0.45, 1.0, life), vec3(0.22, 0.46, 0.62), frost * 0.75);
	col = mix(col, glow * (0.10 + 0.9 * dot(col, vec3(0.35, 0.5, 0.15))), corrupt * 0.62);
	ALBEDO = mix(col, vec3(1.0), flash);
	NORMAL_MAP = texture(relief, UV).rgb;
	ROUGHNESS = mix(0.8, 0.15, frost);
	EMISSION = (mix(glow, vec3(1.0), 0.3) * rim * (detailed ? 0.22 : 0.55) + glow * magic * 0.7 + glow * rim * corrupt * 1.6) * life * (1.0 - frost)
		+ vec3(0.2, 0.5, 0.75) * frost * (0.04 + rim) + vec3(flash * 0.3);
}
