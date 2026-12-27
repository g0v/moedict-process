function word_to_u32(w) {
  let x = 0;
  for (let i = 0; w.$ === "WCon"; i++) {
    x |= Number(w.head) << i;
    w = w.tail;
  }
  return x >>> 0;
}

function u32_to_word(x) {
  let w = {$: "WNil"};
  for (let i = 31; i >= 0; i--) {
    w = {$: "WCon", head: ((x >>> i) & 1) === 1, tail: w};
  }
  return w;
}

function cmp_new(a, b) {
  return {$: a < b ? "LT" : a === b ? "EQ" : "GT"};
}

function tup_new(a, b) {
  return {$: "Tuple", fst: a, snd: b};
}

function nat_divmod(a, b) {
  return tup_new(b && Math.trunc(a / b), b ? a % b : a);
}

function nat_chk(n) {
  if (n > 281474976710655) {
    throw "bend: a Nat past the largest immediate 2^48-1";
  }
  return n;
}

function nat_in(n) {
  if (!Number.isInteger(n) || n < 0 || n > 2 ** 53) {
    throw "bend: expected a Nat host number: an integer from 0 to 2^53";
  }
  return n;
}

function f32_show(x) {
  let s = "nan";
  for (let p = 1; x === x && p <= 9 && f32_round(s) !== x; p += 1) {
    s = String(Number(x.toExponential(p - 1)));
  }
  return (Object.is(x, -0) ? "-0" : s).replace("Infinity", "inf");
}

function f32_bits(x) {
  return new Uint32Array(new Float32Array([x]).buffer)[0];
}

function f32_from_bits(u) {
  return new Float32Array(new Uint32Array([u]).buffer)[0];
}

function f32_read(s) {
  const re = /^[\t\n\v\f\r ]*[+-]?((\d+(?:\.\d*)?|\.\d+)(e[+-]?\d+)?|inf(inity)?|nan)$/i;
  return re.test(s) ? {$: "Some", value: f32_round(
    s.replace(/inf\w*/i, "Infinity"))} : {$: "None"};
}

const f32_round = function f32_round(s) {
  const d = Number(s);
  const a = Math.abs(d);
  const f = Math.fround(a);
  const g = 2 * a - Math.min(f, 2 ** 128);
  if (g === f || Math.fround(g) !== g || g === Infinity) {
    return Math.sign(d) * f;
  }
  let k = 0;
  while (a * 2 ** k % 1 !== 0) {
    k += 1;
  }
  const [, i, r, e] = /(\d*)\.?(\d*)(?:e([+-]?\d+))?$/i.exec(s);
  const n = Number(e ?? 0) - r.length;
  const x = BigInt(i + r) * 2n ** BigInt(k) * 10n ** BigInt(Math.max(n, 0));
  const y = BigInt(a * 2 ** k) * 10n ** BigInt(Math.max(-n, 0));
  return Math.sign(d) * (x === y || x > y !== g > f ? f : g);
};

const char_new = function char_new(c) {
  return c < 55296 ? String.fromCharCode(c) : c >= 57344 && c <= 1114111 ? String.fromCodePoint(c) : String.fromCharCode(56320, c >>> 22, c >>> 11 & 2047, c & 2047);
};

function char_len(s, at = 0) {
  const c = s.codePointAt(at);
  return c === 0xDC00 ? 4 : c > 0xFFFF ? 2 : 1;
}

function char_code(s) {
  return s.length < 4 ? s.codePointAt(0)
    : (s.charCodeAt(1) << 22 | s.charCodeAt(2) << 11 | s.charCodeAt(3)) >>> 0;
}

function string_contains(s, p) {
  // A match starts at a Char, not inside a packed U32 code.
  for (let at = 0; at <= s.length; at += char_len(s, at)) {
    if (s.startsWith(p, at)) {
      return true;
    }
  }
  return false;
}

function str_out(s) {
  return s.replace(/\uDC00[^]{3}/gu, "\uFFFD");
}

function str_in(s) {
  return s.replace(/\p{Cs}/gu, "\uFFFD");
}

// Array
// =====

function array_new(d, v, lgs) {
  if (d > 31 - lgs) {
    throw "bend: an array past the deepest block class 31 (depth + log2 words per cell)";
  }
  return Array(2 ** d).fill(v);
}

function array_node(a, b) {
  if (a.length !== b.length) {
    throw "bend: runtime fail-stop";
  }
  return a.concat(b);
}

function array_swap(a, i, v) {
  const old = a[i &= a.length - 1];
  a[i] = v;
  return tup_new(a, old);
}

// Run
// ===

function run_tail(f, x) {
  return {$: "$JMP", f: f.j?.f === f ? f.j : f, x};
}

function run_clo(j) {
  const f = (x) => run_loop(j(x));
  f.j = j;
  j.f = f;
  return f;
}

function run_loop(r) {
  while (r !== null && typeof r === "object" && r.$ === "$JMP") {
    r = r.f(r.x);
  }
  return r;
}

function run_lib(f, n) {
  return (...a) => a.length < n ? run_lib((...b) => f(...a, ...b), n - a.length)
    : run_loop(f(...a));
}

// Effect
// ======

const $0eff = Object.create(null);
const io_file_append = new Set();

function io_eff(k, run) {
  if (arguments.length > 2) {
    throw new Error("bend: " + k + " takes no need: an effect that waits parks itself");
  }
  if (k in $0eff) {
    throw new Error("bend: two effects register " + k);
  }
  $0eff[k] = run;
}
// Program
// =======

function $andb(_a_0, _b_0) {
  return $Bool_pick(_a_0, _b_0, false);
}

function $orb(_a_0, _b_0) {
  return $Bool_pick(_a_0, true, _b_0);
}

function $notb(_a_0) {
  return $Bool_pick(_a_0, false, true);
}

