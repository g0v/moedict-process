import Base
import ./LAWS.bend as Laws
import ./kernel.bend as K
import ./Contracts.bend as C

# ---------------------------------------------------------------------------
# Bool / Nat helpers
# ---------------------------------------------------------------------------

def bool_disc_false(b: Bool) -> Type:
  match b:
    case False{}:
      Empty
    case True{}:
      Unit

def bool_disc_true(b: Bool) -> Type:
  match b:
    case True{}:
      Empty
    case False{}:
      Unit

def true_ne_false(e: {True{} == False{} : Bool}) -> Empty:
  %e : {bool_disc_false(_) : Type}
  Unit{}

def false_ne_true(e: {False{} == True{} : Bool}) -> Empty:
  %e : {bool_disc_true(_) : Type}
  Unit{}

def mask_disc(b: Bool) -> Type:
  match b:
    case False{}:
      Unit
    case True{}:
      Empty

def andb_true_left(a: Bool, b: Bool, e: {K.andb(a, b) == True{} : Bool}) -> {a == True{} : Bool}:
  match a:
    case True{}:
      {==}
    case False{}:
      Empty.absurd({False{} == True{} : Bool}, false_ne_true(e))

def andb_true_right(a: Bool, b: Bool, e: {K.andb(a, b) == True{} : Bool}) -> {b == True{} : Bool}:
  match a:
    case True{}:
      e
    case False{}:
      Empty.absurd({b == True{} : Bool}, false_ne_true(e))

def andb_true_pair(a: Bool, b: Bool, ea: {a == True{} : Bool}, eb: {b == True{} : Bool}) -> {K.andb(a, b) == True{} : Bool}:
  match a:
    case True{}:
      match b:
        case True{}:
          {==}
        case False{}:
          clash : Empty =
            %eb : {mask_disc(_) : Type}
            Unit{}
          Empty.absurd({K.andb(True{}, False{}) == True{} : Bool}, clash)
    case False{}:
      clash : Empty =
        %ea : {mask_disc(_) : Type}
        Unit{}
      Empty.absurd({K.andb(False{}, b) == True{} : Bool}, clash)

def pick_true_true(b: Bool, e: {Bool.pick(Bool, b, True{}, False{}) == True{} : Bool}) -> {b == True{} : Bool}:
  match b:
    case True{}:
      {==}
    case False{}:
      Empty.absurd({False{} == True{} : Bool}, false_ne_true(e))

def nat_eq_self(n: Nat) -> {Nat.is_eq(n, n) == True{} : Bool}:
  match n:
    case 0n:
      {==}
    case 1n+p:
      nat_eq_self(p)

def le_zero(n: Nat) -> {Nat.is_le(0n, n) == True{} : Bool}:
  match n:
    case 0n:
      {==}
    case 1n+_:
      {==}

def le_refl(n: Nat) -> {Nat.is_le(n, n) == True{} : Bool}:
  match n:
    case 0n:
      {==}
    case 1n+p:
      le_refl(p)

def le_succ(n: Nat) -> {Nat.is_le(n, 1n+n) == True{} : Bool}:
  match n:
    case 0n:
      {==}
    case 1n+p:
      le_succ(p)

def le_succ_mono(a: Nat, b: Nat, h: {Nat.is_le(a, b) == True{} : Bool}) -> {Nat.is_le(1n+a, 1n+b) == True{} : Bool}:
  h

def le_trans(a: Nat, b: Nat, c: Nat, ab: {Nat.is_le(a, b) == True{} : Bool}, bc: {Nat.is_le(b, c) == True{} : Bool}) -> {Nat.is_le(a, c) == True{} : Bool}:
  match a b c:
    case 0n _ _:
      le_zero(c)
    case 1n+_ 0n _:
      Empty.absurd({Nat.is_le(a, c) == True{} : Bool}, false_ne_true(ab))
    case 1n+p 1n+q 0n:
      Empty.absurd({Nat.is_le(1n+p, 0n) == True{} : Bool}, false_ne_true(bc))
    case 1n+p 1n+q 1n+r:
      le_trans(p, q, r, ab, bc)

def lt_to_le(a: Nat, b: Nat, h: {Nat.is_lt(a, b) == True{} : Bool}) -> {Nat.is_le(a, b) == True{} : Bool}:
  match a b:
    case 0n 0n:
      Empty.absurd({Nat.is_le(0n, 0n) == True{} : Bool}, false_ne_true(h))
    case 0n 1n+_:
      {==}
    case 1n+_ 0n:
      Empty.absurd({Nat.is_le(a, 0n) == True{} : Bool}, false_ne_true(h))
    case 1n+p 1n+q:
      lt_to_le(p, q, h)

def add_zero_r(a: Nat) -> {a == Nat.add(a, 0n) : Nat}:
  match a:
    case 0n:
      {==}
    case 1n+p:
      %add_zero_r(p) : {1n+p == 1n+_ : Nat}
      {==}

def add_succ_r(n: Nat, m: Nat) -> {Nat.add(n, 1n+m) == 1n+Nat.add(n, m) : Nat}:
  match n:
    case 0n:
      {==}
    case 1n+p:
      %add_succ_r(p, m) : {1n+Nat.add(p, 1n+m) == 1n+_ : Nat}
      {==}

def le_add_right(n: Nat, k: Nat) -> {Nat.is_le(n, Nat.add(n, k)) == True{} : Bool}:
  match n:
    case 0n:
      le_zero(k)
    case 1n+p:
      le_add_right(p, k)

def is_lt_eq_succ_le(a: Nat, b: Nat) -> {Nat.is_lt(a, b) == Nat.is_le(1n+a, b) : Bool}:
  match a b:
    case 0n 0n:
      {==}
    case 0n 1n+q:
      match q:
        case 0n:
          {==}
        case 1n+_:
          {==}
    case 1n+_ 0n:
      {==}
    case 1n+p 1n+q:
      is_lt_eq_succ_le(p, q)

def mod_go_le(n: Nat, m: Nat, d: Nat, +r: Nat) -> {Nat.is_le(Nat.mod.go(Nat.divmod.go(n, m, d, r)), Nat.add(r, m)) == True{} : Bool}:
  match n m:
    case 0n k:
      le_add_right(r, k)
    case 1n+(+np) 0n:
      %add_zero_r(r) : {Nat.is_le(Nat.mod.go(Nat.divmod.go(np, r, 1n+d, 0n)), _) == True{} : Bool}
      mod_go_le(np, r, 1n+d, 0n)
    case 1n+(+np) 1n+(+mp):
      %Equal.sym(Nat, Nat.add(r, 1n+mp), 1n+Nat.add(r, mp), add_succ_r(r, mp)) : {Nat.is_le(Nat.mod.go(Nat.divmod.go(np, mp, d, 1n+r)), _) == True{} : Bool}
      mod_go_le(np, mp, d, 1n+r)

def mod_lt(+a: Nat, +b: Nat) -> {Nat.is_lt(Nat.mod(a, 1n+b), 1n+b) == True{} : Bool}:
  %Equal.sym(Bool, Nat.is_lt(Nat.mod(a, 1n+b), 1n+b), Nat.is_le(1n+Nat.mod(a, 1n+b), 1n+b), is_lt_eq_succ_le(Nat.mod(a, 1n+b), 1n+b)) : {_ == True{} : Bool}
  mod_go_le(a, b, 0n, 0n)

def le_of_lt_bound(+a: Nat, +b: Nat, +c: Nat, lt: {Nat.is_lt(a, b) == True{} : Bool}, bc: {Nat.is_le(b, 1n+c) == True{} : Bool}) -> {Nat.is_le(a, c) == True{} : Bool}:
  le1 = Equal.trans(Bool, Nat.is_le(1n+a, b), Nat.is_lt(a, b), True{}, Equal.sym(Bool, Nat.is_lt(a, b), Nat.is_le(1n+a, b), is_lt_eq_succ_le(a, b)), lt)
  le_trans(1n+a, b, 1n+c, le1, bc)

# ---------------------------------------------------------------------------
# Modern / legacy columns
# ---------------------------------------------------------------------------

def modern_ok(modern: Bool) -> {K.modern_columns_ok(modern) == True{} : Bool}:
  match modern:
    case False{}:
      {==}
    case True{}:
      {==}

def Laws.modern_never_selects_16(row_len):
  modern_ok(Nat.is_le(18n, row_len))

def Laws.modern_rows_never_select_16(rows):
  match rows:
    case Nil{}:
      {==}
    case Con{n, rest}:
      %Equal.sym(Bool, K.modern_never_selects_16(n), True{}, Laws.modern_never_selects_16(n)) : {Bool.pick(Bool, _, K.modern_rows_never_select_16(rest), False{}) == True{} : Bool}
      Laws.modern_rows_never_select_16(rest)

def Laws.modern_primary_column(row_len, modern):
  %Equal.sym(Bool, Nat.is_le(18n, row_len), True{}, modern) : {Bool.pick(Nat, _, 15n, 10n) == 15n : Nat}
  {==}

def Laws.modern_notes_column(row_len, modern):
  %Equal.sym(Bool, Nat.is_le(18n, row_len), True{}, modern) : {Bool.pick(Nat, _, K.missing_column(), 11n) == K.missing_column() : Nat}
  {==}

def le_not_succ(n: Nat, k: Nat, h: {Nat.is_le(n, k) == True{} : Bool}) -> {Nat.is_le(1n+k, n) == False{} : Bool}:
  match n k:
    case 0n 0n:
      {==}
    case 0n 1n+_:
      {==}
    case 1n+_ 0n:
      Empty.absurd({Nat.is_le(1n+k, n) == False{} : Bool}, false_ne_true(h))
    case 1n+p 1n+q:
      le_not_succ(p, q, h)

def modern_false_of_legacy(+row_len: Nat, legacy: {Nat.is_le(row_len, 17n) == True{} : Bool}) -> {Nat.is_le(18n, row_len) == False{} : Bool}:
  le_not_succ(row_len, 17n, legacy)

def Laws.legacy_primary_column(row_len, legacy):
  %Equal.sym(Bool, Nat.is_le(18n, row_len), False{}, modern_false_of_legacy(row_len, legacy)) : {Bool.pick(Nat, _, 15n, 10n) == 10n : Nat}
  {==}

def Laws.legacy_notes_column(row_len, legacy):
  %Equal.sym(Bool, Nat.is_le(18n, row_len), False{}, modern_false_of_legacy(row_len, legacy)) : {Bool.pick(Nat, _, K.missing_column(), 11n) == 11n : Nat}
  {==}

# ---------------------------------------------------------------------------
# Buckets
# ---------------------------------------------------------------------------

def Laws.bucket_index_in_range(code, mandarin):
  match mandarin:
    case True{}:
      mod_lt(code, 1023n)
    case False{}:
      mod_lt(code, 127n)

def Laws.bucket_in_range(units, mandarin):
  Laws.bucket_index_in_range(K.first_code_unit(units), mandarin)

def Laws.buckets_in_range(titles, mandarin):
  match titles:
    case Nil{}:
      {==}
    case Con{units, rest}:
      %Equal.sym(Bool, K.bucket_in_range(units, mandarin), True{}, Laws.bucket_in_range(units, mandarin)) : {K.andb(_, K.buckets_in_range(rest, mandarin)) == True{} : Bool}
      Laws.buckets_in_range(rest, mandarin)

# ---------------------------------------------------------------------------
# Filename strip
# ---------------------------------------------------------------------------

def filename_keep(+h: Nat, +rest: List<&2, Nat>, eq96: Bool, eq126: Bool, e96: {eq96 == Nat.is_eq(h, 96n) : Bool}, e126: {eq126 == Nat.is_eq(h, 126n) : Bool}, n96: {eq96 == False{} : Bool}, n126: {eq126 == False{} : Bool}, clean: {K.filename_clean(rest) == True{} : Bool}) -> {K.filename_clean(h <> rest) == True{} : Bool}:
  match eq96:
    case True{}:
      Empty.absurd({K.filename_clean(h <> rest) == True{} : Bool}, false_ne_true(Equal.sym(Bool, True{}, False{}, n96)))
    case False{}:
      match eq126:
        case True{}:
          Empty.absurd({K.filename_clean(h <> rest) == True{} : Bool}, false_ne_true(Equal.sym(Bool, True{}, False{}, n126)))
        case False{}:
          %e96 : {K.andb(K.andb(K.notb(_), K.notb(Nat.is_eq(h, 126n))), K.filename_clean(rest)) == True{} : Bool}
          %e126 : {K.andb(K.andb(K.notb(False{}), K.notb(_)), K.filename_clean(rest)) == True{} : Bool}
          clean

def filename_cons(+h: Nat, +t: List<&2, Nat>, eq96: Bool, eq126: Bool, e96: {eq96 == Nat.is_eq(h, 96n) : Bool}, e126: {eq126 == Nat.is_eq(h, 126n) : Bool}, ih: {K.filename_clean(K.filename_units(t)) == True{} : Bool}) -> {K.filename_clean(Bool.pick(List<&2, Nat>, K.orb(eq96, eq126), K.filename_units(t), h <> K.filename_units(t))) == True{} : Bool}:
  match eq96:
    case True{}:
      ih
    case False{}:
      match eq126:
        case True{}:
          ih
        case False{}:
          filename_keep(h, K.filename_units(t), eq96, eq126, e96, e126, {==}, {==}, ih)

def Laws.filename_units_clean(units):
  match units:
    case Nil{}:
      {==}
    case Con{+h, +t}:
      filename_cons(h, t, Nat.is_eq(h, 96n), Nat.is_eq(h, 126n), {==}, {==}, Laws.filename_units_clean(t))

def filename_len_drop(+h: Nat, +t: List<&2, Nat>, drop: Bool, ih: {Nat.is_le(K.list_len(K.filename_units(t)), K.list_len(t)) == True{} : Bool}) -> {Nat.is_le(K.list_len(Bool.pick(List<&2, Nat>, drop, K.filename_units(t), h <> K.filename_units(t))), 1n+K.list_len(t)) == True{} : Bool}:
  match drop:
    case True{}:
      le_trans(K.list_len(K.filename_units(t)), K.list_len(t), 1n+K.list_len(t), ih, le_succ(K.list_len(t)))
    case False{}:
      le_succ_mono(K.list_len(K.filename_units(t)), K.list_len(t), ih)

def filename_len_go(units: List<&2, Nat>) -> {Nat.is_le(K.list_len(K.filename_units(units)), K.list_len(units)) == True{} : Bool}:
  match units:
    case Nil{}:
      {==}
    case Con{+h, +t}:
      filename_len_drop(h, t, K.orb(Nat.is_eq(h, 96n), Nat.is_eq(h, 126n)), filename_len_go(t))

def Laws.filename_len_le(units):
  filename_len_go(units)

# ---------------------------------------------------------------------------
# Classification
# ---------------------------------------------------------------------------

def classify_invalid_pua(+cp: Nat, pua: Bool) -> {Nat.is_eq(Bool.pick(Nat, pua, 1n, 2n), 0n) == False{} : Bool}:
  match pua:
    case False{}:
      {==}
    case True{}:
      {==}

def classify_invalid_go(+cp: Nat, scalar: Bool) -> {Nat.is_eq(K.classify_scalar(cp, scalar), 0n) == Bool.not(scalar) : Bool}:
  match scalar:
    case False{}:
      {==}
    case True{}:
      classify_invalid_pua(cp, K.is_pua(cp))

def Laws.classify_invalid(cp):
  classify_invalid_go(cp, K.is_unicode_scalar(cp))

def classify_pua_true(+cp: Nat, pua: Bool) -> {Nat.is_eq(Bool.pick(Nat, pua, 1n, 2n), 1n) == pua : Bool}:
  match pua:
    case False{}:
      {==}
    case True{}:
      {==}

def classify_pua_go(+cp: Nat, scalar: Bool) -> {Nat.is_eq(K.classify_scalar(cp, scalar), 1n) == Bool.and(scalar, K.is_pua(cp)) : Bool}:
  match scalar:
    case False{}:
      {==}
    case True{}:
      classify_pua_true(cp, K.is_pua(cp))

def Laws.classify_pua(cp):
  classify_pua_go(cp, K.is_unicode_scalar(cp))

def classify_resolved_true(+cp: Nat, pua: Bool) -> {Nat.is_eq(Bool.pick(Nat, pua, 1n, 2n), 2n) == Bool.not(pua) : Bool}:
  match pua:
    case False{}:
      {==}
    case True{}:
      {==}

def classify_resolved_go(+cp: Nat, scalar: Bool) -> {Nat.is_eq(K.classify_scalar(cp, scalar), 2n) == Bool.and(scalar, Bool.not(K.is_pua(cp))) : Bool}:
  match scalar:
    case False{}:
      {==}
    case True{}:
      classify_resolved_true(cp, K.is_pua(cp))

def Laws.classify_resolved(cp):
  classify_resolved_go(cp, K.is_unicode_scalar(cp))

def exclusive_kind(+kind: Nat) -> Bool:
  +invalid = Nat.is_eq(kind, 0n)
  +pua = Nat.is_eq(kind, 1n)
  +resolved = Nat.is_eq(kind, 2n)
  one = K.orb(invalid, K.orb(pua, resolved))
  clash = K.orb(K.andb(invalid, pua), K.orb(K.andb(invalid, resolved), K.andb(pua, resolved)))
  K.andb(one, K.notb(clash))

def classify_exclusive_pua(pua: Bool) -> {exclusive_kind(Bool.pick(Nat, pua, 1n, 2n)) == True{} : Bool}:
  match pua:
    case False{}:
      {==}
    case True{}:
      {==}

def classify_exclusive_go(+cp: Nat, scalar: Bool) -> {exclusive_kind(K.classify_scalar(cp, scalar)) == True{} : Bool}:
  match scalar:
    case False{}:
      {==}
    case True{}:
      classify_exclusive_pua(K.is_pua(cp))

def Laws.classify_exclusive(cp):
  classify_exclusive_go(cp, K.is_unicode_scalar(cp))

def Laws.is_pua_iff(cp):
  {==}

def cell_go(eq0: Bool, eq1: Bool) -> {Bool.or(Nat.is_eq(Bool.pick(Nat, eq0, 0n, Bool.pick(Nat, eq1, 0n, 1n)), 0n), Nat.is_eq(Bool.pick(Nat, eq0, 0n, Bool.pick(Nat, eq1, 0n, 1n)), 1n)) == True{} : Bool}:
  match eq0:
    case True{}:
      {==}
    case False{}:
      match eq1:
        case True{}:
          {==}
        case False{}:
          {==}

def Laws.cell_ctype_bit(kind):
  cell_go(Nat.is_eq(kind, 0n), Nat.is_eq(kind, 1n))

def Laws.cell_ctype_empty():
  {==}

def Laws.cell_ctype_stub():
  {==}

def cell_value_go(kind: Nat, eq0: Bool, eq1: Bool, e0: {eq0 == Nat.is_eq(kind, 0n) : Bool}, e1: {eq1 == Nat.is_eq(kind, 1n) : Bool}, nz0: {eq0 == False{} : Bool}, nz1: {eq1 == False{} : Bool}) -> {K.cell_ctype(kind) == 1n : Nat}:
  match eq0:
    case True{}:
      Empty.absurd({K.cell_ctype(kind) == 1n : Nat}, false_ne_true(Equal.sym(Bool, True{}, False{}, nz0)))
    case False{}:
      match eq1:
        case True{}:
          Empty.absurd({K.cell_ctype(kind) == 1n : Nat}, false_ne_true(Equal.sym(Bool, True{}, False{}, nz1)))
        case False{}:
          %e0 : {Bool.pick(Nat, _, 0n, Bool.pick(Nat, Nat.is_eq(kind, 1n), 0n, 1n)) == 1n : Nat}
          %e1 : {Bool.pick(Nat, _, 0n, 1n) == 1n : Nat}
          {==}

def Laws.cell_ctype_value(kind, nz0, nz1):
  cell_value_go(kind, Nat.is_eq(kind, 0n), Nat.is_eq(kind, 1n), {==}, {==}, nz0, nz1)

# ---------------------------------------------------------------------------
# Skip titles
# ---------------------------------------------------------------------------

def skip_scan_true(units: List<&2, Nat>) -> {K.skip_scan(units, True{}) == True{} : Bool}:
  match units:
    case Nil{}:
      {==}
    case Con{_, _}:
      {==}

def skip_ids_go(+h: Nat, rest: List<&2, Nat>, ids: {K.is_ids(h) == True{} : Bool}) -> {K.is_skipped_title(h <> rest) == True{} : Bool}:
  %Equal.sym(Bool, K.is_ids(h), True{}, ids) : {K.skip_scan(rest, K.orb(_, K.orb(K.tag_here(h, rest), K.skip_token(h <> rest)))) == True{} : Bool}
  skip_scan_true(rest)

def Laws.skip_ids_2ff0(rest):
  skip_ids_go(12272n, rest, {==})

def Laws.skip_ids_2ff8(rest):
  skip_ids_go(12280n, rest, {==})

def Laws.skip_ids_2ffa(rest):
  skip_ids_go(12282n, rest, {==})

def skip_token_go(+c: Nat, +d: Nat, +e: Nat, +f: Nat, +rest: List<&2, Nat>, hc: {K.is_hex(c) == True{} : Bool}, hd: {K.is_hex(d) == True{} : Bool}, he: {K.is_hex(e) == True{} : Bool}, hf: {K.is_hex(f) == True{} : Bool}) -> {K.skip_token(123n <> 91n <> c <> d <> e <> f <> 93n <> 125n <> rest) == True{} : Bool}:
  %Equal.sym(Bool, K.is_hex(c), True{}, hc) : {K.andb(Nat.is_eq(123n, 123n), K.andb(Nat.is_eq(91n, 91n), K.andb(_, K.andb(K.is_hex(d), K.andb(K.is_hex(e), K.andb(K.is_hex(f), K.andb(Nat.is_eq(93n, 93n), Nat.is_eq(125n, 125n)))))))) == True{} : Bool}
  %Equal.sym(Bool, K.is_hex(d), True{}, hd) : {K.andb(_, K.andb(K.is_hex(e), K.andb(K.is_hex(f), True{}))) == True{} : Bool}
  %Equal.sym(Bool, K.is_hex(e), True{}, he) : {K.andb(_, K.andb(K.is_hex(f), True{})) == True{} : Bool}
  %Equal.sym(Bool, K.is_hex(f), True{}, hf) : {K.andb(_, True{}) == True{} : Bool}
  {==}

def Laws.skip_hex_token(c, d, e, f, rest, hc, hd, he, hf):
  %Equal.sym(Bool, K.skip_token(123n <> 91n <> c <> d <> e <> f <> 93n <> 125n <> rest), True{}, skip_token_go(c, d, e, f, rest, hc, hd, he, hf)) : {K.skip_scan(91n <> c <> d <> e <> f <> 93n <> 125n <> rest, K.orb(K.is_ids(123n), K.orb(K.tag_here(123n, 91n <> c <> d <> e <> f <> 93n <> 125n <> rest), _))) == True{} : Bool}
  skip_scan_true(91n <> c <> d <> e <> f <> 93n <> 125n <> rest)

# ---------------------------------------------------------------------------
# Code units, counts, prefix
# ---------------------------------------------------------------------------

def Laws.first_code_unit_ge0(units):
  le_zero(K.first_code_unit(units))

def mod_1024_u16(+lo: Nat) -> {Nat.is_le(Nat.mod(lo, 1024n), 65535n) == True{} : Bool}:
  le_of_lt_bound(Nat.mod(lo, 1024n), 1024n, 65535n, mod_lt(lo, 1023n), {==})

def first_pair_u16(+h: Nat, +lo: Nat, +rest: List<&2, Nat>, pair: Bool, bounded: {K.all_u16(h <> lo <> rest) == True{} : Bool}) -> {Nat.is_le(Bool.pick(Nat, pair, Nat.mod(lo, 1024n), h), 65535n) == True{} : Bool}:
  match pair:
    case False{}:
      andb_true_left(Nat.is_le(h, 65535n), K.all_u16(lo <> rest), bounded)
    case True{}:
      mod_1024_u16(lo)

