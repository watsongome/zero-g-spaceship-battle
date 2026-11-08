shader_type spatial;
// River water: winding banks, flowing ripples, foam at the edges.
// The value-noise function is a common shader building block (hash-based noise).

uniform vec3 deep_color : source_color = vec3(0.03, 0.22, 0.38);
uniform vec3 shallow_color : source_color = vec3(0.12, 0.62, 0.68);
uniform vec3 sky_tint : source_color = vec3(0.85, 0.72, 0.62);
uniform float flow_speed = 1.5;
uniform float normal_strength = 1.2;  // 0 switches the ripple lighting off (cheaper)
uniform float meander_amplitude = 18.0;  // how far the river swings left and right
uniform float meander_length = 220.0;  // distance for one full S-bend
uniform float width_variation = 0.25;  // 0.25 = river is up to 25% wider or narrower

varying vec2 v_pos;


void vertex() {
	float bend = sin(VERTEX.z / meander_length * 6.2831) * meander_amplitude;
	float widen = 1.0 + width_variation * sin(VERTEX.z / (meander_length * 0.63) * 6.2831 + 1.7);
	float taper = smoothstep(0.0, 0.15, UV.y) * (1.0 - smoothstep(0.85, 1.0, UV.y));
	VERTEX.x = VERTEX.x * widen * mix(0.3, 1.0, taper) + bend;
}


float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}


float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}


// Ripples stretched along the flow direction (-Z) and scrolled over time.
float ripple(vec2 p) {
	vec2 q = vec2(p.x * 0.30, p.y * 0.10 - TIME * flow_speed * 0.10);
	return noise(q) * 0.65 + noise(q * 2.3 + vec2(7.1, 3.7 - TIME * 0.08)) * 0.35;
}


void fragment() {
	float edge = abs(UV.x * 2.0 - 1.0);  // 0 in the middle of the river, 1 at the bank
	float r = ripple(v_pos);

	if (normal_strength > 0.0) {
		float rx = ripple(v_pos + vec2(0.15, 0.0));
		float rz = ripple(v_pos + vec2(0.0, 0.15));
		vec3 n = normalize(vec3((r - rx) * normal_strength, 1.0, (r - rz) * normal_strength));
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	}

	float shallow = smoothstep(0.35, 1.0, edge + (r - 0.5) * 0.3);
	vec3 water = mix(deep_color, shallow_color, shallow);
	water += vec3(0.06) * smoothstep(0.62, 0.9, r);  // sparkles on the ripple tops

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	water = mix(water, sky_tint, fresnel * 0.5);  // reflects the warm sky at grazing angles

	float foam = smoothstep(0.78, 0.95, edge + (r - 0.5) * 0.2);
	ALBEDO = mix(water, vec3(1.0), foam * 0.8);
	float length_fade = smoothstep(0.0, 0.12, UV.y) * (1.0 - smoothstep(0.88, 1.0, UV.y));
	ALPHA = (1.0 - smoothstep(0.90, 1.0, edge)) * mix(0.88, 1.0, foam) * length_fade;
	ROUGHNESS = mix(0.08, 0.6, foam);
	SPECULAR = 0.7;
	METALLIC = 0.0;
}
