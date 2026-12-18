// Volumetric-looking cloud decks, storm, inferno, summer, sakura and screen-space sunlight.

// Layered volumetric cloud deck: several parallel slices are intersected by the view ray
// (true parallax from near to far), lit per slice with a sun-offset sample for billowing rims.
// Quality selects slice count and noise octaves; secondary thin layers drop one slice.
vec4 cloudDeck(vec3 ray, float coverage, float density, float time, float speed, vec3 lit, vec3 shade, float sunAmount) {
    if (ray.y <= 0.004 || coverage <= 0.01 || density <= 0.01) {
        return vec4(0.0);
    }
    float horizonFade = smoothstep(0.004, 0.085, ray.y);
    float h = max(ray.y, 0.022) + 0.075;
    vec2 wind = vec2(time * speed, time * speed * 0.34);
    int layers = Performance.x < 0.5 ? 2 : (Performance.x < 1.5 ? 3 : 4);
    if (density < 0.74) {
        layers = max(layers - 1, 2);
    }
    int oct = Performance.x < 0.5 ? 3 : (Performance.x < 1.5 ? 4 : 5);
    float threshold = 1.0 - coverage * 0.82;
    float spread = 0.24;
    float fiMax = max(float(layers - 1), 1.0);
    vec3 col = vec3(0.0);
    float acc = 0.0;
    for (int i = 0; i < 4; i++) {
        if (i >= layers) {
            break;
        }
        float fi = float(i);
        float height = mix(0.76, 1.42, fi / fiMax);
        vec2 base = ray.xz * (height / h) * 1.15 + vec2(fi * 0.73, fi * 1.37);
        vec2 q = base + wind * (0.85 + fi * 0.20);
        vec2 warp = vec2(
            fbm2(q * 0.55 + vec2(3.1, 7.7) + wind * 0.12, 2),
            fbm2(q * 0.55 + vec2(8.4, 1.2) - wind * 0.10, 2)
        ) - 0.5;
        q += warp * 0.85;
        float n = fbm2(q * 1.02, oct);
        float detail = fbm2(q * 3.10 - wind * 0.45 + vec2(4.7, 9.1) + fi * 1.9, 2);
        float field = n * 0.78 + detail * 0.22;
        float lift = (fi / fiMax - 0.5) * 0.024;
        float shape = smoothstep(threshold + lift, threshold + spread + lift, field);
        float layerAlpha = clamp(shape * (0.58 + 0.42 * detail) * density * (0.92 - fi * 0.08), 0.0, 1.0);
        if (layerAlpha > 0.002) {
            float thickness = smoothstep(threshold, threshold + 0.58, field);
            vec2 sunOff = vec2(0.10, 0.065) * (1.0 + fi * 0.25);
            float nSun = fbm2(q * 1.02 + sunOff, 2);
            float rim = clamp((n - nSun) * 3.4 + 0.40 + (0.5 - thickness) * 0.38, 0.0, 1.0)
                    * (0.35 + 0.65 * sunAmount);
            float layerShade = clamp(thickness * 0.82 - rim * 0.30 + fi * 0.03, 0.0, 1.0);
            vec3 layerCol = mix(lit, shade, layerShade);
            layerCol += lit * rim * sunAmount * 0.58;
            layerCol += lit * 0.05 * (1.0 - fi / fiMax);
            float w = layerAlpha * (1.0 - acc);
            col += layerCol * w;
            acc += w;
            if (acc > 0.985) {
                break;
            }
        }
    }
    if (acc < 0.004) {
        return vec4(0.0);
    }
    col /= acc;
    col = mix(lit * 0.76, col, smoothstep(0.0, 0.10, ray.y));
    return vec4(col, clamp(acc, 0.0, 1.0) * horizonFade);
}

