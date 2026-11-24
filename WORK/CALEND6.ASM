;====================================================================
; CALEND6.ASM - Homework 6: calendar in two code segments
; Range: year 1900..2099, month 1..12
; Build: MASM CALEND6.ASM; LINK CALEND6.OBJ; CALEND6
;====================================================================

STACKSEG segment para stack 'STACK'
    dw 200h dup(?)
STACKSEG ends

DATASEG segment para public 'DATA'
    prompt_year  db 'Please input year (1900-2099): $'
    prompt_month db 0dh, 0ah, 'Please input month (1-12): $'
    error_msg    db 0dh, 0ah, 'Input error.', 0dh, 0ah, '$'
    week_header  db 'Su  Mo  Tu  We  Th  Fr  Sa', 0dh, 0ah, '$'
    crlf         db 0dh, 0ah, '$'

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

    year_val     dw 0
    month_val    dw 0
    first_day    db 0
    days_in_mon  db 0
    current_day  db 0
    current_col  db 0
    digit_count  db 0
DATASEG ends

;====================================================================
; Second code segment: calendar calculations and formatting.
; MAINSEG reaches display_calendar through a FAR call.
;====================================================================
UTILSEG segment para public 'CODE'
    assume cs:UTILSEG, ds:DATASEG

; Uses DATA-SEGMENT parameters year_val and month_val.
display_calendar proc far
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    lea dx, crlf
    mov ah, 09h
    int 21h

    mov ax, year_val
    call print_uint
    mov dl, ' '
    call print_char
    call print_month_name
    call print_newline

    lea dx, week_header
    mov ah, 09h
    int 21h

    call calc_first_weekday     ; data-segment parameters, AL = 0..6
    mov first_day, al

    mov ax, year_val            ; register parameters
    mov bx, month_val
    call get_days               ; AL = days in selected month
    mov days_in_mon, al

    mov current_col, 0
    mov cl, first_day
    xor ch, ch
    jcxz indent_done

indent_loop:
    mov dl, ' '
    call print_char
    call print_char
    call print_char
    call print_char
    inc current_col
    loop indent_loop

indent_done:
    mov current_day, 1

calendar_loop:
    xor ax, ax
    mov al, current_day
    push ax                     ; STACK parameter
    call print_day_stack        ; callee uses RET 2

    inc current_day
    inc current_col
    cmp current_col, 7
    jne not_end_of_week
    call print_newline
    mov current_col, 0

not_end_of_week:
    mov al, current_day
    cmp al, days_in_mon
    jbe calendar_loop

    cmp current_col, 0
    je calendar_done
    call print_newline

calendar_done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret                         ; FAR procedure generates RETF
display_calendar endp

; Data-segment parameter example. Returns AL: Sunday=0 ... Saturday=6.
calc_first_weekday proc near
    push bx
    push cx
    push dx
    push si
    push di

    mov di, 1                   ; 1900-01-01 was Monday
    mov si, 1900

weekday_year_loop:
    cmp si, year_val
    jae weekday_month_start
    mov ax, si
    call is_leap
    add di, 1                   ; normal year shifts one weekday
    xor ax, ax
    mov al, dl                  ; leap year shifts one more
    add di, ax
    cmp di, 7
    jb weekday_next_year
    sub di, 7

weekday_next_year:
    inc si
    jmp weekday_year_loop

weekday_month_start:
    mov si, 1

weekday_month_loop:
    cmp si, month_val
    jae weekday_ready
    mov ax, year_val
    mov bx, si
    call get_days
    xor ah, ah
    add di, ax

weekday_reduce:
    cmp di, 7
    jb weekday_next_month
    sub di, 7
    jmp weekday_reduce

weekday_next_month:
    inc si
    jmp weekday_month_loop

weekday_ready:
    mov ax, di
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    ret
calc_first_weekday endp

; Register parameter example: AX=year, BX=month; return AL=days.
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

; AX=year, return DL=1 for leap year, otherwise DL=0.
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

; Stack parameter example: [BP+4]=day. RET 2 removes the argument.
print_day_stack proc near
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx

    mov ax, [bp+4]
    cmp ax, 10
    jae day_two_digits
    mov cx, 3
    jmp short day_padding

day_two_digits:
    mov cx, 2

day_padding:
    mov dl, ' '
day_space_loop:
    call print_char
    loop day_space_loop

    mov ax, [bp+4]
    call print_uint

    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 2
print_day_stack endp

; Uses month_val from DATASEG.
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
uint_divide:
    xor dx, dx
    div bx
    push dx
    inc cx
    cmp ax, 0
    jne uint_divide
uint_output:
    pop dx
    add dl, '0'
    call print_char
    loop uint_output

    pop dx
    pop cx
    pop bx
    pop ax
    ret
print_uint endp

print_char proc near
    push ax
    mov ah, 02h
    int 21h
    pop ax
    ret
print_char endp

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

UTILSEG ends

;====================================================================
; Main code segment: input and validation.
;====================================================================
MAINSEG segment para public 'CODE'
    assume cs:MAINSEG, ds:DATASEG, ss:STACKSEG

start:
    mov ax, DATASEG
    mov ds, ax

    lea dx, prompt_year
    mov ah, 09h
    int 21h
    call read_uint
    jnc year_syntax_ok
input_bad_jump:
    jmp near ptr invalid_input   ; bridge beyond conditional short range

year_syntax_ok:
    cmp ax, 1900
    jb input_bad_jump
    cmp ax, 2099
    ja input_bad_jump
    mov year_val, ax

    lea dx, prompt_month
    mov ah, 09h
    int 21h
    call read_uint
    jc input_bad_jump
    cmp ax, 1
    jb input_bad_jump
    cmp ax, 12
    ja input_bad_jump
    mov month_val, ax

    call far ptr display_calendar
    jmp short main_exit

main_exit:
    mov ax, 4c00h
    int 21h

; Read an unsigned decimal number. Return AX=value, CF=1 on syntax error.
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

; Deliberately placed beyond the signed 8-bit conditional-jump range.
; Conditional branches first reach input_bad_jump, which uses E9 rel16.
invalid_input:
    lea dx, error_msg
    mov ah, 09h
    int 21h
    jmp near ptr main_exit

MAINSEG ends
end start
