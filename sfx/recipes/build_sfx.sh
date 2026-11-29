#!/bin/zsh
# Звуки первой зоны «Меч и миска»: рецепт sfx/recipes/<имя>.json → sfx/<имя>.wav.
# Все с одной громкостью момента (-16 LUFS, как --lufs у earshot), потом check_sfx.py срезает тишину в хвосте,
# сглаживает концы (без щелчков) и печатает длину, пик и громкость.
#
#   zsh sfx/recipes/build_sfx.sh            все
#   zsh sfx/recipes/build_sfx.sh claw hurt  только эти
set -e
ROOT=${0:A:h:h:h}
E=$ROOT/tools/earshot/.venv/bin/earshot
PY=$ROOT/tools/earshot/.venv/bin/python
export TMPDIR=/Volumes/Work/lab/_времянка/tmp
LUFS=-16
NAMES=($@)
(( ${#NAMES} )) || NAMES=(claw hurt laser doorbell cucumber robovac purr win sleep shutter)
OUT=()
for n in $NAMES; do
  $E make --recipe $ROOT/sfx/recipes/$n.json --lufs $LUFS -o $ROOT/sfx/$n.wav > /dev/null
  OUT+=($ROOT/sfx/$n.wav)
done
$PY $ROOT/sfx/recipes/check_sfx.py --fix $OUT
