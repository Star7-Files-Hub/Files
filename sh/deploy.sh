#!/usr/bin/env bash
#
# node-deploy: 一键部署 VLESS-Reality + Snell + AnyTLS + Nowhere + SOCKS5 + MTProto + Tsubasa 节点
#
# 特性:
#   - VLESS-Reality 可选 sing-box（默认）或 Xray 核心
#   - Snell 使用官方 snell-server（默认 v4.1.1，可选 v5.0.1），兼容 Surge / Stash / Clash.Meta
#   - Tsubasa 使用官方 tsubasa-tun 服务端（-gateway 网关模式，TUN 全机 VPN，默认 15300 端口 UDP + fake-TCP）
#   - 交互式菜单 + 完整 CLI 参数，支持同时部署，复用出口 IP/域名，端口各自独立
#   - 自动生成 UUID / Reality 密钥 / shortId / PSK，自动写入 systemd / OpenRC 服务并启动
#   - 自动放行 ufw / firewalld / iptables 端口（可用 --no-firewall 关闭）
#   - 部署完成后默认自动启用 BBR（fq + bbr；内核不支持或容器只读时自动跳过，--no-bbr 关闭）
#   - 支持 --dry-run 生成配置到当前目录 dry-run/，不修改系统
#
# 用法:
#   bash deploy.sh                          # 交互式菜单
#   bash deploy.sh --mode both --address 1.2.3.4 \
#        --vless-port 443 --vless-sni www.microsoft.com \
#        --snell-port 8443 --snell-domain www.bing.com
#   bash deploy.sh --mode vless-anytls --address 1.2.3.4 \
#        --vless-port 443 --vless-sni www.microsoft.com \
#        --anytls-port 9443 --anytls-sni www.microsoft.com
#   bash deploy.sh --info                   # 查看节点信息
#   bash deploy.sh --uninstall              # 卸载
#
# 详细说明见同目录 README.md
#

# 明确要求 bash；Alpine 等系统请先安装 bash
if [ -z "${BASH_VERSION:-}" ]; then
  echo "请使用 bash 运行此脚本：bash $0" >&2
  exit 1
fi

set -Eeuo pipefail

# 兼容 Alpine 等系统：确保 /sbin、/usr/sbin 在 PATH 中（rc-service、iptables、sysctl 等）
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:${PATH}"

SCRIPT_NAME="node-deploy"
SCRIPT_VERSION="1.5.0"

# ---------------------------------------------------------------------------
# 可被环境变量覆盖的路径
# ---------------------------------------------------------------------------
XRAY_BIN="${XRAY_BIN:-/usr/local/bin/xray}"
SINGBOX_BIN="${SINGBOX_BIN:-/usr/local/bin/sing-box}"
SNELL_BIN="${SNELL_BIN:-/usr/local/bin/snell-server}"

# ---------------------------------------------------------------------------
# 默认值
# ---------------------------------------------------------------------------
MODE=""
MODE_CLI="false"
ACTION=""
INFO_FULL="false"
NODE_ADDRESS=""
CORE=""
VLESS_PORT=""
VLESS_SNI="www.microsoft.com"
VLESS_DEST_PORT="443"
VLESS_UUID=""
VLESS_PRIVATE_KEY=""
VLESS_PUBLIC_KEY=""
VLESS_SHORT_ID=""
VLESS_FLOW="xtls-rprx-vision"

SNELL_PORT=""
SNELL_DOMAIN="www.bing.com"
SNELL_PSK=""
SNELL_OBFS="tls"
SNELL_VERSION="4.1.1"
SNELL_IPV6="false"
SNELL_ENGINE=""
SNELL_ENGINE_CLI="false"

ANYTLS_PORT=""
ANYTLS_SNI="www.microsoft.com"
ANYTLS_DEST_PORT="443"
ANYTLS_PASSWORD=""
ANYTLS_USER="node-deploy"
ANYTLS_SECURITY="tls"
ANYTLS_PRIVATE_KEY=""
ANYTLS_PUBLIC_KEY=""
ANYTLS_SHORT_ID=""
ANYTLS_DRY_RUN_DUMMY_CERT="false"

NOWHERE_BIN="${NOWHERE_BIN:-/usr/local/bin/nowhere}"
NOWHERE_PORT=""
NOWHERE_KEY=""
NOWHERE_TLS="1"
NOWHERE_CRT=""
NOWHERE_TLS_KEY=""
NOWHERE_MORPH="0"
NOWHERE_CLIENT="both"
NOWHERE_VERSION="v2.1.1"
NOWHERE_LISTEN_HOST=""
NOWHERE_PUBLIC_HOST=""
NOWHERE_PORTAL=""
NOWHERE_RATE="0"
NOWHERE_ETAR="0"
NOWHERE_LOG="info"

SINGBOX_VERSION=""
SINGBOX_VERSION_FALLBACK="1.14.2"

# SOCKS5（sing-box socks 入站，独立服务 sing-box-socks）
SOCKS_PORT=""
SOCKS_USER="socksuser"
SOCKS_PASS=""
SOCKS_LISTEN="0.0.0.0"
SOCKS_UDP="true"
SOCKS_NO_AUTH="false"

# MTProto（mtg v2，FakeTLS）
MTG_BIN="/usr/local/bin/mtg"
MTG_PORT_CLI="false"
MTG_PORT=""
MTG_SECRET=""
MTG_FAKETLS_DOMAIN="www.cloudflare.com"
MTG_CONCURRENCY="8192"
MTG_VERSION="2.2.8"
MTG_ARCH=""

# Tsubasa（tsubasa-tun 服务端，-gateway 网关模式：TUN 全机 VPN）
TSUBASA_BIN="${TSUBASA_BIN:-/usr/local/bin/tsubasa-tun}"
TSUBASA_PORT=""
TSUBASA_PASSWORD=""
TSUBASA_TUN_ADDR=""
TSUBASA_VERSION=""
TSUBASA_VERSION_FALLBACK="314.03"

# BBR：auto=部署后自动启用（默认），on=--bbr 立即启用，off=--no-bbr 跳过
BBR_MODE="auto"
FORCE="false"
NON_INTERACTIVE="false"
DRY_RUN="false"
NO_FIREWALL="false"
DEPS_INSTALLED="false"

OS_ID=""
OS_LIKE=""
PKG_MGR=""
INIT_SYSTEM=""
ARCH=""
ARCH_RAW=""
XRAY_ASSET=""
SNELL_ARCH=""
SINGBOX_ARCH=""

# 路径在 init_paths 中初始化
CONFIG_DIR=""
CONFIG_FILE=""
XRAY_CONFIG=""
SINGBOX_CONFIG=""
SNELL_CONFIG=""
SNELL_SINGBOX_CONFIG=""
ANYTLS_CONFIG=""
ANYTLS_CERT=""
ANYTLS_KEY=""
NOWHERE_CONFIG=""
NOWHERE_SERVICE=""
NOWHERE_RUNNER=""
XRAY_SERVICE=""
SINGBOX_SERVICE=""
SNELL_SERVICE=""
SNELL_SINGBOX_SERVICE=""
ANYTLS_SERVICE=""
TSUBASA_CONFIG=""
TSUBASA_SERVICE=""
DRY_RUN_DIR=""

# ---------------------------------------------------------------------------
# 输出
# ---------------------------------------------------------------------------
if [[ -t 1 ]]; then
  RED='\033[0;31m'
  GREEN='\033[0;32m'
  YELLOW='\033[1;33m'
  BLUE='\033[0;34m'
  CYAN='\033[0;36m'
  NC='\033[0m'
else
  RED=''; GREEN=''; YELLOW=''; BLUE=''; CYAN=''; NC=''
fi

log()  { echo -e "${GREEN}[INFO]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*" >&2; }
err()  { echo -e "${RED}[ERROR]${NC} $*" >&2; }
die()  { err "$*"; exit 1; }
info() { echo -e "${CYAN}$*${NC}"; }

pause_any_key() {
  echo
  echo -n "按任意键返回菜单..."
  local _dummy=""
  read -r -s -n 1 _dummy || true
  # 清掉按 Enter 留下的换行，避免回到菜单后读到空选项
  read -r -t 0.05 -n 1000 -s _dummy || true
  echo
}

trap 'err "命令失败：行 $LINENO，退出码 $?"' ERR

# ---------------------------------------------------------------------------
# 基础工具
# ---------------------------------------------------------------------------
command_exists() { command -v "$1" >/dev/null 2>&1; }

require_root() {
  if [[ "$DRY_RUN" == "true" ]]; then
    return 0
  fi
  if [[ "${EUID}" -ne 0 ]]; then
    die "请使用 root 运行：sudo bash $0 ..."
  fi
}

# 预扫描 --dry-run，便于在解析参数前确定路径
pre_scan_dry_run() {
  local a
  for a in "$@"; do
    case "$a" in
      --dry-run) DRY_RUN="true" ;;
    esac
  done
}

init_paths() {
  detect_init
  if [[ "$DRY_RUN" == "true" ]]; then
    DRY_RUN_DIR="${PWD}/dry-run"
    CONFIG_DIR="${DRY_RUN_DIR}/etc/node-deploy"
    CONFIG_FILE="${CONFIG_DIR}/config.env"
    XRAY_CONFIG="${DRY_RUN_DIR}/usr/local/etc/xray/config.json"
    SINGBOX_CONFIG="${DRY_RUN_DIR}/etc/sing-box/config.json"
    SNELL_CONFIG="${DRY_RUN_DIR}/etc/snell/snell-server.conf"
    SNELL_SINGBOX_CONFIG="${DRY_RUN_DIR}/etc/sing-box/snell.json"
    ANYTLS_CONFIG="${DRY_RUN_DIR}/etc/sing-box/anytls.json"
    ANYTLS_CERT="${DRY_RUN_DIR}/etc/sing-box/anytls.crt"
    ANYTLS_KEY="${DRY_RUN_DIR}/etc/sing-box/anytls.key"
    NOWHERE_CONFIG="${DRY_RUN_DIR}/etc/nowhere/nowhere.env"
    NOWHERE_RUNNER="${DRY_RUN_DIR}/etc/nowhere/run.sh"
    SOCKS_CONFIG="${DRY_RUN_DIR}/etc/sing-box/socks.json"
    MTG_CONFIG="${DRY_RUN_DIR}/etc/mtg/mtg.toml"
    TSUBASA_CONFIG="${DRY_RUN_DIR}/etc/tsubasa/tun.env"
    if [[ "$INIT_SYSTEM" == "openrc" ]]; then
      XRAY_SERVICE="${DRY_RUN_DIR}/etc/init.d/xray"
      SINGBOX_SERVICE="${DRY_RUN_DIR}/etc/init.d/sing-box"
      SNELL_SERVICE="${DRY_RUN_DIR}/etc/init.d/snell"
      SNELL_SINGBOX_SERVICE="${DRY_RUN_DIR}/etc/init.d/sing-box-snell"
      ANYTLS_SERVICE="${DRY_RUN_DIR}/etc/init.d/sing-box-anytls"
      NOWHERE_SERVICE="${DRY_RUN_DIR}/etc/init.d/nowhere"
      SOCKS_SERVICE="${DRY_RUN_DIR}/etc/init.d/sing-box-socks"
      MTG_SERVICE="${DRY_RUN_DIR}/etc/init.d/mtg"
      TSUBASA_SERVICE="${DRY_RUN_DIR}/etc/init.d/tsubasa-tun"
    else
      XRAY_SERVICE="${DRY_RUN_DIR}/etc/systemd/system/xray.service"
      SINGBOX_SERVICE="${DRY_RUN_DIR}/etc/systemd/system/sing-box.service"
      SNELL_SERVICE="${DRY_RUN_DIR}/etc/systemd/system/snell.service"
      SNELL_SINGBOX_SERVICE="${DRY_RUN_DIR}/etc/systemd/system/sing-box-snell.service"
      ANYTLS_SERVICE="${DRY_RUN_DIR}/etc/systemd/system/sing-box-anytls.service"
      NOWHERE_SERVICE="${DRY_RUN_DIR}/etc/systemd/system/nowhere.service"
      SOCKS_SERVICE="${DRY_RUN_DIR}/etc/systemd/system/sing-box-socks.service"
      MTG_SERVICE="${DRY_RUN_DIR}/etc/systemd/system/mtg.service"
      TSUBASA_SERVICE="${DRY_RUN_DIR}/etc/systemd/system/tsubasa-tun.service"
    fi
  else
    CONFIG_DIR="/etc/node-deploy"
    CONFIG_FILE="${CONFIG_DIR}/config.env"
    XRAY_CONFIG="/usr/local/etc/xray/config.json"
    SINGBOX_CONFIG="/etc/sing-box/config.json"
    SNELL_CONFIG="/etc/snell/snell-server.conf"
    SNELL_SINGBOX_CONFIG="/etc/sing-box/snell.json"
    ANYTLS_CONFIG="/etc/sing-box/anytls.json"
    ANYTLS_CERT="/etc/sing-box/anytls.crt"
    ANYTLS_KEY="/etc/sing-box/anytls.key"
    NOWHERE_CONFIG="/etc/nowhere/nowhere.env"
    NOWHERE_RUNNER="/etc/nowhere/run.sh"
    SOCKS_CONFIG="/etc/sing-box/socks.json"
    MTG_CONFIG="/etc/mtg/mtg.toml"
    TSUBASA_CONFIG="/etc/tsubasa/tun.env"
    if [[ "$INIT_SYSTEM" == "openrc" ]]; then
      XRAY_SERVICE="/etc/init.d/xray"
      SINGBOX_SERVICE="/etc/init.d/sing-box"
      SNELL_SERVICE="/etc/init.d/snell"
      SNELL_SINGBOX_SERVICE="/etc/init.d/sing-box-snell"
      ANYTLS_SERVICE="/etc/init.d/sing-box-anytls"
      NOWHERE_SERVICE="/etc/init.d/nowhere"
      SOCKS_SERVICE="/etc/init.d/sing-box-socks"
      MTG_SERVICE="/etc/init.d/mtg"
      TSUBASA_SERVICE="/etc/init.d/tsubasa-tun"
    else
      XRAY_SERVICE="/etc/systemd/system/xray.service"
      SINGBOX_SERVICE="/etc/systemd/system/sing-box.service"
      SNELL_SERVICE="/etc/systemd/system/snell.service"
      SNELL_SINGBOX_SERVICE="/etc/systemd/system/sing-box-snell.service"
      ANYTLS_SERVICE="/etc/systemd/system/sing-box-anytls.service"
      NOWHERE_SERVICE="/etc/systemd/system/nowhere.service"
      SOCKS_SERVICE="/etc/systemd/system/sing-box-socks.service"
      MTG_SERVICE="/etc/systemd/system/mtg.service"
      TSUBASA_SERVICE="/etc/systemd/system/tsubasa-tun.service"
    fi
  fi
}

# ---------------------------------------------------------------------------
# 系统识别
# ---------------------------------------------------------------------------
detect_os() {
  OS_ID=""
  OS_LIKE=""
  PKG_MGR=""

  if [[ -f /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    OS_ID="${ID:-}"
    OS_LIKE="${ID_LIKE:-}"
  elif [[ -f /etc/redhat-release ]]; then
    OS_ID="centos"
  fi

  case "$OS_ID" in
    ubuntu|debian|linuxmint|raspbian|kali) PKG_MGR="apt" ;;
    centos|rhel|rocky|almalinux|fedora|ol|amzn)
      if command_exists dnf; then PKG_MGR="dnf"
      elif command_exists yum; then PKG_MGR="yum"
      fi
      ;;
    alpine) PKG_MGR="apk" ;;
    arch|manjaro|endeavouros) PKG_MGR="pacman" ;;
  esac

  if [[ -z "$PKG_MGR" ]]; then
    if command_exists apt-get; then PKG_MGR="apt"
    elif command_exists dnf; then PKG_MGR="dnf"
    elif command_exists yum; then PKG_MGR="yum"
    elif command_exists apk; then PKG_MGR="apk"
    elif command_exists pacman; then PKG_MGR="pacman"
    fi
  fi

  if [[ -z "$PKG_MGR" ]]; then
    if [[ "$DRY_RUN" == "true" ]]; then
      warn "未识别到发行版/包管理器（DRY-RUN 继续，不安装依赖）"
      return 0
    fi
    die "无法识别的发行版，请手动安装 curl wget unzip tar openssl ca-certificates 后重试"
  fi
}

detect_init() {
  INIT_SYSTEM=""
  if command_exists systemctl && [[ -d /run/systemd/system ]]; then
    INIT_SYSTEM="systemd"
  elif command_exists rc-service && command_exists rc-update; then
    INIT_SYSTEM="openrc"
  else
    INIT_SYSTEM="unknown"
  fi
}

detect_arch() {
  ARCH_RAW="$(uname -m)"
  case "$ARCH_RAW" in
    x86_64|amd64)
      ARCH="amd64"
      XRAY_ASSET="Xray-linux-64.zip"
      SNELL_ARCH="amd64"
      SINGBOX_ARCH="amd64"
      MTG_ARCH="amd64"
      ;;
    aarch64|arm64)
      ARCH="arm64"
      XRAY_ASSET="Xray-linux-arm64-v8a.zip"
      SNELL_ARCH="aarch64"
      SINGBOX_ARCH="arm64"
      MTG_ARCH="arm64"
      ;;
    armv7l|armv7)
      ARCH="armv7"
      XRAY_ASSET="Xray-linux-arm32-v7a.zip"
      SNELL_ARCH="armv7l"
      SINGBOX_ARCH="armv7"
      MTG_ARCH="armv7"
      ;;
    i386|i686)
      ARCH="386"
      XRAY_ASSET="Xray-linux-32.zip"
      SNELL_ARCH=""
      SINGBOX_ARCH="386"
      MTG_ARCH="386"
      ;;
    *)
      die "不支持的 CPU 架构：$ARCH_RAW"
      ;;
  esac
}

pkg_install() {
  local pkgs=("$@")
  [[ ${#pkgs[@]} -eq 0 ]] && return 0
  if [[ "$DRY_RUN" == "true" ]]; then
    log "DRY-RUN: 安装依赖：${pkgs[*]}"
    return 0
  fi
  case "$PKG_MGR" in
    apt)
      apt-get update -y || true
      DEBIAN_FRONTEND=noninteractive apt-get install -y "${pkgs[@]}"
      ;;
    dnf) dnf install -y "${pkgs[@]}" ;;
    yum) yum install -y "${pkgs[@]}" ;;
    apk) apk add --no-cache "${pkgs[@]}" ;;
    pacman) pacman -Sy --noconfirm "${pkgs[@]}" ;;
    *) die "未知包管理器：$PKG_MGR" ;;
  esac
}

install_deps() {
  log "安装基础依赖..."
  pkg_install bash curl wget unzip tar openssl ca-certificates
  # qrencode 是可选的，失败不影响主流程
  case "$PKG_MGR" in
    apt) DEBIAN_FRONTEND=noninteractive apt-get install -y qrencode >/dev/null 2>&1 || true ;;
    dnf) dnf install -y qrencode >/dev/null 2>&1 || true ;;
    yum) yum install -y qrencode >/dev/null 2>&1 || true ;;
    apk) apk add --no-cache qrencode >/dev/null 2>&1 || true ;;
    pacman) pacman -Sy --noconfirm qrencode >/dev/null 2>&1 || true ;;
  esac
}

ensure_env() {
  if [[ -z "$OS_ID" ]]; then detect_os; fi
  if [[ -z "$ARCH" ]]; then detect_arch; fi
  if [[ "$DEPS_INSTALLED" != "true" && "$DRY_RUN" != "true" ]]; then
    install_deps
    DEPS_INSTALLED="true"
  fi
}

# 官方 Snell 二进制依赖 glibc 的 /lib64/ld-linux-x86-64.so.2，
# 在 Alpine/musl 上会报 "Not a valid dynamic program"，必须提前拦截。
check_snell_platform() {
  if [[ "$DRY_RUN" == "true" ]]; then
    return 0
  fi
  if [[ -z "$OS_ID" ]]; then detect_os; fi

  local libc=""
  if command_exists ldd; then
    libc="$(ldd --version 2>&1 | head -1 || true)"
  fi

  if [[ "$OS_ID" == "alpine" || "$libc" == *musl* ]]; then
    err "当前系统是 musl（Alpine 等），官方 Snell 服务端依赖 glibc 的 /lib64/ld-linux-x86-64.so.2，无法运行。"
    return 1
  fi
  return 0
}

default_snell_engine() {
  if [[ -z "$OS_ID" ]]; then detect_os; fi
  local libc=""
  if command_exists ldd; then
    libc="$(ldd --version 2>&1 | head -1 || true)"
  fi
  if [[ "$OS_ID" == "alpine" || "$libc" == *musl* ]]; then
    printf 'singbox\n'
  else
    printf 'official\n'
  fi
}

resolve_snell_engine() {
  if [[ -n "$SNELL_ENGINE" ]]; then
    case "$SNELL_ENGINE" in
      official|singbox) ;;
      *) die "--snell-engine 必须是 official 或 singbox，当前：$SNELL_ENGINE" ;;
    esac
    return 0
  fi
  SNELL_ENGINE="$(default_snell_engine)"
}

validate_anytls_security() {
  case "$ANYTLS_SECURITY" in
    tls|reality) ;;
    *) die "--anytls-security 必须是 tls 或 reality，当前：$ANYTLS_SECURITY" ;;
  esac
}

