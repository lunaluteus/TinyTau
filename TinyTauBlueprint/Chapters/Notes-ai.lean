import TinyTauBlueprint.Chapters.Notes

open Verso.Genre Informal

@[blueprint "def-zero"]
def blueprintZero : Nat := 0

@[blueprint "lem-zero"]
theorem rightIdentity (n : Nat) : n + blueprintZero = n := Nat.add_zero n

#doc (Manual) "Addition formalization" =>

:::proof "lem-zero"
Apply the right-identity law for natural numbers, expressed by the Lean declaration attached above.
:::
