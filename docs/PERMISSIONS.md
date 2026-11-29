# Permissions in AndroidManifest.xml

| Permission | Why |
|-----------|-----|
| READ_MEDIA_VIDEO, READ_MEDIA_AUDIO (Android 13+) | List and play videos/audio from the device |
| READ_EXTERNAL_STORAGE (max Android 12) | Same, on older Android |
| WRITE_EXTERNAL_STORAGE (max Android 9 / API 28) | Delete a video from MediaStore only after a verified private copy; runtime request on Android 6–9 |
| INTERNET, ACCESS_NETWORK_STATE | Only for streams the user starts, and Chromecast. Never used at startup or for local playback |
| FOREGROUND_SERVICE, FOREGROUND_SERVICE_MEDIA_PLAYBACK, POST_NOTIFICATIONS | Background playback and notification controls |
| WAKE_LOCK | Keeps playback running with the screen off |
| USE_BIOMETRIC | Fingerprint for App Lock |
| ACCESS_WIFI_STATE, CHANGE_WIFI_MULTICAST_STATE, NEARBY_WIFI_DEVICES | Find Chromecast devices on Wi-Fi (not used for location) |

Not requested: location, contacts, SMS, phone state, camera, microphone,
All-Files access, images, advertising ID. Android 10+ deletion uses MediaStore system consent instead of broad storage permission.

Compared with the original brief, three permissions were added because chosen
features need them: WAKE_LOCK (background playback), USE_BIOMETRIC
(fingerprint lock), and the three Wi-Fi permissions (Chromecast).
`usesCleartextTraffic` is on so that user-entered http:// stream links work.
