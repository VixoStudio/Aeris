// Additional hand-built atmospheres: frost, solar, synthwave, void, gas giant planet.

// ------------------------------------------------------------------ frost

vec3 frostMode(vec3 base, float depth, vec3 ray, vec3 view) {
    float time = CameraTime.w;
    float halo = FrostSettings.x;
    float crystals = FrostSettings.y;
    float sparkleAmt = FrostSettings.z;
    float haze = FrostSettings.w;
    float sunAmt = FrostLook.x;
    float hue = FrostLook.y;
    float cloudAmt = FrostLook.z;
    float groundAmt = FrostLook.w;
    float auroraAmt = FrostC.y;
    vec3 tint = hsv2rgb(fract(0.56 + (hue - 0.5) * 0.35), 0.45, 1.0);

    if (depth >= 0.999999) {
        float h = clamp(ray.y, 0.0, 1.0);
        vec3 zenith = mix(vec3(0.06, 0.20, 0.52), tint * 0.55, 0.35);
        vec3 horizon = mix(vec3(0.78, 0.90, 1.0), tint, 0.45);
        vec3 col = mix(horizon, zenith, pow(h, 0.52));
        col = mix(col, vec3(0.94, 0.97, 1.0), exp(-max(ray.y, 0.0) * 10.0) * 0.25);

        vec3 sunDir = normalize(vec3(-0.34, 0.22, -0.915));
        float toward = max(dot(ray, sunDir), 0.0);
        float ang = acos(clamp(dot(ray, sunDir), -1.0, 1.0));
        col += vec3(1.0, 0.86, 0.74) * (pow(toward, 800.0) * 0.95 + exp((toward - 1.0) * 22.0) * 0.20) * sunAmt;

        float ringW = 0.030 + halo * 0.022;
        float ring = exp(-pow((ang - 0.36) / ringW, 2.0));
        col += vec3(0.72, 0.88, 1.0) * ring * halo * 0.38;
        col += vec3(0.55, 0.75, 1.0) * exp(-ang * ang * 18.0) * halo * 0.15;

        vec3 sunRight = normalize(cross(sunDir, vec3(0.0, 1.0, 0.0)));
        float dogL = acos(clamp(dot(ray, normalize(sunDir - sunRight * 0.36)), -1.0, 1.0));
        float dogR = acos(clamp(dot(ray, normalize(sunDir + sunRight * 0.36)), -1.0, 1.0));
        float dogW = 0.035 + 0.020 * halo;
        col += vec3(1.0, 0.78, 0.60) * (exp(-pow(dogL / dogW, 2.0)) + exp(-pow(dogR / dogW, 2.0))) * halo * 0.34;

        if (ray.y > 0.004 && cloudAmt > 0.01) {
            float cov = cloudAmt * smoothstep(0.0, 0.20, GlobalFx.x) * (0.55 + 0.45 * GlobalFx.x);
            vec4 cl = cloudDeck(ray, cov, 0.86, time, 0.020 + 0.012 * Screen.w,
                    mix(vec3(0.98, 0.99, 1.0), vec3(1.0, 0.94, 0.91), 0.35), vec3(0.52, 0.66, 0.86), 0.65);
            cl.rgb += vec3(1.0, 0.82, 0.72) * pow(toward, 18.0) * 0.30;
            col = mix(col, cl.rgb, cl.a * 0.90);
        }

        if (auroraAmt > 0.01 && ray.y > 0.02) {
            float t = time * 0.22;
            float ribbon = 0.0;
            for (int i = 0; i < 3; i++) {
                float fi = float(i);
                float baseY = 0.34 + fi * 0.13;
                float wave = sin(ray.x * (2.6 + fi * 0.8) + t * (0.5 + fi * 0.13) + ray.z * 1.8)
                        + 0.5 * sin(ray.z * (3.0 + fi * 0.6) - t * 0.4 + ray.x * 2.2);
                float band = exp(-pow((ray.y - baseY - wave * 0.07) / 0.055, 2.0));
                float streak = 0.55 + 0.45 * noise2(vec2((ray.x + ray.z) * 9.0 + fi * 3.0 + t * 0.7, ray.y * 3.0 + fi + t * 0.2));
                ribbon += band * streak;
            }
            vec3 auroraTint = mix(vec3(0.42, 0.95, 1.0), vec3(0.72, 0.60, 1.0), smoothstep(0.35, 0.90, h));
            col += auroraTint * ribbon * auroraAmt * 0.55 * smoothstep(0.03, 0.18, ray.y);
        }

        vec3 sparkleLayer = starField(ray, 0.25 + crystals * 0.45, time * 1.8, 0.55 + sparkleAmt * 0.55);
        col += sparkleLayer * (0.45 + crystals * 0.9) * vec3(0.82, 0.94, 1.0);

        col = mix(col, vec3(0.86, 0.94, 1.0), exp(-max(ray.y, 0.0) * 7.0) * 0.28 * haze);
        return col;
    }

    float d = length(view);
    vec3 col = base * vec3(0.88, 0.95, 1.06) + vec3(0.025, 0.040, 0.065);
    col += vec3(0.10, 0.15, 0.24) * groundAmt * 0.12;
    float f = 1.0 - exp(-d * 0.0032);
    col = mix(col, mix(vec3(0.68, 0.82, 0.96), tint * 0.90, 0.40), clamp(f * (0.28 + 0.32 * haze), 0.0, 0.72));
    return col;
}

