import Base

# UTF-16 code units as Nat. Pack bucket identity, definition-column routing,
# PUA classification, skip titles, and filename ticks all live here.
# The JS ABI uses numbers. Only the translatable subsets go to b2r.

def andb(a: Bool, b: Bool) -> Bool:
  Bool.pick(Bool, a, b, False{})

def orb(a: Bool, b: Bool) -> Bool:
  Bool.pick(Bool, a, True{}, b)

def notb(a: Bool) -> Bool:
  Bool.pick(Bool, a, False{}, True{})

def is_high(+c: Nat) -> Bool:
  andb(Nat.is_le(55296n, c), Nat.is_le(c, 56319n))

def is_low(+c: Nat) -> Bool:
  andb(Nat.is_le(56320n, c), Nat.is_le(c, 57343n))

def pair_at(+units: List<&2, Nat>) -> Bool:
  match units:
    case Nil{}:
      False{}
    case Con{+h, t}:
      match t:
        case Nil{}:
          False{}
        case Con{+lo, _}:
          andb(is_high(h), is_low(lo))

def first_code_unit(+units: List<&2, Nat>) -> Nat:
  match units:
    case Nil{}:
      0n
    case Con{+h, t}:
      match t:
        case Nil{}:
          h
        case Con{+lo, _}:
          # Low surrogates are 0xDC00..0xDFFF, so lo-0xDC00 equals lo%1024.
          Bool.pick(Nat, andb(is_high(h), is_low(lo)), Nat.mod(lo, 1024n), h)

def count_units(units: List<&2, Nat>, skip: Bool) -> Nat:
  match units:
    case Nil{}:
      0n
    case Con{+h, t}:
      match skip:
        case True{}:
          count_units(t, False{})
        case False{}:
          1n+count_units(t, is_high(h))

def codepoint_count(units: List<&2, Nat>) -> Nat:
  count_units(units, False{})

def bucket_index(+code: Nat, mandarin: Bool) -> Nat:
  mask = Bool.pick(Nat, mandarin, 1024n, 128n)
  Nat.mod(code, mask)

def bucket_of_title(+units: List<&2, Nat>, mandarin: Bool) -> Nat:
  bucket_index(first_code_unit(units), mandarin)

def bucket_limit(mandarin: Bool) -> Nat:
  Bool.pick(Nat, mandarin, 1024n, 128n)

def bucket_in_range(+units: List<&2, Nat>, +mandarin: Bool) -> Bool:
  Nat.is_lt(bucket_of_title(units, mandarin), bucket_limit(mandarin))

def buckets_in_range(titles: List<&2, List<&2, Nat>>, +mandarin: Bool) -> Bool:
  match titles:
    case Nil{}:
      True{}
    case Con{units, rest}:
      andb(bucket_in_range(units, mandarin), buckets_in_range(rest, mandarin))

def filename_units(units: List<&2, Nat>) -> List<&2, Nat>:
  match units:
    case Nil{}:
      Nil{}
    case Con{+h, t}:
      drop = orb(Nat.is_eq(h, 96n), Nat.is_eq(h, 126n))
      +rest = filename_units(t)
      Bool.pick(List<&2, Nat>, drop, rest, h <> rest)

def filename_clean(units: List<&2, Nat>) -> Bool:
  match units:
    case Nil{}:
      True{}
    case Con{+h, t}:
      clean = andb(notb(Nat.is_eq(h, 96n)), notb(Nat.is_eq(h, 126n)))
      andb(clean, filename_clean(t))

def filename_units_clean(+units: List<&2, Nat>) -> Bool:
  filename_clean(filename_units(units))

def is_hex(+c: Nat) -> Bool:
  digit = andb(Nat.is_le(48n, c), Nat.is_le(c, 57n))
  af = andb(Nat.is_le(97n, c), Nat.is_le(c, 102n))
  orb(digit, af)

def is_ids(+c: Nat) -> Bool:
  orb(Nat.is_eq(c, 12272n), orb(Nat.is_eq(c, 12280n), Nat.is_eq(c, 12282n)))

def is_tag_tail(+c: Nat) -> Bool:
  andb(Nat.is_le(56576n, c), Nat.is_le(c, 56591n))

