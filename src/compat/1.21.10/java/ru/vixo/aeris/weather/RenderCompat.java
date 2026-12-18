package ru.vixo.aeris.weather;

import com.mojang.blaze3d.systems.RenderPass;
import com.mojang.blaze3d.textures.GpuTextureView;
import net.minecraft.client.texture.AbstractTexture;

/**
 * Minecraft 1.21.10 rendering bridge. In 1.21.10 a render pass binds a texture view directly
 * with bindSampler(name, view), and AbstractTexture exposes setFilter(linear, mipmap).
 */
public final class RenderCompat {
    private RenderCompat() {
    }

    public static void bindTexture(RenderPass pass, String name, Object textureView, boolean linear) {
        pass.bindSampler(name, (GpuTextureView) textureView);
    }

    public static void applyLinearFilter(AbstractTexture texture) {
        texture.setFilter(true, false);
    }
}