// ------------------------------------------------------------------ solar

vec3 solarMode(vec3 base, float depth, vec3 ray, vec3 view) {
    float time = CameraTime.w;
    if (depth >= 0.999999) {
        vec3 sunDir = normalize(vec3(-0.10, 0.20, -0.975));
        vec3 sunRight = normalize(cross(sunDir, vec3(0.0, 1.0, 0.0)));
        vec3 sunUp = cross(sunRight, sunDir);
        float size = mix(0.075, 0.26, SolarSettings.x);
        float ang = acos(clamp(dot(ray, sunDir), -1.0, 1.0));
        float h = clamp(ray.y, 0.0, 1.0);
        vec3 zenith = vec3(0.080, 0.035, 0.075);
        vec3 mid = vec3(0.52, 0.16, 0.055);
        vec3 horizon = vec3(1.0, 0.50, 0.14);
        vec3 col = mix(horizon * (0.55 + 0.50 * SolarC.y), mid, smoothstep(0.0, 0.30, h));
        col = mix(col, zenith, smoothstep(0.22, 0.85, h));

        float outside = max(ang - size, 0.0);
        float corona = exp(-outside * mix(9.0, 3.6, SolarSettings.z)) * SolarSettings.z;
        col += vec3(1.0, 0.62, 0.22) * corona * 0.65;
        col += vec3(1.0, 0.82, 0.55) * exp(-outside * 22.0) * 0.30 * SolarSettings.z;
        col += vec3(1.0, 0.45, 0.15) * exp(-ang * 2.2) * 0.25 * SolarC.y;

        // Prominences and coronal loops around the rim.
        if (SolarSettings.y > 0.01) {
            float az = atan(dot(ray, sunUp), dot(ray, sunRight));
            float n = fbm2(vec2(az * 3.2 + 1.2, time * 0.10), 4);
            float spikes = pow(max(0.0, n - 0.30), 1.6) * exp(-outside * 28.0) * step(size * 0.96, ang);
            float loopA = pow(0.5 + 0.5 * sin(az * mix(5.0, 11.0, SolarC.x) + sin(az * 3.0) * 1.7), 8.0);
            float loops = loopA * exp(-pow((ang - size * 1.12) / (size * 0.10), 2.0)) * SolarC.x;
            col += mix(vec3(1.0, 0.42, 0.10), vec3(1.0, 0.85, 0.45), n) * (spikes * SolarSettings.y * 2.4 + loops * 0.9);
            float rays = pow(0.5 + 0.5 * sin(az * 9.0 + n * 4.0 + time * 0.05), 12.0) * exp(-outside * 8.0) * SolarLook.y;
            col += vec3(1.0, 0.70, 0.32) * rays * 0.35;
        }

        float disk = 1.0 - smoothstep(size * 0.965, size * 1.04, ang);
        if (disk > 0.001) {
            vec2 sq = vec2(dot(ray, sunRight), dot(ray, sunUp)) / size;
            float rr = clamp(length(sq), 0.0, 1.0);
            float limb = sqrt(max(0.0, 1.0 - rr * rr));
            float gran = fbm2(sq * 4.5 + vec2(time * 0.05, 0.0), 4);
            float spots = smoothstep(0.68, 0.80, fbm2(sq * 2.2 + vec2(3.1, 7.2), 3));
            vec3 sunCol = mix(vec3(1.0, 0.52, 0.12), vec3(1.0, 0.96, 0.78), pow(limb, 0.65));
            sunCol = mix(sunCol, vec3(1.0, 0.72, 0.28), gran * 0.35);
            sunCol *= 1.0 - 0.35 * spots;
            sunCol *= 0.75 + 0.45 * limb;
            col = mix(col, sunCol * 1.5, disk);
        }

        if (ray.y > 0.004) {
            float cov = SolarSettings.w * smoothstep(0.0, 0.22, GlobalFx.x) * (0.52 + 0.48 * GlobalFx.x);
            vec4 cl = cloudDeck(ray, cov, 0.88, time, 0.035 + 0.05 * Screen.w,
                    mix(vec3(1.0, 0.78, 0.45), vec3(1.0, 0.94, 0.82), 0.40), vec3(0.16, 0.055, 0.045), 0.95);
            cl.rgb += vec3(1.0, 0.55, 0.22) * pow(max(dot(ray, sunDir), 0.0), 6.0) * 0.45;
            col = mix(col, cl.rgb, cl.a * 0.88);
        }
        float hz = exp(-max(ray.y, 0.0) * 6.0);
        col = mix(col, vec3(1.0, 0.52, 0.16) * (0.55 + 0.45 * SolarLook.z), hz * 0.50);
        return col;
    }

    vec3 col = base * vec3(1.16, 0.94, 0.72);
    vec3 lit = 1.0 - exp(-col * 1.5);
    col = mix(col, lit * vec3(1.08, 0.93, 0.72), 0.22 + 0.20 * SolarLook.y);
    float d = length(view);
    float f = 1.0 - exp(-d * 0.0045 * (0.6 + SolarLook.x));
    col = mix(col, vec3(0.62, 0.26, 0.09) * (0.55 + 0.45 * SolarLook.z), clamp(f, 0.0, 0.72));
    col += vec3(1.0, 0.55, 0.22) * SolarLook.x * 0.05;
    return col;
}