generate_self_signed_cert() {
  local cert="$1" key="$2" cn="$3"
  mkdir -p "$(dirname "$cert")"
  if [[ -s "$cert" && -s "$key" ]]; then
    log "已存在自签证书：$cert"
    return 0
  fi
  if command_exists openssl; then
    log "生成自签证书（CN=${cn}）..."
    openssl req -x509 -newkey rsa:2048 -nodes \
      -keyout "$key" -out "$cert" -days 3650 \
      -subj "/CN=${cn}" >/dev/null 2>&1 || die "生成自签证书失败"
    chmod 600 "$key" 2>/dev/null || true
    return 0
  fi
  if [[ "$DRY_RUN" == "true" ]]; then
    warn "DRY-RUN: 未找到 openssl，写入占位证书（跳过 AnyTLS 配置校验）"
    printf 'dry-run cert\n' > "$cert"
    printf 'dry-run key\n' > "$key"
    ANYTLS_DRY_RUN_DUMMY_CERT="true"
    return 0
  fi
  die "需要 openssl 生成 AnyTLS 自签证书"
}

# ---------------------------------------------------------------------------
# 下载 / 解压
# ---------------------------------------------------------------------------
download() {
  local url="$1"
  local out="$2"
  local -a urls=()

  if [[ "$DRY_RUN" == "true" ]]; then
    log "DRY-RUN: 下载 $url -> $out"
    return 0
  fi

  if [[ "$url" == *github.com* ]]; then
    urls=(
      "$url"
      "https://gh-proxy.com/${url}"
      "https://ghfast.top/${url}"
      "https://ghproxy.net/${url}"
    )
  else
    urls=("$url")
  fi

  local u
  for u in "${urls[@]}"; do
    log "下载：$u"
    if command_exists curl; then
      if curl -fL --connect-timeout 10 --max-time 300 -o "$out" "$u"; then
        [[ -s "$out" ]] && return 0
      fi
    fi
    if command_exists wget; then
      if wget -q --timeout=300 -O "$out" "$u"; then
        [[ -s "$out" ]] && return 0
      fi
    fi
  done
  die "下载失败：$url"
}

extract_zip() {
  local zip="$1"
  local dest="$2"
  mkdir -p "$dest"
  if command_exists unzip; then
    unzip -oq "$zip" -d "$dest"
  elif command_exists python3; then
    python3 -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])' "$zip" "$dest"
  else
    die "缺少 unzip 或 python3，无法解压 $zip"
  fi
}

# ---------------------------------------------------------------------------
# 校验 / 生成
# ---------------------------------------------------------------------------
validate_port() {
  local p="$1"
  [[ "$p" =~ ^[0-9]+$ ]] || return 1
  (( p >= 1 && p <= 65535 )) || return 1
  return 0
}

is_domain() {
  local d="$1"
  [[ "$d" =~ ^([A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,}$ ]]
}

is_ipv4() {
  local ip="$1"
  local IFS=.
  local -a octets
  read -r -a octets <<< "$ip" || return 1
  [[ ${#octets[@]} -eq 4 ]] || return 1
  local o
  for o in "${octets[@]}"; do
    [[ "$o" =~ ^[0-9]{1,3}$ ]] || return 1
    (( o <= 255 )) || return 1
  done
  return 0
}

is_ipv6() {
  [[ "$1" == *:* ]]
}

validate_host() {
  local h="$1"
  is_domain "$h" || is_ipv4 "$h" || is_ipv6 "$h"
}

validate_sni() {
  is_domain "$1"
}

url_encode() {
  local s="$1"
  if command_exists python3; then
    python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))' "$s"
  else
    # 最小化系统未必安装 Python；逐字节编码也能正确处理 base64 secret 中的 + / =。
    local LC_ALL=C i char
    for ((i = 0; i < ${#s}; i++)); do
      char="${s:i:1}"
      case "$char" in
        [a-zA-Z0-9.~_-]) printf '%s' "$char" ;;
        *) printf '%%%02X' "'$char" ;;
      esac
    done
  fi
}

json_escape() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  s="${s//$'\n'/\\n}"
  s="${s//$'\r'/\\r}"
  s="${s//$'\t'/\\t}"
  printf '%s' "$s"
}

format_host_for_url() {
  local h="$1"
  if is_ipv6 "$h"; then
    printf '[%s]\n' "$h"
  else
    printf '%s\n' "$h"
  fi
}

gen_uuid() {
  if [[ -r /proc/sys/kernel/random/uuid ]]; then
    cat /proc/sys/kernel/random/uuid
  elif command_exists xray; then
    "$XRAY_BIN" uuid 2>/dev/null || true
  elif command_exists sing-box; then
    "$SINGBOX_BIN" generate uuid 2>/dev/null || true
  elif command_exists python3; then
    python3 -c 'import uuid; print(uuid.uuid4())'
  else
    die "无法生成 UUID"
  fi
}

gen_psk() {
  if command_exists openssl; then
    openssl rand -base64 32 | tr -d '\n/+=' | cut -c1-32
  elif command_exists od; then
    head -c 32 /dev/urandom | od -An -t x1 | tr -d ' \n' | cut -c1-32
  elif command_exists hexdump; then
    head -c 32 /dev/urandom | hexdump -v -e '/1 "%02x"' | cut -c1-32
  else
    die "无法生成 PSK：缺少 openssl/od/hexdump"
  fi
}

gen_short_id() {
  if command_exists openssl; then
    openssl rand -hex 8
  elif command_exists od; then
    head -c 8 /dev/urandom | od -An -t x1 | tr -d ' \n'
  elif command_exists hexdump; then
    head -c 8 /dev/urandom | hexdump -v -e '/1 "%02x"'
  else
    die "无法生成 shortId：缺少 openssl/od/hexdump"
  fi
}

gen_xray_keypair() {
  local out priv pub
  out="$("$XRAY_BIN" x25519 2>/dev/null || true)"
  priv="$(printf '%s\n' "$out" | grep -iE 'private' | head -1 | sed 's/^[^:]*:[[:space:]]*//' || true)"
  pub="$(printf '%s\n' "$out" | grep -iE 'public|password' | head -1 | sed 's/^[^:]*:[[:space:]]*//' || true)"

  if [[ -z "$priv" ]]; then
    die "无法生成 Xray Reality 私钥"
  fi
  if [[ -z "$pub" ]]; then
    out="$("$XRAY_BIN" x25519 -i "$priv" 2>/dev/null || true)"
    pub="$(printf '%s\n' "$out" | grep -iE 'public|password' | head -1 | sed 's/^[^:]*:[[:space:]]*//' || true)"
  fi
  if [[ -z "$pub" ]]; then
    die "无法生成 Xray Reality 公钥"
  fi
  printf '%s|%s\n' "$priv" "$pub"
}

gen_singbox_keypair() {
  local out priv pub
  out="$("$SINGBOX_BIN" generate reality-keypair 2>/dev/null || true)"
  priv="$(printf '%s\n' "$out" | grep -iE 'private' | head -1 | sed 's/^[^:]*:[[:space:]]*//' || true)"
  pub="$(printf '%s\n' "$out" | grep -iE 'public' | head -1 | sed 's/^[^:]*:[[:space:]]*//' || true)"
  if [[ -z "$priv" || -z "$pub" ]]; then
    die "无法生成 sing-box Reality 密钥"
  fi
  printf '%s|%s\n' "$priv" "$pub"
}

# ---------------------------------------------------------------------------
# 端口 / 防火墙
# ---------------------------------------------------------------------------
port_in_use() {
  local port="$1"
  if command_exists ss; then
    ss -ltn 2>/dev/null | awk 'NR>1 {print $4}' | grep -qE "[:.]${port}$" && return 0
  fi
  if command_exists netstat; then
    netstat -ltn 2>/dev/null | awk 'NR>1 {print $4}' | grep -qE "[:.]${port}$" && return 0
  fi
  if command_exists lsof; then
    lsof -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1 && return 0
  fi
  return 1
}

port_in_use_udp() {
  local port="$1"
  if command_exists ss; then
    ss -lun 2>/dev/null | awk 'NR>1 {print $4}' | grep -qE "[:.]${port}$" && return 0
  fi
  if command_exists netstat; then
    netstat -lun 2>/dev/null | awk 'NR>1 {print $4}' | grep -qE "[:.]${port}$" && return 0
  fi
  if command_exists lsof; then
    lsof -iUDP:"$port" >/dev/null 2>&1 && return 0
  fi
  return 1
}

# 列出监听指定端口的 PID（每行一个；查不到则无输出）
port_holder_pids() {
  local port="$1" proto="${2:-tcp}" out="" pids=""

  if command_exists ss; then
    if [[ "$proto" == "udp" ]]; then
      out="$(ss -lunp 2>/dev/null || true)"
    else
      out="$(ss -ltnp 2>/dev/null || true)"
    fi
    if [[ -n "$out" ]]; then
      pids="$(printf '%s\n' "$out" \
        | awk -v port="$port" 'NR>1 && $4 ~ ("[:.]" port "$") {print}' \
        | grep -oE 'pid=[0-9]+' | cut -d= -f2 | sort -u || true)"
      printf '%s\n' "$pids" | sed '/^$/d'
      return 0
    fi
  fi

  if command_exists netstat; then
    if [[ "$proto" == "udp" ]]; then
      out="$(netstat -lunp 2>/dev/null || true)"
    else
      out="$(netstat -ltnp 2>/dev/null || true)"
    fi
    if [[ -n "$out" ]]; then
      pids="$(printf '%s\n' "$out" \
        | awk -v port="$port" 'NR>1 && $4 ~ ("[:.]" port "$") {print}' \
        | grep -oE '[0-9]+/' | cut -d/ -f1 | sort -u || true)"
      printf '%s\n' "$pids" | sed '/^$/d'
      return 0
    fi
  fi

  if command_exists lsof; then
    if [[ "$proto" == "udp" ]]; then
      lsof -iUDP:"$port" -t 2>/dev/null | sort -u || true
    else
      lsof -iTCP:"$port" -sTCP:LISTEN -t 2>/dev/null | sort -u || true
    fi
  fi
  return 0
}

# 取 PID 所属的 systemd 单元名（如 sing-box.service）；取不到输出空
unit_of_pid() {
  local pid="$1" unit=""
  if [[ -r "/proc/${pid}/cgroup" ]]; then
    unit="$(grep -oE '[^/]+\.service' "/proc/${pid}/cgroup" 2>/dev/null | head -n1 || true)"
  fi
  if [[ -z "$unit" ]]; then
    unit="$(ps -o unit= -p "$pid" 2>/dev/null | tr -d '[:space:]' || true)"
    if [[ "$unit" == "-" ]]; then
      unit=""
    fi
  fi
  printf '%s' "$unit"
}

# 端口占用者描述，例如 "sing-box(sing-box.service, pid 1234)"；查不到输出空
port_holder_desc() {
  local port="$1" proto="${2:-tcp}" pid comm unit desc=""
  while IFS= read -r pid; do
    [[ -n "$pid" && "$pid" != "0" ]] || continue
    comm="$(ps -o comm= -p "$pid" 2>/dev/null | tr -d '[:space:]' || true)"
    unit="$(unit_of_pid "$pid")"
    if [[ -n "$desc" ]]; then
      desc+="、"
    fi
    if [[ -n "$unit" ]]; then
      desc+="${comm:-未知进程}(${unit}, pid ${pid})"
    else
      desc+="${comm:-未知进程}(pid ${pid})"
    fi
  done < <(port_holder_pids "$port" "$proto")
  printf '%s' "$desc"
}

# 生成释放端口的命令建议（systemd / OpenRC）；查不到输出空
port_holder_stop_hint() {
  local port="$1" proto="${2:-tcp}" pid unit
  while IFS= read -r pid; do
    [[ -n "$pid" && "$pid" != "0" ]] || continue
    unit="$(unit_of_pid "$pid")"
    [[ -n "$unit" ]] || continue
    if [[ "$INIT_SYSTEM" == "openrc" ]]; then
      printf 'rc-service %s stop' "${unit%.service}"
    else
      printf 'systemctl stop %s' "${unit%.service}"
    fi
    return 0
  done < <(port_holder_pids "$port" "$proto")
  printf ''
}

# 端口是否被"本次部署将要接管/停止的同名服务"占用：
# 同名服务会被本脚本重写并重启（例如重装，或 incudal 等面板预装的 sing-box），
# 部署过程本身会释放该端口，因此不算冲突。
port_held_by_service() {
  local port="$1" proto="${2:-tcp}" svc="" pid unit pf pidfile_pid
  shift 2
  for svc in "$@"; do
    [[ -n "$svc" ]] || continue
    while IFS= read -r pid; do
      [[ -n "$pid" && "$pid" != "0" ]] || continue
      unit="$(unit_of_pid "$pid")"
      if [[ "${unit%.service}" == "$svc" ]]; then
        return 0
      fi
    done < <(port_holder_pids "$port" "$proto")

    # 无 systemd（OpenRC / 容器）时用 pidfile 兜底
    for pf in "/run/${svc}.pid" "/var/run/${svc}.pid"; do
      [[ -r "$pf" ]] || continue
      pidfile_pid="$(tr -dc '0-9' < "$pf" 2>/dev/null || true)"
      [[ -n "$pidfile_pid" ]] || continue
      if port_holder_pids "$port" "$proto" | grep -qx "$pidfile_pid"; then
        return 0
      fi
    done
  done
  return 1
}

# 端口占用检查。第 3 个及以后的参数是"本次部署会接管/停止的服务名"，
# 命中时只记一条日志，不再提示占用。
ensure_port_available() {
  local port="$1"
  local label="$2"
  shift 2
  validate_port "$port" || die "${label}端口无效：$port"

  # dry-run 只生成配置，不检查真实端口占用
  if [[ "$DRY_RUN" == "true" ]]; then
    return 0
  fi

  if port_in_use "$port"; then
    local holder hint
    holder="$(port_holder_desc "$port" tcp)"

    if port_held_by_service "$port" tcp "$@"; then
      log "${label}端口 $port 由 ${holder:-$*} 占用，本次部署会接管该服务，跳过占用提示。"
      return 0
    fi

    if [[ "$FORCE" == "true" ]]; then
      warn "${label}端口 $port 已被占用（${holder:-占用者未知}），但 --force 已指定，继续。"
    elif [[ "$NON_INTERACTIVE" == "true" ]]; then
      die "${label}端口 $port 已被占用（${holder:-占用者未知}）。"
    else
      warn "${label}端口 $port 已被占用（${holder:-占用者未知}）。"
      hint="$(port_holder_stop_hint "$port" tcp)"
      if [[ -n "$hint" ]]; then
        log "如需释放端口：${hint}；或改用其它端口，加 --force 可跳过本次询问。"
      fi
      local ans
      read -r -p "是否仍要继续？[y/N]: " ans || true
      [[ "$ans" =~ ^[Yy]$ ]] || die "已取消。"
    fi
  fi
}

ensure_udp_port_available() {
  local port="$1"
  local label="$2"
  shift 2
  validate_port "$port" || die "${label}端口无效：$port"

  if [[ "$DRY_RUN" == "true" ]]; then
    return 0
  fi

  if port_in_use_udp "$port"; then
    local holder hint
    holder="$(port_holder_desc "$port" udp)"

    if port_held_by_service "$port" udp "$@"; then
      log "${label} UDP 端口 $port 由 ${holder:-$*} 占用，本次部署会接管该服务，跳过占用提示。"
      return 0
    fi

    if [[ "$FORCE" == "true" ]]; then
      warn "${label} UDP 端口 $port 已被占用（${holder:-占用者未知}），但 --force 已指定，继续。"
    elif [[ "$NON_INTERACTIVE" == "true" ]]; then
      die "${label} UDP 端口 $port 已被占用（${holder:-占用者未知}）。"
    else
      warn "${label} UDP 端口 $port 已被占用（${holder:-占用者未知}）。"
      hint="$(port_holder_stop_hint "$port" udp)"
      if [[ -n "$hint" ]]; then
        log "如需释放端口：${hint}；或改用其它端口，加 --force 可跳过本次询问。"
      fi
      local ans
      read -r -p "是否仍要继续？[y/N]: " ans || true
      [[ "$ans" =~ ^[Yy]$ ]] || die "已取消。"
    fi
  fi
}

open_firewall_port() {
  local port="$1"
  local proto="${2:-tcp}"

  if [[ "$NO_FIREWALL" == "true" ]]; then
    return 0
  fi
  if [[ "$DRY_RUN" == "true" ]]; then
    log "DRY-RUN: 放行端口 ${port}/${proto}"
    return 0
  fi

  if command_exists ufw && ufw status 2>/dev/null | grep -q "Status: active"; then
    ufw allow "${port}/${proto}" >/dev/null 2>&1 || true
  fi
  if command_exists firewall-cmd && firewall-cmd --state >/dev/null 2>&1; then
    firewall-cmd --permanent --add-port="${port}/${proto}" >/dev/null 2>&1 || true
    firewall-cmd --reload >/dev/null 2>&1 || true
  fi
  if command_exists iptables; then
    iptables -C INPUT -p "$proto" --dport "$port" -j ACCEPT >/dev/null 2>&1 \
      || iptables -I INPUT -p "$proto" --dport "$port" -j ACCEPT >/dev/null 2>&1 \
      || true
  fi
}

# ---------------------------------------------------------------------------
# systemd / OpenRC 服务管理
# ---------------------------------------------------------------------------
write_file() {
  local path="$1"
  mkdir -p "$(dirname "$path")"
  cat > "$path"
}

init_reload() {
  if [[ "$DRY_RUN" == "true" ]]; then
    return 0
  fi
  case "$INIT_SYSTEM" in
    systemd)
      if ! command_exists systemctl; then
        die "未检测到 systemctl，无法使用 systemd 管理服务"
      fi
      systemctl daemon-reload
      ;;
    openrc)
      # OpenRC 不需要 daemon-reload
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

service_enable_start() {
  local svc="$1"
  if [[ "$DRY_RUN" == "true" ]]; then
    case "$INIT_SYSTEM" in
      openrc) log "DRY-RUN: rc-update add ${svc} default && rc-service ${svc} restart" ;;
      *)      log "DRY-RUN: systemctl enable --now ${svc}" ;;
    esac
    return 0
  fi

  case "$INIT_SYSTEM" in
    systemd)
      init_reload
      systemctl enable "$svc" >/dev/null 2>&1 || true
      systemctl restart "$svc"
      sleep 1
      if ! systemctl is-active --quiet "$svc"; then
        systemctl status "$svc" --no-pager -l || true
        die "$svc 启动失败"
      fi
      ;;
    openrc)
      rc-update add "$svc" default >/dev/null 2>&1 || true
      rc-service "$svc" restart
      sleep 1
      if ! rc-service "$svc" status >/dev/null 2>&1; then
        rc-service "$svc" status || true
        die "$svc 启动失败"
      fi
      ;;
    *)
      die "未检测到 systemd 或 OpenRC，无法启动 $svc"
      ;;
  esac
  log "$svc 已启动"
}

service_stop_disable() {
  local svc="$1"
  if [[ "$DRY_RUN" == "true" ]]; then
    return 0
  fi
  case "$INIT_SYSTEM" in
    systemd)
      systemctl stop "$svc" >/dev/null 2>&1 || true
      systemctl disable "$svc" >/dev/null 2>&1 || true
      ;;
    openrc)
      rc-service "$svc" stop >/dev/null 2>&1 || true
      rc-update del "$svc" default >/dev/null 2>&1 || true
      ;;
  esac
}

