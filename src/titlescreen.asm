SECTION "TitleScreen", ROM0

INCLUDE "inc/hardware.inc"
INCLUDE "inc/tiles.inc"
INCLUDE "inc/states.inc"

InitTitleScreen::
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
	ld a, %11100100
	ld [rBGP], a
	ld a, %11100100
	ld [rOBP0], a

    ld a, STATE_TITLESCREEN_UPDATE
    ld [wGameState], a

TitleScreenUpdate::
    call UpdateKeys
    ld a, [wCurKeys]
    and PAD_START
    jr z, TitleScreenUpdate

    ld a, STATE_GAME
    ld [wGameState], a
    
    call FadeOutLoop
	xor a
	ld [rLCDC], a

; Copy tile map
    ld de, TileMap
    ld hl, TILEMAP0
    ld bc, TileMapEnd - TileMap
    call MemCopy

	ld a, LCDC_ON | LCDC_BG_ON | LCDC_OBJ_ON
	ld [rLCDC], a

    call FadeInLoop

    jp StateSelect