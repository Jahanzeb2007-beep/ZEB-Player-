# Where this recipe comes from

Copied from https://github.com/mderiano/libvlc-lgpl-android at commit
0436917e68e885360d4e8c4a46cc452f5d635d56 (LGPL-2.1-or-later, see LICENSE here).
It builds VideoLAN's own libVLC 3.7.0 sources (pinned commits in build.sh) without GPL parts.

ZEB changes:
* build.sh adds stub/RendererDiscoverer.java (ZEB's own empty class). The recipe removes the
  GPL class of that name, but flutter_vlc_player needs it to compile.
* build.sh calls check-no-gpl.sh through `bash` (a ZIP upload can lose the executable bit).
* merge_aar.py joins the per-CPU AARs (replaces upstream's scripts/assemble_release.py).

Do not reformat the files in patches/ - `git am` needs them byte for byte.