// Deterministic multi-pulse lightning envelope.
float lightningPulse(float t, float rate, float salt) {
    if (rate <= 0.001) {
        return 0.0;
    }
    float period = 7.0;
    float slot = floor(t / period);
    float seed = hash21(vec2(slot, salt));
    float chance = clamp(rate * 0.72, 0.0, 0.92);
    if (seed > chance) {
        return 0.0;
    }
    float local = fract(t / period) * period;
    float strike = (seed / chance) * 4.0 + 0.4;
    float d = local - strike;
    if (d < -0.04 || d > 0.78) {
        return 0.0;
    }
    float flash = exp(-pow(max(d, 0.0) * 13.0, 2.0)) * 0.9;
    flash += step(0.0, d) * exp(-pow((d - 0.10) * 26.0, 2.0)) * 0.6;
    flash += step(0.0, d) * exp(-pow((d - 0.26) * 18.0, 2.0)) * 0.42;
    flash += step(0.0, d) * exp(-pow((d - 0.47) * 12.0, 2.0)) * 0.24;
    return flash;
}

bool projectOffset(vec3 offset, out vec2 uv) {
    vec4 clip = Projection * View * vec4(offset, 1.0);
    if (clip.w <= 0.001) {
        uv = vec2(2.0);
        return false;
    }
    uv = clip.xy / clip.w * 0.5 + 0.5;
    return true;
}

float segmentDistance(vec2 p, vec2 a, vec2 b, float aspect) {
    vec2 pa = (p - a) * vec2(aspect, 1.0);
    vec2 ba = (b - a) * vec2(aspect, 1.0);
    float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.00001), 0.0, 1.0);
    return length(pa - ba * h);
}

float lightningBolt(vec2 uv, float time, float flash) {
    if (flash < 0.015) {
        return 0.0;
    }
    float slot = floor(time / 7.0);
    float salt = hash11(slot * 3.7 + 1.1);
    vec3 bd = normalize(vec3(0.22 + (salt - 0.5) * 0.38, 0.06, -0.94));
    vec3 top = bd * 140.0 + vec3(0.0, 70.0, 0.0);
    vec3 bottom = bd * 140.0 - vec3(0.0, 55.0, 0.0);
    vec2 aTop;
    vec2 aBottom;
    if (!projectOffset(top, aTop) || !projectOffset(bottom, aBottom)) {
        return 0.0;
    }
    float aspect = Screen.x / max(Screen.y, 1.0);
    float minD = 10.0;
    vec2 prev = aTop;
    vec2 mid = aTop;
    for (int i = 0; i < 12; i++) {
        float t = float(i + 1) / 12.0;
        vec2 p = mix(aTop, aBottom, t);
        float envelope = sin(t * 3.14159);
        float rnd = hash21(vec2(float(i) * 1.37 + slot * 5.3, salt * 7.0 + 2.0)) - 0.5;
        float rnd2 = hash21(vec2(float(i) * 3.11 + slot * 1.7, salt * 3.0 + 5.0)) - 0.5;
        p += vec2(rnd * 0.12 * envelope, rnd2 * 0.02 * envelope);
        minD = min(minD, segmentDistance(uv, prev, p, aspect));
        if (i == 5) {
            mid = p;
        }
        prev = p;
    }
    for (int b = 0; b < 2; b++) {
        float fb = float(b);
        vec2 bp = mid + vec2(b == 0 ? -0.085 : 0.095, 0.02);
        vec2 prevB = mid;
        for (int j = 0; j < 5; j++) {
            float t = float(j + 1) / 5.0;
            vec2 np = bp + vec2((b == 0 ? -0.115 : 0.135) * t, 0.17 * t);
            np.x += (hash21(vec2(fb * 7.1 + float(j) * 2.3, slot * 4.1 + salt)) - 0.5) * 0.060 * sin(t * 3.14159);
            minD = min(minD, segmentDistance(uv, prevB, np, aspect) + 0.0011);
            prevB = np;
        }
    }
    float core = 1.0 - smoothstep(0.0011, 0.0048, minD);
    float halo = exp(-minD * 52.0) * 0.30 + exp(-minD * minD * 2300.0) * 0.55;
    return (core * 1.35 + halo) * flash;
}

