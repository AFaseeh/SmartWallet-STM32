	AREA    LOGIC_CODE, CODE, READONLY
    GET     Notes_Definitions.s
    EXPORT  Identify_Banknote
    EXPORT  Get_Banknote
    
    IMPORT  TCS_Read_CRGB

DIVISOR_NUM     EQU     10000

; ========================================================
; Get_Banknote
; Returns: R0 = Result Code (0, 20, 50, ..)
; ========================================================
Get_Banknote
    PUSH {LR}
    BL TCS_Read_CRGB
    BL Identify_Banknote
    POP {PC}

; ========================================================
; Identify_Banknote
; Inputs:  R0=Clear, R1=Red, R2=Green, R3=Blue
; Returns: R0 = Result Code (0, 20, 50)
; ========================================================
Identify_Banknote
    PUSH    {R4, LR}       ; Push R4 to align stack to 8 bytes

    ; 1. Filter out Darkness / Empty Sensor
    CMP     R0, #100
    BLO     Return_Nothing

    ; 2. Normalize Colors (Converts R1,R2,R3 to Basis Points 0-10000)
    BL      Normalize_Colors

    ; 3. Check 50 LE (Front & Back)
    ;BL      Check_50_Front
    ;CMP     R0, #1
    ;BEQ     Return_50

    BL      Check_50_Back
    CMP     R0, #1
    BEQ     Return_50

    ; 4. Check 20 LE (Front & Back)
    BL      Check_20_Front
    CMP     R0, #1
    BEQ     Return_20

    BL      Check_20_Back
    CMP     R0, #1
    BEQ     Return_20
	
    BL      Check_10_Front
    CMP     R0, #1
    BEQ     Return_10
	BL      Check_10_Back
    CMP     R0, #1
    BEQ     Return_10

    ; No Match found
    B       Return_Nothing

Return_50
    MOV     R0, #50
    POP     {R4, PC}

Return_20
    MOV     R0, #20
    POP     {R4, PC}
	
Return_10
    MOV     R0, #10
    POP     {R4, PC}

Return_Nothing
    MOV     R0, #0
    POP     {R4, PC}
; ========================================================
; Normalize_Colors
; Result = (Color * 10000) / Clear
; Inputs: R0=Clear, R1=Red, R2=Green, R3=Blue
; Output: R1, R2, R3 updated to 0-10000 scale
; ========================================================
Normalize_Colors
    PUSH    {R4, LR}

    CMP     R0, #0          ; Prevent divide by zero
    BEQ     Norm_Fail
    MOV     R4, R0          ; Save Clear value in R4

    ; --- Calculate Red % ---
    MOV     R0, R1          ; Move Red to R0
    MOVW    R1, #DIVISOR_NUM
    MUL     R0, R0, R1      ; Red * 10000
    UDIV    R1, R0, R4      ; Divide by Clear

    ; --- Calculate Green % ---
    MOV     R0, R2
    MOVW    R2, #DIVISOR_NUM
    MUL     R0, R0, R2
    UDIV    R2, R0, R4

    ; --- Calculate Blue % ---
    MOV     R0, R3
    MOVW    R3, #DIVISOR_NUM
    MUL     R0, R0, R3
    UDIV    R3, R0, R4

    B       Norm_End

Norm_Fail
    MOV     R1, #0
    MOV     R2, #0
    MOV     R3, #0
Norm_End
    POP     {R4, PC}

; ========================================================
; Check Routines (Returns R0=1 if Match, 0 if Fail)
; ========================================================

Check_50_Front
    PUSH    {LR}
    ; Check Red
    MOVW    R12, #N50_F_R_MIN   ; Load large constant to R12
    CMP     R1, R12             ; Compare Register vs Register
    BLO     Fail_50F
    MOVW    R12, #N50_F_R_MAX
    CMP     R1, R12
    BHI     Fail_50F
    
    ; Check Green
    MOVW    R12, #N50_F_G_MIN
    CMP     R2, R12
    BLO     Fail_50F
    MOVW    R12, #N50_F_G_MAX
    CMP     R2, R12
    BHI     Fail_50F
    
    ; Check Blue
    MOVW    R12, #N50_F_B_MIN
    CMP     R3, R12
    BLO     Fail_50F
    MOVW    R12, #N50_F_B_MAX
    CMP     R3, R12
    BHI     Fail_50F
    
    MOV     R0, #1          ; Match!
    POP     {PC}
Fail_50F
    MOV     R0, #0
    POP     {PC}

