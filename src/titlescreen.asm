SECTION "TitleScreenVariables", WRAM0
wFlashOn:: ds 1

SECTION "TitleScreen", ROM0

INCLUDE "inc/hardware.inc"
INCLUDE "inc/tiles.inc"
INCLUDE "inc/states.inc"

InitTitleScreen::
    xor a
    ld [wFlashOn], a
; Do not turn the LCD off outside of VBlank 
    call WaitVBlank

; Turn the LCD off
	xor a
	ld [rLCDC], a


; Copy tile data
	ld de, Tile
	ld hl, $9000
	ld bc, TileEnd - Tile
	call MemCopy

    ld de, TitleScreenMap
    ld hl, TILEMAP0
    ld bc, TitleScreenMapEnd - TitleScreenMap
    call MemCopy

    ld hl, $9A08 
    ld de, wTopScore
    call DrawScore

; not currently using sprites so i'm commenting this out for a bit
; Clear all sprites (this area of memory may be random after boot-up)
; 	ld a, 0
; 	ld b, 160
; 	ld hl, STARTOF(OAM)
; ClearOAM:
; 	ld [hli], a
; 	dec b
; 	jp nz, ClearOAM

; Turn the LCD on
	ld a, LCDC_ON | LCDC_BG_ON | LCDC_OBJ_ON
	ld [rLCDC], a

    ld a, STATE_TITLESCREEN_UPDATE
    ld [wGameState], a

; During the first (blank) frame, initialise display registers
	ld a, %00000000
	ld [rBGP], a
	; ld a, %11100100
	; ld [rOBP0], a

    ld a, STATE_TITLESCREEN_UPDATE
    ld [wGameState], a

    call FadeInLoop

TitleScreenUpdate::

    ; if we're in vblank then flash text
    ld a, [rLY]
	cp 144
    jp nc, CheckFlashText

CheckStartDown:
    call UpdateKeys
    ld a, [wCurKeys]
    and PAD_START
    jp z, StateSelect

StartGame:
    ld a, STATE_GAME
    ld [wGameState], a

    call FadeOutLoop
	xor a
	ld [rLCDC], a

    jp StateSelect

CheckFlashText:
    ld a, [wFrameCounter]
    inc a
    ld [wFrameCounter], a

    cp 30
    jp nz, DoneFlashText

    xor a
    ld [wFrameCounter], a

; load either the flash on or flash off positions
    ld a, [wFlashOn]
    cp 1
    jp z, FlashOn
FlashOff:
    ld de, PressStartOff
    jp CopyTileMap
FlashOn:
    ld de, PressStartOn
CopyTileMap:
    ld hl, TILEMAP0 + $1C4
    ld bc, PressStartOnEnd - PressStartOn
    call MemCopy

    ld a, [wFlashOn]
    xor 1
    ld [wFlashOn], a
DoneFlashText:
    call WaitNotVBlank ;wait until not vblank so we don't do loads of checks in a single vblank period
    jp StateSelect