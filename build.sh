for file in gfx/png/*; do
    if [ -f "${file}" ]; then
        fileName=$(basename "${file}")
        rgbgfx -c "#FFFFFF,#C0C0C0,#808080,#000000;" -o "gfx/2bpp/${fileName%.*}.2bpp" "${file}"
    fi
done
rgbasm -o o/main.o src/main.asm 
rgbasm -o o/tiles.o src/tiles.asm
rgblink -o dist/snake.gb o/main.o o/tiles.o
rgbfix -v -p 0xFF dist/snake.gb 
rgblink -n dist/output.sym o/main.o o/tiles.o