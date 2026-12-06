/*
 * RP2350 linker script — bare-metal, no SDK
 *
 * Memory regions (datasheet section 2.2):
 *   FLASH  XIP region at 0x10000000, 2MB on Pico 2
 *   SRAM   striped banks 0-7 at 0x20000000, 512KB
 *          banks 8-9 (non-striped) at 0x20080000, 8KB
 */
MEMORY {
    FLASH (rx)  : ORIGIN = 0x10000000, LENGTH = 2048K
    SRAM  (rwx) : ORIGIN = 0x20000000, LENGTH = 512K
}

ENTRY(_reset_handler)

SECTIONS {
    .text : {
        /*
         * Vector table MUST be first — boot ROM reads initial SP from
         * [0x10000000+0] and reset handler from [0x10000000+4] in hardware.
         */
        KEEP(*(.vectors))

        /*
         * IMAGE_DEF block must appear within the first 4KB of flash.
         * Placing it immediately after the vector table (at ~offset 0x40)
         * satisfies this. KEEP prevents --gc-sections from removing it since
         * nothing in the code references it — only the boot ROM reads it.
         */
        KEEP(*(.boot_block))

        *(.text .text.*)
        *(.rodata .rodata.*)

        . = ALIGN(4);
        _text_end = .;
    } > FLASH

    /*
     * .data: initialised globals and static variables.
     *
     * Two addresses matter:
     *   LMA (Load Memory Address) — where the data is stored in flash
     *   VMA (Virtual/Runtime Address) — where the CPU reads it at runtime
     *
     * "AT > FLASH" keeps the LMA consecutive with .text in flash.
     * The startup code copies bytes from LMA → VMA before main() runs.
     */
    .data : {
        _data_start = .;        /* VMA start (SRAM) */
        *(.data .data.*)
        . = ALIGN(4);
        _data_end = .;          /* VMA end (SRAM) */
    } > SRAM AT > FLASH

    _data_load = LOADADDR(.data);   /* LMA (flash) — source for startup copy */

    /*
     * .bss: uninitialised globals and zero-initialised statics.
     * No flash storage — startup code zeroes this region before main().
     */
    .bss : {
        _bss_start = .;
        *(.bss .bss.*)
        *(COMMON)
        . = ALIGN(4);
        _bss_end = .;
    } > SRAM

    /*
     * Stack grows downward from the top of SRAM.
     * Word 0 of the vector table is loaded into MSP by the hardware before
     * any code runs. _stack_top is a linker symbol — &_stack_top gives its
     * value (0x20080000), which becomes the initial MSP.
     */
    _stack_top = ORIGIN(SRAM) + LENGTH(SRAM);
}
