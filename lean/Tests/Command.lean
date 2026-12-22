import LeanTwoslash

open Lean Elab Command

/-- Run a command with the toolchain's version in its messages written as `*`, so the expected
annotations below hold under any Lean version. -/
elab "#redact_version " cmd:command : command => do
  let earlier := (← get).messages
  modify fun s => { s with messages := {} }
  elabCommand cmd
  let logged := (← get).messages.toList
  let field (v : String) := s!"\"lean\":\"{v}\""
  let redacted ← logged.mapM fun m => do
    let text := (← m.data.toString).replace (field Lean.versionString) (field "*")
    return { m with data := MessageData.ofFormat text }
  modify fun s => { s with messages := redacted.foldl (·.add ·) earlier }

/-- Twice `n`. -/
def double (n : Nat) : Nat := n + n

/--
info: {"code":"theorem double_eq (n : Nat) : double n = 2 * n := by\n  unfold double\n  omega","diagnostics":[],"formatVersion":1,"hovers":[{"binder":true,"doc":"","name":"double_eq","start":8,"stop":17,"type":"∀ (n : Nat), double n = 2 * n"},{"binder":true,"doc":"","name":"","start":19,"stop":20,"type":"Nat"},{"binder":false,"doc":"The natural numbers, starting at zero.","name":"Nat","start":23,"stop":26,"type":"Type"},{"binder":false,"doc":"Twice `n`.","name":"double","start":30,"stop":36,"type":"Nat → Nat"},{"binder":false,"doc":"","name":"","start":37,"stop":38,"type":"Nat"},{"binder":false,"doc":"","name":"","start":45,"stop":46,"type":"Nat"},{"binder":false,"doc":"Twice `n`.","name":"double","start":62,"stop":68,"type":"Nat → Nat"}],"lean":"*","tokens":[{"kind":"keyword","start":0,"stop":7},{"kind":"symbol","start":18,"stop":19},{"kind":"symbol","start":21,"stop":22},{"kind":"symbol","start":26,"stop":27},{"kind":"symbol","start":28,"stop":29},{"kind":"symbol","start":39,"stop":40},{"kind":"literal","start":41,"stop":42},{"kind":"symbol","start":43,"stop":44},{"kind":"symbol","start":47,"stop":49},{"kind":"keyword","start":50,"stop":52},{"kind":"keyword","start":55,"stop":61},{"kind":"keyword","start":71,"stop":76}]}
-/
#guard_msgs in
#redact_version #twoslash theorem double_eq (n : Nat) : double n = 2 * n := by
  unfold double
  omega

-- An error inside the command is reported in the annotation, at its place in the command.
/--
error: Unknown identifier `nope`
---
info: {"code":"example : Nat := nope","diagnostics":[{"severity":"error","start":17,"stop":21,"text":"Unknown identifier `nope`"}],"formatVersion":1,"hovers":[{"binder":false,"doc":"The natural numbers, starting at zero.","name":"Nat","start":10,"stop":13,"type":"Type"}],"lean":"*","tokens":[{"kind":"keyword","start":0,"stop":7},{"kind":"symbol","start":8,"stop":9},{"kind":"symbol","start":14,"stop":16}]}
-/
#guard_msgs in
#redact_version #twoslash example : Nat := nope
