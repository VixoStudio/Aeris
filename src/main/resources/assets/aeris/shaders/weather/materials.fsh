#version 150
uniform sampler2D SceneColor;
uniform sampler2D SceneDepth;
uniform sampler2D TerrainDepth;
in vec2 texCoord;

#moj_import <aeris:frame.glsl>
#moj_import <aeris:terrain_ambient.glsl>
#moj_import <aeris:ground_fx.glsl>
#moj_import <aeris:sky_space.glsl>
#moj_import <aeris:sky_weather.glsl>
#moj_import <aeris:sky_classic.glsl>
#moj_import <aeris:sky_extra.glsl>
#moj_import <aeris:sky_addons.glsl>
#moj_import <aeris:post_fx.glsl>

out vec4 fragColor;

// Snow cover and wet ground / puddles. Depth-mask keeps hands and entities untouched.
vec3 terrainGround(vec3 color, vec2 uv, float depth) {
    vec3 p = positionAt(uv, depth);
    vec3 terrainP = positionAt(uv, texture(TerrainDepth, uv).r);
    bool terrain = abs(p.z - terrainP.z) < max(0.025, abs(p.z) * 0.0002);
    if (!terrain) {
        return color;
    }
    vec3 n = normalAt(uv, p);
    vec3 worldNormal = normalize(mat3(InverseView) * n);
    vec3 worldPosition = (InverseView * vec4(p, 1.0)).xyz + CameraTime.xyz;
    float upward = smoothstep(0.75, 0.98, worldNormal.y);

    if (Effects.y > 0.5) {
        float luminance = luma(color);
        vec2 cells = floor(worldPosition.xz * 8.0);
        float footprint = length(fwidth(worldPosition.xz));
        float fineVisibility = 1.0 - smoothstep(0.06, 0.20, footprint);
        float powder = mix(0.5, hash21(cells), fineVisibility);
        float banks = noise2(worldPosition.xz * 1.3);
        float flecks = noise2((cells + 0.5) * 0.42);
        flecks = mix(noise2(worldPosition.xz * 3.36), flecks, fineVisibility);
        float pattern = clamp(banks * 0.40 + flecks * 0.42 + powder * 0.18, 0.0, 1.0);
        pattern = smoothstep(0.05, 0.95, pattern);
        vec3 snow = mix(vec3(0.94, 0.945, 0.95), vec3(1.0, 0.998, 0.99), pattern);
        vec2 neighbor = vec2(7.0 / Screen.x, 7.0 / Screen.y);
        float localBright = luminance;
        localBright = max(localBright, luma(texture(SceneColor, uv + neighbor).rgb));
        localBright = max(localBright, luma(texture(SceneColor, uv - neighbor).rgb));
        float contrast = clamp((luminance + 0.025) / (localBright + 0.025), 0.0, 1.0);
        float shadow = mix(0.56, 1.0, smoothstep(0.32, 0.90, contrast));
        shadow *= mix(0.72, 1.0, smoothstep(0.015, 0.09, luminance));
        float light = (0.91 + 0.09 * Environment.x) * shadow;
        snow *= light;
        float side = 1.0 - smoothstep(0.10, 0.35, abs(worldNormal.y));
        float edge = 1.0 - fract(worldPosition.y);
        float uneven = (noise2(worldPosition.xz * 5.0) - 0.5) * 0.09;
        float lip = 1.0 - smoothstep(0.09, 0.33, edge + uneven);
        float sideCover = side * lip * 0.93;
        float cover = max(upward * 0.995, sideCover);
        color = mix(color, snow * mix(0.92, 1.0, upward), cover);
    } else if (upward > 0.01 && (Effects.z > 0.5 || Effects.x > 0.0 || ShaderFlagsB.x > 0.5)) {
        float addonWet = ShaderFlagsB.x * AddonStrength.x;
        float wetAmount = max(Effects.w, addonWet);
        float field = wetField(worldPosition.xz);
        float threshold = mix(0.88, 0.08, wetAmount);
        float pool = smoothstep(threshold - 0.09, threshold + 0.09, field) * upward;
        if (wetAmount < 0.001) {
            pool = 0.0;
        }
        color *= 1.0 - upward * 0.22 * max(Effects.z, addonWet * 0.65);
        if (pool > 0.01) {
            vec3 rings = ripple(worldPosition.xz);
            vec3 waterNormal = normalize(worldNormal + vec3(rings.x, 0.0, rings.y));
            vec3 viewNormal = normalize(mat3(View) * waterNormal);
            float fresnel = 0.04 + 0.96 * pow(1.0 - max(dot(viewNormal, normalize(-p)), 0.0), 5.0);
            vec3 reflected = reflection(p, viewNormal);
            float addonScale = ShaderFlagsB.x > 0.5 ? mix(0.60, 1.08, AddonStrength.x) : 1.0;
            float reflectivity = clamp(pool * (0.32 + 0.62 * fresnel) * addonScale, 0.0, 0.95);
            color = mix(color * mix(1.0, 0.66, pool), reflected, reflectivity);
            float ringContrast = clamp(rings.z * pool, 0.0, 0.82);
            color = mix(color, vec3(0.84, 0.91, 0.98) * (0.42 + Environment.x * 0.58), ringContrast);
        }
    }
    return color;
}

