import Base
import ./LAWS.bend as Laws
import ./kernel.bend as K

def Laws.verified():
  {==}

def Laws.unreviewed():
  {==}

def Laws.otherwise_keep(s, miss):
  %Equal.sym(Bool, String.eq(s, "&4364_.gif;"), False{}, miss) : {Bool.pick(Nat, _, 17252n, 0n) == 0n : Nat}
  {==}

def Laws.outside_citation(s):
  {==}
