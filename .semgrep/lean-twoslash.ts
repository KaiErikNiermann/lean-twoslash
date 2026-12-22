// Planted cases for lean-twoslash.yml: `just semgrep-test` must find each ruleid.
import { escapeHtml, segments, type Annotation } from "../js/src/index.js";

declare const el: HTMLElement;
declare const ann: Annotation;

// ruleid: lean-twoslash-no-markup-sink
el.innerHTML = ann.code;
// ruleid: lean-twoslash-no-markup-sink
el.outerHTML = ann.code;
// ruleid: lean-twoslash-no-markup-sink
el.insertAdjacentHTML("beforeend", ann.code);
// ruleid: lean-twoslash-no-markup-sink
document.write(ann.code);
// ok: lean-twoslash-no-markup-sink
el.append(document.createTextNode(ann.code));

// ruleid: lean-twoslash-renderer-reads-segments
export const a = ann.tokens.length;
// ruleid: lean-twoslash-renderer-reads-segments
export const b = ann.hovers.map((h) => escapeHtml(h.type));
// ruleid: lean-twoslash-renderer-reads-segments
export const c = ann.diagnostics.length;
// ok: lean-twoslash-renderer-reads-segments
export const d = segments(ann).map((s) => s.diagnostic);