def Laws.first_code_unit_u16(units, bounded):
  match units:
    case Nil{}:
      {==}
    case Con{+h, +t}:
      match t:
        case Nil{}:
          pick_true_true(Nat.is_le(h, 65535n), bounded)
        case Con{+lo, +rest}:
          first_pair_u16(h, lo, rest, K.andb(K.is_high(h), K.is_low(lo)), bounded)

def count_skip_le(units: List<&2, Nat>, skip: Bool) -> {Nat.is_le(K.count_units(units, skip), K.list_len(units)) == True{} : Bool}:
  match units:
    case Nil{}:
      {==}
    case Con{+h, +t}:
      match skip:
        case True{}:
          le_trans(K.count_units(t, False{}), K.list_len(t), 1n+K.list_len(t), count_skip_le(t, False{}), le_succ(K.list_len(t)))
        case False{}:
          le_succ_mono(K.count_units(t, K.is_high(h)), K.list_len(t), count_skip_le(t, K.is_high(h)))

def Laws.codepoint_count_le_len(units):
  count_skip_le(units, False{})

def count_nonempty(+h: Nat, +rest: List<&2, Nat>) -> {Nat.is_le(1n, K.codepoint_count(h <> rest)) == True{} : Bool}:
  le_succ_mono(0n, K.count_units(rest, K.is_high(h)), le_zero(K.count_units(rest, K.is_high(h))))

def Laws.codepoint_count_nonempty(h, rest):
  count_nonempty(h, rest)

def prefix_bounds_go(+h: Nat, t: List<&2, Nat>, high: Bool, eh: {high == K.is_high(h) : Bool}) -> {K.prefix_len_ok(h <> t) == True{} : Bool}:
  match t:
    case Nil{}:
      {==}
    case Con{_, _}:
      match high:
        case True{}:
          %eh : {K.andb(Nat.is_le(1n, Bool.pick(Nat, _, 2n, 1n)), Nat.is_le(Bool.pick(Nat, _, 2n, 1n), 2n)) == True{} : Bool}
          {==}
        case False{}:
          %eh : {K.andb(Nat.is_le(1n, Bool.pick(Nat, _, 2n, 1n)), Nat.is_le(Bool.pick(Nat, _, 2n, 1n), 2n)) == True{} : Bool}
          {==}

def Laws.prefix_len_bounds(units):
  match units:
    case Nil{}:
      {==}
    case Con{+h, t}:
      prefix_bounds_go(h, t, K.is_high(h), {==})

# ---------------------------------------------------------------------------
# Compare, find_pua, xref
# ---------------------------------------------------------------------------

def compare_choice_same(same: Bool, less: Bool, rec: Nat, e: {same == True{} : Bool}) -> {K.compare_choice(same, less, rec) == rec : Nat}:
  match same:
    case True{}:
      {==}
    case False{}:
      Empty.absurd({K.compare_choice(False{}, less, rec) == rec : Nat}, false_ne_true(e))

def compare_skip_b(+a: List<&2, Nat>, +h: Nat, +t: List<&2, Nat>) -> {K.compare_units(a, False{}, h <> t, True{}) == K.compare_units(a, False{}, t, False{}) : Nat}:
  match a:
    case Nil{}:
      {==}
    case Con{_, _}:
      {==}

def compare_same(+units: List<&2, Nat>, skip: Bool) -> {K.compare_units(units, skip, units, skip) == 0n : Nat}:
  match units:
    case Nil{}:
      match skip:
        case True{}:
          {==}
        case False{}:
          {==}
    case Con{+h, +t}:
      match skip:
        case True{}:
          %Equal.sym(Nat, K.compare_units(t, False{}, h <> t, True{}), K.compare_units(t, False{}, t, False{}), compare_skip_b(t, h, t)) : {_ == 0n : Nat}
          compare_same(t, False{})
        case False{}:
          +ac = K.decode_units(h, t)
          %Equal.sym(Nat, K.compare_choice(Nat.is_eq(ac, ac), Nat.is_lt(ac, ac), K.compare_units(t, K.pair_at(h <> t), t, K.pair_at(h <> t))), K.compare_units(t, K.pair_at(h <> t), t, K.pair_at(h <> t)), compare_choice_same(Nat.is_eq(ac, ac), Nat.is_lt(ac, ac), K.compare_units(t, K.pair_at(h <> t), t, K.pair_at(h <> t)), nat_eq_self(ac))) : {_ == 0n : Nat}
          compare_same(t, K.pair_at(h <> t))

def Laws.compare_refl(units):
  compare_same(units, False{})

def list_eq_cons(+h: Nat, +t: List<&2, Nat>, eq: Bool, eqh: {eq == Nat.is_eq(h, h) : Bool}, e: {eq == True{} : Bool}, ih: {K.list_eq(t, t) == True{} : Bool}) -> {K.list_eq(h <> t, h <> t) == True{} : Bool}:
  match eq:
    case True{}:
      %Equal.trans(Bool, True{}, eq, Nat.is_eq(h, h), Equal.sym(Bool, eq, True{}, e), eqh) : {Bool.pick(Bool, _, K.list_eq(t, t), False{}) == True{} : Bool}
      ih
    case False{}:
      Empty.absurd({K.list_eq(h <> t, h <> t) == True{} : Bool}, false_ne_true(e))

def list_eq_self(+units: List<&2, Nat>) -> {K.list_eq(units, units) == True{} : Bool}:
  match units:
    case Nil{}:
      {==}
    case Con{+h, +t}:
      list_eq_cons(h, t, Nat.is_eq(h, h), {==}, nat_eq_self(h), list_eq_self(t))

def Laws.reverse_xref_id_id(units):
  list_eq_self(units)

def Laws.reverse_xref_word_id(units):
  list_eq_self(units)

def all_pua_cons(+cp: Nat, +rest: List<&2, Nat>, pua: {K.is_pua(cp) == True{} : Bool}, ih: {K.all_pua(rest) == True{} : Bool}) -> {K.all_pua(cp <> rest) == True{} : Bool}:
  %Equal.sym(Bool, K.is_pua(cp), True{}, pua) : {Bool.pick(Bool, _, K.all_pua(rest), False{}) == True{} : Bool}
  ih

def keep_implies_pua(+cp: Nat, +seen: List<&2, Nat>, e: {K.andb(K.is_pua(cp), K.notb(K.list_has(seen, cp))) == True{} : Bool}) -> {K.is_pua(cp) == True{} : Bool}:
  andb_true_left(K.is_pua(cp), K.notb(K.list_has(seen, cp)), e)

def find_pua_keep_case(+cp: Nat, +t: List<&2, Nat>, +h: Nat, +seen: List<&2, Nat>, keep: Bool, ekeep: {keep == K.andb(K.is_pua(cp), K.notb(K.list_has(seen, cp))) : Bool}, ih: {K.all_pua(K.find_pua_go(t, K.pair_at(h <> t), K.find_seen(cp, seen, keep))) == True{} : Bool}) -> {K.all_pua(K.find_keep(cp, K.find_pua_go(t, K.pair_at(h <> t), K.find_seen(cp, seen, keep)), keep)) == True{} : Bool}:
  match keep:
    case True{}:
      all_pua_cons(cp, K.find_pua_go(t, K.pair_at(h <> t), K.find_seen(cp, seen, True{})), keep_implies_pua(cp, seen, Equal.sym(Bool, True{}, K.andb(K.is_pua(cp), K.notb(K.list_has(seen, cp))), ekeep)), ih)
    case False{}:
      ih

def find_pua_go_all(+units: List<&2, Nat>, skip: Bool, +seen: List<&2, Nat>) -> {K.all_pua(K.find_pua_go(units, skip, seen)) == True{} : Bool}:
  match units:
    case Nil{}:
      {==}
    case Con{+h, +t}:
      match skip:
        case True{}:
          find_pua_go_all(t, False{}, seen)
        case False{}:
          +cp = K.decode_units(h, t)
          +keep = K.andb(K.is_pua(cp), K.notb(K.list_has(seen, cp)))
          ih = find_pua_go_all(t, K.pair_at(h <> t), K.find_seen(cp, seen, keep))
          find_pua_keep_case(cp, t, h, seen, keep, {==}, ih)

def Laws.find_pua_all_pua(units):
  find_pua_go_all(units, False{}, Nil{})

def nat_eq_true(+a: Nat, +b: Nat, e: {Nat.is_eq(a, b) == True{} : Bool}) -> {a == b : Nat}:
  match a b:
    case 0n 0n:
      {==}
    case 0n 1n+_:
      Empty.absurd({a == b : Nat}, false_ne_true(e))
    case 1n+_ 0n:
      Empty.absurd({a == b : Nat}, false_ne_true(e))
    case 1n+p 1n+q:
      %nat_eq_true(p, q, e) : {1n+p == 1n+_ : Nat}
      {==}

def list_eq_to_eq(+a: List<&2, Nat>, +b: List<&2, Nat>, +e: {K.list_eq(a, b) == True{} : Bool}) -> {a == b : List<&2, Nat>}:
  match a b:
    case Nil{} Nil{}:
      {==}
    case Nil{} Con{_, _}:
      Empty.absurd({a == b : List<&2, Nat>}, false_ne_true(e))
    case Con{_, _} Nil{}:
      Empty.absurd({a == b : List<&2, Nat>}, false_ne_true(e))
    case Con{+ah, +at} Con{+bh, +bt}:
      %nat_eq_true(ah, bh, andb_true_left(Nat.is_eq(ah, bh), K.list_eq(at, bt), e)) : {ah <> at == _ <> bt : List<&2, Nat>}
      %list_eq_to_eq(at, bt, andb_true_right(Nat.is_eq(ah, bh), K.list_eq(at, bt), e)) : {ah <> at == ah <> _ : List<&2, Nat>}
      {==}

def compare_zero_same_go(+a: List<&2, Nat>, +b: List<&2, Nat>, eq: {K.list_eq(a, b) == True{} : Bool}) -> {K.codepoint_compare(a, b) == 0n : Nat}:
  %list_eq_to_eq(a, b, eq) : {K.codepoint_compare(a, _) == 0n : Nat}
  Laws.compare_refl(a)

def Laws.compare_zero_same(a, b, eq):
  compare_zero_same_go(a, b, eq)

def notb_true(+b: Bool, e: {K.notb(b) == True{} : Bool}) -> {b == False{} : Bool}:
  match b:
    case False{}:
      {==}
    case True{}:
      Empty.absurd({True{} == False{} : Bool}, false_ne_true(e))

def list_has_head(+h: Nat, +t: List<&2, Nat>) -> {K.list_has(h <> t, h) == True{} : Bool}:
  %Equal.sym(Bool, Nat.is_eq(h, h), True{}, nat_eq_self(h)) : {Bool.pick(Bool, _, True{}, K.list_has(t, h)) == True{} : Bool}
  {==}

def list_has_transport(+xs: List<&2, Nat>, +a: Nat, +b: Nat, e: {a == b : Nat}) -> {K.list_has(xs, a) == K.list_has(xs, b) : Bool}:
  %e : {K.list_has(xs, a) == K.list_has(xs, _) : Bool}
  {==}

def seen_has_of_eq(+seen: List<&2, Nat>, +cp: Nat, +want: Nat, eq: {Nat.is_eq(cp, want) == True{} : Bool}, +inn: {K.list_has(seen, want) == True{} : Bool}) -> {K.list_has(seen, cp) == True{} : Bool}:
  %Equal.sym(Nat, cp, want, nat_eq_true(cp, want, eq)) : {K.list_has(seen, _) == True{} : Bool}
  inn

def keep_fresh_go(+seen: List<&2, Nat>, +cp: Nat, +want: Nat, eq: Bool, eeq: {eq == Nat.is_eq(cp, want) : Bool}, absent: {K.list_has(seen, cp) == False{} : Bool}, +inn: {K.list_has(seen, want) == True{} : Bool}) -> {eq == False{} : Bool}:
  match eq:
    case False{}:
      {==}
    case True{}:
      clash : Empty =
        false_ne_true(Equal.sym(Bool, True{}, False{}, Equal.trans(Bool, True{}, K.list_has(seen, cp), False{}, Equal.sym(Bool, K.list_has(seen, cp), True{}, seen_has_of_eq(seen, cp, want, Equal.sym(Bool, True{}, Nat.is_eq(cp, want), eeq), inn)), absent)))
      Empty.absurd({eq == False{} : Bool}, clash)

def keep_fresh(+seen: List<&2, Nat>, +cp: Nat, +want: Nat, absent: {K.list_has(seen, cp) == False{} : Bool}, +inn: {K.list_has(seen, want) == True{} : Bool}) -> {Nat.is_eq(cp, want) == False{} : Bool}:
  keep_fresh_go(seen, cp, want, Nat.is_eq(cp, want), {==}, absent, inn)

def list_has_cons_false(+h: Nat, +t: List<&2, Nat>, +want: Nat, ne: {Nat.is_eq(h, want) == False{} : Bool}, rest: {K.list_has(t, want) == False{} : Bool}) -> {K.list_has(h <> t, want) == False{} : Bool}:
  %Equal.sym(Bool, Nat.is_eq(h, want), False{}, ne) : {Bool.pick(Bool, _, True{}, K.list_has(t, want)) == False{} : Bool}
  rest

def nodup_cons(+h: Nat, +t: List<&2, Nat>, absent: {K.list_has(t, h) == False{} : Bool}, ih: {K.nodup(t) == True{} : Bool}) -> {K.nodup(h <> t) == True{} : Bool}:
  %Equal.sym(Bool, K.list_has(t, h), False{}, absent) : {K.andb(K.notb(_), K.nodup(t)) == True{} : Bool}
  ih

def find_keep_absent(+cp: Nat, +rest: List<&2, Nat>, keep: Bool, +want: Nat, ne: {Nat.is_eq(cp, want) == False{} : Bool}, absent: {K.list_has(rest, want) == False{} : Bool}) -> {K.list_has(K.find_keep(cp, rest, keep), want) == False{} : Bool}:
  match keep:
    case True{}:
      list_has_cons_false(cp, rest, want, ne, absent)
    case False{}:
      absent

def inn_cons_go(+cp: Nat, +seen: List<&2, Nat>, +want: Nat, eq: Bool, eeq: {eq == Nat.is_eq(cp, want) : Bool}, +inn: {K.list_has(seen, want) == True{} : Bool}) -> {K.list_has(cp <> seen, want) == True{} : Bool}:
  match eq:
    case True{}:
      %eeq : {Bool.pick(Bool, _, True{}, K.list_has(seen, want)) == True{} : Bool}
      {==}
    case False{}:
      %eeq : {Bool.pick(Bool, _, True{}, K.list_has(seen, want)) == True{} : Bool}
      inn

def inn_after_seen(+cp: Nat, +seen: List<&2, Nat>, keep: Bool, +want: Nat, +inn: {K.list_has(seen, want) == True{} : Bool}) -> {K.list_has(K.find_seen(cp, seen, keep), want) == True{} : Bool}:
  match keep:
    case True{}:
      inn_cons_go(cp, seen, want, Nat.is_eq(cp, want), {==}, inn)
    case False{}:
      inn

def find_absent_keep(+h: Nat, +t: List<&2, Nat>, +seen: List<&2, Nat>, +want: Nat, +cp: Nat, keep: Bool, ekeep: {keep == K.andb(K.is_pua(cp), K.notb(K.list_has(seen, cp))) : Bool}, +inn: {K.list_has(seen, want) == True{} : Bool}, rest_absent: {K.list_has(K.find_pua_go(t, K.pair_at(h <> t), K.find_seen(cp, seen, keep)), want) == False{} : Bool}) -> {K.list_has(K.find_keep(cp, K.find_pua_go(t, K.pair_at(h <> t), K.find_seen(cp, seen, keep)), keep), want) == False{} : Bool}:
  match keep:
    case True{}:
      seen_cp = andb_true_right(K.is_pua(cp), K.notb(K.list_has(seen, cp)), Equal.sym(Bool, True{}, K.andb(K.is_pua(cp), K.notb(K.list_has(seen, cp))), ekeep))
      absent_cp = notb_true(K.list_has(seen, cp), seen_cp)
      ne = keep_fresh(seen, cp, want, absent_cp, inn)
      find_keep_absent(cp, K.find_pua_go(t, K.pair_at(h <> t), cp <> seen), True{}, want, ne, rest_absent)
    case False{}:
      rest_absent

def find_absent(+units: List<&2, Nat>, skip: Bool, +seen: List<&2, Nat>, +want: Nat, +inn: {K.list_has(seen, want) == True{} : Bool}) -> {K.list_has(K.find_pua_go(units, skip, seen), want) == False{} : Bool}:
  match units:
    case Nil{}:
      {==}
    case Con{+h, +t}:
      match skip:
        case True{}:
          find_absent(t, False{}, seen, want, inn)
        case False{}:
          +cp = K.decode_units(h, t)
          +keep = K.andb(K.is_pua(cp), K.notb(K.list_has(seen, cp)))
          rest_absent = find_absent(t, K.pair_at(h <> t), K.find_seen(cp, seen, keep), want, inn_after_seen(cp, seen, keep, want, inn))
          find_absent_keep(h, t, seen, want, cp, keep, {==}, inn, rest_absent)

def find_nodup_keep(+h: Nat, +t: List<&2, Nat>, +seen: List<&2, Nat>, +cp: Nat, keep: Bool, ekeep: {keep == K.andb(K.is_pua(cp), K.notb(K.list_has(seen, cp))) : Bool}, ih: {K.nodup(K.find_pua_go(t, K.pair_at(h <> t), K.find_seen(cp, seen, keep))) == True{} : Bool}) -> {K.nodup(K.find_keep(cp, K.find_pua_go(t, K.pair_at(h <> t), K.find_seen(cp, seen, keep)), keep)) == True{} : Bool}:
  match keep:
    case True{}:
      seen_cp = andb_true_right(K.is_pua(cp), K.notb(K.list_has(seen, cp)), Equal.sym(Bool, True{}, K.andb(K.is_pua(cp), K.notb(K.list_has(seen, cp))), ekeep))
      absent_cp = notb_true(K.list_has(seen, cp), seen_cp)
      rest_absent = find_absent(t, K.pair_at(h <> t), cp <> seen, cp, list_has_head(cp, seen) )
      nodup_cons(cp, K.find_pua_go(t, K.pair_at(h <> t), cp <> seen), rest_absent, ih)
    case False{}:
      ih

def find_nodup(+units: List<&2, Nat>, skip: Bool, +seen: List<&2, Nat>) -> {K.nodup(K.find_pua_go(units, skip, seen)) == True{} : Bool}:
  match units:
    case Nil{}:
      {==}
    case Con{+h, +t}:
      match skip:
        case True{}:
          find_nodup(t, False{}, seen)
        case False{}:
          +cp = K.decode_units(h, t)
          +keep = K.andb(K.is_pua(cp), K.notb(K.list_has(seen, cp)))
          ih = find_nodup(t, K.pair_at(h <> t), K.find_seen(cp, seen, keep))
          find_nodup_keep(h, t, seen, cp, keep, {==}, ih)

def Laws.find_pua_unique(units):
  find_nodup(units, False{}, Nil{})

def field_count_cons(+h: List<&2, Nat>, +t: List<&2, List<&2, Nat>>) -> {K.field_count(h <> t) == 1n+K.field_count(t) : Nat}:
  {==}

def reverse_fields_count(+xs: List<&2, List<&2, Nat>>, +acc: List<&2, List<&2, Nat>>) -> {K.field_count(K.reverse_fields(xs, acc)) == Nat.add(K.field_count(xs), K.field_count(acc)) : Nat}:
  match xs:
    case Nil{}:
      {==}
    case Con{+h, +t}:
      ih = reverse_fields_count(t, K.reverse_units(h, Nil{}) <> acc)
      %Equal.sym(Nat, K.field_count(K.reverse_fields(t, K.reverse_units(h, Nil{}) <> acc)), Nat.add(K.field_count(t), 1n+K.field_count(acc)), ih) : {_ == 1n+Nat.add(K.field_count(t), K.field_count(acc)) : Nat}
      add_succ_r(K.field_count(t), K.field_count(acc))

def csv_finish_count(+cur: List<&2, Nat>, +fields: List<&2, List<&2, Nat>>) -> {K.field_count(K.reverse_fields(cur <> fields, Nil{})) == 1n+K.field_count(fields) : Nat}:
  ih = reverse_fields_count(fields, K.reverse_units(cur, Nil{}) <> Nil{})
  %Equal.sym(Nat, K.field_count(K.reverse_fields(fields, K.reverse_units(cur, Nil{}) <> Nil{})), Nat.add(K.field_count(fields), 1n), ih) : {_ == 1n+K.field_count(fields) : Nat}
  %Equal.sym(Nat, Nat.add(K.field_count(fields), 1n), 1n+Nat.add(K.field_count(fields), 0n), add_succ_r(K.field_count(fields), 0n)) : {_ == 1n+K.field_count(fields) : Nat}
  %add_zero_r(K.field_count(fields)) : {1n+_ == 1n+K.field_count(fields) : Nat}
  {==}

def le_one_succ(+n: Nat) -> {Nat.is_le(1n, 1n+n) == True{} : Bool}:
  le_succ_mono(0n, n, le_zero(n))

def csv_finish_ge1(+cur: List<&2, Nat>, +fields: List<&2, List<&2, Nat>>) -> {Nat.is_le(1n, K.field_count(K.reverse_fields(cur <> fields, Nil{}))) == True{} : Bool}:
  %Equal.sym(Nat, K.field_count(K.reverse_fields(cur <> fields, Nil{})), 1n+K.field_count(fields), csv_finish_count(cur, fields)) : {Nat.is_le(1n, _) == True{} : Bool}
  le_one_succ(K.field_count(fields))

def csv_go_ge1(units: List<&2, Nat>, +quoted: Bool, closed: Bool, +cur: List<&2, Nat>, fields: List<&2, List<&2, Nat>>) -> {Nat.is_le(1n, K.field_count(K.parse_csv_go(units, quoted, closed, cur, fields))) == True{} : Bool}:
  match units:
    case Nil{}:
      csv_finish_ge1(cur, fields)
    case Con{+h, t}:
      +quote = Nat.is_eq(h, 34n)
      csv_go_ge1(t, Bool.pick(Bool, quote, K.notb(quoted), quoted), K.andb(quoted, quote),
        K.csv_current(h, quoted, closed, cur), K.csv_push(K.csv_separator(h, quoted), cur, fields))

def csv_bound(+units: List<&2, Nat>, +fields: List<&2, List<&2, Nat>>) -> Nat:
  1n+Nat.add(K.list_len(units), K.field_count(fields))

def le_add_left(+k: Nat, +n: Nat) -> {Nat.is_le(n, Nat.add(k, n)) == True{} : Bool}:
  match k:
    case 0n:
      le_refl(n)
    case 1n+p:
      le_trans(n, Nat.add(p, n), 1n+Nat.add(p, n), le_add_left(p, n), le_succ(Nat.add(p, n)))

def csv_finish_le(+units_len: Nat, +cur: List<&2, Nat>, +fields: List<&2, List<&2, Nat>>) -> {Nat.is_le(K.field_count(K.reverse_fields(cur <> fields, Nil{})), 1n+Nat.add(units_len, K.field_count(fields))) == True{} : Bool}:
  %Equal.sym(Nat, K.field_count(K.reverse_fields(cur <> fields, Nil{})), 1n+K.field_count(fields), csv_finish_count(cur, fields)) : {Nat.is_le(_, 1n+Nat.add(units_len, K.field_count(fields))) == True{} : Bool}
  le_succ_mono(K.field_count(fields), Nat.add(units_len, K.field_count(fields)), le_add_left(units_len, K.field_count(fields)))

def le_add_mono_len(+tail: List<&2, Nat>, +fields: List<&2, List<&2, Nat>>) -> {Nat.is_le(Nat.add(K.list_len(tail), K.field_count(fields)), Nat.add(1n+K.list_len(tail), K.field_count(fields))) == True{} : Bool}:
  le_succ(Nat.add(K.list_len(tail), K.field_count(fields)))

