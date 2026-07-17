; Makes identifiers case-sensitive rather than the default case-insensitive behavior
option casemap:none

; Declares external procedures Beep and Sleep, which are defined in the Windows API
; EXTERN tells the assembler that these names exist, even though they are not defined in this file
; PROC indicates that these are procedures (functions) that can be called
EXTERN Beep:PROC ; Beep(DWORD dwFreq, DWORD dwDuration)
EXTERN Sleep:PROC; Sleep(DWORD dwMilliseconds)

; Assembly-time constants
;
; These constants are not variables, but constants that will be folded into the code at assembly time
;   They are used to make the code more readable and maintainable.
;
; They do not occupy memory at runtime, and they cannot be changed during program execution.
;
; Constants are defined using the EQU directive, which assigns a value to a name.
BPM EQU 120 ; Beats Per Minute : Tempo
BEATS_PER_MEASURE EQU 4 ; Number of beats per measure, 4/4 time signature

ACCENT_HZ EQU 1000 ; hertz of accented beat
NORMAL_HZ EQU 700 ; hertz of normal beat

CLICK_MS EQU 40 ; milliseconds for each click (duration of the beep sound)
MINUTE_MS EQU 60000 ; milliseconds in a minute
BEAT_MS EQU (MINUTE_MS / BPM) ; milliseconds per beat, calculated from BPM
GAP_MS EQU (BEAT_MS - CLICK_MS) ; milliseconds to wait after the click before the next beat

; Starts the section containing executable instructions
.code 

; Main Procedure: Entry point of the program
; The linker option /entry:main makes this the program entry point
main PROC
    ; RSP is the 64-bit stack pointer register, which points to the top of the stack
    ; 28h (40 decimal) bytes are reserved on the stack for shadow space and alignment
    ;
    ; The instruction subtracts the 40 bytes from the stack pointer, reserving it for our procedure
    sub rsp, 28h

; measure_loop marks the beginning of the measure loop, which will repeat indefinitely
; It is a label that can be jumped to using the jmp instruction
measure_loop:
    ; Set up the beat counter and frequency for the first beat of the measure
    ; bl is the lower 8 bits of the RBX register, which will be used to count down the beats in a measure
    ; ecx is the lower 32 bits of the RCX register, which will be used to hold the frequency for the Beep function
    ;
    ; RBX is a non-volatile register, which means that its value is preserved across function calls, 
    ;   so it can be used to keep track of the beat count without being overwritten by the Beep or Sleep calls
    ;
    ; mov is a simple instruction that copies its source operand into its destination operand
    ;   mov bl, BEATS_PER_MEASURE is roughly equivalent to bl = BEATS_PER_MEASURE in high-level languages
    ;
    mov bl, BEATS_PER_MEASURE
    mov ecx, ACCENT_HZ

; play_beat marks the beginning of the beat playback loop, which will play each beat in the measure
; It is a label that can be jumped to using the jmp instruction
play_beat:
    ; The external Beep function expects 2 arguments: frequency in hertz (ECX) and duration in milliseconds (EDX)
    ;
    ; ecx is already set to the frequency for the current beat (either ACCENT_HZ or NORMAL_HZ) 
    ;   in either measure_loop or the previous iteration of play_beat
    ;
    ; edx is set to the duration of the beep, which is defined by the constant CLICK_MS
    ; Beep's arguments are 32-bit DWORDs, so we use the 32-bit registers ECX and EDX to pass them
    ;
    ; The call is synchronous, meaning that the program will wait for the Beep function to complete before continuing
    ;   This is why we subtract the duration of the beep from the total beat duration to calculate how long to sleep after the beep
    ;
    mov edx, CLICK_MS
    call Beep ; Beep(ECX, EDX)

    ; After the beep is played, the program needs to wait for the remainder of the beat duration before playing the next beat
    ; The external Sleep function expects 1 argument: duration in milliseconds (ECX)
    mov ecx, GAP_MS
    call Sleep ; Sleep(ECX)

    ; Decrement the beat counter (bl) to track how many beats remain in the current measure
    ; Decrementing bl will update the zero flag (ZF) in the CPU's status register
    ; ZF will be set to 1 if bl is decremented to zero
    ;
    ; If ZF is set, it means that all beats in the measure have been played, 
    ;   and the program should jump back to measure_loop to start a new measure
    ;
    dec bl
    jz measure_loop

    ; After the first beat in a measure, the frequency for subsequent beats should be set to NORMAL_HZ
    ; We then jump back to play_beat to play the next beat in the measure
    ; This will not be reached if the measure is complete, as the jz instruction will have jumped to measure_loop
    mov ecx, NORMAL_HZ
    jmp play_beat

main ENDP

END
