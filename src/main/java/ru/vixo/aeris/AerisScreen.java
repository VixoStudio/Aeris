package ru.vixo.aeris;

import com.mojang.blaze3d.systems.RenderSystem;
import com.mojang.blaze3d.textures.FilterMode;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.gl.RenderPipelines;
import net.minecraft.client.gui.Click;
import net.minecraft.client.gui.DrawContext;
import net.minecraft.client.gui.screen.Screen;
import net.minecraft.client.sound.PositionedSoundInstance;
import net.minecraft.client.texture.NativeImage;
import net.minecraft.client.texture.NativeImageBackedTexture;
import net.minecraft.sound.SoundEvents;
import net.minecraft.text.Text;
import net.minecraft.util.Identifier;
import net.minecraft.util.math.MathHelper;
import ru.vixo.aeris.ui.ModeIcons;
import ru.vixo.aeris.weather.ModeRules;
import ru.vixo.aeris.weather.RenderCompat;
import ru.vixo.aeris.weather.WeatherConfig;

import java.awt.Color;
import java.awt.Font;
import java.awt.FontFormatException;
import java.awt.Graphics2D;
import java.awt.RenderingHints;
import java.awt.image.BufferedImage;
import java.awt.image.DataBufferInt;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.function.Consumer;
import java.util.function.Supplier;

/**
 * Aeris ClickGUI. The whole panel is painted with Java2D at native screen resolution and blitted
 * as a single linear-filtered texture; flat dark surfaces, a cyan accent, tab underline, pill
 * toggles, card grid and footer hints follow the compact ClickGUI language.
 */
public final class AerisScreen extends Screen {
    private static final int BASE_W = 900;
    private static final int BASE_H = 520;
    private static final int PANEL_RADIUS = 32;

    // ClickGUI palette.
    private static final int BG = 0xFF111117;
    private static final int ACCENT = 0xFF70BDD6;
    private static final int TITLE = 0xFF529AFF;
    private static final int TEXT = 0xFFD2D3E2;
    private static final int MUTED = 0xFF9194AC;
    private static final int DIM = 0xFF797B92;
    private static final int LINE = 0xFF22222D;
    private static final int CARDLINE = 0xFF242431;
    private static final int CARD_ON = 0xFF1A1A23;
    private static final int CARD_OFF = 0xFF15151D;
    private static final int CARD_HOVER = 0xFF252532;
    private static final int BOX_HOVER = 0xFF334553;
    private static final int TRACK_OFF = 0xFF30303E;
    private static final int KNOB_OFF = 0xFF76788E;
    private static final int SLIDER_BG = 0xFF2A2A36;
    private static final int WHITE = 0xFFFFFFFF;

    private static final Identifier PANEL_TEX = Identifier.of("aeris", "ui/click_panel");

    private static final int TAB_COUNT = 5;
    private static final String[] TAB_KEYS = {"tab_weather", "tab_cosmos", "tab_settings", "tab_shaders", "tab_effects"};
    private static final String[] TAB_FALLBACKS = {"Погода", "Космос", "Настройки", "Шейдеры", "Эффекты"};
    private static final float TAB_AREA_X1 = 284f;
    private static final float TAB_AREA_X2 = 706f;
    private static final float TAB_BASELINE_Y = 43f;

    private static final int HIT_TAB_0 = 1;
    private static final int HIT_MASTER = 10;
    private static final int HIT_CLOSE = 11;
    private static final int HIT_QUALITY = 12;
    private static final int HIT_MODE_BASE = 100;
    private static final int HIT_ROW_BASE = 200;
    private static final int HIT_MODE_OPEN_BASE = 300;

    private static final float GRID_X = 22f;
    private static final float GRID_Y = 88f;
    private static final float COL_STEP = 434f;
    private static final float ROW_STEP = 53f;
    private static final float CARD_W = 422f;
    private static final float CARD_H = 48f;
    private static final float CARD_RADIUS = 18f;
    private static final float TRACK_X = 22f;
    private static final float TRACK_W = 378f;

    private static final WeatherConfig.Mode[] WEATHER_MODES = {
            WeatherConfig.Mode.OFF, WeatherConfig.Mode.RAIN, WeatherConfig.Mode.WINTER,
            WeatherConfig.Mode.SUNRISE, WeatherConfig.Mode.DUST, WeatherConfig.Mode.SAKURA,
            WeatherConfig.Mode.STORM, WeatherConfig.Mode.INFERNO, WeatherConfig.Mode.SUMMER,
            WeatherConfig.Mode.FROST, WeatherConfig.Mode.SOLAR, WeatherConfig.Mode.SYNTHWAVE
    };
    private static final WeatherConfig.Mode[] COSMOS_MODES = {
            WeatherConfig.Mode.AURORA, WeatherConfig.Mode.ECLIPSE, WeatherConfig.Mode.METEOR,
            WeatherConfig.Mode.BLOOD_MOON, WeatherConfig.Mode.NEBULA, WeatherConfig.Mode.GALAXY,
            WeatherConfig.Mode.BLACK_HOLE, WeatherConfig.Mode.VOID, WeatherConfig.Mode.PLANET
    };

    private static final Font[] BASE_FONTS = new Font[3];
    private static boolean fontsLoaded;
    private static Graphics2D metricsGraphics;

    private final Screen parent;
    private String[] tabLabels;
    private float[] tabX;
    private float[] tabW;
    private float[] tabHitX;
    private float tabFontSize = 16f;
    private String tabCache = "";
    private final List<Row> rows = new ArrayList<>();
    private int activeTab;
    private int hoverId = -1;
    private Row dragging;
    private boolean dirty = true;

    private NativeImageBackedTexture texture;
    private NativeImage nativeImage;
    private BufferedImage canvas;
    private int texW;
    private int texH;

    private int panelX;
    private int panelY;
    private int panelW;
    private int panelH;

    public AerisScreen(Screen parent) {
        super(Text.literal(WeatherConfig.tr("aeris.ui.title", "AERIS")));
        this.parent = parent;
    }

    @Override
    protected void init() {
        ensureFonts();
        this.tabCache = "";
        this.activeTab = MathHelper.clamp(WeatherConfig.get().guiTab, 0, TAB_COUNT - 1);
        this.hoverId = -1;
        this.dragging = null;
        this.dirty = true;
        this.rebuildRows();
    }

    // ------------------------------------------------------------------ textures and fonts

    private static synchronized void ensureFonts() {
        if (fontsLoaded) {
            return;
        }
        fontsLoaded = true;
        String[] names = {"sans-regular.ttf", "sans-medium.ttf", "sans-semibold.ttf"};
        for (int i = 0; i < names.length; i++) {
            Font loaded = null;
            try (InputStream in = AerisScreen.class.getResourceAsStream("/assets/aeris/fonts/" + names[i])) {
                if (in != null) {
                    loaded = Font.createFont(Font.TRUETYPE_FONT, in);
                }
            } catch (FontFormatException | java.io.IOException ignored) {
            }
            if (loaded == null) {
                loaded = new Font(Font.SANS_SERIF, i == 2 ? Font.BOLD : Font.PLAIN, 12);
            }
            BASE_FONTS[i] = loaded;
        }
    }

    private static Font font(int weight, float size) {
        return BASE_FONTS[MathHelper.clamp(weight, 0, 2)].deriveFont(size);
    }

    private static Font font(int weight, int size) {
        return font(weight, (float) size);
    }

    /** Inter has no CJK/Thai/Arabic/Hebrew glyphs; fall back to the logical composite font. */
    private static Font uiFont(String text, int weight, float size) {
        Font base = font(weight, size);
        if (text != null && !text.isEmpty() && base.canDisplayUpTo(text) != -1) {
            int style = weight == 0 ? Font.PLAIN : Font.BOLD;
            return new Font(Font.SANS_SERIF, style, 1).deriveFont(size);
        }
        return base;
    }

    private static Graphics2D metricsGraphics() {
        if (metricsGraphics == null) {
            BufferedImage scratch = new BufferedImage(1, 1, BufferedImage.TYPE_INT_ARGB);
            metricsGraphics = scratch.createGraphics();
            metricsGraphics.setRenderingHint(RenderingHints.KEY_TEXT_ANTIALIASING, RenderingHints.VALUE_TEXT_ANTIALIAS_ON);
            metricsGraphics.setRenderingHint(RenderingHints.KEY_FRACTIONALMETRICS, RenderingHints.VALUE_FRACTIONALMETRICS_ON);
        }
        return metricsGraphics;
    }

