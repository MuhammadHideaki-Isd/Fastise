# Rencana Peningkatan Animasi Konstelasi & Unifikasi UI "Bone & Forest"

## Deskripsi Tujuan

Saat ini hanya [home_screen.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/home/presentation/home_screen.dart) yang telah menerapkan bahasa desain **Withings+ Editorial (Bone & Forest)**—lengkap dengan tipografi *display* `Sora`, kartu Bento berwarna pastel lembut, bayangan halus (`AppColors.shadow`), kapsul interaktif, dan pegas taktil (`TactileScale`). Sebaliknya:
1. **Lingkaran utama di Home ([fasting_hero_card.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/home/presentation/widgets/fasting_hero_card.dart))** terlihat hampir statis karena sudut ke-126 partikel bokeh terkunci di tempat, belum memiliki busur *progress* bercahaya (*comet trail*), aura tengahnya sangat tipis, dan gelombang *ripple* selalu berawal dari jam 12 (bukan dari titik sentuhan jari).
2. **Tiga tab utama lainnya (`Progress`, `History`, `Profile`) serta seluruh sub-screen (`PlanSelection`, `Month`, `Weight`, `Notifications`, `Auto-start`, `Ramadan`, `EditSession`, `SessionSummary`, `Onboarding`, `Splash`)** masih memakai tampilan *wireframe* datar generasi lama—bahkan beberapa komponen memiliki parameter `icon` yang tidak pernah dirender sama sekali di layar.

Rencana ini menghadirkan:
- **Living Orbital Constellation + Comet Arc** pada lingkaran utama agar tampak hidup, mewah, dan nyaman dipandang di setiap kondisi (*Idle*, *Active Fasting*, dan *Target Reached*).
- **Unifikasi UI & Motion 100% Aplikasi** ke standar editorial `HomeScreen` di bawah tema terang **Bone & Forest**, lengkap dengan transisi halaman yang mulus, indikator navigasi bawah yang hidup, serta grafik interaktif.

---

## User Review Required

> [!IMPORTANT]
> **Kompatibilitas Penuh terhadap Seluruh Pengujian & Aksesibilitas**
> - Semua animasi orbital berkelanjutan tetap menghormati `AmbientMotionScope` dan pengaturan sistem **Reduce Motion** (`AppMotion.reduceMotion(context)`), sehingga hemat baterai saat tab tidak aktif (`TickerMode`) dan ramah aksesibilitas.
> - Seluruh tata letak baru dirancang aman dari *overflow* pada layar kecil (`320×568`) hingga perbesaran teks `1.6x` sesuai standar pengujian [layout_test.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/test/layout_test.dart) dan [onboarding_test.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/test/onboarding_test.dart).

---

## Arsitektur Sistem Desain & Animasi

```mermaid
flowchart TD
    Theme["Bone & Forest Tokens (app_colors.dart & app_motion.dart)"] --> Kit["Editorial UI Kit Baru (editorial_surfaces.dart & app_page_route.dart)"]
    Theme --> Shell["AppShell Polish (AmbientBackdrop + Pill Nav Indicator)"]
    Theme --> Hero["Living Orbital Constellation + Comet Arc (fasting_hero_card.dart)"]
    Kit --> Tabs["3 Tab Utama: Progress, History, Profile"]
    Kit --> SubScreens["Sub-Screens: Plan, Summary, Edit, Month, Weight, Ramadan, Notifications, AutoStart"]
    Kit --> Launch["Launch Flow: Splash Constellation + Onboarding Guide"]
```

---

## Proposed Changes

### 1. Fondasi Sistem Desain Editorial, Navigasi & Transisi Halaman

Membangun komponen *shared* berstandar `HomeScreen` agar seluruh halaman memiliki kedalaman kartu, lencana ikon, header editorial, dan transisi rute yang seragam.

#### [MODIFY] [app_motion.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/app/theme/app_motion.dart)
- Menyesuaikan periode `ambientOrbit` menjadi `Duration(seconds: 22)` untuk putaran orbit konstelasi yang tenang dan mulus tanpa patahan (*seamless loop* $0 \to 2\pi$), serta menambahkan kurva halus untuk transisi halaman.