def csv_bound_step(+tail: List<&2, Nat>, +fields: List<&2, List<&2, Nat>>) -> {Nat.is_le(csv_bound(tail, fields), csv_bound(0n <> tail, fields)) == True{} : Bool}:
  le_succ_mono(Nat.add(K.list_len(tail), K.field_count(fields)), 1n+Nat.add(K.list_len(tail), K.field_count(fields)), le_succ(Nat.add(K.list_len(tail), K.field_count(fields))))

def csv_bound_comma(+tail: List<&2, Nat>, +cur: List<&2, Nat>, +fields: List<&2, List<&2, Nat>>) -> {csv_bound(tail, cur <> fields) == csv_bound(0n <> tail, fields) : Nat}:
  %Equal.sym(Nat, Nat.add(K.list_len(tail), 1n+K.field_count(fields)), 1n+Nat.add(K.list_len(tail), K.field_count(fields)), add_succ_r(K.list_len(tail), K.field_count(fields))) : {1n+_ == csv_bound(0n <> tail, fields) : Nat}
  {==}

def csv_push_bound(+tail: List<&2, Nat>, +cur: List<&2, Nat>, +fields: List<&2, List<&2, Nat>>, sep: Bool) -> {Nat.is_le(csv_bound(tail, K.csv_push(sep, cur, fields)), csv_bound(0n <> tail, fields)) == True{} : Bool}:
  match sep:
    case True{}:
      %csv_bound_comma(tail, cur, fields) : {Nat.is_le(csv_bound(tail, cur <> fields), _) == True{} : Bool}
      le_refl(csv_bound(tail, cur <> fields))
    case False{}:
      csv_bound_step(tail, fields)

def csv_go_le(+units: List<&2, Nat>, +quoted: Bool, +closed: Bool, +cur: List<&2, Nat>, +fields: List<&2, List<&2, Nat>>) -> {Nat.is_le(K.field_count(K.parse_csv_go(units, quoted, closed, cur, fields)), csv_bound(units, fields)) == True{} : Bool}:
  match units:
    case Nil{}:
      csv_finish_le(0n, cur, fields)
    case Con{+h, +t}:
      +quote = Nat.is_eq(h, 34n)
      +sep = K.csv_separator(h, quoted)
      +next = Bool.pick(Bool, quote, K.notb(quoted), quoted)
      +close = K.andb(quoted, quote)
      +acc = K.csv_current(h, quoted, closed, cur)
      +out = K.csv_push(sep, cur, fields)
      le_trans(K.field_count(K.parse_csv_go(t, next, close, acc, out)), csv_bound(t, out), csv_bound(h <> t, fields),
        csv_go_le(t, next, close, acc, out), csv_push_bound(t, cur, fields, sep))

def csv_bound_nil(+units: List<&2, Nat>) -> {csv_bound(units, Nil{}) == 1n+K.list_len(units) : Nat}:
  %add_zero_r(K.list_len(units)) : {1n+_ == 1n+K.list_len(units) : Nat}
  {==}

def csv_bounds_go(+units: List<&2, Nat>, ge: {Nat.is_le(1n, K.field_count(K.parse_csv_line(units))) == True{} : Bool}, le: {Nat.is_le(K.field_count(K.parse_csv_line(units)), 1n+K.list_len(units)) == True{} : Bool}) -> {K.csv_bounds_ok(units) == True{} : Bool}:
  andb_true_pair(Nat.is_le(1n, K.field_count(K.parse_csv_line(units))), Nat.is_le(K.field_count(K.parse_csv_line(units)), 1n+K.list_len(units)), ge, le)

def csv_le_units(+units: List<&2, Nat>, le: {Nat.is_le(K.field_count(K.parse_csv_line(units)), csv_bound(units, Nil{})) == True{} : Bool}) -> {Nat.is_le(K.field_count(K.parse_csv_line(units)), 1n+K.list_len(units)) == True{} : Bool}:
  %csv_bound_nil(units) : {Nat.is_le(K.field_count(K.parse_csv_line(units)), _) == True{} : Bool}
  le

def csv_law(+units: List<&2, Nat>) -> {K.csv_bounds_ok(units) == True{} : Bool}:
  csv_bounds_go(units, csv_go_ge1(units, False{}, False{}, Nil{}, Nil{}), csv_le_units(units, csv_go_le(units, False{}, False{}, Nil{}, Nil{})))

def Laws.csv_field_bounds(units):
  csv_law(units)

def add_comm(a: Nat, +b: Nat) -> {Nat.add(a, b) == Nat.add(b, a) : Nat}:
  match a:
    case 0n:
      add_zero_r(b)
    case 1n+(+p):
      %Equal.sym(Nat, Nat.add(b, 1n+p), 1n+Nat.add(b, p), add_succ_r(b, p)) : {1n+Nat.add(p, b) == _ : Nat}
      %add_comm(p, b) : {1n+Nat.add(p, b) == 1n+_ : Nat}
      {==}

def mr_step(m: Nat, r: Nat) -> {Nat.add(m, 1n+r) == Nat.add(1n+m, r) : Nat}:
  %add_succ_r(m, r) : {Nat.add(m, 1n+r) == _ : Nat}
  {==}

def sum4(q: Nat, divs: Nat, rem: Nat, n: Nat) -> Nat:
  Nat.add(Nat.add(Nat.mul(q, divs), rem), n)

def sum_m0(+d: Nat, +r: Nat, +np: Nat) -> {sum4(1n+d, 1n+r, 0n, np) == sum4(d, 1n+r, r, 1n+np) : Nat}:
  %add_zero_r(Nat.add(r, Nat.mul(d, 1n+r))) : {1n+Nat.add(_, np) == sum4(d, 1n+r, r, 1n+np) : Nat}
  %Equal.sym(Nat, Nat.add(r, Nat.mul(d, 1n+r)), Nat.add(Nat.mul(d, 1n+r), r), add_comm(r, Nat.mul(d, 1n+r))) : {1n+Nat.add(_, np) == sum4(d, 1n+r, r, 1n+np) : Nat}
  %add_succ_r(Nat.add(Nat.mul(d, 1n+r), r), np) : {_ == sum4(d, 1n+r, r, 1n+np) : Nat}
  {==}

def sum_mr(+d: Nat, +divs: Nat, +r: Nat, +np: Nat) -> {sum4(d, divs, 1n+r, np) == sum4(d, divs, r, 1n+np) : Nat}:
  %Equal.sym(Nat, Nat.add(Nat.mul(d, divs), 1n+r), 1n+Nat.add(Nat.mul(d, divs), r), add_succ_r(Nat.mul(d, divs), r)) : {Nat.add(_, np) == sum4(d, divs, r, 1n+np) : Nat}
  %Equal.sym(Nat, Nat.add(Nat.add(Nat.mul(d, divs), r), 1n+np), 1n+Nat.add(Nat.add(Nat.mul(d, divs), r), np), add_succ_r(Nat.add(Nat.mul(d, divs), r), np)) : {Nat.add(1n+Nat.add(Nat.mul(d, divs), r), np) == _ : Nat}
  {==}

def div_align(+mp: Nat, +r: Nat) -> {1n+Nat.add(mp, 1n+r) == 2n+Nat.add(mp, r) : Nat}:
  %Equal.sym(Nat, Nat.add(mp, 1n+r), Nat.add(1n+mp, r), mr_step(mp, r)) : {1n+_ == 2n+Nat.add(mp, r) : Nat}
  {==}

def mr_source(+d: Nat, +mp: Nat, +r: Nat, +np: Nat) -> {sum4(d, 1n+Nat.add(mp, 1n+r), 1n+r, np) == sum4(d, 1n+Nat.add(1n+mp, r), r, 1n+np) : Nat}:
  %Equal.sym(Nat, Nat.add(mp, 1n+r), Nat.add(1n+mp, r), mr_step(mp, r)) : {sum4(d, 1n+_, 1n+r, np) == sum4(d, 2n+Nat.add(mp, r), r, 1n+np) : Nat}
  sum_mr(d, 2n+Nat.add(mp, r), r, np)

def m0_source(+d: Nat, +r: Nat, +np: Nat) -> {sum4(1n+d, 1n+Nat.add(r, 0n), 0n, np) == sum4(d, 1n+r, r, 1n+np) : Nat}:
  %add_zero_r(r) : {sum4(1n+d, 1n+_, 0n, np) == sum4(d, 1n+r, r, 1n+np) : Nat}
  sum_m0(d, r, np)

def divmod_go_inv(+n: Nat, +m: Nat, +d: Nat, +r: Nat) -> {sum4(Nat.div.go(Nat.divmod.go(n, m, d, r)), 1n+Nat.add(m, r), Nat.mod.go(Nat.divmod.go(n, m, d, r)), 0n) == sum4(d, 1n+Nat.add(m, r), r, n) : Nat}:
  match n:
    case 0n:
      {==}
    case 1n+(+np):
      match m:
        case 0n:
          ih = divmod_go_inv(np, r, 1n+d, 0n)
          %Equal.sym(Nat, r, Nat.add(r, 0n), add_zero_r(r)) : {sum4(Nat.div.go(Nat.divmod.go(np, r, 1n+d, 0n)), 1n+_, Nat.mod.go(Nat.divmod.go(np, r, 1n+d, 0n)), 0n) == sum4(d, 1n+r, r, 1n+np) : Nat}
          %Equal.sym(Nat, sum4(Nat.div.go(Nat.divmod.go(np, r, 1n+d, 0n)), 1n+Nat.add(r, 0n), Nat.mod.go(Nat.divmod.go(np, r, 1n+d, 0n)), 0n), sum4(1n+d, 1n+Nat.add(r, 0n), 0n, np), ih) : {_ == sum4(d, 1n+r, r, 1n+np) : Nat}
          m0_source(d, r, np)
        case 1n+(+mp):
          ih = divmod_go_inv(np, mp, d, 1n+r)
          %div_align(mp, r) : {sum4(Nat.div.go(Nat.divmod.go(np, mp, d, 1n+r)), _, Nat.mod.go(Nat.divmod.go(np, mp, d, 1n+r)), 0n) == sum4(d, 2n+Nat.add(mp, r), r, 1n+np) : Nat}
          %Equal.sym(Nat, sum4(Nat.div.go(Nat.divmod.go(np, mp, d, 1n+r)), 1n+Nat.add(mp, 1n+r), Nat.mod.go(Nat.divmod.go(np, mp, d, 1n+r)), 0n), sum4(d, 1n+Nat.add(mp, 1n+r), 1n+r, np), ih) : {_ == sum4(d, 2n+Nat.add(mp, r), r, 1n+np) : Nat}
          mr_source(d, mp, r, np)

def divmod_eq(+n: Nat, +pp: Nat) -> {Nat.add(Nat.mul(Nat.div(n, 1n+pp), 1n+pp), Nat.mod(n, 1n+pp)) == n : Nat}:
  ih = divmod_go_inv(n, pp, 0n, 0n)
  %Equal.sym(Nat, pp, Nat.add(pp, 0n), add_zero_r(pp)) : {Nat.add(Nat.mul(Nat.div(n, 1n+pp), 1n+_), Nat.mod(n, 1n+pp)) == n : Nat}
  %Equal.sym(Nat, Nat.add(Nat.mul(Nat.div(n, 1n+pp), 1n+Nat.add(pp, 0n)), Nat.mod(n, 1n+pp)), Nat.add(Nat.add(Nat.mul(Nat.div(n, 1n+pp), 1n+Nat.add(pp, 0n)), Nat.mod(n, 1n+pp)), 0n), add_zero_r(Nat.add(Nat.mul(Nat.div(n, 1n+pp), 1n+Nat.add(pp, 0n)), Nat.mod(n, 1n+pp)))) : {_ == n : Nat}
  ih

def sub_zero_r(n: Nat) -> {Nat.sub(n, 0n) == n : Nat}:
  match n:
    case 0n:
      {==}
    case 1n+_:
      {==}

def add_sub_succ(+len: Nat, +pp: Nat) -> {Nat.sub(Nat.add(len, 1n+pp), 1n) == Nat.add(len, pp) : Nat}:
  match len:
    case 0n:
      sub_zero_r(pp)
    case 1n+lp:
      %Equal.sym(Nat, Nat.sub(Nat.add(lp, 1n+pp), 0n), Nat.add(lp, 1n+pp), sub_zero_r(Nat.add(lp, 1n+pp))) : {_ == 1n+Nat.add(lp, pp) : Nat}
      add_succ_r(lp, pp)

def mod_le_pred(+n: Nat, +pp: Nat) -> {Nat.is_le(Nat.mod(n, 1n+pp), pp) == True{} : Bool}:
  le_of_lt_bound(Nat.mod(n, 1n+pp), 1n+pp, pp, mod_lt(n, pp), le_refl(1n+pp))

def mul_zero_r(n: Nat) -> {Nat.mul(n, 0n) == 0n : Nat}:
  match n:
    case 0n:
      {==}
    case 1n+p:
      mul_zero_r(p)

def add_assoc(a: Nat, b: Nat, c: Nat) -> {Nat.add(Nat.add(a, b), c) == Nat.add(a, Nat.add(b, c)) : Nat}:
  match a:
    case 0n:
      {==}
    case 1n+p:
      %add_assoc(p, b, c) : {1n+Nat.add(Nat.add(p, b), c) == 1n+_ : Nat}
      {==}

def add_left_comm(+a: Nat, +b: Nat, +c: Nat) -> {Nat.add(a, Nat.add(b, c)) == Nat.add(b, Nat.add(a, c)) : Nat}:
  %add_assoc(a, b, c) : {_ == Nat.add(b, Nat.add(a, c)) : Nat}
  %Equal.sym(Nat, Nat.add(a, b), Nat.add(b, a), add_comm(a, b)) : {Nat.add(_, c) == Nat.add(b, Nat.add(a, c)) : Nat}
  add_assoc(b, a, c)

def mul_succ_r(+n: Nat, +k: Nat) -> {Nat.mul(n, 1n+k) == Nat.add(n, Nat.mul(n, k)) : Nat}:
  match n:
    case 0n:
      {==}
    case 1n+(+p):
      %Equal.sym(Nat, Nat.mul(p, 1n+k), Nat.add(p, Nat.mul(p, k)), mul_succ_r(p, k)) : {1n+Nat.add(k, _) == 1n+Nat.add(p, Nat.add(k, Nat.mul(p, k))) : Nat}
      %Equal.sym(Nat, Nat.add(k, Nat.add(p, Nat.mul(p, k))), Nat.add(p, Nat.add(k, Nat.mul(p, k))), add_left_comm(k, p, Nat.mul(p, k))) : {1n+_ == 1n+Nat.add(p, Nat.add(k, Nat.mul(p, k))) : Nat}
      {==}

def mul_comm(+a: Nat, +b: Nat) -> {Nat.mul(a, b) == Nat.mul(b, a) : Nat}:
  match a:
    case 0n:
      Equal.sym(Nat, Nat.mul(b, 0n), 0n, mul_zero_r(b))
    case 1n+(+p):
      %Equal.sym(Nat, Nat.mul(p, b), Nat.mul(b, p), mul_comm(p, b)) : {Nat.add(b, _) == Nat.mul(b, 1n+p) : Nat}
      Equal.sym(Nat, Nat.mul(b, 1n+p), Nat.add(b, Nat.mul(b, p)), mul_succ_r(b, p))

def split_empty(+parts: Nat) -> {K.split_count_ok(0n, parts) == True{} : Bool}:
  {==}

def mul_pos_zero(+parts: Nat, +size: Nat, z: {size == 0n : Nat}) -> {Nat.mul(size, parts) == 0n : Nat}:
  %Equal.sym(Nat, size, 0n, z) : {Nat.mul(_, parts) == 0n : Nat}
  {==}

def le_add_succ_shift(+lp: Nat, +qp: Nat, h: {Nat.is_le(Nat.add(lp, 1n+qp), qp) == True{} : Bool}) -> {Nat.is_le(1n+Nat.add(lp, qp), qp) == True{} : Bool}:
  %add_succ_r(lp, qp) : {Nat.is_le(_, qp) == True{} : Bool}
  h

def le_add_same_false(+lp: Nat, +pp: Nat, h: {Nat.is_le(1n+Nat.add(lp, pp), pp) == True{} : Bool}) -> Empty:
  match pp:
    case 0n:
      false_ne_true(h)
    case 1n+(+qp):
      le_add_same_false(lp, qp, le_add_succ_shift(lp, qp, h))

def mod_eq_num(+lp: Nat, +pp: Nat, z: {Nat.div(Nat.add(1n+lp, pp), 1n+pp) == 0n : Nat}, eq: {Nat.add(Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp), Nat.mod(Nat.add(1n+lp, pp), 1n+pp)) == Nat.add(1n+lp, pp) : Nat}) -> {Nat.mod(Nat.add(1n+lp, pp), 1n+pp) == Nat.add(1n+lp, pp) : Nat}:
  %mul_pos_zero(1n+pp, Nat.div(Nat.add(1n+lp, pp), 1n+pp), z) : {Nat.add(_, Nat.mod(Nat.add(1n+lp, pp), 1n+pp)) == Nat.add(1n+lp, pp) : Nat}
  eq

def mod_bound_num(+lp: Nat, +pp: Nat, same: {Nat.mod(Nat.add(1n+lp, pp), 1n+pp) == Nat.add(1n+lp, pp) : Nat}, bound: {Nat.is_le(Nat.mod(Nat.add(1n+lp, pp), 1n+pp), pp) == True{} : Bool}) -> {Nat.is_le(1n+Nat.add(lp, pp), pp) == True{} : Bool}:
  %same : {Nat.is_le(_, pp) == True{} : Bool}
  bound

def size_pos_zero(+lp: Nat, +pp: Nat, z: {Nat.div(Nat.add(1n+lp, pp), 1n+pp) == 0n : Nat}) -> Empty:
  same = mod_eq_num(lp, pp, z, divmod_eq(Nat.add(1n+lp, pp), pp))
  le_add_same_false(lp, pp, mod_bound_num(lp, pp, same, mod_le_pred(Nat.add(1n+lp, pp), pp)))

def size_pos_go(+lp: Nat, +pp: Nat, +size: Nat, eq: {size == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}) -> {Nat.is_le(1n, size) == True{} : Bool}:
  match size:
    case 0n:
      Empty.absurd({Nat.is_le(1n, 0n) == True{} : Bool}, size_pos_zero(lp, pp, Equal.sym(Nat, size, Nat.div(Nat.add(1n+lp, pp), 1n+pp), eq)))
    case 1n+sp:
      le_zero(sp)

def size_pos(+lp: Nat, +pp: Nat) -> {Nat.is_le(1n, Nat.div(Nat.add(1n+lp, pp), 1n+pp)) == True{} : Bool}:
  size_pos_go(lp, pp, Nat.div(Nat.add(1n+lp, pp), 1n+pp), {==})

def split_size_eq(+lp: Nat, +pp: Nat) -> {K.split_chunk_size(1n+lp, 1n+pp) == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}:
  %Equal.sym(Nat, Nat.sub(Nat.add(lp, 1n+pp), 0n), Nat.add(lp, 1n+pp), sub_zero_r(Nat.add(lp, 1n+pp))) : {Nat.div.go(Nat.divmod.go(_, pp, 0n, 0n)) == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}
  %Equal.sym(Nat, Nat.add(lp, 1n+pp), 1n+Nat.add(lp, pp), add_succ_r(lp, pp)) : {Nat.div.go(Nat.divmod.go(_, pp, 0n, 0n)) == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}
  {==}

def succ_ne_zero(+n: Nat) -> {Nat.is_eq(1n+n, 0n) == False{} : Bool}:
  {==}

def eq_zero_false_of_pos(+n: Nat, pos: {Nat.is_le(1n, n) == True{} : Bool}) -> {Nat.is_eq(n, 0n) == False{} : Bool}:
  match n:
    case 0n:
      Empty.absurd({Nat.is_eq(0n, 0n) == False{} : Bool}, false_ne_true(pos))
    case 1n+_:
      {==}

def split_ok_empty(+parts: Nat) -> {K.split_count_ok(0n, parts) == True{} : Bool}:
  {==}

def split_size_norm(+lp: Nat, +pp: Nat) -> {Nat.div.go(Nat.divmod.go(Nat.sub(Nat.add(lp, 1n+pp), 0n), pp, 0n, 0n)) == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}:
  %Equal.sym(Nat, Nat.sub(Nat.add(lp, 1n+pp), 0n), Nat.add(lp, 1n+pp), sub_zero_r(Nat.add(lp, 1n+pp))) : {Nat.div.go(Nat.divmod.go(_, pp, 0n, 0n)) == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}
  %Equal.sym(Nat, Nat.add(lp, 1n+pp), 1n+Nat.add(lp, pp), add_succ_r(lp, pp)) : {Nat.div.go(Nat.divmod.go(_, pp, 0n, 0n)) == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}
  {==}

def split_count_size(+lp: Nat, +pp: Nat, +size: Nat, eq: {size == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}, pos: {Nat.is_le(1n, size) == True{} : Bool}) -> {K.split_chunk_count(1n+lp, 1n+pp) == Nat.div(Nat.add(lp, size), size) : Nat}:
  match size:
    case 0n:
      Empty.absurd({K.split_chunk_count(1n+lp, 1n+pp) == Nat.div(Nat.add(lp, 0n), 0n) : Nat}, false_ne_true(pos))
    case 1n+(+sp):
      %Equal.sym(Nat, Nat.div.go(Nat.divmod.go(Nat.sub(Nat.add(lp, 1n+pp), 0n), pp, 0n, 0n)), Nat.div(Nat.add(1n+lp, pp), 1n+pp), split_size_norm(lp, pp)) : {K.split_chunk_count_go(1n+lp, _, False{}, Cmp.is_eq(Nat.cmp(_, 0n))) == Nat.div(Nat.add(lp, 1n+sp), 1n+sp) : Nat}
      %eq : {K.split_chunk_count_go(1n+lp, _, False{}, Cmp.is_eq(Nat.cmp(_, 0n))) == Nat.div(Nat.add(lp, 1n+sp), 1n+sp) : Nat}
      %Equal.sym(Nat, Nat.sub(Nat.add(lp, 1n+sp), 0n), Nat.add(lp, 1n+sp), sub_zero_r(Nat.add(lp, 1n+sp))) : {Nat.div.go(Nat.divmod.go(_, sp, 0n, 0n)) == Nat.div(Nat.add(lp, 1n+sp), 1n+sp) : Nat}
      {==}

def split_count_pos(+lp: Nat, +pp: Nat) -> {K.split_chunk_count(1n+lp, 1n+pp) == Nat.div(Nat.add(lp, Nat.div(Nat.add(1n+lp, pp), 1n+pp)), Nat.div(Nat.add(1n+lp, pp), 1n+pp)) : Nat}:
  split_count_size(lp, pp, Nat.div(Nat.add(1n+lp, pp), 1n+pp), {==}, size_pos(lp, pp))

def le_succ_self_false(+n: Nat, h: {Nat.is_le(1n+n, n) == True{} : Bool}) -> Empty:
  match n:
    case 0n:
      false_ne_true(h)
    case 1n+(+p):
      le_succ_self_false(p, h)

def mul_zero_l(+n: Nat) -> {Nat.mul(0n, n) == 0n : Nat}:
  {==}

def div_zero_sum(+n: Nat, +sp: Nat, z: {Nat.div(n, 1n+sp) == 0n : Nat}) -> {Nat.add(Nat.mul(Nat.div(n, 1n+sp), 1n+sp), Nat.mod(n, 1n+sp)) == Nat.mod(n, 1n+sp) : Nat}:
  %Equal.sym(Nat, Nat.div(n, 1n+sp), 0n, z) : {Nat.add(Nat.mul(_, 1n+sp), Nat.mod(n, 1n+sp)) == Nat.mod(n, 1n+sp) : Nat}
  %mul_zero_l(1n+sp) : {Nat.add(_, Nat.mod(n, 1n+sp)) == Nat.mod(n, 1n+sp) : Nat}
  {==}

