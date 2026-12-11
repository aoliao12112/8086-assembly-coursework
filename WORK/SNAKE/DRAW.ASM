;====================================================================
; Direct B800H text-mode rendering
;====================================================================
include COMMON.INC

.model small

.data
    extrn snake_x:byte, snake_y:byte, snake_len:word
    extrn food_x:byte, food_y:byte
    extrn score:word, high_score:word, tick_delay:word

    title_text db '8086 SNAKE',0
    help_text db 'Arrows: Move   P: Pause   R/Enter: Restart   Q/Esc: Quit',0
    score_text db 'Score:',0
    high_text  db 'High:',0
    speed_text db 'Speed:',0
    pause_text db '*** PAUSED - PRESS P TO CONTINUE ***',0
    over_text  db '*** GAME OVER ***',0
    retry_text db 'Press R or Enter to restart, Q to quit',0
    number_buf db '     '
    number_row db 0
    number_col db 0
    number_attr db 0

.code
    public draw_board, draw_game, draw_pause, draw_game_over

draw_board proc near
    push ax
    push bx
    push cx
    push dx

    call clear_screen

    lea si, title_text
    mov dh, 0
    mov dl, 2
    mov bl, ATTR_TITLE
    call print_at

    lea si, score_text
    mov dh, 0
    mov dl, 20
    mov bl, ATTR_INFO
    call print_at

    lea si, high_text
    mov dh, 0
    mov dl, 38
    mov bl, ATTR_INFO
    call print_at

    lea si, speed_text
    mov dh, 0
    mov dl, 56
    mov bl, ATTR_INFO
    call print_at

    lea si, help_text
    mov dh, 1
    mov dl, 2
    mov bl, ATTR_NORMAL
    call print_at

    mov dl, 0
border_horizontal:
    mov dh, TOP_BORDER
    mov al, '#'
    mov bl, ATTR_BORDER
    call draw_cell
    mov dh, BOTTOM_BORDER
    call draw_cell
    inc dl
    cmp dl, SCREEN_COLS
    jb border_horizontal

    mov dh, MIN_Y
border_vertical:
    mov dl, LEFT_BORDER
    mov al, '#'
    mov bl, ATTR_BORDER
    call draw_cell
    mov dl, RIGHT_BORDER
    call draw_cell
    inc dh
    cmp dh, BOTTOM_BORDER
    jb border_vertical

    pop dx
    pop cx
    pop bx
    pop ax
    ret
draw_board endp

draw_game proc near
    push ax
    push bx
    push cx
    push dx
    push si

    call clear_playfield

    mov dh, food_y
    mov dl, food_x
    mov al, '*'
    mov bl, ATTR_FOOD
    call draw_cell

    mov cx, snake_len
    xor si, si
draw_snake_loop:
    mov dh, snake_y[si]
    mov dl, snake_x[si]
    cmp si, 0
    jne draw_body_part
    mov al, '@'
    mov bl, ATTR_HEAD
    jmp short draw_part
draw_body_part:
    mov al, 'o'
    mov bl, ATTR_BODY
draw_part:
    call draw_cell
    inc si
    loop draw_snake_loop

    mov ax, score
    mov dh, 0
    mov dl, 27
    mov bl, ATTR_INFO
    call draw_u16

    mov ax, high_score
    mov dh, 0
    mov dl, 44
    mov bl, ATTR_INFO
    call draw_u16

    mov ax, 4
    sub ax, tick_delay
    mov dh, 0
    mov dl, 63
    mov bl, ATTR_INFO
    call draw_u16

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
draw_game endp

draw_pause proc near
    push bx
    push dx
    push si
    lea si, pause_text
    mov dh, 13
    mov dl, 22
    mov bl, ATTR_ALERT
    call print_at
    pop si
    pop dx
    pop bx
    ret
draw_pause endp

draw_game_over proc near
    push bx
    push dx
    push si
    lea si, over_text
    mov dh, 12
    mov dl, 31
    mov bl, ATTR_ALERT
    call print_at
    lea si, retry_text
    mov dh, 14
    mov dl, 21
    mov bl, ATTR_ALERT
    call print_at
    pop si
    pop dx
    pop bx
    ret
draw_game_over endp

clear_screen proc near
    push ax
    push cx
    push di
    push es
    mov ax, 0b800h
    mov es, ax
    xor di, di
    mov ax, ATTR_NORMAL * 256 + ' '
    mov cx, SCREEN_COLS * SCREEN_ROWS
    cld
    rep stosw
    pop es
    pop di
    pop cx
    pop ax
    ret
clear_screen endp

clear_playfield proc near
    push ax
    push bx
    push cx
    push di
    push es
    mov ax, 0b800h
    mov es, ax
    mov di, (MIN_Y * SCREEN_COLS + MIN_X) * 2
    mov bx, MAX_Y - MIN_Y + 1
    mov ax, ATTR_NORMAL * 256 + ' '
clear_row:
    mov cx, MAX_X - MIN_X + 1
    cld
    rep stosw
    add di, 4                 ; skip left/right border cells
    dec bx
    jnz clear_row
    pop es
    pop di
    pop cx
    pop bx
    pop ax
    ret
clear_playfield endp

; DS:SI zero-terminated text, DH=row, DL=column, BL=attribute.
print_at proc near
    push ax
    push dx
    push si
print_at_loop:
    lodsb
    cmp al, 0
    je print_at_done
    call draw_cell
    inc dl
    jmp print_at_loop
print_at_done:
    pop si
    pop dx
    pop ax
    ret
print_at endp

; AL=character, BL=attribute, DH=row, DL=column.
draw_cell proc near
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es

    mov si, dx               ; SI high byte=row, low byte=column
    mov cl, al               ; CL=character
    mov ch, bl               ; CH=attribute

    mov ax, si
    mov al, ah
    xor ah, ah
    mov di, SCREEN_COLS
    mul di
    mov bx, si
    and bx, 00ffh
    add ax, bx
    shl ax, 1
    mov di, ax

    mov ax, 0b800h
    mov es, ax
    mov ax, cx
    mov es:[di], ax

    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
draw_cell endp

; AX=value, DH=row, DL=column, BL=attribute. Draws a 5-char field.
draw_u16 proc near
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov number_row, dh
    mov number_col, dl
    mov number_attr, bl
    mov byte ptr number_buf[0], ' '
    mov byte ptr number_buf[1], ' '
    mov byte ptr number_buf[2], ' '
    mov byte ptr number_buf[3], ' '
    mov byte ptr number_buf[4], ' '

    mov si, 4
    mov bx, 10
    cmp ax, 0
    jne number_convert
    mov byte ptr number_buf[si], '0'
    jmp short number_draw

number_convert:
    xor dx, dx
    div bx
    add dl, '0'
    mov number_buf[si], dl
    dec si
    cmp ax, 0
    jne number_convert

number_draw:
    xor si, si
    mov cx, 5
    mov dh, number_row
    mov dl, number_col
    mov bl, number_attr
number_draw_loop:
    mov al, number_buf[si]
    call draw_cell
    inc dl
    inc si
    loop number_draw_loop

    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
draw_u16 endp

end
