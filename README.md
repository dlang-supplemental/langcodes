<a id="readme-top"></a>
<div align="center">
  <a href="https://github.com/dlang-supplemental/langcodes/graphs/contributors"><img src="https://img.shields.io/github/contributors/dlang-supplemental/langcodes.svg?style=for-the-badge" alt="Contributors"></a>
  <a href="https://github.com/dlang-supplemental/langcodes/network/members"><img src="https://img.shields.io/github/forks/dlang-supplemental/langcodes.svg?style=for-the-badge" alt="Forks"></a>
  <a href="https://github.com/dlang-supplemental/langcodes/stargazers"><img src="https://img.shields.io/github/stars/dlang-supplemental/langcodes.svg?style=for-the-badge" alt="Stargazers"></a>
  <a href="https://github.com/dlang-supplemental/langcodes/issues"><img src="https://img.shields.io/github/issues/dlang-supplemental/langcodes.svg?style=for-the-badge" alt="Issues"></a>
  <a href="https://github.com/dlang-supplemental/langcodes/blob/main/LICENSE"><img src="https://img.shields.io/github/license/dlang-supplemental/langcodes.svg?style=for-the-badge" alt="License"></a>

  <img src="assets/icons/langcodes-mark.svg" alt="" width="96" height="96">

  <h3 align="center">langcodes</h3>

  <p align="center">
    BCP 47 language tags for D: canonical form, region groups, and a hyphenless collision check.
    <br />
    <a href="https://dlang-supplemental.github.io/"><strong>Explore the docs »</strong></a>
    <br />
    <br />
    <a href="docs/usage.adoc">Usage notes</a>
    &middot;
    <a href="https://github.com/dlang-supplemental/langcodes/issues">Report Bug</a>
    &middot;
    <a href="https://github.com/dlang-supplemental/langcodes/issues">Request Feature</a>
  </p>
</div>

<details>
<summary>Table of Contents</summary>

- [About](#about)
- [Built With](#built-with)
- [Installation](#installation)
- [Usage](#usage)
- [Collision check](#collision-check)
- [Compatibility](#compatibility)
- [Changelog](#changelog)
- [License](#license)
- [Contact](#contact)

</details>

## About

`langcodes` is the language-tag table a shell can ship. It turns `en-US`, `en_us`, `EN_US`, and hyphenless `enus` into one canonical tag, lists the regional variants of a language, and groups tags by continent so a picker can narrow the list.

Hyphenless text is accepted only when it matches exactly one tag in the table. The grammar is a language of 2 or 3 letters, an optional 4-letter script, and an optional region of 2 letters or 3 digits (`zh-Hans`, `zh-Hant`, `sr-Latn`, `sr-Cyrl`, `es-419`).

Language-only tags (`en`, `ja`) use the region group Other. That placement is provisional: the tag is not tied to one continent. `tr-TR` is in Asia, following the UN Western Asia grouping. That placement is provisional too.

The same notes are in [docs/usage.adoc](docs/usage.adoc).

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Built With

* **Language** — [![D][D-badge]][D-url]
* **Packaging** — [![DUB][DUB-badge]][DUB-url]

[D-badge]: https://img.shields.io/badge/D-LDC%20%2F%20DMD-b03931?style=for-the-badge&logo=d&logoColor=white
[D-url]: https://dlang.org/
[DUB-badge]: https://img.shields.io/badge/DUB-code.dlang.org-orange?style=for-the-badge
[DUB-url]: https://code.dlang.org/packages/langcodes

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Installation

Add the library to a DUB package:

```sdl
dependency "langcodes" version="~>0.1.0"
```

Lookup (`parseTag`, `canonical`, `mappingLine`, `regions`) does not allocate. Listing variants or running the collision check uses the process garbage collector. The library does not pull in another collector.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Usage

Resolve a tag, then ask for the other forms a help line should show.

```d
import langcodes;

auto tag = parseTag("EN_US");
assert(tag.ok);
assert(canonical("enus") == "en-US");

auto line = mappingLine("en-US");
assert(line.text == "en-US : enus / en_us");
```

`variantsOf("en")` returns every shipped English tag, including the bare `en` tag. When that list has more than one regional tag, a shell can show the list instead of guessing. `variantsOf("en-US")` uses the language subtag, so it returns the same list.

`inRegion("africa")` is case-insensitive. `regions()` is the group names in order: Africa, Americas, Asia, Europe, Oceania, Other.

```d
import std.stdio : writeln;

foreach (tag; inRegion("Europe"))
    writeln(tag.canonical, "  ", tag.endonym);
```

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Collision check

`checkCollisions` reports three kinds of problem:

* a hyphenless or underscore form that maps to more than one tag
* a form that equals a reserved command name
* a code that equals a Unix root directory name (`bin`, `dev`, `lib`, `var`, `etc`, `opt`, `usr`, `tmp`, `sys`, `srv`, `mnt`, `run`, `proc`, `home`, `root`, `boot`)

The shipped table passes, including against `lang`, `L`, `exit`, and `help`.

Run the same check from DUB. Exit 0 is clean. Exit 1 is a collision. Exit 2 is a usage error.

```powershell
dub run langcodes:check -- -reserved lang,L,exit,help
```

`--reserved` is also accepted.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Compatibility

The long forms are `-reserved` and `-help/interact`. `dub run` examples may show `--reserved` and `--help`; the checker accepts those too.

`-h` is accepted and not taught. `?` still opens help in this version and is not taught: zsh and bash treat `?` as a glob. There is no tilde fallback. Git Bash can rewrite a leading slash, so a help section is `-help/compatibility`.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Changelog

See [CHANGELOG.adoc](CHANGELOG.adoc).

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## License

Boost Software License 1.0. See [LICENSE](LICENSE).

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Contact

DLang Supplemental (dlang@devcentr.org)

* Project: https://github.com/dlang-supplemental/langcodes
* Site: https://dlang-supplemental.github.io/
* DUB: https://code.dlang.org/packages/langcodes

<p align="right">(<a href="#readme-top">back to top</a>)</p>
