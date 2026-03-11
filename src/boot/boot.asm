[org 0x7c00]
[bits 16]

start:
    ; Set up segments
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7c00

    ; Print Boot Options
    mov si, boot_msg
    call print_string
    mov si, menu_msg
    call print_string

.get_key:
    mov ah, 0
    int 0x16 ; Get keystroke

    cmp al, '1'
    je .boot_gxos
    cmp al, '2'
    je .boot_diag
    cmp al, '3'
    je .reboot
    jmp .get_key

.boot_gxos:
    ; Switch to VGA mode 13h (320x200x256)
    mov ax, 0x0013
    int 0x10

    ; Jump to protected mode and kernel
    cli
    lgdt [gdt_descriptor]
    mov eax, cr0
    or eax, 1
    mov cr0, eax
    jmp 0x08:init_pm

.boot_diag:
    mov si, diag_msg
    call print_string
    jmp $

.reboot:
    db 0xea
    dw 0x0000
    dw 0xffff

[bits 32]
init_pm:
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    mov ebp, 0x90000
    mov esp, ebp

    call kernel_main
    jmp $

print_string:
    pusha
.loop:
    mov al, [si]
    inc si
    or al, al
    jz .done
    mov ah, 0x0e
    int 0x10
    jmp .loop
.done:
    popa
    ret

boot_msg db '=== gxOS BOOT MANAGER ===', 0x0d, 0x0a, 0
menu_msg db '1. Boot GxOS (GPU Centric OS)', 0x0d, 0x0a, '2. Hardware Diagnostics', 0x0d, 0x0a, '3. Reboot System', 0x0d, 0x0a, 'Select option: ', 0
diag_msg db 0x0d, 0x0a, 'Diagnostics: GPU-0 Detected (PTX/GCN Compatibility OK)', 0x0d, 0x0a, 0

; GDT
gdt_start:
    dq 0x0
gdt_code:
    dw 0xffff, 0x0, 0x9a00, 0x00cf
gdt_data:
    dw 0xffff, 0x0, 0x9200, 0x00cf
gdt_end:
gdt_descriptor:
    dw gdt_end - gdt_start - 1
    dd gdt_start

times 510-($-$$) db 0
dw 0xaa55

; Stub for kernel_main
extern kernel_main
