; Homework 8 - table construction and average calculation module.
.model small

.data
    extrn years:byte, incomes:dword, employees:word
    extrn table_data:byte

.code
    public build_table

; DS points to the source data segment; ES points to TABLESEG.
build_table proc near
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp

    xor si, si                  ; row index: 0..20
    mov cx, 21

build_loop:
    ; DI = offset table_data + row * 16.
    mov di, si
    shl di, 1
    shl di, 1
    shl di, 1
    shl di, 1
    add di, offset table_data

    ; BX = row * 4, used by years and incomes.
    mov bx, si
    shl bx, 1
    shl bx, 1

    ; Copy four ASCII year bytes to record offsets 0..3.
    mov ax, word ptr years[bx]
    mov word ptr es:[di], ax
    mov ax, word ptr years[bx+2]
    mov word ptr es:[di+2], ax

    ; Copy the full DWORD income to record offsets 5..8.
    mov ax, word ptr incomes[bx]
    mov dx, word ptr incomes[bx+2]
    mov word ptr es:[di+5], ax
    mov word ptr es:[di+7], dx

    ; BP = row * 2, used by the WORD employee array.
    mov bp, si
    shl bp, 1
    mov bx, word ptr ds:employees[bp]
    mov word ptr es:[di+10], bx

    ; Unsigned DWORD / WORD: DX:AX / BX -> quotient AX.
    ; The data set guarantees a nonzero divisor and quotient <= 65535.
    div bx
    mov word ptr es:[di+13], ax

    inc si
    loop build_loop

    pop bp
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
build_table endp

end
