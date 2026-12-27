shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_back;

uniform float charge : hint_range(0.0, 1.0) = 1.0;
varying vec3 tile_point;
varying vec3 tile_normal;

void vertex() {
	tile_point = VERTEX;
	tile_normal = NORMAL;
}

void fragment() {
	// BoxMesh packs six faces into one UV atlas. Measure the inlay in local metres.
	vec2 p = abs(tile_point.xz);
	float edge = max(p.x, p.y);
	float along = min(p.x, p.y);
	float heat = smoothstep(0.0, 0.8, 1.0 - charge);
	vec3 glow = mix(vec3(0.22, 0.84, 0.83), vec3(1.0, 0.23, 0.035), heat);
	vec3 stone = vec3(0.028, 0.058, 0.096);
	float trim;
	if (tile_normal.y > 0.5) {
		// Four lines shorten toward their centres to show time even without colour.
		float bevel = max(edge, (p.x + p.y + 0.09) * 0.5);
		float width = max(0.002, fwidth(bevel));
		float line = 1.0 - smoothstep(0.006, 0.006 + width, abs(bevel - 0.45));
		float countdown = 1.0 - smoothstep(0.36 * charge, 0.36 * charge + 0.012, along);
		float rivet = 1.0 - smoothstep(0.02, 0.02 + width, dot(abs(p - vec2(0.428)), vec2(1.0)));
		trim = max(line * (0.16 + 0.84 * countdown), rivet);
		stone += vec3(0.066, 0.12, 0.15) * (1.0 - smoothstep(0.405, 0.45, bevel));
		stone *= 1.0 - 0.28 * smoothstep(0.485, 0.495, edge);
	} else {
		trim = 0.65 * (1.0 - smoothstep(0.007, 0.012, abs(tile_point.y - 0.03)));
	}
	ALBEDO = stone;
	ROUGHNESS = 0.68;
	EMISSION = stone * 0.52 + glow * (trim * 1.6 + 0.055);
	ALPHA = sqrt(charge);
}
