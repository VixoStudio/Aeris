package ru.vixo.aeris.ui;

import java.awt.AlphaComposite;
import java.awt.BasicStroke;
import java.awt.Color;
import java.awt.Graphics2D;
import java.awt.Shape;
import java.awt.geom.Arc2D;
import java.awt.geom.Ellipse2D;
import java.awt.geom.Line2D;
import java.awt.geom.Path2D;
import java.awt.geom.RoundRectangle2D;

/** Hand-built vector glyphs for the sixteen Aeris modes. Drawn on a 64x64 design grid. */
public final class ModeIcons {
    private ModeIcons() {
    }

    public static void draw(Graphics2D parent, int index, float x, float y, float size, int color) {
        Graphics2D g = (Graphics2D) parent.create();
        g.translate(x, y);
        g.scale(size / 64.0, size / 64.0);
        g.setColor(new Color(color, true));
        drawVector(g, index);
        g.dispose();
    }

    private static void stroke(Graphics2D g, double width) {
        g.setStroke(new BasicStroke((float) width, BasicStroke.CAP_ROUND, BasicStroke.JOIN_ROUND));
    }

    private static void clearCircle(Graphics2D g, double cx, double cy, double r) {
        Shape old = g.getClip();
        g.setComposite(AlphaComposite.Clear);
        g.fill(new Ellipse2D.Double(cx - r, cy - r, r * 2, r * 2));
        g.setComposite(AlphaComposite.SrcOver);
        g.setClip(old);
    }

    private static void clearShape(Graphics2D g, Shape shape) {
        Shape old = g.getClip();
        g.setComposite(AlphaComposite.Clear);
        g.fill(shape);
        g.setComposite(AlphaComposite.SrcOver);
        g.setClip(old);
    }

    private static void cloud(Graphics2D g, double y) {
        Path2D p = new Path2D.Double();
        p.append(new Ellipse2D.Double(16, y - 7, 16, 16), false);
        p.append(new Ellipse2D.Double(24, y - 12, 20, 20), false);
        p.append(new Ellipse2D.Double(38, y - 6, 14, 14), false);
        p.append(new RoundRectangle2D.Double(15, y, 38, 14, 12, 12), false);
        stroke(g, 3.4);
        g.draw(p);
    }