void main() {
    bool off = isMode(0.0);
    float rawDepth = texture(SceneDepth, texCoord).r;
    vec2 uv = texCoord;

    // Heat shimmer over distant terrain in the inferno.
    if (isMode(14.0) && rawDepth < 0.999999) {
        vec3 probe = positionAt(texCoord, rawDepth);
        float dist = length(probe);
        float mask = smoothstep(5.0, 30.0, dist) * InfernoLook.y;
        float n1 = noise2(vec2(texCoord.x * 42.0 + CameraTime.w * 1.9, texCoord.y * 36.0 - CameraTime.w * 1.4));
        float n2 = noise2(vec2(texCoord.x * 90.0 - CameraTime.w * 2.3, texCoord.y * 74.0 + CameraTime.w * 1.7));
        uv.x += (n1 - 0.5) * 0.0042 * mask;
        uv.y += (n2 - 0.5) * 0.0030 * mask;
        uv = clamp(uv, vec2(0.001), vec2(0.999));
    }

    float depth = texture(SceneDepth, uv).r;
    vec3 color = texture(SceneColor, uv).rgb;
    bool sky = depth >= 0.999999;
    vec3 view = positionAt(uv, sky ? 0.9999 : depth);
    vec3 ray = normalize(mat3(InverseView) * normalize(view));
    float distance = sky ? 1.0e6 : length(view);

    float flash = 0.0;
    if (isMode(1.0)) {
        flash = lightningPulse(CameraTime.w, WeatherExtras.x * 0.85, 17.3);
    } else if (isMode(13.0)) {
        flash = lightningPulse(CameraTime.w, WeatherExtras.y, 31.7);
    }

    // Mode-specific sky and material transforms.
    if (isMode(3.0) || isMode(4.0)) {
        color = sunriseAtmosphere(color, depth, uv);
        if (sky && GlobalFx.x > 0.01) {
            float cov = GlobalFx.x * 0.90 * smoothstep(0.0, 0.15, GlobalFx.x);
            vec3 lit = mix(vec3(1.0, 0.78, 0.56), vec3(1.0, 0.88, 0.76), 0.35 + 0.35 * Atmosphere.x);
            vec4 cl = cloudDeck(ray, cov, 0.80, CameraTime.w, 0.020 + 0.03 * Screen.w, lit, vec3(0.32, 0.30, 0.44), 0.85);
            color = mix(color, cl.rgb, cl.a * 0.86);
        }
    } else if (isMode(5.0)) {
        color = sakuraMode(color, depth, ray, view);
    } else if (isMode(6.0)) {
        color = eclipseColor(color, depth);
    } else if (isMode(7.0)) {
        color = meteorColor(color, depth);
    } else if (isMode(8.0)) {
        color = bloodMoonColor(color, depth);
    } else if (isMode(9.0)) {
        color = auroraColor(color, depth);
    } else if (isMode(10.0)) {
        color = nebulaMode(color, depth, ray, view);
    } else if (isMode(11.0)) {
        color = galaxyMode(color, depth, ray, view);
    } else if (isMode(12.0)) {
        color = blackHoleMode(color, depth, ray, view);
    } else if (isMode(1.0)) {
        if (sky) {
            color = overcastSky(ray, CameraTime.w, false, flash);
        }
    } else if (isMode(2.0)) {
        if (sky) {
            color = overcastSky(ray, CameraTime.w, true, 0.0);
        }
    } else if (isMode(13.0)) {
        if (sky) {
            color = stormSky(ray, CameraTime.w, flash);
        }
    } else if (isMode(14.0)) {
        if (sky) {
            color = infernoSky(ray, CameraTime.w);
        }
    } else if (isMode(15.0)) {
        if (sky) {
            color = summerSky(ray, CameraTime.w);
        }
    } else if (isMode(16.0)) {
        color = frostMode(color, depth, ray, view);
    } else if (isMode(17.0)) {
        color = solarMode(color, depth, ray, view);
    } else if (isMode(18.0)) {
        color = synthwaveMode(color, depth, ray, view);
    } else if (isMode(19.0)) {
        color = voidMode(color, depth, ray, view);
    } else if (isMode(20.0)) {
        color = planetMode(color, depth, ray, view);
    }

    if (!sky) {
        if (isMode(14.0)) {
            color = infernoTerrain(color, view, ray);
        } else if (isMode(15.0)) {
            color = summerTerrain(color, view, ray);
        } else if (isMode(13.0)) {
            color *= 1.0 - 0.30 * StormLook.w;
            color = mix(color, color * vec3(0.82, 0.90, 1.04), StormLook.z * 0.6);
        }
        if (isMode(1.0) || isMode(2.0) || isMode(13.0)) {
            color = terrainGround(color, uv, depth);
        } else if (off) {
            if (Effects.z > 0.5 || ShaderFlagsB.x > 0.5) {
                color = terrainGround(color, uv, depth);
            }
        } else if (ShaderFlagsB.x > 0.5) {
            color = terrainGround(color, uv, depth);
        }
        if (isMode(2.0)) {
            float storm = Performance.y * Environment.z;
            color *= vec3(0.99, 0.995, 1.0);
            float snowHaze = 1.0 - exp(-distance * (0.0015 + storm * 0.012));
            color = mix(color, vec3(0.58, 0.68, 0.81) * (0.18 + Environment.x * 0.82), snowHaze * (0.30 + storm * 0.45));
        } else if (isMode(1.0) || isMode(13.0)) {
            float rainFact = Effects.x;
            float haze = (1.0 - exp(-distance * 0.0028)) * max(rainFact, 0.25);
            color = mix(color, vec3(0.43, 0.48, 0.53) * (0.15 + Environment.x * 0.85), haze * 0.25);
            if (isMode(13.0)) {
                float sf = 1.0 - exp(-distance * (0.0012 + 0.0048 * StormLook.y));
                color = mix(color, vec3(0.15, 0.20, 0.27) * (0.26 + Environment.x * 0.66), clamp(sf * 0.62, 0.0, 0.86));
                color = mix(color, color * vec3(0.84, 0.92, 1.05), StormLook.z * 0.65);
            }
            color = lightningBoost(color, flash);
        }
    } else if (isMode(2.0)) {
        float storm = Performance.y * Environment.z;
        color = mix(color, vec3(0.58, 0.68, 0.81) * (0.18 + Environment.x * 0.82), 0.18 + storm * 0.35);
    }

    // Night ambient fill so bright or cosmic skies never leave the ground pitch black at night.
    color = applyTerrainAmbient(color, sky);

    // Add-on sky shaders: stars, nebula, aurora and synth grid can be enabled independently.
    if (sky) {
        color = applySkyAddons(color, ray, depth);
    }

    // Add-on volumetric fog layer on terrain.
    if (!sky) {
        color = applyAddonFog(color, view, depth);
    }

    // Sun shafts for the summer, sakura and solar skies.
    if (isMode(15.0)) {
        float strength = clamp(SummerSettings.z * 0.72 + GlobalFx.z * 0.18, 0.0, 1.10);
        color = sunShafts(color, texCoord, normalize(vec3(-0.28, 0.62, -0.73)), strength, vec3(1.0, 0.88, 0.68));
    } else if (isMode(5.0)) {
        color = sunShafts(color, texCoord, normalize(vec3(-0.32, 0.46, -0.83)), GlobalFx.z * 0.48, vec3(1.0, 0.82, 0.78));
    } else if (isMode(17.0)) {
        float strength = clamp(SolarLook.y * 0.78 + GlobalFx.z * 0.20, 0.0, 1.15);
        color = sunShafts(color, texCoord, normalize(vec3(-0.10, 0.20, -0.975)), strength, vec3(1.0, 0.78, 0.42));
    }

    // Add-on god rays for atmospheres that do not draw their own shafts.
    if (!off && ShaderFlagsA.y > 0.5 && !isMode(3.0) && !isMode(4.0) && !isMode(5.0) && !isMode(15.0) && !isMode(17.0)) {
        if (isMode(1.0) || isMode(2.0) || isMode(13.0)) {
            color = sunShafts(color, texCoord, normalize(vec3(-0.28, 0.42, -0.86)), GlobalFx.z * 0.45, vec3(0.80, 0.88, 1.0));
        } else if (isMode(16.0)) {
            color = sunShafts(color, texCoord, normalize(vec3(-0.34, 0.22, -0.915)), GlobalFx.z * 0.60, vec3(0.82, 0.92, 1.0));
        } else if (isMode(14.0)) {
            color = sunShafts(color, texCoord, normalize(vec3(-0.24, 0.11, -0.96)), GlobalFx.z * 0.55, vec3(1.0, 0.55, 0.25));
        } else if (isMode(20.0)) {
            color = sunShafts(color, texCoord, normalize(vec3(0.10, 0.32, -0.94)), GlobalFx.z * 0.45, vec3(0.75, 0.92, 1.0));
        }
    }

    // Lens droplets: rain and storm use their own toggles/sliders (so they can be turned off
    // completely); every other mode uses the optional lens-droplets add-on.
    float drops = 0.0;
    if (isMode(1.0)) {
        drops = DropsParams.x;
    } else if (isMode(13.0)) {
        drops = DropsParams.y;
    } else if (ShaderFlagsA.w > 0.5) {
        drops = GlobalFx.w;
    }
    if (drops > 0.01) {
        color = applyLensDrops(color, texCoord, drops);
    }

    // Firefly add-on overlay.
    if (ShaderFlagsB.y > 0.5) {
        color = applyFirefliesOverlay(color, texCoord, 0.85);
    }

    if (GlobalFlags.x > 0.5 && GlobalFx2.y > 0.01) {
        color = applyBloom(color, texCoord, GlobalFx2.y);
    }
    if (GlobalFlags.y > 0.5 && GlobalFx2.z > 0.01) {
        color = applyVignette(color, texCoord, GlobalFx2.z);
    }
    if (ShaderFlagsA.x > 0.5) {
        color = applyGrade(color, GlobalFx2.w, GlobalFlags.z, GlobalFlags.w);
    }

    fragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
