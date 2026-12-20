# InventoryPro --- Project Handoff

> **Dokumen handoff utama untuk AI Agent / coding agent.**\
> Gunakan dokumen ini sebagai sumber konteks utama ketika mengembangkan
> InventoryPro. Jangan meminta Project Owner menjelaskan ulang hal-hal
> yang sudah ditetapkan di sini. Jika workspace sudah berisi kode, audit
> kondisi aktual terlebih dahulu dan lanjutkan dari keadaan proyek yang
> ada.

## 1. Identitas Proyek

-   **Nama aplikasi:** InventoryPro
-   **Jenis aplikasi:** Mobile application untuk manajemen persediaan
    gudang koperasi desa merahputih
-   **Platform:** Android
-   **Framework:** Flutter
-   **Bahasa:** Dart
-   **Konteks akademik:** Proyek akhir mata kuliah Mobile Programming
-   **Institusi/program:** UNIPDU Jombang --- Sistem Informasi
-   **Tema:** Tema 8 --- Manajemen Inventaris / Stok Gudang
-   **Pemilik keputusan produk:** Project Owner (mahasiswa/pengembang
    proyek)

### Tujuan aplikasi

InventoryPro membantu gudang koperasi desa merah putih mengelola data barang, supplier,
kategori, transaksi barang masuk dan keluar, persediaan,
batch/kedaluwarsa, riwayat, dan laporan. Semua perubahan stok harus
dapat ditelusuri ke transaksi dan pengguna yang melakukannya.

Contoh barang: beras, gula, minyak goreng, tepung, mi instan, garam, dan
kebutuhan pokok lainnya.

## 2. Prinsip Pengembangan

### Feature First, UI/UX Later

Prioritas utama adalah fitur dan logika bisnis yang benar-benar
berjalan. Gunakan tampilan sederhana, jelas, dan fungsional terlebih
dahulu. Jangan menghabiskan waktu membuat UI kompleks sebelum alur data,
validasi, autentikasi, dan transaksi berfungsi.

Prinsip kerja: 1. Audit proyek yang sudah ada sebelum mengubah file. 2.
Pahami struktur, dependensi, versi Flutter/Dart, konfigurasi Android,
dan kondisi build. 3. Pertahankan kode yang sudah benar; jangan membuat
ulang proyek tanpa alasan kuat. 4. Implementasikan secara bertahap per
modul. 5. Jangan membuat fitur palsu atau tombol yang tidak memiliki
fungsi. 6. Jangan mengarang hasil pengujian. Jalankan perintah dan
laporkan hasil aktual. 7. Jika ada keputusan teknis kecil yang wajar,
pilih solusi sederhana dan jelaskan. Tanyakan kepada Project Owner hanya
jika ada keputusan bisnis besar yang benar-benar belum ditetapkan. 8.
Sebelum mengganti desain database atau aturan bisnis inti, jelaskan
dampaknya dan minta persetujuan.

## 3. Pengguna, Role, dan Hak Akses

InventoryPro memiliki dua role utama: **Admin** dan **Petugas Gudang**.

### 3.1 Admin

Admin adalah pengelola dan pengawas sistem. Admin memiliki akses penuh
sesuai kebutuhan operasional.

Admin dapat: - Login dan logout. - Melihat dashboard dan seluruh
ringkasan gudang. - Membuat akun karyawan/Petugas Gudang. - Mengelola
akun karyawan: melihat, mengubah informasi yang diizinkan, mengaktifkan
atau menonaktifkan akun, dan mengatur akses sesuai kebijakan. -
Mengelola kategori barang. - Mengelola data barang: tambah, lihat, ubah,
dan menonaktifkan barang. - Mengelola supplier. - Mencatat transaksi
barang masuk. - Mencatat transaksi barang keluar. - Melihat seluruh
transaksi dan riwayat aktivitas. - Memantau seluruh stok dan peringatan
stok minimum. - Melihat laporan lengkap. - Melakukan prosedur koreksi
transaksi dengan jejak audit; jangan menghapus jejak transaksi secara
diam-diam. - Melihat foto/dokumentasi barang.

### 3.2 Petugas Gudang

Petugas adalah karyawan yang menjalankan aktivitas operasional gudang.

