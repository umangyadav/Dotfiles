# ~/.bashrc: executed by bash(1) for non-login shells.
# see /usr/share/doc/bash/examples/startup-files (in the package bash-doc)
# for examples

# If not running interactively, don't do anything
case $- in
    *i*) ;;
      *) return;;
esac

# don't put duplicate lines or lines starting with space in the history.
# See bash(1) for more options
HISTCONTROL=ignoreboth

# append to the history file, don't overwrite it
shopt -s histappend

# for setting history length see HISTSIZE and HISTFILESIZE in bash(1)
HISTSIZE=1000
HISTFILESIZE=2000

# check the window size after each command and, if necessary,
# update the values of LINES and COLUMNS.
shopt -s checkwinsize

# If set, the pattern "**" used in a pathname expansion context will
# match all files and zero or more directories and subdirectories.
#shopt -s globstar

# make less more friendly for non-text input files, see lesspipe(1)
[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

# set variable identifying the chroot you work in (used in the prompt below)
if [ -z "${debian_chroot:-}" ] && [ -r /etc/debian_chroot ]; then
    debian_chroot=$(cat /etc/debian_chroot)
fi

# set a fancy prompt (non-color, unless we know we "want" color)
case "$TERM" in
    xterm-color|*-256color) color_prompt=yes;;
esac

# uncomment for a colored prompt, if the terminal has the capability; turned
# off by default to not distract the user: the focus in a terminal window
# should be on the output of commands, not on the prompt
#force_color_prompt=yes

if [ -n "$force_color_prompt" ]; then
    if [ -x /usr/bin/tput ] && tput setaf 1 >&/dev/null; then
	# We have color support; assume it's compliant with Ecma-48
	# (ISO/IEC-6429). (Lack of such support is extremely rare, and such
	# a case would tend to support setf rather than setaf.)
	color_prompt=yes
    else
	color_prompt=
    fi
fi

if [ "$color_prompt" = yes ]; then
    PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
else
    PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w\$ '
fi
unset color_prompt force_color_prompt

# If this is an xterm set the title to user@host:dir
case "$TERM" in
xterm*|rxvt*)
    PS1="\[\e]0;${debian_chroot:+($debian_chroot)}\u@\h: \w\a\]$PS1"
    ;;
*)
    ;;
esac

# enable color support of ls and also add handy aliases
if [ -x /usr/bin/dircolors ]; then
    test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
    alias ls='ls --color=auto'
    #alias dir='dir --color=auto'
    #alias vdir='vdir --color=auto'

    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
fi

# colored GCC warnings and errors
#export GCC_COLORS='error=01;31:warning=01;35:note=01;36:caret=01;32:locus=01:quote=01'

# some more ls aliases
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

# Add an "alert" alias for long running commands.  Use like so:
#   sleep 10; alert
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

# Alias definitions.
# You may want to put all your additions into a separate file like
# ~/.bash_aliases, instead of adding them here directly.
# See /usr/share/doc/bash-doc/examples in the bash-doc package.

if [ -f ~/.bash_aliases ]; then
    . ~/.bash_aliases
fi

# enable programmable completion features (you don't need to enable
# this, if it's already enabled in /etc/bash.bashrc and /etc/profile
# sources /etc/bash.bashrc).
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

