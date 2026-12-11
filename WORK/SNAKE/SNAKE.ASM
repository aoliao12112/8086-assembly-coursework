;====================================================================
; 8086 Text-Mode Snake - main module and shared game state
;====================================================================
include COMMON.INC

.model small
.stack 400h

.data
    public snake_x, snake_y, snake_len
    public direction, next_direction
    public food_x, food_y, score, high_score
    public tick_delay, last_tick, random_seed
    public game_over, paused, quit_flag, restart_flag, redraw_flag
    public new_head_x, new_head_y, grow_flag

    snake_x db MAX_SNAKE dup(0)
    snake_y db MAX_SNAKE dup(0)
    snake_len dw 0

    direction db DIR_RIGHT
    next_direction db DIR_RIGHT
    food_x db 0
    food_y db 0
    new_head_x db 0
    new_head_y db 0
    grow_flag db 0

    score dw 0
    high_score dw 0
    tick_delay dw 3
    last_tick dw 0
    random_seed dw 1

    game_over db 0
    paused db 0
    quit_flag db 0
    restart_flag db 0
    redraw_flag db 0

.code
    extrn game_reset:near, game_step:near
    extrn poll_input:near
    extrn timer_reset:near, timer_ready:near
    extrn draw_board:near, draw_game:near
    extrn draw_pause:near, draw_game_over:near

start:
    mov ax, @data
    mov ds, ax

    mov ax, 0003h              ; 80x25 color text mode
    int 10h

    call game_reset
    call timer_reset
    call draw_board
    call draw_game

main_loop:
    call poll_input

    cmp quit_flag, 0
    jne program_exit

    cmp restart_flag, 0
    je check_redraw
    call game_reset
    call timer_reset
    call draw_board
    call draw_game

check_redraw:
    cmp redraw_flag, 0
    je check_game_state
    mov redraw_flag, 0
    call draw_game
    cmp paused, 0
    je check_game_state
    call draw_pause

check_game_state:
    cmp game_over, 0
    jne main_loop
    cmp paused, 0
    jne main_loop

    call timer_ready
    cmp al, 1
    jne main_loop

    call game_step
    call draw_game
    cmp game_over, 0
    je main_loop
    call draw_game_over
    jmp main_loop

program_exit:
    mov ax, 0003h
    int 10h
    mov ax, 4c00h
    int 21h

end start
