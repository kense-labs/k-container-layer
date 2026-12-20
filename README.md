# k-container-layer

K0964 · 文件层读写 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

解包校验 OCI tar/gzip 文件层与白名单覆盖，并新增面向 stargz-snapshotter、fuse-overlayfs-snapshotter/v2、zfs/v2 与 nix-snapshotter 的 eStargz 尾部解析、overlayfs 挂载选项防注入、ZFS 快照名及 Nix Store 路径校验。

## 架构与安装

根门面 [`container_layer.k`](container_layer.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import container_layer;`：

```sh
k add kense-labs/k-container-layer --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](container_layer.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：保留原 800 项层覆盖与预算判据，新增 16 项 eStargz 尾部、16 项 fuse-overlayfs 挂载防注入、16 项 ZFS 引用及 16 项 Nix Store 路径判据，共 864 项。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
