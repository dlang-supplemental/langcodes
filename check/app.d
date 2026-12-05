module check.app;

import std.stdio : stderr, writeln;
import std.algorithm : startsWith;

import langcodes;
import prohelp.config : InterceptConfig;
import prohelp.intercept : intercept;

int main(string[] args) {
    args = mapHelp(args);
    auto config = InterceptConfig.fromContent(import("help.sdl"), "help.sdl");
    if (intercept(args, config))
        return 0;

    string[] reserved;
    for (size_t i = 1; i < args.length; i++) {
        auto arg = args[i];
        string value;
        if (arg == "-reserved" || arg == "--reserved") {
            if (i + 1 >= args.length) {
                stderr.writeln("langcodes-check: -reserved needs a comma-separated list");
                return 2;
            }
            value = args[++i];
        } else if (arg.startsWith("-reserved=") || arg.startsWith("--reserved=")) {
            value = arg[equalsAt(arg) + 1 .. $];
        } else {
            stderr.writeln("langcodes-check: unknown argument: ", arg);
            stderr.writeln("Run langcodes-check -help");
            return 2;
        }
        foreach (part; splitComma(value))
            reserved ~= part;
    }

    auto hits = checkCollisions(reserved);
    if (hits.length == 0)
        return 0;
    foreach (hit; hits)
        writeln(kindName(hit.kind), " ", hit.form, " -> ", joinTags(hit.tags));
    return 1;
}

private string[] mapHelp(string[] args) {
    if (args.length < 2)
        return args;
    auto arg = args[1];
    if (arg == "-help" || arg == "--help") {
        args[1] = "help";
        return args;
    }
    string rest;
    if (arg.startsWith("-help/"))
        rest = arg[6 .. $];
    else if (arg.startsWith("--help/"))
        rest = arg[7 .. $];
    else
        return args;
    if (rest == "interact" || rest == "i")
        return [args[0], "help:i"] ~ args[2 .. $];
    return [args[0], "help", rest] ~ args[2 .. $];
}

private size_t equalsAt(string arg) {
    foreach (i, c; arg) {
        if (c == '=')
            return i;
    }
    return arg.length;
}

private string[] splitComma(string value) {
    string[] parts;
    size_t start;
    foreach (i, c; value) {
        if (c != ',')
            continue;
        auto piece = trim(value[start .. i]);
        if (piece.length)
            parts ~= piece;
        start = i + 1;
    }
    auto tail = trim(value[start .. $]);
    if (tail.length)
        parts ~= tail;
    return parts;
}

private string trim(string value) {
    size_t i, end = value.length;
    while (i < end && (value[i] == ' ' || value[i] == '\t'))
        i++;
    while (end > i && (value[end - 1] == ' ' || value[end - 1] == '\t'))
        end--;
    return value[i .. end];
}

private string kindName(Collision.Kind kind) {
    final switch (kind) {
    case Collision.Kind.ambiguous:
        return "ambiguous";
    case Collision.Kind.reserved:
        return "reserved";
    case Collision.Kind.unixRoot:
        return "unix-root";
    }
}

private string joinTags(string[] tags) {
    string line;
    foreach (i, tag; tags) {
        if (i)
            line ~= ", ";
        line ~= tag;
    }
    return line;
}
