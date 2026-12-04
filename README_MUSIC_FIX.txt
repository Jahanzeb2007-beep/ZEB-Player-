ZEB Player 2.5.1 - music fix (changed files only)
Put every file at the SAME path in the repo (replace the old ones), then commit.
Put music-verify.yml (sent separately) into .github/workflows/.

WHAT CHANGED
1. Every page opened from Music (Now Playing, Queues, Equalizer, DJ Deck, HyperCore, Privacy, tag editor...)
   now gets the music controllers handed in directly by the page that opens it (MusicScope.route).
2. A silence watchdog: if the app says "playing" but the engine position does not move for 4 s, it presses
   play again, then switches to the next engine, then shows "No sound could be started..." (before, the time
   kept running on a fake clock and the screen said "playing" with no sound).
3. Auto Playlists (Recently Added, Most Played ...) now open their song list.
4. The error screen now shows the real error text in small letters (a screenshot is enough to find a bug).
5. integration_test/music_verify_test.dart + tool/music_verify.sh: the real-emulator music test.
6. pubspec.yaml: integration_test added to dev_dependencies; version 2.5.1.
