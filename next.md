# GxOS - Project Continuation Plan

## Current Status
- **Directory Structure**: Established `gxos/` with `src/boot`, `src/kernel`, `src/apps`, and `bin/`.
- **Bootloader (`boot.asm`)**: 16-bit real-mode MBR bootloader with a Multi-Boot Menu (GxOS, Hardware Diag, Reboot) and GDT setup for Protected Mode.
- **Kernel (`kernel.c`)**: 32-bit kernel running in VGA Mode 13h (320x200). Implements basic pixel/rect drawing and a windowing system.
- **GPU Emulation (`gpu_emu.c`)**: A bytecode translation layer simulating parallel instruction execution on a virtual "Graphic Chip".
- **Deployment (`deploy.ps1`)**: PowerShell script that identifies USB drives, performs full VHDX backups (including recovery), and writes the bootloader to Sector 0 via `\\.\PhysicalDrive`.

## Research Findings
- **NVIDIA**: Targeted via PTX (Virtual ISA) or SASS (Native ISA).
- **AMD**: Openly documented GCN/RDNA ISAs for bare-metal drivers.
- **Expansion**: Explored using flashable NIC BIOS (iPXE) and FPGA bridges (Lattice iCE40) for real-time ISA translation to GPUs.

## Next Steps
1.  **Driver Implementation**:
    - Replace mock input with real **PS/2 Mouse** and **Keyboard** drivers (IRQ 1/12).
    - Implement a basic **PCI Bus enumerator** to detect actual GPU hardware.
2.  **GPU Expansion**:
    - Implement a "PTX to SASS" or "SPIR-V to GCN" translator within the `gpu_emu` layer.
    - Research BIOS flashing for Realtek/Intel NICs to implement the "Network Chip OS" idea.
3.  **UI Enhancements**:
    - Add a **Font Engine** (drawing glyphs from bitmap fonts).
    - Implement **Window Z-order** management and focus handling.
4.  **Hardware Expansion**:
    - Prototype the "Flashable BIOS" system for controller chips to act as hardware-accelerated translation layers.

## Build Requirements
- **NASM**: `nasm -f bin src/boot/boot.asm -o bin/boot.bin`
- **GCC**: `gcc -ffreestanding -m32 -c src/kernel/kernel.c -o bin/kernel.o`
- **Deploy**: Run `.\deploy.ps1` as Administrator to create the bootable flash.

## Safety Note
Always ensure `deploy.ps1` identifies the target as `BusType: USB` before writing. The script currently backs up the original MBR to `mbr_backup_X.bin`.
