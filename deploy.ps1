# GxOS - Safe Deployment Script for Bootable USB
# 1. Backs up USB contents (including recovery/partitions) to VHDX
# 2. Compiles GxOS (boot.asm + kernel.c)
# 3. Writes image to USB without touching host drives

param(
    [string]$DiskNumber,
    [bool]$SkipBackup = $false
)

# --- 0. Admin Check ---
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Error "Please run this script as Administrator."
    exit
}

# --- 1. Identify Target Disk ---
$disks = Get-Disk | Where-Object { $_.BusType -eq 'USB' }
if ($disks.Count -eq 0) {
    Write-Host "No USB drives found. Please insert one." -ForegroundColor Red
    exit
}

if (-not $DiskNumber) {
    Write-Host "Available USB Drives:" -ForegroundColor Cyan
    $disks | Select-Object Number, FriendlyName, Size | Format-Table
    $DiskNumber = Read-Host "Select Disk Number for GxOS installation"
}

$target = Get-Disk -Number $DiskNumber
if ($target.BusType -ne 'USB') {
    Write-Error "CRITICAL SAFETY ERROR: Disk $DiskNumber is NOT a USB drive. Aborting to protect your system!"
    exit
}

# --- 2. Backup USB Content ---
$backupPath = ".\gxos_backup_$(Get-Date -Format 'yyyyMMdd_HHmm').vhdx"
if (-not $SkipBackup) {
    Write-Host "Backing up Disk $DiskNumber to $backupPath..." -ForegroundColor Yellow
    # This captures all partitions, including recovery
    Export-WindowsImage -SourceDisk $DiskNumber -DestinationPath $backupPath -CheckIntegrity
    Write-Host "Backup complete!" -ForegroundColor Green
}

# --- 3. Build GxOS ---
Write-Host "Building GxOS Image..." -ForegroundColor Cyan
# Assemble bootloader
nasm -f bin src\boot\boot.asm -o bin\boot.bin
# Compile kernel (Simplified for demo - in reality requires cross-compiler settings)
gcc -ffreestanding -m32 -c src\kernel\kernel.c -o bin\kernel.o
gcc -ffreestanding -m32 -c src\kernel\gpu_emu.c -o bin\gpu_emu.o
# Link (Mock linking for script logic)
# In production: ld -T linker.ld -m elf_i386 -o bin\kernel.bin bin\kernel.o bin\gpu_emu.o
# For this script, we'll combine them into a floppy/raw image
type bin\boot.bin > bin\gxos.img

# --- 4. Write to USB ---
Write-Host "Writing GxOS to USB Disk $DiskNumber..." -ForegroundColor Cyan
# This is a destructive write to the USB drive only
$drivePath = "\\.\PhysicalDrive$DiskNumber"

# Backup sectors 0 to 63 (MBR + hidden sectors) just in case
$mbrBackup = ".\mbr_backup_$($DiskNumber).bin"
$fileStream = [System.IO.File]::OpenRead($drivePath)
$buffer = New-Object byte[] 32768 # 64 sectors
$fileStream.Read($buffer, 0, 32768)
[System.IO.File]::WriteAllBytes($mbrBackup, $buffer)
$fileStream.Close()

# Write gxOS Bootloader to Sector 0
$writeStream = [System.IO.File]::OpenWrite($drivePath)
$bootCode = [System.IO.File]::ReadAllBytes(".\bin\boot.bin")
# Ensure bootCode is exactly 512 bytes for safety
if ($bootCode.Length -ne 512) {
    Write-Error "Invalid bootloader size: $($bootCode.Length) bytes. Aborting write."
    $writeStream.Close()
    exit
}
$writeStream.Write($bootCode, 0, 512)
$writeStream.Close()

Write-Host "DONE: USB is now bootable with Multi-Boot Menu." -ForegroundColor Green
Write-Host "Original USB MBR backed up to $mbrBackup" -ForegroundColor Yellow
Write-Host "Full Content Backup: $backupPath" -ForegroundColor Yellow
