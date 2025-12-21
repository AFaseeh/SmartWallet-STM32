    AREA    OUTPUT_DATA, DATA, READWRITE
    ALIGN
; Stores how many of each note we need to dispense (Index 0=10...4=200)
Target_Withdraw_Map     DCD     0, 0, 0, 0, 0   

    AREA    OUTPUT_CODE, CODE, READONLY
    
    ; --- Imports from Wallet Logic/Data ---
    IMPORT  Get_Balance
    IMPORT  Note_Freq_Map       ; [Count10, Count20, Count50, Count100, Count200]
    IMPORT  Note_Values_Array   ; [10, 20, 50, 100, 200]
    
    ; Wrappers
    IMPORT  Storage_Pop         ; Auto-Subtracts Balance
    IMPORT  Storage_Push        ; Auto-Adds Balance
    IMPORT  Storage_Peek
    IMPORT  Storage_Is_Empty
    
    IMPORT  Garbage_Push
    IMPORT  Garbage_Pop
    IMPORT  Garbage_Is_Empty
    
    IMPORT  Value_To_Index
    
    ; --- Motor Interface ---
    IMPORT  Motor_Storage_To_Out
    IMPORT  Motor_Storage_To_Garbage
    IMPORT  Motor_Garbage_To_Storage
    
    EXPORT  Process_Withdrawal

