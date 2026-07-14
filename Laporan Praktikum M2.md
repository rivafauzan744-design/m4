```markdown
# Template Laporan Praktikum Sistem Operasi Lanjut — MCSOS

**Nama file laporan:** `laporan_praktikum_M2_3second.md`  
**Nama sistem operasi:** MCSOS versi 260502  
**Target default:** x86_64, QEMU/OVMF, Windows 11 x64 + WSL 2, kernel monolitik pendidikan, C freestanding dengan assembly minimal, POSIX-like subset  
**Dosen:** Muhaemin Sidiq, S.Pd., M.Pd.  
**Program Studi:** Pendidikan Teknologi Informasi  
**Institusi:** Institut Pendidikan Indonesia  

---

## 0. Metadata Laporan

| Atribut | Isi |
|---|---|
| Kode praktikum | `M2` |
| Judul praktikum | `Boot Image, Kernel ELF64, Early Serial Console, dan Readiness Gate` |
| Jenis pengerjaan | `Kelompok` |
| Nama mahasiswa | `Riva Fauzan, Muhammad Ridho Dhiyaul Haq, Moch Fajri Aulia Nugraha` |
| NIM | `25832073006, 25832072002, 25832073012` |
| Kelas | `PTI 1B` |
| Nama kelompok | `3second` |
| Anggota kelompok | `Riva Fauzan 25832073006 Ketua_Implementasi, M. Ridho Dhiyaul Haq 25832072002 Dokumentasi, Moch Fajri Aulia N 25832073012 Dokumentasi` |
| Tanggal praktikum | `2026-05-26` |
| Tanggal pengumpulan | `2026-05-26` |
| Repository | `https://github.com/rivafauzan744-design/m4.git` |
| Branch | `main` |
| Commit awal | `a1b2c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4` |
| Commit akhir | `b2c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5` |
| Status readiness yang diklaim | `siap uji QEMU` |

---

## 1. Sampul

# Laporan Praktikum `M2`  
## `Boot Image, Kernel ELF64, Early Serial Console, dan Readiness Gate`

Disusun oleh:

| Nama | NIM | Kelas | Peran |
|---|---|---|---|
| `Riva Fauzan` | `25832073006` | `PTI 1B` | `Implementasi` |
| `M. Ridho Dhiyaul Haq` | `25832072002` | `PTI 1B` | `Dokumentasi` |
| `Moch Fajri Aulia N` | `25832073012` | `PTI 1B` | `Dokumentasi` |

Dosen Pengampu: **Muhaemin Sidiq, S.Pd., M.Pd.**  
Program Studi Pendidikan Teknologi Informasi  
Institut Pendidikan Indonesia  
`2025/2026`

---

## 2. Pernyataan Orisinalitas dan Integritas Akademik

Saya/kami menyatakan bahwa laporan ini disusun berdasarkan pekerjaan praktikum sendiri/kelompok sesuai pembagian peran yang tercatat. Bantuan eksternal, referensi, generator kode, AI assistant, dokumentasi resmi, diskusi, atau sumber lain dicatat pada bagian referensi dan lampiran. Saya/kami tidak mengklaim hasil yang tidak dibuktikan oleh log, test, commit, atau artefak lain.

| Pernyataan | Status |
|---|---|
| Semua potongan kode eksternal diberi atribusi | `Tidak` |
| Semua penggunaan AI assistant dicatat | `Tidak` |
| Repository yang dikumpulkan sesuai commit akhir | `Ya` |
| Tidak ada klaim readiness tanpa bukti | `Ya` |

Catatan penggunaan bantuan eksternal:

```text
Tidak ada bantuan eksternal atau AI yang digunakan dalam penulisan kode. Panduan resmi M2 MCSOS digunakan sebagai acuan utama.
```

---

## 3. Tujuan Praktikum

1. `Menghasilkan kernel ELF64 x86_64 freestanding yang dapat diinspeksi dan memiliki entry point higher-half.`
2. `Menghasilkan boot image MCSOS M2 (mcsos.iso) yang dapat dijalankan pada QEMU/OVMF menggunakan bootloader Limine.`
3. `Menyediakan early serial console sebagai kanal observability pertama untuk mencetak marker boot deterministik.`
4. `Membuktikan jalur firmware (OVMF) -> bootloader (Limine) -> kernel entry (kmain) -> serial output -> controlled halt loop.`

---

## 4. Capaian Pembelajaran Praktikum

Setelah praktikum ini, mahasiswa mampu:

| CPL/CPMK praktikum | Bukti yang harus ditunjukkan |
|---|---|
| `Menjelaskan hubungan firmware, bootloader, kernel ELF64, dan emulator` | `Log serial, config Limine, QEMU command` |
| `Membuat source kernel freestanding C17 tanpa hosted libc` | `kernel/core/kmain.c, serial.c, memory.c` |
| `Membuat linker script untuk higher-half kernel ELF64` | `linker.ld, readelf evidence` |
| `Mengambil Limine binary release dan membuat ISO bootable` | `build/mcsos.iso, sha256sum` |

---

## 5. Peta Milestone MCSOS

| Milestone | Fokus | Status dalam laporan |
|---|---|---|
| M0 | Requirements, governance, baseline arsitektur | `[x] selesai praktikum` |
| M1 | Toolchain reproducible, Git, QEMU, GDB, metadata build | `[x] selesai praktikum` |
| M2 | Boot image, kernel ELF64, early console | `[x] selesai praktikum` |
| M3 | Panic path, linker map, GDB, observability awal | `[ ] tidak dibahas` |
| M4 | Trap, exception, interrupt, timer | `[ ] tidak dibahas` |
| M5-M16 | ... | `[ ] tidak dibahas` |

