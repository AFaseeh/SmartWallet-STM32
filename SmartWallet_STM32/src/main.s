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
        IMPORT  Identify_Banknote   ; Returns: R0 = 20, 50, or 0, needs the color as input in R0-R3
        IMPORT  Get_Banknote        ; Returns: R0 = 20, 50, or 0, internally reads the color

        ; --- IMPORTS FOR KEYPAD ---
        IMPORT  Keypad_Init
        IMPORT  Keypad_Scan          ; Returns: R0 = Key Code (0-0xF) (*: 0xE, #: 0xF), 16=No Key Pressed
        IMPORT  Handle_Key

        ; --- IMPORTS FOR DELAYS ---
        IMPORT  delay_1_second       ; Optional if needed for spacing

        IMPORT  I2C_Init_Hardware

        IMPORT  Identify_Banknote       ; From your Identification file)

		
        EXPORT  __main
    
__main
    ; 1. Initialize Hardware
    BL      Hardware_Init
    
    ; 2. Initialize Debug UART (USART2) pins (PA2, PA3) 
    ; DONOT USE WHILE KEYPAD IS ACTIVE, AS THEY SHARE PINS
    ;BL      Uart_Debugging_Init
	MOV R0, #9
	BL      MP3_Play_Number
MainLoop
    BL Handle_Key

    ; ---------------------------------------------------------
    ; Step 1: Read Sensor (Waits ~700ms internally)
    ; ---------------------------------------------------------
    BL      TCS_Read_CRGB        ; R0=Clear, R1=Red, R2=Green, R3=Blue

    ;BL      Serial_Send_Color 
    ; ---------------------------------------------------------
    ; Step 1: Identify Banknote (Voting Algorithm)
    ; ---------------------------------------------------------
    ; Internal Logic: 
    ;   1. Clears previous votes
    ;   2. Takes 5 separate sensor readings (Voting)
    ;   3. Returns Winner in R0
    ;
    ; Returns: R0 = 0 (Unknown), 10, 20, or 50
    ; ---------------------------------------------------------
    BL      Identify_Banknote

    ;BL      Process_Banknote_Logic
    ; ---------------------------------------------------------
    ; Step 2: Handle Result
    ; ---------------------------------------------------------
	BL      MP3_Play_Number
    BL      delay_1_second      ; Wait 1 second
    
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
    POP     {PC}

    B       MainLoop

    END