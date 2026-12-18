// Celestial and deep-space skies: stars, comets, nebula, galaxy with a ringed planet, black hole.

vec3 starField(vec3 ray, float density, float time, float brightness) {
    if (density <= 0.01) {
        return vec3(0.0);
    }
    vec2 oct = dirToUv(ray);
    vec3 total = vec3(0.0);
    int layers = Performance.x < 0.5 ? 2 : 3;
    for (int layer = 0; layer < 3; layer++) {
        if (layer >= layers) {
            break;
        }
        float fl = float(layer);
        float scale = mix(38.0, 98.0, fl / 2.0) * (0.85 + density * 0.35);
        vec2 p = oct * scale + vec2(fl * 17.3, fl * 9.1);
        vec2 cell = floor(p);
        vec2 offset = (vec2(hash21(cell + 1.7), hash21(cell + 9.2)) - 0.5) * 0.62;
        float d = length(fract(p) - 0.5 - offset);
        float seed = hash21(cell + fl * 31.0);
        float size = mix(0.020, 0.056, hash21(cell + 4.4));
        float core = 1.0 - smoothstep(size * 0.22, size * 1.9, d);
        float threshold = 0.66 - density * 0.34 - fl * 0.035;
        float on = step(threshold, seed);
        float twinkle = 0.70 + 0.30 * sin(time * (1.0 + seed * 2.4) + seed * 61.0);
        vec3 tint = mix(vec3(0.66, 0.80, 1.0), vec3(1.0, 0.85, 0.68), step(0.68, hash21(cell + 8.8)));
        total += tint * core * on * twinkle * brightness * (0.85 + fl * 0.18);
    }
    return total;
}

vec3 comets(vec3 ray, float time, float amount, vec3 tint) {
    if (amount <= 0.01) {
        return vec3(0.0);
    }
    vec3 total = vec3(0.0);
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float period = mix(7.5, 14.5, hash11(fi * 3.1 + 0.7));
        float phase = fract(time / period + hash11(fi * 7.7 + 2.1));
        float active = smoothstep(0.0, 0.07, phase) * (1.0 - smoothstep(0.40, 0.52, phase));
        if (active <= 0.002) {
            continue;
        }
        float prog = clamp((phase - 0.04) / 0.36, 0.0, 1.0);
        float az = hash11(fi * 5.3 + 1.9) * 6.28318;
        float el = mix(0.22, 0.86, hash11(fi * 9.1 + 3.3));
        vec3 start = vec3(cos(az) * cos(el), sin(el), sin(az) * cos(el));
        vec3 east = normalize(cross(vec3(0.0, 1.0, 0.0), start));
        vec3 up = normalize(cross(start, east));
        float tilt = (hash11(fi * 2.7 + 4.4) - 0.5) * 1.1;
        vec3 dir = normalize(east * cos(tilt) + up * sin(tilt));
        vec3 side = normalize(cross(dir, start));
        float u = dot(ray, dir);
        float v = dot(ray, side);
        float w = dot(ray, start);
        if (w < 0.25) {
            continue;
        }
        float head = mix(-0.24, 0.24, prog);
        float len = 0.20;
        float width = 0.0105;
        float along = u - head;
        float tail = exp(clamp(along / len * 3.0, -12.0, 0.0)) * step(along, 0.012) * smoothstep(-len, -len + 0.02, along);
        float line = exp(-(v * v) / (width * width));
        float headGlow = exp(-(along * along + v * v) / (width * width * 1.4));
        float fade = active * (1.0 - 0.35 * prog);
        total += tint * (tail * 0.55 + headGlow * 1.05) * line * fade * (0.55 + amount * 0.75);
    }
    return total;
}

// ------------------------------------------------------------------ nebula

