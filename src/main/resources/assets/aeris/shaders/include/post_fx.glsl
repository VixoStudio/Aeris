// Final cinematic pass: lens droplets, soft bloom, vignette and colour grading.

vec3 lensSample(vec2 uv, vec3 fallback) {
    vec2 cu = clamp(uv, vec2(0.002), vec2(0.998));
    return texture(SceneDepth, cu).r >= 0.99999 ? fallback : texture(SceneColor, cu).rgb;
}

vec3 applyLensDrops(vec3 color, vec2 uv, float amount) {
    if (amount <= 0.01) {
        return color;
    }
    float t = CameraTime.w;
    float aspect = Screen.x / max(Screen.y, 1.0);
    vec2 auv = vec2(uv.x * aspect, uv.y);

    // Static micro droplets sitting on the lens.
    vec2 grid = vec2(8.0 * aspect, 8.0);
    vec2 gp = auv * grid;
    vec2 gc = floor(gp);
    vec2 gf = fract(gp);
    float seed = hash21(gc + 3.7);
    vec2 center = 0.24 + 0.52 * vec2(hash21(gc + 11.3), hash21(gc + 17.9));
    float radius = 0.050 + 0.085 * seed;
    vec2 delta = gf - center;
    float dist = length(delta);
    float present = step(1.0 - (0.28 + amount * 0.62), seed);
    float shape = 1.0 - smoothstep(radius * 0.62, radius, dist);
    float drop = shape * present;
    vec2 nrm = delta / max(radius, 0.001);
    vec2 off = nrm * drop * (0.014 + 0.022 * amount) / vec2(aspect, 1.0);
    vec3 refracted = lensSample(uv - off, color * 1.07 + vec3(0.015, 0.025, 0.04));
    float glint = (1.0 - smoothstep(0.0, radius * 0.42, length(delta + vec2(radius * 0.27, radius * 0.30)))) * present;
    float rim = smoothstep(radius * 0.72, radius, dist) * shape * present;
    vec3 dropCol = refracted + vec3(0.62, 0.74, 0.90) * glint * 0.50 + vec3(0.20, 0.28, 0.40) * rim * 0.20;
    color = mix(color, dropCol, drop * 0.70);

    // Larger drops sliding down the screen.
    float cols = 6.0;
    float colId = floor(auv.x * cols);
    float rnd = hash21(vec2(colId, 5.3));
    float active = step(1.0 - (0.25 + amount * 0.55), rnd);
    float cx = fract(auv.x * cols) - (0.32 + 0.36 * hash21(vec2(colId, 9.1)));
    float speed = 0.10 + rnd * 0.15;
    float cyRaw = auv.y - t * speed - rnd * 3.7;
    float cy = cyRaw - floor(cyRaw + 0.5);
    float wob = sin(cy * 34.0 + t * 2.3 + rnd * 20.0) * 0.012;
    float dx = cx - wob;
    float dyHead = cy + 0.075;
    float head = length(vec2(dx / 0.042, dyHead / 0.075));
    float headMask = (1.0 - smoothstep(0.55, 1.02, head)) * active;
    float up = -cy;
    float trail = exp(-dx * dx * 950.0) * smoothstep(0.02, 0.08, up) * (1.0 - smoothstep(0.08, 0.34, up)) * active * 0.65;
    float slide = clamp(headMask + trail, 0.0, 1.0);
    float lens = 1.0 - smoothstep(0.40, 1.05, head);
    vec2 slideOff = vec2(dx, dyHead) * vec2(0.10, 0.12) * lens * active / vec2(aspect, 1.0);
    vec3 slideRefr = lensSample(uv - slideOff * 0.42, color * 1.06 + vec3(0.012, 0.02, 0.035));
    float slideGlint = (1.0 - smoothstep(0.0, 0.42, length(vec2(dx + 0.017, dyHead + 0.012)))) * active;
    vec3 slideCol = slideRefr + vec3(0.65, 0.78, 0.94) * slideGlint * 0.55;
    return mix(color, slideCol, slide * (0.36 + 0.20 * amount));
}

vec3 applyBloom(vec3 color, vec2 uv, float strength) {
    if (strength <= 0.01) {
        return color;
    }
    vec2 px = 1.0 / Screen.xy;
    // Smooth 5x5 Gaussian on a small radius: reads as a soft glow around broad highlights.
    // Sparse wide ring taps (the old version) copied thin bright text/nametags as ghost images
    // and blew out bright walls by sampling the center pixel for sky taps.
    float radius = mix(2.0, 6.0, clamp(Performance.x / 2.0, 0.0, 1.0));
    vec3 sum = vec3(0.0);
    float weightSum = 0.0;
    for (int iy = -2; iy <= 2; iy++) {
        for (int ix = -2; ix <= 2; ix++) {
            float fx = float(ix);
            float fy = float(iy);
            float w = exp(-(fx * fx + fy * fy) * 0.42);
            vec2 u = clamp(uv + vec2(fx, fy) * (radius * 0.5) * px, vec2(0.001), vec2(0.999));
            vec3 s = texture(SceneColor, u).rgb;
            float peak = max(max(s.r, s.g), s.b);
            float bright = smoothstep(0.80, 1.0, peak);
            sum += s * (w * bright);
            weightSum += w;
        }
    }
    sum /= max(weightSum, 0.0001);
    vec3 base = clamp(color, vec3(0.0), vec3(1.0));
    vec3 hot = max(base - vec3(0.88), vec3(0.0));
    vec3 glow = clamp(sum * 0.55 + hot * 0.30, vec3(0.0), vec3(1.0)) * (strength * 0.34);
    return 1.0 - (1.0 - base) * (1.0 - glow);
}

