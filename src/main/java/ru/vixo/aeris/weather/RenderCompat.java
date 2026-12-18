package ru.vixo.aeris.weather;

import com.mojang.blaze3d.systems.RenderPass;
import com.mojang.blaze3d.systems.RenderSystem;
import net.minecraft.client.texture.AbstractTexture;

import java.lang.reflect.Field;
import java.lang.reflect.Method;

/**
 * Small reflection bridge for rendering calls that differ between Minecraft 1.21.9-1.21.10 and
 * 1.21.11: 1.21.11 uses RenderPass.bindTexture(name, view, GpuSampler) and
 * RenderSystem.getSamplerCache(), while 1.21.9/1.21.10 expose bindSampler(name, view) and
 * AbstractTexture.setFilter(bilinear, mipmap).
 */
public final class RenderCompat {
    private static final Method BIND_TEXTURE;
    private static final Method BIND_SAMPLER;
    private static final Object LINEAR_SAMPLER;
    private static final Object NEAREST_SAMPLER;

    static {
        Method bindTexture = null;
        Method bindSampler = null;
        Object linear = null;
        Object nearest = null;
        try {
            for (Method method : RenderPass.class.getMethods()) {
                if (method.getName().equals("bindTexture") && method.getParameterCount() == 3) {
                    bindTexture = method;
                } else if (method.getName().equals("bindSampler") && method.getParameterCount() == 2) {
                    bindSampler = method;
                }
            }
            if (bindTexture != null) {
                Method getCache = RenderSystem.class.getMethod("getSamplerCache");
                Object cache = getCache.invoke(null);
                Method get = cache.getClass().getMethod("get", com.mojang.blaze3d.textures.FilterMode.class);
                get.setAccessible(true);
                linear = get.invoke(cache, com.mojang.blaze3d.textures.FilterMode.LINEAR);
                nearest = get.invoke(cache, com.mojang.blaze3d.textures.FilterMode.NEAREST);
            }
        } catch (Throwable ignored) {
            // Older/newer mapping fallback is resolved through BIND_SAMPLER below.
        }
        BIND_TEXTURE = bindTexture;
        BIND_SAMPLER = bindSampler;
        LINEAR_SAMPLER = linear;
        NEAREST_SAMPLER = nearest;
    }

    private RenderCompat() {
    }

    public static void bindTexture(RenderPass pass, String name, Object textureView, boolean linear) {
        try {
            if (BIND_TEXTURE != null && LINEAR_SAMPLER != null && NEAREST_SAMPLER != null) {
                BIND_TEXTURE.invoke(pass, name, textureView, linear ? LINEAR_SAMPLER : NEAREST_SAMPLER);
            } else if (BIND_SAMPLER != null) {
                BIND_SAMPLER.invoke(pass, name, textureView);
            }
        } catch (Throwable error) {
            throw new IllegalStateException("Aeris: cannot bind texture " + name, error);
        }
    }

    public static void applyLinearFilter(AbstractTexture texture) {
        try {
            if (LINEAR_SAMPLER != null) {
                Field field = AbstractTexture.class.getDeclaredField("sampler");
                field.setAccessible(true);
                field.set(texture, LINEAR_SAMPLER);
                return;
            }
        } catch (Throwable ignored) {
            // 1.21.9/1.21.10: fall through to setFilter.
        }
        try {
            Method setFilter = AbstractTexture.class.getMethod("setFilter", boolean.class, boolean.class);
            setFilter.invoke(texture, true, false);
        } catch (Throwable ignored) {
        }
    }
}
