# k-container-layer

K0964 · 文件层读写 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

解包校验 OCI tar/gzip 文件层与白名单覆盖，并新增面向 stargz-snapshotter、fuse-overlayfs-snapshotter/v2、zfs/v2 与 nix-snapshotter 的 eStargz 尾部解析、overlayfs 挂载选项防注入、ZFS 快照名及 Nix Store 路径校验。

## 使用与验证

在消费项目运行 `k add kense-labs/k-container-layer` 和 `k lock`，然后在源码中使用 `import container_layer;`。

[实现](container_layer.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

保留原 800 项层覆盖与预算判据，新增 16 项 eStargz 尾部、16 项 fuse-overlayfs 挂载防注入、16 项 ZFS 引用及 16 项 Nix Store 路径判据，共 864 项。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