; ========================================================
; Process_Withdrawal
; Inputs: R0 = Amount to Withdraw
; Returns: R0 = 1 (Success), 0 (Fail)
; Logic:
;   1. PLANNING (Counters Only): 
;      - Calculate notes needed using Greedy + TopUp.
;      - Track counts in Target_Withdraw_Map.
;   2. EXECUTION: 
;      - Pop stack.
;      - If (Target_Map[Note] > 0) -> Output, Target_Map[Note]--.
;      - Else -> Garbage.
; ========================================================
Process_Withdrawal
    PUSH    {R4-R11, LR}        
    MOV     R4, R0              ; R4 = Remaining Amount Needed
    
    ; --- 1. PRE-CHECK BALANCE ---
    BL      Get_Balance
    CMP     R0, R4
    BLT     Withdraw_Fail

    ; --- 2. CLEAR TARGET MAP ---
    LDR     R1, =Target_Withdraw_Map
    MOV     R0, #0
    STR     R0, [R1, #0]
    STR     R0, [R1, #4]
    STR     R0, [R1, #8]
    STR     R0, [R1, #12]
    STR     R0, [R1, #16]

    MOV     R8, #0   ; R8 = Total notes to dispense

    ; --- 3. PLANNING PHASE 1: GREEDY FILL (High -> Low) ---
    ; Iterate Note_Value Index 4 (200) down to 0 (10)
    MOV     R5, #4              ; R5 = Note_Value Index
    LDR     R9, =Target_Withdraw_Map
    LDR     R10, =Note_Values_Array
    LDR     R11, =Note_Freq_Map

Plan_Greedy_Loop
    CMP     R4, #0
    BLE     Check_Needs_TopUp   ; If R4 <= 0, we are done/full
    
    CMP     R5, #-1
    BEQ     Check_Needs_TopUp   ; Finished greedy pass

    ; Load Value (e.g. 200)
    LDR     R0, [R10, R5, LSL #2]
    
    ; Check Availability (Freq - Target > 0?)
    LDR     R1, [R11, R5, LSL #2]   ; Total Owned
    LDR     R2, [R9, R5, LSL #2]   ; Already Planned
    SUBS    R3, R1, R2              ; R3 = Available Unused
    CMP     R3, #0
    BLE     Next_Greedy_Note_Value       ; None left
    
    ; Check if Needed >= Value
    CMP     R4, R0
    BLT     Next_Greedy_Note_Value       ; Needed is smaller than note
    
    ; TAKE NOTE
    SUB     R4, R4, R0              ; Remaining -= Value
    ADD     R2, R2, #1              ; Planned++
    STR     R2, [R9, R5, LSL #2]    ; Update Map
    ADD     R8, R8, #1
    
    B       Plan_Greedy_Loop        ; Stay on same note_Value (take multiple)

Next_Greedy_Note_Value
    SUB     R5, R5, #1
    B       Plan_Greedy_Loop


    ; --- 4. PLANNING PHASE 2: TOP UP (Low -> High) ---
    ; If R4 > 0, we need more notes to reach ceiling.
Check_Needs_TopUp
    CMP     R4, #0
    BLE     Execution_Loop         ; Target reached or exceeded.

TopUp_Loop
    ; Start from Smallest (0) to Largest (4)
    MOV     R5, #0                  

TopUp_Scan
    CMP     R5, #5
    BEQ     Withdraw_Fail           ; Scanned all, nothing available to fill gap.

    ; Load Value
    LDR     R0, [R10, R5, LSL #2]
    
    ; Check Availability
    LDR     R1, [R11, R5, LSL #2]   ; Total
    LDR     R2, [R9, R5, LSL #2]    ; Planned
    SUBS    R3, R1, R2              ; Available
    CMP     R3, #0
    BLE     Next_TopUp_Note_Value        ; None left
    
    ; TAKE NOTE (Smallest available)
    SUB     R4, R4, R0              ; Remaining -= Value
    ADD     R2, R2, #1              ; Planned++
    STR     R2, [R9, R5, LSL #2]    ; Update Map
    ADD     R8, R8, #1
    
    ; Check if satisfied
    CMP     R4, #0
    BLE     Execution_Loop         ; Done!
    
    ; If still need more, restart scan from 0 (Greedy Smallest)
    B       Check_Needs_TopUp

Next_TopUp_Note_Value
    ADD     R5, R5, #1
    B       TopUp_Scan


    ; --- 5. EXECUTION PHASE (Stack -> Out/Garbage) ---
Execution_Loop
    CMP     R8, #0              ; Stop if no more notes are needed
    BEQ     Restore_Garbage
    
    BL      Storage_Is_Empty    ; Safety check
    CMP     R0, #1
    BEQ     Restore_Garbage

    ; Pop Note (Subtracts Balance automatically)
    BL      Storage_Pop         ; R0 = Note Value
    MOV     R7, R0              ; Save Value
    
    ; Identify Note_Value Index
    BL      Value_To_Index      ; R0 = Index (0-4)
    
    ; Check Target Map
    LDR     R2, [R9, R0, LSL #2] ; Load Count Needed
    
    CMP     R2, #0
    BGT     Keep_Note
    
    ; --- GARBAGE (Not needed) ---
    ; Note: Storage_Pop removed it from Balance. 
    ; It will be added back when moved Garbage->Storage later.
    MOV     R0, R7
    BL      Garbage_Push
    BL      Motor_Storage_To_Garbage
    B       Execution_Loop

Keep_Note
    ; --- OUTPUT (Needed) ---
    SUB     R2, R2, #1          ; Decrement count needed
    STR     R2, [R9, R0, LSL #2]
    SUB     R8, R8, #1          ; Decrement Total needed

    BL      Motor_Storage_To_Out
    ; Balance was already subtracted by Storage_Pop, which is correct for Output.
    B       Execution_Loop

    ; --- 6. RESTORE PHASE ---
Restore_Garbage
    BL      Garbage_Is_Empty
    CMP     R0, #1
    BEQ     Withdraw_Success
    
    BL      Garbage_Pop         ; Pop from Garbage
    BL      Storage_Push        ; Push to Storage (Adds back to Balance)
    BL      Motor_Garbage_To_Storage
    B       Restore_Garbage

Withdraw_Success
    MOV     R0, #1
    POP     {R4-R11, PC}

Withdraw_Fail
    MOV     R0, #0
    POP     {R4-R11, PC}

    END