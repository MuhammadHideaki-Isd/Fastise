# Fastise

Aplikasi Flutter *local-first* untuk mencatat jadwal _intermittent fasting_, memantau sesi aktif secara akurat berbasis *timestamp*, menjaga konsistensi mingguan & hidrasi harian, serta menampilkan status langsung di layar utama HP Android melalui *expressive Home Screen Widget*.

Fastise dikembangkan sebagai proyek UJIKOM. Aplikasi ini **bukan alat medis** dan tidak memberikan diagnosis atau rekomendasi kesehatan.

## Fitur Utama

- **Chronograph Home Dashboard** — dial timer *60-tick bezel* ber-isolasi `RepaintBoundary`, 3 indikator *equalizer* (*Started* yang dapat disesuaikan, *Target end*, *Completed*), *borderless Mon–Sun Weekly Rhythm strip*, kartu sorotan ganda (*Today's Plan* & *Weekly Summary*), serta *Sculpted Bezier Dock* dengan tombol aksi cepat di tengah.
- **Preset & Custom Plan** — pilihan preset `14:10`, `16:8`, `18:6`, `20:4`, ditambah jadwal kustom interaktif (`12:12` hingga `23:1`).
- **Timer Berbasis Timestamp & Adjust Start Time** — durasi selalu dihitung ulang dari `startAt` sehingga tetap akurat setelah aplikasi ditutup, perangkat terkunci, maupun direstart. Jam mulai juga dapat dimundurkan jika pengguna lupa menekan *Start* tepat waktu.
- **Daily Hydration Tracker** — pencatat minum air harian (`+250 ml` per kapsul menuju target `2000 ml`) yang otomatis direset saat berganti hari lokal.
- **Progress & Editorial History** — metrik Bento 3-kolom, lencana *streak* harian, grafik batang 7/30 hari dengan garis referensi target jadwal, riwayat dikelompokkan per tanggal, detail sesi, serta penghapusan sesi tunggal (*Delete session*).
- **Splash Screen & First-Time User Guide** — animasi pembuka beridentitas *Obsidian & Soft Sage Mint* dan panduan 3 langkah saat pertama kali membuka aplikasi (dapat dibuka ulang dari *Profile → App guide*).
- **Android Home Screen Widget ("Fasty")** — widget native Android (`AppWidgetProvider` Kotlin + `Chronometer` live, ukuran adaptif `2x2` & `4x2`) dalam 4 mood ekspresif (*Idle*, *Fasting*, *Goal Reached*, *Done Today*) yang tersinkronisasi otomatis.
- **Demo Mode Siap Presentasi** — tombol *Load sample data (Demo)* di halaman *Profile* untuk menampilkan contoh riwayat 6 hari secara instan saat demonstrasi, serta *Reset all data* untuk membersihkan seluruh data perangkat.

## Desain & Performa Ringan

- **Palet:** *Obsidian Charcoal* (`#121413`), *Beveled Dark Surface* (`#1B1F1D`), *Soft Sage Mint* (`#63B995`), dan *Warm Sand* (`#D9B382`).
- **Tipografi Lokal (100% Offline):** `Sora` untuk heading & angka tabular + `DM Sans` untuk teks UI, dibundel langsung di `assets/fonts/`.
- **Arsitektur Render Ringan:** Tanpa `BackdropFilter` blur pada *scroll view*, isolasi `RepaintBoundary` pada kanvas kustom, penghentian otomatis *UI ticker* 1 detik saat aplikasi di latar belakang, serta penghormatan terhadap preferensi *Reduced Motion* sistem.

## Struktur Proyek

```text
lib/
  app/
    app.dart                 # AppShell, LaunchCoordinator & Sculpted Bezier Dock
    theme/                   # Token warna (AppColors) & tema gelap (AppTheme)
  features/
    fasting/
      application/           # FastingController & FastingScope
      data/                  # FastingRepository (SharedPreferences)
      domain/                # FastingPlan, FastingSession, FastingStats
      presentation/          # PlanSelection, SessionSummary, SessionDetails, Tile
    home/presentation/       # HomeScreen, Chronograph Timer, WeekStrip, WaterTracker
    onboarding/presentation/ # SplashScreen & 3-step OnboardingScreen
    progress/presentation/   # Statistik 7/30 hari & grafik batang ber-target line
    history/presentation/    # Riwayat sesi ber-timeline tanggal
    profile/presentation/    # Preferensi jadwal, preview widget, panduan, demo & reset
    widget/data/             # HomeWidgetSync (MethodChannel -> Android AppWidget)
  shared/
    utils/                   # Formatter tanggal & durasi
    widgets/                 # AmbientBackdrop, BeveledCard, StatCard, Logo & FastyMascot
android/app/src/main/        # FastiseWidgetProvider.kt & XML layout/vector widget
test/                        # 81 unit, widget, layout, onboarding & acceptance tests
```

## Menjalankan & Menguji

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## Privasi & Disclaimer

- Seluruh data disimpan secara lokal di perangkat melalui `shared_preferences` tanpa akun, server, analitik, atau iklan.
- Fastise adalah alat pencatat kebiasaan pribadi, bukan layanan atau saran medis.
