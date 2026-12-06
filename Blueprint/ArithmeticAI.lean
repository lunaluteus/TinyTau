import PandocVerso
import Blueprint.Arithmetic
import Library.Arithmetic

blueprint_attach "def-even" (lean := Library.IsEven)
blueprint_attach "thm-even-add" (lean := Library.isEven_add)
