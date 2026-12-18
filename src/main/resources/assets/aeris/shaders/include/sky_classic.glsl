// Sunrise / dust, eclipse, meteor shower, blood moon, aurora and shared lightning highlights.

vec3 sunriseAtmosphere(vec3 color, float depth, vec2 uv) {
    bool sky = depth >= 0.999999;
    vec3 view = positionAt(uv, sky ? 0.9999 : depth);
    vec3 ray = normalize(mat3(InverseView) * normalize(view));
    vec3 world = (InverseView * vec4(view, 1.0)).xyz + CameraTime.xyz;
    float distance = sky ? Environment.y * 3.0 : length(view);

    if (isMode(4.0)) {
        float strength = Climate.x;
        vec3 gold = vec3(1.0, 0.73, 0.32);
        float horizon = exp(-abs(ray.y) * 24.0);
        if (sky) {
            vec3 upper = mix(vec3(0.15, 0.19, 0.28), vec3(0.32, 0.39, 0.49), strength);
            float streak = noise2(vec2(ray.x * 8.0 + ray.z * 4.0, ray.y * 3.0) + CameraTime.w * 0.002);
            return mix(upper, gold, horizon * (0.65 + 0.35 * strength))
                    + vec3(0.15, 0.12, 0.07) * pow(streak, 3.0) * exp(-abs(ray.y) * 3.0) * strength;
        }
        vec3 lit = 1.0 - exp(-color * (1.3 + strength));
        float edge = smoothstep(Environment.y * 0.40, Environment.y * 0.95, distance);
        return mix(mix(color, lit, strength), gold, edge * strength * 0.72);
    }

    float elevation = mix(0.025, 0.22, Climate.z) + sin(CameraTime.w * 0.008) * 0.008;
    vec3 sun = vec3(-cos(elevation), sin(elevation), 0.0);
    float toward = max(dot(ray, sun), 0.0);
    float strength = Atmosphere.x;
    float rayStrength = max(Atmosphere.y, GlobalFx.z * 0.85) * ShaderFlagsA.y;
    vec3 warm = vec3(1.0, 0.63, 0.27);
    if (sky) {
        float height = smoothstep(-0.04, 0.65, ray.y);
        vec3 dawn = mix(vec3(0.97, 0.62, 0.39), vec3(0.34, 0.60, 0.85), height);
        float clouds = noise2(vec2(ray.x * 5.0, ray.y * 17.0) + vec2(CameraTime.w * 0.003, 0.0));
        dawn = mix(dawn, vec3(0.93, 0.81, 0.69), smoothstep(0.55, 0.82, clouds) * 0.28);
        float disc = smoothstep(0.99948, 0.99966, toward);
        float halo = exp((toward - 1.0) * 110.0);
        color = mix(color, dawn, 0.85);
        color += warm * halo * strength * 0.42;
        color = mix(color, vec3(1.0, 0.96, 0.79), disc * (0.6 + 0.4 * strength));
    } else {
        vec3 lit = 1.0 - exp(-color * (1.4 + strength));
        lit = lit * vec3(1.06, 1.0, 0.91) + vec3(0.045, 0.028, 0.01) * strength;
        color = mix(color, lit, strength);
        float veil = (1.0 - exp(-distance * 0.004)) * strength;
        color = mix(color, vec3(0.96, 0.77, 0.53), veil * 0.32);
    }

    vec4 clip = Projection * View * vec4(sun, 0.0);
    if (clip.w > 0.0 && rayStrength > 0.0) {
        vec2 sunUv = clip.xy / clip.w * 0.5 + 0.5;
        if (all(greaterThan(sunUv, vec2(0.01))) && all(lessThan(sunUv, vec2(0.99)))) {
            float visibility = 0.0;
            for (int i = 0; i < 5; i++) {
                float a = float(i) * 6.28318 / 5.0;
                vec2 u = sunUv + vec2(cos(a), sin(a)) * 0.005;
                visibility += step(0.99999, texture(SceneDepth, u).r) * 0.2;
            }
            float shaft = 0.0;
            for (int i = 1; i <= 8; i++) {
                vec2 u = mix(uv, sunUv, float(i) / 9.0);
                shaft += step(0.99999, texture(SceneDepth, u).r) / 8.0;
            }
            float glare = pow(toward, 14.0) * visibility * rayStrength * strength;
            float facing = pow(max(dot(normalize(mat3(InverseView) * vec3(0.0, 0.0, -1.0)), sun), 0.0), 8.0);
            float forward = exp((toward - 1.0) * 22.0);
            color += warm * visibility * rayStrength * strength * facing * forward * (0.30 + shaft * 0.65);
            vec2 aspect = vec2(Screen.x / max(Screen.y, 1.0), 1.0);
            for (int i = 0; i < 3; i++) {
                vec2 ghost = mix(sunUv, vec2(0.5), 1.15 + float(i) * 0.34);
                float r = length((uv - ghost) * aspect);
                float disc = 1.0 - smoothstep(0.008, 0.016 + float(i) * 0.004, r);
                color += vec3(0.75, 0.82, 0.55) * disc * glare * 0.045;
            }
        }
    }
    return clamp(color, 0.0, 1.0);
}