    private static void drawVector(Graphics2D g, int idx) {
        g.setColor(Color.WHITE);
        switch (idx) {
            case 0 -> { // power
                stroke(g, 4.4);
                g.draw(new Arc2D.Double(14, 16, 36, 36, 122, 296, Arc2D.OPEN));
                g.draw(new Line2D.Double(32, 8, 32, 30));
            }
            case 1 -> { // rain
                cloud(g, 27);
                stroke(g, 4.2);
                g.draw(new Line2D.Double(23, 46, 20, 54));
                g.draw(new Line2D.Double(33, 46, 30, 56));
                g.draw(new Line2D.Double(43, 46, 40, 53));
            }
            case 2 -> { // snowflake
                stroke(g, 4.0);
                for (int i = 0; i < 3; i++) {
                    double a = Math.PI * i / 3.0;
                    double dx = Math.cos(a) * 23.0;
                    double dy = Math.sin(a) * 23.0;
                    g.draw(new Line2D.Double(32 - dx, 32 - dy, 32 + dx, 32 + dy));
                    for (int sgn = -1; sgn <= 1; sgn += 2) {
                        double px = 32 + dx * 0.66 * sgn;
                        double py = 32 + dy * 0.66 * sgn;
                        double outward = sgn < 0 ? a + Math.PI : a;
                        for (int b = -1; b <= 1; b += 2) {
                            double ba = outward + b * Math.PI / 3.0;
                            g.draw(new Line2D.Double(px, py, px + Math.cos(ba) * 8.5, py + Math.sin(ba) * 8.5));
                        }
                    }
                }
                g.fill(new Ellipse2D.Double(29, 29, 6, 6));
            }
            case 3 -> { // sunrise
                stroke(g, 4.2);
                g.draw(new Arc2D.Double(17, 25, 30, 30, 0, 180, Arc2D.OPEN));
                g.draw(new Line2D.Double(8, 46, 56, 46));
                g.draw(new Line2D.Double(12, 54, 52, 54));
                double[] angles = {35, 90, 145};
                for (double deg : angles) {
                    double a = Math.toRadians(deg);
                    g.draw(new Line2D.Double(32 + Math.cos(a) * 19, 40 - Math.sin(a) * 19,
                            32 + Math.cos(a) * 26, 40 - Math.sin(a) * 26));
                }
            }
            case 4 -> { // dust / wind
                stroke(g, 4.2);
                Path2D p1 = new Path2D.Double();
                p1.moveTo(8, 23);
                p1.curveTo(22, 17, 36, 29, 48, 23);
                p1.curveTo(55, 19, 55, 12, 48, 12);
                g.draw(p1);
                Path2D p2 = new Path2D.Double();
                p2.moveTo(14, 35);
                p2.curveTo(28, 30, 42, 41, 56, 34);
                g.draw(p2);
                Path2D p3 = new Path2D.Double();
                p3.moveTo(8, 47);
                p3.curveTo(18, 43, 28, 52, 39, 47);
                p3.curveTo(45, 44, 44, 37, 38, 38);
                g.draw(p3);
                g.fill(new Ellipse2D.Double(46, 44, 4, 4));
                g.fill(new Ellipse2D.Double(14, 11, 3, 3));
            }
            case 5 -> { // sakura
                for (int i = 0; i < 5; i++) {
                    Graphics2D pg = (Graphics2D) g.create();
                    pg.rotate(i * Math.PI * 2.0 / 5.0, 32, 32);
                    pg.fill(new Ellipse2D.Double(26.5, 7, 11, 19));
                    pg.dispose();
                }
                clearCircle(g, 32, 32, 4.2);
                g.setColor(new Color(255, 255, 255, 255));
                g.fill(new Ellipse2D.Double(29.6, 29.6, 4.8, 4.8));
            }
            case 6 -> { // eclipse
                stroke(g, 3.6);
                g.draw(new Ellipse2D.Double(17, 17, 30, 30));
                g.fill(new Ellipse2D.Double(22, 22, 20, 20));
                g.setColor(new Color(255, 255, 255, 190));
                stroke(g, 3.0);
                double[] ang = {0, 45, 90, 135, 180, 225, 270, 315};
                for (double deg : ang) {
                    double a = Math.toRadians(deg);
                    g.draw(new Line2D.Double(32 + Math.cos(a) * 19, 32 + Math.sin(a) * 19,
                            32 + Math.cos(a) * 25, 32 + Math.sin(a) * 25));
                }
            }
            case 7 -> { // meteor
                g.fill(starPath(42, 23, 12.5, 5.2, 5));
                stroke(g, 4.4);
                g.draw(new Line2D.Double(36, 30, 16, 50));
                g.setColor(new Color(255, 255, 255, 190));
                g.draw(new Line2D.Double(45, 34, 35, 44));
                g.setColor(new Color(255, 255, 255, 130));
                g.draw(new Line2D.Double(24, 18, 9, 33));
            }
            case 8 -> { // blood moon: crescent, halo and sparks
                g.setColor(new Color(255, 255, 255, 140));
                stroke(g, 2.6);
                g.draw(new Ellipse2D.Double(9, 9, 46, 46));
                g.setColor(Color.WHITE);
                g.fill(new Ellipse2D.Double(17, 16, 32, 32));
                clearCircle(g, 39, 27, 14.0);
                g.setColor(Color.WHITE);
                g.fill(new Ellipse2D.Double(47, 13, 3.6, 3.6));
                g.fill(new Ellipse2D.Double(51, 25, 2.6, 2.6));
                g.fill(new Ellipse2D.Double(43, 50, 2.8, 2.8));
            }
            case 9 -> { // aurora
                for (int i = 0; i < 3; i++) {
                    g.setColor(new Color(255, 255, 255, 220 - i * 45));
                    stroke(g, 4.6 - i * 0.7);
                    Path2D p = new Path2D.Double();
                    double x0 = 16 + i * 11;
                    p.moveTo(x0, 52);
                    p.curveTo(x0 - 8, 38, x0 + 10, 28, x0 + 3, 10 + i * 2);
                    g.draw(p);
                }
                g.setColor(Color.WHITE);
                g.fill(new Ellipse2D.Double(46, 14, 3.2, 3.2));
                g.fill(new Ellipse2D.Double(12, 12, 2.6, 2.6));
                g.fill(new Ellipse2D.Double(50, 30, 2.4, 2.4));
            }
            case 10 -> { // nebula
                g.setColor(new Color(255, 255, 255, 210));
                g.fill(new Ellipse2D.Double(14, 20, 28, 22));
                g.setColor(new Color(255, 255, 255, 150));
                g.fill(new Ellipse2D.Double(27, 25, 24, 20));
                clearCircle(g, 23, 29, 4.2);
                clearCircle(g, 43, 37, 3.2);
                g.setColor(Color.WHITE);
                g.fill(starPath(41, 17, 7, 2.6, 4));
                g.fill(new Ellipse2D.Double(14, 45, 3.4, 3.4));
                g.fill(new Ellipse2D.Double(49, 47, 2.8, 2.8));
                g.fill(new Ellipse2D.Double(23, 51, 2.4, 2.4));
            }
            case 11 -> { // galaxy
                Graphics2D gg = (Graphics2D) g.create();
                gg.rotate(-0.5, 32, 32);
                gg.setColor(Color.WHITE);
                gg.fill(new Ellipse2D.Double(26, 26, 12, 12));
                gg.setColor(new Color(255, 255, 255, 230));
                stroke(gg, 4.2);
                gg.draw(new Arc2D.Double(12, 20, 40, 24, 20, 140, Arc2D.OPEN));
                gg.draw(new Arc2D.Double(12, 20, 40, 24, 200, 140, Arc2D.OPEN));
                gg.setColor(new Color(255, 255, 255, 170));
                stroke(gg, 3.0);
                gg.draw(new Arc2D.Double(5, 13, 54, 38, 25, 130, Arc2D.OPEN));
                gg.draw(new Arc2D.Double(5, 13, 54, 38, 205, 130, Arc2D.OPEN));
                gg.dispose();
                g.setColor(Color.WHITE);
                g.fill(new Ellipse2D.Double(15, 13, 3, 3));
                g.fill(new Ellipse2D.Double(48, 50, 3, 3));
            }
            case 12 -> { // black hole
                g.setColor(new Color(255, 255, 255, 210));
                stroke(g, 4.0);
                g.draw(new Ellipse2D.Double(5, 20, 54, 24));
                g.setColor(Color.WHITE);
                g.fill(new Ellipse2D.Double(21, 21, 22, 22));
                clearCircle(g, 32, 32, 8.8);
                stroke(g, 3.4);
                g.draw(new Arc2D.Double(9, 35, 46, 18, 190, 160, Arc2D.OPEN));
            }
            case 13 -> { // storm
                cloud(g, 25);
                g.setColor(Color.WHITE);
                Path2D bolt = new Path2D.Double();
                bolt.moveTo(34, 38);
                bolt.lineTo(25, 51);
                bolt.lineTo(32, 51);
                bolt.lineTo(28, 62);
                bolt.lineTo(42, 46);
                bolt.lineTo(35, 46);
                bolt.closePath();
                g.fill(bolt);
            }
            case 14 -> { // inferno
                Path2D flame = new Path2D.Double();
                flame.moveTo(32, 6);
                flame.curveTo(38, 18, 52, 24, 47, 41);
                flame.curveTo(44, 53, 36, 59, 32, 59);
                flame.curveTo(22, 59, 14, 50, 16, 38);
                flame.curveTo(18, 29, 24, 26, 26, 18);
                flame.curveTo(32, 24, 34, 15, 32, 6);
                flame.closePath();
                g.fill(flame);
                Path2D inner = new Path2D.Double();
                inner.moveTo(32, 36);
                inner.curveTo(35, 42, 42, 46, 38, 53);
                inner.curveTo(35, 57, 28, 57, 25, 52);
                inner.curveTo(22, 47, 28, 43, 32, 36);
                inner.closePath();
                clearShape(g, inner);
                g.setColor(new Color(255, 255, 255, 200));
                g.fill(new Ellipse2D.Double(44, 12, 4, 4));
                g.fill(new Ellipse2D.Double(12, 21, 3, 3));
            }
            case 15 -> { // summer sun
                g.fill(new Ellipse2D.Double(20, 20, 24, 24));
                stroke(g, 4.0);
                double[] ang = {0, 45, 90, 135, 180, 225, 270, 315};
                for (double deg : ang) {
                    double a = Math.toRadians(deg);
                    g.draw(new Line2D.Double(32 + Math.cos(a) * 18, 32 + Math.sin(a) * 18,
                            32 + Math.cos(a) * 26, 32 + Math.sin(a) * 26));
                }
                g.setColor(new Color(255, 255, 255, 180));
                stroke(g, 3.2);
                g.draw(new Arc2D.Double(24, 40, 30, 16, 190, 160, Arc2D.OPEN));
            }
            case 16 -> { // frost crystal
                stroke(g, 3.8);
                Path2D diamond = new Path2D.Double();
                diamond.moveTo(32, 7);
                diamond.lineTo(52, 32);
                diamond.lineTo(32, 57);
                diamond.lineTo(12, 32);
                diamond.closePath();
                g.draw(diamond);
                stroke(g, 2.8);
                g.draw(new Line2D.Double(32, 16, 32, 48));
                g.draw(new Line2D.Double(21, 30, 43, 34));
                g.draw(new Line2D.Double(21, 34, 43, 30));
                g.fill(new Ellipse2D.Double(29, 29, 6, 6));
                g.fill(starPath(52, 12, 6, 2.2, 4));
                g.fill(starPath(11, 51, 4.5, 1.8, 4));
            }
            case 17 -> { // solar giant
                g.fill(new Ellipse2D.Double(21, 21, 22, 22));
                stroke(g, 3.8);
                for (int i = 0; i < 8; i++) {
                    double a = i * Math.PI / 4.0;
                    double r1 = 17.0 + (i % 2 == 0 ? 0.0 : 2.0);
                    double r2 = (i % 2 == 0 ? 28.0 : 24.0);
                    g.draw(new Line2D.Double(32 + Math.cos(a) * r1, 32 + Math.sin(a) * r1,
                            32 + Math.cos(a) * r2, 32 + Math.sin(a) * r2));
                }
                g.setColor(new Color(255, 255, 255, 180));
                stroke(g, 3.0);
                g.draw(new Arc2D.Double(10, 18, 44, 28, 20, 140, Arc2D.OPEN));
                g.draw(new Arc2D.Double(10, 18, 44, 28, 200, 140, Arc2D.OPEN));
            }
            case 18 -> { // synthwave striped sun over neon horizon
                Path2D sun = new Path2D.Double();
                sun.append(new Arc2D.Double(16, 8, 32, 32, 0, 180, Arc2D.CHORD), false);
                g.fill(sun);
                Shape oldClip = g.getClip();
                g.setComposite(AlphaComposite.Clear);
                g.fill(new java.awt.geom.Rectangle2D.Double(12, 20, 40, 2.4));
                g.fill(new java.awt.geom.Rectangle2D.Double(12, 25, 40, 3.0));
                g.fill(new java.awt.geom.Rectangle2D.Double(12, 30.5, 40, 3.6));
                g.setComposite(AlphaComposite.SrcOver);
                g.setClip(oldClip);
                g.setColor(Color.WHITE);
                stroke(g, 3.8);
                g.draw(new Line2D.Double(8, 42, 56, 42));
                stroke(g, 3.0);
                g.draw(new Line2D.Double(32, 42, 14, 58));
                g.draw(new Line2D.Double(32, 42, 50, 58));
                g.draw(new Line2D.Double(32, 42, 32, 58));
                g.draw(new Line2D.Double(16, 51, 48, 51));
            }
            case 19 -> { // void ring with runes
                stroke(g, 4.4);
                g.draw(new Ellipse2D.Double(14, 14, 36, 36));
                stroke(g, 2.8);
                g.draw(new Ellipse2D.Double(22, 22, 20, 20));
                g.fill(new Ellipse2D.Double(28, 28, 8, 8));
                stroke(g, 3.2);
                for (int i = 0; i < 8; i++) {
                    double a = i * Math.PI / 4.0;
                    double r1 = 22.0;
                    double r2 = 31.0;
                    g.draw(new Line2D.Double(32 + Math.cos(a) * r1, 32 + Math.sin(a) * r1,
                            32 + Math.cos(a) * r2, 32 + Math.sin(a) * r2));
                }
            }
            case 20 -> { // ringed gas giant
                stroke(g, 3.4);
                g.draw(new Ellipse2D.Double(6, 21, 52, 22));
                g.fill(new Ellipse2D.Double(20, 20, 24, 24));
                clearCircle(g, 32, 32, 9.5);
                stroke(g, 3.6);
                g.draw(new Arc2D.Double(9, 36, 46, 18, 185, 170, Arc2D.OPEN));
                g.fill(new Ellipse2D.Double(50, 11, 5, 5));
            }
            default -> {
            }
        }
        g.setComposite(AlphaComposite.SrcOver);
    }

    private static Path2D starPath(double cx, double cy, double outer, double inner, int points) {
        Path2D p = new Path2D.Double();
        for (int i = 0; i < points * 2; i++) {
            double r = (i & 1) == 0 ? outer : inner;
            double a = -Math.PI / 2.0 + Math.PI * i / points;
            double x = cx + Math.cos(a) * r;
            double y = cy + Math.sin(a) * r;
            if (i == 0) {
                p.moveTo(x, y);
            } else {
                p.lineTo(x, y);
            }
        }
        p.closePath();
        return p;
    }
}
