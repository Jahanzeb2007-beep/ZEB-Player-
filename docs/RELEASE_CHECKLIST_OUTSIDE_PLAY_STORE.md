# Release checklist: giving the APK to people outside Google Play

Tick every line before you share a build. (This is a practical list, not legal advice.)

## 1. Licences (LGPL libVLC)
- [ ] Workflow "ZEB libVLC (LGPL build)" has run successfully once.
- [ ] Public repo `zeb-player-info` has the release `libvlc-lgpl-3.7.0-zeb1` with `libvlc-lgpl.aar`.
- [ ] (Optional) the AAR checksum from the workflow summary is saved in `tool/libvlc_lgpl/AAR.sha256`.
- [ ] The release APK builds without the "release blocked" message.
- [ ] Settings > About > Open-source licences opens and lists libVLC, FFmpeg, libmpv, Media3.
- [ ] The source / relink offer text for the LGPL parts is published (public repo or website) and its link works.

## 2. Signing and updates
- [ ] Release APK is signed with YOUR permanent key. Keep the key and its password backed up: if it is lost, nobody can ever update the app.
- [ ] Every later build uses the SAME key (Android refuses an update signed with another key).
- [ ] Secret `PUBLIC_REPO_TOKEN` is set, so each signed build publishes `version.json` + the APK to the public repo.
- [ ] Build number goes up on every release (the workflow uses the run number).
- [ ] Write a clear "What's new" text when you run the build: users see it on the update card.
- [ ] Test the update once: install build N, publish build N+1, open the app, tap Update now.

## 3. Privacy and safety text
- [ ] Privacy Policy and Terms are in the app (done) AND on a public web page you can link to.
- [ ] Policy matches what the app does (ML Kit eye check, saved stream links stay on the phone).
- [ ] No test logs, keys or personal files inside the APK.

## 4. Device testing (real phone, release APK, not debug)
- [ ] An old phone and a new phone.
- [ ] Music: MP3, M4A, FLAC, a broken file; tap = plays at once.
- [ ] Video: local file, HLS link, YouTube link, subtitles, PiP, background play.
- [ ] Streaming: link is saved in the list with a name and picture.
- [ ] Cast to a TV (Chromecast / DLNA).
- [ ] Vault: PIN, backup, restore.
- [ ] First start without internet, then with internet.

## 5. Sharing
- [ ] Give the APK together with its SHA-256 so people can check it.
- [ ] Tell people to download only from your own link.
- [ ] Keep a changelog (one line per release).
- [ ] Keep the previous APK so you can roll back.

## 6. Law and brand
- [ ] Name and logo are yours (no copied brand).
- [ ] Choose the app licence you want (your code) and keep THIRD_PARTY_NOTICES.md with every build.
- [ ] If you ship to many people or earn money, a lawyer should read the licence list once.
