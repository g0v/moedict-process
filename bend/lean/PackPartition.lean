import B2R
import Mathlib.Algebra.BigOperators.Group.Finset.Basic

/-!
`src/pack/pipeline.ts` puts every row in the bucket `bucket_of_title` names.
These theorems say that the numbered buckets lose no row and repeat none.

`B2R` is generated from `bend/kernel.bend` by `bun scripts/lean.mjs`. The names
used here choose which definitions and laws that script copies.
-/

open B2R

theorem bucket_mem_range (units : List Nat) (mandarin : Bool) :
    bucket_of_title units mandarin ∈ Finset.range (bucket_limit mandarin) := by
  have h := law_bucket_in_range units mandarin
  simpa [bucket_in_range] using h

/-- Adding any row weight bucket by bucket gives the total over all rows. -/
theorem pack_buckets_sum {ι M : Type*} [AddCommMonoid M]
    (rows : Finset ι) (title : ι → List Nat) (mandarin : Bool) (weight : ι → M) :
    (∑ b ∈ Finset.range (bucket_limit mandarin),
      ∑ i ∈ rows with bucket_of_title (title i) mandarin = b, weight i) =
      ∑ i ∈ rows, weight i :=
  Finset.sum_fiberwise_of_maps_to (fun i _ => bucket_mem_range (title i) mandarin) weight

/-- The buckets, joined in order, hold the input rows with the same multiplicities. -/
theorem pack_buckets_perm {α : Type*}
    (rows : List α) (title : α → List Nat) (mandarin : Bool) :
    ((List.range (bucket_limit mandarin)).flatMap fun b =>
      rows.filter fun r => bucket_of_title (title r) mandarin = b).Perm rows := by
  classical
  rw [List.perm_iff_count]
  intro r
  have in_bucket (b : Nat) :
      (rows.filter fun r => bucket_of_title (title r) mandarin = b).count r =
        if bucket_of_title (title r) mandarin = b then rows.count r else 0 := by
    split
    · next h => exact List.count_filter (by simpa using h)
    · next h => exact List.count_eq_zero.mpr (by simp [h])
  rw [List.count_flatMap]
  change (∑ b ∈ Finset.range (bucket_limit mandarin),
    (rows.filter fun r => bucket_of_title (title r) mandarin = b).count r) = rows.count r
  simp only [in_bucket]
  rw [Finset.sum_eq_single_of_mem _ (bucket_mem_range (title r) mandarin)
    (fun b _ other => ite_eq_right other.symm), ite_eq_left rfl]

#print axioms bucket_mem_range
#print axioms pack_buckets_sum
#print axioms pack_buckets_perm
