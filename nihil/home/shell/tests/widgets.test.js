const fs = require("fs");
const path = require("path");
const assert = require("assert");
const load = (file, names) => new Function(fs.readFileSync(path.join(__dirname, file), "utf8").replace(".pragma library", "")
    + "\nreturn { " + names + " };")();
const W = load("../services/Widgets.js", "kindOf, several, known, instances, freeName, size, place, read, settle");
const D = load("../background/Desk.js", "clear, grid, room, nearest, beside, scaled, stretched, anchor, spot, column, layout");

let passed = 0;
function test(name, body) { body(); passed++; console.log("ok", name); }

const kinds = ["clock", "calendar", "photo", "note", "github"];

test("photos and notes can be several, the rest one each", () => {
    assert.strictEqual(W.kindOf("photo-12"), "photo");
    assert.strictEqual(W.kindOf("note"), "note");
    assert.strictEqual(W.kindOf("note-2"), "note");
    assert.strictEqual(W.kindOf("clock-2"), "clock-2");
    assert.strictEqual(W.kindOf("photo-1"), "photo-1");
    assert.strictEqual(W.kindOf("photo-02"), "photo-02");
    assert.ok(W.several("photo") && W.several("note-3") && !W.several("clock"));
    assert.ok(W.known("photo-7", kinds) && W.known("clock", kinds));
    assert.ok(!W.known("clock-2", kinds) && !W.known("weather", kinds) && !W.known("photo-1", kinds));
});

test("those of a kind, the first first, by number and not by name", () => {
    assert.deepStrictEqual(W.instances(["clock", "photo-10", "note", "photo-2", "photo"], "photo"), ["photo", "photo-2", "photo-10"]);
    assert.deepStrictEqual(W.instances(["clock"], "note"), []);
});

test("a new one takes the first name no one has", () => {
    assert.strictEqual(W.freeName("photo", [], []), "photo");
    assert.strictEqual(W.freeName("photo", ["photo", "photo-3"], []), "photo-2");
    assert.strictEqual(W.freeName("photo", ["photo"], ["photo-2"]), "photo-3");
    assert.strictEqual(W.freeName("note", ["photo", "photo-2"], []), "note");
});

test("sizes as they're kept", () => {
    assert.strictEqual(W.size(1.25), 1.25);
    assert.deepStrictEqual(W.size([320.4, 248]), [320, 248]);
    for (const bad of [0.2, 4, NaN, "1", [10, 10], [300], [300, 200, 1], [300, Infinity], null])
        assert.strictEqual(W.size(bad), null, String(bad));
});

test("what widgets.json holds, kept to what makes sense", () => {
    const kept = W.read(JSON.stringify({
        on: ["clock", "photo", "photo-2", "photo-2", "weather", "clock-2", 3],
        at: { clock: [16.4, 8], "photo-2": [-1, 0], note: [0, 0], weather: [0, 0] },
        size: { clock: 1.5, "photo-2": [300, 200], note: "big" },
        opts: { github: { user: "poligle", n: 1, ok: true, bad: { a: 1 } }, "note-2": { text: "# Hi" }, weather: { place: "x" }, photo: [1] },
    }), kinds);
    assert.deepStrictEqual(kept.on, ["clock", "photo", "photo-2"]);
    assert.deepStrictEqual(kept.at, { clock: [16, 8], note: [0, 0] });
    assert.deepStrictEqual(kept.size, { clock: 1.5, "photo-2": [300, 200] });
    assert.deepStrictEqual(kept.opts, { github: { user: "poligle", n: 1, ok: true }, "note-2": { text: "# Hi" } });
    assert.deepStrictEqual(W.read(JSON.stringify(["clock", "nope"]), kinds).on, ["clock"]);
    assert.strictEqual(W.read(JSON.stringify({ at: {} }), kinds).on, null);
    assert.strictEqual(W.read("not json", kinds), null);
});

test("places kept by their edges, and those kept before from the top left", () => {
    assert.deepStrictEqual(W.place([16.4, 8, "right", "bottom"]), [16, 8, "right", "bottom"]);
    assert.deepStrictEqual(W.place([40, 300]), [40, 300]);
    for (const bad of [[1, 2, "middle", "top"], [1, 2, "left"], [1, 2, "left", "top", 3], [-1, 0, "left", "top"], [1, NaN], "0,0", null])
        assert.strictEqual(W.place(bad), null, JSON.stringify(bad));
    const kept = W.read(JSON.stringify({ at: { clock: [0, 208], calendar: [24, 0, "right", "top"], github: [0, 0, "left", "under"] } }), kinds);
    assert.deepStrictEqual(kept.at, { clock: [0, 208], calendar: [24, 0, "right", "top"] });
});

