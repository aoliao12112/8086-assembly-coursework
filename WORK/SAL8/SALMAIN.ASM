;====================================================================
; Homework 8 - Salary calculation, main/data module
; Build all three modules, then link SALMAIN+SALCALC+SALPRINT.
;====================================================================
.model small
.stack 200h

.data
    public years, incomes, employees

    ; 21 four-character years: 1975 through 1995.
    years db '1975','1976','1977','1978','1979','1980','1981'
          db '1982','1983','1984','1985','1986','1987','1988'
          db '1989','1990','1991','1992','1993','1994','1995'

    ; Total annual income in thousands of US dollars (DWORD).
    incomes dd 16,22,382,1356,2390,8000,16000
            dd 24486,50065,97479,140417,197514,345980
            dd 590827,803530,1183000,1843000,2759000
            dd 3753000,4649000,5937000

    ; Employee count (WORD).
    employees dw 3,7,9,13,28,38,130,220,476,778,1001
              dw 1442,2258,2793,4037,5635,8226,11542
              dw 14430,15257,17800

; Each record is 16 bytes:
; year[0..3], blank[4], income DWORD[5..8], blank[9],
; employee WORD[10..11], blank[12], average WORD[13..14], blank[15].
TABLESEG segment para public 'DATA'
    public table_data
    table_data db 21 dup('year summ ne ?? ')
TABLESEG ends

.code
    extrn build_table:near
    extrn print_table:near

start:
    mov ax, @data
    mov ds, ax
    mov ax, TABLESEG
    mov es, ax

    call build_table
    call print_table

    mov ax, 4c00h
    int 21h

end start
