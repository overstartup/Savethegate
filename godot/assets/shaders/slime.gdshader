shader_type spatial;
// A jelly ball: squash is set by the hop, the belly wobbles on its own.
uniform vec3 color : source_color = vec3(0.3, 0.8, 0.4);
uniform float squash = 0.0; // -1 stretched .. 1 flat
uniform float flash = 0.0;
varying float height;
void vertex() {
	height = VERTEX.y;
	float wide = 1.0 + squash * 0.45;
	VERTEX.y *= 1.0 - squash * 0.45;
	VERTEX.xz *= wide * (1.0 + 0.12 * smoothstep(0.5, 0.0, height) + 0.03 * sin(TIME * 7.0 + height * 9.0));
}
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(color * mix(0.45, 1.1, clamp(height, 0.0, 1.0)), vec3(1.0), flash);
	EMISSION = color * rim * 0.9 + vec3(flash * 0.3);
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
}
