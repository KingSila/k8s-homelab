# Tooling setup (Git Bash, SSH keys, terminal tabs, document reading)

This is the working agreement for this repo on this Windows machine. Read it once; stop re-learning it per failure.

## 1. SSH keys to Azure VMs — best practice

**One canonical key pair**, in the real Windows user home:

- Private: `C:\Users\smoko\.ssh\k8s-homelab`
- Public: `C:\Users\smoko\.ssh\k8s-homelab.pub` (this is what Terraform injects via cloud-init)

Do **not** copy the private key into the repo or into another home directory.

**The trap in this environment:** the UCRT64/Git Bash prompt shows `~`, but here `~` expands to
`/c/agentfolders/DevOps/repos`, **not** `/c/Users/smoko`. So `ssh -i ~/.ssh/k8s-homelab ...` becomes
`/c/agentfolders/DevOps/repos/.ssh/k8s-homelab` and fails with `Permission denied (publickey)`.
`$env:USERPROFILE` is PowerShell syntax; in Git Bash it becomes `:USERPROFILE` and also fails.

**Use either of these (Git Bash):**

```bash
ssh -i /c/Users/smoko/.ssh/k8s-homelab azureuser@<public-ip>
scp -i /c/Users/smoko/.ssh/k8s-homelab -r scripts azureuser@<public-ip>:~/
```

or, now that config files are in place, plain:

```bash
ssh azureuser@<public-ip>
scp -r scripts azureuser@<public-ip>:~/
```

Config files created (both point at the one canonical key):

- `C:\Users\smoko\.ssh\config` — Windows user profile (what `ssh.exe` reads on Windows)
- `C:\agentfolders\DevOps\repos\.ssh\config` — the `~` this shell uses

Both keep a `Host *` default pointing at the canonical key and include a managed block for the lab aliases:

```
ssh k8s-cp
ssh k8s-w1
ssh k8s-w2
```

When Azure assigns new public IPs after a rebuild, refresh those aliases from the Terraform outputs:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/update-ssh-config.ps1
```

The Windows config also has `IdentitiesOnly yes` (safe here because this box has only one key).

**Azure IP reuse:** if a rebuilt VM gets an IP that was used before, `ssh` can refuse with
`Host key verification failed`. Fix it, don't fight it:

```bash
ssh-keygen -R <public-ip>
ssh -i /c/Users/smoko/.ssh/k8s-homelab azureuser@<public-ip>   # accept the new fingerprint once
```

**Cost rule:** these VMs bill hourly. Destroy the lab the same day:
`cd terraform && terraform destroy`, then `az group exists --name silas-k8s-<suffix>-rg` must be `false`.

## 2. Multiple Git Bash sessions in one window

**Use Windows Terminal** (already installed: `wt.exe`). It is the right tool on Windows: tabs, split panes, and direct launch into Git Bash. `tmux` inside Git Bash works but adds a second learning curve and is more fragile on Windows.

Add a Git Bash profile to Windows Terminal settings (`Settings → Open JSON file`), inside `profiles.list`:

```json
{
  "guid": "{2ece5bce-9b1a-5a2e-8f9f-3c2a1b4d5e6f}",
  "name": "Git Bash (repo)",
  "commandline": "\"C:\\Program Files\\Git\\bin\\bash.exe\" -l -i",
  "startingDirectory": "C:\\agentfolders\\DevOps\\repos",
  "icon": "C:\\Program Files\\Git\\mingw64\\share\\git\\git-for-windows.ico"
}
```

Keep the `guid` unique if you already have a Git Bash profile. Useful keys:

- `Ctrl+Shift+T` — new tab; `Ctrl+Tab` — next tab; `Ctrl+Shift+1..9` — jump to tab N
- `Ctrl+Shift+W` — close tab; `Alt+Shift+-` / `Alt+Shift+=` — split pane horizontally/vertically
- Launch from a prompt: `wt -p "Git Bash (repo)" -d C:\agentfolders\DevOps\repos`

Suggested layout for a lab session: tab 1 = control plane SSH, tab 2 = worker 1, tab 3 = worker 2, tab 4 = local Terraform/Git Bash. That removes the "which window was I in?" problem.

## 3. Reading DOCX / PDF without burning tokens

Do **not** feed a binary `.docx` or `.pdf` to an agent or paste its raw text into chat. Convert it to plain Markdown first, then read the `.md` file.

Tool from GitHub: **microsoft/markitdown** — <https://github.com/microsoft/markitdown>
(handles PDF, DOCX, PPTX, XLSX, images, HTML).

One-time install (Python 3.15 is at `C:\Python315\python.exe`):

```bash
python -m pip install "markitdown[pdf,docx]"
```

Then, before any agent reads the document:

```bash
markitdown path/to/document.docx > path/to/document.md
markitdown path/to/paper.pdf   > path/to/paper.md
```

If `markitdown` is not on PATH, use `python -m markitdown ...`. For PDFs only, `pdftotext -layout file.pdf file.txt` is a lighter fallback.

Then read `document.md` with the normal text reader. This strips embedded formatting/base64 noise and keeps token use proportional to the actual words. Never commit the generated `.md` if the source document is confidential.

## 4. Oh My Posh prompt (Git Bash)

Reference: <https://medium.com/@nel4nelson/setting-up-oh-my-posh-on-windows-git-bash-f58d456ddeb>.
That article uses Scoop; here we used the native `winget` route — no execution-policy change and no Scoop bootstrap:

```bash
winget install --id JanDeDobbeleer.OhMyPosh --exact \
  --accept-source-agreements --accept-package-agreements
oh-my-posh --version     # 33.4.2 at setup
```

Config is the existing theme `C:\Users\smoko\.config\oh-my-posh\agnoster.omp.json`. Two startup files were added/updated because this machine has two different `HOME` values:

- `C:\Users\smoko\.bashrc` → `eval "$(oh-my-posh init bash --config "$HOME/.config/oh-my-posh/agnoster.omp.json")"`
- `C:\agentfolders\DevOps\repos\.bashrc` → same but with the **absolute** config path (because `~` = repos in that shell)
- `C:\Users\smoko\.bash_profile` and `C:\agentfolders\DevOps\repos\.bash_profile` both source `.bashrc`, so login shells (`bash -l -i`, Windows Terminal profile) get the prompt too.

Verify in a new shell: `echo "$PROMPT_COMMAND"` should start with `_omp_hook`. PS1 itself stays empty until the hook paints the prompt — that is normal.

Fonts: the theme uses Powerline/Nerd glyphs. **Caskaydia Mono Nerd Font** is installed per-user at
`C:\Users\smoko\AppData\Local\Microsoft\Windows\Fonts\CaskaydiaMonoNerdFont*.ttf` (2026-12-19).
Final step: select `CaskaydiaMono Nerd Font` (or the `Mono` variant) in Git Bash Options → Text, and in the
Windows Terminal profile. Without it the prompt still works but icons render as boxes.
