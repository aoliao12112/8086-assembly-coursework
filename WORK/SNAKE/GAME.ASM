;====================================================================
; Snake movement, collision, growth, scoring and food generation
;====================================================================
include COMMON.INC

.model small

.data
    extrn snake_x:byte, snake_y:byte, snake_len:word
    extrn direction:byte, next_direction:byte
    extrn food_x:byte, food_y:byte
    extrn score:word, high_score:word, tick_delay:word
    extrn random_seed:word
    extrn game_over:byte, paused:byte, quit_flag:byte
    extrn restart_flag:byte, redraw_flag:byte
    extrn new_head_x:byte, new_head_y:byte, grow_flag:byte

.code
    public game_reset, game_step

game_reset proc near
    push ax
    push bx
    push cx
    push dx
    push si

    mov snake_len, 5
    mov direction, DIR_RIGHT
    mov next_direction, DIR_RIGHT
    mov score, 0
    mov tick_delay, 3
    mov game_over, 0
    mov paused, 0
    mov restart_flag, 0
    mov redraw_flag, 0

    mov snake_x[0], 40
    mov snake_x[1], 39
    mov snake_x[2], 38
    mov snake_x[3], 37
    mov snake_x[4], 36
    mov snake_y[0], 14
    mov snake_y[1], 14
    mov snake_y[2], 14
    mov snake_y[3], 14
    mov snake_y[4], 14

    mov ah, 00h
    int 1ah                    ; BIOS tick count in CX:DX
    mov random_seed, dx
    or random_seed, 1

    call spawn_food

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
game_reset endp

game_step proc near
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov al, next_direction
    mov direction, al

    mov al, snake_x[0]
    mov new_head_x, al
    mov al, snake_y[0]
    mov new_head_y, al

    mov al, direction
    cmp al, DIR_UP
    jne step_right
    dec new_head_y
    jmp short head_ready
step_right:
    cmp al, DIR_RIGHT
    jne step_down
    inc new_head_x
    jmp short head_ready
step_down:
    cmp al, DIR_DOWN
    jne step_left
    inc new_head_y
    jmp short head_ready
step_left:
    dec new_head_x

head_ready:
    mov al, new_head_x
    cmp al, LEFT_BORDER
    ja wall_check_right
    jmp collision_found
wall_check_right:
    cmp al, RIGHT_BORDER
    jb wall_check_top
    jmp collision_found
wall_check_top:
    mov al, new_head_y
    cmp al, TOP_BORDER
    ja wall_check_bottom
    jmp collision_found
wall_check_bottom:
    cmp al, BOTTOM_BORDER
    jb wall_check_done
    jmp collision_found
wall_check_done:

    mov grow_flag, 0
    mov al, new_head_x
    cmp al, food_x
    jne determine_collision_count
    mov al, new_head_y
    cmp al, food_y
    jne determine_collision_count
    mov grow_flag, 1

determine_collision_count:
    mov cx, snake_len
    cmp grow_flag, 0
    jne collision_count_ready
    dec cx                     ; old tail moves away on a normal step

collision_count_ready:
    jcxz shift_body
    xor si, si
self_collision_loop:
    mov al, new_head_x
    cmp al, snake_x[si]
    jne next_body_part
    mov al, new_head_y
    cmp al, snake_y[si]
    je collision_found
next_body_part:
    inc si
    loop self_collision_loop

shift_body:
    cmp grow_flag, 0
    je length_ready
    cmp snake_len, MAX_SNAKE
    jae collision_found
    inc snake_len

length_ready:
    mov di, snake_len
    dec di
shift_loop:
    cmp di, 0
    je store_new_head
    mov si, di
    dec si
    mov al, snake_x[si]
    mov snake_x[di], al
    mov al, snake_y[si]
    mov snake_y[di], al
    dec di
    jmp shift_loop

store_new_head:
    mov al, new_head_x
    mov snake_x[0], al
    mov al, new_head_y
    mov snake_y[0], al

    cmp grow_flag, 0
    je step_done
    add score, 10

    mov ax, score
    cmp ax, high_score
    jbe check_speed
    mov high_score, ax

check_speed:
    mov ax, score
    xor dx, dx
    mov bx, 50
    div bx
    cmp dx, 0
    jne create_next_food
    cmp tick_delay, 1
    jbe create_next_food
    dec tick_delay

create_next_food:
    call spawn_food
    jmp short step_done

collision_found:
    mov game_over, 1
    mov ax, score
    cmp ax, high_score
    jbe step_done
    mov high_score, ax

step_done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
game_step endp

spawn_food proc near
    push ax
    push bx
    push cx
    push dx
    push si

try_food_position:
    mov bx, 78
    call random_range
    inc al
    mov food_x, al

    mov bx, 20
    call random_range
    add al, MIN_Y
    mov food_y, al

    mov cx, snake_len
    xor si, si
food_collision_loop:
    mov al, food_x
    cmp al, snake_x[si]
    jne food_next_segment
    mov al, food_y
    cmp al, snake_y[si]
    je try_food_position
food_next_segment:
    inc si
    loop food_collision_loop

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
spawn_food endp

; Input BX=range, output AX=0..range-1.
random_range proc near
    push dx
    call next_random
    xor dx, dx
    div bx
    mov ax, dx
    pop dx
    ret
random_range endp

; 16-bit linear congruential generator.
next_random proc near
    push bx
    push dx
    mov ax, random_seed
    mov bx, 25173
    mul bx
    add ax, 13849
    mov random_seed, ax
    pop dx
    pop bx
    ret
next_random endp

end
