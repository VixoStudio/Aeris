package ru.vixo.aeris.weather;

import com.google.gson.Gson;
import com.google.gson.GsonBuilder;
import net.fabricmc.loader.api.FabricLoader;
import net.minecraft.client.resource.language.I18n;

import java.io.BufferedReader;
import java.io.BufferedWriter;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

/** Persistent Aeris settings. Stored in config/aeris-weather.json. */
public final class WeatherConfig {
    private static final Gson GSON = new GsonBuilder().setPrettyPrinting().create();
    private static WeatherConfig instance;

    private static Path file() {
        return FabricLoader.getInstance().getConfigDir().resolve("aeris-weather.json");
    }

    public boolean enabled = true;
    public Mode mode = Mode.RAIN;
    public Quality quality = Quality.BALANCED;

    // Rain
    public int rainIntensity = 90;
    public int rainSound = 60;
    public boolean rainLensDrops = true;
    public int rainScreenDrops = 45;
    public int puddles = 75;
    public boolean splashes = true;
    public int splashDensity = 75;
    public int ringVisibility = 100;
    public boolean wetGround = false;
    public boolean rainLightning = true;

    // Winter
    public int snowDensity = 100;
    public int wind = 30;
    public boolean snowCover = true;
    public int blizzard = 65;

    // Sunrise / dust
    public int sunlight = 75;
    public int sunRays = 65;
    public int sunHeight = 35;
    public int dew = 50;
    public int dustDensity = 65;
    public int dustSize = 50;
    public int dustLight = 70;

    // Sakura
    public int sakuraDensity = 60;
    public int sakuraSize = 50;
    public int sakuraGroundLife = 50;
    public int sakuraWind = 30;
    public int sakuraHue = 96;
    public int sakuraSaturation = 45;
    public int sakuraFlutter = 55;
    public boolean sakuraTint = true;
    public int sakuraTintStrength = 60;

    // Eclipse
    public int eclipseDarkness = 70;
    public int eclipseCorona = 75;
    public int eclipseStars = 70;
    public int eclipseDust = 45;

    // Meteor shower
    public int meteorRate = 60;
    public int meteorBrightness = 80;
    public int meteorTrail = 70;
    public int meteorStars = 70;
    public int meteorDebris = 50;
    public int meteorSize = 55;
    public int meteorVariation = 75;
    public int meteorProximity = 65;
    public int meteorFog = 60;
    public int meteorFogDistance = 45;
    public int meteorSkyGlow = 65;
    public int meteorNebula = 55;

    // Blood moon
    public int bloodMoonSize = 65;
    public int bloodMoonGlow = 70;
    public int bloodSky = 75;
    public int bloodClouds = 65;
    public int bloodMist = 55;
    public int bloodGround = 45;
    public int bloodEmbers = 35;
    public int bloodHeight = 58;

    // Aurora
    public int auroraIntensity = 70;
    public int auroraCoverage = 60;
    public int auroraSpeed = 45;
    public int auroraHue = 36;
    public int auroraStars = 70;
    public int auroraHorizon = 55;
    public int auroraWaves = 65;
    public int auroraGround = 35;

    // Nebula
    public int nebulaDensity = 75;
    public int nebulaHue = 68;
    public int nebulaSpeed = 40;
    public int nebulaStars = 80;
    public int nebulaComets = 55;
    public int nebulaGlow = 65;
    public int nebulaDust = 55;
    public int nebulaContrast = 60;

    // Galaxy
    public int galaxyBand = 80;
    public int galaxyHue = 58;
    public int galaxyRotation = 30;
    public int galaxyStars = 85;
    public int galaxyPlanet = 65;
    public int galaxyComets = 50;
    public int galaxyNebula = 60;
    public int galaxyBrightness = 70;

    // Black hole
    public int blackHoleSize = 55;
    public int blackHoleDisk = 80;
    public int blackHoleLensing = 70;
    public int blackHoleJet = 45;
    public int blackHoleStars = 70;
    public int blackHoleHue = 28;
    public int blackHoleSpin = 45;
    public int blackHoleDust = 50;