Check_50_Back
    PUSH    {LR}
    ; Check Red
    MOVW    R12, #N50_B_R_MIN
    CMP     R1, R12
    BLO     Fail_50B
    MOVW    R12, #N50_B_R_MAX
    CMP     R1, R12
    BHI     Fail_50B
    
    ; Check Green
    MOVW    R12, #N50_B_G_MIN
    CMP     R2, R12
    BLO     Fail_50B
    MOVW    R12, #N50_B_G_MAX
    CMP     R2, R12
    BHI     Fail_50B
    
    ; Check Blue
    MOVW    R12, #N50_B_B_MIN
    CMP     R3, R12
    BLO     Fail_50B
    MOVW    R12, #N50_B_B_MAX
    CMP     R3, R12
    BHI     Fail_50B
    
    MOV     R0, #1
    POP     {PC}
Fail_50B
    MOV     R0, #0
    POP     {PC}

Check_20_Front
    PUSH    {LR}
    ; Check Red
    MOVW    R12, #N20_F_R_MIN
    CMP     R1, R12
    BLO     Fail_20F
    MOVW    R12, #N20_F_R_MAX
    CMP     R1, R12
    BHI     Fail_20F
    
    ; Check Green
    MOVW    R12, #N20_F_G_MIN
    CMP     R2, R12
    BLO     Fail_20F
    MOVW    R12, #N20_F_G_MAX
    CMP     R2, R12
    BHI     Fail_20F
    
    ; Check Blue
    MOVW    R12, #N20_F_B_MIN
    CMP     R3, R12
    BLO     Fail_20F
    MOVW    R12, #N20_F_B_MAX
    CMP     R3, R12
    BHI     Fail_20F
    
    MOV     R0, #1
    POP     {PC}
Fail_20F
    MOV     R0, #0
    POP     {PC}

Check_20_Back
    PUSH    {LR}
    ; Check Red
    MOVW    R12, #N20_B_R_MIN
    CMP     R1, R12
    BLO     Fail_20B
    MOVW    R12, #N20_B_R_MAX
    CMP     R1, R12
    BHI     Fail_20B
    
    ; Check Green
    MOVW    R12, #N20_B_G_MIN
    CMP     R2, R12
    BLO     Fail_20B
    MOVW    R12, #N20_B_G_MAX
    CMP     R2, R12
    BHI     Fail_20B
    
    ; Check Blue
    MOVW    R12, #N20_B_B_MIN
    CMP     R3, R12
    BLO     Fail_20B
    MOVW    R12, #N20_B_B_MAX
    CMP     R3, R12
    BHI     Fail_20B
    
    MOV     R0, #1
    POP     {PC}
Fail_20B
    MOV     R0, #0
    POP     {PC}


Check_10_Front
    PUSH    {LR}
    ; Check Red
    MOVW    R12, #N10_F_R_MIN   ; Load large constant to R12
    CMP     R1, R12             ; Compare Register vs Register
    BLO     Fail_10F
    MOVW    R12, #N10_F_R_MAX
    CMP     R1, R12
    BHI     Fail_10F
    
    ; Check Green
    MOVW    R12, #N10_F_G_MIN
    CMP     R2, R12
    BLO     Fail_10F
    MOVW    R12, #N10_F_G_MAX
    CMP     R2, R12
    BHI     Fail_10F
    
    ; Check Blue
    MOVW    R12, #N10_F_B_MIN
    CMP     R3, R12
    BLO     Fail_10F
    MOVW    R12, #N10_F_B_MAX
    CMP     R3, R12
    BHI     Fail_10F
    
    MOV     R0, #1          ; Match!
    POP     {PC}
Fail_10F
    MOV     R0, #0
    POP     {PC}

Check_10_Back
    PUSH    {LR}
    ; Check Red
    MOVW    R12, #N10_B_R_MIN
    CMP     R1, R12
    BLO     Fail_10B
    MOVW    R12, #N10_B_R_MAX
    CMP     R1, R12
    BHI     Fail_10B
    
    ; Check Green
    MOVW    R12, #N10_B_G_MIN
    CMP     R2, R12
    BLO     Fail_10B
    MOVW    R12, #N10_B_G_MAX
    CMP     R2, R12
    BHI     Fail_10B
    
    ; Check Blue
    MOVW    R12, #N10_B_B_MIN
    CMP     R3, R12
    BLO     Fail_10B
    MOVW    R12, #N10_B_B_MAX
    CMP     R3, R12
    BHI     Fail_10B
    
    MOV     R0, #1
    POP     {PC}
Fail_10B
    MOV     R0, #0
    POP     {PC}

    END