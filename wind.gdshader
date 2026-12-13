shader_type spatial;
render_mode cull_disabled;

uniform vec3 base_color : source_color = vec3(0.30, 0.34, 0.12);
uniform vec3 tip_color : source_color = vec3(0.72, 0.70, 0.34);
uniform float strength = 0.22;
uniform float speed = 1.6;
varying vec3 tint;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * speed + wp.x * 0.35 + wp.z * 0.22);
	float g = sin(TIME * speed * 2.3 + wp.x * 0.9) * 0.35;
	float bend = UV.y * UV.y;
	VERTEX.x += (s + g) * strength * bend;
	VERTEX.z += s * 0.5 * strength * bend;
	tint = COLOR.rgb;
}

void fragment() {
	ALBEDO = mix(base_color, tip_color, UV.y) * tint;
	ROUGHNESS = 1.0;
}
