// =============================================================================
// ZEB Music Module — Localized Strings (English, Urdu RTL, Hindi)
// Falls back cleanly to English for all other 93 ZEB Player languages.
// =============================================================================

import 'package:flutter/widgets.dart';

class MusicStrings {
  final String lang;
  const MusicStrings(this.lang);

  static MusicStrings of(BuildContext context) {
    final String code = Localizations.localeOf(
      context,
    ).languageCode.toLowerCase();
    if (code.startsWith('ur')) return const MusicStrings('ur');
    if (code.startsWith('hi')) return const MusicStrings('hi');
    return const MusicStrings('en');
  }

  bool get isRtl =>
      lang == 'ur' ||
      lang == 'ar' ||
      lang == 'fa' ||
      lang == 'ps' ||
      lang == 'sd' ||
      lang == 'he';

  String t(String key) {
    final Map<String, String> table = switch (lang) {
      'ur' => _ur,
      'hi' => _hi,
      _ => _en,
    };
    return table[key] ?? _en[key] ?? key;
  }

  static const Map<String, String> _en = <String, String>{
    'musicTab': 'Music',
    'home': 'Home',
    'songs': 'Songs',
    'albums': 'Albums',
    'artists': 'Artists',
    'genres': 'Genres',
    'folders': 'Folders',
    'playlists': 'Playlists',
    'queues': 'Queues',
    'search': 'Search',
    'tools': 'Tools',
    'nowPlaying': 'Now Playing',
    'equalizer': 'Equalizer',
    'sleepTimer': 'Sleep Timer',
    'volumeGuide':
        'Your volume is very high. For your ears, keep it a little lower - the sound is already full and clean.',
    'lyrics': 'Lyrics',
    'tagEditor': 'Tag Editor',
    'songInfo': 'Song Info & Engine',
    'privacyProof': 'Privacy Proof',
    'backupRestore': 'Backup & Restore',
    'libraryHealth': 'Library Health',
    'carMode': 'Car Mode',
    'stopAfterCurrent': 'Stop after this song',
    'addToPlaylists': 'Add to playlists',
    'playNext': 'Play next',
    'addToQueue': 'Add to queue',
    'shuffleAll': 'Shuffle all',
    'scanLibrary': 'Scan music',
    'nothingPlaying': 'Nothing playing',
    'tapSongToPlay': 'Select any track to start offline playback',
    'zeroNetworkClaim': '0 background network requests made by ZEB Music',
    'searchHint': 'Search songs, artists, albums, folders, lyrics...',
    'linearFolders': 'All folders',
    'treeFolders': 'Folder tree',
    'replayGain': 'ReplayGain',
    'crossfade': 'Crossfade',
    'gapless': 'Gapless',
    'deleteConfirmTitle': 'Delete audio file?',
    'undo': 'Undo',
    'save': 'Save',
    'cancel': 'Cancel',
    'internetRadio': 'Internet Radio / Stream URL',
    'usesInternet': 'Uses internet only when you press Play',
  };

