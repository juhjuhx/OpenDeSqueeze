package org.opendesqueeze.blood;
public final class Geometry {
    static { System.loadLibrary("desqueeze_jni"); }
    private Geometry() {}
    public static native long nativeWidth(long width, long factor, boolean preserveHeight);
    public static native long nativeHeight(long height, long factor, boolean preserveHeight);
}
