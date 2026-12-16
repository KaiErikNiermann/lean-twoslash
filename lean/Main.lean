import LeanTwoslash

open Lean LeanTwoslash

def usage : String :=
  "usage: lean-twoslash FILE.lean\n\n" ++
  "Elaborates FILE.lean and prints its annotation (tokens, hovers, messages; offsets in UTF-16\n" ++
  "code units) as one JSON object on stdout. Run under `lake env` so the file's imports resolve.\n" ++
  "Exit status: 0 when the file elaborated without errors, 1 with errors (the annotation is\n" ++
  "still printed), 2 for a usage error."

def main (args : List String) : IO UInt32 := do
  match args with
  | ["--help"] | ["-h"] => IO.println usage; return 0
  | ["--version"] => IO.println s!"lean-twoslash 0.1.0 (format {formatVersion}, Lean {Lean.versionString})"; return 0
  | [file] =>
    unless ← System.FilePath.pathExists file do
      IO.eprintln s!"lean-twoslash: no such file: {file}"
      return 2
    let ann ← annotateFile file
    IO.println (toJson ann).compress
    return if ann.diagnostics.any (·.severity == "error") then 1 else 0
  | _ => IO.eprintln usage; return 2
