rgbasm -o main.o main.asm 
rgbasm -o tiles.o tiles.asm
rgblink -o output.gb main.o  tiles.o
rgbfix -v -p 0xFF output.gb 
rgblink -n output.sym main.o tiles.o