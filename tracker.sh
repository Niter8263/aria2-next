#!/usr/bin/env bash
#
# https://github.com/P3TERX/aria2.conf
# File name：tracker.sh
# Description: Get BT trackers and add to Aria2
# Version: 3.1
#
# Copyright (c) 2018-2021 P3TERX <https://p3terx.com>
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.
#
# BT tracker is provided by the following project.
# https://github.com/XIU2/TrackersListCollection
#

RED_FONT_PREFIX="\033[31m"
GREEN_FONT_PREFIX="\033[32m"
YELLOW_FONT_PREFIX="\033[1;33m"
LIGHT_PURPLE_FONT_PREFIX="\033[1;35m"
FONT_COLOR_SUFFIX="\033[0m"
INFO="[${GREEN_FONT_PREFIX}INFO${FONT_COLOR_SUFFIX}]"
ERROR="[${RED_FONT_PREFIX}ERROR${FONT_COLOR_SUFFIX}]"
ARIA2_CONF=${1:-aria2.conf}
DOWNLOADER="curl -fsSL --connect-timeout 3 --max-time 3 --retry 2"
NL=$'\n'

DATE_TIME() {
    date +"%m/%d %H:%M:%S"
}

GET_TRACKERS() {
    if [[ -z "${CUSTOM_TRACKER_URL}" ]]; then
        echo && echo -e "$(DATE_TIME) ${INFO} Get BT trackers..."
        TRACKER=$(
            ${DOWNLOADER} https://cf.trackerslist.com/all_aria2.txt ||
                ${DOWNLOADER} https://trackerslist.com/all_aria2.txt ||
                ${DOWNLOADER} https://trackers.p3terx.com/all_aria2.txt
        )
    else
        echo && echo -e "$(DATE_TIME) ${INFO} Get BT trackers from url(s):${CUSTOM_TRACKER_URL} ..."
        URLS=$(echo ${CUSTOM_TRACKER_URL} | tr "," "$NL")
        for URL in $URLS; do
            TRACKER+="$(${DOWNLOADER} ${URL} | tr "," "\n")$NL"
        done
        TRACKER="$(echo "$TRACKER" | awk NF | sort -u | sed 'H;1h;$!d;x;y/\n/,/' )"
    fi

    [[ -z "${TRACKER}" ]] && {
        echo
        echo -e "$(DATE_TIME) ${ERROR} Unable to get trackers, network failure or invalid links." && exit 1
    }
}

ECHO_TRACKERS() {
    echo -e "
--------------------[BitTorrent Trackers]--------------------
${TRACKER}
--------------------[BitTorrent Trackers]--------------------
"
}

ADD_TRACKERS() {
    echo -e "$(DATE_TIME) ${INFO} Adding BT trackers to Aria2 configuration file ${LIGHT_PURPLE_FONT_PREFIX}${ARIA2_CONF}${FONT_COLOR_SUFFIX} ..." && echo
    if [ ! -f ${ARIA2_CONF} ]; then
        echo -e "$(DATE_TIME) ${ERROR} '${ARIA2_CONF}' does not exist."
        exit 1
    else
        # 用 grep -q 判断，避免 [ -z $(grep ...) ] 在无输出时退化成 [ -z ]、
        # 有输出时又因词分割被拆成多个参数的问题
        grep -q "^bt-tracker=" "${ARIA2_CONF}" || echo "bt-tracker=" >>"${ARIA2_CONF}"
        # tracker URL 里可能带 & @ \ 这些 sed 特殊字符，不转义会破坏替换串，
        # 把 bt-tracker 整行写坏（& 会被展开成整个匹配内容）
        local TRACKER_ESC
        TRACKER_ESC=$(printf '%s' "${TRACKER}" | sed 's/[&@\\]/\\&/g')
        sed -i "s@^\(bt-tracker=\).*@\1${TRACKER_ESC}@" "${ARIA2_CONF}" && echo -e "$(DATE_TIME) ${INFO} BT trackers successfully added to Aria2 configuration file !"

    fi
}

