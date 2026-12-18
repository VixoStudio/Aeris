package ru.vixo.aeris.mixin;

import net.minecraft.client.render.WeatherRendering;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;
import ru.vixo.aeris.weather.WeatherConfig;
import ru.vixo.aeris.weather.WeatherModule;

@Mixin(WeatherRendering.class)
public abstract class WeatherRenderingMixin {
    @Inject(method = {"renderPrecipitation", "addParticlesAndSound"}, at = @At("HEAD"), cancellable = true)
    private void aeris$replacePrecipitation(CallbackInfo ci) {
        WeatherConfig c = WeatherModule.config();
        if (c != null && c.enabled && c.mode != WeatherConfig.Mode.OFF) {
            ci.cancel();
        }
    }
}
