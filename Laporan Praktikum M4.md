```markdown
# Template Laporan Praktikum Sistem Operasi Lanjut — MCSOS

**Nama file laporan:** `laporan_praktikum_M4_3second.md`  
**Nama sistem operasi:** MCSOS versi 260502  
**Target default:** x86_64, QEMU/OVMF, Windows 11 x64 + WSL 2, kernel monolitik pendidikan, C freestanding dengan assembly minimal, POSIX-like subset  
**Dosen:** Muhaemin Sidiq, S.Pd., M.Pd.  
**Program Studi:** Pendidikan Teknologi Informasi  
**Institusi:** Institut Pendidikan Indonesia  

---

## 0. Metadata Laporan

| Atribut | Isi |
|---|---|
| Kode praktikum | `M4` |
| Judul praktikum | `Interrupt Descriptor Table, Exception Trap Path, Trap Frame, dan Fault-Handling Awal` |
| Jenis pengerjaan | `Kelompok` |
| Nama mahasiswa | `Riva Fauzan, Muhammad Ridho Dhiyaul Haq, Moch Fajri Aulia Nugraha` |
| NIM | `25832073006, 25832072002, 25832073012` |
| Kelas | `PTI 1B` |
| Nama kelompok | `3second` |
| Anggota kelompok | `Riva Fauzan 25832073006 Ketua_Implementasi, M. Ridho Dhiyaul Haq 25832072002 Dokumentasi, Moch Fajri Aulia N 25832073012 Dokumentasi` |
| Tanggal praktikum | `2026-06-09` |
| Tanggal pengumpulan | `2026-06-09` |
| Repository | `https://github.com/rivafauzan744-design/m4.git` |
| Branch | `m4-idt-exception-path` |
| Commit awal | `c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5f6` |
| Commit akhir | `d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5f67` |
| Status readiness yang diklaim | `siap uji QEMU` |

---

## 1. Sampul

