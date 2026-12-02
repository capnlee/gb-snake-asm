for file in gfx/png/*; do
    if [ -f "${file}" ]; then
        fileName=$(basename "${file}")
        output="gfx/2bpp/${fileName%.*}.2bpp"
        if [ ! -e "${output}" ] || [ "${file}" -nt "${output}" ]; then
            rgbgfx -c "#FFFFFF,#C0C0C0,#808080,#000000;" -o "${output}" "${file}"
        fi
    fi
done

object_files=()
for file in src/*.asm; do
    [ -f "${file}" ] || continue
    object="o/$(basename "${file}" .asm).o"
    rgbasm -o "${object}" "${file}" || exit $?
    object_files+=("${object}")
done

if [ "${#object_files[@]}" -eq 0 ]; then
    printf 'No assembly source files found in src/\n' >&2
    exit 1
fi

rgblink -o dist/snake.gb "${object_files[@]}"
rgbfix -v -p 0xFF dist/snake.gb 
rgblink -n dist/snake.sym "${object_files[@]}"