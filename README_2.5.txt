ZEB Player 2.5 - changed files only
====================================
Put every file at the SAME path inside your repo (the folders in this ZIP match the repo), replace
the old ones, then commit. Do not delete anything.

WHAT IS IN IT
1. Music fixes
   - Now Playing / Queues / Equalizer / DJ Deck crashed with "Something went wrong on this screen"
     (the music scope was missing on pages opened above the Music tab). Fixed.
   - A song is now accepted by an engine only after the file is really open; engines that fail are skipped
     and the next one is tried (before, the app showed "playing" with no sound). Play is pressed again
     once if a song did not start. Tapping a song always plays it, even if the library list is not ready.
2. In-app update (lib/core/update/*)
   - A small card slides in a few seconds after the app opens, stays 6 s, closes by itself or with the cross.
   - Settings > Software update: check by hand, see what is new, Update now, progress bar, on/off switch.
   - The APK is checked with SHA-256 before Android is asked to install it.
3. About page (what the app does, documents), Terms of use, Open-source libraries (honest licence page),
   updated Privacy Policy (mentions the update check).
4. Pakistan flag badge in the top bar + About + Settings header; switch in Settings > Appearance.
5. Premium look: new Settings page, softer cards/sliders/buttons/chips in the theme.
6. Version is now 2.5.0.

TO MAKE UPDATES REACH USERS (one time)
 - GitHub secret PUBLIC_REPO_TOKEN must have "Contents: Read and write" on the repo zeb-player-info.
 - The 4 signing secrets must stay the same forever (same key = updates install over the old app).
 - Install 2.5 once by hand. After that: Actions > "ZEB Player - Android build" > Run workflow, type
   "What's new", press Run. When it finishes, every phone with 2.5 shows the update card.

BEFORE GOOGLE PLAY
 - The AAB is already built with ZEB_PLAY_BUILD=true, which hides the in-app update screen.
 - Google Play restricts the REQUEST_INSTALL_PACKAGES permission: remove that one line from
   AndroidManifest.xml before you submit to Play.
