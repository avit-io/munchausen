{
  lib,
  register,
  ...
}:
{
  withNix =
    {
      formatter ? "nixfmt",
      lsp ? "nixd",
    }:
    register (ctx: {
      caps = {
        nix = true;
        nix-formatting = true;
      };

      shell = {
        buildInputs = [
          ctx.pkgs.nix
          ctx.pkgs.${lsp}
          ctx.pkgs.${formatter}
          ctx.pkgs.statix
          ctx.pkgs.deadnix
        ];
        env.NIX_CONFIG = "extra-experimental-features = pipe-operators flakes nix-command";
      };

      formatter.${formatter}.enable = true;
    });

  withUtils =
    {
      includeHttp ? true,
      includeJson ? true,
      includeYaml ? true,
    }:
    register (ctx: {
      caps.utils = true;

      shell.buildInputs =
        lib.optional includeHttp ctx.pkgs.httpie
        ++ lib.optionals includeJson [
          ctx.pkgs.jq
          ctx.pkgs.fx
        ]
        ++ lib.optional includeYaml ctx.pkgs.yq-go;

    });
}
