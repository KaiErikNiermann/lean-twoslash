import Lean.Elab.InfoTree
import Lean.Elab.InfoTree.Util
import Lean.PrettyPrinter
import Lean.DocString
import LeanTwoslash.Schema

/-!
# Hovers of the source

What the language server shows on hovering an identifier, read off the info trees the
elaborator left: the type of the term the identifier elaborated to, the constant it names, and
the first paragraph of that constant's docstring.

Ported from lean-cat-vis (`lean/CatVis/Hovers.lean` at c92b029); here a hover is a byte range
of the source, converted to UTF-16 offsets by `Annotate`, and it carries its docstring.
-/

namespace LeanTwoslash

open Lean Elab Meta

/-- A hover as bytes `[start, stop)` of the whole source. -/
structure ByteHover where
  start : Nat
  stop : Nat
  type : String
  name : String
  doc : String
  binder : Bool
  deriving Inhabited

/-- Is `stx` an identifier as written, or the field of a projection (`map` of `F.map`), which
the elaborator records as an `identProj` node around the field's identifier (Lean v4.35.0,
`Lean/Elab/App.lean`, `addProjTermInfo`)? -/
def namesSomething (stx : Syntax) : Bool :=
  (stx.isIdent || stx.isOfKind Lean.Parser.Term.identProjKind)
    && (stx.getPos? (canonicalOnly := true)).isSome

/-- The term infos of the identifiers `tree` elaborated, with their contexts, in pre-order. -/
def identInfos (tree : InfoTree) : Array (ContextInfo × TermInfo) :=
  tree.foldInfo (init := #[]) fun ctx info acc =>
    match info with
    | .ofTermInfo ti => if namesSomething ti.stx then acc.push (ctx, ti) else acc
    | _ => acc

/-- The constant `e` names or applies: `F.map` elaborates to `Prefunctor.map F`. Inside its own
body a recursive definition is an auxiliary local, which `lctx` maps to the definition's full
name (`LocalContext.auxDeclToFullName`, Lean v4.36.0 `Lean/LocalContext.lean:279`). -/
def constOf (lctx : LocalContext) (e : Expr) : Name :=
  match e.consumeMData.getAppFn with
  | .const n _ => n
  | .fvar id => lctx.auxDeclToFullName.getD id .anonymous
  | _ => .anonymous

/-- The first paragraph of a docstring, its lines joined. -/
def firstParagraph (doc : String) : String :=
  let para := (doc.trimAscii.toString.splitOn "\n\n").headD ""
  " ".intercalate (para.splitOn "\n" |>.map (·.trimAscii.toString))

/-- Does `s` read as an identifier as written: a letter-like first character (or `«`), then
identifier characters, dots and `«»`? Macros give positions to identifiers they made, under text
that is none: the `·` of `(· + 1)`, the brackets of `⟨_, _⟩`, a hole `_`. -/
def readsAsIdent (s : String) : Bool :=
  -- A lone `_` is a hole, which the parser reads as a symbol.
  s != "_" && match s.toList with
  | [] => false
  | c :: cs => (isIdFirst c || c == '«')
      && cs.all fun d => isIdRest d || d == '.' || d == '«' || d == '»'

/-- The hover of one identifier, or `none` when its type cannot be printed or it failed to
elaborate: an unknown name elaborates to `sorryAx`, whose type is only what was expected there,
and the error is already a diagnostic. -/
def hoverOf (ctx : ContextInfo) (ti : TermInfo) : IO (Option ByteHover) := do
  let some r := ti.stx.getRange? (canonicalOnly := true) | return none
  if constOf ti.lctx ti.expr == ``sorryAx then return none
  try
    let (type, doc) ← ctx.runMetaM ti.lctx do
      let ty ← instantiateMVars (← inferType ti.expr)
      let c := constOf ti.lctx ti.expr
      let doc ← if c.isAnonymous then pure none else findDocString? (← getEnv) c
      return (toString (← ppExpr ty), (doc.map firstParagraph).getD "")
    let c := constOf ti.lctx ti.expr
    return some { start := r.start.byteIdx, stop := r.stop.byteIdx, type, doc,
                  name := if c.isAnonymous then "" else c.toString, binder := ti.isBinder }
  catch _ => return none

/-- The hovers of every identifier of `trees` within bytes `[lo, hi)` of `source`, one per
range (the first info the trees hold for it), each over one line of an identifier as written,
none overlapping another, in source order. -/
def hoversOf (source : String) (trees : Array InfoTree) (lo hi : Nat) :
    IO (Array ByteHover) := do
  let mut seen : Std.HashSet (Nat × Nat) := {}
  let mut out : Array ByteHover := #[]
  for t in trees do
    for (ctx, ti) in identInfos t do
      let some r := ti.stx.getRange? (canonicalOnly := true) | continue
      unless lo ≤ r.start.byteIdx && r.stop.byteIdx ≤ hi do continue
      let text := String.Pos.Raw.extract source r.start r.stop
      unless readsAsIdent text && !text.contains '\n' do continue
      let key := (r.start.byteIdx, r.stop.byteIdx)
      if seen.contains key then continue
      let some h ← hoverOf ctx ti | continue
      seen := seen.insert key
      out := out.push h
  -- A dotted name the elaborator also took apart (`F.map_comp` in `rw`, as `F` and `map_comp`)
  -- has an info for the whole and for each part: keep the parts, so no two hovers overlap.
  let within (g h : ByteHover) := h.start ≤ g.start && g.stop ≤ h.stop
    && (g.start, g.stop) != (h.start, h.stop)
  let inner := (out.filter fun h => !out.any (within · h)).qsort fun a b => a.start < b.start
  -- Two that overlap without one holding the other: the first keeps its place.
  return inner.foldl (init := #[]) fun acc h =>
    match acc.back? with
    | some p => if h.start < p.stop then acc else acc.push h
    | none => acc.push h

end LeanTwoslash
