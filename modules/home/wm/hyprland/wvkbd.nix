{pkgs, ...}:
pkgs.wvkbd.overrideAttrs (old: {
  pname = "wvkbd-de";
  postPatch =
    (old.postPatch or "")
    + ''
      cp ${./wvkbd/layout.de.h} layout.de.h
      cp ${./wvkbd/config.de.h} config.de.h
      cp keymap.mobintl.h keymap.de.h
    '';
  makeFlags = (old.makeFlags or []) ++ ["LAYOUT=de"];
  installFlags = (old.installFlags or []) ++ ["LAYOUT=de"];
})
