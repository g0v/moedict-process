import Base
import ./kernel.bend as K

# Modern spreadsheet rows never select the unused column 16.
law modern_never_selects_16:
  for row_len: Nat
  {K.modern_never_selects_16(row_len) == True{} : Bool}

law modern_rows_never_select_16:
  for rows: List<&2, Nat>
  {K.modern_rows_never_select_16(rows) == True{} : Bool}

law modern_primary_column:
  for row_len: Nat
  for modern: {Nat.is_le(18n, row_len) == True{} : Bool}
  {K.definition_source_column(row_len, 0n) == 15n : Nat}

law modern_notes_column:
  for row_len: Nat
  for modern: {Nat.is_le(18n, row_len) == True{} : Bool}
  {K.definition_source_column(row_len, 1n) == K.missing_column() : Nat}

law legacy_primary_column:
  for row_len: Nat
  for legacy: {Nat.is_le(row_len, 17n) == True{} : Bool}
  {K.definition_source_column(row_len, 0n) == 10n : Nat}

law legacy_notes_column:
  for row_len: Nat
  for legacy: {Nat.is_le(row_len, 17n) == True{} : Bool}
  {K.definition_source_column(row_len, 1n) == 11n : Nat}

# Bucket identity stays inside the language modulus.
law bucket_index_in_range:
  for code: Nat
  for mandarin: Bool
  {Nat.is_lt(K.bucket_index(code, mandarin), K.bucket_limit(mandarin)) == True{} : Bool}

law bucket_in_range:
  for units: List<&2, Nat>
  for mandarin: Bool
  {K.bucket_in_range(units, mandarin) == True{} : Bool}

law buckets_in_range:
  for titles: List<&2, List<&2, Nat>>
  for +mandarin: Bool
  {K.buckets_in_range(titles, mandarin) == True{} : Bool}

# Filename ticks are gone after the strip, and the result is no longer.
law filename_units_clean:
  for units: List<&2, Nat>
  {K.filename_units_clean(units) == True{} : Bool}

law filename_len_le:
  for units: List<&2, Nat>
  {K.filename_len_ok(units) == True{} : Bool}

# PUA classification is exclusive and exhaustive.
law classify_exclusive:
  for +cp: Nat
  {K.classify_exclusive(cp) == True{} : Bool}

law classify_invalid:
  for +cp: Nat
  {Nat.is_eq(K.classify_hex(cp), 0n) == Bool.not(K.is_unicode_scalar(cp)) : Bool}

law classify_pua:
  for +cp: Nat
  {Nat.is_eq(K.classify_hex(cp), 1n) == Bool.and(K.is_unicode_scalar(cp), K.is_pua(cp)) : Bool}

law classify_resolved:
  for +cp: Nat
  {Nat.is_eq(K.classify_hex(cp), 2n) == Bool.and(K.is_unicode_scalar(cp), Bool.not(K.is_pua(cp))) : Bool}

law is_pua_iff:
  for +cp: Nat
  {K.is_pua(cp) == K.is_pua_range(cp) : Bool}

law cell_ctype_bit:
  for +kind: Nat
  {Bool.or(Nat.is_eq(K.cell_ctype(kind), 0n), Nat.is_eq(K.cell_ctype(kind), 1n)) == True{} : Bool}

law cell_ctype_empty:
  {K.cell_ctype(0n) == 0n : Nat}

law cell_ctype_stub:
  {K.cell_ctype(1n) == 0n : Nat}

law cell_ctype_value:
  for +kind: Nat
  for nz0: {Nat.is_eq(kind, 0n) == False{} : Bool}
  for nz1: {Nat.is_eq(kind, 1n) == False{} : Bool}
  {K.cell_ctype(kind) == 1n : Nat}

# UTF-16 units are 0..65535. Arbitrary Nat lists can exceed that, so the
# bound is stated for lists whose units all fit in 16 bits.
law first_code_unit_u16:
  for +units: List<&2, Nat>
  for bounded: {K.all_u16(units) == True{} : Bool}
  {Nat.is_le(K.first_code_unit(units), 65535n) == True{} : Bool}

law first_code_unit_ge0:
  for units: List<&2, Nat>
  {Nat.is_le(0n, K.first_code_unit(units)) == True{} : Bool}

law codepoint_count_le_len:
  for units: List<&2, Nat>
  {Nat.is_le(K.codepoint_count(units), K.list_len(units)) == True{} : Bool}