def div_zero_eq_mod(+n: Nat, +sp: Nat, z: {Nat.div(n, 1n+sp) == 0n : Nat}) -> {Nat.mod(n, 1n+sp) == n : Nat}:
  Equal.trans(Nat, Nat.mod(n, 1n+sp), Nat.add(Nat.mul(Nat.div(n, 1n+sp), 1n+sp), Nat.mod(n, 1n+sp)), n, Equal.sym(Nat, Nat.add(Nat.mul(Nat.div(n, 1n+sp), 1n+sp), Nat.mod(n, 1n+sp)), Nat.mod(n, 1n+sp), div_zero_sum(n, sp, z)), divmod_eq(n, sp))

def le_left_eq(+a: Nat, +b: Nat, +c: Nat, e: {a == b : Nat}, h: {Nat.is_le(a, c) == True{} : Bool}) -> {Nat.is_le(b, c) == True{} : Bool}:
  %e : {Nat.is_le(_, c) == True{} : Bool}
  h

def div_pos_go(+n: Nat, +sp: Nat, +q: Nat, eq: {q == Nat.div(n, 1n+sp) : Nat}, ge: {Nat.is_le(1n+sp, n) == True{} : Bool}) -> {Nat.is_le(1n, q) == True{} : Bool}:
  match q:
    case 0n:
      same = div_zero_eq_mod(n, sp, Equal.sym(Nat, q, Nat.div(n, 1n+sp), eq))
      Empty.absurd({Nat.is_le(1n, 0n) == True{} : Bool}, le_succ_self_false(sp, le_trans(1n+sp, n, sp, ge, le_left_eq(Nat.mod(n, 1n+sp), n, sp, same, mod_le_pred(n, sp)))))
    case 1n+(+qp):
      le_zero(qp)

def div_pos_of_ge(+n: Nat, +sp: Nat, ge: {Nat.is_le(1n+sp, n) == True{} : Bool}) -> {Nat.is_le(1n, Nat.div(n, 1n+sp)) == True{} : Bool}:
  div_pos_go(n, sp, Nat.div(n, 1n+sp), {==}, ge)

def count_ge1_size(+lp: Nat, +sp: Nat) -> {Nat.is_le(1n, Nat.div(Nat.add(lp, 1n+sp), 1n+sp)) == True{} : Bool}:
  div_pos_of_ge(Nat.add(lp, 1n+sp), sp, le_add_left(lp, 1n+sp))

def count_ge1_go(+lp: Nat, +pp: Nat, +size: Nat, eq: {size == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}, pos: {Nat.is_le(1n, size) == True{} : Bool}) -> {Nat.is_le(1n, Nat.div(Nat.add(lp, size), size)) == True{} : Bool}:
  match size:
    case 0n:
      Empty.absurd({Nat.is_le(1n, Nat.div(Nat.add(lp, 0n), 0n)) == True{} : Bool}, false_ne_true(pos))
    case 1n+(+sp):
      count_ge1_size(lp, sp)

def count_ge1(+lp: Nat, +pp: Nat) -> {Nat.is_le(1n, Nat.div(Nat.add(lp, Nat.div(Nat.add(1n+lp, pp), 1n+pp)), Nat.div(Nat.add(1n+lp, pp), 1n+pp))) == True{} : Bool}:
  count_ge1_go(lp, pp, Nat.div(Nat.add(1n+lp, pp), 1n+pp), {==}, size_pos(lp, pp))

def le_add_mono_r(+a: Nat, +b: Nat, +c: Nat, h: {Nat.is_le(a, b) == True{} : Bool}) -> {Nat.is_le(Nat.add(a, c), Nat.add(b, c)) == True{} : Bool}:
  match c:
    case 0n:
      %add_zero_r(a) : {Nat.is_le(_, Nat.add(b, 0n)) == True{} : Bool}
      %add_zero_r(b) : {Nat.is_le(a, _) == True{} : Bool}
      h
    case 1n+(+cp):
      %Equal.sym(Nat, Nat.add(a, 1n+cp), 1n+Nat.add(a, cp), add_succ_r(a, cp)) : {Nat.is_le(_, Nat.add(b, 1n+cp)) == True{} : Bool}
      %Equal.sym(Nat, Nat.add(b, 1n+cp), 1n+Nat.add(b, cp), add_succ_r(b, cp)) : {Nat.is_le(1n+Nat.add(a, cp), _) == True{} : Bool}
      le_add_mono_r(a, b, cp, h)

def le_add_succ_pair(+a: Nat, +b: Nat, +cp: Nat, h: {Nat.is_le(Nat.add(a, 1n+cp), Nat.add(b, 1n+cp)) == True{} : Bool}) -> {Nat.is_le(1n+Nat.add(a, cp), 1n+Nat.add(b, cp)) == True{} : Bool}:
  %add_succ_r(a, cp) : {Nat.is_le(_, 1n+Nat.add(b, cp)) == True{} : Bool}
  %add_succ_r(b, cp) : {Nat.is_le(Nat.add(a, 1n+cp), _) == True{} : Bool}
  h

def le_add_cancel_r(+a: Nat, +b: Nat, +c: Nat, h: {Nat.is_le(Nat.add(a, c), Nat.add(b, c)) == True{} : Bool}) -> {Nat.is_le(a, b) == True{} : Bool}:
  match c:
    case 0n:
      %Equal.sym(Nat, a, Nat.add(a, 0n), add_zero_r(a)) : {Nat.is_le(_, b) == True{} : Bool}
      %Equal.sym(Nat, b, Nat.add(b, 0n), add_zero_r(b)) : {Nat.is_le(Nat.add(a, 0n), _) == True{} : Bool}
      h
    case 1n+(+cp):
      le_add_cancel_r(a, b, cp, le_add_succ_pair(a, b, cp, h))

def size_mul_eq(+lp: Nat, +pp: Nat) -> {Nat.add(Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp), Nat.mod(Nat.add(1n+lp, pp), 1n+pp)) == Nat.add(1n+lp, pp) : Nat}:
  divmod_eq(Nat.add(1n+lp, pp), pp)

def le_right_eq(+a: Nat, +b: Nat, +c: Nat, e: {b == c : Nat}, h: {Nat.is_le(a, b) == True{} : Bool}) -> {Nat.is_le(a, c) == True{} : Bool}:
  %e : {Nat.is_le(a, _) == True{} : Bool}
  h

def sum_comm_le(+lp: Nat, +pp: Nat, sum_le: {Nat.is_le(Nat.add(Nat.mod(Nat.add(1n+lp, pp), 1n+pp), Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp)), Nat.add(pp, Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp))) == True{} : Bool}) -> {Nat.is_le(Nat.add(Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp), Nat.mod(Nat.add(1n+lp, pp), 1n+pp)), Nat.add(pp, Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp))) == True{} : Bool}:
  %add_comm(Nat.mod(Nat.add(1n+lp, pp), 1n+pp), Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp)) : {Nat.is_le(_, Nat.add(pp, Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp))) == True{} : Bool}
  sum_le

def sum_eq_le(+lp: Nat, +pp: Nat, sum_le: {Nat.is_le(Nat.add(Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp), Nat.mod(Nat.add(1n+lp, pp), 1n+pp)), Nat.add(pp, Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp))) == True{} : Bool}) -> {Nat.is_le(Nat.add(1n+lp, pp), Nat.add(pp, Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp))) == True{} : Bool}:
  %size_mul_eq(lp, pp) : {Nat.is_le(_, Nat.add(pp, Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp))) == True{} : Bool}
  sum_le

def sum_swap_le(+lp: Nat, +pp: Nat, sum_le: {Nat.is_le(Nat.add(1n+lp, pp), Nat.add(pp, Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp))) == True{} : Bool}) -> {Nat.is_le(Nat.add(1n+lp, pp), Nat.add(Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp), pp)) == True{} : Bool}:
  %add_comm(pp, Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp)) : {Nat.is_le(Nat.add(1n+lp, pp), _) == True{} : Bool}
  sum_le

def len_le_size_mul(+lp: Nat, +pp: Nat) -> {Nat.is_le(1n+lp, Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp)) == True{} : Bool}:
  +prod = Nat.mul(Nat.div(Nat.add(1n+lp, pp), 1n+pp), 1n+pp)
  +rem = Nat.mod(Nat.add(1n+lp, pp), 1n+pp)
  sum_le = le_add_mono_r(rem, pp, prod, mod_le_pred(Nat.add(1n+lp, pp), pp))
  le_add_cancel_r(1n+lp, prod, pp, sum_swap_le(lp, pp, sum_eq_le(lp, pp, sum_comm_le(lp, pp, sum_le))))

def le_of_lt(+a: Nat, +b: Nat, h: {Nat.is_lt(a, b) == True{} : Bool}) -> {Nat.is_le(a, b) == True{} : Bool}:
  lt_to_le(a, b, h)

def not_lt_self(+n: Nat, h: {Nat.is_lt(n, n) == True{} : Bool}) -> Empty:
  match n:
    case 0n:
      false_ne_true(h)
    case 1n+(+p):
      not_lt_self(p, h)

def lt_of_le_succ(+a: Nat, +b: Nat, h: {Nat.is_le(1n+a, b) == True{} : Bool}) -> {Nat.is_lt(a, b) == True{} : Bool}:
  %Equal.sym(Bool, Nat.is_lt(a, b), Nat.is_le(1n+a, b), is_lt_eq_succ_le(a, b)) : {_ == True{} : Bool}
  h

def le_mul_pos(+qp: Nat, +sp: Nat) -> {Nat.is_le(1n+sp, Nat.mul(1n+qp, 1n+sp)) == True{} : Bool}:
  le_add_right(1n+sp, Nat.mul(qp, 1n+sp))

def le_mul_mod(+qp: Nat, +sp: Nat, +n: Nat, eq: {Nat.add(Nat.mul(1n+qp, 1n+sp), Nat.mod(n, 1n+sp)) == n : Nat}) -> {Nat.is_le(1n+sp, n) == True{} : Bool}:
  step = le_trans(1n+sp, Nat.mul(1n+qp, 1n+sp), Nat.add(Nat.mul(1n+qp, 1n+sp), Nat.mod(n, 1n+sp)), le_mul_pos(qp, sp), le_add_right(Nat.mul(1n+qp, 1n+sp), Nat.mod(n, 1n+sp)))
  le_right_eq(1n+sp, Nat.add(Nat.mul(1n+qp, 1n+sp), Nat.mod(n, 1n+sp)), n, eq, step)

def divmod_quot(+n: Nat, +sp: Nat, +q: Nat, eq: {q == Nat.div(n, 1n+sp) : Nat}) -> {Nat.add(Nat.mul(q, 1n+sp), Nat.mod(n, 1n+sp)) == n : Nat}:
  %Equal.sym(Nat, q, Nat.div(n, 1n+sp), eq) : {Nat.add(Nat.mul(_, 1n+sp), Nat.mod(n, 1n+sp)) == n : Nat}
  divmod_eq(n, sp)

def div_small_go(+n: Nat, +sp: Nat, +q: Nat, eq: {q == Nat.div(n, 1n+sp) : Nat}, small: {Nat.is_le(n, sp) == True{} : Bool}) -> {q == 0n : Nat}:
  match q:
    case 0n:
      {==}
    case 1n+(+qp):
      Empty.absurd({1n+qp == 0n : Nat}, le_succ_self_false(sp, le_trans(1n+sp, n, sp, le_mul_mod(qp, sp, n, divmod_quot(n, sp, 1n+qp, eq)), small)))

def div_small(+n: Nat, +sp: Nat, small: {Nat.is_le(n, sp) == True{} : Bool}) -> {Nat.div(n, 1n+sp) == 0n : Nat}:
  div_small_go(n, sp, Nat.div(n, 1n+sp), {==}, small)

def le_add_mono_l(+k: Nat, +a: Nat, +b: Nat, h: {Nat.is_le(a, b) == True{} : Bool}) -> {Nat.is_le(Nat.add(k, a), Nat.add(k, b)) == True{} : Bool}:
  match k:
    case 0n:
      h
    case 1n+(+kp):
      le_add_mono_l(kp, a, b, h)

def le_mul_mono(+a: Nat, +b: Nat, +d: Nat, h: {Nat.is_le(a, b) == True{} : Bool}) -> {Nat.is_le(Nat.mul(a, d), Nat.mul(b, d)) == True{} : Bool}:
  match a b:
    case 0n _:
      le_zero(Nat.mul(b, d))
    case 1n+_ 0n:
      Empty.absurd({Nat.is_le(Nat.mul(a, d), Nat.mul(0n, d)) == True{} : Bool}, false_ne_true(h))
    case 1n+(+ap) 1n+(+bp):
      le_add_mono_l(d, Nat.mul(ap, d), Nat.mul(bp, d), le_mul_mono(ap, bp, d, h))

def le_succ_of_le(+a: Nat, +b: Nat, h: {Nat.is_le(a, b) == True{} : Bool}) -> {Nat.is_le(a, 1n+b) == True{} : Bool}:
  le_trans(a, b, 1n+b, h, le_succ(b))

def lt_of_le_ne(+a: Nat, +b: Nat, h: {Nat.is_le(a, b) == True{} : Bool}) -> {Nat.is_lt(a, 1n+b) == True{} : Bool}:
  %Equal.sym(Bool, Nat.is_lt(a, 1n+b), Nat.is_le(1n+a, 1n+b), is_lt_eq_succ_le(a, 1n+b)) : {_ == True{} : Bool}
  le_succ_mono(a, b, h)

def lt_as_le_succ(+a: Nat, +b: Nat, h: {Nat.is_lt(a, b) == True{} : Bool}) -> {Nat.is_le(1n+a, b) == True{} : Bool}:
  %is_lt_eq_succ_le(a, b) : {_ == True{} : Bool}
  h

def not_le_of_lt(+a: Nat, +b: Nat, lt: {Nat.is_lt(b, a) == True{} : Bool}, le: {Nat.is_le(a, b) == True{} : Bool}) -> Empty:
  le_succ_self_false(b, le_trans(1n+b, a, b, lt_as_le_succ(b, a, lt), le))

def add_lt_succ(+base: Nat, +sp: Nat, +r: Nat, bound: {Nat.is_le(r, sp) == True{} : Bool}) -> {Nat.is_lt(Nat.add(base, r), Nat.add(base, 1n+sp)) == True{} : Bool}:
  le_r = le_add_mono_l(base, r, sp, bound)
  %Equal.sym(Nat, Nat.add(base, 1n+sp), 1n+Nat.add(base, sp), add_succ_r(base, sp)) : {Nat.is_lt(Nat.add(base, r), _) == True{} : Bool}
  lt_of_le_ne(Nat.add(base, r), Nat.add(base, sp), le_r)

def n_le_quot_bound(+n: Nat, +sp: Nat, +qp: Nat, div_eq: {Nat.add(Nat.mul(qp, 1n+sp), Nat.mod(n, 1n+sp)) == n : Nat}) -> {Nat.is_le(n, Nat.add(Nat.mul(qp, 1n+sp), sp)) == True{} : Bool}:
  le_left_eq(Nat.add(Nat.mul(qp, 1n+sp), Nat.mod(n, 1n+sp)), n, Nat.add(Nat.mul(qp, 1n+sp), sp), div_eq, le_add_mono_l(Nat.mul(qp, 1n+sp), Nat.mod(n, 1n+sp), sp, mod_le_pred(n, sp)))

def mul_succ_l(+q: Nat, +d: Nat) -> {Nat.mul(1n+q, d) == Nat.add(d, Nat.mul(q, d)) : Nat}:
  {==}

def quot_bound_lt(+n: Nat, +sp: Nat, +qp: Nat) -> {Nat.is_lt(Nat.add(Nat.mul(qp, 1n+sp), sp), Nat.mul(1n+qp, 1n+sp)) == True{} : Bool}:
  %mul_succ_l(qp, 1n+sp) : {Nat.is_lt(Nat.add(Nat.mul(qp, 1n+sp), sp), _) == True{} : Bool}
  %Equal.sym(Nat, Nat.add(1n+sp, Nat.mul(qp, 1n+sp)), Nat.add(Nat.mul(qp, 1n+sp), 1n+sp), add_comm(1n+sp, Nat.mul(qp, 1n+sp))) : {Nat.is_lt(Nat.add(Nat.mul(qp, 1n+sp), sp), _) == True{} : Bool}
  add_lt_succ(Nat.mul(qp, 1n+sp), sp, sp, le_refl(sp))

def lt_le_trans(+a: Nat, +b: Nat, +c: Nat, lt: {Nat.is_lt(a, b) == True{} : Bool}, le: {Nat.is_le(b, c) == True{} : Bool}) -> {Nat.is_lt(a, c) == True{} : Bool}:
  lt_of_le_succ(a, c, le_trans(1n+a, b, c, lt_as_le_succ(a, b, lt), le))

def le_lt_trans(+a: Nat, +b: Nat, +c: Nat, le: {Nat.is_le(a, b) == True{} : Bool}, lt: {Nat.is_lt(b, c) == True{} : Bool}) -> {Nat.is_lt(a, c) == True{} : Bool}:
  lt_of_le_succ(a, c, le_trans(1n+a, 1n+b, c, le_succ_mono(a, b, le), lt_as_le_succ(b, c, lt)))

def quot_lt_contra(+n: Nat, +sp: Nat, +q: Nat, +qp: Nat, +r: Nat, +rp: Nat, bound: {Nat.is_le(rp, sp) == True{} : Bool}, div_eq: {Nat.add(Nat.mul(qp, 1n+sp), rp) == n : Nat}, eq: {Nat.add(Nat.mul(q, 1n+sp), r) == n : Nat}, lt: {Nat.is_lt(qp, q) == True{} : Bool}) -> Empty:
  n_le = le_left_eq(Nat.add(Nat.mul(qp, 1n+sp), rp), n, Nat.add(Nat.mul(qp, 1n+sp), sp), div_eq, le_add_mono_l(Nat.mul(qp, 1n+sp), rp, sp, bound))
  bound_lt = quot_bound_lt(n, sp, qp)
  n_lt_succ = le_lt_trans(n, Nat.add(Nat.mul(qp, 1n+sp), sp), Nat.mul(1n+qp, 1n+sp), n_le, bound_lt)
  prod_le = le_mul_mono(1n+qp, q, 1n+sp, lt_as_le_succ(qp, q, lt))
  n_lt_q = lt_le_trans(n, Nat.mul(1n+qp, 1n+sp), Nat.mul(q, 1n+sp), n_lt_succ, prod_le)
  q_le_n = le_right_eq(Nat.mul(q, 1n+sp), Nat.add(Nat.mul(q, 1n+sp), r), n, eq, le_add_right(Nat.mul(q, 1n+sp), r))
  not_le_of_lt(Nat.mul(q, 1n+sp), n, n_lt_q, q_le_n)

def cmp_eq_true(+a: Nat, +b: Nat, same: {EQ{} == Nat.cmp(a, b) : Cmp}) -> {Nat.is_eq(a, b) == True{} : Bool}:
  %same : {Cmp.is_eq(_) == True{} : Bool}
  {==}

def cmp_lt_true(+a: Nat, +b: Nat, same: {LT{} == Nat.cmp(a, b) : Cmp}) -> {Nat.is_lt(a, b) == True{} : Bool}:
  %same : {Cmp.is_lt(_) == True{} : Bool}
  {==}

def cmp_gt_swap(+a: Nat, +b: Nat) -> {Cmp.is_gt(Nat.cmp(a, b)) == Cmp.is_lt(Nat.cmp(b, a)) : Bool}:
  match a b:
    case 0n 0n:
      {==}
    case 0n 1n+_:
      {==}
    case 1n+_ 0n:
      {==}
    case 1n+(+ap) 1n+(+bp):
      cmp_gt_swap(ap, bp)

def cmp_gt_true(+a: Nat, +b: Nat, same: {GT{} == Nat.cmp(a, b) : Cmp}) -> {Nat.is_lt(b, a) == True{} : Bool}:
  %cmp_gt_swap(a, b) : {_ == True{} : Bool}
  %same : {Cmp.is_gt(_) == True{} : Bool}
  {==}

def div_unique_go(+n: Nat, +sp: Nat, +q: Nat, +r: Nat, +cmp: Cmp, bound: {Nat.is_le(r, sp) == True{} : Bool}, eq: {Nat.add(Nat.mul(q, 1n+sp), r) == n : Nat}, same: {cmp == Nat.cmp(Nat.div(n, 1n+sp), q) : Cmp}) -> {Nat.div(n, 1n+sp) == q : Nat}:
  match cmp:
    case EQ{}:
      nat_eq_true(Nat.div(n, 1n+sp), q, cmp_eq_true(Nat.div(n, 1n+sp), q, same))
    case LT{}:
      Empty.absurd({Nat.div(n, 1n+sp) == q : Nat}, quot_lt_contra(n, sp, q, Nat.div(n, 1n+sp), r, Nat.mod(n, 1n+sp), mod_le_pred(n, sp), divmod_eq(n, sp), eq, cmp_lt_true(Nat.div(n, 1n+sp), q, same)))
    case GT{}:
      Empty.absurd({Nat.div(n, 1n+sp) == q : Nat}, quot_lt_contra(n, sp, Nat.div(n, 1n+sp), q, Nat.mod(n, 1n+sp), r, bound, eq, divmod_eq(n, sp), cmp_gt_true(Nat.div(n, 1n+sp), q, same)))

def div_unique(+n: Nat, +sp: Nat, +q: Nat, +r: Nat, bound: {Nat.is_le(r, sp) == True{} : Bool}, eq: {Nat.add(Nat.mul(q, 1n+sp), r) == n : Nat}) -> {Nat.div(n, 1n+sp) == q : Nat}:
  div_unique_go(n, sp, q, r, Nat.cmp(Nat.div(n, 1n+sp), q), bound, eq, {==})

def shift_sum(+n: Nat, +sp: Nat) -> {Nat.add(Nat.mul(1n+Nat.div(n, 1n+sp), 1n+sp), Nat.mod(n, 1n+sp)) == Nat.add(1n+sp, n) : Nat}:
  %mul_succ_l(Nat.div(n, 1n+sp), 1n+sp) : {Nat.add(_, Nat.mod(n, 1n+sp)) == Nat.add(1n+sp, n) : Nat}
  %Equal.sym(Nat, Nat.add(Nat.add(1n+sp, Nat.mul(Nat.div(n, 1n+sp), 1n+sp)), Nat.mod(n, 1n+sp)), Nat.add(1n+sp, Nat.add(Nat.mul(Nat.div(n, 1n+sp), 1n+sp), Nat.mod(n, 1n+sp))), add_assoc(1n+sp, Nat.mul(Nat.div(n, 1n+sp), 1n+sp), Nat.mod(n, 1n+sp))) : {_ == Nat.add(1n+sp, n) : Nat}
  %divmod_eq(n, sp) : {Nat.add(1n+sp, Nat.add(Nat.mul(Nat.div(n, 1n+sp), 1n+sp), Nat.mod(n, 1n+sp))) == Nat.add(1n+sp, _) : Nat}
  {==}

def div_shift(+n: Nat, +sp: Nat) -> {Nat.div(Nat.add(1n+sp, n), 1n+sp) == 1n+Nat.div(n, 1n+sp) : Nat}:
  div_unique(Nat.add(1n+sp, n), sp, 1n+Nat.div(n, 1n+sp), Nat.mod(n, 1n+sp), mod_le_pred(n, sp), shift_sum(n, sp))

def div_mul_zero(+sp: Nat, +r: Nat, bound: {Nat.is_le(r, sp) == True{} : Bool}) -> {Nat.div(Nat.add(Nat.mul(0n, 1n+sp), r), 1n+sp) == 0n : Nat}:
  div_small(r, sp, bound)

def div_mul_succ_ih(+kp: Nat, +sp: Nat, +r: Nat, ih: {Nat.div(Nat.add(Nat.mul(kp, 1n+sp), r), 1n+sp) == kp : Nat}) -> {1n+Nat.div(Nat.add(Nat.mul(kp, 1n+sp), r), 1n+sp) == 1n+kp : Nat}:
  %Equal.sym(Nat, Nat.div(Nat.add(Nat.mul(kp, 1n+sp), r), 1n+sp), kp, ih) : {1n+_ == 1n+kp : Nat}
  {==}

