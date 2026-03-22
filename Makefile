all:
	nasm -f bin game.asm -o game.bin
	qemu-system-i386 game.bin
run:
	qemu-system-i386 game.bin

.PHONY: run
