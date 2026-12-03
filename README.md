# Unisic translation models

CTranslate2 int8 conversions of Helsinki-NLP OPUS-MT models, downloaded by
Unisic's built-in translation engine. Unisic itself is at
<https://github.com/quantumblow/unisic>.

This repository carries model data only. It is a separate release stream on
purpose: the Unisic beta updater reads the newest release of the application
repository, and model assets must never be mistaken for an app release.

The language pairs and naming follow
[Helsinki-NLP/OPUS-MT-train](https://github.com/Helsinki-NLP/OPUS-MT-train).
`catalog.json` is the machine-readable list; it records each pack's OPUS pair
name, the official model archive, the Hugging Face revision, the license and
every file hash. Add a pair there before adding a release.

## Why this repository exists

The official OPUS-MT downloads are Marian PyTorch archives (`model.npz`,
`config.json`, `vocabulary.json`, `source.spm`, `target.spm`), not the
CTranslate2 format. CTranslate2 cannot load them directly: a conversion step
with Python and the CTranslate2 converter is required. Unisic has no Python or
PyTorch runtime, so it downloads the converted int8 files from here at runtime.
Every pack records the official archive and the exact Hugging Face revision it
was converted from, so this is a conversion mirror, not a different model.

The official archives are:

| App id | OPUS pair | Official archive | License |
| --- | --- | --- | --- |
| `en-zh` | `eng-zho` | [opus-2020-07-17.zip](https://object.pouta.csc.fi/Tatoeba-MT-models/eng-zho/opus-2020-07-17.zip), 288,947,487 bytes | Apache-2.0 (Hugging Face model card; the OPUS-MT-train README describes the collection as CC-BY-4.0) |
| `zh-en` | `zho-eng` | [opus-2020-07-17.zip](https://object.pouta.csc.fi/Tatoeba-MT-models/zho-eng/opus-2020-07-17.zip), 288,654,138 bytes | CC-BY-4.0 |

## Packs

| Release | Direction | Zip (bytes) | Upstream | Upstream revision | License |
| --- | --- | --- | --- | --- | --- |
| `opus-mt-en-zh-int8-v2` | English to Chinese | 82,496,669 | `Helsinki-NLP/opus-mt-en-zh` | `408d9bc410a388e1d9aef112a2daba955b945255` | Apache-2.0 |
| `opus-mt-zh-en-int8-v2` | Chinese to English | 82,496,952 | `Helsinki-NLP/opus-mt-zh-en` | `cf109095479db38d6df799875e34039d4938aaa6` | CC-BY-4.0 |

Each release carries ONE zip, because five separate assets per direction
clutter the release page and make a manual download fiddly. The zip holds the
five files below plus `LICENSE` and `NOTICE`; the app downloads only the zip,
checks its SHA-256, extracts the five model files and verifies each against its
own pin. The old `-v1` releases still have the five separate files; they are
kept for history and are no longer used by the app.

Inside the zip, a pack is exactly five files:

| File | Bytes (en-zh) | SHA-256 (en-zh) | Bytes (zh-en) | SHA-256 (zh-en) |
| --- | --- | --- | --- | --- |
| `config.json` | 223 | `8f6496adfc930cbfecbe8281112197705c488fab47d34b4829b06d7f478909af` | 223 | `8f6496adfc930cbfecbe8281112197705c488fab47d34b4829b06d7f478909af` |
| `model.bin` | 79,567,635 | `327584c20bb83c7e89d595bcfa30b6ef3771c10816f707e892c4bbb1f808a8fb` | 79,567,635 | `e4955858cae9542bef37424a9b79720e3db2f32501fe62264c0cd3eac6319777` |
| `shared_vocabulary.json` | 1,303,887 | `37314a6abb25ed8f8497498aeeb31fcea98de892bf00ff7c2e8c966b26fe0b82` | 1,303,998 | `acbf13516c56af2bb78ebdb770c2e4648fd8232ddd17af75298119cbfa7ee33d` |
| `source.spm` | 806,435 | `5775ddc9e3ff2fae91554da56468ad35ff56edaba870fea74447bc7234bfdaa8` | 804,677 | `e27a3a1b539f4959ec72ea60e453f49156289f95d4e6000b29332efc45616203` |
| `target.spm` | 804,600 | `81dc94efa84e4025ef38d25d5d07429fe41e3eb29d44003f1db6fe98487b0052` | 806,530 | `6a881f4717cd7265f53fea54fd3dc689c767c05338fac7a4590f3088cb2d7855` |

The same numbers are pinned in Unisic's `src/translate/TranslationModels.cpp`,
together with the zip's own size and SHA-256; a file or archive that does not
match is rejected before CTranslate2 loads it.

## Conversion

The packs were produced on Fedora 43 with CTranslate2 4.9.1 (source build,
`WITH_DNNL=ON`, `WITH_MKL=OFF`), Python 3.14.10, Transformers 5.24.1 and
Torch 2.15.0+cpu:

```sh
ct2-transformers-converter \
  --model Helsinki-NLP/opus-mt-en-zh \
  --revision 408d9bc410a388e1d9aef112a2daba955b945255 \
  --output_dir opus-mt-en-zh-int8 \
  --quantization int8 --force
# The converter does not copy the SentencePiece models; take them from the
# upstream snapshot and keep the names CTranslate2 expects.
cp source.spm target.spm opus-mt-en-zh-int8/
```

`opus-mt-zh-en-int8` uses the same command with
`Helsinki-NLP/opus-mt-zh-en` and revision
`cf109095479db38d6df799875e34039d4938aaa6`.

Both packs were exercised through `src/translate/LocalTranslator.cpp` before
release: `Language.` -> `语言。`, `设置` -> `Settings`, and the output of a
21-line OCR page was checked by hand.

## License and attribution

- `opus-mt-en-zh` weights: Apache-2.0, trained by the Helsinki-NLP group at the
  University of Helsinki. See `LICENSE` and `NOTICE`.
- `opus-mt-zh-en` weights: CC-BY-4.0, same authors. See `NOTICE`; the license
  text is at <https://creativecommons.org/licenses/by/4.0/legalcode>.
- The CTranslate2 conversion format does not add a license of its own; the
  upstream model licenses govern the weights.

Each release attaches `LICENSE` and `NOTICE` next to the five model files.

## Immutability

A published asset is never replaced. A changed model is a new tag with a
`-v2` suffix, and the application pins change with it.

## Adding a language pair

1. Pick the OPUS pair name and its official archive from
   `https://object.pouta.csc.fi/Tatoeba-MT-models/<src3>-<tgt3>/`.
2. Convert it with `scripts/convert-pack.sh <src3> <tgt3> <opus-date> <app-id>`.
   The script downloads the official archive, runs `ct2-opus-mt-converter`
   with int8, and prints the `catalog.json` entry with sizes and SHA-256 values.
3. Create a release tag `<app-id>-int8-v2` (bump the suffix for a changed
   model) and upload ONE zip containing the five files plus `LICENSE` and
   `NOTICE`.
4. Add the pack, its zip size and SHA-256, and the inner file pins to
   `catalog.json` and to Unisic's pinned list. The app shows one Settings row per
   pinned pack and needs no other model-specific code.

The current Unisic release supports `en-zh` and `zh-en`; the catalog is ready
for more pairs, but each pair is about 82 MB and the app must know which pair a
source text and target language need.

## Download layout

Unisic fetches the one zip from the release tag that matches its direction:

```text
https://github.com/quantumblow/unisic-models/releases/download/opus-mt-en-zh-int8-v2/opus-mt-en-zh-int8-v2.zip
```

`UNISIC_TRANSLATION_MODEL_BASE` replaces the root for an operator mirror, which
must serve `<base><id>/<zip>` with `id` = `en-zh` or `zh-en`. The size and
SHA-256 pins do not change with the host.