    // Storm
    public int stormClouds = 85;
    public int stormRain = 90;
    public int stormWind = 70;
    public int stormLightning = 65;
    public boolean stormLensDrops = true;
    public int stormScreenDrops = 60;
    public int stormFog = 65;
    public int stormTint = 50;
    public int stormDarkness = 60;

    // Inferno
    public int infernoAsh = 55;
    public int infernoEmbers = 60;
    public int infernoSmoke = 75;
    public int infernoGlow = 70;
    public int infernoLava = 60;
    public int infernoHeat = 55;
    public int infernoWind = 45;
    public int infernoFog = 55;

    // Summer
    public int summerClouds = 60;
    public int summerSun = 80;
    public int summerRays = 60;
    public int summerPollen = 50;
    public int summerFireflies = 40;
    public int summerRainbow = 55;
    public int summerWind = 35;
    public int summerWarmth = 55;

    // Global effects
    public int cloudCoverage = 65;
    public int fogDensity = 35;
    public int godRays = 55;
    public int screenDrops = 25;
    public int fireflies = 20;
    public boolean bloom = true;
    public int bloomStrength = 55;
    public boolean vignette = true;
    public int vignetteStrength = 35;
    public int gradeSaturation = 50;
    public int gradeWarmth = 50;
    public int gradeContrast = 50;
    /** Night terrain fill strength (0 = off). Only lifts dark pixels so lit rooms never blow out. */
    public int nightLight = 40;

    // Separate add-on shaders (work on top of any atmosphere).
    public boolean shaderGrade = true;
    public boolean shaderGodRays = true;
    public boolean shaderFog = false;
    public boolean shaderLensDrops = false;
    public boolean shaderWet = false;
    public boolean shaderFireflies = false;
    public boolean shaderStars = false;
    public boolean shaderAurora = false;
    public boolean shaderNebula = false;
    public boolean shaderGrid = false;
    public int guiTab = 0;
    public int wetStrength = 60;
    public int starsStrength = 65;
    public int auroraStrength = 65;
    public int nebulaStrength = 60;
    public int gridStrength = 65;

    // Frost
    public int frostHalo = 70;
    public int frostCrystals = 60;
    public int frostSparkle = 65;
    public int frostHaze = 55;
    public int frostSun = 75;
    public int frostHue = 56;
    public int frostClouds = 55;
    public int frostGround = 50;
    public int frostDust = 55;
    public int frostAurora = 45;

    // Solar
    public int solarSize = 55;
    public int solarFlares = 70;
    public int solarCorona = 75;
    public int solarClouds = 60;
    public int solarHeat = 65;
    public int solarRays = 70;
    public int solarGold = 65;
    public int solarDust = 55;
    public int solarLoops = 60;
    public int solarSky = 65;

    // Synthwave
    public int synthSunSize = 60;
    public int synthStripes = 70;
    public int synthGlow = 70;
    public int synthStars = 65;
    public int synthHorizon = 70;
    public int synthGrid = 60;
    public int synthSpeed = 45;
    public int synthTint = 60;
    public int synthDust = 55;
    public int synthWaves = 55;

    // Void
    public int voidRing = 70;
    public int voidHue = 72;
    public int voidDepth = 65;
    public int voidRunes = 60;
    public int voidStars = 50;
    public int voidFog = 55;
    public int voidGround = 50;
    public int voidPulse = 50;
    public int voidOrbs = 60;
    public int voidSpokes = 55;

    // Planet
    public int planetSize = 65;
    public int planetBands = 70;
    public int planetRings = 75;
    public int planetHue = 58;
    public int planetMoons = 60;
    public int planetStars = 75;
    public int planetNebula = 60;
    public int planetTilt = 35;
    public int planetDust = 55;
    public int planetAtmo = 65;

