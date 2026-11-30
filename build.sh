rgbasm -o o/main.o src/main.asm 
rgbasm -o o/tiles.o src/tiles.asm
rgblink -o dist/snake.gb o/main.o o/tiles.o
rgbfix -v -p 0xFF dist/snake.gb 
rgblink -n dist/output.sym o/main.o o/tiles.o