function $is_high(_c_0) {
  return $andb($$Nat_is_le((55296 ), _c_0), $$Nat_is_le(_c_0, (56319 )));
}

function $is_low(_c_0) {
  return $andb($$Nat_is_le((56320 ), _c_0), $$Nat_is_le(_c_0, (57343 )));
}

function $pair_at(_units_0) {
  if (_units_0.$ === "Nil") {
    return false;
  } else {
    const _h_0 = _units_0["head"];
    const _t_0 = _units_0["tail"];
    if (_t_0.$ === "Nil") {
      return false;
    } else {
      const _lo_0 = _t_0["head"];
      return $andb($$is_high(_h_0), $$is_low(_lo_0));
    }
  }
}

function $first_code_unit(_units_0) {
  if (_units_0.$ === "Nil") {
    return 0;
  } else {
    const _h_0 = _units_0["head"];
    const _t_0 = _units_0["tail"];
    if (_t_0.$ === "Nil") {
      return _h_0;
    } else {
      const _lo_0 = _t_0["head"];
      return $Bool_pick($$andb($$is_high(_h_0), $$is_low(_lo_0)), $$Nat_mod(_lo_0, (1024 )), _h_0);
    }
  }
}

function $count_units($0, $1) {
  for (;;) {
    {
      const _units_0 = $0;
      const _skip_0 = $1;
      if (_units_0.$ === "Nil") {
        return 0;
      } else {
        const _h_0 = _units_0["head"];
        const _t_0 = _units_0["tail"];
        if (_skip_0) {
          $0 = _t_0;
          $1 = false;
          continue;
        } else {
          return nat_chk($$count_units(_t_0, $$is_high(_h_0)) + 1);
        }
      }
    }
  }
}

function $codepoint_count(_units_0) {
  return $count_units(_units_0, false);
}

function $bucket_index(_code_0, _mandarin_0) {
  const _mask_0 = $$Bool_pick(_mandarin_0, (1024 ), 128);
  return $Nat_mod(_code_0, _mask_0);
}

function $bucket_of_title(_units_0, _mandarin_0) {
  return $bucket_index($$first_code_unit(_units_0), _mandarin_0);
}

function $bucket_limit(_mandarin_0) {
  return $Bool_pick(_mandarin_0, (1024 ), 128);
}

function $bucket_in_range(_units_0, _mandarin_0) {
  const _x_0 = $$bucket_of_title(_units_0, _mandarin_0);
  const _x_1 = $$bucket_limit(_mandarin_0);
  return (_x_0 < _x_1);
}

function $buckets_in_range(_titles_0, _mandarin_0) {
  if (_titles_0.$ === "Nil") {
    return true;
  } else {
    const _units_0 = _titles_0["head"];
    const _rest_0 = _titles_0["tail"];
    return $andb($$bucket_in_range(_units_0, _mandarin_0), $$buckets_in_range(_rest_0, _mandarin_0));
  }
}

function $filename_units(_units_0) {
  if (_units_0.$ === "Nil") {
    return {$: "Nil"};
  } else {
    const _h_0 = _units_0["head"];
    const _t_0 = _units_0["tail"];
    const _drop_0 = $$orb($$Nat_is_eq(_h_0, 96), $$Nat_is_eq(_h_0, 126));
    const _rest_0 = $$filename_units(_t_0);
    return $Bool_pick(_drop_0, _rest_0, {$: "Con", "head": _h_0, "tail": _rest_0});
  }
}

function $filename_clean(_units_0) {
  if (_units_0.$ === "Nil") {
    return true;
  } else {
    const _h_0 = _units_0["head"];
    const _t_0 = _units_0["tail"];
    const _clean_0 = $$andb($$notb($$Nat_is_eq(_h_0, 96)), $$notb($$Nat_is_eq(_h_0, 126)));
    return $andb(_clean_0, $$filename_clean(_t_0));
  }
}

function $filename_units_clean(_units_0) {
  return $filename_clean($$filename_units(_units_0));
}

function $is_hex(_c_0) {
  const _digit_0 = $$andb($$Nat_is_le(48, _c_0), $$Nat_is_le(_c_0, 57));
  const _af_0 = $$andb($$Nat_is_le(97, _c_0), $$Nat_is_le(_c_0, 102));
  return $orb(_digit_0, _af_0);
}

function $is_ids(_c_0) {
  return $orb($$Nat_is_eq(_c_0, (12272 )), $$orb($$Nat_is_eq(_c_0, (12280 )), $$Nat_is_eq(_c_0, (12282 ))));
}

function $is_tag_tail(_c_0) {
  return $andb($$Nat_is_le((56576 ), _c_0), $$Nat_is_le(_c_0, (56591 )));
}

function $skip_token(_units_0) {
  if (_units_0.$ === "Con") {
    const _a_0 = _units_0["head"];
    const _t_0 = _units_0["tail"];
    if (_t_0.$ === "Con") {
      const _b_0 = _t_0["head"];
      const _t_1 = _t_0["tail"];
      if (_t_1.$ === "Con") {
        const _c_0 = _t_1["head"];
        const _t_2 = _t_1["tail"];
        if (_t_2.$ === "Con") {
          const _d_0 = _t_2["head"];
          const _t_3 = _t_2["tail"];
          if (_t_3.$ === "Con") {
            const _e_0 = _t_3["head"];
            const _t_4 = _t_3["tail"];
            if (_t_4.$ === "Con") {
              const _f_0 = _t_4["head"];
              const _t_5 = _t_4["tail"];
              if (_t_5.$ === "Con") {
                const _g_0 = _t_5["head"];
                const _t_6 = _t_5["tail"];
                if (_t_6.$ === "Con") {
                  const _h_0 = _t_6["head"];
                  return $andb($$Nat_is_eq(_a_0, 123), $$andb($$Nat_is_eq(_b_0, 91), $$andb($$is_hex(_c_0), $$andb($$is_hex(_d_0), $$andb($$is_hex(_e_0), $$andb($$is_hex(_f_0), $$andb($$Nat_is_eq(_g_0, 93), $$Nat_is_eq(_h_0, 125))))))));
                } else {
                  return false;
                }
              } else {
                return false;
              }
            } else {
              return false;
            }
          } else {
            return false;
          }
        } else {
          return false;
        }
      } else {
        return false;
      }
    } else {
      return false;
    }
  } else {
    return false;
  }
}

