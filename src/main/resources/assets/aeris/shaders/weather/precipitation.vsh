#version 150
#moj_import <aeris:frame.glsl>

in vec3 Position;
in vec2 UV0;
in vec4 Color;
out vec2 dropUv;
out float opacity;
out float snowMode;
out float sparkle;
out float splashMode;
out float petalLight;

void main() {
    float ceiling = floor(UV0.x * 0.5);
    vec2 uv = vec2(UV0.x - ceiling * 2.0, UV0.y);
    bool snow = isMode(2.0);
    bool eclipse = isMode(6.0);
    bool meteor = isMode(7.0);
    bool blood = isMode(8.0);
    bool sakura = isMode(5.0);
    bool nebula = isMode(10.0);
    bool galaxy = isMode(11.0);
    bool blackHole = isMode(12.0);
    bool storm = isMode(13.0);
    bool inferno = isMode(14.0);
    bool summer = isMode(15.0);
    bool frost = isMode(16.0);
    bool solar = isMode(17.0);
    bool synth = isMode(18.0);
    bool voidMode = isMode(19.0);
    bool planet = isMode(20.0);
    bool spaceDust = nebula || galaxy || blackHole;
    bool extraDust = frost || solar || synth || voidMode || planet;
    bool motes = isMode(3.0) || isMode(4.0) || eclipse || meteor || blood || spaceDust || extraDust;
    bool rainLike = isMode(1.0) || storm;
    bool splash = Color.a < 0.5 && rainLike;
    splashMode = splash ? 1.0 : 0.0;
    snowMode = snow ? 1.0 : 0.0;
    float amount = snow ? Environment.z : (rainLike ? Effects.x : 0.0);
    float stormAmt = snow ? Performance.y : 0.0;
    float gust = 0.65 + 0.35 * sin(CameraTime.w * 0.7 + sin(CameraTime.w * 0.19));
    vec3 world = Position + MeshOrigin.xyz;
    float seed = Color.r * 0.997 + 0.001;
    petalLight = 1.0;

    // ---------------------------------------------------------- sakura petals
    if (sakura) {
        float floorY = Position.y + 0.045;
        float top = max(floorY + 0.3, min(ceiling - 0.12, Position.y + 18.0 + Color.g * 8.0));
        float height = top - floorY;
        float fallTime = height / mix(0.75, 1.45, Color.g);
        float restTime = SakuraMotion.z;
        float cycle = fallTime + restTime;
        float age = mod(CameraTime.w + seed * cycle * 7.17, cycle);
        bool resting = age >= fallTime;
        float motionTime = min(age, fallTime);
        float progress = clamp(motionTime / fallTime, 0.0, 1.0);
        float flutter = SakuraAppearance.w;
        float wind = SakuraMotion.w;
        float swirl = motionTime * (1.9 + Color.g * 1.3) + seed * 43.0;
        world.y = floorY + height * (1.0 - progress) + sin(swirl * 1.7) * flutter * 0.10 * (1.0 - progress);
        world.x += progress * wind * (2.5 + seed * 3.0) + sin(swirl) * flutter * 0.38;
        world.z += progress * wind * (0.8 + Color.g * 1.8) + cos(swirl * 0.83) * flutter * 0.32;
        vec3 relative = world - CameraTime.xyz;
        float distance = length(relative);
        opacity = smoothstep(0.4, 1.4, distance) * (1.0 - smoothstep(45.0, 80.0, distance));
        opacity *= step(Position.y + 0.45, ceiling);
        if (resting) {
            opacity *= restTime > 0.0 ? 1.0 - (age - fallTime) / max(restTime, 0.001) : 0.0;
        }
        float size = mix(0.024, 0.075, SakuraMotion.y) * mix(0.78, 1.22, Color.g) * clamp(distance * 0.025, 1.0, 1.8);
        vec3 right = normalize(InverseView[0].xyz);
        vec3 up = normalize(InverseView[1].xyz);
        float rotation = sin(swirl * 0.72) * 1.6 + swirl * 0.38 * flutter;
        if (resting) {
            float angle = seed * 6.28318;
            right = vec3(cos(angle), 0.0, sin(angle));
            up = vec3(-sin(angle), 0.0, cos(angle));
            petalLight = 0.72 + 0.18 * Color.g;
        } else {
            vec3 spun = right * cos(rotation) + up * sin(rotation);
            up = up * cos(rotation) - right * sin(rotation);
            right = spun;
            right *= mix(1.0, 0.25, abs(sin(swirl * 1.15)) * flutter);
            petalLight = 0.65 + 0.35 * abs(cos(swirl * 1.15));
        }
        relative += right * (uv.x - 0.5) * size * 2.0 + up * (uv.y - 0.5) * size * 2.4;
        gl_Position = opacity < 0.001 ? vec4(2.0, 2.0, 2.0, 1.0) : Projection * View * vec4(relative, 1.0);
        dropUv = uv;
        sparkle = Color.g;
        snowMode = 3.0;
        return;
    }

    // ---------------------------------------------------------- inferno ash and embers
    if (inferno) {
        float low = Position.y + 0.02;
        float high = ceiling - 0.03;
        float span = max(0.1, high - low);
        float total = max(InfernoSettings.x + InfernoSettings.y, 0.0001);
        float pick = hash21(floor(world.xz * 0.5) + seed * 23.0);
        bool ember = pick < InfernoSettings.y / total;
        float wind = InfernoLook.z;
        if (ember) {
            float riseSpeed = mix(6.0, 13.0, fract(seed * 5.13));
            float phase = fract(seed * 1.31 + CameraTime.w * riseSpeed / span);
            world.y = low + phase * span;
            float swirl = CameraTime.w * (0.8 + Color.g * 1.2) + seed * 50.0;
            world.x += sin(swirl) * 0.9 * (0.4 + wind) + phase * wind * (3.0 + Color.g * 3.0);
            world.z += cos(swirl * 0.8) * 0.8 * (0.4 + wind) + phase * wind * (1.0 + Color.g * 2.0);
            vec3 relative = world - CameraTime.xyz;
            float distance = length(relative);
            opacity = smoothstep(0.35, 1.3, distance) * (1.0 - smoothstep(28.0, 62.0, distance));
            opacity *= smoothstep(0.0, 0.10, phase) * (1.0 - smoothstep(0.86, 1.0, phase));
            float size = mix(0.018, 0.056, Color.g) * max(1.0, distance * 0.028);
            vec3 right = normalize(InverseView[0].xyz);
            vec3 up = normalize(InverseView[1].xyz);
            relative += right * (uv.x - 0.5) * size * 2.0 + up * (uv.y - 0.5) * size * 2.0;
            gl_Position = opacity < 0.001 ? vec4(2.0, 2.0, 2.0, 1.0) : Projection * View * vec4(relative, 1.0);
            dropUv = uv;
            sparkle = Color.g;
            snowMode = 18.0;
            return;
        }
        float fallSpeed = mix(1.0, 2.4, Color.g);
        float fall = fract(seed - CameraTime.w * fallSpeed / span);
        world.y = low + fall * span;
        float phase = CameraTime.w * (0.5 + Color.g * 0.5) + seed * 71.0;
        world.x += sin(phase) * 1.2 * (0.4 + wind) + (0.5 - fall) * wind * 9.0 + sin(phase * 0.7) * 0.8;
        world.z += cos(phase * 0.83) * 0.8 * (0.4 + wind) + (0.5 - fall) * wind * 5.0;
        vec3 relative = world - CameraTime.xyz;
        float distance = length(relative);
        opacity = smoothstep(0.3, 1.4, distance) * (1.0 - smoothstep(30.0, 64.0, distance));
        float lod = max(1.0, distance * 0.03);
        vec3 right = normalize(InverseView[0].xyz);
        vec3 up = normalize(InverseView[1].xyz);
        float angle = sin(CameraTime.w * 1.1 + seed * 41.0) * 1.2 + wind * 0.8;
        vec3 rotated = right * cos(angle) + up * sin(angle);
        up = up * cos(angle) - right * sin(angle);
        right = rotated;
        float size = mix(0.032, 0.066, Color.g) * lod;
        relative += right * (uv.x - 0.5) * size * 2.0 + up * (uv.y - 0.5) * size * 2.4;
        gl_Position = opacity < 0.001 ? vec4(2.0, 2.0, 2.0, 1.0) : Projection * View * vec4(relative, 1.0);
        dropUv = uv;
        sparkle = Color.g;
        snowMode = 11.0;
        return;
    }

    // ---------------------------------------------------------- summer pollen and fireflies
    if (summer) {
        float ff = max(SummerLook.x, GlobalFx2.x);
        float pollen = SummerSettings.w;
        float total = max(ff + pollen, 0.0001);
        float pick = hash21(floor(world.xz * 0.37) + seed * 23.0);
        bool firefly = pick < ff / total;
        float low = Position.y + 0.2;
        float high = ceiling - 0.3;
        float span = max(0.2, high - low);
        float drift = CameraTime.w * (firefly ? 0.18 : 0.10) + seed * 57.0;
        float phase = fract(seed * 0.7 + CameraTime.w * (firefly ? 0.05 : 0.035) + Color.g * 0.3);
        world.y = low + phase * span + (firefly ? sin(drift * 2.2) * 0.55 : 0.0);
        float wind = SummerLook.z;
        world.x += sin(drift * 0.9) * 1.6 + (firefly ? 0.4 : sin(CameraTime.w * 0.3 + seed * 40.0) * 2.0)
                + sin(CameraTime.w * 0.21 + seed * 20.0) * wind * 3.0;
        world.z += cos(drift * 0.8) * 1.4 + cos(CameraTime.w * 0.26 + seed * 33.0) * wind * 2.2;
        vec3 relative = world - CameraTime.xyz;
        float distance = length(relative);
        opacity = smoothstep(0.45, 1.6, distance) * (1.0 - smoothstep(26.0, 62.0, distance));
        opacity *= smoothstep(0.0, 0.08, phase) * (1.0 - smoothstep(0.90, 1.0, phase));
        float size = (firefly ? mix(0.030, 0.066, Color.g) : mix(0.016, 0.034, Color.g)) * max(1.0, distance * 0.03);
        if (firefly) {
            float blink = 0.5 + 0.5 * sin(CameraTime.w * (1.3 + Color.g * 2.0) + seed * 90.0);
            opacity *= 0.22 + 0.78 * blink * blink;
        }
        vec3 right = normalize(InverseView[0].xyz);
        vec3 up = normalize(InverseView[1].xyz);
        relative += right * (uv.x - 0.5) * size * 2.0 + up * (uv.y - 0.5) * size * 2.0;
        gl_Position = opacity < 0.001 ? vec4(2.0, 2.0, 2.0, 1.0) : Projection * View * vec4(relative, 1.0);
        dropUv = uv;
        sparkle = Color.g;
        snowMode = firefly ? 14.0 : 13.0;
        return;
    }

    // ---------------------------------------------------------- world-space meteors
    if (meteor) {
        float identity = hash21(Position.xz * 1.37 + vec2(Position.y * 0.71 + seed * 19.0));
        float selection = MeteorSettings.x * 0.0072;
        if (identity < selection) {
            float period = mix(21.0, 7.0, MeteorSettings.x) * (0.75 + Color.g * 0.5);
            float age = mod(CameraTime.w + identity * 2317.0 + seed * period * 17.0, period);
            float duration = mix(0.9, 1.55, Color.g);
            float progress = clamp(age / duration, 0.0, 1.0);
            float azimuth = seed * 6.28318 + Color.g * 3.0;
            vec3 direction = normalize(vec3(cos(azimuth) * 0.75, -0.52, sin(azimuth) * 0.75));
            float reach = mix(20.0, 55.0, MeteorDetails.w);
            world.y = min(ceiling - 2.0, max(Position.y + 7.0, CameraTime.y + 8.0 + Color.g * 16.0));
            world += direction * ((progress - 0.5) * mix(12.0, 24.0, Color.g));
            vec3 rel = world - CameraTime.xyz;
            float distance = length(rel);
            float variation = mix(0.05, 0.82, MeteorDetails.z);
            float scale = mix(1.0 - variation, 1.0 + variation, Color.g);
            float width = mix(0.07, 0.21, MeteorDetails.y) * scale;
            float trail = mix(0.55, 2.65, MeteorSettings.z) * scale;
            vec3 sideways = cross(direction, normalize(rel));
            sideways = length(sideways) > 0.01 ? normalize(sideways) : normalize(InverseView[0].xyz);
            rel += sideways * (uv.x - 0.5) * width * 2.0 + direction * (uv.y - 0.5) * trail * 2.0;
            opacity = step(age, duration) * step(Position.y + 7.0, ceiling - 2.0)
                    * smoothstep(5.0, 11.0, distance) * (1.0 - smoothstep(reach - 10.0, reach, distance))
                    * (1.0 - smoothstep(0.75, 1.0, progress));
            gl_Position = opacity < 0.001 ? vec4(2.0, 2.0, 2.0, 1.0) : Projection * View * vec4(rel, 1.0);
            dropUv = uv;
            sparkle = Color.g;
            snowMode = 8.0;
            return;
        }
    }

    // ---------------------------------------------------------- floating motes
    if (motes) {
        float density = eclipse ? EclipseSettings.w
                : meteor ? MeteorDetails.x
                : blood ? BloodWorld.z
                : (spaceDust || extraDust) ? 1.0
                : isMode(4.0) ? Atmosphere.w : Atmosphere.z;
        float bottom = Position.y + 0.12;
        float spanTop = (spaceDust || extraDust) ? 26.0 : (meteor ? 26.0 : (eclipse ? 22.0 : (blood ? 20.0 : 10.0)));
        float top = min(ceiling - 0.12, Position.y + spanTop);
        float speed = spaceDust ? 0.045 + Color.g * 0.05
                : frost ? 0.055 + Color.g * 0.04
                : solar ? 0.13 + Color.g * 0.10
                : synth ? 0.075 + Color.g * 0.06
                : voidMode ? 0.032 + Color.g * 0.03
                : planet ? 0.055 + Color.g * 0.04
                : (meteor ? 0.20 : (eclipse ? 0.07 : 0.16 + Color.g * 0.12));
        float phase = CameraTime.w * speed + seed * 83.0;
        world.y = bottom + seed * max(0.1, top - bottom) + sin(phase * 0.7) * ((spaceDust || extraDust) ? 0.35 : 0.12);
        float orbit = (spaceDust || extraDust) ? 1.10 : 0.35;
        world.x += sin(phase) * orbit;
        world.z += cos(phase * 0.83) * orbit;
        if (solar) {
            world.y += phase * 0.18;
        }
        vec3 rel = world - CameraTime.xyz;
        float d = length(rel);
        opacity = step(Color.b, density) * smoothstep(0.3, 1.4, d) * (1.0 - smoothstep(18.0, 60.0, d))
                * (0.88 + 0.12 * sin(phase * 0.41 + seed * 20.0));
        float size = mix(0.018, 0.038, Color.g) * max(1.0, d * 0.035);
        if (meteor) {
            size *= mix(0.65, 1.65, MeteorDetails.x);
        } else if (eclipse) {
            size *= mix(0.45, 1.7, EclipseSettings.w);
        } else if (spaceDust) {
            size *= mix(0.75, 1.9, Color.g);
        } else if (frost) {
            size *= mix(0.7, 1.7, Color.g);
        } else if (solar) {
            size *= mix(0.55, 1.35, Color.g);
        } else if (synth) {
            size *= mix(0.6, 1.5, Color.g);
        } else if (voidMode) {
            size *= mix(0.85, 2.1, Color.g);
        } else if (planet) {
            size *= mix(0.65, 1.6, Color.g);
        } else if (isMode(4.0)) {
            size *= mix(0.35, 3.0, Climate.w);
        }
        rel += normalize(InverseView[0].xyz) * (uv.x - 0.5) * size * 2.0
                + normalize(InverseView[1].xyz) * (uv.y - 0.5) * size * 2.0;
        gl_Position = opacity < 0.001 ? vec4(2.0, 2.0, 2.0, 1.0) : Projection * View * vec4(rel, 1.0);
        snowMode = spaceDust ? 12.0
                : frost ? 23.0
                : planet ? 22.0
                : voidMode ? 21.0
                : solar ? 20.0
                : synth ? 19.0
                : (blood ? 9.0 : (meteor ? 6.0 : (eclipse ? 4.0 : 2.0)));
        dropUv = uv;
        sparkle = Color.g;
        return;
    }

    // ---------------------------------------------------------- rain, storm and snow
    float low = Position.y + 0.03;
    float high = ceiling - 0.03;
    float span = max(0.1, high - low);
    float speed = snow ? mix(1.1, 2.2, Color.g) * (1.0 + stormAmt * 1.4)
            : mix(21.0, 32.0, Color.g) * (storm ? 1.28 : 1.0);
    float fall = fract(seed - CameraTime.w * speed / span);
    world.y = low + fall * span;
    world.x += sin(CameraTime.w * (snow ? 0.65 : 0.11) + seed * 83.0) * Screen.w * (snow ? 1.7 : 0.25);
    world.z += cos(CameraTime.w * 0.43 + seed * 37.0) * (snow ? 0.7 : 0.08);
    if (snow) {
        float phase = CameraTime.w * (0.7 + stormAmt * 1.1) + seed * 83.0;
        float drift = (0.5 - fall) * (Screen.w * 3.0 + stormAmt * 18.0);
        world.x += drift + sin(phase) * stormAmt * (0.4 + gust * 0.7);
        world.z += drift * 0.35 + cos(phase * 0.83) * stormAmt * 0.6;
        world.y += sin(phase * 1.4) * stormAmt * 0.25;
    } else if (storm) {
        world.x += (0.5 - fall) * Screen.w * 2.2;
        world.z += (0.5 - fall) * Screen.w * 0.8;
    }
    float splashAge = fract(CameraTime.w * (1.8 + Color.g * 0.7) + seed * 37.0);
    if (splash) {
        world = Position + MeshOrigin.xyz;
        float flight = splashAge * 0.42;
        float direction = seed * 6.28318 + Color.a * 8.0 * 2.0944;
        float reach = flight * (0.55 + Color.g * 0.45);
        world.x += cos(direction) * reach;
        world.z += sin(direction) * reach;
        world.y += 0.018 + max(0.0, 2.05 * flight - 4.9 * flight * flight);
    }
    vec3 relative = world - CameraTime.xyz;
    float distance = length(relative);
    opacity = step(Color.b, amount) * step(Position.y + 0.06, world.y)
            * (1.0 - smoothstep(Environment.y * 0.75, Environment.y, distance));
    opacity *= smoothstep(0.3, 1.7, distance);
    if (splash) {
        opacity = Screen.z * amount * step(seed, Performance.z) * (1.0 - smoothstep(0.5, 1.0, splashAge))
                * smoothstep(0.3, 1.7, distance) * (1.0 - smoothstep(48.0, 80.0, distance));
    }
    if (opacity < 0.001) {
        gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
        dropUv = uv;
        sparkle = Color.g;
        return;
    }
    float lod = max(1.0, distance * 0.025);
    float width = snow ? mix(0.040, 0.085, Color.g) : mix(0.009, 0.022, Color.g);
    width *= lod;
    width *= storm ? 1.12 : 1.0;
    float length = snow ? width : mix(0.45, 0.95, Color.g) * sqrt(lod) * (storm ? 1.30 : 1.0);
    if (splash) {
        width = mix(0.012, 0.023, Color.g) * min(lod, 1.8);
        length = width * (1.1 + abs(1.0 - splashAge * 2.0));
    }
    vec3 right = normalize(vec3(relative.z, 0.0, -relative.x));
    vec3 up = vec3(0.0, 1.0, 0.0);
    if (splash) {
        right = normalize(InverseView[0].xyz);
        up = normalize(InverseView[1].xyz);
    }
    if (snow) {
        right = normalize(InverseView[0].xyz);
        up = normalize(InverseView[1].xyz);
        float angle = sin(CameraTime.w * 0.8 + seed * 31.0) * 0.8 + stormAmt * gust;
        vec3 rotated = right * cos(angle) + up * sin(angle);
        up = up * cos(angle) - right * sin(angle);
        right = rotated;
        length *= 1.0 + stormAmt * gust * 0.35;
    }
    relative += right * (uv.x - 0.5) * width * 2.0 + up * (uv.y - 0.5) * length * 2.0;
    if (!snow) {
        relative.x += (uv.y - 0.5) * length * (0.10 + Screen.w * 0.18);
    }
    gl_Position = Projection * View * vec4(relative, 1.0);
    dropUv = uv;
    sparkle = Color.g;
}