#### [NEW] [app_page_route.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/app/theme/app_page_route.dart)
- Membuat `AppPageRoute<T>` berbasis `PageRouteBuilder<T>` (durasi `AppMotion.medium` `320ms` saat masuk, `220ms` saat kembali, otomatis `Duration.zero` saat *Reduce Motion* aktif) dengan kombinasi *gentle slide-fade* (`Offset(0.04, 0) -> Offset.zero` + `FadeTransition`) untuk menggantikan `MaterialPageRoute` kaku di seluruh navigasi sub-layar.

```dart
class AppPageRoute<T> extends PageRouteBuilder<T> {
  AppPageRoute({required WidgetBuilder builder, super.settings})
    : super(
        transitionDuration: AppMotion.medium,
        reverseTransitionDuration: AppMotion.short,
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (AppMotion.reduceMotion(context)) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: AppMotion.standard,
            reverseCurve: AppMotion.exit,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.035, 0.0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      );
}
```

#### [NEW] [editorial_surfaces.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/shared/widgets/editorial_surfaces.dart)
- **`EditorialScreenHeader`**: Header layar bergaya editorial seperti `HomeScreen` (`displaySmall` font `Sora` `w700` `letterSpacing: -0.9`, subjudul `bodyMedium`, serta slot `trailingPill` opsional di kanan atas).
- **`EditorialCard`**: Kartu berpermukaan `AppColors.surface` dengan `borderRadius: 22`, border `AppColors.border`, bayangan lembut `AppColors.shadow` (`blurRadius: 10, offset: Offset(0, 2)`), dan opsional *subtle top-left pastel tint*.
- **`EditorialIconBadge`**: Lencana ikon bundar (`34×34` atau `28×28`) dengan latar pastel (`primarySoft`, `accentWarmSoft`, `waterSoft`, `errorSoft`) dan garis tepi aksen `30%` alpha—memperbaiki seluruh ikon yang hilang di aplikasi.
- **`EditorialNavTile`**: Baris navigasi taktil (`TactileScale` + `EditorialCard` + `EditorialIconBadge` + judul `Sora` + subjudul + kapsul status/chevron).

#### [MODIFY] [stat_card.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/shared/widgets/stat_card.dart)
- Mengubah `StatCard` dari kotak putih datar tanpa ikon menjadi **Soft-Tinted Bento Tile** setara `WithingsFollowingRow` di `HomeScreen`:
  - Merender `icon` di dalam lingkaran putih (`AppColors.surfaceElevated`) di kiri atas dengan animasi pegas lembut saat nilai berubah.
  - Mendukung varian palet `StatCardTone { forest, ochre, water, neutral }` sehingga deretan metrik di `ProgressScreen` dan `MonthScreen` tampil berwarna pastel harmonis dan tetap bebas *overflow* pada skala teks `1.6x`.

#### [MODIFY] [app.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/app/app.dart)
- Membungkus area konten `AppShell` dengan `AmbientBackdrop` dari [ambient_canvas.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/shared/widgets/ambient_canvas.dart) agar setiap tab memiliki sapuan cahaya radial *sage & warm porcelain* yang lembut di bagian atas layar.
- Mempercantik `NavigationBar`: mengaktifkan indikator kapsul `AppColors.primarySoft` pada tab terpilih, menambahkan pegas skala halus pada ikon tab aktif, serta menambahkan cincin *halo pulse* lembut di sekeliling tombol tengah (*Quick Action Ring*) ketika sesi puasa sedang berjalan.
- Mengganti pemanggilan `MaterialPageRoute` ke `SessionSummaryScreen` dengan `AppPageRoute`.

---

### 2. Animasi Lingkaran Utama: "Living Orbital Constellation + Comet Arc"

Meningkatkan [fasting_hero_card.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/home/presentation/widgets/fasting_hero_card.dart) agar lingkaran utama benar-benar terasa hidup, interaktif, dan memukau pada 60fps tanpa beban `BackdropFilter`.

#### [MODIFY] [fasting_hero_card.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/home/presentation/widgets/fasting_hero_card.dart)

