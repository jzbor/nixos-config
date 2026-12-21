{ pkgs, lib, config, ... }:

with lib;
let
  cfg = config.programs.zsh;
  command-not-found = ''
    command_not_found_handler() {
      if [ "$1" = "nix-locate" ]; then
        echo "Missing nix-locate" > /dev/stderr
        return 1
      fi

      package="$(
        nix-locate -r "/bin/$1$" --minimal \
          | sed 's/(\(.*\))/\1/;s/\(.*\)\.out$/\1/;s/\(.*\)\.bin$/\1/' \
          | ${pkgs.fzf}/bin/fzf --border top --border-label " command not found: \"$1\" " --prompt 'nix shell nixpkgs#' --preview='nix eval --json nixpkgs#{}.meta | ${pkgs.jq}/bin/jq -C'
        )"
      if [ -n "$package" ]; then
        echo
        echo "=> Adding $package:$1 to the environment"
        echo
        nix shell "nixpkgs#$package" --command ${pkgs.zsh}/bin/zsh
        return $?
      else
        return 127
      fi
    }
  '';
in mkIf cfg.enable {
  programs.zsh = {
    # Search, completion and suggestions
    historySubstringSearch.enable = true;
    #enableAutosuggestions = true;

    # vte integration for buttermilk & Co
    enableVteIntegration = true;

    # History
    history = {
      expireDuplicatesFirst = true;
      extended = false;  # save timestamps
      ignoreDups = true;  # ignore duplicate entries
      ignoreSpace = true;  # ignore commands starting with a space

      path = "${config.xdg.dataHome}/zsh/zsh_history";
      save = 10000;  # number of lines to save
      size = 10000;  # number of lines to keep
    };

    dotDir = "${config.xdg.configHome}/zsh";

    # Highlighting
    syntaxHighlighting.enable = true;

    # Aliases
    shellAliases = {
      enter = "dev-shell -e";
      installed-nixos-packages = "nix path-info -shr /run/current-system | sort -hk2";
      installed-profile-packages = "nix path-info -shr \"$HOME/.nix-profile\" | sort -hk2";
      nixos-system-generations = "nix-env -p /nix/var/nix/profiles/system --list-generations";
      pin-nix-shell = "nix-instantiate shell.nix --indirect --add-root shell.drv";
      rgrep = "grep -RHIni --exclude-dir .git --exclude tags --color";
      sd = "cd $(switch-dir)";
      stored-nix-pkgs = "find /nix/store -maxdepth 1 | xargs du -sh | sort -h";
      valgrind = "valgrind --leak-check=full --show-leak-kinds=all --track-origins=yes";
      objdump = "objdump --disassembler-color=on -M intel --visualize-jumps=color -D";
      less = "less -R";
      mkdir = "mkdir -pv";
      ls = "ls --color=auto";
      lisho-edit = "ssh ln.jzbor.de -t nvim /var/lib/lisho/mappings";
      news = "cliflux";
      attic-size = "ssh root@fsn1-03.jzbor.de du -sh /var/lib/private/atticd/*";
      typst-wc = "sh -c 'typst compile -f pdf $0 /dev/stdout | nix shell nixpkgs#poppler_utils -c pdftotext - - | wc'";
      typst-to-text = "sh -c 'typst compile -f pdf $0 /dev/stdout | nix shell nixpkgs#poppler_utils -c pdftotext - -'";
      nix-tree-all = "nix-tree $(find /nix/var/nix/gcroots -type l -readable | xargs readlink -f | sort -u)";
      nix-list-gc-roots = "find /nix/var/nix/gcroots -type l -readable | xargs readlink";
      lg = "lazygit";
      llama-unload-all = "curl localhost:8076/models | jq -r '.data[] | .id' | xargs -I{} curl --json '{\"model\":\"{}\"}' localhost:8076/models/unload?wait=1 | jq";
      llama-unload-idle = "curl localhost:8076/models | jq -r '.data[] | select(.status.value == \"sleeping\") | .id' | xargs -I{} curl --json '{\"model\":\"{}\"}' localhost:8076/models/unload?wait=1 | jq";

      build = "nie build";
      check = "nie check";
      dev= "nie dev";
      run = "nie run";
      shell = "nie shell";
      show = "nie show";

      gcc-sp = "gcc -std=c11 -pedantic -Wall -Werror -D_XOPEN_SOURCE=700";
      sp-happy = "nix run sp#happy --";
      sp-fetch = "nix run sp#fetch --";

      perfekter-code = "sl -a -d -F -l -w -22 | lolcat";
    };

    sessionVariables = {
      SP_REMOTE = "wa94tiju@cipterm0.cip.cs.fau.de";
      SP_REMOTE_DIR = "korrektur";
      SP_TUE = "T05";
      SP_HAPPY_PATH = "/proj/i4sp2/sys/happy/happy";
    };

    # Additional configuration
    initContent = builtins.concatStringsSep "\n" [
      (builtins.readFile ./config.zsh)
      (builtins.readFile ./prompt.zsh)
      command-not-found
    ];
  };

  programs.zoxide.enable = true;
  programs.zoxide.enableZshIntegration = true;

  programs.nix-index.enable = false;
}
