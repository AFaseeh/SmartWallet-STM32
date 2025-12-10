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
        ; --- IMPORTS ---
        ; --- IMPORTS FOR MP3 ---
        IMPORT  MP3_UART_Init
        IMPORT  MP3_Play_Number      ; Play specific number (Input: R0)
        
        ; --- IMPORTS FOR COLOR SENSOR ---
        IMPORT  TCS_Init
        IMPORT  TCS_Read_CRGB        ; Returns: R0=Clear, R1=Red, R2=Green, R3=Blue
        
        ; --- IMPORTS FOR DEBUGGING ---
        IMPORT  Uart_Debugging_Init ; Can't be used with Keypad (shares pins)
        IMPORT  Serial_Send_Color
        
        ; --- IMPORTS FOR NOTE DETECTION ---
        IMPORT  Identify_Banknote    ; Returns: R0 = 20, 50, or 0

        ; --- IMPORTS FOR KEYPAD ---
        IMPORT  Keypad_Init
        IMPORT  Keypad_Scan          ; Returns: R0 = Key Code (0-0xF) (*: 0xE, #: 0xF), 16=No Key Pressed
        IMPORT  Handle_Key

        ; --- IMPORTS FOR DELAYS ---
        IMPORT  delay_1_second       ; Optional if needed for spacing

        IMPORT  I2C_Init_Hardware
        
        EXPORT  __main
    
__main
    ; 1. Initialize Hardware
    BL      Hardware_Init
    
    ; 2. Initialize Debug UART (USART2) pins (PA2, PA3) 
    ; DONOT USE WHILE KEYPAD IS ACTIVE, AS THEY SHARE PINS
    ;BL      Uart_Debugging_Init
                          
MainLoop
    BL Handle_Key
    
    B       MainLoop

; =============================================================
; Hardware Initialization Wrapper
; =============================================================
Hardware_Init
    PUSH    {LR}
    BL      I2C_Init_Hardware   ; Init I2C
    BL      MP3_UART_Init       ; Init MP3 UART
    BL      TCS_Init            ; Init Sensor Settings
    BL      Keypad_Init         ; Init Keypad GPIOs
    POP     {PC}


    ; ---------------------------------------------------------
    ; Step 1: Read Sensor (Waits ~700ms internally)
    ; ---------------------------------------------------------
    BL      TCS_Read_CRGB        ; R0=Clear, R1=Red, R2=Green, R3=Blue

    ; ---------------------------------------------------------
    ; Step 2: Send Raw Data to PC (for Excel/Debugging)
    ; ---------------------------------------------------------
    ; (Serial_Send_Color, Send color to PC to get Calibration Data)
    BL      Serial_Send_Color 

    ; ---------------------------------------------------------
    ; Step 3: Identify Banknote
    ; ---------------------------------------------------------
    ; Inputs: R0, R1, R2, R3 (Raw Values)
    ; Output: R0 (0=Nothing, 20=20LE, 50=50LE)
    BL      Identify_Banknote

    BL      MP3_Play_Number
	BL 		delay_1_second
    
    ; If R0 = 0 (Nothing detected), just loop back
    B       MainLoop

Found_20LE
    MOV     R0, #1              ; Track 1 for 20 LE
    BL      MP3_Play_Number
    B       MainLoop

Found_50LE
    MOV     R0, #2              ; Track 2 for 50 LE
    BL      MP3_Play_Number
    B       MainLoop

    END