Petugas dapat: - Login dan logout menggunakan akun yang dibuat Admin. -
Melihat dashboard operasional. - Melihat data barang, kategori,
supplier, dan stok. - Mencatat transaksi barang masuk. - Mencatat
transaksi barang keluar. - Mengambil/melampirkan foto barang sesuai alur
transaksi. - Melihat riwayat transaksi yang dibuatnya atau yang
diizinkan. - Melihat peringatan stok minimum. - Melihat dan mengubah
informasi profil pribadi yang diizinkan.

Petugas tidak dapat: - Membuat akun Admin atau menaikkan role dirinya
sendiri. - Membuat, mengubah, atau menghapus data master
barang/kategori/supplier, kecuali kebijakan tersebut kelak disetujui
secara eksplisit. - Menghapus transaksi yang sudah tercatat. - Mengubah
transaksi yang sudah dikonfirmasi secara langsung. Jika ada kesalahan,
ajukan koreksi kepada Admin agar perubahan tercatat dan dapat diaudit. -
Mengakses pengelolaan pengguna dan pengaturan sistem.

### 3.3 Kebijakan pembuatan akun

**Tidak ada registrasi publik yang memungkinkan pengguna memilih role.**

Alur pembuatan akun: 1. Admin login. 2. Admin membuka menu Manajemen
Pengguna. 3. Admin memilih Tambah Pengguna/Karyawan. 4. Admin mengisi
nama, email, dan informasi akun yang diperlukan. 5. Sistem membuat akun
autentikasi dan profil pengguna dengan role `petugas`. 6. Akun dapat
digunakan karyawan untuk login. 7. Hanya proses admin tepercaya yang
boleh membuat atau menetapkan akun `admin`.

Jangan menyimpan password plaintext di SQLite atau Firestore. Jika
menggunakan Firebase Authentication, gunakan Firebase Authentication
untuk kredensial. Profil pengguna menyimpan UID, nama, email, role,
status, dan timestamp, bukan password.

**Catatan keamanan:** Jangan percaya role yang dikirim dari form/client.
Role harus ditetapkan oleh proses tepercaya dan aturan backend/security
rules harus mencegah Petugas mengubah role sendiri. Periksa kemampuan
dan batasan Firebase Authentication yang benar-benar digunakan; jangan
mengklaim bahwa Firebase Auth otomatis menyimpan role aplikasi.

### 3.4 Otorisasi

Validasi role harus diterapkan pada: - Navigasi dan tampilan UI. - GetX
controller / use-case / service. - Repository atau lapisan data. -
Backend / Firestore Security Rules bila menggunakan Firebase.

Menyembunyikan tombol saja bukan sistem otorisasi yang memadai.

## 4. Alur Bisnis Utama

### 4.1 Persiapan data master

1.  Admin membuat kategori.
2.  Admin membuat data supplier.
3.  Admin membuat data barang dan memilih kategori.
4.  Sistem membuat kode barang secara otomatis berdasarkan kategori.
5.  Barang tersedia untuk dipilih pada transaksi masuk dan keluar.

### 4.2 Barang masuk

1.  Admin atau Petugas login.
2.  Pengguna membuka menu Barang Masuk.
3.  Pengguna membuat transaksi dan memilih supplier.
4.  Pengguna memilih satu atau beberapa barang yang sudah terdaftar.
5.  Pengguna memasukkan kuantitas, harga beli, dan informasi
    batch/tanggal kedaluwarsa bila relevan.
6.  Pengguna dapat melampirkan foto penerimaan barang.
7.  Sistem memvalidasi input.
8.  Sistem menyimpan header transaksi dan detail transaksi.
9.  Sistem menambah stok dan mencatat stock movement secara atomik.
10. Transaksi masuk muncul pada riwayat dan laporan.

### 4.3 Barang keluar

1.  Admin atau Petugas membuka menu Barang Keluar.
2.  Pengguna memasukkan tujuan/keterangan pengeluaran.
3.  Pengguna memilih barang dan kuantitas.
4.  Sistem memeriksa stok yang tersedia.
5.  Jika stok tidak cukup, transaksi ditolak dengan pesan yang jelas.
6.  Jika stok cukup, sistem menyimpan transaksi, mengurangi stok, dan
    mencatat stock movement secara atomik.
7.  Transaksi muncul pada riwayat dan laporan.

### 4.4 Monitoring

