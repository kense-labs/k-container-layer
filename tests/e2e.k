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

    // eStargz 51-byte footer, fuse-overlayfs mount opts, ZFS snapshot, Nix store path
    var ftr: u8[51] = [0; 51];
    ftr[0] = 0x1f; ftr[1] = 0x8b; ftr[2] = 0x08; ftr[3] = 0x04;
    ftr[10] = 26; ftr[11] = 0; ftr[12] = 'S'; ftr[13] = 'G'; ftr[14] = 22; ftr[15] = 0;
    let hexoff = "0000000000010200";
    for i in 16 { ftr[16 + i] = hexoff[i]; }
    let tag = "STARGZ";
    for i in 6 { ftr[32 + i] = tag[i]; }
    var off: i64 = -1;
    assert(container_layer::estargz_parse_footer(ftr[..], off) && off == 0x10200);
    ftr[32] = 'X';
    assert(!container_layer::estargz_parse_footer(ftr[..], off));

    var mopts = str("");
    let lowers: const u8[:][] = ["/var/lib/s1", "/var/lib/s2"];
    assert(container_layer::overlayfs_mount_opts(lowers, "/var/lib/up", "/var/lib/wk", mopts));
    assert(mopts[..] == "lowerdir=/var/lib/s1:/var/lib/s2,upperdir=/var/lib/up,workdir=/var/lib/wk");
    assert(!container_layer::overlayfs_mount_opts(["/var/lib/s1,evil=1"], "/var/lib/up", "/var/lib/wk", mopts));

    var zref = str("");
    assert(container_layer::zfs_snapshot_ref("rpool/k3s/layers", "snap-1", zref) && zref[..] == "rpool/k3s/layers@snap-1");
    assert(!container_layer::zfs_dataset_valid("singlepool"));
    assert(container_layer::nix_store_path_valid("/nix/store/0123456789abcdfghijklmnpqrsvwxyz-busybox-1.36"));
    assert(!container_layer::nix_store_path_valid("/nix/store/eeee456789abcdfghijklmnpqrsvwxyz-busybox-1.36"));
    print("E2E OK");
}
