import slot_pool;
import std;

let k = 4;

enum Node {
    Link { count: i64, left: Node&, right: Node& },
    Leaf { txt: u8[..k] },
}

type Rope = slot_pool<Node>;

fn init(rope: Rope&, txt: u8[:]) {
    // set root at index 0
    assert(rope.alloc_index(Node.Leaf { .. }) == 0);
    rope.items[0] = rope.build(txt);
}

recursive fn build(rope: Rope&, txt: u8[:]) -> Node& {
    if txt.len > k {
        let mid = txt.len / 2;
        let left .= build(rope, txt[..mid]);
        let right .= build(rope, txt[mid..]);
        let link = Node.Link { count: mid, left: left, right: right };
        return rope.alloc_ref(link);
    }

    let leaf = Node.Leaf { txt: txt };
    return rope.alloc_ref(leaf);
}

fn insert(rope: Rope&, pos: i64, txt: u8[:]) {
    var cur .= rope.items[0];
    var count = 0;
    loop {
        match cur {
            Link l => {
                if pos < l.count + count {
                    // go left
                    cur = Node.Link { count: l.count + txt.len, left: l.left, right: l.right };
                    cur .= l.left;
                    continue;
                }
                count += l.count;
                cur .= l.right;
            },
            Leaf l => {
                let i = pos - count;
                let new_txt = str(l.txt[..i], txt, l.txt[i..]);
                let built .= rope.build(new_txt);
                cur = built;
                rope.free_ref(built);
                break;
            },
        }
    }
}

fn to_str(rope: Rope&) -> u8[>..] {
    let out: u8[>..] = [];
    let root = rope.items[0];
    root.next(out);
    out
}

recursive fn next(node: Node&, out: u8[>..]&) {
    match node {
        Link l => {
            next(l.left, out);
            next(l.right, out);
        },
        Leaf l => {
            out.append(l.txt);
        },
    }
}

fn main() {
    let rope = Rope {};

    let txt = "The golden goose layed a golden egg.";
    rope.init(txt);

    var out = rope.to_str();

    assert(out == txt);
    print(out);

    rope.insert(4, "|4|");
    rope.insert(14, "|14|");

    out = rope.to_str();
    print(out);
}