vec3 eclipseColor(vec3 color, float depth) {
    bool sky = depth >= 0.999999;
    vec3 view = positionAt(texCoord, sky ? 0.9999 : depth);
    vec3 ray = normalize(mat3(InverseView) * normalize(view));
    float dark = EclipseSettings.x;
    if (sky) {
        float horizon = 1.0 - smoothstep(-0.04, 0.55, ray.y);
        vec3 night = mix(vec3(0.014, 0.016, 0.052), vec3(0.25, 0.14, 0.38), horizon);
        color = mix(color, night, 0.72 + 0.27 * dark);
        vec2 starUv = vec2(atan(ray.z, ray.x) * 92.0, asin(clamp(ray.y, -1.0, 1.0)) * 125.0);
        vec2 cell = floor(starUv);
        float seed = hash21(cell);
        vec2 star = fract(starUv) - vec2(hash21(cell + 17.0), hash21(cell + 41.0));
        float point = 1.0 - smoothstep(0.025, 0.105, length(star));
        float twinkle = 0.74 + 0.26 * sin(CameraTime.w * (1.2 + seed * 2.0) + seed * 41.0);
        color += vec3(0.66, 0.77, 1.0) * point * step(1.0 - EclipseSettings.z * 0.075, seed)
                * EclipseSettings.z * twinkle;
        vec3 center = normalize(vec3(-0.18, 0.48, -0.86));
        float angle = acos(clamp(dot(ray, center), -1.0, 1.0));
        float radius = 0.060;
        float disk = 1.0 - smoothstep(radius - 0.002, radius + 0.002, angle);
        float crown = exp(-pow((angle - radius) / 0.011, 2.0));
        float broad = exp(-max(angle - radius, 0.0) * 32.0) * (1.0 - disk);
        vec3 tangent = normalize(cross(center, vec3(0.0, 1.0, 0.0)));
        vec3 bitangent = cross(center, tangent);
        float azimuth = atan(dot(ray, bitangent), dot(ray, tangent));
        float rays = pow(0.5 + 0.5 * sin(azimuth * 19.0 + sin(azimuth * 7.0) * 1.5), 4.0);
        float spikes = exp(-max(angle - radius, 0.0) * 72.0) * rays;
        color += vec3(0.63, 0.49, 1.0) * (crown * 1.2 + broad * 0.18 + spikes * 0.7) * EclipseSettings.y;
        color = mix(color, vec3(0.003, 0.004, 0.014), disk);
    } else {
        float distance = length(view);
        vec3 shadow = color * vec3(0.64, 0.58, 0.85) * (1.0 - dark * 0.52);
        float haze = 1.0 - exp(-distance * 0.006);
        color = mix(color, shadow, dark * 0.92);
        color = mix(color, vec3(0.24, 0.16, 0.39), haze * dark * 0.31);
    }
    return clamp(color, 0.0, 1.0);
}