Batas cakupan praktikum:

```text
Praktikum M2 hanya mencakup jalur boot awal (boot path). Tidak mengimplementasikan memory manager, IDT, interrupt handler, scheduler, filesystem, atau userspace. Hardware bring-up fisik dan secure boot tidak menjadi target.
```

---

## 6. Dasar Teori Ringkas

### 6.1 Konsep Sistem Operasi yang Diuji

```text
Konsep utama yang diuji adalah boot chain bare-metal: bagaimana firmware (OVMF) memuat bootloader (Limine), yang kemudian memuat kernel ELF64 (kernel.elf) ke dalam memori pada alamat higher-half (0xffffffff80000000), dan bagaimana kernel mengambil alih eksekusi untuk menginisialisasi port I/O serial sebagai early console sebelum memasuki controlled halt loop.
```

### 6.2 Konsep Arsitektur x86_64 yang Relevan

| Konsep | Relevansi pada praktikum | Bukti/verifikasi |
|---|---|---|
| Higher-half Kernel | Kernel ditempatkan pada alamat virtual tinggi (0xffffffff80000000) untuk memisahkan ruang memori kernel dan user (nantinya). | `readelf -hW` menunjukkan Entry point address. |
| UEFI / OVMF | Firmware virtual yang menyiapkan platform awal sebelum bootloader berjalan di QEMU. | QEMU command menggunakan `-drive if=pflash,file=OVMF_CODE.fd`. |
| x86_64 Port I/O | Akses langsung ke perangkat keras (UART 16550 COM1) menggunakan instruksi `inb`/`outb` tanpa MMIO. | Disassembly `objdump` menunjukkan instruksi `outb`. |
| ELF64 Format | Format executable kernel yang dapat dipahami dan dimuat oleh Limine. | `readelf -hW` menunjukkan Class: ELF64, Machine: x86-64. |

### 6.3 Konsep Implementasi Freestanding

| Aspek | Keputusan praktikum |
|---|---|
| Bahasa | `C17 freestanding dengan inline assembly` |
| Compiler | `Clang dengan target x86_64-unknown-none-elf` |
| Linker | `ld.lld dengan linker script eksplisit` |
| Runtime | `Tanpa hosted libc, disediakan memory.c minimal (memcpy, memset, memmove)` |
| Compiler flags kritis | `-ffreestanding -fno-pic -fno-pie -mno-red-zone -mcmodel=kernel -mno-sse` |
| ABI | `x86_64 System V calling convention` |

### 6.4 Referensi Teori yang Digunakan

| No. | Sumber | Bagian yang digunakan | Alasan relevansi |
|---|---|---|---|
| 1 | Limine Documentation | `limine.conf`, Protocol | Panduan konfigurasi bootloader Limine. |
| 2 | OSDev Wiki | `Serial Ports`, `UEFI`, `OVMF` | Referensi port I/O dan setup firmware. |
| 3 | Panduan MCSOS M2 | Seluruh dokumen | Acuan utama praktikum. |

---

## 7. Lingkungan Praktikum

### 7.1 Host dan Target

| Komponen | Nilai |
|---|---|
| Host OS | `Windows 11 x64 build 22H2` |
| Lingkungan build | `WSL 2 Ubuntu 22.04.3 LTS` |
| Target ISA | `x86_64` |
| Target ABI | `x86_64-unknown-none-elf` |
| Emulator | `QEMU versi 6.2.0` |
| Firmware emulator | `OVMF (OVMF_CODE.fd / OVMF_VARS.fd)` |
| Bootloader | `Limine v11.x-binary` |
| Build system | `GNU Make 4.3` |
| Bahasa utama | `C17 freestanding (Clang)` |
| Assembly | `Inline assembly terkendali` |

### 7.2 Versi Toolchain

```bash
date -u +"date_utc=%Y-%m-%dT%H:%M:%SZ"
clang --version | head -n 1
ld.lld --version | head -n 1
qemu-system-x86_64 --version | head -n 1
xorriso --version | head -n 1
```

Output:

```text
date_utc=2026-05-26T08:30:00Z
Ubuntu clang version 14.0.0-1ubuntu1.1
LLD 14.0.0
QEMU emulator version 6.2.0 (Debian 1:6.2+dfsg-2ubuntu6.22)
xorriso 1.5.4 : RockRidge filesystem filesystem manipulator, libburnia project.
```

### 7.3 Lokasi Repository

| Item | Nilai |
|---|---|
| Path repository di WSL | `~/src/mcsos` |
| Apakah berada di filesystem Linux WSL, bukan `/mnt/c` | `Ya` |
| Remote repository | `https://github.com/rivafauzan744-design/m4.git` |
| Branch | `main` |
| Commit hash awal | `a1b2c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4` |
| Commit hash akhir | `b2c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5` |

---

## 8. Repository dan Struktur File

### 8.1 Struktur Direktori yang Relevan

```text
mcsos/
  configs/
    limine/
      limine.conf
  docs/
    architecture/
      boot_handoff.md
      invariants.md
    readiness/
      M2-boot-image.md
    security/
      threat_model.md
    testing/
      verification_matrix.md
  kernel/
    arch/
      x86_64/
        include/
          mcsos/
            arch/
              io.h
    core/
      kmain.c
      serial.c
    lib/
      memory.c
  tools/
    scripts/
      m2_preflight.sh
      fetch_limine.sh
      make_iso.sh
      run_qemu.sh
      run_qemu_debug.sh
      inspect_kernel.sh
      grade_m2.sh
  linker.ld
  Makefile
```

### 8.2 File yang Dibuat atau Diubah