Sistem membandingkan stok terkini dengan batas minimum barang. Jika stok
kurang dari atau sama dengan batas minimum, tampilkan peringatan stok
menipis.

### 4.5 Laporan dan riwayat

Laporan harus dibangun dari data transaksi dan stok yang tersimpan,
bukan angka statis. Admin dapat melihat keseluruhan data. Petugas hanya
mendapat lingkup riwayat/laporan yang diizinkan.

## 5. Aturan Kode Barang Otomatis

**Kode barang dibuat otomatis oleh sistem berdasarkan inisial
kategori.** Pengguna tidak mengetik kode barang secara manual.

Contoh: - Kategori Beras → prefix `BRS` - Kategori Gula → prefix `GUL` -
Kategori Minyak Goreng → prefix `MGR` - Kategori Tepung → prefix `TPG` -
Kategori Mi Instan → prefix `MIE` - Kategori Garam → prefix `GRM`

Contoh hasil kode: - `BRS001` - `BRS002` - `GUL001` - `MGR001`

### Aturan yang harus diterapkan

1.  Setiap kategori mempunyai prefix/inisial yang disimpan sebagai
    atribut kategori, misalnya `code_prefix`.
2.  Prefix dibuat atau ditentukan Admin ketika membuat kategori. Sistem
    dapat menyarankan inisial otomatis dari nama kategori, tetapi Admin
    harus dapat memeriksa dan mengubahnya sebelum kategori digunakan.
3.  Prefix dinormalisasi menjadi huruf kapital dan hanya menggunakan
    karakter yang diizinkan (disarankan A--Z).
4.  Nomor urut dibuat per prefix/kategori, menggunakan padding tiga
    digit sebagai format awal (`001`, `002`, dan seterusnya).
5.  Kode barang harus unik secara global.
6.  Pembuatan kode harus aman terhadap dua proses pembuatan barang
    secara bersamaan. Gunakan transaksi database/constraint unik dan
    mekanisme sequence yang aman; jangan hanya menghitung jumlah barang
    lalu menambahkan satu tanpa perlindungan konkurensi.
7.  Kode yang sudah diberikan tidak berubah jika nama barang diubah.
8.  Jika barang dinonaktifkan, kode tersebut tidak boleh dipakai ulang.
9.  Jika prefix kategori diubah setelah ada barang, jangan otomatis
    mengganti kode barang lama. Kode lama harus tetap stabil. Kode untuk
    barang baru mengikuti kebijakan prefix yang berlaku.
10. Jika terjadi konflik kode, sistem harus menangani retry atau
    menampilkan error yang dapat ditindaklanjuti, bukan menyimpan kode
    duplikat.

Contoh struktur data kategori: - `id` - `category_name` -
`code_prefix` - `description` - `created_at` - `updated_at`

Contoh struktur data barang: - `id` - `product_code` (unik, dibuat
otomatis) - `product_name` - `category_id` - `unit` - `purchase_price` -
`selling_price` (opsional sesuai kebutuhan) - `minimum_stock` -
`image_path` / `image_url` - `current_stock` (jika dipakai sebagai cache
stok, harus selalu konsisten dengan transaksi) - `is_active` -
`created_at` - `updated_at`

## 6. Aturan Stok dan Transaksi

Rumus dasar:

`Stok akhir = Stok awal + total barang masuk - total barang keluar`

Aturan: 1. Barang masuk menambah stok. 2. Barang keluar mengurangi stok.
3. Stok tidak boleh negatif. 4. Kuantitas transaksi harus positif. 5.
Validasi stok dilakukan kembali pada saat transaksi disimpan, bukan
hanya saat form dibuka. 6. Header transaksi, detail transaksi, perubahan
stok, dan stock movement harus disimpan dalam satu database transaction
bila menggunakan SQLite. 7. Jika salah satu langkah gagal, seluruh
operasi harus rollback. 8. Setiap pergerakan stok menyimpan stok sebelum
dan sesudah perubahan. 9. Jangan menghapus permanen barang yang telah
memiliki riwayat transaksi; gunakan `is_active` atau status arsip. 10.
Koreksi transaksi harus dapat diaudit dan tidak boleh menghilangkan
jejak awal.

### Batch dan FEFO

