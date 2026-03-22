[ORG 0x7c00]
[BITS 16]

jmp _start

BALL_X: db 40
BALL_Y db 12
BALL_DX: db 1
BALL_DY db 1
PADDLE1_Y db 9
PADDLE2_Y db 9

SCORE_MSG: db "P1: "
PLAYER1_POINTS db "0 / P2: "
PLAYER2_POINTS db '0', 0

PLAYER1_WINNER_MSG db "P1 WON!", 0
PLAYER2_WINNER_MSG db "P2 WON!", 0

;[BP+0]  = DI
;[BP+2]  = SI
;[BP+4]  = BP
;[BP+6]  = original SP
;[BP+8]  = BX
;[BP+10] = DX
;[BP+12] = CX
;[BP+14] = AX


_start:
    mov ax, 0
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax

    mov sp, 0x7c00
    mov bp, sp

mainloop:
    call clear

    mov ah, [BALL_Y] ; ball Y
    mov al, [BALL_X] ; ball X
    call vga_draw

    mov dh, 1     ; row
    mov dl, 31    ; column
    mov ah, 02h
    mov bh, 0
    int 10h       ; move cursor

    mov si, SCORE_MSG
    call print_string

    ; process keyinput
    mov ah, 01h
    int 16h
    jz .no_key

    mov ah, 00h ; read key
    int 16h ; AL = ASCII

    cmp al, 'w'
    je .paddle_up
    cmp al, 's'
    je .paddle_down

    cmp al, 0 ; special key? (arrows)
    jne .no_key

    cmp ah, 0x48 ; Up arrow -> Player 2 up
    je .paddle2_up
    cmp ah, 0x50 ; Down arrow -> Player 2 down
    je .paddle2_down
    jmp .no_key

.paddle2_up:
    mov ah, [PADDLE2_Y]
    cmp ah, 0
    je .no_key
    dec byte [PADDLE2_Y]
    jmp .no_key

.paddle2_down:
    mov ah, [PADDLE2_Y]
    cmp ah, 21
    je .no_key
    inc byte [PADDLE2_Y]
    jmp .no_key

.paddle_up:
    mov ah, [PADDLE1_Y]
    cmp ah, 0
    je .no_key
    dec byte [PADDLE1_Y]   ; move paddle up
    jmp .no_key
.paddle_down:
    mov ah, [PADDLE1_Y]
    cmp ah, 21
    je .no_key
    inc byte [PADDLE1_Y]   ; move paddle down
    jmp .no_key
.no_key:

    mov cl, 0
    mov al, 78          ; P2 X
    mov bl, [PADDLE2_Y] ; P2 Y
.paddle2_draw_loop:
    mov ah, bl
    call vga_draw
    inc bl
    inc cl
    cmp cl, 4
    jl .paddle2_draw_loop

    mov cl, 0 ; increment
    mov al, 1 ; paddle X
    mov bl, [PADDLE1_Y] ; paddle Y
.paddle1_draw_loop:
    mov ah, bl ; get Y
    call vga_draw
    inc bl
    inc cl
    cmp cl, 4
    jl .paddle1_draw_loop

    ; update ball
    mov ah, [BALL_X]
    mov al, [BALL_Y]

    cmp ah, 0
    je .player2_win
    cmp ah, 79
    je .player1_win
    jmp .continue

.player1_win:
    mov ah, [PLAYER1_POINTS]
    inc ah
    mov [PLAYER1_POINTS], ah
    cmp ah, '9'
    je player1_winner
    jmp .setup_game
.player2_win:
    mov ah, [PLAYER2_POINTS]
    inc ah
    mov [PLAYER2_POINTS], ah
    cmp ah, '9'
    je player2_winner
    jmp .setup_game
.setup_game:
    mov bh, [BALL_DX]
    neg bh
    mov byte [BALL_DX], bh
    mov ah, 40
    mov al, 12
    jmp .restart_game

.continue:
    add ah, [BALL_DX]
    add al, [BALL_DY]
.restart_game:    
    mov byte [BALL_X], ah
    mov byte [BALL_Y], al

    ; check Y collision
    mov ah, [BALL_Y]
    cmp ah, 24
    je flip_ball_dy
    cmp ah, 0
    je flip_ball_dy

    ; continue
    jmp not_flip_ball_dy
flip_ball_dy:
    neg byte [BALL_DY]

not_flip_ball_dy:
    mov al, 1 ; P1 X
    mov bl, [PADDLE1_Y]
    call check_x_collision

    mov al, 78 ; P2 X
    mov bl, [PADDLE2_Y]
    call check_x_collision

    jmp _ball_not_collide
check_x_collision:
    pusha
    mov ah, [BALL_X] ; ball X
    mov bh, [BALL_Y] ; ball Y

    cmp ah, al ; is ball at paddle X?
    jne .no_collision

    ; check Y range
    cmp bh, bl ; ball Y >= paddle Y?
    jl .no_collision
    mov dl, bl
    add dl, 3 ; paddle height = 4
    cmp bh, dl
    jg .no_collision

    ; collision! reverse BALL_DX
    mov al, [BALL_DX]
    neg al
    mov [BALL_DX], al

.no_collision:
    popa
    ret

_ball_not_collide:

    call delay
    jmp mainloop

vga_draw: ; VGA size 80x25
    pusha
    mov bp, sp

    ; point data segment to VGA text
    ;mov bx, 0xb800
    ;mov ds, bx

    ; Draw block

    mov ah, 0x2
    mov bh, 0
    mov dl, byte [bp+14]
    mov dh, byte [bp+15]
    int 0x10

    mov ah, 0x0a ; write at cursor
    mov al, 219 ; block character
    mov bh, 0
    mov cx, 1
    int 0x10


    popa
    ret
clear:
    pusha
    ; clear screen
    mov ah, 0x2
    mov bh, 0
    mov dl, 0
    mov dh, 0
    int 0x10

    mov ah, 0x0a ; write at cursor
    mov al, 0 ; rectangle
    mov bh, 0
    mov cx, 80*25
    int 0x10   
    popa
    ret
delay:
    pusha
    mov ah, 00h
    int 1Ah ; get current ticks
    mov bx, dx
    add bx, 2 ; 18.2 ticks = 1 second
wait_loop:
    mov ah, 00h
    int 1Ah
    cmp dx, bx
    jb wait_loop
    popa
    ret
print_string:
    pusha
.next_char:
    lodsb
    cmp al, 0
    je .done
    mov ah, 0x0E
    mov bh, 0
    mov bl, 7
    int 0x10
    jmp .next_char
.done:
    popa
    ret
player1_winner:
    mov si, PLAYER1_WINNER_MSG
    jmp end_game
player2_winner:
    mov si, PLAYER2_WINNER_MSG
    jmp end_game
end_game:
    call clear
    mov dh, 11     ; row
    mov dl, 35    ; column
    mov ah, 02h
    mov bh, 0
    int 10h       ; move cursor
    call print_string
    hlt
    jmp $
times 510 - ($-$$) db 0
dw 0xaa55