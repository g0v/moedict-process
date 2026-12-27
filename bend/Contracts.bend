import Base
import ./kernel.bend as K

# Host refinement laws. A JS string is a list of UTF-16 units; a trie
# insertion takes the prefix and may overwrite an earlier value for it.
def take_units(n: Nat, xs: List<&2, Nat>) -> List<&2, Nat>:
  match n:
    case 0n:
      Nil{}
    case 1n+p:
      match xs:
        case Nil{}:
          Nil{}
        case Con{h, t}:
          h <> take_units(p, t)

def prefix_key(+xs: List<&2, Nat>) -> List<&2, Nat>:
  take_units(K.prefix_len(xs), xs)

def trie_keys(rows: List<&2, List<&2, Nat>>) -> List<&2, List<&2, Nat>>:
  match rows:
    case Nil{}:
      Nil{}
    case Con{xs, rest}:
      match xs:
        case Nil{}:
          trie_keys(rest)
        case Con{h, t}:
          prefix_key(h <> t) <> trie_keys(rest)

def widths_ok(keys: List<&2, List<&2, Nat>>) -> Bool:
  match keys:
    case Nil{}:
      True{}
    case Con{+key, rest}:
      +n = K.list_len(key)
      K.andb(K.andb(Nat.is_le(1n, n), Nat.is_le(n, 2n)), widths_ok(rest))

law trie_keys_bounded:
  for rows: List<&2, List<&2, Nat>>
  {widths_ok(trie_keys(rows)) == True{} : Bool}

law scalar_range:
  for +cp: Nat
  {K.is_unicode_scalar(cp) == K.andb(Nat.is_le(cp, 1114111n), K.notb(K.andb(Nat.is_le(55296n, cp), Nat.is_le(cp, 57343n)))) : Bool}

# The old classification contract said PUA iff the point is in a PUA
# range, without assuming in advance that it is a Unicode scalar.
law private_use_iff:
  for +cp: Nat
  {Nat.is_eq(K.classify_hex(cp), 1n) == K.is_pua_range(cp) : Bool}
