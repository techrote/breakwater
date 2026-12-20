shader_type canvas_item;
render_mode unshaded;

uniform vec4 shoal : source_color;
uniform vec4 abyss : source_color;
uniform vec4 wave_light : source_color;
uniform vec4 sky_light : source_color;
uniform sampler2D wave_profile : filter_nearest, repeat_disable;
uniform float water_clock;
uniform float wave_origin;
uniform float reflection_x;
uniform float reflection_strength = 1.0;
uniform float wind = 0.5;

varying vec2 water_pos;
varying float depth_below_edge;
varying float face;
varying float crown;

void vertex() {
	// One persistent strip. The CPU uploads only the analytic crest, slope and
	// curvature in a 220 x 1 float texture when the rounded profile changes.
	vec3 crest = texelFetch(wave_profile, ivec2(int(UV.x), 0), 0).rgb;
	VERTEX.y = mix(crest.r, VERTEX.y, UV.y);
	water_pos = vec2(VERTEX.x + wave_origin, VERTEX.y);
	depth_below_edge = VERTEX.y - crest.r;
	face = crest.g;
	crown = crest.b;
}

void fragment() {
	vec2 p = floor(water_pos) + vec2(0.5);
	float d = floor(max(0.0, depth_below_edge));
	float t = water_clock;
	float a = p.x * 0.105 + p.y * 0.143 + t * 1.25;
	float b = p.x * 0.153 - p.y * 0.082 - t * 1.18;
	float ripple = sin(p.x * 0.15 + p.y * 0.39 + t * (1.7 + wind) + 0.86 * sin(a));
	float wake = sin(p.x * 0.043 + t * 0.88 + d * 0.061);

	// Warm reflected face over dense blue shadow, with compressed depth bands.
	float absorption = 1.0 - exp2(-d / 45.0);
	absorption = floor(absorption * 28.0 + 0.5) / 28.0;
	vec3 tint = mix(shoal.rgb, abyss.rgb, absorption);
	float side = smoothstep(-0.68, 0.57, face + 0.19 * wake);
	tint = mix(tint, abyss.rgb, 0.29 * (1.0 - side) * exp2(-d / 35.0));

	// Interference and light attenuation make the visible upper layer legible;
	// the low amplitude keeps it separate from bright foam and hazard markers.
	float veins = 1.0 - abs(sin(a + 0.78 * sin(b)) + 0.42 * sin(b));
	float caustic = smoothstep(0.82, 0.98, veins) * exp2(-d / 30.0);
	float ribbons = smoothstep(0.63, 0.96, ripple) * exp2(-d / 22.0);
	tint += wave_light.rgb * (0.093 * caustic + 0.067 * ribbons);

	// Off-axis reflected light follows the slope and rolls back into shadow.
	float fresnel = exp2(-d / 9.0) * (0.38 + 0.62 * side);
	float curl = smoothstep(0.02, 0.55, crown) * exp2(-abs(d - 3.0) / 5.0);
	float facets = 0.70 + 0.30 * sin(p.x * 0.195 + t * 1.9 + 0.64 * sin(b));
	tint = mix(tint, wave_light.rgb, min(0.58, 0.43 * fresnel * facets + 0.24 * curl));

	// Narrow warm streaks under the sky light, scattered by wind across the
	// forward-lit face. Rough water breaks up the glitter into shorter dashes.
	float wind_skew = 10.0 * wake + 4.0 * (wind + 0.35) * sin(a) + 0.16 * d;
	float path = 1.0 - smoothstep(11.0, 57.0 + 0.2 * d, abs(p.x - reflection_x + wind_skew));
	float facets_lit = smoothstep(0.43 + 0.28 * wind, 0.99, ripple + 0.35 * sin(b));
	float sparkle = path * path * exp2(-d / 32.0) * facets_lit * (0.27 + 0.73 * side);
	tint = mix(tint, sky_light.rgb, min(0.84, 0.93 * sparkle * reflection_strength));
	COLOR = vec4(clamp(tint, vec3(0.0), vec3(1.0)), 1.0);
}
