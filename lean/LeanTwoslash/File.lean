import Lean.Elab.Frontend
import LeanTwoslash.Annotate

/-!
# Annotating a whole file

Elaborate a `.lean` file with info trees on, as `lean` would, and annotate all of it: the mode
for a site built ahead of time, which runs the extractor once per snippet file.
-/

namespace LeanTwoslash

open Lean Elab

/-- Elaborate `path` (imports resolve through `LEAN_PATH`) and annotate every byte of it. -/
def annotateFile (path : System.FilePath) : IO Annotation := do
  let input ← IO.FS.readFile path
  let inputCtx := Parser.mkInputContext input path.toString
  let (header, parserState, messages) ← Parser.parseHeader inputCtx
  initSearchPath (← findSysroot)
  unsafe enableInitializersExecution
  let opts := Elab.async.set {} false
  let (env, messages) ← processHeader header opts messages inputCtx
  let commandState := { Command.mkState env messages opts with infoState.enabled := true }
  let s ← IO.processCommands inputCtx parserState commandState
  let cmdState := s.commandState
  annotate inputCtx.fileMap (#[header] ++ s.commands) cmdState.infoState.trees.toArray
    cmdState.messages.toList 0 input.utf8ByteSize

end LeanTwoslash
