# 网络、DNS 与公网访问核验

当前网络类型尚未确认。不能仅凭网站能访问就判断本机拥有公网 IPv4；可能使用公网 IPv4、IPv6、反向隧道或其他代理入口。

## 本机检查

~~~bash
ip -brief address
ip route
curl -4 https://api.ipify.org
curl -6 https://api64.ipify.org
~~~

## DNS 检查

~~~bash
dig A cloud.zgckrea.dpdns.org
dig AAAA cloud.zgckrea.dpdns.org
dig A status.zgckrea.dpdns.org
dig A portainer.zgckrea.dpdns.org
dig MX zgckrea.dpdns.org
dig TXT zgckrea.dpdns.org
~~~

## 判断原则

- 对比本机出口 IPv4 与路由器 WAN IPv4；不一致时继续排查上级 NAT。
- 100.64.0.0/10 属于共享地址空间，可能意味着运营商级 NAT。
- 公网 IPv6 也需要 DNS AAAA、防火墙入站规则和服务监听地址正确。
- 邮件服务需要单独核验 MX、SPF、DKIM、DMARC 和出站端口策略。

## 安全注意

不要在公开 Issue 或日志中粘贴完整公网 IP、家庭网络拓扑、路由器管理地址或任何认证信息。不要为了测试而关闭整个主机防火墙。