# Show git branch name
force_color_prompt=yes
color_prompt=yes
parse_git_branch() {
 git branch 2> /dev/null | sed -e '/^[^*]/d' -e 's/* \(.*\)/(\1)/'
}
if [ "$color_prompt" = yes ]; then
 PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[01;31m\]$(parse_git_branch)\[\033[00m\]\$ '
else
 PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w$(parse_git_branch)\$ '
fi
unset color_prompt force_color_prompt
alias m="make -j$(nproc)"
alias python='python3'
# dr [-n|--name NAME] [docker-run-options...] IMAGE
# Start, or reattach to, a persistent dev container that runs as the host user.
# The container is named after the image (or NAME), so rerunning dr reuses it.
# Remove it with: docker rm -f NAME
dr() {
  local name="" img uid gid wd cert="/usr/local/share/ca-certificates/AMD_CA.crt"
  case $1 in
    -n|--name) name=$2; shift 2 ;;
    --name=*) name=${1#--name=}; shift ;;
  esac
  if (( $# == 0 )) || [[ " $* " == *" --name "* || " $* " == *" --name="* ]]; then
    echo 'usage: dr [-n|--name NAME] [docker-run-options...] IMAGE' >&2
    return 1
  fi
  img=${!#}
  uid=$(id -u)
  gid=$(id -g)
  [[ -n $name ]] || name="dr-$(printf %s "$img" | tr -c 'A-Za-z0-9_.-' '-')"

  if docker container inspect "$name" &>/dev/null; then
    (( $# > 1 )) && echo "dr: reusing $name; options ignored (docker rm -f $name to recreate)" >&2
    docker start "$name" >/dev/null || return 1
  else
    local imgpath
    docker image inspect "$img" &>/dev/null || docker pull "$img" || return 1
    imgpath=$(docker image inspect -f '{{range .Config.Env}}{{println .}}{{end}}' "$img" | sed -n 's/^PATH=//p')
    local -a opts=(
      --name "$name" --hostname "${name:0:63}" --init
      --user "$uid:$gid"
      -v "$HOME:$HOME"
      -v "$HOME/.ssh:$HOME/.ssh:ro"
      --device=/dev/kfd --device=/dev/dri
      --group-add "$(getent group video | cut -d: -f3)"
      --group-add "$(getent group render | cut -d: -f3)"
      --cap-add=SYS_PTRACE --security-opt seccomp=unconfined
      --shm-size=16g --ulimit memlock=-1 --ulimit stack=67108864
      -e HOME="$HOME"
      # Keep host-only Python packages in ~/.local out of the image's Python.
      -e PYTHONNOUSERSITE=1
      # Per-container Triton CMake dir, relative to the repo root; the default
      # one is shared with host builds and caches their compiler choice.
      -e TRITON_BUILD_DIR="build/$name"
      -e PATH="/opt/dev/bin:${imgpath:-/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin}"
      -w "$HOME/repo"
    )
    [[ -d /data/umayadav ]] && opts+=(-v /data/umayadav:/data/umayadav)
    if [[ -f $cert ]]; then
      opts+=(-v "$cert:$cert:ro" -e NODE_EXTRA_CA_CERTS="$cert")
      # Debian/Ubuntu CA bundle; pointing these at a missing file would break TLS.
      if docker run --rm --entrypoint test "$img" -f /etc/ssl/certs/ca-certificates.crt; then
        opts+=(-e REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt
               -e SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt)
      fi
    fi
    # Override the image's ENTRYPOINT so the container just idles.
    docker run -d "${opts[@]}" --entrypoint sleep "$@" infinity >/dev/null || return 1
    echo "Container: $name  (remove with: docker rm -f $name)"
  fi

  # One-time root setup: user/group entries, sudo, CA trust, apt wrappers, and
  # a user-writable venv at /opt/dev layered over the image's Python packages.
  # Also runs for a reused container whose setup never finished or is older
  # (bump the marker version when the setup changes).
  if ! docker exec "$name" test -f /etc/dr-setup-v2; then
    docker exec -i -u root \
      -e uid="$uid" -e gid="$gid" \
      -e gpugids="$(getent group video | cut -d: -f3) $(getent group render | cut -d: -f3)" \
      -e pwent="$(getent passwd "$uid")" -e grent="$(getent group "$gid")" \
      "$name" bash -s <<'EOF'
set -e
trap '[ $? -eq 0 ] && touch /etc/dr-setup-v2' EXIT
# On a rerun, /opt/dev may already exist; use the image's own python3.
PATH=${PATH#/opt/dev/bin:}
getent passwd "$uid" >/dev/null || echo "$pwent" >> /etc/passwd
getent group "$gid" >/dev/null || echo "${grent:-hostgroup:x:$gid:}" >> /etc/group
for g in $gpugids; do
  getent group "$g" >/dev/null || echo "hostgroup$g:x:$g:" >> /etc/group
done
command -v update-ca-certificates >/dev/null && update-ca-certificates >/dev/null 2>&1 || true
if command -v apt-get >/dev/null; then
  # Images ship with empty package lists; fill them so apt-get install works.
  apt-get update -qq >/dev/null 2>&1 || echo "dr: apt-get update failed" >&2
  if ! command -v sudo >/dev/null; then
    echo "dr: installing sudo" >&2
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq sudo >/dev/null 2>&1 \
      || echo "dr: could not install sudo" >&2
  fi
fi
if [ -d /etc/sudoers.d ]; then
  echo "#$uid ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/hostuser
  chmod 0440 /etc/sudoers.d/hostuser
  # apt-get/apt wrappers ahead of /usr/bin on PATH, so they work without
  # typing sudo, from scripts too. sudo's secure_path skips /opt/dev/bin.
  mkdir -p /opt/dev/bin
  for cmd in apt-get apt; do
    [ -x "/usr/bin/$cmd" ] || continue
    printf '#!/bin/sh\n[ "$(id -u)" = 0 ] && exec /usr/bin/%s "$@"\nexec sudo /usr/bin/%s "$@"\n' \
      "$cmd" "$cmd" > "/opt/dev/bin/$cmd"
    chmod 0755 "/opt/dev/bin/$cmd"
  done
else
  echo "dr: sudo is not available in this image" >&2
fi
if ! command -v python3 >/dev/null; then
  echo "dr: no python3 in this image; skipping the /opt/dev venv" >&2
  exit 0
fi
# The image's Triton would shadow an editable install of the repo.
python3 -m pip uninstall -y -q triton pytorch-triton-rocm 2>/dev/null || true
# All of the image's site dirs (a venv, conda, or Debian's dist-packages).
# Read them before creating the venv: /opt/dev/bin is first on PATH.
base=$(python3 -c 'import site; print("\n".join(site.getsitepackages()))')
if ! python3 -m venv --without-pip /opt/dev; then
  echo "dr: python3 -m venv failed; skipping the /opt/dev venv" >&2
  rm -f /opt/dev/bin/python*
  exit 0
fi
echo "$base" > "$(/opt/dev/bin/python3 -c 'import sysconfig; print(sysconfig.get_path("purelib"))')/base-image.pth"
printf '#!/bin/sh\nexec /opt/dev/bin/python3 -m pip "$@"\n' > /opt/dev/bin/pip
chmod +x /opt/dev/bin/pip
ln -sf pip /opt/dev/bin/pip3
chown -R "$uid:$gid" /opt/dev
EOF
    [[ $? -eq 0 ]] || { echo "dr: setup failed; remove with docker rm -f $name" >&2; return 1; }
  fi

  # Open the shell in the current directory when it is mounted in the container.
  case $PWD in
    "$HOME"|"$HOME"/*|/data/umayadav|/data/umayadav/*) wd=$PWD ;;
    *) wd=$HOME/repo ;;
  esac
  docker exec -it -w "$wd" "$name" bash
}

# Host-only tools in ~/.local/bin use the host's Python; keep them out of containers.
[[ -f /.dockerenv ]] || export PATH="$HOME/.local/bin:$PATH"
export NODE_EXTRA_CA_CERTS=/usr/local/share/ca-certificates/AMD_CA.crt
