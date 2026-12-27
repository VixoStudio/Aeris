layout(std140) uniform AerisFrame {
    mat4 Projection;
    mat4 InverseProjection;
    mat4 View;
    mat4 InverseView;
    // xyz camera position, w time in seconds
    vec4 CameraTime;
    // rain intensity, snow cover, wet ground, puddles
    vec4 Effects;
    // width, height, splashes enabled, wind
    vec4 Screen;
    // daylight, render distance radius, snow density, mode ordinal
    vec4 Environment;
    // mesh origin x, unused, mesh origin z, unused
    vec4 MeshOrigin;
    // quality, blizzard, splash density, ripple visibility
    vec4 Performance;
    // sunlight, sun rays, dew, dust density
    vec4 Atmosphere;
    // dust light, unused, sun height, dust size
    vec4 Climate;
    // sakura density, size, ground lifetime, wind
    vec4 SakuraMotion;
    // sakura hue, saturation, pink tint, flutter
    vec4 SakuraAppearance;
    // eclipse darkness, corona, stars, cosmic dust
    vec4 EclipseSettings;
    // meteor rate, brightness, trail length, stars
    vec4 MeteorSettings;
    // meteor debris, size, size variation, proximity
    vec4 MeteorDetails;
    // blood moon size, glow, sky redness, cloud amount
    vec4 BloodSky;
    // red mist, ground tint, embers, moon height
    vec4 BloodWorld;
    // meteor fog, fog proximity, sky glow, nebula
    vec4 MeteorAtmosphere;
    // aurora intensity, coverage, speed, hue
    vec4 AuroraSettings;
    // aurora stars, horizon glow, waves, ground tint
    vec4 AuroraLook;
    // rain lightning toggle, storm lightning rate, reserved, reserved
    vec4 WeatherExtras;
    // nebula density, hue, speed, stars
    vec4 NebulaSettings;
    // nebula comets, core glow, cosmic dust, contrast
    vec4 NebulaLook;
    // galaxy band, hue, tilt, stars
    vec4 GalaxySettings;
    // galaxy planet, comets, nebula, brightness and dust
    vec4 GalaxyLook;
    // black hole size, disk, lensing, jets
    vec4 BlackHoleSettings;
    // black hole stars, disk hue, spin, cosmic dust
    vec4 BlackHoleLook;
    // storm clouds, rain, wind, lightning
    vec4 StormSettings;
    // storm lens droplets, fog, cool tint, gloom
    vec4 StormLook;
    // inferno ash, embers, smoke, afterglow
    vec4 InfernoSettings;
    // inferno cracks, heat shimmer, wind, fog
    vec4 InfernoLook;
    // summer clouds, sun, rays, pollen
    vec4 SummerSettings;
    // summer fireflies, rainbow, wind, warm tint
    vec4 SummerLook;
    // global cloud coverage, fog density, god rays, lens droplets
    vec4 GlobalFx;
    // fireflies, bloom strength, vignette strength, saturation
    vec4 GlobalFx2;
    // bloom enabled, vignette enabled, warmth, contrast
    vec4 GlobalFlags;
    // x = night terrain fill strength (0..1), yzw reserved
    vec4 ExtraFx;
    // synthwave: sun size, stripes, glow, stars
    vec4 SynthA;
    // synthwave: horizon, grid, speed, world tint
    vec4 SynthB;
    // synthwave: dust, neon waves, reserved, reserved
    vec4 SynthC;
    // solar: size, flares, corona, clouds
    vec4 SolarSettings;
    // solar: heat, rays, gold, dust
    vec4 SolarLook;
    // solar: loops, sky warmth, reserved, reserved
    vec4 SolarC;
    // void: ring, hue, depth, runes
    vec4 VoidA;
    // void: stars, fog, ground, pulse
    vec4 VoidB;
    // void: orbs, spokes, reserved, reserved
    vec4 VoidC;
    // planet: size, bands, rings, hue
    vec4 PlanetA;
    // planet: moons, stars, nebula, tilt
    vec4 PlanetB;
    // planet: dust, atmosphere, reserved, reserved
    vec4 PlanetC;
    // frost: halo, crystals, sparkle, haze
    vec4 FrostSettings;
    // frost: sun, hue, clouds, ground
    vec4 FrostLook;
    // frost: dust, aurora ribbons, reserved, reserved
    vec4 FrostC;
    // addon shaders: grade, god rays, fog, lens droplets
    vec4 ShaderFlagsA;
    // addon shaders: wet SSR, fireflies, stars, aurora
    vec4 ShaderFlagsB;
    // addon shaders: nebula, grid enabled, grid strength, reserved
    vec4 ShaderFlagsC;
    // addon strength: wet, stars, aurora, nebula
    vec4 AddonStrength;
    // rain lens drops, storm lens drops, reserved, reserved
    vec4 DropsParams;
};

bool isMode(float mode) {
    return abs(Environment.w - mode) < 0.5;
}

float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

float hash21(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float hash31(vec3 p) {
    p = fract(p * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}

float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm2(vec2 p, int octaves) {
    float sum = 0.0;
    float amp = 0.5;
    float norm = 0.0;
    mat2 rot = mat2(0.80, 0.60, -0.60, 0.80);
    vec2 q = p;
    for (int i = 0; i < 6; i++) {
        if (i >= octaves) {
            break;
        }
        sum += noise2(q) * amp;
        norm += amp;
        q = rot * q * 2.03 + vec2(17.3, 9.1);
        amp *= 0.5;
    }
    return sum / max(norm, 0.0001);
}

float noise3(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float n000 = hash31(i);
    float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
    float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
    float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
    float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
    float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
    float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
    float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
    return mix(mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
               mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y), f.z);
}

float fbm3(vec3 p, int octaves) {
    float sum = 0.0;
    float amp = 0.5;
    float norm = 0.0;
    vec3 q = p;
    for (int i = 0; i < 6; i++) {
        if (i >= octaves) {
            break;
        }
        sum += noise3(q) * amp;
        norm += amp;
        q = q * 2.03 + vec3(7.1, 13.7, 3.3);
        amp *= 0.5;
    }
    return sum / max(norm, 0.0001);
}

vec3 hsv2rgb(float h, float s, float v) {
    vec3 k = clamp(abs(fract(h + vec3(0.0, 0.6666667, 0.3333333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
    return v * mix(vec3(1.0), k, s);
}

float luma(vec3 c) {
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// Cube-face projection keeps tiny stars round and evenly sized across the whole sky.
vec2 dirToUv(vec3 n) {
    vec3 a = abs(n);
    vec2 uv;
    float face;
    if (a.x >= a.y && a.x >= a.z) {
        uv = n.zy / max(a.x, 0.0001);
        face = n.x > 0.0 ? 0.0 : 1.0;
    } else if (a.y >= a.z) {
        uv = n.xz / max(a.y, 0.0001);
        face = n.y > 0.0 ? 2.0 : 3.0;
    } else {
        uv = n.xy / max(a.z, 0.0001);
        face = n.z > 0.0 ? 4.0 : 5.0;
    }
    return uv * 0.5 + 0.5 + vec2(face * 3.7, face * 5.3);
}

int octaveCount() {
    return Performance.x < 0.5 ? 3 : (Performance.x < 1.5 ? 4 : 5);
}
