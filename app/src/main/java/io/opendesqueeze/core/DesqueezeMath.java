package io.opendesqueeze.core;

import org.opendesqueeze.blood.Geometry;

/** Pure geometry helpers for anamorphic desqueeze. */
public final class DesqueezeMath {
    public enum Mode { PRESERVE_WIDTH, PRESERVE_HEIGHT }

    public static final class Size {
        private final int width;
        private final int height;

        public Size(int width, int height) {
            this.width = width;
            this.height = height;
        }

        public int width() { return width; }
        public int height() { return height; }

        @Override public String toString() { return width + "x" + height; }
    }

    private DesqueezeMath() {}

    public static Size calculate(int width, int height, double factor, Mode mode) {
        if (width < 2 || height < 2 || width > 65535 || height > 65535) {
            throw new IllegalArgumentException("Input dimensions must be 2..65535");
        }
        if (!Double.isFinite(factor) || factor < 1.01 || factor > 3.0) {
            throw new IllegalArgumentException("Squeeze factor must be 1.01..3.0");
        }
        if (mode == null) throw new IllegalArgumentException("Mode is required");

        long fp = Math.round(factor * 1000);
        boolean preserveHeight = mode == Mode.PRESERVE_HEIGHT;
        // Blood ABI uses thousandths, integer division and floor-to-even.
        long w = even(preserveHeight ? width * fp / 1000 : width);
        long h = even(preserveHeight ? height : height * 1000L / fp);
        if (Geometry.isAvailable()) {
            long nativeW = Geometry.nativeWidth(width, fp, preserveHeight);
            long nativeH = Geometry.nativeHeight(height, fp, preserveHeight);
            if (nativeW != w || nativeH != h) {
                throw new IllegalStateException("Blood geometry differs from reference; refusing mismatched export");
            }
            w = nativeW;
            h = nativeH;
        }
        if (w < 2 || h < 2 || w > Integer.MAX_VALUE || h > Integer.MAX_VALUE)
            throw new IllegalArgumentException("Calculated dimension is out of range");
        return new Size((int)w, (int)h);
    }

    public static boolean rotationSwapsAxes(int degrees) {
        int r = ((degrees % 360) + 360) % 360;
        return r == 90 || r == 270;
    }

    /** Encoded output is transposed back when the muxer preserves rotation metadata. */
    public static Size calculateVideoEncoded(int w, int h, int rotation, double factor, Mode mode) {
        boolean swap = rotationSwapsAxes(rotation);
        Size display = calculate(swap ? h : w, swap ? w : h, factor, mode);
        return swap ? new Size(display.height(), display.width()) : display;
    }

    private static long even(long value) { return value / 2 * 2; }
}