vec3 meteorColor(vec3 color, float depth) {
    bool sky = depth >= 0.999999;
    vec3 view = positionAt(texCoord, sky ? 0.9999 : depth);
    vec3 ray = normalize(mat3(InverseView) * normalize(view));
    if (sky) {
        float horizon = 1.0 - smoothstep(-0.05, 0.52, ray.y);
        vec3 night = mix(vec3(0.008, 0.018, 0.044), vec3(0.045, 0.067, 0.12), horizon);
        vec3 drift = vec3(CameraTime.w * 0.0008, 0.0, CameraTime.w * 0.0003);
        float field = noise3(ray * 5.2 + drift) * 0.62 + noise3(ray * 12.0 - drift * 1.4) * 0.38;
        float nebula = smoothstep(0.39, 0.73, field) * MeteorAtmosphere.w;
        vec3 nebulaColor = mix(vec3(0.060, 0.035, 0.13), vec3(0.022, 0.105, 0.15), field);
        night += nebulaColor * nebula * (0.30 + MeteorAtmosphere.z * 0.85);
        night += vec3(0.012, 0.022, 0.043) * MeteorAtmosphere.z * (0.55 + 0.45 * horizon);
        vec3 horizonFog = vec3(0.074, 0.094, 0.15) + nebulaColor * 0.22;
        night = mix(night, horizonFog, horizon * MeteorAtmosphere.x * 0.38);
        color = mix(color, night, 0.96);
        vec2 skyUv = vec2(atan(ray.z, ray.x), asin(clamp(ray.y, -1.0, 1.0)));
        vec2 starUv = skyUv * vec2(97.0, 132.0);
        vec2 cell = floor(starUv);
        float seed = hash21(cell);
        vec2 point = fract(starUv) - vec2(hash21(cell + 13.0), hash21(cell + 71.0));
        float star = 1.0 - smoothstep(0.025, 0.11, length(point));
        color += vec3(0.65, 0.75, 1.0) * star * step(1.0 - MeteorSettings.w * 0.085, seed)
                * MeteorSettings.w * (1.0 - nebula * 0.40)
                * (0.78 + 0.22 * sin(CameraTime.w * 1.3 + seed * 37.0));
    } else {
        color = mix(color, color * vec3(0.59, 0.69, 0.91), 0.74);
        vec3 world = (InverseView * vec4(view, 1.0)).xyz + CameraTime.xyz;
        float distance = length(view);
        float pockets = noise3(world * 0.034 + vec3(CameraTime.w * 0.006, 0.0, 0.0));
        float fogRange = mix(165.0, 32.0, MeteorAtmosphere.y);
        float fog = 1.0 - exp(-max(distance - 7.0, 0.0) / fogRange * MeteorAtmosphere.x * 1.8);
        fog = clamp(fog * mix(0.78, 1.18, pockets), 0.0, 0.84);
        vec3 fogColor = mix(vec3(0.055, 0.083, 0.14), vec3(0.095, 0.067, 0.17), pockets);
        color = mix(color, fogColor, fog);
    }
    return clamp(color, 0.0, 1.0);
}

