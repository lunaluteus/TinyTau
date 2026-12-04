import TinyTauBlueprint.Markup

open Verso.Genre Verso.Genre.Manual Informal TinyTauBlueprint

set_option tinytau.anchorPrefix "notes.json#"

#doc (Manual) "Arithmetic" =>
%%%
tag := "notes.json#"
%%%

# Addition
%%%
tag := "notes.json#sec-addition"
%%%

:::definition "def-zero"
Zero is the smallest natural number.
:::

:::lemma_ "lem-zero"
{span +«theorem-title»}[*Lemma 1 (Right identity with _zero_)*] For every natural number $`n`, $`n + 0 = n`.
:::

:::theorem "thm-successor"
For every natural number $`n`, $`n + 1` is its successor.
:::

:::proof "thm-successor"
This follows from the recursive definition of addition.
:::

:::proposition "prp-two"
Two is the successor of one.
:::

:::proof "prp-two"
Evaluate the successor of one.
:::

:::corollary "cor-one"
One is the successor of zero.
:::

:::div "rem-reading" +proof +remark
{span +«proof-title»}[_Remark 1_.] See {bpref "lem-zero"}[Lemma 1] and {ref "notes.json#sec-addition"}[Section 1].
:::

- An _emphasized_ item.
- A *strongly marked* item.

![Two black points connected by a horizontal line.](/assets/points.svg)

:::table +header
*
  * Point
  * Count
*
  * The pair
  * 2
:::

See {ref "notes.json#fig-points" (domain := pandocAnchor)}[Figure 1] and {ref "notes.json#tbl-points" (domain := pandocAnchor)}[Table 1].
