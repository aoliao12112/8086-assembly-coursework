; Homework 7 calendar core.  CORE_CODE is separate from _TEXT;
; build_calendar is therefore a FAR procedure.
include CALMAC.INC

.model small

.data
    extrn year_val:word, month_val:word
    week_header db 'Su  Mo  Tu  We  Th  Fr  Sa', 0dh, 0ah, '$'
    crlf db 0dh, 0ah, '$'

    month_jan db 'January$'
    month_feb db 'February$'
    month_mar db 'March$'
    month_apr db 'April$'
    month_may db 'May$'
    month_jun db 'June$'
    month_jul db 'July$'
    month_aug db 'August$'
    month_sep db 'September$'
    month_oct db 'October$'
    month_nov db 'November$'
    month_dec db 'December$'
    month_ptrs dw offset month_jan, offset month_feb, offset month_mar
               dw offset month_apr, offset month_may, offset month_jun
               dw offset month_jul, offset month_aug, offset month_sep
               dw offset month_oct, offset month_nov, offset month_dec
    days_table db 31,28,31,30,31,30,31,31,30,31,30,31

    first_day   db 0
    days_count  db 0
    current_day db 0
    current_col db 0

CORE_CODE segment para public 'CODE'
    assume cs:CORE_CODE, ds:DGROUP
    public build_calendar

build_calendar proc far
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    PRINT_STR crlf
    mov ax, year_val
    call print_uint
    PUT_CONST ' '
    call print_month_name
    PRINT_STR crlf
    PRINT_STR week_header

    call calc_first_weekday
    mov first_day, al
    mov ax, year_val
    mov bx, month_val
    call get_days
    mov days_count, al

    mov current_col, 0
    mov cl, first_day
    xor ch, ch
    jcxz indent_done
indent_loop:
    PUT_CONST ' '
    PUT_CONST ' '
    PUT_CONST ' '
    PUT_CONST ' '
    inc current_col
    loop indent_loop

indent_done:
    mov current_day, 1
calendar_loop:
    xor ax, ax
    mov al, current_day
    push ax
    call print_day_stack
    inc current_day
    inc current_col
    cmp current_col, 7
    jne not_end_week
    PRINT_STR crlf
    mov current_col, 0

not_end_week:
    mov al, current_day
    cmp al, days_count
    jbe calendar_loop
    cmp current_col, 0
    je calendar_done
    PRINT_STR crlf

calendar_done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret                         ; FAR PROC -> RETF (CB)
build_calendar endp

calc_first_weekday proc near
    push bx
    push cx
    push dx
    push si
    push di
    mov di, 1
    mov si, 1900

year_loop:
    cmp si, year_val
    jae month_start
    mov ax, si
    call is_leap
    add di, 1
    xor ax, ax
    mov al, dl
    add di, ax
    cmp di, 7
    jb next_year
    sub di, 7
next_year:
    inc si
    jmp year_loop

month_start:
    mov si, 1
month_loop:
    cmp si, month_val
    jae weekday_ready
    mov ax, year_val
    mov bx, si
    call get_days
    xor ah, ah
    add di, ax
reduce_weekday:
    cmp di, 7
    jb next_month
    sub di, 7
    jmp reduce_weekday
next_month:
    inc si
    jmp month_loop

weekday_ready:
    mov ax, di
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    ret
calc_first_weekday endp

get_days proc near
    push bx
    push cx
    push dx
    push si
    push di
    mov di, ax
    mov si, bx
    dec si
    xor cx, cx
    mov cl, days_table[si]
    cmp bx, 2
    jne days_ready
    mov ax, di
    call is_leap
    cmp dl, 0
    je days_ready
    inc cl
days_ready:
    mov al, cl
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    ret
get_days endp

is_leap proc near
    push ax
    push bx
    push cx
    mov cx, ax
    xor dx, dx
    mov bx, 400
    div bx
    cmp dx, 0
    je leap_yes
    mov ax, cx
    xor dx, dx
    mov bx, 100
    div bx
    cmp dx, 0
    je leap_no
    mov ax, cx
    xor dx, dx
    mov bx, 4
    div bx
    cmp dx, 0
    je leap_yes
leap_no:
    mov dl, 0
    jmp short leap_return
leap_yes:
    mov dl, 1
leap_return:
    pop cx
    pop bx
    pop ax
    ret
is_leap endp

print_day_stack proc near
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx
    mov ax, [bp+4]
    cmp ax, 10
    jae two_digits
    mov cx, 3
    jmp short pad_day
two_digits:
    mov cx, 2
pad_day:
    PUT_CONST ' '
    loop pad_day
    mov ax, [bp+4]
    call print_uint
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 2
print_day_stack endp

print_month_name proc near
    push ax
    push bx
    push dx
    mov ax, month_val
    dec ax
    shl ax, 1
    mov bx, ax
    mov dx, month_ptrs[bx]
    mov ah, 09h
    int 21h
    pop dx
    pop bx
    pop ax
    ret
print_month_name endp

print_uint proc near
    push ax
    push bx
    push cx
    push dx
    mov bx, 10
    xor cx, cx
divide_loop:
    xor dx, dx
    div bx
    push dx
    inc cx
    cmp ax, 0
    jne divide_loop
output_loop:
    pop dx
    add dl, '0'
    mov ah, 02h
    int 21h
    loop output_loop
    pop dx
    pop cx
    pop bx
    pop ax
    ret
print_uint endp

CORE_CODE ends
end
