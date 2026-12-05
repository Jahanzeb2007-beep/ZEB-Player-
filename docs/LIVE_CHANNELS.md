# ZEB Player — Live Channels اور Stream Network

## ایپ میں کیا ہے
Network ٹیب میں اوپر دو بٹن ہیں:

- **Stream**: کوئی بھی لنک پیسٹ کریں (YouTube، HLS، DASH، MP4، RTSP، RTMP، UDP، M3U فہرست، Dropbox/Drive/GitHub کے شیئر لنک)۔ لنک کی قسم ٹائپ کرتے ہی پہچان لی جاتی ہے۔ کئی لنکس والا پورا میسج پیسٹ کریں تو چننے یا فہرست میں کھولنے کا آپشن آتا ہے۔
- **Channels**: وہ چینل جو **ابھی لائیو** ہیں، ملک کے جھنڈے اور کیٹیگری کے لوگو کے ساتھ، سرچ، فلٹر، پسندیدہ اور حال میں دیکھے ہوئے۔ چینل YouTube کے اپنے سرکاری پلیئر میں کھلتا ہے مگر اسکرین ZEB کی اپنی لگتی ہے۔

## ڈیٹا کہاں سے آتا ہے
ایپ صرف یہ ایک فائل پڑھتی ہے (ہر 30 منٹ بعد GitHub خود اپڈیٹ کرتا ہے):

    https://raw.githubusercontent.com/Jahanzeb2007-beep/zeb-live-hub-/main/data/live_now.json

یہ لنک `lib/features/live/live_service.dart` میں `LiveConfig.url` ہے۔ بدلنا ہو تو صرف وہی ایک لائن بدلیں۔

## اصل (master) JSON کہاں ڈالنی ہے
ZEB Player کے repo میں **کچھ نہیں** ڈالنا۔ اپنی **zeb-live-hub-** repo میں یہ فائل بدلیں:

    data/master_channels.json

شکل:

    {
      "channels": [
        { "name": "Geo News", "url": "https://www.youtube.com/@geonews", "country": "pakistan", "category": "NEWS" },
        { "name": "Kids Tv Urdu", "url": "https://www.youtube.com/@kidstvurdunazamforkids", "country": "Pakistan", "category": "kids", "logo": "https://.../logo.png" }
      ]
    }

- `name`، `url`، `country`، `category` ضروری ہیں۔ `logo` (تصویر کا https لنک)، `language`، `hide_in`، `show_in` اختیاری ہیں۔
- **ملک اور کیٹیگری جیسے مرضی لکھیں**: `pakistan`، `PAKISTAN`، `Pakistan`، `PK`، `پاکستان` سب ایک ہی ملک بنتے ہیں اور ایک ہی جھنڈا آتا ہے۔ `news`، `NEWS`، `News` ایک ہی کیٹیگری ہیں۔ `sport` اور `Sports` ایک ہیں؛ `cartoons`، `kids` اور `children` ایک ہیں۔
- بالکل نئی کیٹیگری لکھیں (مثلاً "Urdu Fairy Tales") تو وہ اپنے نام اور اپنے رنگ کے ساتھ خود آ جاتی ہے۔
- جھنڈا ملک کے کوڈ سے خود بنتا ہے (تصویریں نہیں چاہییں)۔ جس ملک کا نام نہ پہچانا جائے (مثلاً "Other") اس کے ساتھ 🌐 آتا ہے۔
- چینل کا لوگو: `logo` نہ ہو تو اسٹریم کی لائیو پریویو تصویر اور نام کا پہلا حرف دکھایا جاتا ہے۔

## ٹیسٹ کیسے کریں
چینل تبھی نظر آتا ہے جب وہ **لائیو** ہو اور embed ہو سکے۔ ابھی master میں 3 چینل ہیں اور آخری رن میں `live 0` تھا، اس لیے Channels میں "ابھی کوئی چینل لائیو نہیں" نظر آئے گا۔ یہ خرابی نہیں۔ لائیو چینل ڈالیں، 30 منٹ کے رن کا انتظار کریں یا Actions میں "Run workflow" دبائیں، پھر ایپ میں نیچے کھینچ کر ریفریش کریں۔

## جو سسٹم ہٹایا گیا
پرانی IPTV/چینل لسٹ (catalogue، rules، compliance، watcher، 3 JSON فہرستیں) اور ان کے Python ٹولز۔ `tool/clean_removed_features.sh` بلڈ کے وقت انہیں خود ہٹا دیتا ہے۔ تین workflow فائلیں (`streaming-check.yml`، `streaming-fixer.yml`، `streaming-world.yml`) اور `streaming-check.yml.txt` GitHub پر ہاتھ سے delete کریں۔

## جانچ کا workflow
Actions میں **ZEB Player - LIVE CHANNELS CHECK** چلائیں (فائل `.github/workflows/zeb-live-channels-check.yml`، اسے GitHub پر ہاتھ سے بنانا ہے کیونکہ zip workflow فائلیں نہیں بدلتی)۔ یہ اصل live_now.json ڈاؤن لوڈ کر کے ایپ کے اصل کوڈ سے پڑھتا ہے، روبوٹ کا زندہ ہونا، master کی spelling اور تصویریں دیکھتا ہے، اور آخر میں ✅ OK یا ❌ FAIL دیتا ہے۔ پوری رپورٹ run کے Summary میں اور `live-channels-report` artifact میں ملتی ہے۔