def div_mul_succ(+kp: Nat, +sp: Nat, +r: Nat, ih: {Nat.div(Nat.add(Nat.mul(kp, 1n+sp), r), 1n+sp) == kp : Nat}) -> {Nat.div(Nat.add(Nat.mul(1n+kp, 1n+sp), r), 1n+sp) == 1n+kp : Nat}:
  %mul_succ_l(kp, 1n+sp) : {Nat.div(Nat.add(_, r), 1n+sp) == 1n+kp : Nat}
  %Equal.sym(Nat, Nat.add(Nat.add(1n+sp, Nat.mul(kp, 1n+sp)), r), Nat.add(1n+sp, Nat.add(Nat.mul(kp, 1n+sp), r)), add_assoc(1n+sp, Nat.mul(kp, 1n+sp), r)) : {Nat.div(_, 1n+sp) == 1n+kp : Nat}
  %Equal.sym(Nat, Nat.div(Nat.add(1n+sp, Nat.add(Nat.mul(kp, 1n+sp), r)), 1n+sp), 1n+Nat.div(Nat.add(Nat.mul(kp, 1n+sp), r), 1n+sp), div_shift(Nat.add(Nat.mul(kp, 1n+sp), r), sp)) : {_ == 1n+kp : Nat}
  div_mul_succ_ih(kp, sp, r, ih)

def div_mul_add(+k: Nat, +sp: Nat, +r: Nat, bound: {Nat.is_le(r, sp) == True{} : Bool}) -> {Nat.div(Nat.add(Nat.mul(k, 1n+sp), r), 1n+sp) == k : Nat}:
  match k:
    case 0n:
      div_mul_zero(sp, r, bound)
    case 1n+(+kp):
      div_mul_succ(kp, sp, r, div_mul_add(kp, sp, r, bound))

def div_gt_contra(+a: Nat, +b: Nat, +sp: Nat, ordered: {Nat.is_le(a, b) == True{} : Bool}, gt: {Nat.is_lt(Nat.div(b, 1n+sp), Nat.div(a, 1n+sp)) == True{} : Bool}) -> Empty:
  b_le = n_le_quot_bound(b, sp, Nat.div(b, 1n+sp), divmod_eq(b, sp))
  b_lt = le_lt_trans(b, Nat.add(Nat.mul(Nat.div(b, 1n+sp), 1n+sp), sp), Nat.mul(1n+Nat.div(b, 1n+sp), 1n+sp), b_le, quot_bound_lt(b, sp, Nat.div(b, 1n+sp)))
  prod_le = le_mul_mono(1n+Nat.div(b, 1n+sp), Nat.div(a, 1n+sp), 1n+sp, lt_as_le_succ(Nat.div(b, 1n+sp), Nat.div(a, 1n+sp), gt))
  a_ge = le_right_eq(Nat.mul(Nat.div(a, 1n+sp), 1n+sp), Nat.add(Nat.mul(Nat.div(a, 1n+sp), 1n+sp), Nat.mod(a, 1n+sp)), a, divmod_eq(a, sp), le_add_right(Nat.mul(Nat.div(a, 1n+sp), 1n+sp), Nat.mod(a, 1n+sp)))
  b_lt_a = lt_le_trans(b, Nat.mul(Nat.div(a, 1n+sp), 1n+sp), a, lt_le_trans(b, 1n+Nat.add(sp, Nat.mul(Nat.div(b, 1n+sp), 1n+sp)), Nat.mul(Nat.div(a, 1n+sp), 1n+sp), b_lt, prod_le), a_ge)
  not_le_of_lt(a, b, b_lt_a, ordered)

def div_mono_go(+a: Nat, +b: Nat, +sp: Nat, +cmp: Cmp, ordered: {Nat.is_le(a, b) == True{} : Bool}, same: {cmp == Nat.cmp(Nat.div(a, 1n+sp), Nat.div(b, 1n+sp)) : Cmp}) -> {Nat.is_le(Nat.div(a, 1n+sp), Nat.div(b, 1n+sp)) == True{} : Bool}:
  match cmp:
    case EQ{}:
      %Equal.sym(Nat, Nat.div(a, 1n+sp), Nat.div(b, 1n+sp), nat_eq_true(Nat.div(a, 1n+sp), Nat.div(b, 1n+sp), cmp_eq_true(Nat.div(a, 1n+sp), Nat.div(b, 1n+sp), same))) : {Nat.is_le(_, Nat.div(b, 1n+sp)) == True{} : Bool}
      le_refl(Nat.div(b, 1n+sp))
    case LT{}:
      lt_to_le(Nat.div(a, 1n+sp), Nat.div(b, 1n+sp), cmp_lt_true(Nat.div(a, 1n+sp), Nat.div(b, 1n+sp), same))
    case GT{}:
      Empty.absurd({Nat.is_le(Nat.div(a, 1n+sp), Nat.div(b, 1n+sp)) == True{} : Bool}, div_gt_contra(a, b, sp, ordered, cmp_gt_true(Nat.div(a, 1n+sp), Nat.div(b, 1n+sp), same)))

def div_mono(+a: Nat, +b: Nat, +sp: Nat, ordered: {Nat.is_le(a, b) == True{} : Bool}) -> {Nat.is_le(Nat.div(a, 1n+sp), Nat.div(b, 1n+sp)) == True{} : Bool}:
  div_mono_go(a, b, sp, Nat.cmp(Nat.div(a, 1n+sp), Nat.div(b, 1n+sp)), ordered, {==})

def len_le_size(+lp: Nat, +pp: Nat, +sp: Nat, size_eq: {1n+sp == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}) -> {Nat.is_le(1n+lp, Nat.mul(1n+sp, 1n+pp)) == True{} : Bool}:
  %Equal.sym(Nat, 1n+sp, Nat.div(Nat.add(1n+lp, pp), 1n+pp), size_eq) : {Nat.is_le(1n+lp, Nat.mul(_, 1n+pp)) == True{} : Bool}
  len_le_size_mul(lp, pp)

def len_le_parts(+lp: Nat, +pp: Nat, +sp: Nat, size_eq: {1n+sp == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}) -> {Nat.is_le(1n+lp, Nat.mul(1n+pp, 1n+sp)) == True{} : Bool}:
  %Equal.sym(Nat, Nat.mul(1n+pp, 1n+sp), Nat.mul(1n+sp, 1n+pp), mul_comm(1n+pp, 1n+sp)) : {Nat.is_le(1n+lp, _) == True{} : Bool}
  len_le_size(lp, pp, sp, size_eq)

def count_num_le(+lp: Nat, +pp: Nat, +sp: Nat, size_eq: {1n+sp == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}) -> {Nat.is_le(Nat.add(1n+lp, sp), Nat.add(Nat.mul(1n+pp, 1n+sp), sp)) == True{} : Bool}:
  le_add_mono_r(1n+lp, Nat.mul(1n+pp, 1n+sp), sp, len_le_parts(lp, pp, sp, size_eq))

def count_num_le_shift(+lp: Nat, +pp: Nat, +sp: Nat, size_eq: {1n+sp == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}) -> {Nat.is_le(Nat.add(lp, 1n+sp), Nat.add(Nat.mul(1n+pp, 1n+sp), sp)) == True{} : Bool}:
  %Equal.sym(Nat, Nat.add(lp, 1n+sp), 1n+Nat.add(lp, sp), add_succ_r(lp, sp)) : {Nat.is_le(_, Nat.add(Nat.mul(1n+pp, 1n+sp), sp)) == True{} : Bool}
  count_num_le(lp, pp, sp, size_eq)

def count_le_parts(+lp: Nat, +pp: Nat, +sp: Nat, size_eq: {1n+sp == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}) -> {Nat.is_le(Nat.div(Nat.add(lp, 1n+sp), 1n+sp), 1n+pp) == True{} : Bool}:
  mono = div_mono(Nat.add(lp, 1n+sp), Nat.add(Nat.mul(1n+pp, 1n+sp), sp), sp, count_num_le_shift(lp, pp, sp, size_eq))
  %div_mul_add(1n+pp, sp, sp, le_refl(sp)) : {Nat.is_le(Nat.div(Nat.add(lp, 1n+sp), 1n+sp), _) == True{} : Bool}
  mono

def split_ge_size(+lp: Nat, +pp: Nat, +sp: Nat, size_eq: {1n+sp == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}) -> {Nat.is_le(1n, Nat.div(Nat.add(lp, 1n+sp), 1n+sp)) == True{} : Bool}:
  %Equal.sym(Nat, 1n+sp, Nat.div(Nat.add(1n+lp, pp), 1n+pp), size_eq) : {Nat.is_le(1n, Nat.div(Nat.add(lp, _), _)) == True{} : Bool}
  count_ge1(lp, pp)

def split_ok_bounds(+lp: Nat, +pp: Nat, +sp: Nat, +size_eq: {1n+sp == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}) -> {K.andb(Nat.is_le(1n, Nat.div(Nat.add(lp, 1n+sp), 1n+sp)), Nat.is_le(Nat.div(Nat.add(lp, 1n+sp), 1n+sp), 1n+pp)) == True{} : Bool}:
  andb_true_pair(Nat.is_le(1n, Nat.div(Nat.add(lp, 1n+sp), 1n+sp)), Nat.is_le(Nat.div(Nat.add(lp, 1n+sp), 1n+sp), 1n+pp), split_ge_size(lp, pp, sp, size_eq), count_le_parts(lp, pp, sp, size_eq))

def split_ok_pos(+lp: Nat, +pp: Nat, +sp: Nat, +size_eq: {1n+sp == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}) -> {K.split_count_ok(1n+lp, 1n+pp) == True{} : Bool}:
  %Equal.sym(Nat, Nat.div.go(Nat.divmod.go(Nat.sub(Nat.add(lp, 1n+pp), 0n), pp, 0n, 0n)), Nat.div(Nat.add(1n+lp, pp), 1n+pp), split_size_norm(lp, pp)) : {Bool.pick(Bool, Nat.is_le(1n, K.split_chunk_count_go(1n+lp, _, False{}, Nat.is_eq(_, 0n))), Nat.is_le(K.split_chunk_count_go(1n+lp, _, False{}, Nat.is_eq(_, 0n)), 1n+pp), False{}) == True{} : Bool}
  %size_eq : {Bool.pick(Bool, Nat.is_le(1n, K.split_chunk_count_go(1n+lp, _, False{}, Nat.is_eq(_, 0n))), Nat.is_le(K.split_chunk_count_go(1n+lp, _, False{}, Nat.is_eq(_, 0n)), 1n+pp), False{}) == True{} : Bool}
  %Equal.sym(Nat, Nat.sub(Nat.add(lp, 1n+sp), 0n), Nat.add(lp, 1n+sp), sub_zero_r(Nat.add(lp, 1n+sp))) : {Bool.pick(Bool, Nat.is_le(1n, Nat.div.go(Nat.divmod.go(_, sp, 0n, 0n))), Nat.is_le(Nat.div.go(Nat.divmod.go(_, sp, 0n, 0n)), 1n+pp), False{}) == True{} : Bool}
  split_ok_bounds(lp, pp, sp, size_eq)

def split_bounds_size(+lp: Nat, +pp: Nat, +size: Nat, eq: {size == Nat.div(Nat.add(1n+lp, pp), 1n+pp) : Nat}, pos: {Nat.is_le(1n, size) == True{} : Bool}) -> {K.split_count_ok(1n+lp, 1n+pp) == True{} : Bool}:
  match size:
    case 0n:
      Empty.absurd({K.split_count_ok(1n+lp, 1n+pp) == True{} : Bool}, false_ne_true(pos))
    case 1n+(+sp):
      split_ok_pos(lp, pp, sp, eq)

def split_bounds_nonempty(+lp: Nat, +parts: Nat, one: {Nat.is_le(1n, parts) == True{} : Bool}) -> {K.split_count_ok(1n+lp, parts) == True{} : Bool}:
  match parts:
    case 0n:
      Empty.absurd({K.split_count_ok(1n+lp, 0n) == True{} : Bool}, false_ne_true(one))
    case 1n+(+pp):
      split_bounds_size(lp, pp, Nat.div(Nat.add(1n+lp, pp), 1n+pp), {==}, size_pos(lp, pp))

def split_bounds(+len: Nat, +parts: Nat, one: {Nat.is_le(1n, parts) == True{} : Bool}) -> {K.split_count_ok(len, parts) == True{} : Bool}:
  match len:
    case 0n:
      split_ok_empty(parts)
    case 1n+(+lp):
      split_bounds_nonempty(lp, parts, one)

def Laws.split_chunk_bounds(len, parts, one):
  split_bounds(len, parts, one)

def order_swap(+n: Nat) -> Nat:
  match n:
    case 0n:
      0n
    case 1n+(+p):
      match p:
        case 0n:
          2n
        case 1n+_:
          1n

def nat_eq_sym(+a: Nat, +b: Nat) -> {Nat.is_eq(a, b) == Nat.is_eq(b, a) : Bool}:
  match a b:
    case 0n 0n:
      {==}
    case 0n 1n+_:
      {==}
    case 1n+_ 0n:
      {==}
    case 1n+(+ap) 1n+(+bp):
      nat_eq_sym(ap, bp)

def nat_lt_flip(+a: Nat, +b: Nat, ne: {Nat.is_eq(a, b) == False{} : Bool}, nlt: {Nat.is_lt(a, b) == False{} : Bool}) -> {Nat.is_lt(b, a) == True{} : Bool}:
  match a b:
    case 0n 0n:
      Empty.absurd({Nat.is_lt(0n, 0n) == True{} : Bool}, true_ne_false(ne))
    case 0n 1n+_:
      Empty.absurd({Nat.is_lt(b, 0n) == True{} : Bool}, true_ne_false(nlt))
    case 1n+_ 0n:
      {==}
    case 1n+(+ap) 1n+(+bp):
      nat_lt_flip(ap, bp, ne, nlt)

def eq_false_swap(+ac: Nat, +bc: Nat, ne: {Nat.is_eq(ac, bc) == False{} : Bool}) -> {Nat.is_eq(bc, ac) == False{} : Bool}:
  %Equal.sym(Bool, Nat.is_eq(bc, ac), Nat.is_eq(ac, bc), nat_eq_sym(bc, ac)) : {_ == False{} : Bool}
  ne

def lt_false_of_lt(+ac: Nat, +bc: Nat, lt: {Nat.is_lt(ac, bc) == True{} : Bool}) -> {Nat.is_lt(bc, ac) == False{} : Bool}:
  match ac bc:
    case 0n 0n:
      Empty.absurd({Nat.is_lt(0n, 0n) == False{} : Bool}, false_ne_true(lt))
    case 0n 1n+_:
      {==}
    case 1n+_ 0n:
      Empty.absurd({Nat.is_lt(0n, ac) == False{} : Bool}, false_ne_true(lt))
    case 1n+(+ap) 1n+(+bp):
      lt_false_of_lt(ap, bp, lt)

def choice_swap_lt(+ac: Nat, +bc: Nat, +rec: Nat, ne: {Nat.is_eq(ac, bc) == False{} : Bool}, lt: {Nat.is_lt(ac, bc) == True{} : Bool}) -> {K.compare_choice(Nat.is_eq(bc, ac), Nat.is_lt(bc, ac), rec) == 1n : Nat}:
  %Equal.sym(Bool, Nat.is_eq(bc, ac), False{}, eq_false_swap(ac, bc, ne)) : {K.compare_choice(_, Nat.is_lt(bc, ac), rec) == 1n : Nat}
  %Equal.sym(Bool, Nat.is_lt(bc, ac), False{}, lt_false_of_lt(ac, bc, lt)) : {K.compare_choice(False{}, _, rec) == 1n : Nat}
  {==}

def choice_swap_gt(+ac: Nat, +bc: Nat, +rec: Nat, +ne: {Nat.is_eq(ac, bc) == False{} : Bool}, nlt: {Nat.is_lt(ac, bc) == False{} : Bool}) -> {K.compare_choice(Nat.is_eq(bc, ac), Nat.is_lt(bc, ac), rec) == 2n : Nat}:
  %Equal.sym(Bool, Nat.is_eq(bc, ac), False{}, eq_false_swap(ac, bc, ne)) : {K.compare_choice(_, Nat.is_lt(bc, ac), rec) == 2n : Nat}
  %Equal.sym(Bool, Nat.is_lt(bc, ac), True{}, nat_lt_flip(ac, bc, ne, nlt)) : {K.compare_choice(False{}, _, rec) == 2n : Nat}
  {==}

def choice_swap_go(+ac: Nat, +bc: Nat, +rec: Nat, eq: Bool, lt: Bool, eqe: {eq == Nat.is_eq(ac, bc) : Bool}, lte: {lt == Nat.is_lt(ac, bc) : Bool}, ih: {rec == order_swap(rec) : Nat}) -> {K.compare_choice(Nat.is_eq(bc, ac), Nat.is_lt(bc, ac), rec) == order_swap(K.compare_choice(eq, lt, rec)) : Nat}:
  match eq:
    case True{}:
      %nat_eq_sym(ac, bc) : {K.compare_choice(_, Nat.is_lt(bc, ac), rec) == order_swap(K.compare_choice(True{}, lt, rec)) : Nat}
      %eqe : {K.compare_choice(_, Nat.is_lt(bc, ac), rec) == order_swap(rec) : Nat}
      ih
    case False{}:
      match lt:
        case True{}:
          choice_swap_lt(ac, bc, rec, Equal.sym(Bool, eq, Nat.is_eq(ac, bc), eqe), Equal.sym(Bool, lt, Nat.is_lt(ac, bc), lte))
        case False{}:
          choice_swap_gt(ac, bc, rec, Equal.sym(Bool, eq, Nat.is_eq(ac, bc), eqe), Equal.sym(Bool, lt, Nat.is_lt(ac, bc), lte))

def compare_choice_swap(+ac: Nat, +bc: Nat, +rec: Nat, ih: {rec == order_swap(rec) : Nat}) -> {K.compare_choice(Nat.is_eq(bc, ac), Nat.is_lt(bc, ac), rec) == order_swap(K.compare_choice(Nat.is_eq(ac, bc), Nat.is_lt(ac, bc), rec)) : Nat}:
  choice_swap_go(ac, bc, rec, Nat.is_eq(ac, bc), Nat.is_lt(ac, bc), {==}, {==}, ih)

def choice_eq_swap(+ac: Nat, +bc: Nat, +rec: Nat, +swapped: Nat, +eq: {Nat.is_eq(ac, bc) == True{} : Bool}, ih: {swapped == order_swap(rec) : Nat}) -> {K.compare_choice(Nat.is_eq(bc, ac), Nat.is_lt(bc, ac), swapped) == order_swap(K.compare_choice(Nat.is_eq(ac, bc), Nat.is_lt(ac, bc), rec)) : Nat}:
  %Equal.sym(Bool, Nat.is_eq(ac, bc), True{}, eq) : {K.compare_choice(Nat.is_eq(bc, ac), Nat.is_lt(bc, ac), swapped) == order_swap(K.compare_choice(_, Nat.is_lt(ac, bc), rec)) : Nat}
  %nat_eq_sym(ac, bc) : {K.compare_choice(_, Nat.is_lt(bc, ac), swapped) == order_swap(rec) : Nat}
  %Equal.sym(Bool, Nat.is_eq(ac, bc), True{}, eq) : {K.compare_choice(_, Nat.is_lt(bc, ac), swapped) == order_swap(rec) : Nat}
  ih

def choice_swap_ih(+ac: Nat, +bc: Nat, +rec: Nat, +swapped: Nat, eq: Bool, lt: Bool, eqe: {eq == Nat.is_eq(ac, bc) : Bool}, lte: {lt == Nat.is_lt(ac, bc) : Bool}, ih: {swapped == order_swap(rec) : Nat}) -> {K.compare_choice(Nat.is_eq(bc, ac), Nat.is_lt(bc, ac), swapped) == order_swap(K.compare_choice(eq, lt, rec)) : Nat}:
  match eq:
    case True{}:
      %nat_eq_sym(ac, bc) : {K.compare_choice(_, Nat.is_lt(bc, ac), swapped) == order_swap(rec) : Nat}
      %eqe : {K.compare_choice(_, Nat.is_lt(bc, ac), swapped) == order_swap(rec) : Nat}
      ih
    case False{}:
      match lt:
        case True{}:
          choice_swap_lt(ac, bc, swapped, Equal.sym(Bool, eq, Nat.is_eq(ac, bc), eqe), Equal.sym(Bool, lt, Nat.is_lt(ac, bc), lte))
        case False{}:
          choice_swap_gt(ac, bc, swapped, Equal.sym(Bool, eq, Nat.is_eq(ac, bc), eqe), Equal.sym(Bool, lt, Nat.is_lt(ac, bc), lte))

def compare_skip_b_go(+a: List<&2, Nat>, +a_skip: Bool, +h: Nat, +t: List<&2, Nat>) -> {K.compare_units(a, a_skip, h <> t, True{}) == K.compare_units(a, a_skip, t, False{}) : Nat}:
  match a:
    case Nil{}:
      {==}
    case Con{+ah, +at}:
      match a_skip:
        case True{}:
          compare_skip_b_go(at, False{}, h, t)
        case False{}:
          {==}

def compare_nil_skip(+b: List<&2, Nat>, +b_skip: Bool, +skip: Bool) -> {K.compare_units(Nil{}, skip, b, b_skip) == K.compare_units(Nil{}, False{}, b, b_skip) : Nat}:
  match b:
    case Nil{}:
      match b_skip:
        case True{}:
          {==}
        case False{}:
          {==}
    case Con{_, +t}:
      match b_skip:
        case True{}:
          compare_nil_skip(t, False{}, skip)
        case False{}:
          {==}

def compare_to_nil_skip(+b: List<&2, Nat>, +b_skip: Bool, +skip: Bool) -> {K.compare_units(b, b_skip, Nil{}, skip) == K.compare_units(b, b_skip, Nil{}, False{}) : Nat}:
  match b:
    case Nil{}:
      match b_skip:
        case True{}:
          {==}
        case False{}:
          {==}
    case Con{+bh, +bt}:
      match b_skip:
        case True{}:
          compare_to_nil_skip(bt, False{}, skip)
        case False{}:
          {==}

def compare_swap_nil(+b: List<&2, Nat>, +b_skip: Bool) -> {K.compare_units(b, b_skip, Nil{}, False{}) == order_swap(K.compare_units(Nil{}, False{}, b, b_skip)) : Nat}:
  match b:
    case Nil{}:
      match b_skip:
        case True{}:
          {==}
        case False{}:
          {==}
    case Con{+bh, +bt}:
      match b_skip:
        case True{}:
          compare_swap_nil(bt, False{})
        case False{}:
          {==}

def compare_swap(+a: List<&2, Nat>, +a_skip: Bool, +b: List<&2, Nat>, +b_skip: Bool) -> {K.compare_units(b, b_skip, a, a_skip) == order_swap(K.compare_units(a, a_skip, b, b_skip)) : Nat}:
  match a:
    case Nil{}:
      match a_skip:
        case True{}:
          %Equal.sym(Nat, K.compare_units(b, b_skip, Nil{}, True{}), K.compare_units(b, b_skip, Nil{}, False{}), compare_to_nil_skip(b, b_skip, True{})) : {_ == order_swap(K.compare_units(Nil{}, True{}, b, b_skip)) : Nat}
          %Equal.sym(Nat, K.compare_units(Nil{}, True{}, b, b_skip), K.compare_units(Nil{}, False{}, b, b_skip), compare_nil_skip(b, b_skip, True{})) : {K.compare_units(b, b_skip, Nil{}, False{}) == order_swap(_) : Nat}
          compare_swap_nil(b, b_skip)
        case False{}:
          compare_swap_nil(b, b_skip)
    case Con{+ah, +at}:
      match a_skip:
        case True{}:
          %Equal.sym(Nat, K.compare_units(b, b_skip, ah <> at, True{}), K.compare_units(b, b_skip, at, False{}), compare_skip_b_go(b, b_skip, ah, at)) : {_ == order_swap(K.compare_units(at, False{}, b, b_skip)) : Nat}
          compare_swap(at, False{}, b, b_skip)
        case False{}:
          match b:
            case Nil{}:
              match b_skip:
                case True{}:
                  {==}
                case False{}:
                  {==}
            case Con{+bh, +bt}:
              match b_skip:
                case True{}:
                  compare_swap(ah <> at, False{}, bt, False{})
                case False{}:
                  +ac = K.decode_units(ah, at)
                  +bc = K.decode_units(bh, bt)
                  +rec = K.compare_units(at, K.pair_at(ah <> at), bt, K.pair_at(bh <> bt))
                  +swapped = K.compare_units(bt, K.pair_at(bh <> bt), at, K.pair_at(ah <> at))
                  ih = compare_swap(at, K.pair_at(ah <> at), bt, K.pair_at(bh <> bt))
                  choice_swap_ih(ac, bc, rec, swapped, Nat.is_eq(ac, bc), Nat.is_lt(ac, bc), {==}, {==}, ih)