test("pictures once arranging ends", () => {
    // photo-2 got a new picture, photo-3 came and went, photo-4 was thrown away, photo-5 is new.
    const on = ["photo", "photo-2", "photo-5"];
    assert.deepStrictEqual(W.settle(true, on, ["photo-4"], ["photo-2", "photo-3", "photo-5"]),
        { remove: ["photo-4", "photo-4.staged", "photo-3.staged"], move: ["photo-2", "photo-5"] });
    assert.deepStrictEqual(W.settle(false, on, ["photo-4"], ["photo-2", "photo-3", "photo-5"]),
        { remove: ["photo-2.staged", "photo-3.staged", "photo-5.staged"], move: [] });
    // One given a picture and then thrown away goes with both.
    assert.deepStrictEqual(W.settle(true, ["photo"], ["photo-2"], ["photo-2"]), { remove: ["photo-2", "photo-2.staged"], move: [] });
});

const desk = { w: 1000, h: 600 };
const box = (x, y, w, h) => ({ x: x, y: y, w: w, h: h });
const s = { gap: 16, cell: 8, smallest: 0.75, largest: 2.5 };

test("a place on the grid, clear of the others", () => {
    assert.deepStrictEqual(D.room(100, 100, 3, 5, [], desk, 16, 8), { x: 0, y: 8 });
    const taken = [box(0, 0, 200, 200)];
    const at = D.room(100, 100, 0, 0, taken, desk, 16, 8);
    assert.ok(D.clear(box(at.x, at.y, 100, 100), taken, 16));
    assert.ok(at.x % 8 === 0 && at.y % 8 === 0);
    // Within the desk, however far it's asked, and right up against its edges.
    assert.deepStrictEqual(D.room(100, 100, 5000, 5000, [], desk, 16, 8), { x: 900, y: 500 });
    // The nearest place free, a gap from the one in the way.
    assert.deepStrictEqual(D.room(100, 100, 150, 0, taken, desk, 16, 8), { x: 216, y: 0 });
    // Bigger than the desk, nowhere.
    assert.strictEqual(D.room(1200, 100, 0, 0, [], desk, 16, 8), null);
});

test("the grid counts from the nearer edge, so the last place is up against it", () => {
    // A desk 1820 wide, as on a screen 1920 wide with the bar: a card 320 wide goes up to 1500.
    const wide = { w: 1820, h: 1136 };
    assert.strictEqual(D.grid(13, 1500, 8, Math.round), 16);
    assert.strictEqual(D.grid(1497, 1500, 8, Math.round), 1500);
    assert.strictEqual(D.grid(1490, 1500, 8, Math.round), 1492);
    assert.strictEqual(D.grid(1490, 1500, 8, Math.ceil), 1492);
    assert.strictEqual(D.grid(1490, 1500, 8, Math.floor), 1484);
    assert.deepStrictEqual(D.room(320, 200, 1497, 933, [], wide, 16, 8), { x: 1500, y: 936 });
    assert.deepStrictEqual(D.room(320, 200, 1497, 931, [], wide, 16, 8), { x: 1500, y: 928 });
    // Beside one up against the edge, a gap from it, wherever that falls.
    const right = box(1500, 0, 320, 200);
    assert.deepStrictEqual(D.room(320, 200, 1300, 0, [right], wide, 16, 8), { x: 1164, y: 0 });
});

// Notes as they come, 280 × 168, a gap apart in rows and columns from the top left.
const notes = (columns, rows) => {
    const out = [];
    for (let i = 0; i < columns; i++)
        for (let j = 0; j < rows; j++)
            out.push(box(i * 296, j * 184, 280, 168));
    return out;
};
const qhd = { w: 2460, h: 1376 };

test("all of the desk is looked at, however far the room is", () => {
    const left = notes(5, 7);
    const at = D.room(280, 168, 0, 0, left, qhd, 16, 8);
    assert.ok(at !== null && at.x >= 1480 && D.clear(box(at.x, at.y, 280, 168), left, 16), JSON.stringify(at));
    const next = D.beside(left[0], 280, 168, left.slice(1), qhd, 16, 8);
    assert.ok(next !== null && D.clear(box(next.x, next.y, 280, 168), left, 16), JSON.stringify(next));
});