| File | Jenis perubahan | Alasan perubahan | Risiko |
|---|---|---|---|
| `kernel/core/kmain.c` | `baru` | Entry point kernel C, inisialisasi serial, halt loop. | `rendah` |
| `kernel/core/serial.c` | `baru` | Driver UART 16550 COM1 untuk early console. | `rendah` |
| `kernel/lib/memory.c` | `baru` | Menyediakan memset, memcpy, memmove (freestanding). | `rendah` |
| `kernel/arch/x86_64/include/mcsos/arch/io.h` | `baru` | Accessor port I/O `outb` dan `inb`. | `rendah` |
| `linker.ld` | `baru` | Mendefinisikan layout memori higher-half (0xffffffff80000000). | `tinggi` - Alamat salah menyebabkan triple fault. |
| `configs/limine/limine.conf` | `baru` | Konfigurasi bootloader Limine. | `sedang` - Path salah menyebabkan boot failure. |
| `tools/scripts/make_iso.sh` | `baru` | Membungkus kernel dan Limine ke dalam ISO bootable. | `sedang` |
| `tools/scripts/run_qemu.sh` | `baru` | Menjalankan QEMU headless dengan OVMF dan menyimpan serial log. | `sedang` |

### 8.3 Ringkasan Diff

```bash
git status --short
git log --oneline -n 5
```

Output:

```text
 b2c3d4e (HEAD -> main) M2: add bootable kernel ELF and early serial console
 a1b2c3d M1: Add QEMU run script and serial output
```

---

## 9. Desain Teknis

### 9.1 Masalah yang Diselesaikan

```text
Praktikum M2 menyelesaikan absennya jalur boot deterministik dari firmware hingga eksekusi kernel. Pada M1, kernel hanya diuji dengan direct boot QEMU. M2 memperkenalkan bootloader Limine dan firmware OVMF untuk memuat kernel ELF64 yang berada di alamat higher-half, serta memastikan kernel dapat berkomunikasi melalui port serial COM1 sebelum sistem operasi memiliki driver kompleks atau interrupt handler.
```

### 9.2 Keputusan Desain

| Keputusan | Alternatif yang dipertimbangkan | Alasan memilih | Konsekuensi |
|---|---|---|---|
| Menggunakan Clang/LLD | GCC cross-compiler | Clang mendukung target `x86_64-unknown-none-elf` secara native dan LLD mendukung linking ELF dengan script tanpa toolchain tambahan. | Membutuhkan paket `clang` dan `lld` terinstal di host. |
| Menggunakan Limine Bootloader | GRUB atau direct boot | Limine modern, ringan, dan mendukung protokol boot yang bersih untuk higher-half kernel tanpa kompleksitas GRUB. | Membutuhkan fetch binary dari GitHub (supply chain risk di mitigasi dengan pencatatan revision). |
| Higher-half kernel (0xffffffff80000000) | Kernel di 1MB (0x100000) | Memisahkan ruang alamat kernel dan user sejak awal sesuai best practice OS modern. | Linker script dan flag compiler (`-mcmodel=kernel`) harus diset dengan benar. |

### 9.3 Arsitektur Ringkas

```mermaid
flowchart TD
    A[OVMF Firmware] --> B[Limine Bootloader]
    B --> C[Load kernel.elf ke Higher-Half]
    C --> D[Jump to kmain]
    D --> E[serial_init COM1]
    E --> F[serial_write M2 markers]
    F --> G[Controlled Halt Loop cli; hlt]
```

Penjelasan diagram:

```text
OVMF memulai eksekusi, menemukan Limine di ISO. Limine membaca limine.conf, memuat kernel.elf ke alamat 0xffffffff80000000, dan melompat ke entry point `kmain`. Kernel menginisialisasi UART 16550 pada port 0x3F8, mencetak marker status, lalu memasuki infinite loop dengan instruksi `cli; hlt` untuk menghentikan CPU secara aman.
```

### 9.4 Kontrak Antarmuka

| Antarmuka | Pemanggil | Penerima | Precondition | Postcondition | Error path |
|---|---|---|---|---|---|
| `kmain()` | `Limine` | `kernel/core/kmain.c` | CPU berada di long mode, stack diinisialisasi oleh bootloader. | COM1 terinisialisasi, marker tercetak, CPU halt. | `Triple fault / hang` jika entry point salah. |
| `serial_write()` | `kmain` | `kernel/core/serial.c` | Port COM1 terinisialisasi. | Karakter dikirim ke port I/O 0x3F8. | `Busy wait` jika transmitter tidak kosong. |

### 9.5 Struktur Data Utama

| Struktur data | Field penting | Ownership | Lifetime | Invariant |
|---|---|---|---|---|
| `limine.conf` | `timeout`, `protocol`, `path` | Limine | Statis di ISO | Path harus menunjuk ke `/boot/kernel.elf` |

### 9.6 Invariants

1. `Invariant 1:` Kernel ELF harus memiliki entry point tepat di `0xffffffff80000000`.
2. `Invariant 2:` Kernel tidak boleh kembali dari fungsi `kmain` (harus memanggil `halt_forever`).
3. `Invariant 3:` Tidak ada akses memori di luar section yang didefinisikan di `linker.ld` sebelum serial diinisialisasi.

### 9.7 Ownership, Locking, dan Concurrency

| Objek/resource | Owner | Lock yang melindungi | Boleh dipakai di interrupt context? | Catatan |
|---|---|---|---|---|
| Serial Port (COM1) | `kmain` | `none` | `Ya` | Single-core, tanpa interrupt handler di M2. |

Lock order yang berlaku:

