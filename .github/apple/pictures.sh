#!/usr/bin/env bash
# Pictures of each example, as the app running on this machine (or its simulator) draws it, into the folder given:
# the app is sent each example's page as facts, and draws them itself (see ui_platform_apple's fact_server). One
# request a picture, waiting only for the view to settle.
#
#   pictures.sh <examples.txt> <folder> [suffix]
#
# For each example, with the suffix (-dark) after its id:
#   <id><suffix>@2x.png       its box, the name the docs' pages link to. Made 1400x700 pixels, the web's box at 2
#                             pixels to a point, so each device's shows the same size: the box is as wide as a
#                             device's page, an iPhone's narrower, and a Mac draws at its screen's pixels to a point,
#                             on a CI runner 1.
#   full/<id><suffix>.png     the whole window, as drawn
#
# examples.txt has a line for each example, its page and its id, as the docs build writes it (docs/src/main.nim).
set -u
examples=$1 folder=$2 suffix=${3:-}
mkdir -p "$folder/full"
until curl -sf localhost:8765 >/dev/null; do sleep 0.2; done
while read -r page id; do
  # the page, its detail alone: the sidebar beside it on an iPad throws a shadow over the box's edge
  facts="[{\"a\": \"router/location\", \"v\": \"$page\"}, {\"a\": \"router/compactColumn\", \"v\": \"detail\"},
          {\"a\": \"router/sidebarVisibility\", \"v\": \"detailOnly\"}]"
  if curl -sf -o "$folder/.picture.png" -d "$facts" "localhost:8765/snapshot/example-$id?scale=2"; then
    size=$(sips -g pixelWidth -g pixelHeight "$folder/.picture.png" | awk '/pixel/ { printf "%s ", $2 }')
    sips -z 700 1400 "$folder/.picture.png" >/dev/null
    mv "$folder/.picture.png" "$folder/$id$suffix@2x.png"
    curl -sf -o "$folder/full/$id$suffix.png" "localhost:8765/snapshot?scale=2" || echo "no picture of the window at $id"
    echo "$id$suffix (box drawn ${size% })"
  else
    echo "no picture of $id$suffix"
  fi
done < "$examples"
rm -f "$folder/.picture.png"
