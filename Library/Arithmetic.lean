/-
Copyright (c) 2026 Your Name. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Your Name
-/
import VersoBlueprint
import Mathlib.Data.Nat.Basic

/-!
# Arithmetic

Minimal starter formalization aligned with `Blueprint.Arithmetic`.
-/

namespace Library

@[blueprint "def-even", nolint docBlame]
def IsEven (n : ℕ) : Prop :=
  ∃ k : ℕ, n = 2 * k

@[blueprint "thm-even-add", nolint docBlame]
theorem isEven_add {m n : ℕ} (hm : IsEven m) (hn : IsEven n) : IsEven (m + n) := by
  rcases hm with ⟨a, rfl⟩
  rcases hn with ⟨b, rfl⟩
  exact ⟨a + b, by omega⟩

end Library
