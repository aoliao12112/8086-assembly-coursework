; Common DOS output macros for Homework 7.

PRINT_STR macro text_label
    push ax
    push dx
    lea dx, text_label
    mov ah, 09h
    int 21h
    pop dx
    pop ax
endm
PUT_CONST macro character
    push ax
    push dx
    mov dl, character
    mov ah, 02h
    int 21h
    pop dx
    pop ax
endm