    public static WeatherConfig get() {
        if (instance == null) {
            instance = load();
        }
        return instance;
    }

    public static WeatherConfig load() {
        Path file = file();
        if (!Files.exists(file)) {
            return new WeatherConfig();
        }
        try (BufferedReader reader = Files.newBufferedReader(file)) {
            WeatherConfig config = GSON.fromJson(reader, WeatherConfig.class);
            if (config == null) {
                return new WeatherConfig();
            }
            config.validate();
            return config;
        } catch (Exception ex) {
            WeatherModule.LOGGER.warn("[Aeris] Could not read aeris-weather.json, using defaults", ex);
            return new WeatherConfig();
        }
    }

    public static void save() {
        WeatherConfig config = get();
        config.validate();
        try {
            Path file = file();
            Files.createDirectories(file.getParent());
            try (BufferedWriter writer = Files.newBufferedWriter(file)) {
                GSON.toJson(config, writer);
            }
        } catch (IOException ex) {
            WeatherModule.LOGGER.warn("[Aeris] Could not save aeris-weather.json", ex);
        }
    }

    private void validate() {
        if (mode == null) {
            mode = Mode.RAIN;
        }
        if (quality == null) {
            quality = Quality.BALANCED;
        }
        guiTab = Math.max(0, Math.min(4, guiTab));
        rainIntensity = clamp(rainIntensity);
        rainSound = clamp(rainSound);
        rainScreenDrops = clamp(rainScreenDrops);
        puddles = clamp(puddles);
        splashDensity = clamp(splashDensity);
        ringVisibility = clamp(ringVisibility);
        snowDensity = clamp(snowDensity);
        wind = clamp(wind);
        blizzard = clamp(blizzard);
        sunlight = clamp(sunlight);
        sunRays = clamp(sunRays);
        sunHeight = clamp(sunHeight);
        dew = clamp(dew);
        dustDensity = clamp(dustDensity);
        dustSize = clamp(dustSize);
        dustLight = clamp(dustLight);
        sakuraDensity = clamp(sakuraDensity);
        sakuraSize = clamp(sakuraSize);
        sakuraGroundLife = clamp(sakuraGroundLife);
        sakuraWind = clamp(sakuraWind);
        sakuraHue = clamp(sakuraHue);
        sakuraSaturation = clamp(sakuraSaturation);
        sakuraFlutter = clamp(sakuraFlutter);
        sakuraTintStrength = clamp(sakuraTintStrength);
        eclipseDarkness = clamp(eclipseDarkness);
        eclipseCorona = clamp(eclipseCorona);
        eclipseStars = clamp(eclipseStars);
        eclipseDust = clamp(eclipseDust);
        meteorRate = clamp(meteorRate);
        meteorBrightness = clamp(meteorBrightness);
        meteorTrail = clamp(meteorTrail);
        meteorStars = clamp(meteorStars);
        meteorDebris = clamp(meteorDebris);
        meteorSize = clamp(meteorSize);
        meteorVariation = clamp(meteorVariation);
        meteorProximity = clamp(meteorProximity);
        meteorFog = clamp(meteorFog);
        meteorFogDistance = clamp(meteorFogDistance);
        meteorSkyGlow = clamp(meteorSkyGlow);
        meteorNebula = clamp(meteorNebula);
        bloodMoonSize = clamp(bloodMoonSize);
        bloodMoonGlow = clamp(bloodMoonGlow);
        bloodSky = clamp(bloodSky);
        bloodClouds = clamp(bloodClouds);
        bloodMist = clamp(bloodMist);
        bloodGround = clamp(bloodGround);
        bloodEmbers = clamp(bloodEmbers);
        bloodHeight = clamp(bloodHeight);
        auroraIntensity = clamp(auroraIntensity);
        auroraCoverage = clamp(auroraCoverage);
        auroraSpeed = clamp(auroraSpeed);
        auroraHue = clamp(auroraHue);
        auroraStars = clamp(auroraStars);
        auroraHorizon = clamp(auroraHorizon);
        auroraWaves = clamp(auroraWaves);
        auroraGround = clamp(auroraGround);
        nebulaDensity = clamp(nebulaDensity);
        nebulaHue = clamp(nebulaHue);
        nebulaSpeed = clamp(nebulaSpeed);
        nebulaStars = clamp(nebulaStars);
        nebulaComets = clamp(nebulaComets);
        nebulaGlow = clamp(nebulaGlow);
        nebulaDust = clamp(nebulaDust);
        nebulaContrast = clamp(nebulaContrast);
        galaxyBand = clamp(galaxyBand);
        galaxyHue = clamp(galaxyHue);
        galaxyRotation = clamp(galaxyRotation);
        galaxyStars = clamp(galaxyStars);
        galaxyPlanet = clamp(galaxyPlanet);
        galaxyComets = clamp(galaxyComets);
        galaxyNebula = clamp(galaxyNebula);
        galaxyBrightness = clamp(galaxyBrightness);
        blackHoleSize = clamp(blackHoleSize);
        blackHoleDisk = clamp(blackHoleDisk);
        blackHoleLensing = clamp(blackHoleLensing);
        blackHoleJet = clamp(blackHoleJet);
        blackHoleStars = clamp(blackHoleStars);
        blackHoleHue = clamp(blackHoleHue);
        blackHoleSpin = clamp(blackHoleSpin);
        blackHoleDust = clamp(blackHoleDust);
        stormClouds = clamp(stormClouds);
        stormRain = clamp(stormRain);
        stormWind = clamp(stormWind);
        stormLightning = clamp(stormLightning);
        stormScreenDrops = clamp(stormScreenDrops);
        stormFog = clamp(stormFog);
        stormTint = clamp(stormTint);
        stormDarkness = clamp(stormDarkness);
        infernoAsh = clamp(infernoAsh);
        infernoEmbers = clamp(infernoEmbers);
        infernoSmoke = clamp(infernoSmoke);
        infernoGlow = clamp(infernoGlow);
        infernoLava = clamp(infernoLava);
        infernoHeat = clamp(infernoHeat);
        infernoWind = clamp(infernoWind);
        infernoFog = clamp(infernoFog);
        summerClouds = clamp(summerClouds);
        summerSun = clamp(summerSun);
        summerRays = clamp(summerRays);
        summerPollen = clamp(summerPollen);
        summerFireflies = clamp(summerFireflies);
        summerRainbow = clamp(summerRainbow);
        summerWind = clamp(summerWind);
        summerWarmth = clamp(summerWarmth);
        cloudCoverage = clamp(cloudCoverage);
        fogDensity = clamp(fogDensity);
        godRays = clamp(godRays);
        screenDrops = clamp(screenDrops);
        fireflies = clamp(fireflies);
        bloomStrength = clamp(bloomStrength);
        vignetteStrength = clamp(vignetteStrength);
        gradeSaturation = clamp(gradeSaturation);
        gradeWarmth = clamp(gradeWarmth);
        gradeContrast = clamp(gradeContrast);
        nightLight = clamp(nightLight);
        wetStrength = clamp(wetStrength);
        starsStrength = clamp(starsStrength);
        auroraStrength = clamp(auroraStrength);
        nebulaStrength = clamp(nebulaStrength);
        gridStrength = clamp(gridStrength);
        frostHalo = clamp(frostHalo);
        frostCrystals = clamp(frostCrystals);
        frostSparkle = clamp(frostSparkle);
        frostHaze = clamp(frostHaze);
        frostSun = clamp(frostSun);
        frostHue = clamp(frostHue);
        frostClouds = clamp(frostClouds);
        frostGround = clamp(frostGround);
        frostDust = clamp(frostDust);
        frostAurora = clamp(frostAurora);
        solarSize = clamp(solarSize);
        solarFlares = clamp(solarFlares);
        solarCorona = clamp(solarCorona);
        solarClouds = clamp(solarClouds);
        solarHeat = clamp(solarHeat);
        solarRays = clamp(solarRays);
        solarGold = clamp(solarGold);
        solarDust = clamp(solarDust);
        solarLoops = clamp(solarLoops);
        solarSky = clamp(solarSky);
        synthSunSize = clamp(synthSunSize);
        synthStripes = clamp(synthStripes);
        synthGlow = clamp(synthGlow);
        synthStars = clamp(synthStars);
        synthHorizon = clamp(synthHorizon);
        synthGrid = clamp(synthGrid);
        synthSpeed = clamp(synthSpeed);
        synthTint = clamp(synthTint);
        synthDust = clamp(synthDust);
        synthWaves = clamp(synthWaves);
        voidRing = clamp(voidRing);
        voidHue = clamp(voidHue);
        voidDepth = clamp(voidDepth);
        voidRunes = clamp(voidRunes);
        voidStars = clamp(voidStars);
        voidFog = clamp(voidFog);
        voidGround = clamp(voidGround);
        voidPulse = clamp(voidPulse);
        voidOrbs = clamp(voidOrbs);
        voidSpokes = clamp(voidSpokes);
        planetSize = clamp(planetSize);
        planetBands = clamp(planetBands);
        planetRings = clamp(planetRings);
        planetHue = clamp(planetHue);
        planetMoons = clamp(planetMoons);
        planetStars = clamp(planetStars);
        planetNebula = clamp(planetNebula);
        planetTilt = clamp(planetTilt);
        planetDust = clamp(planetDust);
        planetAtmo = clamp(planetAtmo);
    }