vec3 nebulaMode(vec3 base, float depth, vec3 ray, vec3 view) {
    float t = CameraTime.w * mix(0.35, 1.6, NebulaSettings.z);
    if (depth >= 0.999999) {
        float density = NebulaSettings.x;
        float hue = NebulaSettings.y;
        float starAmt = NebulaSettings.w;
        float glow = NebulaLook.y;
        float dustAmt = NebulaLook.z;
        float contrast = NebulaLook.w;
        float h = smoothstep(-0.35, 0.8, ray.y);
        vec3 col = mix(vec3(0.034, 0.014, 0.085), vec3(0.006, 0.010, 0.036), h);
        col += starField(ray, 0.55 + starAmt * 0.6, CameraTime.w, 0.85 + starAmt * 0.55);

        int oct = octaveCount();
        vec3 drift = vec3(t * 0.010, t * 0.004 + 0.2, -t * 0.008);
        vec3 p = ray * 2.25;
        vec3 warp = vec3(
            fbm3(p * 1.25 + drift, 3),
            fbm3(p * 1.35 + vec3(5.2, 1.3, 2.8) - drift * 0.7, 3),
            fbm3(p * 1.45 + vec3(1.7, 8.4, 3.1) + drift * 0.5, 3)
        );
        float n1 = fbm3(p * 1.75 + warp * 2.3 + drift * 0.65, oct);
        float n2 = fbm3(p * 3.6 - warp * 1.5 - drift * 0.4 + vec3(4.2), max(oct - 1, 3));
        float n3 = fbm3(p * 0.85 + vec3(9.0, 2.0, 0.0) + warp * 1.15, 3);
        float low = mix(0.66, 0.32, contrast);
        float high = mix(0.88, 0.62, contrast);
        float clouds = smoothstep(low, high, n1 * 0.72 + n3 * 0.28);
        float filaments = pow(max(0.0, n2 * 0.78 + n1 * 0.34 - 0.36), 2.2) * (0.75 + glow * 1.6);
        float hshift = hue + (n3 - 0.5) * 0.24 + ray.y * 0.07;
        vec3 cA = hsv2rgb(fract(hshift), 0.72, 1.0);
        vec3 cB = hsv2rgb(fract(hshift + 0.16), 0.64, 1.0);
        vec3 cC = hsv2rgb(fract(hshift + 0.46), 0.56, 1.0);
        vec3 gas = mix(cA, cB, smoothstep(0.25, 0.75, n1)) * clouds * (0.60 + glow * 0.70);
        gas += cC * filaments * 0.55;
        float lanes = smoothstep(0.52, 0.78, fbm3(p * 2.8 + warp * 2.8 - drift * 0.8 + vec3(2.3), 4));
        col = mix(col, col * (1.0 - 0.55 * dustAmt * lanes), 0.65);
        col += gas * density * (1.05 + 0.35 * starAmt);

        vec3 coreDir = normalize(vec3(-0.35, 0.35, -0.87));
        float coreAng = acos(clamp(dot(ray, coreDir), -1.0, 1.0));
        float core = exp(-coreAng * coreAng / mix(0.055, 0.22, glow));
        col += mix(cA, vec3(1.0, 0.94, 0.88), 0.58) * core * (0.35 + glow * 0.85) * density;

        float hz = exp(-max(ray.y, -0.05) * 8.0);
        col += mix(cB, cA, 0.5) * hz * 0.20 * density;
        col += comets(ray, CameraTime.w * mix(0.6, 1.4, NebulaSettings.z), NebulaLook.x,
                mix(cA, vec3(1.0, 0.95, 0.9), 0.65)) * 1.15;
        return col;
    }
    vec3 col = mix(base, base * vec3(0.78, 0.74, 0.98), 0.72);
    float dist = length(view);
    vec3 accent = hsv2rgb(fract(NebulaSettings.y + 0.15), 0.55, 0.42);
    float f = 1.0 - exp(-dist * 0.008 * mix(0.7, 1.35, NebulaLook.w));
    return mix(col, accent, clamp(f * 0.58, 0.0, 0.72));
}

// ------------------------------------------------------------------ galaxy

