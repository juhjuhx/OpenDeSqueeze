package io.opendesqueeze.media;

import android.content.ContentResolver;
import android.media.ExifInterface;
import android.net.Uri;
import java.io.IOException;
import java.io.InputStream;

/** Shared by picker inspection and pixel normalization; unknown EXIF is identity. */
final class ImageOrientation {
    private ImageOrientation() {}
    static int read(ContentResolver resolver, Uri uri) throws IOException {
        try (InputStream in = resolver.openInputStream(uri)) {
            if (in == null) throw new IOException("Unable to open image");
            try {
                return new ExifInterface(in).getAttributeInt(
                    ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL);
            } catch (IOException unsupportedExif) {
                return ExifInterface.ORIENTATION_NORMAL;
            }
        }
    }
}
