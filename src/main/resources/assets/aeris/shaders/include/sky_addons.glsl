// Independent add-on sky shaders: each can be switched on separately on top of any atmosphere.

vec3 addonStars(vec3 color, vec3 ray, float depth, float strength) {
    if (depth < 0.999999 || ShaderFlagsB.z < 0.5 || strength <= 0.01) {
        return color;
    }
    vec3 s = starField(ray, 0.95, CameraTime.w, 1.0) * (0.25 + strength * 0.95);
    return color + s;
}

vec3 addonNebula(vec3 color, vec3 ray, float depth, float strength) {
    if (depth < 0.999999 || ShaderFlagsC.x < 0.5 || strength <= 0.01) {
        return color;
    }
    vec3 p = ray * 2.4 + vec3(CameraTime.w * 0.004, 0.0, CameraTime.w * 0.002);
    vec3 warp = vec3(
        fbm3(p * 1.2 + vec3(1.0, 2.0, 3.0), 3),
        fbm3(p * 1.3 + vec3(4.0, 1.0, 7.0), 3),
        fbm3(p * 1.4 + vec3(2.0, 6.0, 1.0), 3)
    );
    float n = fbm3(p * 1.8 + warp * 2.0, 4);
    float fil = fbm3(p * 4.2 - warp * 1.2 + vec3(5.0), 3);
    float clouds = smoothstep(0.50, 0.82, n);
    vec3 cA = hsv2rgb(fract(0.76), 0.70, 1.0);
    vec3 cB = hsv2rgb(fract(0.52), 0.62, 1.0);
    vec3 cC = hsv2rgb(fract(0.91), 0.60, 1.0);
    vec3 gas = mix(cA, cB, clouds) * clouds + cC * pow(max(0.0, fil * 0.8 - 0.12), 2.0) * 0.55;
    return color + gas * strength * 0.85;
}

vec3 addonAurora(vec3 color, vec3 ray, float depth, float strength) {
    if (depth < 0.999999 || ShaderFlagsB.w < 0.5 || strength <= 0.01) {
        return color;
    }
    float elev = clamp(ray.y, -0.2, 1.0);
    if (elev < -0.02) {
        return color;
    }
    float t = CameraTime.w * 0.75;
    float curtains = 0.0;
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float phase = sin(ray.x * (2.4 + fi * 0.9) + ray.z * (1.7 - fi * 0.3) + t * (0.30 + fi * 0.09)
                + sin(ray.z * (2.6 + fi * 0.4) + ray.x * 1.5 - t * 0.23) * 0.9)
                + 0.45 * sin(ray.z * (3.2 + fi * 0.5) - ray.x * (1.4 + fi * 0.2) - t * 0.31);
        float height = 0.24 + fi * 0.115 + phase * 0.085;
        float width = 0.075 + 0.016 * fi;
        float band = exp(-pow((elev - height) / width, 2.0));
        float rayStrength = 0.55 + 0.45 * noise2(vec2((ray.x + ray.z) * (11.0 + fi * 3.0) + t * 0.35, elev * 5.0 + fi * 2.0));
        curtains += band * rayStrength * smoothstep(-0.02, 0.10, elev);
    }
    vec3 green = vec3(0.22, 1.0, 0.66);
    vec3 teal = vec3(0.20, 0.82, 1.0);
    vec3 violet = vec3(0.68, 0.36, 1.0);
    vec3 palette = mix(green, teal, 0.45);
    vec3 auroraTint = mix(palette, violet, smoothstep(0.35, 0.92, elev));
    return color + auroraTint * curtains * strength * 0.95;
}

vec3 addonGrid(vec3 color, vec3 ray, float depth) {
    if (depth < 0.999999 || ShaderFlagsC.y < 0.5) {
        return color;
    }
    float s = ShaderFlagsC.z;
    if (s <= 0.01) {
        return color;
    }
    float t = CameraTime.w * 0.6;
    vec3 total = vec3(0.0);
    float hline = exp(-abs(ray.y) * 65.0);
    total += mix(vec3(1.0, 0.22, 0.82), vec3(0.22, 0.88, 1.0), smoothstep(0.0, 0.25, ray.y))
            * hline * 1.0 * (0.55 + 0.9 * s);
    if (ray.y > 0.0 && ray.y < 0.30) {
        float plane = 0.30 / max(ray.y, 0.012);
        vec2 gp = vec2(ray.x * plane * 1.4 + t * 0.6, plane * 1.5 - t * 0.9);
        vec2 gf = abs(fract(gp) - 0.5);
        float gridLine = 1.0 - smoothstep(0.025, 0.065, min(gf.x, gf.y));
        float fade = smoothstep(0.0, 0.04, ray.y) * (1.0 - smoothstep(0.24, 0.30, ray.y));
        total += mix(vec3(1.0, 0.25, 0.85), vec3(0.25, 0.90, 1.0), smoothstep(0.02, 0.22, ray.y))
                * gridLine * 0.85 * fade * (0.40 + 0.80 * s);
    }
    return color + total * s;
}

vec3 applySkyAddons(vec3 color, vec3 ray, float depth) {
    color = addonStars(color, ray, depth, AddonStrength.y);
    color = addonNebula(color, ray, depth, AddonStrength.w);
    color = addonAurora(color, ray, depth, AddonStrength.z);
    color = addonGrid(color, ray, depth);
    return color;
}
