// The core for Kotlin: core.h's functions as NimCore's (core.kt), over JNI. The requests, the view model and a code
// block's runs are direct ByteBuffers over the core's bytes, which Kotlin reads in place, as Swift does, before the
// next call.
#include <jni.h>
#include "core.h"

static uint8_t none;  // a buffer's address when the core gives no bytes

JNIEXPORT jint JNI_OnLoad(JavaVM *vm, void *reserved) {
    NimMain();
    return JNI_VERSION_1_6;
}

JNIEXPORT jobject JNICALL Java_dev_stack_NimCore_update(JNIEnv *env, jclass cls, jbyteArray msg) {
    jsize len = (*env)->GetArrayLength(env, msg);
    jbyte *bytes = (*env)->GetByteArrayElements(env, msg, NULL);
    size_t outLen = 0;
    const uint8_t *requests = core_update((const uint8_t *)bytes, (size_t)len, &outLen);
    (*env)->ReleaseByteArrayElements(env, msg, bytes, JNI_ABORT);
    return (*env)->NewDirectByteBuffer(env, requests ? (void *)requests : &none, (jlong)outLen);
}

JNIEXPORT jobject JNICALL Java_dev_stack_NimCore_view(JNIEnv *env, jclass cls) {
    size_t len = 0;
    const uint8_t *bytes = core_view(&len);
    return (*env)->NewDirectByteBuffer(env, bytes ? (void *)bytes : &none, (jlong)len);
}

JNIEXPORT jobject JNICALL Java_dev_stack_NimCore_highlight(JNIEnv *env, jclass cls, jbyteArray code, jstring language) {
    jsize len = (*env)->GetArrayLength(env, code);
    jbyte *bytes = (*env)->GetByteArrayElements(env, code, NULL);
    const char *lang = (*env)->GetStringUTFChars(env, language, NULL);
    size_t outLen = 0;
    const uint8_t *runs = core_highlight((const uint8_t *)bytes, (size_t)len, lang, &outLen);
    (*env)->ReleaseStringUTFChars(env, language, lang);
    (*env)->ReleaseByteArrayElements(env, code, bytes, JNI_ABORT);
    return (*env)->NewDirectByteBuffer(env, runs ? (void *)runs : &none, (jlong)outLen);
}
