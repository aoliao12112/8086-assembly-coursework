;====================================================================
; OVF9.ASM - Homework 9: replace interrupt vector 4 (INTO overflow)
; No JO/JNO is used.  The INTO instruction itself decides from OF.
;====================================================================
.model small
.stack 100h

.data
    old_int4_off dw 0
    old_int4_seg dw 0
    overflow_count dw 0
    bios_message db 0dh,0ah,'INT 4 handler: signed overflow detected!',0dh,0ah,0
    ok_message db 0dh,0ah,'Handler invoked and old INT 4 vector restored.',0dh,0ah,'$'
    fail_message db 0dh,0ah,'ERROR: INT 4 handler was not invoked.',0dh,0ah,'$'

.code
start:
    mov ax, @data
    mov ds, ax

    ; DOS AH=35H: get current interrupt vector 4 -> ES:BX.
    mov ax, 3504h
    int 21h
    mov old_int4_off, bx
    mov old_int4_seg, es

    ; DOS AH=25H requires the new vector in DS:DX.  The handler is in
    ; the code segment, so temporarily make DS equal to CS.
    push ds
    push cs
    pop ds
    lea dx, overflow_isr
    mov ax, 2504h
    int 21h
    pop ds

    ; Signed 8-bit overflow: 127 + 1 = -128, so OF becomes 1.
    mov al, 7fh
    add al, 1
    into                        ; invokes INT 4 only because OF=1

    ; Restore the original vector before leaving the program.
    push ds
    mov dx, old_int4_off
    mov ax, old_int4_seg
    mov ds, ax
    mov ax, 2504h
    int 21h
    pop ds

    cmp overflow_count, 1
    jne handler_failed
    lea dx, ok_message
    jmp short show_result

handler_failed:
    lea dx, fail_message

show_result:
    mov ah, 09h
    int 21h
    mov ax, 4c00h
    int 21h

;--------------------------------------------------------------------
; New INT 4 interrupt service routine.
; Hardware/INTO has already pushed FLAGS, CS and IP.
; The ISR preserves every register it changes and returns with IRET.
;--------------------------------------------------------------------
overflow_isr proc far
    push ax
    push bx
    push ds
    push si

    mov ax, @data
    mov ds, ax
    inc overflow_count
    lea si, bios_message

isr_print_loop:
    lodsb
    cmp al, 0
    je isr_done
    mov ah, 0eh
    mov bh, 0
    mov bl, 07h
    int 10h                     ; BIOS output is safe inside this demo ISR
    jmp isr_print_loop

isr_done:
    pop si
    pop ds
    pop bx
    pop ax
    iret                        ; pops IP, CS and FLAGS
overflow_isr endp

end start
