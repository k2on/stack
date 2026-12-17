#!/usr/bin/env bash
# A picture of each example's box, as the app running on this machine (or its simulator) draws it, into the folder
# given: the app is sent each example's page as facts, and draws the box itself (see ui_platform_apple's
# fact_server), named <id>@<pixels to a point>x.png. One request an example, waiting only for the view to settle.
#
#   pictures.sh <examples.txt> <folder>
#
# examples.txt has a line for each example, its page and its id, as the docs build writes it (docs/src/main.nim).
set -u
examples=$1 folder=$2
mkdir -p "$folder"
until curl -sf localhost:8765 >/dev/null; do sleep 0.2; done
while read -r page id; do
  facts="[{\"a\": \"router/location\", \"v\": \"$page\"}, {\"a\": \"router/compactColumn\", \"v\": \"detail\"}]"
  if curl -sf -D "$folder/.headers" -o "$folder/.picture" -d "$facts" "localhost:8765/snapshot/example-$id?scale=2"; then
    scale=$(tr -d '\r' < "$folder/.headers" | awk -F': ' 'tolower($1) == "x-scale" { print $2 }')
    mv "$folder/.picture" "$folder/$id@${scale:-1}x.png"
    echo "$id@${scale:-1}x"
  else
    echo "no picture of $id"
  fi
done < "$examples"
rm -f "$folder/.headers" "$folder/.picture"
