# 使用 OpenVPN 容器连接到东北大学校园网

该仓库使用大学官方提供的 OpenVPN 配置文件，在容器内建立校园网连接，并把容器当作 SSH 跳板。宿主机可以继续使用自己的网络环境，同时通过 SSH / VS Code Remote-SSH 访问校内设备。

容器内 `sshd` 已启用 `AllowTcpForwarding yes`，因此 `ProxyJump` 和 VS Code Remote-SSH 可以正常转发。镜像基于 Alpine 3.25.1，并关闭密码登录，以避开 Alpine/OpenSSH 的 `*sshole`（CVE-2026-123158）风险。

## 前置条件

- 使用 `wslc` 时，需要 **WSL 2.9.3 或更高版本**（`wsl --version`）。OpenVPN 还需要 `--cap-add=NET_ADMIN`，该参数从 **WSL 3.0.5** 起可用；建议执行 `wsl --update` 升级到当前稳定版。
- 也可以改用 Docker，命令与 `wslc` 基本对应。
- 需要交互输入校园网账号、密码以及可能出现的二次验证码，因此启动时必须带 `-it`。

`wslc` 目前没有 `--device`，镜像会在容器内创建 `/dev/net/tun`。Docker 请额外传入 `--device /dev/net/tun`。镜像内已包含 `tini`，不必依赖运行时的 `--init`。

Windows 上如果 Git 把脚本检出成 CRLF，旧镜像启动时可能出现 `tini` 报 `exec /usr/local/sbin/start-openvpn failed: No such file or directory`。请重新构建镜像；当前构建会把脚本规范成 LF。

## 准备公钥

`-v` 挂载的是宿主机上的**公钥文件路径**。

PowerShell 示例：

```powershell
# 若还没有密钥，先生成一把
ssh-keygen -t ed25519 -f "$env:USERPROFILE/.ssh/id_ed25519"

# 确认公钥文件存在
Get-Content "$env:USERPROFILE/.ssh/id_ed25519.pub"
```

把学校提供的 OpenVPN 配置放到仓库旁的 `./config` 目录。**不要提交 `./config`**，其中含有校园网 VPN 配置、证书或账号相关文件。

## 构建与运行

### wslc

```powershell
wslc build -t wslc-openvpn:sshd .

# ./config 存放学校提供的 OpenVPN 配置
# /vpn/stuVPN.ovpn 对应学生 VPN 配置文件
# 公钥请挂载 .pub 文件路径；Windows 下的 CRLF 会在容器内自动去掉
wslc run -it --rm --name student-openvpn `
  --cap-add=NET_ADMIN `
  -p 127.0.0.1:7822:22 `
  -v "./config:/vpn:ro" `
  -v "$env:USERPROFILE/.ssh/id_ed25519.pub:/mnt/authorized_keys:ro" `
  wslc-openvpn:sshd /vpn/stuVPN.ovpn
```

`wslc` 在省略主机地址时默认只绑定 `127.0.0.1`。这里仍显式写出 `127.0.0.1`，避免 SSH 端口暴露到局域网。

### Docker

```bash
docker build -t wslc-openvpn:sshd .

docker run -it --rm --name student-openvpn \
  --cap-add=NET_ADMIN \
  --device /dev/net/tun \
  -p 127.0.0.1:7822:22 \
  -v "./config:/vpn:ro" \
  -v "$HOME/.ssh/id_ed25519.pub:/mnt/authorized_keys:ro" \
  wslc-openvpn:sshd /vpn/stuVPN.ovpn
```

Docker 默认会把 `-p 7822:22` 发布到 `0.0.0.0`，所以必须写成 `127.0.0.1:7822:22`。

如需把容器内文件拷到宿主机，可额外挂载 `-v "./downloads:/downloads"`。VPN 与 SSH 连接可以不挂载该目录。

## 连接示例

VPN 连通后，先登录跳板容器：

```bash
ssh -p 7822 -i ~/.ssh/id_ed25519 root@127.0.0.1
```

每次使用 `--rm` 启动时，容器都会重新生成 SSH 主机密钥。可以在 `~/.ssh/config` 里为跳板单独指定 `UserKnownHostsFile`，避免反复出现主机密钥冲突：

```sshconfig
Host neu-vpn-jump
    HostName 127.0.0.1
    Port 7822
    User root
    IdentityFile ~/.ssh/id_ed25519
    UserKnownHostsFile ~/.ssh/known_hosts_neu_vpn_jump
    StrictHostKeyChecking accept-new

Host campus-host
    HostName 10.0.0.10
    User your-campus-user
    ProxyJump neu-vpn-jump
```

Windows 上把 `IdentityFile` / `UserKnownHostsFile` 写成 `%USERPROFILE%\.ssh\...` 对应路径即可。若希望主机密钥在多次启动之间保持不变，可把 `/etc/ssh` 持久化到宿主机目录，例如 `-v "./ssh-host-keys:/etc/ssh"`。

然后：

```bash
ssh neu-vpn-jump
ssh campus-host
```

VS Code 安装 Remote-SSH 扩展后，选择 `campus-host`（或直接连接 `neu-vpn-jump`）即可。Remote-SSH 依赖 TCP 转发，请保持上面的跳板配置，不要关闭端口转发。
