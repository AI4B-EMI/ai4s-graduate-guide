# 通过 SSH 反向隧道共享本机代理

[返回计算工具基础](../README.md)

整理与修订：见 Git 提交记录；使用 Coding Agent 辅助整理
学习范围：课题相关（SSH、环境变量等基础概念可供全员查阅）
适合对象：需要远程开发环境的硕士、博士研究生
前置知识：Linux 基本命令、SSH 登录、环境变量与端口
适用环境：Windows 本机 OpenSSH 客户端与 PowerShell；远端 Linux；本机提供 HTTP 代理入口
更新日期：2026-12-06
核实状态：已核对官方资料；PowerShell 7.6.9 语法检查通过，Shell 模板语法检查通过；未在目标集群复验 SSH 隧道、自动重连或 VS Code Server 启动环境，相关行为需按实际版本验证。

## 学习深度与推荐范围

硕士重点理解本机与远端回环地址、端口映射、环境变量和分层验证，按需阅读第 1—6 节。博士在此基础上理解进程环境继承、隧道生命周期、长连接故障和公开配置的适用边界。第 7—8 节为内网接入与 GitHub 连接补充，第 10 节为配套脚本说明；练习与自测均为自选，不要求提交。

## 目的与使用场景

**在自己的 Windows 电脑已经能通过 VPN／Clash 访问外部服务时，让 SSH 连接的 Linux 服务器上的 VS Code、Codex 和相关 MCP 请求也能使用这条本机代理出口，并在隧道断开后自动恢复。**

实际工作中，代码、Python 环境和开发工具运行在远程 Linux 上；远程 Codex 需要访问 ChatGPT／OpenAI 的模型、登录及 MCP 接口，VS Code 还可能需要下载扩展或服务端组件。如果服务器无法稳定直连这些资源，就会出现请求失败、持续重连或流式输出中断。Windows 浏览器能够联网，不代表服务器上的程序也能够联网。

方案是通过已经可用的 SSH 连接，把本机代理端口反向转发到服务器；再让远程开发进程使用该入口。这样无需给服务器另装一套本机正在使用的代理客户端，也不用把本机代理开放给整个局域网。远程请求仍依赖本机开机、网络和代理保持可用。

这份学习资料应帮助你完成三件事：看懂请求为什么要绕回本机；配置 SSH 隧道、远端代理环境与 VS Code Server 启动环境；用守护脚本维持隧道并判断故障发生在哪一层。SSH 登录、真正的内网穿透和 GitHub 443 方案作为相关知识补充。

## 先看完整使用流程

1. 在 Windows 启动并验证本机代理，确认其监听端口（本例为 7890）。
2. 验证 SSH 可以登录 Linux，并配置可供后台任务使用的密钥认证。
3. 建立“Linux 17890 → SSH → Windows 7890”的反向隧道。
4. 在 Linux 设置代理环境，并让实际运行 Codex 的 VS Code Server／扩展进程继承这些变量。
5. 先验证端口和 HTTPS，再在远程 Codex 中验证实际模型回复及所需 MCP 功能。
6. 使用附件中的守护脚本维护连接；自动启动仅在手动验证通过后配置。

**随附文件：**[隧道守护脚本](../教程/SSH代理共享示例/keep-codex-proxy.ps1)、[远端代理环境模板](../教程/SSH代理共享示例/codex-proxy-env.sh)。脚本详解与使用方式见第 10 节。

## 1. 先区分几个概念

| 名称 | 解决的问题 | 在示例中的作用 |
|---|---|---|
| SSH | 安全登录远程主机、执行命令、传输文件 | Windows 连接 Linux 的基础通道 |
| HTTP／SOCKS 正向代理 | 客户端经代理访问外部服务 | 本机 Clash 的代理端口提供此能力 |
| SSH 反向端口转发 `-R` | 在 SSH 服务端监听端口，把连接送到客户端一侧 | 让 Linux 借用 Windows 上的代理 |
| Web 反向代理 | 代理代表后端服务接受请求，如 Nginx 转发网站 | 用于网站后端转发，与 SSH 端口转发不同 |
| VPN／虚拟组网 | 提供网络层连接或私有网络可达性 | 可能解决主机之间原本不可达的问题 |
| 内网穿透 | 让外部用户访问 NAT／防火墙后的服务 | 需要组网、中继或主动建立的反向通道 |

Clash 类代理客户端可提供 HTTP／SOCKS 代理入口。系统代理、TUN 和虚拟组网具有不同作用，应分别理解和配置。