def skip_token(units: List<&2, Nat>) -> Bool:
  match units:
    case Con{+a, t1}:
      match t1:
        case Con{+b, t2}:
          match t2:
            case Con{+c, t3}:
              match t3:
                case Con{+d, t4}:
                  match t4:
                    case Con{+e, t5}:
                      match t5:
                        case Con{+f, t6}:
                          match t6:
                            case Con{+g, t7}:
                              match t7:
                                case Con{+h, _}:
                                  andb(
                                    Nat.is_eq(a, 123n),
                                    andb(
                                      Nat.is_eq(b, 91n),
                                      andb(
                                        is_hex(c),
                                        andb(
                                          is_hex(d),
                                          andb(
                                            is_hex(e),
                                            andb(is_hex(f), andb(Nat.is_eq(g, 93n), Nat.is_eq(h, 125n)))
                                          )
                                        )
                                      )
                                    )
                                  )
                                case Nil{}:
                                  False{}
                            case Nil{}:
                              False{}
                        case Nil{}:
                          False{}
                    case Nil{}:
                      False{}
                case Nil{}:
                  False{}
            case Nil{}:
              False{}
        case Nil{}:
          False{}
    case Nil{}:
      False{}

def tag_here(+h: Nat, t: List<&2, Nat>) -> Bool:
  match t:
    case Nil{}:
      False{}
    case Con{+lo, _}:
      andb(Nat.is_eq(h, 56128n), is_tag_tail(lo))

def skip_here(+units: List<&2, Nat>) -> Bool:
  match units:
    case Nil{}:
      False{}
    case Con{+h, +t}:
      orb(is_ids(h), orb(tag_here(h, t), skip_token(h <> t)))

def skip_scan(+units: List<&2, Nat>, found: Bool) -> Bool:
  match units:
    case Nil{}:
      found
    case Con{_, t}:
      match found:
        case True{}:
          True{}
        case False{}:
          skip_scan(t, skip_here(units))

def is_skipped_title(+units: List<&2, Nat>) -> Bool:
  skip_scan(units, False{})

def is_pua(+cp: Nat) -> Bool:
  bmp = andb(Nat.is_le(57344n, cp), Nat.is_le(cp, 63743n))
  p15 = andb(Nat.is_le(983040n, cp), Nat.is_le(cp, 1048573n))
  p16 = andb(Nat.is_le(1048576n, cp), Nat.is_le(cp, 1114109n))
  orb(bmp, orb(p15, p16))

def is_surrogate(+cp: Nat) -> Bool:
  andb(Nat.is_le(55296n, cp), Nat.is_le(cp, 57343n))

def scalar_if_not_surrogate(sur: Bool) -> Bool:
  match sur:
    case True{}:
      False{}
    case False{}:
      True{}

def is_unicode_scalar(+cp: Nat) -> Bool:
  andb(Nat.is_le(cp, 1114111n), scalar_if_not_surrogate(is_surrogate(cp)))

def classify_scalar(+cp: Nat, scalar: Bool) -> Nat:
  match scalar:
    case False{}:
      0n
    case True{}:
      Bool.pick(Nat, is_pua(cp), 1n, 2n)

# 0 invalid, 1 private-use, 2 resolved
def classify_hex(+cp: Nat) -> Nat:
  classify_scalar(cp, is_unicode_scalar(cp))

def classify_exclusive(+cp: Nat) -> Bool:
  +kind = classify_hex(cp)
  +invalid = Nat.is_eq(kind, 0n)
  +pua = Nat.is_eq(kind, 1n)
  +resolved = Nat.is_eq(kind, 2n)
  one = orb(invalid, orb(pua, resolved))
  clash = orb(andb(invalid, pua), orb(andb(invalid, resolved), andb(pua, resolved)))
  andb(one, notb(clash))

def cell_ctype(+kind: Nat) -> Nat:
  Bool.pick(Nat, Nat.is_eq(kind, 0n), 0n, Bool.pick(Nat, Nat.is_eq(kind, 1n), 0n, 1n))

def missing_column() -> Nat:
  # Column zero is the headword, never a definition. Bun maps this to -1.
  0n

def source_column_primary(modern: Bool) -> Nat:
  Bool.pick(Nat, modern, 15n, 10n)

def source_column_notes(modern: Bool) -> Nat:
  Bool.pick(Nat, modern, missing_column(), 11n)

def pick_source_column(modern: Bool, primary: Bool) -> Nat:
  match primary:
    case True{}:
      source_column_primary(modern)
    case False{}:
      source_column_notes(modern)

def definition_source_column(+row_len: Nat, +source: Nat) -> Nat:
  pick_source_column(Nat.is_le(18n, row_len), Nat.is_eq(source, 0n))

