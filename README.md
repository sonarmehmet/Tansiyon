# Tansiyon Takip (Flutter, Android APK)

2 haftalık kan basıncı + nabız takibi: günde sabah/akşam ölçüm, otomatik durum (Normal / Sınırda / Yüksek),
özet, hafta karşılaştırması, grafik, doktora göndermek için rapor kopyalama. Tamamen çevrimdışı; veriler telefonda kalır.

## APK üretme (bilgisayarında Flutter kuruluyken)

```bash
# 1) Boş bir Flutter projesi oluştur (android/ klasörü için)
flutter create --org com.tansiyon --project-name tansiyon_takip tansiyon_takip_app
# 2) Bu klasördeki lib/, test/ ve pubspec.yaml dosyalarını o projenin üzerine kopyala
# 3) Derle
cd tansiyon_takip_app
flutter pub get
flutter build apk --release
```

APK: `build/app/outputs/flutter-apk/app-release.apk`
Telefona gönderip kur (Ayarlar > "Bilinmeyen kaynaklardan yüklemeye izin ver").

Uygulama adını değiştirmek için `android/app/src/main/AndroidManifest.xml` içinde `android:label="Tansiyon Takip"`.

## Testler
`flutter test` (test/logic_test.dart: eşik sınıflandırma, biçimlendirme, JSON).
