#!/usr/bin/env bash
set -euo pipefail

KERNEL="build/kernel.elf"
ISO_DIR="iso_root"
ISO="build/mcsos.iso"

# 1. Pastikan kernel ELF ada
if [ ! -f "$KERNEL" ]; then
    echo "[M4][FAIL] Kernel ELF tidak ditemukan: $KERNEL"
    echo "Jalankan 'make build' terlebih dahulu."
    exit 1
fi

# 2. Bersihkan dan buat struktur folder ISO
echo "[M4] Menyiapkan struktur direktori ISO..."
rm -rf "$ISO_DIR"
mkdir -p "$ISO_DIR/boot/limine"

# 3. Salin kernel ke folder ISO
cp "$KERNEL" "$ISO_DIR/boot/kernel.elf"

# 4. Buat file konfigurasi Limine (limine.cfg) jika belum ada
if [ ! -f "limine.cfg" ]; then
    echo "[M4] Membuat limine.cfg default..."
    echo "TIMEOUT=0" > "$ISO_DIR/boot/limine/limine.cfg"
    echo "" >> "$ISO_DIR/boot/limine/limine.cfg"
    echo ":MCSOS" >> "$ISO_DIR/boot/limine/limine.cfg"
    echo "PROTOCOL=limine" >> "$ISO_DIR/boot/limine/limine.cfg"
    echo "KERNEL_PATH=boot:///boot/kernel.elf" >> "$ISO_DIR/boot/limine/limine.cfg"
else
    cp "limine.cfg" "$ISO_DIR/boot/limine/limine.cfg"
fi

# 5. Salin file-file bootloader Limine (asalkan folder limine/ ada di root repo)
if [ -d "limine" ]; then
    cp limine/limine-bios.sys "$ISO_DIR/boot/limine/" 2>/dev/null || true
    cp limine/limine-bios-cb.iso "$ISO_DIR/boot/limine/" 2>/dev/null || true
    cp limine/limine-efi-bootx64.efi "$ISO_DIR/boot/limine/" 2>/dev/null || true
    cp limine/limine.cfg "$ISO_DIR/boot/limine/" 2>/dev/null || true
else
    echo "[M4][WARN] Folder 'limine/' tidak ditemukan. Bootloader mungkin tidak disertakan."
fi

# 6. Buat ISO menggunakan xorriso
echo "[M4] Membuat file ISO..."
xorriso -as mkisofs \
    -b boot/limine/limine-bios-cb.iso \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    --efi-boot boot/limine/limine-efi-bootx64.efi \
    -efi-boot-part --efi-boot-image --protective-msdos-label \
    "$ISO_DIR" -o "$ISO" 2>/dev/null

# 7. Install Limine BIOS stage (penting agar bisa boot di mode BIOS/Legacy)
if [ -f "limine/limine" ]; then
    ./limine/limine bios-install "$ISO" 2>/dev/null || true
elif [ -f "limine/limine.exe" ]; then
    ./limine/limine.exe bios-install "$ISO" 2>/dev/null || true
fi

echo "[M4][PASS] ISO berhasil dibuat di: $ISO"
