# What `bun run verify` checks

`bend/kernel.bend` is the implementation. `bun run bend:compile` emits
`src/bend/kernel.mjs`. The TypeScript adapters pass UTF-16 code units, not
UTF-8 bytes or a list of already decoded codepoints. A lone surrogate is
therefore observable. The verifier compiles to a temporary file and compares
bytes; it never repairs the checked-in module during a check.

## Contracts

The ten files in the previous verification manifest map to the following
properties. `bend/PROOF.bend` discharges the 43 laws in `bend/LAWS.bend`
and the three refinements in `bend/Contracts.bend`. Run
`bend bend/PROOF.bend --verdict` to check them together. A law file on its
own contains declarations, not their proofs.

| Consumer under `src/` | Property checked in Bend |
| --- | --- |
| `excel.ts` | Empty and stub cells map to 0, other cells to 1. Legacy columns are 10/11. From 18 columns on, select 15 and no notes; never 16, including over a list of rows. The adapter maps the missing-column tag to −1. |
| `process.ts` | Comparison agrees with lexicographic order on decoded lists. Zero iff UTF-16 inputs are identical, even for unpaired units. Transitivity, sign reversal and signed-difference antisymmetry. |
| `pack/codepoint.ts` | Count is at most the unit length and positive on nonempty input. The bucket unit is in 0…65535 for 16-bit inputs. |
| `pack/bucket.ts` | Modulus bounds for codes, titles and lists of titles. Removing linking marks leaves neither mark and cannot increase length. |
| `pack/prefix.ts` | For every sequence of nonempty insertions the actual prefix slices have one or two units. Empty titles contribute no key. |
| `pack/autolink.ts` | PUA range predicate; every collected value is private-use and no two results are equal. |
| `pack/special.ts` | A CSV row has between one and `line.length + 1` fields. The parser accumulates fields backwards and consumes one unit per step. |
| `pack/pipeline.ts` | Empty input yields zero chunks. Otherwise the count is positive and no greater than the positive integer part count. Bun materializes the slices. |
| `pack/variants.ts` | Unicode scalar range and exclusion of surrogates; invalid, private-use and resolved are exhaustive and disjoint. PUA ranges imply scalar validity. |
| `pack/xref.ts` | Reverse lookup preserves both the heteronym ID and the Mandarin word. |

Additional laws cover title rejection for three IDS prefixes and a four-digit
lowercase hex token. Tests also exercise tokens inside a title and variation
selectors. The collection results describe rows passed to a kernel, not
the effects of a worker, a writer, or an upstream filter.

## Independent checks

`scripts/assurance.mjs` copies whole declarations from the production files,
following dependencies. It checks the receipt for each law, rejects holes
and added axioms, and requires a named refutation for each mutation.

* `assurance-core.json`: `b2r verify --proof antt --require-core` proves 28
  laws. Swapping the bucket limits or accepting U+2FFA must be refuted.
* `assurance-reader.json`: 33 laws **including** those 28. The upper Unicode
  literals exceed the core reader's limit. This tier allows reader-confirmed
  translations; AnTT still checks the proofs. Reading column 16 or treating
  an 18-column row as legacy must be refuted.

The eight comparison laws and two PUA collection laws depend on the
surrogate decoder, which b2r 0.5.0 cannot read back here. They and the three
host refinements are checked by BendTT, not claimed as AnTT proofs.
`bend/assurance/proofs/Lists.antt` supplies the list inductions for count,
CSV and reverse lookups. AnTT uses native natural-number operations. Its
upstream assurance target is x86-64 Linux; CI uses that platform.

`scripts/lean.mjs` cuts the bucket definitions and `bucket_in_range` from
the same sources. `b2r lean` produces `B2R.lean`. The Mathlib client
`bend/lean/PackPartition.lean` proves range membership, conservation of
arbitrary additive row weights, and permutation after concatenating the
buckets, including repeated rows. The audit allows only `propext`,
`Classical.choice` and `Quot.sound`. The client uses ordinary imports
because b2r 0.5.0 emits a non-`module` Lean file.

## Runtime evidence

The compiler, TypeScript conversions, long-string block boundaries, exact
numeric distance at the JS boundary, workbook reader, JSON, regex, worker
transport and filesystem are not verified as machine code. The JS checks
use `bend/cases.json`; `bun test` exercises the adapters and pack contracts.

For the migration, run the following once at `735443d` and once at the new
revision with separate empty output paths and the same inputs:

```sh
MOEDICT_SOURCE_DIR="$sheets" MOEDICT_OUTPUT="$out.json" bun run parse
MOEDICT_PACK_INPUT="$input" MOEDICT_PACK_OUTPUT="$out" PACK_CONCURRENCY=8 bun run pack a
```