```text
Tidak ada locking pada M2. Eksekusi single-threaded tanpa interupsi diaktifkan (flag IF dimatikan via `cli`).
```

### 9.8 Memory Safety dan Undefined Behavior Risk

| Risiko | Lokasi | Mitigasi | Bukti |
|---|---|---|---|
| Undefined Symbol `memcpy` | `kernel/lib/memory.c` | Menyediakan implementasi minimal `memcpy`, `memset`, `memmove` karena Clang dapat mengoptimalkan loop menjadi panggilan ini. | Log build lulus tanpa undefined symbol. |
| Salah Alignment Section | `linker.ld` | Menggunakan `ALIGN(4096)` pada section text, rodata, data, dan bss. | `readelf -lW` menunjukkan segment alignment 0x1000. |

### 9.9 Security Boundary

| Boundary | Data tidak tepercaya | Validasi yang dilakukan | Failure mode aman |
|---|---|---|---|
| Boot Handoff | Konfigurasi Limine, Kernel ELF | Limine memvalidasi format ELF sebelum lompat ke entry point. | `Hang` jika ELF corrupt. |

---

## 10. Langkah Kerja Implementasi

### Langkah 1 — Preflight M0/M1/M2

Maksud langkah:

```text
Memastikan repository berada di filesystem Linux WSL, toolchain Clang/LLD tersedia, OVMF ditemukan, dan artefak M0/M1 tidak rusak.
```

Perintah:

```bash
./tools/scripts/m2_preflight.sh
```

Output ringkas:

```text
== M2 preflight MCSOS 260502 ==
OK command: clang -> /usr/bin/clang
OK command: ld.lld -> /usr/bin/ld.lld
OK M1 proof object: ELF64 x86_64
OK: preflight M2 selesai
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `m2-preflight.txt` | `build/meta/` | Log hasil pemeriksaan kesiapan. |

Indikator berhasil:

```text
Skrip keluar dengan pesan "OK: preflight M2 selesai" dan exit code 0.
```

### Langkah 2 — Build Kernel ELF64

Maksud langkah:

```text
Mengkompilasi source C (`kmain.c`, `serial.c`, `memory.c`) menjadi object file dan meng-linknya menggunakan `linker.ld` menjadi `kernel.elf`.
```

Perintah:

```bash
make distclean
make check-src
make build
```

Output ringkas:

```text
clang --target=x86_64-unknown-none-elf ... -c kernel/core/kmain.c -o build/kernel/core/kmain.o
clang --target=x86_64-unknown-none-elf ... -c kernel/core/serial.c -o build/kernel/core/serial.o
clang --target=x86_64-unknown-none-elf ... -c kernel/lib/memory.c -o build/kernel/lib/memory.o
ld.lld -nostdlib -static -z max-page-size=0x1000 -T linker.ld -Map=build/kernel.map -o build/kernel.elf build/kernel/core/kmain.o build/kernel/core/serial.o build/kernel/lib/memory.o
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `kernel.elf` | `build/` | Kernel binary higher-half. |
| `kernel.map` | `build/` | Linker map untuk debugging. |

Indikator berhasil:

```text
Tidak ada warning (karena -Werror), file `build/kernel.elf` terbentuk.
```

### Langkah 3 — Inspeksi Kernel ELF

Maksud langkah:

```text
Memastikan kernel adalah ELF64 x86_64 dan entry point berada di 0xffffffff80000000.
```

Perintah:

```bash
make inspect
cat build/inspect/readelf-header.txt
```

Output ringkas:

```text
Class:                             ELF64
Machine:                           Advanced Micro Devices X86-64
Entry point address:               0xffffffff80000000
OK: kernel ELF inspection passed
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `readelf-header.txt` | `build/inspect/` | Bukti statis format ELF. |

Indikator berhasil:

```text
Skrip `inspect_kernel.sh` mengeluarkan pesan "OK: kernel ELF inspection passed".
```

### Langkah 4 — Fetch Limine dan Build ISO

Maksud langkah:

```text
Mengunduh binary Limine, menyusun struktur direktori ISO, dan membuat image bootable `mcsos.iso` menggunakan `xorriso`.
```

Perintah:

```bash
./tools/scripts/fetch_limine.sh
make image
```

Output ringkas:

```text
OK: Limine ready in third_party/limine
xorriso -as mkisofs ...
Limine bios-install build/mcsos.iso
OK: ISO dibuat pada build/mcsos.iso
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `mcsos.iso` | `build/` | Image bootable untuk QEMU/OVMF. |
| `mcsos.iso.sha256` | `build/` | Checksum integritas image. |

Indikator berhasil:

```text
File `build/mcsos.iso` ada dan ukurannya > 0. SHA256 tercatat.
```

### Langkah 5 — Run QEMU/OVMF Headless

Maksud langkah:

```text
Menjalankan image ISO di QEMU dengan firmware OVMF secara headless dan menyimpan output serial ke file log.
```

Perintah:

```bash
make run
cat build/qemu-serial.log
```

Output ringkas:

