{
  loupe,
  jq,
}:

# glycin (vendored into loupe) recreates a fontconfig path inside its bwrap
# sandbox only when the path's last component is a symlink. On NixOS
# /etc/fonts/conf.d is a real directory under the symlinked /etc/fonts, so
# only its /nix/store target gets mounted and fonts.conf's
# <include>/etc/fonts/conf.d</include> is silently skipped. Every font dir
# configured by NixOS is lost and SVG text falls back to DejaVu, so CJK
# glyphs render as hex boxes. Recreate the path whenever it resolves
# elsewhere.
#
# Upstream: https://gitlab.gnome.org/GNOME/glycin/-/issues/364
# Once a fixed glycin reaches the loupe in nixpkgs, delete this file and the
# `loupe` line in flake.nix's overlay. If upstream rewrites the matched line,
# --replace-fail breaks the build, which is the cue to check whether it is
# fixed rather than to adjust the pattern.
loupe.overrideAttrs (old: {
  nativeBuildInputs = old.nativeBuildInputs ++ [ jq ];

  # Runs after libglycin.patchVendorHook (a prePatch hook), which already
  # rewrote sandbox.rs and its checksum.
  postPatch = (old.postPatch or "") + ''
    glycinCore=$(find "$cargoDepsCopy" -maxdepth 2 -type d -name 'glycin-core-*')
    substituteInPlace "$glycinCore/src/sandbox.rs" \
      --replace-fail \
        'if path.is_symlink() {' \
        'if canonicalize(path).is_ok_and(|target| target.as_path() != path) {'
    jq --arg hash "$(sha256sum "$glycinCore/src/sandbox.rs" | cut -d' ' -f1)" \
      '.files."src/sandbox.rs" = $hash' \
      "$glycinCore/.cargo-checksum.json" > checksum.tmp
    mv checksum.tmp "$glycinCore/.cargo-checksum.json"
  '';
})
