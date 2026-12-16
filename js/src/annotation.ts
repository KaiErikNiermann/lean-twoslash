/**
The annotation format: what the Lean extractor (`lean/LeanTwoslash/Schema.lean`) reports
about a piece of Lean source. Offsets are UTF-16 code units from the start of `code`, the unit
JavaScript strings index by. Mirrors the Lean structures field for field.
*/

/**
The format version this package reads; the extractor's `formatVersion`.
*/
export const FORMAT_VERSION = 1;

export const TOKEN_KINDS = ["keyword", "symbol", "literal", "comment", "docComment"] as const;
export type TokenKind = (typeof TOKEN_KINDS)[number];

export interface Span {
  readonly start: number;
  readonly stop: number;
}

/**
Text `[start, stop)` of one kind. Identifiers are not tokens: they are the text between.
*/
export interface Token extends Span {
  readonly kind: TokenKind;
}

/**
What hovering identifier `[start, stop)` shows.
*/
export interface Hover extends Span {
  /**
  The type of the term the identifier stands for, as Lean printed it there.
  */
  readonly type: string;
  /**
  The constant it names, as declared; empty for a local.
  */
  readonly name: string;
  /**
  The first paragraph of the constant's docstring; empty without one.
  */
  readonly doc: string;
  /**
  A binder (`intro n`, `fun x =>`) rather than a use.
  */
  readonly binder: boolean;
}

export const SEVERITIES = ["error", "warning", "info"] as const;
export type Severity = (typeof SEVERITIES)[number];

export interface Diagnostic extends Span {
  readonly severity: Severity;
  readonly text: string;
}

export interface Annotation {
  readonly formatVersion: number;
  /**
  The Lean version that produced it.
  */
  readonly lean: string;
  readonly code: string;
  readonly tokens: readonly Token[];
  readonly hovers: readonly Hover[];
  readonly diagnostics: readonly Diagnostic[];
}

/**
Why a value is not an annotation this package can draw.
*/
export class AnnotationError extends Error {
  override readonly name = "AnnotationError";
}

type Json = Readonly<Record<string, unknown>>;

const isRecord = (v: unknown): v is Json => typeof v === "object" && v !== null && !Array.isArray(v);

function field<T>(o: Json, key: string, isValid: (v: unknown) => v is T, what: string, at: string): T {
  // eslint-disable-next-line security/detect-object-injection -- key is a literal of this module
  const v = o[key];
  if (!isValid(v)) throw new AnnotationError(`${at}.${key} is ${JSON.stringify(v)}, not ${what}`);
  return v;
}

const isString = (v: unknown): v is string => typeof v === "string";
const isBool = (v: unknown): v is boolean => typeof v === "boolean";
const isOffset = (v: unknown): v is number => Number.isSafeInteger(v) && (v as number) >= 0;
const isArray = (v: unknown): v is readonly unknown[] => Array.isArray(v);
const oneOf =
  <T extends string>(values: readonly T[]) =>
  (v: unknown): v is T =>
    (values as readonly unknown[]).includes(v);

function span(o: Json, at: string, length: number): Span {
  const start = field(o, "start", isOffset, "an offset", at);
  const stop = field(o, "stop", isOffset, "an offset", at);
  if (start > stop || stop > length) {
    throw new AnnotationError(
      `${at} spans [${String(start)}, ${String(stop)}), outside the code's ${String(length)} units`,
    );
  }
  return { start, stop };
}

function each<T>(o: Json, key: string, at: string, read: (item: Json, at: string) => T): T[] {
  return field(o, key, isArray, "an array", at).map((item, i) => {
    const here = `${at}.${key}[${String(i)}]`;
    if (!isRecord(item)) throw new AnnotationError(`${here} is not an object`);
    return read(item, here);
  });
}

/**
Check that `value` (parsed JSON) is an annotation of the version this package reads, with
every span inside its code; throws an `AnnotationError` saying what is wrong otherwise.
*/
export function parseAnnotation(value: unknown): Annotation {
  if (!isRecord(value)) throw new AnnotationError("the annotation is not an object");
  const at = "annotation";
  const formatVersion = field(value, "formatVersion", isOffset, "a version", at);
  if (formatVersion !== FORMAT_VERSION) {
    throw new AnnotationError(
      `format version ${String(formatVersion)}, but this package reads ${String(FORMAT_VERSION)}`,
    );
  }
  const code = field(value, "code", isString, "a string", at);
  const n = code.length;
  return {
    formatVersion,
    lean: field(value, "lean", isString, "a string", at),
    code,
    tokens: each(value, "tokens", at, (t, here) => ({
      ...span(t, here, n),
      kind: field(t, "kind", oneOf(TOKEN_KINDS), "a token kind", here),
    })),
    hovers: each(value, "hovers", at, (h, here) => ({
      ...span(h, here, n),
      type: field(h, "type", isString, "a string", here),
      name: field(h, "name", isString, "a string", here),
      doc: field(h, "doc", isString, "a string", here),
      binder: field(h, "binder", isBool, "a boolean", here),
    })),
    diagnostics: each(value, "diagnostics", at, (d, here) => ({
      ...span(d, here, n),
      severity: field(d, "severity", oneOf(SEVERITIES), "a severity", here),
      text: field(d, "text", isString, "a string", here),
    })),
  };
}
