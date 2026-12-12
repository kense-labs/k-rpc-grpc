# 有限域契约验证

- 实现提交 `074cd12a4ff03428ab17a7f850176ba9e2f86d6d`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为客户端发起 HTTP/2 明文一元调用，支持已连接套接字和 Unix 路径，保留远端状态。Unix 连接阶段由标准库管理，超时从连接成功开始。每条连接仅流 1，调用方关闭传入的连接。支持 HPACK 静态索引、字面值及 Huffman、拆分 DATA、取消后的交付抑制。发送消息最多 16379 字节，接收最多 16 MiB 和 8192 帧。按已接收量成对更新连接及流窗口，累计授权不超过初始窗口和消息总长中的较大值。不支持动态索引、跨帧头块、压缩、TLS、多路复用或流式 RPC。
- [独立判据及枚举](model.k) 生成 1078 个观察值，期望为真的有 78 个，为假的有 1000 个。
- 输入边界为消息长度和配额各 0–4 字节，成功、取消、不可用及两种非法状态，正常、压缩标志、截断与多余字节。独立检查交付、阶段及失败输出。按观察编号轮转检查独立 HPACK 样本的每个前缀，作为额外后置条件。套接字回环覆盖分帧、断开、错误流号、超时和限额，网络时序不在模型内。 原有 500 项加 560 项窗口状态和 18 项收发上限。回环验证 65531 字节响应、截断和超限。
- 契约文件 SHA-256 为 `37b83f862cd58cdfb9363245a7ab31e882ef260c9df0068ae25bd8d09ba1e6e6`。

## 结果

```text
states: 2155 generated, 1078 distinct, 0 left on queue, depth 2
actions (times enabled): Done=1077 Evaluate=1077
VERDICT: PASS
states: 2157 generated, 1079 distinct, 0 left on queue, depth 2
actions (times enabled): Done=1078 Evaluate=1078
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `limit <= 16777216` 改为 `limit < 16777216` 后，第 1064 号观察值出现反例。预期 1，实际 0，后置条件 1。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