1. **Orbit Parallax 3-Lapis & Gelombang Napas Organik (*Seamless Harmonic Loop*)**:
   - Menambahkan properti `bandIndex` (`0`: dalam, `1`: tengah, `2`: luar) pada `_BokehSpec`.
   - Menggunakan harmonik bulat dari `ambientPhase` ($\theta = 2\pi \cdot \text{ambientPhase}$) agar animasi `.repeat()` berjalan mulus tanpa lompatan frame:
     - **Lapis dalam (`band 0`)**: mengorbit searah jarum jam secara perlahan (`+1` putaran penuh per siklus `22s`) + ayunan napas radial halus.
     - **Lapis tengah (`band 1`)**: gerakan gelombang harmonik lembut (`0.022 * sin(theta + phase)`) dengan variasi kedalaman ukuran (*bokeh breathing*).
     - **Lapis luar (`band 2`)**: mengorbit lembut dengan gelombang arus cahaya (*travelling wave crest* `sin(2 * theta - angle * 3)`) sehingga partikel tampak seperti konstelasi kunang-kunang/bintang organik yang bernapas.
   - Pencahayaan *progress* dihitung berdasarkan posisi sudut aktual partikel dengan **zona transisi lembut (*soft angular feathering* `±0.035`)** sehingga partikel menyala secara halus saat melintasi batas *progress*.

2. **Busur Cahaya Dalam (*Luminous Comet Arc*) & Jejak Komet (*Comet Trail*)**:
   - Di sekeliling `innerRadius` (tepi medali tengah), ditambahkan *recessed track ring* tipis dengan 12 titik penanda jam mikro (*micro-hour ticks*).
   - **Saat Idle (Belum Puasa)**: Menampilkan busur pratinjau rasio jadwal (mis. `16/24` lingkaran) dengan sapuan kilau cahaya (*travelling sheen*) yang bergerak perlahan mengelilingi tepi medali.
   - **Saat Puasa Aktif / Target Tercapai**: Menggambar busur `SweepGradient` berlapis (`primaryDark` → `primary` → `accentWarm` saat tercapai) lengkap dengan pendaran cahaya lembut (`MaskFilter.blur(BlurStyle.normal, 4.5)`), **ekor komet meruncing (*feathered comet tail*)**, permata utama yang berdenyut (*pulsing jewel beacon*), serta 3 partikel percikan mikro (*spark satellites*) yang mengorbit ujung komet.

3. **Medali Tengah Berlapis Aura Bernapas (*Breathing Dual-Rim Medallion*)**:
   - Memperkaya kedalaman medali tengah dengan 3 gradien radial lembut yang mengorbit pelan (`primary` `0.19`, `accentWarm` `0.17`, `waterSoft` `0.24`), dibingkai cincin ganda *specular catchlight* agar teks tengah tampak mengapung di atas porselen hangat.
   - Menambahkan animasi skala-masuk halus (`TweenAnimationBuilder<double>`, tanpa menduplikasi node `Text` di pohon widget) saat status berganti antara *Idle* ↔ *Active* ↔ *Target Reached*.

4. **2D Finger-Origin Shockwave Ripple & Micro-Sparkles**:
   - Mengganti `onTap` biasa pada `GestureDetector` lingkaran dengan `onTapDown: (details) => _triggerRippleAt(details.localPosition, dialSize)` untuk merekam sudut & posisi tepat sentuhan jari (`_rippleOriginAngle` dan `_rippleOriginOffset`).
   - Saat disentuh (atau saat tombol `Start Fasting` ditekan), gelombang kejut *ripple* merambat **dua arah langsung dari titik sentuhan jari**, memekarkan ukuran & kecerahan partikel bokeh yang dilewatinya sekaligus memunculkan cincin gelombang tipis yang memudar lembut.

```dart
// Cuplikan mekanisme Finger-Origin Shockwave pada _BokehConstellationPainter:
final rawDist = (currentNorm - rippleOriginNorm).abs();
final angularDist = math.min(rawDist, 1.0 - rawDist); // 0.0 .. 0.5
final waveFront = ripple * 0.55; // merambat ke dua arah hingga bertemu di sisi seberang
final distFromFront = (angularDist - waveFront).abs();
if (distFromFront < 0.11) {
  rippleBoost = math.cos((distFromFront / 0.11) * (math.pi / 2)) *
      (1.0 - ripple * 0.35);
}
```