    private static int clamp(int value) {
        return Math.max(0, Math.min(100, value));
    }

    public static String tr(String key, String fallback) {
        try {
            if (I18n.hasTranslation(key)) {
                return I18n.translate(key);
            }
        } catch (Throwable ignored) {
        }
        return fallback;
    }

    public static String modeName(Mode mode) {
        String key = "aeris.mode." + mode.name().toLowerCase();
        String fallback = switch (mode) {
            case OFF -> "Выкл";
            case RAIN -> "Дождь";
            case WINTER -> "Зима";
            case SUNRISE -> "Рассвет";
            case DUST -> "Пыль";
            case SAKURA -> "Сакура";
            case ECLIPSE -> "Затмение";
            case METEOR -> "Метеоры";
            case BLOOD_MOON -> "Кровавая луна";
            case AURORA -> "Сияние";
            case NEBULA -> "Туманность";
            case GALAXY -> "Галактика";
            case BLACK_HOLE -> "Чёрная дыра";
            case STORM -> "Гроза";
            case INFERNO -> "Пекло";
            case SUMMER -> "Лето";
            case FROST -> "Мороз";
            case SOLAR -> "Солнце";
            case SYNTHWAVE -> "Синтвейв";
            case VOID -> "Пустота";
            case PLANET -> "Гигант";
        };
        return tr(key, fallback);
    }

