    AREA    MOTOR_CODE, CODE, READONLY
    ENTRY
    EXPORT  Motor_In_To_Storage
    EXPORT  Motor_Storage_To_Garbage
    EXPORT  Motor_Storage_To_Out
    EXPORT  Motor_Garbage_To_Storage
        
    IMPORT 	MP3_Play_Number

Motor_In_To_Storage
    PUSH    {R0, LR}
    MOV     R0, #12
    BL      MP3_Play_Number
    POP     {R0, PC}

Motor_Storage_To_Garbage
    PUSH    {R0, LR}
    MOV     R0, #23
    BL      MP3_Play_Number
    POP     {R0, PC}

Motor_Storage_To_Out
    PUSH    {R0, LR}
    MOV     R0, #21
    BL      MP3_Play_Number
    POP     {R0, PC}

Motor_Garbage_To_Storage
    PUSH    {R0, LR}
    MOV     R0, #32
    BL      MP3_Play_Number
    POP     {R0, PC}

    END