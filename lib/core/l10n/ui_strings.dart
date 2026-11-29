import 'package:flutter/widgets.dart';

/// Player and library texts (M2). Same idea as [AppStrings]: a map compiled into the
/// app, no files, no network. A language without an entry shows English.
///
/// To translate another language add one entry to [_tr] (same keys, same order as
/// [kUiKeys]). Nothing else needs to change.
const List<String> kUiKeys = <String>[
  'subtitles', 'audioStudio', 'speed', 'sleepTimer', 'timerOff', 'abSetA', 'abSetB',
  'abClear', 'childLock', 'mediaInfo', 'pip', 'subsOn', 'subsOff', 'cannotPlay',
  'enlarged', 'original', 'sleepPaused', 'minShort', 'search', 'allowAccess',
  'noVideos', 'videosCount', 'sdAndStorage',
];

const List<String> _en = <String>[
  'Subtitles', 'Audio Studio', 'Speed', 'Sleep timer', 'Timer off', 'A-B repeat: set A', 'A-B repeat: set B',
  'A-B repeat: clear', 'Child lock', 'Media info', 'Picture-in-picture', 'Subtitles on', 'Subtitles off', 'Cannot play this video',
  'Screen enlarged', 'Original size', 'Sleep timer: paused', 'min', 'Search', 'Allow video access',
  'No videos found', '{n} videos', 'Storage',
];

