# LuceVPN for OpenWrt

[中文](#中文) | [English](#english)

## 中文

### 一条命令安装（推荐）

用 SSH 登录路由器，复制这一行运行：

```sh
wget -O /tmp/install.sh https://raw.githubusercontent.com/lucecompass/luce-route/main/openwrt/install.sh && sh /tmp/install.sh
```

它会自动识别系统和 CPU，下载对应的安装包，核对签名后安装。以后再运行一次就是更新，登录和设置都会保留。支持 OpenWrt 23.05、24.10、25.12 和更新的版本。

提示 `Connection error` 或下载失败，是路由器暂时连不上 GitHub：等一会儿再运行一次，或者按下面的手动安装，在电脑上下载后传到路由器。

**升级路由器固件之后**（比如从 23.05 升到 25.12），系统会清掉另外装的软件，再运行一次这条命令就行，不用重新登录。

装好后直接看下面的[使用](#3-使用)。想手动安装的，继续往下看。

### 1. 选对文件

每台路由器装**两个**文件：主程序和 LuCI 页面。

先看系统版本：在路由器网页 **状态 → 概览** 里看"固件版本"。再看 CPU：在 SSH 里运行 `uname -m`；或看同一页的"架构"，写着 `ARMv8` 的就是下表的 `aarch64`。

| 系统 | CPU（`uname -m`） | 主程序 | 页面 |
| --- | --- | --- | --- |
| **OpenWrt 25.12 或更新**（`.apk`） | `aarch64`（64 位 ARM，多数新路由器） | [lucevpn-arm64.apk](https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-arm64.apk) | [luci-app-lucevpn.apk](https://github.com/lucecompass/luce-route/releases/latest/download/luci-app-lucevpn.apk) |
| | `x86_64` | [lucevpn-x86_64.apk](https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-x86_64.apk) | 同上 |
| | `i386`～`i686`（32 位 x86） | [lucevpn-x86.apk](https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-x86.apk) | 同上 |
| **OpenWrt 24.10、23.05**（`.ipk`） | `aarch64` | [lucevpn-arm64.ipk](https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-arm64.ipk) | [luci-app-lucevpn.ipk](https://github.com/lucecompass/luce-route/releases/latest/download/luci-app-lucevpn.ipk) |
| | `x86_64` | [lucevpn-x86_64.ipk](https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-x86_64.ipk) | 同上 |
| | `i386`～`i686` | [lucevpn-x86.ipk](https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-x86.ipk) | 同上 |

- 不支持 MIPS 和 32 位 ARM（`armv7l`）的路由器。
- 建议至少 128 MB 内存、50 MB 可用存储空间。
- GL.iNet 等厂商固件，看它基于哪个 OpenWrt 版本：系统里有 `apk` 命令的用 `.apk`，否则用 `.ipk`。

### 2. 手动安装

用 SSH 登录路由器，复制下面的命令运行。例子是 64 位 ARM，其他 CPU 把 `arm64` 换成 `x86_64` 或 `x86`。

**OpenWrt 25.12 或更新：**

```sh
cd /tmp
apk update
apk add curl
curl -LO https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-arm64.apk
curl -LO https://github.com/lucecompass/luce-route/releases/latest/download/luci-app-lucevpn.apk
apk add --allow-untrusted ./lucevpn-arm64.apk ./luci-app-lucevpn.apk
```

**OpenWrt 24.10、23.05：**

```sh
cd /tmp
opkg update
opkg install curl
curl -LO https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-arm64.ipk
curl -LO https://github.com/lucecompass/luce-route/releases/latest/download/luci-app-lucevpn.ipk
opkg install ./lucevpn-arm64.ipk ./luci-app-lucevpn.ipk
```

下载要用 `curl`，不能用系统自带的 `wget`：它打不开 GitHub 的下载地址，会一直卡住。

路由器连不上 GitHub 时，先在电脑上点上面的链接下载，再传到路由器的 `/tmp`，然后只运行 `cd`、`update` 和最后一行。

也可以在网页上安装：**系统 → 软件包 → 上传软件包**，先装主程序，再装页面。25.12 上要先把 [lucevpn-apk-signing.pem](https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-apk-signing.pem) 放进路由器的 `/etc/apk/keys/`，否则会提示 `UNTRUSTED signature`。

### 3. 使用

1. 打开路由器网页，进入 **服务 → LuceVPN**。看不到这个菜单就退出重新登录一次。
   也可以直接打开独立页面 `http://路由器地址:8866`，用路由器的管理员密码登录。
2. 用 LuceVPN 账号登录，或者用手机 App 扫码登录。
3. 选一个节点，点连接。

### 更新

- 默认在每天凌晨 4 点到 5 点之间自动更新，按路由器自己的时间。
- 不想自动更新，在 **设置** 里关掉。有新版本时页面会提示，点一下就更新。
- 登录和设置都会保留。每个安装包安装前都会核对 LuceVPN 的签名。

### 卸载

```sh
# 25.12 或更新
apk del luci-app-lucevpn lucevpn
# 24.10、23.05
opkg remove luci-app-lucevpn lucevpn
```

### 更新记录

见 [Releases](https://github.com/lucecompass/luce-route/releases)。

---

## English

### Install with one command (recommended)

Log in to the router over SSH and run this line:

```sh
wget -O /tmp/install.sh https://raw.githubusercontent.com/lucecompass/luce-route/main/openwrt/install.sh && sh /tmp/install.sh en
```

It finds out the system and CPU, downloads the packages for them, checks their signature and installs them. Run it again to update; your sign-in and settings are kept. It works on OpenWrt 23.05, 24.10, 25.12 and later.

If it says `Connection error` or that a download failed, the router cannot reach GitHub at the moment: run it again a little later, or install by hand as described below, with files downloaded on a computer.

**After upgrading the router's firmware** (from 23.05 to 25.12, say), software installed separately is gone. Run the command again; there is no need to sign in again.

Then go on with [Use it](#3-use-it). To install by hand, read on.

### 1. Pick the files

Every router needs **two** files: the program and the LuCI page.

The system version is shown as "Firmware Version" under **Status → Overview** on the router's web page. For the CPU, run `uname -m` over SSH; or see "Architecture" on the same page, where `ARMv8` means `aarch64` in the table below.

| System | CPU (`uname -m`) | Program | Page |
| --- | --- | --- | --- |
| **OpenWrt 25.12 or later** (`.apk`) | `aarch64` (64-bit ARM, most newer routers) | [lucevpn-arm64.apk](https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-arm64.apk) | [luci-app-lucevpn.apk](https://github.com/lucecompass/luce-route/releases/latest/download/luci-app-lucevpn.apk) |
| | `x86_64` | [lucevpn-x86_64.apk](https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-x86_64.apk) | the same |
| | `i386` to `i686` (32-bit x86) | [lucevpn-x86.apk](https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-x86.apk) | the same |
| **OpenWrt 24.10, 23.05** (`.ipk`) | `aarch64` | [lucevpn-arm64.ipk](https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-arm64.ipk) | [luci-app-lucevpn.ipk](https://github.com/lucecompass/luce-route/releases/latest/download/luci-app-lucevpn.ipk) |
| | `x86_64` | [lucevpn-x86_64.ipk](https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-x86_64.ipk) | the same |
| | `i386` to `i686` | [lucevpn-x86.ipk](https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-x86.ipk) | the same |

- Routers with a MIPS or 32-bit ARM (`armv7l`) CPU are not supported.
- 128 MB of memory and 50 MB of free storage are recommended.
- For vendor firmware such as GL.iNet's, go by the OpenWrt version it is based on: `.apk` if the system has the `apk` command, `.ipk` otherwise.

### 2. Install by hand

Log in to the router over SSH and run the commands below. The example is for 64-bit ARM; for other CPUs replace `arm64` with `x86_64` or `x86`.

**OpenWrt 25.12 or later:**

```sh
cd /tmp
apk update
apk add curl
curl -LO https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-arm64.apk
curl -LO https://github.com/lucecompass/luce-route/releases/latest/download/luci-app-lucevpn.apk
apk add --allow-untrusted ./lucevpn-arm64.apk ./luci-app-lucevpn.apk
```

**OpenWrt 24.10, 23.05:**

```sh
cd /tmp
opkg update
opkg install curl
curl -LO https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-arm64.ipk
curl -LO https://github.com/lucecompass/luce-route/releases/latest/download/luci-app-lucevpn.ipk
opkg install ./lucevpn-arm64.ipk ./luci-app-lucevpn.ipk
```

Use `curl` for this, not the `wget` that comes with the system: it hangs on GitHub's download addresses.

If the router cannot reach GitHub, download the files on a computer from the links above, copy them to `/tmp` on the router, and run only the `cd`, `update` and last lines.

You can also install from the web page: **System → Software → Upload Package**, first the program, then the page. On 25.12, put [lucevpn-apk-signing.pem](https://github.com/lucecompass/luce-route/releases/latest/download/lucevpn-apk-signing.pem) into `/etc/apk/keys/` on the router first; otherwise it says `UNTRUSTED signature`.

### 3. Use it

1. Open the router's web page and go to **Services → LuceVPN**. If the entry is missing, log out and in again.
   There is also a page of its own at `http://<router address>:8866/?lang=en`; sign in there with the router's admin password.
2. Sign in with your LuceVPN account, or scan the code with the phone app.
3. Choose a node and connect.

### Updates

- By default the router updates LuceVPN by itself between 4 and 5 at night, by its own clock.
- To decide yourself, turn that off under **Settings**. The page then tells you about a new version, and one click installs it.
- Your sign-in and settings are kept. Every package is checked against LuceVPN's signature before it is installed.

### Uninstall

```sh
# 25.12 or later
apk del luci-app-lucevpn lucevpn
# 24.10, 23.05
opkg remove luci-app-lucevpn lucevpn
```

### Release notes

See [Releases](https://github.com/lucecompass/luce-route/releases).

---

安装包内含 [sing-box](https://github.com/SagerNet/sing-box) 1.14.9，由官方源代码编译（64 位版本未作修改；32 位 x86 版本改了一行，见 [sing-box-x86.patch](https://github.com/lucecompass/luce-route/releases/latest/download/sing-box-x86.patch)），许可证为 GPL-3.0-or-later，源代码见 <https://github.com/SagerNet/sing-box/tree/v1.14.9>。

The packages include [sing-box](https://github.com/SagerNet/sing-box) 1.14.9, built from the official source (unmodified for 64-bit CPUs; one line changed for 32-bit x86, see [sing-box-x86.patch](https://github.com/lucecompass/luce-route/releases/latest/download/sing-box-x86.patch)) and licensed under GPL-3.0-or-later. Source: <https://github.com/SagerNet/sing-box/tree/v1.14.9>.
