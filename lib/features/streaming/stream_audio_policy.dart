/// Makes quiet streams easier to hear, in noisy places too.
///
/// Only the two libmpv engines can do this (they use mpv's audio filters). On the other
/// engines ZEB's existing "Auto Loud" in the player keeps doing the job. Do NOT apply this
/// while Audio Studio effects are active: both would write mpv's "af" chain.
enum QuietBoost { off, gentle, strong }

class StreamAudioPolicy {
  StreamAudioPolicy._();

  /// Value for mpv's `af` property, or null for "leave audio alone".
  static String? mpvFilter(QuietBoost level) => switch (level) {
        QuietBoost.off => null,
        // Evens out loud and quiet parts. Voices come forward without a big jump in volume.
        QuietBoost.gentle => 'lavfi=[dynaudnorm=f=250:g=9:p=0.85:m=6]',
        // For very quiet servers: more lift, plus a limiter so loud parts never crackle.
        QuietBoost.strong =>
          'lavfi=[dynaudnorm=f=150:g=15:p=0.95:m=12,alimiter=limit=0.95]',
      };
}
