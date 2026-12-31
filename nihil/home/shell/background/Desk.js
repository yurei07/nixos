.pragma library

// Where widgets go on the desktop, as plain boxes { x, y, w, h } in the desk's pixels: on a grid
// of `cell` counted from the edge each is nearest to, within the desk { w, h }, and a `gap` clear
// of each other.

function clear(box, others, gap) {
    return others.every(o => box.x + box.w + gap <= o.x || box.x >= o.x + o.w + gap
        || box.y + box.h + gap <= o.y || box.y >= o.y + o.h + gap);
}

// v on the grid between 0 and far, where one right up against the far edge starts: counted from
// the end it's nearer, so the last place is up against that edge as the first is against the
// other. `round` takes it to the nearest step (Math.round), or to none before v (Math.ceil) or
// after it (Math.floor).
function grid(v, far, cell, round) {
    return v <= far - v ? round(v / cell) * cell : far + round((v - far) / cell) * cell;
}

// The place on the grid nearest (x, y) where a w × h box fits, or null if the desk has none.
function room(w, h, x, y, others, desk, gap, cell) {
    const fw = desk.w - w, fh = desk.h - h;
    return nearest(w, h, Math.max(0, Math.min(fw, grid(x, fw, cell, Math.round))), Math.max(0, Math.min(fh, grid(y, fh, cell, Math.round))),
                   others, desk, gap);
}

// The place nearest (x, y) where a w × h box fits, or null if the desk has none. Where (x, y) is
// taken, the nearest place free is a gap from another box or up against an edge of the desk, or
// level with (x, y), on each axis: those are all it tries, so all of the desk is looked at.
function nearest(w, h, x, y, others, desk, gap) {
    const free = (px, py) => clear({ x: px, y: py, w: w, h: h }, others, gap);
    if (x >= 0 && y >= 0 && x + w <= desk.w && y + h <= desk.h && free(x, y))
        return { x: x, y: y };
    const xs = [x, 0, desk.w - w], ys = [y, 0, desk.h - h];
    for (const o of others) {
        xs.push(o.x + o.w + gap, o.x - gap - w);
        ys.push(o.y + o.h + gap, o.y - gap - h);
    }
    let best = null, far = Infinity;
    for (const px of xs) {
        if (px < 0 || px + w > desk.w)
            continue;
        for (const py of ys) {
            const d = (px - x) * (px - x) + (py - y) * (py - y);
            if (py >= 0 && py + h <= desk.h && d < far && free(px, py)) {
                best = { x: px, y: py };
                far = d;
            }
        }
    }
    return best;
}

// Beside a box, right of it or left, if there's room; else under it or over it; else wherever is
// nearest; null if nowhere is free.
function beside(box, w, h, others, desk, gap, cell) {
    const all = others.concat([box]);
    const ways = [[box.x + box.w + gap, box.y], [box.x - gap - w, box.y], [box.x, box.y + box.h + gap], [box.x, box.y - gap - h]];
    for (const [x, y] of ways) {
        if (x >= 0 && y >= 0 && x + w <= desk.w && y + h <= desk.h && clear({ x: x, y: y, w: w, h: h }, all, gap))
            return { x: x, y: y };
    }
    return room(w, h, box.x + box.w + gap, box.y, all, desk, gap, cell);
}

// How big one that grows as a whole gets as its corner goes (dx, dy) from where it was at size
// `from`: card { x, y, base, tall } is at its top left, and base × tall its size at 1. Its
// width on the grid, within the desk, and short of the others it would run into; its height, as
// it's taken up to the grid, too.
function scaled(card, from, dx, dy, others, desk, s) {
    const down = v => Math.floor(v / s.cell) * s.cell;
    const want = Math.max(from + dx / card.base, from + dy / card.tall);
    let most = Math.min(s.largest, (desk.w - card.x) / card.base, down(desk.h - card.y) / card.tall);
    for (const o of others) {
        if (o.x + o.w + s.gap <= card.x || o.y + o.h + s.gap <= card.y)
            continue;
        const room = Math.max((o.x - card.x - s.gap) / card.base, down(o.y - card.y - s.gap) / card.tall);
        if (room >= from - 0.001)
            most = Math.min(most, room);
    }
    const size = Math.max(s.smallest, Math.min(most, want));
    const snapped = Math.round(card.base * size / s.cell) * s.cell / card.base;
    return snapped > most ? Math.floor(card.base * most / s.cell) * s.cell / card.base : Math.max(s.smallest, snapped);
}

