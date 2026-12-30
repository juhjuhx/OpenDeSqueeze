package io.opendesqueeze.core;

public final class DesqueezeMathTest {
    public static void main(String[] args) {
        testPreserveWidth133();
        testPreserveHeight133();
        testCustom155();
        testEvenRounding();
        testInvalidFactor();
        testPortraitExif();
        testVideoRotation();
        System.out.println("DesqueezeMathTest: PASS");
    }

    private static void testPreserveWidth133() {
        DesqueezeMath.Size s = DesqueezeMath.calculate(3840, 2160, 1.33, DesqueezeMath.Mode.PRESERVE_WIDTH);
        assertEquals(3840, s.width(), "preserve-width width");
        assertEquals(1624, s.height(), "preserve-width height");
    }

    private static void testPreserveHeight133() {
        DesqueezeMath.Size s = DesqueezeMath.calculate(3840, 2160, 1.33, DesqueezeMath.Mode.PRESERVE_HEIGHT);
        assertEquals(5106, s.width(), "preserve-height width");
        assertEquals(2160, s.height(), "preserve-height height");
    }

    private static void testCustom155() {
        DesqueezeMath.Size s = DesqueezeMath.calculate(4000, 3000, 1.55, DesqueezeMath.Mode.PRESERVE_WIDTH);
        assertEquals(4000, s.width(), "1.55 width");
        assertEquals(1934, s.height(), "1.55 height");
    }

    private static void testEvenRounding() {
        DesqueezeMath.Size s = DesqueezeMath.calculate(1921, 1081, 1.33, DesqueezeMath.Mode.PRESERVE_WIDTH);
        assertTrue((s.width() & 1) == 0, "width must be even");
        assertTrue((s.height() & 1) == 0, "height must be even");
    }

    private static void testPortraitExif() {
        for (int orientation : new int[]{5,6,7,8}) {
            int w = ExifGeometry.displayWidth(6000,4000,orientation);
            int h = ExifGeometry.displayHeight(6000,4000,orientation);
            DesqueezeMath.Size s = DesqueezeMath.calculate(w,h,1.33,DesqueezeMath.Mode.PRESERVE_HEIGHT);
            assertEquals(5320,s.width(),"portrait width, orientation "+orientation);
            assertEquals(6000,s.height(),"portrait height, orientation "+orientation);
        }
        DesqueezeMath.Size upright = DesqueezeMath.calculate(4000,6000,1.33,DesqueezeMath.Mode.PRESERVE_HEIGHT);
        assertEquals(5320,upright.width(),"upright portrait width");
        assertEquals(6000,upright.height(),"upright portrait height");
        assertEquals(1,(int)ExifGeometry.matrix(5)[1],"transpose");
        assertEquals(-1,(int)ExifGeometry.matrix(7)[1],"transverse");
    }

    private static void testVideoRotation() {
        DesqueezeMath.Size encoded = DesqueezeMath.calculateVideoEncoded(6000,4000,90,1.33,DesqueezeMath.Mode.PRESERVE_HEIGHT);
        assertEquals(6000,encoded.width(),"rotated encoded width");
        assertEquals(5320,encoded.height(),"rotated encoded height");
        DesqueezeMath.Size landscape = DesqueezeMath.calculateVideoEncoded(6000,4000,0,1.33,DesqueezeMath.Mode.PRESERVE_HEIGHT);
        assertEquals(7980,landscape.width(),"landscape encoded width");
        assertEquals(4000,landscape.height(),"landscape encoded height");
    }

    private static void testInvalidFactor() {
        boolean thrown = false;
        try {
            DesqueezeMath.calculate(1920, 1080, 1.0, DesqueezeMath.Mode.PRESERVE_WIDTH);
        } catch (IllegalArgumentException expected) {
            thrown = true;
        }
        assertTrue(thrown, "factor 1.0 must be rejected");
    }

    private static void assertEquals(int expected, int actual, String name) {
        if (expected != actual) throw new AssertionError(name + ": expected " + expected + " got " + actual);
    }

    private static void assertTrue(boolean value, String name) {
        if (!value) throw new AssertionError(name);
    }
}
