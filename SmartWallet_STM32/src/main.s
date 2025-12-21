; Pins Used:
;  COLOR SENSOR (TCS34725):
;       PB6 (SCL) - I2C Clock
;       PB7 (SDA) - I2C Data
; MP3 PLAYER (MP3-TF-16P):
;       PA9  (TX) - UART TX to MP3 RX
;       PA10 (BUSY) - MP3 Busy Pin (Input)
; DEBUG UART (USART2):
;       PA2 (TX) - USART2 TX for Debugging Output
;       PA3 (RX) - USART2 RX for Debugging Input
;-------------------------------------------------------------------------------

;---------------------------------------------
; CODE SECTION
;---------------------------------------------
    AREA    MYCODE, CODE, READONLY
    ENTRY

    GET     MP3_Audio_Files.s
    ; --- IMPORTS ---
    ; --- IMPORTS FOR MP3 ---
    IMPORT  MP3_UART_Init
    IMPORT  MP3_Play_Number     ; Play specific number (Input: R0)
    IMPORT  MP3_Play_Track      ; Play specific Track (Input: R0)
    
    ; --- IMPORTS FOR COLOR SENSOR ---
    IMPORT  TCS_Init
    
    ; --- IMPORTS FOR DEBUGGING ---
    IMPORT  Uart_Debugging_Init
    IMPORT  Serial_Send_Color

    ; --- IMPORTS FOR KEYPAD ---
    IMPORT  Keypad_Init
    IMPORT  Keypad_Scan_Wait_Release          ; Returns: R0 = Key Code (0-0xF) (*: 0xE, #: 0xF), 16=No Key Pressed

    IMPORT  I2C_Init_Hardware

    IMPORT  Handle_State
    IMPORT  Init_State_Machine
	IMPORT	Wallet_Init
    
    EXPORT  __main
    
__main
    ; 1. Initialize Hardware
    BL      Hardware_Init
    
    ; 2. Initialize Debug UART (USART2) pins (PA2, PA3) 
    ; DONOT USE WHILE KEYPAD IS ACTIVE, AS THEY SHARE PINS
    ;BL      Uart_Debugging_Init
	MOV R0, #AUDIO_START_WALLET
	BL      MP3_Play_Number		;TODO: USE PLAY_TRACK
MainLoop
    ; Handle the key in R0 (0-15)
    BL      Keypad_Scan_Wait_Release    ; Non-Blocking: if key pressed wait release, if no key pressed don't wait
    CMP     R0, #16          ; Check if no key pressed
    BEQ     MainLoop_End

	BL      MP3_Play_Number
MainLoop_End
    BL      Handle_State
    ; TODO: PLAY BUFFERED MP3
    B       MainLoop            ; Fallback

; =============================================================
; Hardware Initialization Wrapper
; =============================================================
Hardware_Init
    PUSH    {LR}
    BL      I2C_Init_Hardware   ; Init I2C
    BL      MP3_UART_Init       ; Init MP3 UART
    BL      TCS_Init            ; Init Sensor Settings
    BL      Keypad_Init         ; Init Keypad GPIOs
	;BL      Motor_Init
    BL      Init_State_Machine
	BL		Wallet_Init
    POP     {PC}

    B       MainLoop

    END