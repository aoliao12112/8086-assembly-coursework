; Homework 8 - TABLESEG output module.
.model small

.data
    extrn table_data:byte
    header db 'Year',9,'Income',9,'Employees',9,'Average',0dh,0ah,'$'
    crlf  db 0dh,0ah,'$'

.code
    public print_table

; DS points to DGROUP; ES points to TABLESEG.
print_table proc near
    push ax
    push bx
    push cx
    push dx
    push si

    lea dx, header
    mov ah, 09h
    int 21h

    mov si, offset table_data
    mov cx, 21

print_row:
    mov dl, byte ptr es:[si]
    call print_char
    mov dl, byte ptr es:[si+1]
    call print_char
    mov dl, byte ptr es:[si+2]
    call print_char
    mov dl, byte ptr es:[si+3]
    call print_char
    call print_tab

    mov ax, word ptr es:[si+5]
    mov dx, word ptr es:[si+7]
    call print_u32
    call print_tab

    xor dx, dx
    mov ax, word ptr es:[si+10]
    call print_u32
    call print_tab

    xor dx, dx
    mov ax, word ptr es:[si+13]
    call print_u32
    call print_newline

    add si, 16
    loop print_row

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
print_table endp

; Print unsigned 32-bit DX:AX in decimal.
; Each iteration performs a long division by 10 and pushes one remainder.
print_u32 proc near
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov bx, 10
    xor cx, cx
    mov si, ax                  ; current low word
    mov di, dx                  ; current high word

    mov ax, si
    or ax, di
    jne u32_divide
    mov dl, '0'
    call print_char
    jmp short u32_done

u32_divide:
    ; Divide high word first: 0:high / 10.
    mov ax, di
    xor dx, dx
    div bx
    mov di, ax                  ; quotient high word

    ; Divide remainder:low; quotient low remains in AX.
    mov ax, si
    div bx
    mov si, ax                  ; quotient low word
    push dx                     ; final remainder is one decimal digit
    inc cx

    mov ax, si
    or ax, di
    jne u32_divide

u32_output:
    pop dx
    add dl, '0'
    call print_char
    loop u32_output

u32_done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
print_u32 endp

print_tab proc near
    push dx
    mov dl, 09h
    call print_char
    pop dx
    ret
print_tab endp

print_newline proc near
    push ax
    push dx
    lea dx, crlf
    mov ah, 09h
    int 21h
    pop dx
    pop ax
    ret
print_newline endp

print_char proc near
    push ax
    mov ah, 02h
    int 21h
    pop ax
    ret
print_char endp

end
