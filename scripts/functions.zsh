#!/bin/zsh

function nf() {
  # make and cd into a folder
  mkdir $1
  cd $1
}

# function vo() {
#   # find file in current dir and open in vim, custom text on binary file
#   fd -t f --hidden -d 2 | 
#       fzf --height 100% --multi --exact --preview 'if file -b {} | grep -q "text"; then bat -n --color=always --style=plain {}; else echo "[ Binary ]"; fi' --preview-window=right:50% | 
#       xargs $EDITOR -p
# }

function vo() {
  # find file in current dir and open in vim, custom text on binary file
  fd --type f --hidden --follow --exclude .git -x stat -f '%m %N' {} + | sort -rn | cut -d ' ' -f 2- | 
      fzf --height 100% --multi --exact --preview 'if file -b {} | grep -q "text"; then bat -n --color=always --style=plain {}; else echo "[ Binary ]"; fi' --preview-window=right:50% | 
      xargs $EDITOR -p
}

function funcs() {
  # Show all functions 
  local funcs_file="$DOTFILESDIR/scripts/functions.zsh"

  grep -E '^function ' "$funcs_file" | awk '{print $2}' | 
  fzf --height 100% --preview="echo 'Function code for {}: '; grep -A 1000 {} '$funcs_file' | bat -n --color=always --style=plain --language=zsh"
}

function apps() {
  # show all apps
  local apps_file="$DOTFILESDIR/scripts/apps.zsh"
  
  if [[ -f "$apps_file" ]]; then
      grep -E '^function ' "$apps_file" | awk '{print $2}' | 
      fzf --height 100% --preview="echo 'Function code for {}: '; grep -A 1000 {} '$apps_file' | bat -n --color=always --style=plain --language=zsh"
  fi
}

