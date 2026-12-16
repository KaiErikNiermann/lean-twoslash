/**
An annotation as an HTML string, for pages built ahead of time: the same runs, classes and
attributes as `renderDom`, with every piece of text escaped. With `popups`, each identifier
carries its hover as a child `.lt-popup`, which the stylesheet shows on hover and focus, so the
page needs no script.
*/

import type { Annotation } from "./annotation.js";
import { classOf, dataOf } from "./classes.js";
import { segments, type Segment } from "./segments.js";

export interface HtmlOptions {
  readonly popups?: boolean;
}

const ESCAPES: ReadonlyMap<string, string> = new Map([
  ["&", "&amp;"],
  ["<", "&lt;"],
  [">", "&gt;"],
  ['"', "&quot;"],
  ["'", "&#39;"],
]);

/**
`s` with the five characters that can end text or an attribute value escaped.
*/
export const escapeHtml = (s: string): string => s.replaceAll(/[&<>"']/gu, (c) => ESCAPES.get(c) ?? c);

function popup(s: Segment): string {
  if (s.hover === undefined) return "";
  const head = `<span class="lt-popup-type">${escapeHtml(s.text)} : ${escapeHtml(s.hover.type)}</span>`;
  const name =
    s.hover.name === "" || s.hover.name === s.text
      ? ""
      : `<span class="lt-popup-name">${escapeHtml(s.hover.name)}</span>`;
  const doc = s.hover.doc === "" ? "" : `<span class="lt-popup-doc">${escapeHtml(s.hover.doc)}</span>`;
  return `<span class="lt-popup" role="tooltip">${head}${name}${doc}</span>`;
}

export function renderHtml(ann: Annotation, options: HtmlOptions = {}): string {
  const runs = segments(ann).map((s) => {
    const cls = classOf(s);
    const attrs = Object.entries(dataOf(s)).map(([k, v]) => ` data-${k}="${escapeHtml(v)}"`);
    if (cls === undefined && attrs.length === 0) return escapeHtml(s.text);
    const focus = s.hover === undefined ? "" : ' tabindex="0"';
    const klass = cls === undefined ? "" : ` class="${cls}"`;
    const inner = escapeHtml(s.text) + (options.popups === true ? popup(s) : "");
    return `<span${klass}${attrs.join("")}${focus}>${inner}</span>`;
  });
  return `<code class="lt-code">${runs.join("")}</code>`;
}
