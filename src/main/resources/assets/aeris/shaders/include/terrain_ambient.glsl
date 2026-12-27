// Night ambient fill for atmospheres whose sky does not follow the world clock: day skies
// (Sunrise, Dust, Sakura, Summer, Frost, Solar), Inferno, Synthwave and every cosmic mode.
// Vanilla night light is almost zero, so without this pass dark terrain stayed black under a
// bright themed sky. The fill is now darkness-weighted and screen-blended: it only lifts dark
// pixels and leaves already lit surfaces (white walls, torch-lit rooms, nametags) untouched,
// so interiors are never blown out. Strength is configurable in the ClickGUI (ExtraFx.x).

vec3 applyTerrainAmbient(vec3 color, bool sky) {
    if (sky) {
        return color;
    }
    float night = 1.0 - smoothstep(0.16, 0.80, Environment.x);
    float amount = clamp(ExtraFx.x, 0.0, 1.0);
    if (night <= 0.001 || amount <= 0.001) {
        return color;
    }
    vec3 fill;
    float strength;
    if (isMode(3.0)) {
        fill = vec3(1.00, 0.58, 0.36);
        strength = 0.44;
    } else if (isMode(4.0)) {
        fill = vec3(0.95, 0.72, 0.40);
        strength = 0.42;
    } else if (isMode(5.0)) {
        fill = vec3(0.94, 0.64, 0.74);
        strength = 0.44;
    } else if (isMode(6.0)) {
        fill = vec3(0.42, 0.36, 0.68);
        strength = 0.34;
    } else if (isMode(7.0)) {
        fill = vec3(0.34, 0.44, 0.68);
        strength = 0.38;
    } else if (isMode(8.0)) {
        fill = vec3(0.62, 0.16, 0.18);
        strength = 0.44;
    } else if (isMode(9.0)) {
        fill = vec3(0.20, 0.58, 0.58);
        strength = 0.40;
    } else if (isMode(10.0)) {
        fill = vec3(0.50, 0.32, 0.72);
        strength = 0.40;
    } else if (isMode(11.0)) {
        fill = vec3(0.42, 0.48, 0.78);
        strength = 0.40;
    } else if (isMode(12.0)) {
        fill = vec3(0.78, 0.46, 0.24);
        strength = 0.42;
    } else if (isMode(14.0)) {
        fill = vec3(1.00, 0.34, 0.10);
        strength = 0.36 + 0.10 * InfernoSettings.w;
    } else if (isMode(15.0)) {
        fill = vec3(0.72, 0.82, 0.92);
        strength = 0.50;
    } else if (isMode(16.0)) {
        fill = vec3(0.58, 0.78, 0.98);
        strength = 0.48;
    } else if (isMode(17.0)) {
        fill = vec3(1.00, 0.70, 0.34);
        strength = 0.50;
    } else if (isMode(18.0)) {
        fill = mix(vec3(0.74, 0.30, 0.94), vec3(0.20, 0.62, 0.88), 0.45);
        strength = 0.42;
    } else if (isMode(19.0)) {
        fill = vec3(0.38, 0.24, 0.62);
        strength = 0.36;
    } else if (isMode(20.0)) {
        fill = vec3(0.36, 0.58, 0.64);
        strength = 0.40;
    } else {
        return color;
    }
    vec3 base = clamp(color, vec3(0.0), vec3(1.0));
    float lum = luma(base);
    // Only genuinely dark pixels get lifted. Anything above ~0.22 (torch-lit interiors, white
    // walls, glowing blocks) keeps its original brightness, so rooms never wash out.
    float darkness = 1.0 - smoothstep(0.015, 0.22, lum);
    float lift = strength * amount * night * darkness * (0.55 + 0.45 * (1.0 - lum));
    // Screen blend: bounded by 1.0, preserves texture detail instead of clipping to white.
    vec3 glow = clamp(fill * lift, vec3(0.0), vec3(0.92));
    return 1.0 - (1.0 - base) * (1.0 - glow);
}
