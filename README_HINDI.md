# SR TRACTOR STOCK MANAGER — Android APK build package

इस पैकेज में शुरुआती Flutter ऐप का source और GitHub Actions से APK बनाने की workflow है। APK इस ZIP के अंदर पहले से बना हुआ नहीं है; GitHub पर build चलाने के बाद मिलेगा।

## इस version में
- Supabase email/password login
- Shared cloud stock database
- Tractor manual entry, stock dashboard, search और delivery action
- Duplicate chassis रोकने के लिए database unique constraint

## अभी शामिल नहीं
Camera OCR, Excel/PDF export, WhatsApp share, Drive backup, offline sync और Windows installer अभी इस starter version में नहीं हैं।

## APK बनाने का आसान तरीका (GitHub)
1. GitHub पर sign in करें और नया **Public** या **Private** repository बनाएं, नाम `sr-tractor-stock-manager` रखें।
2. इस ZIP को extract करके इसके अंदर की सभी files/folders repository में upload करें। `.github/workflows/build-apk.yml` भी upload होना चाहिए।
3. Repository में **Actions** tab खोलें। पहली बार workflow enable करने का prompt आए तो enable करें।
4. **Build Android APK** workflow चुनें और **Run workflow** दबाएं।
5. Build पूरा होने पर उसी run के नीचे **Artifacts** में `SR-Tractor-Stock-Manager-APK` मिलेगा। उसे download करके ZIP खोलें; उसमें `app-release.apk` होगा।
6. APK अपने Android फोन में खोलकर install करें। जरूरत पड़े तो Android Settings में उस source से app install की अनुमति दें।

## Supabase
ऐप में आपका Project URL और publishable key configure है। Publishable key app में इस्तेमाल के लिए है; कभी भी `secret` या `service_role` key ऐप में न डालें। Authentication > Users में बनाया गया email/password ही login में इस्तेमाल होगा।

## सुरक्षा
यह starter app है, पूर्ण production release नहीं। अभी database policy authenticated users को साझा stock access देती है। इसे केवल भरोसेमंद लोगों के साथ इस्तेमाल करें। अलग-अलग staff accounts/roles, audit history और production security review आगे करना चाहिए।
