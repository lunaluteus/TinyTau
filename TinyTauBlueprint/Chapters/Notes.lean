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
{span "" "[[\"class\",\"theorem-name\"]]"}[Right identity with _zero_]

For every natural number $`n`, $`n + 0 = n`.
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

:::div "notes.json#rem-reading" "[[\"class\",\"proof remark\"],[\"id\",\"rem-reading\"]]"
{span "" "[[\"class\",\"proof-title\"]]"}[_Remark 1_.] See {bpref "lem-zero"}[] and {ref "notes.json#sec-addition"}[Section {astSectionNumber "notes.json#sec-addition"}[1]].
:::

- An _emphasized_ item.
- A *strongly marked* item.

::::astFigure "notes.json#fig-points" "[[\"id\",\"fig-points\"]]"
{astImage "/assets/points.svg" "Two black points connected by a horizontal line." "" "" "[[\"fig-alt\",\"Two black points connected by a horizontal line.\"],[\"width\",\"60%\"]]"}[]

:::astFigureCaption
Two points
:::
::::

:::::div "notes.json#tbl-points" "[[\"id\",\"tbl-points\"]]"
::::astTableFormat "--"
Count of the displayed points

:::table +header
*
  * Point
  * Count
*
  * The pair
  * 2
:::
::::
:::::

See {ref "notes.json#fig-points" (domain := pandocAnchor)}[Figure 1] and {ref "notes.json#tbl-points" (domain := pandocAnchor)}[Table 1].
