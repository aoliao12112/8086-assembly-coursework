;====================================================================
; BIOSKEY.ASM - Classroom exercise: BIOS keyboard/video interrupts
; Uses INT 16H and INT 10H only.  INT 21H is deliberately absent.
; Press either Shift key to terminate.
;====================================================================
.model small
.stack 100h

.data
    psp_segment dw 0
    intro db 'BIOS keyboard echo: type characters; press either Shift to exit.',0dh,0ah,0
    bye   db 0dh,0ah,'Shift detected. Program ended.',0dh,0ah,0

.code
start:
    mov ax, @data
    mov ds, ax
    mov psp_segment, es         ; DOS supplies PSP segment in ES at entry

    lea si, intro
    call bios_print_string

keyboard_loop:
    ; AH=02H returns shift flags in AL.
    mov ah, 02h
    int 16h
    test al, 00000011b          ; bit 0=right Shift, bit 1=left Shift
    jnz shift_pressed

    ; AH=01H checks whether a keystroke is waiting; ZF=1 means none.
    mov ah, 01h
    int 16h
    jz keyboard_loop

    ; AH=00H removes one keystroke: AL=ASCII, AH=scan code.
    mov ah, 00h
    int 16h
    cmp al, 0
    je keyboard_loop            ; ignore extended-key prefix

    cmp al, 0dh
    jne echo_character
    mov al, 0dh
    call bios_teletype
    mov al, 0ah
    call bios_teletype
    jmp keyboard_loop

echo_character:
    call bios_teletype
    jmp keyboard_loop

shift_pressed:
    lea si, bye
    call bios_print_string

    ; Terminate without INT 21H: transfer to PSP:0000, whose first
    ; instruction is INT 20H.  A far return loads CS:IP from the stack.
    mov ax, psp_segment
    push ax
    xor ax, ax
    push ax
    retf

; DS:SI -> zero-terminated string.
bios_print_string proc near
    push ax
    push si
print_next:
    lodsb
    cmp al, 0
    je print_done
    call bios_teletype
    jmp print_next
print_done:
    pop si
    pop ax
    ret
bios_print_string endp

; AL = character. BIOS INT 10H/AH=0EH teletype output.
bios_teletype proc near
    push ax
    push bx
    mov ah, 0eh
    mov bh, 0
    mov bl, 07h
    int 10h
    pop bx
    pop ax
    ret
bios_teletype endp

end start
