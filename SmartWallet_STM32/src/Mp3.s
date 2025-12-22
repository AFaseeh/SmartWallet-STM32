;-------------------------------------------------------------------------------
;   MP3 Player (DFPlayer Mini) Driver (UART1)
;
;   Pins:
;     PA9  (TX) - Connect to MP3 RX
;     PA10 (BUSY) - Connect to MP3 Busy pin (Check MP3 Playing Status 0: Busy, 1: Done)
;
;   Functions:
;     MP3_UART_Init         - Initialize UART1 for MP3 Communication
;     MP3_Play_Number       - Speak Digits of a Number (Input: R0 = Number)
;     MP3_Play_Track        - Play Specific Track (Input: R0 = Track Number)
;     MP3_Set_Volume        - Set Volume Level (Input: R0 = Volume 0-30)
;     MP3_Play_Audio_Consts - Play Specific Audio Consts
;     MP3_Stop              - Stop Playback
;-------------------------------------------------------------------------------
; ASSUMPTIONS:
; - System Clock = 16MHz
; - UART1 Baud Rate = 9600
;-------------------------------------------------------------------------------
; MP3 DFPlayer Mini Information:
; TRACK NUMBERS:
; - Digits 0-9 are stored in tracks 1-10 respectively
; - For example, to say "310", play tracks 4, 2, and 1 in sequence
;-------------------------------------------------------------------------------

;---------------------------------------------
; PERIPHERAL ADDRESSES
;---------------------------------------------
; RCC (Reset and Clock Control)
RCC_BASE        EQU     0x40023800
RCC_AHB1ENR     EQU     RCC_BASE + 0x30
RCC_APB2ENR     EQU     RCC_BASE + 0x44

; GPIOA (Port A)
GPIOA_BASE      EQU     0x40020000 
GPIOA_MODER     EQU     GPIOA_BASE + 0x00
GPIOA_AFRH      EQU     GPIOA_BASE + 0x24

; USART1 (Universal Synchronous Asynchronous Receiver Transmitter)
USART1_BASE     EQU     0x40011000
USART1_SR       EQU     USART1_BASE + 0x00  ; Status Register
USART1_DR       EQU     USART1_BASE + 0x04  ; Data Register
USART1_BRR      EQU     USART1_BASE + 0x08  ; Baud Rate Register
USART1_CR1      EQU     USART1_BASE + 0x0C  ; Control Register 1

; DFPlayer Constants
START_BYTE      EQU     0x7E
VERSION_BYTE    EQU     0xFF
LEN_BYTE        EQU     0x06
END_BYTE        EQU     0xEF

VOLUME          EQU     30

INTERVAL EQU 0x186004
;---------------------------------------------
; CODE SECTION
;---------------------------------------------
        AREA    MP3_CODE, CODE, READONLY
        ENTRY
        EXPORT  MP3_UART_Init
        EXPORT  MP3_Play_Number      ; Play specific track (Input: R0)
        EXPORT  MP3_Play_Audio_Consts
			
		IMPORT 	delay_half_second
    
