import LeanTwoslash

open Lean LeanTwoslash

def usage : String :=
  "usage: lean-twoslash FILE.lean\n\n" ++
  "Elaborates FILE.lean and prints its annotation (tokens, hovers, messages; offsets in UTF-16\n" ++
  "code units) as one JSON object on stdout. Run under `lake env` so the file's imports resolve.\n" ++
  "Exit status: 0 when the file elaborated without errors, 1 with errors (the annotation is\n" ++
  "still printed), 2 when there is none: a usage error, or a file that cannot be read."

def main (args : List String) : IO UInt32 := do
  match args with
  | ["--help"] | ["-h"] => IO.println usage; return 0
  | ["--version"] => IO.println s!"lean-twoslash 0.1.0 (format {formatVersion}, Lean {Lean.versionString})"; return 0
  | [file] =>
    unless ← System.FilePath.pathExists file do
      IO.eprintln s!"lean-twoslash: no such file: {file}"
      return 2
    match ← (annotateFile file).toBaseIO with
    | .ok ann =>
      IO.println (toJson ann).compress
      return if ann.diagnostics.any (·.severity == "error") then 1 else 0
    -- Uncaught, this would exit 1, which here means "annotated, with errors".
    | .error e =>
      IO.eprintln s!"lean-twoslash: cannot annotate {file}: {e}"
      return 2
  | _ => IO.eprintln usage; return 2
