shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix;

uniform sampler2D contact_mask : filter_linear_mipmap, repeat_disable;
uniform vec2 origin;
uniform float span;
uniform vec3 tint : source_color = vec3(0.11, 0.20, 0.32);

void vertex() {
	// Both snow meshes share the valley's local XZ frame.
	UV = (VERTEX.xz - origin) / span;
}

void fragment() {
	ALBEDO = tint;
	ALPHA = texture(contact_mask, UV).r * 0.68;
}
