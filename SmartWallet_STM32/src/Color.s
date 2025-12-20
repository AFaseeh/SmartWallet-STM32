;---------------------------------------------
; TCS34725 Color Sensor Driver (I2C1)
; Pins: PB6 (SCL), PB7 (SDA)
;---------------------------------------------

        AREA    TCS_CODE, CODE, READONLY
        EXPORT  TCS_Init
        EXPORT  TCS_Read_CRGB
        IMPORT  delay_3milli_second
        IMPORT  delay_100_milli_second
        IMPORT  delay_10_milli_second

        IMPORT  I2C_Start
        IMPORT  I2C_Stop
        IMPORT  I2C_SendAddr
        IMPORT  I2C_WriteByte
        IMPORT  I2C_Read
        IMPORT  I2C_ReadAck
        IMPORT  I2C_ReadNack

REG_ENABLE      EQU     0x00
REG_ATIME       EQU     0x01
REG_GAIN        EQU     0x0F
REG_STATUS      EQU     0x13
REG_CDATA_L     EQU     0x14
REG_CDATA_H     EQU     0x15
REG_RDATA_L     EQU     0x16
REG_RDATA_H     EQU     0x17
REG_GDATA_L     EQU     0x18
REG_GDATA_H     EQU     0x19
REG_BDATA_L     EQU     0x1A
REG_BDATA_H     EQU     0x1B
REG_PERS        EQU     0x0C


; TCS34725 Constants
;TCS_ADDR       EQU     0x29
TCS_ADDR_W      EQU     0x52    ; (0x29 << 1) | 0
TCS_ADDR_R      EQU     0x53    ; (0x29 << 1) | 1
CMD_BIT         EQU     0x80
TCS_CMD_AUTO    EQU     0xA0    ; Auto-Increment Protocol
TCS_CLEAR_INT   EQU     0x66    ; Clear Interrupt Command

;=============================================
; Read RGB Data
; Returns: R0 (Clear), R1 (Red), R2 (Green), R3 (Blue)
;=============================================
TCS_Read_CRGB
    PUSH    {R4-R8, LR}
    
    BL     TCS_Wait_Data_Ready

    ; Start I2C Communication
    BL      I2C_Start
    MOV     R0, #TCS_ADDR_W
    BL      I2C_SendAddr

    ; 1. Send Command to Read from CDATA_L (Clear Data Register Low byte) with Auto-Increment
    MOV     R0, #(TCS_CMD_AUTO :OR: REG_CDATA_L) 
    BL      I2C_WriteByte
    
    ; 2. Restart and Read 8 Bytes
    BL      I2C_Start
    MOV     R0, #TCS_ADDR_R
    BL      I2C_SendAddr
    
    ; We need to read 8 bytes. For simplicity in ASM,
    ; we will just read Clear (L/H) and Red (L/H) for now to save registers
    ; R0 = Clear Low, R1 = Clear High, R2 = Red Low, R3 = Red High
    
    ; R4 = Clear
    BL      I2C_ReadAck             ; Enable ACK for all but last byte
    MOV     R4, R0                  ; Store Clear L
    BL      I2C_Read
    MOV     R5, R0                  ; Store Clear H
    ORR     R4, R4, R5, LSL #8      ; Clear (R4) =  ClearL | (ClearH << 8)
    
    ; R5 = Red
    BL      I2C_Read
    MOV     R5, R0                  ; Store Red L
    BL      I2C_Read
    MOV     R6, R0                  ; Store Red H
    ORR     R5, R5, R6, LSL #8      ; Red (R5) =  ClearL | (ClearH << 8)


    ;  R6 = Green
    BL      I2C_Read
    MOV     R6, R0                  ; Store Green L
    BL      I2C_Read
    MOV     R7, R0                  ; Store Green H
    ORR     R6, R6, R7, LSL #8      ; Green (R6) =  ClearL | (ClearH << 8)

    ; R7 = Blue
    BL      I2C_Read
    MOV     R7, R0                  ; Store Blue L
    BL      I2C_ReadNack            ; NACK on last byte
    MOV     R8, R0                  ; Store Blue H
    ORR     R7, R7, R8, LSL #8      ; Blue (R7) =  ClearL | (ClearH << 8)
    ;   Stopped

    ; ---------------------------------------------------------
    ; 7. CLEAR INTERRUPT & SLEEP (PON=0)
    ; ---------------------------------------------------------
    ; Clear the interrupt flag we just waited for
    PUSH    {R0-R3}
    BL      I2C_Start
    MOV     R0, #TCS_ADDR_W
    BL      I2C_SendAddr
    MOV     R0, #0xE6           ; SF: Clear Interrupt
    BL      I2C_WriteByte
    BL      I2C_Stop

    ; POWER DOWN (PON=0)
    BL      I2C_Start
    MOV     R0, #TCS_ADDR_W
    BL      I2C_SendAddr
    MOV     R0, #(CMD_BIT :OR: REG_ENABLE)
    BL      I2C_WriteByte
    MOV     R0, #0x00           ; PON=0 (Sleep)
    BL      I2C_WriteByte
    BL      I2C_Stop
    POP     {R0-R3}

    ; Move Results to Return Registers
    MOV     R0, R4                  ; Return Clear in R0
    MOV     R1, R5                  ; Return Red in R1
    MOV     R2, R6                  ; Return Green in R2
    MOV     R3, R7                  ; Return Blue in R3
    
    POP     {R4-R8, PC}

