#include <jni.h>
#include "../desqueeze.h"
JNIEXPORT jlong JNICALL Java_org_opendesqueeze_blood_Geometry_nativeWidth(JNIEnv *env, jclass cls, jlong width, jlong factor, jboolean preserve) {
    (void)env; (void)cls;
    if (width < 0 || factor < 0) return 0;
    return (jlong)ods_output_width((uint64_t)width, (uint64_t)factor, preserve != JNI_FALSE);
}
JNIEXPORT jlong JNICALL Java_org_opendesqueeze_blood_Geometry_nativeHeight(JNIEnv *env, jclass cls, jlong height, jlong factor, jboolean preserve) {
    (void)env; (void)cls;
    if (height < 0 || factor < 0) return 0;
    return (jlong)ods_output_height((uint64_t)height, (uint64_t)factor, preserve != JNI_FALSE);
}
