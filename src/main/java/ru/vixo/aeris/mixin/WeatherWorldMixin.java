package ru.vixo.aeris.mixin;

import net.minecraft.client.world.ClientWorld;
import net.minecraft.world.World;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;
import ru.vixo.aeris.weather.WeatherConfig;
import ru.vixo.aeris.weather.WeatherModule;

@Mixin(World.class)
public abstract class WeatherWorldMixin {
    @Inject(method = "getRainGradient", at = @At("HEAD"), cancellable = true)
    private void aeris$visualRain(float delta, CallbackInfoReturnable<Float> cir) {
        WeatherConfig c;
        if ((Object) this instanceof ClientWorld && (c = WeatherModule.config()) != null
                && c.enabled && c.mode != WeatherConfig.Mode.OFF) {
            float value = switch (c.mode) {
                case RAIN -> c.rainIntensity / 100.0f;
                case STORM -> c.stormRain / 100.0f;
                default -> 0.0f;
            };
            cir.setReturnValue(value);
        }
    }
}
