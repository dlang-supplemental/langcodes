module langcodes;

public import langcodes.table : Region, Tag;

import langcodes.table : shipped;

/// Result of `parseTag`. `ok` is set only for one matching shipped tag.
/// Hyphenless input that matches more than one tag sets `ambiguous`.
struct Parsed {
    bool ok;
    bool ambiguous;
    Tag tag;
}

/// One rendered help mapping, for example `en-US : enus / en_us`.
struct Mapping {
    bool ok;
    char[96] storage;
    size_t length;

    const(char)[] text() const return @nogc @safe nothrow pure {
        return storage[0 .. length];
    }
}

/// One collision the build should fail on.
struct Collision {
    enum Kind {
        ambiguous,
        reserved,
        unixRoot,
    }

    Kind kind;
    string form;
    string[] tags;
}

/// Every shipped tag, in table order.
const(Tag)[] allTags() @nogc @safe nothrow {
    return shipped;
}

/// Display names for `Region`, in enum order.
const(string)[] regions() @nogc @safe nothrow {
    return regionDisplay;
}

/// Resolve `en-US`, `en_us`, `EN_US`, or hyphenless `enus` to one shipped tag.
/// Hyphenless input is matched only against the table, and only when one tag
/// produces that form.
Parsed parseTag(scope const(char)[] input) @nogc @safe nothrow {
    return parseAgainst(shipped, input);
}

/// Canonical tag text, or an empty slice when `input` is not one unique tag.
const(char)[] canonical(scope const(char)[] input) @nogc @safe nothrow {
    auto parsed = parseTag(input);
    return parsed.ok ? parsed.tag.canonical : null;
}

/// Every shipped tag whose language subtag is `language`.
/// A full tag (`en-US`) selects that tag's language (`en`).
Tag[] variantsOf(scope const(char)[] language) @safe {
    const(char)[] key = language;
    auto parsed = parseTag(language);
    if (parsed.ok)
        key = languageOf(parsed.tag.canonical);
    Tag[] found;
    foreach (t; shipped) {
        if (eqI(languageOf(t.canonical), key))
            found ~= t;
    }
    return found;
}

/// Tags in a region group. Names are case-insensitive (`africa`, `Africa`).
Tag[] inRegion(scope const(char)[] name) @safe {
    Region which;
    if (!parseRegion(name, which))
        return null;
    Tag[] found;
    foreach (t; shipped) {
        if (t.region == which)
            found ~= t;
    }
    return found;
}

/// `en-US : enus / en_us` for a resolved tag. The spelling is the canonical
/// tag, then the lowercase hyphenless form, then the lowercase underscore form.
Mapping mappingLine(scope const(char)[] input) @nogc @safe nothrow {
    Mapping line;
    auto parsed = parseTag(input);
    if (!parsed.ok)
        return line;
    char[32] compact;
    char[32] under;
    size_t cn, un;
    if (!compactForms(parsed.tag.canonical, compact, cn, under, un))
        return line;
    if (!append(line, parsed.tag.canonical))
        return line;
    if (!append(line, " : "))
        return line;
    if (!append(line, compact[0 .. cn]))
        return line;
    if (!append(line, " / "))
        return line;
    if (!append(line, under[0 .. un]))
        return line;
    line.ok = true;
    return line;
}

/// Collisions in the shipped table.
/// `reserved` is a list of command names (for example `lang`, `help`).
Collision[] checkCollisions(const(string)[] reserved) @safe {
    return checkCollisions(shipped, reserved);
}

/// Same check over an explicit table, so tests can pass a colliding fixture.
Collision[] checkCollisions(const(Tag)[] tags, const(string)[] reserved) @safe {
    string[][string] byCompact;
    string[][string] byUnder;
    foreach (t; tags) {
        auto forms = tagForms(t.canonical);
        byCompact[forms.compact] ~= t.canonical;
        byUnder[forms.under] ~= t.canonical;
    }

    Collision[] result;
    bool[string] seenAmbiguous;
    void addAmbiguous(string form, string[] group) {
        if (group.length < 2)
            return;
        if (form in seenAmbiguous)
            return;
        seenAmbiguous[form] = true;
        result ~= Collision(Collision.Kind.ambiguous, form, group.dup);
    }

    foreach (form, group; byCompact)
        addAmbiguous(form, group);
    foreach (form, group; byUnder)
        addAmbiguous(form, group);

    string[][string] reservedHits;
    foreach (t; tags) {
        auto forms = tagForms(t.canonical);
        bool[string] seenForm;
        foreach (form; [forms.language, forms.compact, forms.under, forms.hyphen]) {
            if (form in seenForm)
                continue;
            seenForm[form] = true;
            if (!matchesAny(form, reserved))
                continue;
            reservedHits[form] ~= t.canonical;
        }
    }
    foreach (form, group; reservedHits)
        result ~= Collision(Collision.Kind.reserved, form, group.dup);

    // Provisional: the folder list includes 4-letter names (`proc`, `home`,
    // `root`, `boot`), so a code matches when it equals one of those names.
    string[][string] rootHits;
    foreach (t; tags) {
        auto forms = tagForms(t.canonical);
        if (isUnixRoot(forms.language))
            rootHits[forms.language] ~= t.canonical;
        if (forms.compact != forms.language && isUnixRoot(forms.compact))
            rootHits[forms.compact] ~= t.canonical;
        foreach (part; forms.subtags) {
            if (part == forms.language)
                continue;
            if (isUnixRoot(part))
                rootHits[part] ~= t.canonical;
        }
    }
    foreach (form, group; rootHits)
        result ~= Collision(Collision.Kind.unixRoot, form, group.dup);
    return result;
}

