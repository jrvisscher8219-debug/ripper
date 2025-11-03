#!/bin/bash
# Gebruik: ./scraper.sh <ebook.json> <output_path>
# Vereisten: jq, wget, img2pdf, zip

set -e

# === 1️⃣ Invoercontrole ===
if [ -z "$1" ] || [ -z "$2" ]; then
  echo "Gebruik: $0 <ebook.json> <output_path>"
  echo "Voorbeeld: $0 ebook.json ./test/path/"
  exit 1
fi

JSON_FILE="$1"
OUTPUT_ROOT="$2"

RAW_DIR="$OUTPUT_ROOT/raw"
PDF_FILE="$OUTPUT_ROOT/book.pdf"
ZIP_FILE="$OUTPUT_ROOT/output.zip"

# === 2️⃣ Voorbereiden directories ===
mkdir -p "$RAW_DIR"

echo "[1/5] JSON-bestand: $JSON_FILE"
echo "[2/5] Downloadmap:  $RAW_DIR"

# === 3️⃣ Haal paginabestanden op ===
PAGE_FILES=$(jq -r '.ebooks[0].pageFiles[]' "$JSON_FILE")
BASE_URL="https://apps.noordhoff.nl/api/ebook-assets"

echo "[3/5] Download pagina’s..."
i=1
for file in $PAGE_FILES; do
  URL="$BASE_URL/$file"_4.png
  FILE_NUM=$(printf "%03d" "$i")
  OUTFILE="$RAW_DIR/page_$FILE_NUM.png"
  echo "  -> Pagina $i"
  wget -q -O "$OUTFILE" "$URL"
  ((i++))
done

# === 4️⃣ Maak PDF ===
echo "[4/5] Maak PDF van afbeeldingen..."
if ! command -v img2pdf &>/dev/null; then
  echo "Fout: img2pdf ontbreekt. Installeer met: pip install img2pdf"
  exit 1
fi

img2pdf "$RAW_DIR"/page_*.png -o "$PDF_FILE"

# === 5️⃣ Zip het resultaat ===
echo "[5/5] Maak zip-bestand..."
if ! command -v zip &>/dev/null; then
  echo "Fout: zip ontbreekt. Installeer met: sudo apt install zip"
  exit 1
fi

(
  cd "$OUTPUT_ROOT"
  zip -r "output.zip" .
)

echo "✅ Klaar!"
echo "PDF-bestand: $PDF_FILE"
echo "ZIP-bestand: $ZIP_FILE"
