INCLUDE "inc/hardware.inc"
INCLUDE "inc/tiles.inc"
INCLUDE "inc/states.inc"
INCLUDE "inc/game.inc"

SECTION "GameVariables", WRAM0
wDir: ds 1
wSnakeX: ds 1
wSnakeY: ds 1
wTailX: ds 1
wTailY: ds 1
wOldTailX: ds 1
wOldTailY: ds 1
wOldX: ds 1
wOldY: ds 1
wAppleEaten: ds 1

wTileLeft: ds 1
wTileUp: ds 1
wTileRight: ds 1
wTileDown: ds 1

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
    ld [wAppleEaten], a
    ld [wTileRight], a
    ld [wTileDown], a
    ld [wTileUp], a
    call ResetScore
    ld a, 8
    ld [wTileLeft], a ; don't allow a left move before the first update
    ld [wSnakeX], a
    ld [wSnakeY], a
	ld [wTailY], a
	ld a, 3
	ld [wTailX], a 
    ld a, HEAD_R
    ld [wDir], a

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
    ld a, [wTileLeft]
    cp EMPTY
    jp z, .clear
    cp APPLE
    jp z, .clear
    jp CheckRight
.clear:
    ld a, HEAD_L
    ld [wDir], a
    jp DoneDirChecking

CheckRight:
    ld a, [wNewKeys]
    and a, PAD_RIGHT
    jp z, CheckUp
    ld a, [wTileRight]
    cp EMPTY
    jp z, .clear
    cp APPLE
    jp z, .clear
    jp CheckUp
.clear:
    ld a, HEAD_R
    ld [wDir], a
    jp DoneDirChecking

CheckUp:
    ld a, [wNewKeys]
    and a, PAD_UP
    jp z, CheckDown
    ld a, [wTileUp]
    cp EMPTY
    jp z, .clear
    cp APPLE
    jp z, .clear
    jp CheckDown
.clear:
    ld a, HEAD_U
    ld [wDir], a
    jp DoneDirChecking

CheckDown:
    ld a, [wNewKeys]
    and a, PAD_DOWN
    jp z, DoneDirChecking
    ld a, [wTileDown]
    cp EMPTY
    jp z, .clear
    cp APPLE
    jp z, .clear
    jp DoneDirChecking
.clear:
    ld a, HEAD_D
    ld [wDir], a

DoneDirChecking:
    call WaitVBlank


    ld a, [wFrameCounter]
    cp GAME_UPDATE_RATE
    jp nz, StateSelect
    xor a
    ld [wFrameCounter], a

; spawn an apple if we've eaten one on a previous frame
    ld a, [wAppleEaten]
    cp 1
    jr nz, AppleSpawnDone
SpawnApple:
    call RandomPosX
    ld b, a
    push bc
    call RandomPosY
    pop bc
    ld c, a
    call GetTile
    ld a, [hl]
    cp EMPTY
    jr nz, SpawnApple
    ld [hl], APPLE
AppleSpawnDone:

; don't move the tail if we have eaten an apple
    ld a, [wAppleEaten]
    cp 1
    jr nz, .continue
    xor a
    ld [wAppleEaten], a
    jr .skipTailMove
.continue:
    ; this section isn't the best written as functions, but it needs to be
    ; accessed by the dead loop bits so i'm afraid you'll just have to live with it
    call GetTailTile ; grab the current tail tile and its position in vram
    ld a, EMPTY
    ld [hl], a ;delete the tail
    call UpdateTailPos; update the tail pos based on the direction its facing
    call GetTile; gets the vram position of the new tail position
    call CheckTailDirection; draw the new tail piece in the correct spot
.skipTailMove
    call UpdateSnakePos; update the snakex and snakey values
    call CheckNextTile; check if we're dead or have eaten an apple (now that the snake tail has updated)
    cp STATE_DEAD
    jr nz, .living
.dead:
    ld a, [wOldX]
    ld [wSnakeX], a
    ld a, [wOldY]
    ld [wSnakeY], a
    call WaitNotVBlank
    jp StateSelect
.living
    call SnakeHeadToBody ; turn the current snake head into a body piece
    call DrawSnakeHead; draw the new snake head in place

	ld de, wCurScore
	ld hl, $9800
    call DrawScore
    jp StateSelect
    

; stores the tail tile in d, also calls GetTile which stores the tile's location in hl
GetTailTile:
    ld a, [wTailX]
    ld b, a
    ld [wOldTailX], a
    ld a, [wTailY]
    ld c, a
    ld [wOldTailY], a
    call GetTile; set hl to the tile pos
    ld a, [hl] ; grab the tail type
    ld d, a
    ret

UpdateTailPos:
    ld a, d
    sub a, 12; switches tail directions to head directions for MoveTile
    ld d, a
    call MoveOneTile
    ld a, b
    ld [wTailX], a
    ld a, c
    ld [wTailY], a
    ret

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
    ret

UpdateSnakePos:
; update the wSnakeX and wSnakeY positions
    ld a, [wSnakeX]
    ld [wOldX], a
    ld b, a
    ld a, [wSnakeY]
    ld [wOldY], a
    ld c, a
    ld a, [wDir]
    ld d, a
    call MoveOneTile
    ld a, b
    ld [wSnakeX], a
    ld a, c
    ld [wSnakeY], a
    ret

; returns STATE_DEAD in a if the snake died, returns 1 if they ate an apple and EMPTY if it was an empty space
CheckNextTile:
    call GetTile
    ld a, [hl]
    cp EMPTY
    jp z, .checked
    cp APPLE
    jp z, .apple
    ld a, STATE_DEAD
    ld [wGameState], a
    jp .checked
