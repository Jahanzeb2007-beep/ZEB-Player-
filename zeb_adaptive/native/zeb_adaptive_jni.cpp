// JNI shim: the only file that knows about Java. Kotlin class: com.zeb.player.adaptive.NativeBridge
// Every function catches everything and returns an empty / neutral value on failure.
#include <jni.h>

#include <exception>
#include <string>

#include "zeb_brain_link.hpp"
#include "zeb_probe.hpp"

namespace {

zeb::BrainLink& brain() {
  static zeb::BrainLink link;  // thread-safe one-time init (C++11)
  static const bool once = link.load("libzeb_brain.so");
  (void)once;
  return link;
}

jstring to_jstring(JNIEnv* env, const std::string& s) {
  return env->NewStringUTF(s.c_str());  // our text is ASCII; invalid bytes are never produced
}

std::string from_jstring(JNIEnv* env, jstring js) {
  if (!js) return std::string();
  const char* c = env->GetStringUTFChars(js, nullptr);
  if (!c) return std::string();
  std::string s(c);
  env->ReleaseStringUTFChars(js, c);
  return s;
}

}  // namespace

extern "C" {

JNIEXPORT jstring JNICALL Java_com_zeb_player_adaptive_NativeBridge_nativeProbe(JNIEnv* env, jclass) {
  try {
    zeb::RealEnv real;
    return to_jstring(env, zeb::collect_signals(real));
  } catch (...) {
    return to_jstring(env, "");
  }
}

JNIEXPORT jint JNICALL Java_com_zeb_player_adaptive_NativeBridge_nativeBench(JNIEnv*, jclass) {
  try {
    return static_cast<jint>(zeb::run_bench());
  } catch (...) {
    return -1;
  }
}

JNIEXPORT jboolean JNICALL Java_com_zeb_player_adaptive_NativeBridge_nativeBrainLoaded(JNIEnv*, jclass) {
  try {
    return brain().loaded() ? JNI_TRUE : JNI_FALSE;
  } catch (...) {
    return JNI_FALSE;
  }
}

// returns "" when the brain is missing or failed: Kotlin then uses its own fallback
JNIEXPORT jstring JNICALL Java_com_zeb_player_adaptive_NativeBridge_nativeDecide(JNIEnv* env, jclass, jstring signals) {
  try {
    std::string in = from_jstring(env, signals);
    std::string out;
    if (brain().decide(in, out) != 0) return to_jstring(env, "");
    return to_jstring(env, out);
  } catch (...) {
    return to_jstring(env, "");
  }
}

JNIEXPORT void JNICALL Java_com_zeb_player_adaptive_NativeBridge_nativeReset(JNIEnv*, jclass) {
  try {
    brain().reset();
  } catch (...) {
  }
}

// "fails=N\n<report>" or "fails=-100" when the brain is missing
JNIEXPORT jstring JNICALL Java_com_zeb_player_adaptive_NativeBridge_nativeSelfTest(JNIEnv* env, jclass) {
  try {
    std::string rep;
    int fails = brain().selftest(rep);
    std::string out = "fails=" + std::to_string(fails) + "\n" + rep + brain().db_info() +
                      "brain_version=" + brain().version() + "\n";
    return to_jstring(env, out);
  } catch (...) {
    return to_jstring(env, "fails=-101\n");
  }
}

}  // extern "C"
