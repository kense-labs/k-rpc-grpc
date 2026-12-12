# k-rpc-grpc

K0463 · 服务调用客户端 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

客户端发起 HTTP/2 明文一元调用，支持已连接套接字和 Unix 路径，保留远端状态。Unix 连接阶段由标准库管理，超时从连接成功开始。每条连接仅流 1，调用方关闭传入的连接。支持 HPACK 静态索引、字面值及 Huffman、拆分 DATA、取消后的交付抑制。发送消息最多 16379 字节，接收最多 16 MiB 和 8192 帧。按已接收量成对更新连接及流窗口，累计授权不超过初始窗口和消息总长中的较大值。不支持动态索引、跨帧头块、压缩、TLS、多路复用或流式 RPC。

## 使用与验证

在消费项目运行 `k add kense-labs/k-rpc-grpc` 和 `k lock`，然后在源码中使用 `import rpc_grpc;`。

[实现](rpc_grpc.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

消息长度和配额各 0–4 字节，成功、取消、不可用及两种非法状态，正常、压缩标志、截断与多余字节。独立检查交付、阶段及失败输出。按观察编号轮转检查独立 HPACK 样本的每个前缀，作为额外后置条件。套接字回环覆盖分帧、断开、错误流号、超时和限额，网络时序不在模型内。 原有 500 项加 560 项窗口状态和 18 项收发上限。回环验证 65531 字节响应、截断和超限。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
