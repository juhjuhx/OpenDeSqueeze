/* AndroidBitmap locks raw RGBA_8888 bytes; Blood ABI expects straight RGBA.
 * Opaque alpha and premultiplication are normalized while honoring allocation limits. */
#include <jni.h>
#include <android/bitmap.h>
#include <stdint.h>
#include <stddef.h>
#include <stdbool.h>
#include <stdlib.h>
#include "pixel_alpha.h"

extern int32_t ods_resample_u8(const uint8_t *src, size_t src_len, uint8_t *dst, size_t dst_len,
    uint64_t sw, uint64_t sh, uint64_t source_stride, uint64_t dw, uint64_t dh,
    uint64_t dest_stride, uint64_t channels);
static const uint64_t LIMIT = 268435456u;

static bool valid(const AndroidBitmapInfo *info) {
    return info->format == ANDROID_BITMAP_FORMAT_RGBA_8888 && info->width && info->height
        && info->width <= 65535u && info->height <= 65535u && info->stride >= info->width * 4u
        && (uint64_t)info->stride * info->height <= LIMIT;
}

JNIEXPORT jint JNICALL Java_io_opendesqueeze_media_NativePixelResampler_nativeScale(
    JNIEnv *env, jclass cls, jobject source, jobject target,
    jboolean has_alpha, jboolean source_premult, jboolean target_premult, jlong budget) {
    (void)cls;
    if (!source || !target || (*env)->IsSameObject(env, source, target) || budget <= 0) return -11;
    AndroidBitmapInfo si, ti;
    if (AndroidBitmap_getInfo(env, source, &si) != ANDROID_BITMAP_RESULT_SUCCESS
        || AndroidBitmap_getInfo(env, target, &ti) != ANDROID_BITMAP_RESULT_SUCCESS
        || !valid(&si) || !valid(&ti)) return -12;
    uint64_t src_bytes = (uint64_t)si.stride * si.height;
    uint64_t dst_bytes = (uint64_t)ti.stride * ti.height;
    bool copy = !has_alpha || source_premult;
    uint64_t scratch_bytes = copy ? (uint64_t)si.width * si.height * 4u : 0u;
    if (scratch_bytes > LIMIT || src_bytes + dst_bytes + scratch_bytes > (uint64_t)budget) return -13;
    void *sp = NULL, *tp = NULL;
    uint8_t *scratch = NULL;
    jint result = -14;
    bool source_locked = false, target_locked = false;
    if (AndroidBitmap_lockPixels(env, source, &sp) != ANDROID_BITMAP_RESULT_SUCCESS) goto done;
    source_locked = true;
    if (AndroidBitmap_lockPixels(env, target, &tp) != ANDROID_BITMAP_RESULT_SUCCESS) goto done;
    target_locked = true;
    const uint8_t *input = sp;
    uint64_t stride = si.stride, size = src_bytes;
    if (copy) {
        scratch = malloc((size_t)scratch_bytes);
        if (!scratch) { result = -15; goto done; }
        stride = (uint64_t)si.width * 4u;
        size = scratch_bytes;
        for (uint32_t y=0; y<si.height; ++y) {
            const uint8_t *row = (const uint8_t *)sp + (size_t)y * si.stride;
            uint8_t *out = scratch + (size_t)y * stride;
            for (uint32_t x=0; x<si.width; ++x) {
                uint8_t a = has_alpha ? row[x*4u+3u] : 255u;
                for (unsigned j=0;j<3;++j) {
                    uint8_t c = row[x*4u+j];
                    out[x*4u+j] = source_premult ? ods_straight_component(c, a) : c;
                }
                out[x*4u+3u] = a;
            }
        }
        input = scratch;
    }
    result = ods_resample_u8(input, (size_t)size, tp, (size_t)dst_bytes,
        si.width, si.height, stride, ti.width, ti.height, ti.stride, 4u);
    if (result == 1 && target_premult) {
        for (uint32_t y=0;y<ti.height;++y) {
            uint8_t *row=(uint8_t *)tp + (size_t)y*ti.stride;
            for (uint32_t x=0;x<ti.width;++x) {
                uint8_t a=row[x*4u+3u];
                for (unsigned j=0;j<3;++j)
                    row[x*4u+j]=ods_premul_component(row[x*4u+j], a);
            }
        }
    }
done:
    free(scratch);
    if (target_locked && AndroidBitmap_unlockPixels(env,target) != ANDROID_BITMAP_RESULT_SUCCESS) result=-16;
    if (source_locked && AndroidBitmap_unlockPixels(env,source) != ANDROID_BITMAP_RESULT_SUCCESS) result=-17;
    return result;
}