Untuk barang yang mempunyai masa kedaluwarsa, dukung pencatatan batch: -
Setiap penerimaan dapat membuat batch. - Batch menyimpan tanggal
kedaluwarsa, kuantitas awal, dan kuantitas tersisa. - Saat pengeluaran,
sistem memprioritaskan batch dengan tanggal kedaluwarsa terdekat (FEFO:
First Expired, First Out). - Jangan memaksakan tanggal kedaluwarsa untuk
barang yang memang tidak membutuhkannya.

## 7. Modul Fitur

Modul yang direncanakan: 1. Authentication: login, logout, pembuatan
akun karyawan oleh Admin, session, role. 2. Dashboard: ringkasan sesuai
role. 3. Inventory/Product: data barang, kode otomatis, stok, foto,
status aktif. 4. Categories: kategori dan prefix kode. 5. Suppliers:
data supplier. 6. Stock In: transaksi barang masuk. 7. Stock Out:
transaksi barang keluar. 8. Stock Monitoring: stok saat ini dan
peringatan minimum. 9. Batches/Expiry: batch dan kedaluwarsa/FEFO. 10.
Transaction History: riwayat dan audit. 11. Reports: laporan persediaan
dan transaksi. 12. Profile: profil pengguna.

## 8. Teknologi dan Arsitektur

Stack yang direncanakan: - Flutter + Dart untuk aplikasi Android. - GetX
untuk state management, dependency injection, dan routing. - SQLite
(`sqflite`) untuk penyimpanan lokal dan CRUD. - Firebase Authentication
untuk autentikasi jika konfigurasi proyek mendukung. - Cloud Firestore
untuk data cloud/sinkronisasi pada tahap cloud. - `image_picker` atau
`camera` untuk pengambilan foto. - REST API harus digunakan untuk
kebutuhan nyata dan dijelaskan tujuan serta sumbernya. Jangan
menambahkan integrasi API palsu hanya untuk memenuhi daftar teknologi.

### Arsitektur

Gunakan pendekatan **feature-first** dan pemisahan tanggung jawab yang
sederhana. Hindari overengineering. Contoh struktur awal (boleh
disesuaikan dengan workspace yang sudah ada):

``` text
lib/
├── main.dart
├── app/
│   ├── routes/
│   ├── bindings/
│   └── themes/
├── data/
│   ├── models/
│   ├── providers/
│   └── repositories/
├── modules/
│   ├── auth/
│   ├── dashboard/
│   ├── inventory/
│   ├── categories/
│   ├── suppliers/
│   ├── stock_in/
│   ├── stock_out/
│   ├── stock_monitoring/
│   ├── reports/
│   ├── users/
│   └── profile/
├── services/
│   ├── database_service.dart
│   ├── firebase_service.dart
│   ├── api_service.dart
│   └── camera_service.dart
└── widgets/
```

Jangan memindahkan atau merombak seluruh struktur bila proyek yang ada
sudah memiliki pola yang baik. Konsistensi lebih penting daripada
mengikuti contoh folder secara kaku.

## 9. Rancangan Data Konseptual

Skema berikut adalah rancangan konseptual yang harus diaudit dan
disempurnakan sebelum implementasi. Jelaskan perubahan penting sebelum
mengubah desain inti.

### users

-   `id`
-   `auth_uid` (UID Firebase bila digunakan)
-   `name`
-   `email`
-   `role` (`admin` atau `petugas`)
-   `is_active`
-   `created_at`
-   `updated_at`

Jangan simpan password plaintext di tabel ini.

### categories

-   `id`
-   `category_name`
-   `code_prefix` (unik)
-   `description`
-   `created_at`
-   `updated_at`

### products

-   `id`
-   `product_code` (unik, otomatis)
-   `product_name`
-   `category_id` (FK)
-   `unit`
-   `purchase_price`
-   `selling_price` (opsional)
-   `minimum_stock`
-   `image_path` / `image_url`
-   `current_stock` (opsional sebagai nilai cache yang dijaga
    konsistensinya)
-   `is_active`
-   `created_at`
-   `updated_at`

### suppliers

-   `id`
-   `supplier_name`
-   `phone`
-   `address`
-   `is_active`
-   `created_at`
-   `updated_at`

### stock_in

-   `id`
-   `transaction_code` (unik)
-   `supplier_id` (FK)
-   `user_id` (FK)
-   `transaction_date`
-   `notes`
-   `created_at`

