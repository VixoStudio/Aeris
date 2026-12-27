package ru.vixo.aeris.weather;

import com.mojang.blaze3d.buffers.GpuBuffer;
import com.mojang.blaze3d.pipeline.BlendFunction;
import com.mojang.blaze3d.pipeline.RenderPipeline;
import com.mojang.blaze3d.platform.DepthTestFunction;
import com.mojang.blaze3d.systems.CommandEncoder;
import com.mojang.blaze3d.systems.RenderPass;
import com.mojang.blaze3d.systems.RenderSystem;
import com.mojang.blaze3d.textures.FilterMode;
import com.mojang.blaze3d.vertex.VertexFormat;
import net.fabricmc.fabric.api.client.rendering.v1.world.WorldRenderContext;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.gl.Framebuffer;
import net.minecraft.client.gl.RenderPipelines;
import net.minecraft.client.gl.SimpleFramebuffer;
import net.minecraft.client.gl.UniformType;
import net.minecraft.client.render.Camera;
import net.minecraft.client.render.VertexFormats;
import net.minecraft.util.Identifier;
import net.minecraft.util.math.Vec3d;
import org.joml.Matrix4f;
import org.joml.Quaternionf;
import org.joml.Quaternionfc;
import org.lwjgl.system.MemoryUtil;
import ru.vixo.aeris.mixin.GameRendererAccessor;

import java.nio.Buffer;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.util.OptionalDouble;
import java.util.OptionalInt;

public final class WeatherRenderer implements AutoCloseable {
    public static final int UBO_BYTES = 1136;
    private static final Identifier MATERIALS_ID = Identifier.of("aeris", "weather_materials");
    private static final Identifier PRECIPITATION_ID = Identifier.of("aeris", "weather_precipitation");
    private static final RenderPipeline MATERIALS = build(true);
    private static final RenderPipeline PRECIPITATION = build(false);
    private SimpleFramebuffer scene;
    private SimpleFramebuffer terrain;
    private GpuBuffer uniforms;
    private GpuBuffer triangle;
    private final PrecipitationMesh mesh = new PrecipitationMesh();
    private final ByteBuffer data = MemoryUtil.memAlloc(UBO_BYTES).order(ByteOrder.nativeOrder());
    private final Matrix4f inverseProjection = new Matrix4f();
    private final Matrix4f inverseView = new Matrix4f();
    private final long start = System.nanoTime();
    private boolean captured;

    private static RenderPipeline build(boolean materials) {
        RenderPipeline.Builder builder = RenderPipeline.builder()
                .withLocation(materials ? MATERIALS_ID : PRECIPITATION_ID)
                .withVertexShader(Identifier.of("aeris", materials ? "weather/fullscreen" : "weather/precipitation"))
                .withFragmentShader(Identifier.of("aeris", materials ? "weather/materials" : "weather/precipitation"))
                .withUniform("AerisFrame", UniformType.UNIFORM_BUFFER)
                .withDepthWrite(false)
                .withCull(false);
        if (materials) {
            builder.withSampler("SceneColor")
                    .withSampler("SceneDepth")
                    .withSampler("TerrainDepth")
                    .withVertexFormat(VertexFormats.POSITION, VertexFormat.DrawMode.TRIANGLES)
                    .withDepthTestFunction(DepthTestFunction.NO_DEPTH_TEST);
        } else {
            builder.withVertexFormat(VertexFormats.POSITION_TEXTURE_COLOR, VertexFormat.DrawMode.TRIANGLES)
                    .withDepthTestFunction(DepthTestFunction.LEQUAL_DEPTH_TEST)
                    .withBlend(BlendFunction.TRANSLUCENT);
        }
        return RenderPipelines.register(builder.build());
    }

