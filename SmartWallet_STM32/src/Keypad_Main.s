    AREA   KEYPAD_DATA, DATA, READONLY

PASSWORD        DCB     1,2,3,4
PASSWORD_LEN   	EQU     4
; =============================================================
    AREA    KEYPAD_CODE, CODE, READONLY
    EXPORT  Handle_Key

    GET     MP3_Audio_Files.s
    IMPORT  KeyPad_Get_Key
    IMPORT  Keypad_Scan_Wait_Release

    IMPORT  MP3_Play_Number
    IMPORT  MP3_Play_Track
    
    IMPORT  delay_1_second

Handle_Key
    PUSH    {R0, LR}
    ; Handle the key in R0 (0-15)
    BL Keypad_Scan_Wait_Release

    CMP    R0, #16          ; Check if no key pressed
    BEQ    Finish_Handle_Key

    CMP     R0, #0
    BEQ     Key0_Pressed
    CMP     R0, #1
    BEQ     Key1_Pressed
    CMP     R0, #2
    BEQ     Key2_Pressed
    CMP     R0, #3
    BEQ     Key3_Pressed
    CMP     R0, #4
    BEQ     Key4_Pressed
    CMP     R0, #5
    BEQ     Key5_Pressed
    CMP     R0, #6
    BEQ     Key6_Pressed
    CMP     R0, #7
    BEQ     Key7_Pressed
    CMP     R0, #8
    BEQ     Key8_Pressed
    CMP     R0, #9
    BEQ     Key9_Pressed
    CMP     R0, #10
    BEQ     KeyA_Pressed
    CMP     R0, #11
    BEQ     KeyB_Pressed
    CMP     R0, #12
    BEQ     KeyC_Pressed
    CMP     R0, #13
    BEQ     KeyD_Pressed
    CMP     R0, #14
    BEQ     KeyE_Pressed
    CMP     R0, #15
    BEQ     KeyF_Pressed
    B       Finish_Handle_Key

Key0_Pressed

    B Finish_Handle_Key
Key1_Pressed

    B Finish_Handle_Key
Key2_Pressed

    B Finish_Handle_Key
Key3_Pressed

    B Finish_Handle_Key
Key4_Pressed

    B Finish_Handle_Key
Key5_Pressed

    B Finish_Handle_Key
Key6_Pressed

    B Finish_Handle_Key
Key7_Pressed

    B Finish_Handle_Key
Key8_Pressed

    B Finish_Handle_Key
Key9_Pressed

    B Finish_Handle_Key
KeyA_Pressed            ; Announce the balance

    B Finish_Handle_Key
KeyB_Pressed            ; Password state start key
    BL Handle_Password
    B Finish_Handle_Key
KeyC_Pressed

    B Finish_Handle_Key
KeyD_Pressed

    B Finish_Handle_Key
KeyE_Pressed    ; # Output Mode Toggle

    B Finish_Handle_Key
KeyF_Pressed    ; * Input Mode Toggle

Finish_Handle_Key
    POP     {R0, PC}


; ========================================================
; Handle_Password (Blocking)
; Locks the Wallet, and waits for password input
; ========================================================
Handle_Password
    PUSH    {R0-R4, LR}
    MOV R0, #9
    BL MP3_Play_Number
    ; Used Regs
    ; R1: loop index, R2: Success Flag, R3: Password Address, R4: Password Byte

Enter_Password
    MOV     R1, #0              ; Index for password loop
    MOV     R2, #1              ; Success Flag (1 = Valid, 0 = Invalid)
    LDR     R3, =PASSWORD       ; Load address of password

Input_Loop
    BL      KeyPad_Get_Key      ; Wait for key press, R0 = key code (Blocking)
	BL 		MP3_Play_Number
    LDRB    R4, [R3, R1]        ; Load password byte
    CMP     R0, R4              ; Compare input with password
    BEQ     Digit_Correct

    MOV     R2, #0              ; If mismatch, set Flag to 0 (Bad)

Digit_Correct
    ADD     R1, R1, #1          ; Increment index
    CMP     R1, #PASSWORD_LEN
    BLT     Input_Loop          ; Loop until 4 keys entered

    ; --- Loop Finished (4 keys typed) ---
    ; Check the Success Flag (R2)
    CMP     R2, #1
    BEQ     Valid_Password

Invalid_Password
    MOV     R0, #AUDIO_INCORRECT
    BL      MP3_Play_Track
    B      Enter_Password

Valid_Password
    MOV     R0, #AUDIO_CORRECT
    BL      MP3_Play_Track

    MOV     R0, #9
    BL      MP3_Play_Track
    POP     {R0-R4, PC}

    END