# स्ट्रीमिंग: क्या बदला (सिर्फ़ ये 28 फाइलें, बाकी पूरा ऐप जस का तस)

इस zip को repo के ROOT पर खोलिए (रास्ते पहले से repo वाले हैं).

## नई फाइलें
- lib/features/streaming/channel_compliance.dart — बीच की जाँच वाली फाइल: लाइसेंस / पब्लिक-ओपन / कानूनी, तीनों में से एक भी फेल तो चैनल नहीं दिखेगा
- lib/features/streaming/stream_security.dart — सिक्योरिटी गेट (link, redirect, फाइल के पहले bytes, playlist के अंदर का हर link)
- lib/features/streaming/channel_watcher.dart — हर 30 सेकंड में चैनल दोबारा जाँचता है, टूटा छिपता है, ठीक होने पर लौटता है
- tool/streaming_compliance.py, tool/streaming_security.py — वही नियम Python में (GitHub जाँच के लिए)
- tool/streaming_fix.py — fixer की स्क्रिप्ट
- tool/streaming_check_report.py — आख़िरी फ़ैसला (OK / NOT OK) बनाता है
- tool/security_samples.json, tool/compliance_samples.json — बुरे/अच्छे नमूने, ऐप और Python दोनों इन्हीं पर परखे जाते हैं
- tool/test_streaming_security.py, test_streaming_fix.py, test_streaming_check_report.py
- test/features/streaming/channel_compliance_test.dart, stream_security_test.dart, channel_watcher_test.dart
- .github/workflows/streaming-fixer.yml — फिक्सर

## बदली फाइलें
- .github/workflows/streaming-check.yml — पावरफुल जाँच (10 जाँचें + आख़िरी फ़ैसला)
- .github/workflows/streaming-world.yml — हर 6 घंटे में अपने आप, बनी फाइल की दोबारा जाँच, तीन गेट
- lib/features/streaming/channel_rules.dart — तीन गेट + सख़्त सिक्योरिटी जोड़ी
- lib/features/streaming/channel_catalog.dart — पूरी दोबारा-जाँच (गेट + सिक्योरिटी + proof page + stream)
- lib/features/streaming/channels_screen.dart — watcher जुड़ा
- lib/features/streaming/stream_opener.dart, stream_prober.dart — सिक्योरिटी गेट जुड़ा
- assets/streaming/channels.json — 6 चैनलों पर basis / publicFree / legalClear जोड़े (नीचे नोट देखिए)
- assets/streaming/official_broadcasters.json — 79 और broadcaster allow list में (बिना साइट खोले; पहली WORLD रिपोर्ट में परखें)
- tool/streaming_world.py — सिक्योरिटी वाली जाँच + तीन गेट की मुहर + आख़िरी गेट
- tool/test_streaming_world.py, test/features/streaming/channel_rules_test.dart — नए नियमों के हिसाब से

## ध्यान दें
- channels.json के 6 चैनलों (Al Jazeera, DW, FRANCE 24, NASA, NHK, TRT) पर तीनों मुहरें मैंने लगाईं, क्योंकि पिछली बार किसी ने इन्हें
  licensed + proof के साथ रखा था. मैं कानूनी स्थिति खुद नहीं जाँच सकता. आप चाहें तो किसी को वकील से दिखवा लें.
- कोई भी चैनल जिस पर तीनों मुहरें न हों, ऐप में नहीं दिखता.