def modern_columns_ok(modern: Bool) -> Bool:
  match modern:
    case False{}:
      True{}
    case True{}:
      primary = source_column_primary(True{})
      notes = source_column_notes(True{})
      andb(notb(Nat.is_eq(primary, 16n)), notb(Nat.is_eq(notes, 16n)))

def modern_never_selects_16(+row_len: Nat) -> Bool:
  modern_columns_ok(Nat.is_le(18n, row_len))

def modern_rows_never_select_16(rows: List<&2, Nat>) -> Bool:
  match rows:
    case Nil{}:
      True{}
    case Con{+n, rest}:
      andb(modern_never_selects_16(n), modern_rows_never_select_16(rest))

# prefix.ts: high surrogate + a second unit, without requiring a low surrogate.
def prefix_len(+units: List<&2, Nat>) -> Nat:
  match units:
    case Nil{}:
      0n
    case Con{+h, t}:
      match t:
        case Nil{}:
          1n
        case Con{_, _}:
          Bool.pick(Nat, is_high(h), 2n, 1n)

def decode_units(+h: Nat, +t: List<&2, Nat>) -> Nat:
  match t:
    case Nil{}:
      h
    case Con{+lo, _}:
      pair = andb(is_high(h), is_low(lo))
      high = Nat.sub(h, 55296n)
      low = Nat.sub(lo, 56320n)
      # Add the plane after the offset so Nat.add recurses on the offset,
      # not on the literal 65536, which overflows the proof checker.
      Bool.pick(Nat, pair, Nat.add(Nat.add(Nat.mul(high, 1024n), low), 65536n), h)

def decode_scalar(+units: List<&2, Nat>) -> Nat:
  match units:
    case Nil{}:
      0n
    case Con{+h, +t}:
      decode_units(h, t)

def compare_choice(same: Bool, less: Bool, rec: Nat) -> Nat:
  match same:
    case True{}:
      rec
    case False{}:
      Bool.pick(Nat, less, 2n, 1n)

def compare_units(+a: List<&2, Nat>, a_skip: Bool, +b: List<&2, Nat>, b_skip: Bool) -> Nat:
  match a:
    case Nil{}:
      match b:
        case Nil{}:
          0n
        case Con{_, bt}:
          match b_skip:
            case True{}:
              compare_units(Nil{}, a_skip, bt, False{})
            case False{}:
              2n
    case Con{+ah, +at}:
      match a_skip:
        case True{}:
          compare_units(at, False{}, b, b_skip)
        case False{}:
          match b:
            case Nil{}:
              1n
            case Con{+bh, +bt}:
              match b_skip:
                case True{}:
                  compare_units(a, False{}, bt, False{})
                case False{}:
                  +ac = decode_units(ah, at)
                  +bc = decode_units(bh, bt)
                  compare_choice(
                    Nat.is_eq(ac, bc),
                    Nat.is_lt(ac, bc),
                    compare_units(at, pair_at(ah <> at), bt, pair_at(bh <> bt))
                  )

def codepoint_compare(+a: List<&2, Nat>, +b: List<&2, Nat>) -> Nat:
  compare_units(a, False{}, b, False{})

def list_has(xs: List<&2, Nat>, +want: Nat) -> Bool:
  match xs:
    case Nil{}:
      False{}
    case Con{+h, t}:
      Bool.pick(Bool, Nat.is_eq(h, want), True{}, list_has(t, want))

def find_keep(+cp: Nat, +rest: List<&2, Nat>, keep: Bool) -> List<&2, Nat>:
  match keep:
    case True{}:
      cp <> rest
    case False{}:
      rest

def find_seen(+cp: Nat, +seen: List<&2, Nat>, keep: Bool) -> List<&2, Nat>:
  match keep:
    case True{}:
      cp <> seen
    case False{}:
      seen

def find_pua_go(+units: List<&2, Nat>, skip: Bool, +seen: List<&2, Nat>) -> List<&2, Nat>:
  match units:
    case Nil{}:
      Nil{}
    case Con{+h, +t}:
      match skip:
        case True{}:
          find_pua_go(t, False{}, seen)
        case False{}:
          +pair = pair_at(h <> t)
          +cp = decode_units(h, t)
          +keep = andb(is_pua(cp), notb(list_has(seen, cp)))
          rest = find_pua_go(t, pair, find_seen(cp, seen, keep))
          find_keep(cp, rest, keep)