tcs_write_register
    ; R1 = Register Address
    ; R2 = Command byte mask
    ; R3 = Data byte to write
    PUSH    {R0-R4, LR}
    ; Start I2C Communication
    BL I2C_Start

    ; Send Device Address
    MOV R0, #TCS_ADDR_W
    BL I2C_SendAddr

    ; Send Command Byte
    LDR R4, =CMD_BIT    ; R4 = CMD_BIT
    ORR R4, R4, R1      ; R4 = CMD_BIT | Register address
    ORR R4, R4, R2      ; R4 = CMD_BIT | Register address | command mask
    MOV R0, R4
    BL I2C_WriteByte

    ; Send Data Byte
    MOV R0, R3
    BL I2C_WriteByte

    ; Stop I2C Communication
    BL I2C_Stop
    POP {R0-R4, PC}

tcs_read_register
    ; R0 = Data byte to read
    ; R1 = Register Address
    ; R2 = Command byte mask
    PUSH    {R3, LR}

    ; Start I2C Communication
    BL I2C_Start

    ; Send Device Address (Write)
    MOV R0, #TCS_ADDR_W
    BL I2C_SendAddr

    ; Send Command Byte
    LDR R3, =CMD_BIT    ; R3 = CMD_BIT
    ORR R3, R3, R1      ; R3 = CMD_BIT | Register address
    ORR R3, R3, R2      ; R3 = CMD_BIT | Register address | command mask
    MOV R0, R3
    BL I2C_WriteByte

    ; Restart I2C Communication
    BL I2C_Start

    ; Send Device Address (Read)
    MOV R0, #TCS_ADDR_R
    BL I2C_SendAddr

    ; Read Data Byte (NACK)
    BL I2C_ReadNack
    ; Read NACK stops the I2C communication

    POP {R3, PC}

