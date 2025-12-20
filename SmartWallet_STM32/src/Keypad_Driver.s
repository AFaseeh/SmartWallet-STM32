;---------------------------------------------------------
; 4x4 Keypad Driver (GPIO A0-A7)
; Rows: PA0-PA3 (Output)
; Cols: PA4-PA7 (Input with Pull-Up)
; Function:                 Blocking or not,        Num of scans,                   Returns
; Keypad_Scan:              Non Blocking,           scans 1 time,                   0-15: valid keys, 16: no key pressed
; Keypad_Scan_Wait_Release: Block for release,      scans 1 time,                   0-15: valid keys, 16: no key pressed
; KeyPad_Get_Key:           Block for valid key,    scans N times until valid key,  0-15: valid keys only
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

; PCF8574 Address: 0x20 -> Write: 0x40, Read: 0x41
PCF_ADDR_W      EQU     0x40
PCF_ADDR_R      EQU     0x41

; ========================================================
; Keypad_Init
; Configures PA0-3 as Outputs, PA4-7 as Inputs (Pull-Up)
; ========================================================
Keypad_Init
    PUSH    {R0-R2, LR}

    ; (I2C Hardware Init is done in main.s)
    BL      I2C_Start
    MOV     R0, #PCF_ADDR_W
    BL      I2C_SendAddr
    MOV     R0, #0xFF       ; Set all pins High
    BL      I2C_WriteByte
    BL      I2C_Stop

    POP     {R0-R2, PC}

; ========================================================
; Keypad_Scan
; Scans the matrix and returns the pressed key.
; Returns: R0 = 0–15 valid key
;          R0 = 16 no key pressed
; ========================================================
Keypad_Scan
    PUSH    {R1, R2, LR}

        ; --- SCAN ROW 0 (P0 Low) ---
    ; Write 0xFE (1111 1110) -> P0 Low, others High
    MOV     R0, #0xFE
    BL      PCF_Transaction     ; Write R0, Read back to R0
    ; Check Columns (P4-P7)
    TST     R0, #(1 << 4)       ; Check P4 (Col 0)
    BEQ     Row0_Col0
    TST     R0, #(1 << 5)
    BEQ     Row0_Col1
    TST     R0, #(1 << 6)
    BEQ     Row0_Col2
    TST     R0, #(1 << 7)
    BEQ     Row0_Col3

    ; --- SCAN ROW 1 (P1 Low) ---
    ; Write 0xFD (1111 1101) -> P1 Low
    MOV     R0, #0xFD
    BL      PCF_Transaction
    TST     R0, #(1 << 4)
    BEQ     Row1_Col0
    TST     R0, #(1 << 5)
    BEQ     Row1_Col1
    TST     R0, #(1 << 6)
    BEQ     Row1_Col2
    TST     R0, #(1 << 7)
    BEQ     Row1_Col3

    ; --- SCAN ROW 2 (P2 Low) ---
    ; Write 0xFB (1111 1011) -> P2 Low
    MOV     R0, #0xFB
    BL      PCF_Transaction
    TST     R0, #(1 << 4)
    BEQ     Row2_Col0
    TST     R0, #(1 << 5)
    BEQ     Row2_Col1
    TST     R0, #(1 << 6)
    BEQ     Row2_Col2
    TST     R0, #(1 << 7)
    BEQ     Row2_Col3

    ; --- SCAN ROW 3 (P3 Low) ---
    ; Write 0xF7 (1111 0111) -> P3 Low
    MOV     R0, #0xF7
    BL      PCF_Transaction
    TST     R0, #(1 << 4)
    BEQ     Row3_Col0
    TST     R0, #(1 << 5)
    BEQ     Row3_Col1
    TST     R0, #(1 << 6)
    BEQ     Row3_Col2
    TST     R0, #(1 << 7)
    BEQ     Row3_Col3
    ; No Key Pressed
    MOV     R0, #16      ; 0 index is used in '0' button
    POP     {R1, R2, PC}

; ========================================================
; Helper: Write Byte then Read Byte
; Input: R0 = Byte to Write
; Output: R0 = Byte Read
; ========================================================
PCF_Transaction
    PUSH    {LR}
    ; 1. Write the Row Pattern
    PUSH    {R0}            ; Save pattern
    BL      I2C_Start
    MOV     R0, #PCF_ADDR_W
    BL      I2C_SendAddr
    POP     {R0}            ; Restore pattern
    BL      I2C_WriteByte
    BL      I2C_Stop
    
    ; 2. Read the Columns (and Rows)
    BL      I2C_Start
    MOV     R0, #PCF_ADDR_R
    BL      I2C_SendAddr
    BL      I2C_ReadNack    ; Read 1 byte (NACK to end)
    ; Read NACK stops the I2C communication
    
    POP     {PC}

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
    CMP     R0, #16
    BEQ     End_Wait_Release

    MOV     R1, R0          ; Store key code
Wait_Release
    BL      Keypad_Scan
    CMP     R0, R1          ; Compare current key with stored
    BEQ     Wait_Release    ; If same, keep waiting

    MOV     R0, R1          ; Return the original key code

End_Wait_Release
    POP     {R1, PC}

; Timout timer can be introduced if needed
KeyPad_Get_Key
    PUSH    {R1, LR}
    ; Wait for key press
Wait_Key_Press
    BL      Keypad_Scan         ; R0 = Key Code (0-0xF), 16=No Key Pressed
    CMP     R0, #16             ; Check if no key pressed
    BEQ     Wait_Key_Press      ; If no key, keep waiting
    MOV     R1, R0              ; Store pressed key
    ; Wait for key release
Wait_Release_GetKey
    BL      Keypad_Scan
    CMP     R0, R1
    BEQ     Wait_Release_GetKey

    MOV     R0, R1              ; return key
    POP     {R1, PC}

    END