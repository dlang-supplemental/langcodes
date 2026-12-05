# Agent notes: langcodes

Project facts for agents. Workstation facts live only in `$CODE_ROOT/MEMORIES.md`.

- DUB package name is `langcodes`. GitHub repo is `dlang-supplemental/langcodes`. License is BSL-1.0, matching tgc and yaml-edit-d.
- Public API is `parseTag`, `canonical`, `variantsOf`, `inRegion`, `regions`, `mappingLine`, `checkCollisions`, and `allTags`. Module `langcodes`.
- Core lookup is `@safe` `@nogc`. `variantsOf`, `inRegion`, and `checkCollisions` allocate with the process GC. The library does not depend on `tgc`.
- Language-only tags use region group `other` (provisional). `tr-TR` is Asia (provisional, UN Western Asia).
- Hyphenless input resolves only against the shipped table. The checker is `dub run langcodes:check` (subpackage `check`). It depends on `prohelp` `~>0.3.1`; the library configuration does not. Help uses `-help/interact`.
- Tests: `dub test --compiler=ldc2`. The shipped table must pass `checkCollisions` with reserved words `lang`, `L`, `exit`, `help`.
- Categories: `library.i18n`, `library.development`. Publish on a `v*` tag via `dub-publish`. Do not run `dub publish`.
