import '../owner_info/owner_info_page.dart';
import 'pin_gate.dart';

/// Interface text for the Owner Info page and the PIN screens.
/// English, Urdu and Hindi are written out; every other language shows English
/// (the layout direction still follows the app language).
OwnerInfoLabels ownerInfoLabelsFor(String languageCode) {
  switch (languageCode) {
    case 'ur':
      return const OwnerInfoLabels(
        title: 'مالک کی معلومات',
        name: 'نام',
        phone1: 'فون 1',
        phone2: 'فون 2',
        dateOfBirth: 'تاریخِ پیدائش (YYYY-MM-DD)',
        maskedId: 'شناختی نمبر (چھپا ہوا)',
        notes: 'نوٹس',
        edit: 'ترمیم',
        save: 'محفوظ کریں',
        cancel: 'منسوخ',
        retry: 'دوبارہ کوشش کریں',
        saved: 'معلومات محفوظ ہو گئیں۔',
        notProvided: 'درج نہیں',
        privacyNote: 'صرف اس فون میں، انکرپٹ کر کے محفوظ ہے۔',
        nameTooLong: 'نام 80 حروف سے زیادہ نہیں ہو سکتا۔',
        phoneInvalidCharacters: 'فون نمبر میں غلط حروف ہیں۔',
        phoneInvalidLength: 'فون نمبر میں 7 سے 16 ہندسے ہونے چاہییں۔',
        dateInvalidFormat: 'تاریخ YYYY-MM-DD شکل میں لکھیں۔',
        dateInvalid: 'درست تاریخ لکھیں۔',
        dateInFuture: 'تاریخِ پیدائش مستقبل کی نہیں ہو سکتی۔',
        maskedIdInvalidCharacters:
            'نمبر میں صرف ہندسے، X اور ہائفن ہو سکتے ہیں۔',
        maskedIdInsufficientMasking:
            'نمبر میں کم از کم 6 بڑے X لگاتار ہونے چاہییں۔',
        maskedIdTooManyDigits: 'نمبر میں 9 سے زیادہ ہندسے نہیں ہو سکتے۔',
        notesTooLong: 'نوٹس 500 حروف سے زیادہ نہیں ہو سکتے۔',
        saveError: 'معلومات محفوظ نہیں ہو سکیں۔ دوبارہ کوشش کریں۔',
        loadError: 'مالک کی معلومات لوڈ نہیں ہو سکیں۔',
      );
    case 'hi':
      return const OwnerInfoLabels(
        title: 'मालिक की जानकारी',
        name: 'नाम',
        phone1: 'फ़ोन 1',
        phone2: 'फ़ोन 2',
        dateOfBirth: 'जन्म तिथि (YYYY-MM-DD)',
        maskedId: 'पहचान संख्या (छिपी हुई)',
        notes: 'नोट्स',
        edit: 'बदलें',
        save: 'सेव करें',
        cancel: 'रद्द करें',
        retry: 'फिर कोशिश करें',
        saved: 'जानकारी सेव हो गई।',
        notProvided: 'दर्ज नहीं',
        privacyNote: 'सिर्फ़ इसी फ़ोन में, एन्क्रिप्ट करके रखी जाती है।',
        nameTooLong: 'नाम 80 अक्षरों से ज़्यादा नहीं हो सकता।',
        phoneInvalidCharacters: 'फ़ोन नंबर में ग़लत अक्षर हैं।',
        phoneInvalidLength: 'फ़ोन नंबर में 7 से 16 अंक होने चाहिए।',
        dateInvalidFormat: 'तारीख़ YYYY-MM-DD रूप में लिखें।',
        dateInvalid: 'सही तारीख़ लिखें।',
        dateInFuture: 'जन्म तिथि भविष्य की नहीं हो सकती।',
        maskedIdInvalidCharacters:
            'संख्या में सिर्फ़ अंक, X और हाइफ़न हो सकते हैं।',
        maskedIdInsufficientMasking:
            'संख्या में कम से कम 6 बड़े X लगातार होने चाहिए।',
        maskedIdTooManyDigits: 'संख्या में 9 से ज़्यादा अंक नहीं हो सकते।',
        notesTooLong: 'नोट्स 500 अक्षरों से ज़्यादा नहीं हो सकते।',
        saveError: 'जानकारी सेव नहीं हो सकी। फिर कोशिश करें।',
        loadError: 'मालिक की जानकारी लोड नहीं हो सकी।',
      );
    default:
      return const OwnerInfoLabels();
  }
}

