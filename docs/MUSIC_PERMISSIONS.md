# ZEB Music Module — Permissions & Plain-Language Reasons

All permissions below are either already declared in ZEB Player or strictly optional:

| Permission | Status | Plain-Language Reason |
|---|---|---|
| `READ_MEDIA_AUDIO` (Android 13+) | Already in manifest | Lets ZEB Music scan your local MP3, FLAC, M4A, and audio files on your phone. |
| `READ_EXTERNAL_STORAGE` (Android 5–12) | Already in manifest | Lets ZEB Music read audio files on older Android phones. |
| `FOREGROUND_SERVICE` / `FOREGROUND_SERVICE_MEDIA_PLAYBACK` | Already in manifest | Keeps music playing when you lock your screen or switch apps, with notification controls. |
| `POST_NOTIFICATIONS` (Android 13+) | Already in manifest | Shows Play/Pause/Next/Previous controls in the notification shade. |
| `WAKE_LOCK` | Already in manifest | Prevents the CPU from cutting off audio during screen-off playback (6-hour safety limit). |
| `INTERNET` / `ACCESS_NETWORK_STATE` / `ACCESS_WIFI_STATE` / `CHANGE_WIFI_MULTICAST_STATE` / `NEARBY_WIFI_DEVICES` | Already in manifest | **Not used by default.** Used only if you explicitly enable Internet Radio and press Play, or tap Cast to send audio to a speaker on your local Wi-Fi. |
| `BLUETOOTH` / `BLUETOOTH_CONNECT` (Runtime Android 12+ optional) | Host / Optional | Lets ZEB Music detect the exact Bluetooth headset/speaker name so it can load that device's saved EQ preset. |
| `SCHEDULE_EXACT_ALARM` (Android 12+ optional) | Optional (commented in snippet) | Needed **only** if you enable the Wake-to-Music alarm feature. Never requested otherwise. |
