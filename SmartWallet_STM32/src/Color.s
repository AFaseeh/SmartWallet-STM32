;---------------------------------------------
; TCS34725 Color Sensor Driver (I2C1)
; Pins: PB6 (SCL), PB7 (SDA)
;---------------------------------------------

        AREA    TCS_CODE, CODE, READONLY
        EXPORT  TCS_Init
        EXPORT  TCS_Read_CRGB
        IMPORT  delay_3milli_second
        IMPORT  delay_100_milli_second
        
; Base Addresses
RCC_BASE		EQU 	0x40023800
RCC_AHB1ENR     EQU     RCC_BASE + 0x30
RCC_APB1ENR     EQU     RCC_BASE + 0x40

GPIOB_BASE		EQU		0x40020400
GPIOB_MODER     EQU     GPIOB_BASE + 0x00
GPIOB_OTYPER    EQU     GPIOB_BASE + 0x04
GPIOB_OSPEEDR   EQU     GPIOB_BASE + 0x08 
GPIOB_PUPDR     EQU     GPIOB_BASE + 0x0C 
GPIOB_AFRL      EQU     GPIOB_BASE + 0x20 

I2C1_BASE       EQU     0x40005400
I2C_CR1         EQU     I2C1_BASE + 0x00    ; PE, Start/Stop, Enable ACK
I2C_CR2         EQU     I2C1_BASE + 0x04    ; Configurations
;I2C1_OAR1      EQU     I2C1_BASE + 0x08    ; Own address register
I2C_DR          EQU     I2C1_BASE + 0x10    ; Data register (read/write)
I2C_SR1         EQU     I2C1_BASE + 0x14    ; Status register (SB, ADDR, RXNE: receive not empty, TXE: transmit empty)
                                            ; SB: cleared by reading SR1 then writing DR
I2C_SR2         EQU     I2C1_BASE + 0x18    ; Bus status (BUSY, MSL: master?, TRA: transmitting?)
I2C_CCR         EQU     I2C1_BASE + 0x1C    ; Clock control: 100kHz
I2C_TRISE       EQU     I2C1_BASE + 0x20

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
    BL      I2C_Stop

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

    ; Stop I2C Communication
    BL I2C_Stop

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
    BL      I2C_Stop
    
    TST     R0, #(1 << 4)   ; Check Bit 4 (AINT)
    BEQ     Wait_Interrupt  ; If 0, keep waiting...

    POP {PC}

; -------------- TCS, I2C and GPIO Initialization Routines --------------
TCS_Init ; Configures I2C1 and Powers Up the Sensor, Sets Gain (4x) and Integration Time (24ms)
    PUSH    {R0-R2, LR}
    BL GPIO_I2C_Init
    BL I2C_Init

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
    MOV     R0, #0x00           ; F6: 24ms, D5: 101ms , C0: 154ms, 00: 700ms
    BL      I2C_WriteByte

    ; Stop I2C Communication
    BL      I2C_Stop

    POP     {R0-R2, PC}

GPIO_I2C_Init ; Configures I2C1 Pins (PB6, PB7)
    ; 1. Enable Clock (GPIOB)
    LDR     R0, =RCC_AHB1ENR
    LDR     R1, [R0]
    ORR     R1, R1, #(1 << 1)   ; GPIOB
    STR     R1, [R0]

    ; 2. Configure PB6, PB7 (AF4, Open Drain, PullUp)
    ; MODER: alternate function mode (10)
    LDR     R0, =GPIOB_MODER
    LDR     R1, [R0]
    BIC     R1, R1, #(0xF << 12)    ; clear bits 12-15 for pb6 and pb7
    ORR     R1, R1, #(0xA << 12)    ; write 1010 (10 for each pin)
    STR     R1, [R0]
    
    ; OTYPER: Open Drain (1)
    LDR     R0, =GPIOB_OTYPER
    LDR     R1, [R0]
    ORR     R1, R1, #(3 << 6)   ; Bits 6, 7
    STR     R1, [R0]
    
    ; PUPDYR: Pull-Up (01)
    LDR     R0, =GPIOB_PUPDR
    LDR     R1, [R0]
    BIC     R1, R1, #(0xF << 12)       ; Clear bits 12-15
    ORR     R1, R1, #(0x5 << 12)       ; Pull-Up (01) for both pins
    STR     R1, [R0]  

    ; OSPEEDR: High Speed (10)
    LDR     R0, =GPIOB_OSPEEDR
    LDR     R1, [R0]
    BIC     R1, R1, #(0xF << 12)       ; Clear bits 12-15
    ORR     R1, R1, #(0xA << 12)       ; High Speed (10) for both pins
    STR     R1, [R0]

    ; AFRL: AF4 (0100) for Pin 6 and 7
    LDR     R0, =GPIOB_AFRL
    LDR     R1, [R0]
    BIC     R1, R1, #(0xFF << 24)
    ORR     R1, R1, #(0x44 << 24)
    STR     R1, [R0]

    BX      LR

