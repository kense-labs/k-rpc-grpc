import net;
import os;
import std;
import rpc_grpc from "..";
fn main() {
    let path = "/runtime.v1.RuntimeService/Version";
    let body = "\x0a\x05\x30.1.0";
    let packet = "\0\0\0\0\x07\x0a\x05\x30.1.0";
    for i in 3 {
        var c = rpc_grpc::Call { .. }; var x = str("x"); var y = str("y");
        assert(rpc_grpc::invoke_method(c, "/bad/", body, 7, x) == 1 && x[..] == "x");
        assert(rpc_grpc::invoke_method(c, path, body, 7, x) == 0 && x[1..] == packet);
        assert(rpc_grpc::finish(c, packet, 17, y) == 5 && c.phase == 1);
        assert(rpc_grpc::finish(c, packet, 0, y) == 0 && y[1..] == body);
        assert(rpc_grpc::finish(c, packet, 0, y) == 2 && !rpc_grpc::cancel(c));
        var d = rpc_grpc::Call { .. }; var z = str("");
        assert(rpc_grpc::invoke_method(d, path, body, 7, z) == 0 && rpc_grpc::cancel(d));
        assert(rpc_grpc::finish(d, packet, 0, z) == 2 && z[..] == packet && c.status == 0);
    }
    var b = str("keep"); assert(rpc_grpc::decode("\0\0\0\0\0\0\0\0\0\0", 0, b) == 4 && b[..] == "keep");
    var big = str(""); for j in 256 { big.push(65); }
    var framed = str(""); assert(rpc_grpc::encode(big, 256, framed) == 0 && framed[0..5] == "\0\0\0\x01\0");
    assert(rpc_grpc::decode(framed, 256, b) == 0 && b[4..] == big[..]);

    // Independent HTTP/2 peer with Huffman-coded headers and a split message prefix.
    let l = net::listen_tcp("127.0.0.1", 0); assert(l > 0); defer net::close(l);
    for mode in 5 { loopback(l, mode); }
    for test in 3 { window_peer(l, test); }
    print("E2E OK");
}
fn loopback(l: i64, mode: i64) {
    let fd = net::connect_tcp("127.0.0.1", net::local_port(l), 1000); assert(fd > 0); defer net::close(fd);
    let peer = net::accept(l, 1000); assert(peer > 0); defer net::close(peer);
    var wire = str("\x00\x00\x00\x04\x00\x00\x00\x00\x00\x00\x00\x0e\x01\x04\x00\x00\x00\x01\x88\x5f\x8b\x1d\x75\xd0\x62\x0d\x26\x3d\x4c\x4d\x65\x64\x00\x00\x03\x00\x00\x00\x00\x00\x01\x00\x00\x00\x00\x00\x09\x00\x00\x00\x00\x00\x01\x00\x07\x0a\x05\x30\x2e\x31\x2e\x30\x00\x00\x0c\x01\x05\x00\x00\x00\x01\x40\x88\x9a\xca\xc8\xb2\x12\x34\xda\x8f\x81\x07");
    if mode == 1 { wire.pop(); }
    if mode == 2 { wire[17] = 3; }
    if mode != 3 { assert(net::write(peer, wire) == wire.len); assert(net::shutdown_write(peer)); }
    var out = str("keep"); let limit = if mode == 4 { 6 } else { 64 };
    let ms = if mode == 3 { 10 } else { 1000 };

    var status: i64 = -1;
    let rc = rpc_grpc::unary(fd, "/runtime.v1.RuntimeService/Version", "", limit, ms, out, status);
    assert(status == (if mode == 0 { 0 } else { -1 }));

    if mode == 0 { assert(rc == 0 && out[4..] == "\x0a\x05\x30.1.0"); }
    else { assert(out[..] == "keep"); if mode == 2 { assert(rc == 8); } else if mode == 4 { assert(rc == 3); } else { assert(rc == 7); } }
}
fn window_peer(l: i64, mode: i64) {
    let fd = net::connect_tcp("127.0.0.1", net::local_port(l), 1000); assert(fd > 0); defer net::close(fd);
    let peer = net::accept(l, 1000); assert(peer > 0); defer net::close(peer);
    assert(net::set_timeout(peer, 1000, 1000));
    var wire = str("\0\0\0\x04\0\0\0\0\0\0\0\x0e\x01\x04\0\0\0\x01\x88\x5f\x8b\x1d\x75\xd0\x62\x0d\x26\x3d\x4c\x4d\x65\x64");
    let count = if mode == 0 { 4 } else { 2 };
    for i in count {
        wire.append("\0\x40\0\0\0\0\0\0\x01");
        if i == 0 { wire.append("\0\0\0\xff\xfb"); }
        let size = if i == 0 { 16379 } else { 16384 };
        for j in size { wire.push(65); }
    }
    if mode == 0 { wire.append("\0\0\x0c\x01\x05\0\0\0\x01\x40\x88\x9a\xca\xc8\xb2\x12\x34\xda\x8f\x81\x07"); }
    var pos = 0;
    while pos < wire.len { let sent = net::write(peer, wire[pos..]); assert(sent > 0); pos += sent; }
    assert(net::shutdown_write(peer));
    var out = str("keep"); var status: i64 = -1;
    let limit = if mode == 2 { 65530 } else { 65531 };
    let rc = rpc_grpc::unary(fd, "/s/M", "", limit, 1000, out, status);
    if mode == 0 {
        assert(rc == 0 && status == 0 && out.len == 65535);
        for c in out[4..] { assert(c == 65); }
    } else { assert(rc == (if mode == 1 { 7 } else { 3 }) && out == "keep" && status == -1); }
    assert(net::shutdown_write(fd));
    var captured = str("");
    loop { let got = net::read(peer, captured, 4096); if got <= 0 { break; } }
    let updates = "\0\0\x04\x08\0\0\0\0\0\0\0\0\x01\0\0\x04\x08\0\0\0\0\x01\0\0\0\x01";
    assert(ends_with(captured, updates) == (mode != 2));
}
