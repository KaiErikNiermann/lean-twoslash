/-- A point of the integer grid. -/
structure Point where
  x : Int
  y : Int

/-- Move `p` by `q`, one coordinate at a time. -/
def Point.add (p q : Point) : Point := ⟨p.x + q.x, p.y + q.y⟩

theorem Point.add_x (p q : Point) : (p.add q).x = p.x + q.x := rfl

/-- The sum of a list. -/
def total : List Nat → Nat
  | [] => 0
  | n :: rest => n + total rest

-- Lean warns about `unused` and rejects the last line.
def first (n unused : Nat) : Nat := n

example : total [1, 2, 3] = 7 := by decide
