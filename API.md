# 文件层读写接口草案

建议导入名为 `container_layer`。以下为讨论用伪签名，未承诺 K ABI。

```text
unpack_layer(input, options) -> Result
layer_diagnostic(error) -> Diagnostic
```

| 契约 | 含义 |
| --- | --- |
| 输入 | 镜像或运行参数，首个夹具使用「为文件层读写构造最小有效镜像或运行参数，调用 unpack_layer。对照组覆盖本地镜像与短生命周期实例」 |
| 成功 | 返回对象状态及事件，可按[验收用例](ACCEPTANCE.md)复核 |
| 失败 | 保留错误分类和出错上下文。启动失败后回收临时资源 |
| 生命周期 | 调用方持有输入。跨调用保存的数据须显式复制或转移所有权 |

## 快照器格式与挂载选项校验（stargz / fuse-overlayfs / zfs / nix-snapshotter）

- `estargz_parse_footer(footer, toc_offset)`（`containerd/stargz-snapshotter`）：校验 51 字节 eStargz gzip-extra 尾部（`1f 8b 08 04`、`SG` 子字段与 `STARGZ` 尾标），提取 16 位十六进制 TOC 字节偏移。
- `overlayfs_mount_opts(lowers, upper, work, out)`（`containerd/fuse-overlayfs-snapshotter/v2`）：构造 `lowerdir=...,upperdir=...,workdir=...`，严格拒绝相对路径、`..`、逗号或冒号以防挂载选项注入。
- `zfs_dataset_valid(name)`、`zfs_snapshot_ref(dataset, snap, out)`（`containerd/zfs/v2`）：校验 `pool/dataset` 与 `pool/dataset@snap` 命名规则。
- `nix_store_path_valid(path)`（`pdtpartners/nix-snapshotter`）：校验 `/nix/store/<32位NixBase32>-<name>`（精确排除 `e/o/t/u` 字符）。
