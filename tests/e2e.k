import std;
import container_layer from "..";
import container_layer.internal.layer_hash;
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
    // Exercise GZIP FNAME+FHCRC + stored/fixed deflate, truncated deflate, raw tar (gzip=false), unsupported entry type, missing EOF, and hex a-f/A-F.
    let gz_layer2 = "\x1f\x8b\x08\x0a\x00\x00\x00\x00\x00\x03\x6c\x61\x79\x65\x72\x2e\x74\x61\x72\x00\x46\x3c\x00\x02\x00\xfd\xff\x00\x00\x63\x60\x18\x05\xa3\x60\x14\x8c\x4c\x00\x00\x2e\xaf\xb5\xef\x00\x04\x00\x00";
    var f2: container_layer::File[>..] = []; var b2 = str("");
    assert(container_layer::unpack_layer(gz_layer2, true, "sha256:5f70bf18a086007016e948b04aed3b82103a36bea41755b6cddfaf10ace3c6ef", 64, f2, b2) == 0);
    let gz_trunc = "\x1f\x8b\x08\x00\x00\x00\x00\x00\x00\x03\xfb";
    assert(container_layer::unpack_layer(gz_trunc, true, "sha256:5f70bf18a086007016e948b04aed3b82103a36bea41755b6cddfaf10ace3c6ef", 64, f2, b2) == 2);
    var raw60 = str(""); for i in 60 { raw60.push(97); }
    let d60 = str("sha256:", layer_hash::sha256_hex(raw60));
    assert(container_layer::unpack_layer(raw60, false, d60, 64, f2, b2) == 4);
    var t1 = str(""); for i in 512 { t1.push(0); }
    t1[0] = 'a'; t1[124] = '0'; t1[156] = '0';
    let ust = "ustar"; for i in 5 { t1[257 + i] = ust[i]; }
    var csum = 0; for j in 512 { csum += if j >= 148 && j < 156 { 32 } else { t1[j] as i64 }; }
    var c = csum; for i in 6 { t1[153 - i] = (48 + (c & 7)) as u8; c >>= 3; }
    assert(container_layer::unpack_layer(t1, false, str("sha256:", layer_hash::sha256_hex(t1)), 64, f2, b2) == 4);
    t1[156] = '2'; csum = 0; for j in 512 { csum += if j >= 148 && j < 156 { 32 } else { t1[j] as i64 }; }
    c = csum; for i in 6 { t1[153 - i] = (48 + (c & 7)) as u8; c >>= 3; }
    assert(container_layer::unpack_layer(t1, false, str("sha256:", layer_hash::sha256_hex(t1)), 64, f2, b2) == 5);
    let hex2 = "000000000001aB00"; for i in 16 { ftr[16 + i] = hex2[i]; }
    ftr[32] = 'S';
    assert(container_layer::estargz_parse_footer(ftr[..], off) && off == 0x1ab00);
    print("E2E OK");
}
