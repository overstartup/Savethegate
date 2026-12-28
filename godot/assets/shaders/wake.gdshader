shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Foam around whoever stands in the water, with rings that run outward.
instance uniform float strong = 1.0;
instance uniform float phase = 0.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = atan(q.y, q.x);
	float torn = 0.05 * sin(a * 5.0 + TIME * 2.0 + phase) + 0.03 * sin(a * 11.0 - TIME * 3.0);
	float collar = smoothstep(0.13, 0.02, abs(r + torn - 0.46));
	float ripple = fract(TIME * 0.8 + phase);
	float running = smoothstep(0.05, 0.0, abs(r + torn * 0.5 - 0.46 - ripple * 0.5)) * (1.0 - ripple) * 0.7;
	ALBEDO = vec3(0.94, 1.0, 1.0);
	ALPHA = clamp(collar * 0.8 + running, 0.0, 1.0) * strong * step(r, 0.99);
}
