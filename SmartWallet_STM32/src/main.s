;---------------------------------------------
; CODE SECTION
;---------------------------------------------
        AREA    MYCODE, CODE, READONLY
        ENTRY
        ; MP3 Player Functions
		IMPORT  MP3_UART_Init
        IMPORT  MP3_Play_Number     ; Play specific number (Input: R0)
        ; Color Sensor Functions
        IMPORT  TCS_Init
        IMPORT  TCS_Read_CRGB   ; Read Color Sensor (Returns: R0=Clear, R1=Red, R2=Green, R3=Blue)
        ; Delay Functions
        IMPORT  delay_1_second
        EXPORT  __main
	
__main
    ; 1. Initialize Hardware
    BL Hardware_Init
                         
    ; 3. Setup Loop Counter
    MOV R0, #1           ; Start at Track 1

MainLoop
    BL TCS_Read_CRGB   ; Read Color Sensor Values

    ; 4. Check Color and Play Corresponding Track
    ; Assuming Red > Green and Red > Blue indicates Red Object
    CMP R1, R2          ; Compare Red and Green
    BLE CheckGreen
    CMP R1, R3          ; Compare Red and Blue
    BLE CheckGreen
    ; Red Object Detected
    MOV R0, #1          ; Track 1 for Red
    BL MP3_Play_Number
    
EndLoop
    MOV R0, #25
DelayAndRepeat
    BL delay_1_second   ; Delay for 1 second
    SUBS R0, R0, #1
    BNE DelayAndRepeat


    B MainLoop

Hardware_Init
    PUSH {LR}

    BL MP3_UART_Init
    BL TCS_Init

    POP {PC}

CheckGreen
    CMP R2, R3          ; Compare Green and Blue
    BLE CheckBlue
    ; Green Object Detected
    MOV R0, #2          ; Track 2 for Green
    BL MP3_Play_Number
    B EndLoop
CheckBlue
    ; Blue Object Detected
    MOV R0, #3          ; Track 3 for Blue
    BL MP3_Play_Number
    B EndLoop
;##########################################################################################################################################
    END


