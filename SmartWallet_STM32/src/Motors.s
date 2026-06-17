    AREA    MOTOR_CODE, CODE, READONLY
    ENTRY
    EXPORT  Motor_Init
    EXPORT  Motor_In_To_Storage
    EXPORT  Motor_Storage_To_Garbage
    EXPORT  Motor_Storage_To_Out
    EXPORT  Motor_Garbage_To_Storage

Motor_In_To_Storage
    PUSH    {R0, LR}
    BL      input_money
    POP     {R0, PC}

Motor_Storage_To_Garbage
    PUSH    {R0, LR}
    BL      storage_to_garbage
    POP     {R0, PC}

Motor_Storage_To_Out
    PUSH    {R0, LR}
    BL      output_money
    POP     {R0, PC}

Motor_Garbage_To_Storage
    PUSH    {R0, LR}
    BL      garbage_to_storage
    POP     {R0, PC}

;------------------------------------------------------------------------------
; FILE: Banknote_System_Merged.s
; DESCRIPTION: Mechanical Motor Actions (Input, Output, Garbage)
;
; HARDWARE MAPPING:
;   Motor 1 (Belt):    PB12 (Dir), PC13 (Enable)
;   Motor 2 (Sorter):  PB13 (Dir), PB14 (Enable)
;   Motor 3 (Aux):     PB15 (Dir), PB10 (Enable)
;   Motor 4:           PA0 (Dir), PA1 (Enable)
;   Motor 5:           PA6 (Dir), PA7 (Enable)
;------------------------------------------------------------------------------

; =============================================================================
; 1. CONSTANTS & DEFINITIONS
; =============================================================================

; --- Register Addresses ---
RCC_BASE        EQU     0x40023800
RCC_AHB1ENR     EQU     RCC_BASE + 0x30

GPIOB_BASE      EQU     0x40020400
GPIOB_MODER     EQU     GPIOB_BASE + 0x00
GPIOB_BSRR      EQU     GPIOB_BASE + 0x18

GPIOC_BASE      EQU     0x40020800
GPIOC_MODER     EQU     GPIOC_BASE + 0x00
GPIOC_BSRR      EQU     GPIOC_BASE + 0x18

GPIOA_BASE      EQU     0x40020000
GPIOA_MODER     EQU     GPIOA_BASE + 0x00
GPIOA_BSRR      EQU     GPIOA_BASE + 0x18

; --- Pin Bitmasks ---
; Motor 1 (Belt)
M1_DIR_SET      EQU     (1 << 12)       ; PB12
M1_DIR_RST      EQU     (1 << 28)
M1_EN_SET       EQU     (1 << 13)       ; PC13
M1_EN_RST       EQU     (1 << 29)

; Motor 2 (Sorter)
M2_DIR_SET      EQU     (1 << 13)       ; PB13
M2_DIR_RST      EQU     (1 << 29)
M2_EN_SET       EQU     (1 << 14)       ; PB14
M2_EN_RST       EQU     (1 << 30)

; Motor 3 (Aux/Garbage)
M3_DIR_SET      EQU     (1 << 15)       ; PB15
M3_DIR_RST      EQU     (1 << 31)
M3_EN_SET       EQU     (1 << 10)       ; PB10
M3_EN_RST       EQU     (1 << 26)

; Motor 4
M4_DIR_SET      EQU     (1 << 0)        ; PA0
M4_DIR_RST      EQU     (1 << 16)
M4_EN_SET       EQU     (1 << 1)        ; PA1
M4_EN_RST       EQU     (1 << 17)

; Motor 5
M5_DIR_SET      EQU     (1 << 6)        ; PA6
M5_DIR_RST      EQU     (1 << 22)
M5_EN_SET       EQU     (1 << 7)        ; PA7
M5_EN_RST       EQU     (1 << 23)

; =============================================================================
; 3. UTILITY FUNCTIONS
; =============================================================================

; ---------------------------------------------------------
; Function: delay_motor
; Description: Creates approximately 1 second delay
;              Assuming 16MHz clock, adjust loop count as needed
; ---------------------------------------------------------
delay_motor
    PUSH    {R0, R1, LR}

    LDR     R0, =16000      ; outer loop


delay_outer
    MOV     R1, #1000
delay_inner
    SUBS    R1, R1, #1
    BNE     delay_inner
    SUBS    R0, R0, #1
    BNE     delay_outer

    POP     {R0, R1, PC}
Delay_700ms
    PUSH    {R0, R1, LR}
    LDR     R0, =1800000   ; loop count for ~700 ms @ 72 MHz
Delay_700ms_Loop
    SUBS    R0, R0, #1
    BNE     Delay_700ms_Loop
    POP     {R0, R1, PC}
    

