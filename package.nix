{ lib, stdenv, fetchurl, dpkg, autoPatchelfHook, wrapGAppsHook3, makeShellWrapper
, alsa-lib, at-spi2-core, cairo, cups, dbus, expat, glib, gtk3
, libgbm, libglvnd, libnotify, libsecret, libuuid, libxkbcommon, nspr, nss, openssl
, cacert, pango, udev, xdg-utils
, libx11, libxcb, libxcomposite, libxdamage, libxext, libxfixes, libxrandr
, libxscrnsaver, libxtst
, softwareRendering ? false
}:

let
  source = lib.importJSON ./source.json;
in
stdenv.mkDerivation {
  pname = "curseforge";
  inherit (source) version;

  src = fetchurl {
    url = "https://curseforge.overwolf.com/downloads/curseforge-latest-linux.deb";
    name = "curseforge-${source.version}.deb";
    inherit (source) hash;
  };

  nativeBuildInputs = [ dpkg autoPatchelfHook (wrapGAppsHook3.override { makeWrapper = makeShellWrapper; }) ];

  buildInputs = [
    alsa-lib at-spi2-core cairo cups dbus expat glib gtk3
    libgbm libglvnd libnotify libsecret libuuid libxkbcommon nspr nss
    pango udev stdenv.cc.cc.lib
    libx11 libxcb libxcomposite libxdamage libxext libxfixes libxrandr
    libxscrnsaver libxtst
  ];

  # The bundled .NET Mods Agent loads OpenSSL at runtime.
  runtimeDependencies = [ libgbm libglvnd libnotify libsecret (lib.getLib openssl) ];

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x "$src" .
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/opt" "$out/bin" "$out/share"
    cp -a opt/CurseForge "$out/opt/"
    cp -a usr/share/{applications,icons} "$out/share/"
    ln -s "$out/opt/CurseForge/curseforge" "$out/bin/curseforge"
    substituteInPlace "$out/share/applications/curseforge.desktop" \
      --replace-fail 'Exec=/opt/CurseForge/curseforge' "Exec=$out/bin/curseforge"
    runHook postInstall
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix PATH : "${lib.makeBinPath [ xdg-utils ]}"
      --set CHROME_DESKTOP curseforge.desktop
      --run '
        if [ -z "''${NODE_EXTRA_CA_CERTS:-}" ]; then
          ca_file="''${SSL_CERT_FILE:-''${NIX_SSL_CERT_FILE:-/etc/ssl/certs/ca-certificates.crt}}"
          if [ ! -r "$ca_file" ]; then
            ca_file="${cacert}/etc/ssl/certs/ca-bundle.crt"
          fi
          export NODE_EXTRA_CA_CERTS="$ca_file"
        fi
      '
      ${lib.optionalString softwareRendering "--add-flags --disable-gpu"}
    )
  '';

  meta = {
    description = "CurseForge mod manager";
    homepage = "https://www.curseforge.com/download/app";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "curseforge";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
