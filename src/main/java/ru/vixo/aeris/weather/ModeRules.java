package ru.vixo.aeris.weather;

/**
 * Per-mode compatibility rules for add-on shaders and effect sliders. Some add-ons duplicate
 * a mode's own sky, fog, stars or ground treatment and only made the picture worse when they were
 * left switched on from another mode. Locked rows are greyed out in the ClickGUI and forced off
 * in {@link WeatherRenderer}, so old config files cannot leak them into an incompatible mode.
 */
public final class ModeRules {
    private ModeRules() {
    }

    /** Returns true when the row key (toggle or slider) must be locked in the given mode. */
    public static boolean blocked(WeatherConfig.Mode mode, String key) {
        return reasonKey(mode, key) != null;
    }

    /** Config-aware lock: also locks sliders whose add-on shader is currently switched off. */
    public static boolean blocked(WeatherConfig c, String key) {
        return reasonKey(c, key) != null;
    }

    /** Translation key explaining why the row is locked in the current config, or null when usable. */
    public static String reasonKey(WeatherConfig c, String key) {
        if (c == null) {
            return null;
        }
        String modeReason = reasonKey(c.mode, key);
        if (modeReason != null) {
            return modeReason;
        }
        return switch (key == null ? "" : key) {
            case "bloom_strength" -> c.bloom ? null : "aeris.block.toggle_off";
            case "vignette_strength" -> c.vignette ? null : "aeris.block.toggle_off";
            case "fog_density" -> c.shaderFog ? null : "aeris.block.toggle_off";
            case "god_rays" -> c.shaderGodRays ? null : "aeris.block.toggle_off";
            case "screen_drops" -> c.shaderLensDrops ? null : "aeris.block.toggle_off";
            case "wet_strength" -> c.shaderWet ? null : "aeris.block.toggle_off";
            case "stars_strength" -> c.shaderStars ? null : "aeris.block.toggle_off";
            case "aurora_strength" -> c.shaderAurora ? null : "aeris.block.toggle_off";
            case "nebula_strength" -> c.shaderNebula ? null : "aeris.block.toggle_off";
            case "grid_strength" -> c.shaderGrid ? null : "aeris.block.toggle_off";
            case "grade_saturation", "grade_warmth", "grade_contrast" -> c.shaderGrade ? null : "aeris.block.toggle_off";
            default -> null;
        };
    }

    /** Translation key explaining why the row is locked, or null when the row is available. */
    public static String reasonKey(WeatherConfig.Mode mode, String key) {
        if (mode == null || key == null) {
            return null;
        }
        return switch (key) {
            case "shader_fog", "fog_density" -> mode == WeatherConfig.Mode.OFF ? null : "aeris.block.own_fog";
            case "shader_god_rays", "god_rays" -> noSunRays(mode) ? "aeris.block.no_rays" : null;
            case "shader_lens_drops", "screen_drops" -> lensDropsReason(mode);
            case "shader_wet", "wet_strength" -> wetReason(mode);
            case "shader_fireflies" -> firefliesReason(mode);
            case "shader_stars", "stars_strength" -> starsReason(mode);
            case "shader_aurora", "aurora_strength" -> auroraReason(mode);
            case "shader_nebula", "nebula_strength" -> nebulaReason(mode);
            case "shader_grid", "grid_strength" -> gridReason(mode);
            default -> null;
        };
    }

    /** Effective toggle value: the stored flag AND the row is not locked in the current mode. */
    public static boolean active(WeatherConfig c, String key) {
        if (c == null) {
            return false;
        }
        boolean stored = switch (key) {
            case "shader_bloom" -> c.bloom;
            case "shader_vignette" -> c.vignette;
            case "shader_grade" -> c.shaderGrade;
            case "shader_god_rays" -> c.shaderGodRays;
            case "shader_fog" -> c.shaderFog;
            case "shader_lens_drops" -> c.shaderLensDrops;
            case "shader_wet" -> c.shaderWet;
            case "shader_fireflies" -> c.shaderFireflies;
            case "shader_stars" -> c.shaderStars;
            case "shader_aurora" -> c.shaderAurora;
            case "shader_nebula" -> c.shaderNebula;
            case "shader_grid" -> c.shaderGrid;
            default -> false;
        };
        return stored && !blocked(c.mode, key);
    }

    private static boolean noSunRays(WeatherConfig.Mode mode) {
        return switch (mode) {
            // Dust's golden-hour sky has no separate sun shafts: its ray sliders did nothing.
            case OFF, DUST, ECLIPSE, METEOR, BLOOD_MOON, AURORA, NEBULA, GALAXY, BLACK_HOLE, SYNTHWAVE, VOID -> true;
            default -> false;
        };
    }

    private static String lensDropsReason(WeatherConfig.Mode mode) {
        return switch (mode) {
            case RAIN, STORM -> "aeris.block.own_drops";
            case INFERNO, SOLAR -> "aeris.block.heat_no_drops";
            default -> null;
        };
    }

    private static String wetReason(WeatherConfig.Mode mode) {
        return switch (mode) {
            case RAIN, STORM -> "aeris.block.own_puddles";
            case WINTER, FROST, INFERNO, SOLAR, VOID -> "aeris.block.no_puddles";
            default -> null;
        };
    }

    private static String firefliesReason(WeatherConfig.Mode mode) {
        return switch (mode) {
            case SUMMER -> "aeris.block.own_fireflies";
            case RAIN, WINTER, STORM, INFERNO, FROST, SOLAR, VOID, BLACK_HOLE -> "aeris.block.fireflies";
            default -> null;
        };
    }

    private static String starsReason(WeatherConfig.Mode mode) {
        return switch (mode) {
            case ECLIPSE, METEOR, AURORA, NEBULA, GALAXY, BLACK_HOLE, SYNTHWAVE, VOID, PLANET -> "aeris.block.own_stars";
            case RAIN, WINTER, SUNRISE, DUST, SAKURA, STORM, INFERNO, SUMMER, FROST, SOLAR -> "aeris.block.bright_sky";
            default -> null;
        };
    }

    private static String auroraReason(WeatherConfig.Mode mode) {
        return switch (mode) {
            case AURORA, FROST -> "aeris.block.own_aurora";
            case RAIN, WINTER, SUNRISE, DUST, SAKURA, STORM, INFERNO, SUMMER, SOLAR -> "aeris.block.bright_sky";
            case NEBULA, GALAXY, BLACK_HOLE, VOID, PLANET, SYNTHWAVE -> "aeris.block.no_atmo";
            default -> null;
        };
    }

    private static String nebulaReason(WeatherConfig.Mode mode) {
        return switch (mode) {
            case NEBULA, METEOR, GALAXY, PLANET -> "aeris.block.own_nebula";
            case RAIN, WINTER, SUNRISE, DUST, SAKURA, STORM, INFERNO, SUMMER, FROST, SOLAR -> "aeris.block.bright_sky";
            default -> null;
        };
    }

    private static String gridReason(WeatherConfig.Mode mode) {
        return mode == WeatherConfig.Mode.SYNTHWAVE ? "aeris.block.own_grid" : null;
    }
}
