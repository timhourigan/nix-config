# Secrets

Secrets are managed with [sops-nix](https://github.com/Mic92/sops-nix) and
[age encryption](https://github.com/FiloSottile/age). They are stored encrypted
in `secrets/secrets.yaml`, for the public keys listed in `.sops.yaml`: user keys
for editing the secrets, and host keys for decrypting them on each host.

## Editing Secrets

Both commands require a private key, whose public key is in `.sops.yaml`.

```shell
# Create/Modify secrets in the default editor
make modify-secrets

# Re-encrypt the secrets, after adding/removing keys in `.sops.yaml`
make update-secrets
```

## Adding a User Key

```shell
# Create path for Age key
mkdir -p ~/.config/sops/age

# Create a private key - Prints the public key: age1...
nix shell nixpkgs#age -c age-keygen -o ~/.config/sops/age/keys.txt

# Optional - Print the public key again at a later point: age1...
nix shell nixpkgs#age -c age-keygen -y ~/.config/sops/age/keys.txt
```

- Add the public key (**Not** the private key) to `.sops.yaml`, under both
  `keys` and `creation_rules`

- On a machine with a key already in `.sops.yaml`, re-encrypt the secrets with
  `make update-secrets` and commit the changes

## Adding a Host Key

Hosts decrypt secrets using their SSH host key, converted to an age key. All
hosts need this, as `hosts/common` uses a secret for systemd failure
notifications.

- On the new host, get its public age key, generated from its SSH host key

  ```shell
  nix run nixpkgs#ssh-to-age -- -i /etc/ssh/ssh_host_ed25519_key.pub
  ```

- On the existing host with the user age key, add the new key to
  `.sops.yaml` under both `keys` and `creation_rules`, then re-encrypt
  the secrets for it

  ```shell
  make update-secrets
  ```

- On the existing host, commit the changes to the branch and push it

- On the new host, pull the changes and switch to them

  ```shell
  git pull
  sudo make switch-nixos
  ```

## Using Secrets in Nix

```nix
{ config, ... }:

{
  modules.secrets.sops-nix.enable = true;

  # Declare the secret, by its key in `secrets/secrets.yaml`
  sops.secrets."freshrss/password" = {
    owner = "freshrss";
  };

  # Reference the path of the decrypted secret
  modules.services.freshrss.passwordFile = config.sops.secrets."freshrss/password".path;
}
```

See `modules/secrets/sops-nix/default.nix`, `hosts/common/secrets.nix` and
`hosts/opx7070/configuration.nix` for examples.

## Setup From Scratch

For a new repository, create a `.sops.yaml` alongside `flake.nix`, with the
public key, then create the secrets file with `make modify-secrets`.

<!--- editorconfig-checker-disable --->

```yaml
keys:
  - &primary age1...
creation_rules:
  - path_regex: secrets/secrets.yaml$
    key_groups:
      - age:
          - *primary
```

<!--- editorconfig-checker-enable --->

> [!NOTE]
> This is a basic example. See `.sops.yaml` in this repository, for a more
> complete setup, with multiple public keys from users and hosts.
