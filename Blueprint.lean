import TinyTauBlueprint
import VersoBlueprint.PreviewManifest

open Verso Doc
open Verso.Genre Manual

def main (args : List String) : IO UInt32 := do
  let staticFiles : System.FilePath := "TinyTauBlueprint/Chapters/static"
  let extraFiles := if ← staticFiles.pathExists then [(staticFiles, ".")] else []
  Informal.PreviewManifest.blueprintMainWithPreviewData
    (%doc TinyTauBlueprint.Book) args
    (extensionImpls := by exact extension_impls%)
    (config := {extraFiles})