vec3 overcastSky(vec3 ray, float time, bool winter, float flash) {
    vec3 col = mix(winter ? vec3(0.32, 0.39, 0.49) : vec3(0.19, 0.24, 0.31),
                   winter ? vec3(0.12, 0.16, 0.24) : vec3(0.055, 0.075, 0.12),
                   smoothstep(-0.05, 0.65, ray.y));
    float cov = clamp(max(GlobalFx.x, 0.55) + (winter ? 0.07 : 0.04), 0.0, 1.0);
    vec4 top = cloudDeck(ray, cov, 0.96, time, 0.018 + 0.030 * Screen.w,
            winter ? vec3(0.74, 0.80, 0.88) : vec3(0.46, 0.52, 0.61) + flash * vec3(0.25, 0.32, 0.46),
            winter ? vec3(0.32, 0.39, 0.51) : vec3(0.10, 0.13, 0.19), 0.15);
    col = mix(col, top.rgb, top.a);
    vec3 rr = vec3(ray.x * 0.94 - ray.z * 0.34, ray.y, ray.x * 0.34 + ray.z * 0.94);
    vec4 low = cloudDeck(rr, cov * 0.92, 0.62, time * 1.2 + 4.0, 0.028 + 0.045 * Screen.w,
            winter ? vec3(0.58, 0.66, 0.78) : vec3(0.27, 0.33, 0.43),
            winter ? vec3(0.23, 0.30, 0.43) : vec3(0.06, 0.08, 0.13), 0.10);
    col = mix(col, low.rgb, low.a * 0.72);
    col += vec3(0.55, 0.70, 1.0) * flash * 0.36 * (0.4 + 0.6 * ray.y);
    col = mix(col, winter ? vec3(0.62, 0.70, 0.80) : vec3(0.22, 0.27, 0.35),
            exp(-max(ray.y, 0.0) * 8.0) * 0.62);
    return col;
}

vec3 stormSky(vec3 ray, float time, float flash) {
    float dark = StormLook.w;
    float tint = StormLook.z;
    float wind = StormSettings.z;
    vec3 col = mix(vec3(0.105, 0.13, 0.18), vec3(0.022, 0.030, 0.052), smoothstep(-0.06, 0.72, ray.y));
    col *= 1.0 - dark * 0.55;
    col = mix(col, col * vec3(0.80, 0.93, 1.08), tint * 0.55);

    float cov = StormSettings.x * smoothstep(0.0, 0.22, GlobalFx.x) * (0.58 + 0.42 * GlobalFx.x);
    float ra = time * (0.015 + 0.085 * wind);
    float cr = cos(ra);
    float sr = sin(ra);
    vec3 rr = vec3(ray.x * cr - ray.z * sr, ray.y, ray.x * sr + ray.z * cr);
    vec3 rr2 = vec3(ray.x * (cr * 0.6 - sr * 0.2) - ray.z * (sr * 0.6 + cr * 0.2), ray.y, ray.x * (sr * 0.6 + cr * 0.2) + ray.z * (cr * 0.6 - sr * 0.2));

    vec3 lit = mix(vec3(0.38, 0.44, 0.55), vec3(0.62, 0.72, 0.88), flash * 0.65);
    lit = mix(lit, lit * vec3(0.78, 0.96, 1.08), tint * 0.5);
    vec3 shade = mix(vec3(0.035, 0.045, 0.075), vec3(0.16, 0.22, 0.32), flash * 0.45) * (1.0 - dark * 0.35);

    vec4 high = cloudDeck(rr, cov, 1.0, time, 0.048 + 0.070 * wind, lit, shade, 0.20 + flash * 0.55);
    col = mix(col, high.rgb, high.a);
    vec4 low = cloudDeck(rr2 + vec3(0.0, 0.015, 0.0), min(cov * 0.94 + 0.04, 1.0), 0.72, time * 1.35 + 3.7,
            0.075 + 0.10 * wind, lit * 1.08, shade * 0.72, 0.14 + flash * 0.35);
    col = mix(col, low.rgb, low.a * 0.82);

    // Green-teal supercell glow near the cloud base.
    float shelve = exp(-max(ray.y, 0.0) * 7.0) * smoothstep(0.02, 0.24, ray.y);
    col += mix(vec3(0.05, 0.12, 0.13), vec3(0.10, 0.20, 0.22), tint) * shelve * 0.55 * (0.6 + cov * 0.7);
    col += vec3(0.42, 0.58, 0.95) * flash * (0.20 + 0.28 * high.a + 0.30 * exp(-max(ray.y, 0.0) * 3.0));
    col = mix(col, vec3(0.12, 0.16, 0.22) * (1.0 - dark * 0.25), exp(-max(ray.y, 0.0) * 7.5) * 0.72);

    float bolt = lightningBolt(texCoord, time, flash);
    col += vec3(0.72, 0.84, 1.0) * bolt;
    return col;
}

