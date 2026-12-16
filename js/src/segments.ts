/**
The one reading of an annotation every renderer draws from: the code cut into runs, each with
the token kind or hover it lies under and the diagnostics over it. A renderer only maps runs
to its own output (DOM nodes, an HTML string), so the two cannot disagree on what is where.
*/

import type { Annotation, Diagnostic, Hover, Severity, TokenKind } from "./annotation.js";

/**
What an identifier stands for, for its colour: a constant, a local or a binder.
*/
export type IdentRole = "constant" | "local" | "binder";

export interface Segment {
  readonly text: string;
  /**
  The token kind; `undefined` for identifiers and blanks.
  */
  readonly kind: TokenKind | undefined;
  readonly hover: Hover | undefined;
  readonly role: IdentRole | undefined;
  /**
  The worst severity among the diagnostics over this run.
  */
  readonly diagnostic: Severity | undefined;
}

export function roleOf(h: Hover): IdentRole {
  if (h.binder) return "binder";
  return h.name === "" ? "local" : "constant";
}

const RANK: ReadonlyMap<Severity, number> = new Map([
  ["info", 0],
  ["warning", 1],
  ["error", 2],
]);

/**
Does `d` lie over `[start, stop)`? An empty range marks a place: the run that starts there.
*/
const isOver = (d: Diagnostic, start: number, stop: number): boolean =>
  d.start === d.stop ? d.start >= start && d.start < stop : d.start < stop && start < d.stop;

function worst(diagnostics: readonly Diagnostic[], start: number, stop: number): Severity | undefined {
  let out: Severity | undefined;
  for (const d of diagnostics) {
    if (isOver(d, start, stop) && (out === undefined || (RANK.get(d.severity) ?? 0) > (RANK.get(out) ?? 0))) {
      out = d.severity;
    }
  }
  return out;
}

interface Mark {
  readonly start: number;
  readonly stop: number;
  readonly kind: TokenKind | undefined;
  readonly hover: Hover | undefined;
}

/**
The tokens and hovers in order, without empty ones and without any that overlaps an earlier
one (the extractor emits none).
*/
function marksOf(ann: Annotation): Mark[] {
  const all: Mark[] = [
    ...ann.tokens.map((t) => ({ start: t.start, stop: t.stop, kind: t.kind, hover: undefined })),
    ...ann.hovers.map((h) => ({ start: h.start, stop: h.stop, kind: undefined, hover: h })),
  ].toSorted((a, b) => a.start - b.start || b.stop - a.stop);
  const kept: Mark[] = [];
  let until = 0;
  for (const m of all) {
    if (m.start < until || m.start === m.stop) continue;
    kept.push(m);
    until = m.stop;
  }
  return kept;
}

/**
Where runs begin and end: every mark's edges, and a diagnostic's edges only between marks, so
no token or hover is split in two.
*/
function cutsOf(ann: Annotation, marks: readonly Mark[]): number[] {
  const cuts = new Set<number>([0, ann.code.length]);
  for (const m of marks) cuts.add(m.start).add(m.stop);
  const isInside = (p: number): boolean => marks.some((m) => m.start < p && p < m.stop);
  for (const d of ann.diagnostics) {
    for (const p of [d.start, d.stop]) if (!isInside(p)) cuts.add(p);
  }
  return [...cuts].toSorted((a, b) => a - b);
}

/**
Runs covering all of `ann.code`, in order, one per token, hover and blank stretch.
*/
export function segments(ann: Annotation): Segment[] {
  const marks = marksOf(ann);
  const cuts = cutsOf(ann, marks);
  const out: Segment[] = [];
  let k = 0;
  for (const [at, start] of cuts.entries()) {
    const stop = cuts.at(at + 1);
    if (stop === undefined) break;
    while ((marks.at(k)?.stop ?? Infinity) <= start) k++;
    const m = marks.at(k);
    const inside = m !== undefined && m.start <= start && stop <= m.stop ? m : undefined;
    out.push({
      text: ann.code.slice(start, stop),
      kind: inside?.kind,
      hover: inside?.hover,
      role: inside?.hover === undefined ? undefined : roleOf(inside.hover),
      diagnostic: worst(ann.diagnostics, start, stop),
    });
  }
  return out;
}