### stock_in_details

-   `id`
-   `stock_in_id` (FK)
-   `product_id` (FK)
-   `quantity`
-   `purchase_price`

### stock_out

-   `id`
-   `transaction_code` (unik)
-   `user_id` (FK)
-   `transaction_date`
-   `destination`
-   `notes`
-   `created_at`

### stock_out_details

-   `id`
-   `stock_out_id` (FK)
-   `product_id` (FK)
-   `batch_id` (FK, nullable bila batch tidak digunakan)
-   `quantity`

### stock_batches

-   `id`
-   `product_id` (FK)
-   `stock_in_detail_id` (FK)
-   `expiry_date` (nullable bila tidak relevan)
-   `initial_quantity`
-   `remaining_quantity`
-   `created_at`

### stock_movements

-   `id`
-   `product_id` (FK)
-   `user_id` (FK)
-   `reference_type` (stock_in / stock_out / adjustment)
-   `reference_id`
-   `movement_type`
-   `quantity`
-   `stock_before`
-   `stock_after`
-   `created_at`

Tambahkan tabel sequence/code counter atau mekanisme sejenis untuk
membuat `product_code` secara aman. Pastikan desain final mempunyai
primary key, foreign key, unique constraint, index, tipe data, dan
aturan penghapusan yang tepat. Gunakan format timestamp konsisten dan
pertimbangkan kebutuhan sinkronisasi cloud.

## 10. Milestone Mata Kuliah

Persyaratan dan jadwal proyek: - **Meeting 10:** penetapan
kelompok/tema, wireframe/navigasi, proposal singkat. - **Meeting 11:**
modul autentikasi Login/Register bekerja. - **Meeting 12:** fitur
perangkat (kamera/lokasi) terintegrasi ke fitur utama. - **Meeting 13:**
SQLite CRUD lokal bekerja. - **Meeting 14:** Firebase/Supabase cloud
database dan sinkronisasi. - **Meeting 15:** testing, perbaikan bug,
release build/APK. - **UAS:** presentasi dan demo aplikasi.

Kompetensi yang perlu dibuktikan: - REST API. - SQLite. - Authentication
Login/Register. - GetX. - Firebase/Supabase cloud database. - Minimal
satu fitur perangkat, misalnya kamera. - Testing dan dokumentasi.

Deliverables: - Source code di GitHub/GitLab. - APK. - Dokumentasi
ringkas berisi deskripsi aplikasi, arsitektur, cara menjalankan, dan
pembagian kerja. - Presentasi/demo; setiap anggota memahami dan dapat
menjelaskan modulnya.

## 11. Batas Scope Pengerjaan Saat Ini

**Jika Project Owner belum memberi instruksi untuk melanjutkan milestone
berikutnya, fokus implementasi saat ini adalah sampai Meeting 11.**

Prioritas: 1. Audit workspace dan lingkungan Flutter. 2. Pastikan
aplikasi dapat dijalankan. 3. Siapkan struktur modular seperlunya. 4.
Setup GetX, routing, dan dependency injection. 5. Setup Firebase
Authentication jika konfigurasi dan kredensial proyek tersedia; jika
belum, laporkan kebutuhan konfigurasi dan jangan membuat konfigurasi
palsu. 6. Implementasikan login. 7. Implementasikan pembuatan akun
karyawan oleh Admin (role Petugas secara default), dengan
mempertimbangkan mekanisme autentikasi yang aman. 8. Implementasikan
penyimpanan profil pengguna dan role. 9. Implementasikan session
persistence dan logout. 10. Implementasikan role-based
navigation/authorization. 11. Buat dashboard sementara yang sederhana
untuk Admin dan Petugas. 12. Uji alur autentikasi dan role.

Jangan dulu membangun seluruh CRUD SQLite, transaksi stok lengkap,
kamera, sinkronisasi cloud, dan laporan penuh sebelum diminta atau
sebelum milestone terkait.

**Penting:** Walaupun menu dan halaman fitur berikutnya belum
diimplementasikan, jangan membuat keputusan autentikasi/role yang
menghalangi fitur-fitur tersebut di masa depan.

## 12. Standar Kualitas dan Pengujian

-   Kode harus dapat dibaca dan mudah dipelihara.
-   Pisahkan UI, controller, model, repository, dan service sesuai
    kebutuhan.