    public static String modeDescription(Mode mode) {
        String key = "aeris.mode.desc." + mode.name().toLowerCase();
        String fallback = switch (mode) {
            case OFF -> "Погода выключена — можно оставить только мокрую землю или лужи.";
            case RAIN -> "Ливень с каплями, брызгами, лужами, отражениями и звуком дождя.";
            case WINTER -> "Снегопад, метель, снежный покров на блоках и приглушённый эмбиент.";
            case SUNRISE -> "Тёплый рассвет: солнечные лучи, роса и мягкое свечение горизонта.";
            case DUST -> "Золотой час: пыль в воздухе, тёплый свет и мягкие облака.";
            case SAKURA -> "Летящие лепестки сакуры с ветром, покачиванием и розовым оттенком.";
            case ECLIPSE -> "Солнечное затмение: тьма, корона, звёзды и космическая пыль.";
            case METEOR -> "Звёздный дождь: метеоры, следы, туман, обломки и туманность.";
            case BLOOD_MOON -> "Кровавая луна: огромная луна, красное небо, облака, дымка и угли.";
            case AURORA -> "Северное сияние: зелёно-фиолетовые волны, звёзды, свечение горизонта и холодный оттенок.";
            case NEBULA -> "Живая туманность: слои газа, россыпи звёзд, кометы и космическая пыль.";
            case GALAXY -> "Млечный путь, кольцевая планета, кометы и миллионы звёзд над головой.";
            case BLACK_HOLE -> "Чёрная дыра с аккреционным диском, линзированием звёзд и джетами.";
            case STORM -> "Суперячейка: тяжёлые облака, ливень, ветер, ветвящиеся молнии и капли на экране.";
            case INFERNO -> "Пекло: багровое небо, дым, пепел, угли и жаркое марево у горизонта.";
            case SUMMER -> "Идеальное лето: лазурное небо, объёмные облака, солнце, радуга, пыльца и светлячки.";
            case FROST -> "Морозное утро: ледяное небо, солнечное гало, алмазная пыль, кристаллы и сияние на горизонте.";
            case SOLAR -> "Гигантское солнце: протуберанцы, корона, петли, золотые облака, лучи и солнечные искры.";
            case SYNTHWAVE -> "Ретро-неон: полосатое солнце, звёзды, сетка горизонта, неоновые волны и фиолетово-бирюзовый мир.";
            case VOID -> "Пустота: чёрное солнце с рунным кольцом, лучи-спицы, фиолетовый туман, звёзды и тёмный мир.";
            case PLANET -> "Гигант: огромная полосатая планета с кольцами, две луны, туманность и инопланетная пыль.";
        };
        return tr(key, fallback);
    }

