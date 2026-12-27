shader_type sky;
// Night until the room is crossed, then a sun coming up behind three ridges.
// Every wave count is whole, so the ridges meet behind the player.

uniform float dawn : hint_range(0.0, 1.0) = 0.0;
uniform vec3 night : source_color = vec3(0.045, 0.049, 0.083);
uniform vec3 zenith : source_color = vec3(0.27, 0.34, 0.56);
uniform vec3 horizon : source_color = vec3(0.98, 0.66, 0.44);
uniform vec3 sun : source_color = vec3(1.0, 0.95, 0.78);
uniform vec3 far_ridge : source_color = vec3(0.66, 0.43, 0.44);
uniform vec3 near_ridge : source_color = vec3(0.13, 0.13, 0.24);

float ridge(float around, float layer) {
	return 0.045 - 0.075 * layer
			+ 0.026 * sin(around * 5.0 + layer * 2.1)
			+ 0.015 * sin(around * 13.0 + layer * 4.7)
			+ 0.006 * sin(around * 34.0 + layer * 1.3);
}

void sky() {
	float height = mix(-0.02, 0.2, dawn);
	vec3 sun_way = vec3(0.0, sin(height), -cos(height));
	float facing = max(dot(EYEDIR, sun_way), 0.0);
	vec3 colour = mix(horizon, zenith, smoothstep(0.0, 0.75, EYEDIR.y));
	colour += sun * (0.35 * pow(facing, 24.0) + 0.1 * pow(facing, 4.0));
	colour = mix(colour, sun * 1.3, smoothstep(0.9985, 0.9988, facing));
	float around = atan(EYEDIR.x, -EYEDIR.z);
	for (int i = 0; i < 3; i++) {
		float layer = float(i);
		float top = ridge(around, layer);
		vec3 rock = mix(far_ridge, near_ridge, layer / 2.0);
		// Mist gathers at the foot of each ridge.
		rock = mix(rock, horizon, 0.3 * smoothstep(0.0, 0.25, top - EYEDIR.y) * (1.0 - layer / 2.0));
		colour = mix(colour, rock, smoothstep(top + 0.0015, top - 0.0015, EYEDIR.y));
	}
	COLOR = mix(night, colour, dawn);
}