    /**
     * Tabs are laid out from the translated labels, so long languages (German, Spanish, ...)
     * shrink or spread automatically instead of overlapping each other.
     */
    private void updateTabLayout() {
        if (this.tabX == null) {
            this.tabX = new float[TAB_COUNT];
            this.tabW = new float[TAB_COUNT];
            this.tabHitX = new float[TAB_COUNT + 1];
        }
        String[] labels = new String[TAB_COUNT];
        StringBuilder cache = new StringBuilder();
        for (int i = 0; i < TAB_COUNT; i++) {
            labels[i] = tr("aeris.ui." + TAB_KEYS[i], TAB_FALLBACKS[i]);
            cache.append(labels[i]).append('\u0001');
        }
        if (this.tabLabels != null && cache.toString().equals(this.tabCache)) {
            return;
        }
        this.tabCache = cache.toString();
        this.tabLabels = labels;
        Graphics2D g = metricsGraphics();
        float area = TAB_AREA_X2 - TAB_AREA_X1;
        float fs = 16f;
        while (fs > 9.5f) {
            float total = 0f;
            for (String label : labels) {
                total += textWidth(g, label, fs, 2);
            }
            if (total + 4f * (TAB_COUNT - 1) <= area) {
                break;
            }
            fs -= 0.5f;
        }
        this.tabFontSize = fs;
        float total = 0f;
        for (String label : labels) {
            total += textWidth(g, label, fs, 2);
        }
        float gap = MathHelper.clamp((area - total) / (TAB_COUNT - 1), 4f, 22f);
        float x = TAB_AREA_X1;
        for (int i = 0; i < TAB_COUNT; i++) {
            this.tabX[i] = x;
            this.tabW[i] = textWidth(g, labels[i], fs, 2);
            x += this.tabW[i] + gap;
        }
        this.tabHitX[0] = TAB_AREA_X1 - 10f;
        for (int i = 1; i < TAB_COUNT; i++) {
            this.tabHitX[i] = (this.tabX[i - 1] + this.tabW[i - 1] + this.tabX[i]) * 0.5f;
        }
        this.tabHitX[TAB_COUNT] = TAB_AREA_X2 + 10f;
    }

    private boolean ensureTexture(int w, int h) {
        if (this.texture != null && this.texW == w && this.texH == h) {
            return false;
        }
        if (this.texture != null) {
            try {
                this.texture.close();
            } catch (Throwable ignored) {
            }
        }
        this.texW = w;
        this.texH = h;
        this.canvas = new BufferedImage(w, h, BufferedImage.TYPE_INT_ARGB);
        this.nativeImage = new NativeImage(NativeImage.Format.RGBA, w, h, false);
        LinearTexture tex = new LinearTexture("Aeris click gui", this.nativeImage);
        this.texture = tex;
        MinecraftClient client = MinecraftClient.getInstance();
        if (client != null) {
            client.getTextureManager().registerTexture(PANEL_TEX, tex);
        }
        return true;
    }

    // ------------------------------------------------------------------ layout and hit testing

    private void updateLayout() {
        // Compact floating window: about 58% of the screen width and 62% of its height.
        float scaleW = this.width * 0.58f / (float) BASE_W;
        float scaleH = this.height * 0.62f / (float) BASE_H;
        float scale = Math.max(0.20f, Math.min(1.0f, Math.min(scaleW, scaleH)));
        this.panelW = Math.max(225, Math.round(BASE_W * scale));
        this.panelH = Math.max(130, Math.round(BASE_H * scale));
        this.panelX = (this.width - this.panelW) / 2;
        this.panelY = (this.height - this.panelH) / 2;
        this.updateTabLayout();
    }

    private float toBaseX(double mouseX) {
        return (float) ((mouseX - this.panelX) * (double) BASE_W / Math.max(1, this.panelW));
    }

    private float toBaseY(double mouseY) {
        return (float) ((mouseY - this.panelY) * (double) BASE_H / Math.max(1, this.panelH));
    }

    private static float cardX(int index) {
        return GRID_X + (index % 2) * COL_STEP;
    }

    private static float cardY(int index) {
        return GRID_Y + (index / 2) * ROW_STEP;
    }

    private static WeatherConfig.Mode[] modesForTab(int tab) {
        return tab == 1 ? COSMOS_MODES : WEATHER_MODES;
    }

    private int hit(double mouseX, double mouseY) {
        float x = toBaseX(mouseX);
        float y = toBaseY(mouseY);
        if (x < 0f || x >= BASE_W || y < 0f || y >= BASE_H) {
            return -1;
        }
        if (y < 73f) {
            if (x >= 844f) {
                return HIT_CLOSE;
            }
            if (x >= 758f && x <= 838f) {
                return HIT_MASTER;
            }
            this.updateTabLayout();
            for (int i = 0; i < TAB_COUNT; i++) {
                if (x >= this.tabHitX[i] && x < this.tabHitX[i + 1]) {
                    return HIT_TAB_0 + i;
                }
            }
            return -1;
        }
        if (x >= 724f && x <= 882f && y >= 476f && y <= 514f) {
            return HIT_QUALITY;
        }
        if (this.activeTab <= 1) {
            WeatherConfig.Mode[] modes = modesForTab(this.activeTab);
            for (int i = 0; i < modes.length; i++) {
                float cx = cardX(i);
                float cy = cardY(i);
                if (x >= cx && x < cx + CARD_W && y >= cy && y < cy + CARD_H) {
                    float localX = x - cx;
                    if (localX >= 314f && localX < 358f) {
                        return HIT_MODE_OPEN_BASE + i;
                    }
                    return HIT_MODE_BASE + i;
                }
            }
        } else {
            for (Row row : this.rows) {
                float cx = cardX(row.index);
                float cy = cardY(row.index);
                if (x >= cx && x < cx + CARD_W && y >= cy && y < cy + CARD_H) {
                    return HIT_ROW_BASE + row.index;
                }
            }
        }
        return -1;
    }

    // ------------------------------------------------------------------ public render

    @Override
    public void renderBackground(DrawContext context, int mouseX, int mouseY, float deltaTicks) {
        // The dim layer and the panel texture are drawn in render().
    }

    @Override
    public void render(DrawContext context, int mouseX, int mouseY, float deltaTicks) {
        this.updateLayout();
        MinecraftClient client = MinecraftClient.getInstance();
        int guiScale = client != null && client.getWindow() != null ? Math.max(1, client.getWindow().getScaleFactor()) : 1;
        double pixelScale = Math.min(3.0, Math.max(0.5, (double) this.panelW * guiScale / (double) BASE_W));
        int wantW = Math.max(450, (int) Math.round(BASE_W * pixelScale));
        int wantH = Math.max(260, (int) Math.round(BASE_H * pixelScale));
        if (this.ensureTexture(wantW, wantH)) {
            this.dirty = true;
        }
        int hit = this.hit(mouseX, mouseY);
        if (hit != this.hoverId) {
            this.hoverId = hit;
            this.dirty = true;
        }
        if (this.dirty) {
            this.renderPanel();
            this.dirty = false;
        }
        // No full-screen tint: the compact ClickGUI floats above the normal game image.
        context.drawTexture(RenderPipelines.GUI_TEXTURED, PANEL_TEX, this.panelX, this.panelY, 0f, 0f,
                this.panelW, this.panelH, this.texW, this.texH, this.texW, this.texH, WHITE);
    }

    private void renderPanel() {
        Graphics2D g = this.canvas.createGraphics();
        g.setRenderingHint(RenderingHints.KEY_TEXT_ANTIALIASING, RenderingHints.VALUE_TEXT_ANTIALIAS_ON);
        g.setRenderingHint(RenderingHints.KEY_FRACTIONALMETRICS, RenderingHints.VALUE_FRACTIONALMETRICS_ON);
        g.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
        g.setRenderingHint(RenderingHints.KEY_RENDERING, RenderingHints.VALUE_RENDER_QUALITY);
        g.setRenderingHint(RenderingHints.KEY_STROKE_CONTROL, RenderingHints.VALUE_STROKE_PURE);
        g.scale((double) this.texW / (double) BASE_W, (double) this.texH / (double) BASE_H);
        java.awt.Composite oldComposite = g.getComposite();
        g.setComposite(java.awt.AlphaComposite.Clear);
        g.fillRect(0, 0, BASE_W, BASE_H);
        g.setComposite(oldComposite);
        this.paintUi(g);
        g.dispose();

        int[] pixels = ((DataBufferInt) this.canvas.getRaster().getDataBuffer()).getData();
        int w = this.texW;
        int h = this.texH;
        for (int y = 0; y < h; y++) {
            int row = y * w;
            for (int x = 0; x < w; x++) {
                this.nativeImage.setColorArgb(x, y, pixels[row + x]);
            }
        }
        this.texture.upload();
    }