def find_pua(+units: List<&2, Nat>) -> List<&2, Nat>:
  find_pua_go(units, False{}, Nil{})

def split_chunk_nonzero(+len: Nat, +parts: Nat, zero: Bool) -> Nat:
  match zero:
    case True{}:
      0n
    case False{}:
      Nat.div(Nat.sub(Nat.add(len, parts), 1n), parts)

def split_chunk_size(+len: Nat, +parts: Nat) -> Nat:
  split_chunk_nonzero(len, parts, Nat.is_eq(parts, 0n))

# Proof helpers. They do not change the exported pack/parse behavior.
def unit_u16(+c: Nat) -> Bool:
  Nat.is_le(c, 65535n)

def all_u16(units: List<&2, Nat>) -> Bool:
  match units:
    case Nil{}:
      True{}
    case Con{+h, t}:
      andb(unit_u16(h), all_u16(t))

def all_pua(xs: List<&2, Nat>) -> Bool:
  match xs:
    case Nil{}:
      True{}
    case Con{+h, t}:
      andb(is_pua(h), all_pua(t))

def list_len(units: List<&2, Nat>) -> Nat:
  match units:
    case Nil{}:
      0n
    case Con{_, t}:
      1n+list_len(t)

# Preserve the public comparator's exact signed result, not just its sign.
# For unequal inputs the larger string is always first here. Encode a
# strictly positive distance as its predecessor (zero means a gap of one).
type Difference is Data:
  Same{}
  Greater{extra: Nat}
  Smaller{extra: Nat}

def gap_extra(a: List<&2, Nat>, b: List<&2, Nat>, skip: Bool) -> Nat:
  match a:
    case Nil{}:
      0n
    case Con{+ah, +at}:
      match b:
        case Nil{}:
          list_len(at)
        case Con{+bh, +bt}:
          match skip:
            case True{}:
              gap_extra(at, bt, False{})
            case False{}:
              +ac = decode_units(ah, at)
              +bc = decode_units(bh, bt)
              Bool.pick(Nat, Nat.is_eq(ac, bc), gap_extra(at, bt, pair_at(ah <> at)), Nat.sub(ac, 1n+bc))

def difference(order: Nat, a: List<&2, Nat>, b: List<&2, Nat>) -> Difference:
  match order:
    case 0n:
      Same{}
    case 1n+p:
      match p:
        case 0n:
          Greater{gap_extra(a, b, False{})}
        case 1n+_:
          Smaller{gap_extra(b, a, False{})}

def compare_delta(+a: List<&2, Nat>, +b: List<&2, Nat>) -> Difference:
  difference(codepoint_compare(a, b), a, b)

def negate_delta(delta: Difference) -> Difference:
  match delta:
    case Same{}:
      Same{}
    case Greater{n}:
      Smaller{n}
    case Smaller{n}:
      Greater{n}

def list_eq(+a: List<&2, Nat>, +b: List<&2, Nat>) -> Bool:
  match a:
    case Nil{}:
      match b:
        case Nil{}:
          True{}
        case Con{_, _}:
          False{}
    case Con{+ah, +at}:
      match b:
        case Nil{}:
          False{}
        case Con{+bh, +bt}:
          andb(Nat.is_eq(ah, bh), list_eq(at, bt))

def nodup(xs: List<&2, Nat>) -> Bool:
  match xs:
    case Nil{}:
      True{}
    case Con{+h, +t}:
      andb(notb(list_has(t, h)), nodup(t))

def prefix_len_ok(+units: List<&2, Nat>) -> Bool:
  match units:
    case Nil{}:
      True{}
    case Con{_, _}:
      andb(Nat.is_le(1n, prefix_len(units)), Nat.is_le(prefix_len(units), 2n))

def filename_len_ok(+units: List<&2, Nat>) -> Bool:
  Nat.is_le(list_len(filename_units(units)), list_len(units))

def is_pua_range(+cp: Nat) -> Bool:
  bmp = andb(Nat.is_le(57344n, cp), Nat.is_le(cp, 63743n))
  p15 = andb(Nat.is_le(983040n, cp), Nat.is_le(cp, 1048573n))
  p16 = andb(Nat.is_le(1048576n, cp), Nat.is_le(cp, 1114109n))
  orb(bmp, orb(p15, p16))

def reverse_xref_id(+units: List<&2, Nat>) -> List<&2, Nat>:
  units

