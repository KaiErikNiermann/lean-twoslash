/**
 * Every page of the site, in reading order. The sidebar, the page titles,
 * the previous/next links and the search palette all read this list.
 */

export interface NavPage {
  readonly title: string;
  /** Route without the base path, as `resolve()` takes it. */
  readonly path: string;
  /** One line for the palette and the overview cards. */
  readonly summary: string;
}

export interface NavSection {
  readonly title: string;
  readonly pages: readonly NavPage[];
}

export const NAV: readonly NavSection[] = [
  {
    title: 'Getting started',
    pages: [
      {
        title: 'Introduction',
        path: '/',
        summary: 'What lean-twoslash is for, and where to go next.',
      },
      {
        title: 'Installation',
        path: '/docs/installation',
        summary: 'Required versions, and how to add both halves.',
      },
      {
        title: 'Quickstart',
        path: '/docs/quickstart',
        summary: 'From a Lean file to code with hover types.',
      },
    ],
  },
  {
    title: 'Guide',
    pages: [
      {
        title: 'Annotating Lean',
        path: '/docs/guide/annotating',
        summary: 'The executable for files and the #twoslash command.',
      },
      {
        title: 'Rendering',
        path: '/docs/guide/rendering',
        summary: 'DOM, HTML string or Shiki, in your own colours.',
      },
      {
        title: 'The format',
        path: '/docs/guide/format',
        summary: 'The JSON both halves share.',
      },
      {
        title: 'Contributing',
        path: '/docs/guide/contributing',
        summary: 'Set up a checkout, and the checks to pass.',
      },
    ],
  },
  {
    title: 'Examples',
    pages: [
      {
        title: 'Basic',
        path: '/docs/examples/basic',
        summary: 'The stylesheet and popups, with nothing added.',
      },
      {
        title: 'Styled',
        path: '/docs/examples/styled',
        summary: 'Own colours, a type panel and the messages.',
      },
    ],
  },
  {
    title: 'Motivation',
    pages: [
      {
        title: 'Why not Verso or SubVerso',
        path: '/docs/motivation',
        summary: 'Why this package exists, and what it gives up.',
      },
    ],
  },
  {
    title: 'Reference',
    pages: [
      {
        title: 'API reference',
        path: '/api',
        summary: 'Every export, generated from the TypeScript sources.',
      },
    ],
  },
];

export const PAGES: readonly (NavPage & {readonly section: string})[] =
  NAV.flatMap((section) =>
    section.pages.map((page) => ({...page, section: section.title}))
  );

/** The page at `path`, ignoring a trailing slash. */
export function pageAt(path: string) {
  const bare = path.length > 1 ? path.replace(/\/$/, '') : path;
  return PAGES.find((page) => page.path === bare);
}
