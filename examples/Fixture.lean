/-- Addition by recursion on the second argument. -/
def plus : Nat → Nat → Nat
  | m, 0 => m
  | m, n + 1 => plus m n + 1

-- 𝟙-free: an astral character in a comment shifts every offset after it by two units.
theorem zero_plus : ∀ n, plus 0 n = n := by
  intro n
  induction n with
  | zero => rfl
  | succ k ih => simp [plus, ih]

example : "λ∀" = "λ∀" := rfl

theorem broken (a : Nat) : a = a + 0 := nope
