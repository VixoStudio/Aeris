vec3 positionAt(vec2 uv, float depth) {
    vec4 p = InverseProjection * vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    return p.xyz / p.w;
}

vec3 positionAt(vec2 uv) {
    return positionAt(uv, texture(SceneDepth, uv).r);
}

vec3 normalAt(vec2 uv, vec3 p) {
    if (Performance.x < 1.5) {
        vec3 n = normalize(cross(dFdx(p), dFdy(p)));
        return dot(n, -p) < 0.0 ? -n : n;
    }
    vec2 px = 1.0 / Screen.xy;
    vec3 left = positionAt(uv - vec2(px.x, 0.0));
    vec3 right = positionAt(uv + vec2(px.x, 0.0));
    vec3 down = positionAt(uv - vec2(0.0, px.y));
    vec3 up = positionAt(uv + vec2(0.0, px.y));
    vec3 dx = abs(left.z - p.z) < abs(right.z - p.z) ? p - left : right - p;
    vec3 dy = abs(down.z - p.z) < abs(up.z - p.z) ? p - down : up - p;
    vec3 n = normalize(cross(dx, dy));
    return dot(n, -p) < 0.0 ? -n : n;
}

float wetField(vec2 p) {
    return noise2(p * 0.21) * 0.70 + noise2(p * 0.77) * 0.30;
}

// Screen-space reflections with edge fading and a cool sky fallback.
vec3 reflection(vec3 p, vec3 n) {
    vec3 ray = reflect(normalize(p), n);
    vec3 worldRay = normalize(mat3(InverseView) * ray);
    vec3 sky = mix(vec3(0.20, 0.26, 0.32), vec3(0.46, 0.59, 0.72), pow(max(worldRay.y, 0.0), 0.35))
            * (0.10 + 0.90 * Environment.x);
    vec3 start = p + n * 0.08;
    float t = 0.12;
    float previous = 0.0;
    int steps = Performance.x < 0.5 ? 12 : (Performance.x < 1.5 ? 24 : 40);
    int refinements = Performance.x < 0.5 ? 3 : (Performance.x < 1.5 ? 5 : 7);
    for (int i = 0; i < 40; i++) {
        if (i >= steps) {
            break;
        }
        t += (0.10 + float(i) * 0.085) * 40.0 / float(steps);
        vec3 q = start + ray * t;
        vec4 clip = Projection * vec4(q, 1.0);
        if (clip.w <= 0.0) {
            break;
        }
        vec2 uv = clip.xy / clip.w * 0.5 + 0.5;
        if (any(lessThan(uv, vec2(0.002))) || any(greaterThan(uv, vec2(0.998)))) {
            break;
        }
        float depth = texture(SceneDepth, uv).r;
        if (depth >= 0.999999) {
            previous = t;
            continue;
        }
        vec3 scene = positionAt(uv, depth);
        float delta = q.z - scene.z;
        if (i > 2 && delta < 0.0) {
            float lo = previous;
            float hi = t;
            for (int j = 0; j < 7; j++) {
                if (j >= refinements) {
                    break;
                }
                float mid = (lo + hi) * 0.5;
                vec3 m = start + ray * mid;
                vec4 c = Projection * vec4(m, 1.0);
                vec2 u = c.xy / c.w * 0.5 + 0.5;
                if (m.z < positionAt(u).z) {
                    hi = mid;
                } else {
                    lo = mid;
                }
            }
            vec4 hit = Projection * vec4(start + ray * ((lo + hi) * 0.5), 1.0);
            vec2 hitUv = hit.xy / hit.w * 0.5 + 0.5;
            vec3 hitPosition = start + ray * ((lo + hi) * 0.5);
            float error = abs(hitPosition.z - positionAt(hitUv).z);
            if (error > 0.15 + t * 0.01) {
                previous = t;
                continue;
            }
            float edge = smoothstep(0.0, 0.08, min(min(hitUv.x, hitUv.y), min(1.0 - hitUv.x, 1.0 - hitUv.y)));
            return mix(sky, texture(SceneColor, hitUv).rgb, edge);
        }
        previous = t;
    }
    return sky;
}

vec3 ripple(vec2 p) {
    float rainPower = max(Effects.x, ShaderFlagsB.x * AddonStrength.x);
    if (rainPower < 0.001 || Performance.w < 0.001) {
        return vec3(0.0);
    }
    const float scale = 1.45;
    vec2 cell = floor(p * scale);
    vec2 local = fract(p * scale);
    float pixelWidth = clamp(length(fwidth(p)) * scale, 0.008, 0.12);
    vec2 gradient = vec2(0.0);
    float highlight = 0.0;
    for (int x = -1; x <= 1; x++) {
        for (int y = -1; y <= 1; y++) {
            vec2 offset = vec2(float(x), float(y));
            float seed = hash21(cell + offset);
            if (seed > min(1.0, 0.10 + rainPower * 0.90)) {
                continue;
            }
            vec2 center = vec2(0.15) + vec2(seed, hash21(cell + offset + 71.0)) * 0.70;
            vec2 delta = local - offset - center;
            float distance = length(delta);
            float age = fract(CameraTime.w * (0.58 + seed * 0.25) + seed * 19.0);
            float radius = age * 0.88;
            float q = distance - radius;
            if (q > 0.08 || q < -0.31) {
                continue;
            }
            vec2 impact = (cell + offset + center) / scale;
            float wetAmount = max(Effects.w, ShaderFlagsB.x * AddonStrength.x);
            float threshold = mix(0.88, 0.08, wetAmount);
            float inside = smoothstep(threshold - 0.07, threshold + 0.07, wetField(impact));
            float fade = smoothstep(0.0, 0.08, age) * pow(1.0 - age, 1.35) * inside;
            float ringWidth = max(0.018, pixelWidth * 1.25);
            float first = exp(-pow(q / ringWidth, 2.0));
            float second = exp(-pow((q + 0.115) / ringWidth, 2.0)) * smoothstep(0.22, 0.42, age);
            float third = exp(-pow((q + 0.225) / ringWidth, 2.0)) * smoothstep(0.48, 0.67, age);
            float crests = (first + second * 0.55 + third * 0.25) * fade;
            float slopes = (q * first + (q + 0.115) * second * 0.55 + (q + 0.225) * third * 0.25) / ringWidth;
            gradient += delta / max(distance, 0.01) * slopes * fade;
            highlight += crests;
        }
    }
    float detailFade = 1.0 - smoothstep(0.09, 0.16, pixelWidth);
    return vec3(gradient * 0.12, highlight * 0.68) * rainPower * Performance.w * detailFade;
}
