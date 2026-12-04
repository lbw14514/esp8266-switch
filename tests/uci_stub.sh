# shellcheck shell=dash
# 最小 uci 桩 只实现被测函数用到的 show get set delete commit
# 本机与 CI 都没有真 uci 桩按 uci show 的 key=value 输出格式实现 数据放 $UCI_DB
uci() {
	local out v k
	[ "${1:-}" = "-q" ] && shift
	case "${1:-}" in
	show)
		shift
		if [ -z "${1:-}" ]; then
			out="$(cat "$UCI_DB")"
		else
			out="$(awk -F= -v p="$1." 'index($0, p) == 1' "$UCI_DB")"
		fi
		[ -n "$out" ] || return 1
		printf '%s\n' "$out"
		;;
	get)
		shift
		v="$(awk -F= -v k="$1" '$1 == k { sub(/^[^=]*=/, ""); print; exit }' "$UCI_DB")"
		[ -n "$v" ] || return 1
		printf '%s\n' "$v"
		;;
	set)
		shift
		k="${1%%=*}"
		v="${1#*=}"
		awk -F= -v k="$k" '$1 != k' "$UCI_DB" >"$UCI_DB.new"
		printf '%s=%s\n' "$k" "$v" >>"$UCI_DB.new"
		mv "$UCI_DB.new" "$UCI_DB"
		;;
	delete)
		shift
		awk -F= -v k="$1" '$1 != k && index($1, k ".") != 1' "$UCI_DB" >"$UCI_DB.new"
		mv "$UCI_DB.new" "$UCI_DB"
		;;
	commit) : ;;
	*) return 1 ;;
	esac
}
