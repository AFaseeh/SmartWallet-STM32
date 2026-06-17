    AREA    INPUT_CODE, CODE, READONLY
    IMPORT  Storage_Push    
    IMPORT  MP3_Play_Number
    IMPORT  Motor_In_To_Storage
    IMPORT  Note_Values_Array
    
    EXPORT  Process_Input_Note

SUPPORTED_NOTES     EQU     5

; ========================================================
; Process_Input_Note
; 1. If Valid: Adds to Storage Stack & Balance
; 2. Moves Motor
; Input: R0 Note value
; Return: R0: 0 if invalid (invalid Note/Full wallet), Note_Value if valid
; ========================================================
Process_Input_Note
    PUSH    {R2, R3, R4, LR}
    MOV     R4, #0
    LDR     R3, =Note_Values_Array

Check_Supported_Notes_loop
    CMP     R4, #SUPPORTED_NOTES
    BEQ     Invalid_Note

    LDR     R2, [R3, R4, LSL #2]
    CMP     R0, R2
    BEQ     Valid_Note

    ADD     R4, R4, #1
    B       Check_Supported_Notes_loop

Invalid_Note
    MOV     R0, #0              ; Invalid Note
    POP     {R2, R3, R4, PC}

Valid_Note 
    MOV     R4, R0                      ; Save Note Value
    ; 2. Push to Storage Stack
    BL      Storage_Push
    CMP     R0, #0                      ; Check if Push failed (Full)
    BEQ     Input_Full
    
    ; 3. Move Motor (In -> Storage)
    BL      Motor_In_To_Storage
    
    MOV     R0, R4                      ; Return Note Value
    POP     {R2, R3, R4, PC}

Input_Full
    ; Handle Stack Full
    ; MP3_AUDIO: Wallet is full
    MOV     R0, #0
    POP     {R2, R3, R4, PC}

    END