function $tag_here(_h_0, _t_0) {
  if (_t_0.$ === "Nil") {
    return false;
  } else {
    const _lo_0 = _t_0["head"];
    return $andb($$Nat_is_eq(_h_0, (56128 )), $$is_tag_tail(_lo_0));
  }
}

function $skip_here(_units_0) {
  if (_units_0.$ === "Nil") {
    return false;
  } else {
    const _h_0 = _units_0["head"];
    const _t_0 = _units_0["tail"];
    return $orb($$is_ids(_h_0), $$orb($$tag_here(_h_0, _t_0), $$skip_token({$: "Con", "head": _h_0, "tail": _t_0})));
  }
}

function $skip_scan($0, $1) {
  for (;;) {
    {
      const _units_0 = $0;
      const _found_0 = $1;
      if (_units_0.$ === "Nil") {
        return _found_0;
      } else {
        const __0 = _units_0["head"];
        const _t_0 = _units_0["tail"];
        if (_found_0) {
          return true;
        } else {
          $0 = _t_0;
          $1 = $$skip_here({$: "Con", "head": __0, "tail": _t_0});
          continue;
        }
      }
    }
  }
}

function $is_skipped_title(_units_0) {
  return $skip_scan(_units_0, false);
}

function $is_pua(_cp_0) {
  const _bmp_0 = $$andb($$Nat_is_le((57344 ), _cp_0), $$Nat_is_le(_cp_0, (63743 )));
  const _p15_0 = $$andb($$Nat_is_le((983040 ), _cp_0), $$Nat_is_le(_cp_0, (1048573 )));
  const _p16_0 = $$andb($$Nat_is_le((1048576 ), _cp_0), $$Nat_is_le(_cp_0, (1114109 )));
  return $orb(_bmp_0, $$orb(_p15_0, _p16_0));
}

function $is_surrogate(_cp_0) {
  return $andb($$Nat_is_le((55296 ), _cp_0), $$Nat_is_le(_cp_0, (57343 )));
}

function $scalar_if_not_surrogate(_sur_0) {
  if (_sur_0) {
    return false;
  } else {
    return true;
  }
}

function $is_unicode_scalar(_cp_0) {
  return $andb($$Nat_is_le(_cp_0, (1114111 )), $$scalar_if_not_surrogate($$is_surrogate(_cp_0)));
}

function $classify_scalar(_cp_0, _scalar_0) {
  if (!_scalar_0) {
    return 0;
  } else {
    return $Bool_pick($$is_pua(_cp_0), 1, 2);
  }
}

function $classify_hex(_cp_0) {
  return $classify_scalar(_cp_0, $$is_unicode_scalar(_cp_0));
}

function $classify_exclusive(_cp_0) {
  const _kind_0 = $$classify_hex(_cp_0);
  const _invalid_0 = $$Nat_is_eq(_kind_0, 0);
  const _pua_0 = $$Nat_is_eq(_kind_0, 1);
  const _resolved_0 = $$Nat_is_eq(_kind_0, 2);
  const _one_0 = $$orb(_invalid_0, $$orb(_pua_0, _resolved_0));
  const _clash_0 = $$orb($$andb(_invalid_0, _pua_0), $$orb($$andb(_invalid_0, _resolved_0), $$andb(_pua_0, _resolved_0)));
  return $andb(_one_0, $$notb(_clash_0));
}

function $cell_ctype(_kind_0) {
  return $Bool_pick($$Nat_is_eq(_kind_0, 0), 0, $$Bool_pick($$Nat_is_eq(_kind_0, 1), 0, 1));
}

function $missing_column() {
  return 0;
}

function $source_column_primary(_modern_0) {
  return $Bool_pick(_modern_0, 15, 10);
}

function $source_column_notes(_modern_0) {
  return $Bool_pick(_modern_0, $$missing_column(), 11);
}

function $pick_source_column(_modern_0, _primary_0) {
  if (_primary_0) {
    return $source_column_primary(_modern_0);
  } else {
    return $source_column_notes(_modern_0);
  }
}

function $definition_source_column(_row_len_0, _source_0) {
  return $pick_source_column($$Nat_is_le(18, _row_len_0), $$Nat_is_eq(_source_0, 0));
}

function $modern_columns_ok(_modern_0) {
  if (!_modern_0) {
    return true;
  } else {
    const _primary_0 = $$source_column_primary(true);
    const _notes_0 = $$source_column_notes(true);
    return $andb($$notb($$Nat_is_eq(_primary_0, 16)), $$notb($$Nat_is_eq(_notes_0, 16)));
  }
}

function $modern_never_selects_16(_row_len_0) {
  return $modern_columns_ok($$Nat_is_le(18, _row_len_0));
}

function $modern_rows_never_select_16(_rows_0) {
  if (_rows_0.$ === "Nil") {
    return true;
  } else {
    const _n_0 = _rows_0["head"];
    const _rest_0 = _rows_0["tail"];
    return $andb($$modern_never_selects_16(_n_0), $$modern_rows_never_select_16(_rest_0));
  }
}

function $prefix_len(_units_0) {
  if (_units_0.$ === "Nil") {
    return 0;
  } else {
    const _h_0 = _units_0["head"];
    const _t_0 = _units_0["tail"];
    if (_t_0.$ === "Nil") {
      return 1;
    } else {
      return $Bool_pick($$is_high(_h_0), 2, 1);
    }
  }
}

