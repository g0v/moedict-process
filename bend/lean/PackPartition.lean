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

def asText (s : String) : Text :=
  s.toList.foldr (fun c t => Text.SCon c.val t) Text.SNil

example : asText "&4364_.gif;" = literal_value_0 := by rfl
example : '䍤'.toNat = 17252 := by rfl

theorem marker_eq_sound (a b : Text) (h : String_eq a b = true) : a = b := by
  induction a generalizing b with
  | SNil => cases b <;> simp_all [String_eq]
  | SCon x xs ih =>
    cases b with
    | SNil => simp [String_eq] at h
    | SCon y ys =>
      cases e : Char_is_eq x y with
      | false => simp [String_eq, e] at h
      | true =>
        have xy : x = y := UInt32.toNat_inj.mp (Nat.eq_of_beq_eq_true e)
        simp [String_eq, e] at h
        rw [xy, ih ys h]

def markerHit (s : Text) (reviewed : Bool) : Nat :=
  if marker_lookup s reviewed = 0 then 0 else 1

theorem marker_exact (s : Text) (reviewed : Bool) :
    markerHit s reviewed = if reviewed && String_eq s literal_value_0 then 1 else 0 := by
  cases reviewed with
  | false => simp [markerHit, law_outside_citation]
  | true =>
    cases e : String_eq s literal_value_0 with
    | false => simp [markerHit, law_otherwise_keep s e]
    | true =>
      have hs := marker_eq_sound _ _ e
      subst s
      simp [markerHit, law_verified]

/-- Index occurrences, not distinct markers: two mentions may share a title and field. -/
theorem markers_by_bucket {ι : Type} (rows : Finset ι) (title : ι → List Nat)
    (mandarin : Bool) (token : ι → Text) (reviewed : ι → Bool) :
    (∑ b ∈ Finset.range (bucket_limit mandarin),
      ∑ i ∈ rows with bucket_of_title (title i) mandarin = b, markerHit (token i) (reviewed i)) =
    ∑ i ∈ rows, if reviewed i && String_eq (token i) literal_value_0 then 1 else 0 := by
  rw [pack_buckets_sum rows title mandarin (fun i => markerHit (token i) (reviewed i))]
  exact Finset.sum_congr rfl (fun i _ => marker_exact (token i) (reviewed i))

#print axioms marker_eq_sound
#print axioms marker_exact
#print axioms markers_by_bucket
