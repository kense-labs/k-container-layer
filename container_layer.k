namespace container_layer;
import std;
import .internal.layer_gzip;
import .internal.layer_hash;
struct File { name: u8[..256] = "", start: i64 = 0, size: i64 = 0, kind: i64 = 0 }
inline fn layer_diagnostic(rc: i64) -> const u8[:] {
    if rc == 0 { return "ok"; } if rc == 1 { return "layer exceeds budget"; } if rc == 2 { return "gzip error"; } if rc == 3 { return "diff ID mismatch"; } if rc == 4 { return "invalid tar"; } if rc == 5 { return "unsupported path or entry"; } return "conflicting layer entries";
}
fn octal(s: const u8[:]) -> i64 {
    var x = 0; var found = false; var done = false;
    for c in s { if c == 0 || c == 32 { if found { done = true; } continue; }
        if done || c < '0' || c > '7' { return -1; }
        x = x * 8 + c - 48; found = true; }
    return if found { x } else { -1 };
}
fn valid(name: const u8[:]) -> bool {
    if name.len == 0 || name.len > 256 || name[0] == 47 || name[name.len - 1] == 47 || contains(name, 92) || contains(name, 58) { return false; }
    for c in name { if c < 32 || c == 127 { return false; } }
    for part in split(name, 47) { if part.len == 0 || part == "." || part == ".." { return false; } } return true;
}
inline fn below(path: const u8[:], parent: const u8[:]) -> bool {
    return parent.len == 0 || (path.len > parent.len && path[parent.len] == 47 && starts_with(path, parent));
}
fn parse_tar(data: const u8[:], items: File[>..]&) -> i64 {
    if data.len % 512 != 0 { return 4; }
    var p = 0;
    while p <= data.len - 512 {
        let h = data[p..p + 512];
        if h[0] == 0 {
            if data.len - p < 1024 { return 4; } for b in data[p..] { if b != 0 { return 4; } } return 0;
        }
        if items.len >= 1024 { return 1; }
        if h[257..262] != "ustar" { return 4; }
        var sum = 0; for j in 512 { if j >= 148 && j < 156 { sum += 32; } else { sum += h[j]; } }
        if octal(h[148..156]) != sum { return 4; }
        let size = octal(h[124..136]); if size < 0 || size > data.len - p - 512 { return 4; }
        var n = 0; while n < 100 && h[n] != 0 { n += 1; }
        var pre = 345; while pre < 500 && h[pre] != 0 { pre += 1; }
        var path = str(""); if pre > 345 { path.append(h[345..pre]); path.push(47); } path.append(h[0..n]);
        var kind = 0;
        if h[156] == 53 { if size != 0 { return 4; } kind = 1; if ends_with(path, "/") { path.pop(); } }
        else if h[156] != 48 && h[156] != 0 { return 5; }
        if !valid(path) { return 5; }
        var base = 0; for j in path.len { if path[j] == 47 { base = j + 1; } }
        let leaf = path[base..];
        var target = str(path);
        if starts_with(leaf, ".wh.") {
            if kind != 0 || size != 0 { return 5; }
            target.clear();
            if leaf == ".wh..wh..opq" { kind = 3; if base > 0 { target.append(path[0..base - 1]); } }
            else { kind = 2; target.append(path[0..base]); target.append(leaf[4..]); if !valid(target) || contains(leaf[4..], 47) { return 5; } }
        }
        for old in items {
            if old.kind == kind && old.name[..] == target[..] { return 6; }
            if old.kind <= 1 && kind <= 1 && (old.name[..] == target[..] || (old.kind == 0 && below(target, old.name)) || (kind == 0 && below(old.name, target))) { return 6; }
        }
        items.push(File { target, p + 512, size, kind }); p += 512 + (size + 511) / 512 * 512;
    }
    return 4;
}
// Whiteouts act exclusively on the previous layer, independent of archive order.
fn overlay(old: const File[:], bytes: const u8[:], changes: const File[:], data: const u8[:], budget: i64, files: File[>..]&, buf: u8[>..]&) -> i64 {
    if budget < 0 || files.len != 0 || buf.len != 0 { return 1; }
    for c in changes { if c.kind < 0 || c.kind > 3 || c.start < 0 || c.size < 0 || c.start > data.len - c.size { return 6; } }
    for f in old {
        if f.kind < 0 || f.kind > 1 || !valid(f.name) || f.size < 0 || f.start < 0 || f.start > bytes.len - f.size { return 6; }
        var keep = true;
        for c in changes {
            if (c.kind != 3 && f.name[..] == c.name[..]) || (c.kind != 1 && below(f.name, c.name)) || (f.kind == 0 && below(c.name, f.name)) { keep = false; break; }
        }
        if keep {
            if f.size > budget - buf.len { return 1; }
            files.push(File { f.name, buf.len, f.size, f.kind }); buf.append(bytes[f.start..f.start + f.size]);
        }
    }
    for c in changes {
        if c.kind > 1 { continue; }
        if c.size > budget - buf.len { return 1; }
        files.push(File { c.name, buf.len, c.size, c.kind }); buf.append(data[c.start..c.start + c.size]);
    }
    if files.len > 4096 { return 1; } return 0;
}
fn unpack_layer(blob: const u8[:], gzip: bool, diff: const u8[:], budget: i64, files: File[>..]&, bytes: u8[>..]&) -> i64 {
    if budget < 0 || budget > 67108864 || blob.len > 67108864 || files.len > 4096 { return 1; }
    var tar = str("");
    if gzip {
        var members: layer_gzip::Member[>..] = []; var offset = 0;
        if layer_gzip::inflate_bytes(blob, 67108864, 16, tar, members, offset) != 0 { return 2; }
    } else { tar.append(blob); }
    let hash = layer_hash::sha256_hex(tar);
    if diff.len != 71 || !starts_with(diff, "sha256:") || hash[..] != diff[7..] { return 3; }
    var items: File[>..] = []; let rc = parse_tar(tar, items); if rc != 0 { return rc; }
    return apply_delta(items, tar, budget, files, bytes);
}
fn apply_delta(items: const File[:], tar: const u8[:], budget: i64, files: File[>..]&, bytes: u8[>..]&) -> i64 {
    var pending: File[>..] = []; var buf = str("");
    let result = overlay(files, bytes, items, tar, budget, pending, buf); if result != 0 { return result; }
    files.clear(); bytes.clear(); files.append(pending); bytes.append(buf); return 0;
}