final Map<String, List<String>> _tr = <String, List<String>>{
  'ur': ['سب ٹائٹلز', 'آڈیو اسٹوڈیو', 'رفتار', 'سلیپ ٹائمر', 'ٹائمر بند', 'A-B دہرائیں: A لگائیں', 'A-B دہرائیں: B لگائیں',
    'A-B دہرائیں: ختم کریں', 'چائلڈ لاک', 'ویڈیو کی معلومات', 'پکچر ان پکچر', 'سب ٹائٹلز آن', 'سب ٹائٹلز آف', 'یہ ویڈیو نہیں چل سکی',
    'اسکرین بڑی ہو گئی', 'اصل سائز', 'سلیپ ٹائمر: روک دیا', 'منٹ', 'تلاش', 'ویڈیوز تک رسائی دیں',
    'کوئی ویڈیو نہیں ملی', '{n} ویڈیوز', 'اسٹوریج'],
  'hi': ['सबटाइटल', 'ऑडियो स्टूडियो', 'गति', 'स्लीप टाइमर', 'टाइमर बंद', 'A-B दोहराएँ: A सेट करें', 'A-B दोहराएँ: B सेट करें',
    'A-B दोहराएँ: हटाएँ', 'चाइल्ड लॉक', 'वीडियो जानकारी', 'पिक्चर-इन-पिक्चर', 'सबटाइटल चालू', 'सबटाइटल बंद', 'यह वीडियो नहीं चल सका',
    'स्क्रीन बड़ी हुई', 'असली आकार', 'स्लीप टाइमर: रोका गया', 'मिनट', 'खोजें', 'वीडियो की अनुमति दें',
    'कोई वीडियो नहीं मिला', '{n} वीडियो', 'स्टोरेज'],
  'ar': ['الترجمة', 'استوديو الصوت', 'السرعة', 'مؤقت النوم', 'إيقاف المؤقت', 'تكرار A-B: تحديد A', 'تكرار A-B: تحديد B',
    'تكرار A-B: مسح', 'قفل الأطفال', 'معلومات الوسائط', 'نافذة عائمة', 'الترجمة مفعّلة', 'الترجمة متوقفة', 'تعذّر تشغيل هذا الفيديو',
    'تم تكبير الشاشة', 'الحجم الأصلي', 'مؤقت النوم: تم الإيقاف', 'د', 'بحث', 'السماح بالوصول إلى الفيديو',
    'لم يتم العثور على فيديوهات', '{n} فيديو', 'التخزين'],
  'fa': ['زیرنویس', 'استودیو صدا', 'سرعت', 'تایمر خواب', 'خاموش', 'تکرار A-B: تعیین A', 'تکرار A-B: تعیین B',
    'تکرار A-B: پاک کردن', 'قفل کودک', 'اطلاعات رسانه', 'تصویر در تصویر', 'زیرنویس روشن', 'زیرنویس خاموش', 'این ویدیو پخش نشد',
    'صفحه بزرگ شد', 'اندازهٔ اصلی', 'تایمر خواب: متوقف شد', 'دقیقه', 'جستجو', 'اجازهٔ دسترسی به ویدیو',
    'ویدیویی پیدا نشد', '{n} ویدیو', 'حافظه'],
  'bn': ['সাবটাইটেল', 'অডিও স্টুডিও', 'গতি', 'স্লিপ টাইমার', 'টাইমার বন্ধ', 'A-B পুনরাবৃত্তি: A সেট', 'A-B পুনরাবৃত্তি: B সেট',
    'A-B পুনরাবৃত্তি: মুছুন', 'চাইল্ড লক', 'মিডিয়া তথ্য', 'পিকচার-ইন-পিকচার', 'সাবটাইটেল চালু', 'সাবটাইটেল বন্ধ', 'এই ভিডিও চালানো যায়নি',
    'স্ক্রিন বড় হয়েছে', 'আসল আকার', 'স্লিপ টাইমার: বিরতি', 'মিনিট', 'খুঁজুন', 'ভিডিওর অনুমতি দিন',
    'কোনো ভিডিও পাওয়া যায়নি', '{n}টি ভিডিও', 'স্টোরেজ'],
  'pa': ['ਸਬਟਾਈਟਲ', 'ਆਡੀਓ ਸਟੂਡੀਓ', 'ਗਤੀ', 'ਸਲੀਪ ਟਾਈਮਰ', 'ਟਾਈਮਰ ਬੰਦ', 'A-B ਦੁਹਰਾਓ: A ਸੈੱਟ ਕਰੋ', 'A-B ਦੁਹਰਾਓ: B ਸੈੱਟ ਕਰੋ',
    'A-B ਦੁਹਰਾਓ: ਹਟਾਓ', 'ਚਾਈਲਡ ਲਾਕ', 'ਮੀਡੀਆ ਜਾਣਕਾਰੀ', 'ਪਿਕਚਰ-ਇਨ-ਪਿਕਚਰ', 'ਸਬਟਾਈਟਲ ਚਾਲੂ', 'ਸਬਟਾਈਟਲ ਬੰਦ', 'ਇਹ ਵੀਡੀਓ ਨਹੀਂ ਚੱਲ ਸਕੀ',
    'ਸਕ੍ਰੀਨ ਵੱਡੀ ਹੋਈ', 'ਅਸਲੀ ਆਕਾਰ', 'ਸਲੀਪ ਟਾਈਮਰ: ਰੋਕਿਆ', 'ਮਿੰਟ', 'ਖੋਜੋ', 'ਵੀਡੀਓ ਦੀ ਇਜਾਜ਼ਤ ਦਿਓ',
    'ਕੋਈ ਵੀਡੀਓ ਨਹੀਂ ਮਿਲੀ', '{n} ਵੀਡੀਓ', 'ਸਟੋਰੇਜ'],
  'es': ['Subtítulos', 'Estudio de audio', 'Velocidad', 'Temporizador de apagado', 'Temporizador desactivado', 'Repetir A-B: fijar A', 'Repetir A-B: fijar B',
    'Repetir A-B: borrar', 'Bloqueo infantil', 'Info del archivo', 'Imagen en imagen', 'Subtítulos activados', 'Subtítulos desactivados', 'No se puede reproducir este vídeo',
    'Pantalla ampliada', 'Tamaño original', 'Temporizador: en pausa', 'min', 'Buscar', 'Permitir acceso a vídeos',
    'No se encontraron vídeos', '{n} vídeos', 'Almacenamiento'],
  'fr': ['Sous-titres', 'Studio audio', 'Vitesse', 'Minuterie de veille', 'Minuterie désactivée', 'Répéter A-B : définir A', 'Répéter A-B : définir B',
    'Répéter A-B : effacer', 'Verrouillage enfant', 'Infos du média', 'Image dans l’image', 'Sous-titres activés', 'Sous-titres désactivés', 'Impossible de lire cette vidéo',
    'Écran agrandi', 'Taille d’origine', 'Minuterie : en pause', 'min', 'Rechercher', 'Autoriser l’accès aux vidéos',
    'Aucune vidéo trouvée', '{n} vidéos', 'Stockage'],
  'de': ['Untertitel', 'Audio-Studio', 'Geschwindigkeit', 'Sleep-Timer', 'Timer aus', 'A-B-Wiederholung: A setzen', 'A-B-Wiederholung: B setzen',
    'A-B-Wiederholung: löschen', 'Kindersicherung', 'Medieninfo', 'Bild-in-Bild', 'Untertitel an', 'Untertitel aus', 'Dieses Video kann nicht abgespielt werden',
    'Bildschirm vergrößert', 'Originalgröße', 'Sleep-Timer: pausiert', 'Min.', 'Suchen', 'Zugriff auf Videos erlauben',
    'Keine Videos gefunden', '{n} Videos', 'Speicher'],
  'pt': ['Legendas', 'Estúdio de áudio', 'Velocidade', 'Temporizador de sono', 'Temporizador desligado', 'Repetir A-B: definir A', 'Repetir A-B: definir B',
    'Repetir A-B: limpar', 'Bloqueio infantil', 'Info da mídia', 'Picture-in-picture', 'Legendas ativadas', 'Legendas desativadas', 'Não foi possível reproduzir este vídeo',
    'Tela ampliada', 'Tamanho original', 'Temporizador: pausado', 'min', 'Pesquisar', 'Permitir acesso a vídeos',
    'Nenhum vídeo encontrado', '{n} vídeos', 'Armazenamento'],
  'ru': ['Субтитры', 'Аудиостудия', 'Скорость', 'Таймер сна', 'Таймер выключен', 'Повтор A-B: задать A', 'Повтор A-B: задать B',
    'Повтор A-B: сбросить', 'Детский замок', 'О медиафайле', 'Картинка в картинке', 'Субтитры включены', 'Субтитры выключены', 'Не удаётся воспроизвести видео',
    'Экран увеличен', 'Исходный размер', 'Таймер сна: пауза', 'мин', 'Поиск', 'Разрешить доступ к видео',
    'Видео не найдены', 'Видео: {n}', 'Память'],
  'tr': ['Altyazılar', 'Ses Stüdyosu', 'Hız', 'Uyku zamanlayıcısı', 'Zamanlayıcı kapalı', 'A-B tekrarı: A’yı ayarla', 'A-B tekrarı: B’yi ayarla',
    'A-B tekrarı: temizle', 'Çocuk kilidi', 'Medya bilgisi', 'Pencere içinde pencere', 'Altyazılar açık', 'Altyazılar kapalı', 'Bu video oynatılamıyor',
    'Ekran büyütüldü', 'Orijinal boyut', 'Uyku zamanlayıcısı: duraklatıldı', 'dk', 'Ara', 'Video erişimine izin ver',
    'Video bulunamadı', '{n} video', 'Depolama'],
  'id': ['Subtitel', 'Studio Audio', 'Kecepatan', 'Timer tidur', 'Timer mati', 'Ulangi A-B: setel A', 'Ulangi A-B: setel B',
    'Ulangi A-B: hapus', 'Kunci anak', 'Info media', 'Picture-in-picture', 'Subtitel aktif', 'Subtitel nonaktif', 'Video ini tidak dapat diputar',
    'Layar diperbesar', 'Ukuran asli', 'Timer tidur: dijeda', 'mnt', 'Cari', 'Izinkan akses video',
    'Video tidak ditemukan', '{n} video', 'Penyimpanan'],
  'zh': ['字幕', '音频工作室', '速度', '睡眠定时', '定时关闭', 'A-B 循环：设置 A 点', 'A-B 循环：设置 B 点',
    'A-B 循环：清除', '儿童锁', '媒体信息', '画中画', '字幕已开启', '字幕已关闭', '无法播放此视频',
    '屏幕已放大', '原始大小', '睡眠定时：已暂停', '分钟', '搜索', '允许访问视频',
    '未找到视频', '{n} 个视频', '存储'],
  'ja': ['字幕', 'オーディオスタジオ', '速度', 'スリープタイマー', 'タイマーオフ', 'A-B リピート：A を設定', 'A-B リピート：B を設定',
    'A-B リピート：解除', 'チャイルドロック', 'メディア情報', 'ピクチャーインピクチャー', '字幕オン', '字幕オフ', 'この動画を再生できません',
    '画面を拡大しました', '元のサイズ', 'スリープタイマー：一時停止', '分', '検索', '動画へのアクセスを許可',
    '動画が見つかりません', '{n} 本の動画', 'ストレージ'],
  'ko': ['자막', '오디오 스튜디오', '재생 속도', '취침 타이머', '타이머 끄기', 'A-B 반복: A 설정', 'A-B 반복: B 설정',
    'A-B 반복: 해제', '자녀 보호 잠금', '미디어 정보', '화면 속 화면', '자막 켜짐', '자막 꺼짐', '이 동영상을 재생할 수 없습니다',
    '화면 확대됨', '원래 크기', '취침 타이머: 일시정지', '분', '검색', '동영상 접근 허용',
    '동영상을 찾을 수 없습니다', '동영상 {n}개', '저장소'],
  'it': ['Sottotitoli', 'Studio audio', 'Velocità', 'Timer di spegnimento', 'Timer disattivato', 'Ripeti A-B: imposta A', 'Ripeti A-B: imposta B',
    'Ripeti A-B: cancella', 'Blocco bambini', 'Info sul file', 'Picture-in-picture', 'Sottotitoli attivi', 'Sottotitoli disattivati', 'Impossibile riprodurre questo video',
    'Schermo ingrandito', 'Dimensione originale', 'Timer: in pausa', 'min', 'Cerca', 'Consenti accesso ai video',
    'Nessun video trovato', '{n} video', 'Archiviazione'],
};