    // ------------------------------------------------------------------ painting

    private static void box(Graphics2D g, float x, float y, float w, float h, float radius, int color) {
        g.setColor(new Color(color, true));
        if (radius <= 0f) {
            g.fill(new java.awt.geom.Rectangle2D.Float(x, y, w, h));
        } else {
            g.fill(new java.awt.geom.RoundRectangle2D.Float(x, y, w, h, radius * 2f, radius * 2f));
        }
    }

    private static void circle(Graphics2D g, float cx, float cy, float radius, int color) {
        g.setColor(new Color(color, true));
        g.fill(new java.awt.geom.Ellipse2D.Float(cx - radius, cy - radius, radius * 2f, radius * 2f));
    }

    private static void text(Graphics2D g, String text, float x, float baseline, float size, int weight, int color) {
        g.setFont(uiFont(text, weight, size));
        g.setColor(new Color(color, true));
        g.drawString(text, x, baseline);
    }

    private static float textWidth(Graphics2D g, String text, float size, int weight) {
        g.setFont(uiFont(text, weight, size));
        return g.getFontMetrics().stringWidth(text);
    }

    private static String trim(Graphics2D g, String text, float maxW, float size, int weight) {
        if (text == null) {
            return "";
        }
        g.setFont(uiFont(text, weight, size));
        if (g.getFontMetrics().stringWidth(text) <= maxW) {
            return text;
        }
        String ellipsis = "…";
        float ew = textWidth(g, ellipsis, size, weight);
        int end = text.length();
        while (end > 0) {
            end = text.offsetByCodePoints(end, -1);
            String candidate = text.substring(0, end).stripTrailing();
            if (textWidth(g, candidate, size, weight) + ew <= maxW) {
                return candidate + ellipsis;
            }
        }
        return ellipsis;
    }

    private static void textFit(Graphics2D g, String text, float x, float baseline, float maxW, float size, int weight, int color) {
        String value = text == null ? "" : text;
        float s = size;
        g.setFont(uiFont(value, weight, s));
        while (s > 9.5f && g.getFontMetrics().stringWidth(value) > maxW) {
            s -= 0.5f;
            g.setFont(uiFont(value, weight, s));
        }
        if (g.getFontMetrics().stringWidth(value) > maxW) {
            value = trim(g, value, maxW, s, weight);
        }
        g.setColor(new Color(color, true));
        g.drawString(value, x, baseline);
    }

    private static void toggle(Graphics2D g, float x, float y, boolean on, boolean hovered) {
        // Squared switch: shallow 5px corners instead of a pill, with a rounded-square knob.
        int track = on ? (hovered ? 0xFF86C9DF : ACCENT) : (hovered ? 0xFF3A3A48 : TRACK_OFF);
        box(g, x, y, 40f, 22f, 5f, track);
        box(g, x + (on ? 20f : 2f), y + 2f, 18f, 18f, 4.5f, on ? BG : KNOB_OFF);
    }

    private static void miniLock(Graphics2D g, float x, float y, int color) {
        g.setColor(new Color(color, true));
        g.setStroke(new java.awt.BasicStroke(1.6f));
        g.draw(new java.awt.geom.Arc2D.Float(x + 2.5f, y, 7.5f, 8f, 0f, 180f, java.awt.geom.Arc2D.OPEN));
        g.setStroke(new java.awt.BasicStroke(1f));
        g.fill(new java.awt.geom.RoundRectangle2D.Float(x, y + 4.2f, 12.5f, 8.3f, 3f, 3f));
    }

    private static void lockToggle(Graphics2D g, float x, float y, boolean hovered) {
        int tone = hovered ? ACCENT : 0xFF6D7088;
        box(g, x, y, 40f, 22f, 5f, 0xFF1B1B25);
        g.setColor(new Color(tone, true));
        g.setStroke(new java.awt.BasicStroke(2f));
        g.draw(new java.awt.geom.Arc2D.Float(x + 13.5f, y + 5f, 13f, 13f, 0f, 180f, java.awt.geom.Arc2D.OPEN));
        g.setStroke(new java.awt.BasicStroke(1f));
        g.fill(new java.awt.geom.RoundRectangle2D.Float(x + 11f, y + 11f, 18f, 7.5f, 3f, 3f));
    }

    private void paintUi(Graphics2D g) {
        WeatherConfig cfg = WeatherConfig.get();
        box(g, 0f, 0f, BASE_W, BASE_H, PANEL_RADIUS, BG);

        // Top bar: brand, selected mode, tabs, master switch, close.
        text(g, "AERIS", 26f, 44f, 23f, 2, TITLE);
        float brandW = textWidth(g, "AERIS", 23f, 2);
        float modeX = 26f + brandW + 14f;
        textFit(g, "› " + WeatherConfig.modeName(cfg.mode), modeX, 43f, 272f - modeX, 14f, 1, MUTED);
        box(g, 22f, 72f, 856f, 1f, 0f, LINE);

        this.updateTabLayout();
        for (int i = 0; i < TAB_COUNT; i++) {
            boolean active = this.activeTab == i;
            boolean hovered = this.hoverId == HIT_TAB_0 + i;
            int color = active ? WHITE : (hovered ? ACCENT : MUTED);
            text(g, this.tabLabels[i], this.tabX[i], TAB_BASELINE_Y, this.tabFontSize, 2, color);
            if (active) {
                box(g, this.tabX[i], 68.5f, this.tabW[i], 3f, 3f, ACCENT);
            }
        }
        toggle(g, 778f, 26f, cfg.enabled, this.hoverId == HIT_MASTER);
        text(g, "×", 852f, 46f, 28f, 2, this.hoverId == HIT_CLOSE ? ACCENT : TEXT);

        // Content.
        if (this.activeTab <= 1) {
            this.paintModeList(g, cfg);
        } else {
            this.paintSettings(g);
        }

        // Footer: hovering a locked row explains why it is unavailable in the current mode.
        box(g, 22f, 470f, 856f, 1f, 0f, CARDLINE);
        String hint = this.blockedHint(cfg);
        if (hint == null) {
            if (this.activeTab <= 1) {
                hint = tr("aeris.ui.hint.modes", "Клик по карточке — выбрать режим  ·  кнопка › — открыть настройки  ·  Esc — закрыть");
            } else if (this.activeTab == 2) {
                hint = tr("aeris.ui.hint.settings", "Тяните ползунок  ·  клик по тумблеру — вкл / выкл  ·  изменения сохраняются автоматически");
            } else if (this.activeTab == 3) {
                hint = tr("aeris.ui.hint.shaders", "Клик по тумблеру — включить шейдер  ·  сила и параметры — во вкладке «Эффекты»  ·  строки с замком заблокированы в этом режиме");
            } else {
                hint = tr("aeris.ui.hint.effects", "Тяните ползунок  ·  доп. шейдеры включаются во вкладке «Шейдеры»  ·  строки с замком заблокированы в этом режиме");
            }
        }
        textFit(g, hint, 26f, 501f, 690f, 16f, 1, MUTED);
        this.paintQuality(g, cfg, this.hoverId == HIT_QUALITY);
    }

    private String blockedHint(WeatherConfig cfg) {
        if (this.activeTab < 2 || this.hoverId < HIT_ROW_BASE || this.hoverId >= HIT_MODE_OPEN_BASE) {
            return null;
        }
        int index = this.hoverId - HIT_ROW_BASE;
        if (index < 0 || index >= this.rows.size()) {
            return null;
        }
        String reason = ModeRules.reasonKey(cfg, this.rows.get(index).key);
        if (reason == null) {
            return null;
        }
        if ("aeris.block.toggle_off".equals(reason)) {
            return tr(reason, blockedReason(reason));
        }
        return tr("aeris.ui.blocked_in", "Заблокировано в этом режиме") + ": " + tr(reason, blockedReason(reason));
    }

