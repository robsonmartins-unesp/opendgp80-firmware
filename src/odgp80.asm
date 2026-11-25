; ---------------------------------------------------------------------------
; OpenDGP-80
;
; Author: Robson Martins (2026)
;
; This project uses multiple open-source licenses:
; Hardware under CERN-OHL-P v2.0.
; Firmware under MIT.
; Documentation under CC BY 4.0.
; ---------------------------------------------------------------------------
; odgp80.asm

; OpenDGP-80 Monitor Program - bootstrap smoke test.
;
; Minimal verifiable routine:
;   1. Initialize the Stack Pointer.
;   2. Write a signature byte to SRAM.
;   3. Enter HALT.

        ORG     0x0000

START:
        LD      SP, 0x27B0      ; initialize stack pointer (monitor stack area)
        LD      A, 0xA5         ; signature byte
        LD      HL, 0x2000      ; SRAM destination address
        LD      (HL), A         ; write signature to SRAM
        HALT                    ; stop the CPU