test("a desk with no room left has no place, beside one or anywhere", () => {
    const full = notes(8, 7);
    assert.strictEqual(D.room(280, 168, 0, 0, full, qhd, 16, 8), null);
    assert.strictEqual(D.beside(full[0], 280, 168, full.slice(1), qhd, 16, 8), null);
    // A smaller one still fits in what's left at the foot.
    assert.ok(D.room(200, 80, 0, 1376, full, qhd, 16, 8) !== null);
});

test("beside one: right or left, then under or over, then the nearest", () => {
    const note = box(0, 0, 240, 160);
    assert.deepStrictEqual(D.beside(note, 240, 160, [], desk, 16, 8), { x: 256, y: 0 });
    assert.deepStrictEqual(D.beside(note, 240, 160, [box(256, 0, 100, 100)], desk, 16, 8), { x: 0, y: 176 });
    const right = box(760, 0, 240, 160);
    assert.deepStrictEqual(D.beside(right, 240, 160, [], desk, 16, 8), { x: 504, y: 0 });
    // Hemmed in on both sides and below: the nearest place free, clear of it too.
    const hemmed = box(400, 0, 200, 160);
    const around = [box(0, 0, 384, 600), box(616, 0, 384, 600), box(400, 176, 200, 100)];
    const at = D.beside(hemmed, 100, 100, around, desk, 16, 8);
    assert.ok(D.clear(box(at.x, at.y, 100, 100), around.concat([hemmed]), 16), JSON.stringify(at));
    // Nowhere free: nowhere.
    assert.strictEqual(D.beside(note, 240, 160, [box(256, 0, 744, 600), box(0, 176, 256, 424)], desk, 16, 8), null);
});

test("growing as a whole stops short of the one in its way", () => {
    const clock = { x: 0, y: 0, base: 320, tall: 185 };
    assert.strictEqual(D.scaled(clock, 1, 160, 60, [box(344, 0, 320, 148)], desk, s), 328 / 320);
    assert.strictEqual(D.scaled(clock, 1, 2000, 2000, [], desk, s), 2.5);
    assert.strictEqual(D.scaled(clock, 1, 2000, 2000, [], { w: 1000, h: 400 }, s), Math.floor(320 * 400 / 185 / 8) * 8 / 320);
    assert.strictEqual(D.scaled(clock, 1, -1000, -1000, [], desk, s), 0.75);
    // One it overlapped from the start doesn't hold it back.
    assert.strictEqual(D.scaled(clock, 1, 64, 0, [box(100, 100, 50, 50)], desk, s), 384 / 320);
    // Its height, taken up to the grid, stays within the desk too: 185 × 2.15 is 400.
    const most = D.scaled(clock, 1, 2000, 2000, [], { w: 1000, h: 404 }, s);
    assert.strictEqual(most, 688 / 320);
    assert.ok(Math.ceil(185 * most / 8) * 8 <= 404);
});

test("made to any shape, back to the edge that gives up less", () => {
    const photo = { x: 0, y: 0, least: { w: 160, h: 120 } };
    const from = { w: 320, h: 248 };
    assert.deepStrictEqual(D.stretched(photo, from, 100, -50, [], desk, s), { w: 416, h: 192 });
    assert.deepStrictEqual(D.stretched(photo, from, -1000, -1000, [], desk, s), { w: 160, h: 120 });
    assert.deepStrictEqual(D.stretched(photo, from, 5000, 5000, [], desk, s), { w: 1000, h: 600 });
    // One under it: the height gives way, as the width is free.
    assert.deepStrictEqual(D.stretched(photo, from, 200, 200, [box(0, 300, 320, 100)], desk, s), { w: 520, h: 280 });
    // One right of it: the width gives way.
    assert.deepStrictEqual(D.stretched(photo, from, 200, 100, [box(400, 0, 100, 600)], desk, s), { w: 384, h: 344 });
    // One across its corner: whichever gives up less.
    const corner = [box(400, 300, 100, 100)];
    assert.deepStrictEqual(D.stretched(photo, from, 300, 100, corner, desk, s), { w: 616, h: 280 });
    assert.deepStrictEqual(D.stretched(photo, from, 100, 300, corner, desk, s), { w: 384, h: 544 });
});

// The desk on a screen with the bar, as Desktop.qml works it out: 24 from the frame all round.
const screen = (w, h) => ({ w: w - 44 - 24 - 8 - 24, h: h - 8 - 24 - 8 - 24 });
const sized = { clock: [320, 192], network: [320, 128], calendar: [320, 376], system: [320, 152], media: [320, 160],
                weather: [320, 216], photo: [320, 248], note: [280, 176], github: [465, 120] };