    private static boolean materialsNeeded(WeatherConfig c) {
        if (c == null || !c.enabled) {
            return false;
        }
        if (c.mode != WeatherConfig.Mode.OFF || c.wetGround) {
            return true;
        }
        // Standalone add-on shaders also work on top of vanilla "off" weather.
        return ModeRules.active(c, "shader_bloom") || ModeRules.active(c, "shader_vignette")
                || ModeRules.active(c, "shader_grade") || ModeRules.active(c, "shader_god_rays")
                || ModeRules.active(c, "shader_wet") || ModeRules.active(c, "shader_stars")
                || ModeRules.active(c, "shader_aurora") || ModeRules.active(c, "shader_nebula")
                || ModeRules.active(c, "shader_grid") || ModeRules.active(c, "shader_fireflies")
                || (ModeRules.active(c, "shader_fog") && c.fogDensity > 0)
                || (ModeRules.active(c, "shader_lens_drops") && c.screenDrops > 0);
    }

    private static boolean needsGroundMask(WeatherConfig c) {
        if (c == null || !c.enabled) {
            return false;
        }
        if (ModeRules.active(c, "shader_wet")) {
            return true;
        }
        return switch (c.mode) {
            case OFF -> c.wetGround;
            case RAIN, STORM -> true;
            case WINTER -> c.snowCover;
            default -> false;
        };
    }

    public void captureTerrain(WorldRenderContext context) {
        this.captured = false;
        WeatherConfig c = WeatherModule.config();
        if (materialsNeeded(c)) {
            Framebuffer target = MinecraftClient.getInstance().getFramebuffer();
            ensureTargets(target);
            if (needsGroundMask(c)) {
                terrain.copyDepthFrom(target);
            }
            captured = true;
        }
    }

    private void ensureTargets(Framebuffer target) {
        if (scene == null) {
            scene = new SimpleFramebuffer("Aeris scene", target.textureWidth, target.textureHeight, true);
            terrain = new SimpleFramebuffer("Aeris terrain mask", target.textureWidth, target.textureHeight, true);
        } else if (scene.textureWidth != target.textureWidth || scene.textureHeight != target.textureHeight) {
            scene.resize(target.textureWidth, target.textureHeight);
            terrain.resize(target.textureWidth, target.textureHeight);
        }
        if (uniforms == null) {
            uniforms = RenderSystem.getDevice().createBuffer(() -> "Aeris frame uniforms", 136, UBO_BYTES);
            ByteBuffer vertices = MemoryUtil.memAlloc(36).order(ByteOrder.nativeOrder());
            vertices.putFloat(-1.0f).putFloat(-1.0f).putFloat(0.0f);
            vertices.putFloat(3.0f).putFloat(-1.0f).putFloat(0.0f);
            vertices.putFloat(-1.0f).putFloat(3.0f).putFloat(0.0f).flip();
            triangle = RenderSystem.getDevice().createBuffer(() -> "Aeris fullscreen triangle", 32, vertices);
            MemoryUtil.memFree((Buffer) vertices);
        }
    }

