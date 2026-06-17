    AREA   STATE_DATA, DATA, READWRITE
DEFAULT_PASSWORD    EQU     1234
PASSWORD            DCD     1234
Current_State       DCD     0
Input_Buffer        DCD     0,0,0,0
Input_Pointer       DCD     0
Changing_PWD        DCD     0

; States
MAIN_STATE_NUM      EQU     0
INPUT_STATE_NUM		EQU		1
OUTPUT_STATE_NUM	EQU		2
LOCKED_STATE_NUM	EQU		3
DETECTION_STATE_NUM	EQU		4
CHANGE_PW_STATE_NUM EQU     5
; Buffer Sizes
Input_State_Buffer_Size     EQU 3
Output_State_Buffer_Size    EQU 4
Locked_State_Buffer_Size    EQU 4
; Keys
A_KEY           EQU     10
B_KEY           EQU     11
C_KEY           EQU     12
D_KEY           EQU     13
HASH_KEY        EQU     14
STAR_KEY        EQU     15
    AREA    MYCODE, CODE, READONLY
    ENTRY
    GET     MP3_Audio_Files.s
    IMPORT  MP3_Play_Number
    IMPORT  MP3_Play_Audio_Consts
    IMPORT  Get_Balance
    IMPORT  Get_Banknote
    IMPORT  Process_Withdrawal
    IMPORT  Process_Input_Note

    EXPORT  Handle_State
    EXPORT  Init_State_Machine

Handle_State
    PUSH    {R6, LR}
    LDR     R6, =Current_State
    LDR     R6, [R6]
    
    CMP     R6, #MAIN_STATE_NUM
    BLEQ     Main_State
    CMP     R6, #INPUT_STATE_NUM
    BLEQ     Input_State
    CMP     R6, #OUTPUT_STATE_NUM
    BLEQ     Output_State
    CMP     R6, #LOCKED_STATE_NUM
    BLEQ   Locked_State
    CMP     R6, #DETECTION_STATE_NUM
    BLEQ   Detection_State
    CMP     R6, #CHANGE_PW_STATE_NUM
    BLEQ    Change_Password_State
    POP     {R6, PC}

