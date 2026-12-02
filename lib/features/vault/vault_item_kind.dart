/// What a vault item is. Kept free of Flutter so it can be unit-tested.
enum VaultKind { video, audio, image }

/// The vault index stores a plain text label ('video' is the old default).
/// Anything unknown is treated as a video, so old rows keep working.
VaultKind vaultKindOf(String type) {
  switch (type.toLowerCase()) {
    case 'audio':
    case 'song':
    case 'music':
      return VaultKind.audio;
    case 'image':
    case 'photo':
    case 'picture':
      return VaultKind.image;
    default:
      return VaultKind.video;
  }
}

/// The label saved in the vault index and sent to the native side.
String vaultTypeLabel(VaultKind kind) => kind.name;

/// Where a restored item lands in the gallery (matches the native side).
String vaultRestoreFolder(VaultKind kind) {
  switch (kind) {
    case VaultKind.audio:
      return 'Music/ZEB Player';
    case VaultKind.image:
      return 'Pictures/ZEB Player';
    case VaultKind.video:
      return 'Movies/ZEB Player';
  }
}

/// Small, friendly size text for the vault list.
String vaultSizeText(int bytes) {
  if (bytes <= 0) return '0 KB';
  const kb = 1024, mb = 1024 * 1024, gb = 1024 * 1024 * 1024;
  if (bytes >= gb) return '${(bytes / gb).toStringAsFixed(2)} GB';
  if (bytes >= mb) return '${(bytes / mb).toStringAsFixed(1)} MB';
  if (bytes >= kb) return '${(bytes / kb).round()} KB';
  return '$bytes B';
}