# ---------------------------------------------------------------------------
# 配置持久化
# ---------------------------------------------------------------------------
save_config() {
  mkdir -p "$CONFIG_DIR"
  {
    echo "# node-deploy configuration"
    echo "# generated at $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    printf 'MODE=%q\n' "$MODE"
    printf 'NODE_ADDRESS=%q\n' "$NODE_ADDRESS"
    printf 'CORE=%q\n' "$CORE"
    printf 'VLESS_PORT=%q\n' "$VLESS_PORT"
    printf 'VLESS_SNI=%q\n' "$VLESS_SNI"
    printf 'VLESS_DEST_PORT=%q\n' "$VLESS_DEST_PORT"
    printf 'VLESS_UUID=%q\n' "$VLESS_UUID"
    printf 'VLESS_PRIVATE_KEY=%q\n' "$VLESS_PRIVATE_KEY"
    printf 'VLESS_PUBLIC_KEY=%q\n' "$VLESS_PUBLIC_KEY"
    printf 'VLESS_SHORT_ID=%q\n' "$VLESS_SHORT_ID"
    printf 'VLESS_FLOW=%q\n' "$VLESS_FLOW"
    printf 'SNELL_PORT=%q\n' "$SNELL_PORT"
    printf 'SNELL_DOMAIN=%q\n' "$SNELL_DOMAIN"
    printf 'SNELL_PSK=%q\n' "$SNELL_PSK"
    printf 'SNELL_OBFS=%q\n' "$SNELL_OBFS"
    printf 'SNELL_VERSION=%q\n' "$SNELL_VERSION"
    printf 'SNELL_IPV6=%q\n' "$SNELL_IPV6"
    printf 'SNELL_ENGINE=%q\n' "$SNELL_ENGINE"
    printf 'ANYTLS_PORT=%q\n' "$ANYTLS_PORT"
    printf 'ANYTLS_SNI=%q\n' "$ANYTLS_SNI"
    printf 'ANYTLS_DEST_PORT=%q\n' "$ANYTLS_DEST_PORT"
    printf 'ANYTLS_PASSWORD=%q\n' "$ANYTLS_PASSWORD"
    printf 'ANYTLS_USER=%q\n' "$ANYTLS_USER"
    printf 'ANYTLS_SECURITY=%q\n' "$ANYTLS_SECURITY"
    printf 'ANYTLS_PRIVATE_KEY=%q\n' "$ANYTLS_PRIVATE_KEY"
    printf 'ANYTLS_PUBLIC_KEY=%q\n' "$ANYTLS_PUBLIC_KEY"
    printf 'ANYTLS_SHORT_ID=%q\n' "$ANYTLS_SHORT_ID"
    printf 'NOWHERE_PORT=%q\n' "$NOWHERE_PORT"
    printf 'NOWHERE_KEY=%q\n' "$NOWHERE_KEY"
    printf 'NOWHERE_TLS=%q\n' "$NOWHERE_TLS"
    printf 'NOWHERE_CRT=%q\n' "$NOWHERE_CRT"
    printf 'NOWHERE_TLS_KEY=%q\n' "$NOWHERE_TLS_KEY"
    printf 'NOWHERE_MORPH=%q\n' "$NOWHERE_MORPH"
    printf 'NOWHERE_CLIENT=%q\n' "$NOWHERE_CLIENT"
    printf 'NOWHERE_VERSION=%q\n' "$NOWHERE_VERSION"
    printf 'NOWHERE_LISTEN_HOST=%q\n' "$NOWHERE_LISTEN_HOST"
    printf 'NOWHERE_PUBLIC_HOST=%q\n' "$NOWHERE_PUBLIC_HOST"
    printf 'NOWHERE_PORTAL=%q\n' "$NOWHERE_PORTAL"
    printf 'NOWHERE_RATE=%q\n' "$NOWHERE_RATE"
    printf 'NOWHERE_ETAR=%q\n' "$NOWHERE_ETAR"
    printf 'NOWHERE_LOG=%q\n' "$NOWHERE_LOG"
    printf 'SOCKS_PORT=%q\n' "$SOCKS_PORT"
    printf 'SOCKS_USER=%q\n' "$SOCKS_USER"
    printf 'SOCKS_PASS=%q\n' "$SOCKS_PASS"
    printf 'SOCKS_LISTEN=%q\n' "$SOCKS_LISTEN"
    printf 'SOCKS_UDP=%q\n' "$SOCKS_UDP"
    printf 'SOCKS_NO_AUTH=%q\n' "$SOCKS_NO_AUTH"
    printf 'MTG_PORT=%q\n' "$MTG_PORT"
    printf 'MTG_SECRET=%q\n' "$MTG_SECRET"
    printf 'MTG_FAKETLS_DOMAIN=%q\n' "$MTG_FAKETLS_DOMAIN"
    printf 'MTG_CONCURRENCY=%q\n' "$MTG_CONCURRENCY"
    printf 'MTG_VERSION=%q\n' "$MTG_VERSION"
    printf 'TSUBASA_PORT=%q\n' "$TSUBASA_PORT"
    printf 'TSUBASA_PASSWORD=%q\n' "$TSUBASA_PASSWORD"
    printf 'TSUBASA_TUN_ADDR=%q\n' "$TSUBASA_TUN_ADDR"
    printf 'TSUBASA_VERSION=%q\n' "$TSUBASA_VERSION"
  } > "$CONFIG_FILE"
  chmod 600 "$CONFIG_FILE" 2>/dev/null || true
}

load_config() {
  if [[ -f "$CONFIG_FILE" ]]; then
    # shellcheck disable=SC1090
    . "$CONFIG_FILE"
    return 0
  fi
  return 1
}

# ---------------------------------------------------------------------------
# Xray
# ---------------------------------------------------------------------------
install_xray() {
  if [[ -x "$XRAY_BIN" ]]; then
    log "已存在 Xray：$XRAY_BIN"
    return 0
  fi
  if [[ "$DRY_RUN" == "true" ]]; then
    log "DRY-RUN: 跳过下载 Xray"
    return 0
  fi

  log "安装 Xray-core..."
  local tmp url
  tmp="$(mktemp -d)"
  url="https://github.com/XTLS/Xray-core/releases/latest/download/${XRAY_ASSET}"
  download "$url" "${tmp}/xray.zip"
  extract_zip "${tmp}/xray.zip" "${tmp}"
  local bin
  bin="$(find "$tmp" -type f -name xray -print -quit)"
  [[ -n "$bin" ]] || die "Xray 解压失败"
  install -m 0755 "$bin" "$XRAY_BIN"
  rm -rf "$tmp"
  log "Xray 版本：$("$XRAY_BIN" version 2>/dev/null | head -1 || true)"
}

configure_xray() {
  log "生成 Xray 配置..."
  write_file "$XRAY_CONFIG" <<EOF
{
  "log": {
    "loglevel": "warning",
    "access": "none"
  },
  "inbounds": [
    {
      "tag": "vless-reality",
      "listen": "0.0.0.0",
      "port": ${VLESS_PORT},
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "${VLESS_UUID}",
            "flow": "${VLESS_FLOW}",
            "email": "node-deploy"
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "tcp",
        "security": "reality",
        "realitySettings": {
          "show": false,
          "dest": "${VLESS_SNI}:${VLESS_DEST_PORT}",
          "xver": 0,
          "serverNames": [
            "${VLESS_SNI}"
          ],
          "privateKey": "${VLESS_PRIVATE_KEY}",
          "shortIds": [
            "${VLESS_SHORT_ID}"
          ]
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": ["http", "tls", "quic"]
      }
    }
  ],
  "outbounds": [
    {
      "protocol": "freedom",
      "tag": "direct"
    }
  ]
}
EOF

  if [[ -x "$XRAY_BIN" ]]; then
    if ! "$XRAY_BIN" run -test -config "$XRAY_CONFIG" >/dev/null 2>&1; then
      "$XRAY_BIN" run -test -config "$XRAY_CONFIG" || die "Xray 配置校验失败"
    fi
    log "Xray 配置校验通过"
  else
    warn "未找到 Xray 可执行文件，跳过配置校验"
  fi
}

write_xray_service() {
  if [[ "$INIT_SYSTEM" == "openrc" ]]; then
    write_file "$XRAY_SERVICE" <<EOF
#!/sbin/openrc-run
name="xray"
description="Xray Service"
command="${XRAY_BIN}"
command_args="run -config ${XRAY_CONFIG}"
pidfile="/run/xray.pid"
command_background="yes"
output_log="/var/log/xray.log"
error_log="/var/log/xray.err"
supervisor=supervise-daemon
supervise_daemon_args="--respawn-max 0 --respawn-delay 5"

depend() {
    need net
    after firewall
}

start_pre() {
    checkpath --directory --mode 0755 /var/log
    checkpath --directory --mode 0755 /run
}
EOF
    chmod +x "$XRAY_SERVICE" 2>/dev/null || true
    return 0
  fi

  write_file "$XRAY_SERVICE" <<EOF
[Unit]
Description=Xray Service
Documentation=https://github.com/XTLS/Xray-core
After=network.target nss-lookup.target

[Service]
Type=simple
User=root
ExecStart=${XRAY_BIN} run -config ${XRAY_CONFIG}
Restart=on-failure
RestartSec=3
LimitNOFILE=1000000

[Install]
WantedBy=multi-user.target
EOF
}

# ---------------------------------------------------------------------------
# sing-box
# ---------------------------------------------------------------------------
get_latest_singbox_version() {
  local tag=""
  if command_exists curl; then
    tag="$(curl -fsSL --connect-timeout 10 --max-time 20 \
      'https://api.github.com/repos/SagerNet/sing-box/releases/latest' 2>/dev/null \
      | grep -m1 '"tag_name"' \
      | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/' || true)"
  fi
  if [[ -z "$tag" ]] && command_exists curl; then
    tag="$(curl -fsSL --connect-timeout 10 --max-time 20 \
      'https://gh-proxy.com/https://api.github.com/repos/SagerNet/sing-box/releases/latest' 2>/dev/null \
      | grep -m1 '"tag_name"' \
      | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/' || true)"
  fi
  tag="${tag#v}"
  if [[ -z "$tag" ]]; then
    tag="$SINGBOX_VERSION_FALLBACK"
  fi
  printf '%s\n' "$tag"
}

install_singbox() {
  if [[ -x "$SINGBOX_BIN" ]]; then
    log "已存在 sing-box：$SINGBOX_BIN"
    return 0
  fi
  if [[ "$DRY_RUN" == "true" ]]; then
    log "DRY-RUN: 跳过下载 sing-box"
    return 0
  fi

  log "安装 sing-box..."
  local version tmp url
  version="${SINGBOX_VERSION:-}"
  if [[ -z "$version" || "$version" == "latest" ]]; then
    version="$(get_latest_singbox_version)"
  fi
  version="${version#v}"

  tmp="$(mktemp -d)"
  local suffix=""
  if [[ "$OS_ID" == "alpine" ]]; then
    suffix="-musl"
  fi
  url="https://github.com/SagerNet/sing-box/releases/download/v${version}/sing-box-${version}-linux-${SINGBOX_ARCH}${suffix}.tar.gz"
  download "$url" "${tmp}/sing-box.tar.gz"
  tar -xzf "${tmp}/sing-box.tar.gz" -C "$tmp"
  local bin
  bin="$(find "$tmp" -type f -name sing-box -print -quit)"
  [[ -n "$bin" ]] || die "sing-box 解压失败"
  install -m 0755 "$bin" "$SINGBOX_BIN"
  rm -rf "$tmp"
  log "sing-box 版本：$("$SINGBOX_BIN" version 2>/dev/null | head -1 || true)"
}

configure_singbox() {
  log "生成 sing-box 配置..."
  write_file "$SINGBOX_CONFIG" <<EOF
{
  "log": {
    "level": "warn",
    "timestamp": true
  },
  "inbounds": [
    {
      "type": "vless",
      "tag": "vless-reality",
      "listen": "0.0.0.0",
      "listen_port": ${VLESS_PORT},
      "users": [
        {
          "name": "node-deploy",
          "uuid": "${VLESS_UUID}",
          "flow": "${VLESS_FLOW}"
        }
      ],
      "tls": {
        "enabled": true,
        "server_name": "${VLESS_SNI}",
        "reality": {
          "enabled": true,
          "handshake": {
            "server": "${VLESS_SNI}",
            "server_port": ${VLESS_DEST_PORT}
          },
          "private_key": "${VLESS_PRIVATE_KEY}",
          "short_id": [
            "${VLESS_SHORT_ID}"
          ]
        }
      }
    }
  ],
  "outbounds": [
    {
      "type": "direct",
      "tag": "direct"
    }
  ]
}
EOF

  if [[ -x "$SINGBOX_BIN" ]]; then
    if ! "$SINGBOX_BIN" check -c "$SINGBOX_CONFIG" >/dev/null 2>&1; then
      "$SINGBOX_BIN" check -c "$SINGBOX_CONFIG" || die "sing-box 配置校验失败"
    fi
    log "sing-box 配置校验通过"
  else
    warn "未找到 sing-box 可执行文件，跳过配置校验"
  fi
}

write_singbox_service() {
  if [[ "$INIT_SYSTEM" == "openrc" ]]; then
    write_file "$SINGBOX_SERVICE" <<EOF
#!/sbin/openrc-run
name="sing-box"
description="sing-box service"
command="${SINGBOX_BIN}"
command_args="run -c ${SINGBOX_CONFIG}"
pidfile="/run/sing-box.pid"
command_background="yes"
output_log="/var/log/sing-box.log"
error_log="/var/log/sing-box.err"
supervisor=supervise-daemon
supervise_daemon_args="--respawn-max 0 --respawn-delay 5"

depend() {
    need net
    after firewall
}

start_pre() {
    checkpath --directory --mode 0755 /var/log
    checkpath --directory --mode 0755 /run
}
EOF
    chmod +x "$SINGBOX_SERVICE" 2>/dev/null || true
    return 0
  fi

  write_file "$SINGBOX_SERVICE" <<EOF
[Unit]
Description=sing-box service
Documentation=https://sing-box.sagernet.org
After=network.target nss-lookup.target

[Service]
Type=simple
User=root
ExecStart=${SINGBOX_BIN} run -c ${SINGBOX_CONFIG}
Restart=on-failure
RestartSec=3
LimitNOFILE=1000000

[Install]
WantedBy=multi-user.target
EOF
}

# 通用的 sing-box 辅助服务（Snell / AnyTLS 各跑一个独立进程）
write_singbox_aux_service() {
  local svc_name="$1"
  local svc_config="$2"
  local svc_file="$3"
  local pidfile="/run/${svc_name}.pid"
  local out_log="/var/log/${svc_name}.log"
  local err_log="/var/log/${svc_name}.err"

  if [[ "$INIT_SYSTEM" == "openrc" ]]; then
    write_file "$svc_file" <<EOF
#!/sbin/openrc-run
name="${svc_name}"
description="${svc_name} service"
command="${SINGBOX_BIN}"
command_args="run -c ${svc_config}"
pidfile="${pidfile}"
command_background="yes"
output_log="${out_log}"
error_log="${err_log}"
supervisor=supervise-daemon
supervise_daemon_args="--respawn-max 0 --respawn-delay 5"

depend() {
    need net
    after firewall
}

start_pre() {
    checkpath --directory --mode 0755 /var/log
    checkpath --directory --mode 0755 /run
}
EOF
    chmod +x "$svc_file" 2>/dev/null || true
    return 0
  fi

  write_file "$svc_file" <<EOF
[Unit]
Description=${svc_name} service
Documentation=https://sing-box.sagernet.org
After=network.target nss-lookup.target

[Service]
Type=simple
User=root
ExecStart=${SINGBOX_BIN} run -c ${svc_config}
Restart=on-failure
RestartSec=3
LimitNOFILE=1000000

[Install]
WantedBy=multi-user.target
EOF
}

# ---------------------------------------------------------------------------
# Snell
# ---------------------------------------------------------------------------
install_snell() {
  if [[ -x "$SNELL_BIN" ]]; then
    log "已存在 snell-server：$SNELL_BIN"
    return 0
  fi
  if [[ "$DRY_RUN" == "true" ]]; then
    log "DRY-RUN: 跳过下载 snell-server"
    return 0
  fi
  if [[ -z "$SNELL_ARCH" ]]; then
    die "Snell 官方服务端不支持当前架构：$ARCH_RAW"
  fi

  log "安装 snell-server v${SNELL_VERSION}..."
  local tmp url
  tmp="$(mktemp -d)"
  url="https://dl.nssurge.com/snell/snell-server-v${SNELL_VERSION}-linux-${SNELL_ARCH}.zip"
  download "$url" "${tmp}/snell.zip"
  extract_zip "${tmp}/snell.zip" "${tmp}"
  local bin
  bin="$(find "$tmp" -type f -name 'snell-server*' -print -quit)"
  [[ -n "$bin" ]] || die "Snell 解压失败"
  install -m 0755 "$bin" "$SNELL_BIN"
  rm -rf "$tmp"
  log "Snell 版本：$("$SNELL_BIN" -v 2>&1 | head -1 || true)"
}

configure_snell() {
  log "生成 Snell 配置..."
  mkdir -p "$(dirname "$SNELL_CONFIG")"
  {
    echo "[snell-server]"
    echo "listen = 0.0.0.0:${SNELL_PORT}"
    echo "psk = ${SNELL_PSK}"
    echo "ipv6 = ${SNELL_IPV6}"
    case "$SNELL_OBFS" in
      tls)
        echo "obfs = tls"
        [[ -n "$SNELL_DOMAIN" ]] && echo "obfs-host = ${SNELL_DOMAIN}"
        ;;
      http)
        echo "obfs = http"
        [[ -n "$SNELL_DOMAIN" ]] && echo "obfs-host = ${SNELL_DOMAIN}"
        ;;
      none|"")
        : # 不写 obfs，即不混淆
        ;;
      *)
        die "不支持的 Snell obfs：${SNELL_OBFS}（可选 tls/http/none）"
        ;;
    esac
  } > "$SNELL_CONFIG"
  chmod 600 "$SNELL_CONFIG" 2>/dev/null || true

  if [[ -x "$SNELL_BIN" ]]; then
    local logfile
    logfile="$(mktemp)"
    timeout 2 "$SNELL_BIN" -c "$SNELL_CONFIG" >"$logfile" 2>&1 || true
    if ! grep -q "Start snell server" "$logfile"; then
      cat "$logfile" >&2
      rm -f "$logfile"
      die "Snell 配置校验失败"
    fi
    rm -f "$logfile"
    log "Snell 配置校验通过"
  else
    warn "未找到 snell-server 可执行文件，跳过配置校验"
  fi
}

write_snell_service() {
  if [[ "$INIT_SYSTEM" == "openrc" ]]; then
    write_file "$SNELL_SERVICE" <<EOF
#!/sbin/openrc-run
name="snell"
description="Snell Proxy Service"
command="${SNELL_BIN}"
command_args="-c ${SNELL_CONFIG}"
pidfile="/run/snell.pid"
command_background="yes"
output_log="/var/log/snell.log"
error_log="/var/log/snell.err"
supervisor=supervise-daemon
supervise_daemon_args="--respawn-max 0 --respawn-delay 5"

depend() {
    need net
    after firewall
}

start_pre() {
    checkpath --directory --mode 0755 /var/log
    checkpath --directory --mode 0755 /run
}
EOF
    chmod +x "$SNELL_SERVICE" 2>/dev/null || true
    return 0
  fi

  write_file "$SNELL_SERVICE" <<EOF
[Unit]
Description=Snell Proxy Service
After=network.target

[Service]
Type=simple
User=root
ExecStart=${SNELL_BIN} -c ${SNELL_CONFIG}
Restart=always
RestartSec=3
LimitNOFILE=32768

[Install]
WantedBy=multi-user.target
EOF
}

# ---------------------------------------------------------------------------
# sing-box Snell / AnyTLS
# ---------------------------------------------------------------------------
configure_snell_singbox() {
  log "生成 sing-box Snell 配置..."
  local listen_host="0.0.0.0"
  [[ "$SNELL_IPV6" == "true" ]] && listen_host="::"

  local version_line mode_line
  if [[ "$SNELL_VERSION" == 6* ]]; then
    version_line='"version": 6'
    mode_line='"mode": "default"'
  else
    version_line='"version": 5'
    case "$SNELL_OBFS" in
      http) mode_line='"obfs_mode": "http"' ;;
      none) mode_line='"obfs_mode": "none"' ;;
      *) die "sing-box Snell 不支持 obfs=${SNELL_OBFS}，请使用 http/none" ;;
    esac
  fi

  write_file "$SNELL_SINGBOX_CONFIG" <<EOF
{
  "log": {
    "level": "warn",
    "timestamp": true
  },
  "inbounds": [
    {
      "type": "snell",
      "tag": "snell-in",
      "listen": "${listen_host}",
      "listen_port": ${SNELL_PORT},
      ${version_line},
      "psk": "${SNELL_PSK}",
      ${mode_line}
    }
  ],
  "outbounds": [
    {
      "type": "direct",
      "tag": "direct"
    }
  ]
}
EOF

  if [[ -x "$SINGBOX_BIN" ]]; then
    if ! "$SINGBOX_BIN" check -c "$SNELL_SINGBOX_CONFIG" >/dev/null 2>&1; then
      "$SINGBOX_BIN" check -c "$SNELL_SINGBOX_CONFIG" || die "sing-box Snell 配置校验失败"
    fi
    log "sing-box Snell 配置校验通过"
  else
    warn "未找到 sing-box 可执行文件，跳过配置校验"
  fi
}

write_snell_singbox_service() {
  write_singbox_aux_service "sing-box-snell" "$SNELL_SINGBOX_CONFIG" "$SNELL_SINGBOX_SERVICE"
}

configure_anytls() {
  log "生成 AnyTLS 配置..."
  validate_anytls_security

  local tls_json
  if [[ "$ANYTLS_SECURITY" == "reality" ]]; then
    tls_json=$(cat <<EOF
      "tls": {
        "enabled": true,
        "server_name": "${ANYTLS_SNI}",
        "reality": {
          "enabled": true,
          "handshake": {
            "server": "${ANYTLS_SNI}",
            "server_port": ${ANYTLS_DEST_PORT}
          },
          "private_key": "${ANYTLS_PRIVATE_KEY}",
          "short_id": [
            "${ANYTLS_SHORT_ID}"
          ]
        }
      }
EOF
)
  else
    generate_self_signed_cert "$ANYTLS_CERT" "$ANYTLS_KEY" "$ANYTLS_SNI"
    tls_json=$(cat <<EOF
      "tls": {
        "enabled": true,
        "server_name": "${ANYTLS_SNI}",
        "certificate_path": "${ANYTLS_CERT}",
        "key_path": "${ANYTLS_KEY}"
      }
EOF
)
  fi

  write_file "$ANYTLS_CONFIG" <<EOF
{
  "log": {
    "level": "warn",
    "timestamp": true
  },
  "inbounds": [
    {
      "type": "anytls",
      "tag": "anytls-in",
      "listen": "0.0.0.0",
      "listen_port": ${ANYTLS_PORT},
      "users": [
        {
          "name": "${ANYTLS_USER}",
          "password": "${ANYTLS_PASSWORD}"
        }
      ],
      "padding_scheme": [],
${tls_json}
    }
  ],
  "outbounds": [
    {
      "type": "direct",
      "tag": "direct"
    }
  ]
}
EOF

  if [[ -x "$SINGBOX_BIN" && "$ANYTLS_DRY_RUN_DUMMY_CERT" != "true" ]]; then
    if ! "$SINGBOX_BIN" check -c "$ANYTLS_CONFIG" >/dev/null 2>&1; then
      "$SINGBOX_BIN" check -c "$ANYTLS_CONFIG" || die "sing-box AnyTLS 配置校验失败"
    fi
    log "sing-box AnyTLS 配置校验通过"
  elif [[ "$ANYTLS_DRY_RUN_DUMMY_CERT" == "true" ]]; then
    warn "DRY-RUN: 跳过 AnyTLS 配置校验（使用占位证书）"
  else
    warn "未找到 sing-box 可执行文件，跳过配置校验"
  fi
}

