/*
 * Assembler macros for main.S.
 *
 * .macro definitions live in the assembler, not in the object file, so this is
 * #included rather than linked - each .S is assembled on its own and knows
 * nothing about the others' macros.
 */

.macro main_prologue
    addi    sp, sp, -16
    sw      ra, 12(sp)
    sw      s0, 8(sp)
.endm

.macro main_epilogue
    li      a0, 0
    lw      ra, 12(sp)
    lw      s0, 8(sp)
    addi    sp, sp, 16
    ret
.endm

.macro init baud
    li      a0, \baud
    call    uart_init
.endm

/* \@ is the expansion count, so a second `print` gets its own labels */
.macro print str
    la      s0, \str        /* s0 and not t0: it has to survive the call */
.Lchar\@:
    lbu     a0, 0(s0)
    beqz    a0, .Ldone\@
    call    uart_putchar
    addi    s0, s0, 1
    j       .Lchar\@
.Ldone\@:
.endm

.macro delay ms
    li      a0, \ms
    call    delay_ms
.endm
