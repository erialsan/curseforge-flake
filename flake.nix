{
  description = "CurseForge desktop app for NixOS";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

  outputs = { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = pkg: nixpkgs.lib.getName pkg == "curseforge";
      };
      curseforge = pkgs.callPackage ./package.nix { softwareRendering = true; };
    in
    {
      packages.${system} = {
        inherit curseforge;
        default = curseforge;
      };

      apps.${system}.default = {
        type = "app";
        program = "${curseforge}/bin/curseforge";
        meta.description = "Launch CurseForge";
      };

      devShells.${system}.default = pkgs.mkShell {
        packages = [ pkgs.curl pkgs.dpkg ];
      };

      nixosModules.default = { pkgs, ... }: {
        environment.systemPackages = [
          (pkgs.callPackage ./package.nix { })
          pkgs.xdg-utils
        ];
        xdg.mime.enable = true;
        xdg.mime.defaultApplications."x-scheme-handler/cfauth" = "curseforge.desktop";
        xdg.mime.addedAssociations."x-scheme-handler/cfauth" = "curseforge.desktop";
      };
    };
}
