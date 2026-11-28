# GStreamer engine - not included in Part 3

The engine slot exists (EngineKind.gstreamer, channel name "gstreamer") and the Auto
engine already knows to try it last, but it reports "not available" until the native
module is added. Part 3b adds: the GStreamer Android SDK download in CI, a CMake/JNI
bridge using playbin + a Surface, and 16 KB-aligned .so files. Nothing else changes.
