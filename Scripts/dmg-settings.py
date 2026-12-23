import os

app = os.path.abspath("dist/Pocket Hardhats.app")
files = [app]
symlinks = {"Applications": "/Applications"}
icon_locations = {"Pocket Hardhats.app": (147, 170), "Applications": (433, 170)}
window_rect = ((220, 180), (580, 354))
text_size = 13
icon_size = 106
format = "UDZO"
size = "24M"
background = os.path.abspath(".build-package/setup/Setup.png")
icon = os.path.join(app, "Contents", "Resources", "AppIcon.icns")
