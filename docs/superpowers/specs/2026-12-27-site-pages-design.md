# Site pages design

## Intent

The product page becomes a small site. Besides the home page it gets About the developer, Help, Privacy and a page for wrong addresses. About the developer is there mainly to build trust with users of an unsigned app: a real person made it, who they are, and how to reach them. It is laid out so portfolio material can be added later. Help is for a user whose download failed.

This builds on the [product page design](2026-12-27-product-page-design.md) and replaces its "no build step" and "plain files" decisions. Everything else in it stands.

## Goals

- Theme, header, footer and components exist once and look the same on every page.
- Adding a page means adding one file.
- Published pages are plain HTML that reads fully with scripts off.
- A user can find the sentence a failed row shows and see what to do.
- The privacy page and `PRIVACY.md` cannot disagree.

## Non-goals

- A release-notes page, a blog, a separate install, features, FAQ or licences page.
- Support links and a list of other apps, until there are some.
- A search box or a contact form.

The work has failed if two pages show a different header or footer, if Help quotes a sentence the app does not show, or if a page loses its navigation with scripts off.

## Approaches

| Option | Trade-off |
| --- | --- |
| Templates, built at publishing time | Each shared piece is written once; needs a build step. |
| Templates, with the built files committed | Readable in the repository; two copies to keep in step. |
| Hand-copied pages with a matching test | No build; every header change is made five times. |

**Chosen:** templates, built at publishing time, with the built files not committed. Filling in the header and footer by script in the browser was ruled out, as the page would lose them with scripts off.

## Layout

```
site-src/
  layout.html            head, header, footer
  parts/                 one macro file per shared component
  pages/                 index, about, help, privacy, 404
  static/css js assets   copied as they are
scripts/site-build.py    writes build/site/
```

Addresses are `/`, `/about/`, `/help/`, `/privacy/` and `404.html`.

- Jinja2 builds the pages. It is pinned once, in the root `requirements.txt`, and the mockups use the same pin.
- `make site` builds the pages and serves them on this Mac.
- `pages.yml` builds, runs the page checker on the built files and uploads them. The release workflow still starts it.
- The page checker and the script tests read the built files.
- Prettier formats the CSS and script files. djLint formats and lints the templates, as part of the project checks.

## Shared behaviour

- The header links to Features, Install and FAQ, then to Help, Privacy and Developer, each page set off by a divider. From another page the first three lead to that part of the home page. The current page is marked.
- On a phone these links sit in a menu behind a button in the header. It opens without scripts.
- The footer links to every page and the source code.
- The chosen theme is applied before the page is drawn, so moving between pages does not flash.
- Every page's content spans the same width as the header.
- Each page has its own title, description and sharing tags; all use the same share card.
- The page for wrong addresses uses addresses from the site root, as it can be shown at any depth.

## Pages

**Home** is today's page, with its "See the full privacy notes" link leading to the privacy page.

**About the developer** is about the person only. It does not list employers. A warm heading spans the top, like the titles of the other pages. Below it are two columns: on the left a photo, the links, and a few facts (place, day job, what else they build, life outside work); on the right a warm, signed letter about the person, not about why the app exists or what it does; the home page tells that. The links are to email, portfolio, LinkedIn, GitHub, Medium and résumé. It is written in everyday first-person words for someone who uses the app, not as a résumé. The facts come from the maintainer's portfolio at `mshardul.github.io`. The email address is put together by script, as on the portfolio, so that address harvesters do not pick it up; the other links work without scripts. The home page gains no new sections.

The heading is "Hey, thanks for stopping by." and the letter is, in this order:

> I'm Shardul. I live in Dehradun, in the north of India, close enough to the mountains to be easily distracted by them. I like the moment something I imagined starts working in front of me. MediaGrabber came out of chasing that moment: a hobby project I build in my own time, mostly because I enjoy it and partly because I wanted it to exist.
>
> I've been a backend engineer for over seven years, in teams small and large. The work I enjoy most starts with a blank page and ends with something people use every day. I write down what it should do before building it, test it properly, and stay around to fix what I got wrong.
>
> I've never quite stopped being a student. Engineering came first, then a master's at IIIT Bangalore, and now an executive MBA at IIM Kashipur alongside the day job. Code taught me how to make something. The MBA keeps asking harder questions: should it exist, who needs it, and what happens next?
>
> My inbox is open for bug reports, ideas, book suggestions and chess challenges. If MediaGrabber misbehaved, tell me what happened and I'll take a look. If it worked nicely, I'd like to hear that too. Pick whichever icon suits you and drop me a line.

**Help** lists every fixed failure sentence the app shows on a failed row, word for word, grouped as sign-in, the site, your connection and your Mac. Each says what it means and what to do, using only actions the app has. It ends with how to send a diagnostic bundle and report a problem. Each entry has its own address.

**Privacy** is produced from `PRIVACY.md` by `markdown-it-py` when the site is built, so new formatting in that file needs no work here.

**Not found** shows a large 404 with the spinning app mark as its zero, says the page does not exist and links to Home and Help.

## Checks

- The page checker covers every built page and the links between them.
- A script test fails when a failure sentence in the app has no entry on Help, or Help quotes one the app no longer has.
- A script test fails when the built pages do not share the same header and footer.
- The release checklist's comparison with the app covers Help.

## Release

The pages ship with 0.1.0, together with the home page. Ticket rows are added for the site build, About, Help and Privacy.

## Left to the builder

Macro names, the split of styles, the Help wording of each explanation and the design of each new page, which is shown as a mockup before it is built.