TCS_Wait_Data_Ready
    PUSH {LR}
    ; ---------------------------------------------------------
    ; 1. WAKE UP (PON=1, AEN=0)
    ; ---------------------------------------------------------
    BL      I2C_Start
    MOV     R0, #TCS_ADDR_W
    BL      I2C_SendAddr
    MOV     R0, #(CMD_BIT :OR: REG_ENABLE)
    BL      I2C_WriteByte
    MOV     R0, #0x01           ; PON=1 (Power ON)
    BL      I2C_WriteByte
    BL      I2C_Stop

    ; 2. Delay
    BL      delay_3milli_second  ; Wait 3ms for Power Up

    ; ---------------------------------------------------------
    ; 3. CLEAR OLD INTERRUPTS
    ;    Ensure clean slate before starting integration
    ; ---------------------------------------------------------
    BL      I2C_Start
    MOV     R0, #TCS_ADDR_W
    BL      I2C_SendAddr
    MOV     R0, #0xE6           ; SF: Clear Interrupt
    BL      I2C_WriteByte
    BL      I2C_Stop


    ; ---------------------------------------------------------
    ; 4. START INTEGRATION (PON=1, AEN=1, AIEN=1)
    ;    AIEN (Bit 4) = 1 (Enable Interrupts)
    ;    AEN  (Bit 1) = 1 (Enable ADC)
    ;    PON  (Bit 0) = 1 (Power On)
    ;    Value = 0x13
    ; ---------------------------------------------------------
    BL      I2C_Start
    MOV     R0, #TCS_ADDR_W
    BL      I2C_SendAddr
    MOV     R0, #(CMD_BIT :OR: REG_ENABLE)
    BL      I2C_WriteByte
    MOV     R0, #0x13           ; Start!
    BL      I2C_WriteByte
    BL      I2C_Stop


    ; ---------------------------------------------------------
    ; 5. WAIT FOR INTERRUPT (AINT Bit)
    ;    Wait for the 700ms cycle to finish
    ; ---------------------------------------------------------
Wait_Interrupt
    BL      delay_100_milli_second          ; Decrease load on the I2C bus
    BL      I2C_Start
    MOV     R0, #TCS_ADDR_W
    BL      I2C_SendAddr
    
    ; Read STATUS Register
    MOV     R0, #(CMD_BIT :OR: REG_STATUS)
    BL      I2C_WriteByte
    
    BL      I2C_Start       ; Restart
    MOV     R0, #TCS_ADDR_R
    BL      I2C_SendAddr
    BL      I2C_ReadNack    ; Read one byte
    ; Read NACK stops the I2C communication
    
    TST     R0, #(1 << 4)   ; Check Bit 4 (AINT)
    BEQ     Wait_Interrupt  ; If 0, keep waiting...

    POP {PC}

; -------------- TCS, I2C and GPIO Initialization Routines --------------
TCS_Init ; Configures I2C1 and Powers Up the Sensor, Sets Gain (4x) and Integration Time (24ms)
    PUSH    {R0-R2, LR}

    ; Send "Power ON" Command to Sensor
    BL      I2C_Start
    MOV     R0, #TCS_ADDR_W
    BL      I2C_SendAddr
    MOV     R0, #(CMD_BIT :OR: REG_ENABLE)
    BL      I2C_WriteByte
    MOV     R0, #0x01           ; Power ON
    BL      I2C_WriteByte

    ; Set Persistence to 0 (Interrupt every cycle)
    BL      I2C_Start
    MOV     R0, #TCS_ADDR_W
    BL      I2C_SendAddr
    MOV     R0, #(CMD_BIT :OR: REG_PERS)
    BL      I2C_WriteByte
    MOV     R0, #0x00           ; APERS = 0 (Every cycle)
    BL      I2C_WriteByte

    ; Set Gain
    BL     I2C_Start
    MOV     R0, #TCS_ADDR_W
    BL      I2C_SendAddr

    MOV     R0, #(CMD_BIT :OR: REG_GAIN)
    BL      I2C_WriteByte
    MOV     R0, #0x00           ; 4x Gain (00, 01, 10, 11 = 1x,4x,16x,60x)
    BL      I2C_WriteByte

    ; Set Integration Time
    BL     I2C_Start
    MOV     R0, #TCS_ADDR_W
    BL      I2C_SendAddr

    MOV     R0, #(CMD_BIT :OR: REG_ATIME)
    BL      I2C_WriteByte
    MOV     R0, #0xF6           ; F6: 24ms, D5: 101ms , C0: 154ms, 00: 700ms
    BL      I2C_WriteByte

    ; Stop I2C Communication
    BL      I2C_Stop

    POP     {R0-R2, PC}

    END