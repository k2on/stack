#!/usr/bin/env bash
# Pictures of each example, as the app running on this machine (or its simulator) draws it, into the folder given:
# the app is sent each example's page as facts, and draws them itself (see ui_platform_apple's fact_server). One
# request a picture, waiting only for the view to settle.
#
#   pictures.sh <examples.txt> <folder> [suffix]
#
# The app's fact server is on STACK_FACTS_PORT, or 8765.
# For each example, with the suffix (-dark) after its id:
#   <id><suffix>@2x.png       its box, the name the docs' pages link to, at the size the device drew it, so its
#                             controls show their own size: at 2 pixels to a point (a Mac draws at its screen's, on a
#                             CI runner 1, and its picture is doubled), and exactly 2:1, as the box is but for its
#                             points' rounding.
#   full/<id><suffix>.png     the whole window, as drawn
# An example whose line ends with "window" is a window's whole view, its page the example alone: its picture is
# the whole window, 2:1 as every picture is (a Mac's is; an iPhone's tall screen is cropped to a band centered on
# what it draws, found by ImageMagick's trim), at 2 pixels to a point, with its split view's sidebar shown.
#
# examples.txt has a line for each example, its page and its id, as the docs build writes it (docs/src/main.nim).
set -u
examples=$1 folder=$2 suffix=${3:-}
server=localhost:${STACK_FACTS_PORT:-8765}
mkdir -p "$folder/full"
until curl -sf "$server" >/dev/null; do sleep 0.2; done
while read -r page id kind; do
  if [ "$kind" = window ]; then
    facts="[{\"a\": \"router/location\", \"v\": \"$page\"}, {\"a\": \"router/compactColumn\", \"v\": \"sidebar\"},
            {\"a\": \"router/sidebarVisibility\", \"v\": \"all\"}]"
    if curl -sf -D "$folder/.headers" -o "$folder/.picture.png" -d "$facts" "$server/snapshot?scale=2"; then
      scale=$(tr -d '\r' < "$folder/.headers" | awk -F': ' 'tolower($1) == "x-scale" { print $2 }')
      w=$(sips -g pixelWidth "$folder/.picture.png" | awk '/pixelWidth/ { print $2 }')
      h=$(sips -g pixelHeight "$folder/.picture.png" | awk '/pixelHeight/ { print $2 }')
      w=$((w * 2 / ${scale:-2})) h=$((h * 2 / ${scale:-2}))
      sips -z "$h" "$w" "$folder/.picture.png" >/dev/null
      cp "$folder/.picture.png" "$folder/full/$id$suffix.png"
      if [ "$h" -gt $((w / 2)) ]; then
        # what's drawn, from the trimmed picture's box (WxH+X+Y), and a band w/2 high centered on it, in the screen
        read -r top tall < <(magick "$folder/.picture.png" -fuzz 2% -trim -format '%Y %h' info: | tr -d '+')
        y=$((top + tall / 2 - w / 4))
        y=$((y < 0 ? 0 : y > h - w / 2 ? h - w / 2 : y))
        magick "$folder/.picture.png" -crop "${w}x$((w / 2))+0+$y" +repage "$folder/.picture.png"
      fi
      mv "$folder/.picture.png" "$folder/$id$suffix@2x.png"
      echo "$id$suffix (window drawn $w $h at ${scale:-2}x)"
    else
      echo "no picture of $id$suffix"
    fi
    continue
  fi
  # the page, its detail alone: a sidebar beside it, on a wide screen, can throw a shadow over the box's edge
  facts="[{\"a\": \"router/location\", \"v\": \"$page\"}, {\"a\": \"router/compactColumn\", \"v\": \"detail\"},
          {\"a\": \"router/sidebarVisibility\", \"v\": \"detailOnly\"}]"
  if curl -sf -D "$folder/.headers" -o "$folder/.picture.png" -d "$facts" "$server/snapshot/example-$id?scale=2"; then
    scale=$(tr -d '\r' < "$folder/.headers" | awk -F': ' 'tolower($1) == "x-scale" { print $2 }')
    w=$(sips -g pixelWidth "$folder/.picture.png" | awk '/pixelWidth/ { print $2 }')
    h=$(sips -g pixelHeight "$folder/.picture.png" | awk '/pixelHeight/ { print $2 }')
    size="$w $h at ${scale:-2}x"
    w=$((w * 2 / ${scale:-2})) h=$((h * 2 / ${scale:-2}))
    sips -z "$h" "$w" "$folder/.picture.png" >/dev/null
    sips -c $((w / 2)) "$w" "$folder/.picture.png" >/dev/null  # the middle, 2:1
    mv "$folder/.picture.png" "$folder/$id$suffix@2x.png"
    curl -sf -o "$folder/full/$id$suffix.png" "$server/snapshot?scale=2" || echo "no picture of the window at $id"
    echo "$id$suffix (box drawn $size)"
  else
    echo "no picture of $id$suffix"
  fi
done < "$examples"
rm -f "$folder/.picture.png" "$folder/.headers"
