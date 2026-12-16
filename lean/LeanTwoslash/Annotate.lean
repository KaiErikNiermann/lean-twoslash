import Lean.Elab.Frontend
import Lean.Data.Lsp.Utf16
import LeanTwoslash.Tokens
import LeanTwoslash.Hovers

/-!
# Annotating a range of the source

Tokens, hovers and messages of bytes `[lo, hi)` of an elaborated source, with offsets in UTF-16
code units from `lo`: the one place the byte ranges of `Tokens` and `Hovers` become the
format's offsets.
-/

namespace LeanTwoslash

open Lean Elab

/-- UTF-16 code units in bytes `[a, b)` of `source`. -/
def utf16Between (source : String) (a b : Nat) : Nat :=
  (String.Pos.Raw.extract source ⟨a⟩ ⟨b⟩).utf16Length

/-- What Lean reported on bytes `[lo, hi)`, by severity. -/
def diagnosticsOf (fileMap : FileMap) (messages : List Message) (lo hi : Nat) :
    IO (Array Diagnostic) := do
  let off (b : Nat) := utf16Between fileMap.source lo b
  let mut out := #[]
  for m in messages do
    let a := (fileMap.ofPosition m.pos).byteIdx
    let b := ((m.endPos.map fileMap.ofPosition).getD ⟨a⟩).byteIdx
    unless lo ≤ a && b ≤ hi do continue
    let severity := match m.severity with
      | .error => "error" | .warning => "warning" | .information => "info"
    out := out.push { start := off a, stop := off (max a b), severity, text := ← m.data.toString }
  return out

/-- The annotation of bytes `[lo, hi)` of the elaborated `fileMap.source`: `commands` are the
syntax of the commands that cover it, `trees` their info trees, `messages` what Lean reported. -/
def annotate (fileMap : FileMap) (commands : Array Syntax) (trees : Array InfoTree)
    (messages : List Message) (lo hi : Nat) : IO Annotation := do
  let source := fileMap.source
  let bytes := source.toUTF8
  let off (b : Nat) := utf16Between source lo b
  let tokens := commands.foldl (fun acc c => tokensOf bytes c none acc) #[]
    |>.filter (fun t => lo ≤ t.start && t.stop ≤ hi)
    |>.qsort (fun a b => a.start < b.start)
    |>.map fun t => { start := off t.start, stop := off t.stop, kind := t.kind : Token }
  let hovers := (← hoversOf source trees lo hi).map fun h =>
    { start := off h.start, stop := off h.stop, type := h.type, name := h.name, doc := h.doc,
      binder := h.binder : Hover }
  return { code := String.Pos.Raw.extract source ⟨lo⟩ ⟨hi⟩, tokens, hovers,
           diagnostics := ← diagnosticsOf fileMap messages lo hi }

end LeanTwoslash
