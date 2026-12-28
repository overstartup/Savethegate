shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A shaft of light from the surface.
void fragment() {
	float side = smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x);
	float a = side * smoothstep(1.0, 0.1, UV.y) * (0.6 + 0.4 * sin(TIME * 0.5 + NODE_POSITION_WORLD.z * 2.0));
	ALBEDO = vec3(0.35, 0.8, 0.95) * a * 0.16;
}