    /** Russian fallback if a language pack misses a reason key (normally never needed). */
    private static String blockedReason(String key) {
        return switch (key) {
            case "aeris.block.own_fog" -> "у этого режима свой туман или дымка — «Объёмный туман» работает только при «Выкл»";
            case "aeris.block.no_rays" -> "в этом режиме нет солнечных лучей";
            case "aeris.block.own_drops" -> "у дождя и грозы свои настройки капель на экране";
            case "aeris.block.heat_no_drops" -> "капли на экране несовместимы с палящим зноем";
            case "aeris.block.own_puddles" -> "у этого режима своя настройка луж";
            case "aeris.block.no_puddles" -> "лужи не подходят этому режиму (снег, мороз, выжженная земля или пустота)";
            case "aeris.block.own_fireflies" -> "у Лета уже есть свои светлячки";
            case "aeris.block.fireflies" -> "светлячки не подходят этому режиму (в дождь, снег, пекло и космос они не летают)";
            case "aeris.block.own_stars" -> "у этого режима уже есть свои звёзды";
            case "aeris.block.bright_sky" -> "небо этого режима слишком светлое или закрыто облаками";
            case "aeris.block.own_aurora" -> "у этого режима уже есть своё сияние";
            case "aeris.block.no_atmo" -> "в небе этого режима сиянию негде быть";
            case "aeris.block.own_nebula" -> "у этого режима уже есть своя туманность";
            case "aeris.block.own_grid" -> "у Синтвейва уже есть своя сетка";
            case "aeris.block.toggle_off" -> "эффект выключен — включите его во вкладке «Шейдеры»";
            default -> key;
        };
    }

    private void paintModeList(Graphics2D g, WeatherConfig cfg) {
        WeatherConfig.Mode[] modes = modesForTab(this.activeTab);
        for (int i = 0; i < modes.length; i++) {
            WeatherConfig.Mode mode = modes[i];
            float x = cardX(i);
            float y = cardY(i);
            boolean selected = cfg.mode == mode;
            boolean hoveredButton = this.hoverId == HIT_MODE_OPEN_BASE + i;
            boolean hovered = this.hoverId == HIT_MODE_BASE + i || hoveredButton;
            int fill = hovered ? CARD_HOVER : (selected ? CARD_ON : CARD_OFF);
            box(g, x, y, CARD_W, CARD_H, CARD_RADIUS, fill);
            ModeIcons.draw(g, mode.ordinal(), x + 20f, y + 14f, 20f, selected ? ACCENT : (hovered ? MUTED : DIM));
            int labelColor = selected ? TEXT : (hovered ? MUTED : DIM);
            textFit(g, WeatherConfig.modeName(mode), x + 50f, y + 31f, 262f, 17.5f, 2, labelColor);
            box(g, x + 320f, y + 8f, 34f, 32f, 9f, hoveredButton ? BOX_HOVER : 0xFF242430);
            float arrowW = textWidth(g, "›", 20f, 2);
            text(g, "›", x + 320f + 17f - arrowW / 2f, y + 31.5f, 20f, 2, hoveredButton ? ACCENT : MUTED);
            toggle(g, x + 362f, y + 13f, selected, hovered);
        }
    }

    private void paintSettings(Graphics2D g) {
        WeatherConfig cfg = WeatherConfig.get();
        for (Row row : this.rows) {
            float x = cardX(row.index);
            float y = cardY(row.index);
            boolean hovered = this.hoverId == HIT_ROW_BASE + row.index;
            boolean locked = ModeRules.blocked(cfg, row.key);
            boolean hot = hovered || this.dragging == row;
            if (row.toggle) {
                boolean on = !locked && row.getter.get() > 0.5;
                box(g, x, y, CARD_W, CARD_H, CARD_RADIUS, hot ? CARD_HOVER : (on ? CARD_ON : CARD_OFF));
                float labelX = x + 22f;
                if (locked) {
                    miniLock(g, x + 22f, y + 19.5f, hovered ? ACCENT : 0xFF6D7088);
                    labelX = x + 42f;
                }
                int labelColor = locked ? (hovered ? MUTED : 0xFF6E7086) : (on ? TEXT : DIM);
                textFit(g, row.label, labelX, y + 30f, locked ? 304f : 326f, 17.5f, 2, labelColor);
                if (locked) {
                    lockToggle(g, x + 362f, y + 13f, hovered);
                } else {
                    toggle(g, x + 362f, y + 13f, on, hot);
                }
            } else {
                box(g, x, y, CARD_W, CARD_H, CARD_RADIUS, hot ? CARD_HOVER : CARD_ON);
                float labelX = x + 22f;
                if (locked) {
                    miniLock(g, x + 22f, y + 9.5f, hovered ? ACCENT : 0xFF6D7088);
                    labelX = x + 42f;
                }
                textFit(g, row.label, labelX, y + 20f, locked ? 296f : 328f, 15.5f, 2, locked ? (hovered ? MUTED : DIM) : TEXT);
                if (locked) {
                    String dash = "—";
                    float vw = textWidth(g, dash, 14f, 2);
                    text(g, dash, x + 400f - vw, y + 20f, 14f, 2, DIM);
                    box(g, x + TRACK_X, y + 32f, TRACK_W, 4.5f, 2.25f, 0xFF23232D);
                } else {
                    double value = MathHelper.clamp(row.getter.get(), 0.0, 100.0);
                    String val = String.format(Locale.ROOT, "%.0f%%", value);
                    float vw = textWidth(g, val, 14f, 2);
                    text(g, val, x + 400f - vw, y + 20f, 14f, 2, ACCENT);
                    float tx = x + TRACK_X;
                    float ty = y + 32f;
                    float th = 4.5f;
                    box(g, tx, ty, TRACK_W, th, th / 2f, SLIDER_BG);
                    float t = (float) (value / 100.0);
                    float fillW = Math.max(th, TRACK_W * t);
                    box(g, tx, ty, fillW, th, th / 2f, ACCENT);
                    float cx = tx + TRACK_W * t;
                    float cy = ty + th / 2f;
                    circle(g, cx, cy, 5.6f, 0xFFD2D3E2);
                    circle(g, cx, cy, 2.2f, BG);
                }
            }
        }
    }

    private void paintQuality(Graphics2D g, WeatherConfig cfg, boolean hovered) {
        box(g, 728f, 481f, 150f, 28f, 14f, hovered ? BOX_HOVER : CARD_ON);
        String label = tr("aeris.ui.quality", "Качество") + ": " + WeatherConfig.qualityName(cfg.quality);
        float tw = textWidth(g, label, 13f, 2);
        float startX = 728f + (150f - Math.min(tw, 138f)) / 2f;
        textFit(g, label, startX, 500f, 138f, 13f, 2, hovered ? ACCENT : TEXT);
    }

    // ------------------------------------------------------------------ definitions

    private void rebuildRows() {
        this.rows.clear();
        this.dragging = null;
        if (this.activeTab < 2) {
            return;
        }
        WeatherConfig cfg = WeatherConfig.get();
        int page = this.activeTab == 2 ? 0 : (this.activeTab == 3 ? 1 : 2);
        List<Def> defs = this.buildDefs(cfg, page);
        for (int i = 0; i < defs.size(); i++) {
            Def def = defs.get(i);
            Row row;
            if (def instanceof ToggleDef t) {
                row = new Row(i, t.key, t.label, true, () -> t.getter.get() ? 1.0 : 0.0,
                        v -> t.setter.accept(v > 0.5));
            } else {
                SliderDef s = (SliderDef) def;
                row = new Row(i, s.key, s.label, false, () -> s.getter.get(), s.setter);
            }
            this.rows.add(row);
        }
    }

