import PandocVerso
import Blueprint.Arithmetic
import Library.Arithmetic

blueprint_attach "arithmetic-def-even" (lean := Library.IsEven)
blueprint_attach "arithmetic-thm-even-add" (lean := Library.isEven_add)
