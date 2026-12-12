import std;
import rpc_grpc from "..";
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
        law(n, want, ret == 0 && c.status == 0, post); n += 1;
    } } } }
}
