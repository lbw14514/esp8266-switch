# 第二部分 开发者

## 仓库范围

本仓库包含软路由侧的 LuCI 插件 (即 `root/` 下的页面 rpcd 后端与 CGI 入口) 与 ESP8266 固件工程 (`firmware/`) 两部分 固件行为以设备实际为准

## 固件编译与烧录

需要装好 PlatformIO 并接好串口

```bash
cd firmware
pio run                # 编译
pio run -t upload      # 烧录 需要接好串口
pio device monitor     # 串口 115200
```

## 插件打包

本仓库不含 Makefile 用 OpenWrt SDK 的 `luci-app-esp-switch` 打包 产物是 `*_all.ipk` 安装后 `/etc/config/esp-switch` 作为 conffile 保留用户配置

## 本地检查

```bash
sh -n root/usr/libexec/rpcd/esp-switch
sh -n root/www/cgi-bin/esp-api
shellcheck -S warning root/usr/libexec/rpcd/esp-switch root/www/cgi-bin/esp-api tests/uci_stub.sh tests/unique_name_test.sh
sh tests/unique_name_test.sh
```

CI 在 ubuntu 上跑同样这几步 加两个 JSON 的语法校验

`tests/unique_name_test.sh` 用 `sed` 从 `root/usr/libexec/rpcd/esp-switch` 抽出 `CFG=` 到 `TEST-EXTRACT-END` 之间的函数段再来测 不额外拆文件的原因是打包 Makefile 不在本仓库 新增安装文件没法保证被带上

`uci` 在开发机和 CI 上都没有 测试用 `tests/uci_stub.sh` 顶替 只实现 `show get set delete commit` 五个子命令

## 密码存储

`settings` 接口设置密码时用 `openssl passwd -6` 生成 `$6$盐$哈希` 存进 uci 目标机没有 openssl 时退回无盐 sha256 并在响应里带 `weak_hash` 1 老的无盐 sha256 值继续可校验 不用重设密码

## 独立界面限速

`/cgi-bin/esp-api` 连续 5 次密码错误后按客户端 IP 拒绝 60 秒 计数文件写在 `/tmp/esp-switch-auth.<IP>` 重启即清空 不写 flash