// ------------------------------------------------------------------ synthwave

vec3 synthwaveMode(vec3 base, float depth, vec3 ray, vec3 view) {
    float t = CameraTime.w * mix(0.15, 1.20, SynthB.z);
    if (depth >= 0.999999) {
        vec3 sunDir = normalize(vec3(0.03, 0.15, -0.988));
        vec3 sunRight = normalize(cross(sunDir, vec3(0.0, 1.0, 0.0)));
        vec3 sunUp = cross(sunRight, sunDir);
        float size = mix(0.10, 0.31, SynthA.x);
        float ang = acos(clamp(dot(ray, sunDir), -1.0, 1.0));
        float h = clamp(ray.y, 0.0, 1.0);
        vec3 top = vec3(0.035, 0.015, 0.12);
        vec3 mid = vec3(0.30, 0.035, 0.36);
        vec3 horizon = vec3(0.95, 0.14, 0.50);
        vec3 col = mix(horizon, mid, smoothstep(0.0, 0.22, h));
        col = mix(col, top, smoothstep(0.18, 0.72, h));

        col += starField(ray, 0.35 + SynthA.w * 0.55, t * 3.0, 0.65 + SynthA.w * 0.50) * smoothstep(0.05, 0.40, h);

        float disk = 1.0 - smoothstep(size * 0.985, size * 1.01, ang);
        if (disk > 0.001) {
            float localY = dot(ray, sunUp) / size;
            vec3 sunTop = vec3(1.0, 0.88, 0.30);
            vec3 sunMid = vec3(1.0, 0.42, 0.25);
            vec3 sunBot = vec3(1.0, 0.10, 0.62);
            vec3 sunCol = mix(sunBot, sunMid, smoothstep(-0.85, -0.05, localY));
            sunCol = mix(sunCol, sunTop, smoothstep(-0.10, 0.80, localY));
            float pattern = sin((localY * mix(9.0, 26.0, SynthA.y) + t * 1.2) * 3.14159);
            float gap = smoothstep(0.15, 0.55, pattern);
            float lowerMask = smoothstep(0.45, 0.05, localY);
            float cut = mix(1.0, 1.0 - gap, lowerMask * SynthA.y);
            col = mix(col, sunCol * 1.25, disk * cut);
        }
        col += mix(vec3(1.0, 0.35, 0.55), vec3(1.0, 0.75, 0.30), 0.35) * exp(-ang * mix(7.0, 2.2, SynthA.z)) * SynthA.z * 0.55;

        float line = exp(-abs(ray.y) * mix(95.0, 36.0, SynthB.x));
        col += mix(vec3(0.20, 0.92, 1.0), vec3(1.0, 0.25, 0.85), 0.25) * line * SynthB.x * 1.35;

        if (ray.y > 0.0 && ray.y < 0.24 && SynthB.y > 0.01) {
            float plane = 0.24 / max(ray.y, 0.012);
            vec2 gp = vec2(ray.x * plane * 1.3 + t * 0.6, plane * 1.4 - t * 1.1);
            vec2 gf = abs(fract(gp) - 0.5);
            float gridLine = 1.0 - smoothstep(0.03, 0.075, min(gf.x, gf.y));
            float fade = smoothstep(0.0, 0.035, ray.y) * (1.0 - smoothstep(0.19, 0.24, ray.y));
            col += mix(vec3(1.0, 0.25, 0.85), vec3(0.25, 0.90, 1.0), smoothstep(0.02, 0.20, ray.y)) * gridLine * SynthB.y * 0.85 * fade;
        }

        float waves = SynthC.y;
        if (waves > 0.01 && ray.y > 0.01) {
            float rib = 0.0;
            for (int i = 0; i < 3; i++) {
                float fi = float(i);
                float hh = 0.10 + fi * 0.09 + sin(ray.x * (3.0 + fi) + t * (0.7 + fi * 0.2)) * 0.035
                        + sin(ray.x * 7.0 - fi * 2.0 - t * 0.5) * 0.015;
                rib += exp(-pow((ray.y - hh) / 0.022, 2.0)) * (0.60 + 0.40 * sin(ray.x * 12.0 + t * 2.0 + fi * 1.7));
            }
            col += mix(vec3(0.25, 0.92, 1.0), vec3(1.0, 0.25, 0.85), 0.45) * max(0.0, rib) * waves * 0.35;
        }

        if (ray.y > 0.02) {
            float cov = 0.45 * smoothstep(0.0, 0.20, GlobalFx.x) * (0.50 + 0.50 * GlobalFx.x);
            vec4 cl = cloudDeck(ray, cov, 0.55, t * 0.4, 0.03, vec3(0.95, 0.35, 0.65), vec3(0.10, 0.03, 0.20), 0.4);
            cl.rgb += vec3(1.0, 0.35, 0.50) * pow(max(dot(ray, sunDir), 0.0), 10.0) * 0.35;
            col = mix(col, cl.rgb, cl.a * 0.55);
        }
        return col;
    }

    float amt = SynthB.w;
    vec3 col = base * mix(vec3(1.0), vec3(0.84, 0.58, 1.04), amt);
    vec3 lit = 1.0 - exp(-base * 1.2);
    col = mix(col, lit * vec3(0.82, 0.55, 1.0) + vec3(0.04, 0.0, 0.06), 0.18 * amt);
    float d = length(view);
    float f = 1.0 - exp(-d * 0.005);
    col = mix(col, mix(vec3(0.28, 0.06, 0.36), vec3(0.06, 0.22, 0.34), 0.35), clamp(f * 0.75, 0.0, 0.78));
    col += mix(vec3(1.0, 0.20, 0.80), vec3(0.20, 0.90, 1.0), smoothstep(0.0, 0.30, ray.y)) * SynthB.x * 0.08;
    return col;
}