write_anytls_service() {
  write_singbox_aux_service "sing-box-anytls" "$ANYTLS_CONFIG" "$ANYTLS_SERVICE"
}

# ---------------------------------------------------------------------------
# Nowhere
# ---------------------------------------------------------------------------
detect_nowhere_arch() {
  case "$ARCH_RAW" in
    x86_64|amd64) printf 'x86_64\n' ;;
    aarch64|arm64) printf 'aarch64\n' ;;
    *) die "Nowhere 仅支持 x86_64 / aarch64，当前：$ARCH_RAW" ;;
  esac
}

detect_nowhere_libc() {
  if [[ "$OS_ID" == "alpine" ]]; then
    printf 'musl\n'
    return 0
  fi
  if command_exists ldd && ldd --version 2>&1 | grep -qi musl; then
    printf 'musl\n'
  else
    printf 'gnu\n'
  fi
}

install_nowhere() {
  if [[ -x "$NOWHERE_BIN" ]]; then
    log "已存在 Nowhere：$NOWHERE_BIN"
    return 0
  fi
  if [[ "$DRY_RUN" == "true" ]]; then
    log "DRY-RUN: 跳过下载 Nowhere"
    return 0
  fi

  log "安装 Nowhere..."
  local asset url tmp version
  version="${NOWHERE_VERSION:-v2.1.1}"
  version="v${version#v}"
  asset="nowhere-$(detect_nowhere_arch)-unknown-linux-$(detect_nowhere_libc).tar.gz"
  url="https://github.com/NodePassProject/Nowhere/releases/download/${version}/${asset}"
  tmp="$(mktemp -d)"
  download "$url" "${tmp}/${asset}"
  tar -xzf "${tmp}/${asset}" -C "$tmp"
  local bin
  bin="$(find "$tmp" -type f -name nowhere -perm -u+x -print -quit)"
  [[ -n "$bin" ]] || bin="$(find "$tmp" -type f -name nowhere -print -quit)"
  [[ -n "$bin" ]] || die "Nowhere 解压失败"
  install -m 0755 "$bin" "$NOWHERE_BIN"
  rm -rf "$tmp"
  log "Nowhere 版本：$("$NOWHERE_BIN" --version 2>/dev/null | head -1 || true)"
}

build_nowhere_portal() {
  local key host endpoint query
  key="$(url_encode "$NOWHERE_KEY")"
  host="$NOWHERE_LISTEN_HOST"
  [[ -n "$host" ]] || host="*"
  host="$(format_host_for_url "$host")"
  endpoint="${host}:${NOWHERE_PORT}"
  query="tls=${NOWHERE_TLS}&morph=${NOWHERE_MORPH}"
  if [[ "$NOWHERE_TLS" == "2" ]]; then
    query="${query}&crt=$(url_encode "$NOWHERE_CRT")&key=$(url_encode "$NOWHERE_TLS_KEY")"
  fi
  [[ "$NOWHERE_RATE" == "0" ]] || query="${query}&rate=${NOWHERE_RATE}"
  [[ "$NOWHERE_ETAR" == "0" ]] || query="${query}&etar=${NOWHERE_ETAR}"
  [[ "$NOWHERE_LOG" == "info" ]] || query="${query}&log=${NOWHERE_LOG}"
  NOWHERE_PORTAL="portal://${key}@${endpoint}?${query}"
}

configure_nowhere() {
  build_nowhere_portal
  write_file "$NOWHERE_CONFIG" <<EOF
# Nowhere configuration
NOWHERE_PORTAL=$(printf '%q' "$NOWHERE_PORTAL")
NOWHERE_VERSION=$(printf '%q' "$NOWHERE_VERSION")
NOWHERE_KEY=$(printf '%q' "$NOWHERE_KEY")
NOWHERE_PORT=$(printf '%q' "$NOWHERE_PORT")
NOWHERE_TLS=$(printf '%q' "$NOWHERE_TLS")
NOWHERE_CRT=$(printf '%q' "$NOWHERE_CRT")
NOWHERE_TLS_KEY=$(printf '%q' "$NOWHERE_TLS_KEY")
NOWHERE_MORPH=$(printf '%q' "$NOWHERE_MORPH")
NOWHERE_CLIENT=$(printf '%q' "$NOWHERE_CLIENT")
NOWHERE_PUBLIC_HOST=$(printf '%q' "$NOWHERE_PUBLIC_HOST")
NOWHERE_LISTEN_HOST=$(printf '%q' "$NOWHERE_LISTEN_HOST")
NOWHERE_RATE=$(printf '%q' "$NOWHERE_RATE")
NOWHERE_ETAR=$(printf '%q' "$NOWHERE_ETAR")
NOWHERE_LOG=$(printf '%q' "$NOWHERE_LOG")
EOF
  chmod 600 "$NOWHERE_CONFIG" 2>/dev/null || true
}

write_nowhere_service() {
  write_file "$NOWHERE_RUNNER" <<EOF
#!/bin/sh
exec "${NOWHERE_BIN}" "${NOWHERE_PORTAL}"
EOF
  chmod +x "$NOWHERE_RUNNER" 2>/dev/null || true

  if [[ "$INIT_SYSTEM" == "openrc" ]]; then
    write_file "$NOWHERE_SERVICE" <<EOF
#!/sbin/openrc-run
name="nowhere"
description="Nowhere Portal"
command="${NOWHERE_RUNNER}"
pidfile="/run/nowhere.pid"
command_background="yes"
output_log="/var/log/nowhere.log"
error_log="/var/log/nowhere.err"
supervisor=supervise-daemon
supervise_daemon_args="--respawn-max 0 --respawn-delay 5"

depend() {
    need net
    after firewall
}

start_pre() {
    checkpath --directory --mode 0755 /var/log
    checkpath --directory --mode 0755 /run
}
EOF
    chmod +x "$NOWHERE_SERVICE" 2>/dev/null || true
    return 0
  fi

  write_file "$NOWHERE_SERVICE" <<EOF
[Unit]
Description=Nowhere Portal
Documentation=https://github.com/NodePassProject/Nowhere
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=root
ExecStart=${NOWHERE_RUNNER}
Restart=on-failure
RestartSec=3
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
EOF
}

# ---------------------------------------------------------------------------
# 交互输入
# ---------------------------------------------------------------------------
prompt_value() {
  local prompt="$1"
  local default="$2"
  local var=""
  if [[ "$NON_INTERACTIVE" == "true" ]]; then
    printf '%s\n' "$default"
    return 0
  fi
  read -r -p "${prompt} [${default}]: " var || true
  printf '%s\n' "${var:-$default}"
}

prompt_port() {
  local prompt="$1"
  local default="$2"
  local p
  while true; do
    p="$(prompt_value "$prompt" "$default")"
    if validate_port "$p"; then
      printf '%s\n' "$p"
      return 0
    fi
    warn "端口无效：$p"
    [[ "$NON_INTERACTIVE" == "true" ]] && die "非交互模式下端口无效：$p"
  done
}

prompt_host() {
  local prompt="$1"
  local default="$2"
  local h
  while true; do
    h="$(prompt_value "$prompt" "$default")"
    if validate_host "$h"; then
      printf '%s\n' "$h"
      return 0
    fi
    warn "域名/IP 无效：$h"
    [[ "$NON_INTERACTIVE" == "true" ]] && die "非交互模式下域名/IP 无效：$h"
  done
}

prompt_sni() {
  local prompt="$1"
  local default="$2"
  local d
  while true; do
    d="$(prompt_value "$prompt" "$default")"
    if validate_sni "$d"; then
      printf '%s\n' "$d"
      return 0
    fi
    warn "SNI 必须是域名：$d"
    [[ "$NON_INTERACTIVE" == "true" ]] && die "非交互模式下 SNI 无效：$d"
  done
}

detect_public_ip() {
  if [[ "$DRY_RUN" == "true" ]]; then
    printf '203.0.113.10\n'
    return 0
  fi
  local ip url
  for url in \
    "https://api.ipify.org" \
    "https://ip.sb" \
    "https://ifconfig.me/ip" \
    "https://icanhazip.com" \
    "https://ipinfo.io/ip"; do
    ip="$(curl -fsSL --connect-timeout 5 --max-time 10 "$url" 2>/dev/null | tr -d '[:space:]' || true)"
    if [[ -n "$ip" ]] && validate_host "$ip"; then
      printf '%s\n' "$ip"
      return 0
    fi
  done
  ip="$(ip route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}' || true)"
  printf '%s\n' "${ip:-127.0.0.1}"
}

prompt_vless() {
  if [[ -z "$NODE_ADDRESS" ]]; then
    local detected
    detected="$(detect_public_ip)"
    NODE_ADDRESS="$(prompt_host "节点地址（客户端连接用，域名或 IP）" "$detected")"
  fi
  validate_host "$NODE_ADDRESS" || die "节点地址无效：$NODE_ADDRESS"
  if [[ "$NODE_ADDRESS" == "127.0.0.1" ]]; then
    warn "未能自动检测公网 IP，当前使用 127.0.0.1；建议用 --address 指定域名或公网 IP"
  fi

  if [[ -z "$CORE" ]]; then
    CORE="$(prompt_value "VLESS-Reality 核心 (xray/sing-box)" "sing-box")"
  fi
  case "$CORE" in
    xray|sing-box) ;;
    *) die "核心必须是 xray 或 sing-box，当前：$CORE" ;;
  esac

  VLESS_PORT="$(prompt_port "VLESS-Reality 监听端口" "${VLESS_PORT:-443}")"
  VLESS_SNI="$(prompt_sni "VLESS-Reality 伪装域名/SNI" "${VLESS_SNI:-www.microsoft.com}")"
  VLESS_DEST_PORT="$(prompt_port "伪装目标端口（通常 443）" "${VLESS_DEST_PORT:-443}")"
  [[ -n "$VLESS_UUID" ]] || VLESS_UUID="$(gen_uuid)"
  [[ -n "$VLESS_SHORT_ID" ]] || VLESS_SHORT_ID="$(gen_short_id)"
  [[ -n "$VLESS_FLOW" ]] || VLESS_FLOW="xtls-rprx-vision"
}

prompt_snell() {
  if [[ -z "$NODE_ADDRESS" ]]; then
    local detected
    detected="$(detect_public_ip)"
    NODE_ADDRESS="$(prompt_host "节点地址（客户端连接用，域名或 IP）" "$detected")"
  fi
  validate_host "$NODE_ADDRESS" || die "节点地址无效：$NODE_ADDRESS"
  if [[ "$NODE_ADDRESS" == "127.0.0.1" ]]; then
    warn "未能自动检测公网 IP，当前使用 127.0.0.1；建议用 --address 指定域名或公网 IP"
  fi

  # 选择 Snell 服务端：official（官方 snell-server，仅 glibc）或 singbox（sing-box 入站）
  if [[ -z "$SNELL_ENGINE" && "$NON_INTERACTIVE" != "true" ]]; then
    local engine_default
    engine_default="$(default_snell_engine)"
    SNELL_ENGINE="$(prompt_value "Snell 服务端 (official/singbox)" "$engine_default")"
  fi
  resolve_snell_engine

  if [[ "$SNELL_ENGINE" == "official" ]] && ! check_snell_platform; then
    if [[ "$NON_INTERACTIVE" == "true" ]]; then
      die "当前系统无法运行官方 Snell，请改用 --snell-engine singbox 或 --mode vless。"
    fi
    warn "当前系统无法运行官方 Snell，已自动改用 sing-box Snell"
    SNELL_ENGINE="singbox"
  fi

  SNELL_PORT="$(prompt_port "Snell 监听端口" "${SNELL_PORT:-8443}")"

  if [[ "$SNELL_ENGINE" == "singbox" ]]; then
    # sing-box Snell 仅支持 v5/v6；v5 仅 http/none，v6 使用 mode 无需 obfs
    if [[ -z "$SNELL_VERSION" || "$SNELL_VERSION" == 4* ]]; then
      SNELL_VERSION="5.0.1"
    fi
    SNELL_VERSION="$(prompt_value "Snell 服务端版本 (5/6)" "${SNELL_VERSION:-5.0.1}")"
    SNELL_VERSION="${SNELL_VERSION#v}"
    case "$SNELL_VERSION" in
      5*|6*) ;;
      *) die "sing-box Snell 版本只支持 5 或 6，当前：$SNELL_VERSION" ;;
    esac

    if [[ "$SNELL_VERSION" == 6* ]]; then
      SNELL_OBFS="none"
      SNELL_DOMAIN=""
    else
      if [[ "$SNELL_OBFS" == "tls" ]]; then
        if [[ "$NON_INTERACTIVE" == "true" ]]; then
          die "sing-box Snell 不支持 obfs=tls，请使用 --snell-obfs http 或 none，或改用 --snell-engine official（仅 glibc 系统）。"
        fi
        warn "sing-box Snell 不支持 obfs=tls，已自动改为 http"
        SNELL_OBFS="http"
      fi
      SNELL_OBFS="$(prompt_value "Snell 混淆 (http/none)" "${SNELL_OBFS:-http}")"
      case "$SNELL_OBFS" in
        http|none) ;;
        *) die "sing-box Snell 混淆只支持 http/none，当前：$SNELL_OBFS" ;;
      esac
      if [[ "$SNELL_OBFS" == "http" ]]; then
        SNELL_DOMAIN="$(prompt_host "Snell 伪装域名/obfs-host" "${SNELL_DOMAIN:-www.bing.com}")"
      else
        SNELL_DOMAIN=""
      fi
    fi
  else
    SNELL_OBFS="$(prompt_value "Snell 混淆 (tls/http/none)" "${SNELL_OBFS:-tls}")"
    case "$SNELL_OBFS" in
      tls|http|none) ;;
      *) die "Snell 混淆必须是 tls/http/none，当前：$SNELL_OBFS" ;;
    esac
    if [[ "$SNELL_OBFS" != "none" ]]; then
      SNELL_DOMAIN="$(prompt_host "Snell 伪装域名/obfs-host" "${SNELL_DOMAIN:-www.bing.com}")"
    else
      SNELL_DOMAIN=""
    fi
    SNELL_VERSION="$(prompt_value "Snell 服务端版本" "${SNELL_VERSION:-4.1.1}")"
    SNELL_VERSION="${SNELL_VERSION#v}"
  fi

  [[ -n "$SNELL_PSK" ]] || SNELL_PSK="$(gen_psk)"
  SNELL_IPV6="$(prompt_value "Snell 是否启用 IPv6 (true/false)" "${SNELL_IPV6:-false}")"
  case "$SNELL_IPV6" in
    true|false) ;;
    *) die "Snell IPv6 必须是 true 或 false，当前：$SNELL_IPV6" ;;
  esac
}

prompt_anytls() {
  if [[ -z "$NODE_ADDRESS" ]]; then
    local detected
    detected="$(detect_public_ip)"
    NODE_ADDRESS="$(prompt_host "节点地址（客户端连接用，域名或 IP）" "$detected")"
  fi
  validate_host "$NODE_ADDRESS" || die "节点地址无效：$NODE_ADDRESS"
  if [[ "$NODE_ADDRESS" == "127.0.0.1" ]]; then
    warn "未能自动检测公网 IP，当前使用 127.0.0.1；建议用 --address 指定域名或公网 IP"
  fi

  ANYTLS_PORT="$(prompt_port "AnyTLS 监听端口" "${ANYTLS_PORT:-9443}")"
  ANYTLS_SNI="$(prompt_sni "AnyTLS 伪装域名/SNI" "${ANYTLS_SNI:-www.microsoft.com}")"
  ANYTLS_SECURITY="$(prompt_value "AnyTLS 安全类型 (tls/reality)" "${ANYTLS_SECURITY:-tls}")"
  validate_anytls_security
  if [[ "$ANYTLS_SECURITY" == "reality" ]]; then
    ANYTLS_DEST_PORT="$(prompt_port "AnyTLS Reality 目标端口（通常 443）" "${ANYTLS_DEST_PORT:-443}")"
  fi
  ANYTLS_USER="$(prompt_value "AnyTLS 用户名" "${ANYTLS_USER:-node-deploy}")"
  [[ -n "$ANYTLS_PASSWORD" ]] || ANYTLS_PASSWORD="$(gen_psk)"
}

prompt_nowhere() {
  if [[ -z "$NODE_ADDRESS" ]]; then
    local detected
    detected="$(detect_public_ip)"
    NODE_ADDRESS="$(prompt_host "节点地址（客户端连接用，域名或 IP）" "$detected")"
  fi
  validate_host "$NODE_ADDRESS" || die "节点地址无效：$NODE_ADDRESS"
  if [[ "$NODE_ADDRESS" == "127.0.0.1" ]]; then
    warn "未能自动检测公网 IP，当前使用 127.0.0.1；建议用 --address 指定域名或公网 IP"
  fi
  NOWHERE_PUBLIC_HOST="$NODE_ADDRESS"

  NOWHERE_PORT="$(prompt_port "Nowhere 监听端口（同时监听 TCP+UDP）" "${NOWHERE_PORT:-2077}")"
  [[ -n "$NOWHERE_KEY" ]] || NOWHERE_KEY="$(gen_psk)"
  [[ "${#NOWHERE_KEY}" -le 255 ]] || die "Nowhere 共享密钥必须不超过 255 个字符"
  NOWHERE_TLS="$(prompt_value "Nowhere TLS (1=自签证书, 2=PEM 证书)" "${NOWHERE_TLS:-1}")"
  case "$NOWHERE_TLS" in
    1|2) ;;
    *) die "--nowhere-tls 必须是 1 或 2，当前：$NOWHERE_TLS" ;;
  esac
  if [[ "$NOWHERE_TLS" == "2" ]]; then
    NOWHERE_CRT="$(prompt_value "证书链绝对路径" "${NOWHERE_CRT:-}")"
    NOWHERE_TLS_KEY="$(prompt_value "私钥绝对路径" "${NOWHERE_TLS_KEY:-}")"
    [[ -f "$NOWHERE_CRT" && -f "$NOWHERE_TLS_KEY" ]] || die "TLS=2 需要有效的证书和私钥文件"
  fi
  NOWHERE_MORPH="$(prompt_value "Nowhere Morph (0=关闭, 1=ChaCha20)" "${NOWHERE_MORPH:-0}")"
  case "$NOWHERE_MORPH" in
    0|1) ;;
    *) die "--nowhere-morph 必须是 0 或 1，当前：$NOWHERE_MORPH" ;;
  esac
  NOWHERE_CLIENT="$(prompt_value "Nowhere 客户端 (anywhere/vector/both)" "${NOWHERE_CLIENT:-both}")"
  case "$NOWHERE_CLIENT" in
    anywhere|vector|both) ;;
    *) die "--nowhere-client 必须是 anywhere/vector/both，当前：$NOWHERE_CLIENT" ;;
  esac
  NOWHERE_VERSION="$(prompt_value "Nowhere 版本" "${NOWHERE_VERSION:-v2.1.1}")"
  NOWHERE_VERSION="v${NOWHERE_VERSION#v}"
  NOWHERE_RATE="$(prompt_value "Nowhere 限速 Mbps（0=不限速）" "${NOWHERE_RATE:-0}")"
  NOWHERE_ETAR="$(prompt_value "Nowhere Etar Mbps（0=不限速）" "${NOWHERE_ETAR:-0}")"
  NOWHERE_LOG="$(prompt_value "Nowhere 日志级别" "${NOWHERE_LOG:-info}")"
  NOWHERE_LISTEN_HOST="$(prompt_value "Nowhere 监听地址（留空=全部）" "${NOWHERE_LISTEN_HOST:-}")"

  [[ "$NOWHERE_RATE" =~ ^[0-9]+$ ]] || die "Nowhere 限速必须是非负整数，当前：$NOWHERE_RATE"
  [[ "$NOWHERE_ETAR" =~ ^[0-9]+$ ]] || die "Nowhere Etar 必须是非负整数，当前：$NOWHERE_ETAR"
  case "$NOWHERE_LOG" in
    none|debug|info|warn|error) ;;
    *) die "Nowhere 日志级别必须是 none/debug/info/warn/error，当前：$NOWHERE_LOG" ;;
  esac
  if [[ -n "$NOWHERE_LISTEN_HOST" ]]; then
    validate_host "$NOWHERE_LISTEN_HOST" || die "Nowhere 监听地址无效：$NOWHERE_LISTEN_HOST"
  fi
}

