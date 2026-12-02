SECTION "Dead", ROM0

INCLUDE "inc/hardware.inc"
INCLUDE "inc/tiles.inc"
INCLUDE "inc/states.inc"

InitDead::


    ld a, STATE_DEAD_UPDATE
    ld [wGameState], a

DeadUpdate::

    jp StateSelect