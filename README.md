# k-rpc-grpc

K0463 · 服务调用客户端 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

客户端封装请求，校验响应并保留远端状态。调用方提供已路由的 gRPC 方法路径、完整 DATA 消息与状态码。仅支持无压缩一元调用，取消后拒绝交付。未实现 HTTP/2、TLS、流式调用、跨语言及真实 CRI 联调。

## 使用与验证

在消费项目运行 `k add kense-labs/k-rpc-grpc` 和 `k lock`，然后在源码中使用 `import rpc_grpc;`。

[实现](rpc_grpc.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

消息长度和配额各 0–4 字节，成功、取消、不可用及两种非法状态，正常、压缩标志、截断与多余字节。独立检查交付、阶段及失败输出。另测 CRI Version 请求字节、256 字节进位、重复完成和上下文隔离。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
