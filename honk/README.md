# honk 配置（科学上网网关）

本目录存放跑在 ImmortalWrt x86_64 上的 honk（eBPF 透明代理）配置模板。

- `config.dae.example` — 可直接使用的配置，订阅与面板地址已脱敏

## 使用

```sh
cp honk/config.dae.example /etc/honk/config.dae
chmod 600 /etc/honk/config.dae
vi /etc/honk/config.dae    # 替换 3 个占位符
/etc/init.d/honk restart
```

## 需要替换的占位符

配置里只有一处需要改：

```dae
subscription {
    remna: '$YOUR_SUB_LINK' {
```

把 `$YOUR_SUB_LINK` 换成你的完整订阅 URL，例如：

```dae
    remna: 'https://your-panel.example.com/api/sub/your-token' {
```

**另外建议**：在 `routing` 段把订阅面板的域名加直连，否则节点全挂时
honk 会走代理去拉订阅，拉不到就没法恢复。配置里留了注释掉的模板：

```dae
    # domain(suffix: your-panel.example.com) -> direct
    # domain(suffix: example.com) -> direct
```

把域名换成你自己的即可（第一条是订阅面板，第二条是它的主域）。

## 这份配置解决了什么

按遇到的问题逐条记录，都是实测过的：

### 1. DNS 自环（致命）

错误写法：

```dae
dns {
    upstream { local: 'udp://127.0.0.1:53' }   # 指向自己
    routing { request { fallback: local } }
}
```

dnsmasq 在 `127.0.0.1:53`，honk 也往上打，而 honk 又接管 53 流量 → 死循环，
所有查询 2 秒超时后返回 SERVFAIL。

正确做法：上游直接写公共 DNS 并强制 `-> direct`，不经过本机 dnsmasq。

### 2. `nfqueue_enable: true` 吞掉 LAN DNS

默认 `true` 会让 honk 用 NFQUEUE 扣住「有歧义的 LAN 转发 UDP 首包」。
在本机上表现为：Mac 打 `192.168.10.99:53` 完全无响应，
连 honk 自己打直连上游都 SERVFAIL。

设成 `false` 后 DNS 立刻恢复。TCP 代理不受影响。

### 3. 订阅走代理，节点挂了就拉不到

默认订阅拉取遵循 `routing`，而 `fallback: proxy` 意味着订阅也走代理。
代理节点全挂时订阅刷新失败，honk 日志会提示：

```text
Subscription refresh failed ... set route: direct for this subscription
```

修法：订阅块加 `route: direct`，并在 routing 里把面板域名也设为直连。

### 4. 私网直连会绕过 DNS 接管

`dip(geoip:private) -> direct` 会连 DNS 一起直连，导致 honk 不再接管 53。
官方文档要求显式加 `&& !dport(53)`：

```dae
dip(geoip:private) && !dport(53) -> direct(must)
```

### 5. `geosite:cn` 在新版数据里已改名

`geosite:google-cn` 在当前的 `geosite.dat` 里不存在，honk 会警告
`geosite code expanded to zero matchers`，规则永不匹配。
改用 `geolocation-cn` / `geolocation-!cn`。

### 6. `policy: score` 冷启动不可用

`score` 依赖历史延迟采样。全新实例 `delay_sample` 表为空时选不出节点。
冷启动用 `min_moving_avg`，它会主动测速。

### 7. `bootstrap_resolver` 必须可达

默认 `1.1.1.1:53` 在国内网络常常不可用，导致节点域名解析全挂。
改成 `223.5.5.5:53`。

## 已知限制：UDP 代理不可用

honk 的 UDP 追踪用 fentry/fexit（BPF trampoline），依赖内核：

```text
CONFIG_FUNCTION_TRACER=y
CONFIG_DYNAMIC_FTRACE=y
CONFIG_FTRACE=y
```

官方 ImmortalWrt 预编译内核没有这些，启动时会报：

```text
WARN kernel UDP trace attach unavailable
  error=attach honk_udp_receive_candidate on __skb_recv_udp:
  bpf_raw_tracepoint_open failed: Resource busy (os error 16)
```

表现：

| 功能 | 状态 |
|---|---|
| TCP 代理（vless 等） | 正常 |
| DNS | 正常 |
| 订阅 | 正常 |
| UDP 代理（hysteria2） | **不可用** |

注意这和 kprobe 无关 —— `register_kprobe` 是存在的，手动挂
`/sys/kernel/debug/tracing/kprobe_events` 也能成功。缺的是 ftrace 层
（`available_tracers` 只有 `nop`，`available_filter_functions` 为 0）。

要完整支持 UDP，需要自编译内核并打开上述配置项。

## 验证

```sh
# 配置语法（不碰运行实例）
honk-core --config /etc/honk/config.dae --mock-ebpf \
  --data-dir /tmp/honk-validate --disable-timestamp 2>&1 | head -30

# DNS
dig @<路由器IP> www.baidu.com

# 代理
curl -s -o /dev/null -w '%{http_code}\n' https://www.google.com/

# 日志
logread | grep honk | tail -20
```

## 回滚

```sh
cp /etc/honk/config.dae.bak.<时间戳> /etc/honk/config.dae
/etc/init.d/honk restart
```
