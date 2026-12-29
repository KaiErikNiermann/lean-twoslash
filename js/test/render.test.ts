import * as fc from "fast-check";
import { JSDOM } from "jsdom";
import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import {
  AnnotationError,
  parseAnnotation,
  renderDom,
  renderHtml,
  segments,
  toTwoslash,
  SEVERITIES,
  TOKEN_KINDS,
  type Annotation,
  type Diagnostic,
  type Hover,
  type Token,
} from "../src/index.js";

// eslint-disable-next-line security/detect-non-literal-fs-filename -- a fixed file beside this test
const raw: unknown = JSON.parse(readFileSync(new URL("fixtures/fixture.json", import.meta.url), "utf8"));
const fixture = parseAnnotation(raw);
const { document } = new JSDOM("").window;

/**
The text of `code` at the first place `text` occurs after `from`.
*/
const at = (text: string, from = 0): { start: number; stop: number } => {
  const start = fixture.code.indexOf(text, from);
  if (start === -1) throw new Error(`${text} not in the fixture`);
  return { start, stop: start + text.length };
};

describe("the extractor's offsets", () => {
  it("are UTF-16 offsets after an astral character", () => {
    const theorem = at("zero_plus");
    const hover = fixture.hovers.find((h) => h.start === theorem.start);
    expect(hover).toMatchObject({ ...theorem, name: "zero_plus", binder: true });
  });

  it("put the error under the unknown name", () => {
    expect(fixture.diagnostics).toEqual([{ ...at("nope"), severity: "error", text: "Unknown identifier `nope`" }]);
    expect(fixture.hovers.some((h) => h.start === at("nope").start)).toBe(false);
  });

  it("carry the docstring of a constant", () => {
    const use = at("plus", at("| m, n + 1 =>").stop);
    expect(fixture.hovers.find((h) => h.start === use.start)).toMatchObject({
      type: "Nat → Nat → Nat",
      doc: "Addition by recursion on the second argument.",
      binder: false,
    });
  });
});

describe("parseAnnotation", () => {
  const base = raw as Record<string, unknown>;
  it.each([
    ["another version", { ...base, formatVersion: 2 }, /format version 2/u],
    ["a span past the end", { ...base, tokens: [{ start: 0, stop: 1e6, kind: "keyword" }] }, /outside the code/u],
    ["an unknown kind", { ...base, tokens: [{ start: 0, stop: 1, kind: "ident" }] }, /token kind/u],
    [
      "a reversed span",
      { ...base, hovers: [{ start: 3, stop: 1, type: "", name: "", doc: "", binder: false }] },
      /spans \[3, 1\)/u,
    ],
    ["a non-object", 3, /not an object/u],
  ])("rejects %s", (_, value, message) => {
    expect(() => parseAnnotation(value)).toThrow(AnnotationError);
    expect(() => parseAnnotation(value)).toThrow(message);
  });
});

/**
A span `[start, stop)` inside text of length `n`.
*/
const spanIn = (n: number): fc.Arbitrary<{ start: number; stop: number }> =>
  fc.tuple(fc.nat(n), fc.nat(n)).map(([a, b]) => ({ start: Math.min(a, b), stop: Math.max(a, b) }));

const tokenIn = (n: number): fc.Arbitrary<Token> =>
  fc.tuple(spanIn(n), fc.constantFrom(...TOKEN_KINDS)).map(([span, kind]) => ({ ...span, kind }));

const hoverIn = (n: number): fc.Arbitrary<Hover> =>
  fc
    .tuple(spanIn(n), fc.string(), fc.string({ maxLength: 3 }), fc.string(), fc.boolean())
    .map(([span, type, name, doc, binder]) => ({ ...span, type, name, doc, binder }));

const diagnosticIn = (n: number): fc.Arbitrary<Diagnostic> =>
  fc
    .tuple(spanIn(n), fc.constantFrom(...SEVERITIES), fc.string())
    .map(([span, severity, text]) => ({ ...span, severity, text }));

/**
Annotations with arbitrary, possibly overlapping spans over arbitrary text.
*/
const annotations: fc.Arbitrary<Annotation> = fc
  .string({
    // Markup characters often, so text that would read as a tag is common, not a rarity.
    unit: fc.oneof(
      fc.constantFrom("<", ">", "&", '"', "'", "b", "/", " ", "∀", "𝟙"),
      fc.string({ unit: "grapheme", maxLength: 1 }),
    ),
    maxLength: 40,
  })
  .chain((code) =>
    fc.record({
      formatVersion: fc.constant(1),
      lean: fc.constant("4.36.0"),
      code: fc.constant(code),
      tokens: fc.array(tokenIn(code.length)),
      hovers: fc.array(hoverIn(code.length)),
      diagnostics: fc.array(diagnosticIn(code.length)),
    }),
  );

describe("rendering", () => {
  it("keeps the code exactly: segments, DOM and HTML", async () => {
    await fc.assert(
      fc.property(annotations, (ann) => {
        expect(
          segments(ann)
            .map((s) => s.text)
            .join(""),
        ).toBe(ann.code);
        expect(renderDom(ann, { document }).textContent).toBe(ann.code);
        const host = document.createElement("div");
        host.innerHTML = renderHtml(ann);
        expect(host.textContent).toBe(ann.code);
        expect(host.querySelectorAll("script, img")).toHaveLength(0);
      }),
    );
  });

  it("gives every hover exactly one focusable run", async () => {
    await fc.assert(
      fc.property(annotations, (ann) => {
        const runs = segments(ann).filter((s) => s.hover !== undefined);
        expect(new Set(runs.map((s) => s.hover)).size).toBe(runs.length);
      }),
    );
  });

  it("escapes Lean's text in the HTML", () => {
    const html = renderHtml(
      {
        ...fixture,
        code: "<b>&",
        tokens: [],
        diagnostics: [],
        hovers: [{ start: 0, stop: 3, type: '"><img src=x>', name: "", doc: "", binder: false }],
      },
      { popups: true },
    );
    expect(html).not.toContain("<b>");
    expect(html).not.toContain("<img");
    expect(html).toContain("&lt;b&gt;");
    expect(html).toContain("&amp;</code>");
  });

  it("colours identifiers by what Lean says they are", () => {
    const code = renderDom(fixture, { document });
    const roles = (text: string): string[] =>
      [...code.querySelectorAll<HTMLElement>(".lt-ident")]
        .filter((e) => e.textContent === text)
        .map((e) => e.dataset["ltRole"] ?? "");
    expect(roles("Nat")).toContain("constant");
    expect(roles("ih")).toEqual(["binder", "local"]);
    expect(code.querySelector('[data-lt-diagnostic="error"]')?.textContent).toBe("nope");
  });

  it("maps to twoslash-protocol nodes at the same places", () => {
    const { nodes } = toTwoslash(fixture);
    for (const node of nodes) {
      if (node.type === "hover") expect(fixture.code.slice(node.start, node.start + node.length)).toBe(node.target);
    }
    expect(nodes.filter((n) => n.type === "error")).toHaveLength(1);
    expect(nodes.find((n) => n.type === "hover" && n.target === "zero_plus")).toMatchObject({ line: 6, character: 8 });
  });
});
