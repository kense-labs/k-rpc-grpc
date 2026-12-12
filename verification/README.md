# 有限域契约验证

- 实现提交 `4da00d11199159906cecec4bcb1d6b3f7534a92d`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为客户端封装请求，校验响应并保留远端状态。调用方提供已路由的 gRPC 方法路径、完整 DATA 消息与状态码。仅支持无压缩一元调用，取消后拒绝交付。未实现 HTTP/2、TLS、流式调用、跨语言及真实 CRI 联调。
- [独立判据及枚举](model.k) 生成 500 个观察值，期望为真的有 15 个，为假的有 485 个。
- 输入边界为消息长度和配额各 0–4 字节，成功、取消、不可用及两种非法状态，正常、压缩标志、截断与多余字节。独立检查交付、阶段及失败输出。另测 CRI Version 请求字节、256 字节进位、重复完成和上下文隔离。
- 契约文件 SHA-256 为 `95d9254816c8894ab71d1fdfd984dd22ce354e1f0c9da5f99d42a9fd1b108820`。

## 结果

```text
states: 999 generated, 500 distinct, 0 left on queue, depth 2
actions (times enabled): Done=499 Evaluate=499
VERDICT: PASS
states: 1001 generated, 501 distinct, 0 left on queue, depth 2
actions (times enabled): Done=500 Evaluate=500
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `packet[0] != 0` 改为 `packet[0] > 1` 后，第 1 号观察值出现反例。预期 0，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
