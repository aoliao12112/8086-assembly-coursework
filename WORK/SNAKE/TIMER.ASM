;====================================================================
; BIOS timer based frame pacing
;====================================================================
.model small

.data
    extrn tick_delay:word, last_tick:word

.code
    public timer_reset, timer_ready

timer_reset proc near
    push ax
    push cx
    push dx
    mov ah, 00h
    int 1ah
    mov last_tick, dx
    pop dx
    pop cx
    pop ax
    ret
timer_reset endp

; Return AL=1 when tick_delay BIOS ticks have elapsed, otherwise AL=0.
timer_ready proc near
    push bx
    push cx
    push dx

    mov ah, 00h
    int 1ah
    mov ax, dx
    sub ax, last_tick
    cmp ax, tick_delay
    jb timer_not_ready
    mov last_tick, dx
    mov al, 1
    jmp short timer_return

timer_not_ready:
    mov al, 0

timer_return:
    pop dx
    pop cx
    pop bx
    ret
timer_ready endp

end
