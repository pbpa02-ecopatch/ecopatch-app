<div align="center">

<img src="docs/readme/banner.png" alt="EcoPatch: Small Spaces, Greener Living" width="100%">

<br>

![Flutter](https://img.shields.io/badge/Flutter-3.47-02569b?style=for-the-badge&logo=flutter&logoColor=white)
![Django REST](https://img.shields.io/badge/API-Django_REST-167a38?style=for-the-badge&logo=django&logoColor=white)
![Open-Meteo](https://img.shields.io/badge/Public_API-Open--Meteo-ff9d2e?style=for-the-badge)
![APK](https://img.shields.io/badge/APK-GitHub%20Releases-8a6a4a?style=for-the-badge)
![PBP](https://img.shields.io/badge/PBP_AAS-2026%2F2027-8a6a4a?style=for-the-badge)

**<a id="unduh-apk"></a>[Unduh APK](#tautan-desain--rilis)** &nbsp;·&nbsp; **[Desain di Figma](https://www.figma.com/design/oIDtpZy29QWfdudwhSFNb5/Untitled?node-id=0-1&t=LuUIQFP3lihxES26-1)** &nbsp;·&nbsp; **[Video promosi](https://youtu.be/uVzubsk5bH4)** &nbsp;·&nbsp; **[Demo](#demo)** &nbsp;·&nbsp; **[Jalankan lokal](#jalankan-di-lokal)** &nbsp;·&nbsp; **[Tim](#tim)**

</div>

<br>

Balkon dua meter, kamar kos dengan satu jendela, atau rooftop yang kepanasan: semuanya bisa jadi kebun. **EcoPatch** membantu kamu tahu tanaman apa yang cocok, kapan harus menyiram, sudah sejauh apa tumbuhnya, dan ke mana bibit sisa bisa pergi. Semuanya ada di satu tempat, sekarang di ponsel.

Ini adalah aplikasi **mobile** EcoPatch yang dibangun dengan **Flutter** untuk Proyek Akhir Semester mata kuliah Pemrograman Berbasis Platform (PBP) Gasal 2026/2027. Subtema kami adalah **Sustainable Living › Urban Farming**: ruang sempit tetap bisa dihijaukan, dan bibit tidak terbuang karena bisa dipakai orang lain lewat Seed Exchange. Data dan aturannya sama dengan [EcoPatch web](https://salwa-alifia-eco-patch.pws.cs.ui.ac.id/), karena aplikasi ini memakai backend web tersebut lewat REST API.

---

## Demo

<div align="center">

<a href="https://youtu.be/uVzubsk5bH4"><img src="https://i.ytimg.com/vi/uVzubsk5bH4/hqdefault.jpg" alt="Tonton video promosi EcoPatch di YouTube" width="560"/></a><br/>
<b>▶ <a href="https://youtu.be/uVzubsk5bH4">EcoPatch: Small Spaces, Greener Living</a></b> (video promosi, ±1:42)

</div>

> **Lihat langsung.** Satu alur dari pertama kali membuka aplikasi sampai membagikan bibit, satu klip per bagian. Direkam dari aplikasi Flutter yang berjalan terhubung ke backend lokal dengan akun dan data demo terpisah.

**Video demo lengkap:** [tonton di YouTube](https://youtu.be/uVzubsk5bH4) — alur aplikasi dari awal sampai membagikan bibit dalam satu video.

<!--
  Klip di bawah adalah GIF di docs/readme/demo-*.gif dan foto di docs/readme/shot-*.png, direkam dari aplikasi
  (flutter build web) yang tersambung ke server Django lokal dengan database demo, layar 390x844 tanpa bingkai ponsel.
  Untuk menggantinya, simpan berkas baru dengan nama yang sama (usahakan di bawah 1 MB per GIF).
  Pakai akun demo. Jangan sampai terlihat: token, password asli, atau nomor kontak asli.
-->

<table>
  <tr>
    <td width="50%" valign="top" align="center">
      <img src="docs/readme/demo-1-onboarding.gif" alt="Onboarding bersama Petak: empat slide, slide terakhir berisi pilihan masuk" width="260"/><br/>
      <b>① Onboarding bersama Petak</b><br/>
      <sub>Empat slide dengan Petak yang berganti ekspresi dan warna latar. Slide terakhir langsung menjadi pintu masuk: Mulai berkebun, Masuk, atau Lihat-lihat dulu.</sub>
    </td>
    <td width="50%" valign="top" align="center">
      <img src="docs/readme/demo-2-daftar.gif" alt="Pendaftaran tiga langkah dengan Petak, pilihan kota, meter kekuatan password, dan confetti" width="260"/><br/>
      <b>② Daftar dalam tiga langkah</b><br/>
      <sub>Nama, kota, lalu akun. Petak menanggapi isianmu, meter kekuatan password naik saat mengetik, dan layar penutup menyambut dengan confetti.</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top" align="center">
      <img src="docs/readme/demo-3-cari.gif" alt="Plant Library: cari tanaman lalu buka detailnya" width="260"/><br/>
      <b>③ Cari tanaman</b><br/>
      <sub>Cari berdasarkan nama, lalu buka detail tanaman: kebutuhan cahaya, penyiraman, penempatan, dan ruang. Filter kategori, cahaya, tingkat, penempatan, dan ruang ada tepat di bawah kolom cari.</sub>
    </td>
    <td width="50%" valign="top" align="center">
      <img src="docs/readme/demo-4-tambah.gif" alt="Tambah tanaman ke EcoPatch dari kartu tanaman" width="260"/><br/>
      <b>④ Tambah ke EcoPatch</b><br/>
      <sub>Dari kartu tanaman, pilih kebun, jumlah, dan tanggal tanam. Notifikasi muncul tanpa pindah halaman.</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top" align="center">
      <img src="docs/readme/demo-5-kebun.gif" alt="My EcoPatch: detail kebun dan tahap tumbuh tanaman" width="260"/><br/>
      <b>⑤ Kelola kebun</b><br/>
      <sub>Detail kebun dengan ringkasan dan tahap tiap tanaman dari rencana, tanam, tumbuh, sampai panen. Status bisa diubah langsung dari kartu tanaman.</sub>
    </td>
    <td width="50%" valign="top" align="center">
      <img src="docs/readme/demo-6-rawat.gif" alt="Smart Care: tugas hari ini dan progres kebun" width="260"/><br/>
      <b>⑥ Rawat sesuai cuaca</b><br/>
      <sub>Cuaca kotamu dari Open-Meteo, tugas per tanggal, dan progres kebun yang tumbuh saat tugas dicentang.</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top" align="center">
      <img src="docs/readme/demo-7-jurnal.gif" alt="Garden Journal: buku catatan per tanaman" width="260"/><br/>
      <b>⑦ Catat perkembangan</b><br/>
      <sub>Satu buku per tanaman, lengkap dengan ringkasan, daftar isi, kondisi, dan grafik pertumbuhan bila tinggi tanaman dicatat.</sub>
    </td>
    <td width="50%" valign="top" align="center">
      <img src="docs/readme/demo-8-bibit.gif" alt="Seed Exchange: jelajahi listing dan buka detailnya" width="260"/><br/>
      <b>⑧ Bagikan bibit</b><br/>
      <sub>Jelajahi listing bibit dan stek dari tetangga, buka detailnya, lalu booking.</sub>
    </td>
  </tr>
</table>

### Lima modul sekilas

<table>
  <tr>
    <td align="center" width="20%"><img src="docs/readme/shot-library.png" alt="Plant Library" width="100%"/><br/><sub><b>Library</b></sub></td>
    <td align="center" width="20%"><img src="docs/readme/shot-patch.png" alt="My EcoPatch" width="100%"/><br/><sub><b>Patch</b></sub></td>
    <td align="center" width="20%"><img src="docs/readme/shot-care.png" alt="Smart Care" width="100%"/><br/><sub><b>Care</b></sub></td>
    <td align="center" width="20%"><img src="docs/readme/shot-journal.png" alt="Garden Journal" width="100%"/><br/><sub><b>Journal</b></sub></td>
    <td align="center" width="20%"><img src="docs/readme/shot-exchange.png" alt="Seed Exchange" width="100%"/><br/><sub><b>Exchange</b></sub></td>
  </tr>
</table>

---

## Status pengembangan

Aplikasi sudah berjalan end-to-end: onboarding, daftar dan masuk (termasuk Google), lima modul yang membaca dan menulis data lewat API Django di PWS, dan pipeline CI/CD. Yang tersisa ada di baris terakhir tabel.

| Bagian | Status |
| --- | --- |
| Struktur modul, bottom navigation 5 tab, dan drawer | Selesai |
| Tema selaras web (warna, tipografi Baloo 2 + Plus Jakarta Sans, kartu dan pil) | Selesai |
| Onboarding, pendaftaran 3 langkah (nama, kota, akun), dan layar penutup | Selesai |
| Login, daftar, logout, dan profil (kota, WhatsApp, Instagram) | Selesai. Token disimpan di secure storage dan dipakai bersama lewat `AuthProvider` |
| Masuk dengan Google | Kode selesai dan diuji dengan tiruan. Belum diuji ke Google sungguhan: perlu OAuth client ID (lihat [Jalankan di lokal](#jalankan-di-lokal)) |
| Plant Library, My EcoPatch, Smart Care, Garden Journal, Seed Exchange | Berfungsi terhubung ke API, dengan tes widget per modul |
| Unggah foto | Garden Journal memakai pemilih foto dan Seed Exchange mengirim foto lewat multipart |
| Endpoint Django REST Framework | Auth, modul, dan dokumentasi Swagger/Redoc sudah di PWS dengan token auth, throttling, dan galat seragam |
| Tes otomatis | `flutter analyze` bersih dan 328 tes lulus di CI |
| Nama dan ikon launcher | Selesai: "EcoPatch" dengan logo kelompok |
| Rilis APK | Dibangun GitHub Actions dan dilampirkan ke GitHub Releases saat tag `v*` didorong; belum ada rilis |

---

## Alur integrasi: Flutter ↔ DRF ↔ PWS

Aplikasi mobile tidak punya database sendiri. Semua data dibaca dan ditulis lewat API Django REST Framework di situs PWS, dan aturan bisnisnya tetap di server.

| Langkah | Yang terjadi |
| --- | --- |
| 1. Login | `POST /api/auth/login/` mengirim username dan password, server membalas `token` |
| 2. Simpan token | Token disimpan di penyimpanan aman perangkat, bukan di kode |
| 3. Minta data | Setiap permintaan mengirim header `Authorization: Token <token>` |
| 4. Baca JSON | Respons `snake_case` diubah ke model Dart, lalu ditampilkan di layar modul |
| 5. Tulis data | Formulir mengirim `POST`/`PATCH`/`DELETE`, server memvalidasi, aplikasi memakai hasilnya |

Endpoint yang tersedia di bawah `/api/`:

| Grup | Endpoint | Akses |
| --- | --- | --- |
| Auth & profil | `auth/register/`, `auth/login/`, `auth/logout/`, `auth/me/` | publik untuk daftar dan login |
| Plant Library | `plants/`, `plants/<id>/`, `plants/recommendations/?patch=<id>` | baca publik, tulis admin |
| My EcoPatch | `ecopatches/`, `ecopatches/<id>/plants/`, `patch-plants/<id>/` | token |
| Smart Care | `smart-care/api/care-tasks/`, `care-tasks/<id>/complete/`, `weather/` | token / session |
| Garden Journal | `journal/api/`, `journal/api/books/`, `journal/api/<id>/` | token / session |
| Seed Exchange | `seeds/`, `seeds/<id>/book/`, `accept/`, `complete/`, `reopen/`, `cancel/` | baca publik, aksi token |

Respons galat mengikuti pola DRF: `400` untuk validasi, `401` tanpa token, `403` bukan admin, `404` untuk data milik orang lain. Halaman daftar memakai pagination (`count`, `next`, `previous`, `results`).

---

## Kenapa orang berhenti berkebun

Niat sudah ada, tapi lima hal ini sering menghentikan di tengah jalan. Tiap hal punya satu modul yang menjawabnya, dan di mobile semuanya dicapai tanpa membuka browser.

| Yang terpikir | Yang EcoPatch lakukan |
| --- | --- |
| "Tanaman apa yang cocok di balkonku?" | **Plant Library** menyaring tanaman berdasarkan cahaya, ruang, dan tingkat kesulitan, lalu merekomendasikan yang pas. |
| "Ruangku kecil dan teduh. Mulai dari mana?" | **My EcoPatch** menyimpan kebun virtualmu: jenis ruang, cahaya, kota, dan tanaman di dalamnya. |
| "Lupa menyiram. Atau menyiram padahal hujan." | **Smart Care** menjadwalkan perawatan dan memberi saran dari cuaca kotamu hari ini. |
| "Sudah sejauh mana tumbuhnya, ya?" | **Garden Journal** mencatat perkembangan tanaman dalam satu timeline. |
| "Bibit dan stekku berlebih." | **Seed Exchange** mempertemukanmu dengan orang yang mau menerima atau menukarnya. Tanpa pembayaran. |

**Untuk siapa:** mahasiswa kos, penghuni apartemen, warga kota dengan lahan terbatas, pemula yang baru mau mulai, dan siapa pun yang ingin hidup lebih berkelanjutan.

---

## Satu siklus, lima modul

<img src="docs/readme/journey.png" alt="Alur EcoPatch: Cari tanaman di Plant Library, Tanam di My EcoPatch, Rawat dengan Smart Care, Catat di Garden Journal, lalu Bagi bibit lewat Seed Exchange. Bibit yang dibagi tumbuh jadi kebun baru." width="100%">

| Modul | Fungsinya | Model | PIC |
| --- | --- | --- | --- |
| **Plant Library & Recommendation** | Katalog 60 tanaman dengan pencarian, filter, dan rekomendasi sesuai kondisi EcoPatch | `Plant` | Nurul Fikryati Bena |
| **My EcoPatch** | Kebun virtual: tipe ruang, cahaya, kota, tujuan, dan status tiap tanaman | `EcoPatch`, `PatchPlant` | Haikal Rafka A Rahman |
| **Smart Care** | Jadwal perawatan dengan saran dari cuaca kota (Open-Meteo) | `CareTask` | Salwa Alifia Putri |
| **Garden Journal** | Catatan bertimeline: kondisi, tinggi, foto, dan jumlah jurnal tiap tanaman | `GardenJournal` | Nur Azizah |
| **Seed Exchange** | Listing bibit, stek, dan tanaman untuk dibagi atau ditukar | `SeedExchange` | Rheina Uliana |

Kelima modul itu menjadi lima tab di bottom navigation. Di luar itu, aplikasi mobile memakai autentikasi dan profil yang sama dengan web, sehingga kota dan kontak tidak diisi dua kali.

> **Satu profil, satu kali isi.** Profil dipakai bersama web dan mobile. Di mobile, kota ditanya saat mendaftar (atau sekali setelah masuk dengan Google), sedangkan nomor WhatsApp dan Instagram diisi lewat Ubah profil atau saat membuat listing. My EcoPatch dan Smart Care memakai kotamu untuk cuaca, sedangkan Seed Exchange memakai kota dan kontakmu untuk listing.

<details>
<summary><b>Rincian fitur per modul</b></summary>

<br>

Rincian ini mengikuti modul web dan menjadi acuan implementasi di mobile. Perilaku di aplikasi mengikuti aturan yang sama karena semuanya dijalankan oleh API yang sama.

### Plant Library & Recommendation

- Daftar tanaman dalam bentuk kartu, dan detail tanaman dibuka dari kartu tersebut
- Cari berdasarkan nama, lalu saring dengan kategori, kebutuhan sinar matahari, tingkat kesulitan, indoor/outdoor, dan kebutuhan ruang
- Rekomendasi sesuai kondisi EcoPatch pengguna. Rekomendasinya memakai **filtering data di Django**, tanpa Machine Learning atau AI, dan mobile hanya menampilkan hasilnya
- Tambah tanaman ke EcoPatch dari kartu atau halaman detail tanaman
- Atribut tanaman: nama, nama ilmiah, kategori, sinar matahari, frekuensi penyiraman, tingkat kesulitan, indoor/outdoor, kebutuhan ruang, deskripsi

### My EcoPatch

- Kebun virtual: nama, tipe ruang (`Balcony`, `Indoor`, `Terrace`, `Rooftop`, `Small Yard`), ukuran (m²), paparan matahari, kota (dari Profil), tujuan berkebun
- Tambah tanaman dari Plant Library, tentukan jumlah, catat tanggal mulai tanam, dan hapus tanaman dari EcoPatch
- Status tanaman: `Planned` → `Planted` → `Growing` → `Harvested` atau `Removed`

### Smart Care

- Daftar Care Task: `Watering`, `Fertilizing`, `Pruning`, `Repotting`, `Harvesting`, `Inspection`, bisa dikaitkan dengan tanaman di EcoPatch-mu
- Tandai tugas selesai langsung dari daftar, lalu lihat aktivitas berdasarkan tanggal
- Kartu cuaca kotamu (dari Profil) untuk 7 hari ke depan beserta saran sederhana (lihat [Public API Open-Meteo](#public-api-open-meteo))

### Garden Journal

- Tulis jurnal: EcoPatch, tanaman, tanggal, judul, catatan, tinggi tanaman (opsional), dan foto (opsional). Sampul buku tiap jurnal tetap ditampilkan seperti di web
- Kondisi tanaman: `Healthy`, `Needs Attention`, `Wilting`, `Flowering`, `Fruiting`, `Ready to Harvest`
- Timeline perkembangan, filter berdasarkan EcoPatch, tanaman, kondisi, dan tanggal, serta jumlah jurnal tiap tanaman

### Seed Exchange

- Listing dengan foto. Item: `Seed`, `Seedling`, `Cutting`, `Plant`. Transaksi: `Give Away`, `Swap`
- Alur status: `Available` → `Menunggu konfirmasi` → `Reserved` → `Completed`. Pengguna lain mem-booking listing, pemilik menerima booking lalu menandainya selesai
- Filter berdasarkan jenis item, tanaman, kota, jenis transaksi, dan status
- Tidak ada fitur pembayaran, karena fokusnya berbagi dan menukar

</details>

---

<a id="public-api-open-meteo"></a>

## Public API: Open-Meteo

EcoPatch memakai satu Public API eksternal, **Open-Meteo**, untuk menampilkan cuaca kota pengguna dan menyusun saran perawatan sederhana di Smart Care.

Aplikasi mobile **tidak memanggil Open-Meteo secara langsung**. Backend Django yang mengambil data, menerapkan aturan rekomendasi, lalu mengirim hasilnya sebagai JSON. Dengan begitu kunci, cache, dan aturan tetap satu tempat: di server, bukan di dua basis kode.

```mermaid
sequenceDiagram
    actor U as Pengguna
    participant F as EcoPatch Mobile (Flutter)
    participant E as EcoPatch Web (Django REST)
    participant O as Open-Meteo API
    U->>F: Buka tab Smart Care
    F->>E: GET endpoint cuaca (kota dari Profil)
    E->>O: Weather Forecast (lat, lon, 7 hari)
    O-->>E: Suhu, kelembapan, curah hujan, peluang hujan
    E->>E: Terapkan aturan rekomendasi
    E-->>F: JSON cuaca dan saran
    F-->>U: Kartu cuaca dan saran perawatan
```

Tampilan di aplikasi (kota Bogor, data Open-Meteo hari itu):

<p align="center"><img src="docs/readme/shot-care.png" alt="Smart Care: cuaca Bogor, saran perawatan, dan maskot Petak berpayung" width="260"></p>

Open-Meteo hanya penyedia data cuaca. **Aturan rekomendasinya dibuat dan dijalankan oleh EcoPatch.**

<details>
<summary><b>Data, kota, dan aturan rekomendasi</b></summary>

<br>

**Open-Meteo Weather Forecast API** dipanggil backend untuk modul Smart Care, dan aplikasi mobile menerima hasilnya.

**Data yang dipakai:** suhu, kelembapan relatif, curah hujan, peluang hujan, dan kode kondisi cuaca. Prakiraan 7 hari disimpan di cache backend selama 15 menit, dan bila Open-Meteo tidak menjawab dalam 5 detik, Smart Care tetap terbuka tanpa kartu cuaca.

**12 kota yang didukung:** Jakarta · Bogor · Depok · Tangerang · Bekasi · Bandung · Semarang · Yogyakarta · Surabaya · Malang · Medan · Makassar

Pengguna tidak perlu mengetik koordinat. Kota diambil dari Profil (bila kosong, dari kota EcoPatch, lalu Depok), dan koordinatnya disimpan sebagai data internal di backend:

```python
CITIES = {
    "Jakarta": (-6.20, 106.81),
    "Bogor": (-6.59, 106.79),
    "Depok": (-6.40, 106.82),
    # ...
}
```

**Aturan rekomendasi.** Dari atas ke bawah, aturan pertama yang cocok menjadi headline kartu cuaca:

| Kondisi | Saran yang tampil |
| --- | --- |
| Peluang hujan ≥ 70% **dan** curah ≥ 5 mm | **Hujan cukup deras.** Tanaman outdoor mungkin tidak perlu disiram, cek tanah dulu. |
| Peluang hujan ≥ 70% tapi curah < 5 mm | **Hujan ringan.** Kemungkinan hanya gerimis, siram sesuai jadwal. |
| Suhu maksimum ≥ 32°C | **Cuaca panas.** Cek kelembapan media tanam. |
| Kelembapan ≥ 85% | **Udara lembap.** Periksa daun dari tanda jamur. |
| Selain itu | **Cuaca aman.** Waktu yang pas untuk merawat tanaman. |

Peluang hujan saja belum cukup untuk menyebut hari itu hujan, karena di musim hujan angkanya hampir selalu tinggi di sore hari walau hanya turun beberapa tetes. Karena itu aturan pertama juga menunggu curah hujan minimal 5 mm.

</details>

---

## 60 tanaman siap pakai

Katalognya sama dengan web dan dimuat dari backend, jadi tidak ada katalog kosong di hari pertama.

| Kategori | Jumlah |
| --- | -: |
| Vegetables | 15 |
| Flowers | 12 |
| Herbs | 10 |
| Indoor / Low-Light Plants | 10 |
| Fruit / Container Plants | 8 |
| Aromatic / Useful Plants | 5 |
| **Total** | **60** |

---

<a id="siapa-boleh-melakukan-apa"></a>

## Siapa boleh melakukan apa

Aplikasi mobile punya dua jenis pengguna. Guest boleh melihat-lihat, Registered User mengelola data miliknya sendiri. Peran Admin dan pengelolaan data master tetap di web, karena tugasnya menyangkut seluruh aplikasi, bukan satu perangkat.

| | Guest | Registered User |
| --- | :-: | :-: |
| Lihat Plant Library dan jelajahi Seed Exchange | ✓ | ✓ |
| Cari dan filter tanaman | ✓ | ✓ |
| Buat dan kelola EcoPatch | – | ✓ |
| Tambah tanaman ke EcoPatch | – | ✓ |
| Buat Care Task dan lihat cuaca | – | ✓ |
| Buat Garden Journal | – | ✓ |
| Buat listing dan booking Seed Exchange | – | ✓ |
| Atur profil (kota dan kontak) | – | ✓ |
| Ubah atau hapus data **milik sendiri** | – | ✓ |

Guest tidak bisa mengubah atau menghapus data milik pengguna lain, dan tombol yang tidak berhak dipakai tidak ditampilkan.

---

## Di ponsel, semuanya satu tarikan jempol

| Bagian | Perilaku |
| --- | --- |
| Bottom navigation | Lima modul dalam lima tab: Library, My EcoPatch, Smart Care, Journal, Exchange. Perpindahan tab memakai `IndexedStack`, jadi posisi daftar tidak hilang saat berpindah |
| Drawer | Menu yang sama bisa dibuka dari kiri atas, berguna saat layar lebar atau saat tab bawah sedang disembunyikan |
| Tampilan | Design system web dipakai ulang: token warna `:root` di CSS, judul Baloo 2, teks Plus Jakarta Sans, kartu putih bergaris earthy, dan ikon modul dari repo web |
| Bar atas | Logo dan nama EcoPatch di kiri, tombol Masuk atau avatar akun di kanan, dipisah garis tipis dari hero tiap modul |
| Form seragam | Semua form memakai field, dropdown, dan tombol yang sama (`ModuleFormStyle`): judul cukup di app bar, Simpan lalu Batal di bawah, dan dialog hapus dengan Batal serta Hapus merah. Filter di Library, Journal, dan Exchange memakai pill yang sama |
| Kartu tanaman | Dibuka jadi halaman detail, dan tombol tambah ada di kartu maupun di detail |
| Konfirmasi hapus | Selalu lewat dialog konfirmasi, bukan langsung menghapus |
| Data dari server | Tarik untuk menyegarkan, indikator memuat, dan pesan galat yang bisa dicoba ulang |
| Onboarding | Slide terakhir langsung berisi pilihan masuk, jadi pengguna baru tidak melihat layar sambutan lagi. Panggungnya bisa diketuk untuk menyiram, dan animasi dihormati bila dimatikan di pengaturan perangkat |
| Pendaftaran | Tiga langkah dengan Petak yang menanggapi isian, meter kekuatan password, getar ringan, dan confetti di layar penutup |
| Centang tugas | Optimistis: tampilan berubah dulu, lalu dikembalikan bila server menolak |

---

## Di balik layar

```mermaid
flowchart LR
    U(["Pengguna<br/>Guest · Registered User"])
    F["<b>Flutter 3</b><br/>plant_library · my_ecopatch<br/>smart_care · garden_journal · seed_exchange"]
    D["<b>Django REST</b><br/>ecopatch-project"]
    DB[("Database<br/>dikelola web")]
    W["Open-Meteo API<br/>cuaca per kota"]
    G["Google OAuth<br/>Login with Google"]

    U --> F
    F -- "HTTP + JSON" --> D
    D --> DB
    D -- "Smart Care" --> W
    D -- "main" --> G
```

Aplikasi mobile tidak punya database sendiri. Semua data tinggal di backend, dan model yang dipakai adalah model web:

```mermaid
erDiagram
    USER ||--|| PROFILE : punya
    USER ||--o{ ECOPATCH : memiliki
    USER ||--o{ CARETASK : menjadwalkan
    USER ||--o{ GARDENJOURNAL : menulis
    USER ||--o{ SEEDEXCHANGE : membuat
    ECOPATCH ||--o{ PATCHPLANT : berisi
    PLANT ||--o{ PATCHPLANT : "dipilih dari"
    PATCHPLANT ||--o{ CARETASK : "dirawat lewat"

    PROFILE {
        string city
        string whatsapp
        string instagram
    }
    PLANT {
        string name
        string scientific_name
        string category
        string sunlight
        string watering
        string difficulty
        string indoor_outdoor
        string space_requirement
    }
    ECOPATCH {
        string name
        string space_type
        int size_m2
        string sunlight
        string city
        text goal
    }
    PATCHPLANT {
        int quantity
        string status
        date planted_at
    }
    CARETASK {
        string task_type
        date due_date
        string status
    }
    GARDENJOURNAL {
        date date
        string title
        string plant_condition
        float plant_height
        string image
    }
    SEEDEXCHANGE {
        string item_type
        string transaction_type
        string city
        string status
        string image
    }
```

| Lapisan | Pilihan |
| --- | --- |
| Framework | Flutter 3.47 (Dart 3) |
| UI | Material 3 dengan design system web: token warna dan tipografi di `lib/theme/`, ikon SVG di `assets/icons/` |
| Navigasi | Bottom navigation 5 tab, drawer, dan `IndexedStack` |
| Backend | Django REST Framework dari EcoPatch web. Aplikasi hanya membaca dan mengirim JSON, aturan bisnis tetap di server |
| Autentikasi | Sesi dan token dari backend, termasuk Login with Google yang sudah ada di web |
| Public API | Open-Meteo, dipanggil backend dan bukan langsung dari ponsel |
| Pengujian | `flutter test` dan `flutter analyze` |
| Distribusi | GitHub Actions membangun APK release (GitHub Releases) |
| Deployment web | PWS (Fasilkom UI) |

---

<a id="jalankan-di-lokal"></a>

## Jalankan di lokal

```bash
git clone https://github.com/pbpa02-ecopatch/ecopatch-app.git
cd ecopatch-app

flutter pub get
flutter run                # perangkat atau emulator yang sedang aktif
flutter run -d chrome      # cara cepat untuk melihat tampilan
```

- **Butuh backend yang hidup.** Alamat API dibaca dari `--dart-define=API_BASE_URL=...` (bawaannya PWS: `https://salwa-alifia-eco-patch.pws.cs.ui.ac.id/api`). Untuk development lokal, jalankan repo web (`python manage.py runserver`) lalu pakai `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api` di emulator Android, atau `http://localhost:8000/api` di Chrome. Repo web: <https://github.com/pbpa02-ecopatch/ecopatch-web>.
- **Login dengan Google (opsional).** Tombol "Lanjut dengan Google" hanya muncul bila `--dart-define=GOOGLE_SERVER_CLIENT_ID=<Web client ID>` diisi, nilainya sama dengan `GOOGLE_CLIENT_ID` di server. Aplikasi mengirim ID token ke `POST /api/auth/google/`, dan server yang memeriksanya ke Google. Belum tersedia di Flutter web; uji di emulator atau perangkat. Android juga butuh OAuth client bertipe Android (package name dan SHA-1) di Google Cloud Console.
- **Versi Flutter.** Repo ini diuji dengan Flutter 3.47. Menjalankan `flutter pub get` dengan versi Flutter lain bisa mengubah `pubspec.lock` dan file `generated_plugin_registrant` di `android/`, `ios/`, `linux/`, `macos/`, dan `windows/`. Perubahan itu normal, tetapi jangan di-commit kalau bukan bagian dari pekerjaanmu.
- **Membangun APK:** `flutter build apk --release`. GitHub Actions menjalankan langkah yang sama untuk rilis (lihat bagian CI/CD di bawah).
- **Memeriksa kode:** `flutter analyze` untuk lint, dan `flutter test` untuk widget test.
- **CI/CD.** `.github/workflows/ci.yml` menjalankan `flutter analyze` dan `flutter test` di setiap push dan PR ke `main` atau `dev`. `.github/workflows/release.yml` membangun APK release dan melampirkannya ke GitHub Releases saat tag `v*` didorong (mis. `git tag v1.0.0 && git push origin v1.0.0`). 

  Agar login Google berfungsi di APK hasil CI, `release.yml` membutuhkan pengaturan di repo GitHub (Settings, Secrets and variables, Actions):

  | Nama | Jenis | Isi |
  |---|---|---|
  | `GOOGLE_SERVER_CLIENT_ID` | Variable | Web client ID Google (sama dengan `GOOGLE_CLIENT_ID` di server) |
  | `ANDROID_KEYSTORE_BASE64` | Secret | Keystore rilis dalam base64 |
  | `ANDROID_KEYSTORE_PASSWORD` | Secret | Password keystore |
  | `ANDROID_KEY_ALIAS` | Secret | Alias kunci di keystore |
  | `ANDROID_KEY_PASSWORD` | Secret | Password kunci |

  Membuat keystore (sekali saja, simpan filenya di tempat aman, jangan di-commit): `keytool -genkeypair -v -keystore ecopatch-release.jks -alias ecopatch -keyalg RSA -keysize 2048 -validity 10000`, lalu `base64 -w0 ecopatch-release.jks` untuk isi Secret. Setiap build mencetak SHA-1 kuncinya di log; daftarkan SHA-1 itu pada OAuth client bertipe Android (package name `com.example.ecopatch_app`) di Google Cloud Console. Tanpa Secrets keystore, APK tetap terbangun dengan kunci debug, tetapi login Google tidak akan cocok karena kunci debug di runner CI berubah setiap run.

---

## Alur kerja Git

- **Branch per fitur.** Setiap orang bekerja di branch sendiri (`feature/...`, `fix/...`, `chore/...`) dan tidak langsung ke `main`.
- **Commit mengikuti Conventional Commits**, misalnya `feat(garden-journal): ...` atau `fix(auth): ...`.
- **Semua perubahan lewat Pull Request** ke `dev` atau `main`. [Template PR](.github/pull_request_template.md) meminta ringkasan, bukti pengujian, dan minimal satu review dari anggota lain.
- **CI** (`.github/workflows/ci.yml`) menjalankan `flutter analyze` dan `flutter test` di setiap PR. PR baru digabung setelah CI hijau dan review selesai.
- Bila AI dipakai untuk meninjau PR, komentarnya ditanggapi di PR: diterima atau ditolak beserta alasannya.

## Struktur repository

```text
ecopatch-app/
├── lib/
│   ├── main.dart                 # entry point, tema, dan AuthProvider
│   ├── core/                     # klien API, konfigurasi, AuthProvider, penyimpanan token
│   ├── screens/                  # shell navigasi 5 tab, layar masuk, daftar, dan profil
│   ├── widgets/                  # komponen bersama: drawer, ikon modul, tombol akun
│   ├── theme/                    # token warna, tipografi, dan daftar modul dari CSS web
│   ├── plant_library/screens/    # Plant Library & Recommendation
│   ├── my_ecopatch/screens/      # My EcoPatch
│   ├── smart_care/               # Smart Care: models, services, state, screens, widgets
│   ├── garden_journal/screens/   # Garden Journal
│   └── seed_exchange/screens/    # Seed Exchange
├── assets/
│   ├── icons/                    # ikon modul dari templates/header.html repo web
│   ├── icon/                     # PNG ikon launcher (dibuat dari logo.svg)
│   └── images/                   # logo EcoPatch dari static/img/logo.svg
├── tool/                         # skrip pembuat ikon launcher
├── test/                         # unit dan widget test
├── android/ ios/ web/ windows/ linux/ macos/   # target platform Flutter
└── docs/readme/                  # gambar untuk README ini
```

Setiap modul punya folder sendiri di bawah `lib/`, mengikuti nama modul di web. Jadi satu modul bisa dikerjakan satu orang tanpa menyentuh folder modul lain.

---

<a id="tautan-desain--rilis"></a>

## Tautan desain & rilis

- **Desain UI/UX (Figma):** [Desain Figma EcoPatch](https://www.figma.com/design/oIDtpZy29QWfdudwhSFNb5/Untitled?node-id=0-1&t=LuUIQFP3lihxES26-1)
- **APK release (GitHub Releases):** [Unduh EcoPatch terbaru](https://github.com/pbpa02-ecopatch/ecopatch-app/releases/latest) (`ecopatch.apk`)
- **Video promosi (YouTube):** <https://youtu.be/uVzubsk5bH4>
- **Website & sumber data:** <https://salwa-alifia-eco-patch.pws.cs.ui.ac.id/>

---

<a id="tim"></a>

## Tim

Setiap anggota memegang satu modul (PIC) beserta model utamanya, dan modul itu muncul sebagai satu tab di aplikasi.

<table>
  <tr>
    <td align="center" width="20%"><img src="docs/readme/petak-plant.png" width="120" alt="Petak untuk Plant Library"><br><b>Nurul Fikryati Bena</b><br><code>2506534825</code><br><b>PIC Plant Library</b><br><code>Plant</code></td>
    <td align="center" width="20%"><img src="docs/readme/petak-ecopatch.png" width="120" alt="Petak untuk My EcoPatch"><br><b>Haikal Rafka A Rahman</b><br><code>2506553383</code><br><b>PIC My EcoPatch</b><br><code>EcoPatch</code>, <code>PatchPlant</code></td>
    <td align="center" width="20%"><img src="docs/readme/petak-care.png" width="120" alt="Petak untuk Smart Care"><br><b>Salwa Alifia Putri</b><br><code>2506620280</code><br><b>PIC Smart Care</b><br><code>CareTask</code></td>
    <td align="center" width="20%"><img src="docs/readme/petak-journal.png" width="120" alt="Petak untuk Garden Journal"><br><b>Nur Azizah</b><br><code>2506547935</code><br><b>PIC Garden Journal</b><br><code>GardenJournal</code></td>
    <td align="center" width="20%"><img src="docs/readme/petak-seed.png" width="120" alt="Petak untuk Seed Exchange"><br><b>Rheina Uliana</b><br><code>2506600801</code><br><b>PIC Seed Exchange</b><br><code>SeedExchange</code></td>
  </tr>
</table>

---

## Pengungkapan Penggunaan AI

Pengembangan aplikasi mobile EcoPatch memakai beberapa alat AI untuk membantu memahami kode, menyusun rancangan antarmuka, menulis dan merapikan implementasi, menelusuri galat, serta menyiapkan dokumentasi dan materi demo. Porsi dan pola pemakaiannya berbeda antaranggota. Anggota tetap menentukan fitur, alur, desain, batasan perubahan, dan hasil yang dipertahankan; keluaran AI diperiksa sebelum dipakai.

### Ringkasan per anggota

| Anggota | Modul | Alat AI | Pemanfaatan utama |
| --- | --- | --- | --- |
| Nurul Fikryati Bena | Plant Library & Recommendation | Claude, Antigravity | Memahami kode, eksplorasi desain di Figma, pengembangan UI, integrasi Flutter–Django, dan debugging |
| Haikal Rafka A Rahman | My EcoPatch | Codex | CRUD kebun dan tanaman, integrasi token Django, validasi kepemilikan, pencarian dan filter, hero, serta tes |
| Salwa Alifia Putri | Smart Care | Claude | Membangun dan mempelajari Smart Care, belajar Flutter, debugging, dan penyusunan video demo |
| Nur Azizah | Garden Journal | Codex, Gemini | Dokumentasi, debugging logika dan tampilan, serta evaluasi desain dan pengujian |
| Rheina Uliana | Seed Exchange | DeepSeek, Claude | Rancangan UI di Figma, draf widget, refactoring, dan debugging |

Rincian setiap anggota ada di bawah ini.

<details>
<summary><b>Nurul Fikryati Bena · Plant Library & Recommendation</b> (Claude, Antigravity)</summary>

<br>

**Lingkup pengerjaan:** tampilan Plant Library, komponen informasi dan detail tanaman, antarmuka Plant Recommendation, penyesuaian visual agar konsisten dengan desain EcoPatch, serta integrasi Flutter dengan backend Django.

| Tools AI | Konteks penggunaan | Bentuk bantuan dan keterbatasan |
| --- | --- | --- |
| Claude | Memahami implementasi Flutter | Menjelaskan fungsi file, widget, dan bagian kode agar implementasi dipahami sebelum diubah. Penerapannya tetap memerlukan pemahaman struktur proyek. |
| Claude | Perancangan Plant Library | Membantu mengeksplorasi susunan komponen dan tampilan di Figma. Rancangan awal belum tentu sesuai identitas visual EcoPatch, sehingga disesuaikan kembali dengan referensi aplikasi. |
| Claude | Debugging | Membantu membaca pesan error dan memberi alternatif perbaikan. Setiap saran tetap dicoba dan diperiksa kembali. |
| Antigravity | Pengembangan komponen UI | Membantu membuat dan menyesuaikan widget Flutter. Hasilnya ditinjau agar tidak memengaruhi fitur lain. |
| Antigravity | Integrasi dengan backend Django | Membantu menelusuri konfigurasi dan pertukaran data Flutter–Django. Keberhasilan integrasi tetap diperiksa lewat pengujian langsung. |
| Antigravity | Perbaikan implementasi | Membantu menganalisis masalah dan mengusulkan perubahan kode. Setiap perubahan diperiksa agar tidak memunculkan masalah baru. |

**Cara kerja:** AI dipakai lewat diskusi dan instruksi bertahap. Konteks, screenshot, potongan kode, dan hasil terminal disertakan, dan batas perubahan disebutkan di awal.

**Verifikasi:** meninjau kode sebelum dan sesudah perubahan, menjalankan `flutter analyze` dan `flutter test`, membuka aplikasi langsung, memastikan komunikasi dengan Django berjalan, serta membandingkan tampilan dengan referensi desain.

</details>

<details>
<summary><b>Haikal Rafka A Rahman · My EcoPatch</b> (Codex)</summary>

<br>

**Lingkup pengerjaan:** CRUD kebun dan tanaman, integrasi token dengan Django, validasi kepemilikan, pencarian dan filter, rekomendasi Plant Library, serta penyesuaian hero dan ilustrasi dari aset web.

| Tools AI | Konteks penggunaan | Bentuk bantuan dan keterbatasan |
| --- | --- | --- |
| Codex | Memahami kode web dan Flutter | Membantu membaca dan membandingkan kode web dan Flutter. Kode web menjadi acuan perilaku, sedangkan modul Flutter yang sudah ada menjadi acuan desain. |
| Codex | Implementasi CRUD kebun dan tanaman | Menulis model, layanan, daftar, form, dan pengelolaan tanaman. Pekerjaan dipecah per tahap (model dan layanan, daftar, CRUD, tanaman, lalu tes) dan dicek di setiap tahap. |
| Codex | Integrasi token dan validasi kepemilikan | Membantu menghubungkan token dengan Django dan menyiapkan pembatasan akses berdasarkan pemilik kebun. Tes dengan mock Google tidak membuktikan konfigurasi OAuth produksi berfungsi. |
| Codex | Pencarian, filter, dan rekomendasi Plant Library | Membuat komponen berdasarkan acuan modul Seed Exchange dan Plant Library, lalu disesuaikan dengan masukan Haikal. |
| Codex | Hero dan ilustrasi | Versi awal hero terlihat gepeng dan belum bergerak. Setelah Haikal melihat hasilnya, Codex memperbaiki proporsi dan menambah animasi dengan dukungan pengaturan kurangi gerakan. |
| Codex | Debugging daftar kebun | Daftar kebun sempat gagal dimuat karena endpoint belum tersedia. Respons 404 diverifikasi, lalu endpoint Django, tes kepemilikan, dan preview lokal ditambahkan. |
| Codex | Tes dan Git | Menulis tes, menjalankan analisis dan tes Flutter, serta mengelola perubahan lewat Git. Dua PR Flutter (konfirmasi hapus dan alur tanaman) digabung melalui GitHub. |

**Peran Haikal:** menentukan lingkup, mengonfirmasi tahap kerja, dan memberi umpan balik lewat screenshot.

**Verifikasi:** `flutter analyze`, `flutter test`, Django test, dan uji CRUD terhadap Django lokal dengan akun sementara.

**Contoh prompt yang benar-benar dipakai:**

- “pastikan cocokkan dengan design system modul lain agar tidak berbeda”
- “lihat design system search bar dan filter modul echange seed dan plant library.”
- “kalo tanaman di tambah maka gambar di kebunnya jadi di tambahin jg tanamannya sesuai proses yang dipilih.”

</details>

<details>
<summary><b>Salwa Alifia Putri · Smart Care</b> (Claude)</summary>

<br>

**Lingkup pengerjaan:** membangun modul Smart Care (daftar tugas perawatan, kartu cuaca, dan saran perawatan dari backend), mempelajari Flutter selama pengerjaan, serta menyusun video demo.

| Tools AI | Konteks penggunaan | Bentuk bantuan dan keterbatasan |
| --- | --- | --- |
| Claude | Membangun dan mempelajari Smart Care | Membantu memahami alur modul, struktur kode, dan cara kerja widget serta integrasi dengan API sebelum perubahan dibuat. Saran tetap dicoba dan disesuaikan dengan struktur proyek. |
| Claude | Belajar Flutter | Menjelaskan konsep Flutter dan Dart yang dipakai (widget, state, dan pemanggilan API) secara bertahap agar kode yang ditulis dapat dipahami, bukan sekadar disalin. |
| Claude | Debugging | Membantu membaca pesan error dan mengusulkan kemungkinan penyebab serta langkah perbaikan. Setiap usulan diuji langsung di aplikasi. |
| Claude | Pembuatan video demo dan presentasi | Membantu menyusun alur cerita, naskah narasi, dan urutan adegan agar fitur EcoPatch, termasuk Smart Care, tersampaikan runtut. Isi dan hasil akhirnya ditentukan dan ditinjau oleh Salwa. |

**Peran Salwa:** menentukan fitur dan batasan perubahan, mencoba setiap saran, serta menyesuaikan hasilnya dengan desain dan modul lain.

**Verifikasi:** menjalankan `flutter analyze` dan `flutter test`, memeriksa tampilan dan fungsi langsung di aplikasi, serta memastikan data cuaca dan tugas dari backend tampil sesuai. Tampilan dalam video berasal dari aplikasi yang benar-benar berjalan.

</details>

<details>
<summary><b>Nur Azizah · Garden Journal</b> (Codex, Gemini)</summary>

<br>

| Tools AI | Konteks penggunaan | Bentuk bantuan dan keterbatasan |
| --- | --- | --- |
| Gemini | Debugging dan perbaikan logika Garden Journal | Membantu meninjau pencatatan jumlah buku jurnal berdasarkan nama tanaman. Implementasi awal belum mempertimbangkan perbedaan My EcoPatch atau kebun/lokasi, sehingga tanaman bernama sama di kebun berbeda dianggap sama. Developer kemudian mengevaluasi dan memperbaiki logika pencocokan agar identitas tanaman juga memperhitungkan konteks kebunnya. |
| Gemini | Evaluasi desain fitur filter | Memberi pertimbangan agar filter foto tetap ditampilkan sejak awal, termasuk ketika buku jurnal belum memiliki foto. |
| Gemini × Codex | Debugging antarmuka desktop | Membantu mengidentifikasi dan memperbaiki garis kuning (overflow) saat jendela desktop diperkecil. |
| Gemini | Evaluasi pengujian | Membantu meninjau kelengkapan unit test dan mengidentifikasi bagian yang mungkin masih perlu diuji. |
| Codex | Dokumentasi Garden Journal | Membantu menyusun dan melengkapi dokumentasi akhir setiap file pada modul Garden Journal. |

</details>

<details>
<summary><b>Rheina Uliana · Seed Exchange</b> (DeepSeek, Claude)</summary>

<br>

**Lingkup pengerjaan:** daftar listing, tab Listing Saya, Booking Saya, dan Jelajahi, pencarian dan filter dropdown dengan tombol Reset, halaman detail listing, form tambah dan ubah listing, serta penyesuaian header dan navigasi yang terkait modul.

| Tools AI | Konteks penggunaan | Bentuk bantuan |
| --- | --- | --- |
| Claude | Rancangan UI di Figma, brainstorming, dan review | Mengembangkan ide dan menyusun rancangan berdasarkan referensi desain web. Rancangan dipilih dan disesuaikan sendiri. |
| DeepSeek | Kode Flutter | Membuat draf widget dan layout, refactoring, komentar dokumentasi, serta membantu menganalisis pesan error. |
| Flutter Analyze dan Flutter Test | Verifikasi | Memeriksa kualitas kode dan menjalankan pengujian. |

**Cara kerja:** konteks dan acuan desain web diberikan di awal, pekerjaan dipecah menjadi bagian kecil, dan file yang boleh disentuh dibatasi. Untuk desain, beberapa alternatif diminta lebih dulu sebelum satu dipilih. Saat debugging, output `flutter analyze` atau `flutter test` disertakan, dan AI diminta menunjukkan kekurangan atau risiko, bukan sekadar menyetujui.

**Verifikasi:** membaca diff sebelum diterapkan, menjalankan `flutter analyze` dan `flutter test`, memeriksa tampilan di layar mobile, dan menentukan sendiri file yang masuk ke commit. Data pengguna dan kredensial tidak dimasukkan ke alat AI.

**Contoh prompt:**

- “Samakan bagian filter Seed Exchange dengan desain web. Dropdown dibuat sejajar dengan tombol Reset di sebelah kanan. Jangan mengubah modul lain.”
- “Berikut output test yang gagal. Tolong analisis penyebabnya dan usulkan perbaikan yang diperlukan tanpa melakukan refactoring pada file lain.”

</details>

### Strategi prompt dan alur kerja

| Strategi | Penerapan |
| --- | --- |
| Konteks dan referensi lebih dulu | Menjelaskan modul yang dikerjakan, mengirim potongan kode atau screenshot, dan menunjuk halaman web maupun modul Flutter yang menjadi acuan. |
| Pekerjaan dipecah kecil | Satu permintaan untuk satu bagian, misalnya tab, filter, hero, atau formulir, lalu di-commit sebelum lanjut ke bagian berikutnya. |
| Batasan ruang lingkup | Menyebut file atau modul yang boleh diubah, mempertahankan kode yang sudah berjalan, dan tidak menyentuh file generated. |
| Iterasi dari hasil nyata | Melaporkan gejala yang terlihat di aplikasi atau keluaran `flutter analyze` dan `flutter test`, bukan hanya meminta AI "memperbaiki". |
| Meminta alternatif dan review kritis | Meminta beberapa opsi desain atau penjelasan risiko sebelum memilih, bukan langsung menerima hasil pertama. |
| Verifikasi sebelum dipakai | Membaca diff, menjalankan tes, dan mencoba alur di aplikasi sebelum commit atau push. |

Contoh prompt yang dipakai (diparafrasakan dari percakapan):

- “Jelaskan fungsi file dan widget ini sebelum mengubahnya, lalu tunjukkan bagian yang perlu disesuaikan.”
- “Buat rancangan halaman Plant Library di Figma berdasarkan referensi web, dan beri beberapa alternatif susunan.”
- “Kerjakan My EcoPatch seperti di web. Cicil per tahap dan ikuti design system modul lain.”
- “Lihat hero Smart Care. Bukit dan bunganya masih terlihat gepeng, dan animasinya belum kelihatan.”
- “Tambahkan widget test untuk galat server, daftar kosong, dan layar 320 × 568. Ubah kode aplikasi kalau ketemu bug.”
- “Pastikan filter foto Garden Journal tetap tampil sejak awal, termasuk saat buku jurnal belum punya foto.”
- “Tinjau logika jumlah jurnal per tanaman; pertimbangkan tanaman dengan nama sama di kebun yang berbeda.”
- “Samakan filter Seed Exchange dengan web. Dropdown sejajar dengan tombol Reset di kanan, dan jangan ubah modul lain.”

### Review manusia dan verifikasi

- **Pemeriksaan kode:** diff dibaca untuk memastikan perubahan sesuai permintaan dan tidak melebar ke modul lain. File generated seperti `linux/`, `macos/`, dan `windows/` tidak diikutkan.
- **Analisis dan tes Flutter:** `flutter analyze` dijalankan hingga bersih, lalu `flutter test` untuk seluruh suite. Pengecekan terakhir: 328 tes lulus di CI.
- **Uji langsung:** aplikasi dijalankan sebagai build web lokal dengan backend Django dan akun demo, lalu tampilan serta alur utama dicoba manual.
- **Perbandingan desain:** hasil antarmuka dibandingkan dengan versi web dan modul lain yang sudah ada, termasuk warna, tipografi, radius, dan susunan komponen.
- **Commit bertahap:** perubahan dipecah per topik, diperiksa, lalu di-commit dan di-push hanya setelah disetujui.
- **Video demo:** naskah, urutan adegan, dan hasil rekaman diperiksa ulang; bagian yang tidak sesuai dengan aplikasi dipotong atau diperbaiki.

### Keterbatasan AI dan perbaikan manual

| Temuan | Tindakan |
| --- | --- |
| Rancangan Plant Library di Figma belum sesuai identitas visual EcoPatch | Rancangan dibandingkan dengan aplikasi dan referensi, lalu disesuaikan sebelum dipakai. |
| Hero My EcoPatch awalnya terlihat gepeng dan animasinya belum muncul | Proporsi ilustrasi diperbaiki, animasi ditambahkan, dan dukungan pengaturan kurangi gerakan disiapkan. |
| Daftar kebun gagal dimuat karena endpoint belum tersedia | Respons 404 diverifikasi lebih dulu, lalu endpoint Django, tes kepemilikan, dan uji lokal ditambahkan. |
| Filter foto Garden Journal berpotensi tidak tampil saat buku jurnal belum punya foto | Perilaku disepakati agar filter tetap tampil sejak awal, termasuk ketika daftar foto kosong. |
| Garis kuning muncul saat ukuran jendela desktop diperkecil | Masalah tampilan ditelusuri bersama Gemini dan Codex, diperbaiki, lalu dicek ulang pada ukuran jendela bermasalah. |
| Logika jumlah jurnal menganggap tanaman bernama sama di kebun berbeda sebagai tanaman yang sama | Logika pencocokan diperbaiki agar identitas tanaman juga mempertimbangkan EcoPatch atau kebunnya. |
| Saran AI pada Seed Exchange belum tentu sama dengan versi web | Setiap hasil dibandingkan dengan web; susunan filter, dropdown, dan tombol Reset disesuaikan manual. |
| Materi video dari AI perlu dicek | Narasi dan potongan disesuaikan dengan aplikasi yang sebenarnya; klaim yang tidak sesuai dihapus. |

<details>
<summary><b>Log percakapan dan dokumentasi prompt</b></summary>

Log mentah percakapan tidak semuanya disimpan. Yang tersedia adalah ringkasan prompt di bagian strategi, riwayat commit, dan catatan pengujian. Karena itu, riwayat Git tidak dipakai untuk menebak baris mana yang ditulis manusia atau AI.

| Materi | Status |
| --- | --- |
| Ringkasan prompt per anggota | Tersedia di bagian strategi dan contoh prompt |
| Log Claude, Antigravity, Codex, Gemini, dan DeepSeek | Tidak tersedia lengkap |
| Riwayat Git dan pull request | Tersedia, menunjukkan waktu dan tahapan perubahan |

</details>

> AI digunakan sebagai alat bantu untuk eksplorasi, implementasi, debugging, dokumentasi, dan penyiapan materi demo. Kesesuaian dengan kebutuhan, keputusan desain dan arsitektur, pemeriksaan hasil, serta tanggung jawab atas kualitas akhir tetap berada pada anggota tim.

---

<br>

<div align="center">

**Small Spaces, Greener Living**

Dibuat dengan Flutter · Proyek Akhir Semester PBP Gasal 2026/2027

</div>