PinGateLabels pinGateLabelsFor(String languageCode) {
  switch (languageCode) {
    case 'ur':
      return const PinGateLabels(
        createPinTitle: 'پن بنائیں',
        confirmPinTitle: 'پن کی تصدیق کریں',
        enterPinTitle: 'پن درج کریں',
        pinsDoNotMatch: 'پن آپس میں نہیں ملتے۔ دوبارہ کوشش کریں۔',
        wrongPin: 'غلط پن۔ دوبارہ کوشش کریں۔',
        tooManyAttempts: 'دوبارہ کوشش {time} بعد کریں',
        pinLengthError: 'پن 4 سے 6 ہندسوں کا ہونا چاہیے۔',
        pinSameDigitsError: 'پن کے تمام ہندسے ایک جیسے نہیں ہو سکتے۔',
        pinSequenceError:
            'پن سلسلہ وار ہندسوں (جیسے 1234 یا 4321) کا نہیں ہو سکتا۔',
        unlock: 'کھولیں',
        continueLabel: 'جاری رکھیں',
        recoveryKeyTitle: 'آپ کی ریکوری کلید',
        recoveryKeyWarning:
            'یہ صرف ایک بار دکھائی جاتی ہے۔ اسے لکھ کر محفوظ رکھیں۔ اگر آپ پن اور یہ کلید دونوں کھو دیں تو چھپا ہوا ڈیٹا واپس نہیں مل سکے گا۔',
        copy: 'کاپی',
        copied: 'کاپی ہو گئی',
        savedRecoveryKey: 'میں نے ریکوری کلید محفوظ کر لی ہے',
        done: 'مکمل',
        forgotPin: 'پن بھول گئے؟',
        genericError: 'کچھ غلط ہو گیا۔ دوبارہ کوشش کریں۔',
        biometricUnlock: 'بائیومیٹرک سے کھولیں',
        enableBiometricTitle: 'بائیومیٹرک ان لاک فعال کریں؟',
        enableBiometricMessage:
            'Vault کھولنے کے لیے فون کا فنگر پرنٹ یا چہرہ استعمال کریں۔ PIN متبادل کے طور پر دستیاب رہے گا۔',
        enableBiometric: 'فعال کریں',
        notNow: 'ابھی نہیں',
      );
    case 'hi':
      return const PinGateLabels(
        createPinTitle: 'पिन बनाएँ',
        confirmPinTitle: 'पिन की पुष्टि करें',
        enterPinTitle: 'पिन डालें',
        pinsDoNotMatch: 'पिन आपस में नहीं मिलते। फिर से कोशिश करें।',
        wrongPin: 'ग़लत पिन। फिर से कोशिश करें।',
        tooManyAttempts: '{time} बाद फिर कोशिश करें',
        pinLengthError: 'पिन 4 से 6 अंकों का होना चाहिए।',
        pinSameDigitsError: 'पिन के सारे अंक एक जैसे नहीं हो सकते।',
        pinSequenceError:
            'पिन क्रमवार अंकों (जैसे 1234 या 4321) का नहीं हो सकता।',
        unlock: 'खोलें',
        continueLabel: 'जारी रखें',
        recoveryKeyTitle: 'आपकी रिकवरी कुंजी',
        recoveryKeyWarning:
            'यह सिर्फ़ एक बार दिखाई जाती है। इसे लिखकर सुरक्षित रखें। अगर आप पिन और यह कुंजी दोनों खो दें तो छिपा हुआ डेटा वापस नहीं मिल सकेगा।',
        copy: 'कॉपी',
        copied: 'कॉपी हो गई',
        savedRecoveryKey: 'मैंने रिकवरी कुंजी सुरक्षित कर ली है',
        done: 'पूरा हुआ',
        forgotPin: 'पिन भूल गए?',
        genericError: 'कुछ गड़बड़ हो गई। फिर से कोशिश करें।',
        biometricUnlock: 'बायोमेट्रिक से खोलें',
        enableBiometricTitle: 'बायोमेट्रिक अनलॉक चालू करें?',
        enableBiometricMessage:
            'Vault खोलने के लिए फ़ोन का फ़िंगरप्रिंट या चेहरा इस्तेमाल करें। PIN विकल्प के रूप में उपलब्ध रहेगा।',
        enableBiometric: 'चालू करें',
        notNow: 'अभी नहीं',
      );
    default:
      return const PinGateLabels();
  }
}