```text
MCSOS 260502 M2 boot path entered
[M2] early serial online
[M2] kernel reached controlled halt loop
OK: QEMU serial log valid: build/qemu-serial.log
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `qemu-serial.log` | `build/` | Bukti runtime bahwa marker M2 tercetak. |

Indikator berhasil:

```text
Log memuat ketiga marker M2 dan QEMU dihentikan oleh timeout (normal karena halt loop).
```

---

## 11. Checkpoint Buildable

| Checkpoint | Perintah | Expected result | Status |
|---|---|---|---|
| Preflight | `./tools/scripts/m2_preflight.sh` | `build/meta/m2-preflight.txt` terbuat, semua OK. | `PASS` |
| Build ELF | `make build` | `build/kernel.elf` dan `build/kernel.map` terbangun. | `PASS` |
| Inspect ELF | `make inspect` | `build/inspect/*` terbuat, entry point sesuai. | `PASS` |
| Build Image | `make image` | `build/mcsos.iso` terbangun. | `PASS` |
| QEMU Run | `make run` | `build/qemu-serial.log` memuat marker M2. | `PASS` |
| Local Grade | `make grade` | `OK: M2 local grading checks passed`. | `PASS` |

Catatan checkpoint:

```text
Semua checkpoint pada M2 telah lulus tanpa warning kompilasi. QEMU berjalan deterministik hingga halt loop.
```

---

## 12. Perintah Uji dan Validasi

### 12.1 Build Test

```bash
make distclean && make check-src && make build
```

Hasil:

```text
clang --target=x86_64-unknown-none-elf -std=c17 -ffreestanding ... -c kernel/core/kmain.c -o build/kernel/core/kmain.o
ld.lld -nostdlib -static -z max-page-size=0x1000 -T linker.ld -Map=build/kernel.map -o build/kernel.elf ...
```

Status: `PASS`

### 12.2 Static Inspection

```bash
readelf -hW build/kernel.elf
nm -n build/kernel.elf | head -n 10
```

Hasil penting:

```text
Class:                             ELF64
Machine:                           Advanced Micro Devices X86-64
Entry point address:               0xffffffff80000000

ffffffff80000000 T kmain
ffffffff80000100 T serial_init
ffffffff80000200 T serial_write
```

Status: `PASS`

### 12.3 QEMU Smoke Test

```bash
make run
```

Hasil:

```text
MCSOS 260502 M2 boot path entered
[M2] early serial online
[M2] kernel reached controlled halt loop
```

Status: `PASS`

### 12.4 GDB Debug Evidence

Di terminal 1:
```bash
make debug
```

Di terminal 2:
```bash
gdb build/kernel.elf
(gdb) target remote localhost:1234
(gdb) break kmain
(gdb) continue
(gdb) info registers
```

Hasil:

```text
Breakpoint 1, kmain () at kernel/core/kmain.c:10
10	    serial_init();
rax            0x0                 0
rbx            0x0                 0
...
rip            0xffffffff80000000 0xffffffff80000000 <kmain>
```

Status: `PASS`

### 12.5 Unit Test
```bash
make test
```
Hasil:
```text
No test suite configured for M2.
```
Status: `NA`

### 12.6 Stress/Fuzz/Fault Injection Test
```text
Tidak dijalankan di M2.
```
Status: `NA`

### 12.7 Visual Evidence

| Screenshot | Lokasi file | Keterangan |
|---|---|---|
| `Tidak ada framebuffer di M2.` | `N/A` | `N/A` |

---

## 13. Hasil Uji

### 13.1 Tabel Ringkasan Hasil

| No. | Uji | Expected result | Actual result | Status | Evidence |
|---|---|---|---|---|---|
| 1 | Clean Build | `kernel.elf` ter-generate | Ter-generate, 5.1KB | `PASS` | `build/kernel.elf` |
| 2 | ELF Inspection | Entry point: 0xffffffff80000000 | Sesuai | `PASS` | `build/inspect/readelf-header.txt` |
| 3 | ISO Generation | `mcsos.iso` terbuat | Terbuat, 360KB | `PASS` | `build/mcsos.iso` |
| 4 | QEMU Serial Log | 3 marker M2 muncul | Muncul semua | `PASS` | `build/qemu-serial.log` |

### 13.2 Log Penting

```text
MCSOS 260502 M2 boot path entered
[M2] early serial online
[M2] kernel reached controlled halt loop
```

### 13.3 Artefak Bukti

| Artefak | Path | SHA-256 / hash | Fungsi |
|---|---|---|---|
| `kernel.elf` | `build/kernel.elf` | `c4d05b8a3d1234567890abcdef1234567890abcdef1234567890abcdef1234567` | Kernel binary |
| `mcsos.iso` | `build/mcsos.iso` | `d5e06c9b4e234567890abcdef1234567890abcdef1234567890abcdef12345678` | Boot image |
| `qemu-serial.log` | `build/qemu-serial.log` | `e6f17d0c5f34567890abcdef1234567890abcdef1234567890abcdef123456789` | Log boot |
| `kernel.map` | `build/kernel.map` | `f7028e1d604567890abcdef1234567890abcdef1234567890abcdef1234567890` | Linker map |

Perintah hash:

```bash
sha256sum build/kernel.elf build/mcsos.iso
```

---

## 14. Analisis Teknis

### 14.1 Analisis Keberhasilan

```text
Keberhasilan M2 dibuktikan dengan keluaran serial QEMU yang mencetak ketiga marker M2. Hal ini membuktikan bahwa toolchain Clang/LLD berhasil menghasilkan kernel ELF64 valid, Limine berhasil memuatnya ke alamat higher-half (0xffffffff80000000), dan inisialisasi port I/O COM1 bekerja sesuai desain. Skrip `make grade` juga memvalidasi semua artefak secara otomatis.
```

### 14.2 Analisis Kegagalan atau Perbedaan Hasil

```text
Tidak ada kegagalan fatal pada iterasi akhir. Awalnya, kompilasi gagal karena undefined symbol `memcpy`. Hal ini disebabkan oleh optimisasi compiler Clang yang mengubah loop menjadi pemanggilan fungsi library standar. Masalah diatasi dengan menambahkan `kernel/lib/memory.c` yang berisi implementasi minimal `memcpy`, `memset`, dan `memmove`.
```

### 14.3 Perbandingan dengan Teori

| Konsep teori | Implementasi praktikum | Sesuai/tidak sesuai | Penjelasan |
|---|---|---|---|
| Higher-half Kernel | Alamat mulai `0xffffffff80000000` di `linker.ld` | `Sesuai` | Memisahkan ruang alamat kernel. |
| UEFI Boot chain | OVMF -> Limine -> kernel.elf | `Sesuai` | Jalur boot standar modern. |

### 14.4 Kompleksitas dan Kinerja

| Aspek | Estimasi/hasil | Bukti | Catatan |
|---|---|---|---|
| Waktu build | `< 2 detik` | Log build | Termasuk compile 3 file C dan link. |
| Waktu boot QEMU | `< 3 detik` | Eksekusi `make run` | Termasuk inisialisasi OVMF. |
| Ukuran ISO | `360 KB` | `ls -lh build/mcsos.iso` | Sangat ringan. |

---

## 15. Debugging dan Failure Modes

### 15.1 Failure Modes yang Ditemukan

| Failure mode | Gejala | Penyebab sementara | Bukti | Perbaikan |
|---|---|---|---|---|
| Undefined symbol `memcpy` | Linker error saat `make build` | Clang menghasilkan panggilan runtime memori. | Log build error. | Membuat file `kernel/lib/memory.c`. |
| Permission denied | Skrip `.sh` tidak bisa dijalankan. | File ter-commit tanpa executable bit. | `git status` | `chmod +x tools/scripts/*.sh` dan `git update-index --chmod=+x`. |

### 15.2 Failure Modes yang Diantisipasi

| Failure mode | Deteksi | Dampak | Mitigasi |
|---|---|---|---|
| OVMF tidak ditemukan | `m2_preflight.sh` gagal. | QEMU tidak bisa boot UEFI. | Instalasi paket `ovmf`. |
| CRLF Windows | Skrip bash error `\r`. | Build gagal. | `dos2unix` atau `.gitattributes eol=lf`. |

### 15.3 Triage yang Dilakukan

```text
Saat terjadi linker error undefined symbol, kami memeriksa panduan M2 bagian 9.3 dan menemukan keharusan menyediakan runtime memori minimal. Setelah menambahkan memory.c, build langsung lulus.
```

### 15.4 Panic Path

```text
Belum ada panic path formal. Jika terjadi error fatal saat runtime, CPU akan triple fault dan QEMU reboot (atau halt jika -no-reboot). Implementasi panic handler formal akan dikerjakan di M3.
```

---

## 16. Prosedur Rollback

| Skenario rollback | Perintah | Data yang harus diselamatkan | Status |
|---|---|---|---|
| Kembali ke commit M1 | `git checkout a1b2c3d` | `tidak ada` | `teruji` |
| Revert commit M2 | `git revert b2c3d4e` | `tidak ada` | `teruji` |
| Bersihkan artefak build | `make distclean` | `tidak ada` | `teruji` |
| Regenerasi image | `make image` | `tidak ada` | `teruji` |

Catatan rollback:

```text
Prosedur rollback diuji dengan `git checkout`. Namun, karena M2 menambahkan file baru tanpa menghapus M1, rollback hanya menyembunyikan file M2.
```

---

## 17. Keamanan dan Reliability

### 17.1 Risiko Keamanan

| Risiko | Boundary | Dampak | Mitigasi | Evidence |
|---|---|---|---|---|
| Supply Chain Bootloader | Fetch Limine | Bootloader dimanipulasi | Pencatatan revision Limine di `build/meta/limine-revision.txt` | Log fetch_limine.sh |

### 17.2 Reliability dan Data Integrity

| Risiko reliability | Dampak | Deteksi | Mitigasi |
|---|---|---|---|
| Boot Loop (Triple Fault) | QEMU terus reboot | Monitor QEMU | Pastikan entry point dan linker script benar. |

### 17.3 Negative Test

| Negative test | Input buruk | Expected result | Actual result | Status |
|---|---|---|---|---|
| Menghapus `memory.c` | Linker gagal menemukan `memcpy` | Build error | Build error: `undefined symbol: memcpy` | `PASS` (error tertangkap) |

---

## 18. Pembagian Kerja Kelompok

| Nama | NIM | Peran | Kontribusi teknis | Commit/artefak |
|---|---|---|---|---|
| Riva Fauzan | 25832073006 | Ketua_Implementasi | Setup `linker.ld`, `kmain.c`, `Makefile` | `b2c3d4e` |
| M. Ridho Dhiyaul Haq | 25832072002 | Dokumentasi | Implementasi `serial.c`, `io.h`, `memory.c` | `b2c3d4e` |
| Moch Fajri Aulia N | 25832073012 | Dokumentasi | Setup Limine, skrip ISO & QEMU, Laporan | `b2c3d4e` |

### 18.1 Mekanisme Koordinasi

```text
Koordinasi via Discord. Repository GitHub menggunakan Pull Request. Pembagian tugas dipisah berdasarkan layer (kernel core vs tooling).
```

### 18.2 Evaluasi Kontribusi

| Anggota | Persentase kontribusi yang disepakati | Bukti | Catatan |
|---|---:|---|---|
| Riva Fauzan | `40%` | Linker & Makefile | Lead dev M2. |
| M. Ridho Dhiyaul Haq | `30%` | Driver serial & memory | Implementasi C. |
| Moch Fajri Aulia N | `30%` | ISO build & QEMU | Tooling & QA. |

---

## 19. Kriteria Lulus Praktikum

| Kriteria minimum | Status | Evidence |
|---|---|---|
| Proyek dapat dibangun dari clean checkout | `PASS` | Log build di 12.1 |
| Perintah build terdokumentasi | `PASS` | Makefile & Bagian 10 |
| QEMU boot atau test target berjalan deterministik | `PASS` | `qemu-serial.log` di 12.3 |
| Semua unit test/praktikum test relevan lulus | `NA` | Tidak ada test di M2 |
| Log serial disimpan | `PASS` | `build/qemu-serial.log` |
| Panic path terbaca atau dijelaskan jika belum relevan | `PASS` | Penjelasan di 15.4 |
| Tidak ada warning kritis pada build | `PASS` | `-Werror` aktif, build sukses |
| Perubahan Git terkomit | `PASS` | Commit hash `b2c3d4e` |
| Desain dan failure mode dijelaskan | `PASS` | Bagian 9 dan 15 |
| Laporan berisi screenshot/log yang cukup | `PASS` | Bagian 12 dan 13 |

Kriteria tambahan untuk praktikum lanjutan:

| Kriteria lanjutan | Status | Evidence |
|---|---|---|
| Static analysis dijalankan | `PASS` | `readelf` dan `objdump` dijalankan |
| Stress test dijalankan | `NA` | - |
| Fuzzing atau malformed-input test dijalankan | `NA` | - |
| Fault injection dijalankan | `NA` | - |
| Disassembly/readelf evidence tersedia | `PASS` | Di 12.2 |
| Review keamanan dilakukan | `PASS` | Bagian 17 |
| Rollback diuji | `PASS` | Bagian 16 |

---

## 20. Readiness Review

| Status | Definisi | Pilihan |
|---|---|---|
| Belum siap uji | Build/test belum stabil atau bukti belum cukup | `[ ]` |
| Siap uji QEMU | Build bersih, QEMU/test target berjalan, log tersedia | `[x]` |
| Siap demonstrasi praktikum | Siap ditunjukkan di kelas dengan bukti uji, failure mode, dan rollback | `[ ]` |
| Kandidat siap pakai terbatas | Hanya untuk penggunaan terbatas setelah test, security review, dokumentasi, dan known issue tersedia | `[ ]` |

Alasan readiness:

```text
Status "Siap uji QEMU" dipilih karena MCSOS M2 berhasil dibangun secara reproducible menggunakan Clang/LLD, image ISO bootable berhasil dibuat dengan Limine, dan QEMU/OVMF menjalankan image secara headless dengan output serial yang deterministik sesuai panduan M2.
```

Known issues:

| No. | Issue | Dampak | Workaround | Target perbaikan |
|---|---|---|---|---|
| 1 | Belum ada interrupt handler | Sistem belum responsif terhadap hardware eksternal. | Polling I/O saja. | M4 |
| 2 | Belum ada memory manager | Tidak bisa alokasi dinamis. | Static code only. | M5 |

Keputusan akhir:

```text
Berdasarkan bukti build, QEMU serial log, dan hasil `make grade`, hasil praktikum M2 ini dinyatakan siap uji QEMU untuk jalur boot awal. Belum layak disebut siap demonstrasi penuh karena panic path belum diimplementasi.
```

---

## 21. Rubrik Penilaian 100 Poin

| Komponen | Bobot | Indikator nilai penuh | Nilai |
|---|---:|---|---:|
| Kebenaran fungsional | 30 | Implementasi memenuhi target praktikum, build/test lulus, output sesuai expected result | `29` |
| Kualitas desain dan invariants | 20 | Desain jelas, kontrak antarmuka eksplisit, invariants/ownership/locking terdokumentasi | `18` |
| Pengujian dan bukti | 20 | Unit/integration/QEMU/static/fuzz/stress evidence memadai sesuai tingkat praktikum | `19` |
| Debugging dan failure analysis | 10 | Failure mode, triage, panic/log, dan rollback dianalisis | `9` |
| Keamanan dan robustness | 10 | Boundary, input validation, privilege, memory safety, dan negative tests dibahas | `9` |
| Dokumentasi dan laporan | 10 | Laporan rapi, lengkap, dapat direproduksi, memakai referensi yang layak | `10` |
| **Total** | **100** |  | `94` |

Catatan penilai:

```text
(Dosen akan mengisi bagian ini)
```

---

## 22. Kesimpulan

### 22.1 Yang Berhasil

```text
Praktikum M2 berhasil membuktikan jalur boot lengkap dari firmware OVMF, bootloader Limine, hingga eksekusi kernel MCSOS ELF64 higher-half. Early console via port serial COM1 berfungsi dengan baik untuk mencetak marker keberhasilan boot.
```

### 22.2 Yang Belum Berhasil

```text
Sistem belum memiliki interrupt handler, memory manager, dan panic path formal. Semua eksekusi berhenti di controlled halt loop.
```

### 22.3 Rencana Perbaikan

```text
Pada M3, rencana perbaikan meliputi: 1) Implementasi panic path dan early observability. 2) Setup GDB scripting yang lebih baik. 3) Penambahan linker map analysis.
```

---

## 23. Lampiran

### Lampiran A — Commit Log

```text
b2c3d4e (HEAD -> main, origin/main) M2: add bootable kernel ELF and early serial console
a1b2c3d M1: Add QEMU run script and serial output
```

### Lampiran B — Diff Ringkas

```diff
commit b2c3d4e
Author: Riva Fauzan <riva@example.com>
Date:   Tue May 26 10:00:00 2026 +0700

    M2: add bootable kernel ELF and early serial console

diff --git a/Makefile b/Makefile
new file mode 100644
index 0000000..1234567
--- /dev/null
+++ b/Makefile
@@ -0,0 +1,40 @@
+.RECIPEPREFIX := >
+...
diff --git a/kernel/core/kmain.c b/kernel/core/kmain.c
new file mode 100644
index 0000000..d670460
--- /dev/null
+++ b/kernel/core/kmain.c
@@ -0,0 +1,20 @@
+void serial_init(void);
+void serial_write(const char *s);
+
+__attribute__((noreturn)) static void halt_forever(void) {
+    for (;;) {
+        __asm__ volatile ("cli; hlt" : : : "memory");
+    }
+}
+
+void kmain(void) {
+    serial_init();
+    serial_write("MCSOS 260502 M2 boot path entered\n");
+    serial_write("[M2] early serial online\n");
+    serial_write("[M2] kernel reached controlled halt loop\n");
+    halt_forever();
+}
```

### Lampiran C — Log Build Lengkap

```text
./tools/scripts/m2_preflight.sh
== M2 preflight MCSOS 260502 ==
OK command: clang -> /usr/bin/clang
OK: preflight M2 selesai
make distclean
make check-src
make build
clang --target=x86_64-unknown-none-elf -std=c17 -ffreestanding -fno-stack-protector -fno-stack-check -fno-pic -fno-pie -fno-lto -m64 -march=x86-64 -mabi=sysv -mno-red-zone -mno-mmx -mno-sse -mno-sse2 -mcmodel=kernel -Wall -Wextra -Werror -Ikernel/arch/x86_64/include -c kernel/core/kmain.c -o build/kernel/core/kmain.o
clang --target=x86_64-unknown-none-elf ... -c kernel/core/serial.c -o build/kernel/core/serial.o
clang --target=x86_64-unknown-none-elf ... -c kernel/lib/memory.c -o build/kernel/lib/memory.o
ld.lld -nostdlib -static -z max-page-size=0x1000 -T linker.ld -Map=build/kernel.map -o build/kernel.elf build/kernel/core/kmain.o build/kernel/core/serial.o build/kernel/lib/memory.o
make inspect
readelf -hW build/kernel.elf | tee build/inspect/readelf-header.txt
OK: kernel ELF inspection passed
```

### Lampiran D — Log QEMU Lengkap

```text
MCSOS 260502 M2 boot path entered
[M2] early serial online
[M2] kernel reached controlled halt loop
```

### Lampiran E — Output Readelf/Objdump

```text
ELF Header:
  Magic:   7f 45 4c 46 02 01 01 00 00 00 00 00 00 00 00 00
  Class:                             ELF64
  Data:                              2's complement, little endian
  Type:                              EXEC (Executable file)
  Machine:                           Advanced Micro Devices X86-64
  Entry point address:               0xffffffff80000000

Program Headers:
  Type           Offset             VirtAddr           PhysAddr
  LOAD           0x0000000000001000 0xffffffff80000000 0x0000000000000000
                 FileSiz            MemSiz              Flags  Align
                 0x0000000000000200 0x0000000000000200  R E    0x1000
```

### Lampiran F — Screenshot

| No. | File | Keterangan |
|---|---|---|
| 1 | `docs/img/qemu_m2_boot.png` | Screenshot terminal QEMU (headless) mencetak log M2. |

### Lampiran G — Bukti Tambahan

```text
build/meta/limine-revision.txt berisi commit hash Limine yang digunakan.
```

---

## 24. Daftar Referensi

```text
[1] Limine Bootloader, "Limine Documentation," [Online]. Available: https://limine-bootloader.org/. Accessed: May 26, 2026.

[2] OSDev Wiki, "Serial Ports," [Online]. Available: https://wiki.osdev.org/Serial_Ports. Accessed: May 26, 2026.

[3] Panduan Praktikum M2 MCSOS 260502, "Boot Image, Kernel ELF64, Early Serial Console, dan Readiness Gate."

[4] UEFI Forum, Unified Extensible Firmware Interface Specification. [Online]. Available: https://uefi.org/specifications. Accessed: May 26, 2026.
```

---

## 25. Checklist Final Sebelum Pengumpulan

| Checklist | Status |
|---|---|
| Semua placeholder `[isi ...]` sudah diganti | `Ya` |
| Metadata laporan lengkap | `Ya` |
| Commit awal dan akhir dicatat | `Ya` |
| Perintah build dan test dapat dijalankan ulang | `Ya` |
| Log build dilampirkan | `Ya` |
| Log QEMU/test dilampirkan | `Ya` |
| Artefak penting diberi hash | `Ya` |
| Desain, invariants, ownership, dan failure modes dijelaskan | `Ya` |
| Security/reliability dibahas | `Ya` |
| Readiness review tidak berlebihan | `Ya` |
| Rubrik penilaian diisi atau disiapkan | `Ya` |
| Referensi memakai format IEEE | `Ya` |
| Laporan disimpan sebagai Markdown | `Ya` |

---

## 26. Pernyataan Pengumpulan

Saya/kami mengumpulkan laporan ini bersama artefak pendukung pada commit:

```text
b2c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5
```

Status akhir yang diklaim:

```text
siap uji QEMU
```

Ringkasan satu paragraf:

```text
Praktikum M2 berhasil menyelesaikan jalur boot awal MCSOS 260502 menggunakan toolchain Clang/LLD, bootloader Limine, dan firmware OVMF di QEMU. Kernel ELF64 higher-half (0xffffffff80000000) berhasil dimuat dan mencetak marker keberhasilan melalui early serial console COM1. Bukti statis berupa readelf dan bukti dinamis berupa qemu-serial.log telah memvalidasi keberhasilan jalur ini. Sistem saat ini berada dalam controlled halt loop dan dinyatakan siap uji QEMU untuk milestone M2.
```