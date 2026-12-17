#!/usr/bin/env bash
# A picture of each example's box, as the app running on this machine (or its simulator) draws it, into the folder
# given: the app is sent each example's page as facts, and draws the box itself (see ui_platform_apple's
# fact_server), as <id>@2x.png, the name the docs' pages link to. Every picture is made 1400x700 pixels, the web's
# box at 2 pixels to a point, so each device's shows the same size: the box is as wide as a device's page, an
# iPhone's narrower, and a Mac draws at its screen's pixels to a point, on a CI runner 1. One request an example,
# waiting only for the view to settle.
#
#   pictures.sh <examples.txt> <folder>
#
# examples.txt has a line for each example, its page and its id, as the docs build writes it (docs/src/main.nim).
set -u
examples=$1 folder=$2
mkdir -p "$folder"
until curl -sf localhost:8765 >/dev/null; do sleep 0.2; done
while read -r page id; do
  # the page, its detail alone: the sidebar beside it on an iPad throws a shadow over the box's edge
  facts="[{\"a\": \"router/location\", \"v\": \"$page\"}, {\"a\": \"router/compactColumn\", \"v\": \"detail\"},
          {\"a\": \"router/sidebarVisibility\", \"v\": \"detailOnly\"}]"
  if curl -sf -D "$folder/.headers" -o "$folder/.picture.png" -d "$facts" "localhost:8765/snapshot/example-$id?scale=2"; then
    size=$(sips -g pixelWidth -g pixelHeight "$folder/.picture.png" | awk '/pixel/ { printf "%s ", $2 }')
    sips -z 700 1400 "$folder/.picture.png" >/dev/null
    mv "$folder/.picture.png" "$folder/$id@2x.png"
    echo "$id (drawn ${size% })"
  else
    echo "no picture of $id"
  fi
done < "$examples"
rm -f "$folder/.headers" "$folder/.picture.png"
