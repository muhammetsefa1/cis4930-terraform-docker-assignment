#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

response=$(mktemp)
mounted=$(mktemp)
trap 'rm -f "$response" "$mounted"' EXIT

echo 'Testing HTTP from Alpine: docker exec test-client wget -qO- http://web'
docker exec test-client wget -T 5 -qO- http://web > "$response"
expected=${EXPECTED_TEXT:-CIS4930 Infrastructure Validation}
if ! grep -Fq "$expected" "$response"; then
  echo "FAIL: HTTP response did not contain expected text: $expected" >&2
  exit 1
fi
echo 'PASS: Alpine reached Nginx by container name web and received the custom page.'

docker exec web cat /usr/share/nginx/html/index.html > "$mounted"
if ! cmp -s site/index.html "$mounted" || ! cmp -s site/index.html "$response"; then
  echo 'FAIL: mounted content or HTTP response differs from site/index.html.' >&2
  exit 1
fi
echo 'PASS: bind-mounted index.html matches both the container file and HTTP response.'
echo 'PASS: all infrastructure smoke tests passed (exit 0).'