vec3 bloodMoonColor(vec3 color, float depth) {
    bool sky = depth >= 0.999999;
    vec3 view = positionAt(texCoord, sky ? 0.9999 : depth);
    vec3 ray = normalize(mat3(InverseView) * normalize(view));
    float red = BloodSky.z;
    if (sky) {
        float horizon = 1.0 - smoothstep(-0.08, 0.62, ray.y);
        vec3 night = mix(vec3(0.030, 0.012, 0.022), vec3(0.21, 0.032, 0.048), horizon);
        night = mix(night, night * vec3(1.9, 0.60, 0.62), red * 0.70);
        vec3 drift = vec3(CameraTime.w * 0.0023, 0.0, CameraTime.w * 0.0008);
        float broad = noise3(ray * 5.5 + drift) * 0.60 + noise3(ray * 13.0 - drift * 1.4) * 0.29
                + noise3(ray * 28.0 + drift * 1.8) * 0.11;
        float cloud = smoothstep(0.47 - 0.20 * BloodSky.w, 0.82 - 0.18 * BloodSky.w, broad) * BloodSky.w;
        vec3 cloudColor = mix(vec3(0.11, 0.018, 0.028), vec3(0.33, 0.047, 0.056), broad) * (0.6 + red * 0.5);
        color = mix(night, cloudColor, cloud * 0.78);

        vec3 center = normalize(vec3(-0.52, mix(0.06, 0.58, BloodWorld.w), -0.78));
        vec3 tangent = normalize(cross(center, vec3(0.0, 1.0, 0.0)));
        vec3 bitangent = cross(center, tangent);
        float radius = mix(0.045, 0.145, BloodSky.x);
        vec2 diskUv = vec2(dot(ray, tangent), dot(ray, bitangent)) / radius;
        float radial = length(diskUv);
        float disk = 1.0 - smoothstep(0.985, 1.015, radial);
        float angle = acos(clamp(dot(ray, center), -1.0, 1.0));
        float aura = exp(-pow(max(angle - radius, 0.0) / max(radius, 0.01), 2.0) * 11.0) * (1.0 - disk) * BloodSky.y;
        color += vec3(0.55, 0.045, 0.064) * aura * 0.44;
        if (disk > 0.001) {
            float maria = noise2(diskUv * 2.8 + vec2(7.1, 2.3)) * 0.60
                    + noise2(diskUv * 6.5 - vec2(3.5, 8.2)) * 0.28
                    + noise2(diskUv * 16.0 + vec2(5.7, 4.9)) * 0.12;
            float crater = 0.0;
            for (int i = 0; i < 11; i++) {
                float id = float(i);
                vec2 c = vec2(hash21(vec2(id, 3.4)), hash21(vec2(id, 9.7))) * 1.55 - 0.775;
                float r = mix(0.055, 0.20, hash21(vec2(id, 17.2)));
                float d = length(diskUv - c);
                crater += exp(-pow((d - r) / max(r * 0.26, 0.01), 2.0)) * 0.055
                        - exp(-pow(d / max(r * 0.82, 0.01), 2.0)) * 0.14;
            }
            float limb = sqrt(max(0.0, 1.0 - radial * radial));
            float detail = clamp(0.50 + maria * 0.60 + crater, 0.18, 1.15);
            vec3 moon = vec3(0.96, 0.16, 0.18) * detail * (0.58 + 0.42 * limb) + vec3(0.25, 0.018, 0.028) * BloodSky.y;
            moon += vec3(0.18, 0.012, 0.014) * pow(max(dot(diskUv, vec2(-0.5, 0.6)), 0.0), 2.0);
            color = mix(color, moon, disk * (1.0 - cloud * 0.35));
        }
    } else {
        float distance = length(view);
        vec3 tinted = color * vec3(1.0 + BloodWorld.y * 0.10, 1.0 - BloodWorld.y * 0.38, 1.0 - BloodWorld.y * 0.31);
        color = mix(color, tinted, BloodWorld.y);
        float veil = 1.0 - exp(-distance * 0.007);
        color = mix(color, vec3(0.35, 0.045, 0.060) * red, veil * BloodWorld.x * 0.62);
    }
    return clamp(color, 0.0, 1.0);
}

