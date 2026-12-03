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
echo "Packing $app into one release zip"
python3 - "$out" "$app" "$pair" "$src3" "$tgt3" "$url" "$(cd "$(dirname "$0")/.." && pwd)" <<'PY'
import hashlib, json, os, sys, zipfile
out, app, pair, src, tgt, url, repo = sys.argv[1:]
names = ["config.json", "model.bin", "shared_vocabulary.json", "source.spm", "target.spm"]
files = []
total = 0
for name in names:
    data = open(os.path.join(out, name), "rb").read()
    total += len(data)
    files.append({"name": name, "bytes": len(data),
                  "sha256": hashlib.sha256(data).hexdigest()})
zip_name = f"opus-mt-{app}-int8-v2.zip"
zip_path = os.path.join(os.path.dirname(out.rstrip("/")), zip_name)
with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_STORED) as z:
    for name in names + ["LICENSE", "NOTICE"]:
        path = os.path.join(out, name) if name in names else os.path.join(repo, name)
        if not os.path.exists(path):
            continue
        data = open(path, "rb").read()
        zi = zipfile.ZipInfo(name, date_time=(2026, 12, 3, 0, 0, 0))
        zi.compress_type = zipfile.ZIP_STORED
        zi.external_attr = 0o644 << 16
        z.writestr(zi, data)
zip_bytes = open(zip_path, "rb").read()
entry = {
    "id": app, "opusPair": pair,
    "source": {"iso3": src}, "target": {"iso3": tgt},
    "upstream": {"officialZip": url},
    "conversion": {"tool": "ct2-opus-mt-converter", "quantization": "int8"},
    "archive": {"name": zip_name, "bytes": len(zip_bytes),
                "sha256": hashlib.sha256(zip_bytes).hexdigest()},
    "installedBytes": total, "files": files,
}
print(json.dumps(entry, indent=2))
print("\nZip:", zip_path, len(zip_bytes), "bytes")
PY

echo
echo "Files in $out:"
ls -l "$out"