; =============================================================================
; 4. HIGH-LEVEL ACTION FUNCTIONS
; =============================================================================

; ---------------------------------------------------------
; Function: input_money
; Description: Activates M1 (Belt) and M2 (Sorter) Forward
;              to pull the bill into the system.
; ---------------------------------------------------------
input_money
    PUSH    {R10, LR}           

    BL      stopall
    ; Turn ON Forward
    MOV     R10, #1            ; 1 = Forward
    BL      Set_Motor1
    BL      delay_motor  
    BL      Set_Motor2

    ; Wait for action
    BL      Delay_700ms      

    ; Turn OFF
    MOV     R10, #0             ; 0 = Stop
        
    BL      Set_Motor2 
    BL 		delay_motor
    BL      Set_Motor1        		

    POP     {R10, PC}           

stopall
    PUSH    {R10, LR}           

    ; Turn ON Forward
    MOV     R10, #0            ; stopall
    BL      Set_Motor1
    BL      Set_Motor2
    BL      Set_Motor3
    BL      Set_Motor4
    BL      Set_Motor5

    ; Wait for action
    BL      delay_motor      

            

    POP     {R10, PC}      
; ---------------------------------------------------------
; Function: output_money
; Description: Activates M1 and M3 Reverse to dispense money.
; ---------------------------------------------------------
output_money
    PUSH    {R10, LR}           
    BL      stopall
    ; Turn ON Reverse
    MOV     R10, #2             ; 2 = Reverse
    BL      Set_Motor1
    MOV     R10, #2
    BL      delay_motor
    BL      Set_Motor3

    ; Wait
    BL      Delay_700ms      

    ; Turn OFF
    MOV     R10, #0             ; 0 = Stop
    BL      Set_Motor3   
    BL      delay_motor		
    BL      Set_Motor1          

    POP     {R10, PC}           


; ---------------------------------------------------------
; Function: storage_to_garbage
; Description: Moves items from storage to garbage (M1+M3 FWD).
; ---------------------------------------------------------
storage_to_garbage
    PUSH    {R10, LR}           
    BL      stopall
    ; Turn ON Forward
    MOV     R10, #1             
    BL      Set_Motor4
    BL      delay_motor
    BL      Set_Motor3

    ; Wait
    BL      Delay_700ms      

    ; Turn OFF
    MOV     R10, #0             
    BL      Set_Motor3    
    BL      delay_motor		
    BL      Set_Motor4          

    POP     {R10, PC}           


; ---------------------------------------------------------
; Function: garbage_to_storage
; Description: Retrieves items from garbage (M1+M3 REV).
; ---------------------------------------------------------
garbage_to_storage
    PUSH    {R10, LR}           
    BL      stopall
    ; Turn ON Reverse
    MOV     R10, #2             
    BL      Set_Motor4
    BL      delay_motor
    BL      Set_Motor5

    ; Wait
    BL      Delay_700ms      

    ; Turn OFF
    MOV     R10, #0             
    BL      Set_Motor5   
    BL      delay_motor		
    BL      Set_Motor4       

    POP     {R10, PC}           


; =============================================================================
; 5. LOW-LEVEL MOTOR DRIVERS
; =============================================================================

; ---------------------------------------------------------
; Function: Motor_Init
; Description: Init GPIOB and GPIOC for M1, M2, M3
; ---------------------------------------------------------
Motor_Init
    PUSH    {R0, R1, R2, LR}

    ; 1. Enable GPIOA, GPIOB and GPIOC Clocks
    LDR     R0, =RCC_AHB1ENR
    LDR     R1, [R0]
    ORR     R1, R1, #0x07       ; Enable Port A, Port B and Port C
    STR     R1, [R0]

    ; 2. Configure GPIOB Pins (PB10, PB12-15) to Output
    LDR     R0, =GPIOB_MODER
    LDR     R1, [R0]
    LDR     R2, =0xFF300000     ; Clear PB12-15 and PB10
    BIC     R1, R1, R2      
    LDR     R2, =0x55100000     ; Set Output
    ORR     R1, R1, R2
    STR     R1, [R0]

    ; 3. Configure GPIOC Pin (PC13) to Output
    LDR     R0, =GPIOC_MODER
    LDR     R1, [R0]
    BIC     R1, R1, #(3 << 26)  ; Clear bits [27:26]
    ORR     R1, R1, #(1 << 26)  ; Set Output
    STR     R1, [R0]

    ; 4. Configure GPIOA Pins (PA0, PA1, PA6, PA7) to Output
    LDR     R0, =GPIOA_MODER
    LDR     R1, [R0]
    LDR     R2, =0x0000F00F     ; Clear PA0, PA1, PA6, PA7
    BIC     R1, R1, R2      
    LDR     R2, =0x00005005     ; Set Output
    ORR     R1, R1, R2
    STR     R1, [R0]

    BL      stopall

    POP     {R0, R1, R2, PC}