vec3 galaxyMode(vec3 base, float depth, vec3 ray, vec3 view) {
    float time = CameraTime.w;
    if (depth >= 0.999999) {
        float tilt = mix(0.16, 1.05, GalaxySettings.z);
        vec3 gn = normalize(vec3(sin(tilt) * 0.42, cos(tilt), sin(tilt) * 0.88));
        vec3 gx = normalize(cross(gn, vec3(0.0, 0.0, 1.0)));
        vec3 gz = normalize(cross(gn, gx));
        float lat = asin(clamp(dot(ray, gn), -1.0, 1.0));
        float lon = atan(dot(ray, gz), dot(ray, gx));
        float hue = GalaxySettings.y;
        float bright = GalaxyLook.w;
        int oct = octaveCount();

        float h = clamp(ray.y * 0.5 + 0.5, 0.0, 1.0);
        vec3 col = mix(vec3(0.012, 0.018, 0.045), vec3(0.002, 0.004, 0.016), h);

        float bandWidth = mix(0.20, 0.42, GalaxySettings.x);
        float warpNoise = fbm3(ray * 3.0 + vec3(1.3, 4.7, 2.1), 3) - 0.5;
        float latW = lat + warpNoise * 0.14;
        float band = exp(-pow(abs(latW) / bandWidth, 1.45));
        float core = exp(-pow(lon / 0.62, 2.0)) * exp(-pow(latW / 0.16, 2.0));

        vec3 p = ray * 4.6;
        vec3 warp = vec3(
            fbm3(p * 0.8 + vec3(2.1, 5.4, 1.2), 3),
            fbm3(p * 0.9 + vec3(7.3, 1.9, 4.4), 3),
            fbm3(p * 0.85 + vec3(3.7, 8.1, 6.2), 3)
        );
        float cloud = fbm3(p * 1.1 + warp * 1.8 + vec3(time * 0.004, 0.0, 0.0), oct);
        float lanes = smoothstep(0.46, 0.72, fbm3(p * 2.2 + warp * 2.4 + vec3(9.0, 3.0, 1.0), 4));
        float lanesMask = smoothstep(0.08, 0.95, band) * (0.55 + 0.45 * GalaxyLook.z);

        vec3 nebA = hsv2rgb(fract(0.58 + (hue - 0.5) * 0.26), 0.62, 1.0);
        vec3 nebB = hsv2rgb(fract(0.77 + (hue - 0.5) * 0.26), 0.52, 1.0);
        vec3 coreCol = mix(vec3(1.0, 0.82, 0.58), vec3(0.88, 0.92, 1.0), 0.32);
        float b = GalaxySettings.x * (0.35 + bright * 0.75);
        vec3 bandCol = mix(nebA, nebB, smoothstep(0.25, 0.8, cloud)) * band * (0.30 + cloud * 0.95) * b;
        bandCol = mix(bandCol, coreCol, clamp(core * 1.1, 0.0, 0.9));
        bandCol *= 1.0 - lanes * lanesMask * 0.62;
        col += bandCol * 0.95;

        float gas = smoothstep(0.42, 0.82, fbm3(p * 1.7 - warp * 1.2 + vec3(4.0, 2.0, 8.0), 4));
        col += mix(nebA, nebB, gas) * gas * band * GalaxyLook.z * 0.55;

        col += starField(ray, 0.52 + GalaxySettings.w * 0.55 + GalaxySettings.x * 0.18, time, 0.85 + bright * 0.45);
        col += starField(ray + gn * 0.0 + vec3(0.0, 0.0, 0.0), 0.35, time + 11.0, 0.5) * (0.4 + band * 0.9) * bright;

        // Ringed planet, anchored in world space.
        vec3 pd = normalize(vec3(-0.50, 0.36, -0.79));
        float pAng = acos(clamp(dot(ray, pd), -1.0, 1.0));
        float pAmt = GalaxyLook.x;
        float radius = mix(0.038, 0.102, pAmt);
        if (pAmt > 0.01 && pAng < radius * 3.6) {
            vec3 tx = normalize(cross(pd, vec3(0.0, 1.0, 0.0)));
            vec3 ty = normalize(cross(tx, pd));
            vec2 q = vec2(dot(ray, tx), dot(ray, ty)) / radius;
            float pr = length(q);
            vec3 lightDir = normalize(vec3(-0.56, 0.58, 0.60));
            float lit = smoothstep(-0.32, 0.82, dot(q, lightDir.xy) + q.x * 0.05);
            float limb = sqrt(max(0.0, 1.0 - pr * pr));
            float bands = 0.5 + 0.5 * sin((q.y * 1.0 + 0.18 * sin(q.x * 1.7)) * 7.5 + fbm2(q * 2.2 + 4.0, 3) * 2.2);
            vec3 pc1 = vec3(0.36, 0.52, 1.0);
            vec3 pc2 = vec3(0.96, 0.86, 1.0);
            vec3 planet = mix(pc1, pc2, bands * 0.78 + 0.12);
            planet *= (0.28 + 1.05 * lit) * (0.62 + 0.38 * limb);
            planet += vec3(0.40, 0.62, 1.0) * pow(1.0 - limb, 2.4) * (0.35 + 0.42 * lit);
            planet += vec3(1.0, 0.85, 0.72) * 0.10 * lit;

            // Rings: tilted ellipse around the planet.
            vec2 rq = vec2(q.x, q.y * 2.55);
            float rr = length(rq);
            float ringMask = smoothstep(1.42, 1.52, rr) * (1.0 - smoothstep(2.12, 2.32, rr));
            float ringBands = 0.58 + 0.42 * sin(rr * 39.0 + sin(rr * 13.0) * 0.8);
            float ringA = ringMask * (0.55 + 0.45 * ringBands) * (0.72 + 0.24 * lit);
            vec3 ringCol = mix(vec3(0.96, 0.88, 0.76), vec3(0.80, 0.90, 1.0), 0.35 + 0.3 * bands);
            ringCol *= 1.08 - 0.28 * smoothstep(0.0, 1.0, lit);

            // Back half first, then planet body, then front half.
            float back = step(q.y, 0.0);
            col = mix(col, ringCol, clamp(ringA * back, 0.0, 0.90) * pAmt);
            float disk = 1.0 - smoothstep(0.985, 1.015, pr);
            col = mix(col, planet, disk * pAmt);
            float front = step(0.0, q.y);
            col = mix(col, ringCol, clamp(ringA * front, 0.0, 0.86) * pAmt);
            float halo = exp(-max(pAng - radius, 0.0) * 11.0) * (1.0 - disk) * pAmt;
            col += vec3(0.45, 0.62, 1.0) * halo * 0.26;
        }

        col += comets(ray, time, GalaxyLook.y, mix(vec3(0.82, 0.90, 1.0), vec3(1.0, 0.88, 0.72), 0.4)) * 1.1;
        float hz = exp(-max(ray.y, 0.0) * 7.0);
        col += mix(nebA, nebB, 0.4) * hz * 0.18 * bright;
        return col;
    }
    vec3 col = base * mix(vec3(0.72, 0.80, 1.02), vec3(1.22, 1.12, 1.30), GalaxyLook.w * 0.28);
    float dist = length(view);
    // Built-in galaxy fog is independent from the global fog-density slider (add-on fog only).
    float f = 1.0 - exp(-dist * 0.006 * 1.015);
    vec3 fog = mix(vec3(0.06, 0.10, 0.21), vec3(0.12, 0.14, 0.30), clamp(GalaxyLook.z, 0.0, 1.0));
    return mix(col, fog, clamp(f * 0.55, 0.0, 0.72));
}