    private List<Def> buildDefs(WeatherConfig cfg, int tab) {
        List<Def> out = new ArrayList<>();
        if (tab == 1) {
            // Separate add-on shaders: each toggle works on top of any atmosphere.
            out.add(toggle("shader_bloom", "Свечение (Bloom)", () -> cfg.bloom, v -> cfg.bloom = v));
            out.add(toggle("shader_vignette", "Виньетка", () -> cfg.vignette, v -> cfg.vignette = v));
            out.add(toggle("shader_grade", "Цветокоррекция", () -> cfg.shaderGrade, v -> cfg.shaderGrade = v));
            out.add(toggle("shader_god_rays", "Лучи солнца (God Rays)", () -> cfg.shaderGodRays, v -> cfg.shaderGodRays = v));
            out.add(toggle("shader_fog", "Объёмный туман", () -> cfg.shaderFog, v -> cfg.shaderFog = v));
            out.add(toggle("shader_lens_drops", "Капли на экране (доп.)", () -> cfg.shaderLensDrops, v -> cfg.shaderLensDrops = v));
            out.add(toggle("shader_wet", "SSR-лужи и отражения", () -> cfg.shaderWet, v -> cfg.shaderWet = v));
            out.add(toggle("shader_fireflies", "Светлячки (оверлей)", () -> cfg.shaderFireflies, v -> cfg.shaderFireflies = v));
            out.add(toggle("shader_stars", "Звёздное небо", () -> cfg.shaderStars, v -> cfg.shaderStars = v));
            out.add(toggle("shader_aurora", "Северное сияние (доп.)", () -> cfg.shaderAurora, v -> cfg.shaderAurora = v));
            out.add(toggle("shader_nebula", "Туманность (доп.)", () -> cfg.shaderNebula, v -> cfg.shaderNebula = v));
            out.add(toggle("shader_grid", "Неоновая сетка", () -> cfg.shaderGrid, v -> cfg.shaderGrid = v));
            return out;
        }
        if (tab == 2) {
            out.add(slider("bloom_strength", "Сила свечения", () -> cfg.bloomStrength, v -> cfg.bloomStrength = v));
            out.add(slider("vignette_strength", "Сила виньетки", () -> cfg.vignetteStrength, v -> cfg.vignetteStrength = v));
            out.add(slider("cloud_coverage", "Облачность", () -> cfg.cloudCoverage, v -> cfg.cloudCoverage = v));
            out.add(slider("fog_density", "Плотность тумана", () -> cfg.fogDensity, v -> cfg.fogDensity = v));
            out.add(slider("god_rays", "Лучи солнца", () -> cfg.godRays, v -> cfg.godRays = v));
            out.add(slider("screen_drops", "Капли на экране", () -> cfg.screenDrops, v -> cfg.screenDrops = v));
            out.add(slider("wet_strength", "Сила SSR-луж", () -> cfg.wetStrength, v -> cfg.wetStrength = v));
            out.add(slider("stars_strength", "Яркость звёзд", () -> cfg.starsStrength, v -> cfg.starsStrength = v));
            out.add(slider("aurora_strength", "Яркость сияния", () -> cfg.auroraStrength, v -> cfg.auroraStrength = v));
            out.add(slider("nebula_strength", "Плотность туманности", () -> cfg.nebulaStrength, v -> cfg.nebulaStrength = v));
            out.add(slider("grid_strength", "Яркость сетки", () -> cfg.gridStrength, v -> cfg.gridStrength = v));
            out.add(slider("grade_saturation", "Насыщенность", () -> cfg.gradeSaturation, v -> cfg.gradeSaturation = v));
            out.add(slider("grade_warmth", "Теплота", () -> cfg.gradeWarmth, v -> cfg.gradeWarmth = v));
            out.add(slider("grade_contrast", "Контраст", () -> cfg.gradeContrast, v -> cfg.gradeContrast = v));
            return out;
        }
        switch (cfg.mode) {
            case OFF -> {
                out.add(toggle("wet_ground", "Мокрая земля", () -> cfg.wetGround, v -> cfg.wetGround = v));
                out.add(slider("puddles", "Лужи", () -> cfg.puddles, v -> cfg.puddles = v));
            }
            case RAIN -> {
                out.add(slider("rain_intensity", "Сила дождя", () -> cfg.rainIntensity, v -> cfg.rainIntensity = v));
                out.add(slider("rain_sound", "Звук дождя", () -> cfg.rainSound, v -> cfg.rainSound = v));
                out.add(slider("puddles", "Лужи", () -> cfg.puddles, v -> cfg.puddles = v));
                out.add(toggle("splashes", "Брызги", () -> cfg.splashes, v -> cfg.splashes = v));
                out.add(slider("splash_density", "Количество всплесков", () -> cfg.splashDensity, v -> cfg.splashDensity = v));
                out.add(slider("ring_visibility", "Видимость колец", () -> cfg.ringVisibility, v -> cfg.ringVisibility = v));
                out.add(toggle("wet_ground", "Мокрая земля", () -> cfg.wetGround, v -> cfg.wetGround = v));
                out.add(slider("wind", "Ветер", () -> cfg.wind, v -> cfg.wind = v));
                out.add(toggle("rain_lightning", "Молнии", () -> cfg.rainLightning, v -> cfg.rainLightning = v));
                out.add(toggle("rain_lens_drops", "Капли на экране", () -> cfg.rainLensDrops, v -> cfg.rainLensDrops = v));
                out.add(slider("rain_screen_drops", "Сила капель на экране", () -> cfg.rainScreenDrops, v -> cfg.rainScreenDrops = v));
            }
            case WINTER -> {
                out.add(slider("snow_density", "Плотность снега", () -> cfg.snowDensity, v -> cfg.snowDensity = v));
                out.add(slider("wind", "Ветер", () -> cfg.wind, v -> cfg.wind = v));
                out.add(toggle("snow_cover", "Снежный покров", () -> cfg.snowCover, v -> cfg.snowCover = v));
                out.add(slider("blizzard", "Метель", () -> cfg.blizzard, v -> cfg.blizzard = v));
            }
            case SUNRISE -> {
                out.add(slider("sunlight", "Солнечный свет", () -> cfg.sunlight, v -> cfg.sunlight = v));
                out.add(slider("sun_rays", "Лучи солнца", () -> cfg.sunRays, v -> cfg.sunRays = v));
                out.add(slider("sun_height", "Высота солнца", () -> cfg.sunHeight, v -> cfg.sunHeight = v));
                out.add(slider("dew", "Роса", () -> cfg.dew, v -> cfg.dew = v));
            }
            case DUST -> {
                out.add(slider("dust_density", "Плотность пыли", () -> cfg.dustDensity, v -> cfg.dustDensity = v));
                out.add(slider("dust_size", "Размер пыли", () -> cfg.dustSize, v -> cfg.dustSize = v));
                out.add(slider("dust_light", "Свечение пыли", () -> cfg.dustLight, v -> cfg.dustLight = v));
            }
            case SAKURA -> {
                out.add(slider("sakura_density", "Плотность лепестков", () -> cfg.sakuraDensity, v -> cfg.sakuraDensity = v));
                out.add(slider("sakura_size", "Размер лепестков", () -> cfg.sakuraSize, v -> cfg.sakuraSize = v));
                out.add(slider("sakura_ground_life", "Время на земле", () -> cfg.sakuraGroundLife, v -> cfg.sakuraGroundLife = v));
                out.add(slider("sakura_wind", "Ветер", () -> cfg.sakuraWind, v -> cfg.sakuraWind = v));
                out.add(slider("sakura_hue", "Оттенок", () -> cfg.sakuraHue, v -> cfg.sakuraHue = v));
                out.add(slider("sakura_saturation", "Насыщенность", () -> cfg.sakuraSaturation, v -> cfg.sakuraSaturation = v));
                out.add(slider("sakura_flutter", "Порхание", () -> cfg.sakuraFlutter, v -> cfg.sakuraFlutter = v));
                out.add(toggle("sakura_tint", "Розовый тинт", () -> cfg.sakuraTint, v -> cfg.sakuraTint = v));
                out.add(slider("sakura_tint_strength", "Сила тинта", () -> cfg.sakuraTintStrength, v -> cfg.sakuraTintStrength = v));
            }
            case ECLIPSE -> {
                out.add(slider("eclipse_darkness", "Темнота", () -> cfg.eclipseDarkness, v -> cfg.eclipseDarkness = v));
                out.add(slider("eclipse_corona", "Корона", () -> cfg.eclipseCorona, v -> cfg.eclipseCorona = v));
                out.add(slider("eclipse_stars", "Звёзды", () -> cfg.eclipseStars, v -> cfg.eclipseStars = v));
                out.add(slider("eclipse_dust", "Космическая пыль", () -> cfg.eclipseDust, v -> cfg.eclipseDust = v));
            }
            case METEOR -> {
                out.add(slider("meteor_rate", "Частота метеоров", () -> cfg.meteorRate, v -> cfg.meteorRate = v));
                out.add(slider("meteor_brightness", "Яркость", () -> cfg.meteorBrightness, v -> cfg.meteorBrightness = v));
                out.add(slider("meteor_trail", "Длина следа", () -> cfg.meteorTrail, v -> cfg.meteorTrail = v));
                out.add(slider("meteor_stars", "Звёзды", () -> cfg.meteorStars, v -> cfg.meteorStars = v));
                out.add(slider("meteor_debris", "Обломки", () -> cfg.meteorDebris, v -> cfg.meteorDebris = v));
                out.add(slider("meteor_size", "Размер метеоров", () -> cfg.meteorSize, v -> cfg.meteorSize = v));
                out.add(slider("meteor_variation", "Разброс размеров", () -> cfg.meteorVariation, v -> cfg.meteorVariation = v));
                out.add(slider("meteor_proximity", "Близость", () -> cfg.meteorProximity, v -> cfg.meteorProximity = v));
                out.add(slider("meteor_fog", "Туман", () -> cfg.meteorFog, v -> cfg.meteorFog = v));
                out.add(slider("meteor_fog_distance", "Дальность тумана", () -> cfg.meteorFogDistance, v -> cfg.meteorFogDistance = v));
                out.add(slider("meteor_sky_glow", "Свечение неба", () -> cfg.meteorSkyGlow, v -> cfg.meteorSkyGlow = v));
                out.add(slider("meteor_nebula", "Туманность", () -> cfg.meteorNebula, v -> cfg.meteorNebula = v));
            }
            case BLOOD_MOON -> {
                out.add(slider("blood_moon_size", "Размер луны", () -> cfg.bloodMoonSize, v -> cfg.bloodMoonSize = v));
                out.add(slider("blood_moon_glow", "Свечение луны", () -> cfg.bloodMoonGlow, v -> cfg.bloodMoonGlow = v));
                out.add(slider("blood_sky", "Красное небо", () -> cfg.bloodSky, v -> cfg.bloodSky = v));
                out.add(slider("blood_clouds", "Облака", () -> cfg.bloodClouds, v -> cfg.bloodClouds = v));
                out.add(slider("blood_mist", "Красный туман", () -> cfg.bloodMist, v -> cfg.bloodMist = v));
                out.add(slider("blood_ground", "Земля в красном", () -> cfg.bloodGround, v -> cfg.bloodGround = v));
                out.add(slider("blood_embers", "Угли", () -> cfg.bloodEmbers, v -> cfg.bloodEmbers = v));
                out.add(slider("blood_height", "Высота луны", () -> cfg.bloodHeight, v -> cfg.bloodHeight = v));
            }
            case AURORA -> {
                out.add(slider("aurora_intensity", "Яркость сияния", () -> cfg.auroraIntensity, v -> cfg.auroraIntensity = v));
                out.add(slider("aurora_coverage", "Покрытие", () -> cfg.auroraCoverage, v -> cfg.auroraCoverage = v));
                out.add(slider("aurora_speed", "Скорость", () -> cfg.auroraSpeed, v -> cfg.auroraSpeed = v));
                out.add(slider("aurora_hue", "Оттенок", () -> cfg.auroraHue, v -> cfg.auroraHue = v));
                out.add(slider("aurora_waves", "Волны", () -> cfg.auroraWaves, v -> cfg.auroraWaves = v));
                out.add(slider("aurora_stars", "Звёзды", () -> cfg.auroraStars, v -> cfg.auroraStars = v));
                out.add(slider("aurora_horizon", "Свечение горизонта", () -> cfg.auroraHorizon, v -> cfg.auroraHorizon = v));
                out.add(slider("aurora_ground", "Оттенок на земле", () -> cfg.auroraGround, v -> cfg.auroraGround = v));
            }
            case NEBULA -> {
                out.add(slider("nebula_density", "Плотность туманности", () -> cfg.nebulaDensity, v -> cfg.nebulaDensity = v));
                out.add(slider("nebula_hue", "Оттенок", () -> cfg.nebulaHue, v -> cfg.nebulaHue = v));
                out.add(slider("nebula_speed", "Скорость", () -> cfg.nebulaSpeed, v -> cfg.nebulaSpeed = v));
                out.add(slider("nebula_stars", "Яркость звёзд", () -> cfg.nebulaStars, v -> cfg.nebulaStars = v));
                out.add(slider("nebula_comets", "Кометы", () -> cfg.nebulaComets, v -> cfg.nebulaComets = v));
                out.add(slider("nebula_glow", "Свечение ядра", () -> cfg.nebulaGlow, v -> cfg.nebulaGlow = v));
                out.add(slider("nebula_dust", "Космическая пыль", () -> cfg.nebulaDust, v -> cfg.nebulaDust = v));
                out.add(slider("nebula_contrast", "Контраст", () -> cfg.nebulaContrast, v -> cfg.nebulaContrast = v));
            }
            case GALAXY -> {
                out.add(slider("galaxy_band", "Яркость Млечного пути", () -> cfg.galaxyBand, v -> cfg.galaxyBand = v));
                out.add(slider("galaxy_hue", "Оттенок", () -> cfg.galaxyHue, v -> cfg.galaxyHue = v));
                out.add(slider("galaxy_rotation", "Наклон", () -> cfg.galaxyRotation, v -> cfg.galaxyRotation = v));
                out.add(slider("galaxy_stars", "Плотность звёзд", () -> cfg.galaxyStars, v -> cfg.galaxyStars = v));
                out.add(slider("galaxy_planet", "Планета с кольцами", () -> cfg.galaxyPlanet, v -> cfg.galaxyPlanet = v));
                out.add(slider("galaxy_comets", "Кометы", () -> cfg.galaxyComets, v -> cfg.galaxyComets = v));
                out.add(slider("galaxy_nebula", "Туманность", () -> cfg.galaxyNebula, v -> cfg.galaxyNebula = v));
                out.add(slider("galaxy_brightness", "Яркость и пыль", () -> cfg.galaxyBrightness, v -> cfg.galaxyBrightness = v));
            }
            case BLACK_HOLE -> {
                out.add(slider("black_hole_size", "Размер дыры", () -> cfg.blackHoleSize, v -> cfg.blackHoleSize = v));
                out.add(slider("black_hole_disk", "Яркость диска", () -> cfg.blackHoleDisk, v -> cfg.blackHoleDisk = v));
                out.add(slider("black_hole_lensing", "Линзирование", () -> cfg.blackHoleLensing, v -> cfg.blackHoleLensing = v));
                out.add(slider("black_hole_jet", "Джеты", () -> cfg.blackHoleJet, v -> cfg.blackHoleJet = v));
                out.add(slider("black_hole_stars", "Звёзды", () -> cfg.blackHoleStars, v -> cfg.blackHoleStars = v));
                out.add(slider("black_hole_hue", "Оттенок диска", () -> cfg.blackHoleHue, v -> cfg.blackHoleHue = v));
                out.add(slider("black_hole_spin", "Скорость вращения", () -> cfg.blackHoleSpin, v -> cfg.blackHoleSpin = v));
                out.add(slider("black_hole_dust", "Космическая пыль", () -> cfg.blackHoleDust, v -> cfg.blackHoleDust = v));
            }
            case STORM -> {
                out.add(slider("storm_clouds", "Плотность облаков", () -> cfg.stormClouds, v -> cfg.stormClouds = v));
                out.add(slider("storm_rain", "Сила ливня", () -> cfg.stormRain, v -> cfg.stormRain = v));
                out.add(slider("storm_wind", "Ветер", () -> cfg.stormWind, v -> cfg.stormWind = v));
                out.add(slider("storm_lightning", "Частота молний", () -> cfg.stormLightning, v -> cfg.stormLightning = v));
                out.add(toggle("storm_lens_drops", "Капли на экране", () -> cfg.stormLensDrops, v -> cfg.stormLensDrops = v));
                out.add(slider("storm_screen_drops", "Сила капель на экране", () -> cfg.stormScreenDrops, v -> cfg.stormScreenDrops = v));
                out.add(slider("storm_fog", "Туман грозы", () -> cfg.stormFog, v -> cfg.stormFog = v));
                out.add(slider("storm_tint", "Холодный оттенок", () -> cfg.stormTint, v -> cfg.stormTint = v));
                out.add(slider("storm_darkness", "Мрачность", () -> cfg.stormDarkness, v -> cfg.stormDarkness = v));
            }
            case INFERNO -> {
                out.add(slider("inferno_ash", "Пепел", () -> cfg.infernoAsh, v -> cfg.infernoAsh = v));
                out.add(slider("inferno_embers", "Угли и искры", () -> cfg.infernoEmbers, v -> cfg.infernoEmbers = v));
                out.add(slider("inferno_smoke", "Дым в небе", () -> cfg.infernoSmoke, v -> cfg.infernoSmoke = v));
                out.add(slider("inferno_glow", "Зарево", () -> cfg.infernoGlow, v -> cfg.infernoGlow = v));
                out.add(slider("inferno_lava", "Раскалённые трещины", () -> cfg.infernoLava, v -> cfg.infernoLava = v));
                out.add(slider("inferno_heat", "Жаркое марево", () -> cfg.infernoHeat, v -> cfg.infernoHeat = v));
                out.add(slider("inferno_wind", "Ветер", () -> cfg.infernoWind, v -> cfg.infernoWind = v));
                out.add(slider("inferno_fog", "Дымный туман", () -> cfg.infernoFog, v -> cfg.infernoFog = v));
            }
            case SUMMER -> {
                out.add(slider("summer_clouds", "Облака", () -> cfg.summerClouds, v -> cfg.summerClouds = v));
                out.add(slider("summer_sun", "Яркость солнца", () -> cfg.summerSun, v -> cfg.summerSun = v));
                out.add(slider("summer_rays", "Лучи солнца", () -> cfg.summerRays, v -> cfg.summerRays = v));
                out.add(slider("summer_pollen", "Пыльца", () -> cfg.summerPollen, v -> cfg.summerPollen = v));
                out.add(slider("summer_fireflies", "Светлячки", () -> cfg.summerFireflies, v -> cfg.summerFireflies = v));
                out.add(slider("summer_rainbow", "Радуга", () -> cfg.summerRainbow, v -> cfg.summerRainbow = v));
                out.add(slider("summer_wind", "Ветер", () -> cfg.summerWind, v -> cfg.summerWind = v));
                out.add(slider("summer_warmth", "Тёплый оттенок", () -> cfg.summerWarmth, v -> cfg.summerWarmth = v));
            }
            case FROST -> {
                out.add(slider("frost_halo", "Солнечное гало", () -> cfg.frostHalo, v -> cfg.frostHalo = v));
                out.add(slider("frost_crystals", "Кристаллы в небе", () -> cfg.frostCrystals, v -> cfg.frostCrystals = v));
                out.add(slider("frost_sparkle", "Блеск кристаллов", () -> cfg.frostSparkle, v -> cfg.frostSparkle = v));
                out.add(slider("frost_haze", "Ледяная дымка", () -> cfg.frostHaze, v -> cfg.frostHaze = v));
                out.add(slider("frost_sun", "Яркость солнца", () -> cfg.frostSun, v -> cfg.frostSun = v));
                out.add(slider("frost_hue", "Оттенок неба", () -> cfg.frostHue, v -> cfg.frostHue = v));
                out.add(slider("frost_clouds", "Облака", () -> cfg.frostClouds, v -> cfg.frostClouds = v));
                out.add(slider("frost_ground", "Мороз на земле", () -> cfg.frostGround, v -> cfg.frostGround = v));
                out.add(slider("frost_dust", "Алмазная пыль", () -> cfg.frostDust, v -> cfg.frostDust = v));
                out.add(slider("frost_aurora", "Ледяное сияние", () -> cfg.frostAurora, v -> cfg.frostAurora = v));
            }
            case SOLAR -> {
                out.add(slider("solar_size", "Размер солнца", () -> cfg.solarSize, v -> cfg.solarSize = v));
                out.add(slider("solar_flares", "Протуберанцы", () -> cfg.solarFlares, v -> cfg.solarFlares = v));
                out.add(slider("solar_corona", "Корона", () -> cfg.solarCorona, v -> cfg.solarCorona = v));
                out.add(slider("solar_clouds", "Золотые облака", () -> cfg.solarClouds, v -> cfg.solarClouds = v));
                out.add(slider("solar_heat", "Жаркое марево", () -> cfg.solarHeat, v -> cfg.solarHeat = v));
                out.add(slider("solar_rays", "Лучи", () -> cfg.solarRays, v -> cfg.solarRays = v));
                out.add(slider("solar_gold", "Золотой свет", () -> cfg.solarGold, v -> cfg.solarGold = v));
                out.add(slider("solar_dust", "Солнечные искры", () -> cfg.solarDust, v -> cfg.solarDust = v));
                out.add(slider("solar_loops", "Петли короны", () -> cfg.solarLoops, v -> cfg.solarLoops = v));
                out.add(slider("solar_sky", "Яркость неба", () -> cfg.solarSky, v -> cfg.solarSky = v));
            }
            case SYNTHWAVE -> {
                out.add(slider("synth_sun_size", "Размер солнца", () -> cfg.synthSunSize, v -> cfg.synthSunSize = v));
                out.add(slider("synth_stripes", "Полосы солнца", () -> cfg.synthStripes, v -> cfg.synthStripes = v));
                out.add(slider("synth_glow", "Свечение солнца", () -> cfg.synthGlow, v -> cfg.synthGlow = v));
                out.add(slider("synth_stars", "Звёзды", () -> cfg.synthStars, v -> cfg.synthStars = v));
                out.add(slider("synth_horizon", "Неон горизонта", () -> cfg.synthHorizon, v -> cfg.synthHorizon = v));
                out.add(slider("synth_grid", "Сетка", () -> cfg.synthGrid, v -> cfg.synthGrid = v));
                out.add(slider("synth_speed", "Скорость", () -> cfg.synthSpeed, v -> cfg.synthSpeed = v));
                out.add(slider("synth_tint", "Неоновый мир", () -> cfg.synthTint, v -> cfg.synthTint = v));
                out.add(slider("synth_dust", "Неоновая пыль", () -> cfg.synthDust, v -> cfg.synthDust = v));
                out.add(slider("synth_waves", "Неоновые волны", () -> cfg.synthWaves, v -> cfg.synthWaves = v));
            }
            case VOID -> {
                out.add(slider("void_ring", "Кольцо бездны", () -> cfg.voidRing, v -> cfg.voidRing = v));
                out.add(slider("void_hue", "Оттенок", () -> cfg.voidHue, v -> cfg.voidHue = v));
                out.add(slider("void_depth", "Размер пустоты", () -> cfg.voidDepth, v -> cfg.voidDepth = v));
                out.add(slider("void_runes", "Руны", () -> cfg.voidRunes, v -> cfg.voidRunes = v));
                out.add(slider("void_stars", "Звёзды", () -> cfg.voidStars, v -> cfg.voidStars = v));
                out.add(slider("void_fog", "Туман пустоты", () -> cfg.voidFog, v -> cfg.voidFog = v));
                out.add(slider("void_ground", "Тьма на земле", () -> cfg.voidGround, v -> cfg.voidGround = v));
                out.add(slider("void_pulse", "Пульсация", () -> cfg.voidPulse, v -> cfg.voidPulse = v));
                out.add(slider("void_orbs", "Сферы", () -> cfg.voidOrbs, v -> cfg.voidOrbs = v));
                out.add(slider("void_spokes", "Лучи-спицы", () -> cfg.voidSpokes, v -> cfg.voidSpokes = v));
            }
            case PLANET -> {
                out.add(slider("planet_size", "Размер планеты", () -> cfg.planetSize, v -> cfg.planetSize = v));
                out.add(slider("planet_bands", "Полосы", () -> cfg.planetBands, v -> cfg.planetBands = v));
                out.add(slider("planet_rings", "Кольца", () -> cfg.planetRings, v -> cfg.planetRings = v));
                out.add(slider("planet_hue", "Оттенок планеты", () -> cfg.planetHue, v -> cfg.planetHue = v));
                out.add(slider("planet_moons", "Луны", () -> cfg.planetMoons, v -> cfg.planetMoons = v));
                out.add(slider("planet_stars", "Звёзды", () -> cfg.planetStars, v -> cfg.planetStars = v));
                out.add(slider("planet_nebula", "Туманность", () -> cfg.planetNebula, v -> cfg.planetNebula = v));
                out.add(slider("planet_tilt", "Наклон", () -> cfg.planetTilt, v -> cfg.planetTilt = v));
                out.add(slider("planet_dust", "Инопланетная пыль", () -> cfg.planetDust, v -> cfg.planetDust = v));
                out.add(slider("planet_atmo", "Атмосфера", () -> cfg.planetAtmo, v -> cfg.planetAtmo = v));
            }
        }
        // Global night fill light: dims/lifts only dark terrain at night; 0 = off.
        out.add(slider("night_light", "Ночная подсветка", () -> cfg.nightLight, v -> cfg.nightLight = v));
        return out;
    }

