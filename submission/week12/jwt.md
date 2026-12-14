# Week 12 - JWT Login & Proteksi API

Nama: ____________________
NIM: ____________________

---

## Question 1: Mengapa JWT lebih baik daripada session-based authentication?

JWT bersifat **stateless**. Server tidak menyimpan data sesi, karena seluruh informasi identitas pengguna sudah ada di dalam token (bagian payload) dan diverifikasi lewat signature. Session-based authentication menyimpan sesi di memori server atau tabel session di database, sehingga:

- **Skalabilitas**: JWT mudah dipakai di banyak instance server / load balancer tanpa perlu session sharing (sticky session) atau penyimpanan session terpusat.
- **Cocok untuk API & mobile**: client seperti aplikasi mobile, SPA, atau service lain bisa menyimpan dan mengirim token tanpa bergantung pada cookie.
- **Efisiensi**: server tidak perlu query database setiap request untuk mengecek sesi, cukup verifikasi signature token.
- **Cross-domain**: token bisa dikirim lewat header `Authorization`, tidak terikat pada domain/cookie seperti session.
- **Microservice friendly**: satu token dapat divalidasi oleh beberapa service tanpa harus berbagi penyimpanan sesi.

Kekurangan JWT (bukan berarti session selalu kalah): token tidak bisa langsung dicabut sebelum expired, ukurannya lebih besar, dan butuh pengelolaan secret key yang aman. Session lebih mudah untuk revoke instan.

---

## Question 2: Mengapa secret key harus disimpan di environment variable, bukan di application.properties?

Karena `application.properties` **di-commit ke repository Git**. Kalau secret ditulis langsung di sana, siapa pun yang punya akses ke repository (termasuk repository publik atau history Git) bisa membaca secret tersebut, lalu memalsukan token JWT yang valid.

Alasan lain:

- **Keamanan**: environment variable tidak ikut masuk ke source code, sehingga secret tidak bocor lewat Git, screenshot, atau log.
- **Pemisahan konfigurasi dan kode**: kode yang sama bisa dijalankan di lokal, staging, dan produksi dengan secret berbeda tanpa mengubah file.
- **Rotasi secret**: secret bisa diganti kapan saja tanpa mengubah kode atau melakukan commit ulang.
- **Praktik 12-factor app**: konfigurasi sensitif disimpan di environment, bukan di file yang di-version control.
- Di lab ini `application.properties` hanya menyatakan *nama* konfigurasi yang dibutuhkan (`app.jwt.secret=${JWT_SECRET}`), sedangkan *nilainya* diambil dari environment variable.

Catatan: Base64 hanya encoding, bukan enkripsi. Menulis secret Base64 di repository tetap tidak aman.

---

## Question 3: Mengapa JwtAuthenticationFilter harus berjalan sebelum UsernamePasswordAuthenticationFilter?

Karena `JwtAuthenticationFilter` bertugas **membaca header `Authorization: Bearer <token>`, memvalidasi signature & expiry, lalu mengisi `SecurityContextHolder`** dengan objek `Authentication`.

Spring Security memutuskan boleh/tidaknya akses pada tahap otorisasi, yang berjalan **setelah** rangkaian filter autentikasi. Kalau filter JWT dipasang setelah `UsernamePasswordAuthenticationFilter`:

- Request sudah melewati tahap autentikasi bawaan (form login / Basic Auth) dalam kondisi belum terautentikasi.
- `SecurityContextHolder` masih kosong saat aturan `.authenticated()` dievaluasi.
- Akibatnya request dengan token yang sebenarnya valid tetap ditolak `401 Unauthorized`.

Dengan `.addFilterBefore(jwtAuthenticationFilter, UsernamePasswordAuthenticationFilter.class)`, identitas pengguna sudah tersedia lebih dulu, sehingga aturan `requestMatchers("/api/products/**").authenticated()` bisa lolos. Selain itu filter JWT juga berjalan sebelum form login/Basic Auth yang dinonaktifkan, jadi mekanisme autentikasi yang dipakai benar-benar hanya Bearer token.


## Question 4: Mengapa endpoint `/api/auth/**` harus public, sedangkan `/api/products/**` harus authenticated?

- **`/api/auth/**` harus public** karena endpoint login adalah **pintu masuk** untuk mendapatkan token. Saat memanggil `POST /api/auth/login`, pengguna belum punya token. Kalau endpoint ini diproteksi, terjadi deadlock: untuk dapat token harus login, tapi untuk login harus punya token. Karena itu `permitAll()`.
- **`/api/products/**` harus authenticated** karena berisi **data/resource yang dilindungi** (CRUD produk). Hanya pengguna yang sudah login dan memegang token valid yang boleh membaca atau mengubah data. Aturan `.authenticated()` membuat semua method (GET, POST, PUT, DELETE) menolak request tanpa token atau dengan token tidak valid (401).

Prinsipnya: endpoint yang memberi akses awal bersifat publik, endpoint yang menyajikan data bisnis bersifat terlindungi.



## Question 5: Mengapa token yang sudah dikirim dari browser masih valid setelah logout di frontend?

Karena JWT bersifat statelessdan self-contained. Server tidak menyimpan daftar token aktif, tidak membuat session, dan tidak punya mekanisme blacklist di lab ini. Validitas token hanya ditentukan oleh dua hal:

1. Signature cocok dengan secret key server.
2. Waktu `exp` belum terlewat (di lab ini 24 jam).

Logout di frontend hanya menjalankan `localStorage.removeItem('jwtToken')` lalu redirect ke `login.html`. Itu **hanya menghapus token dari penyimpanan browser**, bukan memberitahu server. Token yang sudah tersalin (misalnya lewat DevTools, log, atau request sebelumnya) tetap diterima server sampai masa berlakunya habis.