package ru.vixo.aeris.weather;

import net.minecraft.client.sound.MovingSoundInstance;
import net.minecraft.client.sound.SoundInstance;
import net.minecraft.sound.SoundCategory;
import net.minecraft.sound.SoundEvent;
import net.minecraft.util.Identifier;

public final class RainSound extends MovingSoundInstance {
    RainSound() {
        super(SoundEvent.of(Identifier.of("aeris", "rain_continuous")), SoundCategory.WEATHER,
                SoundInstance.createRandom());
        this.repeat = true;
        this.repeatDelay = 0;
        this.volume = 0.01f;
        this.relative = true;
    }

    public void stopSound() {
        this.setDone();
    }

    @Override
    public void tick() {
        WeatherConfig config = WeatherModule.config();
        if (config != null && config.enabled && config.mode.rainLike()) {
            float target = (float) config.rainSound / 100.0f * (float) rainAmount(config) / 100.0f;
            if (config.mode == WeatherConfig.Mode.STORM) {
                target *= 1.15f;
            }
            this.volume = Math.max(0.001f, Math.min(1.0f, target));
        } else {
            this.setDone();
        }
    }

    static int rainAmount(WeatherConfig config) {
        return config.mode == WeatherConfig.Mode.STORM ? config.stormRain : config.rainIntensity;
    }
}