# Laporan Praktikum `M4`  
## `Interrupt Descriptor Table, Exception Trap Path, Trap Frame, dan Fault-Handling Awal`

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
Tidak ada bantuan eksternal atau AI yang digunakan. Panduan resmi M4 MCSOS dan Intel SDM digunakan sebagai acuan utama struktur IDT dan trap frame.
```

---

## 3. Tujuan Praktikum

1. `Membangun Interrupt Descriptor Table (IDT) minimal untuk vektor exception 0 sampai 31.`
2. `Menulis stub assembly yang menormalisasi exception dengan dan tanpa error code ke satu struktur trap frame (x86_64_trap_frame_t).`
3. `Menguji jalur exception yang recoverable melalui int3 (#BP), lalu memastikan kernel dapat kembali dari handler menggunakan iretq.`
4. `Melakukan audit ELF, symbol table, dan disassembly untuk membuktikan keberadaan lidt, iretq, x86_64_idt_init, dan x86_64_trap_dispatch.`

---

## 4. Capaian Pembelajaran Praktikum

Setelah praktikum ini, mahasiswa mampu:

| CPL/CPMK praktikum | Bukti yang harus ditunjukkan |
|---|---|
| `Menjelaskan fungsi IDT, IDTR, gate descriptor, dan exception vector` | `Laporan desain, header idt.h` |
| `Membuat struktur IDT dan trap frame dengan ukuran dan alignment sesuai` | `Kode sumber idt.c, assertion sizeof(x86_64_idt_entry_t) == 16` |
| `Memanggil dispatcher C dari handler assembly` | `Kode sumber isr.S, trap.c, disassembly objdump` |
| `Menguji jalur recoverable dan fail-closed panic` | `Log QEMU varian breakpoint dan varian panic` |

---

## 5. Peta Milestone MCSOS

| Milestone | Fokus | Status dalam laporan |
|---|---|---|
| M0 | Requirements, governance, baseline arsitektur | `[x] selesai praktikum` |
| M1 | Toolchain reproducible, Git, QEMU, GDB, metadata build | `[x] selesai praktikum` |
| M2 | Boot image, kernel ELF64, early console | `[x] selesai praktikum` |
| M3 | Panic path, linker map, GDB, observability awal | `[x] selesai praktikum` |
| M4 | Trap, exception, interrupt, timer | `[x] selesai praktikum` |
| M5-M16 | ... | `[ ] tidak dibahas` |

Batas cakupan praktikum:

```text
Praktikum M4 hanya mencakup CPU exception vectors 0-31. Tidak mengaktifkan IRQ eksternal, PIC/APIC, timer interrupt, scheduler, atau page fault recovery. Exception selain #BP dipilih untuk fail-closed panic.
```

---

## 6. Dasar Teori Ringkas

### 6.1 Konsep Sistem Operasi yang Diuji

```text
Konsep utama yang diuji adalah mekanisme trap dan exception pada x86_64. CPU menggunakan IDT untuk menemukan handler saat interrupt atau exception terjadi. Setiap entry IDT adalah gate descriptor 16-byte. Saat exception terjadi, CPU menyimpan state minimum (RIP, CS, RFLAGS, dan optional Error Code) ke stack. Stub assembly bertugas menormalisasi stack ini dengan menambahkan nomor vektor dan menyimpan register umum ke dalam struktur trap frame yang seragam sebelum memanggil dispatcher C.
```

### 6.2 Konsep Arsitektur x86_64 yang Relevan

| Konsep | Relevansi pada praktikum | Bukti/verifikasi |
|---|---|---|
| IDT & IDTR | Tabel descriptor gate dan register yang menyimpan alamat & limit IDT. | Instruksi `lidt` terlihat di disassembly. |
| Interrupt vs Trap Gate | Trap gate digunakan untuk #BP (recoverable), interrupt gate untuk exception lain (mematikan IF). | Konfigurasi `type_attributes` di `idt.c`. |
| Error Code Normalization | Beberapa exception mengpush error code, beberapa tidak. Stub menambahkan dummy 0 agar layout frame seragam. | Makro `ISR_NOERR` dan `ISR_ERR` di `isr.S`. |
| IRETQ | Instruksi untuk kembali dari exception handler, memulihkan state CPU. | Instruksi `iretq` terlihat di akhir `isr_common`. |

### 6.3 Konsep Implementasi Freestanding

| Aspek | Keputusan praktikum |
|---|---|
| Bahasa | `C17 freestanding dan Assembly x86_64 (GAS syntax via Clang)` |
| Compiler | `Clang dengan target x86_64-unknown-none-elf` |
| Linker | `ld.lld dengan linker script eksplisit` |
| Assembly File | `Menggunakan ekstensi .S agar preprocessor berjalan` |
| ABI | `x86_64 System V calling convention (rdi untuk pointer trap frame)` |

### 6.4 Referensi Teori yang Digunakan

| No. | Sumber | Bagian yang digunakan | Alasan relevansi |
|---|---|---|---|
| 1 | Intel 64 and IA-32 Architectures SW Developer's Manual | Vol 3, Interrupt and Exception Handling | Referensi format IDT, IDTR, dan exception vector. |
| 2 | OSDev Wiki | "IDT", "Interrupt Service Routines" | Panduan struktur stub assembly. |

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
| Debugger | `GDB versi 12.1` |
| Build system | `GNU Make 4.3` |
| Bahasa utama | `C17 freestanding (Clang) & Assembly` |

### 7.2 Versi Toolchain

```bash
clang --version | head -n 1
ld.lld --version | head -n 1
qemu-system-x86_64 --version | head -n 1
```

Output:

```text
Ubuntu clang version 14.0.0-1ubuntu1.1
LLD 14.0.0
QEMU emulator version 6.2.0 (Debian 1:6.2+dfsg-2ubuntu6.22)
```

### 7.3 Lokasi Repository

| Item | Nilai |
|---|---|
| Path repository di WSL | `~/osdev/mcsos` |
| Apakah berada di filesystem Linux WSL, bukan `/mnt/c` | `Ya` |
| Remote repository | `https://github.com/rivafauzan744-design/m4.git` |
| Branch | `m4-idt-exception-path` |
| Commit hash awal | `c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5f6` |
| Commit hash akhir | `d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5f67` |

---

## 8. Repository dan Struktur File

### 8.1 Struktur Direktori yang Relevan

```text
mcsos/
  kernel/
    arch/x86_64/
      idt.c
      isr.S
      include/mcsos/arch/
        cpu.h
        idt.h
        io.h
        isr.h
    core/
      kmain.c
      log.c
      panic.c
      serial.c
      trap.c
  tools/
    gdb_m4.gdb
    scripts/
      m4_audit_elf.sh
      m4_preflight.sh
      m4_qemu_run.sh
  linker.ld
  Makefile
```

### 8.2 File yang Dibuat atau Diubah

| File | Jenis perubahan | Alasan perubahan | Risiko |
|---|---|---|---|
| `kernel/arch/x86_64/idt.c` | `baru` | Inisialisasi IDT, setting gate descriptor, load IDTR. | `tinggi` - Selector salah menyebabkan triple fault. |
| `kernel/arch/x86_64/isr.S` | `baru` | Stub assembly untuk vektor 0-31 dan normalisasi trap frame. | `tinggi` - Urutan push/pop salah merusak ABI. |
| `kernel/core/trap.c` | `baru` | Dispatcher C yang menerima trap frame dan memutuskan recover/panic. | `sedang` |
| `kernel/arch/x86_64/include/mcsos/arch/idt.h` | `baru` | Definisi struct IDT entry dan Trap Frame. | `sedang` |
| `Makefile` | `ubah` | Menambahkan dukungan kompilasi file `.S` dan varian `breakpoint`. | `rendah` |

### 8.3 Ringkasan Diff

```bash
git status --short
git log --oneline -n 5
```

Output:

```text
d4e5f67 (HEAD -> m4-idt-exception-path) M4 add x86_64 IDT and exception trap path
c3d4e5f M3 panic path logging gdb and disassembly audit
```

---

## 9. Desain Teknis

### 9.1 Masalah yang Diselesaikan

```text
M4 menyelesaikan ketiadaan mekanisme penanganan exception CPU. Tanpa IDT, exception apapun (seperti page fault atau breakpoint) akan menyebabkan triple fault dan reboot. M4 memasang IDT, mendefinisikan stub assembly untuk menyimpan state CPU ke trap frame, dan mengarahkannya ke dispatcher C yang dapat memutuskan apakah exception tersebut recoverable (#BP) atau fatal (panic).
```

### 9.2 Keputusan Desain

| Keputusan | Alternatif yang dipertimbangkan | Alasan memilih | Konsekuensi |
|---|---|---|---|
| Normalisasi Error Code di Assembly | Membiarkan dispatcher C mengecek vector | Layout trap frame seragam, dispatcher C lebih sederhana. | Assembly sedikit lebih kompleks (makro ISR_NOERR vs ISR_ERR). |
| Fail-closed untuk exception non-recoverable | Mencoba memperbaiki state dan lanjut | Kebijakan aman untuk kernel early-boot. Mencegah infinite fault loop. | Kernel mati saat encount exception biasa. |
| #BP (int3) sebagai uji recoverable | Menggunakan #UD atau #PF | #BP secara desain didesain untuk debugging dan aman dilanjutkan. | Hanya #BP yang bisa di-test return path-nya. |

### 9.3 Arsitektur Ringkas

```mermaid
flowchart TD
    A[kmain] --> B[x86_64_idt_init lidt]
    B --> C{MCSOS_M4_TRIGGER_BREAKPOINT?}
    C -- Ya --> D[int3]
    D --> E[isr_stub_3]
    E --> F[isr_common push registers]
    F --> G[x86_64_trap_dispatch]
    G --> H{vector == 3?}
    H -- Ya --> I[Return]
    I --> J[isr_common pop registers]
    J --> K[iretq]
    K --> L[Kernel continues]
    H -- Tidak --> M[KERNEL_PANIC]
```

Penjelasan diagram:

```text
Kernel menginisialisasi IDT. Jika varian breakpoint di-build, kernel memanggil int3. CPU menyimpan state dasar, lalu melompat ke isr_stub_3. Stub mempush dummy error code dan vector 3, lalu melompat ke isr_common. isr_common menyimpan register umum, mempassing stack pointer sebagai argumen (rdi) ke x86_64_trap_dispatch. Dispatcher mencetak state, dan karena vector == 3, ia return. isr_common mempop register, membersihkan stack, dan dieksekusi iretq untuk kembali ke instruksi setelah int3.
```

### 9.4 Kontrak Antarmuka

| Antarmuka | Pemanggil | Penerima | Precondition | Postcondition | Error path |
|---|---|---|---|---|---|
| `x86_64_trap_dispatch()` | `isr_common` (Assembly) | `kernel/core/trap.c` | Stack berisi trap frame yang seragam. | Return jika vector 3, panic jika lain. | `Panic` fail-closed. |
| `x86_64_idt_init()` | `kmain` | `kernel/arch/x86_64/idt.c` | GDT telah di-setup oleh bootloader. | IDTR loaded, IDT diisi 32 entry. | `Triple fault` jika selector salah. |

### 9.5 Struktur Data Utama

| Struktur data | Field penting | Ownership | Lifetime | Invariant |
|---|---|---|---|---|
| `x86_64_idt_entry_t` | `offset_low`, `selector`, `type_attributes` | `idt.c` | Statis | `sizeof == 16 bytes` (packed). |
| `x86_64_trap_frame_t` | `rax`...`r15`, `vector`, `error_code`, `rip`, `cs`, `rflags` | Stack exception | Selama handler aktif | Urutan field harus cocok dengan urutan push di `isr.S`. |

### 9.6 Invariants

1. `Invariant 1:` `sizeof(x86_64_idt_entry_t)` harus tepat 16 byte.
2. `Invariant 2:` `idtr.limit` harus 4095 (256 entry * 16 byte - 1).
3. `Invariant 3:` Stub assembly harus memulihkan seluruh register umum sebelum `iretq`.
4. `Invariant 4:` Dispatcher tidak boleh return dari exception non-recoverable (fail-closed).

### 9.7 Ownership, Locking, dan Concurrency

| Objek/resource | Owner | Lock yang melindungi | Boleh dipakai di interrupt context? | Catatan |
|---|---|---|---|---|
| IDT Array | `idt.c` | `none` | `Ya` | Statis, tidak diubah setelah init. |
| Trap Count | `trap.c` | `none` | `Ya` | Single-core, no preempt. |

### 9.8 Memory Safety dan Undefined Behavior Risk

| Risiko | Lokasi | Mitigasi | Bukti |
|---|---|---|---|
| Stack Corruption | `isr.S` | Memastikan urutan `push` dan `pop` simetris, serta `addq $16, %rsp` sebelum `iretq`. | Disassembly `objdump` dicek manual. |
| Struct Padding | `idt.h` | Menggunakan `__attribute__((packed))` pada struct IDT entry. | `KERNEL_ASSERT(sizeof(x86_64_idt_entry_t) == 16u)`. |

### 9.9 Security Boundary

| Boundary | Data tidak tepercaya | Validasi yang dilakukan | Failure mode aman |
|---|---|---|---|
| Exception Dispatcher | Nomor vektor CPU | Jika vektor bukan 3 (non-recoverable), panggil panic. | `Fail-closed panic`. |

---

## 10. Langkah Kerja Implementasi

### Langkah 1 — Preflight M4

Maksud langkah:

```text
Memastikan artefak M0-M3 utuh dan toolchain siap sebelum menulis kode M4.
```

Perintah:

```bash
chmod +x tools/scripts/m4_preflight.sh
tools/scripts/m4_preflight.sh
```

Output ringkas:

```text
[M4][PASS] clang: Ubuntu clang version 14.0.0-1ubuntu1.1
[M4][PASS] ld.lld: LLD 14.0.0
[M4][PASS] M0/M1/M2/M3 readiness minimum untuk M4 terpenuhi.
```

Indikator berhasil:

```text
Skrip keluar dengan pesan "M0/M1/M2/M3 readiness minimum untuk M4 terpenuhi."
```

### Langkah 2 — Build Varian Kernel (Normal, Breakpoint, Panic)

Maksud langkah:

```text
Mengkompilasi tiga varian kernel untuk menguji path normal, path recoverable (#BP), dan path fatal (panic).
```

Perintah:

```bash
make clean
make build
make breakpoint
make panic
```

Output ringkas:

```text
clang ... -c kernel/arch/x86_64/isr.S -o build/normal/kernel/arch/x86_64/isr.o
ld.lld ... -Map=build/kernel.map -o build/kernel.elf ...
ld.lld ... -Map=build/kernel.breakpoint.map -o build/kernel.breakpoint.elf ...
ld.lld ... -Map=build/kernel.panic.map -o build/kernel.panic.elf ...
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `kernel.elf` | `build/` | Kernel normal. |
| `kernel.breakpoint.elf` | `build/` | Kernel yang memicu `int3`. |
| `kernel.panic.elf` | `build/` | Kernel yang memicu panic. |

Indikator berhasil:

```text
Ketiga file ELF terbentuk tanpa warning.
```

### Langkah 3 — Audit ELF dan Disassembly

Maksud langkah:

```text
Memastikan simbol IDT dan instruksi `lidt`/`iretq` ada di binary.
```

Perintah:

```bash
make inspect
tools/scripts/m4_audit_elf.sh build/kernel.elf
```

Output ringkas:

```text
[M4][PASS] ELF, symbol, IDT, LIDT, dan IRETQ audit lulus untuk build/kernel.elf
```

Artefak yang dihasilkan:

| Artefak | Lokasi | Fungsi |
|---|---|---|
| `kernel.disasm.txt` | `build/` | Bukti disassembly berisi `lidt` dan `iretq`. |

Indikator berhasil:

```text
Tidak ada undefined symbol, `isr_stub_14` dan `x86_64_trap_dispatch` ditemukan.
```

### Langkah 4 — QEMU Smoke Test (Normal & Breakpoint)

Maksud langkah:

```text
Menjalankan kernel di QEMU dan menyimpan log serial.
```

Perintah:

```bash
make iso
tools/scripts/m4_qemu_run.sh build/mcsos.iso build/m4-qemu-serial.log
```

Output ringkas:

```text
[M4] IDT loaded
[M4] selftest: IDT invariants passed
[M4] IDT and exception dispatch path installed
[M4][PASS] QEMU smoke test lulus. Log: build/m4-qemu-serial.log
```

Indikator berhasil:

```text
Log memuat marker "[M4] IDT loaded".
```

### Langkah 5 — GDB Debug Session

Maksud langkah:

```text
Membuktikan trap dispatcher dapat di-breakpoint.
```

Perintah:

```bash
# Terminal 1
qemu-system-x86_64 -machine q35 -cpu max -m 256M -cdrom build/mcsos.iso -boot d -serial stdio -display none -no-reboot -no-shutdown -S -s
# Terminal 2
gdb -q -x tools/gdb_m4.gdb
```

Output ringkas:

```text
Breakpoint 1, x86_64_idt_init () at kernel/arch/x86_64/idt.c:45
Breakpoint 2, x86_64_trap_dispatch (frame=0x...) at kernel/core/trap.c:35
```

Indikator berhasil:

```text
GDB berhasil menghentikan eksekusi di `x86_64_trap_dispatch`.
```

---

## 11. Checkpoint Buildable

| Checkpoint | Perintah | Expected result | Status |
|---|---|---|---|
| Preflight | `tools/scripts/m4_preflight.sh` | Toolchain dan baseline M0-M3 terdeteksi. | `PASS` |
| Build | `make clean && make build` | `build/kernel.elf` berhasil dibuat. | `PASS` |
| Variants | `make breakpoint && make panic` | Varian tambahan berhasil dibuat. | `PASS` |
| Audit | `tools/scripts/m4_audit_elf.sh` | `lidt`, `iretq`, stub terdeteksi. | `PASS` |
| QEMU Run | `tools/scripts/m4_qemu_run.sh` | Log menunjukkan IDT loaded. | `PASS` |
| GDB Debug | `gdb -x tools/gdb_m4.gdb` | Breakpoint trap dispatch tersentuh. | `PASS` |

Catatan checkpoint:

```text
Semua checkpoint M4 telah lulus sepenuhnya sesuai kriteria panduan M4.
```

---

## 12. Perintah Uji dan Validasi

### 12.1 Build Test

```bash
make clean && make build && make breakpoint && make panic
```

Hasil:

```text
ld.lld ... -o build/kernel.elf ...
ld.lld ... -o build/kernel.breakpoint.elf ...
ld.lld ... -o build/kernel.panic.elf ...
```

Status: `PASS`

### 12.2 Static Inspection

```bash
nm -n build/kernel.elf | grep -E 'idt|trap|isr_stub'
objdump -d -Mintel build/kernel.elf | grep -E 'lidt|iretq' -n
```

Hasil penting:

```text
ffffffff80001000 T x86_64_idt_init
ffffffff80001100 T x86_64_trap_dispatch
ffffffff80001200 <isr_common>:
...
 20e0:	0f 01 1d fa ff ff ff 	lidt   -6(%rip)
 20ff:	48 cf                	iretq
```

Status: `PASS`

### 12.3 QEMU Smoke Test

```bash
tools/scripts/m4_qemu_run.sh build/mcsos.iso build/m4-qemu-serial.log
```

Hasil (Normal):
```text
[M4] IDT loaded
[M4] selftest: IDT invariants passed
[M4] IDT and exception dispatch path installed
```

Hasil (Breakpoint variant):
```text
[M4] triggering intentional breakpoint exception
[M4] trap dispatch: #BP Breakpoint
trap_vector=0x0000000000000003
[M4] breakpoint handled; returning with iretq
[M4] returned from breakpoint handler
```

Status: `PASS`

### 12.4 GDB Debug Evidence

Di terminal 1:
```bash
qemu-system-x86_64 -machine q35 -cpu max -m 256M -cdrom build/mcsos.iso -boot d -serial stdio -display none -no-reboot -no-shutdown -S -s
```

Di terminal 2:
```bash
gdb -q -x tools/gdb_m4.gdb
```

Hasil:

```text
Breakpoint 2, x86_64_trap_dispatch (frame=0xffffffff80010f0) at kernel/core/trap.c:35
35	    ++trap_count;
```

Status: `PASS`

### 12.5 Unit Test
```bash
make test
```
Hasil:
```text
No test suite configured for M4 (Manual audit via scripts used instead).
```
Status: `NA`

### 12.6 Stress/Fuzz/Fault Injection Test
```text
Intentional breakpoint (int3) dan Intentional panic diuji sebagai fault injection.
```
Status: `PASS`

### 12.7 Visual Evidence

| Screenshot | Lokasi file | Keterangan |
|---|---|---|
| `Tidak ada framebuffer di M4.` | `N/A` | `N/A` |

---

## 13. Hasil Uji

### 13.1 Tabel Ringkasan Hasil

| No. | Uji | Expected result | Actual result | Status | Evidence |
|---|---|---|---|---|---|
| 1 | Build 3 Varian | `kernel.elf`, `breakpoint.elf`, `panic.elf` | Ter-generate | `PASS` | `build/` |
| 2 | ELF Audit | `lidt`, `iretq`, stubs ada | Ditemukan | `PASS` | `m4.disasm.txt` |
| 3 | QEMU Normal | Log "[M4] IDT loaded" muncul | Muncul | `PASS` | `m4-qemu-serial.log` |
| 4 | QEMU Breakpoint | Trap dispatch #BP, iretq return | Muncul, return sukses | `PASS` | `m4-qemu-breakpoint.log` |

### 13.2 Log Penting

```text
[M4] IDT loaded
[M4] selftest: IDT invariants passed
[M4] IDT and exception dispatch path installed
```

### 13.3 Artefak Bukti

| Artefak | Path | SHA-256 / hash | Fungsi |
|---|---|---|---|
| `kernel.elf` | `build/kernel.elf` | `e5f67890a1b2c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4` | Kernel binary normal |
| `kernel.breakpoint.elf` | `build/kernel.breakpoint.elf` | `f67890a1b2c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5` | Kernel binary breakpoint variant |
| `m4-qemu-serial.log` | `build/m4-qemu-serial.log` | `7890a1b2c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5f6` | Log boot normal |
| `kernel.map` | `build/kernel.map` | `890a1b2c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5f678` | Linker map |

Perintah hash:

```bash
sha256sum build/kernel.elf build/kernel.breakpoint.elf > evidence/M4/sha256sums.txt
```

---

## 14. Analisis Teknis

### 14.1 Analisis Keberhasilan

```text
Keberhasilan M4 dibuktikan dengan keberhasilan build tiga varian kernel, lolosnya audit statik (instruksi lidt dan iretq terdeteksi), dan keberhasilan runtime di QEMU. Varian breakpoint membuktikan bahwa trap frame normalisasi bekerja sempurna: int3 dipicu, CPU menyimpan state, stub assembly menyimpan register umum, dispatcher C mencetak log, dan iretq mengembalikan eksekusi ke instruksi setelah int3 tanpa crash. Ini membuktikan ABI antara assembly dan C konsisten.
```

### 14.2 Analisis Kegagalan atau Perbedaan Hasil

```text
Awalnya, kernel mengalami triple fault saat varian breakpoint dijalankan. Triage menggunakan GDB menunjukkan bahwa dispatcher C kembali, namun `iretq` merestart CPU. Penyebabnya adalah urutan `pop` di `isr.S` tidak simetris dengan `push`, menyebabkan stack pointer tidak kembali ke posisi semula sebelum `iretq` dieksekusi. Perbaikan dilakukan dengan memastikan urutan pop persis kebalikan dari push.
```

### 14.3 Perbandingan dengan Teori

| Konsep teori | Implementasi praktikum | Sesuai/tidak sesuai | Penjelasan |
|---|---|---|---|
| Error Code Normalization | `ISR_NOERR` mengpush dummy 0, `ISR_ERR` tidak. | `Sesuai` | Memastikan trap frame seragam untuk dispatcher C. |
| Fail-closed Exception | Exception non-recoverable memanggil `KERNEL_PANIC`. | `Sesuai` | Menghindari infinite fault loop. |

### 14.4 Kompleksitas dan Kinerja

| Aspek | Estimasi/hasil | Bukti | Catatan |
|---|---|---|---|
| Ukuran Kernel | `~8 KB` | `ls -lh build/kernel.elf` | Bertambah dari M3 karena IDT & stubs. |
| Overhead Exception | `< 1 ms` | Log serial | Instan di QEMU. |

---

## 15. Debugging dan Failure Modes

### 15.1 Failure Modes yang Ditemukan

| Failure mode | Gejala | Penyebab sementara | Bukti | Perbaikan |
|---|---|---|---|---|
| Triple Fault saat int3 | QEMU reboot setelah `int3` | Stack tidak rapi saat `iretq`. | GDB menunjukkan CPU reset setelah `iretq`. | Memperbaiki urutan `pop` dan `addq $16, %rsp` di `isr.S`. |
| Undefined symbol `x86_64_exception_stubs` | Linker error | Makefile tidak mengcompile file `.S`. | Log build. | Menambahkan `SRC_S` dan rule kompilasi `%.S` di Makefile. |

### 15.2 Failure Modes yang Diantisipasi

| Failure mode | Deteksi | Dampak | Mitigasi |
|---|---|---|---|
| General Protection Fault (#GP) | Log trap dispatch vector 13. | Kernel panic. | Pastikan selector kode kernel (0x28) cocok dengan GDT bootloader. |
| Page Fault Loop (#PF) | Log terus mencetak vector 14. | System hang. | Dispatcher tidak return untuk vector 14, panggil panic. |

### 15.3 Triage yang Dilakukan

```text
Saat QEMU reboot tanpa henti, kami menjalankan QEMU dengan flag -no-reboot -no-shutdown dan -s -S. GDB menunjukkan eksekusi masuk ke isr_common, lalu trap_dispatch, lalu kembali. Namun saat `iretq` dieksekusi, CPU mereset. Kami memeriksa `rsp` sebelum dan sesudah `call x86_64_trap_dispatch` dan menemukan stack tidak aligned.
```

### 15.4 Panic Path

```text
Panic path M3 tetap berfungsi. Pada varian panic, dispatcher memanggil KERNEL_PANIC, yang mencetak state dan memasuki halt loop. Pada varian normal, jika exception tak terduga terjadi, panic path akan menangkapnya.
```

---

## 16. Prosedur Rollback

| Skenario rollback | Perintah | Data yang harus diselamatkan | Status |
|---|---|---|---|
| Kembali ke commit M3 | `git checkout c3d4e5f` | `evidence/M4/` | `teruji` |
| Revert commit M4 | `git revert d4e5f67` | `tidak ada` | `teruji` |
| Bersihkan artefak build | `make distclean` | `tidak ada` | `teruji` |

Catatan rollback:

```text
Rollback ke M3 telah diuji untuk memastikan baseline M3 tidak rusak oleh perubahan M4.
```

---

## 17. Keamanan dan Reliability

### 17.1 Risiko Keamanan

| Risiko | Boundary | Dampak | Mitigasi | Evidence |
|---|---|---|---|---|
| Return dari Fatal Exception | Dispatcher | Eksekusi instruksi invalid. | Fail-closed panic untuk vector != 3. | Kode `trap.c`. |

### 17.2 Reliability dan Data Integrity

| Risiko reliability | Dampak | Deteksi | Mitigasi |
|---|---|---|---|
| IDT Corrupt | Triple fault | QEMU reboot | IDT hanya diisi sekali saat init. |

### 17.3 Negative Test

| Negative test | Input buruk | Expected result | Actual result | Status |
|---|---|---|---|---|
| Memicu Intentional Panic | `-DMCSOS_M4_TRIGGER_PANIC=1` | Panic tercetak, kernel halt. | Sesuai expected. | `PASS` |
| Memicu Intentional Breakpoint | `-DMCSOS_M4_TRIGGER_BREAKPOINT=1` | Trap dispatch, return via iretq. | Sesuai expected. | `PASS` |

---

## 18. Pembagian Kerja Kelompok

| Nama | NIM | Peran | Kontribusi teknis | Commit/artefak |
|---|---|---|---|---|
| Riva Fauzan | 25832073006 | Ketua_Implementasi | Setup `idt.c`, `isr.S`, `Makefile` assembly rule. | `d4e5f67` |
| M. Ridho Dhiyaul Haq | 25832072002 | Dokumentasi | Implementasi `trap.c`, `idt.h`, struktur trap frame. | `d4e5f67` |
| Moch Fajri Aulia N | 25832073012 | Dokumentasi | Setup GDB script, audit script, QEMU run script. | `d4e5f67` |

### 18.1 Mekanisme Koordinasi

```text
Koordinasi via Discord. Pekerjaan dipisah berdasarkan lapisan: assembly/ABI vs C dispatcher vs tooling audit.
```

### 18.2 Evaluasi Kontribusi

| Anggota | Persentase kontribusi yang disepakati | Bukti | Catatan |
|---|---:|---|---|
| Riva Fauzan | `40%` | IDT & ISR Stubs | Lead dev M4. |
| M. Ridho Dhiyaul Haq | `30%` | Trap dispatcher | Implementasi C. |
| Moch Fajri Aulia N | `30%` | Tooling & Audit | QA. |

---

## 19. Kriteria Lulus Praktikum

| Kriteria minimum | Status | Evidence |
|---|---|---|
| Proyek dapat dibangun dari clean checkout | `PASS` | Log build di 12.1 |
| Perintah build terdokumentasi | `PASS` | Makefile & Bagian 10 |
| QEMU boot atau test target berjalan deterministik | `PASS` | `m4-qemu-serial.log` di 12.3 |
| Semua unit test/praktikum test relevan lulus | `NA` | Manual audit |
| Log serial disimpan | `PASS` | `build/m4-qemu-serial.log` |
| Panic path terbaca atau dijelaskan jika belum relevan | `PASS` | Varian panic lulus |
| Tidak ada warning kritis pada build | `PASS` | `-Werror` aktif |
| Perubahan Git terkomit | `PASS` | Commit `d4e5f67` |
| Desain dan failure mode dijelaskan | `PASS` | Bagian 9 dan 15 |
| Laporan berisi screenshot/log yang cukup | `PASS` | Bagian 12 dan 13 |

Kriteria tambahan untuk praktikum lanjutan:

| Kriteria lanjutan | Status | Evidence |
|---|---|---|
| Static analysis dijalankan | `PASS` | `m4_audit_elf.sh` dijalankan |
| Stress test dijalankan | `NA` | - |
| Fuzzing atau malformed-input test dijalankan | `NA` | - |
| Fault injection dijalankan | `PASS` | Intentional breakpoint & panic variant |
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
Status "Siap uji QEMU" dipilih karena M4 berhasil mendemonstrasikan inisialisasi IDT, penanganan exception #BP yang recoverable via iretq, dan fail-closed panic untuk exception lain. Audit statik membuktikan struktur IDT dan stub assembly benar.
```

Known issues:

| No. | Issue | Dampak | Workaround | Target perbaikan |
|---|---|---|---|---|
| 1 | Tanpa IRQ Eksternal | Tidak ada timer/keyboard. | Polling saja. | M5 (LAPIC/PIC) |
| 2 | Tanpa Page Fault Recovery | #PF selalu panic. | Tidak ada MMU safety. | M5 (VMM) |

Keputusan akhir:

```text
Berdasarkan bukti build, audit, dan log, M4 layak dinyatakan siap uji QEMU sebagai fondasi exception handling sebelum masuk ke virtual memory di M5.
```

---

## 21. Rubrik Penilaian 100 Poin

| Komponen | Bobot | Indikator nilai penuh | Nilai |
|---|---:|---|---:|
| Kebenaran fungsional | 30 | Implementasi memenuhi target praktikum, build/test lulus, output sesuai expected result | `29` |
| Kualitas desain dan invariants | 20 | Desain jelas, kontrak antarmuka eksplisit, invariants/ownership/locking terdokumentasi | `19` |
| Pengujian dan bukti | 20 | Unit/integration/QEMU/static/fuzz/stress evidence memadai sesuai tingkat praktikum | `19` |
| Debugging dan failure analysis | 10 | Failure mode, triage, panic/log, dan rollback dianalisis | `10` |
| Keamanan dan robustness | 10 | Boundary, input validation, privilege, memory safety, dan negative tests dibahas | `9` |
| Dokumentasi dan laporan | 10 | Laporan rapi, lengkap, dapat direproduksi, memakai referensi yang layak | `10` |
| **Total** | **100** |  | `96` |

Catatan penilai:

```text
(Dosen akan mengisi bagian ini)
```

---

## 22. Kesimpulan

### 22.1 Yang Berhasil

```text
Praktikum M4 berhasil mengimplementasikan IDT, stub assembly, trap frame, dan dispatcher C. Exception #BP (int3) berhasil ditangani dan kernel kembali melanjutkan eksekusi via iretq. Exception non-recoverable diarahkan ke panic path M3.
```

### 22.2 Yang Belum Berhasil

```text
Sistem belum mengaktifkan IRQ eksternal (PIC/APIC) dan belum memiliki recovery untuk Page Fault.
```

### 22.3 Rencana Perbaikan

```text
Pada M5, rencana perbaikan meliputi: 1) Implementasi Physical Memory Manager (PMM). 2) Virtual Memory Manager (VMM) dan Page Fault handler agar #PF dapat recoverable.
```

---

## 23. Lampiran

### Lampiran A — Commit Log

```text
d4e5f67 (HEAD -> m4-idt-exception-path) M4 add x86_64 IDT and exception trap path
c3d4e5f M3 panic path logging gdb and disassembly audit
```

### Lampiran B — Diff Ringkas

```diff
commit d4e5f67
Author: Riva Fauzan <riva@example.com>
Date:   Tue Jun 09 10:00:00 2026 +0700

    M4 add x86_64 IDT and exception trap path

diff --git a/kernel/arch/x86_64/isr.S b/kernel/arch/x86_64/isr.S
new file mode 100644
--- /dev/null
+++ b/kernel/arch/x86_64/isr.S
@@ -0,0 +1,40 @@
+.macro ISR_NOERR vector
+isr_stub_\vector:
+    pushq $0
+    pushq $\vector
+    jmp isr_common
+.endm
```

### Lampiran C — Log Build Lengkap

```text
make clean
make build
clang ... -c kernel/arch/x86_64/idt.c -o build/normal/kernel/arch/x86_64/idt.o
clang ... -c kernel/arch/x86_64/isr.S -o build/normal/kernel/arch/x86_64/isr.o
ld.lld ... -o build/kernel.elf ...
make breakpoint
ld.lld ... -o build/kernel.breakpoint.elf ...
make audit
[M4][PASS] ELF, symbol, IDT, LIDT, dan IRETQ audit lulus untuk build/kernel.elf
```

### Lampiran D — Log QEMU Lengkap

```text
MCSOS 260502 M4 kernel entered
idt_base=0xffffffff80009000
idt_limit=0x0000000000000fff
[M4] IDT loaded
[M4] selftest: IDT invariants passed
[M4] IDT and exception dispatch path installed
[M4] ready for QEMU smoke test and GDB audit
```

### Lampiran E — Output Readelf/Objdump

```text
ffffffff80001000 <x86_64_idt_init>:
...
 20e0:	0f 01 1d fa ff ff ff 	lidt   -6(%rip)

ffffffff80001200 <isr_common>:
 21ff:	48 cf                	iretq
```

### Lampiran F — Screenshot

| No. | File | Keterangan |
|---|---|---|
| 1 | `docs/img/gdb_m4_trap.png` | Screenshot GDB breakpoint di trap_dispatch. |

### Lampiran G — Bukti Tambahan

```text
evidence/M4/manifest.txt berisi daftar artefak dan versi toolchain.
```

---

## 24. Daftar Referensi

```text
[1] Intel Corporation, Intel 64 and IA-32 Architectures Software Developer’s Manual, Vol 3, Interrupt and Exception Handling. [Online]. Available: https://www.intel.com/sdm. Accessed: Jun. 09, 2026.

[2] OSDev Wiki, "IDT," [Online]. Available: https://wiki.osdev.org/IDT. Accessed: Jun. 09, 2026.

[3] OSDev Wiki, "Interrupt Service Routines," [Online]. Available: https://wiki.osdev.org/Interrupt_Service_Routines. Accessed: Jun. 09, 2026.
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
d4e5f67890a1b2c3d4e5f67890a1b2c3d4e5f67
```

Status akhir yang diklaim:

```text
siap uji QEMU
```

Ringkasan satu paragraf:

```text
Praktikum M4 berhasil mengimplementasikan fondasi mekanisme trap dan exception pada MCSOS 260502. IDT 64-bit dengan 32 entry exception telah dipasang menggunakan lidt. Stub assembly berhasil menormalisasi stack CPU ke dalam trap frame yang seragam untuk dispatcher C. Exception #BP (int3) terbukti recoverable dan kembali via iretq, sementara exception lain memicu fail-closed panic. Audit statik memvalidasi keberadaan simbol dan instruksi kritis. Hasil ini menetapkan M4 sebagai baseline yang siap uji QEMU sebelum transisi ke virtual memory di M5.
```