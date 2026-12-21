{ pkgs, cfLib, ... }: pkgs.symlinkJoin {
  name = "proprietary-apps";
  paths = with pkgs; [
    (cfLib.snowboxWrap pkgs.spotify {
      gui = true;
      extraPaths = [
        "$XDG_CACHE_HOME/spotify"
        "$XDG_CONFIG_HOME/spotify"
      ];
    })
    (cfLib.snowboxWrap pkgs.discord {
      gui = true;
      shareEnv = true;
      shareSystem = true;
      extraPaths = [
        "$XDG_CONFIG_HOME/discord"
        "$HOME/Downloads"
      ];
    })

    signal-desktop
  ];
}