    public void render(WorldRenderContext context) {
        WeatherConfig c = WeatherModule.config();
        if (!materialsNeeded(c) || !captured) {
            return;
        }
        captured = false;
        MinecraftClient client = MinecraftClient.getInstance();
        if (client.world == null) {
            return;
        }
        Framebuffer target = client.getFramebuffer();
        Camera camera = client.gameRenderer.getCamera();
        Vec3d cameraPos = context.worldState() != null && context.worldState().cameraRenderState != null
                && context.worldState().cameraRenderState.pos != null
                ? context.worldState().cameraRenderState.pos : camera.getCameraPos();
        int radius = client.options.getClampedViewDistance() * 16;
        mesh.update(client.world, cameraPos, radius, c);

        float tickDelta = client.getRenderTickCounter().getTickProgress(true);
        float fov = ((GameRendererAccessor) client.gameRenderer).aeris$getFov(camera, tickDelta, true);
        Matrix4f projectionMatrix = client.gameRenderer.getBasicProjectionMatrix(fov);
        Quaternionf rotation = camera.getRotation().conjugate(new Quaternionf());
        Matrix4f positionMatrix = new Matrix4f().rotation((Quaternionfc) rotation);

        data.clear();
        projectionMatrix.get(0, data);
        inverseProjection.set(projectionMatrix).invert().get(64, data);
        positionMatrix.get(128, data);
        inverseView.set(positionMatrix).invert().get(192, data);
        data.position(256);

        var mode = c.mode;
        float rainAmount = mode == WeatherConfig.Mode.RAIN ? c.rainIntensity
                : mode == WeatherConfig.Mode.STORM ? c.stormRain : 0.0f;
        int windPercent = switch (mode) {
            case STORM -> c.stormWind;
            case INFERNO -> c.infernoWind;
            case SUMMER -> c.summerWind;
            default -> c.wind;
        };
        boolean wet = mode == WeatherConfig.Mode.STORM
                || (mode == WeatherConfig.Mode.OFF || mode == WeatherConfig.Mode.RAIN) && c.wetGround;
        // Sky angle in radians (cos(0) = noon, cos(pi) = midnight, cos(+-pi/2) = sunrise/sunset).
        // 1.21.11 names the SkyRenderState field sunAngle, 1.21.9/1.21.10 names it solarAngle;
        // read either reflectively so one codebase builds for all supported versions.
        float sunAngleRad = skyAngleRadians(context, client);
        float daylight = (float) Math.max(0.08, Math.min(1.0, Math.cos((double) sunAngleRad) * 1.5 + 0.25));
        byte bloom = (byte) (ModeRules.active(c, "shader_bloom") ? 1 : 0);
        byte vignette = (byte) (ModeRules.active(c, "shader_vignette") ? 1 : 0);
        boolean storm = mode == WeatherConfig.Mode.STORM;
        boolean winter = mode == WeatherConfig.Mode.WINTER;

        // CameraTime
        data.putFloat((float) cameraPos.x).putFloat((float) cameraPos.y).putFloat((float) cameraPos.z)
                .putFloat((float) (System.nanoTime() - start) / 1.0E9f);
        // Effects: rain, snow cover, wet ground, puddles
        data.putFloat(rainAmount / 100.0f)
                .putFloat(winter && c.snowCover ? 1.0f : 0.0f)
                .putFloat(wet ? 1.0f : 0.0f)
                .putFloat(c.puddles / 100.0f);
        // Screen: width, height, splashes, wind
        data.putFloat(target.textureWidth).putFloat(target.textureHeight)
                .putFloat(c.splashes && mode.rainLike() ? 1.0f : 0.0f)
                .putFloat(windPercent / 100.0f);
        // Environment: daylight, radius, snow density, mode ordinal
        data.putFloat(daylight).putFloat(radius).putFloat(c.snowDensity / 100.0f).putFloat(mode.ordinal());
        // MeshOrigin
        data.putFloat(mesh.originX()).putFloat(0.0f).putFloat(mesh.originZ()).putFloat(0.0f);
        // Performance: quality, blizzard, splash density, ring visibility
        data.putFloat(c.quality.ordinal())
                .putFloat(winter ? c.blizzard / 100.0f : 0.0f)
                .putFloat(c.splashes && mode.rainLike() ? c.splashDensity / 100.0f : 0.0f)
                .putFloat(c.ringVisibility / 100.0f);
        // Atmosphere: sunlight, sun rays, dew, dust density
        data.putFloat(c.sunlight / 100.0f).putFloat(c.sunRays / 100.0f)
                .putFloat(c.dew / 100.0f).putFloat(c.dustDensity / 100.0f);
        // Climate: dust light, -, sun height, dust size
        data.putFloat(c.dustLight / 100.0f).putFloat(0.0f)
                .putFloat(c.sunHeight / 100.0f).putFloat(c.dustSize / 100.0f);
        // SakuraMotion: density, size, ground life (seconds), wind
        data.putFloat(c.sakuraDensity / 100.0f).putFloat(c.sakuraSize / 100.0f)
                .putFloat(c.sakuraGroundLife * 0.3f).putFloat(c.sakuraWind / 100.0f);
        // SakuraAppearance: hue, saturation, pink tint, flutter
        data.putFloat(c.sakuraHue / 100.0f).putFloat(c.sakuraSaturation / 100.0f)
                .putFloat(c.sakuraTint ? c.sakuraTintStrength / 100.0f : 0.0f)
                .putFloat(c.sakuraFlutter / 100.0f);
        // EclipseSettings
        data.putFloat(c.eclipseDarkness / 100.0f).putFloat(c.eclipseCorona / 100.0f)
                .putFloat(c.eclipseStars / 100.0f).putFloat(c.eclipseDust / 100.0f);
        // MeteorSettings
        data.putFloat(c.meteorRate / 100.0f).putFloat(c.meteorBrightness / 100.0f)
                .putFloat(c.meteorTrail / 100.0f).putFloat(c.meteorStars / 100.0f);
        // MeteorDetails
        data.putFloat(c.meteorDebris / 100.0f).putFloat(c.meteorSize / 100.0f)
                .putFloat(c.meteorVariation / 100.0f).putFloat(c.meteorProximity / 100.0f);
        // BloodSky
        data.putFloat(c.bloodMoonSize / 100.0f).putFloat(c.bloodMoonGlow / 100.0f)
                .putFloat(c.bloodSky / 100.0f).putFloat(c.bloodClouds / 100.0f);
        // BloodWorld
        data.putFloat(c.bloodMist / 100.0f).putFloat(c.bloodGround / 100.0f)
                .putFloat(c.bloodEmbers / 100.0f).putFloat(c.bloodHeight / 100.0f);
        // MeteorAtmosphere
        data.putFloat(c.meteorFog / 100.0f).putFloat(c.meteorFogDistance / 100.0f)
                .putFloat(c.meteorSkyGlow / 100.0f).putFloat(c.meteorNebula / 100.0f);
        // AuroraSettings
        data.putFloat(c.auroraIntensity / 100.0f).putFloat(c.auroraCoverage / 100.0f)
                .putFloat(c.auroraSpeed / 100.0f).putFloat(c.auroraHue / 100.0f);
        // AuroraLook
        data.putFloat(c.auroraStars / 100.0f).putFloat(c.auroraHorizon / 100.0f)
                .putFloat(c.auroraWaves / 100.0f).putFloat(c.auroraGround / 100.0f);
        // WeatherExtras: rain lightning, storm lightning, reserved, reserved
        data.putFloat(c.rainLightning ? 1.0f : 0.0f).putFloat(storm ? c.stormLightning / 100.0f : 0.0f)
                .putFloat(0.0f).putFloat(0.0f);
        // NebulaSettings: density, hue, speed, stars
        data.putFloat(c.nebulaDensity / 100.0f).putFloat(c.nebulaHue / 100.0f)
                .putFloat(c.nebulaSpeed / 100.0f).putFloat(c.nebulaStars / 100.0f);
        // NebulaLook: comets, glow, dust, contrast
        data.putFloat(c.nebulaComets / 100.0f).putFloat(c.nebulaGlow / 100.0f)
                .putFloat(c.nebulaDust / 100.0f).putFloat(c.nebulaContrast / 100.0f);
        // GalaxySettings: band, hue, rotation, stars
        data.putFloat(c.galaxyBand / 100.0f).putFloat(c.galaxyHue / 100.0f)
                .putFloat(c.galaxyRotation / 100.0f).putFloat(c.galaxyStars / 100.0f);
        // GalaxyLook: planet, comets, nebula, brightness
        data.putFloat(c.galaxyPlanet / 100.0f).putFloat(c.galaxyComets / 100.0f)
                .putFloat(c.galaxyNebula / 100.0f).putFloat(c.galaxyBrightness / 100.0f);
        // BlackHoleSettings: size, disk, lensing, jet
        data.putFloat(c.blackHoleSize / 100.0f).putFloat(c.blackHoleDisk / 100.0f)
                .putFloat(c.blackHoleLensing / 100.0f).putFloat(c.blackHoleJet / 100.0f);
        // BlackHoleLook: stars, hue, spin, dust
        data.putFloat(c.blackHoleStars / 100.0f).putFloat(c.blackHoleHue / 100.0f)
                .putFloat(c.blackHoleSpin / 100.0f).putFloat(c.blackHoleDust / 100.0f);
        // StormSettings: clouds, rain, wind, lightning
        data.putFloat(c.stormClouds / 100.0f).putFloat(c.stormRain / 100.0f)
                .putFloat(c.stormWind / 100.0f).putFloat(c.stormLightning / 100.0f);
        // StormLook: screen drops, fog, tint, darkness
        data.putFloat(c.stormScreenDrops / 100.0f).putFloat(c.stormFog / 100.0f)
                .putFloat(c.stormTint / 100.0f).putFloat(c.stormDarkness / 100.0f);
        // InfernoSettings: ash, embers, smoke, glow
        data.putFloat(c.infernoAsh / 100.0f).putFloat(c.infernoEmbers / 100.0f)
                .putFloat(c.infernoSmoke / 100.0f).putFloat(c.infernoGlow / 100.0f);
        // InfernoLook: lava, heat, wind, fog
        data.putFloat(c.infernoLava / 100.0f).putFloat(c.infernoHeat / 100.0f)
                .putFloat(c.infernoWind / 100.0f).putFloat(c.infernoFog / 100.0f);
        // SummerSettings: clouds, sun, rays, pollen
        data.putFloat(c.summerClouds / 100.0f).putFloat(c.summerSun / 100.0f)
                .putFloat(c.summerRays / 100.0f).putFloat(c.summerPollen / 100.0f);
        // SummerLook: fireflies, rainbow, wind, warmth
        data.putFloat(c.summerFireflies / 100.0f).putFloat(c.summerRainbow / 100.0f)
                .putFloat(c.summerWind / 100.0f).putFloat(c.summerWarmth / 100.0f);
        // GlobalFx: cloud coverage, fog density, god rays, screen drops
        data.putFloat(c.cloudCoverage / 100.0f).putFloat(c.fogDensity / 100.0f)
                .putFloat(c.godRays / 100.0f).putFloat(c.screenDrops / 100.0f);
        // GlobalFx2: fireflies addon strength, bloom strength, vignette strength, saturation
        data.putFloat(ModeRules.active(c, "shader_fireflies") ? 0.65f : 0.0f).putFloat(c.bloomStrength / 100.0f)
                .putFloat(c.vignetteStrength / 100.0f).putFloat(c.gradeSaturation / 100.0f);
        // GlobalFlags: bloom, vignette, warmth, contrast
        data.putFloat(bloom).putFloat(vignette)
                .putFloat(c.gradeWarmth / 100.0f).putFloat(c.gradeContrast / 100.0f);
        // ExtraFx: night terrain fill strength (0..1), reserved, reserved, reserved
        data.putFloat(c.nightLight / 100.0f).putFloat(0.0f).putFloat(0.0f).putFloat(0.0f);
        // SynthA: sun size, stripes, glow, stars
        data.putFloat(c.synthSunSize / 100.0f).putFloat(c.synthStripes / 100.0f)
                .putFloat(c.synthGlow / 100.0f).putFloat(c.synthStars / 100.0f);
        // SynthB: horizon, grid, speed, world tint
        data.putFloat(c.synthHorizon / 100.0f).putFloat(c.synthGrid / 100.0f)
                .putFloat(c.synthSpeed / 100.0f).putFloat(c.synthTint / 100.0f);
        // SynthC: dust, neon waves, reserved, reserved
        data.putFloat(c.synthDust / 100.0f).putFloat(c.synthWaves / 100.0f).putFloat(0.0f).putFloat(0.0f);
        // SolarA: size, flares, corona, clouds
        data.putFloat(c.solarSize / 100.0f).putFloat(c.solarFlares / 100.0f)
                .putFloat(c.solarCorona / 100.0f).putFloat(c.solarClouds / 100.0f);
        // SolarB: heat, rays, gold, dust
        data.putFloat(c.solarHeat / 100.0f).putFloat(c.solarRays / 100.0f)
                .putFloat(c.solarGold / 100.0f).putFloat(c.solarDust / 100.0f);
        // SolarC: loops, sky warmth, reserved, reserved
        data.putFloat(c.solarLoops / 100.0f).putFloat(c.solarSky / 100.0f).putFloat(0.0f).putFloat(0.0f);
        // VoidA: ring, hue, depth, runes
        data.putFloat(c.voidRing / 100.0f).putFloat(c.voidHue / 100.0f)
                .putFloat(c.voidDepth / 100.0f).putFloat(c.voidRunes / 100.0f);
        // VoidB: stars, fog, ground, pulse
        data.putFloat(c.voidStars / 100.0f).putFloat(c.voidFog / 100.0f)
                .putFloat(c.voidGround / 100.0f).putFloat(c.voidPulse / 100.0f);
        // VoidC: orbs, spokes, reserved, reserved
        data.putFloat(c.voidOrbs / 100.0f).putFloat(c.voidSpokes / 100.0f).putFloat(0.0f).putFloat(0.0f);
        // PlanetA: size, bands, rings, hue
        data.putFloat(c.planetSize / 100.0f).putFloat(c.planetBands / 100.0f)
                .putFloat(c.planetRings / 100.0f).putFloat(c.planetHue / 100.0f);
        // PlanetB: moons, stars, nebula, tilt
        data.putFloat(c.planetMoons / 100.0f).putFloat(c.planetStars / 100.0f)
                .putFloat(c.planetNebula / 100.0f).putFloat(c.planetTilt / 100.0f);
        // PlanetC: dust, atmosphere, reserved, reserved
        data.putFloat(c.planetDust / 100.0f).putFloat(c.planetAtmo / 100.0f).putFloat(0.0f).putFloat(0.0f);
        // FrostA: halo, crystals, sparkle, haze
        data.putFloat(c.frostHalo / 100.0f).putFloat(c.frostCrystals / 100.0f)
                .putFloat(c.frostSparkle / 100.0f).putFloat(c.frostHaze / 100.0f);
        // FrostB: sun, hue, clouds, ground
        data.putFloat(c.frostSun / 100.0f).putFloat(c.frostHue / 100.0f)
                .putFloat(c.frostClouds / 100.0f).putFloat(c.frostGround / 100.0f);
        // FrostC: dust, aurora ribbons, reserved, reserved
        data.putFloat(c.frostDust / 100.0f).putFloat(c.frostAurora / 100.0f).putFloat(0.0f).putFloat(0.0f);
        // ShaderFlagsA: grade, god rays, fog, lens droplets addon (filtered by per-mode rules)
        data.putFloat(active(c, "shader_grade")).putFloat(active(c, "shader_god_rays"))
                .putFloat(active(c, "shader_fog")).putFloat(active(c, "shader_lens_drops"));
        // ShaderFlagsB: wet SSR, fireflies, stars, aurora addons (filtered by per-mode rules)
        data.putFloat(active(c, "shader_wet")).putFloat(active(c, "shader_fireflies"))
                .putFloat(active(c, "shader_stars")).putFloat(active(c, "shader_aurora"));
        // ShaderFlagsC: nebula, grid enabled, grid strength, reserved
        data.putFloat(active(c, "shader_nebula")).putFloat(active(c, "shader_grid"))
                .putFloat(c.gridStrength / 100.0f).putFloat(0.0f);
        // AddonStrength: wet, stars, aurora, nebula
        data.putFloat(c.wetStrength / 100.0f).putFloat(c.starsStrength / 100.0f)
                .putFloat(c.auroraStrength / 100.0f).putFloat(c.nebulaStrength / 100.0f);
        // DropsParams: rain lens drops (off when toggled off), storm lens drops, reserved, reserved
        data.putFloat(c.rainLensDrops ? c.rainScreenDrops / 100.0f : 0.0f)
                .putFloat(c.stormLensDrops ? c.stormScreenDrops / 100.0f : 0.0f)
                .putFloat(0.0f).putFloat(0.0f).flip();

        if (data.remaining() != UBO_BYTES) {
            WeatherModule.LOGGER.warn("[Aeris] Unexpected UBO fill size: {} (expected {})", data.remaining(), UBO_BYTES);
        }
        if (data.position() != 0) {
            data.position(0);
        }

        CommandEncoder encoder = RenderSystem.getDevice().createCommandEncoder();
        encoder.writeToBuffer(uniforms.slice(), data);
        if (materialsNeeded(c)) {
            encoder.copyTextureToTexture(target.getColorAttachment(), scene.getColorAttachment(),
                    0, 0, 0, 0, 0, target.textureWidth, target.textureHeight);
            // The scene depth must be refreshed for EVERY mode, not only when a terrain ground mask
            // is needed: the shader uses depth >= 0.999999 to detect sky pixels. Without this copy
            // all 17 modes that do not use a ground mask got a blank depth texture, treated the
            // whole screen as terrain (only tinting the world) and never drew their custom sky.
            scene.copyDepthFrom(target);
            RenderPass pass = encoder.createRenderPass(() -> "Aeris atmosphere pass",
                    target.getColorAttachmentView(), OptionalInt.empty());
            try {
                pass.setPipeline(MATERIALS);
                pass.setUniform("AerisFrame", uniforms);
                RenderCompat.bindTexture(pass, "SceneColor", scene.getColorAttachmentView(), false);
                RenderCompat.bindTexture(pass, "SceneDepth", scene.getDepthAttachmentView(), false);
                RenderCompat.bindTexture(pass, "TerrainDepth", terrain.getDepthAttachmentView(), false);
                pass.setVertexBuffer(0, triangle);
                pass.draw(0, 3);
            } finally {
                pass.close();
            }
        }
        if (mesh.buffer() != null && mesh.vertexCount() > 0 && mode != WeatherConfig.Mode.OFF) {
            RenderPass pass = encoder.createRenderPass(() -> "Aeris precipitation pass",
                    target.getColorAttachmentView(), OptionalInt.empty(), target.getDepthAttachmentView(), OptionalDouble.empty());
            try {
                pass.setPipeline(PRECIPITATION);
                pass.setUniform("AerisFrame", uniforms);
                pass.setVertexBuffer(0, mesh.buffer());
                pass.draw(0, mesh.vertexCount());
            } finally {
                pass.close();
            }
        }
    }

