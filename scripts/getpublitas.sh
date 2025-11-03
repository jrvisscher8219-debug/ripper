#!/bin/sh
#
# Generates PDF from Publitas images (online folder service)
# Stores generated PDF, JSON, meta information, and zips everything.
#
# Requirements:
# - wget
# - jq
# - img2pdf
# - zip (for zipping)
#

set -u

log() {
  echo "[`date '+%Y-%m-%d %H:%M:%S'`] $@"
}

if [ $# -ne 2 ]; then
  echo "Usage: $0 <publitas_folder_url> <output_folder>"
  exit 1
fi

URL="$1"
OUT="$2"
NAME=`basename "$OUT"`

RAW_DIR="$OUT/raw"
mkdir -p "$RAW_DIR"

log "Output folder: $OUT"
log "Raw images folder: $RAW_DIR"

# Download the Publitas page
PAGE="$RAW_DIR/page.html"
log "Fetching Publitas page from: $URL"
if ! wget -q -O "$PAGE" "$URL"; then
  log "❌ Failed to download the page."
  exit 1
fi

# Extract embedded JSON
JSON="$OUT/book.json"
log "Extracting JSON data from the page..."
perl -0777 -ne '
  if (m/(?:var|window\.)\s*(?:data|publication|publitasData)\s*=\s*(\{.*?\});/s) {
    print $1;
  } elsif (m/(?:var|window\.)\s*(?:data|publication|publitasData)\s*=\s*(\[.*?\]);/s) {
    print $1;
  }
' "$PAGE" > "$JSON" || true

if [ ! -s "$JSON" ]; then
  log "❌ Failed to extract JSON data."
  exit 1
fi
log "✅ JSON saved as: $JSON"

# Extract image URLs
IMG_LIST="$RAW_DIR/img_urls"
jq -r '.spreads[].pages[].images | .at2400 // .at2000 // .at1600 // .at1200 // .at1000 // .at800 // .at600 // .at400 // .at200' "$JSON" > "$IMG_LIST" 2>/dev/null || true

if [ ! -s "$IMG_LIST" ]; then
  log "❌ No image URLs found in JSON."
  exit 1
fi

IMG_COUNT=`wc -l < "$IMG_LIST" | tr -d ' '`
log "Found $IMG_COUNT image URLs."

# Download all images
i=1
while IFS= read -r u; do
  TARGET="$RAW_DIR/image-page-`printf "%04d" $i`.jpg"
  log "Downloading image $i/$IMG_COUNT -> $TARGET"
  echo "$u" > "$RAW_DIR/cur_url"
  if ! wget -q --base="$URL" -O "$TARGET" -i "$RAW_DIR/cur_url"; then
    log "⚠️  Failed to download image: $u"
  else
    log "✅ Downloaded image: $TARGET"
  fi
  i=$((i+1))
done < "$IMG_LIST"

log "All images downloaded successfully."

# Generate PDF
PDF="$OUT/book.pdf"
log "Generating PDF: $PDF"
if img2pdf "$RAW_DIR"/*.jpg -o "$PDF"; then
  log "✅ PDF created successfully."
else
  log "❌ PDF creation failed. Check img2pdf or permissions."
  exit 1
fi

# Create meta.json
META="$OUT/meta.json"
echo "{\"created\": \"$(date '+%Y-%m-%d %H:%M:%S')\", \"source\": \"$URL\", \"images\": $IMG_COUNT}" > "$META"
log "Meta saved as: $META"

# Zip everything 
ZIP="$OUT/${NAME}.zip"
log "Creating ZIP archive: $ZIP"
(
  cd "$OUT" || exit 1
  if zip -r -q "${NAME}.zip" ./*; then
    log "✅ ZIP created successfully: $ZIP"
  else
    log "❌ Failed to create ZIP."
    exit 1
  fi
)

log "✅ Done! Output folder structure:"
log "$OUT/"
log "├─ raw/        (images)"
log "├─ book.json"
log "├─ meta.json"
log "├─ book.pdf"
log "└─ ${NAME}.zip"