// ------------------------------------------------------------------ void

vec3 voidMode(vec3 base, float depth, vec3 ray, vec3 view) {
    float t = CameraTime.w;
    float hue = VoidA.y;
    if (depth >= 0.999999) {
        vec3 vd = normalize(vec3(-0.26, 0.30, -0.92));
        vec3 ve1 = normalize(cross(vd, vec3(0.0, 1.0, 0.0)));
        vec3 ve2 = cross(vd, ve1);
        float size = mix(0.07, 0.21, VoidA.z);
        float theta = acos(clamp(dot(ray, vd), -1.0, 1.0));
        float h = clamp(ray.y * 0.5 + 0.5, 0.0, 1.0);
        vec3 col = mix(vec3(0.012, 0.006, 0.030), vec3(0.001, 0.001, 0.006), h);

        vec3 p = ray * 2.8;
        float neb = fbm3(p + vec3(t * 0.006, 0.0, -t * 0.004), 4);
        float wisp = smoothstep(0.52, 0.82, neb);
        col += hsv2rgb(fract(hue + 0.05), 0.65, 0.55) * wisp * 0.22 * VoidA.z;
        col += starField(ray, 0.25 + VoidB.x * 0.55, t, 0.55 + VoidB.x * 0.45);

        float pulse = 1.0 + 0.12 * VoidB.w * sin(t * (1.2 + 0.8 * VoidB.w));
        vec3 ringCol = hsv2rgb(fract(hue), 0.68, 1.0);
        vec3 ringCol2 = hsv2rgb(fract(hue + 0.45), 0.62, 1.0);
        float shadow = 1.0 - smoothstep(size * 0.96, size * 1.02, theta);
        col *= 1.0 - shadow * 0.995;

        float ring = exp(-pow((theta - size * 1.03) / (size * 0.045 + 0.002), 2.0));
        col += mix(ringCol, vec3(1.0), 0.25) * ring * VoidA.x * 1.55 * pulse;

        float az = atan(dot(ray, ve2), dot(ray, ve1));
        for (int i = 1; i <= 3; i++) {
            float fi = float(i);
            float rr = size * (1.28 + fi * 0.22);
            float arc = step(0.25, sin(az * 3.0 + fi * 1.3 + t * 0.2));
            float thin = exp(-pow((theta - rr) / (size * 0.020), 2.0)) * arc;
            col += mix(ringCol, ringCol2, fi * 0.3) * thin * VoidA.x * 0.45;
        }

        if (VoidA.w > 0.01) {
            float band = exp(-pow((theta - size * 1.62) / (size * 0.16), 2.0));
            float cells = 24.0;
            float seg = fract(az / 6.28318 * cells + 0.5);
            float glyph = step(0.30, seg) * step(seg, 0.70);
            float bar = step(0.5, fract(seg * 2.0 + floor(t * 0.25) * 0.37));
            col += ringCol2 * band * glyph * mix(0.4, 1.0, bar) * VoidA.w * 0.85 * pulse;
        }

        if (VoidC.y > 0.01) {
            float spokes = pow(0.5 + 0.5 * sin(az * 13.0 + t * 0.12), 22.0);
            float reach = exp(-max(theta - size * 1.08, 0.0) * mix(6.0, 2.2, VoidC.y)) * smoothstep(size, size * 1.08, theta);
            col += ringCol * spokes * reach * VoidC.y * 0.34;
        }

        col += mix(ringCol, vec3(0.10, 0.20, 0.50), 0.5) * exp(-max(ray.y, 0.0) * 9.0) * 0.16;
        return col;
    }

    float d = length(view);
    float ground = VoidB.z;
    vec3 col = base * mix(vec3(1.0), vec3(0.56, 0.50, 0.82), ground);
    col *= 1.0 - 0.18 * ground;
    float f = 1.0 - exp(-d * 0.006 * (0.6 + VoidB.y));
    vec3 fogCol = mix(vec3(0.045, 0.025, 0.10), hsv2rgb(fract(hue + 0.10), 0.60, 0.35), 0.35);
    col = mix(col, fogCol, clamp(f * 0.72, 0.0, 0.86));
    col += hsv2rgb(fract(hue), 0.65, 0.55) * ground * VoidC.x * 0.035;
    return col;
}

