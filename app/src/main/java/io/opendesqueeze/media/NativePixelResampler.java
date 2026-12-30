package io.opendesqueeze.media;

import android.graphics.Bitmap;
import android.graphics.ColorSpace;
import android.util.Log;
import io.opendesqueeze.BuildConfig;
import java.io.IOException;

/** Android owns decode/orientation/encode; Blood owns CPU pixel sampling. */
public final class NativePixelResampler {
    private static final String TAG = "OpenDeSqueeze";
    private static final boolean AVAILABLE;
    static {
        boolean loaded;
        try { System.loadLibrary("ods_pixels_jni"); loaded = true; }
        catch (LinkageError | SecurityException e) {
            loaded = false;
            Log.w(TAG, "Blood pixel resampler unavailable", e);
        }
        AVAILABLE = loaded;
    }
    private NativePixelResampler() {}
    public static boolean isAvailable() { return AVAILABLE; }

    public static Bitmap scale(Bitmap source, int w, int h, long budget) throws IOException {
        if (w < 2 || h < 2 || w > 65535 || h > 65535) throw new IOException("Invalid output dimensions");
        if (!AVAILABLE) {
            if (BuildConfig.REQUIRE_BLOOD_PIXELS)
                throw new IOException("Blood pixel engine required by this build but not available");
            Log.w(TAG, "Explicit compatibility build: Android bitmap scale");
            return Bitmap.createScaledBitmap(source, w, h, true);
        }
        if (source.getConfig() != Bitmap.Config.ARGB_8888)
            throw new IOException("Blood pixel engine requires ARGB_8888 input");
        boolean alpha = source.hasAlpha();
        boolean premult = alpha && source.isPremultiplied();
        long sourceBytes = (long) source.getRowBytes() * source.getHeight();
        long targetBytes = (long) w * h * 4;
        long scratch = premult || !alpha ? (long) source.getWidth() * source.getHeight() * 4 : 0;
        if (sourceBytes > 268435456L || targetBytes > 268435456L
                || sourceBytes + targetBytes + scratch > budget)
            throw new IOException("Blood pixel transform exceeds memory limit; use Preserve Width or smaller media");
        Bitmap output = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888, alpha,
                ColorSpace.get(ColorSpace.Named.SRGB));
        boolean keep = false;
        try {
            int result = nativeScale(source, output, alpha, premult, output.isPremultiplied(), budget);
            if (result != 1) throw new IOException("Blood pixel resampling failed (" + result + ")");
            keep = true;
            Log.i(TAG, "Blood resampler completed: " + source.getWidth() + "x" + source.getHeight()
                    + " -> " + w + "x" + h);
            return output;
        } finally {
            if (!keep) output.recycle();
        }
    }

    private static native int nativeScale(Bitmap source, Bitmap target, boolean hasAlpha,
            boolean sourcePremultiplied, boolean targetPremultiplied, long budget);
}
