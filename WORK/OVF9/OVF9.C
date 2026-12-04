/*
 * Turbo C / Borland C 16-bit DOS reference implementation.
 * It uses inline assembly and replaces interrupt vector 4.
 * Build inside a 16-bit DOS C environment, not modern 64-bit MSVC.
 */
#include <dos.h>
#include <stdio.h>

static void interrupt far (*old_int4)(void);
static volatile unsigned int overflow_count = 0;

static void bios_puts(const char far *text)
{
    while (*text != '\0')
    {
        _AL = (unsigned char)*text++;
        _AH = 0x0e;
        _BH = 0;
        _BL = 7;
        geninterrupt(0x10);
    }
}

static void interrupt far overflow_isr(void)
{
    ++overflow_count;
    bios_puts("\r\nINT 4 handler: signed overflow detected!\r\n");
}

int main(void)
{
    old_int4 = getvect(4);
    setvect(4, overflow_isr);

    asm {
        mov al, 7fh
        add al, 1
        into
    }

    setvect(4, old_int4);
    printf("Handler count = %u\n", overflow_count);
    return overflow_count == 1 ? 0 : 1;
}
