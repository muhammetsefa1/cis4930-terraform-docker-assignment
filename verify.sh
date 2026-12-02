#!/usr/bin/env bash
# Runs the full assignment lifecycle and retains terminal evidence locally.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p evidence
run() {
  local log=$1
  shift
  { printf '$'; printf ' %s' "$@"; printf '\n'; "$@"; } 2>&1 | tee "evidence/$log"
}
run setup.log bash -c 'terraform version; docker version; docker ps'
run init.log terraform init -input=false
run fmt.log terraform fmt -check -diff
run validate.log terraform validate
run plan.log terraform plan -input=false -no-color
run apply.log terraform apply -auto-approve -input=false -no-color
run containers.log docker ps --filter network=cis4930-iac-validation
run network.log docker network inspect cis4930-iac-validation
run connectivity.log docker exec test-client wget -qO- http://web
run mount.log docker inspect web --format '{{json .Mounts}}'
run test.log bash test.sh

# A deliberately wrong response assertion must fail: verifies the test gate itself.
set +e
EXPECTED_TEXT='THIS_TEXT_MUST_NOT_EXIST_4930' bash test.sh > evidence/negative-test.log 2>&1
negative_status=$?
set -e
cat evidence/negative-test.log
if [ "$negative_status" -ne 1 ]; then
  echo "FAIL: expected negative test exit 1, received $negative_status" >&2
  exit 1
fi
echo 'PASS: incorrect content assertion rejected with exit 1.' | tee -a evidence/negative-test.log
run idempotence.log terraform plan -input=false -no-color -detailed-exitcode
# Evidence has now been collected; destroy only this Terraform project's resources.
run destroy.log terraform destroy -auto-approve -input=false -no-color
run remaining-state.log terraform state list
run remaining-containers.log docker ps -a --filter network=cis4930-iac-validation
echo 'PASS: full lifecycle completed, second plan exit 0, infrastructure destroyed.'
