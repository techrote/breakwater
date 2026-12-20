shader_type canvas_item;
render_mode unshaded;

uniform vec4 shoal : source_color;
uniform vec4 abyss : source_color;
uniform vec4 wave_light : source_color;
uniform vec4 sky_light : source_color;
uniform float water_clock;
uniform float reflection_x;
uniform float reflection_strength = 1.0;

varying vec2 water_pos;
varying float depth_below_edge;
varying float face;

void vertex() {
	water_pos = VERTEX;
	depth_below_edge = UV.y;
	face = UV.x;
}

void fragment() {
	// Snap in the source viewport rather than the resizable Windows backbuffer.
	vec2 p = floor(water_pos) + vec2(0.5);
	float d = floor(max(0.0, depth_below_edge));
	float t = water_clock;
	// Beer-Lambert style attenuation; the last few bands are deliberately quantized.
	float absorption = 1.0 - exp2(-d / 54.0);
	absorption = floor(absorption * 24.0 + 0.5) / 24.0;
	vec3 tint = mix(shoal.rgb, abyss.rgb, absorption);

	// Two wavefront families pinch into narrow, animated caustic veins.
	float a = p.x * 0.099 + p.y * 0.142 + t * 1.45;
	float b = p.x * 0.163 - p.y * 0.093 - t * 1.13;
	float veins = 1.0 - abs(sin(a + 0.84 * sin(b)) + 0.46 * sin(b));
	float caustic = smoothstep(0.83, 0.99, veins) * exp2(-d / 36.0);
	float crossing = smoothstep(0.63, 0.98, sin(b + 0.27 * sin(a))) * smoothstep(0.35, 0.81, sin(a));
	tint += wave_light.rgb * (0.085 * caustic + 0.027 * crossing * (1.0 - absorption));

	// An oblique grazing strip follows the real analytic crest, including its slope.
	float grazing = exp2(-d / 12.0);
	float facing = 0.36 + 0.64 * smoothstep(-0.55, 0.58, face);
	float facets = 0.64 + 0.36 * sin(p.x * 0.181 + t * 2.1 + 0.75 * sin(a));
	tint = mix(tint, wave_light.rgb, 0.34 * grazing * facing * facets);

	// Specular sparkle, softer and rarer at depth. No screen read or texture taps.
	float sun_path = clamp(1.0 - abs(p.x - reflection_x + 12.0 * sin(p.y * 0.12 + t)) / (46.0 + 0.11 * d), 0.0, 1.0);
	float ripple = smoothstep(0.78, 0.99, sin(p.y * 0.41 + t * 1.30 + 1.8 * sin(p.x * 0.064 - t * 0.64)));
	float sparkle = sun_path * sun_path * exp2(-d / 29.0) * ripple * facing * reflection_strength;
	tint = mix(tint, sky_light.rgb, 0.77 * sparkle);
	COLOR = vec4(clamp(tint, vec3(0.0), vec3(1.0)), 1.0);
}
