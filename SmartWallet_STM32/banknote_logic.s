;------------------------------------------------------------------------------
; FILE: Banknote_Logic.s
; DESCRIPTION: Logic for Banknote handling
;------------------------------------------------------------------------------

        AREA    DATA_AREA, DATA, READWRITE
        ALIGN
Total_Money     DCD     0

        AREA    LOGIC_CODE, CODE, READONLY
        EXPORT  Process_Banknote_Logic
        EXPORT  Get_Total_Money
        
        ; --- IMPORTS ---
        IMPORT  Set_Motor1
        IMPORT  Set_Motor2
        IMPORT  delay_1_second      ; Import from helper_functions.s

Process_Banknote_Logic
        PUSH    {R0, R1, R2, LR}    

        CMP     R0, #0              
        BEQ     Case_Zero

        ; =========================================================
        ; CASE: NON-ZERO (Bill Detected)
        ; Run M1 + M2 for 2 Seconds -> STOP -> WAIT
        ; =========================================================
        
        ; 1. Add to Memory
        LDR     R1, =Total_Money
        LDR     R2, [R1]
        ADD     R2, R2, R0          
        STR     R2, [R1]

        ; 2. Turn ON Both Motors
        MOV     R10, #1             ; 1 = Forward
        BL      Set_Motor1          
        BL      Set_Motor2          

        ; 3. Wait 2 Seconds (Action Time)
        BL      delay_1_second
        BL      delay_1_second

        ; 4. Stop Both
        MOV     R10, #0             ; 0 = Stop
        BL      Set_Motor1
        BL      Set_Motor2
        
        ; 5. WAIT (Visual Pause)
        BL      delay_1_second
        
        B       Exit_Logic

        ; =========================================================
        ; CASE: ZERO (Nothing Detected)
        ; ACTION: STOP EVERYTHING
        ; =========================================================
Case_Zero
        ; 1. Stop Motor 1 (Belt)
        MOV     R10, #0             ; 0 = Stop
        BL      Set_Motor1
        
        ; 2. Stop Motor 2 (Sorter)
        MOV     R10, #0
        BL      Set_Motor2

        ; No delay needed here (we just stay stopped until next loop)

Exit_Logic
        POP     {R0, R1, R2, PC}


; =========================================================
; Helper: Get_Total_Money
; =========================================================
Get_Total_Money
        LDR     R1, =Total_Money
        LDR     R0, [R1]
        BX      LR

        END