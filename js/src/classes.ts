/**
The class names and data attributes both renderers put on a run, so the stylesheet
(`lean-twoslash.css`) and a page's own popup code read one vocabulary.
*/

import type { TokenKind } from "./annotation.js";
import type { Segment } from "./segments.js";

export const KIND_CLASS: Readonly<Record<TokenKind, string>> = {
  keyword: "lt-keyword",
  symbol: "lt-symbol",
  literal: "lt-literal",
  comment: "lt-comment",
  docComment: "lt-doc",
};

/**
The class of a run, or `undefined` for plain text (blanks, identifiers Lean said nothing of).
*/
export function classOf(s: Segment): string | undefined {
  if (s.kind !== undefined) return KIND_CLASS[s.kind];
  return s.hover === undefined ? undefined : "lt-ident";
}

/**
The data attributes of a run, without the `data-` prefix.
*/
export function dataOf(s: Segment): Record<string, string> {
  const out: Record<string, string> = {};
  if (s.hover !== undefined && s.role !== undefined) {
    out["lt-role"] = s.role;
    out["lt-type"] = s.hover.type;
    if (s.hover.name !== "") out["lt-name"] = s.hover.name;
    if (s.hover.doc !== "") out["lt-doc"] = s.hover.doc;
  }
  if (s.diagnostic !== undefined) out["lt-diagnostic"] = s.diagnostic;
  return out;
}
