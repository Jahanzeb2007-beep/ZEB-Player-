# YouTube Data API (official) in ZEB Player

ZEB Player now asks the **official YouTube Data API v3** (`videos.list`) about every live channel
before showing it, and about a YouTube link before playing it:

* stream really live now? (`snippet.liveBroadcastContent`)
* can it be embedded? (`status.embeddable`) - private? - blocked in this country? (`regionRestriction`)
* made for kids? (`status.madeForKids`) - then it never starts by itself.

`live_now.json` is only the list of video ids. If the API cannot be reached (no key, no internet,
quota over) the list is shown as before.

## Key (do not put it in the code)
1. Google Cloud Console > create a key for **YouTube Data API v3**; under "API restrictions" allow only that API.
2. GitHub repo > Settings > Secrets and variables > Actions > New secret: `ZEB_YT_API_KEY`.
3. In `.github/workflows/android-build.yml` add to every `flutter build ...` line:
   `--dart-define=ZEB_YT_API_KEY=${{ secrets.ZEB_YT_API_KEY }}`

A key inside an APK can be extracted by anyone, so keep the API restriction and set a daily quota limit.
Cost is 1 unit per 50 videos (free quota is 10,000 units/day).

## Player rules (YouTube embedded player)
* `ZebPlayerFrame`: box never below 200 x 200; autoplay only when at least half of the player is on screen,
  the page is on top and the app is in front.
* Error messages (`PlayerErrorPanel`) appear **under** the player, never over it.

## Status (5 Dec 2026)
Not used for now: with no `ZEB_YT_API_KEY` the code does nothing and makes no network call.
The privacy policy therefore has no sentence about the YouTube API. If a key is added later,
add this to "Online links and YouTube" in all three languages first: the app asks the YouTube API
Services for public video details (video id only); the Google Privacy Policy
(https://policies.google.com/privacy) and the YouTube Terms of Service (https://www.youtube.com/t/terms) apply.

