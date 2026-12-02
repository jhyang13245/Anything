shader_type canvas_item;
// 화면 전체에 얹는 종이 결 + 은은한 가장자리 그늘(비네트) + 따뜻한 색감.
// 코드로 그린 평면 그림을 종이에 칠한 것처럼 보이게 한다.

uniform float grain_strength = 0.05;
uniform float vignette_strength = 0.15;
uniform float tint_strength = 0.035;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	// 세로 화면이므로 가로세로 비율을 맞춰 둥근 비네트를 만든다
	vec2 q = (uv - vec2(0.5)) * vec2(0.5625, 1.0) * 1.6;
	float vig = smoothstep(0.35, 1.05, length(q)) * vignette_strength;
	float paper = value_noise(uv * vec2(10.0, 18.0)) * 0.6 + value_noise(uv * vec2(55.0, 98.0)) * 0.4;
	paper += (hash(floor(FRAGCOORD.xy)) - 0.5) * 0.35;
	vec3 warm = vec3(1.0, 0.92, 0.78);
	vec3 dark = vec3(0.2, 0.11, 0.05);
	float grain_a = abs(paper - 0.5) * grain_strength;
	float total = tint_strength + vig + grain_a;
	vec3 col = (warm * tint_strength + dark * vig + mix(dark, vec3(1.0), step(0.5, paper)) * grain_a) / max(total, 0.0001);
	COLOR = vec4(col, clamp(total, 0.0, 0.5));
}
