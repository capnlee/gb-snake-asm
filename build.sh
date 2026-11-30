for file in gfx/png/*; do
    if [ -f "${file}" ]; then
        fileName=$(basename "${file}")
        output="gfx/2bpp/${fileName%.*}.2bpp"
        if [ ! -e "${output}" ] || [ "${file}" -nt "${output}" ]; then
            rgbgfx -c "#FFFFFF,#C0C0C0,#808080,#000000;" -o "${output}" "${file}"
        fi
    fi
done
rgbasm -o o/main.o src/main.asm 
rgbasm -o o/tiles.o src/tiles.asm
rgblink -o dist/snake.gb o/main.o o/tiles.o
rgbfix -v -p 0xFF dist/snake.gb 
rgblink -n dist/snake.sym o/main.o o/tiles.o