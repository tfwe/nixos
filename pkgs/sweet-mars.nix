{
  fetchFromGitHub,
  lib,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  pname = "sweet-mars";
  version = "0-unstable-2026-12-17";

  src = fetchFromGitHub {
    owner = "EliverLara";
    repo = "Sweet";
    rev = "72f4396417a10482554aeb6b8568a9c579982965";
    hash = "sha256-OpBTxiw7jo93cEY9Sgz8rkseuPwOvnGCFVM4FB1x+cc=";
  };

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -d \
      $out/share/aurorae/themes \
      $out/share/color-schemes \
      $out/share/konsole \
      $out/share/Kvantum \
      $out/share/plasma/desktoptheme \
      $out/share/plasma/look-and-feel

    cp -r kde/aurorae/Sweet-Mars kde/aurorae/Sweet-Mars-transparent $out/share/aurorae/themes/
    cp kde/colorschemes/Sweet-Mars.colors $out/share/color-schemes/
    cp kde/konsole/Sweet-Mars.colorscheme $out/share/konsole/
    cp -r kde/kvantum/Sweet-Mars $out/share/Kvantum/
    cp -r kde/plasma/desktoptheme/Sweet-mars $out/share/plasma/desktoptheme/
    cp -r kde/plasma/look-and-feel/Plasma6/Sweet-Mars $out/share/plasma/look-and-feel/
    runHook postInstall
  '';

  meta = {
    description = "Sweet Mars dark theme for KDE Plasma 6";
    homepage = "https://github.com/EliverLara/Sweet/tree/mars/kde";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.all;
  };
}
