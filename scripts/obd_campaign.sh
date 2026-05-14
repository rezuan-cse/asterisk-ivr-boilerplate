#!/bin/bash

CAMPAIGN_NAME=$1
MSISDN_FILE=$2
SHORTCODE=$3
ASTERISK_SPOOL=/var/spool/asterisk/outgoing
CALL_FILE_DIR=/tmp/ivr_obd
SIP_TRUNK=operator-trunk
CONTEXT=IVR_ENTRY
EXTENSION=s
PRIORITY=1
MAX_RETRIES=2
RETRY_TIME=60
WAIT_TIME=30
CALLER_ID=${SHORTCODE}

if [ -z "${CAMPAIGN_NAME}" ] || [ -z "${MSISDN_FILE}" ] || [ -z "${SHORTCODE}" ]; then
    echo "Usage: $0 <campaign_name> <msisdn_file> <shortcode>"
    exit 1
fi

if [ ! -f "${MSISDN_FILE}" ]; then
    echo "MSISDN file not found: ${MSISDN_FILE}"
    exit 1
fi

mkdir -p ${CALL_FILE_DIR}

while IFS= read -r MSISDN; do
    MSISDN=$(echo "${MSISDN}" | tr -d '[:space:]')
    [ -z "${MSISDN}" ] && continue

    CALL_FILE="${CALL_FILE_DIR}/${CAMPAIGN_NAME}_${MSISDN}.call"

    cat > ${CALL_FILE} <<EOF
Channel: SIP/${MSISDN}@${SIP_TRUNK}
MaxRetries: ${MAX_RETRIES}
RetryTime: ${RETRY_TIME}
WaitTime: ${WAIT_TIME}
Context: ${CONTEXT}
Extension: ${EXTENSION}
Priority: ${PRIORITY}
Callerid: ${CALLER_ID}
SetVar: MSISDN=${MSISDN}
SetVar: SHORTCODE=${SHORTCODE}
SetVar: CAMPAIGN=${CAMPAIGN_NAME}
EOF

    chmod 777 ${CALL_FILE}
    cp ${CALL_FILE} ${ASTERISK_SPOOL}/
    sleep 0.1

done < "${MSISDN_FILE}"

echo "Campaign [${CAMPAIGN_NAME}] queued for shortcode [${SHORTCODE}]"
echo "Total files: $(wc -l < ${MSISDN_FILE})"