;=============================================
; Initialize USART1 for MP3 (9600 Baud, PA9)
;=============================================
MP3_UART_Init
    PUSH    {R0, R1, LR}

    ; 1. Enable Clocks
    ; Enable GPIOA Clock (Bit 0 of AHB1ENR)
    LDR     R0, =RCC_AHB1ENR
    LDR     R1, [R0]
    ORR     R1, R1, #1
    STR     R1, [R0]

    ; Enable USART1 Clock (Bit 4 of APB2ENR)
    LDR     R0, =RCC_APB2ENR
    LDR     R1, [R0]
    ORR     R1, R1, #(1 << 4)
    STR     R1, [R0]

    ; 2. Configure PA9 as Alternate Function (AF), PA10 as Input
    ; MODER9 = 10 (Binary)
    LDR     R0, =GPIOA_MODER
    LDR     R1, [R0]
    BIC     R1, R1, #(0xF << 18)    ; Clear bits 18-21 (PA9 and PA10)
                                    ; Leave PA10 (Bits 20-21) as 00 (Input)
    ORR     R1, R1, #(2 << 18)      ; Set bit 19 to 1 (10 = AF)
    STR     R1, [R0]

    ; 3. Select AF7 (USART1) for PA9
    ; AFRH9 is at bits 4-7. We want 0111 (7)
    LDR     R0, =GPIOA_AFRH
    LDR     R1, [R0]
    BIC     R1, R1, #(0xF << 4)     ; Clear bits 4-7
    ORR     R1, R1, #(0x7 << 4)     ; Set to 0111
    STR     R1, [R0]

    ; 4. Set Baud Rate to 9600
    ; Clock = 16MHz. 16000000 / 9600 = 1666 = 0x682
    LDR     R0, =USART1_BRR
    MOV     R1, #0x682
    STR     R1, [R0]

    ; 5. Enable UART and Transmitter
    ; UE (Bit 13) and TE (Bit 3)
    LDR     R0, =USART1_CR1
    LDR     R1, [R0]
    ORR     R1, R1, #(1 << 13)    ; Set bit 13
    ORR     R1, R1, #(1 << 3)     ; Set bit 3
    STR     R1, [R0]

    LDR R0, =VOLUME
    BL MP3_Set_Volume

    POP     {R0, R1, PC}

;=============================================
; Speak Digits of a Number
; Input: R0 = Number (e.g., 310)
;=============================================
MP3_Play_Number
    PUSH    {R0-R6, LR}     ; Save registers
    MOV     R4, R0          ; R4 is our working number
    MOV     R5, #0          ; R5 is our Digit Counter

    ; --- LOOP 1: Extract Digits & Push to Stack ---
Extract_Loop
    MOV     R1, #10
    UDIV    R2, R4, R1      ; R2 = Number / 10 (Quotient)
    MUL     R3, R2, R1      ; R3 = Quotient * 10
    SUB     R3, R4, R3      ; R3 = Remainder (The Digit)

    ; Fix: DFPlayer tracks start at 1, so add 1 to digit
    ADD    R3, R3, #1
    
    PUSH    {R3}            ; Save digit onto the stack
    ADD     R5, R5, #1      ; Increment digit counter
    
    MOV     R4, R2          ; Update Number (Number = Quotient)
    CMP     R4, #0
    BNE     Extract_Loop    ; If number is not 0, keep going

    ; --- LOOP 2: Pop & Play ---
Play_Loop
    POP     {R0}            ; Retrieve digit from stack (Starting with first)
    BL      MP3_Play_Track  ; Play it
    
    SUBS    R5, R5, #1      ; Decrement counter
    BNE     Play_Loop       ; If digits remain, loop

    POP     {R0-R6, PC}     ; Return
;=============================================
; Play Audio Consts
; Input: R0 = Audio Consts
;=============================================
MP3_Play_Audio_Consts
    PUSH    {R0, R1, LR}
    CMP     R0, #1
    BLT     End_Play_Audio_Consts
    CMP     R0, #10
    BGT     End_Play_Audio_Consts

    ADD     R0, R0, #10
    BL      MP3_Play_Track
End_Play_Audio_Consts
    POP     {R0, R1, PC}

;=============================================
; Play Track Number
; Input: R0 = Track Number (e.g., 1, 2, 5)
;=============================================
MP3_Play_Track
    PUSH    {R0, R1, LR}
    BL      Wait_For_Audio_Done
    MOV     R1, R0          ; Move Track # to R1 (Parameter)
    MOV     R0, #0x03       ; Command 0x03 = Play Specific Track
    BL      MP3_Send_Packet ; Call helper to send the command
    POP     {R0, R1, PC}

;=============================================
; Set Volume
; Input: R0 = Volume Level (0 to 30)
;=============================================
MP3_Set_Volume
    PUSH    {R0, R1, LR}
    MOV     R1, R0          ; Move Volume to R1 (Parameter)
    MOV     R0, #0x06       ; Command 0x06 = Set Volume
    BL      MP3_Send_Packet
    POP     {R0, R1, PC}

