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

    // 800..815 (16): eStargz 51-byte footer parsing
    for i in 16 {
        var ftr: u8[51] = [0; 51];
        ftr[0] = 0x1f; ftr[1] = 0x8b; ftr[2] = 0x08; ftr[3] = 0x04;
        ftr[10] = 26; ftr[11] = 0; ftr[12] = 'S'; ftr[13] = 'G'; ftr[14] = 22; ftr[15] = 0;
        let ho = if i == 1 { "0000000000000000" } else if i == 2 { "0000000000abcdef" } else if i == 3 { "7fffffffffffffff" } else { "0000000000001000" };
        for j in 16 { ftr[16 + j] = ho[j]; }
        let tg = "STARGZ";
        for j in 6 { ftr[32 + j] = tg[j]; }
        if i == 4 { ftr[0] = 0; }
        if i == 5 { ftr[3] = 0; }
        if i == 6 { ftr[10] = 20; }
        if i == 7 { ftr[12] = 'X'; }
        if i == 8 { ftr[32] = 'Z'; }
        if i == 9 { ftr[16] = '8'; }
        if i == 10 { ftr[20] = 'g'; }
        var off: i64 = 99;
        let ok = if i >= 11 { container_layer::estargz_parse_footer(ftr[..50], off) } else { container_layer::estargz_parse_footer(ftr[..], off) };
        let want = i < 4;
        let post = if ok { off >= 0 } else { off == 99 };
        law(n, want, ok, post); n += 1;
    }

    // 816..831 (16): fuse-overlayfs mount options injection guard
    let ov_lows: const u8[:][] = [
        "/var/s1", "/a/b/c", "/var/s1,rw", "/var/s1:inject",
        "relative/path", "/var/../etc", "/var/ s1", "",
    ];
    for li in 8 {
        for same_uw in 2 {
            var out = str("keep");
            let up = "/var/up";
            let wk = if same_uw == 1 { "/var/up" } else { "/var/wk" };
            let ok = container_layer::overlayfs_mount_opts([ov_lows[li]], up, wk, out);
            let want = li < 2 && same_uw == 0;
            let post = if ok { starts_with(out[..], "lowerdir=") } else { out[..] == "keep" };
            law(n, want, ok, post); n += 1;
        }
    }

    // 832..847 (16): ZFS dataset & snapshot validation
    let zds: const u8[:][] = ["rpool/k3s", "rpool/k3s/l1", "rpool", "/rpool/k3s", "rpool/k3s/", "rpool/a@b", "rpool/..", "rpool/bad name"];
    for zi in 8 {
        for sbad in 2 {
            var out = str("keep");
            let ok = container_layer::zfs_snapshot_ref(zds[zi], if sbad == 1 { "bad/snap" } else { "snap1" }, out);
            let want = zi < 2 && sbad == 0;
            let post = if ok { contains(out[..], '@') } else { out[..] == "keep" };
            law(n, want, ok, post); n += 1;
        }
    }

    // 848..863 (16): Nix store path validation (32-char Nix base32 excludes e/o/t/u)
    let nix_paths: const u8[:][] = [
        "/nix/store/0123456789abcdfghijklmnpqrsvwxyz-busybox",
        "/nix/store/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa-k3s-1.37",
        "/nix/store/99999999999999999999999999999999-a+b_c.d",
        "/nix/store/zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz-pkg",
        "/nix/store/e123456789abcdfghijklmnpqrsvwxyz-busybox",
        "/nix/store/o123456789abcdfghijklmnpqrsvwxyz-busybox",
        "/nix/store/t123456789abcdfghijklmnpqrsvwxyz-busybox",
        "/nix/store/u123456789abcdfghijklmnpqrsvwxyz-busybox",
        "/nix/store/0123456789abcdfghijklmnpqrsvwxy-short",
        "/nix/store/0123456789abcdfghijklmnpqrsvwxyz_nodash",
        "/nix/store/0123456789abcdfghijklmnpqrsvwxyz-.hidden",
        "/nix/store/0123456789abcdfghijklmnpqrsvwxyz-bad/path",
        "/nix/store/0123456789abcdfghijklmnpqrsvwxyz-",
        "/var/store/0123456789abcdfghijklmnpqrsvwxyz-busybox",
        "/nix/store/A123456789abcdfghijklmnpqrsvwxyz-upper",
        "",
    ];
    for i in 16 {
        let ok = container_layer::nix_store_path_valid(nix_paths[i]);
        law(n, i < 4, ok, true); n += 1;
    }
}
