; Adapted from https://gbdev.io/gb-asm-tutorial/part1/hello_world.html

INCLUDE "hardware.inc"
DEF DAY_HIGH EQU TILEMAP0 + 2 * 32 + 3
DEF CARRY EQU TILEMAP0 + 4 * 32 + 3
DEF HALT_F EQU TILEMAP0 + 6 * 32 + 3

SECTION "VBLANK Interrupt", ROM0[$40]
  call HANDLE_INPUT
  call VBLANK
  reti

SECTION "Header", ROM0[$100]

  jp EntryPoint

  ds $147 - @, 0 ; Make room for the header
  db $0F         ; Cartridge is MBC3 + TIMER + BATTERY
  ds $150 - @, 0

EntryPoint:
  ; Shut down audio circuitry
  xor a
  ldh [rAUDENA], a

  ; Do not turn the LCD off outside of VBlank
.wait_vblank
  ldh a, [rLY]
  cp LY_VBLANK
  jr c, .wait_vblank

  ; Turn the LCD off
  ld a, LCDC_OFF
  ldh [rLCDC], a

  ; Copy the tile data
  ld de, Tiles
  ld hl, STARTOF(VRAM)
  ld bc, Tiles.end - Tiles
  call Copy

  ; Copy the tilemap
  ld de, Tilemap
  ld hl, TILEMAP0
  ld bc, Tilemap.end - Tilemap
  call Copy

  ; Turn the LCD on
  ld a, LCDC_ON | LCDC_BG_ON | LCDC_BLOCKS
  ldh [rLCDC], a

  ; During the first (blank) frame, initialize display registers
  ld a, %11_10_01_00
  ldh [rBGP], a
  
  ld hl, $c000
  ld [hl], $0f
  
  ei
  ld a, IE_VBLANK
  ldh [rIE], a

.done
  halt
  jr .done

; Subroutine to copy bc bytes from de to hl
Copy:
  ld a, [de]
  ld [hli], a
  inc de
  dec bc
  ld a, b
  or a, c
  jr nz, Copy
  ret
 
VBLANK:
  ld hl, $6000
  ld [hl], 0
  ld [hl], 1
  ld hl, $0000
  ld [hl], $0A
  ld hl, $4000
  ld [hl], $0B
  ld hl, $A000
  ld d, 1
  ld a, [hl]
  ld hl, TILEMAP0
  call RenderNum
  
  ld a, 0
  ld d, a
  push hl
  ld hl, $4000
  ld [hl], $0A
  ld hl, $A000
  ld a, [hl]
  pop hl
  inc hl
  call RenderNum
  push hl
  ld hl, $4000
  ld [hl], $09
  ld hl, $A000
  ld a, [hl]
  pop hl
  inc hl
  call RenderNum
  push hl
  ld hl, $4000
  ld [hl], $08
  ld hl, $A000
  ld a, [hl]
  pop hl
  inc hl
  call RenderNum
  
  ld hl, $4000
  ld [hl], $0C
  ld hl, $A000
  ld e, [hl]
  
  ld a, 0
  bit 0, e
  jr z, :+
  ld a, 1
  :
  
  ld hl, DAY_HIGH
  ld [hl], a
  
  ld a, 0
  bit 7, e
  jr z, :+
  ld a, 1
  :
  
  ld hl, CARRY
  ld [hl], a
  
  ld a, 0
  bit 6, e
  jr z, :+
  ld a, 1
  :
  
  ld hl, HALT_F
  ld [hl], a
  
  ld hl, $0000
  ld [hl], $00
  ret
  
RenderNum:
  ld b, 0
  ld e, a
  ld a, d
  cp 1
  ld a, e
  jr nz, .tens
.hundreds
  cp 100
  jr c, .endloopH
  sub 100
  inc b
  jr .hundreds
.endloopH
  ld c, a
  ld a, b
  ld [hli], a
  ld a, c
  ld b, 0
.tens
  cp 10
  jr c, .endloopT
  sub 10
  inc b
  jr .tens
.endloopT
  ld c, a
  ld a, b
  ld [hli], a
  ld a, c
  ld [hli], a
  ret
  
HANDLE_INPUT:
  ld hl, $c000
  ld a, [hl]

  ld hl, rJOYP
  ld [hl], JOYP_GET_BUTTONS
  ld b, a
  ld a, [hl]
  ld hl, $c000
  ld [hl], a
  ld a, b
  or [hl]
  bit 3, a
  jr z, :+
  bit 3, [hl]
  jr z, .handleStart
