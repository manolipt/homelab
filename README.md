# Manoli's Homelab Configuration

## Bootstrap

### 1. Copy Over 1Password Secrets

To start the system up, the following contents are required in the `/opt/secrets` directory of the host server:

```text
/opt/secrets/
|- 1password-credentials.json  # Generates when creating a 1Password Connect server. Set owner to 999:999
|- webhook_secret              # See docs/webhooks.md. Set owner to root:root
|- op_connect_token            # Generates when creating a 1Password Connect server. Set owner to root:root
```

After generating the 1Password items in a vault, they can be copied over as follows with the 1Password CLI:

```sh
# 1. make the folder, temporarily owned by you
ssh -t homelab 'sudo mkdir -p /opt/secrets && sudo chown "$USER" /opt/secrets'

# 2. credentials file (saved in 1Password as a Document)
op document get "Homelab Credentials File" --vault Homelab |
  ssh homelab 'umask 077; cat > /opt/secrets/1password-credentials.json'

# 3. Connect token
op read --no-newline "op://Homelab/Homelab Access Token/credential" |
  ssh homelab 'umask 077; cat > /opt/secrets/op_connect_token'

# 4. lock down ownership and permissions
ssh -t homelab 'cd /opt/secrets &&
  sudo chown 999:999 1password-credentials.json &&
  sudo chown root:root op_connect_token . &&
  sudo chmod 400 1password-credentials.json op_connect_token &&
  sudo chmod 700 .'
```

### 2. Give doco-cd access to the VPS

doco-cd deploys to the VPS over SSH through a Docker context named `domain-proxy`. It uses its own passphrase-free key, which lives only on the homelab server. Both machines must be on the tailnet, and Docker must already be installed on the VPS.

`domain-proxy` below is the VPS's MagicDNS name. `<HOMELAB_TAILSCALE_IP>` is the output of `tailscale ip -4` on the homelab.

On the homelab, create the key:

```sh
sudo mkdir -p /opt/secrets/vps/ssh /opt/secrets/vps/docker
sudo ssh-keygen -t ed25519 -N "" -C doco-cd@homelab -f /opt/secrets/vps/ssh/id_ed25519
sudo cat /opt/secrets/vps/ssh/id_ed25519.pub
```

On the VPS, from an admin login, create the `deploy` user. It has no password and no `sudo`, but its `docker` group membership is effectively root access.

```sh
sudo adduser --disabled-password --gecos "" deploy
sudo usermod -aG docker deploy
sudo install -d -m 700 -o deploy -g deploy /home/deploy/.ssh
sudo nano /home/deploy/.ssh/authorized_keys
sudo chown deploy:deploy /home/deploy/.ssh/authorized_keys
sudo chmod 600 /home/deploy/.ssh/authorized_keys
```

The line to put in `authorized_keys` is the public key with these restrictions in front. `from=` needs an IP address, not a MagicDNS name, and `restrict` blocks interactive shells.

```text
from="<HOMELAB_TAILSCALE_IP>",restrict ssh-ed25519 AAAA... doco-cd@homelab
```

Back on the homelab, record the VPS host key, then compare its fingerprint with the one on the VPS:

```sh
ssh-keyscan -t ed25519 domain-proxy | sudo tee /opt/secrets/vps/ssh/known_hosts
sudo ssh-keygen -lf /opt/secrets/vps/ssh/known_hosts
# On the VPS: ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```

Create the context and test the connection:

```sh
sudo DOCKER_CONFIG=/opt/secrets/vps/docker docker context create domain-proxy \
  --docker host=ssh://deploy@domain-proxy

sudo ssh -T \
  -i /opt/secrets/vps/ssh/id_ed25519 \
  -o UserKnownHostsFile=/opt/secrets/vps/ssh/known_hosts \
  -o IdentitiesOnly=yes \
  deploy@domain-proxy docker info
```

Mount the key and context into the `doco-cd` service in `compose/doco-cd/compose.yaml`:

```yaml
    volumes:
      - /opt/secrets/vps/ssh:/root/.ssh:ro
      - /opt/secrets/vps/docker:/root/.docker:ro
```


### 3. Bootstrap doco-cd

Follow [the official doco-cd bootstrap docs](https://doco.cd/latest/Getting-Started/) for self-updating instances.

Once doco-cd has reployed, check the connection to `domain-proxy` from inside the container:

```sh
docker exec doco-cd ssh -T deploy@domain-proxy docker system dial-stdio </dev/null && echo ok
```

To deploy a stack to the VPS, add `context: domain-proxy` to its entry in `.doco-cd.yml`. Bind-mount paths in that stack refer to files on the VPS, not in this repo, so supply config files inline with Compose `configs:` and `content:`.

## Docs

- [VPS setup and monitoring](docs/vps-setup.md)
- [Jellyfin](docs/jellyfin.md)
- [Private DNS](docs/dns.md)
- [Deploy webhooks](docs/webhooks.md)
- [Actual Budget](docs/actual.md)
- [Nutrition: Mealie and SparkyFitness](docs/nutrition.md)
- [Shared PostgreSQL](docs/postgres.md)