**边界：**下文的 `-R 17890:…:7890` 以本机能登录服务器为前提，解决的是“服务器怎样访问外网”，不会自动让一个完全不可达的 SSH 服务器变得可达。

## 2. 看懂链路与两个回环地址

```text
控制连接：Windows ─── SSH 登录 ───→ Linux

业务流量：
Linux 上的远程程序
  │ 使用 http://127.0.0.1:17890
  ▼
Linux 的 127.0.0.1:17890
  │ SSH 反向端口转发
  ▼
Windows 的 127.0.0.1:7890
  │ 本机代理客户端 → 代理节点
  ▼
外部服务
```

`127.0.0.1` 总是指当前程序所在主机。Linux 上的 `127.0.0.1` 是 Linux 自己，不能直接代表你的 Windows 电脑。

| 示例项 | 含义 |
|---|---|
| `7890` | Windows 的本机代理端口；必须以实际监听值为准 |
| `17890` | Linux 的代理入口；可以与本机端口不同 |
| `lab-server` | 普通 SSH 登录别名 |
| `lab-proxy-tunnel` | 专门维护反向转发的 SSH 别名 |
| `SERVER_HOST`／`REMOTE_USER` | 替换成自己的服务器地址和账号 |

示例选择远端 `17890`，是为了与本机 `7890` 清楚区分并方便避开端口冲突；两端端口可以不同。

## 3. 从零配置最小可用连接

以下为通用教学模板。配置前，将示例主机、账号、密钥路径和端口替换为目标环境的实际值。

### 第一步：确认本机代理可用

在 Windows PowerShell 中运行：

```powershell
Get-NetTCPConnection -State Listen -LocalPort 7890
curl.exe --proxy http://127.0.0.1:7890 --connect-timeout 8 --max-time 20 https://example.com/ -o NUL -w 'http=%{http_code} connect=%{http_connect} tls=%{ssl_verify_result}\n'
```

端口有监听，只证明有程序接受连接；还要确认进程归属及代理请求结果。本例使用 HTTP 代理，不能未经确认就把一个仅支持 SOCKS 的端口照填进来。

### 第二步：先验证 SSH 登录

```powershell
ssh REMOTE_USER@SERVER_HOST
```

首次连接时，通过管理员或可信渠道核对服务器主机指纹，再接受主机公钥。主机指纹识别服务器，用户公钥识别登录者，两者不同。

需要密钥登录时，可在本机生成专用密钥，勿覆盖已有文件：

```powershell
ssh-keygen -t ed25519 -f "$env:USERPROFILE\.ssh\id_ed25519_lab"
Get-Content "$env:USERPROFILE\.ssh\id_ed25519_lab.pub"
```

将 `.pub` 公钥通过已认证连接安装到服务器账号的 `~/.ssh/authorized_keys`，保留原有内容。Linux 常用权限为 `.ssh` 目录 `700`、`authorized_keys` 文件 `600`。私钥保留在本机；有口令的密钥可配合本机 SSH agent 使用。

编辑 Windows 的 `%USERPROFILE%\.ssh\config`，合并以下段落，保留其他主机配置：

```sshconfig
Host lab-server
  HostName SERVER_HOST
  User REMOTE_USER
  IdentityFile ~/.ssh/id_ed25519_lab
  IdentitiesOnly yes
  ConnectTimeout 10
```

验证时禁止回退到密码：

```powershell
ssh -o BatchMode=yes lab-server "hostname; id -un"
```

如果失败，先排查密钥路径、授权公钥、agent 和权限，不要先修改代理规则。

### 第三步：建立临时反向转发

在 Windows 的另一个 PowerShell 窗口运行并保持该窗口打开：

```powershell
ssh -N -T -o ExitOnForwardFailure=yes -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -R 127.0.0.1:17890:127.0.0.1:7890 lab-server
```

