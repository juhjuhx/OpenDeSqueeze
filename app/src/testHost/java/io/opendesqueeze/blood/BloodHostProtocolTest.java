package io.opendesqueeze.blood;
import io.opendesqueeze.core.*;
import io.opendesqueeze.model.ExportSettings;
import java.nio.charset.StandardCharsets;

public final class BloodHostProtocolTest {
    private static ExportSettings parse(String s) { return BloodHostProtocol.parseExport(s.getBytes(StandardCharsets.UTF_8)); }
    private static void invalid(String s) {
        try { parse(s); }
        catch (IllegalArgumentException expected) { return; }
        throw new AssertionError("Invalid command accepted");
    }
    private static void check(boolean pass) { if (!pass) throw new AssertionError("Host protocol regression"); }
    public static void main(String[] args) {
        ExportSettings p = parse("1330\t1\tWEBP\t95\tHEVC\t40\t1\t0");
        check(p.factor == 1.33 && p.mode == DesqueezeMath.Mode.PRESERVE_HEIGHT);
        check(p.photoFormat == ExportSettings.PhotoFormat.WEBP_LOSSLESS && p.photoQuality == 95);
        check(p.videoMime.equals(CodecPolicy.HEVC) && p.videoBitrateMbps == 40 && p.copyAudio && !p.experimentalHdr);
        ExportSettings q = parse("3000\t0\tPNG\t80\tAV1\t0\t0\t1");
        check(q.factor == 3.0 && q.mode == DesqueezeMath.Mode.PRESERVE_WIDTH && q.experimentalHdr && !q.copyAudio);
        invalid("1000\t1\tJPEG\t95\tAUTO\t40\t1\t0");
        invalid("1330\t2\tJPEG\t95\tAUTO\t40\t1\t0");
        invalid("1330\t1\tJPEG\t79\tAUTO\t40\t1\t0");
        check(parse("1330\t1\tJPEG\t95\tAUTO\t41\t1\t0").videoBitrateMbps == 41);
        check(parse("1330\t1\tJPEG\t95\tAUTO\t8\t1\t0").videoBitrateMbps == 8);
        invalid("1330\t1\tJPEG\t95\tAUTO\t3\t1\t0");
        invalid("1330\t1\tJPEG\t95\tAUTO\t40\t1\t0\tfile/path");
        invalid("1330\t1\tJPEG\t95\tAUTO\t40\t1\t0\n");
        invalid("1330\t1\tJPEG\t95\tAUTO\t40\t1\t海");
        System.out.println("BloodHostProtocolTest: PASS");
    }
}
