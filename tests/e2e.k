import std;
import container_layer from "..";
import os;
fn load(name: const u8[:]) -> u8[>..] { var b = str(""); assert(read_file(str("tests/", name, ".gz"), b)); return b; }
fn main() {
    let base = load("base"); var upper = load("upper"); let escape = load("escape"); let dup = load("dup");
    var files: container_layer::File[>..] = []; var buf = str("");
    assert(container_layer::unpack_layer(base, true, "sha256:7f0fff24ec5bf508661b8d12d27d249ab12eec75f839bc515c0e830300696e4f", 10, files, buf) == 0 && files.len == 4 && buf[..] == "oldKgone");
    assert(container_layer::unpack_layer(upper, true, "sha256:7f0fff24ec5bf508661b8d12d27d249ab12eec75f839bc515c0e830300696e4f", 10, files, buf) == 3);
    assert(container_layer::unpack_layer(dup, true, "sha256:bac01590a4cbc50ea5ff3eb3da501e011234968b35f1b5f755b662224f993365", 10, files, buf) == 6);
    assert(container_layer::unpack_layer(escape, true, "sha256:185685bc92cfe6a85a693503e7402b8f1daef5a83ec9309bc444e9a95341036b", 10, files, buf) == 5);
    assert(container_layer::unpack_layer(upper, true, "sha256:28f7fc7604ca6c0542d2006f3763b923ab4f8d7419dd5292558ffb13582cf57a", 4, files, buf) == 1 && files.len == 4 && buf[..] == "oldKgone");
    assert(container_layer::unpack_layer(upper, true, "sha256:28f7fc7604ca6c0542d2006f3763b923ab4f8d7419dd5292558ffb13582cf57a", 5, files, buf) == 0 && files.len == 3 && buf[..] == "newK2");
    assert(files[0].kind == 1 && files[1].name[..] == "etc/new" && files[2].name[..] == "keep" && files[2].start == 3);
    upper[upper.len - 8] ^= 1;
    assert(container_layer::unpack_layer(upper, true, "sha256:28f7fc7604ca6c0542d2006f3763b923ab4f8d7419dd5292558ffb13582cf57a", 5, files, buf) == 2 && buf[..] == "newK2");
    print("E2E OK");
}
