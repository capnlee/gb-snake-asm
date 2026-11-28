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
	ld a, 6
	ld [tailX], a 
    ld a, PAD_RIGHT
    ld [snakeDir], a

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
    ld a, HEAD_L
    ld [snakeDir], a
    jp DoneDirChecking

CheckRight:
    ld a, [wNewKeys]
    and a, PAD_RIGHT
    jp z, CheckUp
    ld a, HEAD_R
    ld [snakeDir], a
    jp DoneDirChecking

CheckUp:
    ld a, [wNewKeys]
    and a, PAD_UP
    jp z, CheckDown
    ld a, HEAD_U
    ld [snakeDir], a
    jp DoneDirChecking

CheckDown:
    ld a, [wNewKeys]
    and a, PAD_DOWN
    jp z, DoneDirChecking
    ld a, HEAD_D
    ld [snakeDir], a

DoneDirChecking:

    ld a, [wFrameCounter]
    cp 8
    jp nz, DoneMoving
    xor a
    ld [wFrameCounter], a

Move:

; turn the previous snake head into a body piece
    ld a, [snakeX]
    ld b, a
    ld a, [snakeY]
    ld c, a
    call GetTile ; set the current tile as 
    ld a, [snakeDir]
    ld a, [hl]
    cp HEAD_R
    jp nz, CompareDown
    ld 
CompareDown:
CheckMoveLeft:
    ld a, [snakeDir]
    and a, HEAD_L
    jp z, CheckMoveRight
MoveLeft:
    ld a, [snakeX]
    sub a, 1
    jp nc, MoveLeftNoWrap
    ld a, SCREEN_WIDTH
	dec a
MoveLeftNoWrap:
    ld [snakeX], a
    jp DoneMoving
CheckMoveRight:
    ld a, [snakeDir]
    and a, HEAD_R
    jp z, CheckMoveUp
MoveRight:
    ld a, [snakeX]
    inc a
	cp SCREEN_WIDTH
    jp nz, MoveRightNoWrap
    xor a
MoveRightNoWrap:
    ld [snakeX], a
    jp DoneMoving
CheckMoveUp:
    ld a, [snakeDir]
    and a, HEAD_U
    jp z, CheckMoveDown
MoveUp:
	ld a, [snakeY]
	sub a, 1
	jp nc, MoveUpNoWrap
	ld a, SCREEN_HEIGHT
	dec a
MoveUpNoWrap:
	ld [snakeY], a
	jp DoneMoving
CheckMoveDown:
	ld a, [snakeDir]
	and a, HEAD_D
	jp z, DoneMoving
MoveDown:
	ld a, [snakeY]
	inc a
	cp SCREEN_HEIGHT
	jp nz, MoveDownNoWrap
	xor a
MoveDownNoWrap:
	ld [snakeY], a
	jp DoneMoving

DoneMoving:

; get the tile position of the snake
    ld a, [snakeX]
    ld b, a
    ld a, [snakeY]
    ld c, a
    call GetTile
SnakeFaceDir:
	ld a, [snakeDir]
FaceRight:
	cp PAD_RIGHT
	jp nz, FaceDown
	ld a, HEAD_R
	jp DrawHead
FaceDown:
	cp PAD_DOWN
    jp nz, FaceLeft
    ld a, HEAD_D
    jp DrawHead
FaceLeft:
    cp PAD_LEFT
    jp nz, FaceUp
    ld a, HEAD_L
    jp DrawHead
FaceUp:
    ld a, HEAD_U


DrawHead:
    ld [hl], a


    jp Main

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
snakeDir: db
snakeX: db
snakeY: db
tailX: db
tailY: db
