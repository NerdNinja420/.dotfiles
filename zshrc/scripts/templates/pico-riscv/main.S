/*
 *   a0-a7   arguments; a0 is also the return value        caller-saved
 *   ra      return address, written by every `call`       caller-saved
 *   t0-t6   scratch                                       caller-saved
 *   s0-s11  values that must survive a call               callee-saved
 *   sp      stack pointer, 16-byte aligned at every call
 */

#define BAUD_RATE 115200
#define DELAY     500

#include "macros.S"


.section .text
.globl  main

main:
    init    BAUD_RATE

.Lloop:
    print   msg
    delay   DELAY
    j       .Lloop


.section .rodata

msg:
    .asciz "hello from riscv assembly\r\n"
