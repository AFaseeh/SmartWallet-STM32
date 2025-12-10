;---------------------------------------------------------
; 4x4 Keypad Driver (GPIO A0-A7)
; Rows: PA0-PA3 (Output)
; Cols: PA4-PA7 (Input with Pull-Up)
;---------------------------------------------------------
        AREA    KEYPAD_CODE, CODE, READONLY
        EXPORT  Keypad_Init
        EXPORT  Keypad_Scan
        EXPORT  Keypad_Scan_Wait_Release
        EXPORT  KeyPad_Get_Key

        ; Import I2C helpers from your existing driver
        IMPORT  I2C_Start
        IMPORT  I2C_Stop
        IMPORT  I2C_SendAddr
        IMPORT  I2C_WriteByte
        IMPORT  I2C_ReadNack  ; We only read 1 byte, so NACK it.

; Constants
GPIOA_BASE      EQU     0x40020000
RCC_BASE        EQU     0x40023800
RCC_AHB1ENR     EQU     RCC_BASE + 0x30

GPIOA_MODER     EQU     GPIOA_BASE + 0x00
GPIOA_PUPDR     EQU     GPIOA_BASE + 0x0C
GPIOA_IDR       EQU     GPIOA_BASE + 0x10   ; Input Data Register
GPIOA_ODR       EQU     GPIOA_BASE + 0x14   ; Output Data Register
GPIOA_BSRR      EQU     GPIOA_BASE + 0x18   ; Bit Set/Reset Register

; ========================================================
; Keypad_Init
; Configures PA0-3 as Outputs, PA4-7 as Inputs (Pull-Up)
; ========================================================
Keypad_Init
    PUSH    {R0-R2, LR}

    ; 1. Enable GPIOA Clock
    LDR     R0, =RCC_AHB1ENR
    LDR     R1, [R0]
    ORR     R1, R1, #0x01       ; Bit 0 = GPIOA
    STR     R1, [R0]

    ; 2. Configure MODER (00=Input, 01=Output)
    ; PA0-3 Output (01), PA4-7 Input (00)
    ; Pattern: 0000 0000 0101 0101 = 0x0055
    LDR     R0, =GPIOA_MODER
    LDR     R1, [R0]
    LDR     R2, =0xFFFF         ; Clear low 16 bits (Pins 0-7)
    BIC     R1, R1, R2
    ORR     R1, R1, #0x0055     ; Set PA0-3 to Output
    STR     R1, [R0]

    ; 3. Configure PUPDR (00=None, 01=PullUp, 10=PullDown)
    ; PA4-7 Need Pull-Up (01) because we scan with Ground (0)
    ; Pattern: 0101 0101 0000 0000 = 0x5500
    LDR     R0, =GPIOA_PUPDR
    LDR     R1, [R0]
    LDR     R2, =0xFFFF         ; Clear low 16 bits
    BIC     R1, R1, R2
    ORR     R1, R1, #0x5500     ; Set PA4-7 to Pull-Up
    STR     R1, [R0]

    POP     {R0-R2, PC}

