# 有限域契约验证

- 实现提交 `31ae8ef0cc092ef962c0dab403a11c668743fcea`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为将未压缩或 gzip USTAR 层应用到内存文件视图。检查解压后 DiffID、头校验和、重复路径、路径边界、大小和层顺序。支持普通文件、目录、白化删除和不透明目录，整层成功后才更新。限 64 MiB、每层 1024 项、合并后 4096 项。不写宿主文件，不保留属主权限，不支持链接、PAX、设备或 zstd。
- [独立判据及枚举](model.k) 生成 800 个观察值，期望为真的有 560 个，为假的有 240 个。
- 输入边界为四种更新方式、五档旧长度、四档新长度、十档预算，检查文件内容、目录边界和失败回滚。另用离线生成的 gzip 归档测试两层叠加、路径穿越拒绝、重复文件、CRC 与 DiffID 错误。模型覆盖内存合并，不证明解压器。
- 契约文件 SHA-256 为 `2c3233141a5d877f6429e46a1d2fcfcd4cfdc7d4e5529a06e6155b37b44abd08`。

## 结果

```text
states: 1599 generated, 800 distinct, 0 left on queue, depth 2
actions (times enabled): Done=799 Evaluate=799
VERDICT: PASS
states: 1601 generated, 801 distinct, 0 left on queue, depth 2
actions (times enabled): Done=800 Evaluate=800
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `c.size > budget - buf.len` 改为 `c.size >= budget - buf.len` 后，第 1 号观察值出现反例。预期 1，实际 0，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