# ---------------------------------------------------------------------------
# 部署流程
# ---------------------------------------------------------------------------
deploy_vless() {
  if [[ "$DRY_RUN" != "true" && "$INIT_SYSTEM" == "unknown" ]]; then
    die "未检测到 systemd 或 OpenRC，当前脚本仅支持 systemd / OpenRC 系统"
  fi
  ensure_env
  prompt_vless
  # 占用者若是本次将接管的同名服务（重装 / incudal 等预装的 sing-box）则不提示
  if [[ "$CORE" == "xray" ]]; then
    ensure_port_available "$VLESS_PORT" "VLESS-Reality" xray sing-box
  else
    ensure_port_available "$VLESS_PORT" "VLESS-Reality" sing-box xray
  fi

  # 切换核心时停掉另一个核心，避免端口冲突
  if [[ "$DRY_RUN" != "true" ]]; then
    if [[ "$CORE" == "xray" ]]; then
      service_stop_disable sing-box
    else
      service_stop_disable xray
    fi
  fi

  if [[ "$CORE" == "xray" ]]; then
    install_xray
    if [[ -n "$VLESS_PRIVATE_KEY" && -n "$VLESS_PUBLIC_KEY" ]]; then
      log "使用已有 Reality 密钥"
    elif [[ -n "$VLESS_PRIVATE_KEY" || -n "$VLESS_PUBLIC_KEY" ]]; then
      die "请同时提供 --vless-private-key 和 --vless-public-key，或都不提供"
    elif [[ "$DRY_RUN" == "true" && ! -x "$XRAY_BIN" ]]; then
      VLESS_PRIVATE_KEY="dummy_private_key"
      VLESS_PUBLIC_KEY="dummy_public_key"
      warn "DRY-RUN: 未找到 Xray，使用占位 Reality 密钥"
    else
      local kp
      kp="$(gen_xray_keypair)"
      VLESS_PRIVATE_KEY="${kp%%|*}"
      VLESS_PUBLIC_KEY="${kp##*|}"
    fi
    configure_xray
    write_xray_service
    service_enable_start xray
  else
    install_singbox
    if [[ -n "$VLESS_PRIVATE_KEY" && -n "$VLESS_PUBLIC_KEY" ]]; then
      log "使用已有 Reality 密钥"
    elif [[ -n "$VLESS_PRIVATE_KEY" || -n "$VLESS_PUBLIC_KEY" ]]; then
      die "请同时提供 --vless-private-key 和 --vless-public-key，或都不提供"
    elif [[ "$DRY_RUN" == "true" && ! -x "$SINGBOX_BIN" ]]; then
      VLESS_PRIVATE_KEY="dummy_private_key"
      VLESS_PUBLIC_KEY="dummy_public_key"
      warn "DRY-RUN: 未找到 sing-box，使用占位 Reality 密钥"
    else
      local kp
      kp="$(gen_singbox_keypair)"
      VLESS_PRIVATE_KEY="${kp%%|*}"
      VLESS_PUBLIC_KEY="${kp##*|}"
    fi
    configure_singbox
    write_singbox_service
    service_enable_start sing-box
  fi

  open_firewall_port "$VLESS_PORT" tcp
}

deploy_snell() {
  if [[ "$DRY_RUN" != "true" && "$INIT_SYSTEM" == "unknown" ]]; then
    die "未检测到 systemd 或 OpenRC，当前脚本仅支持 systemd / OpenRC 系统"
  fi
  ensure_env
  prompt_snell
  if [[ "$SNELL_ENGINE" == "official" ]]; then
    ensure_port_available "$SNELL_PORT" "Snell" snell
  else
    ensure_port_available "$SNELL_PORT" "Snell" sing-box-snell
  fi

  if [[ "$SNELL_ENGINE" == "official" ]]; then
    if ! check_snell_platform; then
      die "当前系统无法运行官方 Snell，请改用 --snell-engine singbox。"
    fi
    install_snell
    configure_snell
    write_snell_service
    service_enable_start snell
    open_firewall_port "$SNELL_PORT" tcp
    # 官方 Snell v5 会额外监听 QUIC（UDP）
    if [[ "$SNELL_VERSION" == 5* ]]; then
      open_firewall_port "$SNELL_PORT" udp
    fi
  else
    install_singbox
    configure_snell_singbox
    write_snell_singbox_service
    service_enable_start sing-box-snell
    open_firewall_port "$SNELL_PORT" tcp
  fi
}

deploy_anytls() {
  if [[ "$DRY_RUN" != "true" && "$INIT_SYSTEM" == "unknown" ]]; then
    die "未检测到 systemd 或 OpenRC，当前脚本仅支持 systemd / OpenRC 系统"
  fi
  ensure_env
  install_singbox
  prompt_anytls
  ensure_port_available "$ANYTLS_PORT" "AnyTLS" sing-box-anytls
  validate_anytls_security

  if [[ "$ANYTLS_SECURITY" == "reality" ]]; then
    if [[ -n "$ANYTLS_PRIVATE_KEY" && -n "$ANYTLS_PUBLIC_KEY" ]]; then
      log "使用已有 AnyTLS Reality 密钥"
    elif [[ -n "$ANYTLS_PRIVATE_KEY" || -n "$ANYTLS_PUBLIC_KEY" ]]; then
      die "请同时提供 --anytls-private-key 和 --anytls-public-key，或都不提供"
    elif [[ "$DRY_RUN" == "true" && ! -x "$SINGBOX_BIN" ]]; then
      ANYTLS_PRIVATE_KEY="dummy_private_key"
      ANYTLS_PUBLIC_KEY="dummy_public_key"
      warn "DRY-RUN: 未找到 sing-box，使用占位 AnyTLS Reality 密钥"
    else
      local kp
      kp="$(gen_singbox_keypair)"
      ANYTLS_PRIVATE_KEY="${kp%%|*}"
      ANYTLS_PUBLIC_KEY="${kp##*|}"
    fi
    [[ -n "$ANYTLS_SHORT_ID" ]] || ANYTLS_SHORT_ID="$(gen_short_id)"
  fi

  configure_anytls
  write_anytls_service
  service_enable_start sing-box-anytls
  open_firewall_port "$ANYTLS_PORT" tcp
}

deploy_nowhere() {
  if [[ "$DRY_RUN" != "true" && "$INIT_SYSTEM" == "unknown" ]]; then
    die "未检测到 systemd 或 OpenRC，当前脚本仅支持 systemd / OpenRC 系统"
  fi
  ensure_env
  prompt_nowhere
  ensure_port_available "$NOWHERE_PORT" "Nowhere" nowhere
  ensure_udp_port_available "$NOWHERE_PORT" "Nowhere" nowhere
  install_nowhere
  configure_nowhere
  write_nowhere_service
  service_enable_start nowhere
  open_firewall_port "$NOWHERE_PORT" tcp
  open_firewall_port "$NOWHERE_PORT" udp
}

# ---------------------------------------------------------------------------
# Tsubasa（tsubasa-tun 服务端，-gateway 网关模式：TUN 全机 VPN）
# ---------------------------------------------------------------------------
detect_tsubasa_arch() {
  case "$ARCH_RAW" in
    x86_64|amd64) printf 'amd64\n' ;;
    aarch64|arm64) printf 'arm64\n' ;;
    *) die "Tsubasa 仅支持 x86_64 / aarch64，当前：$ARCH_RAW" ;;
  esac
}

# 网段格式：IPv4/前缀，如 10.9.0.1/24
validate_tsubasa_tun_addr() {
  local addr="$1"
  [[ "$addr" == */* ]] || return 1
  local ip="${addr%/*}"
  local prefix="${addr#*/}"
  is_ipv4 "$ip" || return 1
  [[ "$prefix" =~ ^[0-9]{1,2}$ ]] || return 1
  (( prefix >= 1 && prefix <= 32 )) || return 1
  return 0
}

# 客户端示例网段：把服务端 tun 地址末段换成 2（若已是 2 则用 3），保留前缀
tsubasa_client_tun_addr() {
  local ip="${TSUBASA_TUN_ADDR%/*}" prefix="${TSUBASA_TUN_ADDR#*/}"
  local last="${ip##*.}" head="${ip%.*}" client_last=2
  [[ "$last" == "2" ]] && client_last=3
  printf '%s.%s/%s\n' "$head" "$client_last" "$prefix"
}

get_latest_tsubasa_version() {
  local tag=""
  if command_exists curl; then
    tag="$(curl -fsSL --connect-timeout 10 --max-time 20 \
      'https://api.github.com/repos/AFK-in-RL/tsubasa/releases/latest' 2>/dev/null \
      | grep -m1 '"tag_name"' \
      | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/' || true)"
  fi
  if [[ -z "$tag" ]] && command_exists curl; then
    tag="$(curl -fsSL --connect-timeout 10 --max-time 20 \
      'https://gh-proxy.com/https://api.github.com/repos/AFK-in-RL/tsubasa/releases/latest' 2>/dev/null \
      | grep -m1 '"tag_name"' \
      | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/' || true)"
  fi
  tag="${tag#v}"
  if [[ -z "$tag" ]]; then
    tag="$TSUBASA_VERSION_FALLBACK"
  fi
  printf '%s\n' "$tag"
}

# 已安装 tsubasa-tun 的实际版本（取 -version 首行第二列，如 314.03）；未安装或输出异常时为空
tsubasa_installed_version() {
  if [[ -x "$TSUBASA_BIN" ]]; then
    "$TSUBASA_BIN" -version 2>/dev/null | awk 'NR==1 && $1=="tsubasa-tun"{print $2}' || true
  fi
}

install_tsubasa() {
  # 未显式指定版本且已安装：跳过；显式 --tsubasa-version 时照常下载覆盖（与 tsubasactl 行为一致）
  if [[ -x "$TSUBASA_BIN" && -z "$TSUBASA_VERSION" ]]; then
    log "已存在 tsubasa-tun：$TSUBASA_BIN（$("$TSUBASA_BIN" -version 2>/dev/null | head -1 || true)）"
    return 0
  fi
  if [[ "$DRY_RUN" == "true" ]]; then
    log "DRY-RUN: 跳过下载 tsubasa-tun"
    return 0
  fi

  local arch version tmp asset url member
  arch="$(detect_tsubasa_arch)"
  version="$TSUBASA_VERSION"
  if [[ -z "$version" || "$version" == "latest" ]]; then
    version="$(get_latest_tsubasa_version)"
  fi
  version="${version#v}"

  log "安装 tsubasa-tun v${version} (${arch})..."
  tmp="$(mktemp -d)"
  # release tag 带 v 前缀，产物文件名不带 v
  asset="tsubasa-${version}-linux-${arch}.tar.gz"
  url="https://github.com/AFK-in-RL/tsubasa/releases/download/v${version}/${asset}"
  download "$url" "${tmp}/${asset}"
  member="$(tar -tzf "${tmp}/${asset}" 2>/dev/null | grep -E '(^|/)tsubasa-tun$' | head -n 1 || true)"
  if [[ -z "$member" ]]; then
    rm -rf "$tmp"
    die "tsubasa-tun 解压失败（压缩包内未找到 tsubasa-tun）"
  fi
  tar -xzf "${tmp}/${asset}" -C "$tmp" "$member" || { rm -rf "$tmp"; die "tsubasa-tun 解压失败"; }
  chmod +x "${tmp}/${member}" 2>/dev/null || true
  install -m 0755 "${tmp}/${member}" "$TSUBASA_BIN" || { rm -rf "$tmp"; die "tsubasa-tun 安装失败"; }
  rm -rf "$tmp"
  [[ -x "$TSUBASA_BIN" ]] || die "tsubasa-tun 不可执行：$TSUBASA_BIN"
  log "tsubasa-tun 版本：$("$TSUBASA_BIN" -version 2>/dev/null | head -1 || true)"
}

configure_tsubasa() {
  log "生成 Tsubasa 配置..."
  write_file "$TSUBASA_CONFIG" <<EOF
# Tsubasa (tsubasa-tun) configuration
# 由 node-deploy 生成；tsubasa-tun.service 通过 EnvironmentFile 读取
# 密码走 TSUBASA_PASSWORD 环境变量，不出现在命令行 ps 中
TSUBASA_PASSWORD='$TSUBASA_PASSWORD'
# -transport auto：同时监听 UDP 与 fake-TCP（同号 TCP）；上游 -transport 默认是 udp，必须显式指定
TSUBASA_FLAGS='-mode server -listen :${TSUBASA_PORT} -tun-addr ${TSUBASA_TUN_ADDR} -gateway -fec -streams -multi -transport auto'
EOF
  chmod 600 "$TSUBASA_CONFIG" 2>/dev/null || true
}

write_tsubasa_service() {
  if [[ "$INIT_SYSTEM" == "openrc" ]]; then
    write_file "$TSUBASA_SERVICE" <<EOF
#!/sbin/openrc-run
name="tsubasa-tun"
description="Tsubasa TUN VPN gateway"
command="${TSUBASA_BIN}"
# OpenRC 不会自动读取 EnvironmentFile：在顶层 source 并导出，supervise-daemon 会继承
if [ -r "${TSUBASA_CONFIG}" ]; then
    set -a
    . "${TSUBASA_CONFIG}"
    set +a
fi
command_args="\$TSUBASA_FLAGS"
pidfile="/run/tsubasa-tun.pid"
command_background="yes"
output_log="/var/log/tsubasa-tun.log"
error_log="/var/log/tsubasa-tun.err"
supervisor=supervise-daemon
supervise_daemon_args="--respawn-max 0 --respawn-delay 5"

depend() {
    need net
    after firewall
}

start_pre() {
    checkpath --directory --mode 0755 /var/log
    checkpath --directory --mode 0755 /run
}
EOF
    chmod +x "$TSUBASA_SERVICE" 2>/dev/null || true
    return 0
  fi

  write_file "$TSUBASA_SERVICE" <<EOF
[Unit]
Description=Tsubasa TUN VPN gateway (tsubasa-tun)
Documentation=https://github.com/AFK-in-RL/tsubasa
After=network-online.target
Wants=network-online.target

[Service]
Type=exec
User=root
EnvironmentFile=${TSUBASA_CONFIG}
ExecStart=${TSUBASA_BIN} \$TSUBASA_FLAGS
ExecReload=/bin/kill -HUP \$MAINPID
KillSignal=SIGTERM
TimeoutStopSec=20s
Restart=on-failure
RestartSec=5s
LimitNOFILE=1048576
# TUN ioctl + ip/iptables/route 管理；CAP_NET_BIND_SERVICE 用于 443 等低端口
AmbientCapabilities=CAP_NET_ADMIN CAP_NET_RAW CAP_NET_BIND_SERVICE
CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_RAW CAP_NET_BIND_SERVICE CAP_CHOWN
DeviceAllow=/dev/net/tun rw
NoNewPrivileges=yes
# -gateway 会写 /proc/sys/net/ipv4/ip_forward 并设置 NAT，ProtectKernelTunables 必须关闭
ProtectKernelTunables=no
ProtectHome=yes
ProtectControlGroups=yes
RestrictNamespaces=yes
LockPersonality=yes

[Install]
WantedBy=multi-user.target
EOF
}

prompt_tsubasa() {
  if [[ -z "$NODE_ADDRESS" ]]; then
    local detected
    detected="$(detect_public_ip)"
    NODE_ADDRESS="$(prompt_host "节点地址（客户端连接用，域名或 IP）" "$detected")"
  fi
  validate_host "$NODE_ADDRESS" || die "节点地址无效：$NODE_ADDRESS"
  if [[ "$NODE_ADDRESS" == "127.0.0.1" ]]; then
    warn "未能自动检测公网 IP，当前使用 127.0.0.1；建议用 --address 指定域名或公网 IP"
  fi

  TSUBASA_PORT="$(prompt_port "Tsubasa 监听端口（UDP + 同号 TCP/fake-TCP）" "${TSUBASA_PORT:-15300}")"
  [[ -n "$TSUBASA_PASSWORD" ]] || TSUBASA_PASSWORD="$(gen_psk)"
  TSUBASA_PASSWORD="$(prompt_value "Tsubasa 认证密码（TSUBASA_PASSWORD 环境变量）" "$TSUBASA_PASSWORD")"
  if [[ -z "$TSUBASA_PASSWORD" || "$TSUBASA_PASSWORD" == *"'"* || "$TSUBASA_PASSWORD" =~ [[:space:]] ]]; then
    die "Tsubasa 密码不能为空，且不能包含单引号或空白字符"
  fi
  TSUBASA_TUN_ADDR="$(prompt_value "Tsubasa 隧道网段（服务端 tun 地址/前缀）" "${TSUBASA_TUN_ADDR:-10.9.0.1/24}")"
  validate_tsubasa_tun_addr "$TSUBASA_TUN_ADDR" || die "Tsubasa 隧道网段无效：$TSUBASA_TUN_ADDR（应为 IPv4/前缀，如 10.9.0.1/24）"
  TSUBASA_VERSION="$(prompt_value "Tsubasa 版本（留空=取最新 release）" "${TSUBASA_VERSION:-}")"
  TSUBASA_VERSION="${TSUBASA_VERSION#v}"
}

deploy_tsubasa() {
  if [[ "$DRY_RUN" != "true" && "$INIT_SYSTEM" == "unknown" ]]; then
    die "未检测到 systemd 或 OpenRC，当前脚本仅支持 systemd / OpenRC 系统"
  fi
  ensure_env
  prompt_tsubasa
  if [[ "$DRY_RUN" != "true" ]]; then
    # -gateway 需要 TUN 设备和 iptables/nft 做 NAT 转发
    if [[ ! -c /dev/net/tun ]] || ! ( : <> /dev/net/tun ) 2>/dev/null; then
      die "打不开 /dev/net/tun。tsubasa-tun 需要 TUN 设备，容器请在服务商后台开启 TUN/TAP"
    fi
    if ! command_exists iptables && ! command_exists nft; then
      log "Tsubasa 网关转发需要 iptables/nft，先安装 iptables"
      pkg_install iptables || true
    fi
    if ! command_exists iptables && ! command_exists nft; then
      die "机器上没有 nft 也没有 iptables，Tsubasa 网关模式无法设置 NAT 转发"
    fi
  fi
  # -transport auto 下服务端同时监听 UDP 与 fake-TCP（同号 TCP），两样都要检查
  ensure_port_available "$TSUBASA_PORT" "Tsubasa" tsubasa-tun
  ensure_udp_port_available "$TSUBASA_PORT" "Tsubasa" tsubasa-tun
  install_tsubasa
  configure_tsubasa
  write_tsubasa_service
  service_enable_start tsubasa-tun
  # 服务端以 -transport auto 同时监听 UDP 与 fake-TCP（同号 TCP），两者都放行
  open_firewall_port "$TSUBASA_PORT" udp
  open_firewall_port "$TSUBASA_PORT" tcp
}

# ---------------------------------------------------------------------------
# SOCKS5（sing-box socks 入站，独立服务 sing-box-socks）
# ---------------------------------------------------------------------------
configure_socks5() {
  log "生成 SOCKS5 配置..."
  local users_json=""
  if [[ "$SOCKS_NO_AUTH" != "true" ]]; then
    users_json="$(printf ',\n      "users": [\n        {\n          "username": "%s",\n          "password": "%s"\n        }\n      ]' \
      "$(json_escape "$SOCKS_USER")" "$(json_escape "$SOCKS_PASS")")"
  fi

  write_file "$SOCKS_CONFIG" <<EOF
{
  "log": {
    "level": "warn",
    "timestamp": true
  },
  "inbounds": [
    {
      "type": "socks",
      "tag": "socks-in",
      "listen": "${SOCKS_LISTEN}",
      "listen_port": ${SOCKS_PORT}${users_json}
    }
  ],
  "outbounds": [
    {
      "type": "direct",
      "tag": "direct"
    }
  ]
}
EOF
  chmod 600 "$SOCKS_CONFIG" 2>/dev/null || true

  if [[ -x "$SINGBOX_BIN" ]]; then
    if ! "$SINGBOX_BIN" check -c "$SOCKS_CONFIG" >/dev/null 2>&1; then
      "$SINGBOX_BIN" check -c "$SOCKS_CONFIG" || die "sing-box SOCKS5 配置校验失败"
    fi
    log "SOCKS5 配置校验通过"
  else
    warn "未找到 sing-box 可执行文件，跳过配置校验"
  fi
}

write_socks_service() {
  write_singbox_aux_service sing-box-socks "$SOCKS_CONFIG" "$SOCKS_SERVICE"
}

prompt_socks5() {
  if [[ -z "$NODE_ADDRESS" ]]; then
    local detected
    detected="$(detect_public_ip)"
    NODE_ADDRESS="$(prompt_host "节点地址（客户端连接用，域名或 IP）" "$detected")"
  fi
  validate_host "$NODE_ADDRESS" || die "节点地址无效：$NODE_ADDRESS"

  SOCKS_PORT="$(prompt_port "SOCKS5 监听端口" "${SOCKS_PORT:-1080}")"

  if [[ "$SOCKS_NO_AUTH" == "true" ]]; then
    warn "已指定 --socks5-no-auth：SOCKS5 将允许匿名访问，等于开放代理，请务必用防火墙限制来源 IP。"
  else
    SOCKS_USER="$(prompt_value "SOCKS5 用户名" "${SOCKS_USER:-socksuser}")"
    [[ -n "$SOCKS_USER" ]] || die "SOCKS5 用户名不能为空"
    [[ -n "$SOCKS_PASS" ]] || SOCKS_PASS="$(gen_psk)"
    SOCKS_PASS="$(prompt_value "SOCKS5 密码" "$SOCKS_PASS")"
    [[ -n "$SOCKS_PASS" ]] || die "SOCKS5 密码不能为空"
  fi

  SOCKS_UDP="$(prompt_value "SOCKS5 是否支持 UDP (true/false)" "${SOCKS_UDP:-true}")"
  case "$SOCKS_UDP" in
    true|false) ;;
    *) die "SOCKS5 UDP 只能是 true 或 false，当前：$SOCKS_UDP" ;;
  esac
}