vec3 infernoSky(vec3 ray, float time) {
    float glow = InfernoSettings.w;
    float smoke = InfernoSettings.z;
    float lava = InfernoLook.x;
    float wind = InfernoLook.z;
    float h = clamp(ray.y, 0.0, 1.0);
    vec3 horizon = vec3(1.0, 0.33, 0.075);
    vec3 mid = vec3(0.24, 0.050, 0.030);
    vec3 upper = vec3(0.034, 0.012, 0.017);
    vec3 col = mix(horizon * (0.34 + glow * 0.74), mid, smoothstep(0.0, 0.27, h));
    col = mix(col, upper, smoothstep(0.20, 0.82, h));

    vec3 d0 = normalize(vec3(-0.24, 0.11, -0.96));
    float toward = acos(clamp(dot(ray, d0), -1.0, 1.0));
    col += vec3(1.0, 0.48, 0.14) * glow * 0.95 * exp(-toward * toward * 9.5);

    float cov = smoke * smoothstep(0.0, 0.20, GlobalFx.x) * (0.55 + 0.45 * GlobalFx.x);
    if (ray.y > 0.004 && cov > 0.01) {
        vec4 c1 = cloudDeck(ray, cov, 0.92, time, 0.026 + 0.045 * wind, vec3(0.46, 0.16, 0.085), vec3(0.035, 0.019, 0.023), 0.25);
        col = mix(col, c1.rgb, c1.a * 0.94);
        vec4 c2 = cloudDeck(vec3(ray.x, ray.y * 1.12, ray.z) + vec3(0.0, 0.015, 0.0), cov * 0.92, 0.58, time * 1.2 + 3.7,
                0.045 + 0.06 * wind, vec3(0.74, 0.27, 0.085), vec3(0.022, 0.012, 0.017), 0.42);
        col = mix(col, c2.rgb, c2.a * 0.78);

        // Molten veins glow through the smoke layer.
        vec2 sp = ray.xz / (ray.y + 0.22) * 1.55;
        float n = fbm2(sp * 1.55 + vec2(time * 0.045, time * 0.02), 4);
        float ridged = abs(n * 2.0 - 1.0);
        float veins = pow(clamp(1.0 - ridged, 0.0, 1.0), 9.0) * smoothstep(0.02, 0.22, ray.y);
        col += vec3(1.0, 0.42, 0.09) * veins * lava * (0.35 + 0.65 * smoke) * (0.35 + glow * 0.85);
    }
    col += vec3(1.0, 0.32, 0.07) * exp(-max(ray.y, 0.0) * 7.0) * glow * 0.34;
    return col;
}