; ========================================================
; Keypad_Scan
; Scans the matrix and returns the pressed key.
; Returns: R0 = ASCII Character (e.g., '1', 'A', '#')
;          R0 = 0 if no key pressed
; ========================================================
Keypad_Scan
    PUSH    {R1, R2, LR}

    ; --- SCAN ROW 0 (PA0 Low, others High) ---
    ; BSRR: High half resets (0), Low half sets (1)
    ; Reset PA0 (Bit 16), Set PA1-3 (Bits 1,2,3) -> 0x0001000E
    LDR     R1, =GPIOA_BSRR
    LDR     R2, =0x0001000E
    STR     R2, [R1]
    
    ; Small Delay for signal stabilization
    MOV     R2, #100
    BL      Keypad_Delay
    
    ; Read Cols (PA4-7)
    LDR     R1, =GPIOA_IDR
    LDR     R2, [R1]            ; Read IDR
    
    ; Check Cols (Active Low)
    TST     R2, #(1 << 4)       ; Check PA4 (Col 0)
    BEQ     Row0_Col0           ; If 0, pressed
    TST     R2, #(1 << 5)       ; Check PA5 (Col 1)
    BEQ     Row0_Col1
    TST     R2, #(1 << 6)       ; Check PA6 (Col 2)
    BEQ     Row0_Col2
    TST     R2, #(1 << 7)       ; Check PA7 (Col 3)
    BEQ     Row0_Col3

    ; --- SCAN ROW 1 (PA1 Low, others High) ---
    ; Reset PA1 (Bit 17), Set PA0,2,3 -> 0x0002000D
    LDR     R1, =GPIOA_BSRR
    LDR     R2, =0x0002000D
    STR     R2, [R1]
    MOV     R2, #100
    BL      Keypad_Delay
    LDR     R1, =GPIOA_IDR
    LDR     R2, [R1]
    
    TST     R2, #(1 << 4)
    BEQ     Row1_Col0
    TST     R2, #(1 << 5)
    BEQ     Row1_Col1
    TST     R2, #(1 << 6)
    BEQ     Row1_Col2
    TST     R2, #(1 << 7)
    BEQ     Row1_Col3

    ; --- SCAN ROW 2 (PA2 Low, others High) ---
    ; Reset PA2 (Bit 18), Set PA0,1,3 -> 0x0004000B
    LDR     R1, =GPIOA_BSRR
    LDR     R2, =0x0004000B
    STR     R2, [R1]
    MOV     R2, #100
    BL      Keypad_Delay
    LDR     R1, =GPIOA_IDR
    LDR     R2, [R1]
    
    TST     R2, #(1 << 4)
    BEQ     Row2_Col0
    TST     R2, #(1 << 5)
    BEQ     Row2_Col1
    TST     R2, #(1 << 6)
    BEQ     Row2_Col2
    TST     R2, #(1 << 7)
    BEQ     Row2_Col3

    ; --- SCAN ROW 3 (PA3 Low, others High) ---
    ; Reset PA3 (Bit 19), Set PA0,1,2 -> 0x00080007
    LDR     R1, =GPIOA_BSRR
    LDR     R2, =0x00080007
    STR     R2, [R1]
    MOV     R2, #100
    BL      Keypad_Delay
    LDR     R1, =GPIOA_IDR
    LDR     R2, [R1]
    
    TST     R2, #(1 << 4)
    BEQ     Row3_Col0
    TST     R2, #(1 << 5)
    BEQ     Row3_Col1
    TST     R2, #(1 << 6)
    BEQ     Row3_Col2
    TST     R2, #(1 << 7)
    BEQ     Row3_Col3

    ; No Key Pressed
    MOV     R0, #16      ; 0 is already a key (for '0')
    POP     {R1, R2, PC}

; --- Key Mappings (0x0 - 0xF) ---
; Row 0: 1 2 3 A
Row0_Col0   MOV R0, #1
            B Return_Key
Row0_Col1   MOV R0, #2
            B Return_Key
Row0_Col2   MOV R0, #3
            B Return_Key
Row0_Col3   MOV R0, #10      ; 'A' is 10 in decimal
            B Return_Key

; Row 1: 4 5 6 B
Row1_Col0   MOV R0, #4
            B Return_Key
Row1_Col1   MOV R0, #5
            B Return_Key
Row1_Col2   MOV R0, #6
            B Return_Key
Row1_Col3   MOV R0, #11      ; 'B' is 11 in decimal
            B Return_Key

; Row 2: 7 8 9 C
Row2_Col0   MOV R0, #7
            B Return_Key
Row2_Col1   MOV R0, #8
            B Return_Key
Row2_Col2   MOV R0, #9
            B Return_Key
Row2_Col3   MOV R0, #12      ; 'C' is 12 in decimal
            B Return_Key

; Row 3: * 0 # D
Row3_Col0   MOV R0, #15      ; '*' Treated as 15 in decimal (F)
            B Return_Key
Row3_Col1   MOV R0, #0
            B Return_Key
Row3_Col2   MOV R0, #14      ; '#' Treated as 14 in decimal (E)
            B Return_Key
Row3_Col3   MOV R0, #13      ; 'D' is 13 in decimal
            B Return_Key

Return_Key
    POP     {R1, R2, PC}

Keypad_Delay
    SUBS    R2, R2, #1
    BNE     Keypad_Delay
    BX      LR


Keypad_Scan_Wait_Release
    PUSH    {R1, LR}
    BL      Keypad_Scan
    MOV     R1, R0          ; Store key code
Wait_Release
    BL      Keypad_Scan
    CMP     R0, R1          ; Compare current key with stored
    BEQ     Wait_Release    ; If same, keep waiting

    MOV     R0, R1          ; Return the original key code
    POP     {R1, PC}


KeyPad_Get_Key
    PUSH    {R1, LR}
    ; Wait for key press
Wait_Key_Press
    BL      Keypad_Scan         ; R0 = Key Code (0-0xF), 16=No Key Pressed
    CMP     R0, #16             ; Check if no key pressed
    BEQ     Wait_Key_Press      ; If no key, keep waiting
    MOV     R1, R0              ; Store pressed key
    ; Wait for key release
    B Wait_Release
    POP     {R1, PC}

    END