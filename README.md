# Terraform & Docker: Infrastructure Validation

**Option 4 — Automated Infrastructure Validation**  
**Author:** Muhammet Hundur (individual project)

Terraform manages exactly two containers: Nginx (`web`) and an Alpine test client
(`test-client`), connected to one custom network (`cis4930-iac-validation`). A
read-only bind mount supplies the custom `site/index.html`. Only Nginx is published,
at `http://127.0.0.1:8081`; port 8081 avoids conflicts with the separate final project.

This models an infrastructure smoke test used to verify a newly deployed web service
before a release proceeds. The client tests real HTTP over Docker DNS (`http://web`),
rather than merely checking that containers are running.

## Run

Install Terraform >= 1.14 and Docker, start Docker, and clone this repository.
Run these commands from its root. On Docker Desktop, if Terraform cannot find the
daemon, set `export DOCKER_HOST="unix://$HOME/.docker/run/docker.sock"` first.

```sh
terraform version
docker version
docker ps
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
docker ps --filter network=cis4930-iac-validation
docker network inspect cis4930-iac-validation
docker exec test-client wget -qO- http://web
bash test.sh  # Asserts HTTP content and bind-mount contents; exits nonzero on failure.
# Collect verification output before destroying the environment.
terraform plan  # Expected: No changes.
terraform destroy
```

Alternatively, `bash verify.sh` records the full lifecycle in local `evidence/`
logs, including a second plan with exit code 0 and successful destruction. It also
demonstrates that `test.sh` rejects incorrect expected content with exit code 1.
Collect the logs before closing your terminal; the environment is destroyed by
the end of this script. Both scripts stop on unexpected failures.

The provider lock file is committed. Terraform state, saved plans, provider
downloads, and credentials are excluded from Git. Requires the container names
`web` and `test-client` and host port 8081 to be available.