deploy_socks5() {
  if [[ "$DRY_RUN" != "true" && "$INIT_SYSTEM" == "unknown" ]]; then
    die "未检测到 systemd 或 OpenRC，当前脚本仅支持 systemd / OpenRC 系统"
  fi
  ensure_env
  install_singbox
  prompt_socks5
  ensure_port_available "$SOCKS_PORT" "SOCKS5" sing-box-socks
  if [[ "$SOCKS_UDP" == "true" ]]; then
    ensure_udp_port_available "$SOCKS_PORT" "SOCKS5" sing-box-socks
  fi

  configure_socks5
  write_socks_service
  service_enable_start sing-box-socks
  open_firewall_port "$SOCKS_PORT" tcp
  if [[ "$SOCKS_UDP" == "true" ]]; then
    open_firewall_port "$SOCKS_PORT" udp
  fi
  log "SOCKS5 已就绪：${SOCKS_LISTEN}:${SOCKS_PORT}（认证：$([[ "$SOCKS_NO_AUTH" == "true" ]] && echo 无 || echo 用户名密码)）"
}

# ---------------------------------------------------------------------------
# MTProto（mtg v2，FakeTLS）
# ---------------------------------------------------------------------------
validate_mtg_secret() {
  local sec="$1"
  [[ "$sec" =~ ^ee[0-9a-fA-F]{32,}$ ]] && return 0
  [[ "$sec" =~ ^[A-Za-z0-9_+/=-]{16,}$ ]] && return 0
  return 1
}

get_latest_mtg_version() {
  local tag=""
  if command_exists curl; then
    tag="$(curl -fsSL --connect-timeout 10 --max-time 20 \
      'https://api.github.com/repos/9seconds/mtg/releases/latest' 2>/dev/null \
      | grep -m1 '"tag_name"' \
      | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/' || true)"
  fi
  if [[ -z "$tag" ]] && command_exists curl; then
    tag="$(curl -fsSL --connect-timeout 10 --max-time 20 \
      'https://gh-proxy.com/https://api.github.com/repos/9seconds/mtg/releases/latest' 2>/dev/null \
      | grep -m1 '"tag_name"' \
      | sed -E 's/.*"tag_name": *"([^"]+)".*/\1/' || true)"
  fi
  tag="${tag#v}"
  if [[ -z "$tag" ]]; then
    tag="$MTG_VERSION"
  fi
  printf '%s\n' "$tag"
}

install_mtg() {
  if [[ -x "$MTG_BIN" ]]; then
    log "已存在 mtg：$MTG_BIN（$("$MTG_BIN" --version 2>/dev/null | head -1 || true)）"
    return 0
  fi
  if [[ "$DRY_RUN" == "true" ]]; then
    log "DRY-RUN: 跳过下载 mtg"
    return 0
  fi
  [[ -n "$MTG_ARCH" ]] || die "mtg 官方二进制不支持当前架构：$ARCH_RAW"

  local version tmp url bin
  version="$MTG_VERSION"
  if [[ -z "$version" || "$version" == "latest" ]]; then
    version="$(get_latest_mtg_version)"
  fi
  version="${version#v}"

  log "安装 mtg v${version}..."
  tmp="$(mktemp -d)"
  url="https://github.com/9seconds/mtg/releases/download/v${version}/mtg-${version}-linux-${MTG_ARCH}.tar.gz"
  download "$url" "${tmp}/mtg.tar.gz"
  tar -xzf "${tmp}/mtg.tar.gz" -C "$tmp" || die "mtg 解压失败"
  bin="$(find "$tmp" -type f -name mtg -print -quit)"
  [[ -n "$bin" ]] || die "mtg 解压失败（未找到 mtg 可执行文件）"
  install -m 0755 "$bin" "$MTG_BIN"
  rm -rf "$tmp"
  log "mtg 版本：$("$MTG_BIN" --version 2>/dev/null | head -1 || true)"
}

configure_mtg() {
  log "生成 mtg 配置..."

  # 重装/升级时复用已有 secret，避免让已分发的客户端链接失效
  if [[ -z "$MTG_SECRET" && -f "$MTG_CONFIG" ]]; then
    local existing
    existing="$(grep -m1 '^secret *= *"' "$MTG_CONFIG" 2>/dev/null | sed -E 's/^secret *= *"([^"]+)".*/\1/' || true)"
    if [[ -n "$existing" ]]; then
      MTG_SECRET="$existing"
      log "复用已有 MTProto secret（重新生成会让已分发的链接失效）"
    fi
  fi

  if [[ -z "$MTG_SECRET" ]]; then
    if [[ ! -x "$MTG_BIN" ]]; then
      if [[ "$DRY_RUN" == "true" ]]; then
        MTG_SECRET="ee0123456789abcdef0123456789abcdef7777772e636c6f7564666c6172652e636f6d"
        warn "DRY-RUN: 未找到 mtg，使用占位 secret"
      else
        die "未找到 mtg 可执行文件，无法生成 secret"
      fi
    else
      MTG_SECRET="$("$MTG_BIN" generate-secret --hex "$MTG_FAKETLS_DOMAIN" 2>/dev/null || true)"
      [[ -n "$MTG_SECRET" ]] || die "生成 MTProto secret 失败（mtg generate-secret --hex $MTG_FAKETLS_DOMAIN）"
    fi
  fi

  validate_mtg_secret "$MTG_SECRET" || die "MTProto secret 格式无效：应为 ee 开头的 hex 或 base64 字符串"

  mkdir -p "$(dirname "$MTG_CONFIG")"
  {
    echo "# node-deploy: MTProto (mtg) —— FakeTLS"
    echo "# secret 为 FakeTLS 形式（ee 开头 hex），等价于客户端链接里的 secret"
    echo "secret = \"${MTG_SECRET}\""
    echo "bind-to = \"0.0.0.0:${MTG_PORT}\""
    echo "concurrency = ${MTG_CONCURRENCY}"
    echo "auto-update = false"
    # 指定公网 IP 后 mtg 不再依赖外部服务探测 IP，生成链接更稳
    if [[ -n "$NODE_ADDRESS" ]] && is_ipv4 "$NODE_ADDRESS"; then
      echo "public-ipv4 = \"${NODE_ADDRESS}\""
    fi
  } > "$MTG_CONFIG"
  chmod 600 "$MTG_CONFIG" 2>/dev/null || true

  if [[ -x "$MTG_BIN" ]]; then
    if ! "$MTG_BIN" access "$MTG_CONFIG" >/dev/null 2>&1; then
      "$MTG_BIN" access "$MTG_CONFIG" || die "mtg 配置校验失败"
    fi
    log "mtg 配置校验通过"
  else
    warn "未找到 mtg 可执行文件，跳过配置校验"
  fi
}

write_mtg_service() {
  if [[ "$INIT_SYSTEM" == "openrc" ]]; then
    write_file "$MTG_SERVICE" <<EOF
#!/sbin/openrc-run
name="mtg"
description="mtg - MTProto proxy server"
command="${MTG_BIN}"
command_args="run ${MTG_CONFIG}"
pidfile="/run/mtg.pid"
command_background="yes"
output_log="/var/log/mtg.log"
error_log="/var/log/mtg.err"
supervisor=supervise-daemon
supervise_daemon_args="--respawn-max 0 --respawn-delay 5"

depend() {
    need net
    after firewall
}

start_pre() {
    checkpath --directory --mode 0755 /var/log
    checkpath --directory --mode 0755 /run
}
EOF
    chmod +x "$MTG_SERVICE" 2>/dev/null || true
    return 0
  fi

  write_file "$MTG_SERVICE" <<EOF
[Unit]
Description=mtg - MTProto proxy server
Documentation=https://github.com/9seconds/mtg
After=network.target

[Service]
Type=simple
User=root
ExecStart=${MTG_BIN} run ${MTG_CONFIG}
Restart=always
RestartSec=3
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
EOF
}

prompt_mtproto() {
  if [[ -z "$NODE_ADDRESS" ]]; then
    local detected
    detected="$(detect_public_ip)"
    NODE_ADDRESS="$(prompt_host "节点地址（客户端连接用，域名或 IP）" "$detected")"
  fi
  validate_host "$NODE_ADDRESS" || die "节点地址无效：$NODE_ADDRESS"

  MTG_PORT="$(prompt_port "MTProto 监听端口" "${MTG_PORT:-443}")"
  MTG_FAKETLS_DOMAIN="$(prompt_host "MTProto FakeTLS 伪装域名（建议用大站域名）" "${MTG_FAKETLS_DOMAIN:-www.cloudflare.com}")"
  MTG_CONCURRENCY="$(prompt_value "MTProto 最大并发连接数" "${MTG_CONCURRENCY:-8192}")"
  [[ "$MTG_CONCURRENCY" =~ ^[0-9]+$ ]] || die "并发连接数必须是数字，当前：$MTG_CONCURRENCY"
  MTG_VERSION="$(prompt_value "mtg 版本（latest=自动取最新）" "${MTG_VERSION:-2.2.8}")"
}

deploy_mtproto() {
  if [[ "$DRY_RUN" != "true" && "$INIT_SYSTEM" == "unknown" ]]; then
    die "未检测到 systemd 或 OpenRC，当前脚本仅支持 systemd / OpenRC 系统"
  fi
  ensure_env
  prompt_mtproto

  # 同批次部署时避免与其它协议撞端口：仅在端口未被显式指定时自动改端口
  local p taken=""
  for p in "$VLESS_PORT" "$SNELL_PORT" "$ANYTLS_PORT" "$NOWHERE_PORT" "$SOCKS_PORT"; do
    if [[ -n "$p" && "$p" == "$MTG_PORT" ]]; then
      taken="yes"
    fi
  done
  if [[ -n "$taken" ]]; then
    if [[ "$MTG_PORT_CLI" == "true" ]]; then
      die "MTProto 端口 ${MTG_PORT} 已被本次部署的其它协议占用，请用 --mtproto-port 指定其它端口。"
    fi
    local candidate
    for candidate in 8448 9448 10808; do
      taken=""
      for p in "$VLESS_PORT" "$SNELL_PORT" "$ANYTLS_PORT" "$NOWHERE_PORT" "$SOCKS_PORT"; do
        [[ -n "$p" && "$p" == "$candidate" ]] && taken="yes"
      done
      if [[ -z "$taken" ]]; then
        warn "MTProto 端口 ${MTG_PORT} 已被本次部署的其它协议使用，自动改用 ${candidate}（可用 --mtproto-port 指定）"
        MTG_PORT="$candidate"
        break
      fi
    done
    [[ -n "$taken" ]] && die "MTProto 没有可用备用端口，请用 --mtproto-port 指定。"
  fi

  ensure_port_available "$MTG_PORT" "MTProto" mtg
  install_mtg
  configure_mtg
  write_mtg_service
  service_enable_start mtg
  open_firewall_port "$MTG_PORT" tcp

  if [[ "$DRY_RUN" != "true" ]]; then
    sleep 1
    if port_in_use "$MTG_PORT"; then
      log "MTProto 已在 ${MTG_PORT}/tcp 监听（FakeTLS 伪装域名：${MTG_FAKETLS_DOMAIN}）"
    else
      warn "mtg 端口 ${MTG_PORT} 未在监听，请检查服务：systemctl status mtg / rc-service mtg status"
    fi
  fi
}

# mtg access 在未识别到公网地址时也可能返回非空但缺 server 的链接。
# 只复用它编码后的 secret；连接地址和端口始终使用已保存的部署参数。
generate_mtproto_tg() {
  local tg="" host secret
  host="$(url_encode "${NODE_ADDRESS:-<服务器IP>}")"
  secret="$(url_encode "$MTG_SECRET")"
  if [[ -x "$MTG_BIN" && -f "$MTG_CONFIG" && "$DRY_RUN" != "true" ]]; then
    tg="$("$MTG_BIN" access "$MTG_CONFIG" 2>/dev/null \
      | grep -m1 '"tg_url"' \
      | sed -E 's/.*"tg_url": *"([^"]+)".*/\1/' || true)"
    if [[ "$tg" == tg://proxy\?* && "$tg" =~ [\?\&]secret=([^\&\#]+) ]]; then
      secret="${BASH_REMATCH[1]}"
    fi
  fi
  printf 'tg://proxy?server=%s&port=%s&secret=%s\n' "$host" "$MTG_PORT" "$secret"
}

generate_mtproto_tme() {
  local tg
  tg="$(generate_mtproto_tg)"
  printf '%s\n' "${tg/tg:\/\/proxy/https:\/\/t.me\/proxy}"
}

# ---------------------------------------------------------------------------
# 信息输出
# ---------------------------------------------------------------------------
generate_vless_link() {
  local name="VLESS-Reality"
  local encoded_name
  local host
  encoded_name="$(url_encode "$name")"
  host="$(format_host_for_url "$NODE_ADDRESS")"
  printf 'vless://%s@%s:%s?encryption=none&flow=%s&security=reality&sni=%s&fp=chrome&pbk=%s&sid=%s&type=tcp&headerType=none#%s\n' \
    "$VLESS_UUID" \
    "$host" \
    "$VLESS_PORT" \
    "$VLESS_FLOW" \
    "$VLESS_SNI" \
    "$VLESS_PUBLIC_KEY" \
    "$VLESS_SHORT_ID" \
    "$encoded_name"
}

snell_surge_version() {
  if [[ "$SNELL_VERSION" == 6* ]]; then
    printf '6\n'
  elif [[ "$SNELL_VERSION" == 5* ]]; then
    printf '5\n'
  else
    printf '4\n'
  fi
}

generate_snell_surge() {
  local host version
  host="$(format_host_for_url "$NODE_ADDRESS")"
  version="$(snell_surge_version)"
  local line="Snell = snell, ${host}, ${SNELL_PORT}, psk=${SNELL_PSK}, version=${version}"
  case "$SNELL_OBFS" in
    tls) line+=", obfs=tls"; [[ -n "$SNELL_DOMAIN" ]] && line+=", obfs-host=${SNELL_DOMAIN}" ;;
    http) line+=", obfs=http"; [[ -n "$SNELL_DOMAIN" ]] && line+=", obfs-host=${SNELL_DOMAIN}" ;;
  esac
  printf '%s\n' "$line"
}

generate_snell_clash() {
  local version server
  version="$(snell_surge_version)"
  server="$NODE_ADDRESS"
  if is_ipv6 "$NODE_ADDRESS"; then
    server="\"${NODE_ADDRESS}\""
  fi
  cat <<EOF
- name: Snell
  type: snell
  server: ${server}
  port: ${SNELL_PORT}
  psk: ${SNELL_PSK}
  version: ${version}
EOF
  if [[ "$version" != "6" && ( "$SNELL_OBFS" == "tls" || "$SNELL_OBFS" == "http" ) ]]; then
    cat <<EOF
  obfs-opts:
    mode: ${SNELL_OBFS}
    host: ${SNELL_DOMAIN}
EOF
  fi
}

generate_snell_singbox() {
  local version=4
  local server="$NODE_ADDRESS"
  local extra=""
  if [[ "$SNELL_VERSION" == 6* ]]; then
    version=6
    extra="\"mode\": \"default\""
  else
    local obfs_mode="none"
    local obfs_host=""
    case "$SNELL_OBFS" in
      http) obfs_mode="http"; obfs_host="$SNELL_DOMAIN" ;;
      none) obfs_mode="none" ;;
      tls) obfs_mode="none"; warn "sing-box 客户端不支持 Snell obfs=tls，已省略 obfs" ;;
    esac
    extra="\"obfs_mode\": \"${obfs_mode}\""
    [[ -n "$obfs_host" ]] && extra+=", \"obfs_host\": \"${obfs_host}\""
  fi
  cat <<EOF
{
  "type": "snell",
  "tag": "snell-out",
  "server": "${server}",
  "server_port": ${SNELL_PORT},
  "version": ${version},
  "psk": "${SNELL_PSK}",
  ${extra}
}
EOF
}

generate_anytls_surge() {
  if [[ "$ANYTLS_SECURITY" != "tls" ]]; then
    printf '# Surge 不支持 AnyTLS Reality，请使用 sing-box 客户端\n'
    return 0
  fi
  local host
  host="$(format_host_for_url "$NODE_ADDRESS")"
  printf 'AnyTLS = anytls, %s, %s, password=%s, sni=%s, skip-cert-verify=true\n' \
    "$host" "$ANYTLS_PORT" "$ANYTLS_PASSWORD" "$ANYTLS_SNI"
}

generate_anytls_singbox() {
  local server="$NODE_ADDRESS"
  if [[ "$ANYTLS_SECURITY" == "reality" ]]; then
    cat <<EOF
{
  "type": "anytls",
  "tag": "anytls-out",
  "server": "${server}",
  "server_port": ${ANYTLS_PORT},
  "password": "${ANYTLS_PASSWORD}",
  "tls": {
    "enabled": true,
    "server_name": "${ANYTLS_SNI}",
    "reality": {
      "enabled": true,
      "public_key": "${ANYTLS_PUBLIC_KEY}",
      "short_id": "${ANYTLS_SHORT_ID}"
    }
  }
}
EOF
  else
    cat <<EOF
{
  "type": "anytls",
  "tag": "anytls-out",
  "server": "${server}",
  "server_port": ${ANYTLS_PORT},
  "password": "${ANYTLS_PASSWORD}",
  "tls": {
    "enabled": true,
    "server_name": "${ANYTLS_SNI}",
    "insecure": true
  }
}
EOF
  fi
}

generate_anytls_uri() {
  local host encoded_password
  host="$(format_host_for_url "$NODE_ADDRESS")"
  encoded_password="$(url_encode "$ANYTLS_PASSWORD")"
  if [[ "$ANYTLS_SECURITY" == "reality" ]]; then
    printf 'anytls://%s@%s:%s/?security=reality&sni=%s&fp=chrome&pbk=%s&sid=%s#AnyTLS\n' \
      "$encoded_password" "$host" "$ANYTLS_PORT" "$ANYTLS_SNI" "$ANYTLS_PUBLIC_KEY" "$ANYTLS_SHORT_ID"
  else
    printf 'anytls://%s@%s:%s/?security=tls&sni=%s&allowInsecure=1#AnyTLS\n' \
      "$encoded_password" "$host" "$ANYTLS_PORT" "$ANYTLS_SNI"
  fi
}

generate_nowhere_anywhere() {
  local host key name
  host="$(format_host_for_url "$NOWHERE_PUBLIC_HOST")"
  key="$(url_encode "$NOWHERE_KEY")"
  name="$(url_encode "Nowhere")"
  printf 'nowhere://%s@%s:%s?up=tcp&down=tcp&morph=%s&mux=0#%s\n' \
    "$key" "$host" "$NOWHERE_PORT" "$NOWHERE_MORPH" "$name"
}

generate_nowhere_vector() {
  local host key name
  host="$(format_host_for_url "$NOWHERE_PUBLIC_HOST")"
  key="$(url_encode "$NOWHERE_KEY")"
  name="$(url_encode "Nowhere")"
  printf 'vector://%s@%s:%s?up=tcp&down=tcp&mux=0&sni=none&pin=none&morph=%s&socks=127.0.0.1:1080#%s\n' \
    "$key" "$host" "$NOWHERE_PORT" "$NOWHERE_MORPH" "$name"
}

generate_socks5_uri() {
  local auth="" host
  host="$(format_host_for_url "${NODE_ADDRESS:-<服务器IP>}")"
  if [[ "$SOCKS_NO_AUTH" != "true" ]]; then
    auth="$(url_encode "$SOCKS_USER"):$(url_encode "$SOCKS_PASS")@"
  fi
  printf 'socks5://%s%s:%s#node-deploy-socks5\n' "$auth" "$host" "$SOCKS_PORT"
}

# Telegram 官方 SOCKS5 导入格式；无认证时省略可选的 user / pass。
generate_socks5_tme() {
  local host auth=""
  host="$(url_encode "${NODE_ADDRESS:-<服务器IP>}")"
  if [[ "$SOCKS_NO_AUTH" != "true" ]]; then
    auth="&user=$(url_encode "$SOCKS_USER")&pass=$(url_encode "$SOCKS_PASS")"
  fi
  printf 'https://t.me/socks?server=%s&port=%s%s\n' "$host" "$SOCKS_PORT" "$auth"
}

