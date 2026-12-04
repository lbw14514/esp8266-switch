#!/bin/sh
# shellcheck shell=dash
# 只验 uci 纯逻辑 真 uci 不在本机也不在 CI 所以用 tests/uci_stub.sh 顶替
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RPCD="${RPCD:-$ROOT/root/usr/libexec/rpcd/esp-switch}"
STUB="${STUB:-$ROOT/tests/uci_stub.sh}"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT INT TERM
UCI_DB="$WORK/uci.db"
: >"$UCI_DB"
export UCI_DB

# shellcheck source=/dev/null
. "$STUB"

# 主脚本末尾是 case 分支 直接 source 会执行 所以只抽 CFG= 到 TEST-EXTRACT-END 之间的函数段
sed -n '/^CFG=/,/^# TEST-EXTRACT-END/p' "$RPCD" >"$WORK/funcs.sh"
if ! grep -q '^unique_name()' "$WORK/funcs.sh"; then
	echo "抽取函数失败 检查 esp-switch 里的 TEST-EXTRACT-END 标记"
	exit 1
fi
# shellcheck source=/dev/null
. "$WORK/funcs.sh"

pass=0
fail=0
check() {
	if [ "$2" = "$3" ]; then
		pass=$((pass + 1))
		echo "ok   $1"
	else
		fail=$((fail + 1))
		echo "FAIL $1  期望[$2] 实际[$3]"
	fi
}

uci -q set esp-switch.dev_a=device
uci -q set esp-switch.dev_a.name=ESP-1

check "重名设备加 -2 后缀" "ESP-1-2" "$(unique_name b ESP-1)"
check "自己不算重名" "ESP-1" "$(unique_name a ESP-1)"

pair_device "" "10.0.0.1" x
check "空 id 拒绝" "1" "$?"
check "空 id 不建节" "" "$(uci -q get esp-switch.dev_)"

uci -q set esp-switch.ignore_x=ignore
check "ignore_secs 列出 x" "x" "$(ignore_secs)"
is_ignored x && r=1 || r=0
check "is_ignored 命中" "1" "$r"
uci -q delete esp-switch.ignore_x
check "删除后忽略列表为空" "" "$(ignore_secs)"

uci -q set esp-switch.dev_b=other
check "dev_secs 只认 device 类型" "a" "$(dev_secs)"

pair_device c 10.0.0.9 ESP-C
check "pair_device 返回 0" "0" "$?"
check "pair_device 写地址" "10.0.0.9" "$(uci -q get esp-switch.dev_c.address)"

if command -v openssl >/dev/null 2>&1; then
	h1="$(hash_password pw123)"
	case "$h1" in '$6$'*) r=1 ;; *) r=0 ;; esac
	check "密码哈希带 \$6\$ 前缀" "1" "$r"
	salt="$(printf '%s' "$h1" | sed -n 's/^\$6\$\([^$]*\)\$.*/\1/p')"
	check "同盐重算一致" "$h1" "$(openssl passwd -6 -salt "$salt" pw123)"
	h2="$(hash_password pw123)"
	[ "$h1" != "$h2" ] && r=1 || r=0
	check "两次哈希盐不同" "1" "$r"
fi

echo "通过 $pass 失败 $fail"
[ "$fail" = "0" ]