private enum maxForm = 31;

private static immutable string[] regionDisplay = [
    "Africa", "Americas", "Asia", "Europe", "Oceania", "Other"
];

private static immutable string[] unixRoots = [
    "bin", "dev", "lib", "var", "etc", "opt", "usr", "tmp", "sys",
    "srv", "mnt", "run", "proc", "home", "root", "boot"
];

private struct Norm {
    char[32] hyphen;
    size_t hlen;
    char[32] compact;
    size_t clen;
    bool hadSep;
    bool ok;
}

private struct Forms {
    string language;
    string compact;
    string under;
    string hyphen;
    string[] subtags;
}

private bool append(ref Mapping line, scope const(char)[] text) @nogc @safe nothrow {
    if (line.length + text.length > line.storage.length)
        return false;
    line.storage[line.length .. line.length + text.length] = text;
    line.length += text.length;
    return true;
}

private char lowerAscii(char c) @nogc @safe nothrow pure {
    return (c >= 'A' && c <= 'Z') ? cast(char)(c + 32) : c;
}

private bool eqI(scope const(char)[] a, scope const(char)[] b) @nogc @safe nothrow pure {
    if (a.length != b.length)
        return false;
    foreach (i; 0 .. a.length) {
        if (lowerAscii(a[i]) != lowerAscii(b[i]))
            return false;
    }
    return true;
}

private bool isLetter(char c) @nogc @safe nothrow pure {
    return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z');
}

private bool isDigit(char c) @nogc @safe nothrow pure {
    return c >= '0' && c <= '9';
}

private Norm normalize(scope const(char)[] input) @nogc @safe nothrow pure {
    Norm n;
    size_t i = 0;
    size_t end = input.length;
    while (i < end && (input[i] == ' ' || input[i] == '\t'))
        i++;
    while (end > i && (input[end - 1] == ' ' || input[end - 1] == '\t'))
        end--;
    if (i == end)
        return n;
    foreach (c; input[i .. end]) {
        if (n.hlen >= maxForm)
            return Norm.init;
        if (c == '-' || c == '_') {
            n.hadSep = true;
            if (n.hlen == 0 || n.hyphen[n.hlen - 1] == '-')
                return Norm.init;
            n.hyphen[n.hlen++] = '-';
            continue;
        }
        char low = lowerAscii(c);
        if (!isLetter(low) && !isDigit(low))
            return Norm.init;
        n.hyphen[n.hlen++] = low;
        n.compact[n.clen++] = low;
    }
    if (n.hlen == 0 || n.hyphen[n.hlen - 1] == '-')
        return Norm.init;
    n.ok = true;
    return n;
}

private bool sameCanon(scope const(char)[] canonical, scope const(char)[] lowerHyphen) @nogc @safe nothrow pure {
    if (canonical.length != lowerHyphen.length)
        return false;
    foreach (i, c; canonical) {
        if (lowerAscii(c) != lowerHyphen[i])
            return false;
    }
    return true;
}

private bool compactForms(scope const(char)[] canonical, ref char[32] compact, ref size_t cn,
        ref char[32] under, ref size_t un) @nogc @safe nothrow pure {
    cn = 0;
    un = 0;
    foreach (c; canonical) {
        if (cn >= maxForm || un >= maxForm)
            return false;
        if (c == '-' || c == '_') {
            under[un++] = '_';
            continue;
        }
        char low = lowerAscii(c);
        compact[cn++] = low;
        under[un++] = low;
    }
    return cn > 0;
}

private const(char)[] languageOf(scope const(char)[] canonical) @nogc @safe nothrow pure {
    foreach (i, c; canonical) {
        if (c == '-' || c == '_')
            return canonical[0 .. i];
    }
    return canonical;
}