    private ToggleDef toggle(String key, String fallback, Supplier<Boolean> get, Consumer<Boolean> set) {
        return new ToggleDef(key, tr("aeris.opt." + key, fallback), get, v -> {
            set.accept(v);
            WeatherConfig.save();
        });
    }

    private SliderDef slider(String key, String fallback, Supplier<Integer> get, Consumer<Integer> set) {
        return new SliderDef(key, tr("aeris.opt." + key, fallback),
                () -> (double) MathHelper.clamp(get.get(), 0, 100),
                v -> set.accept((int) Math.round(MathHelper.clamp(v, 0.0, 100.0))));
    }

    private static String tr(String key, String fallback) {
        return WeatherConfig.tr(key, fallback);
    }

    // ------------------------------------------------------------------ input

    private void switchTab(int tab) {
        int next = MathHelper.clamp(tab, 0, TAB_COUNT - 1);
        if (next != this.activeTab) {
            this.activeTab = next;
            WeatherConfig.get().guiTab = next;
            this.dragging = null;
            this.rebuildRows();
            this.dirty = true;
        }
    }

    private void selectMode(WeatherConfig cfg, WeatherConfig.Mode mode) {
        if (cfg.mode != mode) {
            cfg.mode = mode;
            WeatherConfig.save();
        }
        this.dirty = true;
    }

