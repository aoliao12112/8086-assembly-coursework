; Homework 7 input module.  This module also uses the default _TEXT
; segment, so CALMAIN -> read_inputs is a cross-file NEAR call.
include CALMAC.INC

.model small

.data
    extrn year_val:word, month_val:word
    prompt_year  db 'Please input year (1900-2099): $'
    prompt_month db 0dh, 0ah, 'Please input month (1-12): $'
    digit_count db 0

.code
    public read_inputs

read_inputs proc near
    PRINT_STR prompt_year
    call read_uint
    jnc year_syntax_ok
bad_bridge:
    jmp near ptr input_bad

year_syntax_ok:
    cmp ax, 1900
    jb bad_bridge
    cmp ax, 2099
    ja bad_bridge
    mov year_val, ax

    PRINT_STR prompt_month
    call read_uint
    jc bad_bridge
    cmp ax, 1
    jb bad_bridge
    cmp ax, 12
    ja bad_bridge
    mov month_val, ax
    clc
    ret

input_bad:
    stc
    ret
read_inputs endp

read_uint proc near
    push bx
    push cx
    push dx

    xor bx, bx
    mov digit_count, 0

read_key:
    mov ah, 01h
    int 21h
    cmp al, 0dh
    je read_done
    cmp al, 0ah
    je read_done
    inc digit_count
    cmp digit_count, 4
    ja read_bad
    cmp al, '0'
    jb read_bad
    cmp al, '9'
    ja read_bad

    sub al, '0'
    mov ah, 0
    push ax
    mov ax, bx
    mov cx, 10
    mul cx
    mov bx, ax
    pop ax
    add bx, ax
    jmp read_key

read_done:
    cmp digit_count, 0
    je read_bad
    mov ax, bx
    clc
    jmp short read_return

read_bad:
    stc

read_return:
    pop dx
    pop cx
    pop bx
    ret
read_uint endp

end
