export type BendList<T> = { $: 'Nil' } | { $: 'Con'; head: T; tail: BendList<T> };

export type BendUnits = BendList<number>;
type Difference =
  | { readonly $: 'Same' }
  | { readonly $: 'Greater' | 'Smaller'; readonly extra: number };

declare const kernel: {
  first_code_unit(units: BendUnits): number;
  codepoint_count(units: BendUnits): number;
  bucket_index(code: number, mandarin: boolean): number;
  bucket_of_title(units: BendUnits, mandarin: boolean): number;
  bucket_limit(mandarin: boolean): number;
  bucket_in_range(units: BendUnits, mandarin: boolean): boolean;
  buckets_in_range(titles: BendList<BendUnits>, mandarin: boolean): boolean;
  filename_units(units: BendUnits): BendUnits;
  filename_clean(units: BendUnits): boolean;
  filename_units_clean(units: BendUnits): boolean;
  is_skipped_title(units: BendUnits): boolean;
  is_pua(cp: number): boolean;
  is_unicode_scalar(cp: number): boolean;
  classify_hex(cp: number): number;
  classify_exclusive(cp: number): boolean;
  cell_ctype(kind: number): number;
  definition_source_column(rowLen: number, source: number): number;
  modern_never_selects_16(rowLen: number): boolean;
  modern_rows_never_select_16(rows: BendList<number>): boolean;
  prefix_len(units: BendUnits): number;
  decode_scalar(units: BendUnits): number;
  codepoint_compare(a: BendUnits, b: BendUnits): number;
  compare_delta(a: BendUnits, b: BendUnits): Difference;
  find_pua(units: BendUnits): BendUnits;
  parse_csv_line(units: BendUnits): BendList<BendUnits>;
  reverse_xref_id(units: BendUnits): BendUnits;
  reverse_xref_word(units: BendUnits): BendUnits;
  split_chunk_size(len: number, parts: number): number;
  split_chunk_count(len: number, parts: number): number;
  missing_column(): number;
};

export default kernel;
