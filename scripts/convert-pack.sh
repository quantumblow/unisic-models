#!/usr/bin/env bash
# Convert one official OPUS-MT archive into the five-file CTranslate2 int8 pack
# Unisic downloads. The pair name is the OPUS-MT-train name (ISO 639-3, e.g.
# eng-zho); the app id is the short form Unisic uses (en-zh).
#
# Requires: curl, unzip, python3 with ctranslate2 (which provides
# ct2-opus-mt-converter). The conversion runs locally; nothing is uploaded.
#
# Usage:
#   scripts/convert-pack.sh <src3> <tgt3> <opus-date> <app-id> [work-dir]
# Example:
#   scripts/convert-pack.sh eng zho 2020-07-17 en-zh
set -euo pipefail

src3="${1:?usage: convert-pack.sh <src3> <tgt3> <opus-date> <app-id> [work-dir]}"
tgt3="${2:?usage: convert-pack.sh <src3> <tgt3> <opus-date> <app-id> [work-dir]}"
date="${3:?usage: convert-pack.sh <src3> <tgt3> <opus-date> <app-id> [work-dir]}"
app="${4:?usage: convert-pack.sh <src3> <tgt3> <opus-date> <app-id> [work-dir]}"
work="${5:-$(mktemp -d)}"
pair="${src3}-${tgt3}"
url="https://object.pouta.csc.fi/Tatoeba-MT-models/${pair}/opus-${date}.zip"
zip="$work/opus-${date}.zip"

mkdir -p "$work"
if [ ! -f "$zip" ]; then
    echo "Downloading $url"
    curl -fL --http1.1 --retry 5 --retry-delay 5 -o "$zip" "$url"
fi

rm -rf "$work/upstream"
mkdir -p "$work/upstream"
unzip -q "$zip" -d "$work/upstream"

# The archive is normally flat, but accept one wrapper directory too.
model_dir="$work/upstream"
if [ ! -f "$model_dir/model.npz" ]; then
    model_dir="$(find "$work/upstream" -name model.npz -printf '%h\n' | head -1)"
fi
[ -n "$model_dir" ] && [ -f "$model_dir/model.npz" ] \
    || { echo "ERROR: model.npz not found in $zip" >&2; exit 1; }

out="$work/$app"
rm -rf "$out"
echo "Converting $pair to $out"
ct2-opus-mt-converter --model_dir "$model_dir" --output_dir "$out" \
    --quantization int8 --force

# The converter normally keeps the SentencePiece files; make sure they are there.
for f in source.spm target.spm; do
    [ -f "$out/$f" ] || cp "$model_dir/$f" "$out/$f"
done

echo
echo "Pack $app ($pair), catalog entry:"
python3 - "$out" "$app" "$pair" "$src3" "$tgt3" "$url" <<'PY'
import hashlib, json, os, sys
out, app, pair, src, tgt, url = sys.argv[1:]
files = []
total = 0
for name in ["config.json", "model.bin", "shared_vocabulary.json", "source.spm", "target.spm"]:
    path = os.path.join(out, name)
    data = open(path, "rb").read()
    total += len(data)
    files.append({"name": name, "bytes": len(data),
                  "sha256": hashlib.sha256(data).hexdigest()})
entry = {
    "id": app, "opusPair": pair,
    "source": {"iso3": src}, "target": {"iso3": tgt},
    "upstream": {"officialZip": url},
    "conversion": {"tool": "ct2-opus-mt-converter", "quantization": "int8"},
    "totalBytes": total, "files": files,
}
print(json.dumps(entry, indent=2))
PY

echo
echo "Files in $out:"
ls -l "$out"
