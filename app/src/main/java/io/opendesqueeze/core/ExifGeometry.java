package io.opendesqueeze.core;

/** EXIF orientation in display coordinates (x, y), including mirrored cases. */
public final class ExifGeometry {
    private ExifGeometry() {}
    public static boolean swapsAxes(int orientation) {
        return orientation >= 5 && orientation <= 8;
    }
    public static int displayWidth(int width, int height, int orientation) {
        return swapsAxes(orientation) ? height : width;
    }
    public static int displayHeight(int width, int height, int orientation) {
        return swapsAxes(orientation) ? width : height;
    }
    /** Linear transform; Bitmap.createBitmap supplies bounding-box translation. */
    public static float[] matrix(int orientation) {
        switch (orientation) {
            case 2: return new float[]{-1,0,0, 0,1,0, 0,0,1};
            case 3: return new float[]{-1,0,0, 0,-1,0, 0,0,1};
            case 4: return new float[]{1,0,0, 0,-1,0, 0,0,1};
            case 5: return new float[]{0,1,0, 1,0,0, 0,0,1};
            case 6: return new float[]{0,-1,0, 1,0,0, 0,0,1};
            case 7: return new float[]{0,-1,0, -1,0,0, 0,0,1};
            case 8: return new float[]{0,1,0, -1,0,0, 0,0,1};
            default: return new float[]{1,0,0, 0,1,0, 0,0,1};
        }
    }
}
