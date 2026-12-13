#!/bin/sh
# Run from the repository root with ImageMagick 7 and the project SDK.
set -eu
brand=assets/brand
mkdir -p android/app/src/main/res/drawable-xxxhdpi
render() {
  magick -background none "$brand/mark.svg" -resize "$1" -gravity center -extent "$2" -strip "PNG32:$3"
}
render 650 1024x1024 "$brand/foreground.png"
magick "$brand/foreground.png" -channel RGB -fill white -colorize 100 +channel -strip "PNG32:$brand/monochrome.png"
magick -background none "$brand/mark.svg" -resize 760 -background '#101918' -gravity center -extent 1024x1024 -alpha remove -strip "PNG24:$brand/icon.png"
render 192 192x192 "$brand/mark.png"
for scale in 1 2 3; do
  suffix="@${scale}x"
  if [ "$scale" = 1 ]; then suffix=""; fi
  size=$((96 * scale))
  render "$size" "${size}x${size}" "ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage$suffix.png"
done
render 384 384x384 android/app/src/main/res/drawable-xxxhdpi/launch_mark.png
dart run icons_launcher:create
# Xcode generates device variants from the single opaque universal icon.
cp "$brand/icon.png" ios/Runner/Assets.xcassets/AppIcon.appiconset/AppIcon.png
