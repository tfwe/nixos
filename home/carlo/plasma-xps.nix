{
  programs.plasma = {
    enable = true;
    overrideConfig = true;
    fonts = {
      general = {
        family = "Roboto";
        pointSize = 12;
      };
      toolbar = {
        family = "Roboto";
        pointSize = 10;
      };
      windowTitle = {
        family = "Roboto";
        pointSize = 10;
      };
      menu = {
        family = "Roboto";
        pointSize = 10;
      };
      fixedWidth = {
        family = "agave Nerd Font Mono";
        pointSize = 13;
      };
    };
    workspace = {
      clickItemTo = "select";
      iconTheme = "Numix-Circle";
      colorScheme = "Sweet-Mars";
      theme = "Sweet-mars";
      windowDecorations = {
        library = "org.kde.kwin.aurorae";
        theme = "__aurorae__svg__Sweet-Mars";
      };
      wallpaperBackground.blur = true;
    };
    panels = [
      {
        location = "bottom";
        height = 44;
      }
    ];
    desktop = {
      icons.size = 3;
      widgets = [
        {
          systemMonitor = {
            position = {
              horizontal = 1120;
              vertical = 16;
            };
            size = {
              width = 384;
              height = 220;
            };
            title = "Memory Usage";
            displayStyle = "org.kde.ksysguard.horizontalbars";
            sensors = [
              {
                name = "memory/physical/usedPercent";
                color = "125,14,210";
                label = "Physical";
              }
              {
                name = "memory/swap/usedPercent";
                color = "210,49,14";
                label = "Swap";
              }
            ];
            textOnlySensors = [
              "memory/physical/total"
              "memory/swap/total"
            ];
          };
        }
        {
          systemMonitor = {
            position = {
              horizontal = 1520;
              vertical = 16;
            };
            size = {
              width = 384;
              height = 220;
            };
            title = "Disk Usage";
            displayStyle = "org.kde.ksysguard.horizontalbars";
            sensors = [
              {
                name = "disk/all/usedPercent";
                color = "14,210,197";
                label = "Total System Used";
              }
              {
                name = "disk/(?!all).*/used";
                color = "82,14,210";
                label = "Disk Usage";
              }
            ];
            textOnlySensors = [
              "disk/all/total"
              "disk/all/free"
            ];
          };
        }
        {
          systemMonitor = {
            position = {
              horizontal = 1120;
              vertical = 252;
            };
            size = {
              width = 784;
              height = 380;
            };
            title = "CPU Usage";
            displayStyle = "org.kde.ksysguard.linechart";
            sensors = [
              {
                name = "cpu/cpu0/usage";
                color = "210,14,150";
                label = "Thread 1";
              }
              {
                name = "cpu/cpu1/usage";
                color = "197,14,210";
                label = "Thread 2";
              }
              {
                name = "cpu/cpu2/usage";
                color = "143,14,210";
                label = "Thread 3";
              }
              {
                name = "cpu/cpu3/usage";
                color = "101,14,210";
                label = "Thread 4";
              }
              {
                name = "cpu/cpu4/usage";
                color = "50,14,210";
                label = "Thread 5";
              }
              {
                name = "cpu/cpu5/usage";
                color = "14,99,210";
                label = "Thread 6";
              }
              {
                name = "cpu/cpu6/usage";
                color = "14,172,210";
                label = "Thread 7";
              }
              {
                name = "cpu/cpu7/usage";
                color = "14,210,197";
                label = "Thread 8";
              }
            ];
            textOnlySensors = [
              "cpu/all/averageTemperature"
              "cpu/all/maximumTemperature"
              "cpu/all/averageFrequency"
              "cpu/all/usage"
              "os/system/uptime"
            ];
          };
        }
        {
          systemMonitor = {
            position = {
              horizontal = 1120;
              vertical = 648;
            };
            size = {
              width = 384;
              height = 240;
            };
            title = "GPU Usage";
            displayStyle = "org.kde.ksysguard.linechart";
            sensors = [
              {
                name = "gpu/gpu0/usage";
                color = "14,210,197";
                label = "GPU 0";
              }
              {
                name = "gpu/gpu1/usage";
                color = "197,14,210";
                label = "GPU 1";
              }
            ];
            textOnlySensors = [
              "gpu/all/usedVram"
              "gpu/all/totalVram"
              "gpu/gpu1/temperature"
            ];
          };
        }
        {
          systemMonitor = {
            position = {
              horizontal = 1520;
              vertical = 648;
            };
            size = {
              width = 384;
              height = 240;
            };
            title = "Network speed";
            displayStyle = "org.kde.ksysguard.linechart";
            sensors = [
              {
                name = "network/all/download";
                color = "197,14,210";
                label = "Down";
              }
              {
                name = "network/all/upload";
                color = "27,210,14";
                label = "Up";
              }
            ];
          };
        }
      ];
    };
    startup.startupScript = {
      restartkde.text = "";
      restartkde.restartServices = [ "plasma-plasmashell" ];
    };
    session.sessionRestore.restoreOpenApplicationsOnLogin = "startWithEmptySession";
    spectacle.shortcuts = {
      captureActiveWindow = "Meta+Print";
      captureCurrentMonitor = "Shift+Print";
      captureRectangularRegion = "Meta+Shift+Print";
      captureWindowUnderCursor = "Meta+Ctrl+Print";
    };
    powerdevil = {
      AC = {
        autoSuspend.action = "nothing";
        powerProfile = "balanced";
        turnOffDisplay.idleTimeout = 600;
      };
      battery = {
        autoSuspend = {
          action = "sleep";
          idleTimeout = 900;
        };
        powerProfile = "powerSaving";
        turnOffDisplay.idleTimeout = 300;
      };
    };
    kwin = {
      nightLight = {
        enable = true;
        mode = "location";
        # Calgary / Mountain Time coordinates
        location = {
          latitude = "51.0447";
          longitude = "-114.0719";
        };
        temperature = {
          day = 4500;
          night = 2100;
        };
        transitionTime = 30;
      };
      effects = {
        dimInactive.enable = true;
        blur.enable = false;
        wobblyWindows.enable = true;
        translucency.enable = true;
      };
      virtualDesktops = {
        number = 2;
        rows = 1;
        names = [
          "L"
          "R"
        ];
      };
    };
    shortcuts = {
      "kmix"."decrease_volume" = "Meta+Alt+Down";
      "kmix"."increase_volume" = "Meta+Alt+Up";
      "ksmserver"."Log Out" = "Ctrl+Alt+Del";
      "kwin"."Overview" = "Meta+W";
      "kwin"."Switch One Desktop to the Left" = "Meta+Ctrl+Left";
      "kwin"."Switch One Desktop to the Right" = "Meta+Ctrl+Right";
      "kwin"."Window Close" = "Alt+F4";
      "kwin"."Window Maximize" = "Meta+PgUp";
      "kwin"."Window Minimize" = "Meta+PgDown";
      "kwin"."Window One Desktop Down" = "Meta+Ctrl+Shift+Down";
      "kwin"."Window One Desktop Up" = "Meta+Ctrl+Shift+Up";
      "kwin"."Window One Desktop to the Left" = "Meta+Ctrl+Alt+Left";
      "kwin"."Window One Desktop to the Right" = "Meta+Ctrl+Alt+Right";
      "mediacontrol"."mediavolumedown" = "Meta+Alt+PgDown";
      "mediacontrol"."mediavolumeup" = "Meta+Alt+PgUp";
      "mediacontrol"."nextmedia" = "Meta+Alt+Right";
      "mediacontrol"."playpausemedia" = "Meta+Alt+Space";
      "mediacontrol"."previousmedia" = "Meta+Alt+Left";
      "kwin"."KrohnkiteShiftDown" = "Meta+Down";
      "kwin"."KrohnkiteShiftLeft" = "Meta+Left";
      "kwin"."KrohnkiteShiftRight" = "Meta+Right";
      "kwin"."KrohnkiteShiftUp" = "Meta+Up";
      "ksmserver"."Lock Session" = "";
    };
    configFile = {
      "kwinrc"."Plugins"."krohnkiteEnabled" = true;
      "kwinrc"."Script-krohnkite"."maximizeSoleTile" = true;
      "kwalletrc"."Wallet"."Enabled" = false;
      "kscreenlockerrc"."Daemon"."Autolock" = false;
      "kscreenlockerrc"."Daemon"."LockOnResume" = false;
      "kscreenlockerrc"."Daemon"."Timeout" = 0;
    };
  };
}
