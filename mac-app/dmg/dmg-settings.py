# dmgbuild settings for HomeRoost.dmg (adapted from zephyrus-companion).
# Used by mac-app/build_dmg.sh:
#   dmgbuild -s mac-app/dmg/dmg-settings.py -D app=<.app> -D icon=<.icns> -D background=<png> "HomeRoost" <out.dmg>

application = defines["app"]  # noqa: F821
appname = "HomeRoost.app"

format = "UDZO"
filesystem = "HFS+"
files = [(application, appname)]
symlinks = {"Applications": "/Applications"}
icon = defines["icon"]  # noqa: F821
background = defines["background"]  # noqa: F821

# 400 pt background + 28 pt Finder title bar
window_rect = ((220, 140), (660, 428))
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
show_icon_preview = False
icon_size = 112
text_size = 13
label_pos = "bottom"
arrange_by = None
icon_locations = {appname: (170, 180), "Applications": (490, 180)}