    @Override
    public boolean mouseClicked(Click click, boolean doubled) {
        if (click.button() == 0) {
            int id = this.hit(click.x(), click.y());
            if (id < 0) {
                return super.mouseClicked(click, doubled);
            }
            WeatherConfig cfg = WeatherConfig.get();
            if (id == HIT_MASTER) {
                cfg.enabled = !cfg.enabled;
                WeatherConfig.save();
                this.clickSound();
                this.dirty = true;
                return true;
            }
            if (id == HIT_CLOSE) {
                this.clickSound();
                this.close();
                return true;
            }
            if (id == HIT_QUALITY) {
                cfg.quality = cfg.quality.next();
                WeatherConfig.save();
                this.clickSound();
                this.dirty = true;
                return true;
            }
            if (id >= HIT_TAB_0 && id < HIT_TAB_0 + TAB_COUNT) {
                this.switchTab(id - HIT_TAB_0);
                this.clickSound();
                return true;
            }
            if (id >= HIT_MODE_OPEN_BASE && id < HIT_MODE_OPEN_BASE + 32) {
                int index = id - HIT_MODE_OPEN_BASE;
                WeatherConfig.Mode[] modes = modesForTab(this.activeTab);
                if (index >= 0 && index < modes.length) {
                    this.selectMode(cfg, modes[index]);
                    this.activeTab = 2;
                    cfg.guiTab = 2;
                    this.rebuildRows();
                    this.dirty = true;
                    this.clickSound();
                    return true;
                }
            }
            if (id >= HIT_MODE_BASE && id < HIT_MODE_BASE + 32) {
                int index = id - HIT_MODE_BASE;
                WeatherConfig.Mode[] modes = modesForTab(this.activeTab);
                if (index >= 0 && index < modes.length) {
                    // A card click (or its toggle) only selects the atmosphere; the › button opens settings.
                    this.selectMode(cfg, modes[index]);
                    this.clickSound();
                    return true;
                }
            }
            if (id >= HIT_ROW_BASE && id < HIT_MODE_OPEN_BASE) {
                int index = id - HIT_ROW_BASE;
                if (index >= 0 && index < this.rows.size()) {
                    Row row = this.rows.get(index);
                    if (ModeRules.blocked(cfg, row.key)) {
                        // Locked in this mode: consume the click, keep the stored value for other modes.
                        this.dirty = true;
                        return true;
                    }
                    this.clickSound();
                    if (row.toggle) {
                        row.setter.accept(row.getter.get() > 0.5 ? 0.0 : 1.0);
                        WeatherConfig.save();
                    } else {
                        this.dragging = row;
                        this.setSliderFromX(row, toBaseX(click.x()));
                    }
                    this.dirty = true;
                    return true;
                }
            }
        }
        return super.mouseClicked(click, doubled);
    }

