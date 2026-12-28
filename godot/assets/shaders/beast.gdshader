shader_type spatial;
// Animated monsters from tools/beasts.py: color in COLOR.rgb (sRGB), glow in COLOR.a, shine in UV.x, resting place in UV.y and UV2.
instance uniform float flash = 0.0;
instance uniform float frost = 0.0;
instance uniform float charge = 0.0; // an attack is coming: the glowing parts shine
instance uniform float scales = 5.0; // size of the skin pattern
uniform sampler2D skin : filter_linear_mipmap, repeat_enable;
varying vec4 paint;
varying vec3 place;
void vertex() {
	paint = COLOR;
	place = vec3(UV2.x, UV.y, UV2.y);
}
void fragment() {
	vec3 col = pow(paint.rgb, vec3(2.2));
	float cells = texture(skin, vec2(place.x + place.z * 0.6, place.y) * scales * 0.2).r;
	float plain = clamp(paint.a * 4.0, 0.0, 1.0);
	col *= mix(mix(0.62, 1.32, cells), 1.0, plain);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col = mix(col, vec3(0.25, 0.55, 0.8), frost * 0.7);
	ALBEDO = mix(col * (1.0 - 0.75 * paint.a), vec3(1.0), flash); // light that glows and is lit as well burns to white
	EMISSION = col * paint.a * (0.95 + charge * 0.9) + col * (rim * 1.1 + charge * 0.25) + vec3(0.1, 0.3, 0.38) * rim * 0.45 + vec3(flash * 0.1) + vec3(0.1, 0.25, 0.35) * frost * rim;
	ROUGHNESS = mix(0.95, 0.26, UV.x) + (1.0 - cells) * 0.12;
	SPECULAR = 0.25 + 0.4 * UV.x;
}