private Parsed parseAgainst(scope const(Tag)[] tags, scope const(char)[] input) @nogc @safe nothrow {
    Parsed parsed;
    auto n = normalize(input);
    if (!n.ok)
        return parsed;
    if (n.hadSep) {
        foreach (t; tags) {
            if (!sameCanon(t.canonical, n.hyphen[0 .. n.hlen]))
                continue;
            parsed.ok = true;
            parsed.tag = t;
            return parsed;
        }
        return parsed;
    }
    size_t hits;
    Tag found;
    foreach (t; tags) {
        char[32] compact;
        char[32] under;
        size_t cn, un;
        if (!compactForms(t.canonical, compact, cn, under, un))
            continue;
        if (cn != n.clen)
            continue;
        if (compact[0 .. cn] != n.compact[0 .. n.clen])
            continue;
        hits++;
        found = t;
    }
    if (hits == 1) {
        parsed.ok = true;
        parsed.tag = found;
    } else if (hits > 1) {
        parsed.ambiguous = true;
    }
    return parsed;
}

private bool parseRegion(scope const(char)[] name, out Region which) @nogc @safe nothrow {
    if (eqI(name, "africa")) {
        which = Region.africa;
        return true;
    }
    if (eqI(name, "americas")) {
        which = Region.americas;
        return true;
    }
    if (eqI(name, "asia")) {
        which = Region.asia;
        return true;
    }
    if (eqI(name, "europe")) {
        which = Region.europe;
        return true;
    }
    if (eqI(name, "oceania")) {
        which = Region.oceania;
        return true;
    }
    if (eqI(name, "other")) {
        which = Region.other;
        return true;
    }
    return false;
}

private Forms tagForms(string canonical) @safe {
    Forms forms;
    foreach (c; canonical) {
        if (c == '-' || c == '_') {
            forms.hyphen ~= '-';
            forms.under ~= '_';
            continue;
        }
        char low = lowerAscii(c);
        forms.hyphen ~= low;
        forms.compact ~= low;
        forms.under ~= low;
    }
    size_t start;
    foreach (i, c; forms.hyphen) {
        if (c != '-')
            continue;
        forms.subtags ~= forms.hyphen[start .. i];
        start = i + 1;
    }
    if (start <= forms.hyphen.length)
        forms.subtags ~= forms.hyphen[start .. $];
    forms.language = forms.subtags.length ? forms.subtags[0] : forms.hyphen;
    return forms;
}

private bool matchesAny(scope const(char)[] form, scope const(string)[] words) @nogc @safe nothrow {
    if (form.length == 0)
        return false;
    foreach (word; words) {
        if (eqI(form, word))
            return true;
    }
    return false;
}

private bool isUnixRoot(scope const(char)[] code) @nogc @safe nothrow {
    foreach (root; unixRoots) {
        if (code == root)
            return true;
    }
    return false;
}

private bool validShipped(scope const(char)[] canonical) @nogc @safe nothrow pure {
    if (canonical.length == 0 || canonical.length > maxForm)
        return false;
    size_t parts;
    size_t start;
    foreach (i, c; canonical) {
        if (c != '-')
            continue;
        if (!validPart(canonical[start .. i], parts))
            return false;
        parts++;
        start = i + 1;
    }
    if (start > canonical.length || !validPart(canonical[start .. $], parts))
        return false;
    parts++;
    return parts >= 1 && parts <= 3;
}

private bool validPart(scope const(char)[] part, size_t index) @nogc @safe nothrow pure {
    if (part.length == 0)
        return false;
    if (index == 0)
        return (part.length == 2 || part.length == 3) && allLetters(part);
    if (index == 1 && part.length == 4 && allLetters(part))
        return true;
    if ((index == 1 || index == 2) && isRegionPart(part))
        return true;
    return false;
}

private bool isRegionPart(scope const(char)[] part) @nogc @safe nothrow pure {
    if (part.length == 2 && allLetters(part))
        return true;
    if (part.length == 3) {
        foreach (c; part) {
            if (!isDigit(c))
                return false;
        }
        return true;
    }
    return false;
}

private bool allLetters(scope const(char)[] part) @nogc @safe nothrow pure {
    foreach (c; part) {
        if (!isLetter(c))
            return false;
    }
    return part.length > 0;
}

