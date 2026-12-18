package ru.vixo.aeris.mixin;

import net.minecraft.client.render.Camera;
import net.minecraft.client.render.GameRenderer;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.gen.Invoker;

/** Gives access to the effective FOV, including zoom mods and vanilla FOV effects. */
@Mixin(GameRenderer.class)
public interface GameRendererAccessor {
    @Invoker("getFov")
    float aeris$getFov(Camera camera, float tickDelta, boolean changingFov);
}
