package ru.vixo.aeris.mixin;

import net.minecraft.client.render.SkyRendering;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;
import ru.vixo.aeris.weather.WeatherConfig;
import ru.vixo.aeris.weather.WeatherModule;

@Mixin(SkyRendering.class)
public abstract class WeatherSkyMixin {
    @Inject(method = {"renderCelestialBodies", "renderGlowingSky"}, at = @At("HEAD"), cancellable = true)
    private void aeris$customSun(CallbackInfo ci) {
        WeatherConfig c = WeatherModule.config();
        if (c != null && c.enabled && c.mode == WeatherConfig.Mode.SUNRISE) {
            ci.cancel();
        }
    }
}
