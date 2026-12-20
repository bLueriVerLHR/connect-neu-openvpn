# 使用 OpenVPN 容器连接到东北大学校园网

该仓库使用大学官方提供的 OpenVPN 配置文件，完成连接与跳板设计。
通过容器与 host 网络隔离的天然特性让 host 可以使用自己的网络环境操作。
为了能够配置 sshd 与容器内进行连接，需要自己生成 sshkey 并使用公钥替换命令中的对应文件内容。

参考指令如下：

``` powershell
# 构建镜像 
wslc build -t wslc-openvpn:sshd .

# 运行镜像
# 这里假设 `./config` 存放学校提供的 OpenVPN 配置文件
# 这里假设 host 的公钥为 `$env:USERPROFILE/.ssh/id_rsa.pub`
# 这里 `/vpn/stuVPN.ovpn` 是选择学校提供的 学生VPN.ovpn
# 这里 `$env:USERPROFILE` 是 Windows 下的用户文件夹位置
wslc run -it --rm --name student-openvpn `
  --cap-add=NET_ADMIN `
  -p 7822:22 `
  -v "./config:/vpn:ro" `
  -v "./downloads:/downloads" `
  -v "$env:USERPROFILE/.ssh/id_rsa.pub:/mnt/authorized_keys:ro" `
  wslc-openvpn:sshd /vpn/stuVPN.ovpn
```

这里使用的是 wsl container，可以使用 docker 替换。
参数里，至少需要给容器提供 tty 环境，保证可以交互输入账号密码，以及后续可能的二次验证码。
