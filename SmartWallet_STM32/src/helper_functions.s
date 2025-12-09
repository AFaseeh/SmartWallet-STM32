INTERVAL EQU 0x49200C
;---------------------------------------------
; CODE SECTION
;---------------------------------------------
        AREA    HELPER_CODE, CODE, READONLY
        ENTRY
        EXPORT  delay_1_second
		EXPORT 	delay_half_second
		EXPORT 	delay_quarter_second
		EXPORT 	delay_100_milli_second
		EXPORT 	delay_10_milli_second
		EXPORT 	delay_3milli_second
		EXPORT 	delay_milli_second
		
		EXPORT	Uart_Debugging_Init
		EXPORT	Serial_Send_Color

; RCC (Reset and Clock Control) Base Address: 0x40023800 for STM32F4
RCC_BASE        EQU 0x40023800
RCC_AHB1ENR     EQU RCC_BASE + 0x30  ; AHB1 Peripheral Clock Enable Register offset

; GPIO Port A Base Address: 0x40020000 for STM32F4
GPIOA_BASE      EQU 0x40020000
GPIOA_MODER     EQU GPIOA_BASE + 0x00 ; GPIOA Mode Register offset

; Clock Control (APB1 Bus)
RCC_APB1ENR     EQU     0x40023840

; GPIO Alternate Function Low Register (For Pins 0-7)
GPIOA_AFRL      EQU     0x40020020

; USART2 Base Address (0x40004400)
USART2_BASE     EQU     0x40004400
USART2_SR       EQU     USART2_BASE + 0x00  ; Status Register
USART2_DR       EQU     USART2_BASE + 0x04  ; Data Register
USART2_BRR      EQU     USART2_BASE + 0x08  ; Baud Rate Register
USART2_CR1      EQU     USART2_BASE + 0x0C  ; Control Register 1
;==============================
; HELPER UART FOR DEBUGGING

Uart_Debugging_Init
	PUSH {R0-R12, LR}
    ; 1. Enable Clocks
    ; Enable GPIOA (Still AHB1, Bit 0)
    LDR     R0, =RCC_AHB1ENR
    LDR     R1, [R0]
    ORR     R1, R1, #1
    STR     R1, [R0]

    ; Enable USART2 (APB1, Bit 17) <--- CHANGED
    LDR     R0, =RCC_APB1ENR
    LDR     R1, [R0]
    ORR     R1, R1, #(1 << 17)
    STR     R1, [R0]

    ; 2. Configure PA2 (TX) and PA3 (RX) as Alternate Function
    LDR     R0, =GPIOA_MODER
    LDR     R1, [R0]
    BIC     R1, R1, #(0xF << 4)   ; Clear bits 4-7 (Pins 2 & 3)
    ORR     R1, R1, #(0xA << 4)   ; Set to 1010 (AF mode)
    STR     R1, [R0]

    ; 3. Select AF7 for PA2 and PA3
    ; Note: AFRL handles pins 0-7. AFRH handles 8-15.
    LDR     R0, =GPIOA_AFRL       ; <--- CHANGED to AFRL
    LDR     R1, [R0]
    BIC     R1, R1, #(0xFF << 8)  ; Clear AF bits for Pin 2 & 3
    ORR     R1, R1, #(0x77 << 8)  ; Set AF7 (0111 0111)
    STR     R1, [R0]

    ; 4. Set Baud Rate 9600
    ; Clock is 16MHz. 16000000 / 9600 = 1666 = 0x682
    LDR     R0, =USART2_BRR
    MOV     R1, #0x682            ; Same value works for 16MHz
    STR     R1, [R0]

    ; 5. Enable USART2, TX, and RX
    LDR     R0, =USART2_CR1
    LDR     R1, [R0]
    ORR     R1, R1, #(1 << 13)    ; Enable UART (UE)
    ORR     R1, R1, #(1 << 3)     ; Enable Transmitter (TE)
    ORR     R1, R1, #(1 << 2)     ; Enable Receiver (RE)
    STR     R1, [R0]
	POP {R0-R12, PC}


