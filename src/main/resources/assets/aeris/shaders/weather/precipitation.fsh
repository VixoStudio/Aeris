#version 150
#moj_import <aeris:frame.glsl>

in vec2 dropUv;
in float opacity;
in float snowMode;
in float sparkle;
in float splashMode;
in float petalLight;
out vec4 fragColor;

vec3 hsvToRgb(float hue, float saturation) {
    vec3 channels = clamp(abs(fract(hue + vec3(0.0, 0.666667, 0.333333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
    return mix(vec3(1.0), channels, saturation);
}

void main() {
    vec2 p = dropUv * 2.0 - 1.0;
    float alpha;
    vec3 tint;
    if (snowMode > 22.5) {
        // Frost: six-point diamond dust sparkle.
        float r2 = dot(p, p);
        float radius = sqrt(r2);
        float core = exp(-r2 * 15.0);
        float halo = exp(-r2 * 3.0);
        float arms = exp(-abs(p.x) * 34.0 - abs(p.y) * 4.2) + exp(-abs(p.y) * 34.0 - abs(p.x) * 4.2);
        arms += 0.7 * (exp(-abs(p.x - p.y) * 30.0 - abs(p.x + p.y) * 5.5) + exp(-abs(p.x + p.y) * 30.0 - abs(p.x - p.y) * 5.5));
        float glint = 0.75 + 0.25 * sin(CameraTime.w * (2.0 + sparkle * 3.0) + sparkle * 45.0);
        alpha = (core * 0.9 + halo * 0.22 + arms * 0.34) * glint * (1.0 - smoothstep(0.70, 1.0, radius));
        tint = mix(vec3(0.70, 0.90, 1.0), vec3(1.0, 1.0, 1.0), sparkle) * (0.8 + 0.35 * FrostSettings.z);
    } else if (snowMode > 21.5) {
        // Alien planet stardust.
        float r2 = dot(p, p);
        float radius = sqrt(r2);
        float core = exp(-r2 * 13.0);
        float halo = exp(-r2 * 3.2);
        float cross = exp(-abs(p.x) * 30.0 - abs(p.y) * 5.0) + exp(-abs(p.y) * 30.0 - abs(p.x) * 5.0);
        float twinkle = 0.78 + 0.22 * sin(CameraTime.w * (1.6 + sparkle * 2.0) + sparkle * 60.0);
        alpha = (core * 0.86 + halo * 0.26 + cross * 0.26) * twinkle * (1.0 - smoothstep(0.72, 1.0, radius));
        tint = mix(vec3(0.35, 1.0, 0.86), vec3(1.0, 0.82, 0.45), sparkle) * 1.05;
    } else if (snowMode > 20.5) {
        // Void orbs: dark core wrapped in a violet-cyan halo.
        float r2 = dot(p, p);
        float radius = sqrt(r2);
        float halo = exp(-r2 * 2.4);
        float ring = exp(-pow((radius - 0.42) / 0.11, 2.0));
        float core = 1.0 - smoothstep(0.0, 0.30, radius);
        float pulse = 0.78 + 0.22 * sin(CameraTime.w * (1.4 + sparkle) + sparkle * 70.0);
        alpha = (halo * 0.38 + ring * 0.72 + core * 0.22) * pulse * (1.0 - smoothstep(0.78, 1.0, radius));
        tint = mix(vec3(0.52, 0.28, 1.0), vec3(0.30, 0.90, 1.0), sparkle);
    } else if (snowMode > 19.5) {
        // Solar sparks: bright golden grain with a cross flare.
        float r2 = dot(p, p);
        float radius = sqrt(r2);
        float core = exp(-r2 * 14.0);
        float halo = exp(-r2 * 2.8);
        float cross = exp(-abs(p.x) * 28.0 - abs(p.y) * 4.8) + exp(-abs(p.y) * 28.0 - abs(p.x) * 4.8);
        float flicker = 0.76 + 0.24 * sin(CameraTime.w * (6.0 + sparkle * 7.0) + sparkle * 52.0);
        alpha = (core * 0.92 + halo * 0.34 + cross * 0.28) * flicker * (1.0 - smoothstep(0.74, 1.0, radius));
        tint = mix(vec3(1.0, 0.50, 0.10), vec3(1.0, 0.96, 0.72), sparkle) * (0.9 + 0.25 * flicker);
    } else if (snowMode > 18.5) {
        // Synthwave neon dust.
        float r2 = dot(p, p);
        float radius = sqrt(r2);
        float core = exp(-r2 * 13.0);
        float halo = exp(-r2 * 2.6);
        float line = exp(-abs(p.x) * 30.0 - abs(p.y) * 5.0) + exp(-abs(p.y) * 30.0 - abs(p.x) * 5.0);
        float pulse = 0.72 + 0.28 * sin(CameraTime.w * (2.2 + sparkle * 2.0) + sparkle * 40.0);
        alpha = (core * 0.86 + halo * 0.32 + line * 0.32) * pulse * (1.0 - smoothstep(0.74, 1.0, radius));
        tint = mix(vec3(1.0, 0.22, 0.82), vec3(0.22, 0.88, 1.0), sparkle) * 1.10;
    } else if (snowMode > 17.5) {
        // Glowing volcanic embers.
        float r2 = dot(p, p);
        float radius = sqrt(r2);
        float flicker = 0.78 + 0.22 * sin(CameraTime.w * (9.0 + sparkle * 8.0) + sparkle * 50.0);
        float core = exp(-r2 * 9.0);
        float halo = exp(-r2 * 2.1);
        alpha = (core * 0.92 + halo * 0.34) * flicker * (1.0 - smoothstep(0.74, 1.0, radius));
        tint = mix(vec3(1.0, 0.24, 0.04), vec3(1.0, 0.84, 0.36), sparkle) * (1.0 + flicker * 0.2);
        alpha *= 0.55 + 0.45 * InfernoSettings.w;
    } else if (snowMode > 13.5) {
        // Fireflies with a warm living pulse.
        float r2 = dot(p, p);
        float radius = sqrt(r2);
        float pulse = 0.72 + 0.28 * sin(CameraTime.w * (2.2 + sparkle * 2.4) + sparkle * 61.0);
        float core = exp(-r2 * 13.0);
        float halo = exp(-r2 * 2.8);
        alpha = (core * 0.95 + halo * 0.38) * pulse * (1.0 - smoothstep(0.7, 1.0, radius));
        tint = mix(vec3(0.72, 1.0, 0.42), vec3(1.0, 0.90, 0.38), sparkle) * (0.85 + 0.25 * pulse);
    } else if (snowMode > 12.5) {
        // Summer pollen.
        float r2 = dot(p, p);
        float core = exp(-r2 * 6.4);
        alpha = core * (1.0 - smoothstep(0.62, 0.98, sqrt(r2))) * (0.42 + 0.20 * sparkle);
        tint = mix(vec3(1.0, 0.82, 0.42), vec3(1.0, 0.96, 0.78), sparkle) * (0.65 + 0.35 * Environment.x);
    } else if (snowMode > 11.5) {
        // Star-dust motes around the player in space modes.
        float r2 = dot(p, p);
        float radius = sqrt(r2);
        float core = exp(-r2 * 16.0);
        float halo = exp(-r2 * 3.4);
        float cross = exp(-abs(p.x) * 34.0 - abs(p.y) * 5.2) + exp(-abs(p.y) * 34.0 - abs(p.x) * 5.2);
        alpha = (core * 0.86 + halo * 0.20 + cross * 0.24) * (1.0 - smoothstep(0.72, 1.0, radius));
        vec3 neb = mix(vec3(0.66, 0.36, 1.0), vec3(0.42, 0.90, 1.0), sparkle);
        vec3 gal = mix(vec3(0.76, 0.86, 1.0), vec3(1.0, 0.90, 0.72), sparkle);
        vec3 bh = mix(vec3(1.0, 0.54, 0.20), vec3(0.56, 0.80, 1.0), sparkle);
        tint = isMode(10.0) ? neb : (isMode(11.0) ? gal : bh);
        tint *= 1.05 + sparkle * 0.4;
    } else if (snowMode > 10.5) {
        // Volcanic ash flakes.
        float r2 = dot(p, p);
        float radius = sqrt(r2);
        float flake = exp(-r2 * 5.5) * (1.0 - smoothstep(0.56, 0.95, radius));
        alpha = flake * (0.46 + 0.30 * sparkle);
        tint = mix(vec3(0.19, 0.15, 0.14), vec3(0.52, 0.37, 0.29), sparkle) * (0.52 + 0.48 * Environment.x);
        tint += vec3(0.30, 0.10, 0.02) * sparkle * InfernoSettings.w * 0.55;
    } else if (snowMode > 8.5) {
        float radius = length(p);
        float core = exp(-radius * radius * 18.0);
        float halo = exp(-radius * radius * 3.2);
        alpha = (core * 0.56 + halo * 0.12) * (1.0 - smoothstep(0.78, 1.0, radius));
        tint = mix(vec3(0.77, 0.12, 0.08), vec3(1.0, 0.48, 0.19), sparkle);
    } else if (snowMode > 7.5) {
        float taper = smoothstep(-1.0, -0.75, p.y) * (1.0 - smoothstep(0.82, 1.0, p.y));
        float tail = exp(-p.x * p.x * 24.0) * taper;
        float glow = exp(-p.x * p.x * 4.5) * taper;
        float head = exp(-p.x * p.x * 105.0 - pow(p.y - 0.66, 2.0) * 18.0);
        alpha = (tail * 0.38 + glow * 0.10 + head * 0.92) * (0.58 + MeteorSettings.y * 0.72);
        tint = mix(vec3(1.0, 0.38, 0.17), vec3(1.0, 0.96, 0.77),
                smoothstep(-0.7, 0.85, p.y) + head * 0.15);
    } else if (snowMode > 5.5) {
        float radius = length(p);
        float core = exp(-radius * radius * 16.0);
        float halo = exp(-radius * radius * 3.0);
        alpha = (core * 0.78 + halo * 0.20) * (1.0 - smoothstep(0.73, 1.0, radius));
        tint = mix(vec3(1.0, 0.65, 0.31), vec3(1.0, 0.94, 0.74), sparkle) * (0.66 + MeteorSettings.y * 0.58);
    } else if (snowMode > 3.5) {
        float radius = length(p);
        float core = exp(-radius * radius * 18.0);
        float haze = exp(-radius * radius * 3.8);
        alpha = (core * 0.55 + haze * 0.17) * (1.0 - smoothstep(0.72, 1.0, radius));
        tint = mix(vec3(0.36, 0.26, 0.60), vec3(0.83, 0.76, 1.0), sparkle);
    } else if (snowMode > 2.5) {
        // Sakura petal with a split tip and soft vein.
        vec2 q = p;
        q.x += 0.055 * (1.0 - q.y * q.y) * sin(sparkle * 19.0);
        float t = clamp((q.y + 0.96) * 0.5, 0.0, 1.0);
        float halfWidth = (0.10 + 0.91 * pow(max(sin(t * 3.14159), 0.0), 0.72)) * (0.92 + 0.12 * sparkle);
        float notch = 0.23 * exp(-q.x * q.x * 65.0) * smoothstep(0.52, 0.91, q.y);
        float edge = min(halfWidth - abs(q.x), min(q.y + 0.95, 0.96 - notch - q.y));
        alpha = smoothstep(-0.035, 0.07, edge) * 0.88;
        float hue = fract(SakuraAppearance.x + (sparkle - 0.5) * 0.025);
        vec3 pigment = hsvToRgb(hue, clamp(SakuraAppearance.y * (0.78 + 0.35 * sparkle), 0.0, 1.0));
        float blush = smoothstep(-0.74, 0.86, q.y);
        tint = mix(vec3(1.0, 0.975, 0.960), pigment, 0.35 + 0.48 * blush);
        float vein = exp(-pow(q.x + 0.045 * q.y, 2.0) * 175.0) * (1.0 - smoothstep(0.60, 0.94, q.y));
        tint = mix(tint, pigment * vec3(0.92, 0.72, 0.77), vein * 0.13);
        tint *= petalLight * (0.74 + 0.26 * Environment.x);
        alpha *= 0.90 + 0.10 * petalLight;
    } else if (snowMode > 1.5) {
        float r2 = dot(p, p);
        alpha = exp(-r2 * 5.8) * (1.0 - smoothstep(0.72, 1.0, r2)) * (0.40 + 0.22 * sparkle);
        tint = mix(vec3(0.77, 0.69, 0.56), vec3(1.0, 0.97, 0.88), sparkle) * (0.60 + 0.40 * Environment.x);
    } else if (snowMode > 0.5) {
        float radius = length(p);
        float softFlake = exp(-radius * radius * 3.0) * (1.0 - smoothstep(0.64, 0.97, radius));
        alpha = softFlake * (0.72 + sparkle * 0.20);
        if (Performance.x > 0.5 && sparkle > 0.7) {
            float angle = atan(p.y, p.x) + sparkle * 6.28;
            float arms = pow(abs(cos(angle * 3.0)), 14.0);
            alpha = max(alpha, arms * (1.0 - smoothstep(0.38, 0.88, radius)) * 0.68);
        }
        tint = mix(vec3(0.69, 0.76, 0.87), vec3(0.99, 0.995, 1.0), Environment.x) * (0.88 + 0.12 * sparkle);
    } else {
        float taper = smoothstep(-1.0, -0.65, p.y) * (1.0 - smoothstep(0.54, 1.0, p.y));
        float shaft = exp(-p.x * p.x * 11.0) * taper;
        float highlight = exp(-(p.x + 0.13) * (p.x + 0.13) * 85.0) * taper;
        alpha = shaft * (0.34 + 0.16 * sparkle) + highlight * 0.10;
        tint = mix(vec3(0.31, 0.39, 0.47), vec3(0.76, 0.84, 0.91), Environment.x) + vec3(0.11, 0.14, 0.18) * highlight;
    }
    alpha *= opacity;
    if (splashMode > 0.5) {
        float bead = 1.0 - smoothstep(0.15, 0.9, dot(p, p));
        float glint = exp(-dot(p - vec2(-0.18, 0.25), p - vec2(-0.18, 0.25)) * 28.0);
        alpha = bead * opacity * 0.72;
        tint = mix(vec3(0.27, 0.38, 0.50), vec3(0.74, 0.84, 0.93), Environment.x) + glint * 0.22;
    }
    if (alpha < 0.004) {
        discard;
    }
    fragColor = vec4(tint, alpha);
}
