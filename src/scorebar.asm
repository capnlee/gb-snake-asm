INCLUDE "inc/hardware.inc"
INCLUDE "inc/tiles.inc"
INCLUDE "inc/scorebar.inc"

SECTION "ScoreBar", ROM0

; sets current score to 0
ResetScore::
    ld hl, wCurScore
    call _ResetScore
    ret

; i'll update this with sram stuff in a bit
LoadScore::
    ld hl, wTopScore
    call _ResetScore
    ld a, RAMG_SRAM_ENABLE
    ld [rRAMG], a
    ld a, [sScoreVersion]
    cp SCORE_VERSION
    jp nz, .done
    ld hl, wTopScore
    ld bc, sTopScore
    ld d, 4
.loop:
    ld a, [bc]
    ld [hli], a
    inc bc
    dec d
    jp nz, .loop
.done:
    ld a, RAMG_SRAM_DISABLE
    ld [rRAMG], a
    ret

_ResetScore:
    xor a
    ld [hli], a
    ld [hli], a
    ld [hli], a
    ld [hl], a
    ret

; adds the value stored in b to the current score
AddToScore::
    ld hl, wCurScore+4
.loop:
    dec hl
    ld a, [hl]
    add b
    cp 10
    jp c, .done
    ld b, 0
.countloop:
    sub 10
    jp c, .countloopover
    inc b
    jp .countloop
.countloopover:
    add 10
    ld [hl], a
    jp .loop
.done:
    ld [hl], a
    ret

; compares wCurScore to wTopScore
; returns 1 in the a register if current score beats top score
CompareScore:
    ld hl, wCurScore
    ld de, wTopScore
    ld c, 3 ; repeat 3 times
.loop
    ld b, [hl]
    ld a, [de]
    cp b
    jp c, .currentLarger
    jp nz, .highLarger
    ; they were the same number
    dec c
    jp z, .highLarger ; if all digits are the same then high score wins
    inc hl
    inc de
    jp .loop
.currentLarger:
    ld a, 1
    ret
.highLarger:
    xor a
    ret

SetTopScore::
    call CompareScore
    cp 1
    jp z, .needsUpdating
    ret
.needsUpdating:
     ld hl, wTopScore
     ld de, wCurScore
     ld bc, 4
     call MemCopy
     call SaveScore
     ret

; expects you to call only during vblank
; set de to the address of the score (4-bytes)
; set hl to the vram position you'd like it drawn to (4-tiles)
DrawScore::
    ld c, 4
.loop:
    ld a, [de]
    add SCORE_0
    ld [hl], a
    dec c
    jp z, .done
    inc hl
    inc de
    jp .loop
.done:
    ret

SaveScore:
    ld a, RAMG_SRAM_ENABLE
    ld [rRAMG], a
    ld hl, sScoreVersion
    ld a, SCORE_VERSION
    ld [hl], a
    ld hl, sTopScore
    ld bc, wTopScore
    ld d, 4
.loop:
    ld a, [bc]
    ld [hli], a
    inc bc
    dec d
    jp nz, .loop
    ld a, RAMG_SRAM_DISABLE
    ld [rRAMG], a
    ret
