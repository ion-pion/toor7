/* user22.ld - programele de inel 3 pentru metal22 se leaga la 512 GB */
ENTRY(_start)
SECTIONS {
  . = 0x8000000000;
  .text : { *(.text.intrare) *(.text*) }
  .rodata : ALIGN(4096) { *(.rodata*) }
  .data : ALIGN(4096) { *(.data*) }
  .bss : { *(.bss*) *(COMMON) }
  .semn 0x8001000000 : { *(.semn22) }   /* o adresa fixa, aceeasi in toate programele (pentru proba) */
  /DISCARD/ : { *(.comment) *(.eh_frame*) }
}