  static const Map<String, String> _ur = <String, String>{
    'musicTab': 'موسیقی',
    'home': 'ہوم',
    'songs': 'گانے',
    'albums': 'البمز',
    'artists': 'فنکار',
    'genres': 'اقسام',
    'folders': 'فولڈرز',
    'playlists': 'پلے لسٹس',
    'queues': 'قطاریں',
    'search': 'تلاش',
    'tools': 'ٹولز',
    'nowPlaying': 'ابھی چل رہا ہے',
    'equalizer': 'ایکوالائزر',
    'sleepTimer': 'سلیپ ٹائمر',
    'volumeGuide':
        'آپ کی آواز بہت تیز ہو گئی ہے۔ کانوں کی حفاظت کے لیے تھوڑی کم رکھیں، آواز پہلے ہی بھرپور اور صاف ہے۔',
    'lyrics': 'بول (لِرکس)',
    'tagEditor': 'ٹیگ ایڈیٹر',
    'songInfo': 'گانے اور انجن کی تفصیل',
    'privacyProof': 'پرائیویسی ثبوت',
    'backupRestore': 'بیک اپ اور بحالی',
    'libraryHealth': 'لائبریری کی صحت',
    'carMode': 'کار موڈ',
    'stopAfterCurrent': 'اس گانے کے بعد روکیں',
    'addToPlaylists': 'پلے لسٹس میں شامل کریں',
    'playNext': 'اگلا چلائیں',
    'addToQueue': 'قطار میں شامل کریں',
    'shuffleAll': 'سب شفل کریں',
    'scanLibrary': 'موسیقی اسکین کریں',
    'nothingPlaying': 'کوئی گانا نہیں چل رہا',
    'tapSongToPlay': 'آف لائن چلانے کے لیے کوئی گانا منتخب کریں',
    'zeroNetworkClaim':
        'ZEB موسیقی نے پس منظر میں کوئی نیٹ ورک درخواست نہیں کی',
    'searchHint': 'گانے، فنکار، البم، فولڈر یا بول تلاش کریں...',
    'linearFolders': 'تمام فولڈرز',
    'treeFolders': 'فولڈر ٹری',
    'replayGain': 'ری پلے گین',
    'crossfade': 'کراس فیڈ',
    'gapless': 'بغیر وقفے کے',
    'deleteConfirmTitle': 'آڈیو فائل حذف کریں؟',
    'undo': 'واپس کریں',
    'save': 'محفوظ کریں',
    'cancel': 'منسوخ کریں',
    'internetRadio': 'انٹرنیٹ ریڈیو / اسٹریم لنک',
    'usesInternet': 'صرف آپ کے پلے دبانے پر انٹرنیٹ استعمال ہوتا ہے',
  };

  static const Map<String, String> _hi = <String, String>{
    'musicTab': 'संगीत',
    'home': 'होम',
    'songs': 'गाने',
    'albums': 'एल्बम',
    'artists': 'कलाकार',
    'genres': 'शैलियाँ',
    'folders': 'फ़ोल्डर',
    'playlists': 'प्लेलिस्ट',
    'queues': 'कतारें',
    'search': 'खोजें',
    'tools': 'टूल्स',
    'nowPlaying': 'अभी चल रहा है',
    'equalizer': 'इक्वलाइज़र',
    'sleepTimer': 'स्लीप टाइमर',
    'volumeGuide':
        'आपकी आवाज़ बहुत तेज़ हो गई है। कानों की सुरक्षा के लिए थोड़ी कम रखें, आवाज़ पहले से ही भरपूर और साफ़ है।',
    'lyrics': 'बोल (लिरिक्स)',
    'tagEditor': 'टैग एडिटर',
    'songInfo': 'गाने और इंजन की जानकारी',
    'privacyProof': 'प्राइवेसी प्रमाण',
    'backupRestore': 'बैकअप और रीस्टोर',
    'libraryHealth': 'लाइब्रेरी स्वास्थ्य',
    'carMode': 'कार मोड',
    'stopAfterCurrent': 'इस गाने के बाद रोकें',
    'addToPlaylists': 'प्लेलिस्ट में जोड़ें',
    'playNext': 'अगला चलाएं',
    'addToQueue': 'कतार में जोड़ें',
    'shuffleAll': 'सभी शफ़ल करें',
    'scanLibrary': 'संगीत स्कैन करें',
    'nothingPlaying': 'कुछ भी नहीं चल रहा',
    'tapSongToPlay': 'ऑफ़लाइन चलाने के लिए कोई गाना चुनें',
    'zeroNetworkClaim': 'ZEB म्यूज़िक ने पृष्ठभूमि में 0 नेटवर्क अनुरोध किए',
    'searchHint': 'गाने, कलाकार, एल्बम, फ़ोल्डर या बोल खोजें...',
    'linearFolders': 'सभी फ़ोल्डर',
    'treeFolders': 'फ़ोल्डर ट्री',
    'replayGain': 'रीप्लेगेन',
    'crossfade': 'क्रॉसफ़ेड',
    'gapless': 'गैपलेस',
    'deleteConfirmTitle': 'ऑडियो फ़ाइल हटाएं?',
    'undo': 'पूर्ववत करें',
    'save': 'सहेजें',
    'cancel': 'रद्द करें',
    'internetRadio': 'इंटरनेट रेडियो / स्ट्रीम URL',
    'usesInternet': 'केवल प्ले दबाने पर ही इंटरनेट उपयोग होता है',
  };
}