const card = (name, at) => ({ name: name, w: sized[name][0], h: sized[name][1], at: at });
const ls = { gap: 16, cell: 8, column: 320 };
const boxes = (cards, out) => cards.map(c => box(out[c.name].x, out[c.name].y, c.w, c.h));
const apart = (cards, out, gap) => boxes(cards, out).every((b, i, all) => D.clear(b, all.filter((o, j) => j !== i), gap));
const inside = (cards, out, desk) => boxes(cards, out).every(b => b.x >= 0 && b.y >= 0 && b.x + b.w <= desk.w && b.y + b.h <= desk.h);

test("kept by the edges it's nearest to, and put back by them", () => {
    const big = screen(2560, 1440);
    assert.deepStrictEqual(big, qhd);
    assert.deepStrictEqual(D.anchor(box(0, 208, 320, 376), big), [0, 208, "left", "top"]);
    assert.deepStrictEqual(D.anchor(box(2140, 0, 320, 160), big), [0, 0, "right", "top"]);
    assert.deepStrictEqual(D.anchor(box(1995, 1256, 465, 120), big), [0, 0, "right", "bottom"]);
    assert.deepStrictEqual(D.anchor(box(0, 600, 320, 216), big), [0, 560, "left", "bottom"]);
    // Halfway, the top left; past an edge, up against it.
    assert.deepStrictEqual(D.anchor(box(1070, 528, 320, 320), big), [1070, 528, "left", "top"]);
    assert.deepStrictEqual(D.anchor(box(2300, 0, 320, 160), big), [0, 0, "right", "top"]);
    for (const b of [box(0, 208, 320, 376), box(2140, 0, 320, 160), box(1995, 1256, 465, 120), box(0, 600, 320, 216)])
        assert.deepStrictEqual(D.spot(D.anchor(b, big), b.w, b.h, big), { x: b.x, y: b.y, pushed: false });
    // An older place, from the top left, as it was.
    assert.deepStrictEqual(D.spot([40, 300], 320, 192, big), { x: 40, y: 300, pushed: false });
    assert.deepStrictEqual(D.spot([2300, 0], 320, 192, big), { x: 2140, y: 0, pushed: true });
});

test("places kept from the top left show where they did, and are kept by their edges when written", () => {
    const big = screen(2560, 1440);
    const before = { clock: [0, 0], calendar: [0, 208], weather: [0, 600], media: [2140, 0], github: [1995, 1256] };
    const kept = W.read(JSON.stringify({ on: Object.keys(before), at: before }), Object.keys(sized));
    assert.deepStrictEqual(kept.at, before);
    const cards = kept.on.map(name => card(name, kept.at[name]));
    const read = D.layout(cards, big, ls);
    for (const name of kept.on)
        assert.deepStrictEqual(read[name], { x: before[name][0], y: before[name][1] }, name);
    // Written, each by its nearest edges; read again, all where they were.
    const written = {};
    for (const c of cards)
        written[c.name] = D.anchor(box(read[c.name].x, read[c.name].y, c.w, c.h), big);
    assert.deepStrictEqual(written, { clock: [0, 0, "left", "top"], calendar: [0, 208, "left", "top"], weather: [0, 560, "left", "bottom"],
                                      media: [0, 0, "right", "top"], github: [0, 0, "right", "bottom"] });
    assert.deepStrictEqual(D.layout(cards.map(c => card(c.name, W.read(JSON.stringify({ at: written }), Object.keys(sized)).at[c.name])), big, ls), read);
});