> [!TIP]
> Selain di `HomeScreen`, komponen [fasting_timer.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/home/presentation/widgets/fasting_timer.dart) juga akan dirapikan pendaran ujung cincinnya agar konsisten apabila digunakan pada pratinjau komponen.

---

### 3. Perombakan 3 Tab Utama (`Progress`, `History`, `Profile`)

Menyamakan kualitas visual, kepadatan informasi, dan animasi ketiga tab utama dengan `HomeScreen`.

#### [MODIFY] [progress_screen.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/progress/presentation/progress_screen.dart)
- **Header Editorial**: Menggunakan `EditorialScreenHeader` (`Progress` dengan font `Sora` `displaySmall` + kapsul rentang tanggal aktif berikon kalender di kanan).
- **Soft-Tinted Bento Metrics**: Memakai `StatCard` baru dengan 3 warna harmonis:
  - `Sessions` → `StatCardTone.forest` (`Icons.check_circle_outline_rounded`)
  - `Total fasting` → `StatCardTone.ochre` (`Icons.schedule_rounded`)
  - `Average session` → `StatCardTone.water` (`Icons.timelapse_rounded`)
- **Interactive `_BarChart` dengan Garis Target & Tap-to-Inspect**:
  - Menambahkan bayangan lembut kartu, batang bergradien vertikal halus (`primaryDark` ke `primary`), serta garis putus-putus horizontal penanda target jam rencana aktif (mis. target `16h`).
  - **Interaksi Sentuh Batang**: Pengguna dapat mengetuk batang hari mana pun untuk melihat *highlight* pegas pada batang tersebut dan membaca tanggal serta durasi spesifik hari itu pada kapsul status di kanan atas grafik (ketuk ulang untuk kembali ke ringkasan `Peak`).
- **Navigasi Bulanan**: Mengganti `Card` + `ListTile` polos `"Month by month"` menjadi `EditorialNavTile` dengan `EditorialIconBadge` (`Icons.calendar_month_rounded`) dan transisi `AppPageRoute`.

#### [MODIFY] [history_screen.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/history/presentation/history_screen.dart)
- **Header Editorial + Kapsul Jumlah Sesi**: Judul `History` bergaya `displaySmall` dengan kapsul jumlah sesi (`3 sessions`) bergaya sama seperti kapsul jadwal di `HomeScreen`.
- **Compact Overview Strip**: Saat terdapat riwayat sesi, menampilkan strip ringkasan pastel tipis berisi total jam akumulasi (format desimal mis. `19.5 h accumulated`) dan persentase sesi yang mencapai target rencana, tanpa menduplikasi format teks durasi tile.
- **Header Grup Tanggal**: Mempercantik penanda hari (`Monday, 12 Jan`) dengan kapsul indikator titik hijau + garis pemisah tipis bergaya jurnal/timeline.

#### [MODIFY] [session_history_tile.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/fasting/presentation/session_history_tile.dart)
- Menyelaraskan tampilan tiap kartu riwayat dengan `WithingsRecentTimelineCard` di `HomeScreen`:
  - Menambahkan **lencana status bundar** di sisi kiri (lingkaran hijau penuh dengan centang putih saat durasi $\ge$ target rencana, atau lingkaran `primarySoft` berikon `timelapse_rounded` saat selesai lebih awal).
  - Menambahkan bayangan kartu `AppColors.shadow`, kapsul nama paket (`16:8`) dan penanda `edited` yang rapi, serta indikator *progress bar* beranimasi halus.

#### [MODIFY] [profile_screen.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/profile/presentation/profile_screen.dart)
- **Header Editorial**: Judul `Profile` dalam `displaySmall` + kapsul `On-device` berikon perisai.
- **Kartu Rencana Puasa (`FASTING PLAN`)**: Menambahkan `EditorialIconBadge` jadwal, indikator skala `0h — 24h` di bawah `AnimatedSplitBar`, bayangan lembut, dan `TactileScale`.
- **Perbaikan Total `_NavRow` & `_InfoCard`**:
  - Merender seluruh ikon yang sebelumnya hilang menggunakan `EditorialIconBadge` dengan kode warna kontekstual (hijau untuk `Reminders` & `Auto-start`, ochre hangat untuk `Ramadan & sunnah`, biru air/hijau untuk `Weight` & `App guide`).
  - Mengelompokkan seksi `ABOUT` (`Fastise`, `Privacy`, `Health note`) ke dalam `EditorialCard` berikon yang rapi dan mudah dipindai, lengkap dengan animasi `StaggeredEntrance`.
  - Menambahkan lencana ikon `monitor_weight_outlined` pada kartu *switch* `Track weight` agar sejajar sempurna dengan baris menu lainnya.
  - Memperkaya `_WidgetPreviewCard` dengan pendaran latar radial lembut di belakang maskot `FastyMascot` yang interaktif.