// ------------------------------------------------------------------ gas giant planet

vec3 planetMode(vec3 base, float depth, vec3 ray, vec3 view) {
    float time = CameraTime.w;
    float hue = PlanetA.w;
    if (depth >= 0.999999) {
        vec3 pd = normalize(vec3(0.08, 0.27, -0.96));
        vec3 pe1 = normalize(cross(pd, vec3(0.0, 1.0, 0.0)));
        vec3 pe2 = cross(pe1, pd);
        float radius = mix(0.17, 0.40, PlanetA.x);
        float h = clamp(ray.y * 0.5 + 0.5, 0.0, 1.0);
        vec3 col = mix(vec3(0.020, 0.040, 0.090), vec3(0.004, 0.008, 0.025), h);

        vec3 np = ray * 2.6;
        float neb = fbm3(np + vec3(time * 0.004, 0.0, -time * 0.003) + vec3(3.0, 1.0, 7.0), 4);
        float n2 = fbm3(np * 2.1 + vec3(5.0, -2.0, 1.0) + vec3(0.0, time * 0.003, 0.0), 4);
        vec3 nebCol = mix(hsv2rgb(fract(hue + 0.55), 0.62, 0.90), hsv2rgb(fract(hue + 0.82), 0.55, 0.95), smoothstep(0.3, 0.8, n2));
        col += nebCol * smoothstep(0.48, 0.80, neb) * PlanetB.z * 0.55;
        col += starField(ray, 0.45 + PlanetB.y * 0.55, time, 0.75 + PlanetB.y * 0.45);

        vec2 q = vec2(dot(ray, pe1), dot(ray, pe2)) / radius;
        float pr = length(q);
        float disk = 1.0 - smoothstep(0.99, 1.01, pr);
        vec3 lightDir = normalize(vec3(-0.62, 0.52, 0.58));
        float lit = smoothstep(-0.45, 0.85, dot(q, lightDir.xy) + q.x * 0.05);
        vec3 atmoCol = hsv2rgb(fract(hue + 0.50), 0.62, 1.0);

        if (disk > 0.001) {
            float tilt = PlanetB.w * 1.4 - 0.7;
            float ct = cos(tilt);
            float st = sin(tilt);
            vec2 qs = vec2(q.x * ct - q.y * st, q.x * st + q.y * ct);
            float bandNoise = fbm2(vec2(qs.x * 1.3, qs.y * 5.0) + vec2(time * 0.008, 0.0) + 5.0, 4);
            float bands = 0.5 + 0.5 * sin(qs.y * mix(9.0, 18.0, PlanetA.y) + bandNoise * 3.6 + sin(qs.x * 2.4) * 0.6);
            float storm = exp(-pow((qs.x - 0.34) / 0.16, 2.0) - pow((qs.y + 0.12) / 0.07, 2.0));
            vec3 cA = hsv2rgb(fract(hue), 0.62, 0.95);
            vec3 cB = hsv2rgb(fract(hue + 0.10), 0.42, 1.0);
            vec3 cC = mix(vec3(1.0, 0.88, 0.70), hsv2rgb(fract(hue + 0.55), 0.45, 1.0), 0.35);
            vec3 planet = mix(cA, cB, bands);
            planet = mix(planet, cC, storm * 0.55 + 0.12);
            float mottling = fbm2(qs * 3.0 + 3.0, 3) * 0.5 + bands * 0.5;
            planet *= (1.0 - PlanetA.y * 0.35) + PlanetA.y * 0.35 * smoothstep(0.2, 0.8, mottling);
            float limb = sqrt(max(0.0, 1.0 - pr * pr));
            vec3 surf = planet * (0.22 + 1.0 * lit) * (0.55 + 0.45 * limb);
            surf += atmoCol * pow(1.0 - limb, 2.8) * (0.35 + 0.45 * lit) * PlanetC.y;
            surf += atmoCol * 0.12 * (1.0 - lit) * pow(1.0 - limb, 1.5) * PlanetC.y;
            col = mix(col, surf, disk);
        }

        // Ring system: visible everywhere outside the disk and in front of its lower half.
        float ringSpan = PlanetA.z;
        float rIn = 1.38;
        float rOut = rIn + 1.25 * ringSpan;
        vec2 rq = vec2(q.x, q.y * 2.42);
        float rr = length(rq);
        float ringMask = smoothstep(rIn, rIn + 0.07, rr) * (1.0 - smoothstep(rOut - 0.14, rOut, rr));
        float ringBands = 0.55 + 0.45 * sin(rr * 44.0 + sin(rr * 13.0) * 0.8);
        float ringAlpha = ringMask * (0.45 + 0.55 * ringBands) * 0.85;
        vec3 ringCol = mix(vec3(0.96, 0.86, 0.72), vec3(0.72, 0.90, 0.98), clamp(0.35 + 0.30 * n2, 0.0, 1.0));
        float front = step(0.0, q.y);
        float ringVisible = (1.0 - disk) + disk * front;
        col = mix(col, ringCol, clamp(ringAlpha * ringVisible, 0.0, 0.90));

        float pAng = acos(clamp(dot(ray, pd), -1.0, 1.0));
        col += atmoCol * exp(-max(pAng - radius, 0.0) * 14.0) * (1.0 - disk) * 0.22 * PlanetC.y;

        if (PlanetB.x > 0.01) {
            for (int i = 0; i < 2; i++) {
                vec3 md = i == 0 ? normalize(pd + pe1 * 0.54 + pe2 * 0.30) : normalize(pd - pe1 * 0.50 - pe2 * 0.20);
                float mr = mix(0.028, 0.060, PlanetB.x) * (i == 0 ? 1.0 : 0.72);
                float mAng = acos(clamp(dot(ray, md), -1.0, 1.0));
                float mdisk = 1.0 - smoothstep(mr * 0.92, mr * 1.02, mAng);
                vec3 mtx = normalize(cross(md, vec3(0.0, 1.0, 0.0)));
                vec3 mty = cross(mtx, md);
                vec2 mq = vec2(dot(ray, mtx), dot(ray, mty)) / mr;
                float mlit = smoothstep(-0.35, 0.80, dot(mq, normalize(vec2(-0.60, 0.55))));
                float mcrater = 0.72 + 0.28 * fbm2(mq * 3.0 + float(i) * 4.0, 3);
                vec3 moonBase = i == 0 ? vec3(0.88, 0.86, 0.82) : vec3(0.62, 0.72, 0.84);
                vec3 mcol = moonBase * mcrater * (0.14 + 0.95 * mlit);
                col = mix(col, mcol, mdisk * clamp(PlanetB.x * 1.2, 0.0, 1.0));
                col += vec3(0.60, 0.80, 1.0) * exp(-max(mAng - mr, 0.0) * 40.0) * (1.0 - mdisk) * 0.08 * PlanetB.x;
            }
        }

        col += mix(hsv2rgb(fract(hue + 0.45), 0.60, 0.90), vec3(0.25, 0.32, 0.80), 0.4)
                * exp(-max(ray.y, 0.0) * 6.5) * 0.25;
        return col;
    }

    float d = length(view);
    vec3 col = base * mix(vec3(1.0), vec3(0.76, 0.96, 1.02), 0.72);
    col = mix(col, 1.0 - exp(-base * 1.25), 0.12);
    float f = 1.0 - exp(-d * 0.0055 * 0.8425);
    vec3 fogCol = mix(vec3(0.04, 0.10, 0.14), vec3(0.10, 0.20, 0.28), clamp(PlanetB.z, 0.0, 1.0));
    col = mix(col, fogCol, clamp(f * 0.68, 0.0, 0.82));
    col += mix(vec3(0.20, 0.85, 0.75), vec3(1.0, 0.72, 0.40), 0.35) * PlanetC.y * 0.055 * exp(-max(ray.y, 0.0) * 5.0);
    return col;
}
