# Code Rain

A lightweight, customizable terminal animation written entirely in Bash, made with AI assistance. Code
Rain continuously displays real source code in bright green on a black
background, either as smoothly scrolling lines or as simulated typing.
It was designed for Linux users who want a clean, full-screen coding display
without a graphical application, a compiler, or a heavyweight runtime.

Code Rain **does not execute any of the source code it displays**. The bundled
C, C++ and Go files are read as plain text. You can add your own files to the
`samples/` directory and the animation will use them automatically.

## Features

- Bright green text (#00FF41) against a pure black background.
- Left-aligned code, with indentation preserved.
- Two display modes: continuously scrolling lines and character-by-character
  typing.
- Upward or downward scrolling, with live direction changes.
- Adjustable speed, including while the animation is running.
- Pause, resume and quit from the keyboard.
- Responsive terminal dimensions: resizing the window, changing a tmux pane,
  or zooming the terminal updates the visible code.
- Optional dedicated full-screen Alacritty window using JetBrainsMono Nerd Font.
- Configurable initial font size and native Alacritty zoom shortcuts.
- Over 600 lines of bundled example code in C, C++ and Go.
- Automatic looping and discovery of updated code files.
- Restores the previous terminal screen, cursor and input settings on a normal
  exit or Ctrl+C.
- No compilation or installation of language-specific dependencies.

## Requirements

Code Rain is intended for Linux, including Ubuntu and Arch-based distributions
such as CachyOS. It requires Bash and common Linux utilities:

- Bash (4.1 or newer for dynamic file descriptors).
- GNU coreutils (`readlink`, `stty`, `sleep`).
- AWK.
- A terminal emulator that supports ANSI/VT escape sequences and truecolor.

For the optional full-screen launcher only:

- Alacritty.
- JetBrainsMono Nerd Font installed on your system (otherwise Alacritty may
  substitute another font).

You do **not** need a C compiler, C++ compiler, Go, Python, Node.js or any
other programming runtime to use the display.

If you're on Ubuntu and need the optional Alacritty window:

```bash
sudo apt update
sudo apt install alacritty
```

On Arch Linux or CachyOS:

```bash
sudo pacman -S alacritty
```

Package availability depends on your distribution and enabled repositories.
You can run Code Rain in your existing terminal without Alacritty.

## Installation

### From an extracted release archive

Use GitHub’s **Code → Download ZIP** option, or extract the packaged release archive if you have it. For the packaged release archive:

```bash
unzip code-rain-github.zip
cd code-rain
chmod +x code-rain.sh
```

Check that you have the current version:

```bash
./code-rain.sh --version
```

Expected output:

```text
Code Rain v5
```

If you downloaded the ZIP directly from GitHub, enter the extracted
`code-rain-main` directory instead.

### From GitHub

Clone the Code Rain repository:

```bash
git clone https://github.com/j-verb/code-rain.git
cd code-rain
chmod +x code-rain.sh
```

Keep the `samples/` folder next to the script. There is no build step.

### Optional: run Code Rain from anywhere

From inside the project directory, create a user-local symbolic link:

```bash
mkdir -p ~/.local/bin
ln -s "$(pwd)/code-rain.sh" ~/.local/bin/code-rain
```

If `~/.local/bin` isn't already in your PATH, add this line to `~/.bashrc`
and start a new shell:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Then use:

```bash
code-rain --fullscreen --type
```

Symbolic links work because Code Rain resolves the location of the actual
script before looking for the samples. Do not move or delete the original
project folder while using the link. No sudo is needed.

## Getting started

### Normal scrolling

```bash
./code-rain.sh
```

The display fills the terminal immediately with code. New lines enter from
the bottom and the text moves upward by default. Once it reaches the end
of the sample files it starts again. Press Q or Ctrl+C to stop.

### Full-screen display

```bash
./code-rain.sh --fullscreen
```

This launches a dedicated Alacritty window in full-screen mode with a black
background, bright green text, no window padding and JetBrainsMono Nerd Font.
It does not modify your Alacritty configuration file. If you run the script
without this option, it uses your current terminal and its current font.

The alternative screen used by Code Rain is separate from your ordinary
shell screen, so exiting the animation returns you to your previous terminal
view.

### Typing mode

```bash
./code-rain.sh --type
```

Typing mode starts with an empty screen and reveals the code one character at
a time. In the default upward direction, the first line begins at the top,
subsequent lines appear underneath it, and the text starts scrolling upward
once the screen is full. In downward mode, the initial line begins at the
bottom; new lines enter toward the top and the display scrolls downward.
Characters themselves are always typed left to right.

For a full-screen typing animation:

```bash
./code-rain.sh --fullscreen --type --font-size 16 --delay 0.015
```

### Choose the initial direction

```bash
./code-rain.sh --direction down
./code-rain.sh --direction up
```

Up means code moves up the screen. Down means code moves down the screen.
The source lines retain their usual top-to-bottom relationship when the
direction is reversed. In typing mode, a reversal adds subsequent lines
at the opposite end of the current text.

You can also change direction live with the arrow keys.

## Keyboard controls

| Key | Action |
| --- | --- |
| Up arrow | Scroll upward |
| Down arrow | Scroll downward |
| + or = | Increase the animation speed |
| - | Decrease the animation speed |
| Space | Pause or resume |
| Q | Quit |
| Ctrl+C | Quit |

Alacritty also provides native font controls, separate from the Bash controls:

| Key | Alacritty action |
| --- | --- |
| Ctrl + = or Ctrl + + | Increase font size |
| Ctrl + - | Decrease font size |
| Ctrl + 0 | Reset font size |

Plain + and - change the speed; Ctrl with those keys changes the font.
These zoom shortcuts depend on your terminal emulator and configuration.
They are Alacritty defaults on Linux. Code Rain responds to changes in the
terminal's available character rows and columns, but does not itself change
the font automatically when a window is resized.

## Command-line options

Run `./code-rain.sh --help` to view the built-in help.

| Option | Description |
| --- | --- |
| `--type` | Enable character-by-character typing mode |
| `--mode type` | Alternative way to enable typing mode |
| `--mode scroll` | Use normal line scrolling (default) |
| `--delay SECONDS` | Delay between animation steps |
| `--direction up` | Set initial upward scrolling (default) |
| `--direction down` | Set initial downward scrolling |
| `--fullscreen` | Launch a dedicated Alacritty full-screen window |
| `--font-size POINTS` | Initial Alacritty font size (4–100 points); requires --fullscreen |
| `--once` | Exit after one cycle of line steps |
| `--version`, `-V` | Show the program version |
| `--help`, `-h` | Show usage and controls |

Options may be combined, and their order does not matter.

### Understanding speed

Speed is controlled by the delay between animation steps, in seconds. A smaller
delay is faster; a larger delay is slower.

In normal scrolling mode each step is a new line. The default delay is 0.075
seconds. In typing mode each step reveals a character, with a default delay
of 0.02 seconds. Blank lines and line transitions also use a step, and actual
speed depends on terminal and system performance.

| Speed | Normal scrolling delay | Typing delay |
| --- | --- | --- |
| Very fast | 0.01 | 0.005 |
| Fast | 0.03 | 0.01 |
| Default | 0.075 | 0.02 |
| Slow | 0.15 | 0.05 |
| Very slow | 0.3 | 0.1 |

Examples:

```bash
# Fast scrolling
./code-rain.sh --delay 0.03

# Slow character-by-character typing
./code-rain.sh --type --delay 0.05

# Downward full-screen scroll
./code-rain.sh --fullscreen --direction down --delay 0.1

# Large-font typing animation
./code-rain.sh --fullscreen --type --font-size 22 --delay 0.02
```

The accepted delay range is 0 to 60 seconds, at millisecond precision.
In an interactive terminal, the minimum effective delay is 0.001 seconds.
You can fine-tune the speed with + and - during playback.

### Font sizes and window resizing

For a dedicated Alacritty window, choose an initial font size in points:

```bash
./code-rain.sh --fullscreen --font-size 12
./code-rain.sh --fullscreen --font-size 18
./code-rain.sh --fullscreen --font-size 24
```

A larger font displays fewer rows and columns. A smaller font displays more.
In a normal terminal or a tmux pane the system's terminal font setting
controls this, not Bash.

The renderer measures the real terminal dimensions continuously, including
while paused. Long lines are clipped at the right edge instead of wrapping,
which keeps the movement aligned. Tabs are displayed as four spaces.

### Run once or export the sample text

```bash
./code-rain.sh --once
```

This stops the animation after one cycle. If you change direction mid-cycle,
it still finishes after the same number of steps rather than guaranteeing
that every distinct line has been visited.

To export a single uncolored copy of all sample text:

```bash
./code-rain.sh --once --delay 0 > code-samples.txt
```

When output is redirected, Code Rain produces plain text rather than a live
animation. Without --once, non-terminal output is rejected to avoid an
unbounded stream.

## Add your own code

The repository includes four sample programs:

| File | Language | Subject |
| --- | --- | --- |
| `01-address.c` | C | IPv4/IPv6 address validation and formatting |
| `02-events.cpp` | C++ | Event priority queue |
| `03-resolver.go` | Go | Concurrent hostname resolution |
| `04-integrity.go` | Go | SHA-256 file integrity checks |

All samples are original examples written specifically for the display.
They are not executed. You can add more source code by copying plain-text
files into `samples/`.

```bash
cp ~/Development/go/example.go samples/05-example.go
cp ~/Development/c/example.c samples/06-example.c
```

Supported extensions are:

```text
.c  .cpp  .cc  .cxx  .h  .hpp  .go  .rs  .sh  .py  .java
```

Files are read in filename order. Empty, unreadable or unsupported files
are ignored; HTML is intentionally excluded. Use numbered prefixes to
control the display order. Sample files are reloaded at the next complete
cycle. You may need to restart the program if you want changes to appear
immediately.

Use text source code you are allowed to share. Avoid including credentials,
private keys, API tokens, or other sensitive information in the sample
directory, especially before pushing the repository to GitHub.

## Project layout

```text
code-rain/
├── code-rain.sh
├── README.md
├── CHANGELOG.md
├── .gitignore
├── samples/
│   ├── 01-address.c
│   ├── 02-events.cpp
│   ├── 03-resolver.go
│   └── 04-integrity.go
└── tests/
    └── smoke.sh
```

The application itself is a single Bash script. Sample sources are separated
from the script so the animation can be customized without modifying it.

## Troubleshooting

**Unknown option: --type or --direction**

Run `./code-rain.sh --version`. This release reports Code Rain v5. If the
version or usage is different, make sure you are executing the script from
the correct directory instead of an older copy.

**Permission denied**

```bash
chmod +x code-rain.sh
./code-rain.sh
```

You can also use `bash code-rain.sh` without changing permissions.

**No readable source files**

Check that `samples/` exists next to the real script and contains readable
files with supported extensions.

**Alacritty is not installed**

Install Alacritty if you want the optional dedicated full-screen window.
Alternatively, omit --fullscreen to use your own terminal window.

**JetBrainsMono Nerd Font is not appearing**

The font must be installed separately. If Fontconfig is available, list
matching installed fonts with:

```bash
fc-list | grep -i 'JetBrainsMono'
```

The launcher requests the font family JetBrainsMono Nerd Font. If that name
is not installed, your terminal can substitute another font. Font changes
are managed by the terminal emulator.

**Font controls or color look different**

Try running the display directly in Alacritty rather than inside a nested
terminal multiplexer. Custom keybindings, a terminal without truecolor
support, or remote sessions can change these behaviors.

**Terminal seems stuck after an abrupt stop**

First try pressing Q or Ctrl+C. A normal exit restores the previous screen
and input settings. If the process was forcibly killed, use the following
from your shell to restore normal terminal behavior:

```bash
stty sane
reset
```

## Development and tests

Run the Bash syntax and functional smoke tests:

```bash
bash tests/smoke.sh
```

The smoke tests verify the program version, argument handling, source-file
ordering and filtering, and uncolored output in both display modes. They
do not require Alacritty or a compiler. Interactive terminal controls and
font zoom should also be checked manually in a real terminal.

Suggested manual checks:

1. Run regular scrolling, then the typing mode.
2. Change speed and direction with the keyboard.
3. Pause, resize the window or pane, and resume.
4. Zoom the Alacritty font in and out.
5. Quit and verify that your shell returns to its previous state.
6. Add a new supported sample file and check that it appears after a loop.

## Publishing your own copy to GitHub

If you are preparing this repository for the first time, create an empty
repository named `code-rain` in GitHub. Choose Public or Private according
to your preference. Do not initialize it with a separate README, .gitignore
or license if you plan to push the files included here.

From inside the extracted project folder, initialize Git:

```bash
git init -b main
git add .
git status
git commit -m "Initial release of Code Rain"
git remote add origin https://github.com/YOUR-USERNAME/code-rain.git
git push -u origin main
```

Replace YOUR-USERNAME with your real GitHub username or organization.
Review `git status` before committing and make sure there are no private or
unwanted files. GitHub requires authenticated pushes; use your existing
Git credential setup, SSH key, or the GitHub CLI.

Alternatively, if you already have GitHub CLI installed and authenticated:

```bash
gh auth status
gh repo create code-rain --private --source=. --remote=origin --push
```

Run that command only after creating the local initial commit. Use
`--public` instead of `--private` if you intentionally want the project to
be publicly visible. The two publishing methods are alternatives, not steps
to perform together.

## License

A distribution license has not yet been selected by the project owner.
Before inviting public reuse, choose and add an appropriate license to
the repository.
