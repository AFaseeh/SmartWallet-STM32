; ========================================================
; BANK NOTE DEFINITIONS (Percentages 0-100)
; ========================================================
; This file contains the calibration ranges for all notes.
; Calculated using the formula: (Color_Value * 100) / Clear_Value
; ========================================================
; FRONT = 

; --- 20 LE ---
; Based on Data: R~30%, G~35%, B~29%
N20_F_R_MIN      EQU     27
N20_F_R_MAX      EQU     33
N20_F_G_MIN      EQU     32
N20_F_G_MAX      EQU     39
N20_F_B_MIN      EQU     26
N20_F_B_MAX      EQU     32

; Stable Range found: Red[29-33], Green[35-37], Blue[25-29]
; Margins applied: +/- 2
N20_B_R_MIN      EQU     2938
N20_B_R_MAX      EQU     3143
N20_B_G_MIN      EQU     3635
N20_B_G_MAX      EQU     3706
N20_B_B_MIN      EQU     2738
N20_B_B_MAX      EQU     2950

; --- 50 LE ---
; Stable Range: Red[29-31], Green[35-36], Blue[27-30]
; Safety Margin: +/- 2 or 3 applied
N50_F_R_MIN     EQU     27
N50_F_R_MAX     EQU     33
N50_F_G_MIN     EQU     33
N50_F_G_MAX     EQU     39
N50_F_B_MIN     EQU     25
N50_F_B_MAX     EQU     32

; Stable Range: Red[33-34], Green[33-34], Blue[27-28]
; distinct feature: Red & Green are almost equal
N50_B_R_MIN     EQU     3154
N50_B_R_MAX     EQU     3500
N50_B_G_MIN     EQU     3350
N50_B_G_MAX     EQU     3500
N50_B_B_MIN     EQU     2707
N50_B_B_MAX     EQU     2900

; --- 10 LE ---
N10_F_R_MIN     EQU     3249
N10_F_R_MAX     EQU     3864
N10_F_G_MIN     EQU     3203
N10_F_G_MAX     EQU     3450
N10_F_B_MIN     EQU     2505
N10_F_B_MAX     EQU     2874

N10_B_R_MIN     EQU     3472
N10_B_R_MAX     EQU     3662
N10_B_G_MIN     EQU     3429
N10_B_G_MAX     EQU     3512
N10_B_B_MIN     EQU     2378
N10_B_B_MAX     EQU     2655
	
	END