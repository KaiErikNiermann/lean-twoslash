import Lean.Data.Json

/-!
# The annotation format

What the extractor reports about a piece of Lean source, for a web page to draw: every token
the parser read (by kind) and what hovering an identifier shows. Positions are offsets in
UTF-16 code units from the start of the annotated text, the unit JavaScript strings index by,
so a page can slice its copy of the source with them directly. The JSON is versioned by
`formatVersion`; the TypeScript side (`js/src/annotation.ts`) mirrors these structures.
-/

namespace LeanTwoslash

open Lean

/-- Bumped when a field changes meaning or goes away; new optional fields do not bump it. -/
def formatVersion : Nat := 1

inductive TokenKind where
  /-- An atom that starts with a letter: `theorem`, `by`, `induction`, `with`. -/
  | keyword
  /-- Any other atom: notation, brackets and punctuation (`:=`, `∀`, `⟨`, `+`). -/
  | symbol
  /-- A number, string, character or name literal. -/
  | literal
  /-- A `--` or `/- -/` comment. -/
  | comment
  /-- A doc comment, `/-- -/` or `/-! -/`. -/
  | docComment
  deriving ToJson, FromJson, BEq, Repr, Inhabited

/-- Text `[start, stop)` of one kind. Identifiers are not tokens: they are the text between. -/
structure Token where
  start : Nat
  stop : Nat
  kind : TokenKind
  deriving ToJson, FromJson, BEq, Repr, Inhabited

/-- What hovering identifier `[start, stop)` shows. -/
structure Hover where
  start : Nat
  stop : Nat
  /-- The type of the term the identifier stands for, printed where it was written. -/
  type : String
  /-- The constant it names (its head, for `F.map`), as declared; empty for a local. -/
  name : String := ""
  /-- The first paragraph of that constant's docstring; empty without one. -/
  doc : String := ""
  /-- A binder (`intro n`, `fun x =>`), as opposed to a use. -/
  binder : Bool := false
  deriving ToJson, FromJson, BEq, Repr, Inhabited

/-- A message Lean reported on `[start, stop)` of the text. -/
structure Diagnostic where
  start : Nat
  stop : Nat
  severity : String
  text : String
  deriving ToJson, FromJson, BEq, Repr, Inhabited

structure Annotation where
  formatVersion : Nat := LeanTwoslash.formatVersion
  /-- The Lean version that produced it (`Lean.versionString`). -/
  lean : String := Lean.versionString
  /-- The text the offsets refer to. -/
  code : String
  tokens : Array Token
  hovers : Array Hover
  diagnostics : Array Diagnostic := #[]
  deriving ToJson, FromJson, Repr, Inhabited

end LeanTwoslash