// The width and height of one made to any shape as its corner goes (dx, dy) from `from` { w, h }:
// card { x, y, least: { w, h } }. Within the desk, and against each one it would run into, back
// to its edge on the side that gives up less.
function stretched(card, from, dx, dy, others, desk, s) {
    let w = Math.min(Math.max(card.least.w, from.w + dx), desk.w - card.x);
    let h = Math.min(Math.max(card.least.h, from.h + dy), desk.h - card.y);
    for (const o of others) {
        // Left of it or over it, never in the way; in the way from the start, nothing to keep clear.
        if (o.x + o.w + s.gap <= card.x || o.y + o.h + s.gap <= card.y)
            continue;
        if (card.x + from.w + s.gap > o.x && card.y + from.h + s.gap > o.y)
            continue;
        if (card.x + w + s.gap <= o.x || card.y + h + s.gap <= o.y)
            continue;
        const across = o.x - s.gap - card.x, under = o.y - s.gap - card.y;
        if (across >= card.least.w && (w - across <= h - under || under < card.least.h))
            w = across;
        else
            h = Math.max(card.least.h, under);
    }
    return { w: Math.max(card.least.w, Math.floor(w / s.cell) * s.cell), h: Math.max(card.least.h, Math.floor(h / s.cell) * s.cell) };
}

// A place as it's kept, from the box where it shows: [x, y, "left" or "right", "top" or "bottom"],
// how far the box is from the edges of the desk it's nearest to, across and down. Kept so, it
// stays by them on a desk of another size, as a corner does.
function anchor(box, desk) {
    const right = desk.w - box.x - box.w, bottom = desk.h - box.y - box.h;
    return [Math.round(Math.max(0, Math.min(box.x, right))), Math.round(Math.max(0, Math.min(box.y, bottom))),
            right < box.x ? "right" : "left", bottom < box.y ? "bottom" : "top"];
}

// Where a place kept puts a w × h box on the desk as it is now: its top left, within the desk, and
// whether that pushed it in from an edge. One kept before places kept to edges, [x, y], is from
// the top left, as it was.
function spot(at, w, h, desk) {
    const x = at[2] === "right" ? desk.w - w - at[0] : at[0], y = at[3] === "bottom" ? desk.h - h - at[1] : at[1];
    const inX = Math.max(0, Math.min(desk.w - w, x)), inY = Math.max(0, Math.min(desk.h - h, y));
    return { x: inX, y: inY, pushed: inX !== x || inY !== y };
}

// The first place free for a w × h box going down the desk's columns, `pitch` apart from the
// left, one after the other: in each, at the top or a gap under another box. null if no column
// has room.
function column(w, h, others, desk, gap, pitch) {
    const ys = [0].concat(others.map(o => o.y + o.h + gap)).sort((a, b) => a - b);
    for (let x = 0; x + w <= desk.w; x += pitch) {
        for (const y of ys) {
            if (y + h <= desk.h && clear({ x: x, y: y, w: w, h: h }, others, gap))
                return { x: x, y: y };
        }
    }
    return null;
}

// Where each card { name, w, h, at } shows on the desk, by name: { x, y }, with `over` when it
// has nowhere to go but over another. Cards come in the order they were turned on, with `at` as
// kept, or null; s is { gap, cell, column }, column the width of the columns. Those kept go where
// their edges put them, first those that fit there and then those pushed in from an edge, each
// time those nearest their corners first. One that runs into one laid out before it goes to the
// nearest place free while the desk is this size, and stays where it is if there's none. Then
// those never put anywhere go down the columns, each in the first place free; with none, the
// nearest to the top left.
function layout(cards, desk, s) {
    const out = {}, laid = [];
    const lay = (card, at, over) => {
        out[card.name] = over ? { x: at.x, y: at.y, over: true } : { x: at.x, y: at.y };
        laid.push({ x: at.x, y: at.y, w: card.w, h: card.h });
    };
    const kept = cards.filter(card => card.at !== null).map(card => ({ card: card, at: spot(card.at, card.w, card.h, desk) }))
        .sort((a, b) => a.card.at[0] + a.card.at[1] - b.card.at[0] - b.card.at[1] || a.at.y - b.at.y || a.at.x - b.at.x);
    for (const pushed of [false, true]) {
        for (const one of kept) {
            if (one.at.pushed !== pushed)
                continue;
            const box = { x: one.at.x, y: one.at.y, w: one.card.w, h: one.card.h };
            const at = clear(box, laid, 0) ? one.at : nearest(box.w, box.h, box.x, box.y, laid, desk, s.gap);
            lay(one.card, at !== null ? at : one.at, at === null);
        }
    }
    for (const card of cards.filter(card => card.at === null)) {
        const at = column(card.w, card.h, laid, desk, s.gap, s.column + s.gap) || room(card.w, card.h, 0, 0, laid, desk, s.gap, s.cell);
        lay(card, at !== null ? at : { x: 0, y: 0 }, at === null);
    }
    return out;
}