generate_socks5_clash() {
  echo "proxies:"
  echo "  - name: \"node-deploy-socks5\""
  echo "    type: socks5"
  echo "    server: ${NODE_ADDRESS}"
  echo "    port: ${SOCKS_PORT}"
  echo "    udp: ${SOCKS_UDP}"
  if [[ "$SOCKS_NO_AUTH" != "true" ]]; then
    echo "    username: \"$(json_escape "$SOCKS_USER")\""
    echo "    password: \"$(json_escape "$SOCKS_PASS")\""
  fi
}

generate_socks5_singbox() {
  local auth=""
  if [[ "$SOCKS_NO_AUTH" != "true" ]]; then
    auth="$(printf ',\n  "username": "%s",\n  "password": "%s"' \
      "$(json_escape "$SOCKS_USER")" "$(json_escape "$SOCKS_PASS")")"
  fi
  cat <<JSON
{
  "type": "socks",
  "tag": "socks-out",
  "server": "${NODE_ADDRESS}",
  "server_port": ${SOCKS_PORT},
  "version": "5"${auth}
}
JSON
}

show_qr() {
  local link="$1"
  if command_exists qrencode; then
    qrencode -t ANSIUTF8 "$link" || true
  fi
}

# MODE 仅表示最近一次部署的选择，不能用来筛选已经部署过的其它协议。
# 用保存的端口和凭据判断是否有可展示的节点，避免只凭默认值显示未部署协议。
node_is_configured() {
  case "$1" in
    vless)   [[ -n "$VLESS_PORT" && -n "$VLESS_UUID" && -n "$VLESS_PUBLIC_KEY" ]] ;;
    snell)   [[ -n "$SNELL_PORT" && -n "$SNELL_PSK" ]] ;;
    anytls)  [[ -n "$ANYTLS_PORT" && -n "$ANYTLS_PASSWORD" ]] ;;
    nowhere) [[ -n "$NOWHERE_PORT" && -n "$NOWHERE_KEY" ]] ;;
    socks5)  [[ -n "$SOCKS_PORT" && ( "$SOCKS_NO_AUTH" == "true" || ( -n "$SOCKS_USER" && -n "$SOCKS_PASS" ) ) ]] ;;
    mtproto) [[ -n "$MTG_PORT" && -n "$MTG_SECRET" ]] ;;
    tsubasa) [[ -n "$TSUBASA_PORT" && -n "$TSUBASA_PASSWORD" ]] ;;
    *) return 1 ;;
  esac
}

show_info() {
  local full="${1:-$INFO_FULL}" protocol configured="false"
  load_config || true
  echo
  echo "==================== 节点信息 ===================="
  echo "节点地址 : ${NODE_ADDRESS:-<未配置>}"
  if [[ "$full" == "true" ]]; then
    echo "配置文件 : ${CONFIG_FILE}"
  fi
  for protocol in vless snell anytls nowhere socks5 mtproto tsubasa; do
    if node_is_configured "$protocol"; then
      configured="true"
      break
    fi
  done
  if [[ "$configured" != "true" ]]; then
    echo "未找到已保存的完整节点配置。"
    echo "=================================================="
    return 0
  fi

  if node_is_configured vless; then
    echo
    info "--- VLESS-Reality ---"
    echo "端口       : ${VLESS_PORT}"
    echo "UUID       : ${VLESS_UUID}"
    echo "SNI        : ${VLESS_SNI}"
    echo "PublicKey  : ${VLESS_PUBLIC_KEY}"
    echo "ShortId    : ${VLESS_SHORT_ID}"
    if [[ "$full" == "true" ]]; then
      echo "核心       : ${CORE}"
      echo "目标端口   : ${VLESS_DEST_PORT}"
      echo "Flow       : ${VLESS_FLOW}"
    fi
    echo "分享链接："
    local link
    link="$(generate_vless_link)"
    echo "$link"
    if [[ "$full" == "true" ]]; then
      show_qr "$link"
    fi
  fi

  if node_is_configured snell; then
    echo
    info "--- Snell ---"
    echo "版本       : ${SNELL_VERSION}"
    echo "端口       : ${SNELL_PORT}"
    echo "PSK        : ${SNELL_PSK}"
    echo "Obfs       : ${SNELL_OBFS}"
    if [[ "$SNELL_OBFS" != "none" ]]; then
      echo "Obfs Host  : ${SNELL_DOMAIN}"
    fi
    echo "Surge / Stash 配置："
    generate_snell_surge
    if [[ "$full" == "true" ]]; then
      echo "服务端     : ${SNELL_ENGINE}"
      if [[ "$SNELL_ENGINE" == "singbox" ]]; then
        echo
        echo "sing-box 客户端配置："
        generate_snell_singbox
      fi
      echo
      echo "Clash.Meta 配置："
      generate_snell_clash
    fi
  fi

  if node_is_configured anytls; then
    echo
    info "--- AnyTLS ---"
    echo "安全类型   : ${ANYTLS_SECURITY}"
    echo "端口       : ${ANYTLS_PORT}"
    echo "密码       : ${ANYTLS_PASSWORD}"
    echo "SNI        : ${ANYTLS_SNI}"
    if [[ "$ANYTLS_SECURITY" == "reality" ]]; then
      echo "PublicKey  : ${ANYTLS_PUBLIC_KEY}"
      echo "ShortId    : ${ANYTLS_SHORT_ID}"
    fi
    echo "分享链接："
    generate_anytls_uri
    if [[ "$full" == "true" ]]; then
      echo "用户名     : ${ANYTLS_USER}"
      echo
      echo "Surge 配置："
      generate_anytls_surge
      echo
      echo "sing-box 客户端配置："
      generate_anytls_singbox
    fi
  fi

  if node_is_configured nowhere; then
    echo
    info "--- Nowhere ---"
    echo "端口       : ${NOWHERE_PORT} (TCP+UDP)"
    echo "共享密钥   : ${NOWHERE_KEY}"
    echo "TLS        : ${NOWHERE_TLS}"
    echo "Morph      : ${NOWHERE_MORPH}"
    if [[ "$NOWHERE_CLIENT" == "anywhere" || "$NOWHERE_CLIENT" == "both" ]]; then
      echo "Anywhere 导入链接："
      generate_nowhere_anywhere
    fi
    if [[ "$NOWHERE_CLIENT" == "vector" || "$NOWHERE_CLIENT" == "both" ]]; then
      echo "Native Vector 链接："
      generate_nowhere_vector
    fi
    if [[ "$full" == "true" ]]; then
      build_nowhere_portal
      echo "版本       : ${NOWHERE_VERSION}"
      echo "客户端     : ${NOWHERE_CLIENT}"
      echo "Portal URL : ${NOWHERE_PORTAL}"
      if [[ "$NOWHERE_CLIENT" == "vector" || "$NOWHERE_CLIENT" == "both" ]]; then
        echo "客户端命令（Vector 客户端）："
        echo "  nowhere '$(generate_nowhere_vector)'"
      fi
    fi
  fi
  if node_is_configured socks5; then
    echo
    info "--- SOCKS5 ---"
    echo "端口       : ${SOCKS_PORT}（$([[ "$SOCKS_UDP" == "true" ]] && echo TCP+UDP || echo TCP)）"
    if [[ "$SOCKS_NO_AUTH" == "true" ]]; then
      echo "认证       : 无（开放代理，请用防火墙限制来源 IP）"
    else
      echo "用户名     : ${SOCKS_USER}"
      echo "密码       : ${SOCKS_PASS}"
    fi
    echo "通用 SOCKS5 链接："
    local suri
    suri="$(generate_socks5_uri)"
    echo "$suri"
    echo "Telegram 一键导入："
    generate_socks5_tme
    if [[ "$full" == "true" ]]; then
      show_qr "$suri"
      echo
      echo "Clash.Meta 配置："
      generate_socks5_clash
      echo
      echo "sing-box 出站配置："
      generate_socks5_singbox
    fi
  fi

  if node_is_configured mtproto; then
    echo
    info "--- MTProto (mtg) ---"
    echo "端口       : ${MTG_PORT}/tcp"
    echo "FakeTLS    : ${MTG_FAKETLS_DOMAIN}"
    local mtg_link
    mtg_link="$(generate_mtproto_tg)"
    echo "Telegram 导入链接："
    echo "${mtg_link/tg:\/\/proxy/https:\/\/t.me\/proxy}"
    if [[ "$full" == "true" ]]; then
      echo "Secret     : ${MTG_SECRET}"
      echo "并发上限   : ${MTG_CONCURRENCY}"
      echo "tg:// 链接："
      echo "$mtg_link"
      show_qr "$mtg_link"
    fi
  fi

  if node_is_configured tsubasa; then
    echo
    info "--- Tsubasa (tsubasa-tun 网关模式) ---"
    echo "服务       : tsubasa-tun（systemd: tsubasa-tun.service / OpenRC: tsubasa-tun）"
    echo "端口       : ${TSUBASA_PORT}/udp + ${TSUBASA_PORT}/tcp（-transport auto：同时监听 UDP 与 fake-TCP）"
    echo "密码       : $TSUBASA_PASSWORD"
    echo "网段       : ${TSUBASA_TUN_ADDR}"
    echo "客户端（tsubasa-tun -mode client）命令示例："
    echo "  TSUBASA_PASSWORD='$TSUBASA_PASSWORD' tsubasa-tun -mode client -server $(format_host_for_url "$NODE_ADDRESS"):${TSUBASA_PORT} -tun-addr $(tsubasa_client_tun_addr) -routes 0.0.0.0/0 -fec -obfs"
    echo "yamabiko 客户端：服务器填 ${NODE_ADDRESS}，端口 ${TSUBASA_PORT}，密码同上（服务端已带 -streams）"
    if [[ "$full" == "true" ]]; then
      local ts_ver
      ts_ver="$(tsubasa_installed_version)"
      echo "版本       : ${ts_ver:-${TSUBASA_VERSION:-<自动取最新>}}"
      echo "配置文件   : ${TSUBASA_CONFIG}"
    fi
  fi

  if [[ "$full" != "true" ]]; then
    echo
    echo "完整客户端配置 / 二维码：使用 --info-full"
  fi
  echo "=================================================="
}

# ---------------------------------------------------------------------------
# BBR（默认自动启用，可用 --no-bbr 关闭）
# ---------------------------------------------------------------------------

# 内核是否支持 BBR（必要时尝试加载 tcp_bbr 模块）
bbr_supported() {
  local avail
  avail="$(cat /proc/sys/net/ipv4/tcp_available_congestion_control 2>/dev/null || true)"
  if [[ "$avail" == *bbr* ]]; then
    return 0
  fi
  if command_exists modprobe; then
    modprobe tcp_bbr >/dev/null 2>&1 || true
  fi
  avail="$(cat /proc/sys/net/ipv4/tcp_available_congestion_control 2>/dev/null || true)"
  [[ "$avail" == *bbr* ]]
}

# 当前是否已经是 bbr + fq
bbr_active() {
  local cc qdisc
  cc="$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || true)"
  qdisc="$(sysctl -n net.core.default_qdisc 2>/dev/null || true)"
  [[ "$cc" == "bbr" && "$qdisc" == "fq" ]]
}

enable_bbr() {
  local conf="/etc/sysctl.d/99-bbr.conf"

  if [[ "$DRY_RUN" == "true" ]]; then
    log "DRY-RUN: 启用 BBR"
    return 0
  fi

  if ! bbr_supported; then
    warn "当前内核不支持 BBR，跳过 BBR 配置（不影响节点运行）。"
    return 0
  fi

  if [[ ! -w /proc/sys/net/ipv4/tcp_congestion_control ]]; then
    warn "当前环境不允许修改内核参数（容器内 /proc/sys 只读），跳过 BBR。"
    return 0
  fi

  # 真实写探测：容器里 /proc/sys 常被只读挂载或 netns 限制，且 root 绕过权限位，
  # 所以用「把当前值写回」的方式确认是否真的可写（不会改变任何生效值）
  local cur_cc
  cur_cc="$(cat /proc/sys/net/ipv4/tcp_congestion_control 2>/dev/null || true)"
  if [[ -n "$cur_cc" ]] && ! sysctl -w "net.ipv4.tcp_congestion_control=${cur_cc}" >/dev/null 2>&1; then
    warn "当前环境不允许修改内核参数（容器内 /proc/sys 只读或受限），跳过 BBR。"
    return 0
  fi

  log "启用 BBR（拥塞控制 bbr + 队列 fq）..."
  mkdir -p /etc/sysctl.d
  if ! write_file "$conf" <<EOF
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
EOF
  then
    warn "写入 $conf 失败。"
  fi

  # Alpine / OpenRC 不会自动读取 /etc/sysctl.d，额外写入 /etc/sysctl.conf
  if [[ "$INIT_SYSTEM" != "systemd" ]]; then
    local begin="# >>> node-deploy BBR >>>"
    local end="# <<< node-deploy BBR <<<"
    if ! grep -qF "$begin" /etc/sysctl.conf 2>/dev/null; then
      {
        echo "$begin"
        echo "net.core.default_qdisc = fq"
        echo "net.ipv4.tcp_congestion_control = bbr"
        echo "$end"
      } >>/etc/sysctl.conf 2>/dev/null || warn "写入 /etc/sysctl.conf 失败，重启后 BBR 可能失效。"
    fi
  fi

  # 立即生效：优先 sysctl --system（systemd 系统），否则逐个 -p
  sysctl --system >/dev/null 2>&1 \
    || sysctl -p "$conf" >/dev/null 2>&1 \
    || sysctl -p >/dev/null 2>&1 \
    || true

  if bbr_active; then
    log "BBR 已启用。"
  else
    local cc
    cc="$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || true)"
    warn "BBR 可能未启用，当前拥塞控制算法：${cc:-unknown}"
  fi
}

# 部署完成后自动启用 BBR（默认开启）
maybe_enable_bbr() {
  if [[ "$BBR_MODE" == "off" ]]; then
    log "已跳过 BBR（--no-bbr）。"
    return 0
  fi
  if [[ "$DRY_RUN" == "true" ]]; then
    log "DRY-RUN: 跳过 BBR（仅演练，不修改内核参数）"
    return 0
  fi
  if bbr_active; then
    log "BBR 已启用（bbr + fq），无需重复设置。"
    return 0
  fi
  enable_bbr
}

# ---------------------------------------------------------------------------
# 卸载
# ---------------------------------------------------------------------------
uninstall_all() {
  if [[ "$DRY_RUN" == "true" ]]; then
    log "DRY-RUN: 卸载（仅清理 ${DRY_RUN_DIR}）"
    rm -rf "$DRY_RUN_DIR"
    return 0
  fi

  load_config || true
  log "停止并卸载 Xray / sing-box / Snell / AnyTLS / Nowhere / SOCKS5 / MTProto / Tsubasa..."
  service_stop_disable xray
  service_stop_disable sing-box
  service_stop_disable snell
  service_stop_disable sing-box-snell
  service_stop_disable sing-box-anytls
  service_stop_disable nowhere
  service_stop_disable sing-box-socks
  service_stop_disable mtg
  service_stop_disable tsubasa-tun

  rm -f "$XRAY_SERVICE" "$SINGBOX_SERVICE" "$SNELL_SERVICE"
  rm -f "$SNELL_SINGBOX_SERVICE" "$ANYTLS_SERVICE" "$NOWHERE_SERVICE"
  rm -f "$SOCKS_SERVICE" "$MTG_SERVICE" "$TSUBASA_SERVICE"
  rm -f "$XRAY_BIN" "$SINGBOX_BIN" "$SNELL_BIN" "$NOWHERE_BIN" "$MTG_BIN" "$TSUBASA_BIN"
  rm -rf /usr/local/etc/xray /etc/sing-box /etc/snell /etc/nowhere /etc/mtg /etc/tsubasa
  rm -rf "$CONFIG_DIR"
  init_reload >/dev/null 2>&1 || true
  log "卸载完成。防火墙规则未自动删除，如有需要请手动清理。"
}

# ---------------------------------------------------------------------------
# 部署模式（支持逗号组合与别名）
# ---------------------------------------------------------------------------
mode_list() {
  local m p out=""
  for m in ${MODE//,/ }; do
    case "$m" in
      both)         m="vless snell" ;;
      vless-anytls) m="vless anytls" ;;
      all4)         m="vless snell anytls nowhere" ;;
      all)          m="vless snell anytls nowhere socks5 mtproto tsubasa" ;;
      vless|snell|anytls|nowhere|socks5|mtproto|tsubasa) ;;
      "")           continue ;;
      *)            die "--mode 含未知协议：$m（支持 vless/snell/anytls/nowhere/socks5/mtproto/tsubasa；别名 both/vless-anytls/all4/all；也可用逗号组合）" ;;
    esac
    for p in $m; do
      case " $out " in
        *" $p "*) ;;
        *) out="${out} ${p}" ;;
      esac
    done
  done
  [[ -n "$out" ]] || return 0
  out="${out# }"
  printf '%s\n' "${out// /$'\n'}"
}

mode_includes() {
  local want="$1" m
  for m in $(mode_list); do
    [[ "$m" == "$want" ]] && return 0
  done
  return 1
}

deploy_by_mode() {
  case "$1" in
    vless)   deploy_vless ;;
    snell)   deploy_snell ;;
    anytls)  deploy_anytls ;;
    nowhere) deploy_nowhere ;;
    socks5)  deploy_socks5 ;;
    mtproto) deploy_mtproto ;;
    tsubasa) deploy_tsubasa ;;
  esac
}

# 菜单/命令行共用的完整流程：部署 → BBR → 保存配置 → 展示信息
run_mode_flow() {
  MODE="$1"
  local m
  for m in $(mode_list); do
    deploy_by_mode "$m"
  done
  maybe_enable_bbr
  save_config
  show_info
}

# ---------------------------------------------------------------------------
# 交互菜单
# ---------------------------------------------------------------------------
interactive_menu() {
  local snell_blocked="false"
  if [[ "$SNELL_ENGINE_CLI" == "true" && "$SNELL_ENGINE" == "official" ]] && ! check_snell_platform; then
    snell_blocked="true"
  fi
  while true; do
    echo
    echo "=================================================="
    echo "        ${SCRIPT_NAME} v${SCRIPT_VERSION}"
    echo "=================================================="
    echo " 1. 部署/重装 VLESS-Reality"
    echo " 2. 部署/重装 Snell"
    echo " 3. 部署/重装 AnyTLS"
    echo " 4. 部署/重装 Nowhere"
    echo " 5. 部署/重装 SOCKS5"
    echo " 6. 部署/重装 MTProto（Telegram 代理）"
    echo " 7. 同时部署 VLESS-Reality + Snell"
    echo " 8. 同时部署 VLESS-Reality + AnyTLS"
    echo " 9. 全部部署（VLESS+Snell+AnyTLS+Nowhere+SOCKS5+MTProto+Tsubasa）"
    echo "10. 查看节点信息"
    echo "11. 启用 BBR（部署后默认已开启）"
    echo "12. 卸载所有组件"
    echo "13. 部署/重装 Tsubasa（tsubasa-tun 网关）"
    echo " 0. 退出"
    echo "=================================================="
    local choice=""
    read -r -p "请选择 [0-13]: " choice || true
    case "$choice" in
      1)
        run_mode_flow vless
        ;;
      2)
        if [[ "$snell_blocked" == "true" ]]; then
          warn "当前系统无法运行官方 Snell，请用 --snell-engine singbox 或改用 sing-box 引擎"
          pause_any_key
          continue
        fi
        run_mode_flow snell
        ;;
      3)
        run_mode_flow anytls
        ;;
      4)
        run_mode_flow nowhere
        ;;
      5)
        run_mode_flow socks5
        ;;
      6)
        run_mode_flow mtproto
        ;;
      7)
        if [[ "$snell_blocked" == "true" ]]; then
          warn "当前系统无法运行官方 Snell，请用 --snell-engine singbox 或改用 sing-box 引擎"
          pause_any_key
          continue
        fi
        run_mode_flow both
        ;;
      8)
        run_mode_flow vless-anytls
        ;;
      9)
        if [[ "$snell_blocked" == "true" ]]; then
          warn "当前系统无法运行官方 Snell，请用 --snell-engine singbox 或改用 sing-box 引擎"
          pause_any_key
          continue
        fi
        run_mode_flow all
        ;;
      10)
        show_info
        if [[ -t 0 ]]; then
          pause_any_key
        fi
        ;;
      11)
        enable_bbr
        ;;
      12)
        local ans=""
        read -r -p "确认卸载所有组件？[y/N]: " ans || true
        if [[ "$ans" =~ ^[Yy]$ ]]; then
          uninstall_all
          exit 0
        fi
        ;;
      13)
        run_mode_flow tsubasa
        ;;
      0)
        exit 0
        ;;
      *)
        warn "无效选择：$choice"
        ;;
    esac
  done
}

