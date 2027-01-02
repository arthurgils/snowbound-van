shader_type spatial;

uniform sampler2D reflection : source_color, filter_linear, repeat_disable;
uniform float planar_weight = 0.0;
uniform float phase = 0.0;
uniform bool noise_enabled = true;
uniform bool normals_enabled = true;
uniform bool roughness_enabled = true;
uniform vec3 shallows : source_color = vec3(0.23, 0.63, 0.69);
uniform vec3 depths : source_color = vec3(0.035, 0.22, 0.30);
varying vec2 position_xz;

void vertex() {
	position_xz = VERTEX.xz;
}

void fragment() {
	vec2 p = position_xz;
	float height = sin(dot(p, vec2(0.8, 2.4)) + phase * 3.0) + 0.46 * sin(dot(p, vec2(1.7, -5.2)) - phase * 5.0);
	vec2 wave = vec2(cos(dot(p, vec2(3.6, 1.1)) + height + phase * 2.0), sin(p.y * 8.2 + height * 2.0 - phase * 4.0));
	float edge = smoothstep(0.64, 1.0, UV.x);
	vec3 water = mix(depths, shallows, edge * 0.87);
	if (noise_enabled) {
		water *= 1.0 + height * 0.055;
	}
	if (normals_enabled) {
		NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(wave.x, 0.0, wave.y) * 0.018);
	}
	float ice = smoothstep(0.975, 0.998, UV.x + height * 0.009);
	ALBEDO = mix(water, vec3(0.68, 0.84, 0.91), ice);
	ROUGHNESS = roughness_enabled ? mix(0.09 + 0.022 * height, 0.46, ice) : 0.24;
	SPECULAR = 0.58;
	if (planar_weight > 0.0) {
		// The reflected camera has its local up axis flipped to keep a right-handed basis.
		vec2 uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y);
		if (normals_enabled) {
			uv += wave * vec2(0.0013, 0.0032);
		}
		float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 4.0);
		float amount = planar_weight * (0.34 + 0.57 * fresnel) * (1.0 - ROUGHNESS) * (1.0 - ice);
		EMISSION = texture(reflection, uv).rgb * amount * vec3(0.74, 0.91, 1.0);
		ALBEDO *= 1.0 - amount;
		SPECULAR *= 1.0 - planar_weight;
	}
}