function $decode_units(_h_0, _t_0) {
  if (_t_0.$ === "Nil") {
    return _h_0;
  } else {
    const _lo_0 = _t_0["head"];
    const _pair_0 = $$andb($$is_high(_h_0), $$is_low(_lo_0));
    const _x_0 = (55296 );
    const _high_0 = (_h_0 < _x_0 ? 0 : _h_0 - _x_0);
    const _x_1 = (56320 );
    const _low_0 = (_lo_0 < _x_1 ? 0 : _lo_0 - _x_1);
    const _x_2 = (1024 );
    const _x_3 = nat_chk(_high_0 * _x_2);
    const _x_4 = nat_chk(_x_3 + _low_0);
    const _x_5 = (65536 );
    return $Bool_pick(_pair_0, nat_chk(_x_4 + _x_5), _h_0);
  }
}

function $decode_scalar(_units_0) {
  if (_units_0.$ === "Nil") {
    return 0;
  } else {
    const _h_0 = _units_0["head"];
    const _t_0 = _units_0["tail"];
    return $decode_units(_h_0, _t_0);
  }
}

function $compare_choice(_same_0, _less_0, _rec_0) {
  if (_same_0) {
    return _rec_0;
  } else {
    return $Bool_pick(_less_0, 2, 1);
  }
}

function $compare_units($0, $1, $2, $3) {
  for (;;) {
    {
      const _a_0 = $0;
      const _a_skip_0 = $1;
      const _b_0 = $2;
      const _b_skip_0 = $3;
      if (_a_0.$ === "Nil") {
        if (_b_0.$ === "Nil") {
          return 0;
        } else {
          const _bt_0 = _b_0["tail"];
          if (_b_skip_0) {
            $0 = {$: "Nil"};
            $1 = _a_skip_0;
            $2 = _bt_0;
            $3 = false;
            continue;
          } else {
            return 2;
          }
        }
      } else {
        const _ah_0 = _a_0["head"];
        const _at_0 = _a_0["tail"];
        if (_a_skip_0) {
          $0 = _at_0;
          $1 = false;
          $2 = _b_0;
          $3 = _b_skip_0;
          continue;
        } else {
          if (_b_0.$ === "Nil") {
            return 1;
          } else {
            const _bh_0 = _b_0["head"];
            const _bt_1 = _b_0["tail"];
            if (_b_skip_0) {
              $0 = {$: "Con", "head": _ah_0, "tail": _at_0};
              $1 = false;
              $2 = _bt_1;
              $3 = false;
              continue;
            } else {
              const _ac_0 = $$decode_units(_ah_0, _at_0);
              const _bc_0 = $$decode_units(_bh_0, _bt_1);
              return $compare_choice($$Nat_is_eq(_ac_0, _bc_0), (_ac_0 < _bc_0), $$compare_units(_at_0, $$pair_at({$: "Con", "head": _ah_0, "tail": _at_0}), _bt_1, $$pair_at({$: "Con", "head": _bh_0, "tail": _bt_1})));
            }
          }
        }
      }
    }
  }
}

function $codepoint_compare(_a_0, _b_0) {
  return $compare_units(_a_0, false, _b_0, false);
}

function $list_has(_xs_0, _want_0) {
  if (_xs_0.$ === "Nil") {
    return false;
  } else {
    const _h_0 = _xs_0["head"];
    const _t_0 = _xs_0["tail"];
    return $Bool_pick($$Nat_is_eq(_h_0, _want_0), true, $$list_has(_t_0, _want_0));
  }
}

function $find_keep(_cp_0, _rest_0, _keep_0) {
  if (_keep_0) {
    return {$: "Con", "head": _cp_0, "tail": _rest_0};
  } else {
    return _rest_0;
  }
}

function $find_seen(_cp_0, _seen_0, _keep_0) {
  if (_keep_0) {
    return {$: "Con", "head": _cp_0, "tail": _seen_0};
  } else {
    return _seen_0;
  }
}

function $find_pua_go($0, $1, $2) {
  for (;;) {
    {
      const _units_0 = $0;
      const _skip_0 = $1;
      const _seen_0 = $2;
      if (_units_0.$ === "Nil") {
        return {$: "Nil"};
      } else {
        const _h_0 = _units_0["head"];
        const _t_0 = _units_0["tail"];
        if (_skip_0) {
          $0 = _t_0;
          $1 = false;
          $2 = _seen_0;
          continue;
        } else {
          const _pair_0 = $$pair_at({$: "Con", "head": _h_0, "tail": _t_0});
          const _cp_0 = $$decode_units(_h_0, _t_0);
          const _keep_0 = $$andb($$is_pua(_cp_0), $$notb($$list_has(_seen_0, _cp_0)));
          const _rest_0 = $$find_pua_go(_t_0, _pair_0, $$find_seen(_cp_0, _seen_0, _keep_0));
          return $find_keep(_cp_0, _rest_0, _keep_0);
        }
      }
    }
  }
}

function $find_pua(_units_0) {
  return $find_pua_go(_units_0, false, {$: "Nil"});
}

function $split_chunk_nonzero(_len_0, _parts_0, _zero_0) {
  if (_zero_0) {
    return 0;
  } else {
    const _x_0 = nat_chk(_len_0 + _parts_0);
    return $Nat_div((_x_0 < 1 ? 0 : _x_0 - 1), _parts_0);
  }
}

function $split_chunk_size(_len_0, _parts_0) {
  return $split_chunk_nonzero(_len_0, _parts_0, $$Nat_is_eq(_parts_0, 0));
}

function $unit_u16(_c_0) {
  return $Nat_is_le(_c_0, (65535 ));
}

