import std;
import rpc_grpc from "..";
import rpc_grpc.internal.h2;
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() {
    var n = 0;
    for length in 5 { for limit in 5 { for action in 5 { for malformed in 4 {
        var body = str(""); for j in length { body.push(75); }
        var clean = str(""); for j in 4 { clean.push(0); } clean.push(length as u8); clean.append(body);
        var packet = str(""); packet.push(if malformed == 1 { 1 as u8 } else { 0 as u8 });
        for j in 3 { packet.push(0); } packet.push(length as u8); packet.append(body);
        if malformed == 2 { packet.pop(); } if malformed == 3 { packet.push(0); }
        var c = rpc_grpc::Call { .. }; var x = str("a"); var y = str("b");
        let rc = rpc_grpc::invoke_method(c, "/s/M", body, limit, x);
        let ready = length <= limit && true;
        var post = (rc == 0) == ready && (if ready { x[1..] == clean[..] } else { x[..] == "a" });
        if action == 1 { let cancelled = rpc_grpc::cancel(c); post = post && cancelled == ready; }
        let status = if action == 2 { 14 } else { if action == 3 { -1 } else { if action == 4 { 17 } else { 0 } } };
        let ret = rpc_grpc::finish(c, packet, status, y);
        let want = ready && action == 0 && malformed == 0;
        let err = ready && action == 2;
        let phase = if !ready { 0 } else { if action == 1 { 3 } else { if want || err { 2 } else { 1 } } };
        post = post && c.phase == phase && (if want { y[1..] == body[..] } else { y[..] == "b" }) && (!err || (ret == 6 && c.status == 14));
        law(n, want, ret == 0 && c.status == 0, post && check_prefix(n)); n += 1;
    } } } }
    let totals = [4, 5, 65535, 65536, 98303, 98304, 16777221, 16777222];
    let grants = [65534, 65535, 65536, 98303, 131071, 16777220, 16777221];
    let left = [-1, 0, 1, 16384, 32766, 32767, 32768, 65534, 65535, 16777222];
    for total in totals { for grant in grants { for rest in left {
        let received = grant - rest;
        var wire = str("x");
        let delta = h2::replenish(grant, received, total, wire);
        let legal = total >= 5 && total <= 16777221 && grant >= 65535 && (grant == 65535 || grant <= total) && received >= 0 && received <= total && rest >= 0;
        let renew = legal && rest < 32768 && grant < total;
        let next = if renew { min(total, received + 65535) } else { grant };
        var post = wire == "x" && delta == (if legal { 0 } else { -1 });
        if renew {
            post = delta == next - grant && wire.len == 27;
            if post {
                let amount = ((wire[10] as i64) * 256 + wire[11]) * 65536 + (wire[12] as i64) * 256 + wire[13];
                post = wire[1..10] == "\0\0\x04\x08\0\0\0\0\0" && wire[14..23] == "\0\0\x04\x08\0\0\0\0\x01" && wire[10..14] == wire[23..27] && amount == delta && next <= total && next - received <= 65535;
            }
        }
        law(n, renew, delta > 0, post); n += 1;
    } } }
    for bytes in [0, 16379, 16380] { for limit in [0, 16378, 65530, 65531, 16777216, 16777217] {
        let allowed = bytes != 16380 && limit != 16777217 && (bytes == 0 || limit >= 65530);
        let actual = rpc_grpc::unary_budget(bytes, limit);
        law(n, allowed, actual, !rpc_grpc::unary_budget(-1, limit)); n += 1;
    } }
}
fn check_prefix(n: i64) -> bool {
    // Independent HPACK vectors generated with python-hpack. The final field is mandatory.
    let v14 = "\x88\x5f\x8b\x1d\x75\xd0\x62\x0d\x26\x3d\x4c\x4d\x65\x64";
    { let size = n % (v14.len + 1);
        var code: i64 = -1;
        let ok = h2::headers(v14[0..size], false, false, "/runtime.v1.RuntimeService/Version", code);
        if ok != (size == v14.len) || (ok && code != -1) { return false; }
    }
    let v12 = "\x40\x88\x9a\xca\xc8\xb2\x12\x34\xda\x8f\x81\x07";
    { let size = n % (v12.len + 1);
        var code: i64 = -1;
        let ok = h2::headers(v12[0..size], false, true, "/runtime.v1.RuntimeService/Version", code);
        if ok != (size == v12.len) || (ok && code != 0) { return false; }
    }
    return true;
}
