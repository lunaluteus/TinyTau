import TinyTauBlueprint.Markup

open Verso.Genre Verso.Genre.Manual Informal TinyTauBlueprint

set_option tinytau.anchorPrefix "reading.json#"

#doc (Manual) "Reading notes" =>
%%%
tag := "reading.json#"
%%%

Read {bpref "lem-zero"}[the right identity lemma] and {ref "notes.json#sec-addition"}[the addition section]. See {ref "notes.json#"}[the full arithmetic chapter] for context. The bibliography includes Euclid ({ref "reading.json#ref-euclid" (domain := pandocAnchor)}[1908]).[^1]

::::div "refs" +references +«csl-bib-body» +«hanging-indent»
:::div "ref-euclid" +«csl-entry»
Euclid. 1908. _Elements_. Cambridge University Press.
:::
::::

[^1]: The {ref "notes.json#sec-addition"}[arithmetic section] fixes the notation used in these notes.
