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
 *
 * <p>The 1.21.11 sampler cache is populated only during renderer initialisation, after mod
 * client initialisers have already run. Resolve the methods and samplers lazily on first use
 * (at render time), never in the static initializer: resolving eagerly produced null samplers,
 * which turned {@link #bindTexture} into a silent no-op so the fullscreen pass sampled an
 * arbitrary bound texture (the block atlas) instead of the scene framebuffer.</p>
 */
public final class RenderCompat {
    private static boolean resolved;
    private static Method bindTexture;
    private static Method bindSampler;
    private static Object linearSampler;
    private static Object nearestSampler;

    private static synchronized void resolve() {
        if (resolved) {
            return;
        }
        try {
            Method foundBindTexture = null;
            Method foundBindSampler = null;
            for (Method method : RenderPass.class.getMethods()) {
                if (method.getName().equals("bindTexture") && method.getParameterCount() == 3) {
                    foundBindTexture = method;
                } else if (method.getName().equals("bindSampler") && method.getParameterCount() == 2) {
                    foundBindSampler = method;
                }
            }
            if (foundBindTexture != null) {
                // 1.21.11-only API; 1.21.10 compiles against a RenderSystem without getSamplerCache().
                Method getCache = RenderSystem.class.getMethod("getSamplerCache");
                Object cache = getCache.invoke(null);
                if (cache == null) {
                    return;
                }
                Method get = cache.getClass().getMethod("get", com.mojang.blaze3d.textures.FilterMode.class);
                get.setAccessible(true);
                Object linear = get.invoke(cache, com.mojang.blaze3d.textures.FilterMode.LINEAR);
                Object nearest = get.invoke(cache, com.mojang.blaze3d.textures.FilterMode.NEAREST);
                if (linear == null || nearest == null) {
                    return;
                }
                bindTexture = foundBindTexture;
                linearSampler = linear;
                nearestSampler = nearest;
            } else if (foundBindSampler != null) {
                bindSampler = foundBindSampler;
            } else {
                return;
            }
            resolved = true;
        } catch (Throwable ignored) {
            // Renderer not ready yet or unsupported mapping: retry on the next call.
        }
    }

    private RenderCompat() {
    }

    public static void bindTexture(RenderPass pass, String name, Object textureView, boolean linear) {
        resolve();
        try {
            if (bindTexture != null && linearSampler != null && nearestSampler != null) {
                bindTexture.invoke(pass, name, textureView, linear ? linearSampler : nearestSampler);
            } else if (bindSampler != null) {
                bindSampler.invoke(pass, name, textureView);
            } else {
                throw new IllegalStateException("Aeris: texture binding is not available yet for " + name);
            }
        } catch (IllegalStateException error) {
            throw error;
        } catch (Throwable error) {
            throw new IllegalStateException("Aeris: cannot bind texture " + name, error);
        }
    }

    public static void applyLinearFilter(AbstractTexture texture) {
        resolve();
        try {
            if (linearSampler != null) {
                Field field = AbstractTexture.class.getDeclaredField("sampler");
                field.setAccessible(true);
                field.set(texture, linearSampler);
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