// ---- Snapshotter metadata/mount validators: stargz, fuse-overlayfs, zfs, nix ----

fn estargz_parse_footer(footer: const u8[:], toc_offset: i64&) -> bool {
    if footer.len != 51 { return false; }
    if footer[0] != 0x1f || footer[1] != 0x8b || footer[2] != 0x08 || footer[3] != 0x04 { return false; }
    if footer[10] != 26 || footer[11] != 0 || footer[12] != 'S' || footer[13] != 'G' || footer[14] != 22 || footer[15] != 0 { return false; }
    if footer[32..38] != "STARGZ" { return false; }
    var off: i64 = 0;
    for i in 16 {
        let c = footer[16 + i];
        var d: i64 = -1;
        if c >= '0' && c <= '9' { d = (c - '0') as i64; }
        else if c >= 'a' && c <= 'f' { d = (c - 'a') as i64 + 10; }
        else if c >= 'A' && c <= 'F' { d = (c - 'A') as i64 + 10; }
        if d < 0 { return false; }
        if i == 0 && d >= 8 { return false; }
        off = (off << 4) | d;
    }
    toc_offset = off;
    return true;
}

fn overlayfs_dir_safe(p: const u8[:]) -> bool {
    if p.len < 2 || p.len > 256 || p[0] != '/' { return false; }
    for c in p {
        if c <= 32 || c >= 127 || c == ',' || c == ':' { return false; }
    }
    for seg in split(p[1..], '/') {
        if seg.len == 0 || seg == "." || seg == ".." { return false; }
    }
    return true;
}

fn overlayfs_mount_opts(lowers: const u8[:][:], upper: const u8[:], work: const u8[:], out: u8[>..]&) -> bool {
    if lowers.len == 0 || lowers.len > 32 { return false; }
    for i in lowers.len { if !overlayfs_dir_safe(lowers[i]) { return false; } }
    if !overlayfs_dir_safe(upper) || !overlayfs_dir_safe(work) || upper == work { return false; }
    var tmp: u8[>..] = str("lowerdir=");
    for i in lowers.len {
        if i > 0 { tmp.push(':'); }
        tmp.append(lowers[i]);
    }
    format(tmp, ",upperdir=", upper, ",workdir=", work);
    out.clear();
    out.append(tmp[..]);
    return true;
}

fn zfs_comp_valid(s: const u8[:]) -> bool {
    if s.len == 0 || s.len > 64 || s == "." || s == ".." { return false; }
    for c in s {
        let ok = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_' || c == '-' || c == '.' || c == ':';
        if !ok { return false; }
    }
    return true;
}

fn zfs_dataset_valid(name: const u8[:]) -> bool {
    if name.len == 0 || name.len > 255 || name[0] == '/' || name[name.len - 1] == '/' || contains(name, '@') { return false; }
    var comps: i64 = 0;
    for part in split(name, '/') {
        if !zfs_comp_valid(part) { return false; }
        comps += 1;
    }
    return comps >= 2;
}

fn zfs_snapshot_ref(dataset: const u8[:], snap: const u8[:], out: u8[>..]&) -> bool {
    if !zfs_dataset_valid(dataset) || !zfs_comp_valid(snap) { return false; }
    if dataset.len + 1 + snap.len > 255 { return false; }
    out.clear();
    format(out, dataset, "@", snap);
    return true;
}

fn nix_store_path_valid(path: const u8[:]) -> bool {
    let pref = "/nix/store/";
    if !starts_with(path, pref) || path.len < pref.len + 34 || path.len > 255 { return false; }
    let hash = path[pref.len..pref.len + 32];
    for c in hash {
        let ok = (c >= '0' && c <= '9') || (c >= 'a' && c <= 'd') || (c >= 'f' && c <= 'n') || (c >= 'p' && c <= 's') || (c >= 'v' && c <= 'z');
        if !ok { return false; }
    }
    if path[pref.len + 32] != '-' { return false; }
    let name = path[pref.len + 33..];
    if name.len == 0 || name[0] == '.' { return false; }
    for c in name {
        let ok = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '+' || c == '-' || c == '.' || c == '_' || c == '?' || c == '=';
        if !ok { return false; }
    }
    return true;
}
