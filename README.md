# k-container-layer

K0964 · 文件层读写 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

将未压缩或 gzip USTAR 层应用到内存文件视图。检查解压后 DiffID、头校验和、重复路径、路径边界、大小和层顺序。支持普通文件、目录、白化删除和不透明目录，整层成功后才更新。限 64 MiB、每层 1024 项、合并后 4096 项。不写宿主文件，不保留属主权限，不支持链接、PAX、设备或 zstd。

## 使用与验证

在消费项目运行 `k add kense-labs/k-container-layer` 和 `k lock`，然后在源码中使用 `import container_layer;`。

[实现](container_layer.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

四种更新方式、五档旧长度、四档新长度、十档预算，检查文件内容、目录边界和失败回滚。另用离线生成的 gzip 归档测试两层叠加、路径穿越拒绝、重复文件、CRC 与 DiffID 错误。模型覆盖内存合并，不证明解压器。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
