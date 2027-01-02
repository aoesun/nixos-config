{ fragments }:

# Fragments 3.0.1 locks ashpd 0.8.1, whose clipboard module leaves the D-Bus
# reply type to inference. Rust 1.100 no longer falls back to `()` there, so
# the build fails with E0277. Spell out the type the older compilers picked.
#
# Once the fragments in nixpkgs builds again, delete this file and the
# `fragments` line in flake.nix's overlay. If ashpd is updated,
# --replace-fail breaks the build, which is the cue to check for that.
fragments.overrideAttrs (old: {
  postPatch = (old.postPatch or "") + ''
    ashpd=$(find "$cargoDepsCopy" -maxdepth 2 -type d -name 'ashpd-0.8.*')
    substituteInPlace "$ashpd/src/desktop/clipboard.rs" \
      --replace-fail 'call("SetSelection"' 'call::<()>("SetSelection"' \
      --replace-fail 'call("SelectionWriteDone"' 'call::<()>("SelectionWriteDone"'
  '';
})