def compare_swap_lists(+a: List<&2, Nat>, +b: List<&2, Nat>) -> {K.codepoint_compare(b, a) == order_swap(K.codepoint_compare(a, b)) : Nat}:
  compare_swap(a, False{}, b, False{})

def delta_swap(+order: Nat, +a: List<&2, Nat>, +b: List<&2, Nat>) -> {K.difference(order_swap(order), b, a) == K.negate_delta(K.difference(order, a, b)) : K.Difference}:
  match order:
    case 0n:
      {==}
    case 1n+p:
      match p:
        case 0n:
          {==}
        case 1n+_:
          {==}

def Laws.compare_delta_antisym(a, b):
  %Equal.sym(Nat, K.codepoint_compare(b, a), order_swap(K.codepoint_compare(a, b)), compare_swap_lists(a, b)) : {K.difference(_, b, a) == K.negate_delta(K.compare_delta(a, b)) : K.Difference}
  delta_swap(K.codepoint_compare(a, b), a, b)

def nat_eq_from_true(+n: Nat, +want: Nat, e: {Nat.is_eq(n, want) == True{} : Bool}) -> {n == want : Nat}:
  nat_eq_true(n, want, e)

def antisym_zero(+a: List<&2, Nat>, +b: List<&2, Nat>, z: {Nat.is_eq(K.codepoint_compare(a, b), 0n) == True{} : Bool}) -> {Nat.is_eq(K.codepoint_compare(b, a), 0n) == True{} : Bool}:
  %Equal.sym(Nat, K.codepoint_compare(b, a), order_swap(K.codepoint_compare(a, b)), compare_swap_lists(a, b)) : {Nat.is_eq(_, 0n) == True{} : Bool}
  %Equal.sym(Nat, K.codepoint_compare(a, b), 0n, nat_eq_from_true(K.codepoint_compare(a, b), 0n, z)) : {Nat.is_eq(order_swap(_), 0n) == True{} : Bool}
  {==}

def antisym_lt(+a: List<&2, Nat>, +b: List<&2, Nat>, lt: {K.compare_lt(a, b) == True{} : Bool}) -> {K.compare_gt(b, a) == True{} : Bool}:
  %Equal.sym(Nat, K.codepoint_compare(b, a), order_swap(K.codepoint_compare(a, b)), compare_swap_lists(a, b)) : {Nat.is_eq(_, 1n) == True{} : Bool}
  %Equal.sym(Nat, K.codepoint_compare(a, b), 2n, nat_eq_from_true(K.codepoint_compare(a, b), 2n, lt)) : {Nat.is_eq(order_swap(_), 1n) == True{} : Bool}
  {==}

def antisym_gt(+a: List<&2, Nat>, +b: List<&2, Nat>, gt: {K.compare_gt(a, b) == True{} : Bool}) -> {K.compare_lt(b, a) == True{} : Bool}:
  %Equal.sym(Nat, K.codepoint_compare(b, a), order_swap(K.codepoint_compare(a, b)), compare_swap_lists(a, b)) : {Nat.is_eq(_, 2n) == True{} : Bool}
  %Equal.sym(Nat, K.codepoint_compare(a, b), 1n, nat_eq_from_true(K.codepoint_compare(a, b), 1n, gt)) : {Nat.is_eq(order_swap(_), 2n) == True{} : Bool}
  {==}

def decode_list(+units: List<&2, Nat>, skip: Bool) -> List<&2, Nat>:
  match units:
    case Nil{}:
      Nil{}
    case Con{+h, +t}:
      match skip:
        case True{}:
          decode_list(t, False{})
        case False{}:
          K.decode_units(h, t) <> decode_list(t, K.pair_at(h <> t))

def scalar_cmp(+xs: List<&2, Nat>, +ys: List<&2, Nat>) -> Nat:
  match xs:
    case Nil{}:
      match ys:
        case Nil{}:
          0n
        case Con{_, _}:
          2n
    case Con{+xh, +xt}:
      match ys:
        case Nil{}:
          1n
        case Con{+yh, +yt}:
          K.compare_choice(Nat.is_eq(xh, yh), Nat.is_lt(xh, yh), scalar_cmp(xt, yt))

def decode_skip_b(+b: List<&2, Nat>, +h: Nat, +t: List<&2, Nat>) -> {decode_list(h <> t, True{}) == decode_list(t, False{}) : List<&2, Nat>}:
  {==}

def compare_matches_nil_b(+b: List<&2, Nat>, +b_skip: Bool) -> {K.compare_units(Nil{}, False{}, b, b_skip) == scalar_cmp(Nil{}, decode_list(b, b_skip)) : Nat}:
  match b:
    case Nil{}:
      match b_skip:
        case True{}:
          {==}
        case False{}:
          {==}
    case Con{+bh, +bt}:
      match b_skip:
        case True{}:
          compare_matches_nil_b(bt, False{})
        case False{}:
          {==}

def decode_nil_skip(skip: Bool) -> {decode_list(Nil{}, skip) == Nil{} : List<&2, Nat>}:
  match skip:
    case True{}:
      {==}
    case False{}:
      {==}

def compare_nil_a(+b: List<&2, Nat>, +b_skip: Bool, skip: Bool) -> {K.compare_units(Nil{}, skip, b, b_skip) == K.compare_units(Nil{}, False{}, b, b_skip) : Nat}:
  match b:
    case Nil{}:
      match b_skip:
        case True{}:
          {==}
        case False{}:
          {==}
    case Con{_, +bt}:
      match b_skip:
        case True{}:
          compare_nil_a(bt, False{}, skip)
        case False{}:
          {==}

def compare_matches_nil(+a_skip: Bool, +b: List<&2, Nat>, +b_skip: Bool) -> {K.compare_units(Nil{}, a_skip, b, b_skip) == scalar_cmp(decode_list(Nil{}, a_skip), decode_list(b, b_skip)) : Nat}:
  match a_skip:
    case True{}:
      %Equal.sym(Nat, K.compare_units(Nil{}, True{}, b, b_skip), K.compare_units(Nil{}, False{}, b, b_skip), compare_nil_a(b, b_skip, True{})) : {_ == scalar_cmp(decode_list(Nil{}, True{}), decode_list(b, b_skip)) : Nat}
      %Equal.sym(List<&2, Nat>, decode_list(Nil{}, True{}), Nil{}, decode_nil_skip(True{})) : {K.compare_units(Nil{}, False{}, b, b_skip) == scalar_cmp(_, decode_list(b, b_skip)) : Nat}
      compare_matches_nil_b(b, b_skip)
    case False{}:
      compare_matches_nil_b(b, b_skip)

def choice_cong(eq: Bool, lt: Bool, +rec: Nat, +rec2: Nat, e: {rec == rec2 : Nat}) -> {K.compare_choice(eq, lt, rec) == K.compare_choice(eq, lt, rec2) : Nat}:
  %e : {K.compare_choice(eq, lt, rec) == K.compare_choice(eq, lt, _) : Nat}
  {==}

def compare_matches(+a: List<&2, Nat>, +a_skip: Bool, +b: List<&2, Nat>, +b_skip: Bool) -> {K.compare_units(a, a_skip, b, b_skip) == scalar_cmp(decode_list(a, a_skip), decode_list(b, b_skip)) : Nat}:
  match a:
    case Nil{}:
      compare_matches_nil(a_skip, b, b_skip)
    case Con{+ah, +at}:
      match a_skip:
        case True{}:
          compare_matches(at, False{}, b, b_skip)
        case False{}:
          match b:
            case Nil{}:
              match b_skip:
                case True{}:
                  {==}
                case False{}:
                  {==}
            case Con{+bh, +bt}:
              match b_skip:
                case True{}:
                  compare_matches(ah <> at, False{}, bt, False{})
                case False{}:
                  choice_cong(
                    Nat.is_eq(K.decode_units(ah, at), K.decode_units(bh, bt)),
                    Nat.is_lt(K.decode_units(ah, at), K.decode_units(bh, bt)),
                    K.compare_units(at, K.pair_at(ah <> at), bt, K.pair_at(bh <> bt)),
                    scalar_cmp(decode_list(at, K.pair_at(ah <> at)), decode_list(bt, K.pair_at(bh <> bt))),
                    compare_matches(at, K.pair_at(ah <> at), bt, K.pair_at(bh <> bt))
                  )

def compare_matches_lists(+a: List<&2, Nat>, +b: List<&2, Nat>) -> {K.codepoint_compare(a, b) == scalar_cmp(decode_list(a, False{}), decode_list(b, False{})) : Nat}:
  compare_matches(a, False{}, b, False{})

def scalar_zero_ne(+xt: List<&2, Nat>, +yt: List<&2, Nat>, lt: Bool, z: {Nat.is_eq(K.compare_choice(False{}, lt, scalar_cmp(xt, yt)), 0n) == True{} : Bool}) -> Empty:
  match lt:
    case True{}:
      false_ne_true(z)
    case False{}:
      false_ne_true(z)

def scalar_cmp_heads(+xh: Nat, +yh: Nat, +xt: List<&2, Nat>, +yt: List<&2, Nat>) -> {scalar_cmp(xh <> xt, yh <> yt) == K.compare_choice(Nat.is_eq(xh, yh), Nat.is_lt(xh, yh), scalar_cmp(xt, yt)) : Nat}:
  {==}

def heads_equal_rec(+xh: Nat, +yh: Nat, +xt: List<&2, Nat>, +yt: List<&2, Nat>, eq: {Nat.is_eq(xh, yh) == True{} : Bool}) -> {scalar_cmp(xh <> xt, yh <> yt) == scalar_cmp(xt, yt) : Nat}:
  %Equal.sym(Bool, Nat.is_eq(xh, yh), True{}, eq) : {K.compare_choice(_, Nat.is_lt(xh, yh), scalar_cmp(xt, yt)) == scalar_cmp(xt, yt) : Nat}
  {==}

def zero_of_equal_heads(+xh: Nat, +yh: Nat, +xt: List<&2, Nat>, +yt: List<&2, Nat>, eq: {Nat.is_eq(xh, yh) == True{} : Bool}, z: {Nat.is_eq(scalar_cmp(xh <> xt, yh <> yt), 0n) == True{} : Bool}) -> {Nat.is_eq(scalar_cmp(xt, yt), 0n) == True{} : Bool}:
  %heads_equal_rec(xh, yh, xt, yt, eq) : {Nat.is_eq(_, 0n) == True{} : Bool}
  z

def heads_unequal_choice(+xh: Nat, +yh: Nat, +xt: List<&2, Nat>, +yt: List<&2, Nat>, ne: {Nat.is_eq(xh, yh) == False{} : Bool}) -> {scalar_cmp(xh <> xt, yh <> yt) == K.compare_choice(False{}, Nat.is_lt(xh, yh), scalar_cmp(xt, yt)) : Nat}:
  %Equal.sym(Bool, Nat.is_eq(xh, yh), False{}, ne) : {K.compare_choice(_, Nat.is_lt(xh, yh), scalar_cmp(xt, yt)) == K.compare_choice(False{}, Nat.is_lt(xh, yh), scalar_cmp(xt, yt)) : Nat}
  {==}

def zero_of_unequal_heads(+xh: Nat, +yh: Nat, +xt: List<&2, Nat>, +yt: List<&2, Nat>, ne: {Nat.is_eq(xh, yh) == False{} : Bool}, z: {Nat.is_eq(scalar_cmp(xh <> xt, yh <> yt), 0n) == True{} : Bool}) -> {Nat.is_eq(K.compare_choice(False{}, Nat.is_lt(xh, yh), scalar_cmp(xt, yt)), 0n) == True{} : Bool}:
  %heads_unequal_choice(xh, yh, xt, yt, ne) : {Nat.is_eq(_, 0n) == True{} : Bool}
  z

def heads_eq(+xs: List<&2, Nat>, +ys: List<&2, Nat>) -> Bool:
  match xs:
    case Nil{}:
      True{}
    case Con{+xh, _}:
      match ys:
        case Nil{}:
          True{}
        case Con{+yh, _}:
          Nat.is_eq(xh, yh)

def scalar_zero_walk(+xs: List<&2, Nat>, +ys: List<&2, Nat>, +eq: Bool, +eqe: {eq == heads_eq(xs, ys) : Bool}, z: {Nat.is_eq(scalar_cmp(xs, ys), 0n) == True{} : Bool}) -> {K.list_eq(xs, ys) == True{} : Bool}:
  match xs:
    case Nil{}:
      match ys:
        case Nil{}:
          {==}
        case Con{_, _}:
          Empty.absurd({K.list_eq(Nil{}, ys) == True{} : Bool}, false_ne_true(z))
    case Con{+xh, +xt}:
      match ys:
        case Nil{}:
          Empty.absurd({K.list_eq(xs, Nil{}) == True{} : Bool}, false_ne_true(z))
        case Con{+yh, +yt}:
          match eq:
            case True{}:
              %nat_eq_true(xh, yh, Equal.sym(Bool, True{}, Nat.is_eq(xh, yh), eqe)) : {K.andb(Nat.is_eq(xh, _), K.list_eq(xt, yt)) == True{} : Bool}
              %Equal.sym(Bool, Nat.is_eq(xh, xh), True{}, nat_eq_self(xh)) : {K.andb(_, K.list_eq(xt, yt)) == True{} : Bool}
              scalar_zero_walk(xt, yt, heads_eq(xt, yt), {==}, zero_of_equal_heads(xh, yh, xt, yt, Equal.sym(Bool, True{}, Nat.is_eq(xh, yh), eqe), z))
            case False{}:
              Empty.absurd({K.list_eq(xh <> xt, yh <> yt) == True{} : Bool}, scalar_zero_ne(xt, yt, Nat.is_lt(xh, yh), zero_of_unequal_heads(xh, yh, xt, yt, Equal.sym(Bool, False{}, Nat.is_eq(xh, yh), eqe), z)))

def scalar_zero_eq(+xs: List<&2, Nat>, +ys: List<&2, Nat>, z: {Nat.is_eq(scalar_cmp(xs, ys), 0n) == True{} : Bool}) -> {K.list_eq(xs, ys) == True{} : Bool}:
  scalar_zero_walk(xs, ys, heads_eq(xs, ys), {==}, z)

def lt_trans(+a: Nat, +b: Nat, +c: Nat, ab: {Nat.is_lt(a, b) == True{} : Bool}, bc: {Nat.is_lt(b, c) == True{} : Bool}) -> {Nat.is_lt(a, c) == True{} : Bool}:
  match a b c:
    case 0n 0n _:
      Empty.absurd({Nat.is_lt(0n, c) == True{} : Bool}, false_ne_true(ab))
    case 0n 1n+_ 0n:
      Empty.absurd({Nat.is_lt(0n, 0n) == True{} : Bool}, false_ne_true(bc))
    case 0n 1n+_ 1n+_:
      {==}
    case 1n+_ 0n _:
      Empty.absurd({Nat.is_lt(a, c) == True{} : Bool}, false_ne_true(ab))
    case 1n+_ 1n+_ 0n:
      Empty.absurd({Nat.is_lt(b, 0n) == True{} : Bool}, false_ne_true(bc))
    case 1n+p 1n+q 1n+r:
      lt_trans(p, q, r, ab, bc)

def not_lt_and_not_gt(+a: Nat, +b: Nat, nlt: {Nat.is_lt(a, b) == False{} : Bool}, ngt: {Nat.is_lt(b, a) == False{} : Bool}) -> {Nat.is_eq(a, b) == True{} : Bool}:
  match a b:
    case 0n 0n:
      {==}
    case 0n 1n+_:
      Empty.absurd({Nat.is_eq(0n, b) == True{} : Bool}, true_ne_false(nlt))
    case 1n+_ 0n:
      Empty.absurd({Nat.is_eq(a, 0n) == True{} : Bool}, true_ne_false(ngt))
    case 1n+p 1n+q:
      not_lt_and_not_gt(p, q, nlt, ngt)

def scalar_le(+xs: List<&2, Nat>, +ys: List<&2, Nat>) -> Bool:
  K.notb(Nat.is_eq(scalar_cmp(xs, ys), 1n))

def scalar_le_false(+xs: List<&2, Nat>, +ys: List<&2, Nat>, gt: {Nat.is_eq(scalar_cmp(xs, ys), 1n) == True{} : Bool}) -> {scalar_le(xs, ys) == False{} : Bool}:
  %Equal.sym(Bool, Nat.is_eq(scalar_cmp(xs, ys), 1n), True{}, gt) : {K.notb(_) == False{} : Bool}
  {==}

def lt_ne(+a: Nat, +b: Nat, lt: {Nat.is_lt(a, b) == True{} : Bool}) -> {Nat.is_eq(a, b) == False{} : Bool}:
  match a b:
    case 0n 0n:
      Empty.absurd({Nat.is_eq(0n, 0n) == False{} : Bool}, false_ne_true(lt))
    case 0n 1n+_:
      {==}
    case 1n+_ 0n:
      Empty.absurd({Nat.is_eq(a, 0n) == False{} : Bool}, false_ne_true(lt))
    case 1n+p 1n+q:
      lt_ne(p, q, lt)

def heads_lt_le(+xh: Nat, +zh: Nat, +xt: List<&2, Nat>, +zt: List<&2, Nat>, +lt: {Nat.is_lt(xh, zh) == True{} : Bool}) -> {scalar_le(xh <> xt, zh <> zt) == True{} : Bool}:
  %Equal.sym(Bool, Nat.is_eq(xh, zh), False{}, lt_ne(xh, zh, lt)) : {K.notb(Nat.is_eq(K.compare_choice(_, Nat.is_lt(xh, zh), scalar_cmp(xt, zt)), 1n)) == True{} : Bool}
  %Equal.sym(Bool, Nat.is_lt(xh, zh), True{}, lt) : {K.notb(Nat.is_eq(K.compare_choice(False{}, _, scalar_cmp(xt, zt)), 1n)) == True{} : Bool}
  {==}

def heads_gt_le_false(+xh: Nat, +yh: Nat, +xt: List<&2, Nat>, +yt: List<&2, Nat>, +gt: {Nat.is_lt(yh, xh) == True{} : Bool}) -> {scalar_le(xh <> xt, yh <> yt) == False{} : Bool}:
  %Equal.sym(Bool, Nat.is_eq(xh, yh), False{}, eq_false_swap(yh, xh, lt_ne(yh, xh, gt))) : {K.notb(Nat.is_eq(K.compare_choice(_, Nat.is_lt(xh, yh), scalar_cmp(xt, yt)), 1n)) == False{} : Bool}
  %Equal.sym(Bool, Nat.is_lt(xh, yh), False{}, lt_false_of_lt(yh, xh, gt)) : {K.notb(Nat.is_eq(K.compare_choice(False{}, _, scalar_cmp(xt, yt)), 1n)) == False{} : Bool}
  {==}

def not_true_and_false(b: Bool, t: {b == True{} : Bool}, f: {b == False{} : Bool}) -> Empty:
  match b:
    case True{}:
      true_ne_false(f)
    case False{}:
      false_ne_true(t)

def heads_gt_not_le(+xh: Nat, +yh: Nat, +xt: List<&2, Nat>, +yt: List<&2, Nat>, +gt: {Nat.is_lt(yh, xh) == True{} : Bool}, le: {scalar_le(xh <> xt, yh <> yt) == True{} : Bool}) -> Empty:
  not_true_and_false(scalar_le(xh <> xt, yh <> yt), le, heads_gt_le_false(xh, yh, xt, yt, gt))

def scalar_heads_nnn(+xh: Nat, +yh: Nat, +zh: Nat, ab: {scalar_le(xh <> Nil{}, yh <> Nil{}) == True{} : Bool}, bc: {scalar_le(yh <> Nil{}, zh <> Nil{}) == True{} : Bool}) -> {scalar_le(xh <> Nil{}, zh <> Nil{}) == True{} : Bool}:
  match xh:
    case 0n:
      match yh:
        case 0n:
          match zh:
            case 0n:
              {==}
            case 1n+_:
              heads_lt_le(0n, zh, Nil{}, Nil{}, {==})
        case 1n+_:
          match zh:
            case 0n:
              Empty.absurd({scalar_le(0n <> Nil{}, 0n <> Nil{}) == True{} : Bool}, heads_gt_not_le(yh, 0n, Nil{}, Nil{}, {==}, bc))
            case 1n+_:
              heads_lt_le(0n, zh, Nil{}, Nil{}, {==})
    case 1n+(+xp):
      match yh:
        case 0n:
          Empty.absurd({scalar_le(xh <> Nil{}, zh <> Nil{}) == True{} : Bool}, heads_gt_not_le(xh, 0n, Nil{}, Nil{}, {==}, ab))
        case 1n+(+yp):
          match zh:
            case 0n:
              Empty.absurd({scalar_le(xh <> Nil{}, 0n <> Nil{}) == True{} : Bool}, heads_gt_not_le(yh, 0n, Nil{}, Nil{}, {==}, bc))
            case 1n+(+zp):
              scalar_heads_nnn(xp, yp, zp, ab, bc)

def scalar_heads_nnc(+xh: Nat, +yh: Nat, +zh: Nat, +zt: List<&2, Nat>, ab: {scalar_le(xh <> Nil{}, yh <> Nil{}) == True{} : Bool}, bc: {scalar_le(yh <> Nil{}, zh <> zt) == True{} : Bool}) -> {scalar_le(xh <> Nil{}, zh <> zt) == True{} : Bool}:
  match xh:
    case 0n:
      match yh:
        case 0n:
          match zh:
            case 0n:
              match zt:
                case Nil{}:
                  {==}
                case Con{_, _}:
                  {==}
            case 1n+_:
              heads_lt_le(0n, zh, Nil{}, zt, {==})
        case 1n+_:
          match zh:
            case 0n:
              Empty.absurd({scalar_le(0n <> Nil{}, 0n <> zt) == True{} : Bool}, heads_gt_not_le(yh, 0n, Nil{}, zt, {==}, bc))
            case 1n+_:
              heads_lt_le(0n, zh, Nil{}, zt, {==})
    case 1n+(+xp):
      match yh:
        case 0n:
          Empty.absurd({scalar_le(xh <> Nil{}, zh <> zt) == True{} : Bool}, heads_gt_not_le(xh, 0n, Nil{}, Nil{}, {==}, ab))
        case 1n+(+yp):
          match zh:
            case 0n:
              Empty.absurd({scalar_le(xh <> Nil{}, 0n <> zt) == True{} : Bool}, heads_gt_not_le(yh, 0n, Nil{}, zt, {==}, bc))
            case 1n+(+zp):
              scalar_heads_nnc(xp, yp, zp, zt, ab, bc)