/// Text used by the player and the library.
class UiStrings {
  UiStrings(this.locale);
  final Locale locale;

  static UiStrings of(BuildContext context) =>
      UiStrings(Localizations.localeOf(context));

  /// Codes that have their own player/library text (the rest show English).
  static Set<String> get translatedCodes => {'en', ..._tr.keys};

  String _t(String key) {
    final i = kUiKeys.indexOf(key);
    if (i < 0) return key;
    final v = _tr[locale.languageCode];
    return (v != null && i < v.length) ? v[i] : _en[i];
  }

  String get subtitles => _t('subtitles');
  String get audioStudio => _t('audioStudio');
  String get speed => _t('speed');
  String get sleepTimer => _t('sleepTimer');
  String get timerOff => _t('timerOff');
  String get abSetA => _t('abSetA');
  String get abSetB => _t('abSetB');
  String get abClear => _t('abClear');
  String get childLock => _t('childLock');
  String get mediaInfo => _t('mediaInfo');
  String get pip => _t('pip');
  String get subsOn => _t('subsOn');
  String get subsOff => _t('subsOff');
  String get cannotPlay => _t('cannotPlay');
  String get enlarged => _t('enlarged');
  String get original => _t('original');
  String get sleepPaused => _t('sleepPaused');
  String get minShort => _t('minShort');
  String get search => _t('search');
  String get allowAccess => _t('allowAccess');
  String get noVideos => _t('noVideos');
  String get storage => _t('sdAndStorage');
  String videosCount(int n) => _t('videosCount').replaceAll('{n}', '$n');
}
