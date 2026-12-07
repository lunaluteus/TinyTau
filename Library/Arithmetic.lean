/-
Copyright (c) 2026 Your Name. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Your Name
-/
module

public import Mathlib.Data.Nat.Basic

/-!
# Arithmetic

Minimal starter formalization aligned with `Blueprint.Arithmetic`.
-/

namespace Library

/-- A natural number `n` is even if `n = 2 * k` for some `k`. -/
public def IsEven (n : ℕ) : Prop :=
  ∃ k : ℕ, n = 2 * k

/-- The sum of two even natural numbers is even. -/
public theorem isEven_add {m n : ℕ} (hm : IsEven m) (hn : IsEven n) : IsEven (m + n) := by
  rcases hm with ⟨a, rfl⟩
  rcases hn with ⟨b, rfl⟩
  exact ⟨a + b, by omega⟩

end Library