I2C_Init
    ; Enable Clock (I2C1)
    LDR     R0, =RCC_APB1ENR
    LDR     R1, [R0]
    ORR     R1, R1, #(1 << 21)  ; I2C1
    STR     R1, [R0]

    ; Configure I2C1 (Standard 100kHz)
    LDR     R0, =I2C_CR1
    MOV     R1, #0x8000         ; Software Reset (1 in bit 15: 1000 0000 0000 0000)
    STR     R1, [R0]
    MOV     R1, #0              ; Clear Reset & disable peripheral for configuration
    STR     R1, [R0]
    
    LDR     R0, =I2C_CR2
    MOV     R1, #42             ; 42 MHz CPU Clock (APB1 clock = 42 MHz)
    STR     R1, [R0]
    
    LDR     R0, =I2C_CCR        ; CCR = APB1 Clock / (2 * I2C Speed)
    MOV     R1, #210          ; CCR for 100kHz standard mode (42MHz / (2 * 100kHz) = 210)
    STR     R1, [R0]
    
    LDR     R0, =I2C_TRISE      ; TRISE = (APB1 Clock / Clock period) + 1 = 42/1 + 1 = 43
    MOV     R1, #43             ; Max rise time
    STR     R1, [R0]
    
    LDR     R0, =I2C_CR1
    MOV     R1, #1              ; Enable Peripheral (PE)
    STR     R1, [R0]

    LDR     R0, =I2C_CR1
    LDR     R1, [R0]
    ORR     R1, R1, #(1 << 10)  ; Enable ACK
    STR     R1, [R0]

    BX      LR

; ------------------ Low Level I2C Helpers ------------------

;===== I2C Start =====
I2C_Start
    PUSH    {R0, R1}
    LDR     R0, =I2C_CR1
    LDR     R1, [R0]
    ORR     R1, R1, #(1 << 8)   ; START bit
    STR     R1, [R0]
Wait_SB
    LDR     R0, =I2C_SR1        ; Read Status Register 
    LDR     R1, [R0]
    TST     R1, #1              ; Check SB bit
    BEQ     Wait_SB
    POP     {R0, R1}
    BX      LR

;===== I2C Send Address =====
I2C_SendAddr        ; R0 = Address
    PUSH    {R1, R2}
    LDR     R2, =I2C_DR
    STR     R0, [R2]            ; Send Address
Wait_ADDR
    LDR     R2, =I2C_SR1
    LDR     R1, [R2]
    TST     R1, #2              ; Check ADDR bit
    BEQ     Wait_ADDR
    ; Clear ADDR by reading SR1 then SR2
    LDR     R2, =I2C_SR2
    LDR     R1, [R2]
    POP     {R1, R2}
    BX      LR


;===== I2C Write Byte =====
I2C_WriteByte      ; R0 = byte to send
    PUSH    {R1, R2}
    LDR     R2, =I2C_DR
    STR     R0, [R2]
Wait_TXE    ; Wait for TXE (Transmit Data Register Empty)
    LDR     R2, =I2C_SR1
    LDR     R1, [R2]
    TST     R1, #(1 << 7)       ; TXE bit
    BEQ     Wait_TXE
Wait_BTF    ; Wait for BTF (Byte Transfer Finished)
    LDR     R2, =I2C_SR1
    LDR     R1, [R2]
    TST     R1, #(1 << 2)       ; BTF bit
    BEQ     Wait_BTF
    POP     {R1, R2}
    BX      LR

;===== I2C Stop =====
I2C_Stop
    PUSH    {R0, R1}
    LDR     R0, =I2C_CR1
    LDR     R1, [R0]
    ORR     R1, R1, #(1 << 9)   ; STOP bit
    STR     R1, [R0]
    POP     {R0, R1}
    BX      LR

;===== I2C Receive Byte =====
I2C_Read    ; output: R0 = received byte
    B       Read_Common   ; Read the byte & Return
    
;===== I2C Read Byte with ACK/NACK ===== R0: Data
I2C_ReadAck
    PUSH    {LR}
    BL      I2C_Enable_ACK  ; Set ACK bit
    POP     {LR}
    B      Read_Common      ; Read the byte & Return


I2C_ReadNack
    PUSH    {LR}
    BL      I2C_Disable_ACK ; Clear ACK bit
    POP     {LR}
    B       Read_Common     ; Read the byte & Return

Read_Common
    PUSH    {R1, R2, LR}
    LDR     R1, =I2C_SR1

Wait_RXNE
    LDR     R2, [R1]
    TST     R2, #(1 << 6)       ; RXNE bit
    BEQ     Wait_RXNE

    LDR     R1, =I2C_DR
    LDR     R0, [R1]            ; Read Data
    POP     {R1, R2, PC}

;===== I2C Enable/Disable ACK =====
I2C_Enable_ACK
    PUSH    {R0-R1, LR}
    
    LDR     R0, =I2C_CR1
    LDR     R1, [R0]
    ORR     R1, R1, #(1 << 10)  ; Enable ACK
    STR     R1, [R0]
    
    POP     {R0-R1, PC}


I2C_Disable_ACK
    PUSH    {R0-R1, LR}
    
    LDR     R0, =I2C_CR1
    LDR     R1, [R0]
    BIC     R1, R1, #(1 << 10)  ; Clear ACK bit
    STR     R1, [R0]
    
    POP     {R0-R1, PC}

    END