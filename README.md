# MollyFinans

Gelirini, giderini ve aboneliklerini tek yerde gösteren Türkçe Android uygulaması.

## Neler yapar?
- Gelir ve giderleri kaydeder, aylık ve yıllık toplamları gösterir.
- Aboneliklerin yılda ne kadar tuttuğunu hesaplar.
- Yaklaşan ödemeleri listeler.
- Kayıtları yedek dosyasına kaydeder ve geri yükler.
- Telefonda ve tablette çalışır; her cihazın kayıtları ayrıdır.

## Kurulum
[Releases](../../releases) sayfasından en yeni `.apk` dosyasını indir ve aç. Android, bu kaynaktan yükleme için izin isteyebilir.

## Gizlilik
Kayıtlar yalnızca cihazda durur; bu depoda kimsenin finansal verisi yoktur. v0.1.0 internete bağlanmaz. Yedek dosyası **şifresizdir**, güvendiğin bir yerde sakla.

## Geliştirme
Flutter 3.50.4 gerekir.

```
flutter pub get
flutter test
flutter run
```

Tarayıcıda açılan sürüm yalnızca önizlemedir: örnek veri gösterir ve kayıt tutmaz.

## Yol haritası
- v0.2.0: 12 aylık tahmin, taksit, döviz, grafikler
- v0.3.0: şifreli Drive yedeği, bildirim, parmak izi kilidi
