# Repository server

What runs on wignix.net to serve the package repository over SSH. Three
accounts, none with a password or an interactive shell session:

| account | what it can do | who gets in |
|---|---|---|
| `repo` | read `/srv/wignix` over SFTP, chrooted there | every enrolled key |
| `enroll` | enrol the key it logged in with | any key |
| `publish` | rsync into `/srv/wignix` | the publisher's key |

`/srv/wignix/x86_64` and `/srv/wignix/i586` are the repositories; clients
read them as `ssh://repo@wignix.net/x86_64` and `.../i586`. `/srv/wignix/sandy`,
the old W520 repository, stays until the machines installed from it have
moved to x86_64.

## Setting up

On the server (Debian), as root, with this directory copied over:

```
./setup.sh publisher.pub
```

`publisher.pub` is the public key of whoever runs `publish-repo.sh`.
Running `setup.sh` again applies changed files and replaces the
publisher's key. It installs:

```
/etc/ssh/sshd_config.d/wignix.conf    the three Match blocks
/usr/lib/wignix/wignix-keys           key lookup for repo and enroll
/usr/lib/wignix/wignix-enroll-add     what an enroll login runs
/var/lib/wignix/repo_keys             the enrolled keys
```

## Enrolment

A machine runs `wignix-enroll` (package of the same name) as the user who
runs `sudo xbps-install`. It creates `~/.ssh/id_ed25519` if the user has no
key, logs in as `enroll`, and checks that `repo` then lets it in.

sshd lets any key log in as `enroll`; the login proves the client holds
the private half, and `wignix-enroll-add` appends the public half to
`repo_keys`. Nothing the client sends is read. `repo` logins are checked
against that file by `wignix-keys`.

Enrolment is open: anyone who can reach the server can enrol a key and
read the repository. The keys make access countable and revocable.

`repo_keys` has one line per key:

```
<type> <key> <unix time of enrolment> <address it came from>
```

- Revoke a key: delete its line.
- Limits: 32 keys per address, 200,000 in all (`wignix-enroll-add`).

## Publishing

`publish-repo.sh` in `wignix-mklive` (each branch has its own) ends with

```
rsync -a --delete <staged repo>/ publish@wignix.net:<branch>/
```

The publisher's key is bound to `rrsync -wo /srv/wignix`: it can write
below that directory and do nothing else.

## Host key

Clients check the server's key strictly; it ships in the `xbps` package
(`srcpkgs/xbps/files/ssh_known_hosts` in `wignix-packages`). If the server
is reinstalled, keep `/etc/ssh/ssh_host_ed25519_key*`, or every installed
machine loses the repository until its `xbps` is replaced by hand.
