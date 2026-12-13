# 有限域契约验证

- 实现提交 `f7eba066deca25745bb960539229aeb5851fd060`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为解包校验 OCI tar/gzip 文件层与白名单覆盖，并新增面向 stargz-snapshotter、fuse-overlayfs-snapshotter/v2、zfs/v2 与 nix-snapshotter 的 eStargz 尾部解析、overlayfs 挂载选项防注入、ZFS 快照名及 Nix Store 路径校验。
- [独立判据及枚举](model.k) 生成 864 个观察值，期望为真的有 572 个，为假的有 292 个。
- 输入边界为保留原 800 项层覆盖与预算判据，新增 16 项 eStargz 尾部、16 项 fuse-overlayfs 挂载防注入、16 项 ZFS 引用及 16 项 Nix Store 路径判据，共 864 项。
- 契约文件 SHA-256 为 `9de58a5969c2fe8c1cb3da4f1f45541c2bdecfe0ad3db47a3b2316a94bae7b61`。

## 结果

```text
states: 1727 generated, 864 distinct, 0 left on queue, depth 2
actions (times enabled): Done=863 Evaluate=863
VERDICT: PASS
states: 1729 generated, 865 distinct, 0 left on queue, depth 2
actions (times enabled): Done=864 Evaluate=864
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `        if c <= 32 || c >= 127 || c == ',' || c == ':' { return false; }` 改为 `        if c <= 32 || c >= 127 { return false; }` 后，第 820 号观察值出现反例。预期 0，实际 1，后置条件 1。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
