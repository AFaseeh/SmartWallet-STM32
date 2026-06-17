;---------------------------------------------------------
; Shared I2C Driver (I2C1 on PB6/PB7)
; Handles Hardware Initialization and Low-Level Signals
;---------------------------------------------------------
        AREA    I2C_CODE, CODE, READONLY
        EXPORT  I2C_Init_Hardware
        EXPORT  I2C_Start
        EXPORT  I2C_Stop
        EXPORT  I2C_SendAddr
        EXPORT  I2C_WriteByte
        EXPORT  I2C_Read
        EXPORT  I2C_ReadAck
        EXPORT  I2C_ReadNack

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

I2C_Init_Hardware
    PUSH    {LR}
    BL      GPIO_I2C_Init
    BL      I2C_Init
    POP     {PC}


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

;===== I2C Read Last Byte (NACK + STOP) =====
; This handles the tricky "Last Byte" timing automatically.
I2C_ReadNack
    PUSH    {R1, R2, LR}
    
    ; 1. Disable ACK (Tell slave "No more data needed")
    BL      I2C_Disable_ACK
    
    ; 2. Generate STOP *immediately* ; (Critical: Must be set BEFORE reading the data register)
    LDR     R1, =I2C_CR1
    LDR     R2, [R1]
    ORR     R2, R2, #(1 << 9)   ; Set STOP bit
    STR     R2, [R1]
    
    ; 3. Wait for the Data to Arrive (RXNE)
    LDR     R1, =I2C_SR1
Wait_Rx_Last
    LDR     R2, [R1]
    TST     R2, #(1 << 6)       ; Check RXNE bit
    BEQ     Wait_Rx_Last

    ; 4. Read the Final Byte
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