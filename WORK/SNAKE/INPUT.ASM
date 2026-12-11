;====================================================================
; Non-blocking BIOS keyboard input
;====================================================================
include COMMON.INC

.model small

.data
    extrn direction:byte, next_direction:byte
    extrn game_over:byte, paused:byte, quit_flag:byte
    extrn restart_flag:byte, redraw_flag:byte

.code
    public poll_input

poll_input proc near
    push ax

    mov ah, 01h
    int 16h
    jnz key_available
    jmp no_key

key_available:
    mov ah, 00h
    int 16h                    ; AL=ASCII, AH=scan code

    cmp al, 1bh
    jne check_lower_q
    jmp request_quit
check_lower_q:
    cmp al, 'q'
    jne check_upper_q
    jmp request_quit
check_upper_q:
    cmp al, 'Q'
    jne check_pause_key
    jmp request_quit

check_pause_key:
    cmp al, 'p'
    je toggle_pause
    cmp al, 'P'
    je toggle_pause

    cmp al, 'r'
    je request_restart
    cmp al, 'R'
    je request_restart
    cmp al, 0dh
    je request_restart

    cmp ah, 48h
    je request_up
    cmp ah, 4dh
    je request_right
    cmp ah, 50h
    je request_down
    cmp ah, 4bh
    je request_left
    jmp short no_key

request_up:
    cmp direction, DIR_DOWN
    je no_key
    mov next_direction, DIR_UP
    jmp short no_key

request_right:
    cmp direction, DIR_LEFT
    je no_key
    mov next_direction, DIR_RIGHT
    jmp short no_key

request_down:
    cmp direction, DIR_UP
    je no_key
    mov next_direction, DIR_DOWN
    jmp short no_key

request_left:
    cmp direction, DIR_RIGHT
    je no_key
    mov next_direction, DIR_LEFT
    jmp short no_key

toggle_pause:
    cmp game_over, 0
    jne no_key
    xor paused, 1
    mov redraw_flag, 1
    jmp short no_key

request_restart:
    cmp game_over, 0
    je no_key
    mov restart_flag, 1
    jmp short no_key

request_quit:
    mov quit_flag, 1

no_key:
    pop ax
    ret
poll_input endp

end
