; ========================================================
; BANK NOTE DEFINITIONS (Percentages 0-100)
; ========================================================
; This file contains the calibration ranges for all notes.
; Calculated using the formula: (Color_Value * 100) / Clear_Value
; ========================================================
; FRONT = 

; --- 20 LE ---
; Based on Data: R~30%, G~35%, B~29%
N20_F_R_MIN      EQU     1587
N20_F_R_MAX      EQU     2452
N20_F_G_MIN      EQU     3436
N20_F_G_MAX      EQU     4260
N20_F_B_MIN      EQU     2729
N20_F_B_MAX      EQU     3879

; Stable Range found: Red[29-33], Green[35-37], Blue[25-29]
; Margins applied: +/- 2
N20_B_R_MIN      EQU     1587
N20_B_R_MAX      EQU     2452
N20_B_G_MIN      EQU     3436
N20_B_G_MAX      EQU     4260
N20_B_B_MIN      EQU     2729
N20_B_B_MAX      EQU     3879

; --- 50 LE ---
; Stable Range: Red[29-31], Green[35-36], Blue[27-30]
; Safety Margin: +/- 2 or 3 applied
N50_F_R_MIN     EQU     2493
N50_F_R_MAX     EQU     3299
N50_F_G_MIN     EQU     3507
N50_F_G_MAX     EQU     4790
N50_F_B_MIN     EQU     2786
N50_F_B_MAX     EQU     3871

; Stable Range: Red[33-34], Green[33-34], Blue[27-28]
; distinct feature: Red & Green are almost equal
N50_B_R_MIN     EQU     2790
N50_B_R_MAX     EQU     3746
N50_B_G_MIN     EQU     3545
N50_B_G_MAX     EQU     4574
N50_B_B_MIN     EQU     2785
N50_B_B_MAX     EQU     3590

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