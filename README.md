# Unisic translation models

CTranslate2 int8 conversions of the Helsinki-NLP Opus-MT Chinese-English pair,
downloaded by Unisic's built-in translation engine. Unisic itself is at
<https://github.com/quantumblow/unisic>.

This repository carries model data only. It is a separate release stream on
purpose: the Unisic beta updater reads the newest release of the application
repository, and model assets must never be mistaken for an app release.

## Packs

| Release | Direction | Size (bytes) | Upstream | Upstream revision | License |
| --- | --- | --- | --- | --- | --- |
| `opus-mt-en-zh-int8-v1` | English to Chinese | 82,482,780 | `Helsinki-NLP/opus-mt-en-zh` | `408d9bc410a388e1d9aef112a2daba955b945255` | Apache-2.0 |
| `opus-mt-zh-en-int8-v1` | Chinese to English | 82,483,063 | `Helsinki-NLP/opus-mt-zh-en` | `cf109095479db38d6df799875e34039d4938aaa6` | CC-BY-4.0 |

Every pack is exactly five files:

| File | Bytes (en-zh) | SHA-256 (en-zh) | Bytes (zh-en) | SHA-256 (zh-en) |
| --- | --- | --- | --- | --- |
| `config.json` | 223 | `8f6496adfc930cbfecbe8281112197705c488fab47d34b4829b06d7f478909af` | 223 | `8f6496adfc930cbfecbe8281112197705c488fab47d34b4829b06d7f478909af` |
| `model.bin` | 79,567,635 | `327584c20bb83c7e89d595bcfa30b6ef3771c10816f707e892c4bbb1f808a8fb` | 79,567,635 | `e4955858cae9542bef37424a9b79720e3db2f32501fe62264c0cd3eac6319777` |
| `shared_vocabulary.json` | 1,303,887 | `37314a6abb25ed8f8497498aeeb31fcea98de892bf00ff7c2e8c966b26fe0b82` | 1,303,998 | `acbf13516c56af2bb78ebdb770c2e4648fd8232ddd17af75298119cbfa7ee33d` |
| `source.spm` | 806,435 | `5775ddc9e3ff2fae91554da56468ad35ff56edaba870fea74447bc7234bfdaa8` | 804,677 | `e27a3a1b539f4959ec72ea60e453f49156289f95d4e6000b29332efc45616203` |
| `target.spm` | 804,600 | `81dc94efa84e4025ef38d25d5d07429fe41e3eb29d44003f1db6fe98487b0052` | 806,530 | `6a881f4717cd7265f53fea54fd3dc689c767c05338fac7a4590f3088cb2d7855` |

The same numbers are pinned in Unisic's `src/translate/TranslationModels.cpp`;
a file that does not match is rejected before CTranslate2 loads it.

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

## Download layout

Unisic fetches a pack from the release tag that matches its direction:

```text
https://github.com/quantumblow/unisic-models/releases/download/opus-mt-en-zh-int8-v1/<file>
```

`UNISIC_TRANSLATION_MODEL_BASE` replaces the root for an operator mirror, which
must serve `<base><id>/<file>` with `id` = `en-zh` or `zh-en`. The size and
SHA-256 pins do not change with the host.