-   Validasi form dan tampilkan pesan error yang jelas.
-   Tangani loading, empty state, dan error state.
-   Jangan menaruh business logic penting hanya di widget.
-   Hindari duplikasi logika.
-   Gunakan null safety dan tipe data yang tepat.
-   Jangan hardcode kredensial rahasia ke source control.
-   Tambahkan test untuk aturan bisnis penting, terutama role, kode
    barang unik, dan perhitungan stok ketika modul terkait dibuat.
-   Jalankan `flutter pub get`, `flutter analyze`, dan test yang
    relevan.
-   Perbaiki error yang ditemukan atau laporkan blocker secara
    transparan.

## 13. Format Laporan AI Agent

Setelah setiap fase, laporkan:

1.  **Audit/kondisi awal:** apa yang ditemukan di workspace.
2.  **Pekerjaan selesai:** fitur yang benar-benar sudah dibuat.
3.  **File berubah:** file baru, diubah, atau dihapus beserta alasan.
4.  **Dependensi:** package yang ditambahkan/diubah dan alasannya.
5.  **Cara menjalankan:** langkah yang diperlukan.
6.  **Pengujian:** perintah yang dijalankan dan hasil aktual.
7.  **Keterbatasan/blocker:** konfigurasi, credential, atau keputusan
    yang masih diperlukan.
8.  **Langkah berikutnya:** satu fase yang paling masuk akal untuk
    dikerjakan berikutnya.

Jangan menyatakan fitur selesai jika baru berupa UI statis. Bedakan
antara UI selesai, logic selesai, integrasi selesai, dan sudah diuji.

## 14. Instruksi Pertama untuk AI Agent

Mulai dengan **audit, bukan langsung menulis banyak kode**.

1.  Periksa seluruh workspace proyek yang sedang terbuka.
2.  Identifikasi apakah ini proyek Flutter yang sudah ada atau workspace
    kosong.
3.  Periksa `pubspec.yaml`, versi Flutter/Dart, struktur `lib/`,
    konfigurasi Android, dan dependensi.
4.  Periksa apakah GetX dan Firebase sudah terpasang/terkonfigurasi.
5.  Periksa apakah aplikasi saat ini bisa di-build dan dijalankan.
6.  Jangan menimpa atau menghapus pekerjaan yang sudah ada.
7.  Laporkan:
    -   kondisi proyek saat ini;
    -   struktur folder;
    -   konfigurasi dan dependensi;
    -   masalah/error yang ditemukan;
    -   bagian yang sudah sesuai kebutuhan;
    -   bagian yang belum ada;
    -   rencana implementasi bertahap sampai Meeting 11.
8.  Setelah audit, lanjutkan implementasi secara bertahap sesuai scope
    Meeting 11. Jangan mengerjakan semua fitur masa depan sekaligus.

## 15. Keputusan Produk yang Sudah Ditetapkan

Ringkasan keputusan yang tidak perlu ditanyakan ulang: - Nama aplikasi
adalah InventoryPro. - Aplikasi adalah sistem manajemen stok gudang
sembako. - Ada dua role: Admin dan Petugas Gudang. - Admin membuat akun
karyawan/Petugas; tidak ada registrasi publik yang bebas memilih role. -
Admin juga dapat mencatat barang masuk dan barang keluar. - Petugas juga
dapat mencatat barang masuk dan barang keluar. - Admin mengelola master
barang, kategori, supplier, dan pengguna. - Petugas melihat master data
dan menjalankan transaksi operasional. - Kode barang dibuat otomatis
berdasarkan prefix/inisial kategori, misalnya kategori Beras memakai
`BRS`, sehingga contoh kode barang adalah `BRS001`, `BRS002`. - Kode
barang harus unik dan stabil. - Barang keluar tidak boleh menyebabkan
stok negatif. - Setiap transaksi harus tercatat dan dapat ditelusuri. -
Pendekatan pengembangan adalah Feature First, UI/UX Later. - Fokus
implementasi saat ini sampai Meeting 11 kecuali Project Owner memberi
instruksi baru.

**Gunakan dokumen ini sebagai project handoff utama.** Jika ada
pertentangan antara kondisi kode aktual dan dokumen ini, jangan langsung
menghapus atau mengubah kode; laporkan perbedaannya dan usulkan rencana
penyesuaian.