---

### 4. Unifikasi Seluruh Sub-Screen, Modal, Onboarding & Splash

Menghapus kesan "halaman tambahan yang belum dipoles" pada seluruh rute sekunder aplikasi.

#### [MODIFY] [plan_selection_screen.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/fasting/presentation/plan_selection_screen.dart)
- Menambahkan `StaggeredEntrance` dan `TactileScale` pada setiap `_PlanCard`, bayangan elevasi lembut dan sapuan `primarySoft` tipis pada kartu paket yang sedang dipilih, legenda `0h` – `24h` di bawah `AnimatedSplitBar`, serta lencana ikon pada kartu catatan kesehatan di bagian bawah.

#### [MODIFY] [session_summary_screen.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/fasting/presentation/session_summary_screen.dart) & [session_details.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/fasting/presentation/session_details.dart)
- Memperkaya animasi selebrasi `_SummaryCheckBadge` dengan **partikel bokeh konstelasi mini** yang ikut mekar mengelilingi lencana centang saat sesi selesai disimpan.
- Mempercantik `SessionDetails` dengan kartu *hero* durasi berbayangan lembut, *progress bar* pencapaian terhadap target rencana, serta ikon mikro di samping baris `Plan`, `Started`, `Ended`, dan `Planned target`.

#### [MODIFY] [edit_session_screen.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/fasting/presentation/edit_session_screen.dart)
- Mengubah pemilih waktu `_TimeRow` menjadi kartu `EditorialCard` dengan `EditorialIconBadge` (`Icons.play_arrow_rounded` hijau untuk `Started`, `Icons.flag_rounded` ochre untuk `Ended`), kapsul pratinjau durasi *live* (atau banner validasi merah lembut `errorSoft` saat tidak valid), dan `TactileScale` pada tombol `Save times`.

#### [MODIFY] [month_screen.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/insights/presentation/month_screen.dart)
- Membingkai navigasi bulan (`< March 2026 >`) dalam kapsul `EditorialCard` yang elegan.
- Mengubah 3 angka ringkasan (`Fasts`, `Total`, `Average`) menjadi 3 kartu Bento `StatCard` pastel (`forest`, `ochre`, `water`).
- Mempercantik kalender bulanan dengan penanda cincin lembut untuk hari ini (`isToday`), tombol kapsul `Plan days` / `Done` berwarna aksen, dan kartu status rencana bulanan berikon di bagian bawah.

#### [MODIFY] [weight_screen.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/insights/presentation/weight_screen.dart)
- **Grafik Berat Badan Bezier Halus + Animasi**: Mengganti garis patah-patah hitam kaku pada `_WeightChart` dengan kurva *smooth cubic Bezier*, arsiran gradien area vertikal di bawah kurva, label batas atas/bawah (`kg`), garis putus-putus target yang rapi, titik permata pada entri terbaru, serta animasi masuk yang halus.
- **Kartu Metrik & Riwayat Entri**: Menampilkan `Latest` dan `Target` dalam kartu Bento berbayangan lembut + kapsul selisih ke target, serta mempercantik daftar entri *swipe-to-delete* dengan lencana tanggal dan indikator selisih (`Δ kg`) antar catatan.
- **Bottom Sheet Modern**: Mengubah dialog input `Add weight` dan `Height & target` menjadi *modal bottom sheet* bergaya `HomeScreen` (tetap mempertahankan label field dan tombol `Cancel` / `Save` yang sama).

