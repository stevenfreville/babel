#!/bin/bash
# Tous les films de la page : quatre versions (celle du jeu et les trois essais), la maison et la tour,
# à la vue du jeu et de près. Quatre rendus à la fois.
cd "$(dirname "$0")"
run() { # nom variante longueur [variables...]
  local n=$1 v=$2 len=$3; shift 3
  env "$@" LEN=$len bash render.sh "$n" "$v" > "${OUT:-out}/$n.txt" 2>&1
}
mkdir -p "${OUT:-out}"
for pair in "actuel: 360" "a:a 360" "b:b 360" "c:c 348"; do
  set -- $pair; name=${1%%:*}; var=${1#*:}; len=$2
  run "$name-maison-jeu" "$var" $len X=1 &
  run "$name-maison-pres" "$var" $len PRES=1 ZOOM=27 &
  run "$name-tour-jeu" "$var" $len SCENE=etage &
  run "$name-tour-pres" "$var" $len SCENE=etage PRES=1 ZOOM=30 BAS=1.8 &
  wait
done
grep -H "exit\|PERF\|rror" "${OUT:-out}"/*.txt
