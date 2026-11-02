{
  description = "Entorno de la suite de verificación de diamond-framework (R6-36). NO VERIFICADO: esta máquina no tiene nix instalado, así que este fichero es una declaración, no una evidencia — ver docs/audit/execution-r6-2026-11-02.md.";

  # nixpkgs fijado por revisión, no por rama: `nixos-24.05` se mueve, una
  # revisión no. Se resolvió con
  #   curl -s https://api.github.com/repos/NixOS/nixpkgs/commits/nixos-24.05
  # El primer `nix build` / `nix develop` genera `flake.lock` con el narHash;
  # hasta entonces la fijación es la revisión, que es la que manda.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/b134951a4c9f3c995fd7be05f3243f8ecd65d798";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      # El shell NO instala numpy/scipy desde nixpkgs a propósito: las versiones
      # de nixpkgs no son 2.2.6 / 1.15.3, y son justo esas dos las que
      # reproducen las 38 salidas de `verification/baseline_verified/`. El shell
      # da el intérprete (3.10, la misma serie que el lock) y un hook que
      # instala `verification/requirements.lock` con `--require-hashes` en un
      # venv local. Cambiar numpy cambiaría los números del paper, no el estilo.
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [ python310 git cacert ];
          shellHook = ''
            export PIP_DISABLE_PIP_VERSION_CHECK=1
            if [ ! -d .venv ]; then
              python3 -m venv .venv
            fi
            . .venv/bin/activate
            python -m pip install --quiet --require-hashes -r verification/requirements.lock
            echo "diamond-framework: python $(python -V 2>&1 | cut -d' ' -f2), numpy/scipy del lock con hashes"
            echo "gate:  bash verification/audit-gate.sh"
            echo "suite: bash verification/run_all.sh   (38 scripts, ~36 min)"
          '';
        };
      });
    };
}
