package org.opendesqueeze.blood;
public final class Geometry {
    private static final boolean AVAILABLE;
    static {
        boolean available;
        try { System.loadLibrary("desqueeze_jni"); available = true; }
        catch (LinkageError | SecurityException e) {
            available = false;
            System.err.println("OpenDeSqueeze: Blood JNI unavailable; using matching Java geometry: " + e.getMessage());
        }
        AVAILABLE = available;
    }
    private Geometry() {}
    public static boolean isAvailable() { return AVAILABLE; }
    public static native long nativeWidth(long width, long factor, boolean preserveHeight);
    public static native long nativeHeight(long height, long factor, boolean preserveHeight);
}