    private static float active(WeatherConfig c, String key) {
        return ModeRules.active(c, key) ? 1.0f : 0.0f;
    }

    private static float skyAngleRadians(WorldRenderContext context, MinecraftClient client) {
        if (context.worldState() != null && context.worldState().skyRenderState != null) {
            Object state = context.worldState().skyRenderState;
            for (String name : new String[]{"sunAngle", "solarAngle"}) {
                try {
                    java.lang.reflect.Field field = state.getClass().getField(name);
                    Object value = field.get(state);
                    if (value instanceof Number number) {
                        return number.floatValue();
                    }
                } catch (Throwable ignored) {
                }
            }
        }
        float partial = 0.0f;
        try {
            partial = client.getRenderTickCounter().getTickProgress(true);
        } catch (Throwable ignored) {
        }
        double fraction = (((double) (client.world.getTimeOfDay() % 24000L)) + partial) / 24000.0 - 0.25;
        return (float) (fraction * Math.PI * 2.0);
    }

    @Override
    public void close() {
        mesh.close();
        if (uniforms != null) {
            uniforms.close();
            uniforms = null;
        }
        if (triangle != null) {
            triangle.close();
            triangle = null;
        }
        if (scene != null) {
            scene.delete();
            scene = null;
        }
        if (terrain != null) {
            terrain.delete();
            terrain = null;
        }
        MemoryUtil.memFree((Buffer) data);
    }
}