vec3 infernoTerrain(vec3 color, vec3 view, vec3 ray) {
    float d = length(view);
    vec3 c = color;
    c = mix(c, c * vec3(1.20, 0.76, 0.56) + vec3(0.060, 0.017, 0.004), 0.74);
    // Smoky fog is controlled only by this mode's own slider, never by the global add-on fog.
    float f = 1.0 - exp(-d * 0.006 * mix(0.55, 1.5, InfernoLook.w) * 0.8125);
    c = mix(c, vec3(0.32, 0.095, 0.042), clamp(f, 0.0, 0.82));
    c += vec3(1.0, 0.38, 0.10) * InfernoSettings.w * (0.045 + 0.05 * exp(-max(ray.y, 0.0) * 4.0));
    return c;
}

vec3 summerSky(vec3 ray, float time) {
    vec3 sunDir = normalize(vec3(-0.28, 0.62, -0.73));
    float sunAmt = SummerSettings.y;
    float wind = SummerLook.z;
    float toward = dot(ray, sunDir);
    float h = clamp(ray.y, 0.0, 1.0);
    vec3 zenith = vec3(0.035, 0.20, 0.64);
    vec3 horizon = vec3(0.60, 0.84, 1.0);
    vec3 col = mix(horizon, zenith, pow(h, 0.50));
    col = mix(col, vec3(0.90, 0.95, 1.0), pow(1.0 - clamp(h * 1.25, 0.0, 1.0), 5.0) * 0.35);

    float disc = smoothstep(0.99915, 0.99972, toward);
    float halo = exp((toward - 1.0) * mix(26.0, 54.0, sunAmt));
    col += vec3(1.0, 0.94, 0.76) * (disc * 1.7 + halo * 0.42) * sunAmt;

    float cov = SummerSettings.x * smoothstep(0.0, 0.20, GlobalFx.x) * (0.58 + 0.42 * GlobalFx.x);
    if (ray.y > 0.004 && cov > 0.01) {
        vec4 c1 = cloudDeck(ray, cov, 0.96, time, 0.016 + 0.024 * wind, vec3(1.0, 0.985, 0.955), vec3(0.47, 0.62, 0.86), 0.82);
        c1.rgb += vec3(1.0, 0.86, 0.64) * pow(max(toward, 0.0), 26.0) * 0.55;
        col = mix(col, c1.rgb, c1.a);
        vec4 c2 = cloudDeck(vec3(ray.x, ray.y * 1.08, ray.z) + vec3(0.0, 0.015, 0.0), cov * 0.82, 0.52,
                time * 1.15 + 5.0, 0.028 + 0.03 * wind, vec3(1.0, 0.972, 0.93), vec3(0.60, 0.75, 0.94), 0.52);
        col = mix(col, c2.rgb, c2.a * 0.68);
    }

    float rb = SummerLook.y;
    if (rb > 0.01 && ray.y > 0.02) {
        float anti = acos(clamp(dot(ray, -sunDir), -1.0, 1.0));
        float band = exp(-pow((anti - 0.715) / 0.040, 2.0)) + exp(-pow((anti - 0.74) / 0.15, 2.0)) * 0.24;
        float hueT = clamp((0.748 - anti) / 0.078, 0.0, 1.0);
        vec3 rainbow = hsv2rgb(hueT * 0.78, 0.74, 1.0);
        float mask = smoothstep(0.025, 0.20, ray.y) * (0.55 + 0.45 * smoothstep(-0.2, 0.4, ray.y));
        col += rainbow * band * rb * mask * 0.55;
    }
    col += vec3(0.5, 0.72, 0.98) * 0.05 * exp(-max(ray.y, 0.0) * 5.0);
    return col;
}

vec3 summerTerrain(vec3 color, vec3 view, vec3 ray) {
    float d = length(view);
    vec3 c = color * vec3(1.07, 1.02, 0.95);
    vec3 lit = 1.0 - exp(-c * 1.42);
    c = mix(c, lit * vec3(1.04, 1.0, 0.94), 0.16);
    float f = 1.0 - exp(-d * 0.0030);
    c = mix(c, vec3(0.68, 0.83, 0.98), f * 0.44);
    c += vec3(0.10, 0.068, 0.02) * SummerLook.w;
    return c;
}

