import Lean.Syntax
import LeanTwoslash.Schema

/-!
# Tokens of the source

What each piece of the source is, read off the syntax the parser produced: an atom is a keyword
or a symbol, a literal node a literal, and a comment is found in the whitespace the parser
attached to a token. Identifiers are not listed: they are the text that is left.

Ported from lean-cat-vis (`lean/CatVis/Tokens.lean` at c92b029), which reports line and column;
here a token is a byte range of the source, converted to UTF-16 offsets by `Annotate`.
-/

namespace LeanTwoslash

open Lean

/-- A token as bytes `[start, stop)` of the whole source. -/
structure ByteToken where
  start : Nat
  stop : Nat
  kind : TokenKind
  deriving Inhabited

/-- Comments in bytes `[i, stop)` of whitespace, as byte ranges. Whitespace holds nothing but
blanks, `--` comments and `/- -/` comments (which nest), and their delimiters are ASCII, so a
scan over UTF-8 bytes cannot mistake part of another character for one. -/
partial def commentsIn (bytes : ByteArray) (i stop : Nat) (acc : Array (Nat × Nat) := #[]) :
    Array (Nat × Nat) :=
  if i + 1 ≥ stop then acc else
  let c := bytes[i]!
  let d := bytes[i + 1]!
  if c == 45 && d == 45 then
    let e := lineEnd (i + 2)
    commentsIn bytes e stop (acc.push (i, e))
  else if c == 47 && d == 45 then
    let e := blockEnd (i + 2) 1
    commentsIn bytes e stop (acc.push (i, e))
  else commentsIn bytes (i + 1) stop acc
where
  /-- The end of the line that holds byte `j`: the newline's place, or `stop`. -/
  lineEnd (j : Nat) : Nat :=
    if j ≥ stop then stop else if bytes[j]! == 10 then j else lineEnd (j + 1)
  /-- The end of a block comment `depth` deep whose text goes on at byte `j`. -/
  blockEnd (j depth : Nat) : Nat :=
    if j + 1 ≥ stop then stop
    else if bytes[j]! == 45 && bytes[j + 1]! == 47 then
      if depth == 1 then j + 2 else blockEnd (j + 2) (depth - 1)
    else if bytes[j]! == 47 && bytes[j + 1]! == 45 then blockEnd (j + 2) (depth + 1)
    else blockEnd (j + 1) depth

/-- Node kinds whose atoms are one token of a fixed kind, whatever the atoms are. -/
def wholeKind? (k : SyntaxNodeKind) : Option TokenKind :=
  if k == `Lean.Parser.Command.docComment || k == `Lean.Parser.Command.moduleDoc then
    some .docComment
  else if k == numLitKind || k == strLitKind || k == charLitKind || k == scientificLitKind
      || k == nameLitKind || k == interpolatedStrLitKind then some .literal
  else none

/-- An atom whose text starts with a letter is a keyword (`theorem`, `by`, `rw`, `at`); any other
(`:=`, `∀`, `(`, `←`) a symbol. -/
def atomKind (val : String) : TokenKind :=
  if val.front.isAlpha then .keyword else .symbol

/-- The tokens of `stx` that the source holds, in source order. `whole` is the kind every atom
below takes (inside a literal or a doc comment). -/
partial def tokensOf (bytes : ByteArray) (stx : Syntax) (whole : Option TokenKind := none)
    (acc : Array ByteToken := #[]) : Array ByteToken :=
  match stx with
  | .node _ k args =>
    let whole := whole <|> wholeKind? k
    args.foldl (fun acc a => tokensOf bytes a whole acc) acc
  | .atom (.original leading pos trailing endPos) val =>
    let acc := blanks leading acc
    -- The end of the file is an atom without text: no token.
    let acc := if pos == endPos then acc else
      acc.push { start := pos.byteIdx, stop := endPos.byteIdx, kind := whole.getD (atomKind val) }
    blanks trailing acc
  | .ident (.original leading _ trailing _) .. => blanks trailing (blanks leading acc)
  | _ => acc
where
  /-- The comments in whitespace `ws`. -/
  blanks (ws : Substring.Raw) (acc : Array ByteToken) : Array ByteToken :=
    (commentsIn bytes ws.startPos.byteIdx ws.stopPos.byteIdx).foldl
      (fun acc (a, b) => acc.push { start := a, stop := b, kind := .comment }) acc

end LeanTwoslash
