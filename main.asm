INCLUDE "hardware.inc"
INCLUDE "tiles.inc"

SECTION "Header", ROM0[$100]

	jp EntryPoint

	ds $150 - @, 0 ; Make room for the header

EntryPoint:

; Do not turn the LCD off outside of VBlank 
    call WaitVBlank

; Turn the LCD off
	ld a, 0
	ld [rLCDC], a

; Copy tile data
	ld de, Tile
	ld hl, $9000
	ld bc, TileEnd - Tile
	call MemCopy

; Copy tile map
    ld de, TileMap
    ld hl, TILEMAP0
    ld bc, TileMapEnd - TileMap
    call MemCopy

; Clear all sprites (this area of memory may be random after boot-up)
	ld a, 0
	ld b, 160
	ld hl, STARTOF(OAM)
ClearOAM:
	ld [hli], a
	dec b
	jp nz, ClearOAM

; Turn the LCD on
	ld a, LCDC_ON | LCDC_BG_ON | LCDC_OBJ_ON
	ld [rLCDC], a

; During the first (blank) frame, initialise display registers
	ld a, %11100100
	ld [rBGP], a
	ld a, %11100100
	ld [rOBP0], a

; inialise global variables
	xor a
	ld [wFrameCounter], a
	ld [wCurKeys], a
	ld [wNewKeys], a
    ld a, 8
    ld [snakeX], a
    ld [snakeY], a
	ld [tailY], a
	ld a, 5
	ld [tailX], a 
    ld a, HEAD_R
    ld [newDir], a
    ld [oldDir], a

    call WaitVBlank

Main:
    call WaitNotVBlank

    ld a, [wFrameCounter]
    inc a
    ld [wFrameCounter], a

	call UpdateKeys

    call WaitVBlank

CheckLeft:
    ld a, [wNewKeys]
    and a, PAD_LEFT
    jp z, CheckRight
    ld a, [oldDir]
    cp HEAD_R
    jp z, CheckRight
    ld a, HEAD_L
    ld [newDir], a
    jp DoneDirChecking

CheckRight:
    ld a, [wNewKeys]
    and a, PAD_RIGHT
    jp z, CheckUp
    ld a, [oldDir]
    cp HEAD_L
    jp z, CheckUp
    ld a, HEAD_R
    ld [newDir], a
    jp DoneDirChecking

CheckUp:
    ld a, [wNewKeys]
    and a, PAD_UP
    jp z, CheckDown
    ld a, [oldDir]
    cp HEAD_D
    jp z, CheckDown
    ld a, HEAD_U
    ld [newDir], a
    jp DoneDirChecking

CheckDown:
    ld a, [wNewKeys]
    and a, PAD_DOWN
    jp z, DoneDirChecking
    ld a, [oldDir]
    cp HEAD_U
    jp z, DoneDirChecking
    ld a, HEAD_D
    ld [newDir], a

DoneDirChecking:
    ld a, [wFrameCounter]
    cp 8
    jp nz, EndLoop
    xor a
    ld [wFrameCounter], a

SnakeHeadToBody:
; turn the previous snake head into a body piece
    ld a, [snakeX]
    ld b, a
    ld a, [snakeY]
    ld c, a
    call GetTile; set hl to the tile pos
    ld a, [newDir]
    ld b, a
    ld a, [hl]
    ld c, a
    call ChooseBodyPiece
; draw the snake body piece, replacing the head
    ld [hl], a

SnakeTailToEmpty:
; replace the snakes tail with an empty space
    ld a, [tailX]
    ld b, a
    ld a, [tailY]
    ld c, a
    call GetTile; set hl to the tile pos
    ld a, [hl] ; grab the tail type
    ld d, a
    ld a, EMPTY
    ld [hl], a ;delete the tail
    ld a, d
    sub a, 12; switches tail directions to head directions for MoveTile
    ld d, a
    call MoveOneTile
    ld a, b
    ld [tailX], a
    ld a, c
    ld [tailY], a
    call GetTile

CheckTailDirection:
    ; the direction the tail was facing is not necessarily the direction it should still be facing
    ld a, [hl]
    cp BODY_H
    ; if the body piece we're replacing is a straight piece, we don't need to change it
    jp z, TailDirSkip
    cp BODY_V
    jp z, TailDirSkip
TailDirCheckDL:
    cp BODY_TURN_D_L
    jp nz, TailDirCheckUL
    ld a, d
    cp HEAD_R
    jp z, TailDirDown
    jp TailDirLeft
TailDirCheckUL:
    cp BODY_TURN_L_U
    jp nz, TailDirCheckUR
    ld a, d
    cp HEAD_D
    jp z, TailDirLeft
    jp TailDirUp
TailDirCheckUR:
    cp BODY_TURN_U_R
    jp nz, TailDirCheckDR
    ld a, d
    cp HEAD_L
    jp z, TailDirUp
    jp TailDirRight
TailDirCheckDR:
    ld a, d
    cp HEAD_L
    jp z, TailDirDown
    jp TailDirRight
TailDirSkip: ; straight body piece, relax guy
    ld a, d
    jp DoneTailDirChecking
