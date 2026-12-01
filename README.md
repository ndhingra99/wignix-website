# wignix-website

The WigNix site, and the setup for the machine that serves the package
repository.

- `index.html` — the page.
- `server/` — what runs on wignix.net to serve the repository over SSH:
  the three accounts (`repo`, `enroll`, `publish`), the sshd
  configuration and the key helpers. `server/README.md` has the steps.
