#!/bin/bash

ASTERISK_BIN=/usr/sbin/asterisk
LOG_DIR=/var/log/ivr
ALERT_EMAIL=admin@yourdomain.com
THRESHOLD_CHANNELS=200

check_asterisk_running() {
    if ! pgrep -x asterisk > /dev/null; then
        echo "[$(date)] CRITICAL: Asterisk is not running" >> ${LOG_DIR}/monitor.log
        systemctl restart asterisk
        echo "Asterisk down - auto-restarted at $(date)" | mail -s "IVR ALERT: Asterisk Restarted" ${ALERT_EMAIL}
    fi
}

check_active_channels() {
    active=$(${ASTERISK_BIN} -rx "core show channels count" 2>/dev/null | grep "active call" | awk '{print $1}')
    if [ -z "${active}" ]; then
        active=0
    fi
    echo "[$(date)] Active channels: ${active}" >> ${LOG_DIR}/monitor.log
    if [ "${active}" -gt "${THRESHOLD_CHANNELS}" ]; then
        echo "High channel count: ${active} at $(date)" | mail -s "IVR ALERT: High Load" ${ALERT_EMAIL}
    fi
}

check_sip_trunk() {
    status=$(${ASTERISK_BIN} -rx "sip show peer operator-trunk" 2>/dev/null | grep "Status" | awk '{print $3}')
    if [[ "${status}" != *"OK"* ]]; then
        echo "[$(date)] WARNING: SIP trunk operator-trunk status: ${status}" >> ${LOG_DIR}/monitor.log
        echo "SIP trunk down: ${status} at $(date)" | mail -s "IVR ALERT: SIP Trunk Down" ${ALERT_EMAIL}
    fi
}

check_disk_space() {
    usage=$(df /var/lib/asterisk | tail -1 | awk '{print $5}' | tr -d '%')
    if [ "${usage}" -gt 85 ]; then
        echo "[$(date)] WARNING: Disk usage at ${usage}%" >> ${LOG_DIR}/monitor.log
        echo "Disk usage at ${usage}% on IVR server at $(date)" | mail -s "IVR ALERT: Disk Space" ${ALERT_EMAIL}
    fi
}

check_asterisk_running
check_active_channels
check_sip_trunk
check_disk_space