Compare JSON with `cmp` and output trees with `diff -qr`. The workbook run
produced 161,189 entries from 163,916 rows with identical JSON. With
`dict-revised-translated.json` and `dict-concised.audio.json`, all 162,181
relative paths and file contents matched, including all 1,024 buckets.
The pinned correspondence inputs also produced identical `xref.json`
files and `t/xref-by-id.json`.

For the Mandarin golden test, use the prior revision's tree as
`LEGACY_FIXTURE_ROOT` with the same source directory. The July fixture
predates the 53-title NFD fix and later changes to audio ownership. The
Taiwanese and Hakka revisions in the fixture README pin the correspondence
files only, not the dictionary bodies. The dictionary bodies used for
the `t`, `h`, `c` golden tests were respectively `4626bfc`, `c1a2857`,
and `f7bd225` (Cross-Strait structural comparison).

## GIF markers

### Original image, accessible text

Use `data/gif-semantics.json` for display and text extraction. Keep the
packed record intact. For each `markers[]` record:

* `marker` is the literal token. `image` contains the original GIF bytes as a
  data URL. `sha256` hashes those bytes, not the URL. `source` opens that
  image on the Ministry of Education's *Revised Mandarin Dictionary* site.
  All 19 files matched the [Ministry archive](https://language.moe.gov.tw/001/Upload/Files/site_content/M0001/respub/download/dict_revised_pic_2015_20260929.zip)
  byte for byte. The archive hash and textual witnesses are in
  `data/gif-marker-review.json`. The historical 䍤 image is pinned separately.
* `text` is the reading form for search, indexing, selection, copying, speech
  and assistive technology, **not** a claim about the glyph's shape. For
  example, the two 將 images share a reading but not a file or a variant ID.
  Never remap that character globally. Provide the reading only once to
  assistive technology, and expose the image source through a keyboard-
  accessible control.
* `variantIds` links to the [Dictionary of Chinese Character Variants](https://dict.variants.moe.edu.tw/).
  Use `https://dict.variants.moe.edu.tw/search.jsp?ID=7&WORD={id}&WORD=`.
  The empty list for 複 means no exact variant number was established.
  Use 葉, not the other headword 䈎, for 荷葉浦中. The reading 彝 corresponds
  to the dictionary's 彞 headword. Preserve the original order of the title.
* Each occurrence identifies `lang`, `title`, `reading` (the original
  pronunciation), `field` (`q` or `f`), `text` (the **whole original field**
  without backticks or tildes, still containing the tokens) and `position`
  (zero-based among **all** GIFs in that field). Match the complete anchor
  and literal token before exposing an image or semantic reading. Match on
  the original, not an incrementally rewritten string. In 宏儒碩學 the two
  楊 tokens are at positions 0 and 3, not 0 and 1. An unknown or changed
  context does not authorize a substitution.

`bun run verify:semantics` checks the evidence, GIF content and anchors
offline. `bun run verify:semantics "$dictionary"` also compares the full
occurrence multiset against all four pack directories. These are executable
data checks, not a proof about a web browser or screen reader.

### Historical transcription gate

`data/gif-markers.json` is a review inventory, not a substitution table.
Its UTF-8 bytes use two-space JSON indentation and a final LF. Markers are
sorted as ASCII strings. Occurrences are sorted by title, with duplicates
preserved. Each `q` is a quotation and each `f` is definition text. Of 21
occurrences, four are `f` (衝犯、瘜肉、撥蠟法、咳唾成珠); the other 17 are
`q`. Both mentions of `&f2d9e_.gif;` in one 宏儒碩學 quotation count.

Only the original transcription approval for 釃, reading ㄌㄧˊ, field `q`, in the exact text
`《集韻．平聲．支韻》：「釃，以水&4364_.gif;糟。」` after removing link marks
maps the marker directly to 䍤 (U+4364). This separate proof does not
authorize discarding that image. The
[Ministry of Education entry B05267](https://dict.variants.moe.edu.tw/dictView.jsp?ID=73607&la=0)
returned HTTP 404 on 2026-12-27, but its HTML `Description` metadata
contained reading ㈡ and the quotation with 䍤. No other spelling has
been inferred from a filename.

```sh
bun run verify:markers                  # snapshot, BendTT, JS and AnTT
bun run verify:markers "$dictionary"    # also scan the four pack directories
BEND_RECEIPTS_DIR="$out" bun run verify # also check the Mathlib client
```

The optional scan checks the full multiset and supplies the context flag
from the actual reading and quotation. The JSON alone does not encode
either. `bend/markers/kernel.bend` returns zero outside that context or
for any other token. `assurance-markers.json` records four core-confirmed
laws and named refutations for the wrong glyph, a second token and a
context bypass. `markers_by_bucket` applies `pack_buckets_sum` to
occurrence IDs, not distinct tokens. Lean also checks the expanded JSON
list has length 21, one candidate and no hits with the flag off. These
checks never write to the dictionary or a pack.
