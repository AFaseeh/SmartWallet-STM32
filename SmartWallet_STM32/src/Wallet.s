    AREA    WALLET_DATA, DATA, READWRITE
STACK_CAPACITY  EQU     20
SUPPORTED_NOTES EQU     5
Total_Balance   DCD     0

; Stacks (STACK_CAPACITY elements * 4 bytes)
Storage_Stack   SPACE   STACK_CAPACITY*4
Garbage_Stack   SPACE   STACK_CAPACITY*4

; Stack Indices (0 = Empty, otherwise = item)
Storage_Top     DCD     0
Garbage_Top     DCD     0

; Frequency Map: Index 0=10, 1=20, 2=50, 3=100, 4=200
Note_Freq_Map   DCD     0, 0, 0, 0, 0   ; 5 words initialized to 0

    AREA    WALLET_CONSTANTS, DATA, READONLY
Note_Values_Array   DCD     10, 20, 50, 100, 200    ; Supported Notes

    AREA    WALLET_STACKS, CODE, READONLY
    EXPORT  Wallet_Init
    EXPORT  Get_Balance
    EXPORT  Note_Freq_Map
    EXPORT  Note_Values_Array
    EXPORT  Value_To_Index

    ; --- Storage Operations ---
    EXPORT  Storage_Push
    EXPORT  Storage_Pop
    EXPORT  Storage_Peek
    EXPORT  Storage_Is_Empty
    
    ; --- Garbage Operations ---
    EXPORT  Garbage_Push
    EXPORT  Garbage_Pop
    EXPORT  Garbage_Is_Empty

; =========================================================================
; Wallet Initialization
; Resets Balance, Stack Pointers, and Frequency Map to 0
; =========================================================================
Wallet_Init
    PUSH    {R0, R1, R2, LR}
    MOV     R1, #0
    
    ; 1. Reset Total Balance
    LDR     R0, =Total_Balance
    STR     R1, [R0]
    
    ; 2. Reset Stack Indices
    LDR     R0, =Storage_Top
    STR     R1, [R0]
    LDR     R0, =Garbage_Top
    STR     R1, [R0]
    
    ; 3. Reset Frequency Map (5 words)
    LDR     R0, =Note_Freq_Map
    MOV     R2, #SUPPORTED_NOTES
Init_Map_Loop
    STR     R1, [R0], #4        ; Store 0 and increment address by 4
    SUBS    R2, R2, #1
    BNE     Init_Map_Loop
    
    POP     {R0, R1, R2, PC}
Get_Balance
    LDR R0, =Total_Balance
    LDR R0, [R0]
    BX  LR

; =========================================================================
; STORAGE WRAPPERS
; =========================================================================
Storage_Push
    PUSH    {R1, R2, R3, LR}
    MOV     R3, R0      ; Save Note Value

    LDR     R1, =Storage_Stack
    LDR     R2, =Storage_Top
    BL      Stack_Push_Generic

    CMP     R0, #1              ; Success?
    BNE     SP_Fail
    
    ; Add to Balance
    LDR     R1, =Total_Balance
    LDR     R2, [R1]
    ADD     R2, R2, R3
    STR     R2, [R1]

    ; Update Frequency Map (Increment)
    MOV     R0, R3
    MOV     R1, #1              ; Add 1
    BL      Update_Freq_Map
    
    MOV     R0, #1              ; Return Success
    POP     {R1, R2, R3, PC}

SP_Fail
    MOV     R0, #0
    POP     {R1, R2, R3, PC}

Storage_Pop
    PUSH    {R1, R2, R3, LR}
    LDR     R1, =Storage_Stack
    LDR     R2, =Storage_Top
    BL      Stack_Pop_Generic

    CMP     R0, #-1             ; Empty?
    BEQ     S_Pop_Exit
    
    ; Subtract from Balance
    LDR     R1, =Total_Balance
    LDR     R2, [R1]
    SUB     R2, R2, R0
    STR     R2, [R1]

    ; Update Frequency Map (Decrement)
    MOV     R1, #-1             ; Subtract 1
    BL      Update_Freq_Map

S_Pop_Exit
    POP     {R1, R2, R3, PC}

Storage_Peek
    PUSH    {R1, R2, R3, LR}
    LDR     R1, =Storage_Stack
    LDR     R2, =Storage_Top
    BL      Stack_Peek_Generic
    POP     {R1, R2, R3, PC}

Storage_Is_Empty
    PUSH    {R2, LR}
    LDR     R2, =Storage_Top
    BL      Stack_Is_Empty_Generic
    POP     {R2, PC}

