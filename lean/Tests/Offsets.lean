import LeanTwoslash

open LeanTwoslash

-- `a`, `∀` (3 bytes, 1 unit), `𝟙` (4 bytes, 2 units: a surrogate pair), `b`.
#guard (let t := utf16Table "a∀𝟙b".toUTF8 0 9; [t[0]!, t[1]!, t[4]!, t[8]!, t[9]!]) == [0, 1, 2, 4, 5]
#guard (let t := utf16Table "a∀𝟙b".toUTF8 4 8; [t[0]!, t[4]!]) == [0, 2]
#guard utf16Table "é".toUTF8 2 2 == #[0]

#guard readsAsIdent "Nat.add_comm" && readsAsIdent "«weird»"
#guard !readsAsIdent "_" && !readsAsIdent "⟨" && !readsAsIdent ""

#guard firstParagraph "  First line\n  goes on.\n\n  Second paragraph." == "First line goes on."

-- The end-of-file atom has no text and gives no token.
#guard (tokensOf ByteArray.empty
  (.atom (.original "".toRawSubstring ⟨0⟩ "".toRawSubstring ⟨0⟩) "")).isEmpty

-- A comment after a symbol, and a nested block comment.
#guard (commentsIn "x -- c\n/- a /- b -/ -/ y".toUTF8 0 23).toList == [(2, 6), (7, 22)]