function $all_u16(_units_0) {
  if (_units_0.$ === "Nil") {
    return true;
  } else {
    const _h_0 = _units_0["head"];
    const _t_0 = _units_0["tail"];
    return $andb($$unit_u16(_h_0), $$all_u16(_t_0));
  }
}

function $all_pua(_xs_0) {
  if (_xs_0.$ === "Nil") {
    return true;
  } else {
    const _h_0 = _xs_0["head"];
    const _t_0 = _xs_0["tail"];
    return $andb($$is_pua(_h_0), $$all_pua(_t_0));
  }
}

function $list_len(_units_0) {
  if (_units_0.$ === "Nil") {
    return 0;
  } else {
    const _t_0 = _units_0["tail"];
    return nat_chk($$list_len(_t_0) + 1);
  }
}

function $gap_extra($0, $1, $2) {
  for (;;) {
    {
      const _a_0 = $0;
      const _b_0 = $1;
      const _skip_0 = $2;
      if (_a_0.$ === "Nil") {
        return 0;
      } else {
        const _ah_0 = _a_0["head"];
        const _at_0 = _a_0["tail"];
        if (_b_0.$ === "Nil") {
          return $list_len(_at_0);
        } else {
          const _bh_0 = _b_0["head"];
          const _bt_0 = _b_0["tail"];
          if (_skip_0) {
            $0 = _at_0;
            $1 = _bt_0;
            $2 = false;
            continue;
          } else {
            const _ac_0 = $$decode_units(_ah_0, _at_0);
            const _bc_0 = $$decode_units(_bh_0, _bt_0);
            const _x_0 = nat_chk(_bc_0 + 1);
            return $Bool_pick($$Nat_is_eq(_ac_0, _bc_0), $$gap_extra(_at_0, _bt_0, $$pair_at({$: "Con", "head": _ah_0, "tail": _at_0})), (_ac_0 < _x_0 ? 0 : _ac_0 - _x_0));
          }
        }
      }
    }
  }
}

function $difference(_order_0, _a_0, _b_0) {
  if (_order_0 == 0) {
    return {$: "Same"};
  } else if (_order_0 == 1) {
    return {$: "Greater", "extra": $$gap_extra(_a_0, _b_0, false)};
  } else {
    return {$: "Smaller", "extra": $$gap_extra(_b_0, _a_0, false)};
  }
}

function $compare_delta(_a_0, _b_0) {
  return $difference($$codepoint_compare(_a_0, _b_0), _a_0, _b_0);
}

function $negate_delta(_delta_0) {
  if (_delta_0.$ === "Same") {
    return {$: "Same"};
  } else if (_delta_0.$ === "Greater") {
    const _n_0 = _delta_0["extra"];
    return {$: "Smaller", "extra": _n_0};
  } else {
    const _n_1 = _delta_0["extra"];
    return {$: "Greater", "extra": _n_1};
  }
}

function $list_eq(_a_0, _b_0) {
  if (_a_0.$ === "Nil") {
    if (_b_0.$ === "Nil") {
      return true;
    } else {
      return false;
    }
  } else {
    const _ah_0 = _a_0["head"];
    const _at_0 = _a_0["tail"];
    if (_b_0.$ === "Nil") {
      return false;
    } else {
      const _bh_0 = _b_0["head"];
      const _bt_0 = _b_0["tail"];
      return $andb($$Nat_is_eq(_ah_0, _bh_0), $$list_eq(_at_0, _bt_0));
    }
  }
}

function $nodup(_xs_0) {
  if (_xs_0.$ === "Nil") {
    return true;
  } else {
    const _h_0 = _xs_0["head"];
    const _t_0 = _xs_0["tail"];
    return $andb($$notb($$list_has(_t_0, _h_0)), $$nodup(_t_0));
  }
}

function $prefix_len_ok(_units_0) {
  if (_units_0.$ === "Nil") {
    return true;
  } else {
    const __0 = _units_0["head"];
    const __1 = _units_0["tail"];
    return $andb($$Nat_is_le(1, $$prefix_len({$: "Con", "head": __0, "tail": __1})), $$Nat_is_le($$prefix_len({$: "Con", "head": __0, "tail": __1}), 2));
  }
}

function $filename_len_ok(_units_0) {
  return $Nat_is_le($$list_len($$filename_units(_units_0)), $$list_len(_units_0));
}

function $is_pua_range(_cp_0) {
  const _bmp_0 = $$andb($$Nat_is_le((57344 ), _cp_0), $$Nat_is_le(_cp_0, (63743 )));
  const _p15_0 = $$andb($$Nat_is_le((983040 ), _cp_0), $$Nat_is_le(_cp_0, (1048573 )));
  const _p16_0 = $$andb($$Nat_is_le((1048576 ), _cp_0), $$Nat_is_le(_cp_0, (1114109 )));
  return $orb(_bmp_0, $$orb(_p15_0, _p16_0));
}

function $reverse_xref_id(_units_0) {
  return _units_0;
}

function $reverse_xref_word(_units_0) {
  return _units_0;
}

function $reverse_units($0, $1) {
  for (;;) {
    {
      const _xs_0 = $0;
      const _acc_0 = $1;
      if (_xs_0.$ === "Nil") {
        return _acc_0;
      } else {
        const _h_0 = _xs_0["head"];
        const _t_0 = _xs_0["tail"];
        $0 = _t_0;
        $1 = {$: "Con", "head": _h_0, "tail": _acc_0};
        continue;
      }
    }
  }
}

function $reverse_fields($0, $1) {
  for (;;) {
    {
      const _xs_0 = $0;
      const _acc_0 = $1;
      if (_xs_0.$ === "Nil") {
        return _acc_0;
      } else {
        const _h_0 = _xs_0["head"];
        const _t_0 = _xs_0["tail"];
        $0 = _t_0;
        $1 = {$: "Con", "head": $$reverse_units(_h_0, {$: "Nil"}), "tail": _acc_0};
        continue;
      }
    }
  }
}

