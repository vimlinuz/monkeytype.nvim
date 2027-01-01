{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    treefmt-nix.url = "github:numtide/treefmt-nix";
    treefmt-nix.inputs.nixpkgs.follows = "nixpkgs";
  };
  outputs =
    {
      self,
      nixpkgs,
      treefmt-nix,
    }:
    let
      each = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      fmt = system: treefmt-nix.lib.evalModule nixpkgs.legacyPackages.${system} ./treefmt.nix;
    in
    {
      formatter = each (system: (fmt system).config.build.wrapper);
      checks = each (system: {
        formatting = (fmt system).config.build.check self;
        lint =
          let
            pkgs = nixpkgs.legacyPackages.${system};
          in
          pkgs.runCommand "monkeytype-lint"
            {
              nativeBuildInputs = with pkgs; [
                lua51Packages.luacheck
                statix
                deadnix
              ];
            }
            ''
              cd ${self}
              luacheck lua plugin tests
              statix check .
              deadnix --fail .
              touch "$out"
            '';
      });
      devShells = each (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            inputsFrom = [ (fmt system).config.build.devShell ];
            packages = with pkgs; [
              neovim
              lua51Packages.luacheck
              statix
              deadnix
              skills
              git
              tmux
              python3Packages.pillow
              dejavu_fonts
            ];
          };
        }
      );
    };
}
