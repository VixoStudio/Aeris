package ru.vixo.aeris;

import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.fabricmc.fabric.api.client.keybinding.v1.KeyBindingHelper;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.option.KeyBinding;
import net.minecraft.client.util.InputUtil;
import net.minecraft.util.Identifier;
import org.lwjgl.glfw.GLFW;
import ru.vixo.aeris.weather.WeatherModule;

public final class AerisMod implements ClientModInitializer {
    public static final String MOD_ID = "aeris";
    private static KeyBinding menuKey;

    @Override
    public void onInitializeClient() {
        WeatherModule.init();
        KeyBinding.Category category = KeyBinding.Category.create(Identifier.of(MOD_ID, "main"));
        menuKey = KeyBindingHelper.registerKeyBinding(
                new KeyBinding("key.aeris.menu", InputUtil.Type.KEYSYM, GLFW.GLFW_KEY_L, category));
        ClientTickEvents.END_CLIENT_TICK.register(client -> {
            while (menuKey.wasPressed()) {
                openMenu(client);
            }
            WeatherModule.tick(client);
        });
    }

    private static void openMenu(MinecraftClient client) {
        if (client.currentScreen instanceof AerisScreen) {
            return;
        }
        client.setScreen(new AerisScreen(client.currentScreen));
    }
}