    public static String qualityName(Quality quality) {
        String key = "aeris.quality." + quality.name().toLowerCase();
        String fallback = switch (quality) {
            case FAST -> "Быстро";
            case BALANCED -> "Баланс";
            case HIGH -> "Высокое";
        };
        return tr(key, fallback);
    }

    public static int modeColor(Mode mode) {
        return switch (mode) {
            case OFF -> 0x94A3B8;
            case RAIN -> 0x6CA8FF;
            case WINTER -> 0xDCEBFF;
            case SUNRISE -> 0xFFB56B;
            case DUST -> 0xD8B36A;
            case SAKURA -> 0xFF9EC7;
            case ECLIPSE -> 0x9A8CFF;
            case METEOR -> 0xFFC46B;
            case BLOOD_MOON -> 0xF05A6E;
            case AURORA -> 0x5CFFC0;
            case NEBULA -> 0xB36BFF;
            case GALAXY -> 0x6FA8FF;
            case BLACK_HOLE -> 0xFF9A4D;
            case STORM -> 0x8FB3FF;
            case INFERNO -> 0xFF6B3D;
            case SUMMER -> 0x5FE0FF;
            case FROST -> 0x9FE8FF;
            case SOLAR -> 0xFFC23D;
            case SYNTHWAVE -> 0xFF4FD8;
            case VOID -> 0x8B5CFF;
            case PLANET -> 0x4FD6C8;
        };
    }

    public enum Mode {
        OFF, RAIN, WINTER, SUNRISE, DUST, SAKURA, ECLIPSE, METEOR, BLOOD_MOON, AURORA,
        NEBULA, GALAXY, BLACK_HOLE, STORM, INFERNO, SUMMER, FROST, SOLAR, SYNTHWAVE, VOID, PLANET;

        public Mode next() {
            return values()[(ordinal() + 1) % values().length];
        }

        public boolean space() {
            return this == NEBULA || this == GALAXY || this == BLACK_HOLE;
        }

        public boolean rainLike() {
            return this == RAIN || this == STORM;
        }
    }

    public enum Quality {
        FAST, BALANCED, HIGH;

        public Quality next() {
            return values()[(ordinal() + 1) % values().length];
        }
    }
}
