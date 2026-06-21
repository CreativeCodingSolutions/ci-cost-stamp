#!/bin/bash
set -euo pipefail

REPO="${GITHUB_REPOSITORY}"
EVENT=$(cat "${GITHUB_EVENT_PATH}")
ACTION=$(echo "${EVENT}" | jq -r '.action')

if [ "${ACTION}" != "completed" ]; then
  echo "Event action is '${ACTION}', not 'completed'. Skipping."
  exit 0
fi

RUN=$(echo "${EVENT}" | jq '.workflow_run')
RUN_ID=$(echo "${RUN}" | jq -r '.id')
RUN_NAME=$(echo "${RUN}" | jq -r '.name')
CONCLUSION=$(echo "${RUN}" | jq -r '.conclusion')
STARTED_AT=$(echo "${RUN}" | jq -r '.run_started_at')
UPDATED_AT=$(echo "${RUN}" | jq -r '.updated_at')
HEAD_BRANCH=$(echo "${RUN}" | jq -r '.head_branch')
HEAD_SHA=$(echo "${RUN}" | jq -r '.head_sha')
HEAD_REPO=$(echo "${RUN}" | jq -r '.head_repository.full_name')
RUN_URL=$(echo "${RUN}" | jq -r '.html_url')

START_SEC=$(date -d "${STARTED_AT}" +%s 2>/dev/null || date -j -f "%Y-%m-%dT%H:%M:%SZ" "${STARTED_AT}" +%s 2>/dev/null)
END_SEC=$(date -d "${UPDATED_AT}" +%s 2>/dev/null || date -j -f "%Y-%m-%dT%H:%M:%SZ" "${UPDATED_AT}" +%s 2>/dev/null)
DURATION_SEC=$(( END_SEC - START_SEC ))
DURATION_MIN=$(echo "scale=2; ${DURATION_SEC} / 60" | bc)

if [ -n "${INPUT_RATE}" ] && [ "${INPUT_RATE}" != "" ]; then
  RATE="${INPUT_RATE}"
else
  JOBS=$(gh api "/repos/${REPO}/actions/runs/${RUN_ID}/jobs" --jq '.jobs[]' 2>/dev/null || echo "{}")
  RUNNER_LABEL=$(echo "${JOBS}" | jq -r '.runner_label // "ubuntu-latest"' | head -1)

  case "${RUNNER_LABEL}" in
    *4-core*|*4core*) RATE=0.032 ;;
    *8-core*|*8core*) RATE=0.064 ;;
    *16-core*|*16core*) RATE=0.128 ;;
    *windows*) RATE=0.016 ;;
    *macos*14*|*macos*latest*|*macos-15*) RATE=0.08 ;;
    *macos*13*|*macos-12*) RATE=0.08 ;;
    *macos*xlarge*|*macos-13-xlarge*) RATE=0.12 ;;
    *macos*3xlarge*|*macos-13-3xlarge*) RATE=0.24 ;;
    *) RATE=0.008 ;;
  esac
fi

COST=$(echo "scale=6; ${DURATION_MIN} * ${RATE}" | bc)
COST_DISPLAY=$(printf "%.4f" "${COST}")

echo "Workflow: ${RUN_NAME} (#${RUN_ID})"
echo "Runner rate: $${RATE}/min"
echo "Duration: ${DURATION_MIN} min"
echo "Cost: $${COST_DISPLAY}"

if (( $(echo "${COST} < 0.01" | bc -l) )); then
  COST_STR="<\$0.01"
else
  COST_STR="\$ $(echo "scale=2; (${COST} + 0.005) / 1" | bc)"
fi

STATUS_ICON="✅"
if [ "${CONCLUSION}" != "success" ]; then
  STATUS_ICON="❌"
fi

if [ -n "${DURATION_SEC}" ] && [ "${DURATION_SEC}" -gt 0 ]; then
  MIN=$(echo "scale=0; ${DURATION_SEC} / 60" | bc)
  SEC=$(echo "scale=0; ${DURATION_SEC} % 60" | bc)
  DURATION_STR="${MIN}m ${SEC}s"
else
  DURATION_STR="${DURATION_MIN}m"
fi

if [ "${INPUT_COMMENT}" = "true" ]; then
  if [ "${HEAD_REPO}" = "${REPO}" ]; then
    PR_NUM=$(gh pr list --repo "${REPO}" --head "${HEAD_BRANCH}" --state open --json number --jq '.[0].number' 2>/dev/null || echo "")
    if [ -n "${PR_NUM}" ] && [ "${PR_NUM}" != "null" ] && [ -n "${PR_NUM}" ]; then
      COMMENT_BODY="${STATUS_ICON} **CI Cost:** ${COST_STR} (${DURATION_STR} on \`${RUNNER_LABEL:-unknown}\`)
_Workflow: [${RUN_NAME}](${RUN_URL})_"
      gh pr comment "${PR_NUM}" --repo "${REPO}" --body "${COMMENT_BODY}"
      echo "Posted cost comment on PR #${PR_NUM}"
    else
      COMMENT_BODY="${STATUS_ICON} **CI Cost:** ${COST_STR} (${DURATION_STR})
_Workflow: [${RUN_NAME}](${RUN_URL})_"
      gh api "/repos/${REPO}/commits/${HEAD_SHA}/comments" -f body="${COMMENT_BODY}" > /dev/null 2>&1 || true
      echo "Posted cost comment on commit ${HEAD_SHA}"
    fi
  fi
fi