#### [MODIFY] [notification_settings_screen.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/notifications/presentation/notification_settings_screen.dart), [auto_start_screen.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/autostart/presentation/auto_start_screen.dart), & [ramadan_screen.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/ramadan/presentation/ramadan_screen.dart)
- Menambahkan `AmbientBackdrop`, bayangan kartu `EditorialCard`, `StaggeredEntrance`, serta `EditorialIconBadge` pada kartu pengingat, pemilih jam `Start time`, pemilih kota `Choose a city` (beserta waktu Imsak & Maghrib hari ini dalam kapsul hijau/ochre), jadwal puasa Sunnah mendatang, kartu tanggal Hijriah, dan pencarian kota di `CityPickerScreen`.

#### [MODIFY] [splash_screen.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/onboarding/presentation/splash_screen.dart) & [onboarding_screen.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/lib/features/onboarding/presentation/onboarding_screen.dart)
- **Splash Screen**: Menambahkan `AmbientBackdrop` serta cincin halo partikel bokeh lembut yang mekar mengelilingi `FastiseLogoMark` saat aplikasi dibuka sehingga langsung selaras dengan lingkaran konstelasi di `HomeScreen`.
- **Onboarding Guide**:
  - Memperbaiki `_GuideTipRow` agar merender `icon` di dalam `EditorialIconBadge` (dengan ukuran responsif yang tetap aman dari *overflow* pada layar `320×568` skala teks `1.6x`).
  - Menambahkan `AmbientBackdrop`, bayangan lembut pada kartu ilustrasi langkah 1–3, dan transisi halus antar slide.

---

### 5. Pengujian Otomatis Baru

#### [MODIFY] [motion_test.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/test/motion_test.dart)
- Menambahkan pengujian untuk:
  - Interaksi sentuh *finger-origin ripple* pada `FastingHeroCard` (ketukan di berbagai kuadran lingkaran memicu animasi *ripple* tanpa error dan berhenti bersih saat `pumpAndSettle`).
  - Interaksi ketuk batang harian pada grafik `ProgressScreen` dan perenderan lencana ikon pada `ProfileScreen` & `OnboardingScreen`.

---

## Verification Plan

### Automated Tests
Menjalankan analisis statis penuh dan seluruh rangkaian *unit & widget test* (termasuk uji *overflow* multi-ukuran layar & teks `1.6x`):

```powershell
flutter analyze
flutter test
```

Target verifikasi otomatis:
1. `flutter analyze` selesai dengan **0 issues**.
2. Seluruh 22 file pengujian di `test/` lulus 100% (termasuk [layout_test.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/test/layout_test.dart), [motion_test.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/test/motion_test.dart), [onboarding_test.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/test/onboarding_test.dart), [acceptance_test.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/test/acceptance_test.dart), [profile_test.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/test/profile_test.dart), [progress_test.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/test/progress_test.dart), dan [history_test.dart](file:///c:/Users/USER/OneDrive/Documents/project/UJIKOM/Fastise/test/history_test.dart)).

### Manual Verification
1. **Splash & Onboarding**: Buka aplikasi (atau buka `Profile > App guide`) untuk melihat efek halo bokeh pada Splash, latar `AmbientBackdrop`, dan ikon lencana pada setiap kartu panduan.
2. **Lingkaran Konstelasi HomeScreen**:
   - Amati saat *Idle*: partikel bokeh bergerak mengorbit halus dalam 3 lapisan parallax, medali tengah bernapas lembut, dan busur pratinjau memancarkan kilau halus.
   - Sentuh berbagai titik di tepi lingkaran: pastikan gelombang kejut *ripple* memancar langsung dari titik jari Anda menyentuh layar.
   - Tekan **Start Fasting**: amati mekarnya busur cahaya *comet arc* dengan ujung permata yang berdenyut dan partikel mikro di sekitarnya.
3. **Tab Progress, History, & Profile**:
   - Buka **Progress**, ketuk salah satu batang hari pada grafik untuk menginspeksi durasi hari tersebut, lalu buka **Month by month**.
   - Buka **History**, periksa tampilan kartu riwayat berikon status baru dan strip ringkasan di atasnya.
   - Buka **Profile** dan masuk ke **Reminders**, **Auto-start**, **Ramadan & sunnah**, serta **Weight** untuk memverifikasi transisi halaman yang mulus, lencana ikon yang lengkap, dan grafik kurva halus pada halaman Weight.
