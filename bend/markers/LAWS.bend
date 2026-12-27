import Base
import ./kernel.bend as K

law verified:
  {K.marker_lookup("&4364_.gif;", True{}) == 17252n : Nat}

law unreviewed:
  {K.marker_lookup("&3898_.gif;", True{}) == 0n : Nat}

law otherwise_keep:
  for +s: String
  for miss: {String.eq(s, "&4364_.gif;") == False{} : Bool}
  {K.marker_lookup(s, True{}) == 0n : Nat}

law outside_citation:
  for s: String
  {K.marker_lookup(s, False{}) == 0n : Nat}
