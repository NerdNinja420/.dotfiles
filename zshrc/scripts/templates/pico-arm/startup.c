#include <stdint.h>

/*
 * Linker symbols — use &sym to get the address, never dereference as a variable.
 * The linker assigns these symbols to specific memory locations defined in linker.ld.
 */
extern uint32_t _data_load;  /* LMA of .data in flash — copy source */
extern uint32_t _data_start; /* VMA start of .data in SRAM — copy dest */
extern uint32_t _data_end;   /* VMA end of .data in SRAM */
extern uint32_t _bss_start;  /* Start of .bss in SRAM */
extern uint32_t _bss_end;    /* End of .bss in SRAM */
extern uint32_t _stack_top;  /* Top of SRAM; loaded into MSP by hardware */

void _reset_handler(void);
int main(void);

/* Unhandled exceptions spin here. wfi keeps the debug interface alive so GDB can attach. */
static void _default_handler(void) {
    while (1) __asm__ volatile("wfi");
}

/* Define a function with the same name anywhere to override the default handler. */
void NMI_Handler(void) __attribute__((weak, alias("_default_handler")));
void HardFault_Handler(void) __attribute__((weak, alias("_default_handler")));
void MemManage_Handler(void) __attribute__((weak, alias("_default_handler")));
void BusFault_Handler(void) __attribute__((weak, alias("_default_handler")));
void UsageFault_Handler(void) __attribute__((weak, alias("_default_handler")));
void SecureFault_Handler(void) __attribute__((weak, alias("_default_handler")));
void SVC_Handler(void) __attribute__((weak, alias("_default_handler")));
void DebugMon_Handler(void) __attribute__((weak, alias("_default_handler")));
void PendSV_Handler(void) __attribute__((weak, alias("_default_handler")));
void SysTick_Handler(void) __attribute__((weak, alias("_default_handler")));

/*
 * RP2350 IMAGE_DEF boot block — the boot ROM scans the first 4KB of flash for this
 * marker sequence before handing control to user code. Without it the chip enters
 * BOOTSEL (USB mass storage) mode instead of running the binary.
 *
 * Minimum valid Arm IMAGE_DEF (datasheet §5.9.5.1, Table p.428):
 *
 *  Word  Value       Meaning
 *  0     0xffffded3  PICOBIN_BLOCK_MARKER_START
 *  1     0x10210142  IMAGE_TYPE: EXE, Secure world, Cortex-M, RP2350
 *  2     0x000001ff  BLOCK_ITEM_LAST, total size = 1 word
 *  3     0x00000000  LINK offset = 0 → self-referential single-block loop
 *  4     0xab123579  PICOBIN_BLOCK_MARKER_END
 */
__attribute__((section(".boot_block"), used)) static const uint32_t boot_block[5] = {
    0xffffded3u,
    0x10210142u,
    0x000001ffu,
    0x00000000u,
    0xab123579u,
};

/*
 * Cortex-M33 vector table. Word 0 is the initial MSP value (not a handler).
 * All handler pointers are Thumb addresses — bit 0 is set automatically by the compiler.
 *
 * RP2350 has 96 IRQs → minimum table alignment = 512 bytes. 0x10000000 % 512 == 0.
 * KEEP in the linker script prevents --gc-sections from discarding this table.
 */
typedef void (*handler_t)(void);

__attribute__((section(".vectors"), used)) static const handler_t vector_table[] = {
    (handler_t)(&_stack_top), /*  0: initial MSP */
    _reset_handler,           /*  1: Reset */
    NMI_Handler,              /*  2: NMI */
    HardFault_Handler,        /*  3: HardFault */
    MemManage_Handler,        /*  4: MemManage */
    BusFault_Handler,         /*  5: BusFault */
    UsageFault_Handler,       /*  6: UsageFault */
    SecureFault_Handler,      /*  7: SecureFault (M33 TrustZone) */
    0,
    0,
    0,                /*  8-10: reserved */
    SVC_Handler,      /* 11: SVCall */
    DebugMon_Handler, /* 12: DebugMonitor */
    0,                /* 13: reserved */
    PendSV_Handler,   /* 14: PendSV */
    SysTick_Handler,  /* 15: SysTick */
    /* IRQ handlers (index 16+) go here when interrupts are needed */
};

/*
 * First C code executed after the boot ROM jumps to us. Brings up the C runtime
 * before calling main():
 *
 *   1. VTOR   — redirect exceptions to our vector table.
 *   2. FPU    — enable CP10/CP11; -mfloat-abi=hard assumes VFP is live.
 *   3. .data  — copy initialised globals from flash (LMA) to SRAM (VMA).
 *   4. .bss   — zero uninitialised globals (C11 §6.7.9p10).
 *   5. clocks — XOSC → CLK_REF → CLK_PERI; boot ROM leaves CLK_PERI disabled,
 *               which prevents the UART peripheral from transmitting.
 */
void _reset_handler(void) {
    /* 1. VTOR at 0xE000ED08; must be 512-byte aligned — 0x10000000 qualifies. */
    *(volatile uint32_t *)0xE000ED08u = (uint32_t)vector_table;

    /* 2. CPACR_S at 0xE000ED88: bits [23:20] = CP10|CP11 full access. */
    *(volatile uint32_t *)0xE000ED88u |= (0xFu << 20u);
    __asm__ volatile("dsb sy" ::: "memory");
    __asm__ volatile("isb sy" ::: "memory");

    /* 3. Copy .data from flash LMA to SRAM VMA, word-by-word (linker guarantees alignment). */
    uint32_t *src = &_data_load;
    uint32_t *dst = &_data_start;
    while (dst < &_data_end) *dst++ = *src++;

    /* 4. Zero .bss. */
    dst = &_bss_start;
    while (dst < &_bss_end) *dst++ = 0u;

    /* 5. Minimal clock init (all addresses from RP2350 datasheet / SDK addressmap.h).
     *
     *   a) XOSC (0x40048000): FREQ_RANGE = 1-15 MHz (0xaa0), ENABLE = 0xfab. */
    *(volatile uint32_t *)0x40048000u = (0xfabu << 12u) | 0xaa0u;
    while (!(*(volatile uint32_t *)0x40048004u & 0x80000000u)); /* wait STABLE bit */

    /*   b) CLK_REF_CTRL (0x40010030): SRC = 2 (XOSC); poll SELECTED bit 2. */
    *(volatile uint32_t *)0x40010030u = 2u;
    while (!(*(volatile uint32_t *)0x40010038u & (1u << 2u)));

    /*   c) CLK_PERI_CTRL (0x40010048): ENABLE (bit 11) = 1, AUXSRC = 0 (clk_sys). */
    *(volatile uint32_t *)0x40010048u = 1u << 11u;

    main();
    while (1) __asm__ volatile("wfi"); /* trap if main() returns */
}
