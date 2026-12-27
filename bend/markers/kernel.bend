import Base

# The caller checks language, headword, reading, field and the exact citation.
# Never interpret an arbitrary marker stem as a hexadecimal code point.
def marker_lookup(+s: String, reviewed: Bool) -> Nat:
  Bool.pick(Nat, reviewed, Bool.pick(Nat, String.eq(s, "&4364_.gif;"), 17252n, 0n), 0n)
