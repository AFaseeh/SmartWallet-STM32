;---------------------------------------------
; CODE SECTION
;---------------------------------------------
        AREA    MYCODE, CODE, READONLY
        ENTRY
        ; --- IMPORTS ---
        IMPORT  MP3_UART_Init
        IMPORT  MP3_Play_Number      ; Play specific number (Input: R0)
        
        IMPORT  TCS_Init
        IMPORT  TCS_Read_CRGB        ; Returns: R0=Clear, R1=Red, R2=Green, R3=Blue
        
        IMPORT  Uart_Debugging_Init
        IMPORT  Serial_Send_Color
        
        IMPORT  Identify_Banknote    ; Returns: R0 = 20, 50, or 0
        IMPORT  delay_1_second       ; Optional if needed for spacing
        
        EXPORT  __main
    
__main
    ; 1. Initialize Hardware
    BL      Hardware_Init
    
    ; 2. Initialize Debug UART (USART2)
    BL      Uart_Debugging_Init
                          
MainLoop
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

; =============================================================
; Hardware Initialization Wrapper
; =============================================================
Hardware_Init
    PUSH    {LR}
    BL      MP3_UART_Init       ; Init MP3 UART
    BL      TCS_Init            ; Init Sensor I2C + Settings
    POP     {PC}

    END