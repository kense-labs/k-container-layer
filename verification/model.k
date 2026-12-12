import std;
import container_layer from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    var n = 0;
    for mode in 4 { for oldlen in 5 { for newlen in 4 { for limit in 10 {
        var files: container_layer::File[>..] = []; files.push(container_layer::File { "d/a", 0, oldlen, 0 }); files.push(container_layer::File { "dd/b", oldlen, 1, 0 });
        var bytes = str("aaaa"[0..oldlen]); bytes.push(98); let original = str(bytes);
        var items: container_layer::File[>..] = [];
        let name = if mode == 1 { "d/a" } else { "d/c" };
        items.push(container_layer::File { name, 0, newlen, 0 });
        if mode == 2 { items.push(container_layer::File { "d/a", 0, 0, 2 }); }
        if mode == 3 { items.push(container_layer::File { "d", 0, 0, 3 }); }
        let data = "zzz"[0..newlen];
        let expected = if mode == 0 { str(original, data) } else { str("b", data) };
        let ok = limit >= expected.len;
        let rc = container_layer::apply_delta(items, data, limit, files, bytes);
        var post = bytes[..] == original[..] && files.len == 2 && files[0].name[..] == "d/a";
        if ok { post = bytes[..] == expected[..] && files.len == (if mode == 0 { 3 } else { 2 }) && files[files.len - 1].name[..] == name; }
        law(n, ok, rc == 0, post); n += 1;
    } } } }
}
