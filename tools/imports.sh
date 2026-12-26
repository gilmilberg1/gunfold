#!/bin/bash
# imports.sh FOLDER... : the pictures of these worlds go to the phone's memory compressed, in the good format, with smaller copies for the distance
cd "$(dirname "$0")/../game"
for d in "$@"; do for f in worlds/$d/*.import worlds/$d/prize/*.import worlds/$d/offer/*.import; do case $f in *lands.png.import|*"*"*) continue;; esac
sed -i 's/^compress\/mode=.*/compress\/mode=2/; s/^compress\/high_quality=.*/compress\/high_quality=true/; s/^mipmaps\/generate=.*/mipmaps\/generate=true/; s/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' "$f"; done; done
