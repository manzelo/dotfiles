<p align="center">
  <img src="doc/dotzelo.png" alt="Dotzelo logo" width="220" />
</p>

<p align="center">
  <sub><em>Dedicated to my daughter Olympe <3</em></sub>
</p>

# Dotzelo

[<img src="doc/flags/gb.svg" width="24" height="16" alt="English"> English](#english) · [<img src="doc/flags/fr.svg" width="24" height="16" alt="Français"> Français](#français)

<a id="english"></a>

## <img src="doc/flags/gb.svg" width="24" height="16" alt="English"> English

A cozy terminal for **Ubuntu and WSL**, with a Git prompt, completion and Zsh suggestions.

Includes eza, bat, delta, fzf, keychain and JetBrains Mono Nerd Font.

### 🦊 Install

Tested on **Ubuntu 24.04**.
WSL also requires Windows PowerShell.

```bash
git clone https://github.com/manzelo/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash dotzelo.sh
```

**Keep this folder after installation:** your configuration uses it.
Zsh becomes your default shell. On WSL, Dotzelo configures Windows Terminal.
On native Ubuntu, select **JetBrainsMono Nerd Font** in your terminal settings.

Personal settings are preserved. Conflicting files get a backup alongside them
(`.dotzelo-backup`). To restore a file, remove its symlink and rename the backup
to the original filename.

### 🐱 Customize

| To change…                    | Edit…                              |
| ----------------------------- | ---------------------------------- |
| Personal settings and SSH key | `~/.config/dotzelo/zshrc.local`    |
| Git identity                  | `~/.gitconfig`                     |
| Shared aliases                | [zsh/aliases.zsh](zsh/aliases.zsh) |
| The prompt                    | [zsh/prompt.zsh](zsh/prompt.zsh)   |

In your personal settings, `DOTZELO_SSH_KEY=""` disables SSH key loading;
`GIT_AUTO_FETCH_ENABLED=false` disables automatic Git fetch.

### 🐸 Update

```bash
cd ~/dotfiles
git pull --ff-only
bash dotzelo.sh
```

### 🦉 Tests

From the repository root:

```bash
bash tests/run.sh
```

Tests use temporary files and leave your settings untouched.
[GitHub Actions](.github/workflows/tests.yml) also runs Docker tests, syntax checks,
ShellCheck and Windows Terminal tests.

<details>
<summary>🐻 Docker installation checks</summary>

With Docker running, check installation and reinstallation in the same Ubuntu
container, including file locations after each pass:

```bash
docker compose -f tests/docker/compose.yaml run -T --build --rm ubuntu bash -ec '
  /dotfiles/dotzelo.sh
  /dotfiles/tests/docker/xdg-layout.sh
  /dotfiles/dotzelo.sh
  /dotfiles/tests/docker/xdg-layout.sh
'
```

Debian must be rejected with `unsupported distribution` and exit status `1`:

```bash
docker compose -f tests/docker/compose.yaml run -T --rm debian
```

For update checks, see the [manual scenarios](doc/test-updates.md).

</details>

[MIT license](LICENSE)

---

<a id="français"></a>

## <img src="doc/flags/fr.svg" width="24" height="16" alt="Français"> Français

Un terminal cosy pour **Ubuntu et WSL**, avec un prompt Git, la complétion et les suggestions Zsh.

Inclus : eza, bat, delta, fzf, keychain et la police JetBrains Mono Nerd Font.

### 🦉 Installer

Testé sur **Ubuntu 24.04**.
Sous WSL, Windows PowerShell est aussi nécessaire.

```bash
git clone https://github.com/manzelo/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash dotzelo.sh
```

**Gardez ce dossier après l’installation :** votre configuration l’utilise.
Zsh devient votre shell par défaut. Sous WSL, Dotzelo configure Windows Terminal.
Sur Ubuntu natif, choisissez **JetBrainsMono Nerd Font** dans les préférences du terminal.

Vos réglages personnels sont conservés. Les fichiers en conflit sont sauvegardés
à côté des originaux (`.dotzelo-backup`). Pour restaurer un fichier, supprimez
son lien symbolique et redonnez à la sauvegarde le nom d’origine.

### 🦄 Personnaliser

| Pour modifier…                 | Ouvrez…                            |
| ------------------------------ | ---------------------------------- |
| Réglages personnels et clé SSH | `~/.config/dotzelo/zshrc.local`    |
| Identité Git                   | `~/.gitconfig`                     |
| Les alias partagés             | [zsh/aliases.zsh](zsh/aliases.zsh) |
| Le prompt                      | [zsh/prompt.zsh](zsh/prompt.zsh)   |

Dans vos réglages personnels, `DOTZELO_SSH_KEY=""` désactive le chargement SSH ;
`GIT_AUTO_FETCH_ENABLED=false` désactive le fetch Git automatique.

### 🐻 Mettre à jour

```bash
cd ~/dotfiles
git pull --ff-only
bash dotzelo.sh
```

### 🦊 Tests

À la racine du dépôt :

```bash
bash tests/run.sh
```

Les tests utilisent des fichiers temporaires et laissent vos réglages intacts.
[GitHub Actions](.github/workflows/tests.yml) exécute aussi les tests Docker,
les contrôles de syntaxe, ShellCheck et les tests Windows Terminal.

<details>
<summary>🐱 Vérifier l’installation avec Docker</summary>

Avec Docker démarré, vérifiez l’installation et la réinstallation dans le même
conteneur Ubuntu, ainsi que l’emplacement des fichiers après chaque passage :

```bash
docker compose -f tests/docker/compose.yaml run -T --build --rm ubuntu bash -ec '
  /dotfiles/dotzelo.sh
  /dotfiles/tests/docker/xdg-layout.sh
  /dotfiles/dotzelo.sh
  /dotfiles/tests/docker/xdg-layout.sh
'
```

Debian doit être refusé avec `unsupported distribution` et le code de sortie `1` :

```bash
docker compose -f tests/docker/compose.yaml run -T --rm debian
```

Pour tester les mises à jour : [scénarios manuels (en anglais)](doc/test-updates.md).

</details>

[Licence MIT](LICENSE)
