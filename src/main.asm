INCLUDE "inc/hardware.inc"
INCLUDE "inc/tiles.inc"
INCLUDE "inc/states.inc"

SECTION "GlobalVariables", WRAM0
wCurKeys::      ds 1
wNewKeys::      ds 1
wGameState::    ds 1
wFrameCounter:: ds 1
wCurScore::     ds 4
wTopScore::     ds 4
wRandState::    ds 4

SECTION "SaveData", SRAM[$A000]
sScoreVersion:: ds 1
sTopScore::     ds 4

SECTION "Header", ROM0[$100]

	jp EntryPoint

	ds $150 - @, 0 ; Make room for the header

EntryPoint:
    call LoadScore
    xor a
    ld [wGameState], a

StateSelect::
    ld a, [wGameState]
    cp STATE_TITLESCREEN
    jp z, InitTitleScreen
    cp STATE_TITLESCREEN_UPDATE
    jp z, TitleScreenUpdate
    cp STATE_GAME
    jp z, InitGame
    cp STATE_GAME_UPDATE
    jp z, GameUpdate
    cp STATE_DEAD
    jp z, InitDead
    cp STATE_DEAD_UPDATE
    jp z, DeadUpdate
    jp StateSelect

; Pauses execution while we wait for the next VBlank
WaitVBlank::
    push af
.Wait:
	ld a, [rLY]
	cp 144
	jp c, .Wait
    pop af
    ret

WaitNotVBlank::
    push af
.Wait:
    ld a, [rLY]
    cp 144
    jp nc, .Wait
    pop af
    ret

; Copy bytes from one area to another
; @param de: Source
; @param hl: Destination
; @param bc: Length
MemCopy::
	ld a, [de]
	ld [hli], a
	inc de
	dec bc
	ld a, b
	or a, c
	jp nz, MemCopy
	ret

; expects an xpos loaded into b and a ypos loaded into c
; will set hl to the correct tile location
GetTile::
    ld a, c
    srl a
    srl a
    srl a
    add a, HIGH(TILEMAP0)
    ld h, a

    ld a, c
    and a, 7
    swap a
    add a, a
    add a, b
    ld l, a
    ret

;; From: https://github.com/pinobatch/libbet/blob/master/src/rand.z80#L34-L54
; Generates a pseudorandom 16-bit integer in BC
; using the LCG formula from cc65 rand():
; x[i + 1] = x[i] * 0x01010101 + 0xB3B3B3B3
; @return A=B=state bits 31-24 (which have the best entropy),
; C=state bits 23-16, HL trashed
Rand::
  ; Add 0xB3 then multiply by 0x01010101
  ld hl, wRandState+0
  ld a, [hl]
  add a, $B3
  ld [hl+], a
  adc a, [hl]
  ld [hl+], a
  adc a, [hl]
  ld [hl+], a
  ld c, a
  adc a, [hl]
  ld [hl], a
  ld b, a
  ret

; the same as rand except we convert the result to a number defined by b
RandRange::
    
; Updates the wCurKeys and wNewKeys globals
; and these globals with the PAD definitions
UpdateKeys::
	; Poll half the controller
	ld a, JOYP_GET_BUTTONS
	call .onenibble
	ld b, a ; B7-4 = 1; B3-0 = unpressed buttons

	; Poll the other half
	ld a, JOYP_GET_CTRL_PAD
	call .onenibble
	swap a ; A7-4 = unpressed directions; A3-0 = 1
	xor a, b ; A = pressed buttons + directions
	ld b, a ; B = pressed buttons + directions

	; And release the controller
	ld a, JOYP_GET_NONE
	ldh [rJOYP], a

	; Combine with previous wCurKeys to make wNewKeys
	ld a, [wCurKeys]
	xor a, b ; A = keys that changed state
	and a, b ; A = keys that changed to pressed
	ld [wNewKeys], a
	ld a, b
	ld [wCurKeys], a
	ret
.onenibble
	ldh [rJOYP], a ; switch the key matrix
	call .knownret ; burn 10 cycles calling a known ret
	ldh a, [rJOYP] ; ignore value while waiting for the key matrix to settle
	ldh a, [rJOYP]
	ldh a, [rJOYP] ; this read counts
	or a, $F0 ; A7-4 = 1; A3-0 = unpressed keys
.knownret
	ret

FadeOutLoop::
    push af
    push bc
    push de
    ld de, FadePalettes + 1
    ld c, FadePalettesEnd - FadePalettes - 1
FadeOutLoop.Loop
    ld b, 4
FadeOutLoop.Wait:
    call WaitNotVBlank
    call WaitVBlank
    dec b
    jr nz, FadeOutLoop.Wait
    ld a, [de]
    ld [rBGP], a
    inc de
    dec c
    jr nz, FadeOutLoop.Loop
    pop de
    pop bc
    pop af
    ret

FadePalettes:
    db %11100100, %10010000, %01000000, %00000000
FadePalettesEnd:

FadeInLoop::
    push af
    push bc
    push de
    ld de, FadePalettesEnd - 1
    ld c, FadePalettesEnd - FadePalettes
FadeInLoop.Loop
    ld b, 4
FadeInLoop.Wait:
    call WaitNotVBlank
    call WaitVBlank
    dec b
    jr nz, FadeInLoop.Wait
    ld a, [de]
    ld [rBGP], a
    dec de
    dec c
    jr nz, FadeInLoop.Loop
    pop de
    pop bc
    pop af
    ret