`-R` 的两侧分别是“服务端监听地址”和“客户端一侧的目标地址”；`-N` 不执行远程命令。这里把 Linux 的 `17890` 转到 Windows 的 `7890`。[OpenSSH ssh 手册](https://man.openbsd.org/ssh)

`ExitOnForwardFailure` 在转发入口建立失败时让 SSH 退出，但不能保证后续本机代理或外部网站始终可用。保活帮助识别失效连接，不会自动重连；仍需守护机制。[OpenSSH 客户端配置](https://man.openbsd.org/ssh_config)

在另一个终端登录 Linux 验证：

```bash
ss -lnt 'sport = :17890'
curl --proxy http://127.0.0.1:17890 --connect-timeout 8 --max-time 20 https://example.com/ -o /dev/null -w 'http=%{http_code} connect=%{http_connect} tls=%{ssl_verify_result}\n'
```

绑定回环地址可避免把代理直接暴露到外部网络；同一服务器上的其他本地用户仍可能连接该端口，多用户服务器应由管理员评估隔离需求。若提示转发被禁止，需核对服务器的 `AllowTcpForwarding`、`DisableForwarding`、`PermitListen` 和用户密钥限制。保留回环入口不需要开启面向公网的 `GatewayPorts`。[OpenSSH 服务端配置](https://man.openbsd.org/sshd_config)

### 第四步：让远程程序使用入口

在 Linux 的当前 shell 设置：

```bash
export http_proxy=http://127.0.0.1:17890
export https_proxy=http://127.0.0.1:17890
export HTTP_PROXY="$http_proxy"
export HTTPS_PROXY="$https_proxy"
export no_proxy=localhost,127.0.0.1,::1
export NO_PROXY="$no_proxy"
```

HTTPS 目标经 HTTP 代理 CONNECT 建立隧道，因此这里的代理地址仍写 `http://`。不同程序支持的代理配置不同；例如 curl 的 HTTP 代理变量使用小写 `http_proxy`。明确指定 `--proxy` 的测试可以避免环境变量带来的歧义。[curl 代理变量说明](https://everything.curl.dev/usingcurl/proxies/env.html)

如果确认入口支持 SOCKS，可为支持该变量的程序另外设置 `all_proxy=socks5h://127.0.0.1:17890`，并按程序需要补充大写版本；`socks5h` 表示由代理解析目标域名。本机必须支持相应代理协议，SSH 转发本身不会转换协议。[curl SOCKS 说明](https://everything.curl.dev/usingcurl/proxies/socks.html)

先在当前 shell 验证，再决定是否写入专用环境文件。不要把示例直接追加到所有启动文件。

**VS Code Remote-SSH 的关键点：**终端里刚设置变量，不等于已经运行的远程扩展进程获得了变量。应检查实际扩展进程是否使用了预期代理入口。检查目标进程时可在 Linux 执行：

```bash
tr '\0' '\n' < /proc/目标PID/environ | grep -iE '^(http_proxy|https_proxy|all_proxy|no_proxy)='
```

仅检查自己的目标进程，分享输出前删除可能带凭据的代理 URL。若扩展仍继承旧环境，按其启动机制重新建立远程扩展进程；`Developer: Reload Window` 可用于重新加载窗口，但不保证已有 VS Code Server 的启动环境同时改变。最后要在原来失败的扩展面板验证请求。

### 第五步：保存为专用隧道别名

在同一个 SSH config 中追加独立段落：

```sshconfig
Host lab-proxy-tunnel
  HostName SERVER_HOST
  User REMOTE_USER
  IdentityFile ~/.ssh/id_ed25519_lab
  IdentitiesOnly yes
  BatchMode yes
  RemoteForward 127.0.0.1:17890 127.0.0.1:7890
  ExitOnForwardFailure yes
  ServerAliveInterval 15
  ServerAliveCountMax 3
  ConnectTimeout 10
```

停止先前的临时隧道后，再启动这个别名，避免重复占用远端端口：

```powershell
ssh -N -T lab-proxy-tunnel
```

普通登录别名不携带 `RemoteForward`，可避免每开一个 Remote-SSH 窗口就重复申请同一个端口。远端同一监听地址和端口通常只应由一个隧道实例维护。

## 4. 长时间使用怎样保持连接

持续运行可采用 Windows 登录触发的计划任务和单实例守护脚本。其流程是：检查本机代理 → 启动 SSH → 等待 SSH 退出 → 间隔重试，并记录日志。

要点是后台任务必须使用正确的用户、密钥、配置文件和已核验的主机记录；不能依赖交互输入密码。计划任务显示 `Running` 可能只是守护脚本在等待代理，不能代替远端端口与实际请求的验证。

保活、自动重连、开机／登录启动是三件事。电脑休眠、断网、退出代理后，隧道无法继续提供出口；连接恢复后由守护程序重建。无需为了恢复隧道关闭或重启 VPN。调整代理设置时，可优先使用客户端支持的在线配置方式，以减少连接中断。

## 5. 规则模式与节点选择

规则模式只决定**已经进入代理内核的流量**如何出站。浏览器可能使用系统代理，SSH 命令不应被假定自动遵循浏览器的系统代理设置；远程 Linux 也不会因为 Windows 开启系统代理就自动获得出口。

以下只是合并进现有规则列表的示例，代理组 `AI_PROXY` 必须替换为已存在的真实组名：

```yaml
rules:
  - DOMAIN-SUFFIX,chatgpt.com,AI_PROXY
  - DOMAIN-SUFFIX,openai.com,AI_PROXY
  - DOMAIN-SUFFIX,oaistatic.com,AI_PROXY
  - DOMAIN-SUFFIX,oaiusercontent.com,AI_PROXY
  - DOMAIN,challenges.cloudflare.com,AI_PROXY
  # 下方保留原有规则
```

规则按顺序匹配。`DOMAIN-SUFFIX,openai.com` 已覆盖 `api.openai.com`、`auth.openai.com`，不用重复列出。规则应位于可能先命中的拦截、直连或最终兜底规则之前。实际需求以连接日志为准，不把这份列表视为永久完整的产品域名清单。[Mihomo 路由规则](https://wiki.metacubex.one/config/rules/)

若 SSH 服务器可以直达，可给实际服务器地址添加合适的直连规则；需要经校园网、组网或特定出口才能访问时，应遵循该网络路径，不套用“所有 SSH 都直连”。

对比规则／全局模式时固定同一出站节点，检查实际连接的匹配规则、代理组和最终节点。**全局成功、规则失败只能提示差异，不能单独证明漏配域名。**还要核对规则已存在、组的嵌套选择、运行态与保存态是否一致。运行态与持久化配置可能不同，应分别核对。

## 6. 分层验证与排障速查

按这条顺序查：**程序运行在哪台机器 → SSH 登录 → 本机代理 → 远端端口 → 代理协议与 TLS → 进程环境 → 实际业务请求。**

| 现象／证据 | 优先检查 | 不应直接得出的结论 |
|---|---|---|
| SSH 连接超时 | 地址、路由、端口、防火墙、必要的组网／网关 | 密钥一定错误 |
| `Permission denied (publickey)` | 用户名、选中的密钥、服务端授权 | VPN 节点故障 |
| 主机指纹变化 | 与管理员核对是否换机或重装 | 直接关闭主机校验 |
| `remote port forwarding failed` | 端口占用、重复隧道、服务器转发限制 | 换个外部节点就好 |
| 远端 `17890` 报 `Connection refused` | 远端监听是否存在、隧道是否存活 | OpenAI 服务不可用 |
| 远端监听存在，但请求失败 | 本机 `7890`、代理协议、规则、节点 | 有监听就说明全链路正常 |
| CONNECT `200`、TLS 校验通过、HTTP `401` | 未携带凭据时说明已收到 HTTP 响应，再验证登录与业务 | 账号可用或模型已验证成功 |
| HTTP `403`／`429` | 服务端拒绝原因、访问政策或限流等响应内容 | 一律是端口转发错误 |
| 浏览器正常、远程扩展重连 | 远端入口、扩展进程环境、长连接 | 本机正常就代表远程正常 |
| 短请求正常、流式请求断开 | 长连接、节点质量、网络切换与应用日志 | 短请求成功就代表稳定 |

curl 成功退出、CONNECT 返回码、TLS 校验和 HTTP 状态需结合看，不能只看 `tls=0` 或单个状态。不要用跳过证书校验作为正式验收方式。

最终验收应在原来失败的程序中完成：短请求成功、较长回复能够持续输出、网络恢复后隧道能重建。一次成功只能证明当次链路可用。

## 7. 真正需要内网穿透时

下面介绍 SSH 服务本身不可直接访问时的连接原理。

如果外部电脑完全不能 SSH 到内网主机，可选择管理员提供的 VPN／组网、跳板机，或由内网主机主动连接一台可达中继。Tailscale 的子网路由可让组网设备访问未直接安装客户端的内网设备，仍需配置访问策略和路由。[Tailscale 子网路由文档](https://tailscale.com/docs/features/subnet-routers)

SSH 反向转发也可做有限的中继接入。**以下命令运行在内网 Linux 主机上**，把它自己的 SSH 服务提供给中继主机的回环端口：

```bash
ssh -N -T -o ExitOnForwardFailure=yes -R 127.0.0.1:22022:127.0.0.1:22 relay-user@RELAY_HOST
```

外部电脑先通过 SSH 登录中继，然后在中继上执行：

```bash
ssh -p 22022 internal-user@127.0.0.1
```

这里还需核对内网主机的主机指纹；若用密钥登录，认证凭据应由受控方案提供，不要为方便把个人私钥随意复制到中继。入口仅绑定回环地址，不能从公网直接访问 `RELAY_HOST:22022`。与第 3 节相比，差别是**谁主动发起 SSH、目标转发到哪个服务**；前者转发代理端口，这里转发内网 SSH 端口。[OpenSSH 端口转发](https://man.openbsd.org/ssh)

如果已有可访问内网目标的跳板机，可使用 `ssh -J jump-user@JUMP_HOST internal-user@INTERNAL_HOST`。这要求跳板机本身能访问目标 SSH 服务，并非任何两台不通的机器都能靠 `-J` 连通。[OpenSSH ssh 手册](https://man.openbsd.org/ssh)

## 8. GitHub 的 SSH 22 端口失败怎么办

如果 GitHub 的 22 端口在认证前断开，可以测试官方提供的 443 端口 SSH 入口。若相同密钥通过该入口认证，排障重点应转向端口与网络路径。

先测试：

```powershell
ssh -T -p 443 git@ssh.github.com
```

核对官方主机指纹后，可在 SSH config 合并：

```sshconfig
Host github.com
  HostName ssh.github.com
  User git
  Port 443
```

再运行 `ssh -T git@github.com`。GitHub 成功认证时会提示不提供 shell，不能只按进程退出码判断失败。这里是在 443 端口运行 SSH，不是把 SSH 改成 HTTPS；该入口是 GitHub 官方专门提供的，不能把任意服务器端口改成 443 就期待成功。[GitHub 官方 443 端口方案](https://docs.github.com/en/authentication/troubleshooting-ssh/using-ssh-over-the-https-port)

DNS 返回 Fake-IP 本身不能证明发生故障，应结合实际连接、代理规则和日志判断。

## 9. 自测题

1. 为什么 Windows 和 Linux 都写 `127.0.0.1`，却不是同一个地址？
2. 本机代理是 `7890`，远端入口为什么可以是 `17890`？
3. 浏览器正常，为什么不能据此排除远端 SSH 隧道故障？
4. `ServerAliveInterval` 为什么不能替代自动重连？
5. 未认证请求返回 `401`，与实际模型回复成功分别证明什么？
6. 全局模式成功、规则模式失败时，要控制哪个变量并观察哪些信息？

参考答案：回环地址属于各自主机；端口转发允许两端端口不同；浏览器没有经过远端入口；保活检测失联而守护程序重启连接；前者证明收到响应、后者才覆盖认证与业务路径；固定最终节点，观察实际规则命中、代理组、运行态和应用请求。


## 10. 配套脚本与使用说明

配套文件包含 Windows 隧道守护脚本和 Linux 代理环境模板，参数与第 3 节保持一致。

| 文件 | 运行位置 | 作用 |
|---|---|---|
| `keep-codex-proxy.ps1` | Windows | 检查本机代理，维护 SSH 反向隧道并在断线后重试 |
| `codex-proxy-env.sh` | Linux | 为远程程序设置 HTTP／HTTPS 代理变量 |

### 本机守护脚本全文

运行前先按第 3 节配置 `lab-proxy-tunnel`，手动验证后停止临时隧道。这个脚本不安装代理、不生成密钥，也不替代远端环境配置；它专门负责检查本机端口和维护 SSH 进程。

```powershell
$ErrorActionPreference = 'Stop'
$taskMutex = New-Object System.Threading.Mutex($false, 'Local\LearningProxy17890Tunnel')
if (-not $taskMutex.WaitOne(0)) { exit 0 }
$taskLog = Join-Path $PSScriptRoot 'codex-proxy.log'
$taskSshLog = Join-Path $PSScriptRoot 'codex-proxy-ssh.log'
function Write-TunnelLog([string]$message) {
    if ((Test-Path $taskLog) -and (Get-Item $taskLog).Length -gt 1048576) {
        Move-Item -LiteralPath $taskLog -Destination ($taskLog + '.old') -Force
    }
    Add-Content -LiteralPath $taskLog -Value ((Get-Date -Format o) + ' ' + $message)
}
try {
    Write-TunnelLog 'Tunnel supervisor started; remote 17890 -> local 7890.'
    while ($true) {
        $taskClient = New-Object System.Net.Sockets.TcpClient
        try {
            $taskConnect = $taskClient.ConnectAsync('127.0.0.1', 7890)
            if (-not $taskConnect.Wait(2000) -or -not $taskClient.Connected) { throw 'FlClash unavailable' }
        } catch {
            $taskClient.Dispose()
            Start-Sleep -Seconds 10
            continue
        }
        $taskClient.Dispose()
        Write-TunnelLog 'Starting SSH reverse tunnel.'
        $taskChild = Start-Process -FilePath "$env:WINDIR\System32\OpenSSH\ssh.exe" -ArgumentList '-N','-T','lab-proxy-tunnel' -WindowStyle Hidden -RedirectStandardError $taskSshLog -PassThru
        $taskChild.WaitForExit()
        Write-TunnelLog ('SSH exited; retrying in 10 seconds. PID=' + $taskChild.Id)
        Start-Sleep -Seconds 10
    }
} finally {
    $taskMutex.ReleaseMutex()
    $taskMutex.Dispose()
}
```

逻辑说明：互斥锁防止同一教学版脚本重复启动；本机 7890 未恢复时等待；SSH 退出后间隔 10 秒重试；运行与 SSH 错误日志保存在脚本所在目录。单实例锁只约束该脚本，不能阻止另外手动启动的 SSH 或其他旧版守护任务，使用前应确认只有一个程序维护远端 17890。

进入下载后的 `SSH代理共享示例` 目录，在 Windows PowerShell 中手动启动：

```powershell
powershell.exe -NoProfile -File ".\keep-codex-proxy.ps1"
```

保持窗口打开即可观察运行期间的行为；如本机执行策略阻止脚本，按所在机构的脚本策略处理。需要登录自动启动时，在 Windows 任务计划程序中创建当前用户的任务，触发器为“登录时”，程序为 `powershell.exe`，参数为 `-NoProfile -WindowStyle Hidden -File "脚本的绝对路径"`；选择已有实例时不启动新实例，并取消持续运行任务的时间上限。任务创建后，仍需通过远端端口与实际业务请求确认其工作状态。

### 远端代理与 VS Code Server 的衔接

将附件 `codex-proxy-env.sh` 保存到远端 `~/.codex/codex-proxy-env.sh`，先备份同名旧文件。在远端终端手动加载：

```bash
. ~/.codex/codex-proxy-env.sh
```

VS Code Server 可通过其启动环境配置加载代理变量，例如 `~/.vscode-server/server-env-setup`。对于采用此启动入口的环境，保留现有文件内容并合并以下片段；不同版本或安装方式需确认启动日志实际加载了它：

```sh
if [ -r "$HOME/.codex/codex-proxy-env.sh" ]; then
    . "$HOME/.codex/codex-proxy-env.sh"
fi
```

保存工作并重新建立对应 VS Code Server／扩展进程后，再检查目标进程环境。仅加载终端 shell，不会改变已经运行的 Codex 扩展。

### 使用后的验收

确认本机 7890 可用、远端 17890 有监听、代理 HTTPS 请求有响应，随后在远程 Codex 中发送短请求并测试持续输出；如依赖 MCP，再测试实际所需的 MCP 功能。守护脚本不以模型接口的一次失败作为杀隧道的条件，避免主动中断正常的流式响应。

模板需要按目标环境配置后验证；语法正确不代表 SSH 认证、端口转发和外部网络已经可用。


## 来源与参考资料

本文为基于官方资料整理的通用教学说明。配置与排障流程属于方法整理，模板通过语法检查不代表任一具体环境已验证；需结合官方文档和目标软件版本使用。

- [OpenSSH ssh](https://man.openbsd.org/ssh)：登录、跳板机与端口转发。
- [OpenSSH ssh_config](https://man.openbsd.org/ssh_config)：客户端配置、保活与转发选项。
- [OpenSSH sshd_config](https://man.openbsd.org/sshd_config)：服务端转发与监听限制。
- [curl 代理环境变量](https://everything.curl.dev/usingcurl/proxies/env.html)与 [SOCKS 代理](https://everything.curl.dev/usingcurl/proxies/socks.html)：代理协议、变量与域名解析。
- [Mihomo 路由规则](https://wiki.metacubex.one/config/rules/)：规则匹配方式。
- [GitHub SSH 443 入口](https://docs.github.com/en/authentication/troubleshooting-ssh/using-ssh-over-the-https-port)：GitHub 专用连接方案。
- [Tailscale 子网路由](https://tailscale.com/docs/features/subnet-routers)：组网接入的补充阅读。