function myip() {
  # Get the active network interface for the default route
  network_device=$(route get default 2>/dev/null | awk '/interface: / {print $2}')

  # Get the private IP address for that interface
  if [[ -n $network_device ]]; then
    private_ip=$(ipconfig getifaddr "$network_device")
    if [[ -n $private_ip ]]; then
      echo "${DARKCYAN}Private IP address (${network_device}):${NC} $private_ip"
    else
      echo "${DARKCYAN}No private IP address found for interface: ${network_device}${NC}"
    fi
  else
    echo "${DARKCYAN}No active network interface found${NC}"
  fi

  # Get the public IP address
  public_ip=$(curl -s https://api.ipify.org)
  echo "${DARKCYAN}Public IP address:${NC} $public_ip"
}

function nvpyp() {
  # create new python project and env with pip install as args
  echo "${DARKCYAN}\n> Creating virtual env${NC}"
  mkdir $PYTHONDIR/$1
  cd $PYTHONDIR/$1
  python3 -m venv .venv
  act
  echo "\n${DARKCYAN}> Env activated -${NC} $(python --version)"
  pip install --upgrade pip
  touch app.py
  # install packages if entered as args 3+
  if [ -z $2 ]; then  
    echo "${DARKCYAN}\n> Project files created\n${NC}"
  else
    for arg in ${@:2}; do
      echo "${DARKCYAN}\n> Installing $arg ${NC}"
      pip install $arg
    done
    echo "${DARKCYAN}\n> Project files created\n${NC}"
    sleep 1
    v app.py
  fi
}

function nvpyp+() {
  # select py framework and create project with pip install
  local python_versions_path="/Library/Frameworks/Python.framework/Versions"
	local versions=($(find "$python_versions_path" -maxdepth 1 -type d -exec basename {} \; | grep -v "^Versions$" | sort))

	local selected_version=$(gum choose --header="" "${versions[@]}")
  if [[ -z "$selected_version" ]]; then
		return 1
	fi
	if [[ "$selected_version" =~ ^[0-9] ]]; then
		local python_command="python$selected_version"
	else
		local python_command="python3"
	fi

	# Create virtual environment
	if command -v $python_command >/dev/null 2>&1; then
    echo "${DARKCYAN}\n> Creating virtual env${NC}"
    mkdir $PYTHONDIR/$1
    cd $PYTHONDIR/$1
    $python_command -m venv .venv
    act
    echo "\n${DARKCYAN}> Env activated -${NC} $(python --version)"
    pip install --upgrade pip
    touch app.py
    # install packages if entered as args 3+
    if [ -z $2 ]; then  
      echo "${DARKCYAN}\n> Project files created\n${NC}"
    else
      for arg in ${@:2}; do
        echo "${DARKCYAN}\n> Installing $arg ${NC}"
        pip install $arg
      done
      echo "${DARKCYAN}\n> Project files created\n${NC}"
      sleep 1
      v app.py
    fi
	else
		echo "Error: $python_command not found. Please ensure it's installed and in your PATH."
		return 1
	fi
}

function pip_() {
    # pip install and appends to requirements.txt
    if [[ "$1" == "install" ]]; then
        shift
        local packages=("$@")

        if [ ${#packages[@]} -eq 0 ]; then
            echo "No packages specified."
            return 1
        fi

        if pip install "${packages[@]}"; then
            local file="requirements.txt"
            local _file_status="appended"  # Renamed from 'status'

            if [[ ! -f "$file" ]]; then
                _file_status="created"
            fi

            for pkg in "${packages[@]}"; do
                echo "$pkg" >> "$file"
            done

            # Clean up requirements.txt (remove duplicates in place)
            sort -u "$file" -o "$file"

            echo -e "${DARKCYAN}\n> Installed:${NC} $(IFS=, ; echo "${packages[*]}")"
            echo -e "${DARKCYAN}\n> Requirements.txt:${NC} $_file_status"
        fi
    else
        pip "$@"
    fi
}

function pyda() {
  # FZF python dirs, cd in & activate env
  cd $PYTHONDIR
  selected_dir=$(fd -t d -d 1 | xargs -I {} stat -f '%m %N' {} | sort -nr | cut -d' ' -f2- | sed 's:/$::' | fzf --preview "eza -T -L 1 --icons=always --group-directories-first --sort=name --color=always -- {}" --preview-window=right:50%)

  if [[ -n "$selected_dir" ]]; then
    cd "$selected_dir" && act && te
  fi
}

function act() {
  # Activates Python environment
  local found=false

  if [ -f 'env/bin/activate' ]; then
    source env/bin/activate
    found=true
  elif [ -f '.env/bin/activate' ]; then
    source .env/bin/activate
    found=true
  elif [ -f 'venv/bin/activate' ]; then
    source venv/bin/activate
    found=true
  elif [ -f '.venv/bin/activate' ]; then
    source .venv/bin/activate
    found=true
  fi

  if [ "$found" = false ]; then
    echo "\n${PURPLE}!${NC} No virtual env found"
  fi

  return 0
}


function act2() {
  # Activates Python environment
  local found=false

  if [ -f 'env2/bin/activate' ]; then
    source env2/bin/activate
    found=true
  elif [ -f '.env2/bin/activate' ]; then
    source .env2/bin/activate
    found=true
  elif [ -f 'venv2/bin/activate' ]; then
    source venv2/bin/activate
    found=true
  elif [ -f '.venv2/bin/activate' ]; then
    source .venv2/bin/activate
    found=true
  fi

  if [ "$found" = false ]; then
    echo "\n${PURPLE}!${NC} No virtual env found"
  fi

  return 0
}

function copypath() {
  # Copy path to clipboard
  # If no argument passed, use current directory
  local file="${1:-.}"

  # If argument is not an absolute path, prepend $PWD
  [[ $file = /* ]] || file="$PWD/$file"

  # Copy the absolute path without resolving symlinks
  # If clipcopy fails, exit the function with an error
  print -n "${file:a}" | pbcopy || return 1

  echo ${(%):-"%B${file:a}%b copied to clipboard."}
}

function cc() {
  # Clear clipboard
  echo "" | pbcopy
  echo ${(%):-"%B>%b Clipboard cleared."}
}

function tef() {
  # tree with grep as arg
  var="${1:- }"
	te | grep -i "$var"
}


function lg() {
  # Live grep and open in nvim on searched line number
  rg --hidden --glob '!.*' --line-number '' . | fzf --delimiter : --preview 'if [ "{}" != "" ]; then start_line=$(echo {} | cut -d: -f2); file=$(echo {} | cut -d: -f1); bat --style=numbers --color=always --highlight-line $start_line --line-range $((start_line>10 ? start_line-10 : 1)):$((start_line+10)) $file; fi' --preview-window=right:50% --bind 'enter:execute($EDITOR +{2} {1} +"normal! zz")'
}

# function kps() {
#   # kill a process (multi) via fzf
#   ps ax | fzf --multi --height=98% --no-preview | awk '{print $1}' | xargs -I {} sh -c 'gum confirm "Kill process {}?" && kill {} || echo "Process {} not killed"'
# }

function kps() {
  # kill a process (multi) via fzf
  (
    printf "PID\tCOMMAND\n"
    # Port-listening processes (appends port directly to process name)
    lsof -i -P -n -sTCP:LISTEN 2>/dev/null | awk 'NR>1 {print $2 "\t" $1 " [PORT: " $9 "]"}'
    # All other running processes
    ps -eo pid,comm | awk 'NR>1 && $1 ~ /^[0-9]+$/ {pid=$1; $1=""; sub(/^[ \t]+/, ""); print pid "\t" $0}'
  ) | awk -F'\t' 'NR==1 || !seen[$1]++' \
    | column -t -s $'\t' \
    | fzf --no-preview --multi --height=98% --header-lines=1 \
    | while read -r pid cmd; do
        echo ""
        # Truncate command for prompt safety if it exceeds 50 characters
        prompt_cmd="$cmd"
        if (( ${#prompt_cmd} > 50 )); then
          prompt_cmd="${prompt_cmd:0:47}..."
        fi

        if gum confirm "Kill process $pid ($prompt_cmd)?" < /dev/tty; then
          kill -9 "$pid" 2>/dev/null && echo "Killed process $pid ($cmd)"
        else
          echo "Process $pid ($cmd) not killed"
        fi
      done
}


function nn() {
  # Create New Note
	# Default filename
	if [ -z $1 ]; then
		filename="$(date "+%Y-%m-%d-%a-%I:%M").md"
	else
		# args as string, with space replaced with '-'
		input_string=$@
		filename="${input_string// /-}.md"
	fi
	touch $filename
  echo "---\ncreated_date: $(date "+%Y-%m-%d %a")\ncreated_time: $(date "+%I:%M %p")\ntags: []\n---\n\n# " >> $filename
	v $filename
}

function y() {
  # Yazi wrapper; will cd into dir after closing
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
	yazi "$@" --cwd-file="$tmp"
	if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
		builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}

function mdcopy() {
  # Copy a Markdown file to the clipboard as rich text (requires: brew install pandoc)

  emulate -L zsh -o pipefail
  [[ $# -eq 1 && -f $1 && -r $1 ]] || { print -u2 "usage: mdcopy <file.md>"; return 1 }
  (( $+commands[pandoc] )) || { print -u2 "mdcopy: pandoc not found (brew install pandoc)"; return 1 }

  # Drop front matter, convert, then style tables inline (Gmail strips stylesheets)
  local html
  html=$(
    perl -0777 -pe 's/\A(?:\xEF\xBB\xBF)?---[ \t]*\r?\n(?=[\w-]+:).*?\n---[ \t]*(?:\r?\n|\z)//s' < "$1" |
    pandoc -f gfm-tex_math_dollars-tex_math_gfm -t html --wrap=none --columns=10000 --syntax-highlighting=none |
    perl -pe '
      sub cell {
        my ($tag, $align) = @_;
        my ($attr, $css) = $tag eq "th" ? (q( bgcolor="#f3f4f6"), " background-color:#f3f4f6;") : ("", "");
        qq(<$tag align="$align"$attr style="border:1px solid #999999; padding:6px 12px; text-align:$align; vertical-align:top;$css">);
      }
      s/<table>/<table border="1" cellspacing="0" cellpadding="6" style="border-collapse:collapse; border:1px solid #999999;">/g;
      s/<(t[hd])(?: style="text-align: (\w+);")?>/cell($1, $2 || "left")/ge;
      s/<input type="checkbox" checked="" \/>/☑ /g;
      s/<input type="checkbox" \/>/☐ /g;'
  ) || return

  print -r -- "<meta charset=\"utf-8\">$html" | osascript -l JavaScript -e '
    ObjC.import("AppKit")
    function run([path]) {
      const html = $.NSFileHandle.fileHandleWithStandardInput.readDataToEndOfFile
      const text = $.NSData.dataWithContentsOfFile(path)
      const pb = $.NSPasteboard.generalPasteboard
      pb.clearContents
      if (!pb.setDataForType(html, "public.html") || !pb.setDataForType(text, "public.utf8-plain-text"))
        throw new Error("could not write to clipboard")
    }' "${1:a}" && print "Copied ${1:t} as rich text"
}