vec3 sunShafts(vec3 color, vec2 uv, vec3 sunDir, float strength, vec3 tint) {
    if (strength <= 0.01 || ShaderFlagsA.y < 0.5) {
        return color;
    }
    vec4 clip = Projection * View * vec4(sunDir, 0.0);
    if (clip.w <= 0.0) {
        return color;
    }
    vec2 sunUv = clip.xy / clip.w * 0.5 + 0.5;
    if (any(lessThan(sunUv, vec2(0.0))) || any(greaterThan(sunUv, vec2(1.0)))) {
        return color;
    }
    float sunVisible = step(0.9999, texture(SceneDepth, sunUv).r);
    if (sunVisible < 0.5) {
        return color;
    }
    float vis = 0.0;
    float shaft = 0.0;
    for (int i = 1; i <= 10; i++) {
        float f = float(i) / 11.0;
        vec2 u = mix(uv, sunUv, f);
        float sky = step(0.9999, texture(SceneDepth, u).r);
        vis += sky / 10.0;
        float n = noise2(vec2(f * 5.0 + CameraTime.w * 0.03, uv.x * 3.4 + uv.y * 2.2));
        shaft += sky * (0.55 + 0.45 * n) / 10.0;
    }
    float facing = pow(max(dot(normalize(mat3(InverseView) * vec3(0.0, 0.0, -1.0)), sunDir), 0.0), 3.0);
    vec2 aspect = vec2(Screen.x / max(Screen.y, 1.0), 1.0);
    float fall = pow(max(0.0, 1.0 - length((uv - sunUv) * aspect)), 3.0);
    color += tint * strength * (shaft * 0.40 + fall * 0.18) * (0.35 + 0.65 * facing) * (0.25 + 0.75 * vis);
    return color;
}

vec3 sakuraMode(vec3 base, float depth, vec3 ray, vec3 view) {
    float time = CameraTime.w;
    if (depth >= 0.999999) {
        vec3 zenith = vec3(0.25, 0.47, 0.90);
        vec3 horizon = vec3(1.0, 0.68, 0.83);
        float h = clamp(ray.y, 0.0, 1.0);
        vec3 col = mix(horizon, zenith, pow(h, 0.58));
        col = mix(col, vec3(1.0, 0.86, 0.92), exp(-max(ray.y, 0.0) * 8.0) * 0.28);
        vec3 sunDir = normalize(vec3(-0.32, 0.46, -0.83));
        float toward = max(dot(ray, sunDir), 0.0);
        col += vec3(1.0, 0.88, 0.80) * (pow(toward, 700.0) * 0.95 + exp((toward - 1.0) * 24.0) * 0.20);
        float cov = GlobalFx.x * 1.04;
        vec4 cl = cloudDeck(ray, cov, 0.82, time, 0.020, vec3(0.99, 0.91, 0.955), vec3(0.74, 0.60, 0.82), 0.4);
        col = mix(col, cl.rgb, cl.a * 0.88);
        float hz = exp(-max(ray.y, 0.0) * 7.0);
        col = mix(col, vec3(0.98, 0.70, 0.82), hz * 0.30);
        return col;
    }
    float tint = SakuraAppearance.z;
    vec3 rosy = base * vec3(1.08, 0.77, 0.88) + vec3(0.055, 0.012, 0.040);
    vec3 col = mix(base, rosy, tint);
    float d = length(view);
    float pinkVeil = 1.0 - exp(-d * 0.0032);
    col = mix(col, vec3(1.0, 0.78, 0.86), clamp(pinkVeil * 0.24 * (0.35 + tint), 0.0, 0.4));
    return col;
}
