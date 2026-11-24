; Homework 7 main module.
include CALMAC.INC

.model small
.stack 200h

.data
    public year_val, month_val
    year_val  dw 0
    month_val dw 0
    main_error db 0dh, 0ah, 'Input error.', 0dh, 0ah, '$'

.code
    extrn read_inputs:near
    extrn build_calendar:far

start:
    mov ax, @data
    mov ds, ax

    call read_inputs             ; E8 rel16: another file, same _TEXT segment
    jnc input_ok
    jmp near ptr invalid_input

input_ok:
    call build_calendar          ; 9A ptr16:16: another code segment
    jmp short main_exit

invalid_input:
    PRINT_STR main_error

main_exit:
    mov ax, 4c00h
    int 21h

end start