@safe unittest {
    auto parsed = parseTag("en-US");
    assert(parsed.ok);
    assert(parsed.tag.canonical == "en-US");
    assert(canonical("en_us") == "en-US");
    assert(canonical("EN_US") == "en-US");
    assert(canonical("enus") == "en-US");
    assert(canonical("en-us") == "en-US");
    assert(canonical("  en-US  ") == "en-US");
    assert(!parseTag("enusx").ok);
    assert(!parseTag("zz-QQ").ok);
    assert(!parseTag("").ok);
    assert(!parseTag("en-").ok);
    assert(!parseTag("en--US").ok);
    assert(canonical("zh-hans") == "zh-Hans");
    assert(canonical("zhhant") == "zh-Hant");
    assert(canonical("zh_Hant") == "zh-Hant");
    assert(canonical("es419") == "es-419");
    assert(canonical("es_419") == "es-419");
    assert(canonical("sr-latn") == "sr-Latn");
    assert(canonical("srlatn") == "sr-Latn");
    assert(canonical("srcyrl") == "sr-Cyrl");

    auto english = variantsOf("en");
    assert(english.length > 1);
    bool sawUs, sawBare;
    foreach (t; english) {
        if (t.canonical == "en-US")
            sawUs = true;
        if (t.canonical == "en")
            sawBare = true;
    }
    assert(sawUs && sawBare);
    assert(variantsOf("EN").length == english.length);
    assert(variantsOf("en-US").length == english.length);
    assert(variantsOf("zz").length == 0);

    auto chinese = variantsOf("zh");
    bool sawHans, sawHant;
    foreach (t; chinese) {
        if (t.canonical == "zh-Hans")
            sawHans = true;
        if (t.canonical == "zh-Hant")
            sawHant = true;
    }
    assert(sawHans && sawHant);

    auto africa = inRegion("africa");
    assert(africa.length > 0);
    foreach (t; africa)
        assert(t.region == Region.africa);
    assert(inRegion("AFRICA").length == africa.length);
    assert(inRegion("Americas").length > 0);
    assert(inRegion("nope").length == 0);

    auto names = regions();
    assert(names.length == 6);
    assert(names[0] == "Africa");
    assert(names[5] == "Other");

    auto line = mappingLine("enus");
    assert(line.ok);
    assert(line.text == "en-US : enus / en_us");
    assert(mappingLine("zhhant").text == "zh-Hant : zhhant / zh_hant");
    assert(mappingLine("es_419").text == "es-419 : es419 / es_419");
    assert(mappingLine("sr-latn").text == "sr-Latn : srlatn / sr_latn");
    assert(!mappingLine("nope").ok);

    assert(allTags.length >= 100 && allTags.length <= 200);
    foreach (t; allTags) {
        assert(t.canonical.length > 0);
        assert(t.english.length > 0);
        assert(t.endonym.length > 0);
        assert(validShipped(t.canonical));
    }
    assert(checkCollisions(null).length == 0);
    assert(checkCollisions(["lang", "L", "exit", "help"]).length == 0);

    Tag[] bad = [
        Tag("en-US", "English (United States)", "English (United States)", Region.americas),
        Tag("enu-S", "Collision", "Collision", Region.other),
    ];
    auto collisions = checkCollisions(bad, null);
    bool ambiguous;
    foreach (c; collisions) {
        if (c.kind == Collision.Kind.ambiguous && c.form == "enus")
            ambiguous = true;
    }
    assert(ambiguous);
    auto separated = parseAgainst(bad, "en-US");
    assert(separated.ok);
    auto glued = parseAgainst(bad, "enus");
    assert(!glued.ok && glued.ambiguous);

    Tag[] reservedHit = [Tag("help", "Help", "Help", Region.other)];
    bool reserved;
    foreach (c; checkCollisions(reservedHit, ["help"])) {
        if (c.kind == Collision.Kind.reserved && c.form == "help") {
            reserved = true;
            assert(c.tags.length == 1);
            assert(c.tags[0] == "help");
        }
    }
    assert(reserved);

    Tag[] rootHit = [Tag("bin", "Bin", "Bin", Region.other)];
    bool unix;
    foreach (c; checkCollisions(rootHit, null)) {
        if (c.kind == Collision.Kind.unixRoot && c.form == "bin")
            unix = true;
    }
    assert(unix);

    Tag[] bothForms = [
        Tag("en-US", "A", "A", Region.americas),
        Tag("en-us", "B", "B", Region.americas),
    ];
    bool sawCompact, sawUnder;
    foreach (c; checkCollisions(bothForms, null)) {
        if (c.kind != Collision.Kind.ambiguous)
            continue;
        if (c.form == "enus")
            sawCompact = true;
        if (c.form == "en_us")
            sawUnder = true;
    }
    assert(sawCompact && sawUnder);
}

@nogc @safe nothrow unittest {
    auto parsed = parseTag("EN_us");
    assert(parsed.ok);
    assert(canonical("es419") == "es-419");
    auto line = mappingLine("en-US");
    assert(line.ok);
    assert(regions().length == 6);
}