; ---------------------------------------------------------
; Set_Motor1 (input\output) - PB12(Dir), PC13(En)
; ---------------------------------------------------------
Set_Motor1
    PUSH    {R1, R2, LR}        
    LDR     R1, =GPIOB_BSRR     
    LDR     R2, =GPIOC_BSRR     
    CMP     R10, #0
    BEQ     M1_Stop
    CMP     R10, #1
    BEQ     M1_Fwd
    CMP     R10, #2
    BEQ     M1_Rev
    B       M1_Exit
M1_Stop LDR     R3, =M1_EN_RST      
    STR     R3, [R2]            
    B       M1_Exit
M1_Fwd  LDR     R3, =M1_DIR_SET     
    STR     R3, [R1]            
    LDR     R3, =M1_EN_SET      
    STR     R3, [R2]            
    B       M1_Exit
M1_Rev  LDR     R3, =M1_DIR_RST     
    STR     R3, [R1]            
    LDR     R3, =M1_EN_SET      
    STR     R3, [R2]            
    B       M1_Exit
M1_Exit POP     {R1, R2, PC}

; ---------------------------------------------------------
; Set_Motor2 (input/storage) - PB13(Dir), PB14(En)
; ---------------------------------------------------------
Set_Motor2
    LDR     R2, =GPIOB_BSRR
    CMP     R10, #0
    BEQ     M2_Stop
    CMP     R10, #1
    BEQ     M2_Fwd
    CMP     R10, #2
    BEQ     M2_Rev
    BX      LR
M2_Stop LDR     R1, =M2_EN_RST
    STR     R1, [R2]
    BX      LR
M2_Fwd  LDR     R1, =(M2_DIR_SET :OR: M2_EN_SET)
    STR     R1, [R2]
    BX      LR
M2_Rev  LDR     R1, =(M2_DIR_RST :OR: M2_EN_SET)
    STR     R1, [R2]
    BX      LR

; ---------------------------------------------------------
; Set_Motor3 (middle) - PB15(Dir), PB10(En)
; ---------------------------------------------------------
Set_Motor3
    LDR     R2, =GPIOB_BSRR
    CMP     R10, #0
    BEQ     M3_Stop
    CMP     R10, #1
    BEQ     M3_Fwd
    CMP     R10, #2
    BEQ     M3_Rev
    BX      LR
M3_Stop LDR     R1, =M3_EN_RST
    STR     R1, [R2]
    BX      LR
M3_Fwd  LDR     R1, =(M3_DIR_SET :OR: M3_EN_SET)
    STR     R1, [R2]
    BX      LR
M3_Rev  LDR     R1, =(M3_DIR_RST :OR: M3_EN_SET)
    STR     R1, [R2]
    BX      LR

; ---------------------------------------------------------
; Set_Motor4(sto\garbage) - PA0(Dir), PA1(En)
; ---------------------------------------------------------
Set_Motor4
    LDR     R2, =GPIOA_BSRR
    CMP     R10, #0
    BEQ     M4_Stop
    CMP     R10, #1
    BEQ     M4_Fwd
    CMP     R10, #2
    BEQ     M4_Rev
    BX      LR
M4_Stop LDR     R1, =M4_EN_RST
    STR     R1, [R2]
    BX      LR
M4_Fwd  LDR     R1, =(M4_DIR_SET :OR: M4_EN_SET)
    STR     R1, [R2]
    BX      LR
M4_Rev  LDR     R1, =(M4_DIR_RST :OR: M4_EN_SET)
    STR     R1, [R2]
    BX      LR

; ---------------------------------------------------------
; Set_Motor5(garbage) - PA6(Dir), PA7(En)
; ---------------------------------------------------------
Set_Motor5
    LDR     R2, =GPIOA_BSRR
    CMP     R10, #0
    BEQ     M5_Stop
    CMP     R10, #1
    BEQ     M5_Fwd
    CMP     R10, #2
    BEQ     M5_Rev
    BX      LR
M5_Stop LDR     R1, =M5_EN_RST
    STR     R1, [R2]
    BX      LR
M5_Fwd  LDR     R1, =(M5_DIR_SET :OR: M5_EN_SET)
    STR     R1, [R2]
    BX      LR
M5_Rev  LDR     R1, =(M5_DIR_RST :OR: M5_EN_SET)
    STR     R1, [R2]
    BX      LR

    ALIGN
    END