;=============================================
; Stop Playback
; No Input
;=============================================
MP3_Stop
    PUSH    {R0, R1, LR}
    MOV     R1, #0          ; Parameter is 0
    MOV     R0, #0x16       ; Command 0x16 = Stop
    BL      MP3_Send_Packet
    POP     {R0, R1, PC}

;=============================================
; INTERNAL HELPER: Send 10-Byte Packet
; Input: R0 = Command, R1 = Parameter (16-bit)
;=============================================
MP3_Send_Packet
    PUSH    {LR}
    PUSH    {R0, R4, R5}        ; Save extra registers for math
    
    ; --- CHECKSUM CALCULATION START ---
    ; Formula: 0 - (Version + Length + Cmd + Feedback + ParamHigh + ParamLow)
    ; Version(FF) + Length(06) + Feedback(00) = 0x105
    MOV     R4, #0x105      
    ADD     R4, R4, R0      ; Add Command (R0)
    
    MOV     R5, R1
    LSR     R5, R5, #8      ; Get High Byte of Param
    ADD     R4, R4, R5      ; Add High Byte
    
    MOV     R5, R1
    AND     R5, R5, #0xFF   ; Get Low Byte of Param
    ADD     R4, R4, R5      ; Add Low Byte
    
    RSB     R4, R4, #0      ; Reverse Subtract: R4 = 0 - R4 (This is the Checksum)
    ; ----------------------------------

    ; Byte 1: Start (0x7E)
    PUSH    {R0}            ; Save R0 (Command)
    MOV     R0, #0x7E
    BL      UART_Send_Byte
    
    ; Byte 2: Version (0xFF)
    MOV     R0, #0xFF
    BL      UART_Send_Byte
    
    ; Byte 3: Length (0x06)
    MOV     R0, #0x06
    BL      UART_Send_Byte
    
    ; Byte 4: Command (Restore R0)
    POP     {R0}        
    BL      UART_Send_Byte
    
    ; Byte 5: Feedback (0x00)
    MOV     R0, #0x00
    BL      UART_Send_Byte
    
    ; Byte 6: Parameter High
    MOV     R0, R1
    LSR     R0, R0, #8
    BL      UART_Send_Byte
    
    ; Byte 7: Parameter Low
    MOV     R0, R1
    AND     R0, R0, #0xFF
    BL      UART_Send_Byte
    
    ; Byte 8: Checksum High (From our calc in R4)
    MOV     R0, R4
    LSR     R0, R0, #8      ; Top byte of checksum
    BL      UART_Send_Byte
    
    ; Byte 9: Checksum Low
    MOV     R0, R4
    AND     R0, R0, #0xFF   ; Bottom byte of checksum
    BL      UART_Send_Byte
    
    ; Byte 10: End (0xEF)
    MOV     R0, #0xEF
    BL      UART_Send_Byte

    BL delay_half_second
    POP     {R0, R4, R5, PC}

;=============================================
; INTERNAL HELPER: Send 1 Byte over UART
; Input: R0 = Byte to send
;=============================================
UART_Send_Byte
    PUSH    {R1, R2}
    LDR     R2, =USART1_SR
    
Wait_TXE
    LDR     R1, [R2]
    TST     R1, #(1 << 7)   ; Check TXE bit (Bit 7)
    BEQ     Wait_TXE        ; If 0, wait loop
    
    LDR     R2, =USART1_DR
    STR     R0, [R2]        ; Send the byte
    
    POP     {R1, R2}
    BX      LR

Wait_For_Audio_Done
    PUSH    {R0, R1}
    LDR     R0, =GPIOA_BASE + 0x10  ; GPIOA_IDR (Input Data Register)

Check_Busy_Pin
    LDR     R1, [R0]        ; Read Port A
    TST     R1, #(1 << 10)  ; Check Bit 10 (PA10)
    
    ; Logic: 
    ; If Bit 10 is 0 (LOW), MP3 is Talking. Loop.
    ; If Bit 10 is 1 (HIGH), MP3 is Done. Exit.
    
    BEQ     Check_Busy_Pin  ; If Zero, keep waiting
    
    POP     {R0, R1}
    BX      LR

    END