ADD_TRACKERS_RPC() {
    if [[ "${RPC_SECRET}" ]]; then
        RPC_PAYLOAD='{"jsonrpc":"2.0","method":"aria2.changeGlobalOption","id":"P3TERX","params":["token:'${RPC_SECRET}'",{"bt-tracker":"'${TRACKER}'"}]}'
    else
        RPC_PAYLOAD='{"jsonrpc":"2.0","method":"aria2.changeGlobalOption","id":"P3TERX","params":[{"bt-tracker":"'${TRACKER}'"}]}'
    fi
    curl "${RPC_ADDRESS}" -fsSd "${RPC_PAYLOAD}" || curl "https://${RPC_ADDRESS}" -kfsSd "${RPC_PAYLOAD}"
}

ADD_TRACKERS_RPC_STATUS() {
    RPC_RESULT=$(ADD_TRACKERS_RPC)
    [[ $(echo ${RPC_RESULT} | grep OK) ]] &&
        echo -e "$(DATE_TIME) ${INFO} BT trackers successfully added to Aria2 !" ||
        echo -e "$(DATE_TIME) ${ERROR} Network failure or Aria2 RPC interface error!"
}

ADD_TRACKERS_REMOTE_RPC() {
    echo -e "$(DATE_TIME) ${INFO} Adding BT trackers to remote Aria2: ${LIGHT_PURPLE_FONT_PREFIX}${RPC_ADDRESS%/*}${FONT_COLOR_SUFFIX} ..." && echo
    ADD_TRACKERS_RPC_STATUS
}

ADD_TRACKERS_LOCAL_RPC() {
    if [ ! -f ${ARIA2_CONF} ]; then
        echo -e "$(DATE_TIME) ${ERROR} '${ARIA2_CONF}' does not exist."
        exit 1
    else
        RPC_PORT=$(grep ^rpc-listen-port ${ARIA2_CONF} | cut -d= -f2-)
        RPC_SECRET=$(grep ^rpc-secret ${ARIA2_CONF} | cut -d= -f2-)
        [[ ${RPC_PORT} ]] || {
            echo -e "$(DATE_TIME) ${ERROR} Aria2 configuration file incomplete."
            exit 1
        }
        RPC_ADDRESS="localhost:${RPC_PORT}/jsonrpc"
        echo -e "$(DATE_TIME) ${INFO} Adding BT trackers to Aria2 ..." && echo
        ADD_TRACKERS_RPC_STATUS
    fi
}

# 同步刷新 ED2K 的 server.met / nodes.dat（路径从 aria2.conf 的 ed2k-server-list / ed2k-node-list 读取）。
# aria2-next 的 ED2K 列表只在启动时加载、没有 RPC 热更新接口，所以：
#   - 文件有变化且 aria2 当前没有活动/排队任务时，自动重启 aria2 让新列表生效；
#   - 有任务时只更新文件并写待生效标记，之后每天的定时任务会继续检查，
#     一旦空闲就自动重启加载，不需要一直等“下一次文件变化”。
ED2K_RPC_IS_IDLE() {
    local conf=$1 port secret payload_active payload_wait resp
    port=$(grep ^rpc-listen-port "${conf}" | tail -1 | cut -d= -f2-)
    secret=$(grep ^rpc-secret "${conf}" | tail -1 | cut -d= -f2-)
    [[ -n ${port} ]] || return 1
    if [[ -n ${secret} ]]; then
        payload_active='{"jsonrpc":"2.0","id":"P3TERX","method":"aria2.tellActive","params":["token:'"${secret}"'"]}'
        payload_wait='{"jsonrpc":"2.0","id":"P3TERX","method":"aria2.tellWaiting","params":["token:'"${secret}"'",0,1]}'
    else
        payload_active='{"jsonrpc":"2.0","id":"P3TERX","method":"aria2.tellActive","params":[]}'
        payload_wait='{"jsonrpc":"2.0","id":"P3TERX","method":"aria2.tellWaiting","params":[0,1]}'
    fi
    resp=$(curl -fsS --max-time 5 "http://127.0.0.1:${port}/jsonrpc" -H 'Content-Type: application/json' -d "${payload_active}" 2>/dev/null) || return 1
    echo "${resp}" | grep -q '"result"[[:space:]]*:[[:space:]]*\[\]' || return 1
    resp=$(curl -fsS --max-time 5 "http://127.0.0.1:${port}/jsonrpc" -H 'Content-Type: application/json' -d "${payload_wait}" 2>/dev/null) || return 1
    echo "${resp}" | grep -q '"result"[[:space:]]*:[[:space:]]*\[\]'
}