def scalar_heads_ncn(+xh: Nat, +yh: Nat, +zh: Nat, +yt: List<&2, Nat>, ab: {scalar_le(xh <> Nil{}, yh <> yt) == True{} : Bool}, bc: {scalar_le(yh <> yt, zh <> Nil{}) == True{} : Bool}) -> {scalar_le(xh <> Nil{}, zh <> Nil{}) == True{} : Bool}:
  match xh:
    case 0n:
      match yh:
        case 0n:
          match zh:
            case 0n:
              match yt:
                case Nil{}:
                  {==}
                case Con{_, _}:
                  Empty.absurd({scalar_le(0n <> Nil{}, 0n <> Nil{}) == True{} : Bool}, false_ne_true(bc))
            case 1n+_:
              heads_lt_le(0n, zh, Nil{}, Nil{}, {==})
        case 1n+_:
          match zh:
            case 0n:
              Empty.absurd({scalar_le(0n <> Nil{}, 0n <> Nil{}) == True{} : Bool}, heads_gt_not_le(yh, 0n, yt, Nil{}, {==}, bc))
            case 1n+_:
              heads_lt_le(0n, zh, Nil{}, Nil{}, {==})
    case 1n+(+xp):
      match yh:
        case 0n:
          Empty.absurd({scalar_le(xh <> Nil{}, zh <> Nil{}) == True{} : Bool}, heads_gt_not_le(xh, 0n, Nil{}, yt, {==}, ab))
        case 1n+(+yp):
          match zh:
            case 0n:
              Empty.absurd({scalar_le(xh <> Nil{}, 0n <> Nil{}) == True{} : Bool}, heads_gt_not_le(yh, 0n, yt, Nil{}, {==}, bc))
            case 1n+(+zp):
              scalar_heads_ncn(xp, yp, zp, yt, ab, bc)

def scalar_heads_ncc(+xh: Nat, +yh: Nat, +zh: Nat, +yt: List<&2, Nat>, +zt: List<&2, Nat>, ab: {scalar_le(xh <> Nil{}, yh <> yt) == True{} : Bool}, bc: {scalar_le(yh <> yt, zh <> zt) == True{} : Bool}) -> {scalar_le(xh <> Nil{}, zh <> zt) == True{} : Bool}:
  match xh:
    case 0n:
      match yh:
        case 0n:
          match zh:
            case 0n:
              match yt:
                case Nil{}:
                  match zt:
                    case Nil{}:
                      {==}
                    case Con{_, _}:
                      {==}
                case Con{_, _}:
                  match zt:
                    case Nil{}:
                      Empty.absurd({scalar_le(0n <> Nil{}, 0n <> Nil{}) == True{} : Bool}, false_ne_true(bc))
                    case Con{_, _}:
                      {==}
            case 1n+_:
              heads_lt_le(0n, zh, Nil{}, zt, {==})
        case 1n+_:
          match zh:
            case 0n:
              Empty.absurd({scalar_le(0n <> Nil{}, 0n <> zt) == True{} : Bool}, heads_gt_not_le(yh, 0n, yt, zt, {==}, bc))
            case 1n+_:
              heads_lt_le(0n, zh, Nil{}, zt, {==})
    case 1n+(+xp):
      match yh:
        case 0n:
          Empty.absurd({scalar_le(xh <> Nil{}, zh <> zt) == True{} : Bool}, heads_gt_not_le(xh, 0n, Nil{}, yt, {==}, ab))
        case 1n+(+yp):
          match zh:
            case 0n:
              Empty.absurd({scalar_le(xh <> Nil{}, 0n <> zt) == True{} : Bool}, heads_gt_not_le(yh, 0n, yt, zt, {==}, bc))
            case 1n+(+zp):
              scalar_heads_ncc(xp, yp, zp, yt, zt, ab, bc)

def scalar_heads_cnn(+xh: Nat, +yh: Nat, +zh: Nat, +xt: List<&2, Nat>, +zt: List<&2, Nat>, ab: {scalar_le(xh <> xt, yh <> Nil{}) == True{} : Bool}, bc: {scalar_le(yh <> Nil{}, zh <> zt) == True{} : Bool}) -> {scalar_le(xh <> xt, zh <> zt) == True{} : Bool}:
  match xh:
    case 0n:
      match yh:
        case 0n:
          match zh:
            case 0n:
              match xt:
                case Nil{}:
                  match zt:
                    case Nil{}:
                      {==}
                    case Con{_, _}:
                      {==}
                case Con{_, _}:
                  Empty.absurd({scalar_le(0n <> xt, 0n <> zt) == True{} : Bool}, false_ne_true(ab))
            case 1n+_:
              heads_lt_le(0n, zh, xt, zt, {==})
        case 1n+_:
          match zh:
            case 0n:
              Empty.absurd({scalar_le(0n <> xt, 0n <> zt) == True{} : Bool}, heads_gt_not_le(yh, 0n, Nil{}, zt, {==}, bc))
            case 1n+_:
              heads_lt_le(0n, zh, xt, zt, {==})
    case 1n+(+xp):
      match yh:
        case 0n:
          Empty.absurd({scalar_le(xh <> xt, zh <> zt) == True{} : Bool}, heads_gt_not_le(xh, 0n, xt, Nil{}, {==}, ab))
        case 1n+(+yp):
          match zh:
            case 0n:
              Empty.absurd({scalar_le(xh <> xt, 0n <> zt) == True{} : Bool}, heads_gt_not_le(yh, 0n, Nil{}, zt, {==}, bc))
            case 1n+(+zp):
              scalar_heads_cnn(xp, yp, zp, xt, zt, ab, bc)

def scalar_heads_ccn(+xh: Nat, +yh: Nat, +zh: Nat, +xt: List<&2, Nat>, +yt: List<&2, Nat>, ab: {scalar_le(xh <> xt, yh <> yt) == True{} : Bool}, bc: {scalar_le(yh <> yt, zh <> Nil{}) == True{} : Bool}) -> {scalar_le(xh <> xt, zh <> Nil{}) == True{} : Bool}:
  match xh:
    case 0n:
      match yh:
        case 0n:
          match zh:
            case 0n:
              match xt:
                case Nil{}:
                  match yt:
                    case Nil{}:
                      {==}
                    case Con{_, _}:
                      Empty.absurd({scalar_le(0n <> Nil{}, 0n <> Nil{}) == True{} : Bool}, false_ne_true(bc))
                case Con{_, _}:
                  match yt:
                    case Nil{}:
                      Empty.absurd({scalar_le(0n <> xt, 0n <> Nil{}) == True{} : Bool}, false_ne_true(ab))
                    case Con{_, _}:
                      Empty.absurd({scalar_le(0n <> xt, 0n <> Nil{}) == True{} : Bool}, false_ne_true(bc))
            case 1n+_:
              heads_lt_le(0n, zh, xt, Nil{}, {==})
        case 1n+_:
          match zh:
            case 0n:
              Empty.absurd({scalar_le(0n <> xt, 0n <> Nil{}) == True{} : Bool}, heads_gt_not_le(yh, 0n, yt, Nil{}, {==}, bc))
            case 1n+_:
              heads_lt_le(0n, zh, xt, Nil{}, {==})
    case 1n+(+xp):
      match yh:
        case 0n:
          Empty.absurd({scalar_le(xh <> xt, zh <> Nil{}) == True{} : Bool}, heads_gt_not_le(xh, 0n, xt, yt, {==}, ab))
        case 1n+(+yp):
          match zh:
            case 0n:
              Empty.absurd({scalar_le(xh <> xt, 0n <> Nil{}) == True{} : Bool}, heads_gt_not_le(yh, 0n, yt, Nil{}, {==}, bc))
            case 1n+(+zp):
              scalar_heads_ccn(xp, yp, zp, xt, yt, ab, bc)

def scalar_order(+xt: List<&2, Nat>, +yt: List<&2, Nat>, +zt: List<&2, Nat>, +xh: Nat, +yh: Nat, +zh: Nat, ab: {scalar_le(xh <> xt, yh <> yt) == True{} : Bool}, bc: {scalar_le(yh <> yt, zh <> zt) == True{} : Bool}) -> {scalar_le(xh <> xt, zh <> zt) == True{} : Bool}:
  match xt:
    case Nil{}:
      match yt:
        case Nil{}:
          match zt:
            case Nil{}:
              scalar_heads_nnn(xh, yh, zh, ab, bc)
            case Con{_, _}:
              scalar_heads_nnc(xh, yh, zh, zt, ab, bc)
        case Con{_, _}:
          match zt:
            case Nil{}:
              scalar_heads_ncn(xh, yh, zh, yt, ab, bc)
            case Con{_, _}:
              scalar_heads_ncc(xh, yh, zh, yt, zt, ab, bc)
    case Con{+xh2, +xr}:
      match yt:
        case Nil{}:
          scalar_heads_cnn(xh, yh, zh, xt, zt, ab, bc)
        case Con{+yh2, +yr}:
          match zt:
            case Nil{}:
              scalar_heads_ccn(xh, yh, zh, xt, yt, ab, bc)
            case Con{+zh2, +zr}:
              match xh:
                case 0n:
                  match yh:
                    case 0n:
                      match zh:
                        case 0n:
                          scalar_order(xr, yr, zr, xh2, yh2, zh2, ab, bc)
                        case 1n+_:
                          heads_lt_le(0n, zh, xt, zt, {==})
                    case 1n+_:
                      match zh:
                        case 0n:
                          Empty.absurd({scalar_le(0n <> xt, 0n <> zt) == True{} : Bool}, heads_gt_not_le(yh, 0n, yt, zt, {==}, bc))
                        case 1n+_:
                          heads_lt_le(0n, zh, xt, zt, {==})
                case 1n+(+xp):
                  match yh:
                    case 0n:
                      Empty.absurd({scalar_le(xh <> xt, zh <> zt) == True{} : Bool}, heads_gt_not_le(xh, 0n, xt, yt, {==}, ab))
                    case 1n+(+yp):
                      match zh:
                        case 0n:
                          Empty.absurd({scalar_le(xh <> xt, 0n <> zt) == True{} : Bool}, heads_gt_not_le(yh, 0n, yt, zt, {==}, bc))
                        case 1n+(+zp):
                          scalar_order(xt, yt, zt, xp, yp, zp, ab, bc)

def scalar_trans(+xs: List<&2, Nat>, +ys: List<&2, Nat>, +zs: List<&2, Nat>, ab: {scalar_le(xs, ys) == True{} : Bool}, bc: {scalar_le(ys, zs) == True{} : Bool}) -> {scalar_le(xs, zs) == True{} : Bool}:
  match xs:
    case Nil{}:
      match zs:
        case Nil{}:
          {==}
        case Con{_, _}:
          {==}
    case Con{+xh, +xt}:
      match ys:
        case Nil{}:
          Empty.absurd({scalar_le(xs, zs) == True{} : Bool}, false_ne_true(ab))
        case Con{+yh, +yt}:
          match zs:
            case Nil{}:
              Empty.absurd({scalar_le(xs, Nil{}) == True{} : Bool}, false_ne_true(bc))
            case Con{+zh, +zt}:
              scalar_order(xt, yt, zt, xh, yh, zh, ab, bc)

def compare_le_matches(+a: List<&2, Nat>, +b: List<&2, Nat>) -> {K.compare_le(a, b) == scalar_le(decode_list(a, False{}), decode_list(b, False{})) : Bool}:
  %compare_matches_lists(a, b) : {K.notb(Nat.is_eq(K.codepoint_compare(a, b), 1n)) == K.notb(Nat.is_eq(_, 1n)) : Bool}
  {==}

def le_as_scalar(+a: List<&2, Nat>, +b: List<&2, Nat>, le: {K.compare_le(a, b) == True{} : Bool}) -> {scalar_le(decode_list(a, False{}), decode_list(b, False{})) == True{} : Bool}:
  %compare_le_matches(a, b) : {_ == True{} : Bool}
  le

def scalar_as_le(+a: List<&2, Nat>, +b: List<&2, Nat>, le: {scalar_le(decode_list(a, False{}), decode_list(b, False{})) == True{} : Bool}) -> {K.compare_le(a, b) == True{} : Bool}:
  %Equal.sym(Bool, K.compare_le(a, b), scalar_le(decode_list(a, False{}), decode_list(b, False{})), compare_le_matches(a, b)) : {_ == True{} : Bool}
  le

def trans_le(+a: List<&2, Nat>, +b: List<&2, Nat>, +c: List<&2, Nat>, ab: {K.compare_le(a, b) == True{} : Bool}, bc: {K.compare_le(b, c) == True{} : Bool}) -> {K.compare_le(a, c) == True{} : Bool}:
  scalar_as_le(a, c, scalar_trans(decode_list(a, False{}), decode_list(b, False{}), decode_list(c, False{}), le_as_scalar(a, b, ab), le_as_scalar(b, c, bc)))

def add_sub_cancel(+n: Nat, +k: Nat, le: {Nat.is_le(k, n) == True{} : Bool}) -> {Nat.add(k, Nat.sub(n, k)) == n : Nat}:
  match n:
    case 0n:
      match k:
        case 0n:
          {==}
        case 1n+_:
          Empty.absurd({Nat.add(k, Nat.sub(0n, k)) == 0n : Nat}, false_ne_true(le))
    case 1n+(+np):
      match k:
        case 0n:
          %Equal.sym(Nat, Nat.sub(n, 0n), n, sub_zero_r(n)) : {Nat.add(0n, _) == n : Nat}
          {==}
        case 1n+(+kp):
          %add_sub_cancel(np, kp, le) : {1n+Nat.add(kp, Nat.sub(np, kp)) == 1n+_ : Nat}
          {==}

def le_add_cancel_l(+k: Nat, +a: Nat, +b: Nat, h: {Nat.is_le(Nat.add(k, a), Nat.add(k, b)) == True{} : Bool}) -> {Nat.is_le(a, b) == True{} : Bool}:
  match k:
    case 0n:
      h
    case 1n+(+kp):
      le_add_cancel_l(kp, a, b, h)

def pred(n: Nat) -> Nat:
  match n:
    case 0n:
      0n
    case 1n+(+p):
      p

def succ_inj(+a: Nat, +b: Nat, e: {1n+a == 1n+b : Nat}) -> {a == b : Nat}:
  Equal.cong(Nat, Nat, pred, 1n+a, 1n+b, e)

def add_cancel_l(+k: Nat, +a: Nat, +b: Nat, e: {Nat.add(k, a) == Nat.add(k, b) : Nat}) -> {a == b : Nat}:
  match k:
    case 0n:
      e
    case 1n+(+kp):
      add_cancel_l(kp, a, b, succ_inj(Nat.add(kp, a), Nat.add(kp, b), e))

def le_as_add(+n: Nat, +k: Nat, +d: Nat, ge: {Nat.is_le(k, n) == True{} : Bool}, hi: {Nat.is_le(n, Nat.add(k, d)) == True{} : Bool}) -> {Nat.is_le(Nat.add(k, Nat.sub(n, k)), Nat.add(k, d)) == True{} : Bool}:
  %Equal.sym(Nat, Nat.add(k, Nat.sub(n, k)), n, add_sub_cancel(n, k, ge)) : {Nat.is_le(_, Nat.add(k, d)) == True{} : Bool}
  hi

def sub_le_add(+n: Nat, +k: Nat, +d: Nat, ge: {Nat.is_le(k, n) == True{} : Bool}, hi: {Nat.is_le(n, Nat.add(k, d)) == True{} : Bool}) -> {Nat.is_le(Nat.sub(n, k), d) == True{} : Bool}:
  le_add_cancel_l(k, Nat.sub(n, k), d, le_as_add(n, k, d, ge, hi))

def succ(n: Nat) -> Nat:
  1n+n

def add_cong_r(+k: Nat, +a: Nat, +b: Nat, e: {a == b : Nat}) -> {Nat.add(k, a) == Nat.add(k, b) : Nat}:
  match k:
    case 0n:
      e
    case 1n+(+kp):
      Equal.cong(Nat, Nat, succ, Nat.add(kp, a), Nat.add(kp, b), add_cong_r(kp, a, b, e))

def high_delta_top() -> {Nat.is_le(56319n, Nat.add(55296n, 1023n)) == True{} : Bool}:
  {==}

def low_delta_top() -> {Nat.is_le(57343n, Nat.add(56320n, 1023n)) == True{} : Bool}:
  {==}

def high_delta_le(+h: Nat, +high: {K.is_high(h) == True{} : Bool}) -> {Nat.is_le(Nat.sub(h, 55296n), 1023n) == True{} : Bool}:
  sub_le_add(h, 55296n, 1023n, andb_true_left(Nat.is_le(55296n, h), Nat.is_le(h, 56319n), high), le_trans(h, 56319n, Nat.add(55296n, 1023n), andb_true_right(Nat.is_le(55296n, h), Nat.is_le(h, 56319n), high), high_delta_top()))

def low_delta_le(+lo: Nat, +low: {K.is_low(lo) == True{} : Bool}) -> {Nat.is_le(Nat.sub(lo, 56320n), 1023n) == True{} : Bool}:
  sub_le_add(lo, 56320n, 1023n, andb_true_left(Nat.is_le(56320n, lo), Nat.is_le(lo, 57343n), low), le_trans(lo, 57343n, Nat.add(56320n, 1023n), andb_true_right(Nat.is_le(56320n, lo), Nat.is_le(lo, 57343n), low), low_delta_top()))

def sub_inj(+a: Nat, +b: Nat, +k: Nat, e: {Nat.sub(a, k) == Nat.sub(b, k) : Nat}, gea: {Nat.is_le(k, a) == True{} : Bool}, geb: {Nat.is_le(k, b) == True{} : Bool}) -> {a == b : Nat}:
  match a:
    case 0n:
      match b:
        case 0n:
          {==}
        case 1n+(+bp):
          match k:
            case 0n:
              e
            case 1n+_:
              Empty.absurd({a == b : Nat}, false_ne_true(gea))
    case 1n+(+ap):
      match b:
        case 0n:
          match k:
            case 0n:
              e
            case 1n+_:
              Empty.absurd({a == b : Nat}, false_ne_true(geb))
        case 1n+(+bp):
          match k:
            case 0n:
              e
            case 1n+(+kp):
              %sub_inj(ap, bp, kp, e, gea, geb) : {1n+ap == 1n+_ : Nat}
              {==}

def all_u16_head(+h: Nat, +t: List<&2, Nat>, b: {K.all_u16(h <> t) == True{} : Bool}) -> {K.unit_u16(h) == True{} : Bool}:
  andb_true_left(K.unit_u16(h), K.all_u16(t), b)

def all_u16_tail(+h: Nat, +t: List<&2, Nat>, b: {K.all_u16(h <> t) == True{} : Bool}) -> {K.all_u16(t) == True{} : Bool}:
  andb_true_right(K.unit_u16(h), K.all_u16(t), b)

def pair_high(+h: Nat, +lo: Nat, +rest: List<&2, Nat>, p: {K.pair_at(h <> lo <> rest) == True{} : Bool}) -> {K.is_high(h) == True{} : Bool}:
  andb_true_left(K.is_high(h), K.is_low(lo), p)

def pair_low(+h: Nat, +lo: Nat, +rest: List<&2, Nat>, p: {K.pair_at(h <> lo <> rest) == True{} : Bool}) -> {K.is_low(lo) == True{} : Bool}:
  andb_true_right(K.is_high(h), K.is_low(lo), p)

def decode_not_pair(+h: Nat, +t: List<&2, Nat>, np: {K.pair_at(h <> t) == False{} : Bool}) -> {K.decode_units(h, t) == h : Nat}:
  match t:
    case Nil{}:
      {==}
    case Con{+lo, +rest}:
      %Equal.sym(Bool, K.pair_at(h <> lo <> rest), False{}, np) : {Bool.pick(Nat, _, Nat.add(Nat.add(Nat.mul(Nat.sub(h, 55296n), 1024n), Nat.sub(lo, 56320n)), 65536n), h) == h : Nat}
      {==}

def decode_pair(+h: Nat, +lo: Nat, +rest: List<&2, Nat>, p: {K.pair_at(h <> lo <> rest) == True{} : Bool}) -> {K.decode_units(h, lo <> rest) == Nat.add(Nat.add(Nat.mul(Nat.sub(h, 55296n), 1024n), Nat.sub(lo, 56320n)), 65536n) : Nat}:
  %Equal.sym(Bool, K.pair_at(h <> lo <> rest), True{}, p) : {Bool.pick(Nat, _, Nat.add(Nat.add(Nat.mul(Nat.sub(h, 55296n), 1024n), Nat.sub(lo, 56320n)), 65536n), h) == Nat.add(Nat.add(Nat.mul(Nat.sub(h, 55296n), 1024n), Nat.sub(lo, 56320n)), 65536n) : Nat}
  {==}

def pair_tail_nil(+h: Nat, p: {K.pair_at(h <> Nil{}) == True{} : Bool}) -> Empty:
  false_ne_true(p)

def plane_ge(+off: Nat) -> {Nat.is_le(65536n, Nat.add(off, 65536n)) == True{} : Bool}:
  match off:
    case 0n:
      le_refl(65536n)
    case 1n+(+p):
      le_succ_of_le(65536n, Nat.add(p, 65536n), plane_ge(p))

def plane_not_u16() -> {Nat.is_le(65536n, 65535n) == False{} : Bool}:
  {==}

def above_u16_go(+k: Nat, +b: Bool, eq: {b == Nat.is_le(Nat.add(k, 65536n), 65535n) : Bool}) -> {b == False{} : Bool}:
  match b:
    case False{}:
      {==}
    case True{}:
      Empty.absurd({True{} == False{} : Bool}, true_ne_false(Equal.trans(Bool, True{}, Nat.is_le(65536n, 65535n), False{}, Equal.sym(Bool, Nat.is_le(65536n, 65535n), True{}, le_trans(65536n, Nat.add(k, 65536n), 65535n, plane_ge(k), Equal.sym(Bool, True{}, Nat.is_le(Nat.add(k, 65536n), 65535n), eq))), plane_not_u16())))

def above_u16(+k: Nat) -> {Nat.is_le(Nat.add(k, 65536n), 65535n) == False{} : Bool}:
  above_u16_go(k, Nat.is_le(Nat.add(k, 65536n), 65535n), {==})

def small_as_pair(+s: Nat, +k: Nat, small: {Nat.is_le(s, 65535n) == True{} : Bool}, eq: {s == Nat.add(k, 65536n) : Nat}) -> {Nat.is_le(Nat.add(k, 65536n), 65535n) == True{} : Bool}:
  %eq : {Nat.is_le(_, 65535n) == True{} : Bool}
  small

def small_ne_pair(+s: Nat, +k: Nat, small: {Nat.is_le(s, 65535n) == True{} : Bool}, eq: {s == Nat.add(k, 65536n) : Nat}) -> Empty:
  not_true_and_false(Nat.is_le(Nat.add(k, 65536n), 65535n), small_as_pair(s, k, small, eq), above_u16(k))

def pair_offset(+h: Nat, +lo: Nat) -> Nat:
  Nat.add(Nat.mul(Nat.sub(h, 55296n), 1024n), Nat.sub(lo, 56320n))

def div1024(n: Nat) -> Nat:
  Nat.div(n, 1024n)

def pair_high_of_eq(+h1: Nat, +lo1: Nat, +h2: Nat, +lo2: Nat, p1: {K.is_high(h1) == True{} : Bool}, p2: {K.is_high(h2) == True{} : Bool}, l1: {K.is_low(lo1) == True{} : Bool}, l2: {K.is_low(lo2) == True{} : Bool}, eq: {pair_offset(h1, lo1) == pair_offset(h2, lo2) : Nat}) -> {Nat.sub(h1, 55296n) == Nat.sub(h2, 55296n) : Nat}:
  Equal.trans(
    Nat,
    Nat.sub(h1, 55296n),
    Nat.div(pair_offset(h2, lo2), 1024n),
    Nat.sub(h2, 55296n),
    Equal.trans(
      Nat,
      Nat.sub(h1, 55296n),
      Nat.div(pair_offset(h1, lo1), 1024n),
      Nat.div(pair_offset(h2, lo2), 1024n),
      Equal.sym(Nat, Nat.div(pair_offset(h1, lo1), 1024n), Nat.sub(h1, 55296n), div_unique(pair_offset(h1, lo1), 1023n, Nat.sub(h1, 55296n), Nat.sub(lo1, 56320n), low_delta_le(lo1, l1), {==})),
      Equal.cong(Nat, Nat, div1024, pair_offset(h1, lo1), pair_offset(h2, lo2), eq)
    ),
    div_unique(pair_offset(h2, lo2), 1023n, Nat.sub(h2, 55296n), Nat.sub(lo2, 56320n), low_delta_le(lo2, l2), {==})
  )

