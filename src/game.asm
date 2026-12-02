INCLUDE "inc/hardware.inc"
INCLUDE "inc/tiles.inc"
INCLUDE "inc/states.inc"

SECTION "GameVariables", WRAM0
wNewDir: db
wOldDir: db
wSnakeX: db
wSnakeY: db
wTailX: db
wTailY: db
wOldX: db
wOldY: db

SECTION "Game", ROM0

InitGame::
; Copy tile map
    ld de, TileMap
    ld hl, TILEMAP0
    ld bc, TileMapEnd - TileMap
    call MemCopy

    ; turn the screen back on
	ld a, LCDC_ON | LCDC_BG_ON | LCDC_OBJ_ON
	ld [rLCDC], a

    call FadeInLoop

; reset variables
	xor a
	ld [wFrameCounter], a
	ld [wCurKeys], a
	ld [wNewKeys], a
    ld a, 8
    ld [wSnakeX], a
    ld [wSnakeY], a
	ld [wTailY], a
	ld a, 5
	ld [wTailX], a 
    ld a, HEAD_R
    ld [wNewDir], a
    ld [wOldDir], a

    ld a, STATE_GAME_UPDATE
    ld [wGameState], a

    call WaitVBlank

GameUpdate::
    call WaitNotVBlank

    ld a, [wFrameCounter]
    inc a
    ld [wFrameCounter], a

	call UpdateKeys

CheckLeft:
    ld a, [wNewKeys]
    and a, PAD_LEFT
    jp z, CheckRight
    ld a, [wOldDir]
    cp HEAD_R
    jp z, CheckRight
    ld a, HEAD_L
    ld [wNewDir], a
    jp DoneDirChecking

CheckRight:
    ld a, [wNewKeys]
    and a, PAD_RIGHT
    jp z, CheckUp
    ld a, [wOldDir]
    cp HEAD_L
    jp z, CheckUp
    ld a, HEAD_R
    ld [wNewDir], a
    jp DoneDirChecking

CheckUp:
    ld a, [wNewKeys]
    and a, PAD_UP
    jp z, CheckDown
    ld a, [wOldDir]
    cp HEAD_D
    jp z, CheckDown
    ld a, HEAD_U
    ld [wNewDir], a
    jp DoneDirChecking

CheckDown:
    ld a, [wNewKeys]
    and a, PAD_DOWN
    jp z, DoneDirChecking
    ld a, [wOldDir]
    cp HEAD_U
    jp z, DoneDirChecking
    ld a, HEAD_D
    ld [wNewDir], a

DoneDirChecking:
    call WaitVBlank


    ld a, [wFrameCounter]
    cp 8
    jp nz, GameUpdate
    xor a
    ld [wFrameCounter], a

SnakeHeadToBody:
; turn the previous snake head into a body piece
    ld a, [wSnakeX]
    ld b, a
    ld a, [wSnakeY]
    ld c, a
    call GetTile; set hl to the tile pos
    ld a, [wNewDir]
    ld b, a
    ld a, [hl]
    ld c, a
    call ChooseBodyPiece
; draw the snake body piece, replacing the head
    ld [hl], a

SnakeTailToEmpty:
; replace the snakes tail with an empty space
    ld a, [wTailX]
    ld b, a
    ld a, [wTailY]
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
    ld [wTailX], a
    ld a, c
    ld [wTailY], a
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
; update the wSnakeX and wSnakeY positions
    ld a, [wSnakeX]
    ld b, a
    ld a, [wSnakeY]
    ld c, a
    ld a, [wNewDir]
    ld [wOldDir], a
    ld d, a
    call MoveOneTile
    ld a, b
    ld [wSnakeX], a
    ld a, c
    ld [wSnakeY], a

DrawSnakeHead:
; get the tile position of the snake
    ld a, [wSnakeX]
    ld b, a
    ld a, [wSnakeY]
    ld c, a
    call GetTile
; draw the snakes head
    ld a, [wNewDir]
    ld [hl], a

SkipUpdate:
    jp StateSelect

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