package ru.vixo.aeris.mixin;

import net.minecraft.client.option.CloudRenderMode;
import net.minecraft.client.render.CloudRenderer;
import net.minecraft.util.math.Vec3d;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;
import ru.vixo.aeris.weather.WeatherConfig;
import ru.vixo.aeris.weather.WeatherModule;

/**
 * Vanilla cloud rendering is a separate frame-graph pass that runs after the main pass,
 * where Aeris draws its own sky. Cancel it while an Aeris atmosphere is active so blocky
 * vanilla clouds never paint over the custom clouds and space skies.
 */
@Mixin(CloudRenderer.class)
public abstract class CloudRendererMixin {
    @Inject(method = "renderClouds", at = @At("HEAD"), cancellable = true)
    private void aeris$hideVanillaClouds(int color, CloudRenderMode mode, float ticks, Vec3d cameraPos,
                                         long time, float tickProgress, CallbackInfo ci) {
        WeatherConfig c = WeatherModule.config();
        if (c != null && c.enabled && c.mode != WeatherConfig.Mode.OFF) {
            ci.cancel();
        }
    }
}
