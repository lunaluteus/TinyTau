import VersoBlueprint
import PandocVerso.Markup

open Verso.Genre Verso.Genre.Manual Informal PandocVerso

#doc (Manual) "Arithmetic" =>

A minimal placeholder blueprint demonstrating the TinyTau workflow.

:::definition "arithmetic-def-even"
{span +«theorem-title»}[*Definition 1 (Even natural number)*] A natural number $`n \in \mathbb{N}` is _even_ if there exists $`k \in \mathbb{N}` such that $`n = 2k`.
:::

:::theorem "arithmetic-thm-even-add"
{span +«theorem-title»}[*Theorem 1 (Sum of even numbers)*] If $`m, n \in \mathbb{N}` are even (see {span +«quarto-xref»}[{bpref "arithmetic-def-even"}[Definition 1]]), then $`m + n` is even.
:::

:::proof "arithmetic-thm-even-add"
{span +«proof-title»}[_Proof_. ]Write $`m = 2a` and $`n = 2b` for $`a, b \in \mathbb{N}`. Then $`m + n = 2(a + b)`, so $`m + n` is even.
:::