law codepoint_count_nonempty:
  for +h: Nat
  for rest: List<&2, Nat>
  {Nat.is_le(1n, K.codepoint_count(h <> rest)) == True{} : Bool}

law prefix_len_bounds:
  for units: List<&2, Nat>
  {K.prefix_len_ok(units) == True{} : Bool}

law skip_ids_2ff0:
  for rest: List<&2, Nat>
  {K.is_skipped_title(12272n <> rest) == True{} : Bool}

law skip_ids_2ff8:
  for rest: List<&2, Nat>
  {K.is_skipped_title(12280n <> rest) == True{} : Bool}

law skip_ids_2ffa:
  for rest: List<&2, Nat>
  {K.is_skipped_title(12282n <> rest) == True{} : Bool}

law skip_hex_token:
  for +c: Nat
  for +d: Nat
  for +e: Nat
  for +f: Nat
  for +rest: List<&2, Nat>
  for hc: {K.is_hex(c) == True{} : Bool}
  for hd: {K.is_hex(d) == True{} : Bool}
  for he: {K.is_hex(e) == True{} : Bool}
  for hf: {K.is_hex(f) == True{} : Bool}
  {K.is_skipped_title(123n <> 91n <> c <> d <> e <> f <> 93n <> 125n <> rest) == True{} : Bool}

law compare_refl:
  for +units: List<&2, Nat>
  {K.codepoint_compare(units, units) == 0n : Nat}

law compare_zero_same:
  for +a: List<&2, Nat>
  for +b: List<&2, Nat>
  for eq: {K.list_eq(a, b) == True{} : Bool}
  {K.codepoint_compare(a, b) == 0n : Nat}

law compare_zero_eq:
  for +a: List<&2, Nat>
  for +b: List<&2, Nat>
  for ba: {K.all_u16(a) == True{} : Bool}
  for bb: {K.all_u16(b) == True{} : Bool}
  for z: {Nat.is_eq(K.codepoint_compare(a, b), 0n) == True{} : Bool}
  {K.list_eq(a, b) == True{} : Bool}

law compare_antisym_zero:
  for +a: List<&2, Nat>
  for +b: List<&2, Nat>
  for z: {Nat.is_eq(K.codepoint_compare(a, b), 0n) == True{} : Bool}
  {Nat.is_eq(K.codepoint_compare(b, a), 0n) == True{} : Bool}

law compare_antisym_lt:
  for +a: List<&2, Nat>
  for +b: List<&2, Nat>
  for lt: {K.compare_lt(a, b) == True{} : Bool}
  {K.compare_gt(b, a) == True{} : Bool}

law compare_antisym_gt:
  for +a: List<&2, Nat>
  for +b: List<&2, Nat>
  for gt: {K.compare_gt(a, b) == True{} : Bool}
  {K.compare_lt(b, a) == True{} : Bool}

law compare_trans_le:
  for +a: List<&2, Nat>
  for +b: List<&2, Nat>
  for +c: List<&2, Nat>
  for ab: {K.compare_le(a, b) == True{} : Bool}
  for bc: {K.compare_le(b, c) == True{} : Bool}
  {K.compare_le(a, c) == True{} : Bool}

# The signed return value has the same magnitude after swapping inputs.
law compare_delta_antisym:
  for +a: List<&2, Nat>
  for +b: List<&2, Nat>
  {K.compare_delta(b, a) == K.negate_delta(K.compare_delta(a, b)) : K.Difference}

law find_pua_all_pua:
  for units: List<&2, Nat>
  {K.all_pua(K.find_pua(units)) == True{} : Bool}

law find_pua_unique:
  for units: List<&2, Nat>
  {K.nodup(K.find_pua(units)) == True{} : Bool}

law reverse_xref_id_id:
  for units: List<&2, Nat>
  {K.list_eq(K.reverse_xref_id(units), units) == True{} : Bool}

law reverse_xref_word_id:
  for units: List<&2, Nat>
  {K.list_eq(K.reverse_xref_word(units), units) == True{} : Bool}

law csv_field_bounds:
  for units: List<&2, Nat>
  {K.csv_bounds_ok(units) == True{} : Bool}

law split_chunk_bounds:
  for len: Nat
  for parts: Nat
  for one: {Nat.is_le(1n, parts) == True{} : Bool}
  {K.split_count_ok(len, parts) == True{} : Bool}