vec3 addonFogTint(float mode) {
    if (isMode(2.0)) {
        return vec3(0.62, 0.70, 0.80);
    }
    if (isMode(14.0)) {
        return vec3(0.55, 0.24, 0.10);
    }
    if (isMode(15.0)) {
        return vec3(0.68, 0.83, 0.98);
    }
    if (isMode(16.0)) {
        return vec3(0.72, 0.86, 0.98);
    }
    if (isMode(18.0)) {
        return vec3(0.34, 0.10, 0.42);
    }
    if (isMode(19.0)) {
        return vec3(0.05, 0.03, 0.10);
    }
    if (isMode(20.0)) {
        return vec3(0.07, 0.13, 0.20);
    }
    if (isMode(13.0)) {
        return vec3(0.16, 0.21, 0.28);
    }
    if (isMode(9.0) || isMode(10.0) || isMode(11.0) || isMode(12.0)) {
        return vec3(0.05, 0.05, 0.12);
    }
    return vec3(0.55, 0.66, 0.82);
}

vec3 applyAddonFog(vec3 color, vec3 view, float depth) {
    // Every active atmosphere already draws its own fog/haze/mist, so the add-on fog layer is
    // hard-gated to vanilla "off" weather; it can never double up on Inferno, Storm, etc.
    if (!isMode(0.0) || depth >= 0.999999 || ShaderFlagsA.z < 0.5 || GlobalFx.y <= 0.01) {
        return color;
    }
    float dist = length(view);
    float amt = 1.0 - exp(-dist * 0.0045 * GlobalFx.y);
    return mix(color, addonFogTint(Environment.w), clamp(amt, 0.0, 0.88));
}

vec3 applyFirefliesOverlay(vec3 color, vec2 uv, float strength) {
    if (strength <= 0.01) {
        return color;
    }
    float t = CameraTime.w;
    float aspect = Screen.x / max(Screen.y, 1.0);
    vec3 total = vec3(0.0);
    for (int layer = 0; layer < 2; layer++) {
        float fl = float(layer);
        vec2 grid = vec2(7.0 * aspect, 5.0) * (1.0 + fl * 0.55);
        vec2 p = vec2(uv.x * aspect, uv.y) * grid + vec2(t * (0.035 + fl * 0.02), -t * (0.025 + fl * 0.015)) + fl * 13.7;
        vec2 cell = floor(p);
        vec2 f = fract(p) - 0.5;
        float seed = hash21(cell + fl * 7.1);
        if (seed > 0.38) {
            vec2 wob = vec2(sin(t * 0.9 + seed * 31.0), cos(t * 0.7 + seed * 17.0)) * 0.16;
            vec2 off = (vec2(hash21(cell + 3.3), hash21(cell + 9.1)) - 0.5) * 0.55 + wob;
            float d = length(f - off);
            float pulse = 0.45 + 0.55 * pow(0.5 + 0.5 * sin(t * (1.3 + seed * 1.7) + seed * 60.0), 2.0);
            float glow = exp(-d * d * mix(120.0, 52.0, seed)) * pulse;
            float core = exp(-d * d * 1500.0) * pulse;
            vec3 tint = mix(vec3(0.72, 1.0, 0.40), vec3(1.0, 0.88, 0.40), seed);
            total += tint * (glow * 0.55 + core * 0.95);
        }
    }
    return color + total * strength * 0.9;
}

vec3 applyVignette(vec3 color, vec2 uv, float strength) {
    if (strength <= 0.01) {
        return color;
    }
    vec2 q = uv * 2.0 - 1.0;
    q.x *= min(1.0, Screen.x / max(Screen.y, 1.0)) * 0.75;
    float v = smoothstep(0.55, 1.55, length(q));
    return color * (1.0 - v * strength * 0.62);
}

vec3 applyGrade(vec3 color, float saturation, float warmth, float contrast) {
    float l = luma(color);
    color = mix(vec3(l), color, clamp(0.5 + (saturation - 0.5) * 1.5, 0.0, 1.5));
    float w = warmth * 2.0 - 1.0;
    color *= vec3(1.0 + w * 0.06, 1.0 + w * 0.012, 1.0 - w * 0.06);
    float c = 0.86 + contrast * 0.28;
    color = (color - 0.5) * c + 0.5;
    return clamp(color, 0.0, 1.0);
}
