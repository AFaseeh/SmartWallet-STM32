INTERVAL EQU 0x186004
;---------------------------------------------
; CODE SECTION
;---------------------------------------------
        AREA    HELPER_CODE, CODE, READONLY
        ENTRY
        EXPORT  delay_1_second
		EXPORT 	delay_half_second
		EXPORT 	delay_quarter_second
		EXPORT 	delay_10_milli_second
		EXPORT 	delay_milli_second

;=============================================
; HELPER DELAYS IN THE SYSTEM, YOU CAN USE THEM DIRECTLY


;##########################################################################################################################################
delay_1_second
	;this function just delays for 1 second
	PUSH {R8, LR}
	LDR r8, =INTERVAL
delay_loop
	SUBS r8, #1
	CMP r8, #0
	BGE delay_loop
	POP {R8, PC}
;##########################################################################################################################################
delay_half_second
	;this function just delays for half a second
	PUSH {R8, LR}
	LDR r8, =INTERVAL
d_loop_half
	SUBS r8, #2
	CMP r8, #0
	BGE d_loop_half

	POP {R8, PC}
;##########################################################################################################################################
delay_quarter_second
	;this function just delays for half a second
	PUSH {R8, LR}
	LDR r8, =INTERVAL
delay_loop1
	SUBS r8, #4
	CMP r8, #0
	BGE delay_loop1

	POP {R8, PC}
;##########################################################################################################################################
delay_milli_second
	;this function just delays for a millisecond
	PUSH {R8, LR}
	LDR r8, =INTERVAL
delay_loop2
	SUBS r8, #1000
	CMP r8, #0
	BGE delay_loop2

	POP {R8, PC}
;##########################################################################################################################################
delay_10_milli_second
	;this function just delays for 10 millisecondS
	PUSH {R8, LR}
	LDR r8, =INTERVAL
delay_loop3
	SUBS r8, #100
	CMP r8, #0
	BGE delay_loop3

	POP {R8, PC}
;##########################################################################################################################################
	END