.apple
    ld b, GAME_POINTS_PER_APPLE
    call AddToScore
    ld a, 1
    ld [wAppleEaten], a
.checked
    ret

SnakeHeadToBody:
; turn the previous snake head into a body piece
    ld a, [wOldX]
    ld b, a
    ld a, [wOldY]
    ld c, a
    call GetTile; set hl to the tile pos
    ld a, [wDir]
    ld b, a
    ld a, [hl]
    ld c, a
    call ChooseBodyPiece
; draw the snake body piece, replacing the head
    ld [hl], a
    ret

DrawSnakeHead:
; get the tile position of the snake
    ld a, [wSnakeX]
    ld b, a
    ld a, [wSnakeY]
    ld c, a
    call GetTile
; draw the snakes head
    ld a, [wDir]
    ld [hl], a
    call UpdateTileNeighbours
    ret

UpdateTileNeighbours:
    inc b
    call GetTileWrap
    ld a, [hl]
    ld [wTileRight], a
    dec b
    inc c
    call GetTileWrap
    ld a, [hl]
    ld [wTileDown], a
    dec b
    dec c
    call GetTileWrap
    ld a, [hl]
    ld [wTileLeft], a
    inc b
    dec c
    call GetTileWrap
    ld a, [hl]
    ld [wTileUp], a
    ret

GetTileWrap:
.left:
    ld a, b
    cp GAME_AREA_LEFT
    jp nc, .right
    ld a, GAME_AREA_RIGHT-1
    jp .up
.right:
    cp GAME_AREA_RIGHT
    jp c, .up
    ld a, GAME_AREA_LEFT
.up:
    ld b, a
    ld a, c
    cp GAME_AREA_TOP
    jp nc, .down
    ld a, GAME_AREA_BOTTOM-1
    jp .done
.down:
    cp GAME_AREA_BOTTOM
    jp c, .done
    ld a, GAME_AREA_TOP
.done:
    ld c, a
    call GetTile
    ret

InitDead::

    ld a, STATE_DEAD_UPDATE
    ld [wGameState], a
    call SetTopScore

DeadUpdate::

    call WaitVBlank

    ld a, [wFrameCounter]
    inc a
    ld [wFrameCounter], a
    cp 2
    jp nz, .done
    xor a
    ld [wFrameCounter], a

    call GetTailTile
    call UpdateTailPos ; updates the tails x and y coords

    ld a, [wSnakeX]
    ld hl, wTailX
    cp [hl]
    jp nz, .notdone
    ld a, [wSnakeY]
    ld hl, wTailY
    cp [hl]
    jp nz, .notdone

    ld a, STATE_TITLESCREEN
    ld [wGameState], a
    call FadeOutLoop
    jp StateSelect

.notdone

    ; draw the new tile
    ld a, [wOldTailX]
    ld b, a
    ld a, [wOldTailY]
    ld c, a
    call GetTile
    ld a, [hl]
    sub a, 12
    ld d, a
    ld a, [wTailX]
    ld b, a
    ld a, [wTailY]
    ld c, a
    call GetTile
    call CheckTailDirection; draw the new tail piece in the correct spot

    ; erase the old tile
    ld a, [wOldTailX]
    ld b, a
    ld a, [wOldTailY]
    ld c, a
    call GetTile
    ld a, EMPTY
    ld [hl], a

    ld a, EMPTY
    ld [hl], a ;delete the tail

.done
    call WaitNotVBlank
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
    jp nz, .CheckMoveRight
.MoveLeft:
    ld a, b
    sub a, 1
    cp GAME_AREA_LEFT - 1
    jp nz, .MoveLeftNoWrap
    ld a, GAME_AREA_RIGHT - 1
.MoveLeftNoWrap:
    ld b, a
    ret
.CheckMoveRight:
    ld a, d
    sub a, HEAD_R
    jp nz, .CheckMoveUp
.MoveRight:
    ld a, b
    inc a
	cp GAME_AREA_RIGHT
    jp nz, .MoveRightNoWrap
    ld a, GAME_AREA_LEFT
.MoveRightNoWrap:
    ld b, a
    ret
.CheckMoveUp:
    ld a, d
    sub a, HEAD_U
    jp nz, .CheckMoveDown
.MoveUp:
	ld a, c
	sub a, 1
    cp GAME_AREA_TOP - 1
	jp nz, .MoveUpNoWrap
	ld a, GAME_AREA_BOTTOM - 1
.MoveUpNoWrap:
	ld c, a
	ret
.CheckMoveDown:
	ld a, c
	inc a
	cp GAME_AREA_BOTTOM
	jp nz, .MoveDownNoWrap
	ld a, GAME_AREA_TOP
.MoveDownNoWrap:
	ld c, a
	ret

RandomPosX:
.loop
    call Rand
    IF RAND_X_LIMIT < 256
        cp RAND_X_LIMIT
        jr nc, .loop
    ENDC

    ld b, RAND_X_RANGE
.reduce
    cp b
    jr c, .done
    sub b
    jr .reduce
.done
    add a, MIN_RAND_X
    ret

RandomPosY:
.loop
    call Rand
    IF RAND_Y_LIMIT < 256
        cp RAND_Y_LIMIT
        jr nc, .loop
    ENDC

    ld b, RAND_Y_RANGE
.reduce
    cp b
    jr c, .done
    sub b
    jr .reduce
.done
    add a, MIN_RAND_Y
    ret