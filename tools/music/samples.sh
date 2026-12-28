#!/usr/bin/env bash
# Downloads the samples of the music, all public domain (game/features/sound/SOURCES.md).
# Usage: tools/music/samples.sh <folder>
set -euo pipefail

folder="${1:?folder for the samples}"
guitar=6f4eb1b092acc88f5448cea1a0001bd07b971af8
orchestra=https://raw.githubusercontent.com/sgossner/VSCO-2-CE/52ceb8232052f43e60090dbdccc6eff7d0252ac2

# Single files: the whole orchestra has more than 2 GB.
get() { curl --fail --silent --show-error --location --create-dirs --output "$folder/$2" "$orchestra/$1"; }

git clone --quiet https://github.com/freepats/spanish-classical-guitar "$folder/guitar-source"
git -C "$folder/guitar-source" checkout --quiet "$guitar"
mkdir -p "$folder/guitar"
cp "$folder"/guitar-source/samples/*.flac "$folder/guitar/"
for note in G0 A%230 C1 D1 E1 F%231; do
  get "Strings/Solo%20Contrabass/SusVib/BKCtbss_SusVib_${note}_v1_rr1.wav" "bass/${note/\%23/#}.wav"
done
for note in G1 B1 D2 F2 A2 C3 E3; do
  get "Strings/Cello%20Section/susvib/susvib_${note}_v1_1.wav" "cello/$note.wav"
done
get Percussion/gongHit_p.wav drums/gong.wav
get Percussion/BDrumNewhit_v1_rr1_Sum.wav drums/deep.wav
get Percussion/Timpani/Timpani2_Hit_v1_rr1_Sum.wav drums/timpani.wav