def reverse_xref_word(+units: List<&2, Nat>) -> List<&2, Nat>:
  units

# Both the current field and the completed fields are built backwards.
# Keeping the previous closing quote as state avoids lookahead and lets
# the JS backend emit one tail loop rather than eagerly parsing both arms.
def reverse_units(xs: List<&2, Nat>, acc: List<&2, Nat>) -> List<&2, Nat>:
  match xs:
    case Nil{}:
      acc
    case Con{h, t}:
      reverse_units(t, h <> acc)

def reverse_fields(xs: List<&2, List<&2, Nat>>, acc: List<&2, List<&2, Nat>>) -> List<&2, List<&2, Nat>>:
  match xs:
    case Nil{}:
      acc
    case Con{h, t}:
      reverse_fields(t, reverse_units(h, Nil{}) <> acc)

def csv_separator(h: Nat, quoted: Bool) -> Bool:
  andb(notb(quoted), Nat.is_eq(h, 44n))

def csv_push(sep: Bool, cur: List<&2, Nat>, +fields: List<&2, List<&2, Nat>>) -> List<&2, List<&2, Nat>>:
  Bool.pick(List<&2, List<&2, Nat>>, sep, cur <> fields, fields)

def csv_current(+h: Nat, +quoted: Bool, closed: Bool, +cur: List<&2, Nat>) -> List<&2, Nat>:
  keep = orb(notb(Nat.is_eq(h, 34n)), closed)
  Bool.pick(List<&2, Nat>, csv_separator(h, quoted), Nil{}, Bool.pick(List<&2, Nat>, keep, h <> cur, cur))

def parse_csv_go(units: List<&2, Nat>, +quoted: Bool, closed: Bool, +cur: List<&2, Nat>, fields: List<&2, List<&2, Nat>>) -> List<&2, List<&2, Nat>>:
  match units:
    case Nil{}:
      reverse_fields(cur <> fields, Nil{})
    case Con{+h, t}:
      +quote = Nat.is_eq(h, 34n)
      parse_csv_go(t, Bool.pick(Bool, quote, notb(quoted), quoted), andb(quoted, quote),
        csv_current(h, quoted, closed, cur), csv_push(csv_separator(h, quoted), cur, fields))

def parse_csv_line(units: List<&2, Nat>) -> List<&2, List<&2, Nat>>:
  parse_csv_go(units, False{}, False{}, Nil{}, Nil{})

def field_count(fields: List<&2, List<&2, Nat>>) -> Nat:
  match fields:
    case Nil{}:
      0n
    case Con{_, t}:
      1n+field_count(t)

def csv_field_count(+units: List<&2, Nat>) -> Nat:
  field_count(parse_csv_line(units))

def csv_bounds_ok(+units: List<&2, Nat>) -> Bool:
  +n = csv_field_count(units)
  andb(Nat.is_le(1n, n), Nat.is_le(n, 1n+list_len(units)))

def split_chunk_count_go(+len: Nat, +size: Nat, empty: Bool, zero_size: Bool) -> Nat:
  match empty:
    case True{}:
      0n
    case False{}:
      match zero_size:
        case True{}:
          0n
        case False{}:
          Nat.div(Nat.sub(Nat.add(len, size), 1n), size)

def split_chunk_count(+len: Nat, +parts: Nat) -> Nat:
  +size = split_chunk_size(len, parts)
  split_chunk_count_go(len, size, Nat.is_eq(len, 0n), Nat.is_eq(size, 0n))

def split_count_ok_go(+len: Nat, +parts: Nat, empty: Bool) -> Bool:
  match empty:
    case True{}:
      Nat.is_eq(split_chunk_count(len, parts), 0n)
    case False{}:
      andb(Nat.is_le(1n, split_chunk_count(len, parts)), Nat.is_le(split_chunk_count(len, parts), parts))

def split_count_ok(+len: Nat, +parts: Nat) -> Bool:
  split_count_ok_go(len, parts, Nat.is_eq(len, 0n))

def compare_lt(+a: List<&2, Nat>, +b: List<&2, Nat>) -> Bool:
  Nat.is_eq(codepoint_compare(a, b), 2n)

def compare_gt(+a: List<&2, Nat>, +b: List<&2, Nat>) -> Bool:
  Nat.is_eq(codepoint_compare(a, b), 1n)

def compare_le(+a: List<&2, Nat>, +b: List<&2, Nat>) -> Bool:
  notb(compare_gt(a, b))
