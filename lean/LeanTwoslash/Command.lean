import Lean.Elab.Command
import LeanTwoslash.Annotate

/-!
# `#twoslash`

`#twoslash cmd` elaborates `cmd` as if written alone, then reports the annotation of `cmd`'s own
text (tokens, hovers, messages) as one information message whose text is the JSON of an
`Annotation`. It is how a running Lean (a REPL, an editor) annotates a command without a second
process: the command is elaborated once, and its info trees are read where they were made.

Proofs are elaborated in the foreground (`Elab.async false`), so their info trees are present
when the command returns.
-/

namespace LeanTwoslash

open Lean Elab Command

/-- `#twoslash cmd`: elaborate `cmd`, then log its annotation as JSON. -/
syntax (name := twoslashCmd) "#twoslash " command : command

@[command_elab twoslashCmd] def elabTwoslash : CommandElab := fun stx => do
  let cmd := stx[1]
  let some range := cmd.getRange? | throwError "#twoslash: the command has no position"
  let before := (← get).infoState.trees.size
  let logged := (← get).messages.toList.length
  withScope (fun sc => { sc with opts := Elab.async.set sc.opts false }) do
    elabCommand cmd
  let s ← get
  let trees := s.infoState.trees.toArray.extract before s.infoState.trees.size
  let messages := s.messages.toList.drop logged
  let ann ← liftIO <| annotate (← getFileMap) #[cmd] trees messages
    range.start.byteIdx range.stop.byteIdx
  logInfoAt stx[0] m!"{(toJson ann).compress}"

end LeanTwoslash