function $csv_separator(_h_0, _quoted_0) {
  return $andb($$notb(_quoted_0), $$Nat_is_eq(_h_0, 44));
}

function $csv_push(_sep_0, _cur_0, _fields_0) {
  return $Bool_pick(_sep_0, {$: "Con", "head": _cur_0, "tail": _fields_0}, _fields_0);
}

function $csv_current(_h_0, _quoted_0, _closed_0, _cur_0) {
  const _keep_0 = $$orb($$notb($$Nat_is_eq(_h_0, 34)), _closed_0);
  return $Bool_pick($$csv_separator(_h_0, _quoted_0), {$: "Nil"}, $$Bool_pick(_keep_0, {$: "Con", "head": _h_0, "tail": _cur_0}, _cur_0));
}

function $parse_csv_go($0, $1, $2, $3, $4) {
  for (;;) {
    {
      const _units_0 = $0;
      const _quoted_0 = $1;
      const _closed_0 = $2;
      const _cur_0 = $3;
      const _fields_0 = $4;
      if (_units_0.$ === "Nil") {
        return $reverse_fields({$: "Con", "head": _cur_0, "tail": _fields_0}, {$: "Nil"});
      } else {
        const _h_0 = _units_0["head"];
        const _t_0 = _units_0["tail"];
        const _quote_0 = $$Nat_is_eq(_h_0, 34);
        $0 = _t_0;
        $1 = $$Bool_pick(_quote_0, $$notb(_quoted_0), _quoted_0);
        $2 = $$andb(_quoted_0, _quote_0);
        $3 = $$csv_current(_h_0, _quoted_0, _closed_0, _cur_0);
        $4 = $$csv_push($$csv_separator(_h_0, _quoted_0), _cur_0, _fields_0);
        continue;
      }
    }
  }
}

function $parse_csv_line(_units_0) {
  return $parse_csv_go(_units_0, false, false, {$: "Nil"}, {$: "Nil"});
}

function $field_count(_fields_0) {
  if (_fields_0.$ === "Nil") {
    return 0;
  } else {
    const _t_0 = _fields_0["tail"];
    return nat_chk($$field_count(_t_0) + 1);
  }
}

function $csv_field_count(_units_0) {
  return $field_count($$parse_csv_line(_units_0));
}

function $csv_bounds_ok(_units_0) {
  const _n_0 = $$csv_field_count(_units_0);
  return $andb($$Nat_is_le(1, _n_0), $$Nat_is_le(_n_0, nat_chk($$list_len(_units_0) + 1)));
}

function $split_chunk_count_go(_len_0, _size_0, _empty_0, _zero_size_0) {
  if (_empty_0) {
    return 0;
  } else {
    if (_zero_size_0) {
      return 0;
    } else {
      const _x_0 = nat_chk(_len_0 + _size_0);
      return $Nat_div((_x_0 < 1 ? 0 : _x_0 - 1), _size_0);
    }
  }
}

function $split_chunk_count(_len_0, _parts_0) {
  const _size_0 = $$split_chunk_size(_len_0, _parts_0);
  return $split_chunk_count_go(_len_0, _size_0, $$Nat_is_eq(_len_0, 0), $$Nat_is_eq(_size_0, 0));
}

function $split_count_ok_go(_len_0, _parts_0, _empty_0) {
  if (_empty_0) {
    return $Nat_is_eq($$split_chunk_count(_len_0, _parts_0), 0);
  } else {
    return $andb($$Nat_is_le(1, $$split_chunk_count(_len_0, _parts_0)), $$Nat_is_le($$split_chunk_count(_len_0, _parts_0), _parts_0));
  }
}

function $split_count_ok(_len_0, _parts_0) {
  return $split_count_ok_go(_len_0, _parts_0, $$Nat_is_eq(_len_0, 0));
}

function $compare_lt(_a_0, _b_0) {
  return $Nat_is_eq($$codepoint_compare(_a_0, _b_0), 2);
}

function $compare_gt(_a_0, _b_0) {
  return $Nat_is_eq($$codepoint_compare(_a_0, _b_0), 1);
}

function $compare_le(_a_0, _b_0) {
  return $notb($$compare_gt(_a_0, _b_0));
}

function $Bool_pick(_c_0, _a_0, _b_0) {
  if (!_c_0) {
    return _b_0;
  } else {
    return _a_0;
  }
}

function $Nat_is_le(_a_0, _b_0) {
  return $Cmp_is_le(cmp_new(_a_0, _b_0));
}

function $Nat_mod(_a_0, _b_0) {
  return $Nat_mod_go(nat_divmod(_a_0, _b_0));
}

function $Nat_is_eq(_a_0, _b_0) {
  return $Cmp_is_eq(cmp_new(_a_0, _b_0));
}

function $Nat_div(_a_0, _b_0) {
  return $Nat_div_go(nat_divmod(_a_0, _b_0));
}

function $Cmp_is_le(_c_0) {
  if (_c_0.$ === "GT") {
    return false;
  } else {
    return true;
  }
}

function $Nat_mod_go(_p_0) {
  const _r_0 = _p_0["snd"];
  return _r_0;
}

function $Cmp_is_eq(_c_0) {
  if (_c_0.$ === "EQ") {
    return true;
  } else {
    return false;
  }
}

function $Nat_div_go(_p_0) {
  const _q_0 = _p_0["fst"];
  return _q_0;
}