test("from 2560 × 1440 to 1366 × 768, each keeps to its corner, and those in the way find room", () => {
    const big = screen(2560, 1440), small = screen(1366, 768);
    assert.deepStrictEqual(small, { w: 1266, h: 704 });
    const at = { clock: box(0, 0), calendar: box(0, 208), weather: box(0, 600), note: box(336, 0), media: box(2140, 0),
                 photo: box(2140, 176), github: box(1995, 1256), system: box(900, 0) };
    const cards = Object.keys(at).map(name => card(name, D.anchor(box(at[name].x, at[name].y, sized[name][0], sized[name][1]), big)));
    const kept = JSON.stringify(cards);
    const there = D.layout(cards, big, ls);
    for (const c of cards)
        assert.deepStrictEqual(there[c.name], { x: at[c.name].x, y: at[c.name].y }, c.name);
    const here = D.layout(cards, small, ls);
    // By the left and the top, where they were; by the right or the foot, as far from them.
    assert.deepStrictEqual(here.clock, { x: 0, y: 0 });
    assert.deepStrictEqual(here.calendar, { x: 0, y: 208 });
    assert.deepStrictEqual(here.note, { x: 336, y: 0 });
    assert.deepStrictEqual(here.media, { x: 946, y: 0 });
    assert.deepStrictEqual(here.photo, { x: 946, y: 176 });
    assert.deepStrictEqual(here.github, { x: 801, y: 584 });
    // The weather, by the foot, would be over the clock, and the system over the music: each goes
    // to the nearest place free, none is cut by an edge and none is over another.
    assert.notDeepStrictEqual(here.weather, { x: 0, y: 0 });
    assert.notDeepStrictEqual(here.system, { x: 900, y: 0 });
    assert.ok(inside(cards, here, small) && apart(cards, here, 0), JSON.stringify(here));
    for (const name of ["weather", "system"]) {
        const others = cards.filter(c => c.name !== name);
        assert.ok(D.clear(box(here[name].x, here[name].y, sized[name][0], sized[name][1]), boxes(others, here), 16), name);
        assert.ok(here[name].over === undefined, name);
    }
    // Nothing of that is kept: back on the big screen, all are where they were.
    assert.strictEqual(JSON.stringify(cards), kept);
    assert.deepStrictEqual(D.layout(cards, big, ls), there);
});

test("one that runs into another goes as short a way as it can, whichever was turned on first", () => {
    // 4 from the right edge, as the grid from the left had it; the calendar over the weather keeps
    // room for six weeks and three rows now.
    const wide = screen(1920, 1200);
    const cards = [card("calendar", [4, 0, "right", "top"]), card("weather", [4, 312, "right", "top"])];
    cards[0].h = 344;
    const out = { calendar: { x: 1496, y: 0 }, weather: { x: 1496, y: 360 } };
    assert.deepStrictEqual(D.layout(cards, wide, ls), out);
    assert.deepStrictEqual(D.layout(cards.slice().reverse(), wide, ls), out);
});

test("turned on with no place, down the columns, none over another", () => {
    const small = screen(1366, 768);
    const cards = Object.keys(sized).map(name => card(name, null));
    const out = D.layout(cards, small, ls);
    // Down the first column while each fits; the calendar doesn't under the clock and the network,
    // and starts the next one, as the photo does the third.
    assert.deepStrictEqual(out, { clock: { x: 0, y: 0 }, network: { x: 0, y: 208 }, calendar: { x: 336, y: 0 }, system: { x: 0, y: 352 },
                                  media: { x: 0, y: 520 }, weather: { x: 336, y: 392 }, photo: { x: 672, y: 0 }, note: { x: 672, y: 264 },
                                  github: { x: 672, y: 456 } });
    assert.ok(inside(cards, out, small) && apart(cards, out, 16), JSON.stringify(out));
    // Turned on one at a time, each kept where it showed, they go to the same places.
    const one = [];
    for (const name of Object.keys(sized)) {
        const at = D.layout(one.concat([card(name, null)]), small, ls)[name];
        one.push(card(name, D.anchor(box(at.x, at.y, sized[name][0], sized[name][1]), small)));
    }
    assert.deepStrictEqual(D.layout(one, small, ls), out);
    // Around those with places.
    const placed = [card("clock", [0, 0, "left", "top"]), card("media", [0, 0, "right", "top"]), card("weather", null), card("calendar", null)];
    assert.deepStrictEqual(D.layout(placed, small, ls), { clock: { x: 0, y: 0 }, media: { x: 946, y: 0 }, weather: { x: 0, y: 208 }, calendar: { x: 336, y: 0 } });
    // With no column left with room, the nearest place free to the top left; on a desk with no
    // room, over another.
    const single = D.layout([card("clock", [0, 0, "left", "top"]), card("note", null), card("github", null)], { w: 800, h: 400 },
                                { gap: 16, cell: 8, column: 800 });
    assert.deepStrictEqual(single, { clock: { x: 0, y: 0 }, note: { x: 0, y: 208 }, github: { x: 296, y: 208 } });
    const tiny = D.layout([card("clock", null), card("calendar", null)], { w: 400, h: 400 }, ls);
    assert.deepStrictEqual(tiny.clock, { x: 0, y: 0 });
    assert.strictEqual(tiny.calendar.over, true);
});

console.log(passed, "passed");