:
  bit 0, a
  jr z, :+
  bit 0, [hl]
  jr z, .handleA
:
  bit 1, a
  jr z, :+
  bit 1, [hl]
  jr z, .handleB
:
  ret

.handleStart
  ld hl, $6000
  ld [hl], 0
  ld [hl], 1
  ld hl, $0000
  ld [hl], $0A
  ld hl, $4000
  ld [hl], $0C
  ld hl, $A000
  bit 6, [hl]
  jr nz, :+
  set 6, [hl]
  jr :++
:
  res 6, [hl]
:
  ld hl, $0000
  ld [hl], $00
  ret
 
.handleA
  ld hl, $6000
  ld [hl], 0
  ld [hl], 1
  ld hl, $0000
  ld [hl], $0A
  ld hl, $4000
  ld [hl], $0C
  ld hl, $A000
  set 6, [hl]
  
  ld hl, $4000
  ld [hl], $08
  ld hl, $A000
  ld [hl], 0
  
  ld hl, $4000
  ld [hl], $09
  ld hl, $A000
  ld [hl], 0
  
  ld hl, $4000
  ld [hl], $0A
  ld hl, $A000
  ld [hl], 0
  
  ld hl, $4000
  ld [hl], $0B
  ld hl, $A000
  ld [hl], 0
  
  ld hl, $4000
  ld [hl], $0C
  ld hl, $A000
  ld [hl], 0
  ret
  
 .handleB
  ld hl, $6000
  ld [hl], 0
  ld [hl], 1
  ld hl, $0000
  ld [hl], $0A
  ld hl, $4000
  ld [hl], $0C
  ld hl, $A000
  set 6, [hl]
  
  ld hl, $4000
  ld [hl], $08
  ld hl, $A000
  ld [hl], 59
  
  ld hl, $4000
  ld [hl], $09
  ld hl, $A000
  ld [hl], 59
  
  ld hl, $4000
  ld [hl], $0A
  ld hl, $A000
  ld [hl], 23
  
  ld hl, $4000
  ld [hl], $0B
  ld hl, $A000
  ld [hl], 255
  
  ld hl, $4000
  ld [hl], $0C
  ld hl, $A000
  res 6, [hl]
  ret

SECTION "Tile data", ROM0

Tiles:
  dw `00333300, `03300330, `03000030, `03000030, `03000030, `03000030, `03300330, `00333300 ; $00
  dw `00033000, `00333300, `03303300, `03303300, `00003300, `00003300, `00003300, `03333330 ; $01
  dw `00033000, `00333300, `03300330, `00003300, `00033000, `00330000, `03300000, `03333330 ; $02
  dw `00033000, `00333300, `03300330, `00003300, `00003300, `03300330, `00333300, `00033000 ; $03
  dw `00003300, `00033330, `00330330, `03333330, `00000330, `00000330, `00000330, `00000330 ; $04
  dw `03333330, `03300000, `03300000, `03330000, `00033300, `00000330, `00000330, `03333300 ; $05
  dw `00333300, `03300330, `03300330, `03300000, `03333300, `03300330, `03300330, `00333300 ; $06
  dw `03333330, `00000330, `00000330, `00003300, `00003300, `00033000, `00033000, `00330000 ; $07
  dw `00333300, `03300330, `03300330, `00333300, `03300330, `03300330, `03300330, `00333300 ; $08
  dw `00333300, `03300330, `03300330, `00333330, `00000330, `03300330, `03300330, `00333300 ; $09
  dw `00000000, `00033000, `00033000, `00000000, `00000000, `00033000, `00033000, `00000000 ; $0a
  dw `00333300, `03300330, `03300000, `03300000, `03300000, `03300000, `03300330, `00333300 ; $0b / c
  dw `03333300, `03300330, `03300330, `03300330, `03300330, `03300330, `03300330, `03333300 ; $0c / d
  dw `03300330, `03300330, `03300330, `03333330, `03333330, `03300330, `03300330, `03300330 ; $0d / h
.end

SECTION "Tilemap", ROM0

Tilemap:
  db $00, $00, $00, $0a, $00, $00, $0a, $00, $00, $0a, $00, $00, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $0c, $0d, $0a, $00, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $0b, $ff, $0a, $00, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $0d, $ff, $0a, $00, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
  db $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff,  255,255,255,255,255,255,255,255,255,255,255,255
.end
