/**
An annotation as DOM nodes: a `<code class="lt-code">` whose runs are spans with the classes
and data attributes of `classes.ts`. Text goes in as text nodes, never as markup, so code and
types from Lean need no escaping. Identifiers with a hover take the keyboard focus; showing
the hover (a tooltip library, the `title` attribute) is the page's choice.
*/

import type { Annotation } from "./annotation.js";
import { classOf, dataOf } from "./classes.js";
import { segments } from "./segments.js";

export interface DomOptions {
  /**
  The document to build in; the global one by default.
  */
  readonly document?: Document;
  /**
  Put the type in each identifier's `title` too, for pages with no tooltip of their own.
  */
  readonly title?: boolean;
}

export function renderDom(ann: Annotation, options: DomOptions = {}): HTMLElement {
  const doc = options.document ?? document;
  const code = doc.createElement("code");
  code.className = "lt-code";
  for (const s of segments(ann)) {
    const cls = classOf(s);
    const data = dataOf(s);
    if (cls === undefined && Object.keys(data).length === 0) {
      code.append(doc.createTextNode(s.text));
      continue;
    }
    const span = doc.createElement("span");
    if (cls !== undefined) span.className = cls;
    for (const [k, v] of Object.entries(data)) span.setAttribute(`data-${k}`, v);
    if (s.hover !== undefined) {
      span.tabIndex = 0;
      if (options.title === true) span.title = `${s.text} : ${s.hover.type}`;
    }
    span.append(doc.createTextNode(s.text));
    code.append(span);
  }
  return code;
}