Serial_Send_Color
	PUSH {R0-R4, LR}
	MOV R4, R0          ; Save original number

	; 1. Send Clear Value (R0)
	BL      Serial_Send_Word

	; 2. Send Red Value (R1)
	MOV R0, R1
	BL      Serial_Send_Word

	; 3. Send Green Value (R2)
	MOV R0, R2
	BL      Serial_Send_Word

	; 4. Send Blue Value (R3)
	MOV R0, R3
	BL      Serial_Send_Word

	POP{R0-R4, PC}

Serial_Send_Word
    PUSH    {R0, R4, LR}
    MOV     R4, R0          ; Save original number

	MOV     R0, #0xAA			; Send New Line
	BL 		Serial_SendByte
	
    ; 1. Send High Byte (Top 8 bits)
    LSR     R0, R4, #8      ; Shift right by 8 (0x1234 -> 0x12)
    BL      Serial_SendByte ; Send 0x12

    ; 2. Send Low Byte (Bottom 8 bits)
    AND     R0, R4, #0xFF   ; Mask (0x1234 -> 0x34)
    BL      Serial_SendByte ; Send 0x34


	MOV     R0, #0x0A			; Send New Line
	BL 		Serial_SendByte

    POP     {R0, R4, PC}
;=============================================
; Send Byte via USART2 (Input: R0)
;=============================================
Serial_SendByte
    PUSH    {R1, R2, LR}
    LDR     R2, =USART2_SR
Wait_TXE2
    LDR     R1, [R2]
    TST     R1, #(1 << 7)   ; Check TXE
    BEQ     Wait_TXE2
    
    LDR     R2, =USART2_DR
    STR     R0, [R2]        ; Send to USART2
    POP     {R1, R2, PC}

;=============================================
; HELPER DELAYS IN THE SYSTEM, YOU CAN USE THEM DIRECTLY


;##########################################################################################################################################
delay_1_second
	;this function just delays for 1 second
	PUSH {R8, LR}
	LDR r8, =INTERVAL
delay_loop
	SUBS r8, #1
	CMP r8, #0
	BGE delay_loop
	POP {R8, PC}
;##########################################################################################################################################
delay_half_second
	;this function just delays for half a second
	PUSH {R8, LR}
	LDR r8, =INTERVAL
d_loop_half
	SUBS r8, #2
	CMP r8, #0
	BGE d_loop_half

	POP {R8, PC}
;##########################################################################################################################################
delay_quarter_second
	;this function just delays for half a second
	PUSH {R8, LR}
	LDR r8, =INTERVAL
delay_loop1
	SUBS r8, #4
	CMP r8, #0
	BGE delay_loop1

	POP {R8, PC}
;##########################################################################################################################################
delay_100_milli_second
	;this function just delays for 100 milliseconds
	PUSH {R8, LR}
	LDR r8, =INTERVAL
delay_loop10
	SUBS r8, #10
	CMP r8, #0
	BGE delay_loop10
	POP {R8, PC}
;##########################################################################################################################################
delay_3milli_second
	;this function just delays for 3 milliseconds
	PUSH {R7, R8, LR}
	LDR r8, =INTERVAL
	LDR r7, =333
delay_loop4
	SUBS r8, r8, r7
	CMP r8, #0
	BGE delay_loop4
	POP {R7, R8, PC}
;##########################################################################################################################################
delay_milli_second
	;this function just delays for a millisecond
	PUSH {R8, LR}
	LDR r8, =INTERVAL
delay_loop2
	SUBS r8, #1000
	CMP r8, #0
	BGE delay_loop2

	POP {R8, PC}
;##########################################################################################################################################
delay_10_milli_second
	;this function just delays for 10 millisecondS
	PUSH {R8, LR}
	LDR r8, =INTERVAL
delay_loop3
	SUBS r8, #100
	CMP r8, #0
	BGE delay_loop3

	POP {R8, PC}
;##########################################################################################################################################
	END