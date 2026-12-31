// The shell's JavaScript runs in Qt's engine, which has ECMAScript up to about 2017: what node runs
// in the other tests may still fail there. Each of these is a TypeError or a SyntaxError in it.
const fs = require("fs");
const path = require("path");
const assert = require("assert");

const repo = path.join(__dirname, "../../..");
const roots = ["home/shell", "greeter", "installer/gui"];
const missing = [
    [/\.flatMap\(/, "Array.prototype.flatMap"],
    [/\.flat\(/, "Array.prototype.flat"],
    [/Object\.fromEntries\b/, "Object.fromEntries"],
    [/Object\.hasOwn\b/, "Object.hasOwn"],
    [/\.trim(Start|End)\(/, "String.prototype.trimStart/trimEnd"],
    [/\.replaceAll\(/, "String.prototype.replaceAll"],
    [/\.matchAll\(/, "String.prototype.matchAll"],
    [/\.at\(/, "Array.prototype.at or String.prototype.at"],
    [/\.findLast(Index)?\(/, "Array.prototype.findLast"],
    [/\.to(Sorted|Reversed|Spliced)\(/, "Array.prototype.toSorted, toReversed or toSpliced"],
    [/\b(Object|Map)\.groupBy\b/, "Object.groupBy or Map.groupBy"],
    [/\bstructuredClone\(/, "structuredClone"],
    [/(\?\?|\|\||&&)=/, "logical assignment"],
    [/catch\s*\{/, "catch without a binding"],
];
// In a regular expression, or in a string that may become one.
const lookbehind = /\(\?<[=!A-Za-z]/;

// After these, a / starts a regular expression; after anything else it divides.
const beforeRegex = /^[(,=:[!&|?{};+\-*%<>~^]$/;
const keywords = new Set(["return", "typeof", "case", "do", "else", "in", "of", "new", "delete", "void", "throw", "instanceof", "yield", "await"]);

// The code alone: comments, and what's inside strings, templates and regular expressions, are
// blanked to spaces, line breaks kept, so it's as long as the source and its lines count the same.
// The strings and the regular expressions come apart, with where each starts.
function strip(source) {
    const out = source.split("");
    const strings = [], regexes = [];
    const blank = (from, to) => { for (let k = from; k < to && k < out.length; k++) if (out[k] !== "\n") out[k] = " "; };
    const holes = [];       // each ${ still open: how many { are open inside it
    let last = "", word = "", i = 0;
    // From i, inside a template, to its end or its next ${, which goes on as code.
    const template = () => {
        let j = i;
        while (j < source.length && source[j] !== "`" && !(source[j] === "$" && source[j + 1] === "{"))
            j += source[j] === "\\" ? 2 : 1;
        strings.push({ text: source.slice(i, j), at: i });
        blank(i, j);
        if (source[j] === "`") {
            i = j + 1;
            last = "`";
        } else {
            holes.push(0);
            i = j + 2;
            last = "{";
        }
        word = "";
    };
    while (i < source.length) {
        const c = source[i], next = source[i + 1];
        if (c === "/" && (next === "/" || next === "*")) {
            const end = next === "/" ? source.indexOf("\n", i) : source.indexOf("*/", i + 2);
            const stop = end < 0 ? source.length : next === "/" ? end : end + 2;
            blank(i, stop);
            i = stop;
            continue;
        }
        if (c === "\"" || c === "'") {
            let j = i + 1;
            while (j < source.length && source[j] !== c && source[j] !== "\n")
                j += source[j] === "\\" ? 2 : 1;
            strings.push({ text: source.slice(i + 1, j), at: i });
            blank(i + 1, j);
            i = j + 1;
            last = c;
            word = "";
            continue;
        }
        if (c === "`") {
            i++;
            template();
            continue;
        }
        if (c === "}" && holes.length > 0 && holes[holes.length - 1] === 0) {
            holes.pop();
            i++;
            template();
            continue;
        }
        if (holes.length > 0 && (c === "{" || c === "}"))
            holes[holes.length - 1] += c === "{" ? 1 : -1;
        if (c === "/" && (last === "" || beforeRegex.test(last) || (/\w/.test(last) && keywords.has(word)))) {
            let j = i + 1, inClass = false;
            while (j < source.length && source[j] !== "\n" && (source[j] !== "/" || inClass)) {
                if (source[j] === "\\")
                    j++;
                else if (source[j] === "[")
                    inClass = true;
                else if (source[j] === "]")
                    inClass = false;
                j++;
            }
            if (source[j] === "/") {
                let k = j + 1;
                while (k < source.length && /[a-z]/i.test(source[k]))
                    k++;
                regexes.push({ body: source.slice(i + 1, j), flags: source.slice(j + 1, k), at: i });
                blank(i + 1, j);
                i = k;
                last = "a";
                word = "";
                continue;
            }
        }
        if (/\w/.test(c))
            word = /\w/.test(last) && last === source[i - 1] ? word + c : c;
        if (!/\s/.test(c))
            last = c;
        i++;
    }
    return { code: out.join(""), strings, regexes };
}

// Spread into arrays and calls is ES2015 and runs; into an object, however many lines it takes,
// it doesn't: where a ... is right inside a {.
function objectSpreads(code) {
    const open = [], found = [];
    for (let i = 0; i < code.length; i++) {
        const c = code[i];
        if (c === "(" || c === "[" || c === "{")
            open.push(c);
        else if (c === ")" || c === "]" || c === "}")
            open.pop();
        else if (code.startsWith("...", i)) {
            if (open[open.length - 1] === "{")
                found.push(i);
            i += 2;
        }
    }
    return found;
}

function scan(source) {
    const { code, strings, regexes } = strip(source);
    const lineAt = (at) => source.slice(0, at).split("\n").length;
    const found = [];
    code.split("\n").forEach((line, i) => {
        for (const [pattern, what] of missing) {
            if (pattern.test(line))
                found.push({ line: i + 1, what });
        }
    });
    for (const at of objectSpreads(code))
        found.push({ line: lineAt(at), what: "spread in an object" });
    for (const regex of regexes) {
        if (regex.flags.includes("s"))
            found.push({ line: lineAt(regex.at), what: "the s flag of a regular expression" });
    }
    for (const text of regexes.map(r => ({ text: r.body, at: r.at })).concat(strings)) {
        if (lookbehind.test(text.text))
            found.push({ line: lineAt(text.at), what: "lookbehind or a named group in a regular expression" });
    }
    return found;
}

function files(dir) {
    const out = [];
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, entry.name);
        if (entry.isDirectory() && entry.name !== "tests")
            out.push(...files(full));
        else if (/\.(qml|js)$/.test(entry.name))
            out.push(full);
    }
    return out;
}

let passed = 0;
function test(name, body) { body(); passed++; console.log("ok", name); }

test("nothing Qt's engine can't run", () => {
    const found = [];
    for (const root of roots) {
        for (const file of files(path.join(repo, root))) {
            for (const hit of scan(fs.readFileSync(file, "utf8")))
                found.push(`${path.relative(repo, file)}:${hit.line}: ${hit.what}`);
        }
    }
    assert.deepStrictEqual(found, []);
});

test("and the scan sees them", () => {
    for (const [source, what] of [
        ["xs.flatMap(x => x)", true], ["const a = { ...b };", true], ["f({ a: 1, ...b })", true],
        ["f({\n    a: 1,\n    ...b\n})", true], ["[...a, ...b]", false], ["f(...args)", false],
        ["a ??= 1", true], ["/(?<=a)b/", true], ["new RegExp(\"(?<year>\\\\d+)\")", true],
        ["/a.b/s.test(x)", true], ["const re = /a/gs;", true], ["/[/]s/.test(x)", false], ["a / b / c", false],
        ["'abc'.at(-1)", true], ["`${x}`.at(0)", true], ["x?.at(0)", true], ["'look.at(1)'", false],
        ["const url = \"https://example.org\"; s.replaceAll(\"a\", \"b\")", true],
        ["// xs.flatMap(f)", false], ["/* { ...a } */", false], ["\"{ ...a }\"", false], ["`${ [...a] } and ...`", false],
        ["xs.toSorted()", true], ["Object.groupBy(xs, f)", true], ["structuredClone(x)", true],
    ]) {
        assert.strictEqual(scan(source).length > 0, what, source);
    }
    assert.deepStrictEqual(scan("f({\n    a: 1,\n    ...b\n})"), [{ line: 3, what: "spread in an object" }]);
});

console.log(`${passed} passed`);
