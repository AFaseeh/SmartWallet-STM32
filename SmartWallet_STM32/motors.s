;------------------------------------------------------------------------------
; Multi-Motor Driver (3 Independent Motors)
; Target: STM32F411
; 
; MOTOR 1: PB12          (One Direction Only)
; MOTOR 2: PB13, PB14    (Forward/Reverse)
; MOTOR 3: PB15, PB10    (Forward/Reverse)
;------------------------------------------------------------------------------

        AREA    MOTOR_CODE, CODE, READONLY
        EXPORT  Motor_Init
        EXPORT  Motor1_Run
        EXPORT  Motor2_Run
        EXPORT  Motor3_Run

; --- Register Addresses ---
RCC_BASE        EQU     0x40023800
RCC_AHB1ENR     EQU     RCC_BASE + 0x30
GPIOB_BASE      EQU     0x40020400
GPIOB_MODER     EQU     GPIOB_BASE + 0x00
GPIOB_BSRR      EQU     GPIOB_BASE + 0x18

; --- Pin Definitions (BSRR Masks) ---
; Low 16 bits (0-15) = SET (High)
; High 16 bits (16-31) = RESET (Low)

; Motor 1 Pin
PB12_SET        EQU     (1 << 12)
PB12_RST        EQU     (1 << (12 + 16))

; Motor 2 Pins
PB13_SET        EQU     (1 << 13)
PB13_RST        EQU     (1 << (13 + 16))
PB14_SET        EQU     (1 << 14)
PB14_RST        EQU     (1 << (14 + 16))

; Motor 3 Pins (Note: PB10 is used here)
PB10_SET        EQU     (1 << 10)
PB10_RST        EQU     (1 << (10 + 16))
PB15_SET        EQU     (1 << 15)
PB15_RST        EQU     (1 << (15 + 16))


;==============================================================================
; Function: Motor_Init
; Description: Enables GPIOB and sets PB10, PB12, PB13, PB14, PB15 to OUTPUT
;==============================================================================
Motor_Init
        PUSH    {R0, R1, LR}

        ; 1. Enable GPIOB Clock
        LDR     R0, =RCC_AHB1ENR
        LDR     R1, [R0]
        ORR     R1, R1, #0x00000002     ; Set Bit 1 (GPIOBEN)
        STR     R1, [R0]

        ; 2. Configure Pins as Output (Mode 01)
        ; We need to configure: PB10, PB12, PB13, PB14, PB15
        ; MODER Map:
        ; PB10: Bits [21:20]
        ; PB12: Bits [25:24]
        ; PB13: Bits [27:26]
        ; PB14: Bits [29:28]
        ; PB15: Bits [31:30]
        
        LDR     R0, =GPIOB_MODER
        LDR     R1, [R0]
        
        ; A. CLEAR the mode bits for all 5 pins first
        ; Mask: Bits 20-21 AND 24-31
        ; Hex: 0xFF300000 (Clears PB12,13,14,15 and PB10)
        LDR     R2, =0xFF300000
        BIC     R1, R1, R2      
        
        ; B. SET the mode bits to '01' (Output)
        ; PB15(01 at 30) | PB14(01 at 28) | PB13(01 at 26) | PB12(01 at 24) | PB10(01 at 20)
        ; Binary: 0101 0101 0001 0000 ...
        ; Hex:    0x55100000
        LDR     R2, =0x55100000
        ORR     R1, R1, R2
        
        STR     R1, [R0]

        POP     {R0, R1, PC}


;==============================================================================
; Function: Motor1_Run (One Direction Only)
; Pin: PB12
; Logic: R0=1 -> PB12 HIGH.  R0=0 -> PB12 LOW.
;==============================================================================
Motor1_Run
        PUSH    {R1, R2, LR}
        LDR     R2, =GPIOB_BSRR
        
        CMP     R0, #1
        BEQ     M1_On

M1_Off  ; Default to Off
        LDR     R1, =PB12_RST
        STR     R1, [R2]
        POP     {R1, R2, PC}

M1_On
        LDR     R1, =PB12_SET
        STR     R1, [R2]
        POP     {R1, R2, PC}


;==============================================================================
; Function: Motor2_Run (Bidirectional)
; Pins: PB13, PB14
; Logic: R0=1 (Fwd), R0=2 (Rev), R0=0 (Stop)
;==============================================================================
Motor2_Run
        PUSH    {R1, R2, LR}
        LDR     R2, =GPIOB_BSRR
        
        ; Prepare Reset Mask (Stop both pins first)
        LDR     R1, =(PB13_RST :OR: PB14_RST)
        
        CMP     R0, #1
        BEQ     M2_Fwd
        CMP     R0, #2
        BEQ     M2_Rev
        
        ; If 0, just Apply the Reset Mask (Stop)
        B       M2_Apply

M2_Fwd  ; PB13 High, PB14 Low
        ORR     R1, R1, #PB13_SET
        B       M2_Apply

M2_Rev  ; PB13 Low, PB14 High
        ORR     R1, R1, #PB14_SET
        B       M2_Apply

M2_Apply
        STR     R1, [R2]
        POP     {R1, R2, PC}


;==============================================================================
; Function: Motor3_Run (Bidirectional)
; Pins: PB15, PB10
; Logic: R0=1 (Fwd), R0=2 (Rev), R0=0 (Stop)
;==============================================================================
Motor3_Run
        PUSH    {R1, R2, LR}
        LDR     R2, =GPIOB_BSRR
        
        ; Prepare Reset Mask (Stop both pins first)
        LDR     R1, =(PB15_RST :OR: PB10_RST)
        
        CMP     R0, #1
        BEQ     M3_Fwd
        CMP     R0, #2
        BEQ     M3_Rev
        
        B       M3_Apply

M3_Fwd  ; PB15 High, PB10 Low
        ORR     R1, R1, #PB15_SET
        B       M3_Apply

M3_Rev  ; PB15 Low, PB10 High
        ORR     R1, R1, #PB10_SET
        B       M3_Apply

M3_Apply
        STR     R1, [R2]
        POP     {R1, R2, PC}

        END