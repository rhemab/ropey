import slot_pool;
import std;
import os;

let k = 64;

enum Node {
    Link { count: i64, left: i64, right: i64 },
    Leaf { txt: u8[..k] },
}

type Rope = slot_pool<Node>;

fn init(rope: Rope&, txt: u8[:]) {
    // reserve slot 0 for the root
    let root = rope.alloc_index(Node.Leaf { .. });
    assert(root == 0);
    let b = rope.build(txt);
    rope.items[0] = rope.items[b];    // copy the built root into slot 0
    rope.free(b);
}

recursive fn build(rope: Rope&, txt: u8[:]) -> i64 {
    if txt.len > k {
        let mid = txt.len / 2;
        let left = build(rope, txt[..mid]);
        let right = build(rope, txt[mid..]);
        return rope.alloc_index(Node.Link { count: mid, left: left, right: right });
    }
    return rope.alloc_index(Node.Leaf { txt: txt });
}

fn insert(rope: Rope&, pos: i64, txt: u8[:]) {
    var i = 0;
    var count = 0;
    loop {
        let node = rope.items[i];
        match node {
            Link l => {
                if pos < l.count + count {
                    // go left: the left side grows
                    rope.items[i] = Node.Link { count: l.count + txt.len, left: l.left, right: l.right };
                    i = l.left;
                    continue;
                }
                count += l.count;
                i = l.right;
            },
            Leaf l => {
                let off = pos - count;
                let new_txt = str(l.txt[..off], txt, l.txt[off..]);
                let b = rope.build(new_txt);
                rope.items[i] = rope.items[b];   // replace the leaf in place
                rope.free(b);
                break;
            },
        }
    }
}

recursive fn cut(rope: Rope&, i: i64, start: i64, end: i64) -> i64 {
    // removes [start, end) inside this subtree, returns how many chars went
    let node = rope.items[i];
    match node {
        Leaf l => {
            let b = min(end, l.txt.len);
            if start >= b { return 0; }
            rope.items[i] = Node.Leaf { txt: str(l.txt[..start], l.txt[b..]) };
            return b - start;
        },
        Link l => {
            var gone = 0;
            var total = 0;
            if start < l.count {
                gone = cut(rope, l.left, start, min(end, l.count));
                total += gone;
            }
            if end > l.count {
                total += cut(rope, l.right, max(start, l.count) - l.count, end - l.count);
            }

            rope.items[i] = Node.Link { count: l.count - gone, left: l.left, right: l.right };

            // a fork with an empty child is pointless: the survivor takes its place
            if is_empty(rope, l.left) {
                rope.items[i] = rope.items[l.right];
                rope.free(l.left);
                rope.free(l.right);
            } else if is_empty(rope, l.right) {
                rope.items[i] = rope.items[l.left];
                rope.free(l.right);
                rope.free(l.left);
            }
            return total;
        },
    }
}

recursive fn read(rope: Rope&, i: i64, start: i64, end: i64, out: u8[>..]&) {
    let node = rope.items[i];
    match node {
        Leaf l => {
            let b = min(end, l.txt.len);
            guard start < b;
            out.append(l.txt[start..b]);
        },
        Link l => {
            if start < l.count {
                read(rope, l.left, start, min(end, l.count), out);
            }
            if end > l.count {
                read(rope, l.right, max(start, l.count) - l.count, end - l.count, out);
            }
        },
    }
}

fn slice(rope: Rope&, start: i64, end: i64) -> u8[>..] {
    var out: u8[>..] = [];
    if start >= 0 && start <= end {
        read(rope, 0, start, end, out);
    }
    out
}

fn is_empty(rope: Rope&, i: i64) -> bool {
    let node = rope.items[i];
    match node {
        Leaf l => l.txt.len == 0,
        Link => false,
    }
}

fn remove(rope: Rope&, start: i64, end: i64) -> bool {
    if start < 0 || start > end { return false; }
    cut(rope, 0, start, end);
    true
}

fn to_str(rope: Rope&) -> u8[>..] {
    var out: u8[>..] = [];
    next(rope, 0, out);
    out
}

recursive fn next(rope: Rope&, i: i64, out: u8[>..]&) {
    let node = rope.items[i];
    match node {
        Link l => {
            next(rope, l.left, out);
            next(rope, l.right, out);
        },
        Leaf l => {
            out.append(l.txt);
        },
    }
}

fn main() {
    var path = "./main.goose";
    let args = args();
    if args.len > 1 {
        path = args[1];
    }

    let txt: u8[>..] = [];
    guard read_file(path, txt);

    let rope = Rope {};
    rope.init(txt);
}