# ---------------------------------------------------------------------------
# 参数解析
# ---------------------------------------------------------------------------
usage() {
  cat <<EOF
${SCRIPT_NAME} v${SCRIPT_VERSION}
一键部署 VLESS-Reality / Snell / AnyTLS / Nowhere / SOCKS5 / MTProto / Tsubasa 节点

用法：
  # 一键运行（无需上传）
  sudo bash <(wget -qO- https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/deploy.sh)
  sudo bash <(curl -fsSL https://raw.githubusercontent.com/Star7-Files-Hub/Files/main/sh/deploy.sh)

  # 本地运行
  bash deploy.sh [选项]

模式：
  -m, --mode <协议[,协议...]>
                                  部署模式，支持逗号组合；协议：vless / snell / anytls /
                                  nowhere / socks5 / mtproto / tsubasa
                                  别名：both=VLESS+Snell，vless-anytls=VLESS+AnyTLS，
                                  all4=原来的四种（VLESS+Snell+AnyTLS+Nowhere），
                                  all=七种全部（含 SOCKS5、MTProto 与 Tsubasa）
                                  不指定则进入交互菜单
  -a, --address <域名|IP>         客户端连接地址；同时部署时复用
      --core <xray|sing-box>      VLESS-Reality 核心，默认 sing-box

VLESS-Reality：
      --vless-port <端口>         监听端口，默认 443
      --vless-sni <域名>          伪装域名/SNI，默认 www.microsoft.com
      --vless-dest-port <端口>    伪装目标端口，默认 443
      --vless-uuid <UUID>         自定义 UUID，默认随机生成
      --vless-flow <flow>         默认 xtls-rprx-vision
      --vless-short-id <hex>      自定义 shortId，默认随机生成
      --vless-private-key <key>   自定义 Reality 私钥
      --vless-public-key <key>    自定义 Reality 公钥

Snell：
      --snell-engine <official|singbox>
                                  服务端引擎；默认 glibc 用 official，Alpine/musl 用 singbox
      --snell-port <端口>         监听端口，默认 8443
      --snell-domain <域名>       obfs-host/伪装域名，默认 www.bing.com
      --snell-psk <密钥>          PSK，默认随机生成
      --snell-obfs <tls|http|none> 官方默认 tls；sing-box 只支持 http/none
      --snell-version <版本>      官方默认 4.1.1（可选 5.0.1）；sing-box 支持 5/6
      --snell-ipv6 <true|false>   是否启用 IPv6，默认 false

AnyTLS：
      --anytls-port <端口>        监听端口，默认 9443
      --anytls-sni <域名>         伪装域名/SNI，默认 www.microsoft.com
      --anytls-security <tls|reality>
                                  tls=自签证书（Surge 可用，默认）；reality=仅 sing-box 客户端
      --anytls-dest-port <端口>    Reality 目标端口，默认 443
      --anytls-password <密码>     客户端密码，默认随机生成
      --anytls-user <用户名>       用户名，默认 node-deploy
      --anytls-private-key <key>  自定义 Reality 私钥
      --anytls-public-key <key>   自定义 Reality 公钥
      --anytls-short-id <hex>     自定义 shortId，默认随机生成

Nowhere：
      --nowhere-port <端口>       监听端口（同时占用 TCP+UDP），默认 2077
      --nowhere-key <密钥>        共享密钥，默认随机生成
      --nowhere-tls <1|2>         1=自签证书（默认），2=使用 PEM 证书
      --nowhere-crt <路径>        TLS=2 时的证书链路径
      --nowhere-tls-key <路径>    TLS=2 时的私钥路径
      --nowhere-morph <0|1>       Morph 变换，默认 0
      --nowhere-client <anywhere|vector|both>
                                   生成的客户端链接类型，默认 both
      --nowhere-version <版本>    Nowhere 版本，默认 v2.1.1
      --nowhere-listen-host <地址> 监听地址，留空=全部
      --nowhere-rate <Mbps>       限速，0=不限速
      --nowhere-etar <Mbps>       Etar 限速，0=不限速
      --nowhere-log <级别>        日志级别，默认 info

SOCKS5（sing-box socks 入站，独立服务 sing-box-socks）：
      --socks5-port <端口>        监听端口，默认 1080
      --socks5-user <用户名>      用户名，默认 socksuser
      --socks5-pass <密码>        密码，默认随机生成
      --socks5-udp <true|false>   是否放行 UDP 端口，默认 true（false=仅 TCP）
      --socks5-no-auth            不启用认证（等同开放代理，务必用防火墙限制来源 IP）

MTProto（mtg v2，Telegram 代理）：
      --mtproto-port <端口>       监听端口，默认 443（同批部署撞端口时自动改用 8448）
      --mtproto-domain <域名>     FakeTLS 伪装域名，默认 www.cloudflare.com
      --mtproto-secret <secret>   自定义 secret（ee 开头 hex 或 base64），默认随机生成
      --mtproto-concurrency <N>   最大并发连接数，默认 8192
      --mtproto-version <版本>    mtg 版本，默认 2.2.8，可写 latest

Tsubasa（tsubasa-tun 服务端，-gateway 网关模式，TUN 全机 VPN）：
      --tsubasa-port <端口>       监听端口（-transport auto：UDP + 同号 TCP/fake-TCP），默认 15300
      --tsubasa-password <密码>    认证密码（TSUBASA_PASSWORD 环境变量），默认随机生成
      --tsubasa-tun-addr <IP/前缀> 服务端隧道网段，默认 10.9.0.1/24
      --tsubasa-version <版本>    tsubasa-tun 版本（不带 v），默认自动取最新 release（fallback v314.03）；显式指定时即使已安装也会重新下载覆盖

其他：
      --singbox-version <版本>    指定 sing-box 版本；默认自动获取最新
      --bbr                       立即启用 BBR（默认部署后已自动启用）
      --no-bbr                    不自动启用 BBR
      --no-firewall               不自动放行防火墙端口
      --info                      查看所有已配置节点（精简）
      --info-full                 查看完整客户端配置和二维码
      --uninstall                 卸载所有组件
  -f, --force                     端口占用/重装时不再询问
  -y, --yes                       非交互模式，所有未指定项使用默认值
      --dry-run                   仅生成配置到 ./dry-run，不修改系统
  -h, --help                      显示帮助
      --version                   显示版本

示例：
  # 交互式
  bash $0

  # 同时部署 VLESS + Snell，复用同一地址，端口独立
  bash $0 --mode both --address node.example.com \\
    --core sing-box \\
    --vless-port 443 --vless-sni www.microsoft.com \\
    --snell-port 8443 --snell-domain www.bing.com --snell-obfs http

  # 同时部署 VLESS + AnyTLS，复用同一地址，端口独立
  bash $0 --mode vless-anytls --address node.example.com \\
    --core sing-box \\
    --vless-port 443 --vless-sni www.microsoft.com \\
    --anytls-port 9443 --anytls-sni www.microsoft.com --anytls-security tls

  # Alpine 上用 sing-box 跑 Snell v5
  bash $0 --mode snell --address 1.2.3.4 --snell-engine singbox \\
    --snell-port 8443 --snell-obfs http

  # 部署 AnyTLS（Surge 兼容的 tls 模式）
  bash $0 --mode anytls --address 1.2.3.4 --anytls-port 9443 \\
    --anytls-sni www.microsoft.com --anytls-security tls

  # 部署 Nowhere（TCP+UDP 同端口）
  bash $0 --mode nowhere --address 1.2.3.4 --nowhere-port 2077 \\
    --nowhere-client both

  # 只部署 SOCKS5（默认 1080，用户名密码认证）
  bash $0 --mode socks5 --address 1.2.3.4 --socks5-port 1080 -y

  # 只部署 MTProto（Telegram 代理，默认 443）
  bash $0 --mode mtproto --address 1.2.3.4 --mtproto-port 443 -y

  # 部署 Tsubasa（tsubasa-tun 网关模式，默认 15300：UDP + fake-TCP 同号 TCP）
  bash $0 --mode tsubasa --address 1.2.3.4 --tsubasa-port 15300 \\
    --tsubasa-tun-addr 10.9.0.1/24 -y

  # 自由组合：VLESS + SOCKS5 + MTProto
  bash $0 --mode vless,socks5,mtproto --address node.example.com \\
    --vless-port 443 --socks5-port 1080 --mtproto-port 8448 -y

  # 全部部署（七种）
  bash $0 --mode all --address 1.2.3.4 -y --force

  # 兼容旧行为：只部署原来的四种
  bash $0 --mode all4 --address 1.2.3.4 -y --force

  # 查看信息 / 卸载
  bash $0 --info
  bash $0 --uninstall
EOF
}

need_value() {
  [[ $# -ge 2 ]] || die "参数 $1 需要值"
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -m|--mode)
        need_value "$@"
        MODE="$2"; MODE_CLI="true"; shift 2 ;;
      -a|--address)
        need_value "$@"
        NODE_ADDRESS="$2"; shift 2 ;;
      --core)
        need_value "$@"
        CORE="$2"; shift 2 ;;
      --vless-port)
        need_value "$@"
        VLESS_PORT="$2"; shift 2 ;;
      --vless-sni)
        need_value "$@"
        VLESS_SNI="$2"; shift 2 ;;
      --vless-dest-port)
        need_value "$@"
        VLESS_DEST_PORT="$2"; shift 2 ;;
      --vless-uuid)
        need_value "$@"
        VLESS_UUID="$2"; shift 2 ;;
      --vless-flow)
        need_value "$@"
        VLESS_FLOW="$2"; shift 2 ;;
      --vless-private-key)
        need_value "$@"
        VLESS_PRIVATE_KEY="$2"; shift 2 ;;
      --vless-public-key)
        need_value "$@"
        VLESS_PUBLIC_KEY="$2"; shift 2 ;;
      --vless-short-id)
        need_value "$@"
        VLESS_SHORT_ID="$2"; shift 2 ;;
      --snell-port)
        need_value "$@"
        SNELL_PORT="$2"; shift 2 ;;
      --snell-domain)
        need_value "$@"
        SNELL_DOMAIN="$2"; shift 2 ;;
      --snell-psk)
        need_value "$@"
        SNELL_PSK="$2"; shift 2 ;;
      --snell-obfs)
        need_value "$@"
        SNELL_OBFS="$2"; shift 2 ;;
      --snell-version)
        need_value "$@"
        SNELL_VERSION="$2"; shift 2 ;;
      --snell-ipv6)
        need_value "$@"
        SNELL_IPV6="$2"; shift 2 ;;
      --snell-engine)
        need_value "$@"
        SNELL_ENGINE="$2"; SNELL_ENGINE_CLI="true"; shift 2 ;;
      --anytls-port)
        need_value "$@"
        ANYTLS_PORT="$2"; shift 2 ;;
      --anytls-sni)
        need_value "$@"
        ANYTLS_SNI="$2"; shift 2 ;;
      --anytls-dest-port)
        need_value "$@"
        ANYTLS_DEST_PORT="$2"; shift 2 ;;
      --anytls-password)
        need_value "$@"
        ANYTLS_PASSWORD="$2"; shift 2 ;;
      --anytls-user)
        need_value "$@"
        ANYTLS_USER="$2"; shift 2 ;;
      --anytls-security)
        need_value "$@"
        ANYTLS_SECURITY="$2"; shift 2 ;;
      --anytls-private-key)
        need_value "$@"
        ANYTLS_PRIVATE_KEY="$2"; shift 2 ;;
      --anytls-public-key)
        need_value "$@"
        ANYTLS_PUBLIC_KEY="$2"; shift 2 ;;
      --anytls-short-id)
        need_value "$@"
        ANYTLS_SHORT_ID="$2"; shift 2 ;;
      --nowhere-port)
        need_value "$@"
        NOWHERE_PORT="$2"; shift 2 ;;
      --nowhere-key)
        need_value "$@"
        NOWHERE_KEY="$2"; shift 2 ;;
      --nowhere-tls)
        need_value "$@"
        NOWHERE_TLS="$2"; shift 2 ;;
      --nowhere-crt)
        need_value "$@"
        NOWHERE_CRT="$2"; shift 2 ;;
      --nowhere-tls-key)
        need_value "$@"
        NOWHERE_TLS_KEY="$2"; shift 2 ;;
      --nowhere-morph)
        need_value "$@"
        NOWHERE_MORPH="$2"; shift 2 ;;
      --nowhere-client)
        need_value "$@"
        NOWHERE_CLIENT="$2"; shift 2 ;;
      --nowhere-version)
        need_value "$@"
        NOWHERE_VERSION="$2"; shift 2 ;;
      --nowhere-listen-host)
        need_value "$@"
        NOWHERE_LISTEN_HOST="$2"; shift 2 ;;
      --nowhere-rate)
        need_value "$@"
        NOWHERE_RATE="$2"; shift 2 ;;
      --nowhere-etar)
        need_value "$@"
        NOWHERE_ETAR="$2"; shift 2 ;;
      --nowhere-log)
        need_value "$@"
        NOWHERE_LOG="$2"; shift 2 ;;
      --socks5-port)
        need_value "$@"
        SOCKS_PORT="$2"; shift 2 ;;
      --socks5-user)
        need_value "$@"
        SOCKS_USER="$2"; shift 2 ;;
      --socks5-pass)
        need_value "$@"
        SOCKS_PASS="$2"; shift 2 ;;
      --socks5-udp)
        need_value "$@"
        SOCKS_UDP="$2"; shift 2 ;;
      --socks5-no-auth)
        SOCKS_NO_AUTH="true"; shift ;;
      --mtproto-port)
        need_value "$@"
        MTG_PORT="$2"; MTG_PORT_CLI="true"; shift 2 ;;
      --mtproto-domain)
        need_value "$@"
        MTG_FAKETLS_DOMAIN="$2"; shift 2 ;;
      --mtproto-secret)
        need_value "$@"
        MTG_SECRET="$2"; shift 2 ;;
      --mtproto-concurrency)
        need_value "$@"
        MTG_CONCURRENCY="$2"; shift 2 ;;
      --mtproto-version)
        need_value "$@"
        MTG_VERSION="$2"; shift 2 ;;
      --tsubasa-port)
        need_value "$@"
        TSUBASA_PORT="$2"; shift 2 ;;
      --tsubasa-password)
        need_value "$@"
        TSUBASA_PASSWORD="$2"; shift 2 ;;
      --tsubasa-tun-addr)
        need_value "$@"
        TSUBASA_TUN_ADDR="$2"; shift 2 ;;
      --tsubasa-version)
        need_value "$@"
        TSUBASA_VERSION="$2"; shift 2 ;;
      --singbox-version)
        need_value "$@"
        SINGBOX_VERSION="$2"; shift 2 ;;
      --bbr)
        BBR_MODE="on"; shift ;;
      --no-bbr)
        BBR_MODE="off"; shift ;;
      --no-firewall)
        NO_FIREWALL="true"; shift ;;
      --info)
        ACTION="info"; shift ;;
      --info-full)
        ACTION="info"; INFO_FULL="true"; shift ;;
      --uninstall)
        ACTION="uninstall"; shift ;;
      --reinstall)
        FORCE="true"; shift ;;
      -f|--force)
        FORCE="true"; shift ;;
      -y|--yes|--non-interactive)
        NON_INTERACTIVE="true"; shift ;;
      --dry-run)
        DRY_RUN="true"; shift ;;
      -h|--help)
        usage; exit 0 ;;
      --version)
        echo "$SCRIPT_VERSION"; exit 0 ;;
      *)
        die "未知参数：$1（使用 --help 查看帮助）" ;;
    esac
  done

  if [[ -n "$MODE" ]]; then
    # 校验协议名（未知会直接退出）；别名与逗号组合都支持
    mode_list >/dev/null
  fi

  case "$SOCKS_UDP" in
    true|false) ;;
    *) die "--socks5-udp 只能是 true 或 false，当前：$SOCKS_UDP" ;;
  esac
  [[ "$MTG_CONCURRENCY" =~ ^[1-9][0-9]*$ ]] || die "--mtproto-concurrency 必须是正整数，当前：$MTG_CONCURRENCY"
  if [[ -n "$MTG_SECRET" ]]; then
    validate_mtg_secret "$MTG_SECRET" || die "--mtproto-secret 格式无效：应为 ee 开头的 hex 或 base64 字符串"
  fi
  if [[ -n "$SOCKS_PORT" ]]; then
    validate_port "$SOCKS_PORT" || die "--socks5-port 无效：$SOCKS_PORT"
  fi
  if [[ -n "$MTG_PORT" ]]; then
    validate_port "$MTG_PORT" || die "--mtproto-port 无效：$MTG_PORT"
  fi
  if [[ -n "$TSUBASA_PORT" ]]; then
    validate_port "$TSUBASA_PORT" || die "--tsubasa-port 无效：$TSUBASA_PORT"
  fi
  if [[ -n "$TSUBASA_TUN_ADDR" ]]; then
    validate_tsubasa_tun_addr "$TSUBASA_TUN_ADDR" || die "--tsubasa-tun-addr 无效：$TSUBASA_TUN_ADDR（应为 IPv4/前缀，如 10.9.0.1/24）"
  fi
  if [[ -n "$TSUBASA_PASSWORD" ]]; then
    if [[ "$TSUBASA_PASSWORD" == *"'"* || "$TSUBASA_PASSWORD" =~ [[:space:]] ]]; then
      die "--tsubasa-password 不能包含单引号或空白字符"
    fi
  fi

  if [[ -n "$SNELL_ENGINE" ]]; then
    case "$SNELL_ENGINE" in
      official|singbox) ;;
      *) die "--snell-engine 必须是 official 或 singbox，当前：$SNELL_ENGINE" ;;
    esac
  fi

  validate_anytls_security

  case "$NOWHERE_TLS" in
    1|2) ;;
    *) die "--nowhere-tls 必须是 1 或 2，当前：$NOWHERE_TLS" ;;
  esac
  case "$NOWHERE_MORPH" in
    0|1) ;;
    *) die "--nowhere-morph 必须是 0 或 1，当前：$NOWHERE_MORPH" ;;
  esac
  case "$NOWHERE_CLIENT" in
    anywhere|vector|both) ;;
    *) die "--nowhere-client 必须是 anywhere、vector 或 both，当前：$NOWHERE_CLIENT" ;;
  esac
  if [[ -n "$NOWHERE_KEY" ]]; then
    [[ "${#NOWHERE_KEY}" -le 255 ]] || die "--nowhere-key 必须不超过 255 个字符"
  fi
  [[ "$NOWHERE_RATE" =~ ^[0-9]+$ ]] || die "--nowhere-rate 必须是非负整数，当前：$NOWHERE_RATE"
  [[ "$NOWHERE_ETAR" =~ ^[0-9]+$ ]] || die "--nowhere-etar 必须是非负整数，当前：$NOWHERE_ETAR"
  case "$NOWHERE_LOG" in
    none|debug|info|warn|error) ;;
    *) die "--nowhere-log 必须是 none/debug/info/warn/error，当前：$NOWHERE_LOG" ;;
  esac
  if [[ -n "$NOWHERE_LISTEN_HOST" ]]; then
    validate_host "$NOWHERE_LISTEN_HOST" || die "--nowhere-listen-host 无效：$NOWHERE_LISTEN_HOST"
  fi
  if [[ "$NOWHERE_TLS" == "2" ]]; then
    [[ -f "$NOWHERE_CRT" && -f "$NOWHERE_TLS_KEY" ]] || die "--nowhere-tls 2 需要 --nowhere-crt 和 --nowhere-tls-key 指向存在的文件"
  fi
  NOWHERE_VERSION="v${NOWHERE_VERSION#v}"

  SNELL_VERSION="${SNELL_VERSION#v}"
  SINGBOX_VERSION="${SINGBOX_VERSION#v}"
  TSUBASA_VERSION="${TSUBASA_VERSION#v}"

  case "$SNELL_IPV6" in
    true|false) ;;
    *) die "--snell-ipv6 必须是 true 或 false，当前：$SNELL_IPV6" ;;
  esac
}

# ---------------------------------------------------------------------------
# 主入口
# ---------------------------------------------------------------------------
main() {
  # 帮助和版本优先处理
  local a
  for a in "$@"; do
    case "$a" in
      -h|--help) usage; exit 0 ;;
      --version) echo "$SCRIPT_VERSION"; exit 0 ;;
    esac
  done

  local args_count=$#
  pre_scan_dry_run "$@"
  init_paths
  require_root
  load_config || true

  # 无参数时始终进入交互菜单，避免读取到旧配置后直接重装
  if [[ $args_count -eq 0 ]]; then
    detect_os
    detect_arch
    interactive_menu
    exit 0
  fi

  parse_args "$@"

  if [[ "$ACTION" == "info" ]]; then
    show_info
    exit 0
  fi
  if [[ "$ACTION" == "uninstall" ]]; then
    uninstall_all
    exit 0
  fi
  # 只执行 --bbr / --no-bbr 且没有显式 --mode 时，处理完直接退出
  if [[ "$MODE_CLI" != "true" && "$BBR_MODE" != "auto" && -z "$ACTION" ]]; then
    if [[ "$BBR_MODE" == "on" ]]; then
      enable_bbr
    fi
    exit 0
  fi

  if [[ -z "$MODE" ]]; then
    if [[ "$NON_INTERACTIVE" == "true" ]]; then
      usage
      die "非交互模式必须指定 --mode"
    fi
    detect_os
    detect_arch
    interactive_menu
    exit 0
  fi

  # 校验 Snell 引擎可用性（官方 snell-server 仅 glibc）
  if mode_includes snell && [[ "$SNELL_ENGINE_CLI" == "true" && "$SNELL_ENGINE" == "official" ]] && ! check_snell_platform; then
    die "当前系统无法运行官方 Snell，请使用 --snell-engine singbox。"
  fi

  local _m
  for _m in $(mode_list); do
    deploy_by_mode "$_m"
  done

  maybe_enable_bbr
  save_config
  show_info
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