Init_State_Machine
    PUSH    {R0, R1, LR}
    
    ; Clear Current_State
    LDR     R0, =Current_State
    MOV     R1, #0
    STR     R1, [R0]
    
    ; Clear Input_Pointer
    LDR     R0, =Input_Pointer
    STR     R1, [R0]
    
    ; Clear Input_Buffer
    LDR     R0, =Input_Buffer
    STR     R1, [R0, #0]
    STR     R1, [R0, #4]
    STR     R1, [R0, #8]
    STR     R1, [R0, #12]
	
	LDR		R0, =PASSWORD
	MOV		R1, #DEFAULT_PASSWORD
	STR		R1, [R0]

    LDR     R0, =Changing_PWD
    MOV     R1, #0
    STR     R1, [R0]
    
    POP     {R0, R1, PC}

Switch_To_Main
    PUSH    {R0, LR}
    MOV     R0, #MAIN_STATE_NUM
    BL      Switch_State
    BL      Clear_State

    MOV     R0, #AUDIO_MAIN_STATE
    BL      MP3_Play_Audio_Consts
    POP     {R0, PC}

Clear_State
    PUSH    {R0, R1, LR}
    LDR     R0, =Input_Pointer  ; Reset input state buffer
    MOV     R1, #0
    STR     R1, [R0]
    POP     {R0, R1, PC}

; Input R0: Value to insert
; Output R0: Current Buffer Size
Insert_Into_Input_Buffer
    PUSH    {R1-R4, LR}
    LDR     R4, =Input_Buffer
    LDR     R3, =Input_Pointer
    LDR     R2, [R3]
    BL      MP3_Play_Number

    STR     R0, [R4, R2, LSL #2]
    ADD     R2, R2, #1
    STR     R2, [R3]
    MOV     R0, R2
    
    POP     {R1-R4, PC}

; ========================================================
; Switch_State
; Input R0, If valid state, switch
; ========================================================
Switch_State
    PUSH    {R0, R1, LR}
    ; Check Validity of input (Valid states: 0, 1, 2, 3, 4)
    CMP     R0, #0
    BLT     End_Switch_State
    CMP     R0, #5
    BHI     End_Switch_State

    LDR     R1, =Current_State
    STR     R0, [R1]

    LDR     R1, =Input_Pointer
    MOV     R0, #0
    STR     R0, [R1]
    B       End_Switch_State

End_Switch_State
    POP     {R0, R1, PC}

; =======================
; States: Main, Input, Output, Detection, Locked 
; Input R0: Key to use (except detection doesn't need key)
; =======================
Main_State
    PUSH    {R0, LR}
    CMP     R0, #0
    BEQ     Main_Switch_To_Change_PW
    CMP     R0, #A_KEY
    BEQ     Main_Switch_To_Input
    CMP     R0, #B_KEY
    BEQ     Main_Switch_To_Output
    CMP     R0, #C_KEY
    BEQ     Main_Get_Balance
    CMP     R0, #D_KEY
    BEQ     Main_Switch_To_Detection
    CMP     R0, #HASH_KEY
    BEQ     Main_Switch_To_Locked
    POP     {R0, PC}
Main_Switch_To_Input
    MOV     R0, #INPUT_STATE_NUM
    BL      Switch_State
    MOV     R0, #AUDIO_INPUT_STATE
    BL      MP3_Play_Audio_Consts
    POP     {R0, PC}
Main_Switch_To_Output
    MOV     R0, #OUTPUT_STATE_NUM
    BL      Switch_State
    MOV     R0, #AUDIO_OUTPUT_STATE
    BL      MP3_Play_Audio_Consts
    POP     {R0, PC}
Main_Get_Balance
    MOV     R0, #AUDIO_BALANCE
    BL      MP3_Play_Audio_Consts
    BL      Get_Balance
    BL      MP3_Play_Number
    POP     {R0, PC}
Main_Switch_To_Detection
    MOV     R0, #DETECTION_STATE_NUM
    BL      Switch_State
    MOV     R0, #AUDIO_DETECTION_STATE
    BL      MP3_Play_Audio_Consts
    POP     {R0, PC}
Main_Switch_To_Change_PW
    LDR     R0, =Changing_PWD
    MOV     R1, #1
    STR     R1, [R0]
Main_Switch_To_Locked
    MOV     R0, #LOCKED_STATE_NUM
    BL      Switch_State
    MOV     R0, #AUDIO_LOCKED_STATE
    BL      MP3_Play_Audio_Consts
    POP     {R0, PC}

Input_State
    PUSH    {R0, LR}
    CMP     R0, #STAR_KEY
    BEQ     Input_Switch_To_Main
    CMP     R0, #HASH_KEY       ; Check for ENTER
    BEQ     Input_State_Enter
    CMP     R0, #9
    BGT     End_Input_State     ; ignore invalid key
    
    BL      Insert_Into_Input_Buffer    ; Returns buffer size in R0
    CMP     R0, #Input_State_Buffer_Size
    BEQ     Input_State_Process ; If full, auto-enter
End_Input_State
    POP     {R0, PC}

Input_State_Enter
    LDR     R0, =Input_Pointer
    LDR     R0, [R0]
    CMP     R0, #0
    BEQ     End_Input_State

Input_State_Process
    ; R0 contains current buffer size
    BL      Convert_Buffer_To_Decimal
    PUSH    {R0}
    BL      Process_Input_Note
    BL      Clear_State
    CMP     R0, #0
    BEQ     Input_Fail
    POP     {R0}
    MOV     R0, #AUDIO_SUCCESS
    BL      MP3_Play_Audio_Consts
    POP     {R0, PC}

Input_Fail
    POP     {R0}
    MOV     R0, #AUDIO_FAIL
    BL      MP3_Play_Audio_Consts
    POP     {R0, PC}

Input_Switch_To_Main
    BL      Switch_To_Main
    POP     {R0, PC}

; =======================
Output_State
    PUSH    {R0, LR}
    CMP     R0, #STAR_KEY
    BEQ     Output_Switch_To_Main
    CMP     R0, #HASH_KEY       ; Check for ENTER
    BEQ     Output_State_Enter
    CMP     R0, #9
    BGT     End_Output_State ; ignore invalid key
    
    BL      Insert_Into_Input_Buffer    ; Returns buffer size in R0
    CMP     R0, #Output_State_Buffer_Size
    BEQ     Output_State_Process
End_Output_State
    POP     {R0, PC}

Output_State_Enter
    LDR     R0, =Input_Pointer
    LDR     R0, [R0]
    CMP     R0, #0
    BEQ     End_Output_State

Output_State_Process
    BL      Convert_Buffer_To_Decimal
    PUSH    {R0}
    BL      Process_Withdrawal
    BL      Clear_State
    CMP     R0, #0
    BEQ     Withdraw_Fail
    POP     {R0}
    MOV     R0, #AUDIO_SUCCESS
    BL      MP3_Play_Audio_Consts
    POP     {R0, PC}

Withdraw_Fail
    POP     {R0}
    MOV     R0, #AUDIO_FAIL
    BL      MP3_Play_Audio_Consts
    POP     {R0, PC}

Output_Switch_To_Main
    BL      Switch_To_Main
    POP     {R0, PC}
; =======================
Detection_State
    PUSH    {R0, LR}
    CMP     R0, #STAR_KEY
    BEQ     Detection_Switch_To_Main
    ; TODO: Buffer Detection & MP3
    BL      Get_Banknote
    CMP     R0, #0
    BEQ     End_Detecion_State
    ; TODO: Buffer Mp3
    BL      MP3_Play_Number
End_Detecion_State
    POP     {R0, PC}
Detection_Switch_To_Main
    BL      Switch_To_Main
    POP     {R0, PC}
; =======================
Locked_State
    PUSH    {R0, R1, LR}
    CMP     R0, #9
    BGT     End_Locked_State ; ignore invalid key

    BL      Insert_Into_Input_Buffer    ; Returns buffer size in R0
    CMP     R0, #Locked_State_Buffer_Size
    BEQ     Locked_State_Full_Buffer
End_Locked_State
    POP     {R0, R1, PC}
Locked_State_Full_Buffer
    MOV     R0, #Locked_State_Buffer_Size
    BL      Convert_Buffer_To_Decimal

    LDR     R1, =PASSWORD
    LDR     R1, [R1]
    CMP     R1, R0
    BEQ     Valid_Password
        
    MOV     R0, #AUDIO_FAIL
    BL      MP3_Play_Audio_Consts

    BL      Clear_State
    POP     {R0, R1, PC}

Valid_Password
    MOV     R0, #AUDIO_SUCCESS
    BL      MP3_Play_Audio_Consts

    LDR     R0, =Changing_PWD
    LDR     R0, [R0]        ; 0 Not changing, 1 Changing PWD
    CMP     R0, #0
    BEQ     Locked_Switch_To_Main

    MOV     R0, #CHANGE_PW_STATE_NUM
    BL      Switch_State
    MOV     R0, #AUDIO_PASSWORD_CHANGE_STATE
    BL      MP3_Play_Audio_Consts
    POP     {R0, R1, PC}

Locked_Switch_To_Main
    BL      Switch_To_Main
    POP     {R0, R1, PC}

; =======================
; Change Password State
; =======================
Change_Password_State
    PUSH    {R0, R1, LR}
    CMP     R0, #9
    BGT     End_Change_PW_State ; Ignore invalid keys
    
    BL      Insert_Into_Input_Buffer
    CMP     R0, #Locked_State_Buffer_Size              ; Max 4 digits for password
    BEQ     Change_PW_Process

End_Change_PW_State
    POP     {R0, R1, PC}

Change_PW_Process
    LDR     R0, =Input_Pointer
    LDR     R0, [R0]
    BL      Convert_Buffer_To_Decimal  ; R0 = New Password

    ; Store New Password
    LDR     R1, =PASSWORD
    STR     R0, [R1]

    ; Reset Changing Flag
    LDR     R1, =Changing_PWD
    MOV     R0, #0
    STR     R0, [R1]

    ; Audio Feedback
    MOV     R0, #AUDIO_SUCCESS
    BL      MP3_Play_Audio_Consts

    BL      Switch_To_Main      ; Auto-return to Main
    POP     {R0, R1, PC}

; Input R0: Buffer Size
; Return R0: Decimal value
Convert_Buffer_To_Decimal
    PUSH    {R1-R6, LR}

    LDR     R6, =Input_Buffer      ; buffer base
    MOV     R1, #0                 ; index
    MOV     R2, #0                 ; accumulator (value)
    MOV     R5, #10

Convert_Loop
    LDR     R3, [R6, R1, LSL #2]   ; digit
    MUL     R2, R2, R5            ; value *= 10
    ADD     R2, R2, R3             ; value += digit

    ADD     R1, R1, #1
    CMP     R1, R0
    BLT     Convert_Loop

    MOV     R0, R2
    POP     {R1-R6, PC}

    END