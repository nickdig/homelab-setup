# Nextcloud on local k3s

Repeatable Nextcloud install for a one-node k3s cluster. [k3d](https://k3d.io/) v5.9.0 runs that cluster in Docker and publishes Nextcloud at <http://localhost:8080>. The Service listens on the cluster load balancer, and k3d maps it to localhost only.

Run the commands below from the repository root.

## Prerequisites

Docker must be installed and running. Then install k3d and kubectl:

```bash
curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | TAG=v5.9.0 bash
curl -sL "https://dl.k8s.io/release/$(curl -sL https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" -o /tmp/kubectl
sudo install -m 0755 /tmp/kubectl /usr/local/bin/kubectl
```

On arm64, use `arm64` instead of `amd64` in the kubectl URL.

## Configure

```bash
cp nextcloud/.env.example nextcloud/.env
```

Edit `nextcloud/.env` and replace every `change-me` password. `.env` is gitignored. `deploy.sh` refuses those placeholders.

## Start the cluster

```bash
./nextcloud/cluster-up.sh
```

That runs:

```bash
k3d cluster create nextcloud \
  --servers 1 \
  --agents 0 \
  --port "8080:80@loadbalancer" \
  --k3s-arg "--disable=traefik@server:0" \
  --wait
kubectl config use-context k3d-nextcloud
kubectl wait --for=condition=Ready node --all --timeout=180s
```

Traefik is disabled so port 80 belongs to Nextcloud. k3s local-path storage stays enabled for the volumes.

## Deploy Nextcloud

```bash
./nextcloud/deploy.sh
```

The script checks that the `k3d-nextcloud` context exists, creates namespace `nextcloud`, creates Secret `nextcloud-secrets` from `.env`, and applies `nextcloud/manifests/`.

The manifests run:

- `nextcloud:35.0.4-apache` with an 8Gi volume at `/var/www/html`
- `mariadb:11.8.10` with an 8Gi volume at `/var/lib/mysql`
- a LoadBalancer Service on port 80

MariaDB stays on a ClusterIP inside the cluster. Admin and database passwords are applied on first initialization. After you change them, run the reset command below, then start and deploy again.

## Check

```bash
./nextcloud/check.sh
```

That runs:

```bash
kubectl --context k3d-nextcloud -n nextcloud get pods,svc,pvc
curl -fsS --retry 12 --retry-delay 5 --retry-connrefused --max-time 15 http://localhost:8080/status.php
```

Open <http://localhost:8080> and sign in with `NC_ADMIN_USER` and `NC_ADMIN_PASSWORD` from `nextcloud/.env`. The first start can take several minutes while the images download and Nextcloud installs.

## Tear down

Deletes the Nextcloud namespace, workloads, and persistent volumes. The local k3s cluster keeps running.

```bash
./nextcloud/teardown.sh
```

That runs:

```bash
kubectl --context k3d-nextcloud delete namespace nextcloud --timeout=180s
```

## Reset

Deletes the local k3s cluster and the volume data k3d stored for it. Passwords in `nextcloud/.env` stay on disk.

```bash
./nextcloud/reset.sh
```

That runs:

```bash
k3d cluster delete nextcloud
```

Start over with `./nextcloud/cluster-up.sh` and `./nextcloud/deploy.sh`.
