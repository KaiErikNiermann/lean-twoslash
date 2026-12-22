import Lean.Elab.Frontend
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

/-- Entry `i` is the number of UTF-16 code units in bytes `[lo, lo + i)` of UTF-8 text, for
`i ≤ hi - lo`. One pass: counting from `lo` for each offset takes time quadratic in the file. -/
def utf16Table (bytes : ByteArray) (lo hi : Nat) : Array Nat := Id.run do
  let mut table := Array.mkEmpty (hi - lo + 1)
  let mut units := 0
  for i in [lo:hi] do
    table := table.push units
    let b := bytes[i]!
    -- The first byte of a character says how long it is; continuation bytes (10xxxxxx) add
    -- nothing, and a character of four bytes is a surrogate pair.
    units := units + if b &&& 0xC0 == 0x80 then 0 else if b ≥ 0xF0 then 2 else 1
  return table.push units

/-- What Lean reported on bytes `[lo, hi)`, by severity; `off` gives the format's offset of a
byte in that range. -/
def diagnosticsOf (fileMap : FileMap) (messages : List Message) (lo hi : Nat) (off : Nat → Nat) :
    IO (Array Diagnostic) := do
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
  let units := utf16Table bytes lo hi
  let off (b : Nat) := units[b - lo]!
  let tokens := commands.foldl (fun acc c => tokensOf bytes c none acc) #[]
    |>.filter (fun t => lo ≤ t.start && t.stop ≤ hi)
    |>.qsort (fun a b => a.start < b.start)
    |>.map fun t => { start := off t.start, stop := off t.stop, kind := t.kind : Token }
  let hovers := (← hoversOf source trees lo hi).map fun h =>
    { start := off h.start, stop := off h.stop, type := h.type, name := h.name, doc := h.doc,
      binder := h.binder : Hover }
  return { code := String.Pos.Raw.extract source ⟨lo⟩ ⟨hi⟩, tokens, hovers,
           diagnostics := ← diagnosticsOf fileMap messages lo hi off }

end LeanTwoslash
