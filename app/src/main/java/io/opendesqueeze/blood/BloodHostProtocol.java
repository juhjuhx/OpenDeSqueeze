package io.opendesqueeze.blood;

import io.opendesqueeze.core.CodecPolicy;
import io.opendesqueeze.core.DesqueezeMath;
import io.opendesqueeze.model.ExportSettings;
import java.nio.charset.StandardCharsets;

/** Fixed, bounded ABI shared with the Blood UI. No file paths or URIs cross it. */
public final class BloodHostProtocol {
    public static final int PICK = 1;
    public static final int EXPORT = 2;
    public static final int SELECTION = 101;
    public static final int STATUS = 102;
    public static final int ACTIVE = 103;
    private BloodHostProtocol() {}

    public static ExportSettings parseExport(byte[] payload) {
        if (payload == null || payload.length < 1 || payload.length > 160)
            throw new IllegalArgumentException("Invalid export command length");
        for (byte b : payload) if (b != 9 && (b < 32 || b > 126))
            throw new IllegalArgumentException("Export command must be ASCII TSV");
        String[] f = new String(payload, StandardCharsets.US_ASCII).split("\\t", -1);
        if (f.length != 8) throw new IllegalArgumentException("Expected eight export fields");
        int factor = integer(f[0], 1010, 3000);
        boolean height = bit(f[1]);
        ExportSettings.PhotoFormat photo = switch (f[2]) {
            case "JPEG" -> ExportSettings.PhotoFormat.JPEG;
            case "PNG" -> ExportSettings.PhotoFormat.PNG;
            case "WEBP" -> ExportSettings.PhotoFormat.WEBP_LOSSLESS;
            default -> throw new IllegalArgumentException("Invalid photo format");
        };
        int quality = integer(f[3], 80, 100);
        String codec = switch (f[4]) {
            case "AUTO" -> CodecPolicy.AUTO;
            case "AVC" -> CodecPolicy.AVC;
            case "HEVC" -> CodecPolicy.HEVC;
            case "AV1" -> CodecPolicy.AV1;
            default -> throw new IllegalArgumentException("Invalid codec");
        };
        int bitrate = integer(f[5], 0, 100);
        if (bitrate != 0 && bitrate != 10 && bitrate != 20 && bitrate != 40 && bitrate != 60 && bitrate != 100)
            throw new IllegalArgumentException("Unsupported bitrate preset");
        return new ExportSettings(factor / 1000.0,
                height ? DesqueezeMath.Mode.PRESERVE_HEIGHT : DesqueezeMath.Mode.PRESERVE_WIDTH,
                photo, quality, codec, bitrate, bit(f[6]), bit(f[7]));
    }

    private static int integer(String value, int low, int high) {
        if (!value.matches("[0-9]{1,4}")) throw new IllegalArgumentException("Invalid integer field");
        int n = Integer.parseInt(value);
        if (n < low || n > high) throw new IllegalArgumentException("Export field outside permitted range");
        return n;
    }
    private static boolean bit(String value) {
        if ("0".equals(value)) return false;
        if ("1".equals(value)) return true;
        throw new IllegalArgumentException("Invalid boolean field");
    }
}
