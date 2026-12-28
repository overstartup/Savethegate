shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// The dark line around characters, as in the drawings. Same width on screen near and far.
uniform vec3 color : source_color = vec3(0.03, 0.03, 0.07);
uniform float width = 0.0022;
void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 way = (PROJECTION_MATRIX * vec4(MODELVIEW_NORMAL_MATRIX * NORMAL, 0.0)).xy;
	way.x *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	way = normalize(way + vec2(1e-5));
	clip.xy += way * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * width * clip.w * 2.0;
	POSITION = clip;
}
void fragment() { ALBEDO = color; }
