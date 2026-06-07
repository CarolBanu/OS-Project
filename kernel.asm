[org 0x8000]
[bits 32]

    mov ax, 0x10
    mov ds, ax
    mov es, ax

    call clear

    mov esi, string             
    mov edi, 0xB8000            
    mov ah, 0x0B
    call print                  

    mov esi, string2            
    call print                  

main:
    call getInput

    mov esi, adress_buffer
    call ascii_to_hex
    jmp eax

; --- PRINT ---
print:
    push eax
    push ebx
    push edx
    push esi

.loop:
    mov al, [esi]               
    cmp al, 0
    je .done                    
    cmp al, 0x0A
    je .newline

    mov [edi], ax
    add edi, 2
    inc esi

.update_cursor:
    push eax
    push ebx
    push edx

    mov ebx, edi
    sub ebx, 0xB8000
    shr ebx, 1

    mov dx, 0x3D4
    mov al, 0x0E
    out dx, al
    mov dx, 0x3D5
    mov al, bh                  
    out dx, al

    mov dx, 0x3D4
    mov al, 0x0F
    out dx, al
    mov dx, 0x3D5
    mov al, bl                  
    out dx, al

    pop edx
    pop ebx
    pop eax
    jmp .loop                   

.newline:
    push ecx
    mov ch, ah

    mov eax, edi
    sub eax, 0xB8000
    
    mov ebx, 160
    xor edx, edx
    div ebx
    inc eax
    
    mul ebx                     
    add eax, 0xB8000
    mov edi, eax
    
    mov ah, ch
    pop ecx
    
    inc esi
    jmp .update_cursor

.done:
    pop esi
    pop edx
    pop ebx
    pop eax
    ret                         

; --- CLEAR ---
clear:
    push eax                    
    push ecx
    push edi

    mov edi, 0xB8000            
    mov ecx, 2000
    mov ax, 0x0720

.loop:
    mov [edi], ax               
    add edi, 2                  
    loop .loop                  

    mov dx, 0x3D4
    mov al, 0x0E
    out dx, al
    mov dx, 0x3D5
    xor al, al
    out dx, al

    mov dx, 0x3D4
    mov al, 0x0F
    out dx, al
    mov dx, 0x3D5
    xor al, al
    out dx, al

    pop edi                     
    pop ecx
    pop eax
    ret                         



mogs:
mov esi, test_str
mov ah, 0x0B
call print
jmp $
 
; --- KEYBOARD INPUT WITH PER-CHARACTER ECHO ---
getInput:
    push eax
    push ebx
    push ecx
    push edi
    push esi

    mov ebx, adress_buffer
    call clear_address_buffer

.loop_start:
    xor eax, eax

.poll:
    in al, 0x64
    test al, 0x01
    jz .poll

    in al, 0x60

    test al, 0x80
    jnz .loop_start

    cmp al, 0xE0
    je .loop_start

    cmp al, 0x3F
    ja .loop_start

    push eax
    mov al, 0x20
    out 0x20, al
    pop eax

    mov esi, scancode_table
    add esi, eax
    mov al, [ds:esi]

    test al, al
    jz .loop_start

    ; Store into buffer
    mov [ds:ebx + ecx], al
    inc ecx

    ; --- ECHO: print this one character immediately ---
    ; Write character + current color into echo_char temp buffer
    ; AH still holds the color from the last print call (0x0E yellow)
    ; but we need a safe color — use 0x0F white
    mov byte [echo_char], al        ; store the character
    mov byte [echo_char + 1], 0     ; null terminator

    push ecx                        ; protect buffer index
    push ebx                        ; protect buffer pointer
    mov esi, echo_char
    mov ah, 0x0F                    ; white
    call print
    pop ebx
    pop ecx

    cmp ecx, 4
    jne .loop_start

    ; Print newline after 4 chars so output appears on next line
    push ecx
    push ebx
    mov esi, newline_str
    mov ah, 0x0F
    call print
    pop ebx
    pop ecx

    pop esi
    pop edi
    pop ecx
    pop ebx
    pop eax
    ret

clear_address_buffer:
    mov dword [adress_buffer], 0
    xor ecx, ecx
    ret

; --- ASCII TO HEX ---
ascii_to_hex:
    push esi
    mov esi, adress_buffer
    xor eax, eax
    mov ecx, 4

.loop:
    xor ebx, ebx
    mov bl, [ds:esi]
    inc esi

    cmp bl, '0'
    jb .invalid
    cmp bl, '9'
    jbe .is_digit
    cmp bl, 'A'
    jb .invalid
    cmp bl, 'F'
    jbe .is_alpha
    jmp .invalid

.is_digit:
    sub bl, '0'
    jmp .got_nibble

.is_alpha:
    sub bl, 'A'
    add bl, 0x0A

.got_nibble:
    shl eax, 4
    or  eax, ebx
    dec ecx
    jnz .loop

    pop esi
    ret

.invalid:
    xor eax, eax
    pop esi
    ret

; --- REACHABLE TEST ROUTINE ---
; Find its address with: nasm -f bin kernel.asm -l kernel.lst
; Add 0x8000 to the offset shown for "my_test" and type that at the prompt
my_test:
    mov esi, test_str
    mov ah, 0x0B
    call print
    jmp main

; --- DATA ---
string:      db "Booting...", 0x0A, 0
string2:     db "OK", 0x0A, 0
test_str:    db "JUMP OK", 0x0A, 0
newline_str: db 0x0A, 0
echo_char:   db 0, 0                ; temp buffer for single-char echo

scancode_table:
    db 0,  0, '1','2','3','4','5','6','7','8','9','0','-','=', 0,  0
    db 'Q','W','E','R','T','Y','U','I','O','P','[',']',0x0A, 0, 'A','S'
    db 'D','F','G','H','J','K','L',';',0x27,'`', 0, 0x5C,'Z','X','C','V'
    db 'B','N','M',',','.','/', 0,  '*', 0, ' ', 0,  0,  0,  0,  0,  0

adress_buffer: times 4 db 0
               db 0