# Change the lists

| File | Content |
|---|---|
| `apt_apps.txt` | Applications, as `name: description \| official website` |
| `gnome/extensions.txt` | Extensions, as `uuid: Name - description \| official website` |
| `gnome/settings.ini` | Settings of the extensions and of the desktop |
| `gnome/burn-my-windows.conf` | Window effects |

After changing the desktop of your computer, run `./first-setup save` and check the result with `git diff gnome/`. To save the settings of a new extension, first add its empty `[section]` to `gnome/settings.ini`.