UPDATE_ED2K_LISTS() {
    local conf=$1 key path url tmp changed=0 pending="/tmp/aria2-ed2k-list.pending"
    [[ -f ${conf} ]] || return 0
    for item in "ed2k-server-list|https://upd.emule-security.org/server.met" "ed2k-node-list|https://upd.emule-security.org/nodes.dat"; do
        key="${item%%|*}"
        url="${item#*|}"
        path=$(grep "^${key}=" "${conf}" | tail -1 | cut -d= -f2-)
        [[ -n ${path} ]] || continue
        [[ -d "$(dirname "${path}")" ]] || continue
        tmp=$(mktemp) || continue
        if curl -fsSL --connect-timeout 5 --max-time 20 --retry 2 -o "${tmp}" "${url}" 2>/dev/null && [[ -s ${tmp} ]]; then
            if ! cmp -s "${tmp}" "${path}" 2>/dev/null; then
                mv -f "${tmp}" "${path}"
                echo -e "$(DATE_TIME) ${INFO} ED2K list updated: ${path}"
                changed=1
            else
                rm -f "${tmp}"
            fi
        else
            rm -f "${tmp}"
            echo -e "$(DATE_TIME) ${ERROR} Failed to update ED2K list: ${url}"
        fi
    done
    if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet aria2 2>/dev/null; then
        if [[ ${changed} = 1 ]]; then
            if ED2K_RPC_IS_IDLE "${conf}"; then
                echo -e "$(DATE_TIME) ${INFO} ED2K lists updated, restarting Aria2 to apply ..."
                systemctl restart aria2 && rm -f "${pending}"
            else
                touch "${pending}"
                echo -e "$(DATE_TIME) ${INFO} ED2K lists updated; Aria2 has active tasks, deferred restart (will retry next daily run)."
            fi
        elif [[ -f ${pending} ]]; then
            if ED2K_RPC_IS_IDLE "${conf}"; then
                echo -e "$(DATE_TIME) ${INFO} ED2K lists pending from earlier update, restarting Aria2 to apply ..."
                systemctl restart aria2 && rm -f "${pending}"
            else
                echo -e "$(DATE_TIME) ${INFO} ED2K lists still pending; Aria2 has active tasks, keep waiting."
            fi
        fi
    fi
}

command -v curl >/dev/null 2>&1 || {
    echo -e "$(DATE_TIME) ${ERROR} curl is not installed."
    exit 1
}

if [ "$1" = "cat" ]; then
    GET_TRACKERS
    ECHO_TRACKERS
elif [ "$1" = "RPC" ]; then
    RPC_ADDRESS="$2/jsonrpc"
    RPC_SECRET="$3"
    GET_TRACKERS
    ECHO_TRACKERS
    ADD_TRACKERS_REMOTE_RPC
elif [ "$2" = "RPC" ]; then
    GET_TRACKERS
    ECHO_TRACKERS
    ADD_TRACKERS
    echo
    ADD_TRACKERS_LOCAL_RPC
    UPDATE_ED2K_LISTS "${ARIA2_CONF}"
else
    GET_TRACKERS
    ECHO_TRACKERS
    ADD_TRACKERS
    UPDATE_ED2K_LISTS "${ARIA2_CONF}"
fi
exit 0
