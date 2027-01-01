{
  projectRootFile = "flake.nix";
  programs.nixfmt.enable = true;
  programs.stylua.enable = true;
  programs.prettier.enable = true;
  settings.global.excludes = [
    "*.lock"
    "skills-lock.json"
    ".agents/skills/find-skills/**"
    ".agents/skills/git-commit/**"
    ".direnv/**"
    "vendor/**"
    ".env*"
    "result/**"
    "docs/*.png"
  ];
}
