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
  let (env, headerMessages) ← processHeader header opts messages inputCtx
  -- `processCommands` returns only what the commands logged and drops the messages it is given
  -- (Lean v4.36.0, `Lean/Elab/Frontend.lean:113`), so the header's (an import that does not
  -- resolve, a syntax error) are kept here.
  let commandState := { Command.mkState env {} opts with infoState.enabled := true }
  let s ← IO.processCommands inputCtx parserState commandState
  let cmdState := s.commandState
  -- Not `input`: the parser reads it with `\r\n` as `\n`, and the offsets are into that.
  let source := inputCtx.fileMap.source
  annotate inputCtx.fileMap (#[header] ++ s.commands) cmdState.infoState.trees.toArray
    (headerMessages.toList ++ cmdState.messages.toList) 0 source.utf8ByteSize

end LeanTwoslash