    private void setSliderFromX(Row row, float baseX) {
        float x1 = cardX(row.index) + TRACK_X;
        double t = (baseX - (double) x1) / (double) TRACK_W;
        t = MathHelper.clamp(t, 0.0, 1.0);
        row.setter.accept(t * 100.0);
        this.dirty = true;
    }

    @Override
    public boolean mouseDragged(Click click, double offsetX, double offsetY) {
        if (this.dragging != null && click.button() == 0) {
            this.setSliderFromX(this.dragging, toBaseX(click.x()));
            return true;
        }
        return super.mouseDragged(click, offsetX, offsetY);
    }

    @Override
    public boolean mouseReleased(Click click) {
        if (this.dragging != null && click.button() == 0) {
            this.dragging = null;
            WeatherConfig.save();
            this.dirty = true;
            this.clickSound();
            return true;
        }
        return super.mouseReleased(click);
    }

    @Override
    public boolean mouseScrolled(double mouseX, double mouseY, double horizontalAmount, double verticalAmount) {
        if (this.dragging == null && verticalAmount != 0.0) {
            int dir = verticalAmount > 0.0 ? -1 : 1;
            int before = this.activeTab;
            this.switchTab(this.activeTab + dir);
            if (this.activeTab != before) {
                this.clickSound();
                return true;
            }
        }
        return super.mouseScrolled(mouseX, mouseY, horizontalAmount, verticalAmount);
    }

    @Override
    public void close() {
        WeatherConfig cfg = WeatherConfig.get();
        cfg.guiTab = this.activeTab;
        WeatherConfig.save();
        if (this.client != null) {
            this.client.setScreen(this.parent);
        }
    }

    private void clickSound() {
        try {
            ClickSound.play();
        } catch (Throwable ignored) {
        }
    }

    // ------------------------------------------------------------------ records

    private interface Def {
    }

    private record ToggleDef(String key, String label, Supplier<Boolean> getter, Consumer<Boolean> setter) implements Def {
    }

    private record SliderDef(String key, String label, Supplier<Double> getter, Consumer<Double> setter) implements Def {
    }

    private static final class Row {
        final int index;
        final String key;
        final String label;
        final boolean toggle;
        final Supplier<Double> getter;
        final Consumer<Double> setter;

        Row(int index, String key, String label, boolean toggle, Supplier<Double> getter, Consumer<Double> setter) {
            this.index = index;
            this.key = key;
            this.label = label;
            this.toggle = toggle;
            this.getter = getter;
            this.setter = setter;
        }
    }

    private static final class LinearTexture extends NativeImageBackedTexture {
        LinearTexture(String name, NativeImage image) {
            super(() -> name, image);
            RenderCompat.applyLinearFilter(this);
        }
    }

    private static final class ClickSound {
        static void play() {
            var client = MinecraftClient.getInstance();
            if (client == null || client.getSoundManager() == null) {
                return;
            }
            try {
                Object sound = SoundEvents.UI_BUTTON_CLICK;
                Object instance = null;
                for (String name : new String[]{"ui", "master"}) {
                    for (java.lang.reflect.Method method : PositionedSoundInstance.class.getMethods()) {
                        if (!method.getName().equals(name) || method.getParameterCount() != 2) {
                            continue;
                        }
                        Class<?> first = method.getParameterTypes()[0];
                        if (!first.isInstance(sound)) {
                            continue;
                        }
                        if (name.equals("ui") || first.getName().contains("RegistryEntry")) {
                            try {
                                instance = method.invoke(null, sound, 1.0f);
                            } catch (Throwable ignored) {
                            }
                            if (instance != null) {
                                break;
                            }
                        }
                    }
                    if (instance != null) {
                        break;
                    }
                }
                if (instance != null) {
                    client.getSoundManager().play((net.minecraft.client.sound.SoundInstance) instance);
                }
            } catch (Throwable ignored) {
            }
        }
    }
}