def add_cancel_r(+k: Nat, +a: Nat, +b: Nat, e: {Nat.add(a, k) == Nat.add(b, k) : Nat}) -> {a == b : Nat}:
  match k:
    case 0n:
      Equal.trans(Nat, a, Nat.add(a, 0n), b, add_zero_r(a), Equal.trans(Nat, Nat.add(a, 0n), Nat.add(b, 0n), b, e, Equal.sym(Nat, b, Nat.add(b, 0n), add_zero_r(b))))
    case 1n+(+kp):
      add_cancel_r(kp, a, b, succ_inj(Nat.add(a, kp), Nat.add(b, kp), Equal.trans(Nat, 1n+Nat.add(a, kp), Nat.add(a, 1n+kp), 1n+Nat.add(b, kp), Equal.sym(Nat, Nat.add(a, 1n+kp), 1n+Nat.add(a, kp), add_succ_r(a, kp)), Equal.trans(Nat, Nat.add(a, 1n+kp), Nat.add(b, 1n+kp), 1n+Nat.add(b, kp), e, add_succ_r(b, kp)))))

def pair_offset_eq(+h1: Nat, +lo1: Nat, +r1: List<&2, Nat>, +h2: Nat, +lo2: Nat, +r2: List<&2, Nat>, p1: {K.pair_at(h1 <> lo1 <> r1) == True{} : Bool}, p2: {K.pair_at(h2 <> lo2 <> r2) == True{} : Bool}, e: {K.decode_units(h1, lo1 <> r1) == K.decode_units(h2, lo2 <> r2) : Nat}) -> {pair_offset(h1, lo1) == pair_offset(h2, lo2) : Nat}:
  add_cancel_r(
    65536n,
    pair_offset(h1, lo1),
    pair_offset(h2, lo2),
    Equal.trans(
      Nat,
      Nat.add(pair_offset(h1, lo1), 65536n),
      K.decode_units(h1, lo1 <> r1),
      Nat.add(pair_offset(h2, lo2), 65536n),
      Equal.sym(Nat, K.decode_units(h1, lo1 <> r1), Nat.add(pair_offset(h1, lo1), 65536n), decode_pair(h1, lo1, r1, p1)),
      Equal.trans(Nat, K.decode_units(h1, lo1 <> r1), K.decode_units(h2, lo2 <> r2), Nat.add(pair_offset(h2, lo2), 65536n), e, decode_pair(h2, lo2, r2, p2))
    )
  )

def pair_high_eq(+h1: Nat, +lo1: Nat, +h2: Nat, +lo2: Nat, +p1: {K.is_high(h1) == True{} : Bool}, +p2: {K.is_high(h2) == True{} : Bool}, l1: {K.is_low(lo1) == True{} : Bool}, l2: {K.is_low(lo2) == True{} : Bool}, eq: {pair_offset(h1, lo1) == pair_offset(h2, lo2) : Nat}) -> {h1 == h2 : Nat}:
  sub_inj(h1, h2, 55296n, pair_high_of_eq(h1, lo1, h2, lo2, p1, p2, l1, l2, eq), andb_true_left(Nat.is_le(55296n, h1), Nat.is_le(h1, 56319n), p1), andb_true_left(Nat.is_le(55296n, h2), Nat.is_le(h2, 56319n), p2))

def pair_offset_same_high(+h1: Nat, +lo1: Nat, +h2: Nat, +lo2: Nat, eh: {h1 == h2 : Nat}, eq: {pair_offset(h1, lo1) == pair_offset(h2, lo2) : Nat}) -> {pair_offset(h1, lo1) == pair_offset(h1, lo2) : Nat}:
  %Equal.sym(Nat, h1, h2, eh) : {pair_offset(h1, lo1) == pair_offset(_, lo2) : Nat}
  eq

def pair_low_eq(+h1: Nat, +lo1: Nat, +h2: Nat, +lo2: Nat, l1: {K.is_low(lo1) == True{} : Bool}, l2: {K.is_low(lo2) == True{} : Bool}, eh: {h1 == h2 : Nat}, eq: {pair_offset(h1, lo1) == pair_offset(h2, lo2) : Nat}) -> {lo1 == lo2 : Nat}:
  sub_inj(lo1, lo2, 56320n, add_cancel_l(Nat.mul(Nat.sub(h1, 55296n), 1024n), Nat.sub(lo1, 56320n), Nat.sub(lo2, 56320n), pair_offset_same_high(h1, lo1, h2, lo2, eh, eq)), andb_true_left(Nat.is_le(56320n, lo1), Nat.is_le(lo1, 57343n), l1), andb_true_left(Nat.is_le(56320n, lo2), Nat.is_le(lo2, 57343n), l2))

def cons_list_eq(+x: Nat, +y: Nat, +xs: List<&2, Nat>, +ys: List<&2, Nat>, eh: {x == y : Nat}, et: {K.list_eq(xs, ys) == True{} : Bool}) -> {K.list_eq(x <> xs, y <> ys) == True{} : Bool}:
  %eh : {K.andb(Nat.is_eq(x, _), K.list_eq(xs, ys)) == True{} : Bool}
  andb_true_pair(Nat.is_eq(x, x), K.list_eq(xs, ys), nat_eq_self(x), et)

def decoded_heads(+ah: Nat, +at: List<&2, Nat>, +bh: Nat, +bt: List<&2, Nat>, e: {K.list_eq(decode_list(ah <> at, False{}), decode_list(bh <> bt, False{})) == True{} : Bool}) -> {K.decode_units(ah, at) == K.decode_units(bh, bt) : Nat}:
  nat_eq_true(K.decode_units(ah, at), K.decode_units(bh, bt), andb_true_left(Nat.is_eq(K.decode_units(ah, at), K.decode_units(bh, bt)), K.list_eq(decode_list(at, K.pair_at(ah <> at)), decode_list(bt, K.pair_at(bh <> bt))), e))

def decoded_tails(+ah: Nat, +at: List<&2, Nat>, +bh: Nat, +bt: List<&2, Nat>, +pa: Bool, +pb: Bool, epa: {pa == K.pair_at(ah <> at) : Bool}, epb: {pb == K.pair_at(bh <> bt) : Bool}, e: {K.list_eq(decode_list(ah <> at, False{}), decode_list(bh <> bt, False{})) == True{} : Bool}) -> {K.list_eq(decode_list(at, pa), decode_list(bt, pb)) == True{} : Bool}:
  %Equal.sym(Bool, pa, K.pair_at(ah <> at), epa) : {K.list_eq(decode_list(at, _), decode_list(bt, pb)) == True{} : Bool}
  %Equal.sym(Bool, pb, K.pair_at(bh <> bt), epb) : {K.list_eq(decode_list(at, K.pair_at(ah <> at)), decode_list(bt, _)) == True{} : Bool}
  andb_true_right(Nat.is_eq(K.decode_units(ah, at), K.decode_units(bh, bt)), K.list_eq(decode_list(at, K.pair_at(ah <> at)), decode_list(bt, K.pair_at(bh <> bt))), e)

def single_ne_pair(+s: Nat, +t: List<&2, Nat>, +h: Nat, +lo: Nat, +r: List<&2, Nat>, small: {K.unit_u16(s) == True{} : Bool}, np: {K.pair_at(s <> t) == False{} : Bool}, p: {K.pair_at(h <> lo <> r) == True{} : Bool}, e: {K.decode_units(s, t) == K.decode_units(h, lo <> r) : Nat}) -> Empty:
  small_ne_pair(
    s,
    pair_offset(h, lo),
    small,
    Equal.trans(
      Nat,
      s,
      K.decode_units(s, t),
      Nat.add(pair_offset(h, lo), 65536n),
      Equal.sym(Nat, K.decode_units(s, t), s, decode_not_pair(s, t, np)),
      Equal.trans(Nat, K.decode_units(s, t), K.decode_units(h, lo <> r), Nat.add(pair_offset(h, lo), 65536n), e, decode_pair(h, lo, r, p))
    )
  )

def singles_eq(+ah: Nat, +at: List<&2, Nat>, +bh: Nat, +bt: List<&2, Nat>, na: {K.pair_at(ah <> at) == False{} : Bool}, nb: {K.pair_at(bh <> bt) == False{} : Bool}, e: {K.decode_units(ah, at) == K.decode_units(bh, bt) : Nat}) -> {ah == bh : Nat}:
  Equal.trans(Nat, ah, K.decode_units(ah, at), bh, Equal.sym(Nat, K.decode_units(ah, at), ah, decode_not_pair(ah, at, na)), Equal.trans(Nat, K.decode_units(ah, at), K.decode_units(bh, bt), bh, e, decode_not_pair(bh, bt, nb)))

def pairs_list_eq(+h1: Nat, +lo1: Nat, +r1: List<&2, Nat>, +h2: Nat, +lo2: Nat, +r2: List<&2, Nat>, +p1: {K.pair_at(h1 <> lo1 <> r1) == True{} : Bool}, +p2: {K.pair_at(h2 <> lo2 <> r2) == True{} : Bool}, +eq: {pair_offset(h1, lo1) == pair_offset(h2, lo2) : Nat}, et: {K.list_eq(r1, r2) == True{} : Bool}) -> {K.list_eq(h1 <> lo1 <> r1, h2 <> lo2 <> r2) == True{} : Bool}:
  +l1 = pair_low(h1, lo1, r1, p1)
  +l2 = pair_low(h2, lo2, r2, p2)
  +eh = pair_high_eq(h1, lo1, h2, lo2, pair_high(h1, lo1, r1, p1), pair_high(h2, lo2, r2, p2), l1, l2, eq)
  cons_list_eq(h1, h2, lo1 <> r1, lo2 <> r2, eh, cons_list_eq(lo1, lo2, r1, r2, pair_low_eq(h1, lo1, h2, lo2, l1, l2, eh, eq), et))

# Decoding is injective on 16-bit units: a lone unit stays below the plane
# offset, and a surrogate pair is recovered from its scalar.
def decode_list_inj(+a: List<&2, Nat>, +b: List<&2, Nat>, +pa: Bool, +pb: Bool, +epa: {pa == K.pair_at(a) : Bool}, +epb: {pb == K.pair_at(b) : Bool}, +ba: {K.all_u16(a) == True{} : Bool}, +bb: {K.all_u16(b) == True{} : Bool}, +e: {K.list_eq(decode_list(a, False{}), decode_list(b, False{})) == True{} : Bool}) -> {K.list_eq(a, b) == True{} : Bool}:
  match a:
    case Nil{}:
      match b:
        case Nil{}:
          {==}
        case Con{+bh, +bt}:
          Empty.absurd({K.list_eq(Nil{}, bh <> bt) == True{} : Bool}, false_ne_true(e))
    case Con{+ah, +at}:
      match at:
        case Nil{}:
          match b:
            case Nil{}:
              Empty.absurd({K.list_eq(ah <> Nil{}, Nil{}) == True{} : Bool}, false_ne_true(e))
            case Con{+bh, +bt}:
              match bt:
                case Nil{}:
                  cons_list_eq(ah, bh, Nil{}, Nil{}, decoded_heads(ah, Nil{}, bh, Nil{}, e), {==})
                case Con{+blo, +br}:
                  match pb:
                    case False{}:
                      Empty.absurd({K.list_eq(ah <> Nil{}, bh <> blo <> br) == True{} : Bool}, false_ne_true(decoded_tails(ah, Nil{}, bh, blo <> br, False{}, False{}, {==}, epb, e)))
                    case True{}:
                      Empty.absurd({K.list_eq(ah <> Nil{}, bh <> blo <> br) == True{} : Bool}, single_ne_pair(ah, Nil{}, bh, blo, br, all_u16_head(ah, Nil{}, ba), {==}, Equal.sym(Bool, True{}, K.pair_at(bh <> blo <> br), epb), decoded_heads(ah, Nil{}, bh, blo <> br, e)))
        case Con{+alo, +ar}:
          match b:
            case Nil{}:
              Empty.absurd({K.list_eq(ah <> alo <> ar, Nil{}) == True{} : Bool}, false_ne_true(e))
            case Con{+bh, +bt}:
              match bt:
                case Nil{}:
                  match pa:
                    case False{}:
                      Empty.absurd({K.list_eq(ah <> alo <> ar, bh <> Nil{}) == True{} : Bool}, false_ne_true(decoded_tails(ah, alo <> ar, bh, Nil{}, False{}, False{}, epa, {==}, e)))
                    case True{}:
                      Empty.absurd({K.list_eq(ah <> alo <> ar, bh <> Nil{}) == True{} : Bool}, single_ne_pair(bh, Nil{}, ah, alo, ar, all_u16_head(bh, Nil{}, bb), {==}, Equal.sym(Bool, True{}, K.pair_at(ah <> alo <> ar), epa), Equal.sym(Nat, K.decode_units(ah, alo <> ar), K.decode_units(bh, Nil{}), decoded_heads(ah, alo <> ar, bh, Nil{}, e))))
                case Con{+blo, +br}:
                  match pa:
                    case False{}:
                      match pb:
                        case False{}:
                          cons_list_eq(
                            ah,
                            bh,
                            alo <> ar,
                            blo <> br,
                            singles_eq(ah, alo <> ar, bh, blo <> br, Equal.sym(Bool, False{}, K.pair_at(ah <> alo <> ar), epa), Equal.sym(Bool, False{}, K.pair_at(bh <> blo <> br), epb), decoded_heads(ah, alo <> ar, bh, blo <> br, e)),
                            decode_list_inj(alo <> ar, blo <> br, K.pair_at(alo <> ar), K.pair_at(blo <> br), {==}, {==}, all_u16_tail(ah, alo <> ar, ba), all_u16_tail(bh, blo <> br, bb), decoded_tails(ah, alo <> ar, bh, blo <> br, False{}, False{}, epa, epb, e))
                          )
                        case True{}:
                          Empty.absurd({K.list_eq(ah <> alo <> ar, bh <> blo <> br) == True{} : Bool}, single_ne_pair(ah, alo <> ar, bh, blo, br, all_u16_head(ah, alo <> ar, ba), Equal.sym(Bool, False{}, K.pair_at(ah <> alo <> ar), epa), Equal.sym(Bool, True{}, K.pair_at(bh <> blo <> br), epb), decoded_heads(ah, alo <> ar, bh, blo <> br, e)))
                    case True{}:
                      match pb:
                        case False{}:
                          Empty.absurd({K.list_eq(ah <> alo <> ar, bh <> blo <> br) == True{} : Bool}, single_ne_pair(bh, blo <> br, ah, alo, ar, all_u16_head(bh, blo <> br, bb), Equal.sym(Bool, False{}, K.pair_at(bh <> blo <> br), epb), Equal.sym(Bool, True{}, K.pair_at(ah <> alo <> ar), epa), Equal.sym(Nat, K.decode_units(ah, alo <> ar), K.decode_units(bh, blo <> br), decoded_heads(ah, alo <> ar, bh, blo <> br, e))))
                        case True{}:
                          +p1 = Equal.sym(Bool, True{}, K.pair_at(ah <> alo <> ar), epa)
                          +p2 = Equal.sym(Bool, True{}, K.pair_at(bh <> blo <> br), epb)
                          pairs_list_eq(
                            ah,
                            alo,
                            ar,
                            bh,
                            blo,
                            br,
                            p1,
                            p2,
                            pair_offset_eq(ah, alo, ar, bh, blo, br, p1, p2, decoded_heads(ah, alo <> ar, bh, blo <> br, e)),
                            decode_list_inj(ar, br, K.pair_at(ar), K.pair_at(br), {==}, {==}, all_u16_tail(alo, ar, all_u16_tail(ah, alo <> ar, ba)), all_u16_tail(blo, br, all_u16_tail(bh, blo <> br, bb)), decoded_tails(ah, alo <> ar, bh, blo <> br, True{}, True{}, epa, epb, e))
                          )

def zero_as_scalar(+a: List<&2, Nat>, +b: List<&2, Nat>, z: {Nat.is_eq(K.codepoint_compare(a, b), 0n) == True{} : Bool}) -> {Nat.is_eq(scalar_cmp(decode_list(a, False{}), decode_list(b, False{})), 0n) == True{} : Bool}:
  %compare_matches_lists(a, b) : {Nat.is_eq(_, 0n) == True{} : Bool}
  z

def Laws.compare_zero_eq(a, b, ba, bb, z):
  decode_list_inj(a, b, K.pair_at(a), K.pair_at(b), {==}, {==}, ba, bb, scalar_zero_eq(decode_list(a, False{}), decode_list(b, False{}), zero_as_scalar(a, b, z)))

def Laws.compare_antisym_zero(a, b, z):
  antisym_zero(a, b, z)

def Laws.compare_antisym_lt(a, b, lt):
  antisym_lt(a, b, lt)

def Laws.compare_antisym_gt(a, b, gt):
  antisym_gt(a, b, gt)

def Laws.compare_trans_le(a, b, c, ab, bc):
  trans_le(a, b, c, ab, bc)

def key_width(+h: Nat, +t: List<&2, Nat>, high: Bool, e: {high == K.is_high(h) : Bool}) -> {K.list_len(C.prefix_key(h <> t)) == K.prefix_len(h <> t) : Nat}:
  match t:
    case Nil{}:
      {==}
    case Con{+n, +rest}:
      match high:
        case True{}:
          %e : {K.list_len(C.take_units(Bool.pick(Nat, _, 2n, 1n), h <> n <> rest)) == Bool.pick(Nat, _, 2n, 1n) : Nat}
          {==}
        case False{}:
          %e : {K.list_len(C.take_units(Bool.pick(Nat, _, 2n, 1n), h <> n <> rest)) == Bool.pick(Nat, _, 2n, 1n) : Nat}
          {==}

def key_bounds(+h: Nat, +t: List<&2, Nat>) -> {K.andb(Nat.is_le(1n, K.list_len(C.prefix_key(h <> t))), Nat.is_le(K.list_len(C.prefix_key(h <> t)), 2n)) == True{} : Bool}:
  %Equal.sym(Nat, K.list_len(C.prefix_key(h <> t)), K.prefix_len(h <> t), key_width(h, t, K.is_high(h), {==})) : {K.andb(Nat.is_le(1n, _), Nat.is_le(_, 2n)) == True{} : Bool}
  Laws.prefix_len_bounds(h <> t)

def C.trie_keys_bounded(rows):
  match rows:
    case Nil{}:
      {==}
    case Con{xs, +rest}:
      match xs:
        case Nil{}:
          C.trie_keys_bounded(rest)
        case Con{+h, +t}:
          +n = K.list_len(C.prefix_key(h <> t))
          andb_true_pair(K.andb(Nat.is_le(1n, n), Nat.is_le(n, 2n)), C.widths_ok(C.trie_keys(rest)), key_bounds(h, t), C.trie_keys_bounded(rest))

def scalar_range_go(bound: Bool, sur: Bool) -> {K.andb(bound, K.scalar_if_not_surrogate(sur)) == K.andb(bound, K.notb(sur)) : Bool}:
  match sur:
    case False{}:
      {==}
    case True{}:
      {==}

def C.scalar_range(cp):
  scalar_range_go(Nat.is_le(cp, 1114111n), K.is_surrogate(cp))

def scalar_range_false(b: Bool) -> {K.scalar_if_not_surrogate(K.andb(b, False{})) == True{} : Bool}:
  match b:
    case True{}:
      {==}
    case False{}:
      {==}

def gt_not_le(+a: Nat, +b: Nat, gt: {Nat.is_le(1n+b, a) == True{} : Bool}) -> {Nat.is_le(a, b) == False{} : Bool}:
  match a b:
    case 0n _:
      Empty.absurd({Nat.is_le(0n, b) == False{} : Bool}, false_ne_true(gt))
    case 1n+_ 0n:
      {==}
    case 1n+x 1n+y:
      gt_not_le(x, y, gt)

def scalar_of_bounds(+cp: Nat, lo: {Nat.is_le(57344n, cp) == True{} : Bool}, hi: {Nat.is_le(cp, 1114111n) == True{} : Bool}) -> {K.is_unicode_scalar(cp) == True{} : Bool}:
  %Equal.sym(Bool, Nat.is_le(cp, 1114111n), True{}, hi) : {K.andb(_, K.scalar_if_not_surrogate(K.is_surrogate(cp))) == True{} : Bool}
  %Equal.sym(Bool, Nat.is_le(cp, 57343n), False{}, gt_not_le(cp, 57343n, lo)) : {K.scalar_if_not_surrogate(K.andb(Nat.is_le(55296n, cp), _)) == True{} : Bool}
  scalar_range_false(Nat.is_le(55296n, cp))

def scalar_between(+cp: Nat, +lo: Nat, +hi: Nat, low: {Nat.is_le(57344n, lo) == True{} : Bool}, high: {Nat.is_le(hi, 1114111n) == True{} : Bool}, +inside: {K.andb(Nat.is_le(lo, cp), Nat.is_le(cp, hi)) == True{} : Bool}) -> {K.is_unicode_scalar(cp) == True{} : Bool}:
  scalar_of_bounds(cp,
    le_trans(57344n, lo, cp, low, andb_true_left(Nat.is_le(lo, cp), Nat.is_le(cp, hi), inside)),
    le_trans(cp, hi, 1114111n, andb_true_right(Nat.is_le(lo, cp), Nat.is_le(cp, hi), inside), high))

def pua_scalar(+cp: Nat, bmp: Bool, p15: Bool, e0: {bmp == K.andb(Nat.is_le(57344n, cp), Nat.is_le(cp, 63743n)) : Bool}, e1: {p15 == K.andb(Nat.is_le(983040n, cp), Nat.is_le(cp, 1048573n)) : Bool}, p: {K.orb(bmp, K.orb(p15, K.andb(Nat.is_le(1048576n, cp), Nat.is_le(cp, 1114109n)))) == True{} : Bool}) -> {K.is_unicode_scalar(cp) == True{} : Bool}:
  match bmp:
    case True{}:
      scalar_between(cp, 57344n, 63743n, {==}, {==}, Equal.sym(Bool, True{}, K.andb(Nat.is_le(57344n, cp), Nat.is_le(cp, 63743n)), e0))
    case False{}:
      match p15:
        case True{}:
          scalar_between(cp, 983040n, 1048573n, {==}, {==}, Equal.sym(Bool, True{}, K.andb(Nat.is_le(983040n, cp), Nat.is_le(cp, 1048573n)), e1))
        case False{}:
          scalar_between(cp, 1048576n, 1114109n, {==}, {==}, p)

def scalar_and_false(s: Bool) -> {Bool.and(s, False{}) == False{} : Bool}:
  match s:
    case True{}:
      {==}
    case False{}:
      {==}

def pua_and_scalar(+cp: Nat, pua: Bool, e: {pua == K.is_pua(cp) : Bool}) -> {Bool.and(K.is_unicode_scalar(cp), pua) == pua : Bool}:
  match pua:
    case False{}:
      scalar_and_false(K.is_unicode_scalar(cp))
    case True{}:
      scalar = pua_scalar(cp, K.andb(Nat.is_le(57344n, cp), Nat.is_le(cp, 63743n)), K.andb(Nat.is_le(983040n, cp), Nat.is_le(cp, 1048573n)), {==}, {==}, Equal.sym(Bool, True{}, K.is_pua(cp), e))
      %Equal.sym(Bool, K.is_unicode_scalar(cp), True{}, scalar) : {Bool.and(_, True{}) == True{} : Bool}
      {==}

def C.private_use_iff(cp):
  Equal.trans(Bool, Nat.is_eq(K.classify_hex(cp), 1n), Bool.and(K.is_unicode_scalar(cp), K.is_pua(cp)), K.is_pua_range(cp), Laws.classify_pua(cp), pua_and_scalar(cp, K.is_pua(cp), {==}))
