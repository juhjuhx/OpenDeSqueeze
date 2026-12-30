/* OpenDeSqueeze host bridge. Upstream Blood v0.0.26 renderer is built separately
 * into the same cdylib; see pkg/ui/android/README.md. */
#include <jni.h>
#include <stdint.h>
#include <stddef.h>
#include <stdbool.h>

extern int32_t blood_android_register_view(uint64_t vm);
static JavaVM *app_vm;
static jclass host_class;
static jmethodID dispatch_method;

JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM *vm, void *reserved) {
    (void)reserved;
    JNIEnv *env = NULL;
    if ((*vm)->GetEnv(vm, (void **)&env, JNI_VERSION_1_6) != JNI_OK) return JNI_ERR;
    jclass local = (*env)->FindClass(env, "io/opendesqueeze/blood/BloodViewHost");
    if (!local) return JNI_ERR;
    jmethodID method = (*env)->GetStaticMethodID(env, local, "dispatch", "(I[B)Z");
    if (!method) return JNI_ERR;
    host_class = (*env)->NewGlobalRef(env, local);
    (*env)->DeleteLocalRef(env, local);
    if (!host_class) return JNI_ERR;
    jint version = blood_android_register_view((uint64_t)(uintptr_t)vm);
    if (version != JNI_VERSION_1_6) {
        (*env)->DeleteGlobalRef(env, host_class);
        host_class = NULL;
        return JNI_ERR;
    }
    app_vm = vm; dispatch_method = method;
    return version;
}

JNIEXPORT void JNICALL JNI_OnUnload(JavaVM *vm, void *reserved) {
    (void)reserved;
    JNIEnv *env = NULL;
    if (host_class && (*vm)->GetEnv(vm, (void **)&env, JNI_VERSION_1_6) == JNI_OK)
        (*env)->DeleteGlobalRef(env, host_class);
    host_class = NULL; dispatch_method = NULL; app_vm = NULL;
}

bool ods_android_command(uint32_t kind, const uint8_t *data, size_t count) {
    if (!app_vm || !host_class || !dispatch_method || count > 160 || (count && !data)) return false;
    if ((kind == 1 && count != 0) || (kind != 1 && kind != 2)) return false;
    JNIEnv *env = NULL;
    bool attached = false;
    jint state = (*app_vm)->GetEnv(app_vm, (void **)&env, JNI_VERSION_1_6);
    if (state == JNI_EDETACHED) {
        if ((*app_vm)->AttachCurrentThread(app_vm, &env, NULL) != JNI_OK) return false;
        attached = true;
    } else if (state != JNI_OK) return false;
    jbyteArray bytes = (*env)->NewByteArray(env, (jsize)count);
    jboolean queued = JNI_FALSE;
    if (bytes) {
        if (count) (*env)->SetByteArrayRegion(env, bytes, 0, (jsize)count, (const jbyte *)data);
        if (!(*env)->ExceptionCheck(env))
            queued = (*env)->CallStaticBooleanMethod(env, host_class, dispatch_method, (jint)kind, bytes);
        (*env)->DeleteLocalRef(env, bytes);
    }
    if ((*env)->ExceptionCheck(env)) {
        (*env)->ExceptionClear(env);
        queued = JNI_FALSE;
    }
    if (attached) (*app_vm)->DetachCurrentThread(app_vm);
    return queued == JNI_TRUE;
}