vec3 auroraColor(vec3 color, float depth) {
    bool sky = depth >= 0.999999;
    vec3 view = positionAt(texCoord, sky ? 0.9999 : depth);
    vec3 ray = normalize(mat3(InverseView) * normalize(view));
    float intensity = AuroraSettings.x;
    float coverage = AuroraSettings.y;
    float speed = AuroraSettings.z;
    float hue = AuroraSettings.w + 0.08 * sin(ray.x * 3.0 + ray.z * 2.0 + CameraTime.w * 0.15);
    float waves = AuroraLook.z;
    float t = CameraTime.w * mix(0.28, 1.45, speed);
    vec3 green = vec3(0.22, 1.0, 0.66);
    vec3 teal = vec3(0.20, 0.82, 1.0);
    vec3 violet = vec3(0.66, 0.34, 1.0);
    vec3 palette = mix(green, teal, smoothstep(0.10, 0.55, hue));
    palette = mix(palette, violet, smoothstep(0.55, 0.98, hue));
    if (sky) {
        float elev = clamp(ray.y, -0.2, 1.0);
        float up = smoothstep(-0.02, 0.55, elev);
        vec3 night = mix(vec3(0.010, 0.020, 0.060), vec3(0.035, 0.075, 0.155), pow(max(elev, 0.0), 0.7));
        vec2 starUv = vec2(atan(ray.z, ray.x) * 94.0, asin(clamp(ray.y, -1.0, 1.0)) * 126.0);
        vec2 cell = floor(starUv);
        float seed = hash21(cell);
        vec2 point = fract(starUv) - vec2(hash21(cell + 13.0), hash21(cell + 71.0));
        float star = 1.0 - smoothstep(0.025, 0.11, length(point));
        float twinkle = 0.78 + 0.22 * sin(CameraTime.w * (1.1 + seed * 2.0) + seed * 40.0);
        color = night + vec3(0.65, 0.76, 1.0) * star * step(1.0 - AuroraLook.x * 0.10, seed) * AuroraLook.x * twinkle * up;
        float horizon = exp(-max(elev, 0.0) * 9.0);
        color += mix(green, teal, 0.5) * horizon * AuroraLook.y * 0.35;
        float curtains = 0.0;
        float waveBoost = mix(0.35, 1.35, waves);
        for (int i = 0; i < 4; i++) {
            float fi = float(i);
            float phase = sin(ray.x * (2.4 + fi * 0.9) * (1.0 + waveBoost * 0.35) + ray.z * (1.7 - fi * 0.3)
                    + t * (0.30 + fi * 0.09) + sin(ray.z * (2.6 + fi * 0.4) + ray.x * 1.5 - t * 0.23) * waveBoost)
                    + 0.45 * sin(ray.z * (3.2 + fi * 0.5) - ray.x * (1.4 + fi * 0.2) - t * 0.31);
            float height = 0.24 + fi * 0.115 + phase * (0.075 + 0.035 * waveBoost);
            float width = 0.085 + 0.018 * fi;
            float band = exp(-pow((elev - height) / width, 2.0));
            float rayStrength = 0.55 + 0.45 * noise2(vec2((ray.x + ray.z) * (11.0 + fi * 3.0) + t * 0.35, elev * 5.0 + fi * 2.0 + t * 0.12));
            curtains += band * rayStrength * smoothstep(-0.03, 0.12, elev);
        }
        curtains *= intensity * (0.35 + 0.95 * coverage) * 0.88;
        vec3 auroraTint = mix(palette, violet, smoothstep(0.40, 0.95, elev));
        color += auroraTint * curtains;
        color += palette * curtains * 0.10 * exp(-max(elev, 0.0) * 2.5);
        return clamp(color, 0.0, 1.0);
    }
    float distance = length(view);
    float shade = 0.45 + 0.55 * AuroraLook.w;
    vec3 cool = color * vec3(0.84 - 0.08 * AuroraLook.w, 0.91 - 0.03 * AuroraLook.w, 1.02);
    color = mix(color, cool, 0.55 + 0.20 * AuroraLook.w);
    float veil = 1.0 - exp(-distance * 0.0055);
    color = mix(color, palette * 0.22, veil * (0.25 + 0.35 * AuroraLook.w) * intensity);
    // Aurora ambient light lifts pitch-black night terrain into readable teal silhouettes.
    float lift = (0.035 + 0.085 * AuroraLook.w + 0.05 * intensity) * (0.65 + 0.35 * shade);
    color += mix(palette, vec3(0.30, 0.40, 0.55), 0.45) * lift * (0.70 + 0.30 * max(ray.y + 0.4, 0.0));
    return clamp(color, 0.0, 1.0);
}

vec3 lightningBoost(vec3 color, float flash) {
    if (flash <= 0.001) {
        return color;
    }
    float lum = max(luma(color), 0.18);
    return color + vec3(0.62, 0.76, 1.0) * flash * (0.45 + 0.65 * lum);
}
