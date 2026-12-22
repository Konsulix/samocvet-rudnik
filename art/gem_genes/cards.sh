# bash art/gem_genes/cards.sh <out folder> <stone> ... — phone cards of many stones, three games at a time
G="C:/Users/Максим/Desktop/godot/Godot_v4.7.2-stable_win64_console.exe"; O="$(cygpath -m "$PWD")/$1"; shift; a=("$@"); n=${#a[@]}; k=$(( (n+2)/3 ))
for i in 0 1 2; do p=$(IFS=,; echo "${a[*]:$((i*k)):$k}"); [ -n "$p" ] && timeout 110 "$G" --path godot --resolution 585x1266 res://tests/gem_genes.tscn -- save=gc$i quiet cards px=320 stones=$p out="$O" $EXTRA 2>&1 | grep -iE "error" | sort | uniq -c & done; wait
