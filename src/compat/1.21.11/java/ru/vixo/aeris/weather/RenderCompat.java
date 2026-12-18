package ru.vixo.aeris.weather;

import com.mojang.blaze3d.systems.RenderPass;
import com.mojang.blaze3d.systems.RenderSystem;
import com.mojang.blaze3d.textures.FilterMode;
import com.mojang.blaze3d.textures.GpuTextureView;
import net.minecraft.client.texture.AbstractTexture;

/**
 * Minecraft 1.21.11 rendering bridge. Uses direct compiled calls instead of reflection:
 * production Fabric runs with intermediary member names, so reflecting on Yarn method names
 * (for example SamplerCache.get) silently fails at runtime.
 */
public final class RenderCompat {
    private RenderCompat() {
    }

    public static void bindTexture(RenderPass pass, String name, Object textureView, boolean linear) {
        pass.bindTexture(name, (GpuTextureView) textureView,
                RenderSystem.getSamplerCache().get(linear ? FilterMode.LINEAR : FilterMode.NEAREST));
    }

    public static void applyLinearFilter(AbstractTexture texture) {
        // In 1.21.11 the sampler lives in a protected field of AbstractTexture; the Aeris panel
        // texture works fine with its default sampler, so no reflective field write is needed.
    }
}