TailDirUp:
    ld a, HEAD_U
    jp DoneTailDirChecking
TailDirLeft:
    ld a, HEAD_L
    jp DoneTailDirChecking
TailDirDown:
    ld a, HEAD_D
    jp DoneTailDirChecking
TailDirRight:
    ld a, HEAD_R

DoneTailDirChecking:
    add a, 12
    ld [hl], a

UpdateSnakePos:
; update the snakex and snakey positions
    ld a, [snakeX]
    ld b, a
    ld a, [snakeY]
    ld c, a
    ld a, [newDir]
    ld [oldDir], a
    ld d, a
    call MoveOneTile
    ld a, b
    ld [snakeX], a
    ld a, c
    ld [snakeY], a

DrawSnakeHead:
; get the tile position of the snake
    ld a, [snakeX]
    ld b, a
    ld a, [snakeY]
    ld c, a
    call GetTile
; draw the snakes head
    ld a, [newDir]
    ld [hl], a


EndLoop:
    jp Main

; b = the next head direction
; c = the current snake head direction (that will be overwritten)
; returns the body piece to draw to a
ChooseBodyPiece:
    ; first thing to do is flip the value of c to find out where it came from rather than went to
    ld a, c
ChooseBodyPiece.CheckRight:
    cp HEAD_R
    jp nz, ChooseBodyPiece.CheckLeft
    ld a, HEAD_L
    jp ChooseBodyPiece.DoneFlipping
ChooseBodyPiece.CheckLeft:
    cp HEAD_L
    jp nz, ChooseBodyPiece.CheckUp
    ld a, HEAD_R
    jp ChooseBodyPiece.DoneFlipping
ChooseBodyPiece.CheckUp:
    cp HEAD_U
    jp nz, ChooseBodyPiece.CheckDown
    ld a, HEAD_D
    jp ChooseBodyPiece.DoneFlipping
ChooseBodyPiece.CheckDown:
    ld a, HEAD_U
ChooseBodyPiece.DoneFlipping:
    ; i've made all of the pieces sit in the spot in the tiles
    ; that adding them together gets you the result you want
    add a, b
    ret

;b = the x value
;c = the y value
;d = the direction
; will update the b or c value (including wrapping)
MoveOneTile:
    ld a, d
    sub a, HEAD_L
    jp nz, MoveOneTile.CheckMoveRight
MoveOneTile.MoveLeft:
    ld a, b
    sub a, 1
    jp nc, MoveOneTile.MoveLeftNoWrap
    ld a, SCREEN_WIDTH
	dec a
MoveOneTile.MoveLeftNoWrap:
    ld b, a
    ret
MoveOneTile.CheckMoveRight:
    ld a, d
    sub a, HEAD_R
    jp nz, MoveOneTile.CheckMoveUp
MoveOneTile.MoveRight:
    ld a, b
    inc a
	cp SCREEN_WIDTH
    jp nz, MoveOneTile.MoveRightNoWrap
    xor a
MoveOneTile.MoveRightNoWrap:
    ld b, a
    ret
MoveOneTile.CheckMoveUp:
    ld a, d
    sub a, HEAD_U
    jp nz, MoveOneTile.CheckMoveDown
MoveOneTile.MoveUp:
	ld a, c
	sub a, 1
	jp nc, MoveOneTile.MoveUpNoWrap
	ld a, SCREEN_HEIGHT
	dec a
MoveOneTile.MoveUpNoWrap:
	ld c, a
	ret
MoveOneTile.CheckMoveDown:
	ld a, c
	inc a
	cp SCREEN_HEIGHT
	jp nz, MoveOneTile.MoveDownNoWrap
	xor a
MoveOneTile.MoveDownNoWrap:
	ld c, a
	ret


; Pauses execution while we wait for the next VBlank
WaitVBlank:
	ld a, [rLY]
	cp 144
	jp c, WaitVBlank
    ret

WaitNotVBlank:
    ld a, [rLY]
    cp 144
    jp nc, WaitNotVBlank
    ret

; Copy bytes from one area to another
; @param de: Source
; @param hl: Destination
; @param bc: Length
MemCopy:
	ld a, [de]
	ld [hli], a
	inc de
	dec bc
	ld a, b
	or a, c
	jp nz, MemCopy
	ret

; with an xpos loaded into b and a ypos loaded into c
; will set hl to the correct tile location
GetTile:
    push de
	ld hl, TILEMAP0
	ld a, c
	cp 0
	jp z, SetX
SetY:
    ld de, TILEMAP_WIDTH
	add hl, de
	dec a
	jp z, SetX
	jp SetY
SetX:
    ld a, b
    ld e, a
    ld d, 0
	add hl, de
    pop de
    ret

; Updates the wCurKeys and wNewKeys globals
; and these globals with the PAD definitions
UpdateKeys:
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



SECTION "Counter", WRAM0
wFrameCounter: db

SECTION "Input Variables", WRAM0
wCurKeys: db
wNewKeys: db

SECTION "Snake Data", WRAM0
newDir: db
oldDir: db
snakeX: db
snakeY: db
tailX: db
tailY: db