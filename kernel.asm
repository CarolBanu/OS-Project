[org 0x8000]
[bits 32]

    ; Ensure data segments are correctly loaded for flat 32-bit addressing
    mov ax, 0x10
    mov ds, ax
    mov es, ax

    ; --- MAIN PROGRAM EXECUTION ---
    call clear                  ; Clear screen text and reset hardware

    ; 1. Print first string
    mov esi, string             
    mov edi, 0xB8000            
    mov ah, 0x0B                ; Light Cyan color attribute
    call print                  

    ; 2. Print second string (will automatically flow right after)
    mov esi, string2            
    call print                  

    jmp $                       ; Hang CPU

; --- PRINT FUNCTION WITH NEWLINE & CURSOR SUPPORT ---
print:
    push eax
    push ebx
    push edx
    push esi
    ; Note: EDI is NOT pushed/popped here so sequential calls know where to continue printing!

.loop:
    mov al, [esi]               
    cmp al, 0                   ; Check for End of String
    je .done                    
    
    cmp al, 0x0A                ; Check for Newline character (\n)
    je .newline

    ; Print normal character
    mov [edi], ax
    add edi, 2                  ; Advance text destination cell by 2 bytes
    inc esi                     ; Advance string source pointer by 1 byte

.update_cursor:
    ; --- SAFE HARDWARE CURSOR REGISTRATION TRACKING ---
    push eax                    ; Protect character and colors from destruction
    push ebx                    ; Protect calculations
    push edx                    ; Protect port targets

    mov ebx, edi
    sub ebx, 0xB8000            ; Drop memory base to expose raw byte offset
    shr ebx, 1                  ; Convert raw byte offset to absolute 1D character cell index

    ; 1. Send High Byte (BH)
    mov dx, 0x3D4
    mov al, 0x0E                ; Target Index: Cursor Location High
    out dx, al
    mov dx, 0x3D5
    mov al, bh                  
    out dx, al

    ; 2. Send Low Byte (BL)
    mov dx, 0x3D4
    mov al, 0x0F                ; Target Index: Cursor Location Low
    out dx, al
    mov dx, 0x3D5
    mov al, bl                  
    out dx, al

    pop edx                     ; Restore loop registers completely clean
    pop ebx
    pop eax
    jmp .loop                   

.newline:
    push ecx                    ; Use ECX as a temporary safe keeping spot for our color attribute (AH)
    mov ch, ah                  ; Save color attribute in CH
    
    ; Formula to jump to next row: Current address - Base (0xB8000)
    mov eax, edi
    sub eax, 0xB8000            ; Get current byte offset on screen
    
    ; Divide offset by 160 to find current row
    mov ebx, 160
    xor edx, edx
    div ebx                     ; EAX = current row number
    inc eax                     ; EAX = next row number
    
    ; Multiply next row by 160 to get new byte offset
    mul ebx                     
    add eax, 0xB8000            ; Add base back to get actual memory address
    mov edi, eax                ; Update EDI to start of next line
    
    mov ah, ch                  ; Restore color attribute back into AH from CH
    pop ecx                     ; Restore original ECX
    
    inc esi                     ; Skip past the newline character in the string
    jmp .update_cursor          ; Force cursor to snap to the start of the new line

.done:
    pop esi
    pop edx
    pop ebx
    pop eax
    ret                         

; --- CLEAR SCREEN FUNCTION ---
clear:
    push eax                    
    push ecx
    push edi

    mov edi, 0xB8000            
    mov ecx, 2000               ; 80 columns * 25 rows = 2000 cells
    mov ax, 0x0720              ; Space character, Light Gray on Black

.loop:
    mov [edi], ax               
    add edi, 2                  
    loop .loop                  

    ; Reset hardware cursor back to top-left corner index 0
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

; --- DATA SECTION ---
string:  db "Booting...", 0x0A, 0   
string2: db "OK", 0