const $$Nat_is_le = $Nat_is_le;
const $$is_high = $is_high;
const $$is_low = $is_low;
const $$andb = $andb;
const $$Nat_mod = $Nat_mod;
const $$count_units = $count_units;
const $$Bool_pick = $Bool_pick;
const $$first_code_unit = $first_code_unit;
const $$bucket_of_title = $bucket_of_title;
const $$bucket_limit = $bucket_limit;
const $$bucket_in_range = $bucket_in_range;
const $$buckets_in_range = $buckets_in_range;
const $$Nat_is_eq = $Nat_is_eq;
const $$orb = $orb;
const $$filename_units = $filename_units;
const $$notb = $notb;
const $$filename_clean = $filename_clean;
const $$is_hex = $is_hex;
const $$is_tag_tail = $is_tag_tail;
const $$is_ids = $is_ids;
const $$tag_here = $tag_here;
const $$skip_token = $skip_token;
const $$skip_here = $skip_here;
const $$is_surrogate = $is_surrogate;
const $$scalar_if_not_surrogate = $scalar_if_not_surrogate;
const $$is_pua = $is_pua;
const $$is_unicode_scalar = $is_unicode_scalar;
const $$classify_hex = $classify_hex;
const $$missing_column = $missing_column;
const $$source_column_primary = $source_column_primary;
const $$source_column_notes = $source_column_notes;
const $$modern_never_selects_16 = $modern_never_selects_16;
const $$modern_rows_never_select_16 = $modern_rows_never_select_16;
const $$decode_units = $decode_units;
const $$pair_at = $pair_at;
const $$compare_units = $compare_units;
const $$list_has = $list_has;
const $$find_seen = $find_seen;
const $$find_pua_go = $find_pua_go;
const $$unit_u16 = $unit_u16;
const $$all_u16 = $all_u16;
const $$all_pua = $all_pua;
const $$list_len = $list_len;
const $$gap_extra = $gap_extra;
const $$codepoint_compare = $codepoint_compare;
const $$list_eq = $list_eq;
const $$nodup = $nodup;
const $$prefix_len = $prefix_len;
const $$reverse_units = $reverse_units;
const $$csv_separator = $csv_separator;
const $$csv_current = $csv_current;
const $$csv_push = $csv_push;
const $$field_count = $field_count;
const $$parse_csv_line = $parse_csv_line;
const $$csv_field_count = $csv_field_count;
const $$split_chunk_size = $split_chunk_size;
const $$split_chunk_count = $split_chunk_count;
const $$compare_gt = $compare_gt;export default {
  "andb": run_lib((a0,a1) => run_loop($andb(a0,a1)), 2),
  "orb": run_lib((a0,a1) => run_loop($orb(a0,a1)), 2),
  "notb": run_lib((a0) => run_loop($notb(a0)), 1),
  "is_high": run_lib((a0) => run_loop($is_high(nat_in(a0))), 1),
  "is_low": run_lib((a0) => run_loop($is_low(nat_in(a0))), 1),
  "pair_at": run_lib((a0) => run_loop($pair_at(a0)), 1),
  "first_code_unit": run_lib((a0) => run_loop($first_code_unit(a0)), 1),
  "count_units": run_lib((a0,a1) => run_loop($count_units(a0,a1)), 2),
  "codepoint_count": run_lib((a0) => run_loop($codepoint_count(a0)), 1),
  "bucket_index": run_lib((a0,a1) => run_loop($bucket_index(nat_in(a0),a1)), 2),
  "bucket_of_title": run_lib((a0,a1) => run_loop($bucket_of_title(a0,a1)), 2),
  "bucket_limit": run_lib((a0) => run_loop($bucket_limit(a0)), 1),
  "bucket_in_range": run_lib((a0,a1) => run_loop($bucket_in_range(a0,a1)), 2),
  "buckets_in_range": run_lib((a0,a1) => run_loop($buckets_in_range(a0,a1)), 2),
  "filename_units": run_lib((a0) => run_loop($filename_units(a0)), 1),
  "filename_clean": run_lib((a0) => run_loop($filename_clean(a0)), 1),
  "filename_units_clean": run_lib((a0) => run_loop($filename_units_clean(a0)), 1),
  "is_hex": run_lib((a0) => run_loop($is_hex(nat_in(a0))), 1),
  "is_ids": run_lib((a0) => run_loop($is_ids(nat_in(a0))), 1),
  "is_tag_tail": run_lib((a0) => run_loop($is_tag_tail(nat_in(a0))), 1),
  "skip_token": run_lib((a0) => run_loop($skip_token(a0)), 1),
  "tag_here": run_lib((a0,a1) => run_loop($tag_here(nat_in(a0),a1)), 2),
  "skip_here": run_lib((a0) => run_loop($skip_here(a0)), 1),
  "skip_scan": run_lib((a0,a1) => run_loop($skip_scan(a0,a1)), 2),
  "is_skipped_title": run_lib((a0) => run_loop($is_skipped_title(a0)), 1),
  "is_pua": run_lib((a0) => run_loop($is_pua(nat_in(a0))), 1),
  "is_surrogate": run_lib((a0) => run_loop($is_surrogate(nat_in(a0))), 1),
  "scalar_if_not_surrogate": run_lib((a0) => run_loop($scalar_if_not_surrogate(a0)), 1),
  "is_unicode_scalar": run_lib((a0) => run_loop($is_unicode_scalar(nat_in(a0))), 1),
  "classify_scalar": run_lib((a0,a1) => run_loop($classify_scalar(nat_in(a0),a1)), 2),
  "classify_hex": run_lib((a0) => run_loop($classify_hex(nat_in(a0))), 1),
  "classify_exclusive": run_lib((a0) => run_loop($classify_exclusive(nat_in(a0))), 1),
  "cell_ctype": run_lib((a0) => run_loop($cell_ctype(nat_in(a0))), 1),
  "missing_column": run_lib(() => run_loop($missing_column()), 0),
  "source_column_primary": run_lib((a0) => run_loop($source_column_primary(a0)), 1),
  "source_column_notes": run_lib((a0) => run_loop($source_column_notes(a0)), 1),
  "pick_source_column": run_lib((a0,a1) => run_loop($pick_source_column(a0,a1)), 2),
  "definition_source_column": run_lib((a0,a1) => run_loop($definition_source_column(nat_in(a0),nat_in(a1))), 2),
  "modern_columns_ok": run_lib((a0) => run_loop($modern_columns_ok(a0)), 1),
  "modern_never_selects_16": run_lib((a0) => run_loop($modern_never_selects_16(nat_in(a0))), 1),
  "modern_rows_never_select_16": run_lib((a0) => run_loop($modern_rows_never_select_16(a0)), 1),
  "prefix_len": run_lib((a0) => run_loop($prefix_len(a0)), 1),
  "decode_units": run_lib((a0,a1) => run_loop($decode_units(nat_in(a0),a1)), 2),
  "decode_scalar": run_lib((a0) => run_loop($decode_scalar(a0)), 1),
  "compare_choice": run_lib((a0,a1,a2) => run_loop($compare_choice(a0,a1,nat_in(a2))), 3),
  "compare_units": run_lib((a0,a1,a2,a3) => run_loop($compare_units(a0,a1,a2,a3)), 4),
  "codepoint_compare": run_lib((a0,a1) => run_loop($codepoint_compare(a0,a1)), 2),
  "list_has": run_lib((a0,a1) => run_loop($list_has(a0,nat_in(a1))), 2),
  "find_keep": run_lib((a0,a1,a2) => run_loop($find_keep(nat_in(a0),a1,a2)), 3),
  "find_seen": run_lib((a0,a1,a2) => run_loop($find_seen(nat_in(a0),a1,a2)), 3),
  "find_pua_go": run_lib((a0,a1,a2) => run_loop($find_pua_go(a0,a1,a2)), 3),
  "find_pua": run_lib((a0) => run_loop($find_pua(a0)), 1),
  "split_chunk_nonzero": run_lib((a0,a1,a2) => run_loop($split_chunk_nonzero(nat_in(a0),nat_in(a1),a2)), 3),
  "split_chunk_size": run_lib((a0,a1) => run_loop($split_chunk_size(nat_in(a0),nat_in(a1))), 2),
  "unit_u16": run_lib((a0) => run_loop($unit_u16(nat_in(a0))), 1),
  "all_u16": run_lib((a0) => run_loop($all_u16(a0)), 1),
  "all_pua": run_lib((a0) => run_loop($all_pua(a0)), 1),
  "list_len": run_lib((a0) => run_loop($list_len(a0)), 1),
  "gap_extra": run_lib((a0,a1,a2) => run_loop($gap_extra(a0,a1,a2)), 3),
  "difference": run_lib((a0,a1,a2) => run_loop($difference(nat_in(a0),a1,a2)), 3),
  "compare_delta": run_lib((a0,a1) => run_loop($compare_delta(a0,a1)), 2),
  "negate_delta": run_lib((a0) => run_loop($negate_delta(a0)), 1),
  "list_eq": run_lib((a0,a1) => run_loop($list_eq(a0,a1)), 2),
  "nodup": run_lib((a0) => run_loop($nodup(a0)), 1),
  "prefix_len_ok": run_lib((a0) => run_loop($prefix_len_ok(a0)), 1),
  "filename_len_ok": run_lib((a0) => run_loop($filename_len_ok(a0)), 1),
  "is_pua_range": run_lib((a0) => run_loop($is_pua_range(nat_in(a0))), 1),
  "reverse_xref_id": run_lib((a0) => run_loop($reverse_xref_id(a0)), 1),
  "reverse_xref_word": run_lib((a0) => run_loop($reverse_xref_word(a0)), 1),
  "reverse_units": run_lib((a0,a1) => run_loop($reverse_units(a0,a1)), 2),
  "reverse_fields": run_lib((a0,a1) => run_loop($reverse_fields(a0,a1)), 2),
  "csv_separator": run_lib((a0,a1) => run_loop($csv_separator(nat_in(a0),a1)), 2),
  "csv_push": run_lib((a0,a1,a2) => run_loop($csv_push(a0,a1,a2)), 3),
  "csv_current": run_lib((a0,a1,a2,a3) => run_loop($csv_current(nat_in(a0),a1,a2,a3)), 4),
  "parse_csv_go": run_lib((a0,a1,a2,a3,a4) => run_loop($parse_csv_go(a0,a1,a2,a3,a4)), 5),
  "parse_csv_line": run_lib((a0) => run_loop($parse_csv_line(a0)), 1),
  "field_count": run_lib((a0) => run_loop($field_count(a0)), 1),
  "csv_field_count": run_lib((a0) => run_loop($csv_field_count(a0)), 1),
  "csv_bounds_ok": run_lib((a0) => run_loop($csv_bounds_ok(a0)), 1),
  "split_chunk_count_go": run_lib((a0,a1,a2,a3) => run_loop($split_chunk_count_go(nat_in(a0),nat_in(a1),a2,a3)), 4),
  "split_chunk_count": run_lib((a0,a1) => run_loop($split_chunk_count(nat_in(a0),nat_in(a1))), 2),
  "split_count_ok_go": run_lib((a0,a1,a2) => run_loop($split_count_ok_go(nat_in(a0),nat_in(a1),a2)), 3),
  "split_count_ok": run_lib((a0,a1) => run_loop($split_count_ok(nat_in(a0),nat_in(a1))), 2),
  "compare_lt": run_lib((a0,a1) => run_loop($compare_lt(a0,a1)), 2),
  "compare_gt": run_lib((a0,a1) => run_loop($compare_gt(a0,a1)), 2),
  "compare_le": run_lib((a0,a1) => run_loop($compare_le(a0,a1)), 2),
};
