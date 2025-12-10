;------------------------------------------------------------------------------
; FILE: Motor_Logic.s
; DESCRIPTION: Low-level driver for 3 Motors
; M1: PB12 (Dir), PC13 (Enable)  <-- NEW
; M2: PB13 (Dir), PB14 (Enable)
; M3: PB15 (Dir), PB10 (Enable)
; INPUT REGISTER: R10
;------------------------------------------------------------------------------

        AREA    MOTOR_CODE, CODE, READONLY
        EXPORT  Motor_Init
        EXPORT  Set_Motor1
        EXPORT  Set_Motor2
        EXPORT  Set_Motor3

; --- Register Addresses ---
RCC_BASE        EQU     0x40023800
RCC_AHB1ENR     EQU     RCC_BASE + 0x30

GPIOB_BASE      EQU     0x40020400
GPIOB_MODER     EQU     GPIOB_BASE + 0x00
GPIOB_BSRR      EQU     GPIOB_BASE + 0x18

GPIOC_BASE      EQU     0x40020800      ; Port C Base
GPIOC_MODER     EQU     GPIOC_BASE + 0x00
GPIOC_BSRR      EQU     GPIOC_BASE + 0x18

; --- Pin Mapping ---
; Motor 1 (Belt)
M1_DIR_SET      EQU     (1 << 12)       ; PB12 (Direction)
M1_DIR_RST      EQU     (1 << 28)
M1_EN_SET       EQU     (1 << 13)       ; PC13 (Enable)
M1_EN_RST       EQU     (1 << 29)

; Motor 2 (Sorter)
M2_DIR_SET      EQU     (1 << 13)       ; PB13
M2_DIR_RST      EQU     (1 << 29)
M2_EN_SET       EQU     (1 << 14)       ; PB14
M2_EN_RST       EQU     (1 << 30)

; Motor 3 (Aux)
M3_DIR_SET      EQU     (1 << 15)       ; PB15
M3_DIR_RST      EQU     (1 << 31)
M3_EN_SET       EQU     (1 << 10)       ; PB10
M3_EN_RST       EQU     (1 << 26)

;==============================================================================
; Function: Motor_Init
; Description: Init GPIOB (PB10,12,13,14,15) and GPIOC (PC13)
;==============================================================================
Motor_Init
        PUSH    {R0, R1, R2, LR}

        ; 1. Enable GPIOB and GPIOC Clocks
        ; RCC_AHB1ENR: Bit 1 (GPIOB), Bit 2 (GPIOC) -> Value 0x6 (Binary 110)
        LDR     R0, =RCC_AHB1ENR
        LDR     R1, [R0]
        ORR     R1, R1, #0x06       ; Enable Port B and Port C
        STR     R1, [R0]

        ; 2. Configure GPIOB Pins (PB10, PB12-15) to Output
        LDR     R0, =GPIOB_MODER
        LDR     R1, [R0]
        LDR     R2, =0xFF300000     ; Clear mask for PB12-15 and PB10
        BIC     R1, R1, R2      
        LDR     R2, =0x55100000     ; Set Output (01)
        ORR     R1, R1, R2
        STR     R1, [R0]

        ; 3. Configure GPIOC Pin (PC13) to Output
        LDR     R0, =GPIOC_MODER
        LDR     R1, [R0]
        ; PC13 is bits [27:26]. Clear them (11<<26), Set '01' (1<<26)
        BIC     R1, R1, #(3 << 26)  ; Clear
        ORR     R1, R1, #(1 << 26)  ; Set Output
        STR     R1, [R0]

        POP     {R0, R1, R2, PC}

;==============================================================================
; Set_Motor1 (Direction + Enable PC13)
; Input R10: 0=STOP, 1=FWD, 2=REV
;==============================================================================
Set_Motor1
        PUSH    {R1, R2, LR}        ; Save R1, R2 to be safe
        
        ; Setup BSRR pointers
        LDR     R1, =GPIOB_BSRR     ; For Direction (PB12)
        LDR     R2, =GPIOC_BSRR     ; For Enable (PC13)

        CMP     R10, #0
        BEQ     M1_Stop
        CMP     R10, #1
        BEQ     M1_Fwd
        CMP     R10, #2
        BEQ     M1_Rev
        B       M1_Exit

M1_Stop ; Enable LOW (PC13)
        LDR     R3, =M1_EN_RST      ; PC13 Reset
        STR     R3, [R2]            ; Write to GPIOC
        B       M1_Exit

M1_Fwd  ; Dir HIGH (PB12) + Enable HIGH (PC13)
        LDR     R3, =M1_DIR_SET     ; PB12 Set
        STR     R3, [R1]            ; Write to GPIOB
        
        LDR     R3, =M1_EN_SET      ; PC13 Set
        STR     R3, [R2]            ; Write to GPIOC
        B       M1_Exit

M1_Rev  ; Dir LOW (PB12) + Enable HIGH (PC13)
        LDR     R3, =M1_DIR_RST     ; PB12 Reset
        STR     R3, [R1]            ; Write to GPIOB
        
        LDR     R3, =M1_EN_SET      ; PC13 Set
        STR     R3, [R2]            ; Write to GPIOC
        B       M1_Exit

M1_Exit
        POP     {R1, R2, PC}


;==============================================================================
; Set_Motor2 (Direction + Enable)
; Input R10: 0=STOP, 1=FWD, 2=REV
;==============================================================================
Set_Motor2
        LDR     R2, =GPIOB_BSRR
        CMP     R10, #0
        BEQ     M2_Stop
        CMP     R10, #1
        BEQ     M2_Fwd
        CMP     R10, #2
        BEQ     M2_Rev
        BX      LR

M2_Stop LDR     R1, =M2_EN_RST
        STR     R1, [R2]
        BX      LR

M2_Fwd  LDR     R1, =(M2_DIR_SET :OR: M2_EN_SET)
        STR     R1, [R2]
        BX      LR

M2_Rev  LDR     R1, =(M2_DIR_RST :OR: M2_EN_SET)
        STR     R1, [R2]
        BX      LR

;==============================================================================
; Set_Motor3 (Direction + Enable)
; Input R10: 0=STOP, 1=FWD, 2=REV
;==============================================================================
Set_Motor3
        LDR     R2, =GPIOB_BSRR
        CMP     R10, #0
        BEQ     M3_Stop
        CMP     R10, #1
        BEQ     M3_Fwd
        CMP     R10, #2
        BEQ     M3_Rev
        BX      LR

M3_Stop LDR     R1, =M3_EN_RST
        STR     R1, [R2]
        BX      LR

M3_Fwd  LDR     R1, =(M3_DIR_SET :OR: M3_EN_SET)
        STR     R1, [R2]
        BX      LR

M3_Rev  LDR     R1, =(M3_DIR_RST :OR: M3_EN_SET)
        STR     R1, [R2]
        BX      LR
        
        END