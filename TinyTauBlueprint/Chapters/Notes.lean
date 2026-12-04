import TinyTauBlueprint.Markup

open Verso.Genre Verso.Genre.Manual Informal TinyTauBlueprint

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
{span "" "[[\"class\",\"theorem-title\"]]"}[*Lemma 1 (Right identity with _zero_)*] For every natural number $`n`, $`n + 0 = n`.
:::

::::theorem "thm-successor"
For every natural number $`n`, $`n + 1` is its successor.

:::div "" "[[\"class\",\"proof\"]]"
{span "" "[[\"class\",\"proof-title\"]]"}[_Proof_.] This follows from the recursive definition of addition.
:::
::::

:::proposition "prp-two"
Two is the successor of one.
:::

:::div "" "[[\"class\",\"proof\"]]"
{span "" "[[\"class\",\"proof-title\"]]"}[_Proof_.] Evaluate the successor of one.
:::

:::corollary "cor-one"
One is the successor of zero.
:::

:::div "notes.json#rem-reading" "[[\"class\",\"proof remark\"],[\"id\",\"rem-reading\"]]"
{span "" "[[\"class\",\"proof-title\"]]"}[_Remark 1_.] See {bpref "lem-zero"}[] and {ref "notes.json#sec-addition"}[Section {astSectionNumber "notes.json#sec-addition"}[1]].
:::

- An _emphasized_ item.
- A *strongly marked* item.

{astImage "/assets/points.svg" "Two black points connected by a horizontal line." "" "" "[[\"fig-alt\",\"Two black points connected by a horizontal line.\"],[\"width\",\"60%\"]]"}[]

::::astTableFormat "--"
:::table +header
*
  * Point
  * Count
*
  * The pair
  * 2
:::
::::

See {span "" "[]"}[Figure 1] and {span "" "[]"}[Table 1].
