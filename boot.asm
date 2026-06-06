[org 0x7c00]

    ; 1. Load Sector 2 from disk to memory address 0x8000
    mov ah, 0x02        ; BIOS read sector function
    mov al, 1           ; Read exactly 1 sector
    mov ch, 0           ; Cylinder 0
    mov cl, 2           ; Sector 2 (where our 32-bit code lives)
    mov dh, 0           ; Head 0

    mov bx, 0x0000      
    mov es, bx
    mov bx, 0x8000      ; Target address: 0x0000:0x8000
    int 0x13
    jc $                ; Freeze if disk read fails

    ; 2. Switch straight to 32-bit Protected Mode
    cli                 
    lgdt [gdt_ptr]      

    mov eax, cr0
    or al, 1            
    mov cr0, eax

    jmp 0x08:0x8000     ; Jump directly to the loaded 32-bit code at 0x8000

gdt_start:
    dq 0                        
    dq 0x00CF9A000000FFFF       ; Code segment (0x08)
    dq 0x00CF92000000FFFF       ; Data segment (0x10)
gdt_ptr:
    dw 23                       
    dd gdt_start                

times 510-($-$$) db 0
dw 0xAA55
