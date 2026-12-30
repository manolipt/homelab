# Manoli's Homelab Configuration

## Bootstrap

### 1. Copy Over 1Password Secrets

To start the system up, the following contents are required in the `/opt/secrets` directory of the host server:

```text
/opt/secrets/
|- 1password-credentials.json  # Generates when creating a 1Password Connect server. Set owner to 999:999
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

### 2. Bootstrap doco-cd

Follow [the official doco-cd bootstrap docs](https://doco.cd/latest/Getting-Started/) for self-updating instances.
