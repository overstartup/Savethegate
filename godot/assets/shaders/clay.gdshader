shader_type spatial;
// Everything sculpted by tools/clay.py: color in COLOR.rgb (sRGB), glow in COLOR.a, shine in UV.x.
instance uniform float flash = 0.0;
instance uniform float frost = 0.0;
instance uniform float charge = 0.0; // an attack is coming: the glowing parts shine
uniform float sway = 0.0;            // kelp and anemones in the current
varying vec4 paint;
void vertex() {
	paint = COLOR;
	if (sway > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX.x += sin(TIME * 1.1 + w.x * 0.5 + w.z * 0.4 + VERTEX.y * 1.3) * VERTEX.y * VERTEX.y * sway;
	}
}
void fragment() {
	vec3 col = pow(paint.rgb, vec3(2.2));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col = mix(col, vec3(0.25, 0.55, 0.8), frost * 0.7);
	ALBEDO = mix(col, vec3(1.0), flash);
	EMISSION = col * paint.a * (1.3 + charge * 1.1) + col * rim * 0.9 + vec3(0.1, 0.3, 0.38) * rim * 0.35 + vec3(flash * 0.1) + vec3(0.1, 0.25, 0.35) * frost * rim;
	ROUGHNESS = mix(0.95, 0.28, UV.x);
	SPECULAR = 0.25 + 0.35 * UV.x;
}