// ------------------------------------------------------------------ black hole

vec3 blackHoleMode(vec3 base, float depth, vec3 ray, vec3 view) {
    float time = CameraTime.w;
    if (depth >= 0.999999) {
        vec3 bhDir = normalize(vec3(-0.30, 0.34, -0.89));
        vec3 e1 = normalize(cross(bhDir, vec3(0.0, 1.0, 0.0)));
        vec3 e2 = normalize(cross(e1, bhDir));
        float r0 = mix(0.105, 0.235, BlackHoleSettings.x);
        float diskAmt = BlackHoleSettings.y;
        float lensAmt = BlackHoleSettings.z;
        float jetAmt = BlackHoleSettings.w;
        float spin = BlackHoleLook.z;
        float hue = BlackHoleLook.y;

        float dz = dot(ray, bhDir);
        vec3 radial = ray - bhDir * dz;
        float rlen = length(radial);
        vec3 rdir = rlen > 0.0001 ? radial / rlen : e1;
        float theta = acos(clamp(dz, -1.0, 1.0));

        // Gravitational lensing of the background sky.
        float bend = lensAmt * (r0 * r0) / max(theta, r0 * 0.42);
        bend = min(bend, 1.15);
        vec3 lensed = normalize(ray - rdir * bend * smoothstep(r0 * 0.25, r0 * 1.15, theta));
        float amp = 1.0 + clamp(lensAmt * (r0 * r0) / (theta * theta + r0 * r0 * 0.25), 0.0, 2.2);

        vec3 gn = normalize(vec3(0.25, 0.92, 0.30));
        float glat = asin(clamp(dot(lensed, gn), -1.0, 1.0));
        float gband = exp(-pow(abs(glat) * 4.2, 1.4));
        vec3 col = mix(vec3(0.010, 0.012, 0.030), vec3(0.003, 0.005, 0.016), clamp(ray.y * 0.5 + 0.5, 0.0, 1.0));
        col += mix(vec3(0.10, 0.14, 0.34), vec3(0.26, 0.14, 0.36), gband) * gband * 0.32 * (1.0 + lensAmt * 0.5);
        col += starField(lensed, 0.55 + BlackHoleLook.x * 0.55, time, (0.9 + BlackHoleLook.x * 0.5) * amp);
        col += starField(lensed, 0.30, time + 9.0, 0.45 * amp);

        vec3 hot = mix(vec3(1.0, 0.94, 0.82), hsv2rgb(fract(hue), 0.58, 1.0), 0.72);
        vec3 cool = hsv2rgb(fract(hue + 0.52), 0.72, 0.96);

        // Photon ring just outside the shadow.
        float ring = exp(-pow((theta - r0 * 1.055) / (r0 * 0.026), 2.0));
        float ringOuter = exp(-pow((theta - r0 * 1.055) / (r0 * 0.10), 2.0)) * 0.22;
        col += mix(hot, vec3(1.0, 0.96, 0.9), 0.45) * ring * (0.9 + diskAmt * 1.2) * smoothstep(r0 * 0.9, r0 * 1.04, theta);
        col += cool * ringOuter * (0.4 + diskAmt * 0.5);

        // Relativistic jets along the disk normal.
        if (jetAmt > 0.01) {
            float jetW = r0 * 0.11;
            float jetCore = exp(-pow(dot(ray, e1) / jetW, 2.0));
            float along = dot(ray, e2);
            float jetLen = exp(-abs(along) / (r0 * 5.5)) * smoothstep(r0 * 0.35, r0 * 1.1, abs(along));
            float flick = 0.75 + 0.25 * sin(time * 2.2 + along * 45.0);
            col += mix(vec3(0.55, 0.72, 1.0), vec3(0.82, 0.90, 1.0), 0.5) * jetCore * jetLen * flick * jetAmt * 0.65;
            float jetHalo = exp(-pow(dot(ray, e1) / (jetW * 3.2), 2.0)) * exp(-abs(along) / (r0 * 3.2));
            col += cool * jetHalo * jetAmt * 0.16 * flick;
        }

        // Shadow disk.
        float shadow = 1.0 - smoothstep(r0 * 0.965, r0 * 1.02, theta);

        // Accretion disk: flattened tilted ellipse in tangent coordinates.
        float dx = dot(ray, e1);
        float dy = dot(ray, e2);
        vec2 d = vec2(dx, dy / 0.33);
        float rr = length(d);
        float rIn = r0 * 1.22;
        float rOut = r0 * mix(2.8, 4.3, diskAmt);
        float prof = smoothstep(rIn, rIn * 1.14, rr) * (1.0 - smoothstep(rOut * 0.70, rOut, rr));
        float ang = atan(d.y, d.x);
        float swirl = time * mix(0.10, 0.75, spin);
        float lr = log(max(rr / rIn, 0.001));
        vec2 pol = vec2(lr * 2.1, ang * 1.4 + swirl * 2.4 + lr * 2.3);
        float gas = fbm2(pol * 1.65 + vec2(time * 0.05, 0.0), octaveCount());
        float fine = fbm2(pol * 4.0 - vec2(0.0, time * 0.1), 3);
        float doppler = mix(0.50, 1.75, smoothstep(-0.95, 0.95, -d.x / max(length(d), 0.0001)));
        float radialF = pow(rIn / max(rr, rIn), 1.85);
        float diskMask = prof * diskAmt;
        vec3 diskCol = mix(cool, hot, clamp(radialF * 1.15 + doppler * 0.22 - 0.10, 0.0, 1.0));
        diskCol = mix(diskCol, vec3(1.0, 0.97, 0.92), clamp(radialF * radialF * 0.75, 0.0, 0.8));
        float diskI = diskMask * radialF * (0.42 + gas * 0.9 + fine * 0.18) * doppler * 1.55;
        // Lensed halo arc hugging the photon sphere.
        float arc = exp(-pow((theta - r0 * 1.32) / (r0 * 0.16), 2.0))
                * smoothstep(r0 * 0.98, r0 * 1.08, theta);
        // Occult background by the opaque glowing disk and the shadow.
        vec3 bg = col;
        bg *= 1.0 - shadow;
        bg *= 1.0 - clamp(prof * 0.94 * diskAmt, 0.0, 0.96);
        col = bg + diskCol * diskI + cool * arc * diskAmt * 0.20;

        // Re-apply the hottest inner rim and photon ring over the disk.
        col += mix(hot, vec3(1.0), 0.55) * exp(-pow((rr - rIn * 1.03) / (r0 * 0.035), 2.0)) * diskAmt * 1.1;
        col += mix(hot, vec3(1.0), 0.4) * ring * 0.55 * smoothstep(r0 * 0.9, r0 * 1.04, theta);

        float hz = exp(-max(ray.y, 0.0) * 7.0);
        col += mix(vec3(0.26, 0.17, 0.36), hot, 0.35) * hz * 0.12;
        return col;
    }
    vec3 col = base * vec3(0.86, 0.82, 0.96);
    float dist = length(view);
    vec3 fog = mix(vec3(0.08, 0.055, 0.065), vec3(0.20, 0.10, 0.06), 0.35 + 0.25 * BlackHoleLook.y);
    float f = 1.0 - exp(-dist * 0.007 * 0.98);
    return mix(col, fog, clamp(f * 0.60, 0.0, 0.78));
}