; =========================================================================
; FREQUENCY MAP HELPERS
; =========================================================================
; Input: R0 = Note Value (10, 20...)
Get_Note_Freq
    PUSH    {R1, LR}
    BL      Value_To_Index      ; Returns R0 = Index (0-4) or -1
    CMP     R0, #-1
    BEQ     Get_Freq_Exit_Fail
        
    LDR     R1, =Note_Freq_Map
    LDR     R0, [R1, R0, LSL #2]        ; Load Count
    POP     {R1, PC}

Get_Freq_Exit_Fail
    MOV     R0, #0
    POP     {R1, PC}

; Input: R0 = Note Value (10, 20...), R1 = Increment Amount (+1 or -1)
Update_Freq_Map
    PUSH    {R0, R1, R2, R3, R4, LR}
    BL      Value_To_Index      ; Returns R0 = Index (0-4) or -1
    CMP     R0, #-1
    BEQ     Update_Exit
    
    LDR     R2, =Note_Freq_Map
    LSL     R3, R0, #2          ; Offset = Index * 4
    LDR     R4, [R2, R3]        ; Load Count
    ADD     R4, R4, R1          ; Add Increment (or subtract)
    STR     R4, [R2, R3]        ; Store Back
    
Update_Exit
    POP     {R0, R1, R2, R3, R4, PC}

; Helper: Convert Value (10,20..) to Index (0,1..)
; Input: R0 = Value, Output: R0 = Index (-1 if invalid input)
Value_To_Index
    PUSH    {LR}
    CMP     R0, #10
    BEQ     Return_0
    CMP     R0, #20
    BEQ     Return_1
    CMP     R0, #50
    BEQ     Return_2
    CMP     R0, #100
    BEQ     Return_3
    CMP     R0, #200
    BEQ     Return_4
    MOV     R0, #-1
    POP     {PC}
Return_0 
    MOV R0, #0
    POP {PC}
Return_1 
    MOV R0, #1
    POP {PC}
Return_2 
    MOV R0, #2
    POP {PC}
Return_3 
    MOV R0, #3
    POP {PC}
Return_4 
    MOV R0, #4
    POP {PC}

; =========================================================================
; GARBAGE WRAPPERS
; =========================================================================
Garbage_Push
    PUSH    {R1, R2, R3, LR}
    LDR     R1, =Garbage_Stack
    LDR     R2, =Garbage_Top
    BL      Stack_Push_Generic
    POP     {R1, R2, R3, PC}

Garbage_Pop
    PUSH    {R1, R2, R3, LR}
    LDR     R1, =Garbage_Stack
    LDR     R2, =Garbage_Top
    BL      Stack_Pop_Generic
    POP     {R1, R2, R3, PC}

Garbage_Is_Empty
    PUSH    {R2, LR}
    LDR     R2, =Garbage_Top
    BL      Stack_Is_Empty_Generic
    POP     {R2, PC}

; =========================================================================
; GENERIC INTERNAL FUNCTIONS (Private)
; =========================================================================

Stack_Push_Generic
    ; R0=Val, R1=StackBase, R2=TopAddr
    PUSH    {R3, LR}
    LDR     R3, [R2]            ; Load Top Index
    CMP     R3, #STACK_CAPACITY
    BGE     Push_Full
    STR     R0, [R1, R3, LSL #2] ; Store R0 in Base + (Top) * 4 bytes
    ADD     R3, R3, #1
    STR     R3, [R2]            ; Update Top
    MOV     R0, #1              ; Success
    POP     {R3,PC}
Push_Full
    MOV     R0, #0
    POP     {R3, PC}

Stack_Pop_Generic
    ; R1=StackBase, R2=TopAddr -> Returns R0 (-1 if empty)
    PUSH    {R3, LR}
    LDR     R3, [R2]
    CMP     R3, #0
    BEQ     Pop_Empty
    SUB     R3, R3, #1
    STR     R3, [R2]
    LDR     R0, [R1, R3, LSL #2]
    POP     {R3, PC}
Pop_Empty
    MOV     R0, #-1
    POP     {R3, PC}

Stack_Peek_Generic
    ; R1=StackBase, R2=TopAddr -> Returns R0
    PUSH    {R3, LR}
    LDR     R3, [R2]
    CMP     R3, #0
    BEQ     Peek_Empty
    SUB     R3, R3, #1
    LDR     R0, [R1, R3, LSL #2]
    POP     {R3, PC}
Peek_Empty
    MOV     R0, #-1
    POP     {R3, PC}

Stack_Is_Empty_Generic
    ; R2=TopAddr -> Returns R0=1 (Empty) or 0 (Not Empty)
    LDR     R0, [R2]
    CMP     R0, #0
    ITE     EQ
    MOVEQ   R0, #1
    MOVNE   R0, #0
    BX      LR

    END