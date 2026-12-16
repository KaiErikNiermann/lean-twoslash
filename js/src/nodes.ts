/**
An annotation as twoslash-protocol nodes, for pages that draw code with Shiki and
`@shikijs/twoslash`: a hover node per identifier (its type, and the docstring as docs) and an
error node per diagnostic. Highlighting then comes from Shiki's own Lean grammar.
*/

import { resolveNodePositions, type NodeWithoutPosition, type TwoslashNode } from "twoslash-protocol";
import type { Annotation, Severity } from "./annotation.js";

const LEVEL: Readonly<Record<Severity, "error" | "warning" | "message">> = {
  error: "error",
  warning: "warning",
  info: "message",
};

export interface TwoslashResult {
  readonly code: string;
  readonly nodes: TwoslashNode[];
}

export function toTwoslash(ann: Annotation): TwoslashResult {
  const hovers: NodeWithoutPosition[] = ann.hovers.map((h) => ({
    type: "hover",
    start: h.start,
    length: h.stop - h.start,
    target: ann.code.slice(h.start, h.stop),
    text: h.name === "" || h.name === ann.code.slice(h.start, h.stop) ? h.type : `${h.name} : ${h.type}`,
    ...(h.doc !== "" && { docs: h.doc }),
  }));
  const errors: NodeWithoutPosition[] = ann.diagnostics.map((d) => ({
    type: "error",
    start: d.start,
    length: d.stop - d.start,
    level: LEVEL[d.severity],
    text: d.text,
  }));
  return { code: ann.code, nodes: resolveNodePositions([...hovers, ...errors], ann.code) };
}
